-- The Reclaimed's T1 torpedo launcher, the Bottler.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TANTorpedoLandWeapon = import('/lua/terranweapons.lua').TANTorpedoLandWeapon

-- Which bottle leaves from which side of the chute, and how long until there's another.
local Bottles = { Turret_Muzzle_1 = 'Bottle_1', Turret_Muzzle_2 = 'Bottle_2' }
local Reload = 2.2

RCB2109 = ClassUnit(TStructureUnit) {
    Weapons = {
        Torpedoes = ClassWeapon(TANTorpedoLandWeapon) {
            CreateProjectileAtMuzzle = function(self, muzzle)
                self.unit:ForkThread(self.unit.BottleThread, Bottles[muzzle])
                return TANTorpedoLandWeapon.CreateProjectileAtMuzzle(self, muzzle)
            end,
        },
    },

    BottleThread = function(self, bottle)
        self:HideBone(bottle, true)
        WaitSeconds(Reload)
        if not self.Dead then
            self:ShowBone(bottle, true)
        end
    end,
}

TypeClass = RCB2109
