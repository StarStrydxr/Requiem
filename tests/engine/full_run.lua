-- Goes through a whole act in the real engine, without fighting: it wins every fight with the debug
-- commands, picks something on every screen, votes, trades, and gates on. All players do the same, and bots
-- play for themselves. tests/engine.py starts it, for every act and faction, for eight players, and with bots,
-- and reads the log.
--
-- Acts 4 and 5 are as long as an act can be, in a run of five.
--
-- Debugging is on, so the mod itself checks each commander and base after every gate (Debug.lua).

local Atlas = import('/mods/requiem/modules/sim/Atlas.lua')
local Bots = import('/mods/requiem/modules/sim/Bots.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Debug = import('/mods/requiem/modules/sim/Debug.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Maps = import('/mods/requiem/data/maps.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Save = import('/mods/requiem/modules/sim/Save.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- Which place to vote for at each stop, or the first that can be reached. Between them the factions see
-- every kind of place.
local Paths = { { 1, 1, 1 }, { 2, 2, 2 }, { 3, 3, 2 }, { 2, 3, 2 } }

if Run.State().Act > 3 then
    -- What the lobby would have said. The run hasn't begun yet, so it can start over.
    ScenarioInfo.Options.RequiemLength = '9'
    ScenarioInfo.Options.RequiemActs = '5'
    Run.Start(ScenarioInfo.requiem)
end

local Players = Run.Players()
local Army = Players[1]

-- The players who are people, or play them here.
local People = {}
for _, army in ipairs(Players) do
    if not Bots.IsBot(ArmyBrains[army]) then
        table.insert(People, army)
    end
end

-- In a run together they vote on the next map too.
if Players[2] then
    Atlas.SetWay('choose')
end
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

--- Spoils everything a gate has to put right.
local function Spoil(army)
    local unit = Commander.UnitOf(army)
    unit:CreateEnhancement(unit.UnitId == 'uel0001' and 'Shield' or 'Teleporter')
    unit:SetHealth(unit, 1000)
    unit:AddVetExperience(3000, true)
end

--- Whether everyone's defences are on the side that the enemy is on.
local function CheckBase(army, number)
    local at, enemy = Places.OfPlayer(Route.PartHere(), number), Places.OfOpponent(Route.PartHere(), number)
    local defences = ArmyBrains[army]:GetListOfUnits(categories.STRUCTURE * categories.DEFENSE * categories.DIRECTFIRE, false)
    local ahead = 0
    for _, defence in ipairs(defences) do
        local there = defence:GetPosition()
        if VDist2(there[1], there[3], enemy[1], enemy[2]) < VDist2(at[1], at[2], enemy[1], enemy[2]) - 15 then
            ahead = ahead + 1
        end
    end
    local walls = ArmyBrains[army]:GetCurrentUnits(categories.WALL)
    Check(table.getn(defences) .. ' point defences and ' .. walls .. ' walls of army ' .. army .. ' are in front', ahead == table.getn(defences) and walls >= math.min(2, table.getn(defences)))
end

--- Bots do something with what they have.
local function CheckBots()
    local before = {}
    for _, army in ipairs(Players) do
        before[army] = ArmyBrains[army]:GetCurrentUnits(categories.ALLUNITS)
        Commander.UnitOf(army):SetCanTakeDamage(false)
    end
    WaitSeconds(75)
    for _, army in ipairs(Players) do
        if Bots.IsBot(ArmyBrains[army]) then
            local brain = ArmyBrains[army]
            local units = brain:GetCurrentUnits(categories.ALLUNITS)
            Check('bot ' .. army .. ' went from ' .. before[army] .. ' to ' .. units .. ' units', units > before[army])
            Check('and builds an army', brain:GetCurrentUnits(categories.MOBILE * categories.LAND - categories.ENGINEER - categories.COMMAND) > 0)
            Check('and has a relic and a technology', Relics.OwnedBy(army)[2] ~= nil and Tech.OwnedBy(army)[1] ~= nil)
        end
        Commander.UnitOf(army):SetCanTakeDamage(true)
    end
end

local function PlayFight(fights)
    local stop = Route.Where()
    WaitSeconds(6)
    Check('the fight at stop ' .. stop .. ' is being played', Phase() == 'sector' and Sector.State().Data == Route.FightHere())
    Check('there is an opponent for every player', table.getn(Enemies.Active()) == table.getn(Players) and Enemies.CountFighting() == table.getn(Players))
    if fights == 1 and table.getn(People) < table.getn(Players) then
        CheckBots()
    end
    for number, army in ipairs(Players) do
        CheckBase(army, number)
        local levels = Commander.UnitOf(army).VetLevel
        Check('veterancy of army ' .. army .. ' carried over', fights == 1 and (levels == 0 or Bots.IsBot(ArmyBrains[army])) or fights > 1 and levels > 0)
        Spoil(army)
        if fights == 1 then
            Debug.Do(army, 'relic', 'gun')
            Debug.Do(army, 'relic', 'engineering')
            Debug.Do(army, 'module', 't2_mex')
        end
    end
    Debug.Do(Army, 'dump')
    Debug.Do(Army, 'wave')
    WaitSeconds(3)
    Debug.Do(Army, 'win')
    WaitSeconds(1)
    Check('something is offered', Phase() == 'stop' and Screens.Describe(Army) ~= nil)
end

--- Answers a player's screen: the vote as planned, what's free or can be paid, and in the end the last button.
local function Answer(army, screen, answers)
    local count = table.getn(screen.Choices)
    Check('a pick for an old screen is refused', not Screens.Pick(army, screen.Number - 1, 1))
    Check('a pick that is not there is refused', not Screens.Pick(army, screen.Number, count + 1))
    local free = count
    for i = count, 1, -1 do
        if not screen.Choices[i].Off then
            free = i
        end
    end
    local choice = answers < 6 and free or count
    if screen.Map then
        local planned = Paths[ArmyBrains[Army]:GetFactionIndex()][Route.Where()]
        -- The first time there's a look at the last button: the supplies, or trading when there's somebody to do it with.
        choice = answers == 1 and count or planned and not screen.Choices[planned].Off and planned or free
    end
    Check('a pick is taken: ' .. screen.Title .. ', ' .. screen.Choices[choice].Name, Screens.Pick(army, screen.Number, choice))
end

--- A run goes through a player's profile and back.
local function CheckSaving()
    local saved = Save.Pack(Run.State(), Players, false)
    local acts, length = Route.Shape()
    local tech, coins, stop = table.concat(Tech.OwnedBy(Army), ' '), Wallet.Of(Army), Route.Where()
    Screens.CloseAll()
    Run.State().Phase = 'waiting'
    Run.Continue(Army, saved)
    Check('a saved run goes on where it was', Phase() == 'route' and Route.Where() == stop and Wallet.Of(Army) == coins
        and table.concat(Tech.OwnedBy(Army), ' ') == tech and Relics.Has(Army, 'gun'))
    local actsAfter, lengthAfter = Route.Shape()
    Check('and it is as long as it was', acts == actsAfter and length == lengthAfter)
end

ForkThread(function()
    Log.SetDebugging(true)
    WaitSeconds(2)
    local fights, saved = 0, false
    local answers = {}
    for _ = 1, 600 do
        if Phase() == 'sector' then
            fights = fights + 1
            PlayFight(fights)
        elseif Phase() == 'won' or Phase() == 'lost' then
            break
        elseif Phase() == 'route' and not saved then
            saved = true
            CheckSaving()
        end
        for _, army in ipairs(People) do
            local screen = Screens.Describe(army)
            if screen then
                answers[screen.Title .. army] = (answers[screen.Title .. army] or 0) + 1
                Answer(army, screen, answers[screen.Title .. army])
            end
        end
        WaitSeconds(0.5)
    end
    Check('the act is won', Phase() == 'won')
    Check('the boss was the last of at least two fights', fights >= 2 and Route.KindHere() == 'boss')
    -- With others there it may have been given away.
    local technologies, relics = 0, 0
    for _, army in ipairs(Players) do
        technologies, relics = technologies + table.getn(Tech.OwnedBy(army)), relics + table.getn(Relics.OwnedBy(army))
    end
    Check('everyone took technologies and relics', technologies >= table.getn(Players) and relics >= 3 * table.getn(Players))
    local next = Run.State().NextMap
    if Run.State().Act < Run.State().Acts then
        Check('it goes on on a map of the next act: ' .. tostring(next), Maps.Maps[next].act == Run.State().Act + 1)
        Check('of the same series, or as they voted', Players[2] or Maps.Maps[next].series == Maps.Maps[Atlas.MapHere()].series)
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
