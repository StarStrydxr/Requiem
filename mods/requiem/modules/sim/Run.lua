-- The run: where the players are in it, and what happens from stop to stop.
--
-- It's a state machine that one thread moves on once a second. Nothing in it waits, so an error in
-- one step is caught and logged, and the next second carries on.
--
--   starting   the first seconds, for every player's record to arrive from their interface
--   muster     everyone chooses who they go as, and whatever else comes before the first fight
--   waiting    for a saved run from the first player's interface
--   sector     a fight, until its goal is done or the last commander dies
--   stop       everyone has something on their screen: rewards, the merchant, a workshop or an event
--   route      everyone votes on where to go next
--   gate       a short countdown to leaving, while everyone sees where to
--   moving     the second between two sectors, with nothing on the map
--   vote       everyone votes on the next act's map, once one is over
--   debrief    a player on their own has something on their screen once an act is over, or the commander is dead
--   won, lost  the result is on screen, then the score screen
--   refused    a saved run can't be continued here

local Airlift = import('/mods/requiem/modules/sim/Airlift.lua')
local Atlas = import('/mods/requiem/modules/sim/Atlas.lua')
local Base = import('/mods/requiem/modules/sim/Base.lua')
local Bots = import('/mods/requiem/modules/sim/Bots.lua')
local BurdenData = import('/mods/requiem/data/burdens.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Deaths = import('/mods/requiem/modules/sim/Deaths.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Events = import('/mods/requiem/modules/sim/Events.lua')
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local Factions = import('/mods/requiem/data/factions.lua')
local Game = import('/lua/game.lua')
local Gate = import('/mods/requiem/modules/sim/Gate.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Losses = import('/mods/requiem/modules/sim/Losses.lua')
local M28 = import('/mods/requiem/modules/sim/M28.lua')
local MapData = import('/mods/requiem/data/maps.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Muster = import('/mods/requiem/modules/sim/Muster.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
-- The game's own, which gives every player's game the same number. It only picks the run's seed.
local GameRandom = Random
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Rewards = import('/mods/requiem/modules/sim/Rewards.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local RouteData = import('/mods/requiem/data/route.lua')
local Save = import('/mods/requiem/modules/sim/Save.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Shop = import('/mods/requiem/modules/sim/Shop.lua')
local Story = import('/mods/requiem/modules/sim/Story.lua')
local Strength = import('/mods/requiem/data/opponents.lua').Strength
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Trade = import('/mods/requiem/modules/sim/Trade.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')
local Workshop = import('/mods/requiem/modules/sim/Workshop.lua')

-- Long enough to fly over where the gate leads (modules/ui/Camera.lua).
local GateSeconds = 5

-- How close to the edge of a sector an airlift can land.
local LandingFromEdge = 12

local ResultSeconds = 12

-- How long the players' records may take to arrive, and a saved run. Without a record, a player starts
-- as somebody new, and what they already have stays as it is in their profile.
local RecordSeconds = 4
local SaveSeconds = 15

local Modes = { roguelike = true, expedition = true, campaign = true }

-- After this many failed seconds in a row, something is broken for good.
local MostFailures = 10

-- The run:
--   Mode           roguelike, expedition or campaign
--   Act, Acts      which map this is, and the last one of the run
--   From           the act it began in. Usually the first, but a run can start on any map
--   Phase          one of the above
--   Seconds        how long the phase still takes, if it's timed
--   Arrivals       how many sectors were entered, for the interface to know when one was
--   Seed, Seeded   what the random numbers come from, and whether that's final
--   Difficulty     easy, normal or hard
--   Result         what the players are told at the end
--   Kept           whether the saved run stays when this one is over
--   News           what else each player is told at the end, by army
--   NextMap        the map the run goes on on, once this act is done
--   Saved          the run as it was last saved, once: the interface keeps it
--   Area, Next     the part of the map that's played on, and the one that a gate is opening to
--   Players        how many there were at the start, bots too, which is what the map is laid out for
local Now

-- The armies of the players and their bots, in order, and the first player's: they keep the saved run, and
-- in the modes for one player they're the player.
local Team = {}
local First

local function Playing()
    local armies = {}
    for _, army in ipairs(Team) do
        if not ArmyIsOutOfGame(army) then
            table.insert(armies, army)
        end
    end
    return armies
end

local function SurvivorsOf(armies)
    local survivors = {}
    for _, army in ipairs(armies) do
        if Commander.IsAlive(army) then
            table.insert(survivors, army)
        end
    end
    return survivors
end

--- Sends the interface what it shows (modules/ui/Main.lua). It can be called more than once in a tick, and
--- then only the last one arrives.
function SyncRun()
    local before = Sync.Requiem
    local players = {}
    for _, army in ipairs(Team) do
        local owned = {}
        for _, owner in ipairs({ { Tech, 'tech' }, { Relics, 'relic' }, { Modules, 'module' } }) do
            for _, id in ipairs(owner[1].OwnedBy(army)) do
                local thing, improved = owner[1].Find(id), owner[1].IsImproved(army, id)
                table.insert(owned, { Name = thing.name .. (improved and '+' or ''), Icon = Goods.IconOf(owner[2], id), Text = improved and thing.better.text or thing.text })
            end
        end
        for _, upgrade in ipairs(Commander.Pack(army).Blueprints) do
            table.insert(owned, { Name = Commander.NameOf(army, upgrade), Icon = 'blueprint', Text = Goods.Kinds.blueprint.Describe(army, upgrade).text })
        end
        local name, icon = Commander.WhoIs(army)
        players[army] = {
            Name = name,
            Icon = icon,
            Screen = Screens.Describe(army),
            Owned = owned,
            Coins = Wallet.Of(army),
            Fragments = Commander.Pack(army).Fragments,
            Locked = Commander.Locked(army),
            Fallen = Commander.HasFallen(army),
            Arrival = Gate.ArrivalOf(army),
            Overcharge = Relics.OverchargeCosts(army),
            Airlift = Now.Phase == 'sector' and Commander.IsAlive(army) and Relics.AirliftOf(army) or nil,
            News = Now.News and Now.News[army] or nil,
            Record = Record.News(army) or before and before.Players[army].Record or nil,
        }
    end
    Sync.Requiem = {
        Mode = Now.Mode,
        Difficulty = Now.Difficulty,
        Burdens = Burdens.Names(),
        Says = Story.Describe(),
        Act = Now.Act,
        Acts = Now.Acts,
        Phase = Now.Phase,
        Seconds = Now.Seconds,
        Next = Now.Phase == 'gate' and Now.Next or nil,
        Area = Now.Area,
        FragmentsForRas = Commander.FragmentsNeeded(),
        Fight = Now.Arrivals > 0 and Sector.Describe() or nil,
        Route = Route.Describe(Playing()),
        Kind = Route.KindHere(),
        Arrivals = Now.Arrivals,
        Result = Now.Result,
        First = First,
        Players = players,
        Saved = Now.Saved or before and before.Saved or nil,
        -- Where the lobby should be next: this map, or the one the run goes on on.
        Map = MapData.Maps[Now.NextMap or Atlas.MapHere()].file,
        FirstMap = MapData.Maps[Atlas.FirstMap()].file,
        Debug = Log.Debugging and { Lines = Log.Recent, Errors = Log.Errors, Enemies = Enemies.CountAlive() } or nil,
    }
    Now.Saved = nil
end

--- Takes everything the players and enemies have off the map. `Destroy` and not `Kill`, or the
--- commanders would explode.
local function Leave()
    Sector.Finish()
    Gate.Clear()
    Airlift.Clear()
    Civilians.Clear()
    for _, army in ipairs(Team) do
        Commander.Remember(army)
        Relics.EndSector(army)
        local brain = ArmyBrains[army]
        for _, unit in ipairs(brain:GetListOfUnits(categories.ALLUNITS, false)) do
            if not IsDestroyed(unit) then
                unit:Destroy()
            end
        end
        for _, resource in ipairs({ 'MASS', 'ENERGY' }) do
            brain:TakeResource(resource, brain:GetEconomyStored(resource))
        end
    end
    Enemies.Clear()
end

--- How much stronger the enemy is for the stops the run has behind it: those of the acts before, and those of this act.
---@return number
local function Grown()
    -- The campaign gives a player what they would have by then, wherever they start.
    local campaign = Now.Mode == 'campaign'
    local _, length = Route.Shape()
    local before = 0
    for act = campaign and 1 or Now.From, Now.Act - 1 do
        before = before + table.getn(RouteData.StopsOf(length, campaign and act))
    end
    local grows = Strength.grows[Now.Difficulty]
    return (1 + grows * before) * (1 + grows * (Route.Where() - 1))
end

--- How strong the enemy is here.
---@param players number
---@return number
local function StrengthHere(players)
    local story = Now.Mode == 'campaign' and Story.Settle(Route.PlaceHere().strength) or 1
    local together = (1 + Strength.perPlayer * (players - 1)) / players
    return Strength.difficulty[Now.Difficulty] * Strength.kinds[Route.KindHere()] * Grown()
        * together * (1 + Events.TakePressure() / players) * Burdens.Of('strength', 1) * Expedition.Strength() * story
end

--- Where everybody's base is in a part of the map, by army.
local function BasesIn(here)
    local places = Enemies.PlacesIn(here)
    for i, army in ipairs(Playing()) do
        places[army] = Places.OfPlayer(here, i)
    end
    return places
end

--- Brings the players into the fight here: the area, the commanders, their bases, and the goal.
local function Arrive()
    local armies = Playing()
    local stop = Route.Where()
    local here, place = Route.PartHere(), Route.PlaceHere()
    local area = Places.AreaFor(here, Now.Players)
    Gate.Close(area)
    Now.Area = area
    if Now.Mode == 'campaign' then
        Enemies.FightOnlyNamed(Story.EnemyOf(armies[1], place))
        Story.StartFight(place)
    end

    M28.Move(BasesIn(here))
    Losses.StartFight(armies)

    -- FAF destroys a unit its army isn't allowed to build. Most of what's placed here isn't.
    Game.IgnoreRestrictions(true)
    for i, army in ipairs(armies) do
        local brain = ArmyBrains[army]
        local at = Places.OfPlayer(here, i)
        SetArmyStart(brain.Name, at[1], at[2])
        Commander.GateIn(army, brain, Now.Players == 1)
        M28.TakeOver(brain, Commander.UnitOf(army))
        local placed = Base.Place(brain, Now.Act, stop, Places.OfOpponent(here, i))
        Relics.OnSector(army, brain)
        Tech.StartFight(army)
        if Now.Mode == 'campaign' then
            local help, count = Story.HelpOf(army, place)
            if help then
                Relics.PlaceUnits(brain, help, count)
            end
        end
        Log.Info('army ' .. army .. ' arrived with a base of ' .. placed .. ' units')
    end
    Sector.Start(Route.FightHere(), {
        Act = Now.Act, Here = here, Humans = armies, Strength = StrengthHere(table.getn(armies)), Toughness = 1 + Strength.toughness * (Grown() - 1), Difficulty = Now.Difficulty, Area = area,
        Name = place.name, Text = place.text, Settlements = Now.Mode ~= 'campaign',
    })
    Game.IgnoreRestrictions(false)
    Gate.Mark(here, armies)

    Now.Phase = 'sector'
    Now.Seconds = nil
    Now.Arrivals = Now.Arrivals + 1
    if Log.Debugging then
        import('/mods/requiem/modules/sim/Debug.lua').CheckLater(armies, area)
    end
end

local function Finish(phase, result)
    Log.Info('run ' .. phase .. ' at stop ' .. Route.Where() .. ' of act ' .. Now.Act .. ', seed ' .. Now.Seed)
    Now.Phase = phase
    Now.Result = result
    Now.Seconds = ResultSeconds
    -- An empty table takes the saved run away: it can't be continued.
    if not Now.Kept then
        Now.Saved = {}
    end
end

--- Shows one player something, and does what they chose once they're done with it. Only for those modes
--- that are played alone.
---@param screen table
local function Debrief(screen)
    Now.Phase = 'debrief'
    Now.Seconds = nil
    Screens.Show(First, screen)
end

local function Says(army, what)
    return Factions.Of(ArmyBrains[army]:GetFactionIndex()).says[what]
end

--- A player's vote on where to go, with the way to their supplies beside it, and to trading. The supplies
--- stay the same until the next stop.
---@param visit? table what's left of the supplies
local function RouteScreen(army, visit)
    visit = visit or Shop.NewVisit(army, 'supplies')
    local function Back()
        return RouteScreen(army, visit)
    end
    local buttons = {
        {
            Name = 'Buy supplies (' .. Wallet.Of(army) .. ' CC)',
            Open = function() return Shop.Supplies(army, Says(army, 'supplies'), visit, Back) end,
        },
    }
    if table.getn(Playing()) > 1 then
        table.insert(buttons, { Name = 'Trade', Open = function() return Trade.Screen(army, Playing(), Back) end })
    end
    local screen = Route.Screen(army, Says(army, 'route'), buttons)
    screen.Again = Back
    return screen
end

--- The act is over, and the run goes on on another map.
---@param map string
local function GoOnTo(map)
    Now.Saved = Save.Pack(Now, Team, true, map)
    Now.Kept = true
    Now.NextMap = map
    Finish('won', (Now.Mode == 'campaign' and 'Chapter ' or 'Act ') .. Now.Act .. ' is done, and your run is saved. It goes on on '
        .. MapData.TitleOf(map) .. '. The lobby is ready for it: just launch.')
end

--- There's another act after this one. Which map it's on may be for the players to say.
local function GoOn()
    local map = Atlas.Next(Now.Act + 1, Now.Mode == 'campaign')
    if map then
        return GoOnTo(map)
    end
    Now.Phase = 'vote'
    Now.Seconds = nil
    for _, army in ipairs(Playing()) do
        Screens.Show(army, Atlas.Screen(Now.Act + 1))
    end
end

--- How many acts the players have beaten in this run, with the one that's just over.
local function Beaten()
    return Now.Act - Now.From + 1
end

--- The run is over, and won.
local function Complete()
    Now.News = {}
    if Now.Difficulty == 'hard' and Beaten() >= BurdenData.LeastActs then
        for _, army in ipairs(Playing()) do
            Now.News[army] = Record.CarryMore(army, Burdens.Count())
        end
    end
    Finish('won', (Beaten() == 1 and 'You beat the act.' or 'You beat all ' .. Beaten() .. ' acts.') .. ' The run is complete.')
end

--- The boss is beaten.
local function EndAct()
    local army, last = First, Now.Act == Now.Acts
    if Now.Mode == 'campaign' then
        return Debrief(Story.AfterScreen(Now.Act, function(title)
            if last then
                return Finish('won', title .. '. The campaign is complete.')
            end
            GoOn()
        end))
    elseif Now.Mode == 'expedition' then
        local function GoHome()
            return Expedition.HomeScreen(army, Beaten(), function(kept)
                if last then
                    return Complete()
                end
                Finish('won', 'You came home after act ' .. Now.Act .. ', with ' .. kept .. (kept == 1 and ' thing' or ' things') .. ' for your vault.')
            end)
        end
        return Debrief(last and GoHome() or Expedition.CrossroadsScreen(Now.Act, Beaten(), GoHome, GoOn))
    end
    if last then
        return Complete()
    end
    GoOn()
end

--- Everyone votes on the next stop. The run is saved first.
local function OpenRoute()
    Bots.NextStop()
    if Route.AtEnd() then
        return EndAct()
    end
    Now.Saved = Save.Pack(Now, Team, false)
    Now.Phase = 'route'
    for _, army in ipairs(Playing()) do
        Screens.Show(army, RouteScreen(army))
    end
end

--- Goes to the stop the route is at: to a fight through the gate, to anything else right here.
local function StartStop()
    local kind = Route.KindHere()
    if Route.FightHere() then
        Now.Phase = 'gate'
        Now.Seconds = GateSeconds
        Now.Next = Places.AreaFor(Route.PartHere(), Now.Players)
        Gate.Open(Now.Next)
        return
    end
    Now.Phase = 'stop'
    local armies = Playing()
    local event = kind == 'event' and (Route.PlaceHere().event or Events.Roll())
    for _, army in ipairs(armies) do
        if kind == 'merchant' then
            Screens.Show(army, Shop.Screen(army, Says(army, 'merchant'), armies))
        elseif kind == 'workshop' then
            Screens.Show(army, Workshop.Screen(army, Says(army, 'workshop')))
        else
            Screens.Show(army, Events.Screen(army, event))
        end
    end
end

--- Pays what a won fight is worth, and offers the rewards. Dead players get neither.
---@param survivors number[]
---@param news table<number, string> what else a player has to be told
local function PayAll(survivors, news)
    local pays = RouteData.Pays[Route.KindHere()]
    local bonus = Sector.BonusDone()
    for _, army in ipairs(survivors) do
        local earned = Wallet.Earn(army, math.floor((pays.coins + (bonus and pays.bonus or 0)) * Burdens.Of('pay', 1)))
        local notes = { 'You earned ' .. earned .. ' Coalition Coins' .. (bonus and pays.bonus > 0 and ', bonus goal included.' or '.') }
        if bonus and pays.fragment then
            table.insert(notes, 'RAS fragment ' .. Commander.GiveRasFragment(army) .. ' of ' .. Commander.FragmentsNeeded() .. '.')
        end
        if news[army] then
            table.insert(notes, news[army])
        end
        local screen = Rewards.Screen(army, pays.rewards, table.concat(notes, ' '))
        if screen then
            Screens.Show(army, screen)
        end
    end
end

--- The last commander is dead.
local function Lose()
    local reached = 'You reached stop ' .. Route.Where() .. ' of act ' .. Now.Act .. '.'
    if Now.Mode == 'campaign' then
        return Debrief(Story.RetryScreen(function() GoTo(Route.Where()) end, function()
            Now.Kept = true
            Finish('lost', 'Your progress is saved.')
        end))
    elseif Now.Mode == 'expedition' then
        return Debrief(Expedition.WreckScreen(First, function() Finish('lost', reached) end))
    end
    Finish('lost', reached)
end

--- The goal is done or lost, or everyone is dead.
---@param outcome 'won' | 'failed' | 'lost'
function EndSector(outcome)
    if Now.Phase ~= 'sector' then
        return
    end
    if outcome == 'lost' then
        return Lose()
    end
    Log.Info('fight ' .. outcome)
    local survivors = SurvivorsOf(Playing())
    for _, army in ipairs(survivors) do
        -- What the enemy leaves behind, like a commander's explosion, can't take the win away.
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    Enemies.KillAll()
    Now.Phase = 'stop'
    if outcome == 'won' then
        local news = {}
        -- Whoever fell was there too.
        for _, army in ipairs(Playing()) do
            news[army] = Record.Serve(army, Route.KindHere())
        end
        PayAll(survivors, news)
        Story.AfterFight()
    end
    for _, army in ipairs(Playing()) do
        if not Commander.IsAlive(army) then
            Screens.Show(army, Deaths.Screen(army, Now.Difficulty, Says(army, 'fallen')))
        end
    end
end

--- A player calls in the airlift their relic gives them.
---@param army number
---@param at any where to: a position from the player's interface
---@return boolean called
function CallAirlift(army, at)
    if not Now or Now.Phase ~= 'sector' or not Commander.IsAlive(army) or type(at) ~= 'table' then
        return false
    end
    local x, z, area = at[1], at[3], Now.Area
    -- What the interface has for no place at all isn't equal to itself.
    if type(x) ~= 'number' or type(z) ~= 'number' or x ~= x or z ~= z then
        return false
    end
    local place = {
        math.max(area.x0 + LandingFromEdge, math.min(area.x1 - LandingFromEdge, x)),
        math.max(area.y0 + LandingFromEdge, math.min(area.y1 - LandingFromEdge, z)),
    }
    for i, playing in ipairs(Playing()) do
        if playing == army then
            -- As when players arrive: they may not be allowed to build what comes.
            Game.IgnoreRestrictions(true)
            local called = Relics.CallAirlift(army, ArmyBrains[army], area, place, Places.OfOpponent(Route.PartHere(), i))
            Game.IgnoreRestrictions(false)
            return called
        end
    end
    return false
end

--- Leaves for the fight at a stop, whatever is going on. A stop without one can't be gone to like this.
---@param stop number
---@param place number
function GoTo(stop, place)
    Route.GoTo(stop, place)
    if not Route.FightHere() then
        return StartStop()
    end
    Screens.CloseAll()
    Leave()
    -- Not in the same tick: new buildings would touch old ones that are only half gone.
    Now.Phase = 'moving'
    Now.Seconds = nil
end

local Phases = {}

function Phases.waiting()
    Now.Seconds = Now.Seconds - 1
    if Now.Seconds <= 0 then
        Refuse('No saved run arrived.')
    end
end

function Phases.sector()
    if table.getn(SurvivorsOf(Playing())) == 0 then
        return EndSector('lost')
    end
    local outcome = Sector.Update()
    if Now.Mode == 'campaign' then
        Story.DuringFight(Sector.State().Seconds, Goals.HealthLeft(Sector.State()))
    end
    if outcome then
        EndSector(outcome)
    end
end

function Phases.stop()
    if Screens.AllDone(Playing()) then
        OpenRoute()
    end
end

function Phases.route()
    if Screens.AllDone(Playing()) then
        Route.Decide(Playing())
        StartStop()
    end
end

function Phases.gate()
    Now.Seconds = Now.Seconds - 1
    if Now.Seconds <= 0 then
        GoTo(Route.Where())
    end
end

function Phases.moving()
    Arrive()
end

function Phases.vote()
    if Screens.AllDone(Playing()) then
        GoOnTo(Atlas.Decide(Now.Act + 1, Playing()))
    end
end

-- What's on the player's screen does the rest.
function Phases.debrief()
end

local function ShowResult()
    Now.Seconds = Now.Seconds - 1
    if Now.Seconds > 0 then
        return
    end
    local result = Now.Phase
    Now.Phase = 'over'
    local victory = import('/lua/sim/victorycondition/victoryconditionsingleton.lua').GetSingleton()
    for _, army in ipairs(Playing()) do
        if result == 'won' then
            victory:VictoryForArmy(ArmyBrains[army])
        else
            victory:DefeatForArmy(ArmyBrains[army])
        end
    end
    victory:EndGame()
end

Phases.won = ShowResult
Phases.lost = ShowResult
Phases.refused = ShowResult

--- What the bots do in this second.
local function RunBots()
    for _, army in ipairs(Playing()) do
        if Bots.IsBot(ArmyBrains[army]) then
            Bots.AnswerAll(army)
            if Now.Phase == 'sector' and Commander.IsAlive(army) then
                if M28.Plays(ArmyBrains[army]) then
                    Bots.Press(army, Sector.State())
                else
                    Bots.Play(army, Sector.State(), Now.Act)
                end
                if Relics.AirliftOf(army) == 0 then
                    CallAirlift(army, Bots.WantsAirliftAt(army, Sector.State()))
                end
            end
        end
    end
end

--- One second of the run.
function Update()
    RunBots()
    Phases[Now.Phase]()
    if Now.Phase == 'sector' then
        Losses.Update()
        for _, army in ipairs(Playing()) do
            Relics.Update(army, ArmyBrains[army])
            Tech.Update(army, ArmyBrains[army])
        end
    end
    Story.Update()
    SyncRun()
end

local function Loop(run)
    local failures = 0
    while Now == run and Now.Phase ~= 'over' do
        -- One tick more than a second has: the game counts the tick it is called in.
        WaitTicks(11)
        failures = Log.Guard('a second of the run failed', Update) and 0 or failures + 1
        if failures == MostFailures then
            Log.Error('giving up after ' .. failures .. ' failures in a row')
            return
        end
    end
end

---@return table the run's own state, for debugging
function State()
    return Now
end

---@return number[]
function Players()
    return Team
end

--- A seed from a player's interface, which can use the clock. The sim can't, and an engine may give
--- every game played alone the same random numbers. The first one that arrives counts, if it's before
--- the first wave.
---@param seed any
function SetSeed(seed)
    if not Now or Now.Seeded or type(seed) ~= 'number' or seed < 1 or seed > 30000 or seed ~= math.floor(seed) then
        return
    end
    Now.Seeded = true
    if Now.Phase == 'starting' then
        Now.Seed = seed
        Random.Seed(seed)
        Log.Info('seed ' .. seed)
    end
end

--- The run can't be played here.
function Refuse(problem)
    Log.Info('refused: ' .. problem)
    Now.Phase = 'refused'
    Now.Result = problem
    Now.Seconds = ResultSeconds
end

--- Everyone with nothing: the start of a new run, and what a saved one is put into.
---@param length number how many stops an act has
---@param acts number how many acts there are
local function Clean(length, acts)
    Now.Acts = acts
    Burdens.StartRun()
    Expedition.StartRun()
    Story.StartRun({})
    Route.StartRun(length, acts, Now.Mode == 'campaign')
    Commander.StartRun(Route.FragmentsForRas())
    Screens.StartRun()
    Events.StartRun()
    Tech.StartAct(Now.Act)
    for _, army in ipairs(Team) do
        local unitId = import('/lua/factions.lua').Factions[ArmyBrains[army]:GetFactionIndex()].InitialUnit
        Commander.Enlist(army, unitId, __blueprints[unitId].Enhancements)
        Tech.Reset(army)
        Relics.Reset(army)
        Modules.Reset(army)
        Wallet.Set(army, 0)
    end
end

--- Everything that comes before the first fight of an act: who goes or in the campaign, why, and a relic.
---@param new boolean the run starts here, and isn't going on from the act before
local function OpenMuster(new)
    Route.StartAct(Now.Act, Places.PartsFor(Now.Players))
    -- Something to look at meanwhile: where the first fight will be.
    Now.Area = Places.AreaFor(Route.PartHere(), Now.Players)
    Gate.Close(Now.Area)
    M28.Move(BasesIn(Route.PartHere()))
    Now.Phase = 'muster'
    Now.Seconds = nil
    if Now.Mode == 'campaign' and new then
        for _, army in ipairs(Team) do
            Story.GiveKit(army, Now.Act)
        end
        Now.Saved = Save.Pack({ Act = Now.Act - 1, From = Now.From, Mode = Now.Mode, Difficulty = Now.Difficulty }, Team, true)
    end
    for _, army in ipairs(Playing()) do
        local screen
        if Now.Mode == 'campaign' then
            screen = army == First and Story.BriefingScreen(Now.Act) or nil
        elseif new then
            screen = Muster.Screen(army, Says(army, 'muster'), {
                Expedition = Now.Mode == 'expedition' and army == First, First = army == First, Hard = Now.Difficulty == 'hard',
            })
        end
        screen = Muster.WithRelic(army, Now.Act, screen)
        if screen then
            Screens.Show(army, screen)
        end
    end
end

--- A saved run, from the interface of the player in the first slot.
---@param army number who sent it
---@param saved any
function Continue(army, saved)
    if not Now or Now.Phase ~= 'waiting' or army ~= First then
        return
    end
    local length, acts = Save.ShapeOf(saved)
    if not length or saved.Mode ~= Now.Mode then
        return Refuse('There is no saved ' .. (Now.Mode == 'roguelike' and 'run' or Now.Mode) .. ', or it is from another version of the mod.')
    end
    Now.Difficulty = saved.Difficulty
    Now.From = saved.From
    Clean(length, acts)
    local problem = Save.Unpack(Now.Act, Team, saved)
    if problem then
        return Refuse(problem)
    end
    Log.Info('continuing a saved run in act ' .. Now.Act)
    if saved.Route then
        OpenRoute()
    else
        OpenMuster(false)
    end
end

--- Takes a player's record, whenever it arrives.
function TakeRecord(army, record)
    if Now then
        Record.Load(army, record)
    end
end

function Phases.starting()
    Now.Seconds = Now.Seconds - 1
    if Record.AllHere(Playing()) or Now.Seconds <= 0 then
        OpenMuster(true)
    end
end

function Phases.muster()
    if Screens.AllDone(Playing()) then
        Arrive()
    end
end

--- Starts the run a Requiem map describes in its scenario file. With a `seed` there too, every run
--- is the same one, which is for debugging.
---@param info { act: number, map: string?, seed?: number }
function Start(info)
    local options = ScenarioInfo.Options
    local length = tonumber(options.RequiemLength)
    if not RouteData.Routes[length or 0] then
        length = RouteData.DefaultLength
    end
    -- A new run can be started on any act's map, to try it. Its last act is never before that.
    local acts = math.max(info.act, math.min(RouteData.MostActs, tonumber(options.RequiemActs) or RouteData.DefaultActs))
    local mode = Modes[options.RequiemMode] and options.RequiemMode or 'roguelike'
    if mode == 'campaign' then
        acts = Story.CountChapters()
    end
    Log.SetDebugging(options.RequiemDebug == 'on')
    Now = {
        Mode = mode,
        Act = info.act,
        From = info.act,
        Acts = acts,
        Seed = info.seed or GameRandom(1, 30000),
        Seeded = info.seed ~= nil,
        Phase = 'starting',
        Seconds = RecordSeconds,
        Arrivals = 0,
        Difficulty = Strength.difficulty[options.RequiemDifficulty] and options.RequiemDifficulty or 'normal',
    }
    Random.Seed(Now.Seed)
    Atlas.StartRun(info.map, info.act, options.RequiemMaps)
    Team = {}
    First = nil
    local people = 0
    for army, brain in ipairs(ArmyBrains) do
        if brain.BrainType == 'Human' then
            First = First or army
            people = people + 1
        end
        if brain.BrainType == 'Human' or Bots.IsBot(brain) then
            table.insert(Team, army)
        end
    end
    Now.Players = table.getn(Team)
    Record.StartRun(Team)
    Bots.StartRun()
    Log.Info(Now.Mode .. ', act ' .. Now.Act .. ' starts with ' .. people .. ' player(s) and ' .. Now.Players - people .. ' bot(s), ' .. Now.Difficulty .. ', seed ' .. Now.Seed
        .. (Log.Debugging and ', debugging on' or ''))
    if not First then
        return
    end
    for _, army in ipairs(Team) do
        if Bots.IsBot(ArmyBrains[army]) then
            Record.Load(army, Bots.Veteran)
        end
    end
    if not Places.AreHere() then
        Log.Error('this map is from another version of the mod')
        ForkThread(function()
            WaitSeconds(5)
            PrintText('This map is from another version of Requiem. Leave, and pick the one that came with this version.', 24, 'ffffcc33', 30, 'center')
        end)
        return
    end
    local opponents = Enemies.StartRun()
    if opponents < table.getn(Team) then
        Log.Error('this map has ' .. opponents .. ' opponents for ' .. table.getn(Team) .. ' players and bots')
        return
    end
    for _, army in ipairs(Team) do
        for _, other in ipairs(Team) do
            if army < other then
                SetAlliance(army, other, 'Ally')
            end
        end
    end
    if Enemies.FightOnlyNamed(options.RequiemEnemy) then
        Log.Info('every opponent is ' .. options.RequiemEnemy)
    end
    Civilians.StartRun(options.RequiemCivilians)
    Airlift.StartRun()
    local continues = options.RequiemRun == 'continue'
    local deposits = Places.MakeDeposits(Places.PartsFor(Now.Players), Now.Players)
    Log.Debug('made ' .. deposits .. ' deposits')
    Clean(length, acts)
    if mode ~= 'roguelike' and people > 1 then
        Refuse((mode == 'campaign' and 'The campaign' or 'An expedition') .. ' is for one player, and bots if you like. Choose the roguelike to play together.')
    elseif mode == 'campaign' and not Atlas.IsFirstSeries() then
        Refuse('The campaign is on the maps of ' .. MapData.Series[1].name .. '. Start it on ' .. MapData.Maps[MapData.OfAct(info.act)[1]].name .. '.')
    elseif continues then
        Now.Phase = 'waiting'
        Now.Seconds = SaveSeconds
    end
    SyncRun()
    ForkThread(Loop, Now)
end
