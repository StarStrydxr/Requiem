-- The Reclaimed's T1 mobile artillery, the Slinger. The arm swings while the weapon charges, and the
-- bale leaves at the top.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TIFHighBallisticMortarWeapon = import('/lua/terranweapons.lua').TIFHighBallisticMortarWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Base = Parts.Wheeled(TLandUnit, {
    { 'Wheel_Left_1', 0.108 }, { 'Wheel_Left_2', 0.144 }, { 'Wheel_Right_1', 0.108 }, { 'Wheel_Right_2', 0.144 },
})

RCL0103 = ClassUnit(Base) {
    Weapons = {
        MainGun = ClassWeapon(TIFHighBallisticMortarWeapon) {
            FxMuzzleFlash = {},

            PlayFxRackSalvoChargeSequence = function(self)
                TIFHighBallisticMortarWeapon.PlayFxRackSalvoChargeSequence(self)
                self.unit:Swing()
            end,

            CreateProjectileAtMuzzle = function(self, muzzle)
                self.unit:HideBone('Bale', true)
                return TIFHighBallisticMortarWeapon.CreateProjectileAtMuzzle(self, muzzle)
            end,
        },
    },

    Swing = function(self)
        self.Arm = self.Arm or Parts.Hinge(self, 'Arm', 'x')
        if self.Winding then
            KillThread(self.Winding)
        end
        self.Winding = self.Trash:Add(ForkThread(self.WindThread, self))
    end,

    --- Up and over, then slowly back down for the next bale.
    WindThread = function(self)
        self.Arm:SetSpeed(560):SetGoal(118)
        WaitSeconds(0.7)
        self.Arm:SetSpeed(45):SetGoal(0)
        WaitSeconds(2.8)
        self:ShowBone('Bale', true)
        self.Winding = nil
    end,
}

TypeClass = RCL0103
