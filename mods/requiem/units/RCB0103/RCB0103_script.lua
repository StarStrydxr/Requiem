-- The Reclaimed's T1 naval factory, the Slipway.

local TSeaFactoryUnit = import('/lua/terranunits.lua').TSeaFactoryUnit
local Working = import('/mods/requiem/modules/units/Structures.lua').Working

local Base = Working(TSeaFactoryUnit, {
    { bone = 'Crane_1', turn = 'y', speed = 20, goals = { 25, -20, 10, -35 } },
    { bone = 'Trolley_1', speed = 1, goals = { { 1.2, 0, 0 }, { 0, 0, 0 }, { 0.6, 0, 0 } } },
    { bone = 'Crane_2', turn = 'y', speed = 20, goals = { -30, 15, -10 } },
    { bone = 'Trolley_2', speed = 1, goals = { { 0.4, 0, 0 }, { 1.4, 0, 0 }, { 0, 0, 0 }, { 0.8, 0, 0 } } },
    { bone = 'Arm_1_B01', turn = 'y', speed = 50, goals = { 25, -30, 5 } },
    { bone = 'Arm_1_B02', turn = 'z', speed = 30, goals = { 12, -8, 20, 0 } },
    { bone = 'Arm_2_B01', turn = 'y', speed = 50, goals = { 30, 0, -25, 10 } },
    { bone = 'Arm_2_B02', turn = 'z', speed = 30, goals = { 15, -5, 20 } },
}, { { 'Smoke_1', 0.4 } })

RCB0103 = ClassUnit(Base) {
    --- The half-built hull on the slip makes room for a real ship.
    OnStartBuild = function(self, unitBeingBuilt, order)
        Base.OnStartBuild(self, unitBeingBuilt, order)
        if order ~= 'Upgrade' then
            self:HideBone('Hull', true)
        end
    end,

    OnFailedToBuild = function(self)
        Base.OnFailedToBuild(self)
        self:ShowBone('Hull', true)
    end,

    --- The ship has left.
    PlayFxRollOffEnd = function(self)
        Base.PlayFxRollOffEnd(self)
        self:ShowBone('Hull', true)
    end,
}

TypeClass = RCB0103
