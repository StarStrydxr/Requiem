-- The Reclaimed's tactical missile launcher, the Pigeon Loft. As many pigeons look out as it has missiles.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local TIFCruiseMissileLauncher = import('/lua/terranweapons.lua').TIFCruiseMissileLauncher
local EffectTemplate = import('/lua/effecttemplates.lua')

-- The first is on the ramp, and leaves next. The others are in their holes.
local Pigeons = { 'Bird', 'Pigeon_1', 'Pigeon_2', 'Pigeon_3', 'Pigeon_4', 'Pigeon_5', 'Pigeon_6' }

RCB2108 = ClassUnit(TStructureUnit) {
    Weapons = {
        Pigeons = ClassWeapon(TIFCruiseMissileLauncher) {
            FxMuzzleFlash = EffectTemplate.TIFCruiseMissileLaunchBuilding,

            CreateProjectileAtMuzzle = function(self, muzzle)
                self.unit:HideBone('Bird', true)
                return TIFCruiseMissileLauncher.CreateProjectileAtMuzzle(self, muzzle)
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TStructureUnit.OnStopBeingBuilt(self, builder, layer)
        self:ForkThread(self.RollCallThread)
    end,

    RollCallThread = function(self)
        while not self.Dead do
            local home = self:GetTacticalSiloAmmoCount()
            for number, pigeon in ipairs(Pigeons) do
                if number <= home then
                    self:ShowBone(pigeon, true)
                else
                    self:HideBone(pigeon, true)
                end
            end
            WaitSeconds(1)
        end
    end,
}

TypeClass = RCB2108
