-- Plays a sector through the interface, as a player's clicks would. It runs in the interface's Lua
-- (`--ui-lua`), so it needs `--headless-with-ui`. tests/engine.py starts it and reads the log.

local Debug = import('/mods/requiem/modules/ui/Debug.lua')
local EnhancementCommon = import('/lua/enhancementcommon.lua')
local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local Rewards = import('/mods/requiem/modules/ui/Rewards.lua')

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

ForkThread(function()
    WaitUntil('the panel shows the first sector', Shows('Sector 1 of 5'))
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
    WaitUntil('winning shows', Shows('Sector won'))
    WaitUntil('three technologies to choose from', function() return table.getn(Rewards.Cards) == 3 end)
    Click(Rewards.Cards[2])
    Check('the cards close at once', table.getn(Rewards.Cards) == 0)
    WaitUntil('three relics to choose from', function() return table.getn(Rewards.Cards) == 3 end)
    Click(Rewards.Cards[3])
    WaitUntil('the gate counts down', Shows('Gating out in'))
    WaitUntil('the panel shows the second sector', Shows('Sector 2 of 5'))
    Check('no cards are left', table.getn(Rewards.Cards) == 0)
    WaitSeconds(3)
    Click(Debug.Rows.lose)
    WaitUntil('losing shows', Shows('Run lost'))
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
