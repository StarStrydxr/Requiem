-- Goals on the side: a fight has one of data/sectors.lua's. What a fight is about is in modules/sim/Goals.lua, which also says
-- what `fight` is.
--
-- For each of them, by its id:
--
--   Check(fight, bonus)      once a second: 'done', 'failed' or nil. When the fight is won, one that hasn't failed counts
--                            if `AtEnd` says so
--   Text(fight, bonus)       how it stands, if there's something to say
--   Possible(fight, bonus)   whether it can be done in this fight. Without one, it always can
--   Start(fight, bonus)      places what it's about, if anything
--
-- What they remember is in `fight.Aside`.

local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Gate = import('/mods/requiem/modules/sim/Gate.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Losses = import('/mods/requiem/modules/sim/Losses.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Special = import('/mods/requiem/data/enemies.lua').Special
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')

local Clock = Goals.Clock

-- How near somebody has to be to a supply pod.
local PodRadius = 7

local function CountOwn(army, category)
    return ArmyBrains[army]:GetCurrentUnits(category)
end

--- The least and the most of something among the players and bots.
---@param count fun(army: number): number
local function RangeOf(fight, count)
    local least, most
    for _, army in ipairs(fight.Humans) do
        local number = count(army)
        least, most = math.min(least or number, number), math.max(most or number, number)
    end
    return least or 0, most or 0
end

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
            fight.Aside.Factories = fight.Aside.Factories or {}
            fight.Aside.Factories[army] = fight.Aside.Factories[army] or count
            if count < fight.Aside.Factories[army] then
                return 'failed'
            end
        end
    end,
    AtEnd = true,
}

--- How many of the enemy's engineers are gone, by looking at which there were.
local function CountEngineersLost(fight)
    local seen, lost = fight.Aside.Engineers, 0
    for _, opponent in ipairs(Enemies.Active()) do
        for _, unit in ipairs(Enemies.BuildersOf(opponent)) do
            if not unit.RequiemCounted then
                unit.RequiemCounted = true
                table.insert(seen, unit)
            end
        end
    end
    for _, unit in ipairs(seen) do
        lost = lost + ((IsDestroyed(unit) or unit.Dead) and 1 or 0)
    end
    return lost
end

Bonus.raid = {
    Possible = function(_, bonus) return table.getn(Strongholds.Outposts()) >= bonus.count end,
    Check = function(_, bonus) return Strongholds.CountFallen() >= bonus.count and 'done' end,
    Text = function(_, bonus) return Strongholds.CountFallen() .. ' of ' .. bonus.count end,
}

Bonus.hunters = {
    -- They're replaced, so one is enough to begin with.
    Possible = function()
        for _, opponent in ipairs(Enemies.Active()) do
            if Enemies.BuildersOf(opponent)[1] then
                return true
            end
        end
        return false
    end,
    Start = function(fight) fight.Aside.Engineers = {} end,
    Check = function(fight, bonus)
        fight.Aside.Killed = CountEngineersLost(fight)
        return fight.Aside.Killed >= bonus.count and 'done'
    end,
    Text = function(fight, bonus) return (fight.Aside.Killed or 0) .. ' of ' .. bonus.count end,
}

Bonus.frugal = {
    Check = function(fight, bonus)
        local _, most = RangeOf(fight, function(army) return table.getn(Losses.Of(army, 'Fighters')) end)
        return most > bonus.count and 'failed'
    end,
    AtEnd = true,
    Text = function(fight, bonus)
        local _, most = RangeOf(fight, function(army) return table.getn(Losses.Of(army, 'Fighters')) end)
        return most .. ' of ' .. bonus.count
    end,
}

--- Has a commander count what it kills itself. FAF calls this with how much a unit was worth too, for everyone who
--- helped, and only once without it.
local function CountKills(fight, commander)
    local OnKilledUnit = commander.OnKilledUnit
    commander.OnKilledUnit = function(self, killed, experience)
        if not experience then
            fight.Aside.Kills = fight.Aside.Kills + 1
        end
        return OnKilledUnit(self, killed, experience)
    end
end

Bonus.hands_on = {
    Start = function(fight) fight.Aside.Kills = 0 end,
    Check = function(fight, bonus)
        for _, army in ipairs(fight.Humans) do
            local commander = Commander.IsAlive(army) and Commander.UnitOf(army)
            if commander and not commander.RequiemCountsKills then
                commander.RequiemCountsKills = true
                CountKills(fight, commander)
            end
        end
        return fight.Aside.Kills >= bonus.count and 'done'
    end,
    Text = function(fight, bonus) return fight.Aside.Kills .. ' of ' .. bonus.count end,
}

--- How much mass a player has reclaimed in this fight.
local function ReclaimedBy(fight, army)
    local total = ArmyBrains[army]:GetArmyStat('Economy_Reclaimed_Mass', 0).Value
    fight.Aside.Before[army] = fight.Aside.Before[army] or total
    return total - fight.Aside.Before[army]
