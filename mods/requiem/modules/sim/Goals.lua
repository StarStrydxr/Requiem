-- What a fight is about: its main goal, and the bonus goal on the side.
--
-- `fight` is the fight being played (modules/sim/Sector.lua): Act, Data (its entry in data/sectors.lua),
-- Seconds (since it started), Humans (the players' armies), Sector (which part of the map), Units
-- (what the goal is about), Total (how many of them there were), Held (seize: for how long).

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Relics = import('/mods/requiem/data/relics.lua').Relics
local Units = import('/mods/requiem/data/enemies.lua').Units

-- How close to the middle counts as holding it.
local HoldRadius = 18

function Clock(seconds)
    seconds = math.max(0, seconds)
    return string.format('%d:%02d', math.floor(seconds / 60), math.mod(seconds, 60))
end

local function Living(units)
    local living = {}
    for _, unit in ipairs(units) do
        if not IsDestroyed(unit) and not unit.Dead then
            table.insert(living, unit)
        end
    end
    return living
end

local function HealthOf(units)
    local health, most = 0, 0
    for _, unit in ipairs(units) do
        health = health + unit:GetHealth()
        most = most + unit:GetMaxHealth()
    end
    return math.ceil(100 * health / math.max(1, most)) .. '%'
end

local function Toughen(unit, multiplier)
    unit:SetMaxHealth(unit:GetMaxHealth() * multiplier)
    unit:SetHealth(unit, unit:GetMaxHealth())
end

local function CountOwn(army, category)
    return ArmyBrains[army]:GetCurrentUnits(category)
end

-- For each kind of goal:
--   Start(fight)     places what it's about
--   Second(fight)    what happens as time passes, if anything does
--   Outcome(fight)   'won', 'failed' (the players move on without a reward) or nil
--   Text(fight)      what the players still have to do
Main = {}

-- Once no opponent can send anything any more, there's nothing left to hold out against.
Main.hold = {
    Outcome = function(fight)
        return (fight.Seconds >= fight.Data.time or Enemies.CountFighting() == 0) and 'won'
    end,
    Text = function(fight)
        return 'Hold out: ' .. Clock(fight.Data.time - fight.Seconds) .. ', or destroy every factory'
    end,
}

Main.destroy = {
    Outcome = function()
        return Enemies.CountFactories() == 0 and 'won'
    end,
    Text = function()
        local standing, built = Enemies.CountFactories()
        return 'Factories left: ' .. standing .. ' of ' .. built
    end,
}

Main.hunt = {
    Start = function(fight)
        local target = fight.Data.target
        local opponents = Enemies.Active()
        for number = 1, math.ceil(table.getn(opponents) / 2) do
            local opponent = opponents[number]
            local unit = Enemies.Place(opponent, target.unit, opponent.At, true)
            if unit then
                Toughen(unit, target.health[fight.Act])
                -- Whoever kills it shouldn't lose the run to its explosion.
                unit:SetDeathWeaponEnabled(false)
                for _, relic in ipairs(Relics) do
                    if relic.id == target.upgrade then
                        unit:CreateEnhancement(relic.item[unit.UnitId])
                    end
                end
                for _, guard in ipairs(target.guards) do
                    for _ = 1, guard[2] do
                        Enemies.Place(opponent, guard[1], opponent.At, true)
                    end
                end
                table.insert(fight.Units, unit)
            end
        end
    end,
    Second = function(fight)
        if fight.Seconds == fight.Data.target.comes then
            Log.Info('the targets are coming')
            Enemies.SendAll()
        end
    end,
    Outcome = function(fight)
        return table.getn(Living(fight.Units)) == 0 and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        local count = table.getn(living)
        if count == 0 then
            return 'Target destroyed'
        end
        local comes = fight.Data.target.comes - fight.Seconds
        return (fight.Total == 1 and 'Target: ' or count .. ' of ' .. fight.Total .. ' targets: ') .. HealthOf(living) .. ' health, '
            .. (comes > 0 and 'coming for you in ' .. Clock(comes) or 'coming for you')
    end,
}

Main.protect = {
    Start = function(fight)
        local owner = ArmyBrains[fight.Humans[1]]
        local at = Places.OfPlayer(fight.Sector, 1)
        local unit = owner:CreateUnitNearSpot(Units.gate[owner:GetFactionIndex()], at[1], at[2])
        if unit then
            -- Every opponent goes for this one gate.
            Toughen(unit, fight.Data.health * (1 + (table.getn(fight.Humans) - 1) / 2))
            unit:SetReclaimable(false)
            unit:SetCapturable(false)
            table.insert(fight.Units, unit)
        end
    end,
    Outcome = function(fight)
        if table.getn(Living(fight.Units)) == 0 then
            return 'failed'
        end
        return (fight.Seconds >= fight.Data.time or Enemies.CountFighting() == 0) and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        if table.getn(living) == 0 then
            return 'The gate is lost'
        end
        return 'Protect the gate: ' .. Clock(fight.Data.time - fight.Seconds) .. ', ' .. HealthOf(living) .. ' health'
    end,
}

Main.seize = {
    Start = function(fight)
        local middle = Places.Middle(fight.Sector)
        fight.Held = 0
        -- Something to see it by. It goes when the sector does.
        fight.Splat = CreateSplat({ middle[1], GetSurfaceHeight(middle[1], middle[2]), middle[2] }, 0, '/env/common/splats/hydrocarbon_marker.dds',
            HoldRadius * 2, HoldRadius * 2, 600, 0, -1, 0)
    end,
    Second = function(fight)
        local middle = Places.Middle(fight.Sector)
        local ours = false
        for _, army in ipairs(fight.Humans) do
            for _, unit in ipairs(ArmyBrains[army]:GetListOfUnits(categories.LAND * categories.MOBILE - categories.ENGINEER, false)) do
                local at = unit:GetPosition()
                ours = ours or not unit.Dead and VDist2(at[1], at[3], middle[1], middle[2]) < HoldRadius
            end
        end
        fight.Holding = ours and not Enemies.AnyNear(middle[1], middle[2], HoldRadius)
        fight.Contested = ours and not fight.Holding
        if fight.Holding then
            fight.Held = fight.Held + 1
        end
    end,
    Outcome = function(fight)
        return fight.Held >= fight.Data.time and 'won'
    end,
    Text = function(fight)
        return 'Hold the middle: ' .. Clock(fight.Held) .. ' of ' .. Clock(fight.Data.time)
            .. (fight.Contested and ', the enemy is in it' or not fight.Holding and ', nobody is there' or '')
    end,
}

--- Where the goal is, for the interface and for the enemy's aim.
---@return Vector?
function PlaceOf(fight)
    if fight.Data.goal == 'seize' then
        local middle = Places.Middle(fight.Sector)
        return { middle[1], GetSurfaceHeight(middle[1], middle[2]), middle[2] }
    end
    local unit = Living(fight.Units)[1]
    if not unit and fight.Data.goal == 'destroy' then
        for _, opponent in ipairs(Enemies.Active()) do
            unit = unit or Living(opponent.Factories)[1]
        end
    end
    local at = unit and unit:GetPosition()
    return at and { at[1], at[2], at[3] }
end

-- For each bonus goal, how it stands: 'done', 'failed' or nil. When the fight is won, one that hasn't
-- failed counts if `AtEnd` says so.
Bonus = {}

Bonus.swift = {
    Check = function(fight, bonus) return fight.Seconds > bonus.time and 'failed' end,
    AtEnd = true,
    Text = function(fight, bonus) return Clock(bonus.time - fight.Seconds) .. ' left' end,
}

Bonus.steady = {
    Check = function(fight, bonus)
        for _, army in ipairs(fight.Humans) do
            local unit = Commander.UnitOf(army)
            if not Commander.IsAlive(army) or unit:GetHealth() < unit:GetMaxHealth() * bonus.share then
                return 'failed'
            end
        end
    end,
    AtEnd = true,
}

Bonus.expand = {
    Check = function(fight, bonus)
        for _, army in ipairs(fight.Humans) do
            if CountOwn(army, categories.MASSEXTRACTION) < bonus.count then
                return
            end
        end
        return 'done'
    end,
}

Bonus.strike = {
    Check = function(fight, bonus)
        local standing, built = Enemies.CountFactories()
        return built - standing >= bonus.count and 'done'
    end,
}

Bonus.intact = {
    -- More may be built, so it's losing the first count that matters.
    Check = function(fight)
        for _, army in ipairs(fight.Humans) do
            local count = CountOwn(army, categories.FACTORY * categories.STRUCTURE - categories.GATE)
            fight.Factories = fight.Factories or {}
            fight.Factories[army] = fight.Factories[army] or count
            if count < fight.Factories[army] then
                return 'failed'
            end
        end
    end,
    AtEnd = true,
}
