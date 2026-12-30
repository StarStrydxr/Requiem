-- The opponents: up to eight computer armies, one for every player. Each has a base, a faction and a
-- style, and sends waves for as long as it has a factory. The units and styles are data:
-- /mods/requiem/data/enemies.lua and opponents.lua.

local Airlift = import('/mods/requiem/modules/sim/Airlift.lua')
local Data = import('/mods/requiem/data/opponents.lua')
local Game = import('/lua/game.lua')
local Generals = import('/mods/requiem/modules/sim/Generals.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local M28 = import('/mods/requiem/modules/sim/M28.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Factions = import('/mods/requiem/data/enemies.lua').Factions
local SettlementAims = import('/mods/requiem/data/civilians.lua').EnemyAims
local Units = import('/mods/requiem/data/enemies.lua').Units

-- Every Requiem map adds these armies with `ExtraArmies` in its scenario file: REQUIEM_1 and so on.
local ArmyPrefix = 'REQUIEM_'

-- No opponent sends more while it has this many units alive, buildings not among them, so that a slow sector can't slow the game down.
local MostAlive = 40
local MostInWave = 24

-- What can send a wave, and has to go for a sector to be won by destroying factories.
local IsFactory = { factory = true, heavy_factory = true, great_factory = true, air_factory = true }

-- How far in front of the middle of an opponent's base its waves gather, outside of its walls, and how far
-- its reinforcements land.
local GatherAhead, LandingAhead = 38, 42

-- How often units go for a commander, and not for something in the base.
local AimAtCommander = 0.6

-- Each opponent of the map: Army, Brain, and what's set for every sector: Active, Faction (a column
-- of data/enemies.lua), Style, At
-- (its base), Facing (which way the players are), Factories, Alive ({ Unit, Holds }), Wave (how many
-- it has sent), Asleep (until when it sends none), Stunned (until when its factories are off). `Commanded` is whether M28 does that (modules/sim/Generals.lua). Its
-- Alive has what M28 built too, and it counts how many factories it lost (Razed).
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
                table.insert(Opponents, { Army = brain.Army, Brain = brain, Commanded = M28.Plays(brain), Active = false, Factories = {}, Alive = {}, Wave = 0 })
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

--- Where the opponents' bases are in a part of the map, by army. Those that aren't needed have one too.
---@param here { Sector: number, Group: number }
---@return table<number, { [1]: number, [2]: number }>
function PlacesIn(here)
    local places = {}
    for number, opponent in ipairs(Opponents) do
        places[opponent.Army] = Places.OfOpponent(here, number)
    end
    return places
end

--- How many of an opponent's units there are, without its buildings and what M28 has built. That has a limit of its own.
local function CountMobile(opponent)
    local count = 0
    for _, enemy in ipairs(opponent.Alive) do
        if enemy.Holds ~= 'own' and EntityCategoryContains(categories.MOBILE, enemy.Unit) then
            count = count + 1
        end
    end
    return count
end

--- An opponent's engineers.
---@return Unit[]
function BuildersOf(opponent)
    local builders = {}
    for _, enemy in ipairs(opponent.Alive) do
        if enemy.Holds == 'builds' and IsAlive(enemy.Unit) then
            table.insert(builders, enemy.Unit)
        end
    end
    return builders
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

--- Counts a unit as an opponent's.
---@param holds? boolean | 'builds' | 'goal' | 'own' it stays where it is until it's sent, or it's an engineer or what the
--- fight is about, which never is, or M28's to command
function Enlist(opponent, unit, holds)
    unit:SetCapturable(false)
    unit.RequiemEnlisted = true
    table.insert(opponent.Alive, { Unit = unit, Holds = holds })
end

--- Has units that were just told what to do carry on with it for a while. Only M28 would think of something else.
---@param units Unit[]
---@param seconds number
function KeepBusy(opponent, units, seconds)
    if opponent.Commanded then
        M28.LeaveAlone(units, seconds)
    end
end

--- Keeps something in an opponent's army from counting as its own: a settlement, or what a fight is about.
function LeaveOut(unit)
    unit.RequiemEnlisted = true
end

--- An opponent that this many players and bots don't need, whose army is free for something else.
---@param players number
---@return table?
function Spare(players)
    local last = table.getn(Opponents)
    return last > players and Opponents[last] or nil
end

--- Makes a spare army everyone's enemy like the opponents, or nobody's but theirs.
---@param opponent table from `Spare`
---@param hostile boolean
function Befriend(opponent, hostile)
    for army, brain in ipairs(ArmyBrains) do
        if army ~= opponent.Army then
            local theirs = string.sub(brain.Name, 1, string.len(ArmyPrefix)) == ArmyPrefix
            SetAlliance(army, opponent.Army, theirs and (hostile and 'Ally' or 'Enemy') or hostile and 'Enemy' or 'Neutral')
        end
    end
