-- The Reclaimed's T2 air factory HQ, the Crow's Nest.

local TAirFactoryUnit = import('/lua/terranunits.lua').TAirFactoryUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Structures = import('/mods/requiem/modules/units/Structures.lua')

--- What its support factory is too.
Deck = Structures.Working(TAirFactoryUnit, {
    { bone = 'Jib', turn = 'y', speed = 50, goals = { 35, -50, -20, 60 } },
    { bone = 'Arm_Left_B01', turn = 'y', speed = 70, goals = { 25, -30, 5 } },
    { bone = 'Arm_Left_B02', turn = 'z', speed = 40, goals = { 12, -8, 20, 0 } },
    { bone = 'Arm_Right_B01', turn = 'y', speed = 70, goals = { 30, 0, -25, 10 } },
    { bone = 'Arm_Right_B02', turn = 'z', speed = 40, goals = { -15, 5, -20 } },
}, {})

local Base = Structures.Headquarters(Deck)

RCB0202 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'y', 300)
        Spin(self, 'Sock', 'y', 12)
        Spin(self, 'Dish', 'y', 15)
    end,
}

TypeClass = RCB0202
