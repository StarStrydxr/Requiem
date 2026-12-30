-- The Reclaimed's T2 power generator, the Stoker.

local TEnergyCreationUnit = import('/lua/terranunits.lua').TEnergyCreationUnit
local Chimneys = import('/mods/requiem/modules/units/Structures.lua').Chimneys

RCB1201 = ClassUnit(TEnergyCreationUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TEnergyCreationUnit.OnStopBeingBuilt(self, builder, layer)
        self.Trash:Add(CreateAnimator(self):PlayAnim(self.Blueprint.Display.AnimationOpen, true))
        Chimneys(self, { { 'Smoke', 0.8 }, { 'Steam', 0.25 } }, self.Trash)
        self:PlayUnitSound('Activate')
    end,
}

TypeClass = RCB1201
