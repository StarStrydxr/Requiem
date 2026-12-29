-- Shows how hard the fights of an act are: a plain player fights each of them once, and the result is
-- logged. It builds extractors, power, factories and tanks without end, keeps them home or attacks as
-- the goal asks, and overcharges what's worth it. People play better than this.
--
--   rts-core-engine --mod <uid> --map /maps/requiem_act1.v0002/requiem_act1_scenario.lua --armies 1
--       --player 1 --no-ai --victory sandbox --headless --ticks 90000 --log balance.log --script dev/balance.lua
--
-- Then look for "Requiem balance" in the log. With --armies 4 there are four of these players, and
-- another --seed is another run. As a guide: it should win half of the ordinary fights or more, and few
-- elites and bosses. From act 2 on it gets the technologies and relics a player would have by then.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

-- In FAF's faction order.
local Tanks = {
    { 'uel0201', 'ual0201', 'url0107', 'xsl0201' },
    { 'uel0202', 'ual0202', 'url0202', 'xsl0202' },
    { 'uel0303', 'ual0303', 'url0303', 'xsl0303' },
}
local Extractor = { 'ueb1103', 'uab1103', 'urb1103', 'xsb1103' }
local Factory = { 'ueb0101', 'uab0101', 'urb0101', 'xsb0101' }
local Power = { 'ueb1101', 'uab1101', 'urb1101', 'xsb1101' }

local Longest = 900 -- seconds
local OverchargeEnergy = 7600

local Act = Run.State().Act
local Players = Run.Players()

local function Distance(a, b)
    return VDist2(a[1], a[3], b[1], b[3])
end

--- The enemy's land unit nearest to a point, within a distance, that has at least this much health.
local function NearestEnemy(at, within, health)
    local nearest, best
    for _, opponent in ipairs(Enemies.Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            local unit = enemy.Unit
            if not unit.Dead and unit:GetHealth() >= health and EntityCategoryContains(categories.MOBILE * categories.LAND, unit) then
                local distance = Distance(at, unit:GetPosition())
                if distance < within and (not best or distance < best) then
                    nearest, best = unit, distance
                end
            end
        end
    end
    return nearest
end

local function FreeDeposit(brain, id, at)
    local nearest, best
    for _, deposit in ipairs(GetDepositsAroundPoint(at[1], at[3], 130, 1)) do
        local x, z = (deposit.X1 + deposit.X2) / 2, (deposit.Z1 + deposit.Z2) / 2
        local place = { x, GetTerrainHeight(x, z), z }
        if (not best or deposit.Dist < best) and brain:CanBuildStructureAt(id, place) then
            nearest, best = place, deposit.Dist
        end
    end
    return nearest
end

--- One second of a player.
local function Play(army, goal)
    local brain = ArmyBrains[army]
    local faction = brain:GetFactionIndex()
    local x, z = brain:GetArmyStartPos()
    local home = { x, GetTerrainHeight(x, z), z }
    local commander = Commander.UnitOf(army)
    local factories = brain:GetListOfUnits(categories.FACTORY * categories.STRUCTURE * categories.LAND, false)
    local count = table.getn(factories)
    local wanted = count < 3 + Act

    for _, factory in ipairs(factories) do
        if factory:GetFractionComplete() == 1 and table.getn(factory:GetCommandQueue() or {}) == 0 then
            local level = EntityCategoryContains(categories.TECH3, factory) and 3 or EntityCategoryContains(categories.TECH2, factory) and 2 or 1
            IssueBuildFactory({ factory }, Tanks[level][faction], 3)
        end
    end

    -- The commander: overcharge first, then factories, then help with the first of them.
    local now = GetGameTimeSeconds()
    local target = NearestEnemy(commander:GetPosition(), goal == 'hunt' and 60 or 30, 1500)
    if target and brain:GetEconomyStored('ENERGY') > OverchargeEnergy and (commander.LastOvercharge or 0) + 8 < now then
        commander.LastOvercharge = now
        IssueClearCommands({ commander })
        IssueOverCharge({ commander }, target)
    elseif wanted and brain:GetEconomyStored('MASS') > 150 and (commander:IsIdleState() or commander:IsUnitState('Guarding')) then
        IssueClearCommands({ commander })
        IssueBuildMobile({ commander }, { x + 14 * (math.mod(count, 2) == 0 and 1 or -1), home[2], z + 12 + 10 * math.floor(count / 2) }, Factory[faction], {})
    elseif commander:IsIdleState() and factories[1] then
        IssueGuard({ commander }, factories[1])
    end

    for i, engineer in ipairs(brain:GetListOfUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND, false)) do
        if engineer:IsIdleState() then
            local deposit = FreeDeposit(brain, Extractor[faction], home)
            if wanted and i <= 2 then
                IssueBuildMobile({ engineer }, { x + 10 + i * 12, home[2], z + 22 }, Factory[faction], {})
            elseif brain:GetCurrentUnits(categories.ENERGYPRODUCTION) < 11 then
                IssueBuildMobile({ engineer }, { x - 6 - Random(0, 20), home[2], z - 20 - Random(0, 8) }, Power[faction], {})
            elseif deposit then
                IssueBuildMobile({ engineer }, deposit, Extractor[faction], {})
            end
        end
    end

    local idle = {}
    for _, unit in ipairs(brain:GetListOfUnits(categories.MOBILE * categories.LAND - categories.ENGINEER - categories.COMMAND, false)) do
        if unit:IsIdleState() then
            table.insert(idle, unit)
        end
    end
    local size = table.getn(idle)
    local intruder = NearestEnemy(home, 70, 0)
    local base = Enemies.Active()[1].At
    if size > 0 and intruder then
        IssueAggressiveMove(idle, intruder:GetPosition())
    elseif goal == 'destroy' and size >= 32 then
        IssueAggressiveMove(idle, { base[1], 0, base[2] })
    elseif goal == 'seize' and size >= 18 then
        IssueAggressiveMove(idle, Goals.PlaceOf(Sector.State()))
    elseif (goal == 'hold' or goal == 'protect' or goal == 'hunt') and size >= 6 then
        IssueAggressiveMove(idle, { x + (base[1] - x) * 0.12, 0, z + (base[2] - z) * 0.12 })
    end
