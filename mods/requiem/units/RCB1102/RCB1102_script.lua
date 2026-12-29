-- The Reclaimed's hydrocarbon power plant, the Kettle.

local TEnergyCreationUnit = import('/lua/terranunits.lua').TEnergyCreationUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Chimneys = import('/mods/requiem/modules/units/Structures.lua').Chimneys

RCB1102 = ClassUnit(TEnergyCreationUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TEnergyCreationUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan_Left', 'z', 400)
        Spin(self, 'Fan_Right', 'z', -400)
        if layer == 'Land' then
            Chimneys(self, { { 'Smoke_1', 0.8 }, { 'Smoke_2', 0.6 }, { 'Smoke_3', 0.7 } }, self.Trash)
        end
    end,
}

TypeClass = RCB1102
