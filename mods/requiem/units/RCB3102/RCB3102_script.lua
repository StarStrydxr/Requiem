-- The Reclaimed's T1 sonar, the Diving Bell.

local TSonarUnit = import('/lua/terranunits.lua').TSonarUnit

-- How deep the bell goes, and how long it listens and waits, in seconds.
local Deep = 0.24
local Turn = 4

RCB3102 = ClassUnit(TSonarUnit) {
    TimedSonarTTIdleEffects = {
        { Bones = { 'Light' }, Offset = { 0, -0.6, 0 }, Type = 'SonarBuoy01' },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TSonarUnit.OnStopBeingBuilt(self, builder, layer)
        self:ForkThread(self.DipThread)
    end,

    DipThread = function(self)
        local bell = CreateSlider(self, 'Bell', 0, 0, 0, 0.15, true)
        self.Trash:Add(bell)
        while not self.Dead do
            bell:SetGoal(0, -Deep, 0)
            WaitSeconds(Turn)
            bell:SetGoal(0, 0, 0)
            WaitSeconds(Turn)
        end
    end,
}

TypeClass = RCB3102
