-- Plays every fight of an act to its end the way a fight would: the clock runs out, what the goal is
-- about dies, or the middle is held. Then the two ways it goes wrong. tests/engine.py starts it for
-- two players and reads the log.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Factions = import('/mods/requiem/data/enemies.lua').Factions
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

local Act = Run.State().Act
local Players = Run.Players()
local Army = Players[1]
-- The boss of this act in a longer run, and the one it has as a run's last act.
local Last = Data.Bosses[table.getn(Data.Bosses)]
local Boss = Act < table.getn(Data.Bosses) and Data.Bosses[Act] or nil
local Failed = 0

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function Phase()
    return Run.State().Phase
end

local function KillEnemies(category)
    for _, opponent in ipairs(Enemies.Active()) do
        for _, enemy in ipairs(opponent.Alive) do
            if not enemy.Unit.Dead and EntityCategoryContains(category, enemy.Unit) then
                enemy.Unit:Kill()
            end
        end
    end
end

--- Goes to a fight: the route is changed so that the fight is on it.
local function GoTo(fight)
    local boss = fight == Boss or fight == Last
    local stop = boss and 5 or 2
    local kinds = { fight = 2, elite = 1 }
    local place = boss and 1 or kinds.fight
    for _, elite in ipairs(Data.Elites) do
        place = fight == elite and kinds.elite or place
    end
    local rolled = { { 'landing' }, { 'pack', 'landing' }, { 'pack', 'landing' }, {}, { Last.id } }
    rolled[stop][place] = fight.id
    Route.Unpack(Act, { Stop = 1, Place = 1, Rolled = rolled, Order = { 1, 2, 3, 4 } })
    Screens.CloseAll()
    Run.GoTo(stop, place)
    WaitSeconds(5)
    Check(fight.id .. ' is being fought', Phase() == 'sector' and Sector.State().Data == fight)
end

local Finish = {}

function Finish.hold(fight)
    Sector.Skip(fight.time - 10)
    WaitSeconds(2)
    Check('holding out takes the whole time', Phase() == 'sector')
    WaitSeconds(6)
end

function Finish.destroy()
    KillEnemies(categories.STRUCTURE - categories.FACTORY)
    WaitSeconds(2)
    Check('only the factories count', Phase() == 'sector')
    KillEnemies(categories.FACTORY)
end

function Finish.hunt()
    KillEnemies(categories.MOBILE - categories.COMMAND - categories.SUBCOMMANDER)
    WaitSeconds(2)
    Check('only the target counts', Phase() == 'sector')
    local commander = Commander.UnitOf(Army)
    local target = Sector.State().Units[1]
    Warp(commander, target:GetPosition())
    KillEnemies(categories.COMMAND + categories.SUBCOMMANDER)
    WaitSeconds(3)
    Check("the target's explosion spares whoever killed it", Commander.IsAlive(Army))
end

function Finish.protect(fight)
    Check('there is a gate', table.getn(Sector.State().Units) == 1)
    Sector.Skip(fight.time - 3)
end

function Finish.seize(fight)
    local middle = Places.Middle(Sector.State().Here)
    local tank = ArmyBrains[Army]:CreateUnitNearSpot('uel0201', middle[1], middle[2])
    tank:SetCanTakeDamage(false)
    WaitSeconds(3)
    local held = Sector.State().Held
    Check('the middle is being held', held > 0)
    local enemy = Enemies.Place(Enemies.Active()[1], 'tank', middle, true)
    WaitSeconds(1)
    held = Sector.State().Held
    WaitSeconds(3)
    Check('not with the enemy in it', enemy.Dead or Sector.State().Held == held)
    if not enemy.Dead then
        enemy:Kill()
    end
    WaitSeconds(2)
    Sector.State().Held = fight.time - 1
end