end

--- The opponent in this sector whose base is nearest to a place.
---@param at { [1]: number, [2]: number }
---@return table
function NearestTo(at)
    local nearest, best
    for _, opponent in ipairs(Active()) do
        local distance = VDist2(at[1], at[2], opponent.At[1], opponent.At[2])
        if not best or distance < best then
            nearest, best = opponent, distance
        end
    end
    return nearest
end

--- Places a unit as near a point as it fits.
---@param opponent table
---@param kind string a name in data/enemies.lua
---@param at { [1]: number, [2]: number }
---@param holds? boolean | 'builds' | 'goal' as for `Enlist`
---@return Unit?
function Place(opponent, kind, at, holds)
    local id = Units[kind][opponent.Faction]
    -- One that M28 commands may not build everything that it's given.
    local barred = Game.IsRestricted(id, opponent.Army)
    if barred then
        Game.IgnoreRestrictions(true)
    end
    local unit = opponent.Brain:CreateUnitNearSpot(id, at[1], at[2])
    if barred then
        Game.IgnoreRestrictions(false)
    end
    if not unit then
        Log.Error('no place for an enemy ' .. kind .. ' at ' .. at[1] .. ', ' .. at[2])
        return
    end
    if opponent.Commanded and holds ~= 'builds' then
        if holds and EntityCategoryContains(categories.MOBILE, unit) then
            Generals.Reserve(unit)
        else
            holds = 'own'
        end
    end
    Enlist(opponent, unit, holds)
    if IsFactory[kind] then
        table.insert(opponent.Factories, unit)
    end
    return unit
end

--- Sets up an opponent for a sector: who it is, and where. modules/sim/Strongholds.lua builds its base.
---@param number number which opponent, from 1
---@param at { [1]: number, [2]: number } its base
---@param towards { [1]: number, [2]: number } where its player is
---@param setup { Act: number, Strength: number, Humans: number[] } the fight's
function Settle(number, at, towards, setup)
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
    opponent.Asleep = 0
    opponent.Factories = {}
    opponent.Alive = {}
    local dx, dz = towards[1] - at[1], towards[2] - at[2]
    local length = math.max(1, math.sqrt(dx * dx + dz * dz))
    opponent.Facing = { dx / length, dz / length }
    Log.Info('opponent ' .. number .. ' is ' .. NameOf(opponent))
    if opponent.Commanded then
        Generals.Settle(opponent, setup.Act, table.getn(setup.Humans), Data.Waves[setup.Act].mass * setup.Strength)
    end
end

--- Saboteurs: switches an opponent's factories off, so that all of its waves come that much later.
---@param number number which opponent, from 1
---@param seconds number for how long, or 0
---@param first number when the first wave would come
function PutToSleep(number, seconds, first)
    local opponent = Opponents[number]
    opponent.Asleep = seconds > 0 and first + seconds or 0
    opponent.Stunned = seconds
    if seconds > 0 then
        for _, factory in ipairs(opponent.Factories) do
            factory:SetStunned(seconds)
        end
        Log.Info('the factories of opponent ' .. opponent.Army .. ' are off for ' .. seconds .. ' seconds')
    end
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
        built = built + table.getn(opponent.Factories) + (opponent.Razed or 0)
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

--- How much mass an opponent's wave of now is worth.
local function WorthOf(opponent, act, strength)
    local waves = Data.Waves[act]
    return (waves.mass + waves.more * (opponent.Wave - 1)) * strength
end

--- What an opponent would send for its wave of now, in kinds of units.
local function Muster(opponent, act, strength)
    local mass = WorthOf(opponent, act, strength)
    -- Acts after the last one a style has something for send the same, and more of it.
    return WaveOf(opponent.Style.sends[math.min(act, table.getn(opponent.Style.sends))], mass, function(kind)
        return __blueprints[Units[kind][opponent.Faction]].Economy.BuildCostMass
    end)
end

--- A list of kinds in words, for the log.
local function ListOf(kinds)
    local counts, order = {}, {}
    for _, kind in ipairs(kinds) do
        if not counts[kind] then
            counts[kind] = 0
            table.insert(order, kind)
        end
        counts[kind] = counts[kind] + 1
    end
    local list = {}
    for _, kind in ipairs(order) do
        table.insert(list, counts[kind] .. ' ' .. kind)
    end
    return table.concat(list, ', ')
end

