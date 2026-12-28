
-- Gatefall: a commander only builds the upgrades its own player has unlocked.
do
    local BaseACUUnit = ACUUnit

    ACUUnit = ClassUnit(BaseACUUnit) {
        OnWorkBegin = function(self, work)
            if not import('/mods/gatefall/modules/sim/Commander.lua').MayBuild(self, work) then
                self:OnWorkFail(work)
                return false
            end
            return BaseACUUnit.OnWorkBegin(self, work)
        end,
    }
end
