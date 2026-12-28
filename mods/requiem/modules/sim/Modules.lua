-- Which base modules each player has. What they do is data: /mods/requiem/data/modules.lua.

local Data = import('/mods/requiem/data/modules.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

-- army -> ids, oldest first, and army -> id -> true for those a workshop improved
local Owned, Improved = {}, {}

function Reset(army)
    Owned[army] = {}
    Improved[army] = {}
end

function Find(id)
    for _, module in ipairs(Data.Modules) do
        if module.id == id then
            return module
        end
    end
end

function Has(army, id)
    for _, owned in ipairs(Owned[army]) do
        if owned == id then
            return true
        end
    end
    return false
end

function OwnedBy(army)
    return Owned[army]
end

function IsImproved(army, id)
    return Improved[army][id] == true
end

function Give(army, id)
    if not Has(army, id) then
        table.insert(Owned[army], id)
        Log.Info('army ' .. army .. ' has the base module ' .. id)
    end
end

function Available(army)
    local ids = {}
    for _, module in ipairs(Data.Modules) do
        if not Has(army, module.id) then
            table.insert(ids, module.id)
        end
    end
    return ids
end

--- The modules a workshop can still improve.
function Improvable(army)
    local ids = {}
    for _, id in ipairs(Owned[army]) do
        if Find(id).better and not Improved[army][id] then
            table.insert(ids, id)
        end
    end
    return ids
end

function Improve(army, id)
    Improved[army][id] = true
    Log.Info('army ' .. army .. ' improved the base module ' .. id)
end

--- What a player's modules make of a base.
---@param parts string[] the base's own parts
---@return string[]
function Apply(army, parts)
    for _, id in ipairs(Owned[army]) do
        local module = Find(id)
        local does = Improved[army][id] and module.better or module
        for _, replace in ipairs(does.replace or {}) do
            for i, part in ipairs(parts) do
                if part == replace[1] then
                    parts[i] = replace[2]
                    break
                end
            end
        end
        for _, add in ipairs(does.add or {}) do
            for _ = 1, add[2] do
                table.insert(parts, add[1])
            end
        end
    end
    return parts
end
