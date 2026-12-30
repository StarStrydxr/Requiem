-- Settlements: civilian buildings that can stand between the two sides of a fight. Neutral ones belong to
-- nobody and the enemy tears them down. Hostile ones are armed and on the enemy's side. Either way the fight's bonus
-- goal is about them (`Settlements` in data/sectors.lua).

-- How likely a fight is to have one.
Chance = 0.5

-- Which kinds the lobby's option allows.
Allowed = {
    both = { 'neutral', 'hostile' },
    neutral = { 'neutral' },
    hostile = { 'hostile' },
    none = {},
}

-- What each of FAF's four factions builds: homes, a lab, an administration and a factory. They all have
-- these, with the same endings to their ids.
Prefixes = { 'ue', 'ua', 'ur', 'xs' }
Buildings = { 'c1301', 'c1101', 'c1501', 'c1101', 'c1201', 'c1101' }

-- Where they stand, around the middle, in the same order.
Spots = { { 0, 0 }, { 8, 1 }, { -8, -1 }, { 1, 8 }, { -1, -8 }, { 8, 9 } }

-- With fewer than this there's no settlement: the ground is too rough.
Least = 3

-- What a hostile one is armed with, as names in data/enemies.lua, and where.
Turrets = { { 'turret', 5, -6 }, { 'turret', -6, 6 } }

-- How often the enemy's units go for a neutral one, when they have nothing to do.
EnemyAims = 0.2
