-- What the Six-Shooter fires: a tin can full of nails.

local TFragmentationGrenade = import('/lua/terranprojectiles.lua').TFragmentationGrenade

RCGrenade01 = ClassProjectile(TFragmentationGrenade) {
    FxImpactTrajectoryAligned = false,
    FxLandHitScale = 0.6,
    FxPropHitScale = 0.6,
    FxUnitHitScale = 0.6,
    FxWaterHitScale = 0.6,
}

TypeClass = RCGrenade01
