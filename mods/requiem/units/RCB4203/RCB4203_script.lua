-- The Reclaimed's stealth field generator, the Racket.

local TRadarJammerUnit = import('/lua/terranunits.lua').TRadarJammerUnit
local Hinge = import('/mods/requiem/modules/units/Parts.lua').Hinge

-- How far each row of horns shakes to each side, in degrees, and how long it stays there, in ticks.
local Rows = { { 'Horns_1', 2.5 }, { 'Horns_2', -3.5 }, { 'Horns_3', 5 } }
local Shake = 2

RCB4203 = ClassUnit(TRadarJammerUnit) {
    IntelEffects = {
        { Bones = { 'Spinner' }, Type = 'Jammer01' },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TRadarJammerUnit.OnStopBeingBuilt(self, builder, layer)
        self:ForkThread(self.RacketThread)
    end,

    RacketThread = function(self)
        local horns = {}
        for number, row in ipairs(Rows) do
            horns[number] = Hinge(self, row[1], 'y'):SetSpeed(60)
        end
        local side = 1
        while not self.Dead do
            if self.Loud then
                side = -side
            end
            for number, row in ipairs(Rows) do
                horns[number]:SetGoal(self.Loud and row[2] * side or 0)
            end
            WaitTicks(self.Loud and Shake or 10)
        end
    end,

    OnIntelEnabled = function(self, intel)
        TRadarJammerUnit.OnIntelEnabled(self, intel)
        self.Loud = true
    end,

    OnIntelDisabled = function(self, intel)
        TRadarJammerUnit.OnIntelDisabled(self, intel)
        self.Loud = nil
    end,
}

TypeClass = RCB4203
