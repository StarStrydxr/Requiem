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
