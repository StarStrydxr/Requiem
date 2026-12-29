-- The Reclaimed's T2 land factory HQ, the Foundry.

local TLandFactoryUnit = import('/lua/terranunits.lua').TLandFactoryUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Structures = import('/mods/requiem/modules/units/Structures.lua')

--- What its support factory is too.
Yard = Structures.Working(TLandFactoryUnit, {
    { bone = 'Crane', speed = 1, goals = { { 0, 0, 1.3 }, { 0, 0, -0.2 }, { 0, 0, 0.9 }, { 0, 0, 0.3 } } },
    { bone = 'Trolley', speed = 1.5, goals = { { 1.4, 0, 0 }, { 1.4, 0, 0 }, { -1.3, 0, 0 }, { -0.3, 0, 0 }, { 0.4, 0, 0 } } },
    { bone = 'Claw', turn = 'y', speed = 120, goals = { 60, -40, 130 } },
    { bone = 'Arm_Left_B01', turn = 'y', speed = 70, goals = { 25, -30, 5 } },
    { bone = 'Arm_Left_B02', turn = 'z', speed = 40, goals = { 4, -16, 10, -4 } },
    { bone = 'Arm_Right_B01', turn = 'y', speed = 70, goals = { 30, 0, -25, 10 } },
    { bone = 'Arm_Right_B02', turn = 'z', speed = 40, goals = { -5, 14, -10 } },
}, { { 'Smoke_1', 0.7 }, { 'Smoke_2', 0.55 }, { 'Smoke_3', 0.45 } })

local Base = Structures.Headquarters(Yard)

RCB0201 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'x', 360)
    end,
}

TypeClass = RCB0201
