-- The Reclaimed's T1 air factory, the Roost.

local TAirFactoryUnit = import('/lua/terranunits.lua').TAirFactoryUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Working = import('/mods/requiem/modules/units/Structures.lua').Working

local Base = Working(TAirFactoryUnit, {
    { bone = 'Jib', turn = 'y', speed = 40, goals = { 35, -50, -20, 60 } },
    { bone = 'Arm_Left_B01', turn = 'y', speed = 50, goals = { 25, -30, 5 } },
    { bone = 'Arm_Left_B02', turn = 'z', speed = 30, goals = { 12, -8, 20, 0 } },
    { bone = 'Arm_Right_B01', turn = 'y', speed = 50, goals = { 30, 0, -25, 10 } },
    { bone = 'Arm_Right_B02', turn = 'z', speed = 30, goals = { -15, 5, -20 } },
}, {})

RCB0102 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'y', 300)
        Spin(self, 'Sock', 'y', 12)
    end,
}

TypeClass = RCB0102
