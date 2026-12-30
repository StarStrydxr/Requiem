-- The Reclaimed's tactical missile defence, the Barber.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TAMPhalanxWeapon = import('/lua/terranweapons.lua').TAMPhalanxWeapon
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

local Speed = 900

RCB4201 = ClassUnit(TStructureUnit) {
    Weapons = {
        MissileGun = ClassWeapon(TAMPhalanxWeapon) {
            PlayFxWeaponUnpackSequence = function(self)
                self.Barrels = self.Barrels or Spin(self.unit, 'Barrels', 'z', Speed)
                self.Barrels:SetTargetSpeed(Speed)
                TAMPhalanxWeapon.PlayFxWeaponUnpackSequence(self)
            end,

            PlayFxWeaponPackSequence = function(self)
                if self.Barrels then
                    self.Barrels:SetTargetSpeed(0)
                end
                TAMPhalanxWeapon.PlayFxWeaponPackSequence(self)
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TStructureUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Pole', 'y', 60)
        Spin(self, 'Dish', 'y', 90)
    end,
}

TypeClass = RCB4201
