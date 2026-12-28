-- Keeps the saved run in the player's profile, and sends it back to the sim to continue it.
-- What's in it is up to modules/sim/Save.lua. This only carries it.

local Prefs = import('/lua/user/prefs.lua')

local Key = 'RequiemRun'

local Sent = false

function Update(run)
    if run.Saved then
        -- An empty table says that the run is over.
        Prefs.SetToCurrentProfile(Key, run.Saved.Format and run.Saved or false)
        SavePreferences()
    end
    if run.Phase == 'waiting' and not Sent then
        Sent = true
        SimCallback({ Func = 'RequiemContinue', Args = { Run = Prefs.GetFromCurrentProfile(Key) or false } })
    end
end
