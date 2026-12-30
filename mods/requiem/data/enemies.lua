-- Who the opponents can be, and what each of them uses. data/sectors.lua and data/opponents.lua ask
-- for units by the names in the first column.

-- In the order of the columns below. The first four are FAF's own, in FAF's order.
Factions = { 'UEF', 'Aeon', 'Cybran', 'Seraphim', 'The Reclaimed' }

-- The Reclaimed's own units are the mod's (units/). What they can't build yet, they took from the UEF.
Units = {
    scout = { 'uel0101', 'ual0101', 'url0101', 'xsl0101', 'rcl0101' },
    light_bot = { 'uel0106', 'ual0106', 'url0106', 'xsl0101', 'rcl0106' }, -- the Seraphim's scout is theirs
    tank = { 'uel0201', 'ual0201', 'url0107', 'xsl0201', 'rcl0201' },
    artillery = { 'uel0103', 'ual0103', 'url0103', 'xsl0103', 'rcl0103' },
    bomber = { 'uea0103', 'uaa0103', 'ura0103', 'xsa0103', 'rca0103' },
    heavy_tank = { 'uel0202', 'ual0202', 'url0202', 'xsl0202', 'rcl0202' },
    missiles = { 'uel0111', 'ual0111', 'url0111', 'xsl0111', 'rcl0111' },
    flak = { 'uel0205', 'ual0205', 'url0205', 'xsl0205', 'rcl0205' },
    gunship = { 'uea0203', 'uaa0203', 'ura0203', 'xsa0203', 'rca0203' },
    light_flak = { 'uel0104', 'ual0104', 'url0104', 'xsl0104', 'rcl0104' },
    light_gunship = { 'uea0203', 'uaa0203', 'xra0105', 'xsa0203', 'rca0105' }, -- only the Cybran have a T1 one too
    siege_bot = { 'uel0303', 'ual0303', 'url0303', 'xsl0303', 'uel0303' },
    heavy_artillery = { 'uel0304', 'ual0304', 'url0304', 'xsl0304', 'uel0304' },
    support_commander = { 'uel0301', 'ual0301', 'url0301', 'xsl0301', 'uel0301' },
    commander = { 'uel0001', 'ual0001', 'url0001', 'xsl0001', 'rcl0001' },
    transport = { 'uea0104', 'uaa0104', 'ura0104', 'xsa0104', 'uea0104' }, -- T2, for modules/sim/Airlift.lua

    engineer = { 'uel0105', 'ual0105', 'url0105', 'xsl0105', 'rcl0105' },

    -- Buildings (data/strongholds.lua).
    factory = { 'ueb0101', 'uab0101', 'urb0101', 'xsb0101', 'rcb0101' },
    heavy_factory = { 'ueb0201', 'uab0201', 'urb0201', 'xsb0201', 'rcb0201' },
    great_factory = { 'ueb0301', 'uab0301', 'urb0301', 'xsb0301', 'ueb0301' },
    air_factory = { 'ueb0102', 'uab0102', 'urb0102', 'xsb0102', 'rcb0102' },
    mex = { 'ueb1103', 'uab1103', 'urb1103', 'xsb1103', 'rcb1103' },
    hydro = { 'ueb1102', 'uab1102', 'urb1102', 'xsb1102', 'rcb1102' },
    radar = { 'ueb3101', 'uab3101', 'urb3101', 'xsb3101', 'rcb3101' },
    wall = { 'ueb5101', 'uab5101', 'urb5101', 'xsb5101', 'rcb5101' },
    shield = { 'ueb4202', 'uab4202', 'urb4202', 'xsb4202', 'rcb4202' },
    artillery_post = { 'ueb2303', 'uab2303', 'urb2303', 'xsb2303', 'rcb2303' },
    heavy_anti_air = { 'ueb2204', 'uab2204', 'urb2204', 'xsb2204', 'rcb2204' },
    power = { 'ueb1101', 'uab1101', 'urb1101', 'xsb1101', 'rcb1101' },
    turret = { 'ueb2101', 'uab2101', 'urb2101', 'xsb2101', 'rcb2101' },
    heavy_turret = { 'ueb2301', 'uab2301', 'urb2301', 'xsb2301', 'rcb2301' },
    anti_air = { 'ueb2104', 'uab2104', 'urb2104', 'xsb2104', 'rcb2104' },
    gate = { 'ueb0304', 'uab0304', 'urb0304', 'xsb0304', 'ueb0304' },

    -- From FAF's campaigns, for what fights are about (modules/sim/Goals.lua).
    truck = { 'uec0001', 'uec0001', 'uec0001', 'uec0001', 'uec0001' },
    beacon = { 'uec1904', 'uac1902', 'urc1902', 'xsc1902', 'urc1902' },
}

-- The same, for those that aren't anybody's own.
Special = { archive = 'urc1901', carrier = 'ope6003', pod = 'ope3001' }
