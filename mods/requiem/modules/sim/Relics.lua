-- What relics do. What there are is data: /mods/requiem/data/relics.lua.

local Buff = import('/lua/sim/buff.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/relics.lua')
local Enemies = import('/mods/requiem/data/enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

-- What the relics with an effect do, before and after a workshop.
local VanguardSize = { 6, 12 }
local EscortSize = { 2, 4 }
local Tribute = { { mass = 400, energy = 0 }, { mass = 650, energy = 8000 } }
local CorpsSize = { 4, 8 }
local Earnings = { 1.25, 1.5 }
local WindsPerSector = { 1, 2 }
local SecondWindBelow = 0.25

local Engineers = { 'uel0105', 'ual0105', 'url0105', 'xsl0105' }

-- army -> ids, oldest first, and army -> id -> true for those a workshop improved
local Owned, Improved = {}, {}

-- army -> how often second wind was used in this sector
local WindsUsed = {}

-- army -> true while its tribute hasn't come yet
local AwaitsTribute = {}

local function BuffName(id, improved)
    return 'Requiem_' .. id .. (improved and '_improved' or '')
end

for _, relic in ipairs(Data.Relics) do
    for _, version in ipairs({ { relic.buff, false }, { relic.better and relic.better.buff, true } }) do
        if version[1] then
            BuffBlueprint {
                Name = BuffName(relic.id, version[2]),
                DisplayName = relic.name,
                BuffType = 'REQUIEM_' .. string.upper(relic.id),
                Stacks = 'REPLACE',
                Duration = -1,
                Affects = version[1],
            }
        end
    end
end

function Reset(army)
    Owned[army] = {}
    Improved[army] = {}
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

function IsImproved(army, id)
    return Improved[army][id] == true
end

--- 1, or 2 once it's improved. 0 without the relic.
local function Level(army, id)
    return Has(army, id) and (Improved[army][id] and 2 or 1) or 0
end

function Give(army, id)
    if Has(army, id) then
        return
    end
    local item = Find(id).item
    if item then
        local upgrade = item[Commander.UnitIdOf(army)]
        if not upgrade then
            Log.Info(id .. ' does nothing for ' .. Commander.UnitIdOf(army))
            return
        end
        Commander.GiveItem(army, upgrade)
    end
    table.insert(Owned[army], id)
    Log.Info('army ' .. army .. ' took ' .. id)
end

--- Takes a player's newest relic away, with the commander upgrades it gave.
---@return string? id
function TakeNewest(army)
    local id = table.remove(Owned[army])
    if not id then
        return
    end
    Improved[army][id] = nil
    local relic = Find(id)
    for _, version in ipairs({ relic, relic.better or {} }) do
        if version.item then
            Commander.TakeItem(army, version.item[Commander.UnitIdOf(army)])
        end
    end
    return id
end

--- Whether a relic does anything for a player's faction and its commander.
---@return boolean
function Suits(army, id)
    local relic = Find(id)
    if relic.faction and relic.faction ~= import('/mods/requiem/modules/sim/Record.lua').FactionOf(army) then
        return false
    end
    return not relic.item or relic.item[Commander.UnitIdOf(army)] ~= nil
end

--- The relics a player could be offered now.
---@return string[]
function Available(army)
    -- That file imports this one, so it can't be asked for any earlier.
    local level = import('/mods/requiem/modules/sim/Record.lua').LevelOf(army)
    local ids = {}
    for _, relic in ipairs(Data.Relics) do
        if not Has(army, relic.id) and Suits(army, relic.id) and (relic.level or 0) <= level then
            if not relic.item or Commander.Fits(army, relic.item[Commander.UnitIdOf(army)]) then
                table.insert(ids, relic.id)
            end
        end
    end
    return ids
end

--- The relics a workshop can still improve.
---@return string[]
function Improvable(army)
    local ids = {}
    for _, id in ipairs(Owned[army]) do
        local better = Find(id).better
        if better and not Improved[army][id] and (not better.item or better.item[Commander.UnitIdOf(army)]) then
            table.insert(ids, id)
        end
    end
    return ids
end

function Improve(army, id)
    Improved[army][id] = true
    local better = Find(id).better
    if better.item then
        Commander.GiveItem(army, better.item[Commander.UnitIdOf(army)])
    end
    Log.Info('army ' .. army .. ' improved ' .. id)
end

--- What a player's earnings are multiplied by.
---@return number
function EarningsOf(army)
    return Earnings[Level(army, 'quartermaster')] or 1
end

--- Places units for a player around where they arrived.
function PlaceUnits(brain, id, count)
    local x, z = brain:GetArmyStartPos()
    for _ = 1, count do
        if not brain:CreateUnitNearSpot(id, x, z) then
            Log.Error('no place for ' .. id .. ' of ' .. brain.Nickname)
        end
    end
end

--- Makes every weapon of a unit do more damage. FAF's `Damage` buff can't be used: it changes a number
--- that projectiles don't look at, and it fails on units with a weapon that does no damage.
local function Sharpen(unit, multiplier)
    for i = 1, unit:GetWeaponCount() do
        local weapon = unit:GetWeapon(i)
        local damage = weapon.Blueprint.Damage or 0
        if damage > 0 and weapon.Label ~= 'DeathWeapon' and weapon.Label ~= 'DeathImpact' then
            weapon:AddDamageMod(damage * (multiplier - 1))
        end
    end
end

--- The player has gated into a sector.
---@param brain AIBrain
function OnSector(army, brain)
    WindsUsed[army] = 0
    AwaitsTribute[army] = true
    PlaceUnits(brain, Enemies.Units.tank[brain:GetFactionIndex()], VanguardSize[Level(army, 'vanguard')] or 0)
    PlaceUnits(brain, Enemies.Units.heavy_tank[brain:GetFactionIndex()], EscortSize[Level(army, 'armoured_escort')] or 0)
    PlaceUnits(brain, Engineers[brain:GetFactionIndex()], CorpsSize[Level(army, 'engineer_corps')] or 0)
end

--- Once a second: buffs units that are new, and watches the commander.
---@param brain AIBrain
function Update(army, brain)
    for _, id in ipairs(Owned[army]) do
        local relic = Find(id)
        local now = Improved[army][id] and relic.better or relic
        if relic.buff or relic.damage then
            for _, unit in ipairs(brain:GetListOfUnits(relic.on(), false)) do
                unit.RequiemRelics = unit.RequiemRelics or {}
                if not unit.RequiemRelics[id] and not unit.Dead and unit:GetFractionComplete() == 1 then
                    unit.RequiemRelics[id] = true
                    if now.damage then
                        Sharpen(unit, now.damage)
                    else
                        Buff.ApplyBuff(unit, BuffName(id, Improved[army][id]))
                    end
                end
            end
        end
    end
    -- Not as they arrive: what can hold it is only counted a moment later.
    local tribute = Tribute[Level(army, 'tribute')]
    if AwaitsTribute[army] and tribute then
        brain:GiveResource('MASS', tribute.mass)
        brain:GiveResource('ENERGY', tribute.energy)
    end
    AwaitsTribute[army] = nil
    local winds = WindsPerSector[Level(army, 'second_wind')]
    if winds and WindsUsed[army] < winds and Commander.IsAlive(army) then
        local unit = Commander.UnitOf(army)
        if unit:GetHealth() < unit:GetMaxHealth() * SecondWindBelow then
            WindsUsed[army] = WindsUsed[army] + 1
            unit:SetHealth(unit, unit:GetMaxHealth())
            Log.Info('second wind repaired army ' .. army .. "'s commander")
        end
    end
end
