-- The prototype's five sectors, in order. The places are on Seton's Clutch.
--
--   at        where the player gates in: a start position with mass points around it
--   entries   where enemies come from: points a tank can drive from (tests/engine checks them)
--   goal      what kind of sector it is: hold, destroy, hunt or protect (modules/sim/Sector.lua)
--   time      hold and protect: how long, in seconds
--   base      destroy: what stands at the first entry. The factories are the goal
--   target    hunt: the unit to kill, how much health it has, who guards it, and after how many
--             seconds it comes for the player
--   waves     { unit, how many in the first wave it's in, how many more each wave, first wave }
--   rewards   what the player picks from afterwards

-- How far from `at` a sector reaches.
Reach = 140

Sectors = {
    {
        id = 'landing',
        name = 'The landing',
        text = 'Hold out until the gate has power again.',
        goal = 'hold',
        time = 240,
        at = { 672.5, 346.5 },
        entries = { { 782, 346 }, { 630, 447 }, { 750, 268 } },
        first = 40, every = 30,
        waves = { { 'scout', 1, 0, 1 }, { 'tank', 3, 0.7, 1 }, { 'artillery', 1, 0.5, 4 } },
        rewards = { 'tech', 'relic' },
    },
    {
        id = 'foundry',
        name = 'The foundry',
        text = 'Destroy the enemy factories.',
        goal = 'destroy',
        at = { 99.5, 913.5 },
        entries = { { 209, 913 }, { 177, 835 }, { 99, 803 } },
        base = { { 'factory', 3 }, { 'power', 4 }, { 'turret', 4 } },
        first = 45, every = 35,
        waves = { { 'tank', 4, 1, 1 }, { 'artillery', 1, 0.5, 3 } },
        rewards = { 'tech', 'relic' },
    },
    {
        id = 'hunter',
        name = 'The hunter',
        text = 'Kill the support commander.',
        goal = 'hunt',
        target = { unit = 'support_commander', health = 1, guards = { { 'tank', 6 }, { 'heavy_tank', 1 } }, comes = 210 },
        at = { 925.5, 101.5 },
        entries = { { 925, 211 }, { 847, 179 }, { 815, 101 } },
        first = 45, every = 35,
        waves = { { 'tank', 4, 1, 1 }, { 'bomber', 2, 0.5, 3 }, { 'heavy_tank', 1, 0.5, 5 } },
        rewards = { 'tech', 'relic' },
    },
    {
        id = 'gatekeeper',
        name = 'The gatekeeper',
        text = 'Protect the quantum gate until it opens.',
        goal = 'protect',
        time = 270,
        at = { 366.5, 863.5 },
        entries = { { 256, 863 }, { 288, 785 }, { 366, 753 }, { 324, 965 } },
        first = 35, every = 30,
        waves = { { 'tank', 5, 1, 1 }, { 'bomber', 2, 0.5, 2 }, { 'artillery', 2, 0.5, 3 }, { 'heavy_tank', 1, 0.5, 4 } },
        rewards = { 'tech', 'relic' },
    },
    {
        id = 'warden',
        name = 'The warden',
        text = 'Kill the enemy commander.',
        goal = 'hunt',
        boss = true,
        target = { unit = 'commander', health = 1.5, upgrade = 'gun', guards = { { 'heavy_tank', 4 }, { 'tank', 6 } }, comes = 240 },
        at = { 661.5, 167.5 },
        entries = { { 771, 167 }, { 703, 269 }, { 583, 89 } },
        first = 40, every = 35,
        waves = { { 'tank', 5, 1, 1 }, { 'artillery', 2, 0.5, 2 }, { 'heavy_tank', 1, 0.7, 3 }, { 'missiles', 1, 0.4, 5 } },
        rewards = {},
    },
}
