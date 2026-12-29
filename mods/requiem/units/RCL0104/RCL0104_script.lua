-- The Reclaimed's T1 mobile anti-air, the Porcupine.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TAALinkedRailgun = import('/lua/terranweapons.lua').TAALinkedRailgun
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Base = Parts.Wheeled(TLandUnit, { { 'Wheel_Left', 0.108 }, { 'Wheel_Right', 0.108 } })

RCL0104 = ClassUnit(Base) {
    Weapons = {
        AAGun = ClassWeapon(TAALinkedRailgun) {
            FxMuzzleFlashScale = 0.25,

            --- With nothing to shoot at, the pipes still point up.
            OnCreate = function(self)
                TAALinkedRailgun.OnCreate(self)
                local aim = self:GetAimManipulator()
                if aim then
                    aim:SetResetPoseTime(9999999)
                    aim:SetHeadingPitch(0, 0.75)
                end
            end,
        },
    },
}

TypeClass = RCL0104
