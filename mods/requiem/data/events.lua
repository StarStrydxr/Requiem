-- Events: a short choice on the route. Each player chooses for themselves.
--
--   id        permanent
--   options   what a player can do. What it does:
--               coins     Coalition Coins gained, or paid if it's below zero. It has to be affordable
--               gamble    { chance, coins }: this many, if they're lucky
--               give      a random one of these that the player doesn't have: tech, relic, module, blueprint
--               pressure  how much stronger the next fight's enemy is. 0.2 is 20%. It adds up over players
--               result    what the player reads afterwards, before what it says by itself
--               flag      only in the campaign, whose events are in data/campaign.lua
--
-- RAS fragments never come from events (MAINTAINING.md, "The rules that must hold").

Events = {
    {
        id = 'depot', name = 'An abandoned depot',
        text = 'Crates, sealed and labelled. Whoever left them meant to come back.',
        options = {
            { label = 'Strip it for parts', text = '30 CC.', coins = 30 },
            { label = 'Search it properly', text = 'A random technology. The next enemy is 20% stronger.', give = 'tech', pressure = 0.2 },
        },
    },
    {
        id = 'smuggler', name = 'A smuggler',
        text = 'He has one crate left, and he would rather not say what is in it.',
        options = {
            { label = 'Buy the crate', text = 'A random relic for 50 CC.', coins = -50, give = 'relic' },
            { label = 'Sell him your spares', text = '20 CC.', coins = 20 },
        },
    },
    {
        id = 'distress', name = 'A distress call',
        text = 'It could be real. It could be bait. It pays either way.',
        options = {
            { label = 'Answer it', text = '60 CC. The next enemy is 25% stronger.', coins = 60, pressure = 0.25 },
            { label = 'Log it and move on', text = '10 CC.', coins = 10 },
        },
    },
    {
        id = 'archive', name = 'An old archive',
        text = 'Most of it is gone. One drawing is still readable.',
        options = {
            { label = 'Copy the drawing', text = 'A random blueprint. The next enemy is 25% stronger.', give = 'blueprint', pressure = 0.25 },
            { label = 'Sell the location', text = '25 CC.', coins = 25 },
        },
    },
    {
        id = 'engineers', name = 'Stranded engineers',
        text = 'They will work for passage, and work well for pay.',
        options = {
            { label = 'Pay them', text = 'A random base module for 70 CC.', coins = -70, give = 'module' },
            { label = 'Give them passage', text = '20 CC.', coins = 20 },
        },
    },
    {
        id = 'echo', name = 'An echo in the gate',
        text = 'The gate offers to send something back twice.',
        options = {
            { label = 'Send 30 CC through', text = 'Half the time, 90 CC come back.', coins = -30, gamble = { 0.5, 90 } },
            { label = 'Shut it down', text = '15 CC for the parts.', coins = 15 },
        },
    },
}
