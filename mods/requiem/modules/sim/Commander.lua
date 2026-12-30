-- The commander's rules: what a player's items put on it at a gate, and what it may build.
-- What each upgrade is allowed to do is data: /mods/requiem/data/upgrades.lua.

local Data = import('/mods/requiem/data/upgrades.lua')
local Upgrades = Data.Upgrades
local Log = import('/mods/requiem/modules/sim/Log.lua')

local Ras = 'ResourceAllocation'

-- How many fragments of it there are to find. A longer run has more (modules/sim/Route.lua).
local FragmentsForRas = 3

-- The mod can be switched on in an ordinary game, which it must leave alone.
local Running = false

-- By army: UnitId and Enhancements (its commander's, from the blueprint), Items (upgrades, oldest
-- first), Blueprints (upgrade -> true), Fragments (how many), Unit (the commander, once there is one),
-- Experience (its veterancy when it last left a sector), Name and Icon (who it is, if anybody was chosen).
local Players = {}

local function PlayerOf(army)
    if not Players[army] then
        Players[army] = { Items = {}, Blueprints = {}, Fragments = 0 }
    end
    return Players[army]
end

--- Starts a run with nobody owning anything.
---@param fragments number how many fragments first-stage RAS takes
function StartRun(fragments)
    Running = true
    FragmentsForRas = fragments
    Players = {}
end

--- Tells which commander a player has. Everything about its upgrades comes from its blueprint, so
--- that a player whose commander is dead can still be offered some.
function Enlist(army, unitId, enhancements)
    local player = PlayerOf(army)
    player.UnitId = unitId
    player.Enhancements = enhancements
end

--- Says who a player's commander is.
---@param name string
---@param icon string a file in textures/icons
function Introduce(army, name, icon)
    local player = PlayerOf(army)
    player.Name, player.Icon = name, icon
end

--- Who a player's commander is, or nil if nobody was chosen.
---@return string? name
---@return string? icon
function WhoIs(army)
    return PlayerOf(army).Name, PlayerOf(army).Icon
end

---@return string
function UnitIdOf(army)
    return PlayerOf(army).UnitId
end

--- What an upgrade may do: 'start', 'never', 'ras', or 'unlisted'.
---@param unitId string
---@param upgrade string
---@return string
function RuleOf(unitId, upgrade)
    local rules = Upgrades[string.lower(unitId)]
    return rules and rules[upgrade] or 'unlisted'
end

--- An item: this upgrade is on the commander at the start of every sector from now on.
---@return boolean given false if it can't be a starting upgrade, or the player has it
function GiveItem(army, upgrade)
    local unitId = UnitIdOf(army)
    if RuleOf(unitId, upgrade) ~= 'start' then
        Log.Error(upgrade .. " can't be a starting upgrade of " .. unitId)
        return false
    end
    local items = PlayerOf(army).Items
    for _, owned in ipairs(items) do
        if owned == upgrade then
            return false
        end
    end
    table.insert(items, upgrade)
    return true
end

--- Takes an item back: the next commander arrives without it.
function TakeItem(army, upgrade)
    local items = PlayerOf(army).Items
    for i, owned in ipairs(items) do
        if owned == upgrade then
            table.remove(items, i)
            return
        end
    end
end

--- A blueprint: this upgrade can be built during a sector. The next gate strips it.
---@return boolean given
function GiveBlueprint(army, upgrade)
    local unitId = UnitIdOf(army)
    if RuleOf(unitId, upgrade) ~= 'never' then
        Log.Error('there is no blueprint for ' .. upgrade .. ' of ' .. unitId)
        return false
    end
    PlayerOf(army).Blueprints[upgrade] = true
    return true
end

--- The blueprints a player doesn't have yet, in an order that's the same for everyone.
---@return string[]
function BlueprintsFor(army)
    local player = PlayerOf(army)
    local upgrades = {}
    for upgrade, rule in pairs(Upgrades[player.UnitId]) do
        if rule == 'never' and not player.Blueprints[upgrade] then
            table.insert(upgrades, upgrade)
        end
    end
    table.sort(upgrades)
    return upgrades
