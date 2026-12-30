-- The Reclaimed's T2 radar, Both Ears.

local TRadarUnit = import('/lua/terranunits.lua').TRadarUnit
local Hinge = import('/mods/requiem/modules/units/Parts.lua').Hinge

-- How far the head turns to each side, in degrees, how fast, and how long it takes and listens, in seconds.
local Side = 70
local Speed = 14
local Turn = 12

RCB3201 = ClassUnit(TRadarUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        TRadarUnit.OnStopBeingBuilt(self, builder, layer)
        self.Head = Hinge(self, 'Head', 'y'):SetSpeed(Speed)
        self:ForkThread(self.ListenThread)
    end,

    ListenThread = function(self)
        local side = Side
        while not self.Dead do
            if not self.Deaf then
                self.Head:SetGoal(side)
                side = -side
            end
            WaitSeconds(Turn)
        end
    end,

    OnIntelDisabled = function(self, intel)
        TRadarUnit.OnIntelDisabled(self, intel)
        self.Deaf = true
        if self.Head then
            self.Head:SetSpeed(0)
        end
    end,

    OnIntelEnabled = function(self, intel)
        TRadarUnit.OnIntelEnabled(self, intel)
        self.Deaf = nil
        if self.Head then
            self.Head:SetSpeed(Speed)
        end
    end,
}

TypeClass = RCB3201
