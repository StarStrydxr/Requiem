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

    factory = { 'ueb0101', 'uab0101', 'urb0101', 'xsb0101', 'rcb0101' },
    power = { 'ueb1101', 'uab1101', 'urb1101', 'xsb1101', 'rcb1101' },
    turret = { 'ueb2101', 'uab2101', 'urb2101', 'xsb2101', 'rcb2101' },
    heavy_turret = { 'ueb2301', 'uab2301', 'urb2301', 'xsb2301', 'ueb2301' },
    anti_air = { 'ueb2104', 'uab2104', 'urb2104', 'xsb2104', 'rcb2104' },
    gate = { 'ueb0304', 'uab0304', 'urb0304', 'xsb0304', 'ueb0304' },
}
