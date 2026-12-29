-- Keeps saved runs and the player's record in their profile, and sends them back to the sim.
-- What's in them is up to modules/sim/Save.lua and Record.lua. This only carries them.

local Prefs = import('/lua/user/prefs.lua')

-- Each mode has a saved run of its own, so that one doesn't replace another.
local RunKeys = { roguelike = 'RequiemRun', expedition = 'RequiemExpedition', campaign = 'RequiemCampaign' }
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

--- For the player in the first slot, who has the saved run.
function Update(run)
    local key = RunKeys[run.Mode]
    if run.Saved then
        -- An empty table says that the run is over.
        Keep(key, run.Saved.Format and run.Saved or false)
    end
    if run.Phase == 'waiting' and not RunSent then
        RunSent = true
        SimCallback({ Func = 'RequiemContinue', Args = { Run = Prefs.GetFromCurrentProfile(key) or false } })
    end
end
