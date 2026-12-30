-- What players can build. Everyone starts with `Start`; each technology unlocks more. Each has an icon of its own,
-- textures/icons/tech_ and its id (dev/icons.py).
--
--   id        permanent: saved runs name it. Never rename or reuse one
--   units     what it unlocks, for every faction at once
--   needs     offered only to a player who has one of these technologies or relics
--   act       offered from this act on, if not from the first
--   price     what the merchant asks, in Coalition Coins
--   once      one of these can be begun in every fight, and no more (modules/sim/Tech.lua)
--   paid      with `once`: which share of its cost comes back as it's built. A fight is too short to pay for all of it

function Start()
    return categories.TECH1 * categories.LAND * categories.FACTORY
        + categories.TECH1 * categories.ENGINEER * categories.LAND * categories.MOBILE
        + categories.TECH1 * categories.MASSEXTRACTION
        + categories.TECH1 * categories.STRUCTURE * categories.ENERGYPRODUCTION -- hydrocarbon plants too
        + categories.TECH1 * categories.STRUCTURE * categories.RADAR
        + categories.TECH1 * categories.STRUCTURE * categories.DIRECTFIRE
        + categories.TECH1 * categories.STRUCTURE * categories.WALL
        + categories.TECH1 * categories.STRUCTURE * categories.ENERGYSTORAGE
        + categories.TECH1 * categories.MOBILE * categories.LAND * (categories.DIRECTFIRE + categories.SCOUT + categories.ANTIAIR)
end

