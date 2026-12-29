-- The Reclaimed's T1 engineer, the Magpie. Its torch builds and its claw reclaims.

local TConstructionUnit = import('/lua/terranunits.lua').TConstructionUnit
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Wheel = 0.095

--- Leans the crane out over what it's reclaiming, or back.
local function Lean(self, out)
    self.Boom = self.Boom or Parts.Hinge(self, 'Crane_Boom', 'x')
    self.Arm = self.Arm or Parts.Hinge(self, 'Crane_Arm', 'x')
    self.Boom:SetSpeed(60):SetGoal(out and 32 or 0)
    self.Arm:SetSpeed(60):SetGoal(out and 18 or 0)
end

RCL0105 = ClassUnit(Parts.Salvaging(Parts.Wheeled(TConstructionUnit, {
    { 'Wheel_Left_1', Wheel }, { 'Wheel_Left_2', Wheel }, { 'Wheel_Left_3', Wheel },
    { 'Wheel_Right_1', Wheel }, { 'Wheel_Right_2', Wheel }, { 'Wheel_Right_3', Wheel },
}), Lean)) {}

TypeClass = RCL0105
