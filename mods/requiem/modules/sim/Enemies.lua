-- The opponents: up to eight computer armies, one for every player. Each has a base, a faction and a
-- style, and sends waves for as long as it has a factory. The units and styles are data:
-- /mods/requiem/data/enemies.lua and opponents.lua.

local Data = import('/mods/requiem/data/opponents.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Factions = import('/mods/requiem/data/enemies.lua').Factions
local Units = import('/mods/requiem/data/enemies.lua').Units

-- Every Requiem map adds these armies with `ExtraArmies` in its scenario file: REQUIEM_1 and so on.
local ArmyPrefix = 'REQUIEM_'

-- No opponent sends more while it has this many alive, so that a slow sector can't slow the game down.
local MostAlive = 40
local MostInWave = 24

-- How often units go for a commander, and not for something in the base.
local AimAtCommander = 0.6

-- Each opponent of the map: Army, Brain, and what's set for every sector: Active, Faction (a column
-- of data/enemies.lua), Style, At
-- (its base), Facing (which way the players are), Factories, Alive ({ Unit, Holds }), Wave (how many
-- it has sent).
local Opponents = {}

-- The only faction to fight, or nil for any.
local OnlyFaction

--- Makes every opponent one faction from the next sector on, or any again.
---@param faction? number
function FightOnly(faction)
    OnlyFaction = faction
end

--- The same, for the name of a faction in data/enemies.lua. Any other name makes it any faction.
---@param name? string
---@return boolean found
function FightOnlyNamed(name)
    FightOnly(nil)
    for number, faction in ipairs(Factions) do
        if faction == name then
            FightOnly(number)
        end
    end
    return OnlyFaction ~= nil
end

---@return number?
function FightsOnly()
    return OnlyFaction
end

--- What the log calls an opponent.
---@return string
function NameOf(opponent)
    return Factions[opponent.Faction] .. ', ' .. opponent.Style.name
end

--- Finds the opponents' armies and makes them everyone's enemies.
---@return number found
function StartRun()
    Opponents = {}
    for number = 1, 8 do
        for _, brain in ipairs(ArmyBrains) do
            if brain.Name == ArmyPrefix .. number then
                table.insert(Opponents, { Army = brain.Army, Brain = brain, Active = false, Factories = {}, Alive = {}, Wave = 0 })
                local colour = Data.Colours[number]
                SetArmyColor(brain.Name, colour[1], colour[2], colour[3])
                SetIgnoreArmyUnitCap(brain.Army, true)
            end
        end
    end
    for _, opponent in ipairs(Opponents) do
        for army, brain in ipairs(ArmyBrains) do
            if army ~= opponent.Army then
                SetAlliance(army, opponent.Army, string.sub(brain.Name, 1, string.len(ArmyPrefix)) == ArmyPrefix and 'Ally' or 'Enemy')
            end
        end
    end
    return table.getn(Opponents)
end

local function IsAlive(unit)
    return not IsDestroyed(unit) and not unit.Dead
end

--- Removes the dead from an opponent's lists.
local function Prune(opponent)
    local alive = {}
    for _, enemy in ipairs(opponent.Alive) do
        if IsAlive(enemy.Unit) then
            table.insert(alive, enemy)
        end
    end
    opponent.Alive = alive
end

--- Those in this sector.
---@return table[]
function Active()
    local active = {}
    for _, opponent in ipairs(Opponents) do
        if opponent.Active then
            table.insert(active, opponent)
        end
    end
    return active
end

--- Places a unit as near a point as it fits.
---@param opponent table
---@param kind string a name in data/enemies.lua
---@param at { [1]: number, [2]: number }
---@param holds? boolean stays there until it's sent
---@return Unit?
function Place(opponent, kind, at, holds)
    local unit = opponent.Brain:CreateUnitNearSpot(Units[kind][opponent.Faction], at[1], at[2])
    if not unit then
        Log.Error('no place for an enemy ' .. kind .. ' at ' .. at[1] .. ', ' .. at[2])
        return
    end
    unit:SetCapturable(false)
    table.insert(opponent.Alive, { Unit = unit, Holds = holds })
    if kind == 'factory' then
        table.insert(opponent.Factories, unit)
    end
    return unit
end