Technologies = {
    {
        id = 'artillery',
        price = 60,
        name = 'Light artillery',
        text = 'T1 mobile artillery, which outranges point defence.',
        units = function() return categories.TECH1 * categories.MOBILE * categories.LAND * categories.INDIRECTFIRE end,
    },
    {
        id = 'air',
        price = 60,
        name = 'Air wing',
        text = 'T1 air factory, interceptors and air scouts.',
        units = function()
            return categories.TECH1 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH1 * categories.MOBILE * categories.AIR * (categories.ANTIAIR + categories.SCOUT)
        end,
    },
    {
        id = 'bombers',
        price = 70,
        name = 'Bombers',
        text = 'T1 attack bombers.',
        needs = { 'air' },
        units = function() return categories.TECH1 * categories.MOBILE * categories.AIR * categories.BOMBER end,
    },
    {
        id = 'anti_air',
        price = 60,
        name = 'Anti-air turrets',
        text = 'T1 anti-air turrets, and T2 flak once you can build T2.',
        units = function() return (categories.TECH1 + categories.TECH2) * categories.STRUCTURE * categories.ANTIAIR end,
    },
    {
        id = 'logistics',
        price = 60,
        name = 'Logistics',
        text = 'Mass storage, which makes extractors beside it better, and T2 radar.',
        units = function()
            return categories.TECH1 * categories.STRUCTURE * categories.MASSSTORAGE
                + categories.TECH2 * categories.STRUCTURE * categories.RADAR
        end,
    },
    {
        id = 't2_mex',
        price = 130,
        name = 'Deep extraction',
        text = 'Upgrade T1 mass extractors to T2, for three times the mass.',
        units = function() return categories.TECH2 * categories.MASSEXTRACTION end,
    },
    {
        id = 't2_land',
        price = 140,
        name = 'Armour division',
        text = 'T2 land factory, its tanks and its engineers.',
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.FACTORY * categories.LAND
                + categories.TECH2 * categories.MOBILE * categories.LAND * (categories.DIRECTFIRE + categories.ENGINEER)
        end,
    },
    {
        id = 't2_missiles',
        price = 100,
        name = 'Mobile missiles',
        text = 'T2 mobile missile launchers, for breaking defences from far away.',
        needs = { 't2_land' },
        units = function() return categories.TECH2 * categories.MOBILE * categories.LAND * categories.INDIRECTFIRE end,
    },
    {
        id = 't2_defence',
        price = 110,
        name = 'Fortifications',
        text = 'T2 point defence.',
        needs = { 't2_land', 'engineering' },
        units = function() return categories.TECH2 * categories.STRUCTURE * categories.DIRECTFIRE end,
    },
    {
        id = 'shields',
        price = 120,
        name = 'Shields',
        text = 'T2 shield generators and tactical missile defence.',
        needs = { 't2_land', 'engineering' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * (categories.SHIELD + categories.ANTIMISSILE)
        end,
    },
    {
        id = 't2_power',
        price = 110,
        name = 'Fusion power',
        text = 'T2 power generators, worth 25 T1 generators each.',
        needs = { 't2_land', 'engineering' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.ENERGYPRODUCTION
        end,
    },
    {
        id = 'gunships',
        price = 120,
        name = 'Gunships',
        text = 'T2 air factory and its gunships.',
        needs = { 'air' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH2 * categories.MOBILE * categories.AIR * categories.GROUNDATTACK
        end,
    },
    {
        id = 't2_batteries',
        price = 130,
        name = 'Batteries',
        text = 'T2 artillery and tactical missile launchers, which reach most of a sector.',
        needs = { 't2_land', 'engineering' },
        act = 2,
        units = function()
            return categories.TECH2 * categories.STRUCTURE * (categories.ARTILLERY + categories.TACTICALMISSILEPLATFORM)
        end,
    },
    {
        id = 't3_mex',
        price = 180,
        name = 'Deepest extraction',
        text = 'Upgrade T2 mass extractors to T3, for three times the mass again.',
        needs = { 't2_mex' },
        act = 2,
        units = function() return categories.TECH3 * categories.MASSEXTRACTION end,
    },
    {
        id = 't3_land',
        price = 180,
        name = 'Siege army',
        text = 'T3 land factory, its assault bots, its artillery and its engineers.',
        needs = { 't2_land' },
        act = 2,
        units = function()
            return categories.TECH3 * categories.STRUCTURE * categories.FACTORY * categories.LAND
                + categories.TECH3 * categories.MOBILE * categories.LAND
                    * (categories.DIRECTFIRE + categories.INDIRECTFIRE + categories.ENGINEER) - categories.SUBCOMMANDER
        end,
    },
    {
        id = 'escort',
        price = 100,
        name = 'Escort',
        text = 'Mobile flak, and mobile shields or stealth: T2, and T3 once you can build T3.',
        needs = { 't2_land' },
        units = function()
            return (categories.TECH2 + categories.TECH3) * categories.MOBILE * categories.LAND
                * (categories.ANTIAIR + categories.SHIELD + categories.COUNTERINTELLIGENCE) - categories.DIRECTFIRE
        end,
    },
    {
        id = 'air_assault',
        price = 60,
        name = 'Air assault',
        text = 'T1 transports, and T2 ones once you have a T2 air factory.',
        needs = { 'air' },
        units = function()
            return (categories.TECH1 + categories.TECH2) * categories.MOBILE * categories.AIR * categories.TRANSPORTFOCUS - categories.GROUNDATTACK
        end,
    },
    {
        id = 'strike_wing',
        price = 130,
        name = 'Strike wing',
        text = 'T2 air factory and its fighter-bombers.',
        needs = { 'air' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH2 * categories.MOBILE * categories.AIR * (categories.BOMBER + categories.ANTIAIR) - categories.ANTINAVY
        end,
    },
    {
        id = 'air_supremacy',
        price = 190,
        name = 'Air supremacy',
        text = 'T3 air factory: air superiority fighters, strategic bombers and heavy gunships.',
        needs = { 'gunships', 'strike_wing' },
        act = 3,
        units = function()
            return categories.TECH3 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH3 * categories.MOBILE * categories.AIR - categories.ANTINAVY
        end,
    },
    {
        id = 'bastion',
        price = 160,
        name = 'Bastion',
        text = 'T3 power generators, worth 125 T1 generators each, and T3 shield generators.',
        needs = { 't3_land' },
        act = 3,
        units = function()
            return categories.TECH3 * categories.STRUCTURE * (categories.ENERGYPRODUCTION + categories.SHIELD)
        end,
    },
    {
        id = 'prototype',
        price = 240,
        name = 'Prototype',
        text = 'One experimental in every fight. The Coalition pays two thirds of it.',
        needs = { 't3_land' },
        act = 4,
        once = true, paid = 2 / 3,
        units = function()
            -- Not the artillery that costs ten times as much, and nothing that needs a building of its own.
            return categories.EXPERIMENTAL * categories.MOBILE * (categories.LAND + categories.AIR)
                - categories.SATELLITE - categories.STRATEGIC * categories.ARTILLERY - categories.INSIGNIFICANTUNIT
        end,
    },
}
