-- What the Slinger throws: a crushed bale of scrap that bursts where it lands.

local EmitterProjectile = import('/lua/sim/defaultprojectiles.lua').EmitterProjectile
local EffectTemplate = import('/lua/effecttemplates.lua')

RCScrapBale01 = ClassProjectile(EmitterProjectile) {
    FxTrails = {},
    FxImpactTrajectoryAligned = false,
    FxImpactUnit = EffectTemplate.TLandGaussCannonHitUnit01,
    FxImpactProp = EffectTemplate.TLandGaussCannonHitUnit01,
    FxImpactLand = EffectTemplate.TLandGaussCannonHit01,
}

TypeClass = RCScrapBale01
