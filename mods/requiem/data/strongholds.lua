-- What the enemy builds: a base for every opponent, outposts on the mass around it, and what its engineers add
-- for as long as the fight goes on (modules/sim/Strongholds.lua). Which kind of base a fight has is in
-- data/sectors.lua. Units have their names from data/enemies.lua.

-- What's in a base: { part, how many }. `outposts` is how many it has already when the players arrive.
Kinds = {
    camp = {
        outposts = 1,
        parts = { { 'mex', 4 }, { 'hydro', 1 }, { 'factory', 1 }, { 'power', 4 }, { 'radar', 1 }, { 'turret', 2 }, { 'anti_air', 1 }, { 'engineer', 1 } },
    },
    works = {
        outposts = 2,
        parts = { { 'mex', 6 }, { 'hydro', 1 }, { 'factory', 3 }, { 'power', 6 }, { 'radar', 1 }, { 'turret', 4 }, { 'anti_air', 1 }, { 'engineer', 2 } },
    },
    fortress = {
        outposts = 2,
        parts = { { 'mex', 6 }, { 'hydro', 1 }, { 'factory', 2 }, { 'power', 6 }, { 'radar', 1 }, { 'turret', 4 }, { 'heavy_turret', 1 }, { 'anti_air', 2 }, { 'engineer', 2 } },
    },
    citadel = {
        outposts = 2,
        parts = { { 'mex', 6 }, { 'hydro', 1 }, { 'factory', 3 }, { 'power', 6 }, { 'radar', 1 }, { 'turret', 5 }, { 'heavy_turret', 2 }, { 'anti_air', 2 }, { 'engineer', 2 } },
    },
}

-- What every kind has more of: from each act on, and with each difficulty.
Grows = {
    {},
    { { 'air_factory', 1 }, { 'turret', 1 }, { 'heavy_turret', 1 }, { 'power', 2 } },
    { { 'shield', 1 }, { 'heavy_turret', 1 }, { 'heavy_anti_air', 1 }, { 'power', 2 } },
    { { 'heavy_turret', 2 }, { 'artillery_post', 1 }, { 'heavy_anti_air', 1 }, { 'power', 2 } },
    { { 'shield', 1 }, { 'heavy_turret', 2 }, { 'artillery_post', 1 } },
}
Harder = {
    easy = {},
    normal = { { 'turret', 1 } },
    hard = { { 'turret', 2 }, { 'heavy_turret', 1 }, { 'anti_air', 1 } },
}

-- Better factories take more to destroy: which each act has, from the first factory of a base on. The last is for the rest.
Factories = {
    { 'factory' },
    { 'heavy_factory', 'factory' },
    { 'heavy_factory' },
    { 'great_factory', 'heavy_factory' },
    { 'great_factory', 'great_factory', 'heavy_factory' },
}

-- Where the parts stand: how far towards the players, and how far to the side. One more than there are spots goes near
-- the last. Extractors and the hydrocarbon plant are on the base's deposits.
Spots = {
    factory = { { 4, 25 }, { 4, -25 }, { -24, 22 }, { -24, -22 } },
    air_factory = { { -25, 0 } },
    power = { { -34, 6 }, { -34, -6 }, { -38, 6 }, { -38, -6 }, { -34, 12 }, { -34, -12 }, { -38, 12 }, { -38, -12 }, { -42, 6 }, { -42, -6 }, { -42, 12 }, { -42, -12 } },
    radar = { { 6, 6 } },
    shield = { { 18, 0 }, { -14, 14 } },
    turret = { { 30, 0 }, { 28, 12 }, { 28, -12 }, { 22, 24 }, { 22, -24 }, { 12, 38 }, { 12, -38 }, { -28, 34 }, { -28, -34 } },
    heavy_turret = { { 25, 6 }, { 25, -6 }, { 21, 17 }, { 21, -17 }, { 25, 0 }, { 6, 36 }, { 6, -36 } },
    anti_air = { { 14, 12 }, { 14, -12 }, { -28, 12 }, { -28, -12 } },
    heavy_anti_air = { { 10, 0 }, { -30, 0 } },
    artillery_post = { { 13, 7 }, { 13, -7 } },
    engineer = { { -8, 6 }, { -8, -6 } },
}

-- In front of what's walled: so far ahead of it, and so far to its sides.
Walls = { { 2, 0 }, { 2, 1 }, { 2, -1 } }
Walled = { turret = true, heavy_turret = true }

-- What's at an outpost beside its extractor, for each act, and how far it's from it towards the players.
Outposts = {
    { 'turret' },
    { 'turret', 'anti_air' },
    { 'heavy_turret', 'anti_air' },
    { 'heavy_turret', 'turret', 'anti_air' },
    { 'heavy_turret', 'heavy_turret', 'heavy_anti_air' },
}
OutpostSpots = { { 6, 0 }, { 1, 6 }, { 1, -6 } }

-- What its engineers do during a fight. Every outpost that stands makes an opponent's waves bigger, so
-- one that's left alone grows, and one that's raided doesn't.
Expansion = {
    first = { easy = 100, normal = 60, hard = 40 }, -- seconds into the fight, until they set out for one more
    every = { easy = 110, normal = 75, hard = 50 }, -- and then again
    most = { easy = 2, normal = 4, hard = 6 }, -- how many it can have in the end
    stronger = 0.05, -- how much bigger its waves are for each
    rebuilds = { easy = 1, normal = 3, hard = 6 }, -- how many lost turrets and extractors they put up again
}
