-- What fights are about. Where they are comes from the map (modules/sim/Places.lua), and who the
-- enemy is from data/opponents.lua.
--
--   id      permanent: saved runs name it. Never rename or reuse one
--   goal    what kind of fight it is: hold, destroy, hunt, protect, seize, convoy, capture, escort, domination, beacons or
--           repair (modules/sim/Goals.lua)
--   time    hold and protect: how long, in seconds, for each difficulty. seize and capture: how long the middle or the
--           archive has to be held. domination: how many points it takes, with one a second for each place held
--   base    which of data/strongholds.lua's every opponent has. One without a factory sends no more waves
--   target  hunt: the unit to kill, what its health is multiplied by in each act, who guards it (always,
--           or `guardsIn` each act), and after how many seconds it comes for the players. There's one for
--           every two opponents, rounded up, or `each` times that
--   health  protect: what the gate's health is multiplied by. repair, capture and convoy: what the gate's, the archive's or
--           a truck's is, in each act. Every player after the first adds half of that, but not to trucks. beacons: how
--           much each has, in each act
--   convoys, trucks, first, every   convoy: how many set out, with how many trucks each (one more for every two players
--           after the first), when the first does, and how long after it the next
--   escape  convoy: which share of the trucks may get away, for each difficulty
--   guards  convoy: who goes along, in each act
--   posts   beacons: how many of `Posts` are around each

-- Who guards a place that a goal is about, in each act: { unit, how many }.
Posts = {
    { { 'turret', 1 }, { 'tank', 2 } },
    { { 'turret', 1 }, { 'tank', 2 }, { 'heavy_tank', 1 } },
    { { 'turret', 2 }, { 'heavy_tank', 3 } },
    { { 'heavy_turret', 1 }, { 'heavy_tank', 3 }, { 'siege_bot', 1 } },
    { { 'heavy_turret', 2 }, { 'siege_bot', 2 }, { 'flak', 1 } },
}

Fights = {
    {
        id = 'landing', name = 'The landing', text = 'Hold out until the gate has power again.',
        goal = 'hold', time = { easy = 270, normal = 330, hard = 390 }, base = 'camp',
    },
    {
        id = 'foundry', name = 'The foundry', text = 'Destroy every enemy factory.',
        goal = 'destroy', base = 'works',
    },
    {
        id = 'hunter', name = 'The hunter', text = 'Kill the support commanders. Overcharge them.',
        goal = 'hunt', base = 'camp',
        target = { unit = 'support_commander', health = { 0.5, 0.85, 1.2, 1.5, 1.8 }, guards = { { 'tank', 4 }, { 'heavy_tank', 1 } }, comes = 210 },
    },
    {
        id = 'gatekeeper', name = 'The gatekeeper', text = 'Protect the quantum gate until it opens.',
        goal = 'protect', time = { easy = 270, normal = 330, hard = 390 }, health = 2, base = 'camp',
    },
    {
        id = 'relay', name = 'The relay', text = 'Take the middle with ground units, and keep the enemy out of it.',
        goal = 'seize', time = { easy = 60, normal = 80, hard = 100 }, base = 'camp',
    },
    {
        id = 'convoy', name = 'The convoy', text = 'Stop the trucks before they get away. They pass the middle.',
        goal = 'convoy', base = 'camp', convoys = 4, trucks = 3, first = 90, every = 60, health = { 2, 3, 5, 8, 12 },
        escape = { easy = 0.5, normal = 0.42, hard = 0.3 },
        guards = { { { 'tank', 2 } }, { { 'tank', 2 }, { 'heavy_tank', 1 } }, { { 'heavy_tank', 2 } }, { { 'heavy_tank', 3 } }, { { 'siege_bot', 2 } } },
    },
    {
        id = 'archive', name = 'The archive', text = 'Capture the archive, and keep it until it has been read.',
        goal = 'capture', time = { easy = 60, normal = 80, hard = 100 }, base = 'camp', health = { 3, 5, 8, 12, 16 },
    },
    {
        id = 'carrier', name = 'The carrier', text = 'It moves for as long as your units are with it and the enemy is not.',
        goal = 'escort', base = 'camp',
    },
    {
        id = 'three_hills', name = 'The three hills', text = 'Every place you hold gives a point a second.',
        goal = 'domination', time = { easy = 100, normal = 130, hard = 160 }, base = 'camp',
    },
    {
        id = 'beacons', name = 'The beacons', text = 'Destroy the three beacons. Each one that stands makes the waves bigger.',
        goal = 'beacons', base = 'camp', posts = 1, health = { 2000, 4000, 7000, 12000, 18000 },
    },
    {
        id = 'broken_gate', name = 'The broken gate', text = 'Bring engineers to the gate. They repair it by being there.',
        goal = 'repair', base = 'camp', health = { 2, 3, 4.5, 6, 8 },
    },
}

Elites = {
    {
        id = 'stronghold', name = 'The stronghold', text = 'Destroy every enemy factory, behind real defences.',
        goal = 'destroy', base = 'citadel',
    },
    {
        id = 'siege', name = 'The siege', text = 'Hold out for longer, against more.',
        goal = 'hold', time = { easy = 360, normal = 450, hard = 540 }, base = 'fortress',
    },
    {
        id = 'pack', name = 'The pack', text = 'Kill the support commanders before they join up on you.',
        goal = 'hunt', base = 'fortress',
        target = { unit = 'support_commander', health = { 0.6, 1.1, 1.6, 2, 2.4 }, guards = { { 'tank', 4 }, { 'heavy_tank', 2 } }, comes = 180 },
    },
    {
        id = 'column', name = 'The column', text = 'Stop the trucks before they get away. This time they are guarded.',
        goal = 'convoy', base = 'fortress', convoys = 5, trucks = 3, first = 75, every = 50, health = { 3, 5, 8, 13, 18 },
        escape = { easy = 0.45, normal = 0.35, hard = 0.25 },
        guards = {
            { { 'tank', 4 }, { 'heavy_tank', 1 } }, { { 'heavy_tank', 4 } }, { { 'heavy_tank', 4 }, { 'siege_bot', 1 } },
            { { 'siege_bot', 3 }, { 'flak', 1 } }, { { 'siege_bot', 5 }, { 'flak', 1 } },
        },
    },
    {
        id = 'chain', name = 'The chain', text = 'Destroy the three beacons, behind real defences.',
        goal = 'beacons', base = 'fortress', posts = 2, health = { 4000, 8000, 15000, 24000, 35000 },
    },
}

