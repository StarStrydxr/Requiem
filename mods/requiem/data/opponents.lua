-- The computer's side: one opponent for every player, up to eight. Each has an army of its own, a
-- base, a faction and a style, and sends waves for as long as it has a factory.

-- Bone, rust, moss and so on: colours the lobby doesn't start players with.
Colours = {
    { 222, 214, 200 }, { 150, 74, 44 }, { 104, 118, 62 }, { 122, 104, 142 },
    { 74, 118, 122 }, { 168, 140, 64 }, { 140, 140, 148 }, { 98, 62, 70 },
}

-- What a style sends in each act: { unit, how likely }. Names are from data/enemies.lua.
Styles = {
    {
        id = 'line', name = 'Line',
        sends = {
            { { 'tank', 6 }, { 'artillery', 2 }, { 'scout', 1 } },
            { { 'tank', 4 }, { 'heavy_tank', 4 }, { 'missiles', 1 }, { 'flak', 1 } },
            { { 'heavy_tank', 6 }, { 'siege_bot', 3 }, { 'missiles', 2 }, { 'flak', 1 } },
        },
    },
    {
        id = 'swarm', name = 'Swarm',
        sends = {
            { { 'tank', 5 }, { 'scout', 4 } },
            { { 'tank', 8 }, { 'heavy_tank', 1 }, { 'scout', 2 } },
            { { 'tank', 4 }, { 'heavy_tank', 6 } },
        },
    },
    {
        id = 'battery', name = 'Battery',
        sends = {
            { { 'tank', 4 }, { 'artillery', 5 } },
            { { 'tank', 3 }, { 'heavy_tank', 2 }, { 'artillery', 2 }, { 'missiles', 4 } },
            { { 'heavy_tank', 4 }, { 'missiles', 4 }, { 'heavy_artillery', 2 } },
        },
    },
    {
        id = 'raiders', name = 'Raiders',
        sends = {
            { { 'tank', 5 }, { 'bomber', 2 }, { 'scout', 1 } },
            { { 'tank', 4 }, { 'heavy_tank', 2 }, { 'bomber', 2 }, { 'gunship', 2 } },
            { { 'heavy_tank', 5 }, { 'siege_bot', 1 }, { 'gunship', 4 } },
        },
    },
}

-- How big an opponent's waves are, in mass, for each act: the first one, and how much more each one
-- after it. A T1 tank is 56 mass, a T2 tank about 200 and a T3 assault bot 480 to 840.
-- A player's first base makes about 270 mass every 30 seconds.
Waves = {
    { first = 40, every = 32, mass = 115, more = 18 },
    { first = 40, every = 32, mass = 240, more = 42 },
    { first = 45, every = 34, mass = 500, more = 95 },
}

-- What multiplies that.
Strength = {
    stop = 0.1, -- more for every stop of an act after the first
    kinds = { fight = 1, elite = 1.35, boss = 1.2 },
    difficulty = { easy = 0.75, normal = 1, hard = 1.3 },
    -- Together, several opponents are this much stronger for each player after the first. Players
    -- help each other, so it's less than one.
    perPlayer = 0.8,
}
