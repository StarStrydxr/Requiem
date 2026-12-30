-- Made by dev/maps.py.
local ScenarioUtils = import('/lua/sim/ScenarioUtilities.lua')

function OnPopulate()
    ScenarioUtils.InitializeArmies()
end

function OnStart(self)
    for _, mod in __active_mods do
        if mod.name == 'Requiem' then
            return
        end
    end
    ForkThread(function()
        WaitSeconds(5)
        PrintText('This map needs the Requiem mod. Leave, and turn it on in the Mods Manager.', 24, 'ffffcc33', 30, 'center')
    end)
end
