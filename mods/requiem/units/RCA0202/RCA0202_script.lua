-- The Reclaimed's T2 fighter bomber, the Shrike: long guns for aircraft, and four barrels of burning tar.

local TAirUnit = import('/lua/terranunits.lua').TAirUnit
local TerranWeapons = import('/lua/terranweapons.lua')
local Parts = import('/mods/requiem/modules/units/Parts.lua')

--- Newer versions of FAF can slow a plane down without changing how long its fuel lasts.
local function SetSpeed(unit, part)
    local Set = unit.SetFueledSpeedMult or unit.SetSpeedMult
    Set(unit, part)
end

--- A bombing run is slower than a dogfight and takes it further away before it turns. FAF's Janus does the same.
local function Bombs(unit, runs)
    unit:SetBreakOffTriggerMult(runs and 2 or 1)
    unit:SetBreakOffDistanceMult(runs and 8 or 1)
    SetSpeed(unit, runs and 0.67 or 1)
end

local Barrels = Parts.Reloading(TerranWeapons.TIFCarpetBombWeapon, { 'Barrel_1', 'Barrel_2', 'Barrel_3', 'Barrel_4' }, 5)

RCA0202 = ClassUnit(TAirUnit) {
    PlayDestructionEffects = true,

    Weapons = {
        NailGuns = ClassWeapon(TerranWeapons.TAirToAirLinkedRailgun) {},

        Bomb = ClassWeapon(Barrels) {
            FxMuzzleFlash = {},

            IdleState = State(Barrels.IdleState) {
                OnGotTarget = function(self)
                    -- On its way somewhere it doesn't stop to bomb.
                    if self.unit:IsUnitState('Moving') then
                        SetSpeed(self.unit, 1)
                    else
                        Bombs(self.unit, true)
                        Barrels.IdleState.OnGotTarget(self)
                    end
                end,
            },

            OnGotTarget = function(self)
                if self.unit:IsUnitState('Moving') then
                    SetSpeed(self.unit, 1)
                else
                    Bombs(self.unit, true)
                    Barrels.OnGotTarget(self)
                end
            end,

            OnLostTarget = function(self)
                Bombs(self.unit, false)
                Barrels.OnLostTarget(self)
            end,
        },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        TAirUnit.OnStopBeingBuilt(self, builder, layer)
        Parts.Spin(self, 'Turbine_Left', 'z', 900)
        Parts.Spin(self, 'Turbine_Right', 'z', -900)
    end,
}

TypeClass = RCA0202
