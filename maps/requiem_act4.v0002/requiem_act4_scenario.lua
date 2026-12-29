-- Made by dev/maps.py.
version = 3
ScenarioInfo = {
    name = "Requiem act 4: The Hollow",
    description = "Act 4 of the Requiem mod, for one to eight players against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 2,
    size = {1024, 1024},
    map = '/maps/requiem_act4.v0002/requiem_act4.scmap',
    save = '/maps/requiem_act4.v0002/requiem_act4_save.lua',
    script = '/maps/requiem_act4.v0002/requiem_act4_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua).
    requiem = { act = 4 },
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