end

--- What a player would have by now.
local function Equip(army)
    if Act >= 2 then
        for _, id in ipairs({ 't2_land', 't2_mex', 't2_defence' }) do
            Tech.Give(army, id)
        end
        for _, id in ipairs({ 'plating', 'hot_barrels', 'gun' }) do
            Relics.Give(army, id)
        end
        Modules.Give(army, 't2_factory')
    end
    if Act >= 3 then
        Tech.Give(army, 't3_land')
        for _, id in ipairs({ 'field_repairs', 'assembly_lines', 'rapid_loaders', 'deep_drills' }) do
            Relics.Give(army, id)
        end
        Modules.Give(army, 't2_mex')
    end
    if Act >= 4 then
        Tech.Give(army, 't3_mex')
        for _, id in ipairs({ 'light_frames', 'long_sights', 'engineering' }) do
            Relics.Give(army, id)
        end
        Modules.Give(army, 'second_factory')
    end
    if Act >= 5 then
        for _, id in ipairs({ 'plating', 'hot_barrels', 'rapid_loaders', 'deep_drills' }) do
            Relics.Improve(army, id)
        end
        Modules.Give(army, 't2_power')
        Modules.Improve(army, 't2_factory')
    end
end

local function Fight(fight, stop, place, rolled)
    rolled[stop][place] = fight.id
    Route.Unpack(Act, { Stop = 1, Place = 1, Rolled = rolled, Order = { 1, 2, 3, 4 } })
    Screens.CloseAll()
    Run.State().Phase = 'sector'
    Run.GoTo(stop, place)
    WaitSeconds(5)
    local start, lowest = GetGameTimeSeconds(), 1
    while Run.State().Phase == 'sector' and GetGameTimeSeconds() - start < Longest do
        for _, army in ipairs(Players) do
            if Commander.IsAlive(army) then
                Play(army, fight.goal)
                local commander = Commander.UnitOf(army)
                lowest = math.min(lowest, commander:GetHealth() / commander:GetMaxHealth())
            end
        end
        WaitSeconds(1)
    end
    local phase = Run.State().Phase
    local rewarded = false
    for _, army in ipairs(Players) do
        local screen = Screens.Describe(army)
        rewarded = rewarded or Commander.IsAlive(army) and screen ~= nil and not screen.Map
    end
    local result = phase == 'lost' and 'LOST' or phase == 'sector' and 'no end' or rewarded and 'won' or 'failed'
    LOG(string.format('Requiem balance: act %d, %s: %s after %d s, lowest commander at %d%%. %s', Act, fight.id, result,
        GetGameTimeSeconds() - start, lowest * 100, Sector.Describe().Goal))
end

ForkThread(function()
    -- Everyone goes as the first commander there is.
    while Run.State().Phase ~= 'sector' do
        for _, army in ipairs(Players) do
            local screen = Screens.Describe(army)
            if screen then
                Screens.Pick(army, screen.Number, 1)
            end
        end
        WaitSeconds(0.5)
    end
    WaitSeconds(1)
    for _, army in ipairs(Players) do
        Equip(army)
    end
    -- The boss of this act in a longer run, and the one it has as a run's last act.
    local last = Data.Bosses[table.getn(Data.Bosses)]
    local bosses = Act < table.getn(Data.Bosses) and { Data.Bosses[Act], last } or { last }
    local function Rolled()
        return { { 'landing' }, { 'pack', 'landing' }, { 'pack', 'landing' }, {}, { last.id } }
    end
    for _, fight in ipairs(Data.Fights) do
        Fight(fight, 2, 2, Rolled())
    end
    for _, fight in ipairs(Data.Elites) do
        Fight(fight, 3, 1, Rolled())
    end
    for _, boss in ipairs(bosses) do
        Fight(boss, 5, 1, Rolled())
    end
    LOG('Requiem balance: done')
end)
