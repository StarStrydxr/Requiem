-- The mod's screens. The sim sends the whole of what they show once a second, and after every pick
-- (`SyncRun` in modules/sim/Run.lua). They only ask the sim for things, with a SimCallback.

local EnhancementCommon = import('/lua/enhancementcommon.lua')

local Airlift = import('/mods/requiem/modules/ui/Airlift.lua')
local Camera = import('/mods/requiem/modules/ui/Camera.lua')
local Debug = import('/mods/requiem/modules/ui/Debug.lua')
local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local Saves = import('/mods/requiem/modules/ui/Saves.lua')
local Screens = import('/mods/requiem/modules/ui/Screens.lua')
local Story = import('/mods/requiem/modules/ui/Story.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')

local Parent

-- How many sectors the player had entered when the camera last went to one, and whether it has seen
-- where the open gate leads.
local Arrivals = 0
local SeenNext = false

-- Whether the camera has been to where the first fight will be.
local SeenMuster = false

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

-- What an overcharge costs without a relic, by the commander.
local OverchargeEnergy = {}

--- FAF's button for overcharge asks a commander's blueprint how much energy it takes. It's this machine's own, like the
--- list of upgrades: the sim asks modules/sim/Relics.lua.
---@param share number of what it usually is
local function SetOverchargeCost(share)
    for _, faction in ipairs(import('/lua/factions.lua').Factions) do
        local commander = __blueprints[faction.InitialUnit]
        for _, weapon in ipairs(commander and commander.Weapon or {}) do
            if weapon.OverChargeWeapon then
                OverchargeEnergy[faction.InitialUnit] = OverchargeEnergy[faction.InitialUnit] or weapon.EnergyRequired
                weapon.EnergyRequired = OverchargeEnergy[faction.InitialUnit] * share
            end
        end
    end
end

local function ShowRun(run)
    local army = GetFocusArmy()
    local player = run.Players[army]

    if player and not SeedSent then
        SeedSent = true
        SimCallback({ Func = 'RequiemSeed', Args = { Seed = SeedFromClock() } })
        Saves.SendRecord()
    end
    if player and player.Record then
        Saves.KeepRecord(player.Record)
    end

    Hud.Show(Parent, run, player)
    Screens.Show(Parent, run, player)
    Story.Show(Parent, run.Says)
    Airlift.Show(Parent, player and player.Airlift)
    if run.Debug then
        Debug.Show(Parent, run.Debug)
    end

    if player then
        -- FAF's build menu hides what's on this list. It's this machine's own, so each player's
        -- shows their own upgrades. The sim refuses the others too (ACUUnit.lua).
        EnhancementCommon.RestrictList(player.Locked)
        SetOverchargeCost(player.Overcharge)

        if run.Next and not SeenNext then
            Camera.ShowArea(run.Next)
        end
        SeenNext = run.Next ~= nil
        if run.Next then
            Camera.Note(Style.Theme().says.gate .. ' ' .. run.Seconds)
        end
        if run.Phase == 'muster' and run.Area and not SeenMuster then
            SeenMuster = true
            Camera.ShowGround(run.Area)
        end
        if run.Arrivals > Arrivals and player.Arrival then
            Camera.ShowArrival(player.Arrival, run.Area)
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
