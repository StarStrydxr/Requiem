-- Made by dev/maps.py.
version = 3
ScenarioInfo = {
    name = "Requiem act 3: The Furnace (The Long Road)",
    description = "Act 3 of The Long Road, one of the series of maps of the Requiem mod, for one to eight players and bots against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 3,
    size = {1024, 1024},
    map = '/maps/requiem_act3.v0003/requiem_act3.scmap',
    save = '/maps/requiem_act3.v0003/requiem_act3_save.lua',
    script = '/maps/requiem_act3.v0003/requiem_act3_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua): which of data/maps.lua's this is, and its
    -- sectors (modules/sim/Places.lua).
    requiem = {
        act = 3,
        map = 'act3',
        sectors = {
            { x = 0, z = 0, width = 576, height = 576, places = 8, ground = 'Corner to corner, hills' },
            { x = 0, z = 576, width = 576, height = 448, places = 8, ground = 'A narrow front, broken land' },
            { x = 576, z = 0, width = 448, height = 384, places = 4, ground = 'Close quarters, a valley' },
            { x = 576, z = 384, width = 448, height = 320, places = 4, ground = 'Close quarters, plains' },
            { x = 576, z = 704, width = 448, height = 320, places = 4, ground = 'Close quarters, mountains' },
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
