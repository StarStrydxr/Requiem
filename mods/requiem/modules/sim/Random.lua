-- Requiem's only source of random numbers. They come from the run's seed, so every player's game
-- rolls the same, and a run that's continued later rolls what it would have rolled.
--
-- The original game's Lua has 24 bits for whole numbers, too few for the usual generators.
-- This one (Wichmann and Hill, 1982) never goes above 6 million.

local a, b, c = 1, 1, 1

---@param seed number a whole number from 1 to 30000
function Seed(seed)
    a = 1 + math.mod(seed, 30000)
    b = 1 + math.mod(seed * 3, 30000)
    c = 1 + math.mod(seed * 7, 30000)
    -- The first few numbers of neighbouring seeds are alike.
    for _ = 1, 10 do
        Next()
    end
end

--- Where the numbers are, for a saved run.
---@return number[]
function State()
    return { a, b, c }
end

--- Goes back to where `State` said.
---@return boolean fine
function Restore(state)
    if type(state) ~= 'table' then
        return false
    end
    for i, modulus in ipairs({ 30269, 30307, 30323 }) do
        local value = state[i]
        if type(value) ~= 'number' or value ~= math.floor(value) or value < 0 or value >= modulus then
            return false
        end
    end
    a, b, c = state[1], state[2], state[3]
    return true
end

--- A number from 0 up to, not including, 1.
function Next()
    a = math.mod(171 * a, 30269)
    b = math.mod(172 * b, 30307)
    c = math.mod(170 * c, 30323)
    return math.mod(a / 30269 + b / 30307 + c / 30323, 1)
end

--- A whole number from 1 to n.
function Whole(n)
    return math.min(n, 1 + math.floor(Next() * n))
end

--- A new list of up to `count` entries of `list`, in a random order.
function Some(list, count)
    local left, picked = {}, {}
    for _, entry in ipairs(list) do
        table.insert(left, entry)
    end
    while table.getn(picked) < count and table.getn(left) > 0 do
        table.insert(picked, table.remove(left, Whole(table.getn(left))))
    end
    return picked
end
