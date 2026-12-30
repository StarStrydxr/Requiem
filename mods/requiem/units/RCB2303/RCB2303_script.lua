-- The Reclaimed's T2 artillery, the Steeplejack.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TIFArtilleryWeapon = import('/lua/terranweapons.lua').TIFArtilleryWeapon
local Resting = import('/mods/requiem/modules/units/Parts.lua').Resting

RCB2303 = ClassUnit(TStructureUnit) {
    Weapons = {
        MainGun = ClassWeapon(Resting(TIFArtilleryWeapon, 0.68)) {},
    },
}

TypeClass = RCB2303
