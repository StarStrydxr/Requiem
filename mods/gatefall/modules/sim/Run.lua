-- The run. For now it only starts one: sectors, goals and gates are step 1 (docs/step-1.md).

local Base = import('/mods/gatefall/modules/sim/Base.lua')
local Commander = import('/mods/gatefall/modules/sim/Commander.lua')

--- Starts the run a Gatefall map describes in its scenario file.
---@param info { act: number }
function Start(info)
    Commander.StartRun()
    for army, brain in ipairs(ArmyBrains) do
        if brain.BrainType == 'Human' then
            local placed = Base.Place(brain, info.act, 1)
            LOG('Gatefall: act ' .. info.act .. ' starts for army ' .. army .. ' with a base of ' .. placed .. ' units')
        end
    end
end
