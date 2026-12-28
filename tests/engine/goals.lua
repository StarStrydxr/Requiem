-- Plays every fight of an act to its end the way a fight would: the clock runs out, what the goal is
-- about dies, or the middle is held. Then the two ways it goes wrong. tests/engine.py starts it for
-- two players and reads the log.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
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
local Boss = Data.Bosses[Act]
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
    local stop = fight == Boss and 5 or 2
    local kinds = { fight = 2, elite = 1 }
    local place = fight == Boss and 1 or kinds.fight
    for _, elite in ipairs(Data.Elites) do
        place = fight == elite and kinds.elite or place
    end
    local rolled = { { 'landing' }, { 'pack', 'landing' }, { 'pack', 'landing' }, {}, { Boss.id } }
    rolled[stop][place] = fight.id
    Route.Unpack(Act, { Stop = 1, Place = 1, Rolled = rolled })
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
    local middle = Places.Middle(Sector.State().Sector)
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
        Check(expected[1] .. ': the player is told', screen and screen.Title == 'Your commander fell')
        Check(expected[1] .. ': RQ', Wallet.Of(army) == expected[2])
        Check(expected[1] .. ': relic', Relics.Has(army, 'gun') == expected[3])
        Check(expected[1] .. ': the other is paid and rewarded', Screens.Describe(Army).Title == 'Choose a technology')
    end
    Run.State().Difficulty = before
    GoTo(Data.Fights[1])
    WaitSeconds(2)
    Check('a new commander arrived, without what was lost', Commander.IsAlive(army) and not StartsWithGun(army))
end

ForkThread(function()
    WaitSeconds(4)
    CheckRelics()
    for _, list in ipairs({ Data.Fights, Data.Elites, { Boss } }) do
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
