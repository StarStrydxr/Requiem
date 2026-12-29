-- The Reclaimed's T2 tank, the Steamroller. The roller turns, but it's only for show.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TDFGaussCannonWeapon = import('/lua/terranweapons.lua').TDFGaussCannonWeapon
local Wheeled = import('/mods/requiem/modules/units/Parts.lua').Wheeled

RCL0202 = ClassUnit(Wheeled(TLandUnit, { { 'Roller', 0.252 } })) {
    Weapons = {
        MainGun = ClassWeapon(TDFGaussCannonWeapon) {},
    },
}

TypeClass = RCL0202
