-- Plays every fight of an act to its end the way a fight would: the clock runs out, what the goal is
-- about dies, or the middle is held. Then settlements, what comes by air, and the two ways a fight goes wrong. tests/engine.py starts it for
-- two players and reads the log.

local Airlift = import('/mods/requiem/modules/sim/Airlift.lua')
local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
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
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')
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
    Route.Unpack(Act, { Stop = 1, Place = 1, Rolled = rolled }, Places.PartsFor(table.getn(Run.Players())))
    Screens.CloseAll()
    Run.GoTo(stop, place)
    WaitSeconds(5)
    Check(fight.id .. ' is being fought', Phase() == 'sector' and Sector.State().Data == fight)
end

local Finish = {}

function Finish.hold()
    Sector.Skip(Sector.State().Time - 10)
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

function Finish.protect()
    Check('there is a gate', table.getn(Sector.State().Units) == 1)
    Sector.Skip(Sector.State().Time - 3)
end

function Finish.seize()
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
    Sector.State().Held = Sector.State().Time - 1
end

--- A unit of the first player's that nothing can hurt.
local function Sturdy(id, at)
    local unit = ArmyBrains[Army]:CreateUnitNearSpot(id, at[1], at[2])
    unit:SetCanTakeDamage(false)
    return unit
end

local function MoveTo(unit, at)
    Warp(unit, { at[1], GetSurfaceHeight(at[1], at[2]), at[2] })
end

function Finish.convoy()
    local fight = Sector.State()
    local convoy, data = fight.Convoy, fight.Data
    local way = 0
    for i, at in ipairs({ convoy.Way[1], convoy.Way[2] }) do
        local from = i == 1 and convoy.From or convoy.Way[1]
        way = way + VDist2(from[1], from[2], at[1], at[2])
    end
    Check('a road of ' .. math.floor(way), way > 100)
    fight.NextWave = 100000
    Sector.Skip(data.first - fight.Seconds - 1)
    WaitSeconds(3)
    local truck = convoy.Trucks[1]
    Check(table.getn(convoy.Trucks) .. ' trucks set out', table.getn(convoy.Trucks) == convoy.Each and not truck.Dead)
    local from = truck:GetPosition()
    from = { from[1], from[3] }
    WaitSeconds(8)
    local at = truck:GetPosition()
    Check('they are on their way', VDist2(at[1], at[3], from[1], from[2]) > 8)
    MoveTo(truck, convoy.Way[2])
    WaitSeconds(3)
    Check('one got away', convoy.Escaped == 1)
    for number = 1, data.convoys do
        Sector.Skip(math.max(0, data.first + (number - 1) * data.every - fight.Seconds))
        WaitSeconds(2)
        for _, one in ipairs(convoy.Trucks) do
            if not one.Dead and Phase() == 'sector' then
                one:Kill()
            end
        end
        WaitSeconds(2)
    end
end

function Finish.capture()
    local fight = Sector.State()
    local archive = fight.Units[1]
    local at = archive:GetPosition()
    KillEnemies(categories.ALLUNITS - categories.FACTORY)
    fight.NextWave = 100000
    local engineer = Sturdy('uel0105', { at[1], at[3] + 6 })
    IssueCapture({ engineer }, archive)
    for _ = 1, 60 do
        if fight.Captured then
            break
        end
        WaitSeconds(1)
    end
    Check('an engineer captures the archive', fight.Captured and fight.Captured.Army == Army)
    Check('and the enemy wants it back', fight.NextWave < 100000)
    WaitSeconds(2)
    Check('the clock runs', fight.Held > 0 and Phase() == 'sector')
    fight.Held = fight.Time - 1
end

