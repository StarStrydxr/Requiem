-- The Reclaimed's T1 land factory, the Chop Shop.

local TLandFactoryUnit = import('/lua/terranunits.lua').TLandFactoryUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Working = import('/mods/requiem/modules/units/Structures.lua').Working

local Base = Working(TLandFactoryUnit, {
    { bone = 'Crane', speed = 0.8, goals = { { 0, 0, 0.7 }, { 0, 0, -0.9 }, { 0, 0, -1.4 }, { 0, 0, 0.2 } } },
    { bone = 'Trolley', speed = 1.2, goals = { { 1.4, 0, 0 }, { 1.4, 0, 0 }, { -1.3, 0, 0 }, { -0.3, 0, 0 }, { 0.4, 0, 0 } } },
    { bone = 'Claw', turn = 'y', speed = 90, goals = { 60, -40, 130 } },
    { bone = 'Arm_Left_B01', turn = 'y', speed = 50, goals = { 25, -30, 5 } },
    { bone = 'Arm_Left_B02', turn = 'z', speed = 30, goals = { 12, -8, 20, 0 } },
    { bone = 'Arm_Right_B01', turn = 'y', speed = 50, goals = { 30, 0, -25, 10 } },
    { bone = 'Arm_Right_B02', turn = 'z', speed = 30, goals = { -15, 5, -20 } },
}, { { 'Smoke_1', 0.5 }, { 'Smoke_2', 0.4 }, { 'Smoke_3', 0.3 } })

RCB0101 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'x', 240)
    end,
}

TypeClass = RCB0101
