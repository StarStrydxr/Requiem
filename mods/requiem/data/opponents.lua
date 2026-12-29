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

-- Factions with styles of their own have one of these instead, by their name in data/enemies.lua.
OwnStyles = {
    ['The Reclaimed'] = {
        {
            id = 'mob', name = 'Mob',
            sends = {
                { { 'light_bot', 6 }, { 'tank', 2 }, { 'scout', 2 } },
                { { 'light_bot', 6 }, { 'tank', 5 }, { 'heavy_tank', 1 } },
                { { 'light_bot', 3 }, { 'tank', 5 }, { 'heavy_tank', 4 } },
            },
        },
        {
            id = 'wreckers', name = 'Wreckers',
            sends = {
                { { 'tank', 6 }, { 'artillery', 1 }, { 'scout', 1 } },
                { { 'tank', 5 }, { 'heavy_tank', 3 }, { 'artillery', 1 }, { 'light_flak', 1 } },
                { { 'tank', 2 }, { 'heavy_tank', 5 }, { 'siege_bot', 3 }, { 'flak', 1 } },
            },
        },
        {
            id = 'catapults', name = 'Catapults',
            sends = {
                { { 'light_bot', 3 }, { 'artillery', 5 } },
                { { 'tank', 4 }, { 'heavy_tank', 1 }, { 'artillery', 5 }, { 'light_flak', 1 } },
                { { 'heavy_tank', 4 }, { 'artillery', 3 }, { 'missiles', 2 }, { 'heavy_artillery', 2 } },
            },
        },
        {
            id = 'vultures', name = 'Vultures',
            sends = {
                { { 'tank', 4 }, { 'light_bot', 2 }, { 'bomber', 2 } },
                { { 'tank', 5 }, { 'heavy_tank', 1 }, { 'bomber', 2 }, { 'light_gunship', 2 } },
                { { 'heavy_tank', 5 }, { 'siege_bot', 1 }, { 'bomber', 1 }, { 'gunship', 4 } },
            },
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
    { first = 45, every = 34, mass = 950, more = 170 },
    { first = 45, every = 34, mass = 1500, more = 260 },
}

-- What multiplies that.
Strength = {
    -- By an act's last stop it's this much more than at its first, and `longer` more on top for every
    -- stop that the act has over five.
    act = 0.4,
    longer = 0.06,
    kinds = { fight = 1, elite = 1.35, boss = 1.2 },
    difficulty = { easy = 0.75, normal = 1, hard = 1.3 },
    -- Together, several opponents are this much stronger for each player after the first. Players
    -- help each other, so it's less than one.
    perPlayer = 0.8,
}
