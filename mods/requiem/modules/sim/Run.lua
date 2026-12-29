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
--   debrief    a player on their own has something on their screen once an act is over, or the commander is dead
--   won, lost  the result is on screen, then the score screen
--   refused    a saved run can't be continued here

local Base = import('/mods/requiem/modules/sim/Base.lua')
local BurdenData = import('/mods/requiem/data/burdens.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Deaths = import('/mods/requiem/modules/sim/Deaths.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Events = import('/mods/requiem/modules/sim/Events.lua')
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local Factions = import('/mods/requiem/data/factions.lua')
local Game = import('/lua/game.lua')
local Gate = import('/mods/requiem/modules/sim/Gate.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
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
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')
local Workshop = import('/mods/requiem/modules/sim/Workshop.lua')

-- Long enough to fly over where the gate leads (modules/ui/Camera.lua).
local GateSeconds = 5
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
--   Saved          the run as it was last saved, once: the interface keeps it
--   Area, Next     the part of the map that's played on, and the one that a gate is opening to
--   Players        how many there were at the start, which is what the map is laid out for
local Now

-- The players' armies, in order.
local Humans = {}

local function Playing()
    local armies = {}
    for _, army in ipairs(Humans) do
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
    for _, army in ipairs(Humans) do
        local owned = {}
        for _, owner in ipairs({ Tech, Relics, Modules }) do
            for _, id in ipairs(owner.OwnedBy(army)) do
                table.insert(owned, owner.Find(id).name .. (owner.IsImproved(army, id) and '+' or ''))
            end
        end
        for _, upgrade in ipairs(Commander.Pack(army).Blueprints) do
            table.insert(owned, Commander.NameOf(army, upgrade) .. ' (blueprint)')
        end
        players[army] = {
            Screen = Screens.Describe(army),
            Owned = owned,
            Coins = Wallet.Of(army),
            Fragments = Commander.Pack(army).Fragments,
            Locked = Commander.Locked(army),
            Fallen = Commander.HasFallen(army),
            Arrival = Gate.ArrivalOf(army),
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
        First = Humans[1],
        Players = players,
        Saved = Now.Saved or before and before.Saved or nil,
        Debug = Log.Debugging and { Lines = Log.Recent, Errors = Log.Errors, Enemies = Enemies.CountAlive() } or nil,
    }
    Now.Saved = nil
end

--- Takes everything the players and enemies have off the map. `Destroy` and not `Kill`, or the
--- commanders would explode.
local function Leave()
    Sector.Finish()
    Gate.Clear()
    for _, army in ipairs(Humans) do
        Commander.Remember(army)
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

--- How strong the enemy is here.
---@param players number
---@return number
local function StrengthHere(players)
    local story = Now.Mode == 'campaign' and Story.Settle(Route.PlaceHere().strength) or 1
    local stop, stops = Route.Where(), table.getn(Route.StopsHere())
    local together = (1 + Strength.perPlayer * (players - 1)) / players
    local grown = (Strength.act + Strength.longer * (stops - RouteData.DefaultLength)) * (stop - 1) / (stops - 1)
    return Strength.difficulty[Now.Difficulty] * Strength.kinds[Route.KindHere()] * (1 + grown)
        * together * (1 + Events.TakePressure() / players) * Burdens.Of('strength', 1) * Expedition.Strength() * story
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

    -- FAF destroys a unit its army isn't allowed to build. Most of what's placed here isn't.
    Game.IgnoreRestrictions(true)
    for i, army in ipairs(armies) do
        local brain = ArmyBrains[army]
        local at = Places.OfPlayer(here, i)
        SetArmyStart(brain.Name, at[1], at[2])
        Commander.GateIn(army, brain)
        local placed = Base.Place(brain, Now.Act, stop)
        Relics.OnSector(army, brain)
        if Now.Mode == 'campaign' then
            local help, count = Story.HelpOf(army, place)
            if help then
                Relics.PlaceUnits(brain, help, count)
            end
        end
        Log.Info('army ' .. army .. ' arrived with a base of ' .. placed .. ' units')
    end
    Sector.Start(Route.FightHere(), {
        Act = Now.Act, Here = here, Humans = armies, Strength = StrengthHere(table.getn(armies)), Area = area,
        Name = place.name, Text = place.text,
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
    Screens.Show(Humans[1], screen)
end

local function Says(army, what)
    return Factions.Of(ArmyBrains[army]:GetFactionIndex()).says[what]
end

--- A player's vote on where to go, with the way to their supplies beside it. Those stay the same until
--- the next stop.
---@param visit? table what's left of the supplies
local function RouteScreen(army, visit)
    visit = visit or Shop.NewVisit(army, 'supplies')
    return Route.Screen(army, Says(army, 'route'), {
        {
            Name = 'Buy supplies (' .. Wallet.Of(army) .. ' CC)',
            Open = function()
                return Shop.Supplies(army, Says(army, 'supplies'), visit, function() return RouteScreen(army, visit) end)
            end,
        },
    })
end

--- The act is over and there's another one after it, on a map of its own.
local function GoOn()
    Now.Saved = Save.Pack(Now, Humans, true)
    Now.Kept = true
    Finish('won', (Now.Mode == 'campaign' and 'Chapter ' or 'Act ') .. Now.Act .. " is done, and your run is saved. Start act " .. Now.Act + 1 .. "'s map, and choose Continue in the lobby's options.")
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
    local army, last = Humans[1], Now.Act == Now.Acts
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
    if Route.AtEnd() then
        return EndAct()
    end
    Now.Saved = Save.Pack(Now, Humans, false)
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
        return Debrief(Expedition.WreckScreen(Humans[1], function() Finish('lost', reached) end))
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

--- One second of the run.
function Update()
    Phases[Now.Phase]()
    if Now.Phase == 'sector' then
        for _, army in ipairs(Playing()) do
            Relics.Update(army, ArmyBrains[army])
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
    return Humans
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
    for _, army in ipairs(Humans) do
        local unitId = import('/lua/factions.lua').Factions[ArmyBrains[army]:GetFactionIndex()].InitialUnit
        Commander.Enlist(army, unitId, __blueprints[unitId].Enhancements)
        Tech.Reset(army)
        Relics.Reset(army)
        Modules.Reset(army)
        Wallet.Set(army, 0)
    end
end

--- Everything that comes before the first fight of an act: who goes, or in the campaign, why.
---@param new boolean the run starts here, and isn't going on from the act before
local function OpenMuster(new)
    Route.StartAct(Now.Act)
    -- Something to look at meanwhile: where the first fight will be.
    Now.Area = Places.AreaFor(Route.PartHere(), Now.Players)
    Gate.Close(Now.Area)
    Now.Phase = 'muster'
    Now.Seconds = nil
    if Now.Mode == 'campaign' then
        if new then
            Story.GiveKit(Humans[1], Now.Act)
            Now.Saved = Save.Pack({ Act = Now.Act - 1, From = Now.From, Mode = Now.Mode, Difficulty = Now.Difficulty }, Humans, true)
        end
        return Screens.Show(Humans[1], Story.BriefingScreen(Now.Act))
    end
    for _, army in ipairs(Playing()) do
        local screen = Muster.Screen(army, Says(army, 'muster'), {
            Expedition = Now.Mode == 'expedition', First = army == Humans[1], Hard = Now.Difficulty == 'hard',
        })
        if screen then
            Screens.Show(army, screen)
        end
    end
end

--- A saved run, from the interface of the player in the first slot.
---@param army number who sent it
---@param saved any
function Continue(army, saved)
    if not Now or Now.Phase ~= 'waiting' or army ~= Humans[1] then
        return
    end
    local length, acts = Save.ShapeOf(saved)
    if not length or saved.Mode ~= Now.Mode then
        return Refuse('There is no saved ' .. (Now.Mode == 'roguelike' and 'run' or Now.Mode) .. ', or it is from another version of the mod.')
    end
    Now.Difficulty = saved.Difficulty
    Now.From = saved.From
    Clean(length, acts)
    local problem = Save.Unpack(Now.Act, Humans, saved)
    if problem then
        return Refuse(problem)
    end
    Log.Info('continuing a saved run in act ' .. Now.Act)
    if saved.Route then
        OpenRoute()
    elseif Now.Mode == 'campaign' then
        OpenMuster(false)
    else
        Route.StartAct(Now.Act)
        Now.Phase = 'moving'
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
---@param info { act: number, seed?: number }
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
    Humans = {}
    for army, brain in ipairs(ArmyBrains) do
        if brain.BrainType == 'Human' then
            table.insert(Humans, army)
        end
    end
    Now.Players = table.getn(Humans)
    Record.StartRun(Humans)
    Log.Info(Now.Mode .. ', act ' .. Now.Act .. ' starts with ' .. Now.Players .. ' player(s), ' .. Now.Difficulty .. ', seed ' .. Now.Seed
        .. (Log.Debugging and ', debugging on' or ''))
    if table.getn(Humans) == 0 then
        return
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
    if opponents < table.getn(Humans) then
        Log.Error('this map has ' .. opponents .. ' opponents for ' .. table.getn(Humans) .. ' players')
        return
    end
    for _, army in ipairs(Humans) do
        for _, other in ipairs(Humans) do
            if army < other then
                SetAlliance(army, other, 'Ally')
            end
        end
    end
    if Enemies.FightOnlyNamed(options.RequiemEnemy) then
        Log.Info('every opponent is ' .. options.RequiemEnemy)
    end
    -- A saved run can have acts of any length, and it isn't here yet.
    local continues = options.RequiemRun == 'continue'
    local stops = mode == 'campaign' and RouteData.StopsOf(length, Now.Act) or not continues and RouteData.StopsOf(length) or nil
    local deposits = Places.MakeDeposits(Route.Parts(stops), Now.Players)
    Log.Debug('made ' .. deposits .. ' deposits')
    Clean(length, acts)
    if mode ~= 'roguelike' and Now.Players > 1 then
        Refuse((mode == 'campaign' and 'The campaign' or 'An expedition') .. ' is for one player. Choose the roguelike to play together.')
    elseif continues then
        Now.Phase = 'waiting'
        Now.Seconds = SaveSeconds
    end
    SyncRun()
    ForkThread(Loop, Now)
end
