-- The army every sector's enemies belong to: placing them, sending waves, and keeping them attacking.
-- Which units they are is data: /mods/requiem/data/enemies.lua.

local Data = import('/mods/requiem/data/enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')

-- Every Requiem map adds an army of this name, with `ExtraArmies` in its scenario file.
local ArmyName = 'REQUIEM'

-- Waves stop while this many are alive, so that a slow sector can't slow the game down.
local MostAlive = 120

local Brain

-- Everything alive in this sector, oldest first: { Unit, Holds }. One that holds stays where it is
-- until it's sent.
local Alive = {}

--- Finds the army and makes it everyone's enemy.
---@return boolean found
function StartRun()
    Alive = {}
    Brain = nil
    for _, brain in ipairs(ArmyBrains) do
        if brain.Name == ArmyName then
            Brain = brain
        end
    end
    if not Brain then
        Log.Error('this map has no army called ' .. ArmyName)
        return false
    end
    SetIgnoreArmyUnitCap(Brain.Army, true)
    -- Bone white. Players start with red and blue in the lobby.
    SetArmyColor(ArmyName, 222, 214, 200)
    for army in ipairs(ArmyBrains) do
        if army ~= Brain.Army then
            SetAlliance(army, Brain.Army, 'Enemy')
        end
    end
    return true
end

--- Removes units the dead have left behind in the list.
local function Prune()
    local alive = {}
    for _, enemy in ipairs(Alive) do
        if not IsDestroyed(enemy.Unit) and not enemy.Unit.Dead then
            table.insert(alive, enemy)
        end
    end
    Alive = alive
end

--- Places one enemy as near a point as it fits.
---@param kind string a name in data/enemies.lua
---@param faction number
---@param at { [1]: number, [2]: number }
---@param holds? boolean stays there until it's sent
---@return Unit?
function Place(kind, faction, at, holds)
    local unit = Brain:CreateUnitNearSpot(Data.Units[kind][faction], at[1], at[2])
    if not unit then
        Log.Error('no place for an enemy ' .. kind .. ' at ' .. at[1] .. ', ' .. at[2])
        return
    end
    unit:SetCapturable(false)
    table.insert(Alive, { Unit = unit, Holds = holds })
    return unit
end

--- What's in a sector's wave.
---@param waves table the sector's `waves`
---@param number number 1 for the first
---@return { [1]: string, [2]: number }[]
function WaveAt(waves, number)
    local parts = {}
    for _, part in ipairs(waves) do
        if number >= part[4] then
            local count = math.floor(part[2] + part[3] * (number - part[4]))
            table.insert(parts, { part[1], count })
        end
    end
    return parts
end

--- Sends a wave from one of the sector's entries.
---@return number placed
function SendWave(sector, number, faction)
    Prune()
    if table.getn(Alive) >= MostAlive then
        Log.Debug('wave ' .. number .. ' skipped: ' .. MostAlive .. ' enemies are alive')
        return 0
    end
    local entry = Random.Whole(table.getn(sector.entries))
    local placed, list = 0, {}
    for _, part in ipairs(WaveAt(sector.waves, number)) do
        for _ = 1, part[2] do
            if Place(part[1], faction, sector.entries[entry]) then
                placed = placed + 1
            end
        end
        table.insert(list, part[2] .. ' ' .. part[1])
    end
    Log.Info('wave ' .. number .. ' from entry ' .. entry .. ': ' .. table.concat(list, ', '))
    return placed
end

--- Lets the ones that hold attack too.
function SendAll()
    for _, enemy in ipairs(Alive) do
        enemy.Holds = false
    end
end

--- Once a second: whoever has nothing to do attacks one of the targets.
---@param targets Unit[]
function Update(targets)
    Prune()
    local count = table.getn(targets)
    if count == 0 then
        return
    end
    for _, enemy in ipairs(Alive) do
        local unit = enemy.Unit
        if not enemy.Holds and EntityCategoryContains(categories.MOBILE, unit) and unit:IsIdleState() then
            IssueAggressiveMove({ unit }, targets[Random.Whole(count)]:GetPosition())
        end
    end
end

---@return number
function CountAlive()
    Prune()
    return table.getn(Alive)
end

--- Kills what's left. A commander is removed instead, because its explosion could end the run after
--- it's won.
function KillAll()
    Prune()
    for _, enemy in ipairs(Alive) do
        if EntityCategoryContains(categories.COMMAND + categories.SUBCOMMANDER, enemy.Unit) then
            enemy.Unit:Destroy()
        else
            enemy.Unit:Kill()
        end
    end
    Alive = {}
end

--- Takes everything off the map: the players are leaving the sector.
function Clear()
    for _, unit in ipairs(Brain:GetListOfUnits(categories.ALLUNITS, false)) do
        if not IsDestroyed(unit) then
            unit:Destroy()
        end
    end
    Alive = {}
end
