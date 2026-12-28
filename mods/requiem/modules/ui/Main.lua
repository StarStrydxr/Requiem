-- The mod's screens. The sim sends the whole of what they show once a second, and after every pick
-- (`SyncRun` in modules/sim/Run.lua). They only ask the sim for things, with a SimCallback.

local EnhancementCommon = import('/lua/enhancementcommon.lua')

local Debug = import('/mods/requiem/modules/ui/Debug.lua')
local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local Saves = import('/mods/requiem/modules/ui/Saves.lua')
local Screens = import('/mods/requiem/modules/ui/Screens.lua')

local Parent

-- How many sectors the player had entered when the camera last went to one.
local Arrivals = 0

local SeedSent = false

--- A seed for the run, from the time (`SetSeed` in modules/sim/Run.lua).
local function SeedFromClock()
    local seed = math.floor(GetSystemTimeSeconds() * 1000)
    -- The time of day as text in the original game, seconds since 1970 in RTS Core Engine.
    for digit in string.gfind(tostring(GetSystemTime()), '%d') do
        seed = math.mod(seed * 10 + tonumber(digit), 29989)
    end
    return seed + 1
end

local function ShowCommander()
    -- A new commander is only known here a moment after the sim has made it.
    WaitSeconds(0.3)
    local avatars = GetArmyAvatars()
    if avatars then
        UIZoomTo(avatars, 1)
    end
end

local function ShowRun(run)
    local army = GetFocusArmy()
    local player = run.Players[army]

    if player and not SeedSent then
        SeedSent = true
        SimCallback({ Func = 'RequiemSeed', Args = { Seed = SeedFromClock() } })
    end

    Hud.Show(Parent, run, player)
    Screens.Show(Parent, run, player)
    if run.Debug then
        Debug.Show(Parent, run.Debug)
    end

    if player then
        -- FAF's build menu hides what's on this list. It's this machine's own, so each player's
        -- shows their own upgrades. The sim refuses the others too (ACUUnit.lua).
        EnhancementCommon.RestrictList(player.Locked)

        if run.Arrivals > Arrivals then
            ForkThread(ShowCommander)
        end
    end
    Arrivals = run.Arrivals

    -- The run is kept by the player in the first slot, who can continue it.
    if army == run.First then
        Saves.Update(run)
    end
end

-- The last error, so that one that comes back every second is logged once.
local LastError

--- An error here would stop FAF's own interface from hearing the rest of this tick's news.
local function OnRun(run)
    local ok, message = pcall(ShowRun, run)
    if not ok and message ~= LastError then
        LastError = message
        WARN('Requiem error: interface: ' .. tostring(message))
    end
end

function Create(parent)
    Parent = parent
    AddOnSyncHashedCallback(OnRun, 'Requiem', 'requiem')
end
