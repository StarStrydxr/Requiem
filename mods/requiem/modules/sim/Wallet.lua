-- Coalition Coins (CC), the run's money. Each player has their own.

local Relics = import('/mods/requiem/modules/sim/Relics.lua')

local Balance = {}

function Set(army, amount)
    Balance[army] = amount
end

---@return number
function Of(army)
    return Balance[army]
end

--- What a player earns, which a relic can raise.
---@return number earned
function Earn(army, amount)
    local earned = math.floor(amount * Relics.EarningsOf(army))
    Balance[army] = Balance[army] + earned
    return earned
end

---@return boolean paid
function Pay(army, amount)
    if amount < 0 or Balance[army] < amount then
        return false
    end
    Balance[army] = Balance[army] - amount
    return true
end

--- Hands coins to another player. They aren't earned again.
---@return boolean given
function Give(army, other, amount)
    if not Balance[other] or army == other or not Pay(army, amount) then
        return false
    end
    Balance[other] = Balance[other] + amount
    return true
end
