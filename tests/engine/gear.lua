-- What relics and technologies do that only the game can show. tests/engine.py starts it for one player.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Game = import('/lua/game.lua')
local EnemyUnits = import('/mods/requiem/data/enemies.lua').Units
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local TechData = import('/mods/requiem/data/tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')

local Army = Run.Players()[1]
local Brain = ArmyBrains[Army]
local Faction = Brain:GetFactionIndex()
local Failed = 0

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function Near(a, b)
    return math.abs(a - b) < 0.01 * math.max(1, math.abs(b))
end

local function Muster()
    while Run.State().Phase ~= 'sector' do
        local screen = Screens.Describe(Army)
        if screen then
            Screens.Pick(Army, screen.Number, 1)
        end
        WaitSeconds(0.5)
    end
end

--- A new fight at a base with factories, without waves for now, in which nothing dies unless it's told to.
local function NewFight()
    Route.Unpack(Run.State().Act, { Stop = 1, Place = 1, Rolled = { { 'landing' }, { 'pack', 'foundry' }, { 'pack', 'landing' }, {}, { 'requiem' } } },
        Places.PartsFor(1))
    Screens.CloseAll()
    Run.GoTo(2, 2)
    WaitSeconds(3)
    Commander.UnitOf(Army):SetCanTakeDamage(false)
end

local function New(kind, x, z)
    local homeX, homeZ = Brain:GetArmyStartPos()
    -- Most of it isn't unlocked.
    Game.IgnoreRestrictions(true)
    local unit = Brain:CreateUnitNearSpot(EnemyUnits[kind][Faction], x or homeX, z or homeZ)
    Game.IgnoreRestrictions(false)
    return unit
end

local function CheckUnitRelics()
    for _, step in ipairs({ { Relics.Give, 1, 1.2, false, 1.4, 1.5 }, { Relics.Improve, 2, 1.2, true, 1.6, 2 } }) do
        local give, veteran, range, sharper, glass, worth = unpack(step)
        for _, id in ipairs({ 'drill', 'siege_doctrine', 'glass_cannon', 'scavenger', 'capacitors' }) do
            give(Army, id)
        end
        NewFight()
        local tank, artillery, launcher, engineer = New('tank'), New('artillery'), New('missiles'), Brain:CreateUnitNearSpot(({ 'uel0105', 'ual0105', 'url0105', 'xsl0105' })[Faction], Brain:GetArmyStartPos())
        WaitSeconds(3)
        local level = veteran == 1 and 'new: ' or 'improved: '
        Check(level .. 'drill gives ' .. tank.VetLevel, tank.VetLevel == veteran and artillery.VetLevel == veteran)
        local gun, barrel, missile = tank:GetWeapon(1), artillery:GetWeapon(1), launcher:GetWeapon(1)
        Check(level .. 'siege doctrine reaches ' .. barrel:GetMaxRadius(), Near(barrel:GetMaxRadius(), barrel.Blueprint.MaxRadius * range)
            and Near(missile:GetMaxRadius(), missile.Blueprint.MaxRadius * range) and Near(gun:GetMaxRadius(), gun.Blueprint.MaxRadius))
        Check(level .. 'glass cannon does ' .. gun:GetDamageTable().DamageAmount, Near(gun:GetDamageTable().DamageAmount, gun.Blueprint.Damage * glass))
        Check(level .. 'and both ' .. barrel:GetDamageTable().DamageAmount, Near(barrel:GetDamageTable().DamageAmount, barrel.Blueprint.Damage * (glass + (sharper and 0.25 or 0))))
        -- Veterans have more health: a tenth of it for each level.
        local whole = tank.Blueprint.Defense.MaxHealth
        Check(level .. 'glass cannon leaves ' .. tank:GetMaxHealth() .. ' of ' .. whole, tank:GetMaxHealth() < whole * (0.75 + 0.1 * veteran + 0.02))
        local wreck = New('tank')
        wreck:Kill()
        WaitSeconds(2)
        local at = wreck:GetPosition()
        for _, prop in ipairs(GetReclaimablesInRect(at[1] - 4, at[3] - 4, at[1] + 4, at[3] + 4) or {}) do
            if prop.IsWreckage then
                local _, _, mass = engineer:GetReclaimCosts(prop)
                Check(level .. 'a wreck of ' .. prop.MaxMassReclaim .. ' gives ' .. mass, Near(mass, prop.MaxMassReclaim * (prop.ReclaimLeft or 1) * worth))
                break
            end
        end
        local overcharge = Commander.UnitOf(Army):GetWeaponByLabel('OverCharge')
        Check(level .. 'overcharge takes ' .. overcharge.EnergyRequired, Near(overcharge.EnergyRequired, overcharge.Blueprint.EnergyRequired / (2 * veteran)))
        for _, unit in ipairs({ tank, artillery, launcher, engineer }) do
            unit:Destroy()
        end
    end
