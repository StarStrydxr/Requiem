-- The Reclaimed's T1 land scout, the Ferret.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TDFMachineGunWeapon = import('/lua/terranweapons.lua').TDFMachineGunWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Base = Parts.Wheeled(TLandUnit, { { 'Wheel_Back', 0.146 }, { 'Wheel_Left', 0.095 }, { 'Wheel_Right', 0.095 } })

RCL0101 = ClassUnit(Base) {
    Weapons = {
        MainGun = ClassWeapon(TDFMachineGunWeapon) {},
    },

    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Dish', 'y', 70)
    end,
}

TypeClass = RCL0101
