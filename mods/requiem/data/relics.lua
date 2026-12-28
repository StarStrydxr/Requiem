-- Relics last the whole run. Each has one of:
--
--   buff      put on the player's own units (FAF's buff system), on those `on` names
--   item      a commander upgrade given at the start of every sector: which one, for each faction's
--             commander. Not offered to a commander it names none for
--   effect    something modules/sim/Relics.lua does itself
--
--   id        permanent: saved runs name it. Never rename or reuse one

Relics = {
    {
        id = 'plating',
        name = 'Thick plating',
        text = 'Your mobile units have 25% more health.',
        buff = { MaxHealth = { Add = 0, Mult = 1.25 } },
        on = function() return categories.MOBILE - categories.COMMAND end,
    },
    {
        id = 'hot_barrels',
        name = 'Hot barrels',
        text = 'Your units and turrets do 15% more damage.',
        buff = { Damage = { Add = 0, Mult = 1.15 } },
        on = function() return categories.ALLUNITS - categories.COMMAND end,
    },
    {
        id = 'long_sights',
        name = 'Long sights',
        text = 'Your point defence reaches 25% further.',
        buff = { MaxRadius = { Add = 0, Mult = 1.25 } },
        on = function() return categories.STRUCTURE * categories.DIRECTFIRE end,
    },
    {
        id = 'field_repairs',
        name = 'Field repairs',
        text = 'Your mobile units repair 5 health a second by themselves.',
        buff = { Regen = { Add = 5, Mult = 1 } },
        on = function() return categories.MOBILE end,
    },
    {
        id = 'assembly_lines',
        name = 'Assembly lines',
        text = 'Your factories build 50% faster.',
        buff = { BuildRate = { Add = 0, Mult = 1.5 } },
        on = function() return categories.FACTORY * categories.STRUCTURE end,
    },
    {
        id = 'deep_drills',
        name = 'Deep drills',
        text = 'Your mass extractors produce 25% more.',
        buff = { MassProduction = { Add = 0, Mult = 1.25 } },
        on = function() return categories.MASSEXTRACTION end,
    },
    {
        id = 'vanguard',
        name = 'Vanguard',
        text = 'Six tanks gate in with you at every sector.',
        effect = 'vanguard',
    },
    {
        id = 'second_wind',
        name = 'Second wind',
        text = 'Once in every sector, your commander is fully repaired when it falls below a quarter of its health.',
        effect = 'second_wind',
    },
    {
        id = 'gun',
        name = 'Gun upgrade',
        text = 'Your commander arrives with its first gun upgrade.',
        item = {
            uel0001 = 'HeavyAntiMatterCannon', ual0001 = 'HeatSink',
            url0001 = 'CoolingUpgrade', xsl0001 = 'RateOfFire',
        },
    },
    {
        id = 'engineering',
        name = 'Engineering suite',
        text = 'Your commander arrives with T2 engineering: it builds four times as fast.',
        item = {
            uel0001 = 'AdvancedEngineering', ual0001 = 'AdvancedEngineering',
            url0001 = 'AdvancedEngineering', xsl0001 = 'AdvancedEngineering',
        },
    },
    {
        id = 'nano_repair',
        name = 'Nano-repair',
        text = 'Your commander arrives with its nano-repair system: more health, and much faster repair.',
        item = {
            uel0001 = 'DamageStabilization', url0001 = 'FAF_SelfRepairSystem', xsl0001 = 'DamageStabilization',
        },
    },
}
