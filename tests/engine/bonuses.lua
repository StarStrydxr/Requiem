-- Does what every bonus goal asks for, or what makes it fail. tests/engine.py starts it for two players and reads the log.
-- Those about a settlement are in goals.lua.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Game = import('/lua/game.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')

local Act = Run.State().Act
local Players = Run.Players()
local Failed = 0

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function Muster()
    while Run.State().Phase ~= 'sector' do
        for _, army in ipairs(Players) do
            local screen = Screens.Describe(army)
            if screen then
                Screens.Pick(army, screen.Number, 1)
            end
        end
        WaitSeconds(0.5)
    end
end

--- A fight that goes with a bonus goal, without waves.
local function GoTo(bonus)
    local fight = Sector.State()
    for _, one in ipairs(Data.Fights) do
        for _, with in ipairs(bonus.with) do
            fight = one.goal == with and one or fight
        end
    end
    Route.Unpack(Act, { Stop = 1, Place = 1, Rolled = { { 'landing' }, { 'pack', fight.id }, { 'pack', 'landing' }, {}, { 'requiem' } } }, Places.PartsFor(table.getn(Players)))
    Screens.CloseAll()
    Run.GoTo(2, 2)
    WaitSeconds(3)
    for _, army in ipairs(Players) do
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    fight = Sector.State()
    fight.NextWave, fight.Help = 100000, nil
    return fight
end

local function New(army, id, x, z, count)
    local homeX, homeZ = ArmyBrains[army]:GetArmyStartPos()
    local units = {}
    Game.IgnoreRestrictions(true)
    for i = 1, count or 1 do
        units[i] = ArmyBrains[army]:CreateUnitNearSpot(id, x or homeX, z or homeZ)
    end
    Game.IgnoreRestrictions(false)
    return units
end

local function KillAll(units)
    for _, unit in ipairs(units) do
        if not unit.Dead then
            unit:Kill()
        end
    end
end

local function EnemyUnits(category)
    local units = {}
    for _, opponent in ipairs(Enemies.Active()) do
        for _, unit in ipairs(opponent.Brain:GetListOfUnits(category, false)) do
            table.insert(units, unit)
        end
    end
    return units
end

-- What to do for each, and how it should stand after that. `Before` is how it stands without it: nil, or 'done' if that's
-- how it begins.
local Does = {}

function Does.swift(fight)
    Sector.Skip(301 - fight.Seconds)
    return 'failed'
end

function Does.steady()
    -- The debugger looks at everybody's health a moment after they arrive.
    WaitSeconds(4)
    local commander = Commander.UnitOf(Players[2])
    commander:SetHealth(commander, commander:GetMaxHealth() * 0.4)
    return 'failed'
end

function Does.expand()
    for _, army in ipairs(Players) do
        local x, z = ArmyBrains[army]:GetArmyStartPos()
        for _ = 1, 8 do
            ArmyBrains[army]:CreateResourceBuildingNearest('ueb1103', x, z)
        end
    end
    return 'done'
end

function Does.strike()
    KillAll({ EnemyUnits(categories.FACTORY)[1] })
    return 'done'
end

function Does.intact()
    KillAll(ArmyBrains[Players[2]]:GetListOfUnits(categories.FACTORY * categories.STRUCTURE, false))
    return 'failed'
end

function Does.raid()
    KillAll(EnemyUnits(categories.MASSEXTRACTION))
    return 'done'
end

function Does.hunters()
    local engineers = EnemyUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND)
    if not engineers[2] then
        Enemies.Place(Enemies.Active()[1], 'engineer', Enemies.Active()[1].At, 'builds')
        WaitSeconds(2)
        engineers = EnemyUnits(categories.ENGINEER * categories.MOBILE - categories.COMMAND)
    end
    KillAll(engineers)
    return 'done'
end

