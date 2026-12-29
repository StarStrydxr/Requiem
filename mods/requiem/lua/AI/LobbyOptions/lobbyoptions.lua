-- The mod's settings in the lobby. FAF's lobby reads `AIOpts` from every mod that has this file.

AIOpts = {
    {
        -- dev/requiem.ps1 changes this line in the copy it installs, so keep it as it is.
        default = 1, -- mode
        label = 'Requiem: mode',
        help = 'What kind of run it is. Each has a saved run of its own.',
        key = 'RequiemMode',
        values = {
            { text = 'Roguelike', help = 'For one to eight players. Everyone starts with nothing but a commander, and the run ends when the last commander dies.', key = 'roguelike' },
            { text = 'Expedition', help = 'For one player. Take a few things from your vault along, and bring better ones home, if you come home.', key = 'expedition' },
            { text = 'Campaign', help = 'For one player. A story in five chapters, one for each map. You can try a lost fight again.', key = 'campaign' },
        },
    },
    {
        default = 1,
        label = 'Requiem: run',
        help = 'Start a new run, or go on with the one that was saved.',
        key = 'RequiemRun',
        values = {
            { text = 'New', help = "Start a new run. Begin with the map of act 1. A campaign can start at any chapter's.", key = 'new' },
            { text = 'Continue', help = "Go on with the saved run of the player in the first slot, on the map of the act it's in. Everyone takes the same slot and faction as before.", key = 'continue' },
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
            { text = 'Hard', help = 'Nearly a third more enemy. Losing your commander also costs half your Coalition Coins and your newest relic. Winning opens burdens, which make it harder still.', key = 'hard' },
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
        default = 3,
        label = 'Requiem: number of acts',
        help = 'How many acts it takes to win. Each is played on its own map, starting with act 1. A saved run keeps its own, and the campaign has five.',
        key = 'RequiemActs',
        values = {
            { text = '1', help = 'Only The Verge, with the last boss at its end.', key = '1' },
            { text = '2', help = 'As far as The Shelf.', key = '2' },
            { text = '3', help = 'As far as The Furnace.', key = '3' },
            { text = '4', help = 'As far as The Hollow.', key = '4' },
            { text = '5', help = 'All the way to The Crown.', key = '5' },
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
