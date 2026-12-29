-- The routes through an act, what's at the stops, and what they pay.

-- One route for each length the lobby offers. At each stop, the kinds of place there are to go. `to` is
-- which of the next stop's places can be reached from here, counted from the top. A map has room for
-- eight fights in a row (modules/sim/Places.lua), so no route has more stops with fights than that.
Routes = {
    [5] = {
        { { kind = 'fight', to = { 1, 2, 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2, 3 } }, { kind = 'event', to = { 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } }, { kind = 'merchant', to = { 2 } } },
        { { kind = 'merchant', to = { 1 } }, { kind = 'workshop', to = { 1 } } },
        { { kind = 'boss', to = {} } },
    },
    [7] = {
        { { kind = 'fight', to = { 1, 2, 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2, 3 } }, { kind = 'event', to = { 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } }, { kind = 'merchant', to = { 2 } } },
        { { kind = 'workshop', to = { 1, 2 } }, { kind = 'event', to = { 2 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } } },
        { { kind = 'merchant', to = { 1 } }, { kind = 'workshop', to = { 1 } } },
        { { kind = 'boss', to = {} } },
    },
    [9] = {
        { { kind = 'fight', to = { 1, 2, 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2, 3 } }, { kind = 'event', to = { 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } }, { kind = 'merchant', to = { 2 } } },
        { { kind = 'workshop', to = { 1, 2 } }, { kind = 'event', to = { 2, 3 } } },
        { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } }, { kind = 'merchant', to = { 2 } } },
        { { kind = 'event', to = { 1, 2 } }, { kind = 'fight', to = { 1, 2 } } },
        { { kind = 'elite', to = { 1, 2 } }, { kind = 'fight', to = { 1, 2 } } },
        { { kind = 'merchant', to = { 1 } }, { kind = 'workshop', to = { 1 } } },
        { { kind = 'boss', to = {} } },
    },
}

DefaultLength = 5

--- The stops of an act: one of the routes above, or a chapter of the campaign.
---@param length number
---@param chapter? number
function StopsOf(length, chapter)
    if chapter then
        return import('/mods/requiem/data/campaign.lua').Chapters[chapter].stops
    end
    return Routes[length]
end

-- How many acts a run can have: there's a map for each (dev/maps.py).
MostActs = 5
DefaultActs = 3

-- `text` is what's written on its card on the route. CC is Coalition Coins, the run's money.
Kinds = {
    fight = { name = 'Fight', text = '50 CC and a technology' },
    elite = { name = 'Elite fight', text = '90 CC and a relic. Its bonus goal drops a RAS fragment' },
    event = { name = 'Event', text = 'Something is out there' },
    merchant = { name = 'Merchant', text = 'Spend Coalition Coins on anything, relics and blueprints included' },
    workshop = { name = 'Workshop', text = 'Improve a relic or a base module' },
    boss = { name = 'Boss', text = '120 CC and a base module' },
}

-- What winning pays: coins for every player, and what they choose one of three of.
Pays = {
    fight = { coins = 50, bonus = 15, rewards = { 'tech' } },
    elite = { coins = 90, bonus = 15, rewards = { 'relic' }, fragment = true },
    boss = { coins = 120, bonus = 0, rewards = { 'module' } },
}

-- First-stage RAS takes this share of the fragments that all of a run's elite fights could drop, and
-- never fewer than `least`. A run of three acts with five stops has six of those fights.
Fragments = { share = 0.5, least = 3 }

-- What a player loses with their commander, for each difficulty, while a teammate's still lives. The
-- sector's rewards are gone in any case. Alone, or when everyone's is dead, the run is over instead.
--   coins    this share of their Coalition Coins
--   relics   this many of their newest relics
Deaths = {
    easy = { coins = 0, relics = 0 },
    normal = { coins = 0.5, relics = 0 },
    hard = { coins = 0.5, relics = 1 },
}

-- What can be bought. The merchant has the most, relics and blueprints among it. Supplies can be
-- bought on the way to every stop, at the same prices.
Shop = {
    stock = { { 'tech', 3 }, { 'relic', 2 }, { 'module', 1 }, { 'blueprint', 1 } },
    supplies = { { 'tech', 2 }, { 'module', 1 } },
    blueprint = 180,
    restock = 20, -- the merchant's new stock, the first time on a visit
    restockMore = 10, -- and this much more each time after that
}
