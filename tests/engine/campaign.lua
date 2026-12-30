-- Goes through a chapter of the campaign in the real engine, without fighting. Every fight is won with
-- the debug commands, once its lines were heard. In chapter 1 the commander dies first and tries again, and
-- in chapter 2 it leaves instead. tests/engine.py starts it for every act's map and reads the log.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/campaign.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Factions = import('/mods/requiem/data/enemies.lua').Factions
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Story = import('/mods/requiem/modules/sim/Story.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

-- What the lobby would have said. The run hasn't begun yet, so it can start over.
ScenarioInfo.Options.RequiemMode = 'campaign'
Run.Start(ScenarioInfo.requiem)

local Act = Run.State().Act
local Chapter = Data.Chapters[Act]
local Army = Run.Players()[1]
local Failed = 0
local Heard = {}

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function Phase()
    return Run.State().Phase
end

local function Pick(choice)
    local screen = Screens.Describe(Army)
    return screen ~= nil and Screens.Pick(Army, screen.Number, choice)
end

local function Applies(line)
    local flags = {}
    for _, flag in ipairs(Story.Pack()) do
        flags[flag] = true
    end
    return (not line.with or flags[line.with]) and not (line.without and flags[line.without])
end

local function PlayFight(place, number)
    WaitSeconds(5)
    local enemy = Factions[Enemies.Active()[1].Faction]
    Check(place.name .. ' is fought against ' .. enemy, Sector.Describe().Name == place.name and enemy == Story.EnemyOf(Army, place))
    Check('alone against one', table.getn(Enemies.Active()) == 1)
    if number == 1 and Act == 4 then
        Check('a friend sent tanks', ArmyBrains[Army]:GetCurrentUnits(categories.TECH2 * categories.MOBILE * categories.LAND * categories.DIRECTFIRE) >= 4)
    end
    Commander.UnitOf(Army):SetCanTakeDamage(false)
    Sector.Skip(115)
    local lines = {}
    for _, line in ipairs(place.says) do
        if line.at and Applies(line) then
            table.insert(lines, line)
        end
    end
    for _ = 1, 160 do
        WaitSeconds(0.5)
        local missing = false
        for _, line in ipairs(lines) do
            missing = missing or not Heard[line[2]]
        end
        if not missing then
            break
        end
    end
    for _, line in ipairs(lines) do
        Check('heard: ' .. line[2], Heard[line[2]])
    end
    Check('and it can still be won', Phase() == 'sector')
    Run.EndSector('won')
end

local function Die(choice)
    WaitSeconds(5)
    Commander.UnitOf(Army):Kill()
    WaitSeconds(3)
    Check('dying is not the end of it', Phase() == 'debrief' and table.getn(Screens.Describe(Army).Choices) == 2)
    Check('a choice is taken', Pick(choice))
    WaitSeconds(3)
end

ForkThread(function()
    Log.SetDebugging(true)
    Run.TakeRecord(Army, false)
    if Act == 4 then
        Story.Set('sorrel')
    end
    -- What's being said can be gone again a few seconds later.
    ForkThread(function()
        while true do
            local line = Story.Describe()
            if line then
                Heard[line.Text] = true
            end
            WaitSeconds(0.5)
        end
    end)
    WaitSeconds(3)
    Check('the chapter is introduced', Phase() == 'muster' and Screens.Describe(Army).Text == Chapter.text)
    Check('with what it takes', table.getn(Tech.OwnedBy(Army)) == table.getn(Chapter.kit.tech))
    Check('it begins', Pick(1))
    Check('with a relic', Screens.Describe(Army).Title == 'Choose a relic' and Pick(1))
    WaitSeconds(2)

    local fights = 0
    for _ = 1, 600 do
        if Phase() == 'sector' then
            fights = fights + 1
            if Act <= 2 and fights == 1 then
                Die(Act == 1 and 1 or 2)
                if Act == 2 then
                    break
                end
                Check('and again', Phase() == 'sector' and Commander.IsAlive(Army))
            end
            PlayFight(Route.PlaceHere(), fights)
        elseif Phase() == 'debrief' or Phase() == 'won' then
            break
        elseif Screens.Describe(Army) and not Pick(1) then
            -- Everything that could be bought is.
            Pick(table.getn(Screens.Describe(Army).Choices))
        end
        WaitSeconds(0.5)
    end

    if Act == 2 then
        Check('leaving keeps what was saved', Phase() == 'lost' and Run.State().Kept)
    else
        Check('it ended with the boss of the chapter', Phase() == 'debrief' and Route.AtEnd())
        local last = Act == table.getn(Data.Chapters)
        Check('and what comes after', Screens.Describe(Army).Title == (last and Data.Last.title or Chapter.after[1]))
        Pick(1)
        if last then
            Check('the last decision has an end to read', Screens.Describe(Army).Title == Data.Last.endings[1].title)
            Pick(1)
        end
        WaitSeconds(1.5)
        Check('it is won', Phase() == 'won' and (Run.State().Kept or last))
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
