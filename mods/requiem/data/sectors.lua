-- What fights are about. Where they are comes from the map (modules/sim/Places.lua), and who the
-- enemy is from data/opponents.lua.
--
--   id      permanent: saved runs name it. Never rename or reuse one
--   goal    what kind of fight it is: hold, destroy, hunt, protect or seize (modules/sim/Goals.lua)
--   time    hold and protect: how long, in seconds. seize: how long the middle has to be held
--   base    what every opponent's base has: { unit, how many }, with names from data/enemies.lua.
--           An opponent without a factory sends no more waves
--   target  hunt: the unit to kill, what its health is multiplied by in each act, who guards it (always,
--           or `guardsIn` each act), and after how many seconds it comes for the players. There's one for
--           every two opponents, rounded up, or `each` times that
--   health  protect: what the gate's health is multiplied by. Every player after the first adds half of that

local Outpost = { { 'factory', 1 }, { 'power', 2 }, { 'turret', 1 } }

Fights = {
    {
        id = 'landing', name = 'The landing', text = 'Hold out until the gate has power again.',
        goal = 'hold', time = 270, base = Outpost,
    },
    {
        id = 'foundry', name = 'The foundry', text = 'Destroy every enemy factory.',
        goal = 'destroy', base = { { 'factory', 3 }, { 'power', 4 }, { 'turret', 2 } },
    },
    {
        id = 'hunter', name = 'The hunter', text = 'Kill the support commanders. Overcharge them.',
        goal = 'hunt', base = Outpost,
        target = { unit = 'support_commander', health = { 0.5, 0.85, 1.2, 1.5, 1.8 }, guards = { { 'tank', 4 }, { 'heavy_tank', 1 } }, comes = 210 },
    },
    {
        id = 'gatekeeper', name = 'The gatekeeper', text = 'Protect the quantum gate until it opens.',
        goal = 'protect', time = 270, health = 2, base = Outpost,
    },
    {
        id = 'relay', name = 'The relay', text = 'Take the middle with ground units, and keep the enemy out of it.',
        goal = 'seize', time = 60, base = { { 'factory', 1 }, { 'power', 2 }, { 'turret', 2 } },
    },
}

Elites = {
    {
        id = 'stronghold', name = 'The stronghold', text = 'Destroy every enemy factory, behind real defences.',
        goal = 'destroy', base = { { 'factory', 3 }, { 'power', 4 }, { 'turret', 4 }, { 'heavy_turret', 1 }, { 'anti_air', 1 } },
    },
    {
        id = 'siege', name = 'The siege', text = 'Hold out for longer, against more.',
        goal = 'hold', time = 360, base = { { 'factory', 2 }, { 'power', 4 }, { 'turret', 3 } },
    },
    {
        id = 'pack', name = 'The pack', text = 'Kill the support commanders before they join up on you.',
        goal = 'hunt', base = { { 'factory', 2 }, { 'power', 4 }, { 'turret', 3 } },
        target = { unit = 'support_commander', health = { 0.6, 1.1, 1.6, 2, 2.4 }, guards = { { 'tank', 4 }, { 'heavy_tank', 2 } }, comes = 180 },
    },
}

-- The last one is the boss of a run's last act, whichever that is. The others are those of the acts before it.
Bosses = {
    {
        id = 'warden', name = 'The warden', text = 'Kill the enemy commanders.',
        goal = 'hunt', base = { { 'factory', 2 }, { 'power', 4 }, { 'turret', 3 } },
        target = { unit = 'commander', health = { 1 }, upgrade = 'gun', guards = { { 'heavy_tank', 3 }, { 'tank', 4 } }, comes = 240 },
    },
    {
        id = 'marshal', name = 'The marshal', text = 'Kill the enemy commanders. They bring heavy armour.',
        goal = 'hunt', base = { { 'factory', 3 }, { 'power', 4 }, { 'turret', 3 }, { 'heavy_turret', 1 }, { 'anti_air', 2 } },
        target = { unit = 'commander', health = { 1.75, 1.75 }, upgrade = 'gun', guards = { { 'heavy_tank', 8 }, { 'missiles', 3 } }, comes = 240 },
    },
    {
        id = 'twins', name = 'The twins', text = 'Kill the enemy commanders. They never go anywhere alone.',
        goal = 'hunt', base = { { 'factory', 3 }, { 'power', 6 }, { 'turret', 3 }, { 'heavy_turret', 1 }, { 'anti_air', 2 } },
        target = { unit = 'commander', each = 2, health = { 1.4, 1.4, 1.4 }, upgrade = 'gun', guards = { { 'siege_bot', 2 }, { 'heavy_tank', 3 } }, comes = 240 },
    },
    {
        id = 'vanguard', name = 'The vanguard', text = 'Kill the enemy commanders, through everyone they have left.',
        goal = 'hunt', base = { { 'factory', 3 }, { 'power', 6 }, { 'turret', 4 }, { 'heavy_turret', 2 }, { 'anti_air', 2 } },
        target = { unit = 'commander', health = { 2.5, 2.5, 2.5, 2.5 }, upgrade = 'gun', guards = { { 'support_commander', 2 }, { 'siege_bot', 6 }, { 'heavy_artillery', 2 } }, comes = 240 },
    },
    {
        id = 'requiem', name = 'Requiem', text = 'Kill the enemy commanders, and end it.',
        goal = 'hunt', base = { { 'factory', 3 }, { 'power', 6 }, { 'turret', 3 }, { 'heavy_turret', 2 }, { 'anti_air', 2 } },
        target = {
            unit = 'commander', health = { 1.25, 2, 2.5, 3, 3.5 }, upgrade = 'gun', comes = 240,
            guardsIn = {
                { { 'heavy_tank', 4 }, { 'tank', 4 } },
                { { 'heavy_tank', 10 }, { 'missiles', 3 } },
                { { 'siege_bot', 6 }, { 'heavy_tank', 8 } },
                { { 'siege_bot', 10 }, { 'heavy_tank', 6 }, { 'heavy_artillery', 2 } },
                { { 'support_commander', 2 }, { 'siege_bot', 12 }, { 'heavy_artillery', 3 } },
            },
        },
    },
}

-- Goals on the side (modules/sim/Goals.lua). `with` is which main goals they go with.
Bonuses = {
    { id = 'swift', text = 'Win within 5 minutes', with = { 'destroy', 'hunt', 'seize' }, time = 300 },
    { id = 'steady', text = 'No commander falls below half health', with = { 'hold', 'destroy', 'hunt', 'protect', 'seize' }, share = 0.5 },
    { id = 'expand', text = 'Every player has 7 mass extractors', with = { 'hold', 'destroy', 'hunt', 'protect' }, count = 7 },
    { id = 'strike', text = 'Destroy an enemy factory', with = { 'hold', 'protect', 'seize', 'hunt' }, count = 1 },
    { id = 'intact', text = 'Lose no factory', with = { 'hold', 'protect', 'destroy' } },
}
