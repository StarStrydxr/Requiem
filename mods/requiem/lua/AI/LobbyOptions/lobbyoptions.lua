-- The mod's settings in the lobby. FAF's lobby reads `AIOpts` from every mod that has this file.

AIOpts = {
    {
        default = 1,
        label = 'Requiem: run',
        help = 'Start a new run, or go on with the one that was saved.',
        key = 'RequiemRun',
        values = {
            { text = 'New', help = 'Start a new run. Begin with the map of act 1.', key = 'new' },
            { text = 'Continue', help = "Go on with the saved run of the player in the first slot, on the map of the act it's in. Everyone takes the same slot and faction as before.", key = 'continue' },
        },
    },
    {
        default = 2,
        label = 'Requiem: difficulty',
        help = 'How strong the enemy is, and what it costs in co-op to lose your commander.',
        key = 'RequiemDifficulty',
        values = {
            { text = 'Easy', help = "Three quarters of the enemy. Losing your commander costs that sector's rewards.", key = 'easy' },
            { text = 'Normal', help = 'The enemy as intended. Losing your commander also costs half your RQ.', key = 'normal' },
            { text = 'Hard', help = 'Nearly a third more enemy. Losing your commander also costs half your RQ and your newest relic.', key = 'hard' },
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