--- What relics do to a unit, which only the game can show.
local function CheckRelics()
    for _, relic in ipairs({ 'plating', 'hot_barrels', 'long_sights' }) do
        Relics.Give(Army, relic)
    end
    local x, z = ArmyBrains[Army]:GetArmyStartPos()
    local tank = ArmyBrains[Army]:CreateUnitNearSpot('uel0201', x, z)
    local turret = ArmyBrains[Army]:CreateUnitNearSpot('ueb2101', x, z)
    WaitSeconds(3)
    local gun, barrel = tank:GetWeapon(1), turret:GetWeapon(1)
    Check('plating', tank:GetMaxHealth() == tank.Blueprint.Defense.MaxHealth * 1.25)
    Check('hot barrels', math.abs(gun:GetDamageTable().DamageAmount - gun.Blueprint.Damage * 1.15) < 0.01)
    Check('long sights', math.abs(barrel:GetMaxRadius() - barrel.Blueprint.MaxRadius * 1.25) < 0.01)
end

--- The mod's own faction as the enemy, and each of its units.
local function CheckReclaimed()
    Enemies.FightOnly(table.getn(Factions))
    GoTo(Data.Fights[1])
    Enemies.FightOnly(nil)
    local opponent = Enemies.Active()[1]
    Check('the enemy is The Reclaimed', Factions[opponent.Faction] == 'The Reclaimed')
    local units = {}
    for _, id in ipairs({ 'rcl0101', 'rcl0103', 'rcl0104', 'rcl0105', 'rcl0106', 'rcl0201', 'rca0101', 'rca0102', 'rca0103', 'rca0105', 'rca0107',
        'rcl0111', 'rcl0202', 'rcl0205', 'rcl0208', 'rcl0209', 'rca0104', 'rca0202', 'rca0203', 'rca0204' }) do
        local unit = opponent.Brain:CreateUnitNearSpot(id, opponent.At[1], opponent.At[2])
        Check(id .. ' arrives', unit and unit:GetHealth() == unit.Blueprint.Defense.MaxHealth)
        table.insert(units, unit)
    end
    WaitSeconds(1)
    local from = {}
    for i, unit in ipairs(units) do
        from[i] = unit:GetPosition()
        from[i] = { from[i][1], from[i][3] }
    end
    Sector.SendWaves()
    IssueAggressiveMove(units, Commander.UnitOf(Army):GetPosition())
    WaitSeconds(8)
    for i, unit in ipairs(units) do
        local at = not unit.Dead and unit:GetPosition()
        Check(unit.UnitId .. ' goes where it is sent', at and VDist2(at[1], at[3], from[i][1], from[i][2]) > 4)
    end
    -- What they've dropped would still burn when a later fight starts in the same place.
    for _, unit in ipairs(units) do
        if not unit.Dead then
            unit:Destroy()
        end
    end

    -- Its base, and the buildings a player will have one day. The naval ones need water.
    local first = opponent.Brain:CreateUnitNearSpot('rcb0101', opponent.At[1], opponent.At[2])
    Check('a support factory needs an HQ', not first:CanBuild('zcb9501'))
    for _, id in ipairs({ 'rcb0101', 'rcb0102', 'rcb0201', 'rcb0202', 'zcb9501', 'zcb9502', 'rcb1101', 'rcb1105', 'rcb1106', 'rcb2101', 'rcb2104', 'rcb3101', 'rcb5101' }) do
        local building = opponent.Brain:CreateUnitNearSpot(id, opponent.At[1], opponent.At[2])
        Check(id .. ' stands', building and building:GetHealth() == building.Blueprint.Defense.MaxHealth)
    end
    Check('they build in their own factories', table.getn(opponent.Brain:GetListOfUnits(categories.RECLAIMED * categories.FACTORY, false)) > 1)

    -- Both T1 factories turn into their HQs, and with those standing into support factories. Fast, or it
    -- would take minutes.
    for _, upgrade in ipairs({ { 'rcb0101', 'rcb0201' }, { 'rcb0102', 'rcb0202' }, { 'rcb0101', 'zcb9501' }, { 'rcb0102', 'zcb9502' } }) do
        local old, new = upgrade[1], upgrade[2]
        local factory = opponent.Brain:CreateUnitNearSpot(old, opponent.At[1], opponent.At[2])
        opponent.Brain:GiveStorage('MASS', 5000)
        opponent.Brain:GiveStorage('ENERGY', 50000)
        opponent.Brain:GiveResource('MASS', 5000)
        opponent.Brain:GiveResource('ENERGY', 50000)
        local before = opponent.Brain:GetCurrentUnits(categories[new])
        factory:SetBuildRate(1000)
        IssueUpgrade({ factory }, new)
        WaitSeconds(5)
        Check(old .. ' upgrades to ' .. new, factory:BeenDestroyed() and opponent.Brain:GetCurrentUnits(categories[new]) == before + 1)
    end

    -- Their commander is a boss like the others.
    Enemies.FightOnly(table.getn(Factions))
    GoTo(Boss or Last)
    Enemies.FightOnly(nil)
    local boss = Sector.State().Units[1]
    Check('their commander is the boss, with its gun', boss and boss.UnitId == 'rcl0001' and boss:HasEnhancement('Overbore'))
