
-- Requiem: what its interface asks for. The army is the one that sent it, never one named in the
-- message, so nobody can act for somebody else. Everything in `data` is checked by what gets it.
do
    local Requiem = '/mods/requiem/modules/sim/'

    Callbacks.RequiemPick = function(data)
        local army = GetCurrentCommandSourceArmy()
        if army and data and ScenarioInfo.requiem then
            if import(Requiem .. 'Screens.lua').Pick(army, data.Number, data.Choice, data.Text) then
                import(Requiem .. 'Run.lua').SyncRun()
            end
        end
    end

    Callbacks.RequiemSeed = function(data)
        if data and ScenarioInfo.requiem then
            import(Requiem .. 'Run.lua').SetSeed(data.Seed)
        end
    end

    Callbacks.RequiemRecord = function(data)
        local army = GetCurrentCommandSourceArmy()
        if army and data and ScenarioInfo.requiem then
            import(Requiem .. 'Run.lua').TakeRecord(army, data.Record)
        end
    end

    Callbacks.RequiemContinue = function(data)
        local army = GetCurrentCommandSourceArmy()
        if army and data and ScenarioInfo.requiem then
            import(Requiem .. 'Run.lua').Continue(army, data.Run)
        end
    end

    Callbacks.RequiemAirlift = function(data)
        local army = GetCurrentCommandSourceArmy()
        if army and data and ScenarioInfo.requiem then
            if import(Requiem .. 'Run.lua').CallAirlift(army, data.Location) then
                import(Requiem .. 'Run.lua').SyncRun()
            end
        end
    end

    Callbacks.RequiemDebug = function(data)
        local army = GetCurrentCommandSourceArmy()
        if army and data and ScenarioInfo.requiem then
            if import(Requiem .. 'Debug.lua').Do(army, data.Command, data.Id) then
                import(Requiem .. 'Run.lua').SyncRun()
            end
        end
    end
end
