-- What each commander upgrade may do in a run.
--
--   start   an item may give it at the start of every sector
--   never   it can't be a starting upgrade. A blueprint unlocks building it during a sector
--   ras     only three RAS fragments give it at the start
--
-- An upgrade that isn't listed can't be given or built. Upgrades FAF adds stay locked that way
-- until someone decides about them: tests/run.py names them.

Upgrades = {
    -- The Reclaimed. Only bosses have it so far
    rcl0001 = {
        Overbore = 'start', -- the gun
    },

    -- UEF
    uel0001 = {
        Shield = 'never',
        ShieldGeneratorField = 'never',
        TacticalMissile = 'never',
        TacticalNukeMissile = 'never',
        Teleporter = 'never',

        HeavyAntiMatterCannon = 'start', -- the gun
        AdvancedEngineering = 'start',
        T3Engineering = 'start',
        DamageStabilization = 'start', -- nano-repair
        LeftPod = 'start',
        RightPod = 'start',

        ResourceAllocation = 'ras',
    },

    -- Aeon
    ual0001 = {
        ChronoDampener = 'never',
        Shield = 'never',
        ShieldHeavy = 'never',
        Teleporter = 'never',
        ResourceAllocationAdvanced = 'never',

        HeatSink = 'start', -- gun speed
        CrysalisBeam = 'start', -- gun range
        FAF_CrysalisBeamAdvanced = 'start',
        AdvancedEngineering = 'start',
        T3Engineering = 'start',
        EnhancedSensors = 'start',

        ResourceAllocation = 'ras',
    },

    -- Cybran
    url0001 = {
        MicrowaveLaserGenerator = 'never',
        CloakingGenerator = 'never',
        Teleporter = 'never',

        CoolingUpgrade = 'start', -- the gun
        AdvancedEngineering = 'start',
        T3Engineering = 'start',
        StealthGenerator = 'start',
        FAF_SelfRepairSystem = 'start', -- nano-repair
        NaniteTorpedoTube = 'start',

        ResourceAllocation = 'ras',
    },

    -- Seraphim
    xsl0001 = {
        BlastAttack = 'never', -- the splash gun
        Missile = 'never',
        Teleporter = 'never',
        ResourceAllocationAdvanced = 'never',

        RateOfFire = 'start', -- the gun
        AdvancedEngineering = 'start',
        T3Engineering = 'start',
        DamageStabilization = 'start', -- nano-repair
        DamageStabilizationAdvanced = 'start',
        RegenAura = 'start',
        AdvancedRegenAura = 'start',

        ResourceAllocation = 'ras',
    },
}

-- What players read. Only those a player can be offered by themselves are here: the ones a blueprint
-- unlocks.
Names = {
    uel0001 = {
        Shield = 'Personal shield', ShieldGeneratorField = 'Shield field', TacticalMissile = 'Tactical missile launcher',
        TacticalNukeMissile = 'Tactical nuke launcher', Teleporter = 'Teleporter',
    },
    ual0001 = {
        ChronoDampener = 'Chrono dampener', Shield = 'Personal shield', ShieldHeavy = 'Heavy personal shield',
        Teleporter = 'Teleporter', ResourceAllocationAdvanced = 'Second-stage RAS',
    },
    url0001 = {
        MicrowaveLaserGenerator = 'Microwave laser', CloakingGenerator = 'Cloak', Teleporter = 'Teleporter',
    },
    xsl0001 = {
        BlastAttack = 'Splash gun', Missile = 'Tactical missile launcher', Teleporter = 'Teleporter',
        ResourceAllocationAdvanced = 'Second-stage RAS',
    },
}
