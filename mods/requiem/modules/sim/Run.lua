-- The run: which sector the players are in, and what happens between sectors.
--
-- It's a state machine that one thread moves on once a second. Nothing in it waits, so an error in
-- one step is caught and logged, and the next second carries on.
--
--   sector     being played, until its goal is done or the last commander dies
--   reward     every player picks
--   gate       a short countdown to leaving
--   moving     the second between two sectors, with nothing on the map
--   won, lost  the result is on screen, then the score screen

local Base = import('/mods/requiem/modules/sim/Base.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Game = import('/lua/game.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
-- The game's own, which gives every player's game the same number. It only picks the run's seed.
local GameRandom = Random
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Rewards = import('/mods/requiem/modules/sim/Rewards.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local GateSeconds = 4
local ResultSeconds = 8

-- After this many failed seconds in a row, something is broken for good.
local MostFailures = 10

-- Players gate in this far from each other.
local PlayerSpacing = 16

-- The run:
--   Act, Sector    where the players are
--   Phase          one of the above
--   Seconds        how long the phase still takes, if it's timed
--   Next           the sector to arrive in, while moving
--   Arrivals       how many sectors were entered, for the interface to know when one was
--   Seed, Seeded   what the random numbers come from, and whether that's final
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
        for _, id in ipairs(Tech.OwnedBy(army)) do
            table.insert(owned, Tech.Find(id).name)
        end
        for _, id in ipairs(Relics.OwnedBy(army)) do
            table.insert(owned, Relics.Find(id).name)
        end
        players[army] = {
            Offer = Now.Phase == 'reward' and Rewards.Describe(army) or nil,
            Owned = owned,
            Locked = Commander.Locked(army),
        }
    end
    Sync.Requiem = {
        Phase = Now.Phase,
        Seconds = Now.Seconds,
        Number = Now.Sector,
        Count = Sector.Count(),
        Sector = Sector.Describe(),
        Arrivals = Now.Arrivals,
        Players = players,
        Debug = Log.Debugging and { Lines = Log.Recent, Errors = Log.Errors, Enemies = Enemies.CountAlive() } or nil,
    }
end

--- Takes everything the players and enemies have off the map. `Destroy` and not `Kill`, or the
--- commanders would explode.
local function Leave()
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

--- Brings the players into a sector: the area, the commanders, their bases, and the goal.
---@param number number
local function Arrive(number)
    local sector = Sector.Get(number)
    local armies = Playing()
    Now.Sector = number
    ScenarioFramework.SetPlayableArea(Sector.AreaOf(sector, ScenarioInfo.size), false)

    -- FAF destroys a unit its army isn't allowed to build. Most of what's placed here isn't.
    Game.IgnoreRestrictions(true)
    for i, army in ipairs(armies) do
        local brain = ArmyBrains[army]
        local angle = 2 * math.pi * (i - 1) / table.getn(armies)
        local radius = table.getn(armies) > 1 and PlayerSpacing or 0
        SetArmyStart(brain.Name, sector.at[1] + radius * math.cos(angle), sector.at[2] + radius * math.sin(angle))
        Commander.GateIn(army, brain)
        local placed = Base.Place(brain, Now.Act, number)
        Relics.OnSector(army, brain)
        Log.Info('army ' .. army .. ' arrived with a base of ' .. placed .. ' units')
    end
    Sector.Start(number, ArmyBrains[armies[1]])
    Game.IgnoreRestrictions(false)

    Now.Phase = 'sector'
    Now.Seconds = nil
    Now.Arrivals = Now.Arrivals + 1
    if Log.Debugging then
        import('/mods/requiem/modules/sim/Debug.lua').CheckLater(armies, number)
    end
end

local function Finish(phase)
    Log.Info('run ' .. phase .. ' in sector ' .. Now.Sector .. ', seed ' .. Now.Seed)
    Now.Phase = phase
    Now.Seconds = ResultSeconds
end

--- The goal is done, or everyone is dead.
---@param outcome 'won' | 'lost'
function EndSector(outcome)
    if Now.Phase ~= 'sector' then
        return
    end
    if outcome == 'lost' then
        return Finish('lost')
    end
    Log.Info('sector ' .. Now.Sector .. ' won')
    local survivors = SurvivorsOf(Playing())
    for _, army in ipairs(survivors) do
        -- What the enemy leaves behind, like a commander's explosion, can't take the win away.
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    Enemies.KillAll()
    if Now.Sector == Sector.Count() then
        return Finish('won')
    end
    Now.Phase = 'reward'
    for _, army in ipairs(survivors) do
        Rewards.Offer(army, Sector.Get(Now.Sector).rewards)
    end
end

--- Leaves this sector for another, whatever is going on in it.
---@param number number
function GoTo(number)
    Rewards.Cancel()
    Leave()
    -- Not in the same tick: new buildings would touch old ones that are only half gone.
    Now.Phase = 'moving'
    Now.Seconds = nil
    Now.Next = number
end

local Phases = {}

function Phases.sector()
    local armies = Playing()
    if table.getn(SurvivorsOf(armies)) == 0 then
        return EndSector('lost')
    end
    local outcome = Sector.Update(armies)
    if outcome then
        EndSector(outcome)
    end
end

function Phases.reward()
    if Rewards.AllPicked(Playing()) then
        Now.Phase = 'gate'
        Now.Seconds = GateSeconds
    end
end

function Phases.gate()
    Now.Seconds = Now.Seconds - 1
    if Now.Seconds <= 0 then
        GoTo(Now.Sector + 1)
    end
end

function Phases.moving()
    Arrive(Now.Next)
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

--- One second of the run.
function Update()
    Phases[Now.Phase]()
    if Now.Phase == 'sector' or Now.Phase == 'reward' then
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
--- anything has been rolled.
---@param seed any
function SetSeed(seed)
    if not Now or Now.Seeded or type(seed) ~= 'number' or seed < 1 or seed > 30000 or seed ~= math.floor(seed) then
        return
    end
    Now.Seeded = true
    if Now.Sector == 1 and Sector.State().Wave == 0 then
        Now.Seed = seed
        Random.Seed(seed)
        Log.Info('seed ' .. seed)
    end
end

--- Starts the run a Requiem map describes in its scenario file. With a `seed` there too, every run
--- is the same one, which is for debugging.
---@param info { act: number, seed?: number }
function Start(info)
    Log.SetDebugging(ScenarioInfo.Options.RequiemDebug == 'on')
    Now = { Act = info.act, Seed = info.seed or GameRandom(1, 30000), Seeded = info.seed ~= nil, Phase = 'starting', Sector = 0, Arrivals = 0 }
    Random.Seed(Now.Seed)
    Humans = {}
    for army, brain in ipairs(ArmyBrains) do
        if brain.BrainType == 'Human' then
            table.insert(Humans, army)
        end
    end
    Log.Info('act ' .. Now.Act .. ' starts with ' .. table.getn(Humans) .. ' player(s), seed ' .. Now.Seed .. (Log.Debugging and ', debugging on' or ''))
    if table.getn(Humans) == 0 or not Enemies.StartRun() then
        return
    end
    Commander.StartRun()
    Rewards.StartRun()
    for _, army in ipairs(Humans) do
        Tech.Reset(army)
        Relics.Reset(army)
        for _, other in ipairs(Humans) do
            if army < other then
                SetAlliance(army, other, 'Ally')
            end
        end
    end
    Arrive(1)
    SyncRun()
    ForkThread(Loop)
end
