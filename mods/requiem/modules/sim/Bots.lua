-- Bots: teammates played by the mod, one for every slot that has an AI in the lobby. FAF's own AIs plan for a
-- game on one piece of land, so whichever is picked, this plays instead (hook/lua/simInit.lua). Only M28 plays its
-- fights itself (modules/sim/M28.lua), and leaves the rest to this.
--
-- A bot is a player like any other to the rest of the mod: it has a commander, a base, coins, rewards and an
-- opponent of its own. It answers its screens here, and leaves the votes to people. dev/balance.lua has it play
-- for everyone, to see how hard the fights are.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local M28 = import('/mods/requiem/modules/sim/M28.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Units = import('/mods/requiem/data/enemies.lua').Units

-- By FAF's faction order. The tanks are by the level of the factory that builds them.
local Tanks = { Units.tank, Units.heavy_tank, Units.siege_bot }
local AntiAir = Units.light_flak
local Extractors = { { 'ueb1103', 'uab1103', 'urb1103', 'xsb1103' }, { 'ueb1202', 'uab1202', 'urb1202', 'xsb1202' } }
local Factories = { Units.factory, { 'ueb0201', 'uab0201', 'urb0201', 'xsb0201' }, { 'ueb0301', 'uab0301', 'urb0301', 'xsb0301' } }
local Power = Units.power

-- An engineer for each of the four factions, and how many it keeps: a few before anything else, because mass from further
-- out is worth more than tanks at first, and the rest once it has some tanks.
local Engineers = { 'uel0105', 'ual0105', 'url0105', 'xsl0105' }
local FirstEngineers, MostEngineers, FirstTanks = 3, 5, 4

-- How far out it goes for mass, and how near to an enemy it doesn't.
local MassWithin, MassAwayFrom = 130, 45

local OverchargeEnergy = 7600

-- It builds power when it has less energy stored than this share.
local EnoughEnergy = 0.6

-- What it has saved up before it starts another factory, and before it starts one more than it usually has. More of
-- them than its mass feeds are no use.
local FactoryMass, SpareMass = 300, 700
local MostFactories = 9

-- How full its storage has to be before it makes a factory or an extractor better. A fight is short, and units
-- now are worth more than better ones later: with less than this, it lost more of them (dev/balance.lua).
local FullEnough = 0.8

-- How many units it gathers before it goes, for each act: to destroy a base, to a place that the fight is about, or out
-- in front of its own. Fewer of the first act's tanks don't get past a base's turrets.
local Few, Some = { 12, 12, 12, 12, 12 }, { 20, 18, 16, 16, 16 }
local Gathers = {
    destroy = { 44, 32, 26, 26, 26 }, seize = Few, convoy = Few, capture = Few, escort = Some, domination = Some, repair = Some, beacons = Some,
}
local GathersAtHome = 6

-- How much of the enemy's aircraft it has anti-air for: half as many, and this many at most.
local MostAntiAir = 8

-- From this far from home on, whoever has nothing to do goes on with the attack.
local Away = 90

-- With how many units M28's army goes for what the fight is about, whatever M28 would rather do, and for how long.
local Presses = { destroy = 40, hunt = 40, seize = 22, convoy = 18, capture = 22, escort = 16, domination = 18, repair = 18, beacons = 28 }
local PressSeconds = 40

-- What it has engineers do besides building: how many it sends to capture something or to repair it, how near to it no
-- enemy may be, and how long each has for it.
local ErrandSize, ErrandSafe, ErrandSeconds = { capture = 1, repair = 4 }, 24, 60

-- How many screens it answers at once, at most: a mistake here shouldn't stop the game.
local MostAnswers = 30

-- The record it has: any of its faction's commanders can go, and it finds their relics.
Veteran = { Format = 1, Service = { UEF = 80, Aeon = 80, Cybran = 80, Seraphim = 80 } }

-- army -> whether it has been shopping on this stop
local Shopped = {}

--- Whether an army is one.
---@param brain AIBrain
---@return boolean
function IsBot(brain)
    local setup = ScenarioInfo.ArmySetup[brain.Name]
    return setup and setup.RequiemBot or false
end

function StartRun()
    Shopped = {}
end

local function Distance(a, b)
    return VDist2(a[1], a[3], b[1], b[3])
end

--- The number of a choice for a screen, or nil to leave it without one.
local function Answer(army, screen)
    local best, cards, last = nil, {}, nil
    for number, choice in ipairs(screen.Choices) do
        if not choice.Off then
            last = number
            if choice.Price then
                -- The dearest it can pay for.
                best = (not best or choice.Price > screen.Choices[best].Price) and number or best
            elseif not choice.Button then
                table.insert(cards, number)
            end
        end
    end
    if screen.Map then
        -- The way to the supplies is the first of the buttons. After that, people decide where to go.
        if Shopped[army] then
            return
        end
        Shopped[army] = true
        for number, choice in ipairs(screen.Choices) do
            if choice.Button then
                return number
            end
        end
        return
    end
    return best or cards[1] and cards[Random.Whole(table.getn(cards))] or last
end

--- Answers whatever a bot is being asked.
---@param army number
function AnswerAll(army)
    for _ = 1, MostAnswers do
        local screen = Screens.Describe(army)
        if not screen then
            return
        end
        local choice = not screen.Vote and Answer(army, screen)
        if not choice or not Screens.Pick(army, screen.Number, choice) then
            Screens.Close(army)
        end
    end
    Screens.Close(army)
end

--- A new stop: there's something else to buy.
function NextStop()
    Shopped = {}
end

--- The enemy's land unit nearest to a point, within a distance, that has at least this much health.
local function NearestEnemy(at, within, health)
    local nearest, best
    for _, opponent in ipairs(Enemies.Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            local unit = enemy.Unit
            if not IsDestroyed(unit) and not unit.Dead and unit:GetHealth() >= health and EntityCategoryContains(categories.MOBILE * categories.LAND, unit) then
                local distance = Distance(at, unit:GetPosition())
                if distance < within and (not best or distance < best) then
                    nearest, best = unit, distance
                end
            end
        end
    end
    return nearest
end

--- The base to go for: the nearest one that still has a factory, or any.
local function NearestBase(x, z)
    local nearest, best
    for _, opponent in ipairs(Enemies.Active()) do
        local distance = VDist2(x, z, opponent.At[1], opponent.At[2]) + (Enemies.FactoriesOf(opponent) == 0 and 10000 or 0)
        if not best or distance < best then
            nearest, best = opponent.At, distance
        end
    end
    return nearest
end

--- What an army has to go for to destroy a base: the nearest factory, for as long as there's one. They stand too far
--- apart to be hit from the middle.
---@return Vector?
local function NearestFactory(x, z)
    local nearest, best
    for _, opponent in ipairs(Enemies.Active()) do
        for _, factory in ipairs(opponent.Factories) do
            if not IsDestroyed(factory) and not factory.Dead then
                local at = factory:GetPosition()
                local distance = VDist2(x, z, at[1], at[3])
                if not best or distance < best then
                    nearest, best = at, distance
                end
            end
        end
    end
    return nearest
end

--- Whether anything of the enemy's is near, a turret or somebody passing.
---@param within? number
local function IsDangerous(brain, at, within)
    return brain:GetNumUnitsAroundPoint(categories.DIRECTFIRE + categories.INDIRECTFIRE, at, within or MassAwayFrom, 'Enemy') > 0
end

--- The mass to go for next, apart from what others are on their way to.
---@param taken Vector[]
---@return Vector?
local function FreeDeposit(brain, id, at, taken)
    local nearest, best
    for _, deposit in ipairs(GetDepositsAroundPoint(at[1], at[3], MassWithin, 1)) do
        local x, z = (deposit.X1 + deposit.X2) / 2, (deposit.Z1 + deposit.Z2) / 2
        local place = { x, GetTerrainHeight(x, z), z }
        local free = not best or deposit.Dist < best
        for _, other in ipairs(taken) do
            free = free and Distance(other, place) > 2
        end
        if free and brain:CanBuildStructureAt(id, place) and not IsDangerous(brain, place) then
            nearest, best = place, deposit.Dist
        end
    end
    return nearest
end

local function LevelOf(unit)
    return EntityCategoryContains(categories.TECH3, unit) and 3 or EntityCategoryContains(categories.TECH2, unit) and 2 or 1
end

--- How much more anti-air it needs. It stays at home, where bombers and gunships go.
local function AntiAirMissing(brain)
    local aircraft = 0
    for _, opponent in ipairs(Enemies.Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            if not IsDestroyed(enemy.Unit) and not enemy.Unit.Dead and EntityCategoryContains(categories.AIR * categories.MOBILE, enemy.Unit) then
                aircraft = aircraft + 1
            end
        end
    end
    return math.min(math.ceil(aircraft / 2), MostAntiAir) - brain:GetCurrentUnits(categories.ANTIAIR * categories.MOBILE * categories.LAND)
end

--- Keeps the factories busy, and makes one of them better once it can.
local function RunFactories(army, brain, faction, factories)
    local missing = AntiAirMissing(brain)
    local tanks = brain:GetCurrentUnits(categories.MOBILE * categories.LAND * categories.DIRECTFIRE - categories.COMMAND)
    local engineers = (tanks < FirstTanks and FirstEngineers or MostEngineers) - brain:GetCurrentUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND)
    local unlocked = Tech.Has(army, 't3_land') and 3 or Tech.Has(army, 't2_land') and 2 or 1
    local upgrading = false
    for _, factory in ipairs(factories) do
        upgrading = upgrading or factory:IsUnitState('Upgrading')
    end
    for _, factory in ipairs(factories) do
        if factory:GetFractionComplete() == 1 and table.getn(factory:GetCommandQueue() or {}) == 0 then
            local level = LevelOf(factory)
            if level < unlocked and not upgrading and brain:GetEconomyStoredRatio('MASS') > FullEnough then
                upgrading = true
                IssueUpgrade({ factory }, Factories[level + 1][faction])
            elseif engineers > 0 then
                engineers = engineers - 1
                IssueBuildFactory({ factory }, Engineers[faction], 1)
            elseif missing > 0 then
                missing = missing - 2
                IssueBuildFactory({ factory }, AntiAir[faction], 2)
            else
                IssueBuildFactory({ factory }, Tanks[math.min(level, unlocked)][faction], 3)
            end
        end
    end
end

--- The commander overcharges what's worth it, then builds factories, then helps the first of them.
local function RunCommander(brain, faction, commander, home, factories, wanted, reach)
    local now = GetGameTimeSeconds()
    local count = table.getn(factories)
    local target = NearestEnemy(commander:GetPosition(), reach, 1500)
    if target and brain:GetEconomyStored('ENERGY') > OverchargeEnergy and (commander.LastOvercharge or 0) + 8 < now then
        commander.LastOvercharge = now
        IssueClearCommands({ commander })
        IssueOverCharge({ commander }, target)
    elseif wanted and brain:GetEconomyStored('MASS') > FactoryMass and (commander:IsIdleState() or commander:IsUnitState('Guarding')) then
        IssueClearCommands({ commander })
        IssueBuildMobile({ commander }, { home[1] + 14 * (math.mod(count, 2) == 0 and 1 or -1), home[2], home[3] + 12 + 10 * math.floor(count / 2) }, Factories[1][faction], {})
    elseif commander:IsIdleState() and factories[1] then
        IssueGuard({ commander }, factories[1])
    end
end

local function RunEngineers(brain, faction, home, wanted)
    local all, taken, atPower = brain:GetListOfUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND, false), {}, 0
    for _, engineer in ipairs(all) do
        if not engineer:IsIdleState() then
            if engineer.RequiemTask == 'power' then
                atPower = atPower + 1
            elseif engineer.RequiemTask then
                table.insert(taken, engineer.RequiemTask)
            end
        end
    end
    for i, engineer in ipairs(all) do
        if engineer:IsIdleState() and (engineer.RequiemErrand or 0) < GetGameTimeSeconds() then
            engineer.RequiemTask = nil
            local deposit = FreeDeposit(brain, Extractors[1][faction], home, taken)
            if atPower == 0 and brain:GetEconomyStoredRatio('ENERGY') < EnoughEnergy then
                atPower = 1
                engineer.RequiemTask = 'power'
                IssueBuildMobile({ engineer }, { home[1] - 6 - 20 * Random.Next(), home[2], home[3] - 20 - 8 * Random.Next() }, Power[faction], {})
            elseif deposit then
                engineer.RequiemTask = deposit
                table.insert(taken, deposit)
                IssueBuildMobile({ engineer }, deposit, Extractors[1][faction], {})
            elseif wanted and brain:GetEconomyStored('MASS') > FactoryMass then
                IssueBuildMobile({ engineer }, { home[1] + 10 + math.mod(i, 3) * 12, home[2], home[3] + 22 }, Factories[1][faction], {})
            end
        end
    end
end

--- One extractor at a time.
local function RunExtractors(army, brain, faction)
    if not Tech.Has(army, 't2_mex') or brain:GetEconomyStoredRatio('MASS') < FullEnough then
        return
    end
    local small
    for _, extractor in ipairs(brain:GetListOfUnits(categories.MASSEXTRACTION * categories.TECH1, false)) do
        if extractor:IsUnitState('Upgrading') then
            return
        end
        small = small or extractor:GetFractionComplete() == 1 and extractor or nil
    end
    if small then
        IssueUpgrade({ small }, Extractors[2][faction])
    end
end

--- Sends some engineers to capture what the fight is about, or to repair it, once there's nobody in the way.
local function RunErrand(brain, fight)
    local goal, now = fight.Data.goal, GetGameTimeSeconds()
    local target = fight.Units[1]
    if not ErrandSize[goal] or fight.Captured or not target or IsDestroyed(target) or target.Dead then
        return
    end
    local at = target:GetPosition()
    if IsDangerous(brain, at, ErrandSafe) then
        return
    end
    local out, free = 0, {}
    for _, engineer in ipairs(brain:GetListOfUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND, false)) do
        if (engineer.RequiemErrand or 0) > now then
            out = out + 1
        elseif engineer:GetFractionComplete() == 1 then
            table.insert(free, engineer)
        end
    end
    for number = 1, math.min(ErrandSize[goal] - out, table.getn(free)) do
        local engineer = free[number]
        engineer.RequiemErrand = now + ErrandSeconds
        if M28.Plays(brain) then
            M28.LeaveAlone({ engineer }, ErrandSeconds)
        end
        IssueClearCommands({ engineer })
        if goal == 'capture' then
            IssueCapture({ engineer }, target)
        else
            -- To one side of it each.
            IssueMove({ engineer }, { at[1] - 10 + 5 * number, at[2], at[3] + 12 })
        end
    end
