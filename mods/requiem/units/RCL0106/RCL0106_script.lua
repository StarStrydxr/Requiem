-- The Reclaimed's T1 light assault bot, the Rivet.

local TWalkingLandUnit = import('/lua/terranunits.lua').TWalkingLandUnit
local TDFMachineGunWeapon = import('/lua/terranweapons.lua').TDFMachineGunWeapon

RCL0106 = ClassUnit(TWalkingLandUnit) {
    Weapons = {
        RivetGun = ClassWeapon(TDFMachineGunWeapon) {},
    },
}

TypeClass = RCL0106