end

--- Whether a player's next commander arrives with the gun relic's upgrade. The elites before this may
--- have given them first-stage RAS too.
local function StartsWithGun(army)
    local gun = Relics.Find('gun').item[Commander.UnitIdOf(army)]
    for _, upgrade in ipairs(Commander.StartingUpgrades(army)) do
        if upgrade == gun then
            return true
        end
    end
    return false
end

--- The second player's commander dies and the first one's wins, on every difficulty.
local function CheckDeaths()
    local army = Players[2]
    local before = Run.State().Difficulty
    for _, expected in ipairs({ { 'easy', 100, true }, { 'normal', 50, true }, { 'hard', 50, false } }) do
        Run.State().Difficulty = expected[1]
        Wallet.Set(army, 100)
        Relics.Give(army, 'gun')
        GoTo(Data.Fights[1])
        WaitSeconds(2)
        Check('it arrives with its gun', StartsWithGun(army))
        Commander.UnitOf(army):Kill()
        WaitSeconds(2)
        Check('the run knows who fell', Commander.HasFallen(army) and not Commander.HasFallen(Army))
        Run.EndSector('won')
        WaitSeconds(1)
        local screen = Screens.Describe(army)
        Check(expected[1] .. ': the player is told', screen and table.getn(screen.Choices) == 1)
        Check(expected[1] .. ': coins', Wallet.Of(army) == expected[2])
        Check(expected[1] .. ': relic', Relics.Has(army, 'gun') == expected[3])
        Check(expected[1] .. ': the other is paid and rewarded', Screens.Describe(Army).Title == 'Choose a technology')
    end
    Run.State().Difficulty = before
    GoTo(Data.Fights[1])
    WaitSeconds(2)
    Check('a new commander arrived, without what was lost', Commander.IsAlive(army) and not StartsWithGun(army))
end

--- What's asked before the first fight: the first of everything.
local function Muster()
    while Phase() ~= 'sector' do
        for _, army in ipairs(Players) do
            local screen = Screens.Describe(army)
            if screen then
                Screens.Pick(army, screen.Number, 1)
            end
        end
        WaitSeconds(0.5)
    end
end

ForkThread(function()
    Muster()
    WaitSeconds(4)
    CheckRelics()
    CheckReclaimed()
    for _, list in ipairs({ Data.Fights, Data.Elites, { Boss or Last }, { Last } }) do
        for _, fight in ipairs(list) do
            GoTo(fight)
            for _, army in ipairs(Players) do
                -- The explosions aren't what's tested, except the target's.
                Commander.UnitOf(army):SetCanTakeDamage(fight.goal == 'hunt')
            end
            Finish[fight.goal](fight)
            WaitSeconds(4)
            Check(fight.id .. ' is won', Phase() == 'stop' and Screens.Describe(Army) ~= nil)
        end
    end

    for _, fight in ipairs(Data.Fights) do
        if fight.goal == 'protect' then
            GoTo(fight)
            Sector.State().Units[1]:Kill()
            WaitSeconds(3)
            Check('without the gate the run goes on, without a reward', Phase() == 'route' and Screens.Describe(Army).Map)
            GoTo(fight)
            WaitSeconds(2)
        end
    end
    CheckDeaths()
    for number, army in ipairs(Players) do
        Check('the run goes on while somebody lives', Phase() == 'sector')
        Commander.UnitOf(army):Kill()
        WaitSeconds(3)
    end
    Check('it is lost when nobody does', Phase() == 'lost')
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
