
-- Requiem: a map whose scenario file has a `requiem` table starts a run. Others play as usual.
do
    local BaseBeginSession = BeginSession

    function BeginSession()
        BaseBeginSession()
        if ScenarioInfo.requiem then
            import('/mods/requiem/modules/sim/Run.lua').Start(ScenarioInfo.requiem)
        end
    end
end