end

--- What players call an upgrade that a blueprint unlocks.
function NameOf(army, upgrade)
    return Data.Names[UnitIdOf(army)][upgrade]
end

---@return number
function FragmentsNeeded()
    return FragmentsForRas
end

--- One of the fragments of first-stage RAS. The last makes it a starting upgrade.
---@return number fragments how many the player has now
function GiveRasFragment(army)
    local player = PlayerOf(army)
    if player.Fragments < FragmentsForRas then
        player.Fragments = player.Fragments + 1
        if player.Fragments == FragmentsForRas then
            table.insert(player.Items, Ras)
        end
    end
    return player.Fragments
end

--- An upgrade and everything it needs first, in the order they're built.
local function Chain(enhancements, upgrade)
    local chain = {}
    while upgrade and enhancements[upgrade] do
        table.insert(chain, 1, upgrade)
        upgrade = enhancements[upgrade].Prerequisite
    end
    return chain
end

local function Contains(list, value)
    for _, v in ipairs(list) do
        if v == value then
            return true
        end
    end
    return false
end

--- What to put on a player's new commander at a gate, in order. Two items that want the same slot
--- can't both be on: the newer one is.
---@param army number
---@return string[]
function StartingUpgrades(army)
    local items = PlayerOf(army).Items
    local enhancements = PlayerOf(army).Enhancements
    local taken = {} -- slot -> the chain that has it
    local upgrades = {}
    for i = table.getn(items), 1, -1 do
        local chain = Chain(enhancements, items[i])
        local slot = enhancements[items[i]] and enhancements[items[i]].Slot
        local other = taken[slot]
        -- An older item can still build on what a newer one put in its slot (nano-repair on stealth).
        if slot and (not other or Contains(chain, other[table.getn(other)])) then
            for _, upgrade in ipairs(chain) do
                if not Contains(upgrades, upgrade) then
                    table.insert(upgrades, upgrade)
                end
            end
            taken[slot] = chain
        end
    end
    return upgrades
end

--- Whether an upgrade fits beside what the player's items already put on: false if it would take
--- another item's slot. Rewards offer only those that fit.
---@return boolean
function Fits(army, upgrade)
    local enhancements = PlayerOf(army).Enhancements
    if not enhancements[upgrade] then
        return false
    end
    for _, owned in ipairs(PlayerOf(army).Items) do
        if enhancements[owned].Slot == enhancements[upgrade].Slot
            and not Contains(Chain(enhancements, owned), upgrade)
            and not Contains(Chain(enhancements, upgrade), owned) then
            return false
        end
    end
    return true
end

--- Whether a commander may build an upgrade now. FAF's own restriction list is one for the whole
--- game, and here each player has their own.
---@param unit ACUUnit
---@param upgrade string
---@return boolean
function MayBuild(unit, upgrade)
    -- The enemy's commanders have what they come with.
    if not Running or not PlayerOf(unit.Army).UnitId then
        return true
    end
    -- Taking an upgrade off is how the build menu frees a slot.
    if string.sub(upgrade, -6) == 'Remove' then
        return true
    end
    local player = PlayerOf(unit.Army)
    local enhancements = unit.Blueprint.Enhancements
    for _, owned in ipairs(player.Items) do
        if Contains(Chain(enhancements, owned), upgrade) then
            return true
        end
    end
    -- A blueprint covers what its upgrade needs first too, but never first-stage RAS.
    if RuleOf(unit.UnitId, upgrade) == 'ras' then
        return false
    end
    for owned in pairs(player.Blueprints) do
        if Contains(Chain(enhancements, owned), upgrade) then
            return true
        end
    end
    return false
end

--- The upgrades a player can't build now, for the interface to hide.
---@return table<string, true>
function Locked(army)
    local unit = PlayerOf(army).Unit
    local locked = {}
    if unit and not IsDestroyed(unit) then
        for upgrade in pairs(PlayerOf(army).Enhancements) do
            if upgrade ~= 'Slots' and not MayBuild(unit, upgrade) then
                locked[upgrade] = true
            end
        end
    end
    return locked
