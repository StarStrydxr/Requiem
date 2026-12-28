-- The mod's settings in the lobby. FAF's lobby reads `AIOpts` from every mod that has this file.

AIOpts = {
    {
        -- On while the mod is in development. Releases have it off (MAINTAINING.md, "Releasing").
        default = 2,
        label = 'Requiem: debugging',
        help = 'Adds a panel for testing the Requiem mod, and writes more to the log.',
        key = 'RequiemDebug',
        values = {
            { text = 'Off', help = 'Play normally.', key = 'off' },
            { text = 'On', help = 'Show the debug panel. Every player can use it.', key = 'on' },
        },
    },
}
