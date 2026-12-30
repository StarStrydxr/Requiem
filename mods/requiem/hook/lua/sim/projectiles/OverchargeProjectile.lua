
-- Requiem: with the capacitors relic, an overcharge takes less energy for the damage it does.
do
    local BaseOverchargeProjectile = OverchargeProjectile

    local function CostsOf(army)
        return ScenarioInfo.requiem and import('/mods/requiem/modules/sim/Relics.lua').OverchargeCosts(army) or 1
    end

    OverchargeProjectile = ClassSimple(BaseOverchargeProjectile) {
        DamageAsEnergy = function(self, damage)
            return BaseOverchargeProjectile.DamageAsEnergy(self, damage) * CostsOf(self.Army)
        end,

        EnergyAsDamage = function(self, energy)
            return BaseOverchargeProjectile.EnergyAsDamage(self, energy) / CostsOf(self.Army)
        end,
    }
end
