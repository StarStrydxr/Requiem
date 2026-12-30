-- Opponents that M28AI commands, for those who picked that in the lobby (`RequiemCommander`). The mod still gives each of them
-- a base, its waves and what a fight is about. M28 builds everything else and fights as it does for a player, and what it has
-- to spend follows the waves. It doesn't know that a fight ends, though, or what it's about: on every second wave its army
-- goes for that.
--
-- An opponent is one of modules/sim/Enemies.lua's. What M28 is told apart from this is in modules/sim/M28.lua.

local Data = import('/mods/requiem/data/opponents.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local M28 = import('/mods/requiem/modules/sim/M28.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')

-- How much mass M28 has next to what the waves cost, with what its own extractors make, and how much energy comes with
-- what it's given. Without a limit it doubles every two minutes, and nobody could catch up with that.
local Share, EnergyPerMass = 2.4, 12

-- What a factory of each level spends on what it builds, a second. That's far less than a wave costs, and a fight is too short
-- for M28 to put up many. So those it has are faster than anybody else's: up to this many times, for as much of its mass
-- to go into its army.
local Spends, Fastest, IntoArmy = { 3.7, 9, 18 }, 8, 0.75

-- How many units it may have, buildings and all: less for each of them, or a big game would slow down.
local MostUnits, FewerForEach, LeastUnits = 150, 9, 75

-- How many more land factories its base has than one of the mod's own, but none where the players have to destroy them all.
-- And how many extractors, engineers and land scouts it may add: more would be wasted, as they don't make it any richer.
MoreFactories = 2
local MoreExtractors, MoreEngineers, MoreScouts = 5, 5, 3

-- How many of its units have to be free before they go, once in the time of two waves. M28 leaves them alone for as long as
-- they take to get there, at this speed, and for so many seconds of the fight then. Any less and it calls them back halfway.
local PressSize, PressSpeed, PressSeconds = 10, 2.5, 20

-- As long as a fight could ever take.
local Always = 36000

--- What it can't build in each act, and never.
local function Forbidden(act)
    local never = categories.NUKE + categories.SATELLITE + categories.TACTICALMISSILEPLATFORM * categories.STRUCTURE
        + categories.TECH3 * categories.STRUCTURE * categories.ARTILLERY + categories.EXPERIMENTAL * (categories.STRUCTURE + categories.NAVAL)
        + categories.NAVAL * categories.FACTORY + categories.GATE
        -- What pays off in half an hour, or doesn't at all because its income is what it is: it would put most of its mass
        -- into these.
        + (categories.TECH2 + categories.TECH3) * (categories.MASSEXTRACTION + categories.ENERGYPRODUCTION)
        + categories.MASSSTORAGE + categories.MASSFABRICATION + categories.OMNI + categories.TECH3 * categories.STRUCTURE * categories.ANTIMISSILE
    if act < 4 then
        never = never + categories.EXPERIMENTAL
    end
    if act < 3 then
        never = never + categories.TECH3
    end
    if act < 2 then
        never = never + categories.TECH2
    end
    return never
end

-- What it may have only so many of: what those are, and what its engineers put up to have one more. Upgrading one is
-- something else.
local Limited = {
    Factories = {
        All = function() return categories.FACTORY * categories.STRUCTURE - categories.GATE end,
        New = function() return categories.FACTORY * categories.STRUCTURE * (categories.TECH1 + categories.SUPPORTFACTORY) end,
    },
    Extractors = {
        All = function() return categories.MASSEXTRACTION end,
        New = function() return categories.MASSEXTRACTION * categories.TECH1 end,
    },
    Engineers = {
        All = function() return categories.ENGINEER * categories.MOBILE - categories.COMMAND - categories.SUBCOMMANDER end,
        New = function() return categories.ENGINEER * categories.MOBILE - categories.COMMAND - categories.SUBCOMMANDER end,
    },
    Scouts = {
        All = function() return categories.SCOUT * categories.LAND end,
        New = function() return categories.SCOUT * categories.LAND end,
    },
}

--- An opponent has a new base.
---@param act number
---@param opponents number how many there are in this fight
---@param mass number what its first wave costs
function Settle(opponent, act, opponents, mass)
    ScenarioFramework.RemoveRestriction(opponent.Army, categories.ALLUNITS, true)
    ScenarioFramework.AddRestriction(opponent.Army, Forbidden(act))
    SetIgnoreArmyUnitCap(opponent.Army, false)
    opponent.Brain.RequiemUnitCap = math.max(LeastUnits, MostUnits - FewerForEach * opponents)
    SetArmyUnitCap(opponent.Army, opponent.Brain.RequiemUnitCap)
    opponent.Razed = 0
    opponent.Due = false
    M28.Credit(opponent.Brain, 0, 0)
    Fund(opponent, mass, Data.Waves[act].every)
    -- For each of those: how many it may add, whether it has them all, and from a second later on, when its base is there,
    -- how many that is.
    opponent.Limits = {
        { Of = Limited.Factories, More = 0, Full = false },
        { Of = Limited.Extractors, More = MoreExtractors, Full = false },
        { Of = Limited.Engineers, More = MoreEngineers, Full = false },
        { Of = Limited.Scouts, More = MoreScouts, Full = false },
    }
    Log.Info('M28 commands opponent ' .. opponent.Army)
end

--- Keeps M28 from giving a unit orders: a guard, a truck, or a commander to kill.
function Reserve(unit)
    M28.LeaveAlone({ unit }, Always)
end

local function IsAlive(unit)
    return not IsDestroyed(unit) and not unit.Dead
end

--- Counts a factory that's there, and later that it was killed. One that's upgraded is another unit from then on.
local function Watch(opponent, factory)
    factory.RequiemWatched = true
    factory:AddUnitCallback(function() opponent.Razed = opponent.Razed + 1 end, 'OnKilled')
end

--- What M28 has built since the last second, for everyone who looks at what an opponent has.
---@param enlist fun(opponent: table, unit: Unit, holds: string)
local function Survey(opponent, enlist)
    opponent.Factories = {}
    for _, unit in ipairs(opponent.Brain:GetListOfUnits(categories.ALLUNITS - categories.WALL, false)) do
        if IsAlive(unit) and unit:GetFractionComplete() == 1 then
            if not unit.RequiemEnlisted then
                enlist(opponent, unit, EntityCategoryContains(categories.ENGINEER - categories.COMMAND, unit) and 'builds' or 'own')
            end
            if EntityCategoryContains(categories.FACTORY * categories.STRUCTURE - categories.GATE, unit) then
                table.insert(opponent.Factories, unit)
                if not unit.RequiemWatched then
                    Watch(opponent, unit)
                end
            end
        end
    end
end

--- Lets it build another one of those, or not.
local function WatchLimits(opponent)
    for _, limit in ipairs(opponent.Limits) do
        local count = opponent.Brain:GetCurrentUnits(limit.Of.All())
        limit.Most = limit.Most or count + limit.More
        local full = count >= limit.Most
        if full ~= limit.Full then
            limit.Full = full
            ScenarioFramework[full and 'AddRestriction' or 'RemoveRestriction'](opponent.Army, limit.Of.New(), true)
        end
    end
end

--- Has its factories spend what they should.
local function SpeedUp(opponent)
    local spends = 0
    for _, factory in ipairs(opponent.Factories) do
        spends = spends + Spends[EntityCategoryContains(categories.TECH3, factory) and 3 or EntityCategoryContains(categories.TECH2, factory) and 2 or 1]
    end
    local speed = math.min(Fastest, math.max(1, opponent.Income * IntoArmy / math.max(1, spends)))
    for _, factory in ipairs(opponent.Factories) do
        factory:SetBuildRate(factory.Blueprint.Economy.BuildRate * speed)
    end
end

--- A wave of now, and as much more of it as income until the next one.
---@param mass number
---@param every number how many seconds there are between two of them
function Fund(opponent, mass, every)
    opponent.Income = mass * Share / every
    opponent.Due = opponent.Due or opponent.Wave > 0 and math.mod(opponent.Wave, 2) == 0
end

--- Once a second.
---@param enlist fun(opponent: table, unit: Unit, holds: string)
---@param sleeps boolean its factories are off
function Update(opponent, enlist, sleeps)
    Survey(opponent, enlist)
    WatchLimits(opponent)
    SpeedUp(opponent)
    local brain = opponent.Brain
    -- What it makes itself is per tick.
    local missing = (sleeps and 0 or opponent.Income) - 10 * brain:GetEconomyIncome('MASS')
    M28.Credit(brain, math.max(0, missing), math.max(0, missing) * EnergyPerMass)
    if missing > 0 then
        brain:GiveResource('MASS', missing)
        brain:GiveResource('ENERGY', missing * EnergyPerMass)
    else
        brain:TakeResource('MASS', math.min(-missing, brain:GetEconomyStored('MASS')))
    end
end

--- Sends what's free of its army somewhere, if it's enough to go.
---@param at Vector
---@return boolean sent
function Press(opponent, at)
    local free = {}
    local now = GetGameTimeSeconds()
    for _, enemy in ipairs(opponent.Alive) do
        local unit = enemy.Unit
        if enemy.Holds == 'own' and IsAlive(unit) and (unit.RequiemPress or 0) < now and not unit:IsUnitState('Attached')
            and EntityCategoryContains(categories.MOBILE * categories.LAND - categories.SCOUT, unit) then
            table.insert(free, unit)
        end
    end
    if table.getn(free) < PressSize then
        return false
    end
    local seconds = VDist2(opponent.At[1], opponent.At[2], at[1], at[3]) / PressSpeed + PressSeconds
    for _, unit in ipairs(free) do
        unit.RequiemPress = now + seconds
    end
    M28.LeaveAlone(free, seconds)
    IssueClearCommands(free)
    IssueAggressiveMove(free, at)
    Log.Info('opponent ' .. opponent.Army .. ' goes on the attack with ' .. table.getn(free) .. ' units')
    return true
end
