-- The Reclaimed's field engineer, the Tinker. The coil on its roof hides what's near it from radar.

local EffectTemplate = import('/lua/effecttemplates.lua')
local TConstructionUnit = import('/lua/terranunits.lua').TConstructionUnit
local TDFRiotWeapon = import('/lua/terranweapons.lua').TDFRiotWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')

local Wheel = 0.148
local Base = Parts.Wheeled(TConstructionUnit, {
    { 'Wheel_Left_1', Wheel }, { 'Wheel_Left_2', Wheel }, { 'Wheel_Right_1', Wheel }, { 'Wheel_Right_2', Wheel },
})

RCL0209 = ClassUnit(Base) {
    Weapons = {
        RoofGun = ClassWeapon(TDFRiotWeapon) {
            FxMuzzleFlash = EffectTemplate.TRiotGunMuzzleFxTank,
            FxMuzzleFlashScale = 0.6,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        self:SetMaintenanceConsumptionActive()
        Base.OnStopBeingBuilt(self, builder, layer)
        self.Coil = Parts.Spin(self, 'Jammer', 'y', 120)
    end,

    OnIntelEnabled = function(self, intel)
        Base.OnIntelEnabled(self, intel)
        if self.Coil then
            self.Coil:SetTargetSpeed(120)
        end
    end,

    OnIntelDisabled = function(self, intel)
        Base.OnIntelDisabled(self, intel)
        if self.Coil and not self.Dead then
            self.Coil:SetTargetSpeed(0)
        end
    end,

    --- FAF's engineers fold their tracks away on water. This one just floats.
    TransformThread = function(self, water)
    end,
}

TypeClass = RCL0209
