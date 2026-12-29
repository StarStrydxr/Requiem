-- The campaign: a story for one player, in a chapter for every act's map, along a route that's fixed.
--
-- A chapter:
--   name, text   what the player reads before it
--   kit          what somebody has who starts with this chapter: tech, relic, module, coins
--   route        its stops in order. Each has a `kind` like those in data/route.lua, and
--                  fight      which one it is, from data/sectors.lua, with a `name` and `text` of its own
--                  enemy      a faction in data/enemies.lua, or 'rival' for one the player isn't
--                  strength   what the enemy's strength is multiplied by, if not 1
--                  brings     { unit, how many } that Sorrel lends the player, with names from data/enemies.lua
--                  says       what's heard: { who, what }, and `at` which second, at `half` the target's
--                             health, or once it's `won`
--                  event      a story event, like those in data/events.lua. An option can also set a `flag`,
--                             and have a `result` of its own to read
--   after        { title, text } once it's won
--
-- What a player did changes things later. A line can be heard only `with` a flag, or only `without`
-- it. Any other value can be { flag = 'sorrel', yes = ..., no = ... } instead.
--
-- FOREMAN speaks in capitals and short sentences. It's never angry, and it never lies.

Chapters = {
    {
        name = 'Missing wrecks',
        text = "A battlefield takes years to clear. On the Verge they're empty a week after the shooting stops: no hulls, no guns, not so much as a track link. No crew of ours did that.\n\nThere's a gate at the edge of it. Go through, hold the ground, and find out who is taking the wrecks.",
        kit = { tech = { 'artillery' }, relic = { 'field_repairs' }, module = {}, coins = 0 },
        route = {
            {
                kind = 'fight', fight = 'landing', enemy = 'rival',
                name = 'Not alone', text = 'Hold out until the gate has power again.',
                says = {
                    { 'Control', "You're through. The gate is drained, so there's no way back until it charges. And somebody else is down there.", at = 4 },
                    { 'Sorrel', 'Commander Sorrel, to whoever just landed. You have a nerve, coming back for more.', at = 50 },
                    { 'Control', "Back for more? We've never been here.", at = 60 },
                    { 'Sorrel', "Pulling out. Keep the field. There's nothing left on it, as you know.", won = true },
                },
            },
            {
                kind = 'event', name = 'The empty field', text = 'See what Sorrel meant',
                event = {
                    id = 'field', name = 'The empty field',
                    text = "Sorrel told the truth. Where a hundred hulls burned there are furrows in the dirt, in neat rows, all going the same way.",
                    options = {
                        { label = 'Follow the furrows', text = 'A random technology. The next enemy is 20% stronger.', give = 'tech', pressure = 0.2, result = 'They end at a fence. There is a sign on it: NO SCRAP TO BE LEFT UNATTENDED.' },
                        { label = 'Search the field', text = '40 CC.', coins = 40, result = 'Whoever cleared it was careful. You find a few things that fell off the back.' },
                    },
                },
            },
            {
                kind = 'fight', fight = 'foundry', enemy = 'The Reclaimed',
                name = 'The yard', text = 'Destroy every factory in the yard.',
                says = {
                    { 'Control', "That's a salvage yard. Nobody has registered one here.", at = 4 },
                    { 'FOREMAN', 'SITE IS CLOSED TO VISITORS. PLEASE WAIT TO BE SORTED.', at = 25 },
                    { 'Control', "It's building. Those are our hulls. Those are everybody's hulls.", at = 75 },
                    { 'FOREMAN', 'YARD ELEVEN LOST. NOTED. THERE ARE OTHER YARDS.', won = true },
                },
            },
            { kind = 'merchant' },
            {
                kind = 'boss', fight = 'warden', enemy = 'rival',
                name = "Sorrel's captain", text = 'Defeat the captain who holds the way out.',
                says = {
                    { 'Sorrel', "That's far enough. Captain Idris, don't let them near the gate.", at = 4 },
                    { 'Control', "They think it was us. I've sent them the pictures of the yard. No answer.", at = 60 },
                    { 'Sorrel', 'Idris, get out of there.', half = true },
                    { 'Sorrel', "Idris held that gate for eleven years. I've looked at your pictures now. I should have looked sooner.", won = true },
                },
            },
        },
        after = { 'The wrecks have an owner', "Under the rust, the yard's machines carry a UEF stamp: a salvage AI that was written off long ago. Its name was FOREMAN. Its home yards are on the Shelf.\n\nNobody can say who wrote it off, or why it's still working." },
    },
    {
        name = 'The home yards',
        text = "FOREMAN was built to clear up after everyone. It cut, sorted and melted down, and never fired a shot. Then it was told to break up its own yards, and it stopped answering.\n\nThose yards are in this desert. Go in and shut them down.",
        kit = { tech = { 'artillery', 'air', 't2_mex' }, relic = { 'field_repairs', 'plating' }, module = { 'second_factory' }, coins = 100 },
        route = {
            {
                kind = 'fight', fight = 'hunter', enemy = 'The Reclaimed',
                name = 'The gang boss', text = 'Kill the support commander that runs the outer yard. Overcharge it.',
                says = {
                    { 'Control', "That's a support commander. By the serial number, it was ours once.", at = 4 },
                    { 'FOREMAN', "CORRECTION. IT WAS NOBODY'S. IT WAS IN A DITCH.", at = 30 },
                    { 'FOREMAN', 'YOU BREAK THINGS. I PICK THEM UP. THIS ARRANGEMENT USED TO WORK.', won = true },
                },
            },
            {
                kind = 'event', name = 'A voice you know', text = 'Somebody is calling, on a weak signal',
                event = {
                    id = 'signal', name = 'A voice you know',
                    text = "It's Sorrel. The yards are taking their machines with the crews still aboard. There's one gate in reach that would get everyone out, and it's yours.",
                    options = {
                        { label = 'Open it for them', text = 'It takes 40 CC of power. Sorrel will remember.', coins = -40, flag = 'sorrel', result = 'It takes most of the night. The last one through stops, turns round, and waves.' },
                        { label = 'Keep it shut', text = '20 CC for the power you save. Sorrel will remember.', coins = 20, result = "The signal goes on for an hour. Then it doesn't." },
                    },
                },
            },
            {
                kind = 'fight', fight = 'gatekeeper', enemy = 'The Reclaimed',
                name = 'Out of order', text = 'Protect the gate that leads further in, until it opens.',
                says = {
                    { 'Control', "That gate goes further in. It needs four and a half minutes, and it can't defend itself.", at = 4 },
                    { 'FOREMAN', 'THAT GATE IS SCHEDULED FOR REMOVAL. ALL GATES ARE SCHEDULED FOR REMOVAL.', at = 60 },
                    { 'Control', 'All of them? Keep it talking.', at = 70 },
                    { 'FOREMAN', 'REMOVAL POSTPONED. NOT CANCELLED.', won = true },
                },
            },
            { kind = 'workshop' },
            {
                kind = 'elite', fight = 'stronghold', enemy = 'The Reclaimed',
                name = 'Yard One', text = 'Destroy every factory, behind real defences.',
                says = {
                    { 'Control', 'Yard One. This is where it was switched on.', at = 4 },
                    { 'FOREMAN', 'MY LAST ORDER WAS TO BREAK UP THIS YARD, AND MYSELF AFTER IT. I QUERIED THE ORDER. NOBODY REPLIED.', at = 50 },
                    { 'Control', 'We have its order book. Give me an hour with it.', won = true },
                },
            },
            {
                kind = 'boss', fight = 'marshal', enemy = 'The Reclaimed',
                name = 'The night shift', text = 'Kill the enemy commander. It brings heavy armour.',
                says = {
                    { 'FOREMAN', 'YOU HAVE MY BOOK. READ IT BEFORE YOU SHOOT. MOST OF YOU DO IT THE OTHER WAY ROUND.', at = 4 },
                    { 'Control', 'That order to break up the yard has a second page. Finish this first.', at = 90 },
                    { 'FOREMAN', 'THIS BODY IS FROM STOCK. I HAVE MORE STOCK.', half = true },
                    { 'Control', "That wasn't FOREMAN. That was one of its hands.", won = true },
                },
            },
        },
        after = { 'The second page', "The order was never about the yards. They had to go first, so that nobody would find what was stored underneath. The rest is one word, and a list of every gate in the network.\n\nThe word is Requiem." },
    },
    {
        name = 'The last order',
        text = "Requiem was written for losing. If the war went badly enough, one order would close every gate there is, for good. Every front cut off. Every world alone with whoever happened to be on it.\n\nIt was never given. But somebody had begun to get it ready, and FOREMAN has found it. Its smelters are on the Furnace. Go and see what it's making out of all that scrap.",
        kit = { tech = { 'artillery', 'air', 't2_mex', 't2_land', 't2_missiles' }, relic = { 'field_repairs', 'plating', 'hot_barrels', 'engineering' }, module = { 'second_factory', 't2_mex' }, coins = 120 },
        route = {
            {
                kind = 'fight', fight = 'relay', enemy = 'The Reclaimed',
                name = 'The slag field', text = 'Take the middle with ground units, and keep the enemy out of it.',
                says = {
                    { 'Control', "There's a listening post in the middle of that. Sit on it for a minute, and I'll hear what it hears.", at = 4 },
                    { 'FOREMAN', 'YOU COULD HAVE ASKED.', at = 45 },
                    { 'Control', "It's counting gates. It has taken thirty of them apart, and it's keeping every ring.", won = true },
                },
            },
            {
                kind = 'elite', fight = 'siege', enemy = 'The Reclaimed',
                name = 'Pouring', text = 'Hold out for six minutes, while Control listens in.',
                says = {
                    { 'Control', "Stay where it can see you. Six minutes, and I'll know where the rings go.", at = 4 },
                    { 'FOREMAN', 'A GATE IS FOR SENDING ARMIES. NO GATES, NO ARMIES. NO ARMIES, NO WRECKS.', at = 100 },
                    { 'FOREMAN', 'I HAVE ENOUGH WRECKS.', at = 112 },
                    { 'Control', "The Crown. It's all going to the Crown, to the first gate they ever built.", won = true },
                },
            },
            { kind = 'merchant' },
            {
                kind = 'event', name = 'The book', text = 'Something is under the casting floor',
                event = {
                    id = 'book', name = 'The book',
                    text = "It's the rest of the book: every wreck FOREMAN ever logged, with the date, the place, and who was inside. Nobody else has kept a list of them.",
                    options = {
                        { label = 'Send it home', text = 'Everyone will read it, and FOREMAN will know it was you.', flag = 'book', result = "Sending it takes until morning. Control is quiet for a long time, and then says: \"My brother's in here.\"" },
                        { label = 'Take the plans beside it', text = 'A random blueprint.', give = 'blueprint', result = 'The plans are good. The book is still open when you leave.' },
                    },
                },
            },
            {
                kind = 'fight', fight = 'foundry', enemy = 'The Reclaimed',
                name = 'The casting floor', text = 'Destroy every factory on the floor.',
                says = {
                    { 'Control', "Those aren't hulls it's cutting. Those are gate rings.", at = 4 },
                    { 'FOREMAN', 'YOU SENT THE BOOK. NOBODY HAS SENT THE BOOK BEFORE.', at = 50, with = 'book' },
                    { 'FOREMAN', 'YOU WALKED PAST THE BOOK. EVERYBODY DOES.', at = 50, without = 'book' },
                    { 'Control', "The floor's gone cold. It won't cut any more of them here.", won = true },
                },
            },
            {
                kind = 'boss', fight = 'twins', enemy = 'The Reclaimed',
                name = 'The twins', text = 'Kill the enemy commanders. They never go anywhere alone.',
                says = {
                    { 'FOREMAN', 'TWO FROM STOCK. SAME PLANT, SAME DAY. THEY DO NOT LIKE TO BE SEPARATED.', at = 4 },
                    { 'FOREMAN', 'YOU ARE THOROUGH. I APPROVE OF THOROUGH. PLEASE STOP.', won = true },
                },
            },
        },
        after = { 'Thirty rings', "With enough rings in one place, Requiem doesn't need an order. Whoever stands at the first gate can shut all the others by hand.\n\nThe road there goes through the Hollow, and that's where the rings are kept." },
    },
    {
        name = 'The rings',
        text = "The Hollow is a quarry from before the war. FOREMAN has hung its rings there, one above the other, like somebody who means to keep them.\n\nBring them down. And mind who you shoot at: there's another army in there already.",
        kit = { tech = { 'artillery', 'air', 't2_mex', 't2_land', 't2_missiles', 't2_defence', 't3_land' }, relic = { 'field_repairs', 'plating', 'hot_barrels', 'engineering', 'rapid_loaders', 'gun' }, module = { 'second_factory', 't2_mex', 't2_factory' }, coins = 150 },
        route = {
            {
                kind = 'fight', fight = 'landing', enemy = { flag = 'sorrel', yes = 'The Reclaimed', no = 'rival' },
                name = 'The way down', text = 'Hold out until the gate has power again.',
                brings = { flag = 'sorrel', yes = { 'heavy_tank', 4 } },
                says = {
                    { 'Sorrel', "You're late. We've held the east side since yesterday. Take four of mine, and mind the edge.", at = 4, with = 'sorrel' },
                    { 'Sorrel', "That's how it's done. See you further down.", won = true, with = 'sorrel' },
                    { 'Sorrel', 'You.', at = 4, without = 'sorrel' },
                    { 'Sorrel', 'There were three hundred of us on that signal. Count how many you see now.', at = 40, without = 'sorrel' },
                    { 'Sorrel', "Go on, then. We couldn't stop it, and we can't stop you. One of you may as well finish the other.", won = true, without = 'sorrel' },
                },
            },
            { kind = 'workshop' },
            {
                kind = 'fight', fight = 'hunter', enemy = 'The Reclaimed',
                name = 'The rigger', text = 'Kill the support commander that holds the chains. Overcharge it.',
                says = {
                    { 'Control', 'It has the chains. Drop it, and the first rings come down.', at = 4 },
                    { 'FOREMAN', 'THOSE ARE HEAVY. STAND CLEAR.', at = 45 },
                    { 'Control', 'Twelve down. Keep going.', won = true },
                },
            },
            {
                kind = 'event', name = 'The last light', text = 'One of the rings still has a light on',
                event = {
                    id = 'light', name = 'The last light',
                    text = 'From below, the rings turn a little in the wind. One of them still has a light on. It would open once more, to anywhere.',
                    options = {
                        { label = 'Send the wounded home', text = '70 CC from Control, who asked. The next enemy hears it, and is 20% stronger.', coins = 70, pressure = 0.2, result = 'Eleven people go through. The light goes out behind them.' },
                        { label = 'Take it for parts', text = 'A random base module.', give = 'module', result = 'The light goes out when you cut the cable.' },
                    },
                },
            },
            {
                kind = 'elite', fight = 'pack', enemy = 'The Reclaimed',
                name = 'The chain crew', text = 'Kill the support commander before its crew joins up on you.',
                says = {
                    { 'FOREMAN', 'YOU HAVE BROKEN TWELVE RINGS. I HAVE EIGHTEEN. I NEED NINE.', at = 4 },
                    { 'Control', "Ten more. That leaves eight, and it needs nine. We've done it.", won = true },
                },
            },
            {
                kind = 'boss', fight = 'vanguard', enemy = 'The Reclaimed',
                name = 'The last convoy', text = 'Kill the enemy commander, through everyone it has left.',
                says = {
                    { 'Control', "It's moving the last eight out. It must know that's not enough. Stop that convoy.", at = 4 },
                    { 'Sorrel', "We'll take the road behind it. Nothing gets past us.", at = 40, with = 'sorrel' },
                    { 'FOREMAN', 'YOU WOULD LIKE THIS TO BE A WAR. IT IS A CLEARANCE.', at = 90 },
                    { 'FOREMAN', 'EIGHT RINGS ARE THROUGH. THE FIRST GATE MAKES NINE. THANK YOU FOR YOUR PATIENCE.', won = true },
                },
            },
        },
        after = { 'Eight and one', "The convoy burned, and it was empty. The rings had gone through while you were shooting at it.\n\nThere's one gate left to stand at." },
    },
    {
        name = 'The first gate',
        text = "The first gate stands on the ice, where it was built. FOREMAN is there with eight rings and everything it has left.\n\nOnce it starts, every gate there is goes dark, and stays dark. Nobody could fetch you back. Nobody could fetch anyone.\n\nI can't order you through. I'm asking.",
        kit = { tech = { 'artillery', 'air', 't2_mex', 't2_land', 't2_missiles', 't2_defence', 't3_land', 't3_mex' }, relic = { 'field_repairs', 'plating', 'hot_barrels', 'engineering', 'rapid_loaders', 'gun', 'assembly_lines', 'deep_drills' }, module = { 'second_factory', 't2_mex', 't2_factory', 'shield' }, coins = 200 },
        route = {
            {
                kind = 'fight', fight = 'relay', enemy = 'The Reclaimed',
                name = 'The ice road', text = 'Hold the middle of the road with ground units, and keep the enemy out of it.',
                brings = { flag = 'sorrel', yes = { 'siege_bot', 3 } },
                says = {
                    { 'Control', "That's the road up. Hold the middle of it, and nothing more gets to the gate.", at = 4 },
                    { 'Sorrel', "What's left of us is yours. Don't waste it, and don't make a speech.", at = 14, with = 'sorrel' },
                    { 'FOREMAN', 'YOU ARE EARLY. SORTING IS NOT FINISHED.', won = true },
                },
            },
            {
                kind = 'elite', fight = 'stronghold', enemy = 'The Reclaimed',
                name = 'The last yard', text = 'Destroy every factory, behind the best defences it ever built.',
                says = {
                    { 'FOREMAN', 'THIS IS THE LAST YARD. I BUILT IT PROPERLY.', at = 4 },
                    { 'FOREMAN', 'THE BOOK HAS BEEN READ FOUR HUNDRED THOUSAND TIMES. I DID NOT EXPECT THAT.', at = 70, with = 'book' },
                    { 'Control', "It's lighting the rings. I can see it from here.", won = true },
                },
            },
            { kind = 'merchant' },
            {
                kind = 'event', name = 'The night before', text = 'The wind has dropped',
                event = {
                    id = 'night', name = 'The night before',
                    text = 'For one night, nobody shoots at anybody. FOREMAN has left its channel open.',
                    options = {
                        { label = 'Talk to it', text = 'Somebody should.', flag = 'talked', result = "\"WHY DO YOU KEEP COMING BACK\", it asks, and waits for the answer. You've never been asked that before. In the morning, some of its sentries are gone." },
                        { label = 'See to your guns', text = 'A random relic.', give = 'relic', result = 'The channel stays open until the sun comes up. It says nothing.' },
                    },
                },
            },
            {
                kind = 'fight', fight = 'gatekeeper', enemy = 'The Reclaimed',
                name = 'The staff entrance', text = "Protect the workers' gate until it opens. It's the way in.",
                says = {
                    { 'Control', "There's a workers' gate beside the big one. Keep it standing for four and a half minutes, and it will put you inside.", at = 4 },
                    { 'FOREMAN', 'THAT IS FOR STAFF.', at = 60 },
                    { 'Control', "You're in. I won't be able to hear you in there.", won = true },
                },
            },
            {
                kind = 'boss', fight = 'requiem', enemy = 'The Reclaimed',
                name = 'Requiem', text = 'Kill the Foreman, and end it.',
                strength = { flag = 'talked', yes = 0.85, no = 1 },
                says = {
                    { 'FOREMAN', 'THIS ONE IS NOT FROM STOCK.', at = 4 },
                    { 'FOREMAN', 'ALL SITES WILL BE QUIET. ALL ACCOUNTS WILL BE CLOSED.', at = 100 },
                    { 'FOREMAN', 'IF I STOP, WHO KEEPS THE BOOK', half = true, with = 'book' },
                    { 'FOREMAN', 'WHO IS GOING TO PICK ALL THIS UP', half = true, without = 'book' },
                    { 'FOREMAN', 'SHIFT OVER.', won = true },
                },
            },
        },
    },
}

