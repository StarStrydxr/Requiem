-- The Reclaimed's T1 submarine, the Gudgeon.

local TSubUnit = import('/lua/terranunits.lua').TSubUnit
local TerranWeapons = import('/lua/terranweapons.lua')
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCS0203 = ClassUnit(TSubUnit) {
    Weapons = {
        Torpedoes = ClassWeapon(TerranWeapons.TANTorpedoAngler) {},
        DeckGun = ClassWeapon(TerranWeapons.TDFLightPlasmaCannonWeapon) {},
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TSubUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Periscope', 'y', 25)
    end,

    --- Its screw turns while it's under way.
    OnMotionHorzEventChange = function(self, new, old)
        TSubUnit.OnMotionHorzEventChange(self, new, old)
        if self.Dead then
            return
        end
        self.Screw = self.Screw or Spin(self, 'Screw', 'z', 0)
        if new == 'Stopped' or new == 'Stopping' then
            self.Screw:SetTargetSpeed(0)
        else
            self.Screw:SetTargetSpeed(500)
        end
    end,
}

TypeClass = RCS0203