function Does.frugal()
    local units = New(Players[1], 'uel0201', nil, nil, 15)
    WaitSeconds(2)
    KillAll(units)
    WaitSeconds(2)
    Check('fifteen are allowed', not Sector.State().BonusState)
    units = New(Players[1], 'uel0201')
    WaitSeconds(2)
    KillAll(units)
    return 'failed'
end

function Does.hands_on(fight)
    local commander = Commander.UnitOf(Players[1])
    local at = commander:GetPosition()
    for _ = 1, 11 do
        local enemy = Enemies.Place(Enemies.Active()[1], 'scout', { at[1] + 8, at[3] }, true)
        for _ = 1, 100 do
            if enemy.Dead then
                break
            end
            WaitSeconds(0.1)
        end
    end
    WaitSeconds(1)
    Check('it counts ' .. fight.Aside.Kills, fight.Aside.Kills <= 11)
    return 'done'
end

function Does.salvage(fight)
    for _, army in ipairs(Players) do
        local x, z = ArmyBrains[army]:GetArmyStartPos()
        local wrecks = New(army, 'uel0303', x, z + 12, 3)
        WaitSeconds(1)
        KillAll(wrecks)
        WaitSeconds(4)
        for _, prop in ipairs(GetReclaimablesInRect(x - 20, z - 8, x + 20, z + 32) or {}) do
            if prop.IsWreckage then
                IssueReclaim({ Commander.UnitOf(army) }, prop)
            end
        end
    end
    for _ = 1, 90 do
        if Sector.State().BonusState then
            break
        end
        WaitSeconds(1)
    end
    return 'done'
end

function Does.summit(fight)
    local middle = Places.Middle(fight.Here)
    Warp(Commander.UnitOf(Players[2]), { middle[1], GetSurfaceHeight(middle[1], middle[2]), middle[2] })
    WaitSeconds(10)
    Check('it takes a while', not Sector.State().BonusState)
    WaitSeconds(12)
    return 'done'
end

function Does.supplies(fight)
    Check('there is a pod', fight.Aside.Pod and not IsDestroyed(fight.Aside.Pod))
    local before = ArmyBrains[Players[2]]:GetEconomyStored('MASS')
    New(Players[1], 'uel0101', fight.Aside.PodAt[1], fight.Aside.PodAt[2] + 3)
    WaitSeconds(2)
    Check('everyone gets something out of it', ArmyBrains[Players[2]]:GetEconomyStored('MASS') > before + 30 or before > 500)
    return 'done'
end

function Does.host(_, bonus)
    New(Players[1], 'uel0201', nil, nil, bonus.count[Act])
    WaitSeconds(2)
    Check('one of them is not enough', not Sector.State().BonusState)
    New(Players[2], 'uel0201', nil, nil, bonus.count[Act])
    return 'done'
end

function Does.secure()
    WaitSeconds(2)
    KillAll({ ArmyBrains[Players[2]]:GetListOfUnits(categories.MASSEXTRACTION, false)[1] })
    return 'failed'
end

function Does.sealed(fight)
    fight.Convoy.Escaped = 1
    return 'failed'
end

ForkThread(function()
    Muster()
    WaitSeconds(3)
    -- One that repairs a commander would get in the way.
    for _, army in ipairs(Players) do
        Relics.Reset(army)
    end
    Civilians.StartRun('none')
    for _, bonus in ipairs(Data.Bonuses) do
        local fight = GoTo(bonus)
        Sector.SetBonus(bonus)
        WaitSeconds(2)
        Check(bonus.id .. ' begins', not fight.BonusState and string.find(Sector.Describe().Bonus, bonus.text, 1, true) ~= nil)
        LOG('Requiem test: ' .. Sector.Describe().Bonus)
        local expected = Does[bonus.id](fight, bonus)
        WaitSeconds(3)
        Check(bonus.id .. ' is ' .. expected, fight.BonusState == expected and Sector.BonusDone() == (expected == 'done'))
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
