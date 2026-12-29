-- What a player's service to a faction is worth. It's earned in every mode, by whoever gated into a fight
-- that was won, for the faction they played, and it stays from run to run (modules/sim/Record.lua).
--
-- What a level opens says so itself: commanders in data/commanders.lua, and relics of one faction in
-- data/relics.lua. Every level opens one of them.

Pays = { fight = 2, elite = 3, boss = 6 }

-- What it takes in all to reach each level. An act of five stops is worth about 13.
Levels = { 0, 10, 24, 40, 60, 80 }

---@param points number
---@return number level
function LevelOf(points)
    local level = 1
    for number, needed in ipairs(Levels) do
        if points >= needed then
            level = number
        end
    end
    return level
end