function Finish.escort()
    local fight = Sector.State()
    local carrier = fight.Units[1]
    fight.NextWave, fight.Help = 100000, nil
    KillEnemies(categories.MOBILE)
    WaitSeconds(3)
    local start = carrier:GetPosition()
    start = { start[1], start[3] }
    WaitSeconds(3)
    local at = carrier:GetPosition()
    Check('it stays without anybody', fight.Alone and VDist2(at[1], at[3], start[1], start[2]) < 1)
    local tank = Sturdy('uel0201', { at[1] + 4, at[3] })
    WaitSeconds(6)
    at = carrier:GetPosition()
    Check('and goes with somebody', VDist2(at[1], at[3], start[1], start[2]) > 3)
    local enemy = Enemies.Place(Enemies.Active()[1], 'tank', { at[1] + 6, at[3] }, true)
    enemy:SetCanTakeDamage(false)
    WaitSeconds(2)
    at = carrier:GetPosition()
    local x, z = at[1], at[3]
    WaitSeconds(4)
    at = carrier:GetPosition()
    Check('but not with an enemy near', VDist2(at[1], at[3], x, z) < 1.5)
    enemy:Destroy()
    local began = fight.Seconds
    for _ = 1, 300 do
        if Phase() ~= 'sector' then
            break
        end
        at = carrier:GetPosition()
        MoveTo(tank, { at[1] + 4, at[3] })
        -- M28 sends some whenever it likes.
        KillEnemies(categories.MOBILE)
        WaitSeconds(1)
    end
    Check('it arrives after ' .. fight.Seconds - began .. ' seconds and ' .. math.floor(fight.Length), Phase() ~= 'sector')
end

function Finish.domination()
    local fight = Sector.State()
    KillEnemies(categories.ALLUNITS - categories.FACTORY)
    fight.NextWave = 100000
    WaitSeconds(1)
    local held = fight.Held
    for _, hill in ipairs(fight.Hills) do
        Sturdy('uel0201', hill.At)
    end
    WaitSeconds(4)
    Check('three places give three points a second', fight.Held >= held + 6 and fight.Hills[3].Held)
    fight.Held = fight.Time - 1
end

function Finish.beacons()
    local fight = Sector.State()
    Check('three beacons', fight.Total == 3)
    fight.Units[1]:Kill()
    WaitSeconds(2)
    Check('one is not enough', Phase() == 'sector')
    for _, beacon in ipairs(fight.Units) do
        if not beacon.Dead then
            beacon:Kill()
        end
    end
end

function Finish.repair()
    local fight = Sector.State()
    local gate = fight.Units[1]
    KillEnemies(categories.ALLUNITS - categories.FACTORY)
    fight.NextWave = 100000
    WaitSeconds(1)
    local health = gate:GetHealth()
    WaitSeconds(3)
    Check('nobody repairs it', gate:GetHealth() == health and health < gate:GetMaxHealth() * 0.41)
    local at = gate:GetPosition()
    for i = 1, 5 do
        Sturdy('uel0105', { at[1] - 14 + 4 * i, at[3] + 10 })
    end
    WaitSeconds(5)
    Check('engineers beside it do: ' .. math.floor(gate:GetHealth() - health), gate:GetHealth() > health + gate:GetMaxHealth() * 0.01)
    gate:SetHealth(gate, gate:GetMaxHealth() * 0.99)
end

--- What relics do to a unit, which only the game can show.
local function CheckRelics()
    -- Without the one it chose.
    Relics.Reset(Army)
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

    -- Its base, and the buildings a player will have one day. The naval ones need water. The opponent has HQs of its own
    -- from act 2 on.
    KillEnemies(categories.FACTORY * categories.TECH2 + categories.FACTORY * categories.TECH3)
    WaitSeconds(6)
    -- Extractors go on the nearest deposit that's free: the base has its own.
    local function PutUp(id)
        local extractor = id == 'rcb1103' or id == 'rcb1202'
        return opponent.Brain[extractor and 'CreateResourceBuildingNearest' or 'CreateUnitNearSpot'](opponent.Brain, id, opponent.At[1], opponent.At[2])
    end
    local first = PutUp('rcb0101')
    Check('a support factory needs an HQ', not first:CanBuild('zcb9501'))
    for _, id in ipairs({ 'rcb0101', 'rcb0102', 'rcb0201', 'rcb0202', 'zcb9501', 'zcb9502', 'rcb1101', 'rcb1105', 'rcb1106', 'rcb2101', 'rcb2104', 'rcb3101', 'rcb5101',
        'rcb0104', 'rcb1104', 'rcb1201', 'rcb1202', 'rcb2108', 'rcb2204', 'rcb2301', 'rcb2303', 'rcb3201', 'rcb4201', 'rcb4202', 'rcb4203', 'rcb5202' }) do
        local building = PutUp(id)
        Check(id .. ' stands', building and building:GetHealth() == building.Blueprint.Defense.MaxHealth)
    end
    Check('they build in their own factories', table.getn(opponent.Brain:GetListOfUnits(categories.RECLAIMED * categories.FACTORY, false)) > 1)

    -- Both T1 factories turn into their HQs, and with those standing into support factories, and T1 buildings
    -- into the T2 ones that come up round them. Fast, or it would take minutes.
    for _, upgrade in ipairs({ { 'rcb0101', 'rcb0201' }, { 'rcb0102', 'rcb0202' }, { 'rcb0101', 'zcb9501' }, { 'rcb0102', 'zcb9502' },
        { 'rcb1103', 'rcb1202' }, { 'rcb3101', 'rcb3201' } }) do
        local old, new = upgrade[1], upgrade[2]
        local factory = PutUp(old)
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

