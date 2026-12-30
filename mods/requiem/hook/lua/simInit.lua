
-- Requiem: a map whose scenario file has a `requiem` table starts a run. Others play as usual.
do
    local BaseOnCreateArmyBrain = OnCreateArmyBrain

    local function LetM28Play(setup)
        setup.RequiemM28 = true
        import('/mods/requiem/modules/sim/M28.lua').Prepare()
    end

    -- An AI in one of the players' slots becomes a bot of the mod's own (modules/sim/Bots.lua). Without a
    -- personality, FAF gives it no plans either. One of M28's plays as itself (modules/sim/M28.lua). The armies of the enemy
    -- have no AI either, unless M28 is to command them.
    function OnCreateArmyBrain(index, brain, name, nickname)
        local setup = ScenarioInfo.ArmySetup[name]
        if ScenarioInfo.requiem and not setup.Human then
            local M28 = import('/mods/requiem/modules/sim/M28.lua')
            if M28.Commands(name) then
                setup.Civilian = false
                setup.AIPersonality = 'm28ai'
                LetM28Play(setup)
            elseif not setup.Civilian and (setup.AIPersonality or '') ~= '' then
                setup.RequiemBot = true
                if M28.IsKey(setup.AIPersonality) then
                    LetM28Play(setup)
                else
                    setup.AIPersonality = ''
                end
            end
        end
        return BaseOnCreateArmyBrain(index, brain, name, nickname)
    end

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
