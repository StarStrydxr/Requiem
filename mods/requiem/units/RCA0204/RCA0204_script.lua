-- The Reclaimed's T2 torpedo bomber, the Gannet. Both torpedoes go at once.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TANTorpedoAngler = import('/lua/terranweapons.lua').TANTorpedoAngler
local Parts = import('/mods/requiem/modules/units/Parts.lua')

RCA0204 = ClassUnit(TAirUnit) {
    PlayDestructionEffects = true,

    Weapons = {
        Torpedo = ClassWeapon(Parts.Reloading(TANTorpedoAngler, { 'Torpedo_1', 'Torpedo_2' }, 6)) {
            FxMuzzleFlash = {},
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Propeller', 'z', 1200)
    end,
}

TypeClass = RCA0204
