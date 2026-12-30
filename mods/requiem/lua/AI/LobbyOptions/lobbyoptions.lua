-- The mod's settings in the lobby. FAF's lobby reads `AIOpts` from every mod that has this file.

AIOpts = {
    {
        -- dev/requiem.ps1 changes this line in the copy it installs, so keep it as it is.
        default = 1, -- mode
        label = 'Requiem: mode',
        help = 'What kind of run it is. Each has a saved run of its own.',
        key = 'RequiemMode',
        values = {
            { text = 'Roguelike', help = 'For one to eight players and bots. Everyone starts with nothing but a commander, and the run ends when the last commander dies.', key = 'roguelike' },
            { text = 'Expedition', help = 'For one player, and bots if you like. Take a few things from your vault along, and bring better ones home, if you come home.', key = 'expedition' },
            { text = 'Campaign', help = 'For one player, and bots if you like. A story in five chapters, on the maps of The Long Road. You can try a lost fight again.', key = 'campaign' },
        },
    },
    {
        default = 1,
        label = 'Requiem: run',
        help = 'Start a new run, or go on with the one that was saved.',
        key = 'RequiemRun',
        values = {
            { text = 'New', help = "Start a new run. Pick one of the maps for act 1.", key = 'new' },
            { text = 'Continue', help = "Go on with the saved run of the player in the first slot, on the map it's on. Everyone takes the same slot and faction as before.", key = 'continue' },
        },
    },
    {
        default = 2,
        label = 'Requiem: difficulty',
        help = 'How strong the enemy is, and what it costs in co-op to lose your commander. A saved run keeps its own.',
        key = 'RequiemDifficulty',
        values = {
            { text = 'Easy', help = "Three quarters of the enemy. Losing your commander costs that sector's rewards.", key = 'easy' },
            { text = 'Normal', help = 'The enemy as intended. Losing your commander also costs half your Coalition Coins.', key = 'normal' },
            { text = 'Hard', help = 'A quarter more enemy, which grows faster. Losing your commander also costs half your Coalition Coins and your newest relic. Winning opens burdens, which make it harder still.', key = 'hard' },
        },
    },
    {
        default = 1,
        label = 'Requiem: enemy faction',
        help = 'Who you fight. The campaign decides that itself.',
        key = 'RequiemEnemy',
        values = {
            { text = 'Random', help = 'Any of them. Every opponent, in every fight, is somebody else.', key = 'random' },
            { text = 'UEF', help = 'Every opponent is UEF.', key = 'UEF' },
            { text = 'Aeon', help = 'Every opponent is Aeon.', key = 'Aeon' },
            { text = 'Cybran', help = 'Every opponent is Cybran.', key = 'Cybran' },
            { text = 'Seraphim', help = 'Every opponent is Seraphim.', key = 'Seraphim' },
            { text = 'The Reclaimed', help = "Every opponent is The Reclaimed: a salvage AI that turned on everyone, and its army of scrap.", key = 'The Reclaimed' },
        },
    },
    {
        -- dev/requiem.ps1 can change this line in the copy it installs, so keep it as it is.
        default = 1, -- commander
        label = 'Requiem: enemy commander',
        help = 'Who commands the enemy. M28AI has to be one of your mods for the second of these. A saved run can go on with either.',
        key = 'RequiemCommander',
        values = {
            { text = 'The mod', help = 'The enemy sends waves that grow, from bases that expand.', key = 'mod' },
            { text = 'M28AI', help = 'The waves come as usual, and M28AI has an army of its own on top of them. A lot harder. Needs the M28AI mod, and does nothing without it.', key = 'm28' },
        },
    },
    {
        default = 1,
        label = 'Requiem: settlements',
        help = 'About half of the fights have civilian buildings in them, and a bonus goal about those. The campaign has none.',
        key = 'RequiemCivilians',
        values = {
            { text = 'Neutral and hostile', help = 'Either kind. With eight players and bots, all of them are hostile.', key = 'both' },
            { text = 'Neutral only', help = 'They belong to nobody. The enemy tears them down, and you can protect or capture them.', key = 'neutral' },
            { text = 'Hostile only', help = "They're armed and on the enemy's side. Destroy or capture them.", key = 'hostile' },
            { text = 'None', help = 'No civilians.', key = 'none' },
        },
    },
    {
        default = 1,
        label = 'Requiem: act length',
        help = 'How many stops an act has. A longer one has more fights and rewards, and its boss is stronger. A saved run keeps its own, and so does the campaign.',
        key = 'RequiemLength',
        values = {
            { text = 'Normal: 5 stops', help = 'Three or four fights and the boss, in about half an hour.', key = '5' },
            { text = 'Long: 7 stops', help = 'Up to four fights and the boss.', key = '7' },
            { text = 'Very long: 9 stops', help = 'Up to six fights and the boss.', key = '9' },
        },
    },
    {
        default = 1,
        label = 'Requiem: next map',
        help = 'Which map each act after the first is on. You pick the first act\'s yourself. A saved run keeps its own way, and the campaign has maps of its own.',
        key = 'RequiemMaps',
        values = {
            { text = 'Same series', help = 'The maps come in series of five that belong together. The run stays in the one you start with.', key = 'series' },
            { text = 'Choose', help = "After every act, everyone votes on the next act's map: one of each series.", key = 'choose' },
            { text = 'Random', help = "After every act, one of the next act's maps, whichever series it's from.", key = 'random' },
        },
    },
    {
        default = 3,
        label = 'Requiem: number of acts',
        help = 'How many acts it takes to win. Each is played on its own map, starting with act 1. A saved run keeps its own, and the campaign has five.',
        key = 'RequiemActs',
        values = {
            { text = '1', help = 'One map, with the last boss at its end.', key = '1' },
            { text = '2', help = 'About an hour.', key = '2' },
            { text = '3', help = 'About an hour and a half.', key = '3' },
            { text = '4', help = 'About two hours.', key = '4' },
            { text = '5', help = 'A whole series of maps.', key = '5' },
        },
    },
    {
        -- Off for players. dev/requiem.ps1 changes this line in the copy it installs, so keep it as it is.
        default = 1, -- debugging
        label = 'Requiem: debugging',
        help = 'Adds a panel for testing the Requiem mod, and writes more to the log.',
        key = 'RequiemDebug',
        values = {
            { text = 'Off', help = 'Play normally.', key = 'off' },
            { text = 'On', help = 'Show the debug panel. Every player can use it.', key = 'on' },
        },
    },
}

-- The lobby's list of maps leaves out those that no run can start or go on on. Whatever goes wrong with that, the
-- lobby has to work.
pcall(function()
    import('/mods/requiem/modules/ui/MapList.lua').Install()
end)
