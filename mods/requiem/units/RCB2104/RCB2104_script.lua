-- The Reclaimed's T1 anti-air turret, the Organ.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TAALinkedRailgun = import('/lua/terranweapons.lua').TAALinkedRailgun

RCB2104 = ClassUnit(TStructureUnit) {
    Weapons = {
        AAGun = ClassWeapon(TAALinkedRailgun) {
            FxMuzzleFlashScale = 0.35,

            --- With nothing to shoot at, the pipes stand up as an organ's should.
            OnCreate = function(self)
                TAALinkedRailgun.OnCreate(self)
                local aim = self:GetAimManipulator()
                if aim then
                    aim:SetResetPoseTime(9999999)
                    aim:SetHeadingPitch(0, 1.36)
                end
            end,
        },
    },
}

TypeClass = RCB2104
