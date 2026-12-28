-- The ready-made base a player gates in with. What's in it is data: /mods/gatefall/data/bases.lua.

local Bases = import('/mods/gatefall/data/bases.lua')

--- Every part of the base at a stop, one entry for each unit.
---@param act number
---@param stop number
---@return string[]
function PartsAt(act, stop)
    local parts = {}
    for _, step in ipairs(Bases.Steps) do
        if step.act < act or (step.act == act and step.stop <= stop) then
            for _, add in ipairs(step.adds) do
                for _ = 1, add[2] do
                    table.insert(parts, add[1])
                end
            end
        end
    end
    return parts
end

--- The unit a faction uses for a part, or nil for a faction without bases.
---@param faction number FAF's faction index
---@param part string
---@return string?
function UnitIdOf(faction, part)
    local prefix = Bases.Prefixes[faction]
    return prefix and prefix .. Bases.Parts[part]
end

--- Places a player's base around their start position.
---@param brain AIBrain
---@param act number
---@param stop number
---@return number placed how many units
function Place(brain, act, stop)
    local x, z = brain:GetArmyStartPos()
    local faction = brain:GetFactionIndex()
    local placed = 0
    for _, part in ipairs(PartsAt(act, stop)) do
        local id = UnitIdOf(faction, part)
        local unit
        if id and part == 'mex' then
            unit = brain:CreateResourceBuildingNearest(id, x, z)
        elseif id then
            unit = brain:CreateUnitNearSpot(id, x, z)
        end
        if unit then
            placed = placed + 1
        else
            WARN('Gatefall: no place for ' .. part .. ' of ' .. brain.Nickname)
        end
    end
    return placed
end