--- Waits until everybody who came by air is on the ground.
local function WaitForLanding(army)
    for second = 1, 90 do
        if Airlift.CountAboard(army) == 0 then
            return second
        end
        WaitSeconds(1)
    end
end

--- What the enemy calls in when it takes too long, and what a relic does for a player.
local function CheckAirlifts()
    GoTo(Data.Fights[2])
    for _, army in ipairs(Players) do
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    Sector.State().NextWave = 10000
    Sector.State().Seconds = Sector.State().Help
    WaitSeconds(2)
    -- One of them may have sent only aircraft.
    local opponent, aboard = nil, 0
    for _, one in ipairs(Enemies.Active()) do
        if Airlift.CountAboard(one.Army) > aboard then
            opponent, aboard = one, Airlift.CountAboard(one.Army)
        end
    end
    local before = table.getn(opponent.Alive)
    Check(aboard .. ' reinforcements are on their way', aboard > 0 and Sector.State().Helped == 1)
    Check('and more will come', Sector.State().Help > Sector.State().Seconds and Sector.Describe().Help ~= nil)
    Check('they landed', WaitForLanding(opponent.Army))
    WaitSeconds(3)
    Check('and fight with the others', table.getn(opponent.Alive) > before)
    WaitSeconds(12)

    for _, level in ipairs({ { 'TECH2', 6 }, { 'TECH3', 3 } }) do
        if level[1] == 'TECH3' then
            Relics.Improve(Army, 'airlift')
        else
            Relics.Give(Army, 'airlift')
        end
        GoTo(Data.Fights[2])
        Commander.UnitOf(Army):SetCanTakeDamage(false)
        local x, z = ArmyBrains[Army]:GetArmyStartPos()
        opponent = Enemies.Active()[1]
        local at = { x + (opponent.At[1] - x) * 0.25, 0, z + (opponent.At[2] - z) * 0.25 }
        Check('the first airlift takes a while', not Run.CallAirlift(Army, at) and Relics.AirliftOf(Army) > 0)
        Check('a place that is none is refused', not Run.CallAirlift(Army, { 'x', 0, 1 }) and not Run.CallAirlift(Army, nil))
        while Relics.AirliftOf(Army) > 0 do
            WaitSeconds(1)
        end
        -- Nobody to shoot them down on the way.
        KillEnemies(categories.ALLUNITS - categories.FACTORY)
        Sector.State().NextWave = Sector.State().Seconds + 60
        local mobile = categories[level[1]] * categories.MOBILE * categories.LAND - categories.COMMAND
        local had = ArmyBrains[Army]:GetCurrentUnits(mobile)
        Check('now it comes', Run.CallAirlift(Army, at) and not Run.CallAirlift(Army, at))
        Check('with everybody', ArmyBrains[Army]:GetCurrentUnits(mobile) == had + level[2] and Airlift.CountAboard(Army) == level[2])
        local seconds = WaitForLanding(Army)
        Check('and sets them down after ' .. tostring(seconds) .. ' seconds', seconds)
        local near = ArmyBrains[Army]:GetNumUnitsAroundPoint(mobile, { at[1], GetSurfaceHeight(at[1], at[3]), at[3] }, 25, 'Ally')
        Check(near .. ' ' .. level[1] .. ' units are where they were sent', near >= 1)
        WaitSeconds(20)
        Check('the transport is gone', ArmyBrains[Army]:GetCurrentUnits(categories.TRANSPORTATION) == 0)
    end
end

