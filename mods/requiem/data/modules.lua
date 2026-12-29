-- Base modules: better parts for the base that players gate in with. They last the whole run.
--
--   id        permanent: saved runs name it. Never rename or reuse one
--   replace   { part, by which }: one of the base's own parts becomes another
--   add       { part, how many }, on top of the base
--   better    what a workshop makes of it: another text, and its own `replace` and `add`
--   price     what the merchant asks, in Coalition Coins
--
-- The parts are in data/bases.lua.

Modules = {
    {
        id = 't2_mex',
        price = 150,
        name = 'T2 extractor',
        text = 'One of your mexes arrives as a T2 mex: 6 mass a second instead of 2.',
        replace = { { 'mex', 't2Mex' } },
        better = { text = 'Two of your mexes arrive as T2 mexes.', replace = { { 'mex', 't2Mex' }, { 'mex', 't2Mex' } } },
    },
    {
        id = 't2_power',
        price = 100,
        name = 'Fusion plant',
        text = 'Your base has a T2 power generator: 500 energy a second.',
        add = { { 't2Power', 1 } },
        better = { text = 'Your base has two T2 power generators.', add = { { 't2Power', 2 } } },
    },
    {
        id = 't2_factory',
        price = 140,
        name = 'Heavy factory',
        text = 'Your land factory arrives as a T2 factory. You still need the technology for what it builds.',
        replace = { { 'landFactory', 't2LandFactory' } },
        better = { text = 'Your land factory arrives as a T3 factory.', replace = { { 'landFactory', 't3LandFactory' } } },
    },
    {
        id = 'second_factory',
        price = 110,
        name = 'Second line',
        text = 'Your base has a second T1 land factory and another engineer.',
        add = { { 'landFactory', 1 }, { 'engineer', 1 } },
        better = { text = 'Your base has two more T1 land factories and three more engineers.', add = { { 'landFactory', 2 }, { 'engineer', 3 } } },
    },
    {
        id = 'shield',
        price = 150,
        name = 'Base shield',
        text = 'Your base has a T2 shield generator, and the power to run it.',
        add = { { 'power', 8 }, { 'shield', 1 } },
    },
    {
        id = 'missile_defence',
        price = 90,
        name = 'Missile defence',
        text = 'Your base has tactical missile defence and two more anti-air turrets.',
        add = { { 'missileDefence', 1 }, { 'antiAir', 2 } },
    },
    {
        id = 'gun_line',
        price = 120,
        name = 'Gun line',
        text = 'Your base has two more T1 point defences.',
        add = { { 'pointDefence', 2 } },
        better = { text = 'Your base has two T2 point defences.', add = { { 't2PointDefence', 2 } } },
    },
}
