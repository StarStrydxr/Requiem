-- What players can build. Everyone starts with `Start`; each technology unlocks more.
--
--   id        permanent: saved runs name it. Never rename or reuse one
--   units     what it unlocks, for every faction at once
--   needs     offered only to a player who has one of these technologies or relics

function Start()
    return categories.TECH1 * categories.LAND * categories.FACTORY
        + categories.TECH1 * categories.ENGINEER * categories.LAND * categories.MOBILE
        + categories.TECH1 * categories.MASSEXTRACTION
        + categories.TECH1 * categories.STRUCTURE * categories.ENERGYPRODUCTION - categories.HYDROCARBON
        + categories.TECH1 * categories.STRUCTURE * categories.DIRECTFIRE
        + categories.TECH1 * categories.STRUCTURE * categories.WALL
        + categories.TECH1 * categories.MOBILE * categories.LAND * (categories.DIRECTFIRE + categories.SCOUT + categories.ANTIAIR)
end

Technologies = {
    {
        id = 'artillery',
        name = 'Light artillery',
        text = 'T1 mobile artillery, which outranges point defence.',
        units = function() return categories.TECH1 * categories.MOBILE * categories.LAND * categories.INDIRECTFIRE end,
    },
    {
        id = 'air',
        name = 'Air wing',
        text = 'T1 air factory, interceptors and air scouts.',
        units = function()
            return categories.TECH1 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH1 * categories.MOBILE * categories.AIR * (categories.ANTIAIR + categories.SCOUT)
        end,
    },
    {
        id = 'bombers',
        name = 'Bombers',
        text = 'T1 attack bombers.',
        needs = { 'air' },
        units = function() return categories.TECH1 * categories.MOBILE * categories.AIR * categories.BOMBER end,
    },
    {
        id = 'anti_air',
        name = 'Anti-air turrets',
        text = 'T1 anti-air turrets, and T2 flak once you can build T2.',
        units = function() return (categories.TECH1 + categories.TECH2) * categories.STRUCTURE * categories.ANTIAIR end,
    },
    {
        id = 'logistics',
        name = 'Logistics',
        text = 'Mass storage, energy storage, hydrocarbon plants and radar.',
        units = function()
            return categories.TECH1 * categories.STRUCTURE
                * (categories.MASSSTORAGE + categories.ENERGYSTORAGE + categories.HYDROCARBON + categories.RADAR)
        end,
    },
    {
        id = 't2_mex',
        name = 'Deep extraction',
        text = 'Upgrade T1 mass extractors to T2, for three times the mass.',
        units = function() return categories.TECH2 * categories.MASSEXTRACTION end,
    },
    {
        id = 't2_land',
        name = 'Armour division',
        text = 'T2 land factory, its tanks and its engineers.',
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.FACTORY * categories.LAND
                + categories.TECH2 * categories.MOBILE * categories.LAND * (categories.DIRECTFIRE + categories.ENGINEER)
        end,
    },
    {
        id = 't2_missiles',
        name = 'Mobile missiles',
        text = 'T2 mobile missile launchers, for breaking defences from far away.',
        needs = { 't2_land' },
        units = function() return categories.TECH2 * categories.MOBILE * categories.LAND * categories.INDIRECTFIRE end,
    },
    {
        id = 't2_defence',
        name = 'Fortifications',
        text = 'T2 point defence.',
        needs = { 't2_land', 'engineering' },
        units = function() return categories.TECH2 * categories.STRUCTURE * categories.DIRECTFIRE end,
    },
    {
        id = 'shields',
        name = 'Shields',
        text = 'T2 shield generators and tactical missile defence.',
        needs = { 't2_land', 'engineering' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * (categories.SHIELD + categories.ANTIMISSILE)
        end,
    },
    {
        id = 't2_power',
        name = 'Fusion power',
        text = 'T2 power generators, worth 25 T1 generators each.',
        needs = { 't2_land', 'engineering' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.ENERGYPRODUCTION
        end,
    },
    {
        id = 'gunships',
        name = 'Gunships',
        text = 'T2 air factory and its gunships.',
        needs = { 'air' },
        units = function()
            return categories.TECH2 * categories.STRUCTURE * categories.FACTORY * categories.AIR
                + categories.TECH2 * categories.MOBILE * categories.AIR * categories.GROUNDATTACK
        end,
    },
}
