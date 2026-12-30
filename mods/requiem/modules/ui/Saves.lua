-- Keeps saved runs and the player's record in their profile, and sends them back to the sim.
-- What's in them is up to modules/sim/Save.lua and Record.lua. This only carries them.

local Prefs = import('/lua/user/prefs.lua')

-- Each mode has a saved run of its own, so that one doesn't replace another.
RunKeys = { roguelike = 'RequiemRun', expedition = 'RequiemExpedition', campaign = 'RequiemCampaign' }
local RecordKey = 'RequiemRecord'

local RecordSent, RunSent = false, false

local function Keep(key, value)
    -- Whoever watches a replay sees what somebody else once saved.
    if not SessionIsReplay() then
        Prefs.SetToCurrentProfile(key, value)
        SavePreferences()
    end
end

--- Sends the sim what this player has from earlier runs, once.
function SendRecord()
    if not RecordSent then
        RecordSent = true
        SimCallback({ Func = 'RequiemRecord', Args = { Record = Prefs.GetFromCurrentProfile(RecordKey) or false } })
    end
end

---@param record table what the sim says has to be kept now
function KeepRecord(record)
    Keep(RecordKey, record)
end

--- Has the lobby start with what's next for this run: the map it goes on on, with Continue, or a new run on
--- a map for act 1. FAF's lobby keeps what was chosen last under these names, and starts with that.
---@param run table
---@param goesOn boolean
local function PrepareLobby(run, goesOn)
    Keep('LobbyOpt_RequiemRun', goesOn and 'continue' or 'new')
    Keep('LobbyOpt_RequiemMode', run.Mode)
    Keep('LastScenario', goesOn and run.Map or run.FirstMap)
end

--- For the player in the first slot, who has the saved run.
function Update(run)
    local key = RunKeys[run.Mode]
    if run.Saved then
        -- An empty table says that the run is over.
        local goesOn = run.Saved.Format ~= nil
        Keep(key, goesOn and run.Saved or false)
        PrepareLobby(run, goesOn)
    end
    if run.Phase == 'waiting' and not RunSent then
        RunSent = true
        SimCallback({ Func = 'RequiemContinue', Args = { Run = Prefs.GetFromCurrentProfile(key) or false } })
    end
end