end

--- A real one, for what it takes from the storage.
local function CheckOvercharge()
    local commander = Commander.UnitOf(Army)
    local at = commander:GetPosition()
    local target = Enemies.Place(Enemies.Active()[1], 'heavy_tank', { at[1] + 14, at[3] }, true)
    Brain:GiveStorage('ENERGY', 20000)
    Brain:GiveResource('ENERGY', 20000)
    WaitSeconds(1)
    -- What the target would cost anybody else is at least 7500.
    local spent, last = 0, Brain:GetEconomyStored('ENERGY')
    IssueClearCommands({ commander })
    IssueOverCharge({ commander }, target)
    for _ = 1, 80 do
        WaitSeconds(0.1)
        local now = Brain:GetEconomyStored('ENERGY')
        spent = spent + math.max(0, last - now)
        last = now
        if target.Dead and spent > 1000 then
            WaitSeconds(1)
            spent = spent + math.max(0, last - Brain:GetEconomyStored('ENERGY'))
            break
        end
    end
    Check('an overcharge killed it for ' .. math.floor(spent) .. ' energy', target.Dead and spent > 1000 and spent < 5000)
end

local function CheckRearGuard()
    for _, step in ipairs({ { Relics.Give, 5 }, { Relics.Improve, 10 } }) do
        step[1](Army, 'rear_guard')
        NewFight()
        local kind = categories.MOBILE * categories.TECH2 * categories.LAND * categories.DIRECTFIRE - categories.COMMAND
        local units = {}
        for i = 1, 12 do
            units[i] = New('heavy_tank')
        end
        WaitSeconds(2)
        for _, unit in ipairs(units) do
            unit:Kill()
        end
        WaitSeconds(3)
        Check(Brain:GetCurrentUnits(kind) .. ' of the rear guard came back', Brain:GetCurrentUnits(kind) == step[2])
    end
end

local function CheckOutposts()
    Relics.Give(Army, 'marked_targets')
    for _ = 1, 8 do
        NewFight()
        if table.getn(Strongholds.Outposts()) > 0 then
            break
        end
    end
    WaitSeconds(2)
    local outposts = Strongholds.Outposts()
    Check('there are ' .. table.getn(outposts) .. ' outposts', outposts[1])
    local opponent = Enemies.Active()[1]
    local target
    for _, extractor in ipairs(opponent.Brain:GetListOfUnits(categories.MASSEXTRACTION, false)) do
        local at = extractor:GetPosition()
        if VDist2(at[1], at[3], outposts[1].At[1], outposts[1].At[3]) < 1 then
            target = extractor
        end
    end
    local blip = target:GetBlip(Army)
    Check('they can be seen', blip and blip:IsSeenNow(Army))
    local coins, count = Wallet.Of(Army), table.getn(outposts)
    target:Kill()
    WaitSeconds(3)
    Check('one that falls pays ' .. Wallet.Of(Army) - coins, Wallet.Of(Army) == coins + 10 and table.getn(Strongholds.Outposts()) < count)
