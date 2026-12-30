-- What the Pigeon Loft sends: a cruise missile that thinks it's a pigeon. It flies as the UEF's does.

local TMissileCruiseProjectile = import('/lua/terranprojectiles.lua').TMissileCruiseProjectile
local EffectTemplate = import('/lua/effecttemplates.lua')

RCPigeon01 = ClassProjectile(TMissileCruiseProjectile) {
    FxImpactTrajectoryAligned = false,
    DestroyOnImpact = false,
    FxTrails = EffectTemplate.TMissileExhaust02,
    FxTrailOffset = -0.5,
    BeamName = '/effects/emitters/missile_munition_exhaust_beam_01_emit.bp',
    FxImpactUnit = EffectTemplate.TShipGaussCannonHitUnit02,
    FxImpactProp = EffectTemplate.TShipGaussCannonHit02,
    FxImpactLand = EffectTemplate.TShipGaussCannonHit02,
    FxAirUnitHitScale = 1.65,
    FxLandHitScale = 1.65,
    FxNoneHitScale = 1.65,
    FxPropHitScale = 1.65,
    FxProjectileHitScale = 1.65,
    FxProjectileUnderWaterHitScale = 1.65,
    FxShieldHitScale = 1.65,
    FxUnderWaterHitScale = 1.65,
    FxUnitHitScale = 1.65,
    FxWaterHitScale = 1.65,
    FxOnKilledScale = 1.65,

    -- How it climbs and turns, which missile defences are balanced for.
    FinalBoostAngle = 30,
    HeightDistanceFactor = 11,
    LaunchTicks = 10,
    LaunchTurnRate = 30,

    OnImpact = function(self, targetType, targetEntity)
        TMissileCruiseProjectile.OnImpact(self, targetType, targetEntity)
        CreateLightParticleIntel(self, -1, self.Army, 7, 4, 'glow_02', 'ramp_antimatter_02')
    end,
}

TypeClass = RCPigeon01
