-- What each player may build. The technologies are data: /mods/requiem/data/tech.lua.

local ScenarioFramework = import('/lua/scenarioframework.lua')
local Data = import('/mods/requiem/data/tech.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

-- army -> ids, oldest first
local Owned = {}

--- A new run: the player is back to what everyone starts with.
function Reset(army)
    Owned[army] = {}
    ScenarioFramework.AddRestriction(army, categories.ALLUNITS)
    ScenarioFramework.RemoveRestriction(army, Data.Start(), true)
end

function Find(id)
    for _, technology in ipairs(Data.Technologies) do
        if technology.id == id then
            return technology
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

--- Technologies can't be improved. Relics and base modules, which are asked the same, can.
function IsImproved()
    return false
end

function Give(army, id)
    if Has(army, id) then
        return
    end
    table.insert(Owned[army], id)
    ScenarioFramework.RemoveRestriction(army, Find(id).units())
    Log.Info('army ' .. army .. ' unlocked ' .. id)
end

--- From this act on, more of them are offered.
local Act = 1

function StartAct(act)
    Act = act
end

--- The technologies a player could be offered now.
---@param hasRelic fun(army: number, id: string): boolean
---@return string[]
function Available(army, hasRelic)
    local ids = {}
    for _, technology in ipairs(Data.Technologies) do
        if not Has(army, technology.id) then
            local usable = not technology.needs
            local early = Act < (technology.act or 1)
            for _, need in ipairs(technology.needs or {}) do
                usable = usable or Has(army, need) or hasRelic(army, need)
            end
            if usable and not early then
                table.insert(ids, technology.id)
            end
        end
    end
    return ids
end
