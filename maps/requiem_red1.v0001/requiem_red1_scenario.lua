-- Made by dev/maps.py.
version = 3
ScenarioInfo = {
    name = "Requiem act 1: The Digs (The Red Line)",
    description = "Act 1 of The Red Line, one of the series of maps of the Requiem mod, for one to eight players and bots against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 1,
    size = {1024, 1024},
    map = '/maps/requiem_red1.v0001/requiem_red1.scmap',
    save = '/maps/requiem_red1.v0001/requiem_red1_save.lua',
    script = '/maps/requiem_red1.v0001/requiem_red1_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua): which of data/maps.lua's this is, and its
    -- sectors (modules/sim/Places.lua).
    requiem = {
        act = 1,
        map = 'red1',
        sectors = {
            { x = 0, z = 0, width = 576, height = 576, places = 8, ground = 'Open country, broken land' },
            { x = 0, z = 576, width = 576, height = 448, places = 8, ground = 'A narrow front, plains' },
            { x = 576, z = 0, width = 448, height = 384, places = 4, ground = 'Close quarters, hills' },
            { x = 576, z = 384, width = 448, height = 320, places = 4, ground = 'A long march, a valley' },
            { x = 576, z = 704, width = 448, height = 320, places = 4, ground = 'Close quarters, high plateaus' },
        },
    },
    Configurations = {
        ['standard'] = {
            teams = {
                { name = 'FFA', armies = {'ARMY_1', 'ARMY_2', 'ARMY_3', 'ARMY_4', 'ARMY_5', 'ARMY_6', 'ARMY_7', 'ARMY_8'} },
            },
            customprops = {
                -- The opponents (modules/sim/Enemies.lua).
                ['ExtraArmies'] = STRING('REQUIEM_1 REQUIEM_2 REQUIEM_3 REQUIEM_4 REQUIEM_5 REQUIEM_6 REQUIEM_7 REQUIEM_8'),
            },
        },
    },
}
