-- Relics last the whole run. Each has one of:
--
--   buff      put on the player's own units (FAF's buff system), on those `on` names
--   damage    how much more damage the player's own units do, on those `on` names. 1.15 is 15% more
--   item      a commander upgrade given at the start of every sector: which one, for each faction's
--             commander. Not offered to a commander it names none for
--   effect    something modules/sim/Relics.lua does itself
--
--   id        permanent: saved runs name it. Never rename or reuse one
--   price     what the merchant asks, in RQ
--   better    what a workshop makes of it: another text, and another buff, damage or item. An effect has it
--             in modules/sim/Relics.lua

Relics = {
    {
        id = 'plating',
        price = 90,
        better = { text = 'Your mobile units have 50% more health.', buff = { MaxHealth = { Add = 0, Mult = 1.5 } } },
        name = 'Thick plating',
        text = 'Your mobile units have 25% more health.',
        buff = { MaxHealth = { Add = 0, Mult = 1.25 } },
        on = function() return categories.MOBILE - categories.COMMAND end,
    },
    {
        id = 'hot_barrels',
        price = 110,
        better = { text = 'Your units and turrets do 30% more damage.', damage = 1.3 },
        name = 'Hot barrels',
        text = 'Your units and turrets do 15% more damage.',
        damage = 1.15,
        on = function() return categories.ALLUNITS - categories.COMMAND end,
    },
    {
        id = 'long_sights',
        price = 70,
        better = { text = 'Your point defence reaches 50% further.', buff = { MaxRadius = { Add = 0, Mult = 1.5 } } },
        name = 'Long sights',
        text = 'Your point defence reaches 25% further.',
        buff = { MaxRadius = { Add = 0, Mult = 1.25 } },
        on = function() return categories.STRUCTURE * categories.DIRECTFIRE end,
    },
    {
        id = 'field_repairs',
        price = 80,
        better = { text = 'Your mobile units repair 12 health a second by themselves.', buff = { Regen = { Add = 12, Mult = 1 } } },
        name = 'Field repairs',
        text = 'Your mobile units repair 5 health a second by themselves.',
        buff = { Regen = { Add = 5, Mult = 1 } },
        on = function() return categories.MOBILE end,
    },
    {
        id = 'assembly_lines',
        price = 120,
        better = { text = 'Your factories build twice as fast.', buff = { BuildRate = { Add = 0, Mult = 2 } } },
        name = 'Assembly lines',
        text = 'Your factories build 50% faster.',
        buff = { BuildRate = { Add = 0, Mult = 1.5 } },
        on = function() return categories.FACTORY * categories.STRUCTURE end,
    },
    {
        id = 'deep_drills',
        price = 120,
        better = { text = 'Your mass extractors produce 50% more.', buff = { MassProduction = { Add = 0, Mult = 1.5 } } },
        name = 'Deep drills',
        text = 'Your mass extractors produce 25% more.',
        buff = { MassProduction = { Add = 0, Mult = 1.25 } },
        on = function() return categories.MASSEXTRACTION end,
    },
    {
        id = 'vanguard',
        price = 90,
        better = { text = 'Twelve tanks gate in with you at every sector.' },
        name = 'Vanguard',
        text = 'Six tanks gate in with you at every sector.',
        effect = 'vanguard',
    },
    {
        id = 'second_wind',
        price = 100,
        better = { text = 'Twice in every sector, your commander is fully repaired when it falls below a quarter of its health.' },
        name = 'Second wind',
        text = 'Once in every sector, your commander is fully repaired when it falls below a quarter of its health.',
        effect = 'second_wind',
    },
    {
        id = 'gun',
        price = 150,
        name = 'Gun upgrade',
        text = 'Your commander arrives with its first gun upgrade.',
        item = {
            uel0001 = 'HeavyAntiMatterCannon', ual0001 = 'HeatSink',
            url0001 = 'CoolingUpgrade', xsl0001 = 'RateOfFire',
        },
    },
    {
        id = 'engineering',
        price = 150,
        better = {
            text = 'Your commander arrives with T3 engineering: it builds ten times as fast.',
            item = {
                uel0001 = 'T3Engineering', ual0001 = 'T3Engineering', url0001 = 'T3Engineering', xsl0001 = 'T3Engineering',
            },
        },
        name = 'Engineering suite',
        text = 'Your commander arrives with T2 engineering: it builds four times as fast.',
        item = {
            uel0001 = 'AdvancedEngineering', ual0001 = 'AdvancedEngineering',
            url0001 = 'AdvancedEngineering', xsl0001 = 'AdvancedEngineering',
        },
    },
    {
        id = 'nano_repair',
        price = 130,
        better = { text = 'Your commander arrives with the second stage of its nano-repair system.', item = { xsl0001 = 'DamageStabilizationAdvanced' } },
        name = 'Nano-repair',
        text = 'Your commander arrives with its nano-repair system: more health, and much faster repair.',
        item = {
            uel0001 = 'DamageStabilization', url0001 = 'FAF_SelfRepairSystem', xsl0001 = 'DamageStabilization',
        },
    },
    {
        id = 'rapid_loaders',
        price = 110,
        better = { text = 'Your units and turrets fire 40% faster.', buff = { RateOfFire = { Add = 0, Mult = 0.72 } } },
        name = 'Rapid loaders',
        text = 'Your units and turrets fire 20% faster.',
        -- FAF divides by it: less is faster.
        buff = { RateOfFire = { Add = 0, Mult = 0.84 } },
        on = function() return categories.DIRECTFIRE + categories.INDIRECTFIRE - categories.COMMAND end,
    },
    {
        id = 'light_frames',
        price = 70,
        better = { text = 'Your land units move 40% faster.', buff = { MoveMult = { Add = 0, Mult = 1.4 } } },
        name = 'Light frames',
        text = 'Your land units move 20% faster.',
        buff = { MoveMult = { Add = 0, Mult = 1.2 } },
        on = function() return categories.MOBILE * categories.LAND - categories.COMMAND end,
    },
    {
        id = 'engineer_corps',
        price = 80,
        better = { text = 'Eight extra engineers gate in with you at every sector.' },
        name = 'Engineer corps',
        text = 'Four extra engineers gate in with you at every sector.',
        effect = 'engineer_corps',
    },
    {
        id = 'quartermaster',
        price = 100,
        better = { text = 'You earn 50% more RQ.' },
        name = 'Quartermaster',
        text = 'You earn 25% more RQ.',
        effect = 'quartermaster',
    },
}
