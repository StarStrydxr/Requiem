-- The Reclaimed's T2 sonar, the Harbourmaster.

local TSonarUnit = import('/lua/terranunits.lua').TSonarUnit
local Dipping = import('/mods/requiem/modules/units/Structures.lua').Dipping

RCB3202 = ClassUnit(Dipping(TSonarUnit, 0.4)) {
    TimedSonarTTIdleEffects = {
        { Bones = { 'Light' }, Offset = { 0, -1.3, 0 }, Type = 'SonarBuoy01' },
    },
}

TypeClass = RCB3202
