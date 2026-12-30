-- What each player may build. The technologies are data: /mods/requiem/data/tech.lua.

local ScenarioFramework = import('/lua/scenarioframework.lua')
local Data = import('/mods/requiem/data/tech.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

-- army -> ids, oldest first
local Owned = {}

-- army -> what it began in this fight of a technology that allows only one: { Unit, Done (how much of it was
-- finished a second ago) }
local Begun = {}

--- Lets a player build what everyone can, and what they've unlocked.
local function Restrict(army)
    ScenarioFramework.AddRestriction(army, categories.ALLUNITS)
    ScenarioFramework.RemoveRestriction(army, Data.Start(), true)
    for _, id in ipairs(Owned[army]) do
        local technology = Find(id)
        if not (technology.once and Begun[army] and Begun[army].Closed) then
            ScenarioFramework.RemoveRestriction(army, technology.units(), true)
        end
    end
end

--- A new run: the player is back to what everyone starts with.
function Reset(army)
    Owned[army] = {}
    Begun[army] = nil
    Restrict(army)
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

--- Takes one away.
---@return boolean improved never: technologies can't be
function Take(army, id)
    for i, owned in ipairs(Owned[army]) do
        if owned == id then
            table.remove(Owned[army], i)
            Restrict(army)
            Log.Info('army ' .. army .. ' gave up ' .. id)
            break
        end
    end
    return false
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

--- The player has gated into a sector: what they can have one of in a fight, they can build again.
function StartFight(army)
    local closed = Begun[army] and Begun[army].Closed
    Begun[army] = nil
    if closed then
        Restrict(army)
    end
end

--- Once a second: watches over a technology that allows one unit in every fight, and pays its share of it.
---@param brain AIBrain
function Update(army, brain)
    for _, id in ipairs(Owned[army]) do
        local technology = Find(id)
        if technology.once then
            local units = technology.units()
            local begun = Begun[army]
            for _, unit in ipairs(brain:GetListOfUnits(units, false)) do
                if not begun and not unit.Dead then
                    begun = { Unit = unit, Done = 0 }
                    Begun[army] = begun
                    -- It costs a third. Whoever took it apart, or lost it at home, would make a profit.
                    unit:SetReclaimable(false)
                    unit.CreateWreckage = function() end
                    Log.Info('army ' .. army .. ' begins ' .. unit.UnitId)
                elseif begun and unit ~= begun.Unit and unit:GetFractionComplete() < 1 then
                    unit:Destroy()
                end
            end
            if begun and not begun.Closed then
                local unit = begun.Unit
                local gone = IsDestroyed(unit) or unit.Dead
                local done = gone and begun.Done or unit:GetFractionComplete()
                local costs = unit.Blueprint.Economy
                brain:GiveResource('MASS', costs.BuildCostMass * (done - begun.Done) * technology.paid)
                brain:GiveResource('ENERGY', costs.BuildCostEnergy * (done - begun.Done) * technology.paid)
                begun.Done = done
                -- Not before it's finished: FAF destroys a unit that isn't allowed at that moment.
                if gone or done == 1 then
                    begun.Closed = true
                    ScenarioFramework.AddRestriction(army, units)
                end
            end
        end
    end
end
