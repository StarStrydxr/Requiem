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

--- Places a player's base around their start position. The caller lifts build restrictions first
--- (`IgnoreRestrictions`), because a base has parts that nobody has unlocked.
---@param brain AIBrain
---@param act number
---@param stop number
---@return number placed how many units
function Place(brain, act, stop)
    local x, z = brain:GetArmyStartPos()
    local faction = brain:GetFactionIndex()
    local placed = 0
    for _, part in ipairs(PartsOf(brain.Army, act, stop)) do
        local id = UnitIdOf(faction, part)
        local unit
        if id and OnDeposit[part] then
            unit = brain:CreateResourceBuildingNearest(id, x, z)
        elseif id then
            unit = brain:CreateUnitNearSpot(id, x, z)
        end
        if unit then
            placed = placed + 1
        else
            Log.Error('no place for ' .. part .. ' of ' .. brain.Nickname)
        end
    end
    return placed
end
