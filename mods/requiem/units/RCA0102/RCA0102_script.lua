-- The Reclaimed's T1 interceptor, the Horsefly.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TAirToAirLinkedRailgun = import('/lua/terranweapons.lua').TAirToAirLinkedRailgun
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCA0102 = ClassUnit(TAirUnit) {
    PlayDestructionEffects = true,

    Weapons = {
        NailGuns = ClassWeapon(TAirToAirLinkedRailgun) {},
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Turbine', 'z', 900)
    end,
}

TypeClass = RCA0102
