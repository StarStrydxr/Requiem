-- The Reclaimed's T1 transport, the Gantry.

local AirTransport = import('/lua/defaultunits.lua').AirTransport
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCA0107 = ClassUnit(AirTransport) {
    PlayDestructionEffects = true,
    AirDestructionEffectBones = { 'Fan_Front_Left', 'Fan_Front_Right', 'Fan_Back_Left', 'Fan_Back_Right' },

    OnStopBeingBuilt = function(self, builder, layer)
        AirTransport.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan_Front_Left', 'y', 800)
        Spin(self, 'Fan_Front_Right', 'y', -720)
        Spin(self, 'Fan_Back_Left', 'y', -720)
        Spin(self, 'Fan_Back_Right', 'y', 800)
    end,
}

TypeClass = RCA0107
