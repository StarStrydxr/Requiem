-- What falls out of the Tipper: a chunk of scrap.

local EmitterProjectile = import('/lua/sim/defaultprojectiles.lua').EmitterProjectile
local EffectTemplate = import('/lua/effecttemplates.lua')

RCScrapChunk01 = ClassProjectile(EmitterProjectile) {
    FxTrails = {},
    FxImpactTrajectoryAligned = false,
    FxImpactUnit = EffectTemplate.TLandGaussCannonHitUnit01,
    FxImpactProp = EffectTemplate.TLandGaussCannonHitUnit01,
    FxImpactLand = EffectTemplate.TLandGaussCannonHit01,
    FxLandHitScale = 0.6,
    FxUnitHitScale = 0.6,
    FxPropHitScale = 0.6,
}

TypeClass = RCScrapChunk01