--- Sends an opponent's next wave, if it still can.
---@param opponent table
---@param act number
---@param strength number what the wave's size is multiplied by
---@param flanks { [1]: number, [2]: number }[] other places it can come from than its base
function SendWave(opponent, act, strength, flanks)
    opponent.Wave = opponent.Wave + 1
    Prune(opponent)
    if opponent.Commanded then
        Generals.Fund(opponent, WorthOf(opponent, act, strength), Data.Waves[act].every)
    end
    if FactoriesOf(opponent) == 0 or CountMobile(opponent) >= MostAlive then
        return
    end
    local kinds = Muster(opponent, act, strength)
    -- Every third wave comes from the side.
    local at, from = { opponent.At[1] + opponent.Facing[1] * GatherAhead, opponent.At[2] + opponent.Facing[2] * GatherAhead }, 'its base'
    if math.mod(opponent.Wave, 3) == 0 and table.getn(flanks) > 0 then
        at, from = flanks[Random.Whole(table.getn(flanks))], 'the side'
    end
    for _, kind in ipairs(kinds) do
        -- A wave is never M28's: it's held from that, and then it goes.
        if Place(opponent, kind, at, opponent.Commanded) then
            opponent.Alive[table.getn(opponent.Alive)].Holds = false
        end
    end
    Log.Info('opponent ' .. opponent.Army .. ' sends wave ' .. opponent.Wave .. ' from ' .. from .. ': ' .. ListOf(kinds))
end

--- Brings an opponent help from outside, with a factory or without: land units in transports, which set
--- them down in front of its base, and aircraft beside those.
---@param opponent table
---@param act number
---@param strength number what its size is multiplied by
---@param area { x0: number, y0: number, x1: number, y1: number } the part of the map that's played on
function Reinforce(opponent, act, strength, area)
    Prune(opponent)
    if CountMobile(opponent) + Airlift.CountAboard(opponent.Army) >= MostAlive then
        return
    end
    local kinds = Muster(opponent, act, strength)
    local front = { opponent.At[1] + opponent.Facing[1] * LandingAhead, opponent.At[2] + opponent.Facing[2] * LandingAhead }
    local from = Airlift.Behind(area, opponent.At, front)
    local land = {}
    for _, kind in ipairs(kinds) do
        local id = Units[kind][opponent.Faction]
        if EntityCategoryContains(categories.LAND, id) then
            table.insert(land, id)
        else
            Place(opponent, kind, from)
        end
    end
    if land[1] then
        -- One that M28 commands may not build the transports yet.
        Game.IgnoreRestrictions(true)
        Airlift.Send(opponent.Army, opponent.Faction, land, from, front, function(units)
            for _, unit in ipairs(units) do
                Enlist(opponent, unit, opponent.Commanded and 'own')
            end
        end)
        Game.IgnoreRestrictions(false)
    end
    Log.Info('opponent ' .. opponent.Army .. ' is reinforced: ' .. ListOf(kinds))
end

--- Lets the units that hold attack too. Buildings and engineers stay.
function SendAll()
    for _, opponent in ipairs(Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            enemy.Holds = type(enemy.Holds) == 'string' and enemy.Holds
        end
    end
end

--- Where a unit goes next: the goal, the commander that is this opponent's to fight, or that player's
--- buildings. With that player gone, somebody else's. For a settlement, also which building.
---@param opponent table
---@param targets { Commanders: Unit[], Goal?: Vector, Settlement?: Unit } `Commanders` are the living ones, in the players' order
local function AimOf(opponent, number, targets)
    if targets.Goal and Random.Next() < 0.5 then
        return targets.Goal
    end
    if targets.Settlement and Random.Next() < SettlementAims then
        return targets.Settlement:GetPosition(), targets.Settlement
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
---@param targets { Commanders: Unit[], Goal?: Vector, Settlement?: Unit }
---@param seconds number since the fight began
function Update(targets, seconds)
    for number, opponent in ipairs(Active()) do
        Prune(opponent)
        if opponent.Commanded then
            Generals.Update(opponent, Enlist, seconds < opponent.Stunned)
            local aim = opponent.Due and AimOf(opponent, number, targets)
            if aim then
                opponent.Due = not Generals.Press(opponent, aim)
            end
        end
        local idle = {}
        for _, enemy in ipairs(opponent.Alive) do
            if not enemy.Holds and EntityCategoryContains(categories.MOBILE, enemy.Unit) and enemy.Unit:IsIdleState() then
                table.insert(idle, enemy.Unit)
            end
        end
        if table.getn(idle) > 0 then
            -- Together, so that a wave arrives as one.
            local aim, building = AimOf(opponent, number, targets)
            if aim then
                IssueAggressiveMove(idle, aim)
            end
            -- Nobody fires at a settlement without being told to.
            if building then
                IssueAttack(idle, building)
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
        Airlift.Kill(opponent.Army)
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
