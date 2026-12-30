-- The Reclaimed's mass fabricator, the Crucible.

local TMassFabricationUnit = import('/lua/terranunits.lua').TMassFabricationUnit

-- How far the rods lift out of the pot when it's off, in the game's units.
local Lift = 0.21

--- Lowers the rods into the pot, which glows, or lifts them and lets it go dark.
local function Heat(self, on)
    if self.Dead then
        return
    end
    if not self.Rods then
        self.Rods = CreateSlider(self, 'Rods', 0, 0, 0, 0.3, true)
        self.Trash:Add(self.Rods)
    end
    if on then
        self.Rods:SetGoal(0, 0, 0)
        self:ShowBone('Hot', true)
        self:ShowBone('Rod_Tips', true)
    else
        self.Rods:SetGoal(0, Lift, 0)
        self:HideBone('Hot', true)
        self:HideBone('Rod_Tips', true)
    end
end

RCB1104 = ClassUnit(TMassFabricationUnit) {
    OnConsumptionActive = function(self)
        TMassFabricationUnit.OnConsumptionActive(self)
        Heat(self, true)
    end,

    OnConsumptionInActive = function(self)
        TMassFabricationUnit.OnConsumptionInActive(self)
        Heat(self, false)
    end,
}

TypeClass = RCB1104
