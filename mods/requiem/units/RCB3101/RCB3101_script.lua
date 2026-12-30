-- The Reclaimed's T1 radar, the Big Ear.

local TRadarUnit = import('/lua/terranunits.lua').TRadarUnit
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Outgrown = import('/mods/requiem/modules/units/Structures.lua').Outgrown

local Speed = 40

RCB3101 = ClassUnit(Outgrown(TRadarUnit, 0.44, 'Mast')) {
    OnStopBeingBuilt = function(self, builder, layer)
        TRadarUnit.OnStopBeingBuilt(self, builder, layer)
        self.Dish = Spin(self, 'Dish', 'y', Speed)
    end,

    OnIntelDisabled = function(self, intel)
        TRadarUnit.OnIntelDisabled(self, intel)
        if self.Dish then
            self.Dish:SetTargetSpeed(0)
        end
    end,

    OnIntelEnabled = function(self, intel)
        TRadarUnit.OnIntelEnabled(self, intel)
        if self.Dish then
            self.Dish:SetTargetSpeed(Speed)
        end
    end,
}

TypeClass = RCB3101
