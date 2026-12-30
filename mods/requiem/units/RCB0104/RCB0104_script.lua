-- The Reclaimed's engineering station, the Old Hand: a claw, a saw and a torch.

local TStructureUnit = import('/lua/terranunits.lua').TStructureUnit
local Parts = import('/mods/requiem/modules/units/Parts.lua')
local Station = import('/mods/requiem/modules/units/Structures.lua').Station

-- How far each arm swings to and fro as it works, in degrees, and how long each way takes, in seconds.
local Arms = { { 'Arm_1', 24 }, { 'Arm_2', -30 }, { 'Arm_3', 20 } }
local Turn = 1.5

local function Work(self)
    local way = 1
    while not self.Dead do
        for number, arm in ipairs(Arms) do
            self.Arms[number]:SetGoal(arm[2] * way)
        end
        way = -way
        WaitSeconds(Turn)
    end
end

--- Starts the arms, or sends them back to where they rest.
local function Busy(self, busy)
    if self.Dead or busy == (self.Work ~= nil) then
        return
    end
    if not self.Arms then
        self.Arms = {}
        for number, arm in ipairs(Arms) do
            self.Arms[number] = Parts.Hinge(self, arm[1], 'y'):SetSpeed(30)
        end
        self.Saw = Parts.Spin(self, 'Saw', 'x', 600)
    end
    self.Saw:SetTargetSpeed(busy and 600 or 0)
    if busy then
        self.Work = self:ForkThread(Work)
        return
    end
    KillThread(self.Work)
    self.Work = nil
    for number in ipairs(Arms) do
        self.Arms[number]:SetGoal(0)
    end
end

RCB0104 = ClassUnit(Parts.Salvaging(Station(TStructureUnit, Busy), Busy, 'Arm_1_Tip')) {}

TypeClass = RCB0104
