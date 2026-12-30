-- The base each player gates in with. Every step keeps what the steps before it added.
-- Free steps are all T1: better parts come from base modules. The energy storage is there from the
-- start because a commander can't overcharge without one, and that's how support commanders are killed.
-- The radar and the hydrocarbon plant are there because playing without them was no fun.
-- The README's table shows these steps to players, and tests/run.py checks that the two agree.

-- A unit's id is its faction's prefix and its part's ending: 'ue' and 'b1103' make 'ueb1103'.
-- In FAF's faction order: UEF, Aeon, Cybran, Seraphim.
Prefixes = { 'ue', 'ua', 'ur', 'xs' }

Parts = {
    mex = 'b1103',
    power = 'b1101',
    landFactory = 'b0101',
    airFactory = 'b0102',
    engineer = 'l0105',
    pointDefence = 'b2101',
    antiAir = 'b2104',
    radar = 'b3101',
    massStorage = 'b1106',
    energyStorage = 'b1105',
    hydro = 'b1102',
    wall = 'b5101', -- three in front of every point defence

    -- Only from base modules.
    t2Mex = 'b1202',
    t2Power = 'b1201',
    t2LandFactory = 'b0201',
    t3LandFactory = 'b0301',
    t2AirFactory = 'b0202',
    shield = 'b4202',
    missileDefence = 'b4201',
    t2PointDefence = 'b2301',
}

-- Where the parts stand, around the middle of the base: how far towards the enemy's base, and how far to
-- the side. What defends the base is between it and the enemy, with walls in front, and what it lives on is
-- behind. One more of a part than it has spots goes next to its last one. Mass points are 13 out in four
-- directions and 14 by 14 on two corners, and a hydrocarbon deposit is 21 by 12 (dev/maps.py), so nothing
-- is on those. Deposits decide where mexes and the hydrocarbon plant are.
Spots = {
    pointDefence = { { 27, 0 }, { 26, 8 }, { 26, -8 }, { 24, 17 }, { 24, -17 }, { 27, 4 }, { 27, -4 } },
    t2PointDefence = { { 23, 4 }, { 23, -4 } },
    shield = { { 19, 0 } }, -- close enough to cover the point defences
    antiAir = { { 18, 8 }, { 18, -8 }, { 18, 16 }, { 18, -16 } },
    missileDefence = { { 17, 4 } },
    radar = { { 6, 6 } },
    landFactory = { { 4, 24 }, { 4, -24 }, { 4, 33 }, { 4, -33 } },
    airFactory = { { -21, 0 } },
    power = { { -14, 7 }, { -14, -7 }, { -17, 7 }, { -17, -7 }, { -20, 7 }, { -20, -7 }, { -23, 7 }, { -23, -7 }, { -26, 7 }, { -26, -7 } },
    t2Power = { { -30, 0 }, { -30, 8 } },
    massStorage = { { -6, 6 }, { -6, -6 } },
    energyStorage = { { -8, 0 }, { -8, 3 } },
    engineer = { { 5, 0 }, { 0, 5 }, { 0, -5 }, { -5, 0 } },
}

-- Parts that take the spot of the one they replace.
SpotOf = { t2LandFactory = 'landFactory', t3LandFactory = 'landFactory', t2AirFactory = 'airFactory' }

-- Walls in front of what's `Walled`: so far ahead of it, and so far to its sides.
Walls = { { 2, 0 }, { 2, 1 }, { 2, -1 } }
Walled = { pointDefence = true, t2PointDefence = true }

-- From which act and stop on, and what it adds: { part, how many }.
Steps = {
    { act = 1, stop = 1, adds = { { 'mex', 4 }, { 'hydro', 1 }, { 'power', 4 }, { 'energyStorage', 1 }, { 'radar', 1 }, { 'landFactory', 1 }, { 'engineer', 2 } } },
    { act = 1, stop = 3, adds = { { 'pointDefence', 1 } } },
    { act = 2, stop = 1, adds = { { 'airFactory', 1 }, { 'power', 2 } } },
    { act = 2, stop = 3, adds = { { 'antiAir', 1 }, { 'engineer', 2 } } },
    { act = 3, stop = 1, adds = { { 'mex', 2 }, { 'massStorage', 1 } } },
    { act = 3, stop = 3, adds = { { 'pointDefence', 1 }, { 'antiAir', 1 } } },
    { act = 4, stop = 1, adds = { { 'landFactory', 1 }, { 'power', 4 } } },
    { act = 4, stop = 3, adds = { { 'pointDefence', 1 }, { 'engineer', 2 } } },
    { act = 5, stop = 1, adds = { { 'massStorage', 1 }, { 'energyStorage', 1 }, { 'power', 4 } } },
    { act = 5, stop = 3, adds = { { 'pointDefence', 1 }, { 'antiAir', 1 } } },
}
