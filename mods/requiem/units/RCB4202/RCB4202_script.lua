-- The Reclaimed's shield generator, the Brolly. The umbrella is open while there's a shield.

local TShieldStructureUnit = import('/lua/terranunits.lua').TShieldStructureUnit

RCB4202 = ClassUnit(TShieldStructureUnit) {
    OnCreate = function(self)
        TShieldStructureUnit.OnCreate(self)
        self.Umbrella = CreateAnimator(self):PlayAnim(self.Blueprint.Display.AnimationOpen):SetRate(0)
        self.Trash:Add(self.Umbrella)
    end,

    OnShieldEnabled = function(self)
        TShieldStructureUnit.OnShieldEnabled(self)
        self.Umbrella:SetRate(1)
    end,

    OnShieldDisabled = function(self)
        TShieldStructureUnit.OnShieldDisabled(self)
        if not self.Dead then
            self.Umbrella:SetRate(-1)
        end
    end,
}

TypeClass = RCB4202
