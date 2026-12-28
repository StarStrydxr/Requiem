-- The commander's rules: what a player's items put on it at a gate, and what it may build.
-- What each upgrade is allowed to do is data: /mods/gatefall/data/upgrades.lua.

local Upgrades = import('/mods/gatefall/data/upgrades.lua').Upgrades

local Ras = 'ResourceAllocation'
local FragmentsForRas = 3

-- The mod can be switched on in an ordinary game, which it must leave alone.
local Running = false

-- By army: Items (upgrades, oldest first), Blueprints (upgrade -> true), Fragments (how many).
local Players = {}

local function PlayerOf(army)
    if not Players[army] then
        Players[army] = { Items = {}, Blueprints = {}, Fragments = 0 }
    end
    return Players[army]
end

--- Starts a run with nobody owning anything.
function StartRun()
    Running = true
    Players = {}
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
function GiveItem(army, unitId, upgrade)
    if RuleOf(unitId, upgrade) ~= 'start' then
        WARN('Gatefall: ' .. upgrade .. " can't be a starting upgrade of " .. unitId)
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

--- A blueprint: this upgrade can be built during a sector. The next gate strips it.
---@return boolean given
function GiveBlueprint(army, unitId, upgrade)
    if RuleOf(unitId, upgrade) ~= 'never' then
        WARN('Gatefall: there is no blueprint for ' .. upgrade .. ' of ' .. unitId)
        return false
    end
    PlayerOf(army).Blueprints[upgrade] = true
    return true
end

--- One of the three fragments of first-stage RAS. The third makes it a starting upgrade.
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
---@param enhancements table the commander's Blueprint.Enhancements
---@return string[]
function StartingUpgrades(army, enhancements)
    local items = PlayerOf(army).Items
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

--- Whether a commander may build an upgrade now. FAF's own restriction list is one for the whole
--- game, and here each player has their own.
---@param unit ACUUnit
---@param upgrade string
---@return boolean
function MayBuild(unit, upgrade)
    if not Running or unit.Brain.BrainType ~= 'Human' then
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
