-- Goes on an expedition in the real engine, without fighting: a thing from the vault along, every fight
-- won with the debug commands, and then one of the ways it can end, by the act it's started in: home after
-- act 1, lost in act 2, and on after act 3. tests/engine.py starts it and reads the log.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')

-- What the lobby would have said. The run hasn't begun yet, so it can start over.
ScenarioInfo.Options.RequiemMode = 'expedition'
ScenarioInfo.Options.RequiemActs = '5'
Run.Start(ScenarioInfo.requiem)

local Act = Run.State().Act
local Army = Run.Players()[1]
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

--- Clicks the choice with this name. Without a name, the first that can be chosen.
local function Click(name)
    local screen = Screens.Describe(Army)
    for i, choice in ipairs(screen and screen.Choices or {}) do
        if not choice.Off and (not name or choice.Name == name) then
            return Screens.Pick(Army, screen.Number, i)
        end
    end
    return false
end

local function Has(ids, id)
    for _, other in ipairs(ids) do
        if other == id then
            return true
        end
    end
    return false
end

--- Wins and clicks until something else than the run itself is asked.
local function PlayTo(phase)
    for _ = 1, 900 do
        if Phase() == phase then
            return
        elseif Phase() == 'sector' then
            WaitSeconds(6)
            Run.EndSector('won')
        else
            Click()
        end
        WaitSeconds(0.5)
    end
end

ForkThread(function()
    Log.SetDebugging(true)
    Run.TakeRecord(Army, { Format = 1, Vault = { tech = { 't2_mex' }, relic = { 'light_frames', 'second_wind' }, module = {} } })
    WaitSeconds(3)
    Check('it asks who goes', Phase() == 'muster' and Screens.Describe(Army) ~= nil)
    Check('somebody goes', Click())
    Check('and then for what comes along', Screens.Describe(Army).Title == 'Your vault')
    Check('that is one thing', Click('Light frames') and Click('Go'))
    WaitSeconds(0.5)
    Check('every act starts with a relic', Screens.Describe(Army).Title == 'Choose a relic' and Click())
    WaitSeconds(6)
    Check('the first fight is on', Phase() == 'sector' and Commander.IsAlive(Army) and Relics.Has(Army, 'light_frames'))
    Check('it is out of the vault', not Has(Record.Of(Army).Vault.relic, 'light_frames') and Has(Record.Of(Army).Out.relic, 'light_frames'))
    Check('the enemy is stronger for it', Expedition.Strength() > 1)
    Relics.Give(Army, 'gun')
    Modules.Give(Army, 'shield')

    if Act == 2 then
        Commander.UnitOf(Army):Kill()
        WaitSeconds(3)
        Check('one thing can be saved', Phase() == 'debrief' and Click('Gun upgrade') and not Click('Light frames') and Click('Done'))
        WaitSeconds(1.5)
        Check('and the rest is lost', Phase() == 'lost' and Has(Record.Of(Army).Vault.relic, 'gun') and not Has(Record.Of(Army).Vault.relic, 'light_frames'))
        Check('with nothing out there any more', table.getn(Record.Of(Army).Out.relic) == 0)
    else
        PlayTo('debrief')
        Check('after the boss the choice is home or on', Phase() == 'debrief' and Screens.Describe(Army).Title == 'Home, or further?')
        if Act == 1 then
            Check('home', Click('Go home') and Click('Light frames') and Click('Gun upgrade') and not Click('Base shield') and Click('Done'))
            WaitSeconds(1.5)
            local record = Record.Of(Army)
            Check('two things are in the vault', Phase() == 'won' and Has(record.Vault.relic, 'gun') and Has(record.Vault.relic, 'light_frames'))
            Check('and the hold has grown', record.Depth == 1)
            Check('the run is over', not Run.State().Kept)
        else
            Check('on', Click('Go on'))
            WaitSeconds(1.5)
            Check('the run is saved for the next act', Phase() == 'won' and Run.State().Kept)
        end
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
