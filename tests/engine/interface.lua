-- Plays a fight through the interface, as a player's clicks would. It runs in the interface's Lua
-- (`--ui-lua`), so it needs `--headless-with-ui`. tests/engine.py starts it and reads the log.

local Airlift = import('/mods/requiem/modules/ui/Airlift.lua')
local Camera = import('/mods/requiem/modules/ui/Camera.lua')
local Debug = import('/mods/requiem/modules/ui/Debug.lua')
local EnhancementCommon = import('/lua/enhancementcommon.lua')
local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local Prefs = import('/lua/user/prefs.lua')
local Screens = import('/mods/requiem/modules/ui/Screens.lua')

local Failed = 0

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function WaitUntil(what, condition, seconds)
    for _ = 1, 10 * (seconds or 20) do
        if condition() then
            Check(what, true)
            return
        end
        WaitSeconds(0.1)
    end
    Check(what, false)
end

local function Click(control)
    control:HandleEvent({ Type = 'ButtonPress' })
end

local function Shows(text)
    return function()
        return string.find(Hud.Text(), text, 1, true) ~= nil
    end
end

local function Choices(count)
    return function()
        return table.getn(Screens.Choices) == count
    end
end

--- The avatars in this player's profile.
local function Avatars()
    local record = Prefs.GetFromCurrentProfile('RequiemRecord')
    return record and record.Avatars or {}
end

--- How many of the mod's maps the lobby's list has, and how many of those a saved run goes on on. This is what the
--- lobby does as it opens.
local function MapsInLobby()
    import('/mods/requiem/lua/AI/LobbyOptions/lobbyoptions.lua')
    local shown, marked = 0, 0
    for _, scenario in ipairs(import('/lua/ui/maputil.lua').EnumerateSkirmishScenarios()) do
        if scenario.requiem then
            shown = shown + 1
            marked = marked + (string.find(scenario.name, ' - your run', 1, true) and 1 or 0)
        end
    end
    return shown, marked
end