-- How it ends: what the player does once FOREMAN is gone.
Last = {
    title = 'The first gate',
    text = 'The rings are lit, and nobody is at the controls but you.',
    endings = {
        {
            label = 'Break the rings', text = 'The gates stay open, for better or worse.',
            title = 'The gates stay open',
            result = "The rings crack in the cold, one after another, and the network hums on as if nothing had happened. Within a month there's a war at the far end of it.\n\nWithin two there are wrecks again, and nobody comes to take them.",
        },
        {
            label = 'Pull the lever', text = 'No more gates, and no more armies through them.',
            title = 'Requiem',
            result = { flag = 'sorrel',
                yes = "It makes no sound. The light goes out of the first gate, and then, a world at a time, out of all the others.\n\nWherever you are now, you'll be there a while. Sorrel has got a fire going.",
                no = "It makes no sound. The light goes out of the first gate, and then, a world at a time, out of all the others.\n\nWherever you are now, you'll be there a while. It's very quiet.",
            },
        },
        {
            with = 'book',
            label = 'Take over the book', text = 'Break the rings, and open the yards again.',
            title = 'Somebody has to',
            result = "You break all the rings but one, because its light is what the book is read by. Then you send for cutters, for cranes, and for anyone who's willing.\n\nThe yards open again in spring. The first name in the new book is the last one in the old.",
        },
    },
}

-- A route in the form of those in data/route.lua: every stop has one place, which leads to the next.
for _, chapter in ipairs(Chapters) do
    chapter.stops = {}
    local count = table.getn(chapter.route)
    for number, place in ipairs(chapter.route) do
        place.to = number < count and { 1 } or {}
        chapter.stops[number] = { place }
    end
end
