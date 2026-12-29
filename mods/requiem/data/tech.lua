-- What players can build. Everyone starts with `Start`; each technology unlocks more.
--
--   id        permanent: saved runs name it. Never rename or reuse one
--   units     what it unlocks, for every faction at once
--   needs     offered only to a player who has one of these technologies or relics
--   act       offered from this act on, if not from the first
--   price     what the merchant asks, in Coalition Coins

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
}