-- The last one is the boss of a run's last act, whichever that is. The others are those of the acts before it.
Bosses = {
    {
        id = 'warden', name = 'The warden', text = 'Kill the enemy commanders.',
        goal = 'hunt', base = 'fortress',
        target = { unit = 'commander', health = { 1 }, upgrade = 'gun', guards = { { 'heavy_tank', 3 }, { 'tank', 4 } }, comes = 240 },
    },
    {
        id = 'marshal', name = 'The marshal', text = 'Kill the enemy commanders. They bring heavy armour.',
        goal = 'hunt', base = 'citadel',
        target = { unit = 'commander', health = { 1.75, 1.75 }, upgrade = 'gun', guards = { { 'heavy_tank', 8 }, { 'missiles', 3 } }, comes = 240 },
    },
    {
        id = 'twins', name = 'The twins', text = 'Kill the enemy commanders. They never go anywhere alone.',
        goal = 'hunt', base = 'citadel',
        target = { unit = 'commander', each = 2, health = { 1.4, 1.4, 1.4 }, upgrade = 'gun', guards = { { 'siege_bot', 2 }, { 'heavy_tank', 3 } }, comes = 240 },
    },
    {
        id = 'vanguard', name = 'The vanguard', text = 'Kill the enemy commanders, through everyone they have left.',
        goal = 'hunt', base = 'citadel',
        target = { unit = 'commander', health = { 2.5, 2.5, 2.5, 2.5 }, upgrade = 'gun', guards = { { 'support_commander', 2 }, { 'siege_bot', 6 }, { 'heavy_artillery', 2 } }, comes = 240 },
    },
    {
        id = 'requiem', name = 'Requiem', text = 'Kill the enemy commanders, and end it.',
        goal = 'hunt', base = 'citadel',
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

-- Goals on the side (modules/sim/Bonuses.lua). `with` is which main goals they go with. Numbers in a table are for each act.
Bonuses = {
    { id = 'swift', text = 'Win within 5 minutes', with = { 'destroy', 'hunt', 'seize', 'capture', 'beacons', 'repair' }, time = 300 },
    {
        id = 'steady', text = 'No commander falls below half health',
        with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'convoy', 'capture', 'escort', 'domination', 'beacons', 'repair' }, share = 0.5,
    },
    { id = 'expand', text = 'Every player has 7 mass extractors', with = { 'hold', 'destroy', 'hunt', 'protect', 'convoy', 'beacons' }, count = 7 },
    { id = 'strike', text = 'Destroy an enemy factory', with = { 'hold', 'protect', 'seize', 'hunt', 'convoy', 'capture', 'escort', 'domination', 'beacons', 'repair' }, count = 1 },
    { id = 'intact', text = 'Lose no factory', with = { 'hold', 'protect', 'destroy', 'convoy' } },
    { id = 'raid', text = 'Destroy 2 enemy outposts', with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'beacons' }, count = 2 },
    { id = 'hunters', text = 'Kill 2 enemy engineers', with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'convoy', 'capture', 'domination' }, count = 2 },
    { id = 'frugal', text = 'Nobody loses more than 15 tanks, bots or aircraft', with = { 'hold', 'seize', 'convoy', 'capture', 'escort', 'repair' }, count = 15 },
    {
        id = 'hands_on', text = 'Your commanders destroy 10 units themselves',
        with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'convoy', 'capture', 'escort', 'domination', 'beacons', 'repair' }, count = 10,
    },
    {
        id = 'salvage', text = 'Every player reclaims mass',
        with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'convoy', 'domination', 'repair' }, mass = { 120, 250, 500, 800, 1200 },
    },
    { id = 'summit', text = 'A commander stands in the middle', with = { 'hold', 'destroy', 'hunt', 'protect', 'capture' }, time = 20, radius = 12 },
    { id = 'supplies', text = 'Reach the supply pod with a ground unit', with = { 'hold', 'destroy', 'hunt', 'protect', 'seize', 'convoy', 'repair' }, mass = { 200, 400, 700, 1100, 1600 } },
    { id = 'host', text = 'Every player has an army', with = { 'hold', 'destroy', 'protect' }, count = { 25, 22, 18, 16, 16 } },
    { id = 'secure', text = 'Nobody loses a mass extractor', with = { 'hold', 'protect', 'seize', 'convoy', 'escort', 'repair' } },
    { id = 'sealed', text = 'No truck gets away', with = { 'convoy' } },
}

-- With a settlement in the sector, the bonus goal is one of these instead, for its kind (data/civilians.lua).
Settlements = {
    neutral = {
        { id = 'shelter', text = 'Half of the settlement still stands', share = 0.5 },
        { id = 'claim', text = 'Capture a building of the settlement' },
    },
    hostile = {
        { id = 'raze', text = 'Destroy the hostile settlement' },
        { id = 'claim', text = 'Capture a building of the hostile settlement' },
    },
}
