-- Plays a fight through the interface, as a player's clicks would. It runs in the interface's Lua
-- (`--ui-lua`), so it needs `--headless-with-ui`. tests/engine.py starts it and reads the log.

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

local function WaitUntil(what, condition)
    for _ = 1, 200 do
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

ForkThread(function()
    WaitUntil('the first question is who goes', Choices(4))
    Check('and the panel says so', Shows('Get ready')())
    Click(Screens.Choices[1])
    WaitUntil('the panel shows the first fight', Shows('Act 1 of 3, stop 1 of 5:'))
    WaitUntil('the build menu hides locked upgrades', function()
        return EnhancementCommon.GetRestricted().Shield and EnhancementCommon.GetRestricted().HeavyAntiMatterCannon
    end)
    WaitUntil('the debug panel is there', function() return Debug.Rows.win ~= nil end)
    Debug.Toggle()
    Click(Debug.Rows.relicgun)
    WaitUntil('the build menu shows an upgrade the player owns', function()
        return EnhancementCommon.GetRestricted().Shield and not EnhancementCommon.GetRestricted().HeavyAntiMatterCannon
    end)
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
    Click(Screens.Choices[4])
    WaitUntil('two technologies and a base module are on sale', Choices(4))
    Click(Screens.Choices[4])
    WaitUntil('and the way leads back to the route', Shows('Choose where to go'))
    WaitUntil('with the places to go', Choices(4))
    Click(Screens.Choices[2])
    WaitUntil('the gate counts down', Shows('Deploying in'))
    WaitUntil('the panel shows the second fight', Shows('stop 2 of 5:'))
    WaitUntil('and where the enemy is', Shows('Enemy base: '))
    Check('no cards are left', table.getn(Screens.Choices) == 0)
    WaitSeconds(3)
    Click(Debug.Rows.lose)
    WaitUntil('losing shows', Shows('Run lost'))
    WaitUntil('a lost run is not in the profile', function()
        return not Prefs.GetFromCurrentProfile('RequiemRun')
    end)
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
