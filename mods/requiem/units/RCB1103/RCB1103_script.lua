-- The Reclaimed's T1 mass extractor, the Nodder.

local TMassCollectionUnit = import('/lua/terranunits.lua').TMassCollectionUnit

RCB1103 = ClassUnit(TMassCollectionUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TMassCollectionUnit.OnStopBeingBuilt(self, builder, layer)
        self.Pump = CreateAnimator(self):PlayAnim(self.Blueprint.Display.AnimationOpen, true)
        self.Trash:Add(self.Pump)
    end,

    OnProductionPaused = function(self)
        TMassCollectionUnit.OnProductionPaused(self)
        if self.Pump then
            self.Pump:SetRate(0)
        end
    end,

    OnProductionUnpaused = function(self)
        TMassCollectionUnit.OnProductionUnpaused(self)
        if self.Pump then
            self.Pump:SetRate(1)
        end
    end,
}

TypeClass = RCB1103
