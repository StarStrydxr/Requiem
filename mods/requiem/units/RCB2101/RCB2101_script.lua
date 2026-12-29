-- The Reclaimed's T1 point defence, the Stovepipe.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TDFGaussCannonWeapon = import('/lua/terranweapons.lua').TDFGaussCannonWeapon

RCB2101 = ClassUnit(TStructureUnit) {
    Weapons = {
        MainGun = ClassWeapon(TDFGaussCannonWeapon) {},
    },
}

TypeClass = RCB2101