--- Sets up an opponent for a sector: who it is, and its base.
---@param number number which opponent, from 1
---@param at { [1]: number, [2]: number } its base
---@param towards { [1]: number, [2]: number } where its player is
---@param base { [1]: string, [2]: number }[] what's in it
function Settle(number, at, towards, base)
    local opponent = Opponents[number]
    opponent.Active = true
    opponent.Faction = Random.Whole(table.getn(Factions))
    if OnlyFaction then
        opponent.Faction = OnlyFaction
    end
    local styles = Data.OwnStyles[Factions[opponent.Faction]] or Data.Styles
    opponent.Style = styles[Random.Whole(table.getn(styles))]
    opponent.At = at
    opponent.Wave = 0
    opponent.Factories = {}
    opponent.Alive = {}
    local dx, dz = towards[1] - at[1], towards[2] - at[2]
    local length = math.max(1, math.sqrt(dx * dx + dz * dz))
    opponent.Facing = { dx / length, dz / length }
    local turrets = 0
    for _, part in ipairs(base) do
        for _ = 1, part[2] do
            local spot = at
            if part[1] == 'turret' or part[1] == 'heavy_turret' then
                -- In a line in front: the middle, then one to each side.
                turrets = turrets + 1
                local side = math.floor(turrets / 2) * 9 * (math.mod(turrets, 2) == 0 and 1 or -1)
                spot = { at[1] + opponent.Facing[1] * 20 - opponent.Facing[2] * side, at[2] + opponent.Facing[2] * 20 + opponent.Facing[1] * side }
            end
            Place(opponent, part[1], spot, true)
        end
    end
    Log.Info('opponent ' .. number .. ' is ' .. NameOf(opponent))
end

--- How many of its factories stand.
---@return number
function FactoriesOf(opponent)
    local count = 0
    for _, unit in ipairs(opponent.Factories) do
        if IsAlive(unit) then
            count = count + 1
        end
    end
    return count
end

---@return number standing
---@return number built
function CountFactories()
    local standing, built = 0, 0
    for _, opponent in ipairs(Active()) do
        standing = standing + FactoriesOf(opponent)
        built = built + table.getn(opponent.Factories)
    end
    return standing, built
end

--- The opponents that can still send waves.
---@return number
function CountFighting()
    local count = 0
    for _, opponent in ipairs(Active()) do
        if FactoriesOf(opponent) > 0 then
            count = count + 1
        end
    end
    return count
end

--- Fills a wave: units of these kinds, for about this much mass.
---@param sends { [1]: string, [2]: number }[] kinds and how likely each is
---@param mass number
---@param costOf fun(kind: string): number
---@return string[] kinds
function WaveOf(sends, mass, costOf)
    local kinds = {}
    local cheapest
    for _, send in ipairs(sends) do
        if not cheapest or costOf(send[1]) < costOf(cheapest) then
            cheapest = send[1]
        end
    end
    while table.getn(kinds) < MostInWave do
        local total = 0
        for _, send in ipairs(sends) do
            if costOf(send[1]) <= mass then
                total = total + send[2]
            end
        end
        if total == 0 then
            break
        end
        local roll = Random.Next() * total
        for _, send in ipairs(sends) do
            if costOf(send[1]) <= mass then
                roll = roll - send[2]
                if roll < 0 then
                    table.insert(kinds, send[1])
                    mass = mass - costOf(send[1])
                    break
                end
            end
        end
    end
    -- Never nothing at all.
    if table.getn(kinds) == 0 then
        table.insert(kinds, cheapest)
    end
    return kinds
end

