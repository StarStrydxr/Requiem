-- The Reclaimed's mass storage, the Skip.

local TMassStorageUnit = import('/lua/terranunits.lua').TMassStorageUnit

-- How far the heap sinks when there's nothing in it, in the game's units.
local Empty = 0.42

RCB1106 = ClassUnit(TMassStorageUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TMassStorageUnit.OnStopBeingBuilt(self, builder, layer)
        self:ForkThread(self.HeapThread)
    end,

    --- The heap shows how full its owner's mass storage is.
    HeapThread = function(self)
        local heap = CreateSlider(self, 'Heap', 0, 0, 0, 0.2, true)
        self.Trash:Add(heap)
        while not self.Dead do
            heap:SetGoal(0, Empty * (self.Brain:GetEconomyStoredRatio('MASS') - 1), 0)
            WaitSeconds(1)
        end
    end,
}

TypeClass = RCB1106