--- The enemy's base, its outposts, and what its engineers add to them.
local function CheckStrongholds()
    -- Not every place has room for more of them.
    for _ = 1, 8 do
        GoTo(Data.Fights[2])
        if Strongholds.RoomOf(Enemies.Active()[1]) > 0 then
            break
        end
    end
    for _, army in ipairs(Players) do
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    Sector.State().NextWave = 10000
    local opponent = Enemies.Active()[1]
    local had, begun = Strongholds.OutpostsOf(opponent), Sector.State().Seconds
    Check('a base with ' .. table.getn(opponent.Alive) .. ' units and buildings, and ' .. had .. ' outposts', table.getn(opponent.Alive) > 20 and had >= 1)
    for _, enemy in ipairs(opponent.Alive) do
        enemy.Unit:SetCanTakeDamage(false)
    end
    for _ = 1, 200 do
        if Strongholds.OutpostsOf(opponent) > had then
            break
        end
        WaitSeconds(1)
    end
    Check('one more after ' .. Sector.State().Seconds - begun .. ' seconds', Strongholds.OutpostsOf(opponent) > had)
    -- Losing it makes the waves smaller again.
    local strong = Strongholds.StrengthOf(opponent)
    KillEnemies(categories.ENGINEER)
    KillEnemies(categories.MASSEXTRACTION)
    WaitSeconds(2)
    Check('a raid shows', Strongholds.OutpostsOf(opponent) == 0 and strong > 1 and Strongholds.StrengthOf(opponent) == 1)
end

--- Both kinds of settlement, and every bonus goal about them.
local function CheckSettlements()
    for _, kind in ipairs({ 'neutral', 'hostile' }) do
        for number, bonus in ipairs(Data.Settlements[kind]) do
            Civilians.Force(kind)
            GoTo(Data.Fights[2])
            for _, army in ipairs(Players) do
                Commander.UnitOf(army):SetCanTakeDamage(false)
            end
            local standing, total = Civilians.Count()
            Check('a ' .. kind .. ' settlement of ' .. total, Civilians.KindHere() == kind and standing == total and total >= 3)
            local buildings = {}
            for _, brain in ipairs(ArmyBrains) do
                for _, unit in ipairs(brain:GetListOfUnits(categories.CIVILIAN, false)) do
                    table.insert(buildings, unit)
                end
            end
            Check('of civilian buildings', table.getn(buildings) == total)
            Check('that belong to the right side', IsEnemy(Army, buildings[1].Army) == (kind == 'hostile') and not IsAlly(Army, buildings[1].Army))
            -- The one of them that's looked at here.
            Sector.State().Bonus, Sector.State().BonusState = bonus, nil
            if bonus.id == 'claim' then
                -- Really captured, which takes an engineer a while.
                local at = buildings[1]:GetPosition()
                local engineer = ArmyBrains[Army]:CreateUnitNearSpot('uel0105', at[1], at[3] + 5)
                engineer:SetCanTakeDamage(false)
                IssueCapture({ engineer }, buildings[1])
                for _ = 1, 60 do
                    if Sector.State().BonusState then
                        break
                    end
                    WaitSeconds(1)
                end
            elseif bonus.id == 'raze' then
                for _, unit in ipairs(buildings) do
                    unit:Kill()
                end
            end
            WaitSeconds(3)
            if bonus.id == 'claim' then
                Check('the captured building stays', ArmyBrains[Army]:GetCurrentUnits(categories.CIVILIAN) == 1)
            end
            if bonus.id ~= 'shelter' then
                Check(bonus.id .. ' is done', Sector.State().BonusState == 'done')
            else
                Check('it can still be sheltered', not Sector.State().BonusState and Sector.BonusDone())
                for i = 1, math.floor(total / 2) + 1 do
                    buildings[i]:Kill()
                end
                WaitSeconds(3)
                Check('until too much of it is gone', Sector.State().BonusState == 'failed' and not Sector.BonusDone())
            end
        end
    end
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
    -- With M28 as the enemy, it builds what it likes, and may not have most of these.
    local commanded = Enemies.Active()[1].Commanded
    if commanded then
        LOG('Requiem test: M28 commands the enemy')
    else
        CheckReclaimed()
    end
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
    if not commanded then
        CheckStrongholds()
    end
    CheckAirlifts()
    CheckSettlements()
    CheckDeaths()
    for number, army in ipairs(Players) do
        Check('the run goes on while somebody lives', Phase() == 'sector')
        Commander.UnitOf(army):Kill()
        WaitSeconds(3)
    end
    Check('it is lost when nobody does', Phase() == 'lost')
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
