-- What the enemy's units are, for each of FAF's factions: UEF, Aeon, Cybran, Seraphim.
-- data/sectors.lua asks for them by these names.

Units = {
    scout = { 'uel0101', 'ual0101', 'url0101', 'xsl0101' },
    tank = { 'uel0201', 'ual0201', 'url0107', 'xsl0201' },
    artillery = { 'uel0103', 'ual0103', 'url0103', 'xsl0103' },
    bomber = { 'uea0103', 'uaa0103', 'ura0103', 'xsa0103' },
    heavy_tank = { 'uel0202', 'ual0202', 'url0202', 'xsl0202' },
    missiles = { 'uel0111', 'ual0111', 'url0111', 'xsl0111' },
    support_commander = { 'uel0301', 'ual0301', 'url0301', 'xsl0301' },
    commander = { 'uel0001', 'ual0001', 'url0001', 'xsl0001' },

    factory = { 'ueb0101', 'uab0101', 'urb0101', 'xsb0101' },
    power = { 'ueb1101', 'uab1101', 'urb1101', 'xsb1101' },
    turret = { 'ueb2101', 'uab2101', 'urb2101', 'xsb2101' },
    gate = { 'ueb0304', 'uab0304', 'urb0304', 'xsb0304' },
}
