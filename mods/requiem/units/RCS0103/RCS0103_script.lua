-- The Reclaimed's T1 frigate, the Mudlark.

local TSeaUnit = import('/lua/terranunits.lua').TSeaUnit
local TerranWeapons = import('/lua/terranweapons.lua')
local Chimneys = import('/mods/requiem/modules/units/Structures.lua').Chimneys
local Parts = import('/mods/requiem/modules/units/Parts.lua')

-- Turns of the paddle wheel a second.
local FullSpeed, Slowing = 0.9, 0.4

RCS0103 = ClassUnit(TSeaUnit) {
    Weapons = {
        MainGun = ClassWeapon(TerranWeapons.TDFGaussCannonWeapon) {},
        AAGun = ClassWeapon(Parts.Resting(TerranWeapons.TAALinkedRailgun, 0.75)) {},
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TSeaUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Dish', 'y', 60)
    end,

    --- Under way, its wheel turns and its funnel smokes.
    OnMotionHorzEventChange = function(self, new, old)
        TSeaUnit.OnMotionHorzEventChange(self, new, old)
        if self.Dead then
            return
        end
        if not self.Paddles then
            self.Paddles = CreateAnimator(self):PlayAnim(self.Blueprint.Display.AnimationPaddle, true)
            self.Trash:Add(self.Paddles)
            self.FunnelSmoke = self.Trash:Add(TrashBag())
        end
        self.FunnelSmoke:Destroy()
        if new == 'Stopped' then
            self.Paddles:SetRate(0)
        elseif new == 'Stopping' then
            self.Paddles:SetRate(Slowing)
        else
            self.Paddles:SetRate(FullSpeed)
            Chimneys(self, { { 'Smoke', 0.3 } }, self.FunnelSmoke)
        end
    end,
}

TypeClass = RCS0103
