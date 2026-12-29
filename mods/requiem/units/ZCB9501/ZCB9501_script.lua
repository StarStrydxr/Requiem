-- The Reclaimed's T2 land support factory, the Body Shop: a small Foundry.

local Yard = import('/mods/requiem/units/RCB0201/RCB0201_script.lua').Yard
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin
local Support = import('/mods/requiem/modules/units/Structures.lua').Support

local Base = Support(Yard)

ZCB9501 = ClassUnit(Base) {
    OnStopBeingBuilt = function(self, builder, layer)
        Base.OnStopBeingBuilt(self, builder, layer)
        Spin(self, 'Fan', 'x', 300)
    end,
}

TypeClass = ZCB9501
