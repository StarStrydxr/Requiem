-- What relics do. What there are is data: /mods/requiem/data/relics.lua.

local Buff = import('/lua/sim/buff.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/data/enemies.lua')
local Data = import('/mods/requiem/data/relics.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

local VanguardSize = 6
local SecondWindBelow = 0.25

-- army -> ids, oldest first
local Owned = {}

-- army -> whether second wind has been used in this sector
local WindUsed = {}

for _, relic in ipairs(Data.Relics) do
    if relic.buff then
        BuffBlueprint {
            Name = 'Requiem_' .. relic.id,
            DisplayName = relic.name,
            BuffType = 'REQUIEM_' .. string.upper(relic.id),
            Stacks = 'REPLACE',
            Duration = -1,
            Affects = relic.buff,
        }
    end
end

function Reset(army)
    Owned[army] = {}
end

function Find(id)
    for _, relic in ipairs(Data.Relics) do
        if relic.id == id then
            return relic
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

function Give(army, id)
    if Has(army, id) then
        return
    end
    local item = Find(id).item
    if item then
        local unitId = Commander.UnitOf(army).UnitId
        if not item[unitId] then
            Log.Info(id .. ' does nothing for ' .. unitId)
            return
        end
        Commander.GiveItem(army, unitId, item[unitId])
    end
    table.insert(Owned[army], id)
    Log.Info('army ' .. army .. ' took ' .. id)
end

--- The relics a player could be offered now.
---@return string[]
function Available(army)
    local unit = Commander.UnitOf(army)
    local ids = {}
    for _, relic in ipairs(Data.Relics) do
        if not Has(army, relic.id) then
            local item = relic.item and relic.item[unit.UnitId]
            if not relic.item or item and Commander.Fits(army, unit.Blueprint.Enhancements, item) then
                table.insert(ids, relic.id)
            end
        end
    end
    return ids
end

--- The player has gated into a sector.
---@param brain AIBrain
function OnSector(army, brain)
    WindUsed[army] = false
    if Has(army, 'vanguard') then
        local x, z = brain:GetArmyStartPos()
        local id = Enemies.Units.tank[brain:GetFactionIndex()]
        for _ = 1, VanguardSize do
            if not brain:CreateUnitNearSpot(id, x, z) then
                Log.Error('no place for a vanguard tank of ' .. brain.Nickname)
            end
        end
    end
end

--- Once a second: buffs units that are new, and watches the commander.
---@param brain AIBrain
function Update(army, brain)
    for _, id in ipairs(Owned[army]) do
        local relic = Find(id)
        if relic.buff then
            for _, unit in ipairs(brain:GetListOfUnits(relic.on(), false)) do
                unit.RequiemRelics = unit.RequiemRelics or {}
                if not unit.RequiemRelics[id] and not unit.Dead and unit:GetFractionComplete() == 1 then
                    unit.RequiemRelics[id] = true
                    Buff.ApplyBuff(unit, 'Requiem_' .. id)
                end
            end
        end
    end
    if Has(army, 'second_wind') and not WindUsed[army] and Commander.IsAlive(army) then
        local unit = Commander.UnitOf(army)
        if unit:GetHealth() < unit:GetMaxHealth() * SecondWindBelow then
            WindUsed[army] = true
            unit:SetHealth(unit, unit:GetMaxHealth())
            Log.Info('second wind repaired army ' .. army .. "'s commander")
        end
    end
end
