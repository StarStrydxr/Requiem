-- The Reclaimed's commander, the Foreman.

local ACUUnit = import('/lua/defaultunits.lua').ACUUnit
local ACUDeathWeapon = import('/lua/sim/defaultweapons.lua').ACUDeathWeapon
local EffectUtilities = import('/lua/effectutilities.lua')
local TerranWeapons = import('/lua/terranweapons.lua')
local TDFGaussCannonWeapon = TerranWeapons.TDFGaussCannonWeapon
local TDFOverchargeWeapon = TerranWeapons.TDFOverchargeWeapon
local Parts = import('/mods/requiem/modules/units/Parts.lua')
local Chimneys = import('/mods/requiem/modules/units/Structures.lua').Chimneys

-- How much faster than another commander it reclaims, as the Magpie does.
local ReclaimSpeed = 1.25

-- Its weapons. All three fire from the same barrel.
local Guns = { 'MainGun', 'OverCharge', 'AutoOverCharge' }

-- How much longer Overbore makes the barrel, in the game's units.
local Longer = 0.4

local Overcharge = ClassWeapon(TDFOverchargeWeapon) { DesiredWeaponLabel = 'MainGun' }

RCL0001 = ClassUnit(ACUUnit) {
    Weapons = {
        DeathWeapon = ClassWeapon(ACUDeathWeapon) {},
        MainGun = ClassWeapon(TDFGaussCannonWeapon) {},
        OverCharge = Overcharge,
        AutoOverCharge = Overcharge,
    },

    __init = function(self)
        ACUUnit.__init(self, 'MainGun')
    end,

    OnCreate = function(self)
        ACUUnit.OnCreate(self)
        self:SetCapturable(false)
        self:HideBone('Right_Upgrade', true)
        self:SetupBuildBones()
    end,

    OnStopBeingBuilt = function(self, builder, layer)
        ACUUnit.OnStopBeingBuilt(self, builder, layer)
        if self:BeenDestroyed() then
            return
        end
        self:BuildManipulatorSetEnabled(false)
        self:SetWeaponEnabledByLabel('MainGun', true)
        self:ForkThread(self.GiveInitialResources)
        Chimneys(self, { { 'Smoke_1', 0.2 }, { 'Smoke_2', 0.15 } }, self.Trash)
    end,

    CreateBuildEffects = function(self, unitBeingBuilt, order)
        if unitBeingBuilt.BuildingCube then
            EffectUtilities.CreateUEFCommanderBuildSliceBeams(self, unitBeingBuilt, self.BuildEffectBones, self.BuildEffectsBag)
        else
            EffectUtilities.CreateDefaultBuildBeams(self, unitBeingBuilt, self.BuildEffectBones, self.BuildEffectsBag)
        end
    end,

    -- The claw reclaims.

    GetReclaimCosts = function(self, target)
        local time, energy, mass = ACUUnit.GetReclaimCosts(self, target)
        return time / ReclaimSpeed, energy, mass
    end,

    OnStartReclaim = function(self, target)
        ACUUnit.OnStartReclaim(self, target)
        self.Claw = self.Claw or Parts.Spin(self, 'Claw', 'z', 0)
        self.Claw:SetAccel(120):SetTargetSpeed(120)
    end,

    OnStopReclaim = function(self, target)
        ACUUnit.OnStopReclaim(self, target)
        if self.Claw and not self.Dead then
            self.Claw:SetTargetSpeed(0)
        end
    end,

    CreateReclaimEffects = function(self, target)
        EffectUtilities.PlayReclaimEffects(self, target, { 'Claw' }, self.ReclaimEffectsBag)
    end,

    --- Overbore, its gun upgrade: a longer barrel, more damage and more range.
    CreateEnhancement = function(self, name)
        ACUUnit.CreateEnhancement(self, name)
        local added = self.Blueprint.Enhancements.Overbore
        if name == 'Overbore' then
            self:Rebore(added.NewDamageMod, added.NewMaxRadius, Longer)
        elseif name == 'OverboreRemove' then
            self:Rebore(-added.NewDamageMod, self:GetWeaponByLabel('MainGun').Blueprint.MaxRadius, 0)
        end
    end,

    Rebore = function(self, damage, range, longer)
        self:GetWeaponByLabel('MainGun'):AddDamageMod(damage)
        for _, label in ipairs(Guns) do
            self:GetWeaponByLabel(label):ChangeMaxRadius(range)
        end
        -- Shells leave from the end of the new barrel.
        if not self.Barrel then
            self.Barrel = CreateSlider(self, 'Right_Arm_Muzzle', 0, 0, 0, 10, true)
            self.Trash:Add(self.Barrel)
        end
        self.Barrel:SetGoal(0, 0, longer)
    end,
}

TypeClass = RCL0001
