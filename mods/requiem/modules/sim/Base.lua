-- The ready-made base a player gates in with. What's in it is data: /mods/requiem/data/bases.lua.

local Bases = import('/mods/requiem/data/bases.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')

-- What stands on a deposit.
local OnDeposit = { mex = true, t2Mex = true, hydro = true }

--- Every part of the base at a stop, one entry for each unit.
---@param act number
---@param stop number
---@return string[]
function PartsAt(act, stop)
    local parts = {}
    local reached = 0
    for number, step in ipairs(Bases.Steps) do
        if step.act < act or (step.act == act and step.stop <= stop) then
            reached = number
        end
    end
    -- Whatever a burden takes, the first step is always there.
    reached = math.max(1, reached - Burdens.Of('stepsBehind', 0))
    for number, step in ipairs(Bases.Steps) do
        if number <= reached then
            for _, add in ipairs(step.adds) do
                for _ = 1, add[2] do
                    table.insert(parts, add[1])
                end
            end
        end
    end
    return parts
end

--- What a player's base has: its own parts, changed by the player's modules. What needs a deposit
--- comes first, before anything else can be put on one.
---@param army number
---@return string[]
function PartsOf(army, act, stop)
    local parts = Modules.Apply(army, PartsAt(act, stop))
    local sorted = {}
    for _, first in ipairs({ true, false }) do
        for _, part in ipairs(parts) do
            if (OnDeposit[part] or false) == first then
                table.insert(sorted, part)
            end
        end
    end
    return sorted
end

--- The unit a faction uses for a part, or nil for a faction without bases.
---@param faction number FAF's faction index
---@param part string
---@return string?
function UnitIdOf(faction, part)
    local prefix = Bases.Prefixes[faction]
    return prefix and prefix .. Bases.Parts[part]
end

--- Which way the enemy is, as a step of length 1.
local function Towards(at, enemy)
    local dx, dz = enemy[1] - at[1], enemy[2] - at[2]
    local length = math.max(1, math.sqrt(dx * dx + dz * dz))
    return dx / length, dz / length
end

--- Places a player's base around their start position, with its defences towards the enemy. The caller
--- lifts build restrictions first (`IgnoreRestrictions`), because a base has parts that nobody has unlocked.
---@param brain AIBrain
---@param act number
---@param stop number
---@param enemy { [1]: number, [2]: number } where the enemy's base is
---@return number placed how many units
function Place(brain, act, stop, enemy)
    local x, z = brain:GetArmyStartPos()
    local ahead, across = Towards({ x, z }, enemy)
    local faction = brain:GetFactionIndex()
    local placed, counts = 0, {}
    --- Puts something so far towards the enemy and so far to the side.
    local function Put(part, forward, side)
        return brain:CreateUnitNearSpot(UnitIdOf(faction, part), x + ahead * forward - across * side, z + across * forward + ahead * side)
    end
    for _, part in ipairs(PartsOf(brain.Army, act, stop)) do
        local id = UnitIdOf(faction, part)
        local unit
        if id and OnDeposit[part] then
            unit = brain:CreateResourceBuildingNearest(id, x, z)
        elseif id then
            local place = Bases.SpotOf[part] or part
            counts[place] = (counts[place] or 0) + 1
            local spots = Bases.Spots[place]
            local spot = spots[math.min(counts[place], table.getn(spots))]
            unit = Put(part, spot[1], spot[2])
            for _, wall in ipairs(Bases.Walled[part] and Bases.Walls or {}) do
                Put('wall', spot[1] + wall[1], spot[2] + wall[2])
            end
        end
        if unit then
            placed = placed + 1
        else
            Log.Error('no place for ' .. part .. ' of ' .. brain.Nickname)
        end
    end
    return placed
end