end

Bonus.salvage = {
    Start = function(fight) fight.Aside.Before = {} end,
    Check = function(fight, bonus)
        fight.Aside.Least = RangeOf(fight, function(army) return ReclaimedBy(fight, army) end)
        return fight.Aside.Least >= bonus.mass[fight.Act] and 'done'
    end,
    Text = function(fight, bonus) return math.floor(fight.Aside.Least or 0) .. ' of ' .. bonus.mass[fight.Act] end,
}

Bonus.summit = {
    Start = function(fight, bonus)
        local middle = Places.Middle(fight.Here)
        fight.Aside.Stood = 0
        Goals.Encircle(fight, middle, bonus.radius)
        Gate.Point(fight.Humans, 'The middle', 'ff66dd77', middle)
    end,
    Check = function(fight, bonus)
        if Goals.OursNear(fight, Places.Middle(fight.Here), bonus.radius, categories.COMMAND)[1] then
            fight.Aside.Stood = fight.Aside.Stood + 1
        end
        return fight.Aside.Stood >= bonus.time and 'done'
    end,
    Text = function(fight, bonus) return fight.Aside.Stood .. ' of ' .. bonus.time .. ' seconds' end,
}

Bonus.supplies = {
    -- Neither a settlement nor the main goal is there.
    Possible = function(fight) return not Goals.Main[fight.Data.goal].Far end,
    Start = function(fight)
        local places = Places.OfSettlements(fight.Here)
        -- The one that's nearer to the enemy, or it would be a gift.
        local enemy = Places.OfOpponent(fight.Here, 1)
        local at = VDist2(places[1][1], places[1][2], enemy[1], enemy[2]) < VDist2(places[2][1], places[2][2], enemy[1], enemy[2]) and places[1] or places[2]
        local pod = ArmyBrains[fight.Humans[1]]:CreateUnitNearSpot(Special.pod, at[1], at[2])
        if pod then
            pod:SetCanTakeDamage(false)
            pod:SetDoNotTarget(true)
            pod:SetReclaimable(false)
            pod:SetCapturable(false)
            pod:SetUnSelectable(true)
        else
            Log.Error('no place for a supply pod')
        end
        fight.Aside.Pod, fight.Aside.PodAt = pod, at
        Goals.Encircle(fight, at, PodRadius)
        Gate.Point(fight.Humans, 'Supplies', 'ff66dd77', at)
    end,
    Check = function(fight, bonus)
        if not Goals.OursNear(fight, fight.Aside.PodAt, PodRadius, categories.MOBILE * categories.LAND)[1] then
            return
        end
        if fight.Aside.Pod then
            fight.Aside.Pod:Destroy()
        end
        for _, army in ipairs(fight.Humans) do
            ArmyBrains[army]:GiveResource('MASS', bonus.mass[fight.Act])
        end
        return 'done'
    end,
    Text = function(fight, bonus) return 'it holds ' .. bonus.mass[fight.Act] .. ' mass' end,
}

--- What a player has that fights.
local function ArmyOf(army)
    return CountOwn(army, categories.MOBILE - categories.ENGINEER - categories.COMMAND - categories.SCOUT)
end

Bonus.host = {
    Check = function(fight, bonus) return RangeOf(fight, ArmyOf) >= bonus.count[fight.Act] and 'done' end,
    Text = function(fight, bonus) return RangeOf(fight, ArmyOf) .. ' of ' .. bonus.count[fight.Act] end,
}

Bonus.secure = {
    Check = function(fight)
        local _, most = RangeOf(fight, function(army) return table.getn(Losses.Of(army, 'Extractors')) end)
        return most > 0 and 'failed'
    end,
    AtEnd = true,
}

Bonus.sealed = {
    Check = function(fight) return fight.Convoy.Escaped > 0 and 'failed' end,
    AtEnd = true,
}

-- Those about a settlement (modules/sim/Civilians.lua).

Bonus.shelter = {
    Check = function(fight, bonus)
        local standing, total = Civilians.Count()
        return standing < total * bonus.share and 'failed'
    end,
    AtEnd = true,
    Text = function()
        local standing, total = Civilians.Count()
        return standing .. ' of ' .. total .. ' left'
    end,
}

Bonus.raze = {
    Check = function() return Civilians.Count() == 0 and 'done' end,
    Text = function() return Civilians.Count() .. ' left' end,
}

-- A building that's captured is a new one, in the army of whoever did it. Nobody can build one.
Bonus.claim = {
    Check = function(fight)
        for _, army in ipairs(fight.Humans) do
            if CountOwn(army, categories.CIVILIAN) > 0 then
                return 'done'
            end
        end
        return Civilians.Count() == 0 and 'failed'
    end,
}
