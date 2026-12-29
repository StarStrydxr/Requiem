-- The Reclaimed's T2 mobile missile launcher, the Bottle Rocket. The rack tips up to fire.

local TLandUnit = import('/lua/terranunits.lua').TLandUnit
local TIFCruiseMissileUnpackingLauncher = import('/lua/terranweapons.lua').TIFCruiseMissileUnpackingLauncher
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Wheel = 0.124
local Base = Parts.Wheeled(TLandUnit, {
    { 'Wheel_Left_1', Wheel }, { 'Wheel_Left_2', Wheel }, { 'Wheel_Left_3', Wheel },
    { 'Wheel_Right_1', Wheel }, { 'Wheel_Right_2', Wheel }, { 'Wheel_Right_3', Wheel },
})
local Bottles = { 'Bottle_1', 'Bottle_2', 'Bottle_3', 'Bottle_4', 'Bottle_5', 'Bottle_6' }

RCL0111 = ClassUnit(Base) {
    Weapons = {
        Missiles = ClassWeapon(Parts.Reloading(TIFCruiseMissileUnpackingLauncher, Bottles, 4)) {
            FxMuzzleFlash = { '/effects/emitters/terran_mobile_missile_launch_01_emit.bp' },
            FxMuzzleFlashScale = 0.6,

            --- Each bottle is told which it is, so that they come down apart.
            CreateProjectileAtMuzzle = function(self, muzzle)
                local bottle = TIFCruiseMissileUnpackingLauncher.CreateProjectileAtMuzzle(self, muzzle)
                if bottle and not bottle:BeenDestroyed() then
                    bottle.Number = self.CurrentSalvoNumber
                end
                return bottle
            end,
        },
    },
}

TypeClass = RCL0111