end

local function CheckSaboteurs()
    Relics.Give(Army, 'saboteurs')
    NewFight()
    local opponent = Enemies.Active()[1]
    local first = Sector.State().NextWave
    Check('no wave before ' .. opponent.Asleep, opponent.Asleep == first + 60)
    Check('the factories are off', opponent.Factories[1]:IsStunned())
    Sector.Skip(first - Sector.State().Seconds)
    WaitSeconds(3)
    Check('the first wave stays at home', opponent.Wave == 0)
    Sector.Skip(opponent.Asleep - Sector.State().Seconds)
    Sector.State().NextWave = 0
    WaitSeconds(2)
    Check('after that they come', opponent.Wave == 1)
end

--- That a player can really build what each new technology says.
local function CheckTechnologies()
    for _, id in ipairs({ 'air', 't2_land', 'gunships', 't3_land' }) do
        Tech.Give(Army, id)
    end
    for _, id in ipairs({ 'escort', 'air_assault', 'strike_wing', 'air_supremacy', 'bastion' }) do
        Tech.Give(Army, id)
        local allowed, count = Tech.Find(id).units(), 0
        for _, unit in ipairs(EntityCategoryGetUnitList(allowed)) do
            if string.sub(unit, 1, 2) == ({ 'ue', 'ua', 'ur', 'xs' })[Faction] then
                count = count + 1
            end
        end
        Check(id .. ' is for ' .. count .. ' kinds of units', count > 0)
    end
    NewFight()
    Tech.Give(Army, 'prototype')
    local experimentals = categories.EXPERIMENTAL * categories.LAND * categories.MOBILE
    local id = ({ 'uel0401', 'ual0401', 'url0402', 'xsl0401' })[Faction]
    local x, z = Brain:GetArmyStartPos()
    local engineer = Brain:CreateUnitNearSpot(({ 'uel0309', 'ual0309', 'url0309', 'xsl0309' })[Faction], x, z)
    Check('a prototype can be built', not Game.IsRestricted(id, Army))
    Brain:GiveStorage('ENERGY', 900000)
    WaitSeconds(1)
    engineer:SetBuildRate(4000)
    IssueBuildMobile({ engineer }, { x, GetSurfaceHeight(x, z + 25), z + 25 }, id, {})
    IssueBuildMobile({ engineer }, { x + 25, GetSurfaceHeight(x + 25, z), z }, id, {})
    -- The storage doesn't hold enough, so it's filled again and again.
    local cost, paid = __blueprints[id].Economy.BuildCostMass, 0
    local GiveResource = Brain.GiveResource
    Brain.GiveResource = function(self, resource, amount)
        paid = paid + (resource == 'MASS' and amount or 0)
        return GiveResource(self, resource, amount)
    end
    for _ = 1, 1800 do
        GiveResource(Brain, 'MASS', 1000)
        GiveResource(Brain, 'ENERGY', 900000)
        WaitSeconds(0.1)
        if Brain:GetCurrentUnits(experimentals) > 0 and engineer:IsIdleState() then
            break
        end
    end
    WaitSeconds(2)
    Brain.GiveResource = GiveResource
    Check('it stands, and ' .. math.floor(paid) .. ' of its ' .. cost .. ' mass was paid for', Brain:GetCurrentUnits(experimentals) == 1 and Near(paid, cost * 2 / 3))
    Check('there is no second one', Game.IsRestricted(id, Army))
    NewFight()
    Check('until the next fight', not Game.IsRestricted(id, Army))
end

ForkThread(function()
    Muster()
    WaitSeconds(3)
    -- Without the one it chose.
    Relics.Reset(Army)
    CheckUnitRelics()
    CheckOvercharge()
    CheckRearGuard()
    CheckOutposts()
    CheckSaboteurs()
    CheckTechnologies()
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
