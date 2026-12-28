-- The route through an act: five stops, and at each the kinds of place there are to go. `to` is
-- which of the next stop's places can be reached from here, counted from the top.

Stops = {
    { { kind = 'fight', to = { 1, 2, 3 } } },
    { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2, 3 } }, { kind = 'event', to = { 3 } } },
    { { kind = 'elite', to = { 1 } }, { kind = 'fight', to = { 1, 2 } }, { kind = 'merchant', to = { 2 } } },
    { { kind = 'merchant', to = { 1 } }, { kind = 'workshop', to = { 1 } } },
    { { kind = 'boss', to = {} } },
}

-- Which of the map's four sectors a stop's fight is in. Stop 4 never has one.
SectorOfStop = { 1, 2, 3, 3, 4 }

Kinds = {
    fight = { name = 'Fight', text = '50 RQ and a technology' },
    elite = { name = 'Elite fight', text = '90 RQ and a relic. Its bonus goal drops a RAS fragment' },
    event = { name = 'Event', text = 'Something is out there' },
    merchant = { name = 'Merchant', text = 'Spend RQ' },
    workshop = { name = 'Workshop', text = 'Improve a relic or a base module' },
    boss = { name = 'Boss', text = '120 RQ and a base module' },
}

-- What winning pays: RQ for every player, and what they choose one of three of.
Pays = {
    fight = { rq = 50, bonus = 15, rewards = { 'tech' } },
    elite = { rq = 90, bonus = 15, rewards = { 'relic' }, fragment = true },
    boss = { rq = 120, bonus = 0, rewards = { 'module' } },
}

-- What a player loses with their commander, for each difficulty, while a teammate's still lives. The
-- sector's rewards are gone in any case. Alone, or when everyone's is dead, the run is over instead.
--   rq       this share of their RQ
--   relics   this many of their newest relics
Deaths = {
    easy = { rq = 0, relics = 0 },
    normal = { rq = 0.5, relics = 0 },
    hard = { rq = 0.5, relics = 1 },
}

-- The merchant: how many of each he has, what a blueprint costs, and new stock.
Shop = {
    stock = { { 'tech', 3 }, { 'relic', 2 }, { 'module', 1 }, { 'blueprint', 1 } },
    blueprint = 180,
    restock = 20, -- the first time on a visit
    restockMore = 10, -- and this much more each time after that
}
