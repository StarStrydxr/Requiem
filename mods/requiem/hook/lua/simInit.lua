
-- Requiem: a map whose scenario file has a `requiem` table starts a run. Others play as usual.
do
    local BaseBeginSession = BeginSession

    function BeginSession()
        if not ScenarioInfo.requiem then
            return BaseBeginSession()
        end

        -- The run decides when the game is over, who the commanders are and what they start with,
        -- whatever the lobby says.
        ScenarioInfo.Options.Victory = 'sandbox'
        ScenarioInfo.Options.PrebuiltUnits = 'Off'
        ScenarioInfo.Options.NoRushOption = 'Off'
        local BaseShouldCreateInitialArmyUnits = ShouldCreateInitialArmyUnits
        ShouldCreateInitialArmyUnits = function() return false end
        BaseBeginSession()
        ShouldCreateInitialArmyUnits = BaseShouldCreateInitialArmyUnits

        import('/mods/requiem/modules/sim/Run.lua').Start(ScenarioInfo.requiem)
    end
end
