-- The Reclaimed's T1 sonar, the Diving Bell.

local TSonarUnit = import('/lua/terranunits.lua').TSonarUnit
local Structures = import('/mods/requiem/modules/units/Structures.lua')

RCB3102 = ClassUnit(Structures.Outgrown(Structures.Dipping(TSonarUnit, 0.24), 0.5)) {
    TimedSonarTTIdleEffects = {
        { Bones = { 'Light' }, Offset = { 0, -0.6, 0 }, Type = 'SonarBuoy01' },
    },
}

TypeClass = RCB3102
