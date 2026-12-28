-- Goes through a whole act in the real engine, without fighting: it wins every fight with the debug
-- commands, picks something on every screen, votes, and gates on. All players do the same.
-- tests/engine.py starts it, for every act and faction and for eight players, and reads the log.
--
-- Debugging is on, so the mod itself checks each commander and base after every gate (Debug.lua).

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Debug = import('/mods/requiem/modules/sim/Debug.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Save = import('/mods/requiem/modules/sim/Save.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- Which place to vote for at stops 2, 3 and 4. Between them the factions see every kind of place.
local Paths = { { 1, 1, 1 }, { 2, 2, 2 }, { 3, 3, 2 }, { 2, 3, 2 } }

local Players = Run.Players()
local Army = Players[1]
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

local function PlayFight(fights)
    local stop = Route.Where()
    WaitSeconds(6)
    Check('the fight at stop ' .. stop .. ' is being played', Phase() == 'sector' and Sector.State().Data == Route.FightHere())
    Check('there is an opponent for every player', table.getn(Enemies.Active()) == table.getn(Players) and Enemies.CountFighting() == table.getn(Players))
    for _, army in ipairs(Players) do
        local levels = Commander.UnitOf(army).VetLevel
        Check('veterancy of army ' .. army .. ' carried over', fights == 1 and levels == 0 or fights > 1 and levels > 0)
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
    local choice = count
    if screen.Map then
        choice = Paths[ArmyBrains[Army]:GetFactionIndex()][Route.Where()] or 1
    elseif answers < 6 then
        for i = count, 1, -1 do
            if not screen.Choices[i].Off then
                choice = i
            end
        end
    end
    Check('a pick is taken: ' .. screen.Title .. ', ' .. screen.Choices[choice].Name, Screens.Pick(army, screen.Number, choice))
end

--- A run goes through a player's profile and back.
local function CheckSaving()
    local saved = Save.Pack(Run.State().Act, Players, false)
    local tech, rq, stop = table.concat(Tech.OwnedBy(Army), ' '), Wallet.Of(Army), Route.Where()
    Screens.CloseAll()
    Run.State().Phase = 'waiting'
    Run.Continue(Army, saved)
    Check('a saved run goes on where it was', Phase() == 'route' and Route.Where() == stop and Wallet.Of(Army) == rq
        and table.concat(Tech.OwnedBy(Army), ' ') == tech and Relics.Has(Army, 'gun'))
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
        for _, army in ipairs(Players) do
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
    for _, army in ipairs(Players) do
        Check('army ' .. army .. ' has a technology and its relics', table.getn(Tech.OwnedBy(army)) > 0 and table.getn(Relics.OwnedBy(army)) >= 2)
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