end

--- The player's commander, dead or alive.
---@return ACUUnit?
function UnitOf(army)
    return PlayerOf(army).Unit
end

---@return boolean
function IsAlive(army)
    local unit = PlayerOf(army).Unit
    return unit ~= nil and not IsDestroyed(unit) and not unit.Dead
end

--- Whether the player had a commander here and lost it.
---@return boolean
function HasFallen(army)
    return PlayerOf(army).Unit ~= nil and not IsAlive(army)
end

--- Notes what the commander keeps of a sector: its veterancy.
function Remember(army)
    local player = PlayerOf(army)
    if IsAlive(army) then
        player.Experience = player.Unit.VetExperience
    end
end

local function Equip(unit, army)
    -- An upgrade put on before the commander shows would show before the rest of it.
    WaitSeconds(2.5)
    if IsDestroyed(unit) or unit.Dead then
        return
    end
    local upgrades = StartingUpgrades(army)
    for _, upgrade in ipairs(upgrades) do
        unit:CreateEnhancement(upgrade)
    end
    unit:SetHealth(unit, unit:GetMaxHealth())
    Log.Info('army ' .. army .. "'s commander arrived with " .. (table.getn(upgrades) == 0 and 'no upgrades' or table.concat(upgrades, ', ')))
end

--- Gates in a new commander at the player's start position. A new one, not the old one moved, so
--- that no upgrade and no damage can survive.
---@param brain AIBrain
---@param alone boolean nobody else plays, so it needn't say whose it is
function GateIn(army, brain, alone)
    local player = PlayerOf(army)
    local unit = CreateInitialArmyUnit(brain.Name, player.UnitId)
    player.Unit = unit
    brain.CDR = unit
    unit:SetCustomName(player.Name and player.Name .. (alone and '' or ' (' .. brain.Nickname .. ')') or brain.Nickname)
    if player.Experience and player.Experience > 0 then
        unit:AddVetExperience(player.Experience, true)
    end
    unit:PlayCommanderWarpInEffect()
    ForkThread(Equip, unit, army)
end

--- For a saved run.
function Pack(army)
    local player = PlayerOf(army)
    local blueprints = {}
    for upgrade in pairs(player.Blueprints) do
        table.insert(blueprints, upgrade)
    end
    table.sort(blueprints)
    return { UnitId = player.UnitId, Items = player.Items, Blueprints = blueprints, Fragments = player.Fragments, Experience = player.Experience,
        Name = player.Name, Icon = player.Icon }
end

--- Takes what `Pack` returned, once it's been through a player's profile. A player could have changed
--- it, so what the rules don't allow is refused.
---@return boolean fine
function Unpack(army, saved)
    local player = PlayerOf(army)
    if type(saved) ~= 'table' or saved.UnitId ~= player.UnitId or type(saved.Items) ~= 'table' or type(saved.Blueprints) ~= 'table'
        or type(saved.Fragments) ~= 'number' or saved.Fragments < 0 or saved.Fragments > FragmentsForRas then
        return false
    end
    for _, upgrade in ipairs(saved.Blueprints) do
        if not GiveBlueprint(army, upgrade) then
            return false
        end
    end
    for _, upgrade in ipairs(saved.Items) do
        -- First-stage RAS comes with its fragments, in the place it was in.
        if upgrade == Ras then
            if saved.Fragments ~= FragmentsForRas then
                return false
            end
            table.insert(player.Items, Ras)
        elseif not GiveItem(army, upgrade) then
            return false
        end
    end
    player.Fragments = saved.Fragments
    player.Experience = type(saved.Experience) == 'number' and math.max(0, saved.Experience) or nil
    -- Runs saved in v0.3.0 don't have these.
    local Avatars = import('/mods/requiem/modules/sim/Avatars.lua')
    player.Name = Avatars.CleanName(saved.Name)
    player.Icon = player.Name and (Avatars.CleanIcon(saved.Icon) or 'commander') or nil
    return true
end
