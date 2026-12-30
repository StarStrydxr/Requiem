-- The Reclaimed's air staging facility, the Pit Stop.

local TAirStagingPlatformUnit = import('/lua/terranunits.lua').TAirStagingPlatformUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCB5202 = ClassUnit(TAirStagingPlatformUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TAirStagingPlatformUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Sign', 'y', 24)
    end,
}

TypeClass = RCB5202
