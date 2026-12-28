local ScenarioUtils = import('/lua/sim/ScenarioUtilities.lua')

local Uid = 'f8dee63a-de0b-4c7b-b594-3b92c5b38b64'

function OnPopulate()
    ScenarioUtils.InitializeArmies()
end

function OnStart(self)
    for _, mod in __active_mods do
        if mod.uid == Uid then
            return
        end
    end
    ForkThread(function()
        WaitSeconds(5)
        PrintText('This map needs the Requiem mod. Leave, and turn it on under Mods in the lobby.', 24, 'ffffcc33', 30, 'center')
    end)
end
