-- The Reclaimed's T1 gunship, the Thresher.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TDFRiotWeapon = import('/lua/terranweapons.lua').TDFRiotWeapon
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

RCA0105 = ClassUnit(TAirUnit) {
    PlayDestructionEffects = true,

    Weapons = {
        ChainGun = ClassWeapon(TDFRiotWeapon) {
            FxMuzzleFlashScale = 0.4,

            --- The barrels turn while there's something to shoot.
            OnGotTarget = function(self)
                TDFRiotWeapon.OnGotTarget(self)
                self.unit:TurnBarrels(900)
            end,

            OnLostTarget = function(self)
                TDFRiotWeapon.OnLostTarget(self)
                self.unit:TurnBarrels(0)
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan_Left', 'y', 1100)
        Spin(self, 'Fan_Right', 'y', -950)
        Spin(self, 'Saw', 'x', 700)
    end,

    TurnBarrels = function(self, speed)
        if self.Dead then
            return
        end
        self.Barrels = self.Barrels or Spin(self, 'Barrels', 'z', 900)
        self.Barrels:SetTargetSpeed(speed)
    end,
}

TypeClass = RCA0105