ForkThread(function()
    WaitUntil('the first question is who goes', Choices(5))
    Check('and the panel says so', Shows('Get ready')())
    Click(Screens.Choices[5])
    -- An earlier game on this computer may have made some already, up to all that fit.
    WaitUntil('avatars are next', function() return Screens.Choices[2] ~= nil end)
    local made = table.getn(Avatars())
    if made > 0 then
        Click(Screens.Choices[made + 2])
        WaitUntil('one of them can be changed', Choices(made + 1))
        Click(Screens.Choices[1])
        WaitUntil('and deleted', Choices(10))
        Click(Screens.Choices[9])
        WaitUntil('which leaves the others', function() return table.getn(Avatars()) == made - 1 end)
        made = made - 1
    end
    Click(Screens.Choices[made + 1])
    WaitUntil('there is a name to type and an emblem to pick', function()
        return Screens.Input and table.getn(Screens.Choices) == 9
    end)
    Screens.Input:SetText('Test pilot')
    Click(Screens.Choices[4])
    WaitUntil('then a relic', Choices(5))
    Check('and nothing to type any more', not Screens.Input)
    Click(Screens.Choices[1])
    WaitUntil('the next screen', Choices(5))
    WaitSeconds(0.5)
    Click(Screens.Choices[2])
    WaitUntil('the avatar is in the profile', function()
        local avatar = Avatars()[made + 1]
        return avatar and avatar.Name == 'Test pilot' and avatar.Icon == 'wolf' and avatar.Tech == 'air'
    end)
    Click(Screens.Choices[made + 1])
    WaitUntil('the act starts with a relic', Choices(3))
    for _, choice in ipairs(Screens.Choices) do
        -- The gun is for later.
        if choice:GetName() ~= 'Gun upgrade' and choice:GetName() ~= 'Airlift' then
            Click(choice)
            break
        end
    end
    WaitUntil('the panel shows the first fight', Shows('Act 1 of 3, stop 1 of 5:'))
    WaitUntil('the panel is gone while the camera shows the arrival', function() return Hud.Shown() == nil end)
    WaitUntil('and back after it', function() return Hud.Shown() ~= nil end)
    Hud.SetSmall(true)
    Check('it can be made small', Hud.Shown() == 'small')
    Hud.SetSmall(false)
    Check('and whole again', Hud.Shown() == 'whole')
    WaitUntil('the build menu hides locked upgrades', function()
        return EnhancementCommon.GetRestricted().Shield and EnhancementCommon.GetRestricted().HeavyAntiMatterCannon
    end)
    WaitUntil('the debug panel is there', function() return Debug.Rows.win ~= nil end)
    Debug.Toggle()
    Click(Debug.Rows.relicgun)
    WaitUntil('the build menu shows an upgrade the player owns', function()
        return EnhancementCommon.GetRestricted().Shield and not EnhancementCommon.GetRestricted().HeavyAntiMatterCannon
    end)
    Check('no airlift without the relic', Airlift.Text() == '')
    Click(Debug.Rows.relicairlift)
    WaitUntil('the airlift counts down', function() return string.find(Airlift.Text(), '0:', 1, true) == 1 end)
    WaitUntil('and is ready', function() return Airlift.Text() == 'Airlift' end, 60)
    Click(Airlift.Button)
    Check('the next click is where it lands', Airlift.IsAiming())
    Click(Airlift.Button)
    Check('or not', not Airlift.IsAiming())
    Airlift.Call(GetArmyAvatars()[1]:GetPosition())
    WaitUntil('it was called', function() return string.find(Airlift.Text(), '2:5', 1, true) == 1 end)
    Click(Debug.Rows.win)
    WaitUntil('three technologies to choose from', Choices(3))
    Check('coins are paid', Shows(' CC')() and not Shows(' 0 CC')())
    WaitUntil('service is in the profile', function()
        local record = Prefs.GetFromCurrentProfile('RequiemRecord')
        return record and record.Service.UEF >= 2
    end)
    Click(Screens.Choices[2])
    Check('the cards close at once', table.getn(Screens.Choices) == 0)
    WaitUntil('the route is next', Shows('Choose where to go'))
    WaitUntil('with three places to go, and supplies', Choices(4))
    WaitUntil('the run is in the profile', function()
        local saved = Prefs.GetFromCurrentProfile('RequiemRun')
        return saved and saved.Act == 1 and saved.Route.Stop == 1
    end)
    Check('the lobby is ready to go on with it', Prefs.GetFromCurrentProfile('LobbyOpt_RequiemRun') == 'continue'
        and Prefs.GetFromCurrentProfile('LastScenario') == '/maps/requiem_act1.v0003/requiem_act1_scenario.lua')
    local shown, marked = MapsInLobby()
    Check('and has only the maps of act 1 and of saved runs: ' .. shown .. ', with ' .. marked .. ' marked', shown < 15 and shown >= 3 and marked >= 1)
    Click(Screens.Choices[4])
    WaitUntil('two technologies and a base module are on sale', Choices(4))
    Click(Screens.Choices[4])
    WaitUntil('and the way leads back to the route', Shows('Choose where to go'))
    WaitUntil('with the places to go', Choices(4))
    Click(Screens.Choices[2])
    WaitUntil('the gate counts down', function() return string.find(Camera.Text(), 'Operation area expanded | Gate locked. Deploying in', 1, true) ~= nil end)
    Check('without the panel', Hud.Shown() == nil)
    WaitUntil('the panel shows the second fight', Shows('stop 2 of 5:'))
    WaitUntil('and where the enemy is', Shows('Enemy base: '))
    Check('no cards are left', table.getn(Screens.Choices) == 0)
    WaitSeconds(3)
    Click(Debug.Rows.lose)
    WaitUntil('losing shows', Shows('Run lost'))
    WaitUntil('a lost run is not in the profile', function()
        return not Prefs.GetFromCurrentProfile('RequiemRun')
    end)
    Check('and the lobby starts with a new one', Prefs.GetFromCurrentProfile('LobbyOpt_RequiemRun') == 'new')
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
