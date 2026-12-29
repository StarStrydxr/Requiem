-- The Reclaimed's T2 gunship, the Six-Shooter. It empties the cylinder, which turns while it loads.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TDFFragmentationGrenadeLauncherWeapon = import('/lua/terranweapons.lua').TDFFragmentationGrenadeLauncherWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

RCA0203 = ClassUnit(TAirUnit) {
    PlayDestructionEffects = true,

    Weapons = {
        Grenades = ClassWeapon(TDFFragmentationGrenadeLauncherWeapon) {
            FxMuzzleFlashScale = 0.4,

            OnWeaponFired = function(self)
                TDFFragmentationGrenadeLauncherWeapon.OnWeaponFired(self)
                self.unit:TurnCylinder()
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Fan_Left', 'y', 1100)
        Parts.Spin(self, 'Fan_Right', 'y', -950)
        Parts.Spin(self, 'Tail_Fan', 'x', 900)
    end,

    --- Half a turn. All six tubes are alike, so it doesn't matter which way it ends up.
    TurnCylinder = function(self)
        self.Cylinder = self.Cylinder or Parts.Hinge(self, 'Cylinder', 'z')
        self.Turned = not self.Turned
        self.Cylinder:SetSpeed(90):SetGoal(self.Turned and 180 or 0)
    end,
}

TypeClass = RCA0203
