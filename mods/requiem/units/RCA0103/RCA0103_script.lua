-- The Reclaimed's T1 bomber, the Tipper. Its floor opens and the scrap falls out.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TIFCarpetBombWeapon = import('/lua/terranweapons.lua').TIFCarpetBombWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

RCA0103 = ClassUnit(TAirUnit) {
    Weapons = {
        Bomb = ClassWeapon(TIFCarpetBombWeapon) {
            FxMuzzleFlash = {},

            CreateProjectileAtMuzzle = function(self, muzzle)
                self.unit:OpenDoors()
                return TIFCarpetBombWeapon.CreateProjectileAtMuzzle(self, muzzle)
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Propeller_Left', 'z', 1000)
        Parts.Spin(self, 'Propeller_Right', 'z', -1300)
        self.DoorLeft = Parts.Hinge(self, 'Door_Left', 'z')
        self.DoorRight = Parts.Hinge(self, 'Door_Right', 'z')
    end,

    --- Opens the floor, and shuts it once nothing has fallen for a moment.
    OpenDoors = function(self)
        if not self.DoorLeft then
            return
        end
        self.DoorsShutAt = GetGameTick() + 12
        if not self.DoorThread then
            self.DoorThread = self.Trash:Add(ForkThread(self.DoorsThread, self))
        end
    end,

    DoorsThread = function(self)
        self.DoorLeft:SetSpeed(500):SetGoal(80)
        self.DoorRight:SetSpeed(500):SetGoal(-80)
        while GetGameTick() < self.DoorsShutAt do
            WaitTicks(3)
        end
        self.DoorLeft:SetSpeed(90):SetGoal(0)
        self.DoorRight:SetSpeed(90):SetGoal(0)
        self.DoorThread = nil
    end,
}

TypeClass = RCA0103
