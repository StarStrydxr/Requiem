-- What relics do. What there are is data: /mods/requiem/data/relics.lua.

local Airlift = import('/mods/requiem/modules/sim/Airlift.lua')
local Buff = import('/lua/sim/buff.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/relics.lua')
local Enemies = import('/mods/requiem/data/enemies.lua')
local Game = import('/lua/game.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Losses = import('/mods/requiem/modules/sim/Losses.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')

-- What the relics with an effect do, before and after a workshop.
local VanguardSize = { 6, 12 }
local EscortSize = { 2, 4 }
local Tribute = { { mass = 400, energy = 0 }, { mass = 650, energy = 8000 } }
local CorpsSize = { 4, 8 }
local Earnings = { 1.25, 1.5 }
local WindsPerSector = { 1, 2 }
local SecondWindBelow = 0.25
-- Who comes with an airlift, as names in data/enemies.lua. The first can be called this many seconds after
-- arriving, and the next this long after it.
local AirliftBrings = { { { 'heavy_tank', 4 }, { 'missiles', 1 }, { 'flak', 1 } }, { { 'siege_bot', 2 }, { 'heavy_artillery', 1 } } }
local AirliftFirst, AirliftEvery = 45, 180
-- What an outpost pays with marked targets, for how many of them in a fight, and how much is seen around each.
local Bounties, OutpostSight = { { pays = 10, most = 3 }, { pays = 15, most = 4 } }, 9
local WreckWorth = { 1.5, 2 }
local FactoriesOff = { 60, 120 }
local GuardSize = { 5, 10 }
local OverchargeShare = { 0.5, 0.25 }

local Engineers = { 'uel0105', 'ual0105', 'url0105', 'xsl0105' }

-- army -> ids, oldest first, and army -> id -> true for those a workshop improved
local Owned, Improved = {}, {}

-- army -> how often second wind was used in this sector
local WindsUsed = {}

-- army -> true while its tribute hasn't come yet
local AwaitsTribute = {}

-- army -> how many seconds until it can call an airlift
local AirliftIn = {}

-- For this fight: army -> how many of its rear guard came back, what it sees outposts by (by outpost), and how many it
-- was paid for.
local Returned, Sights, Paid = {}, {}, {}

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

--- Takes a relic away from a player, with the commander upgrades it gave.
---@return boolean improved whether a workshop had
function Take(army, id)
    for i, owned in ipairs(Owned[army]) do
        if owned == id then
            table.remove(Owned[army], i)
            break
        end
    end
    local improved = Improved[army][id] == true
    Improved[army][id] = nil
    local relic = Find(id)
    for _, version in ipairs({ relic, relic.better or {} }) do
        if version.item then
            Commander.TakeItem(army, version.item[Commander.UnitIdOf(army)])
        end
    end
    return improved
end

--- The same for the newest one there is.
---@return string? id
function TakeNewest(army)
    local id = Owned[army][table.getn(Owned[army])]
    if id then
        Take(army, id)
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
    AirliftIn[army] = AirliftFirst
    Returned[army], Sights[army], Paid[army] = 0, {}, 0
    PlaceUnits(brain, Enemies.Units.tank[brain:GetFactionIndex()], VanguardSize[Level(army, 'vanguard')] or 0)
    PlaceUnits(brain, Enemies.Units.heavy_tank[brain:GetFactionIndex()], EscortSize[Level(army, 'armoured_escort')] or 0)
    PlaceUnits(brain, Engineers[brain:GetFactionIndex()], CorpsSize[Level(army, 'engineer_corps')] or 0)
end

--- How long until a player can call an airlift, or nil without the relic.
---@return number? seconds
function AirliftOf(army)
    return Has(army, 'airlift') and (AirliftIn[army] or AirliftFirst) or nil
end

--- Calls one in, if it's ready.
---@param brain AIBrain
---@param area { x0: number, y0: number, x1: number, y1: number } the part of the map that's played on
---@param to { [1]: number, [2]: number } where it lands
---@param enemy { [1]: number, [2]: number } the enemy's base, which it comes in from the other side of
---@return boolean called
function CallAirlift(army, brain, area, to, enemy)
    if AirliftOf(army) ~= 0 then
        return false
    end
    AirliftIn[army] = AirliftEvery
    local faction, ids = brain:GetFactionIndex(), {}
    for _, brings in ipairs(AirliftBrings[Level(army, 'airlift')]) do
        for _ = 1, brings[2] do
            table.insert(ids, Enemies.Units[brings[1]][faction])
        end
    end
    local x, z = brain:GetArmyStartPos()
    Airlift.Send(army, faction, ids, Airlift.Behind(area, { x, z }, enemy), to)
    Log.Info('army ' .. army .. ' called an airlift to ' .. math.floor(to[1]) .. ', ' .. math.floor(to[2]))
    return true
end

--- For how many seconds of a fight the factories of this player's opponent are switched off.
---@return number
function SabotageOf(army)
    return FactoriesOff[Level(army, 'saboteurs')] or 0
end

--- What this army's overcharges cost, as a share of what they'd cost anybody else. The enemy's commanders are asked for too.
---@return number
function OverchargeCosts(army)
    return Owned[army] and OverchargeShare[Level(army, 'capacitors')] or 1
end

--- Lets a player see the outposts that stand, and pays for those that fell.
local function WatchOutposts(army, brain)
    local bounty = Bounties[Level(army, 'marked_targets')]
    if not bounty then
        return
    end
    local standing = {}
    for _, outpost in ipairs(Strongholds.Outposts()) do
        standing[outpost.Id] = true
        if not Sights[army][outpost.Id] then
            Sights[army][outpost.Id] = ScenarioFramework.CreateVisibleAreaLocation(OutpostSight, outpost.At, 0, brain)
        end
    end
    for id, sight in pairs(Sights[army]) do
        if sight and not standing[id] then
            sight:Destroy()
            Sights[army][id] = nil
        end
    end
    local due = math.min(bounty.most, Strongholds.CountFallen()) - Paid[army]
    if due > 0 then
        Paid[army] = Paid[army] + due
        -- That file imports this one.
        import('/mods/requiem/modules/sim/Wallet.lua').Earn(army, bounty.pays * due)
        Log.Info('army ' .. army .. ' is paid for ' .. due .. ' outposts')
    end
end

--- Takes away what a player saw outposts by.
function EndSector(army)
    for _, sight in pairs(Sights[army] or {}) do
        sight:Destroy()
    end
    Sights[army] = {}
end

--- Brings back the first units that a player lost in this fight.
local function BringBack(army, brain)
    local size = GuardSize[Level(army, 'rear_guard')] or 0
    local lost = Losses.Of(army, 'Fighters')
    while Returned[army] < math.min(size, table.getn(lost)) do
        Returned[army] = Returned[army] + 1
        local id = lost[Returned[army]]
        -- As when players arrive: it may have been a gift, or captured.
        Game.IgnoreRestrictions(true)
        PlaceUnits(brain, id, 1)
        Game.IgnoreRestrictions(false)
        Log.Info('the rear guard of army ' .. army .. ' brings back a ' .. id)
    end
end

--- Reclaims more from wrecks, as an engineer or a commander of its own.
local function Scavenge(unit, multiplier)
    local GetReclaimCosts = unit.GetReclaimCosts
    unit.GetReclaimCosts = function(self, target)
        local time, energy, mass = GetReclaimCosts(self, target)
        if target.IsWreckage then
            return time, energy, mass * multiplier
        end
        return time, energy, mass
    end
end

--- What two of the relics with an effect do to engineers and commanders that are new.
local function Outfit(army, brain)
    local worth, share = WreckWorth[Level(army, 'scavenger')], OverchargeCosts(army)
    if not worth and share == 1 then
        return
    end
    for _, unit in ipairs(brain:GetListOfUnits(categories.RECLAIM + categories.COMMAND, false)) do
        if not unit.RequiemOutfit and not unit.Dead and unit:GetFractionComplete() == 1 then
            unit.RequiemOutfit = true
            if worth and EntityCategoryContains(categories.RECLAIM, unit) then
                Scavenge(unit, worth)
            end
            local overcharge = share < 1 and unit:GetWeaponByLabel('OverCharge')
            if overcharge then
                overcharge.EnergyRequired = overcharge.EnergyRequired * share
            end
        end
    end
end

--- Once a second: buffs units that are new, and watches the commander.
---@param brain AIBrain
function Update(army, brain)
    WatchOutposts(army, brain)
    BringBack(army, brain)
    Outfit(army, brain)
    for _, id in ipairs(Owned[army]) do
        local relic = Find(id)
        local now = Improved[army][id] and relic.better or relic
        if relic.buff or relic.damage or relic.veteran then
            for _, unit in ipairs(brain:GetListOfUnits(relic.on(), false)) do
                unit.RequiemRelics = unit.RequiemRelics or {}
                if not unit.RequiemRelics[id] and not unit.Dead and unit:GetFractionComplete() == 1 then
                    unit.RequiemRelics[id] = true
                    if now.damage then
                        Sharpen(unit, now.damage)
                    end
                    if now.buff then
                        Buff.ApplyBuff(unit, BuffName(id, Improved[army][id]))
                    end
                    if now.veteran and unit.Blueprint.VetEnabled and unit.VetLevel < now.veteran then
                        unit:AddVetExperience(unit.Blueprint.VetThresholds[now.veteran], true)
                    end
                end
            end
        end
    end
    AirliftIn[army] = math.max(0, (AirliftIn[army] or 0) - 1)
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
