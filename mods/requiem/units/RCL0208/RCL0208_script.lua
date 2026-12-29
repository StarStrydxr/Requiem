-- The Reclaimed's T2 engineer, the Jackdaw. Its torch builds and its claw reclaims.

local TConstructionUnit = import('/lua/terranunits.lua').TConstructionUnit
local Parts = import('/mods/requiem/modules/units/Parts.lua')

--- Lowers the crane over what it's reclaiming, or raises it.
local function Lean(self, out)
    self.Boom = self.Boom or Parts.Hinge(self, 'Crane', 'x')
    self.Boom:SetSpeed(60):SetGoal(out and 34 or 0)
end

RCL0208 = ClassUnit(Parts.Salvaging(TConstructionUnit, Lean)) {}

TypeClass = RCL0208
