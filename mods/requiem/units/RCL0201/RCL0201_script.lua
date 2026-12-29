-- The Reclaimed's T1 tank, the Dozer.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TDFGaussCannonWeapon = import('/lua/terranweapons.lua').TDFGaussCannonWeapon
local Hinge = import('/mods/requiem/modules/units/Parts.lua').Hinge

RCL0201 = ClassUnit(TLandUnit) {
    Weapons = {
        MainGun = ClassWeapon(TDFGaussCannonWeapon) {},
    },

    --- The blade lifts to drive, and digs in when it stops.
    OnMotionHorzEventChange = function(self, new, old)
        TLandUnit.OnMotionHorzEventChange(self, new, old)
        if self.Dead then
            return
        end
        self.Blade = self.Blade or Hinge(self, 'Blade', 'x')
        self.Blade:SetSpeed(40)
        self.Blade:SetGoal(new == 'Stopped' and 0 or -11)
    end,
}

TypeClass = RCL0201
