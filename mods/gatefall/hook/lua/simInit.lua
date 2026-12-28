
-- Gatefall: a map whose scenario file has a `gatefall` table starts a run. Others play as usual.
do
    local BaseBeginSession = BeginSession

    function BeginSession()
        BaseBeginSession()
        if ScenarioInfo.gatefall then
            import('/mods/gatefall/modules/sim/Run.lua').Start(ScenarioInfo.gatefall)
        end
    end
end
