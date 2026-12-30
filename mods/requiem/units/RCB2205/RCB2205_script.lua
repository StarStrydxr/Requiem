-- The Reclaimed's T2 torpedo launcher, the Heron.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TANTorpedoAngler = import('/lua/terranweapons.lua').TANTorpedoAngler

-- Which torpedo leaves from which muzzle, and how long until there's another.
local Torpedoes = {
    Turret_Muzzle_1 = 'Torpedo_1',
    Turret_Muzzle_2 = 'Torpedo_2',
    Turret_Muzzle_3 = 'Torpedo_3',
    Turret_Muzzle_4 = 'Torpedo_4',
}
local Reload = 2.4

RCB2205 = ClassUnit(TStructureUnit) {
    Weapons = {
        Torpedoes = ClassWeapon(TANTorpedoAngler) {
            CreateProjectileAtMuzzle = function(self, muzzle)
                self.unit:ForkThread(self.unit.TorpedoThread, Torpedoes[muzzle])
                return TANTorpedoAngler.CreateProjectileAtMuzzle(self, muzzle)
            end,
        },
    },

    TorpedoThread = function(self, torpedo)
        self:HideBone(torpedo, true)
        WaitSeconds(Reload)
        if not self.Dead then
            self:ShowBone(torpedo, true)
        end
    end,
}

TypeClass = RCB2205
