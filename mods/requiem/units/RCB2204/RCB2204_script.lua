-- The Reclaimed's T2 anti-air flak, the Belfry.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TAAFlakArtilleryCannon = import('/lua/terranweapons.lua').TAAFlakArtilleryCannon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

RCB2204 = ClassUnit(TStructureUnit) {
    Weapons = {
        AAGun = ClassWeapon(Parts.Resting(TAAFlakArtilleryCannon, 0.9)) {},
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TStructureUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Vane', 'y', 14)
    end,
}

TypeClass = RCB2204