end

local function RunArmy(brain, fight, home, act)
    local goal = fight.Data.goal
    local idle, away = {}, {}
    for _, unit in ipairs(brain:GetListOfUnits(categories.MOBILE * categories.LAND - categories.ENGINEER - categories.COMMAND - categories.ANTIAIR, false)) do
        if unit:IsIdleState() and not unit:IsUnitState('Attached') then
            table.insert(Gathers[goal] and Distance(unit:GetPosition(), home) > Away and away or idle, unit)
        end
    end
    local base = NearestBase(home[1], home[3])
    if not base then
        return
    end
    local target = Gathers[goal] and (goal ~= 'destroy' and Goals.FrontOf(fight) or NearestFactory(home[1], home[3]) or { base[1], home[2], base[2] })
    if away[1] then
        IssueAggressiveMove(away, target)
    end
    local size = table.getn(idle)
    if size == 0 then
        return
    end
    -- An army that's big enough goes whatever comes the other way: waves never stop, and it meets them there.
    local intruder = NearestEnemy(home, 70, 0)
    if target and size >= Gathers[goal][act] then
        IssueAggressiveMove(idle, target)
    elseif intruder then
        IssueAggressiveMove(idle, intruder:GetPosition())
    elseif not target and size >= GathersAtHome then
        IssueAggressiveMove(idle, { home[1] + (base[1] - home[1]) * 0.12, home[2], home[3] + (base[2] - home[3]) * 0.12 })
    end
