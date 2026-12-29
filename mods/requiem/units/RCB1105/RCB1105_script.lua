-- The Reclaimed's energy storage, the Battery.

local TEnergyStorageUnit = import('/lua/terranunits.lua').TEnergyStorageUnit
local Hinge = import('/mods/requiem/modules/units/Parts.lua').Hinge

-- How far the gauge's needle leans to each side.
local Lean = 110

RCB1105 = ClassUnit(TEnergyStorageUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TEnergyStorageUnit.OnStopBeingBuilt(self, builder, layer)
        self:ForkThread(self.GaugeThread)
    end,

    --- The needle shows how full its owner's energy storage is.
    GaugeThread = function(self)
        local needle = Hinge(self, 'Needle', 'x')
        needle:SetSpeed(90)
        while not self.Dead do
            needle:SetGoal(Lean * (1 - 2 * self.Brain:GetEconomyStoredRatio('ENERGY')))
            WaitSeconds(1)
        end
    end,
}

TypeClass = RCB1105
