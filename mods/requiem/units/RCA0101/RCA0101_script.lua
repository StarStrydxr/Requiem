-- The Reclaimed's T1 air scout, the Kite.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCA0101 = ClassUnit(TAirUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Propeller', 'z', 1100)
    end,
}

TypeClass = RCA0101
