-- What the Bottle Rocket fires: a gas bottle with fins. Six are aimed at one place, and come down around it.

local TMissileCruiseProjectile = import('/lua/terranprojectiles.lua').TMissileCruiseProjectile
local EffectTemplate = import('/lua/effecttemplates.lua')

-- How far from the target each of the six goes. Fixed, so that every player's game does the same.
local Apart = { { 0, 0 }, { 1.7, 0.6 }, { -1.2, 1.5 }, { 0.5, -1.9 }, { -1.8, -0.7 }, { 1.4, -1.3 } }

RCBottleRocket01 = ClassProjectile(TMissileCruiseProjectile) {
    FxTrails = EffectTemplate.TMissileExhaust01,
    FxTrailOffset = -0.3,
    FxAirUnitHitScale = 0.45,
    FxLandHitScale = 0.45,
    FxNoneHitScale = 0.45,
    FxPropHitScale = 0.45,
    FxShieldHitScale = 0.45,
    FxUnitHitScale = 0.45,
    FxWaterHitScale = 0.45,
    FxOnKilledScale = 0.45,

    MovementThread = function(self)
        WaitTicks(2)
        local apart = Apart[self.Number or 1]
        local target = self:GetCurrentTargetPosition()
        if apart and target then
            local x, z = target[1] + apart[1], target[3] + apart[2]
            self:SetNewTargetGround(Vector(x, GetSurfaceHeight(x, z), z))
        end
        TMissileCruiseProjectile.MovementThread(self)
    end,
}

TypeClass = RCBottleRocket01