--- Sends an opponent's next wave, if it still can.
---@param opponent table
---@param act number
---@param strength number what the wave's size is multiplied by
---@param flanks { [1]: number, [2]: number }[] other places it can come from than its base
function SendWave(opponent, act, strength, flanks)
    opponent.Wave = opponent.Wave + 1
    Prune(opponent)
    if FactoriesOf(opponent) == 0 or table.getn(opponent.Alive) >= MostAlive then
        return
    end
    local waves = Data.Waves[act]
    local mass = (waves.mass + waves.more * (opponent.Wave - 1)) * strength
    -- Acts after the last one a style has something for send the same, and more of it.
    local kinds = WaveOf(opponent.Style.sends[math.min(act, table.getn(opponent.Style.sends))], mass, function(kind)
        return __blueprints[Units[kind][opponent.Faction]].Economy.BuildCostMass
    end)
    -- Every third wave comes from the side.
    local at, from = opponent.At, 'its base'
    if math.mod(opponent.Wave, 3) == 0 and table.getn(flanks) > 0 then
        at, from = flanks[Random.Whole(table.getn(flanks))], 'the side'
    end
    local counts, order = {}, {}
    for _, kind in ipairs(kinds) do
        if not counts[kind] then
            counts[kind] = 0
            table.insert(order, kind)
        end
        counts[kind] = counts[kind] + 1
        Place(opponent, kind, at)
    end
    local list = {}
    for _, kind in ipairs(order) do
        table.insert(list, counts[kind] .. ' ' .. kind)
    end
    Log.Info('opponent ' .. opponent.Army .. ' sends wave ' .. opponent.Wave .. ' from ' .. from .. ': ' .. table.concat(list, ', '))
end

--- Lets the units that hold attack too. Buildings stay.
function SendAll()
    for _, opponent in ipairs(Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            enemy.Holds = false
        end
    end
end

--- Where a unit goes next: the goal, the commander that is this opponent's to fight, or that player's
--- buildings. With that player gone, somebody else's.
---@param opponent table
---@param targets { Commanders: Unit[], Goal?: Vector } `Commanders` are the living ones, in the players' order
local function AimOf(opponent, number, targets)
    if targets.Goal and Random.Next() < 0.5 then
        return targets.Goal
    end
    local count = table.getn(targets.Commanders)
    if count == 0 then
        return
    end
    local commander = targets.Commanders[number] or targets.Commanders[Random.Whole(count)]
    if Random.Next() >= AimAtCommander then
        local buildings = commander.Brain:GetListOfUnits(categories.STRUCTURE - categories.WALL, false)
        if table.getn(buildings) > 0 then
            return buildings[Random.Whole(table.getn(buildings))]:GetPosition()
        end
    end
    return commander:GetPosition()
end

--- Once a second: whoever has nothing to do attacks.
---@param targets { Commanders: Unit[], Goal?: Vector }
function Update(targets)
    for number, opponent in ipairs(Active()) do
        Prune(opponent)
        local idle = {}
        for _, enemy in ipairs(opponent.Alive) do
            if not enemy.Holds and EntityCategoryContains(categories.MOBILE, enemy.Unit) and enemy.Unit:IsIdleState() then
                table.insert(idle, enemy.Unit)
            end
        end
        if table.getn(idle) > 0 then
            -- Together, so that a wave arrives as one.
            local aim = AimOf(opponent, number, targets)
            if aim then
                IssueAggressiveMove(idle, aim)
            end
        end
    end
end

---@return number
function CountAlive()
    local count = 0
    for _, opponent in ipairs(Active()) do
        Prune(opponent)
        count = count + table.getn(opponent.Alive)
    end
    return count
end

--- Whether one of the opponents' land units is near a point.
---@return boolean
function AnyNear(x, z, radius)
    for _, opponent in ipairs(Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            if IsAlive(enemy.Unit) and EntityCategoryContains(categories.LAND * categories.MOBILE, enemy.Unit) then
                local at = enemy.Unit:GetPosition()
                if VDist2(at[1], at[3], x, z) < radius then
                    return true
                end
            end
        end
    end
    return false
end

--- Kills what's left. A commander is removed instead, because its explosion could end the run after
--- it's won.
function KillAll()
    for _, opponent in ipairs(Active()) do
        Prune(opponent)
        for _, enemy in ipairs(opponent.Alive) do
            if EntityCategoryContains(categories.COMMAND + categories.SUBCOMMANDER, enemy.Unit) then
                enemy.Unit:Destroy()
            else
                enemy.Unit:Kill()
            end
        end
        opponent.Alive = {}
    end
end

--- Takes everything off the map: the players are leaving the sector.
function Clear()
    for _, opponent in ipairs(Opponents) do
        for _, unit in ipairs(opponent.Brain:GetListOfUnits(categories.ALLUNITS, false)) do
            if not IsDestroyed(unit) then
                unit:Destroy()
            end
        end
        opponent.Alive = {}
        opponent.Factories = {}
        opponent.Active = false
    end
end
