-- The step 1 prototype's map. It borrows the terrain, mass points and start positions of Seton's
-- Clutch from the player's own copy of the game, so no game files are in this repository.
-- For development only: released acts have maps of their own.
version = 3
ScenarioInfo = {
    name = "Gatefall prototype",
    description = "For developing the Gatefall mod. Needs the mod switched on.",
    type = 'skirmish',
    starts = true,
    preview = '',
    size = {1024, 1024},
    map = '/maps/SCMP_009/SCMP_009.scmap',
    save = '/maps/SCMP_009/SCMP_009_save.lua',
    script = '/maps/gatefall_proto/gatefall_proto_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua).
    gatefall = { act = 1 },
    Configurations = {
        ['standard'] = {
            teams = {
                { name = 'FFA', armies = {'ARMY_1','ARMY_2',} },
            },
            customprops = {
            },
        },
    }}
