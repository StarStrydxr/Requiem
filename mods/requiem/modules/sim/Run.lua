-- The run: where the players are in it, and what happens from stop to stop.
--
-- It's a state machine that one thread moves on once a second. Nothing in it waits, so an error in
-- one step is caught and logged, and the next second carries on.
--
--   waiting    for a saved run from the first player's interface
--   sector     a fight, until its goal is done or the last commander dies
--   stop       everyone has something on their screen: rewards, the merchant, a workshop or an event
--   route      everyone votes on where to go next
--   gate       a short countdown to leaving
--   moving     the second between two sectors, with nothing on the map
--   won, lost  the result is on screen, then the score screen
--   refused    a saved run can't be continued here

local Base = import('/mods/requiem/modules/sim/Base.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Deaths = import('/mods/requiem/modules/sim/Deaths.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Events = import('/mods/requiem/modules/sim/Events.lua')
local Game = import('/lua/game.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
-- The game's own, which gives every player's game the same number. It only picks the run's seed.
local GameRandom = Random
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Rewards = import('/mods/requiem/modules/sim/Rewards.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Pays = import('/mods/requiem/data/route.lua').Pays
local Save = import('/mods/requiem/modules/sim/Save.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Shop = import('/mods/requiem/modules/sim/Shop.lua')
local Strength = import('/mods/requiem/data/opponents.lua').Strength
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')
local Workshop = import('/mods/requiem/modules/sim/Workshop.lua')

local Acts = 3
local GateSeconds = 4
local ResultSeconds = 12

-- How long a saved run may take to arrive.
local SaveSeconds = 15

-- After this many failed seconds in a row, something is broken for good.
local MostFailures = 10

-- The run:
--   Act            which map this is
--   Phase          one of the above
--   Seconds        how long the phase still takes, if it's timed
--   Arrivals       how many sectors were entered, for the interface to know when one was
--   Seed, Seeded   what the random numbers come from, and whether that's final
--   Difficulty     easy, normal or hard
--   Result         what the players are told at the end
--   Saved          the run as it was last saved, once: the interface keeps it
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

--- Sends the interface what it shows (modules/ui/Main.lua).
function SyncRun()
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
            Rq = Wallet.Of(army),
            Fragments = Commander.Pack(army).Fragments,
            Locked = Commander.Locked(army),
            Fallen = Commander.HasFallen(army),
        }
    end
    Sync.Requiem = {
        Act = Now.Act,
        LastAct = Now.Act == Acts,
        Phase = Now.Phase,
        Seconds = Now.Seconds,
        Fight = Now.Phase ~= 'waiting' and Now.Phase ~= 'refused' and Sector.Describe() or nil,
        Route = Route.Describe(Playing()),
        Kind = Route.KindHere(),
        Arrivals = Now.Arrivals,
        Result = Now.Result,
        First = Humans[1],
        Players = players,
        Saved = Now.Saved,
        Debug = Log.Debugging and { Lines = Log.Recent, Errors = Log.Errors, Enemies = Enemies.CountAlive() } or nil,
    }
    Now.Saved = nil
end

--- Takes everything the players and enemies have off the map. `Destroy` and not `Kill`, or the
--- commanders would explode.
local function Leave()
    Sector.Finish()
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
    local stop = Route.Where()
    local together = (1 + Strength.perPlayer * (players - 1)) / players
    return Strength.difficulty[Now.Difficulty] * Strength.kinds[Route.KindHere()] * (1 + Strength.stop * (stop - 1))
        * together * (1 + Events.TakePressure() / players)
end

--- Brings the players into the fight here: the area, the commanders, their bases, and the goal.
local function Arrive()
    local armies = Playing()
    local stop = Route.Where()
    local number = Route.SectorHere()
    local area = Places.AreaFor(number, table.getn(armies))
    ScenarioFramework.SetPlayableArea({ x0 = area.x0, y0 = area.y0, x1 = area.x1, y1 = area.y1 }, false)

    -- FAF destroys a unit its army isn't allowed to build. Most of what's placed here isn't.
    Game.IgnoreRestrictions(true)
    for i, army in ipairs(armies) do
        local brain = ArmyBrains[army]
        local at = Places.OfPlayer(number, i)
        SetArmyStart(brain.Name, at[1], at[2])
        Commander.GateIn(army, brain)
        local placed = Base.Place(brain, Now.Act, stop)
        Relics.OnSector(army, brain)
        Log.Info('army ' .. army .. ' arrived with a base of ' .. placed .. ' units')
    end
    Sector.Start(Route.FightHere(), {
        Act = Now.Act, Sector = number, Humans = armies, Strength = StrengthHere(table.getn(armies)), Area = area,
    })
    Game.IgnoreRestrictions(false)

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
    if phase == 'lost' or Now.Act == Acts then
        Now.Saved = {}
    end
end

--- Everyone votes on the next stop. The run is saved first.
local function OpenRoute()
    if Route.AtEnd() then
        if Now.Act == Acts then
            return Finish('won', 'You beat all three acts. The run is complete.')
        end
        Now.Saved = Save.Pack(Now.Act, Humans, true)
        return Finish('won', 'Act ' .. Now.Act .. " is done, and your run is saved. Start act " .. Now.Act + 1 .. "'s map, and choose Continue in the lobby's options.")
    end
    Now.Saved = Save.Pack(Now.Act, Humans, false)
    Now.Phase = 'route'
    for _, army in ipairs(Playing()) do
        Screens.Show(army, Route.Screen(army, function() end))
    end
end

--- Goes to the stop the route is at: to a fight through the gate, to anything else right here.
local function StartStop()
    local kind = Route.KindHere()
    if Route.FightHere() then
        Now.Phase = 'gate'
        Now.Seconds = GateSeconds
        return
    end
    Now.Phase = 'stop'
    local armies = Playing()
    local event = kind == 'event' and Events.Roll()
    for _, army in ipairs(armies) do
        if kind == 'merchant' then
            Screens.Show(army, Shop.Screen(army, armies))
        elseif kind == 'workshop' then
            Screens.Show(army, Workshop.Screen(army))
        else
            Screens.Show(army, Events.Screen(army, event))
        end
    end
end

--- Pays what a won fight is worth, and offers the rewards. Dead players get neither.
local function PayAll(survivors)
    local pays = Pays[Route.KindHere()]
    local bonus = Sector.BonusDone()
    for _, army in ipairs(survivors) do
        local notes = { 'You earned ' .. Wallet.Earn(army, pays.rq + (bonus and pays.bonus or 0)) .. ' RQ' .. (bonus and pays.bonus > 0 and ', bonus goal included.' or '.') }
        if bonus and pays.fragment then
            table.insert(notes, 'RAS fragment ' .. Commander.GiveRasFragment(army) .. ' of 3.')
        end
        local screen = Rewards.Screen(army, pays.rewards, table.concat(notes, ' '))
        if screen then
            Screens.Show(army, screen)
        end
    end
end

--- The goal is done or lost, or everyone is dead.
---@param outcome 'won' | 'failed' | 'lost'
function EndSector(outcome)
    if Now.Phase ~= 'sector' then
        return
    end
    if outcome == 'lost' then
        return Finish('lost', 'You reached stop ' .. Route.Where() .. ' of act ' .. Now.Act .. '.')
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
        PayAll(survivors)
    end
    for _, army in ipairs(Playing()) do
        if not Commander.IsAlive(army) then
            Screens.Show(army, Deaths.Screen(army, Now.Difficulty))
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
    SyncRun()
end

local function Loop()
    local failures = 0
    while Now.Phase ~= 'over' do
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

function Refuse(problem)
    Log.Info('the saved run is refused: ' .. problem)
    Now.Phase = 'refused'
    Now.Result = problem
    Now.Seconds = ResultSeconds
end

--- Everyone with nothing: the start of a new run, and what a saved one is put into.
local function Clean()
    Commander.StartRun()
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

--- A saved run, from the interface of the player in the first slot.
---@param army number who sent it
---@param saved any
function Continue(army, saved)
    if not Now or Now.Phase ~= 'waiting' or army ~= Humans[1] then
        return
    end
    Clean()
    local problem = Save.Unpack(Now.Act, Humans, saved)
    if problem then
        return Refuse(problem)
    end
    Log.Info('continuing a saved run in act ' .. Now.Act)
    if saved.Route then
        OpenRoute()
    else
        Route.StartAct(Now.Act)
        Now.Phase = 'moving'
    end
end

--- One second in, once a seed has had time to arrive.
function Phases.starting()
    Route.StartAct(Now.Act)
    Arrive()
end

--- Starts the run a Requiem map describes in its scenario file. With a `seed` there too, every run
--- is the same one, which is for debugging.
---@param info { act: number, seed?: number }
function Start(info)
    local options = ScenarioInfo.Options
    Log.SetDebugging(options.RequiemDebug == 'on')
    Now = {
        Act = info.act,
        Seed = info.seed or GameRandom(1, 30000),
        Seeded = info.seed ~= nil,
        Phase = 'starting',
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
    Log.Info('act ' .. Now.Act .. ' starts with ' .. table.getn(Humans) .. ' player(s), ' .. Now.Difficulty .. ', seed ' .. Now.Seed
        .. (Log.Debugging and ', debugging on' or ''))
    if table.getn(Humans) == 0 then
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
    Clean()
    if options.RequiemRun == 'continue' then
        Now.Phase = 'waiting'
        Now.Seconds = SaveSeconds
    end
    SyncRun()
    ForkThread(Loop)
end
