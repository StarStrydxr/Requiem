-- The Reclaimed's T2 point defence, the Yard Dog.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TDFGaussCannonWeapon = import('/lua/terranweapons.lua').TDFGaussCannonWeapon

RCB2301 = ClassUnit(TStructureUnit) {
    Weapons = {
        MainGun = ClassWeapon(TDFGaussCannonWeapon) {},
    },
}

TypeClass = RCB2301
