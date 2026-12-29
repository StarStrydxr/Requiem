-- The Reclaimed's T1 power generator, the Flywheel.

local TEnergyCreationUnit = import('/lua/terranunits.lua').TEnergyCreationUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Chimneys = import('/mods/requiem/modules/units/Structures.lua').Chimneys

RCB1101 = ClassUnit(TEnergyCreationUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TEnergyCreationUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Wheel', 'x', 220)
        Chimneys(self, { { 'Smoke', 0.25 } }, self.Trash)
    end,
}

TypeClass = RCB1101
