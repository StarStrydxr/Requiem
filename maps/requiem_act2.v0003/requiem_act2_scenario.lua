-- Made by dev/maps.py.
version = 3
ScenarioInfo = {
    name = "Requiem act 2: The Shelf (The Long Road)",
    description = "Act 2 of The Long Road, one of the series of maps of the Requiem mod, for one to eight players and bots against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 3,
    size = {1024, 1024},
    map = '/maps/requiem_act2.v0003/requiem_act2.scmap',
    save = '/maps/requiem_act2.v0003/requiem_act2_save.lua',
    script = '/maps/requiem_act2.v0003/requiem_act2_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua): which of data/maps.lua's this is, and its
    -- sectors (modules/sim/Places.lua).
    requiem = {
        act = 2,
        map = 'act2',
        sectors = {
            { x = 0, z = 0, width = 512, height = 640, places = 8, ground = 'Open country, terraces' },
            { x = 512, z = 0, width = 512, height = 384, places = 8, ground = 'Close quarters, mountains' },
            { x = 0, z = 640, width = 512, height = 384, places = 8, ground = 'A long march, plains' },
            { x = 512, z = 384, width = 512, height = 640, places = 8, ground = 'Open country, broken land' },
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
