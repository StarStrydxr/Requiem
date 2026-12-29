-- The Reclaimed's T2 air support factory, the Perch: a small Crow's Nest.

local Deck = import('/mods/requiem/units/RCB0202/RCB0202_script.lua').Deck
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Support = import('/mods/requiem/modules/units/Structures.lua').Support

local Base = Support(Deck)

ZCB9502 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'y', 300)
        Spin(self, 'Sock', 'y', 12)
    end,
}

TypeClass = ZCB9502
