-- Who players can start a run as, for each faction by its name in data/factions.lua. They differ in what
-- they bring, and are otherwise the faction's ordinary commander.
--
--   id      permanent. Never rename or reuse one
--   level   the service level that opens them (data/service.lua). Everyone has the one at level 1
--   relic   their first relic, and `tech` their first technology. Together these cost a merchant's
--           customer 130 to 270 CC, whatever the level: a later commander is another way to play, not
--           a much better one
--
-- None of them brings a banned upgrade or first-stage RAS: nothing that's a relic does.

Commanders = {
    UEF = {
        { id = 'calder', level = 1, name = 'Major Ines Calder', text = 'Digs in, and stays dug in.', relic = 'plating', tech = 'artillery' },
        { id = 'reeve', level = 2, name = 'Captain Tomas Reeve', text = 'An engineer first. Asks how deep the ore is before asking about the enemy.', relic = 'engineer_corps', tech = 't2_mex' },
        { id = 'adeyemi', level = 4, name = 'Commodore Wren Adeyemi', text = 'Would rather not be on the ground at all.', relic = 'rapid_loaders', tech = 'air' },
        { id = 'lund', level = 6, name = 'Colonel Osric Lund', text = 'Has never lost a wall he finished.', relic = 'engineering', tech = 't2_defence' },
    },
    Aeon = {
        { id = 'ilien', level = 1, name = 'Templar Ilien', text = 'Falls, and rises, and does not discuss it.', relic = 'second_wind', tech = 'artillery' },
        { id = 'morra', level = 2, name = 'Adept Sael Morra', text = 'Patience is a weapon, and mass is patience.', relic = 'deep_drills', tech = 'logistics' },
        { id = 'vessa', level = 4, name = 'Knight Vessa', text = 'There before you heard she had left.', relic = 'light_frames', tech = 't2_land' },
        { id = 'tamsin', level = 6, name = 'Exemplar Aurel Tamsin', text = 'One shot. Then a pause, to see whether it was understood.', relic = 'gun', tech = 'air' },
    },
    Cybran = {
        { id = 'tally', level = 1, name = 'Tally', text = 'Counts everything. Fixes what does not add up.', relic = 'field_repairs', tech = 'logistics' },
        { id = 'moth', level = 2, name = 'Moth-9', text = 'Nine copies. This is the careful one.', relic = 'light_frames', tech = 'air' },
        { id = 'ansel', level = 4, name = 'Rook Ansel', text = 'Never arrives alone.', relic = 'vanguard', tech = 't2_mex' },
        { id = 'dray', level = 6, name = 'Cipher Dray', text = 'Runs hot, and builds the plant to match.', relic = 'engineering', tech = 't2_power' },
    },
    Seraphim = {
        { id = 'iyasoth', level = 1, name = 'Iya-Soth', text = 'First through every rift.', relic = 'hot_barrels', tech = 'logistics' },
        { id = 'vehlathis', level = 2, name = 'Vehl-Athis', text = 'Takes tribute, and remembers who was late with it.', relic = 'quartermaster', tech = 'air' },
        { id = 'ushannoor', level = 4, name = 'Ushan-Noor', text = 'Its army does not rest. It does not see why anyone would.', relic = 'field_repairs', tech = 't2_land' },
        { id = 'yathoris', level = 6, name = 'Yathoris the Whole', text = 'Has been broken many times. None of it shows.', relic = 'nano_repair', tech = 't2_mex' },
    },
}

-- Avatars: commanders that players make themselves. They have a name, an emblem, and one of each of these
-- to start with. It's the cheapest there is, so that a faction's own commanders are worth serving for. An
-- avatar can go for any faction, so nothing here can be for one alone.
Avatars = {
    most = 4, -- how many a player can keep
    letters = 22, -- in a name, or it's wider than its card
    relics = { 'light_frames', 'long_sights', 'field_repairs', 'engineer_corps' },
    techs = { 'artillery', 'air', 'anti_air', 'logistics' },
    -- Files in textures/icons, and what players call them.
    emblems = {
        { icon = 'commander', name = 'Helmet' },
        { icon = 'skull', name = 'Skull' },
        { icon = 'hawk', name = 'Hawk' },
        { icon = 'wolf', name = 'Wolf' },
        { icon = 'flame', name = 'Flame' },
        { icon = 'bolt', name = 'Bolt' },
        { icon = 'moon', name = 'Moon' },
        { icon = 'tower', name = 'Tower' },
    },
}
