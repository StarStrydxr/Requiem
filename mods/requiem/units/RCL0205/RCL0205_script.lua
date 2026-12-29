-- The Reclaimed's T2 mobile flak, the Foghorn.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TAAFlakArtilleryCannon = import('/lua/terranweapons.lua').TAAFlakArtilleryCannon
local Wheeled = import('/mods/requiem/modules/units/Parts.lua').Wheeled

RCL0205 = ClassUnit(Wheeled(TLandUnit, { { 'Wheel_Left', 0.129 }, { 'Wheel_Right', 0.129 } })) {
    Weapons = {
        AAGun = ClassWeapon(TAAFlakArtilleryCannon) {
            --- With nothing to shoot at, the horns still point up.
            OnCreate = function(self)
                TAAFlakArtilleryCannon.OnCreate(self)
                local aim = self:GetAimManipulator()
                if aim then
                    aim:SetResetPoseTime(9999999)
                    aim:SetHeadingPitch(0, 0.66)
                end
            end,
        },
    },
}

TypeClass = RCL0205