end

--- One second of a fight for one of them. Its commander is alive.
---@param army number
---@param fight table modules/sim/Sector.lua's
---@param act number which act this is: later ones need more factories
function Play(army, fight, act)
    local brain = ArmyBrains[army]
    local faction = brain:GetFactionIndex()
    local x, z = brain:GetArmyStartPos()
    local home = { x, GetTerrainHeight(x, z), z }
    local factories = brain:GetListOfUnits(categories.FACTORY * categories.STRUCTURE * categories.LAND, false)
    local wanted = table.getn(factories) < 3 + act or table.getn(factories) < MostFactories and brain:GetEconomyStored('MASS') > SpareMass
    RunFactories(army, brain, faction, factories)
    RunCommander(brain, faction, Commander.UnitOf(army), home, factories, wanted, fight.Data.goal == 'hunt' and 60 or 30)
    RunErrand(brain, fight)
    RunEngineers(brain, faction, home, wanted)
    RunExtractors(army, brain, faction)
    RunArmy(brain, fight, home, act)
end

--- One second of a fight for an M28 teammate. M28 plans for a long game and holds what it has, and doesn't know that a
--- fight has to be won: once it has a real army, that goes.
---@param army number
---@param fight table modules/sim/Sector.lua's
function Press(army, fight)
    local brain, goal, now = ArmyBrains[army], fight.Data.goal, GetGameTimeSeconds()
    RunErrand(brain, fight)
    local free = {}
    for _, unit in ipairs(Presses[goal] and brain:GetListOfUnits(categories.MOBILE * categories.LAND - categories.ENGINEER - categories.COMMAND, false) or {}) do
        if (unit.RequiemPress or 0) < now and unit:GetFractionComplete() == 1 and not unit:IsUnitState('Attached') then
            table.insert(free, unit)
        end
    end
    local place = goal == 'destroy' and NearestFactory(brain:GetArmyStartPos()) or Goals.FrontOf(fight)
    if not place or table.getn(free) < Presses[goal] then
        return
    end
    for _, unit in ipairs(free) do
        unit.RequiemPress = now + PressSeconds
    end
    M28.LeaveAlone(free, PressSeconds)
    IssueClearCommands(free)
    IssueAggressiveMove(free, place)
end

--- Where a bot wants an airlift: where the fight is about a place, or else in front of its base.
---@return Vector?
function WantsAirliftAt(army, fight)
    local x, z = ArmyBrains[army]:GetArmyStartPos()
    local base = NearestBase(x, z)
    if Gathers[fight.Data.goal] and fight.Data.goal ~= 'destroy' then
        return Goals.PlaceOf(fight)
    end
    return base and { x + (base[1] - x) * 0.2, 0, z + (base[2] - z) * 0.2 }
end
