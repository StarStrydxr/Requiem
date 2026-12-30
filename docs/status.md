# Where the mod stands

What's built, what has been shown to work, and what to do next. Update it with every release.

## Built

- [x] The gate: everything is removed, the playable area moves, and a new commander and base arrive
- [x] What players see of a gate: the area that opens, where they arrive, and where the enemy is
- [x] Fifteen maps on land from the Neroxis Map Generator, in three series, for one to eight players against as many opponents
- [x] Four or five sectors on each, of different sizes and kinds of ground, played from either side
- [x] The next act's map from the same series, by vote, or at random, and a lobby that shows only the maps a run can use
- [x] Runs of one to five acts, with five, seven or nine stops
- [x] The route with votes, elites, events, the merchant and the workshop
- [x] Eleven fights of eleven kinds, five elites and five bosses, with fifteen bonus goals
- [x] Settlements, neutral or hostile, with bonus goals of their own
- [x] Four kinds of enemy base that grow with the act and the difficulty, outposts, and engineers that build more of them
- [x] An enemy that grows with every stop of the run, at a pace for each difficulty
- [x] Reinforcements for the enemy when a fight drags on, and longer clocks on Normal and Hard
- [x] A starting base whose defences face the enemy
- [x] Coalition Coins, supplies after every stop, 21 technologies, 32 relics, 7 base modules, blueprints and RAS fragments
- [x] A relic at the start of every act, and one that calls in an airlift
- [x] Bots as teammates, in every mode, and trading with them or other players
- [x] M28AI as a teammate that plays its own fights, and as the enemy's commander
- [x] Screens in the style of the player's faction, with an icon for every technology, relic and kind of stop
- [x] A panel at the top that can be one line, and that's gone while the operation area expands
- [x] The enemy's faction as an option
- [x] The Reclaimed as an enemy: 20 units of the mod's own, T1 and T2, eleven of them in the waves
- [x] Their commander, the Foreman, as a boss, and all 14 T1 buildings, ten of them in enemy bases
- [x] Their T2 land and air factories, HQs and support, which the T1 factories unfold into. Enemy bases have the land HQ from act 2
- [x] All 15 of their other T2 buildings. Four of them are in enemy bases: the T2 turret, flak, shield and artillery
- [x] Their first two ships, a T1 frigate and a T1 submarine. No enemy uses them, because every fight is on land
- [x] A wiki of The Reclaimed, made in `docs/wiki/`
- [x] Three difficulties, and strength that follows the number of players and bots
- [x] A price for losing your commander in co-op, which grows with the difficulty
- [x] Service to each faction, which opens 16 commanders to start as and 8 relics of the factions' own
- [x] Avatars: commanders that players make, with a basic relic and technology
- [x] Eight burdens to stack on Hard, unlocked one at a time
- [x] Expedition: a vault, a hold that takes so much, and a choice after every act to go home or on
- [x] A campaign of five chapters, with four decisions and three endings
- [x] Saving after every stop, and continuing in the same act or the next. Each mode has its own saved run
- [x] A debug panel, a log to follow a run from, and checks after every gate
- [x] Releases that GitHub tests and publishes by itself

## What has been shown, and how

**What's new in v0.4.0 has mostly been tested without the game's own models.** The tests ran on RTS Core Engine built from its source, with FAF 3841, and with stand-ins for the models of the game's units: the right bones in roughly the right places. That shows that the rules, orders and screens work. It doesn't show how a fight goes. The fights of act 1 (`goals_act1`) have passed with the real models since. Run all of `tests/engine.py` once on a computer with the game before a release.

| Shown on RTS Core Engine 0.5.8 with FAF 3841 | How |
|---|---|
| Whole acts, all four factions and all fifteen maps, alone and with eight players | `tests/engine.py`, without fighting: every fight is won with the debug commands |
| Bots build up, buy, choose, and stay out of the votes | `tests/engine.py`, with three and with seven of them |
| Reinforcements and airlifts arrive, land and leave, and every bonus goal of a settlement can be done | `tests/engine.py`, in all five acts |
| Enemy bases stand, engineers build outposts, and outposts make the waves bigger | `tests/engine.py`, in all five acts. That engineers put lost turrets up again is only checked without the game |
| M28AI (version 332) builds a base and an army in every sector, inside it, and survives the gates | `tests/engine.py --m28`, against half the enemy. How well it does at full strength hasn't been measured |
| The lobby's list has only the maps that can be used, and the next map is chosen after a stop | `tests/engine.py`, by asking for the list as the lobby does. Nobody has looked at it in the lobby yet |
| Every fight can be won and lost by its own goal, and every bonus goal be done or failed | `tests/engine.py`, two players |
| What a new fight is about fits into every part of every map: the convoys' roads, the carrier's way, the beacons and the gate | Once by hand, with one player on all fifteen maps and with eight on eight of them |
| The relics and technologies that do something of their own do it, for all four factions | `tests/engine.py`, by measuring it |
| M28AI as the enemy, with every faction and in every kind of fight: it builds, attacks, keeps to its act, its units and its mass, and leaves the mod's guards, trucks and bosses alone | `tests/engine.py --m28`, in acts 1, 3 and 5 |
| Every chapter of the campaign from the briefing to the end, every line in it, and trying again after a death | `tests/engine.py`, without fighting |
| An expedition that goes home, one that's lost, and one that goes on | `tests/engine.py`, without fighting |
| Two computers stay in step through every fight of an act, and through an act with two bots and trades | `tests/engine.py`, two copies over the network. Four went through act 1 once, by hand |
| One player and seven bots against eight opponents don't slow the game down | About 7 ms for a tick of 100 ms, with 900 units and buildings in act 3. With M28 commanding all eight opponents it's 16 to 19 ms |
| The Reclaimed's units arrive, go where they're sent, hit what they should and leave wrecks | `tests/engine.py` for the first two. The rest once by hand, beside FAF's own units |
| The Slipway builds both ships, and they sail, dive, shoot at what they should as hard as they should, sink and leave wrecks | Once by hand, with the game's own models and beside FAF's own ships. One against one, the Mudlark beats or draws with every T1 frigate, and the Gudgeon is level with the submarines |
| Their T2 factories upgrade, allow and forbid each other as FAF's do, and build all nine T2 units | Once by hand. `tests/engine.py` checks the upgrades |
| Their commander and buildings build, shoot, make and store what their blueprints say, and all three factories send their units out | Once by hand, beside the UEF's own. `tests/engine.py` checks that the land buildings stand and that the Foreman is the boss in every act |
| Their other T2 buildings make, shoot, shield, see and mend what their blueprints say, and the Nodder, the Big Ear and the Diving Bell upgrade | Once by hand, without the game's own models. `tests/engine.py` checks that those on land stand, and two of the upgrades |
| Every deposit can be built on, and none is made outside the parts of the map that are played on | `CanBuildStructureAt` in the engine for all fifteen maps, with one player and with eight. `tests/run.py` checks where they are |
| Whole runs in the original game's kind of Lua: every mode, all five acts in a row, every map, and three people with two bots | Once by hand, in Lua 5.0 with the original game's limits and stand-ins for the game around it. It shows that the mod's own code runs there, not what the game makes of it |
| Fights aren't hopeless and don't win themselves | [`dev/balance.lua`](../dev/balance.lua), in all five acts |
| Making an avatar and sending it, the small panel, and the panel gone at a gate | `tests/engine.py`, by clicking through the interface |
| The lobby's options do what they say | A game launched from the lobby once, by hand |

None of that says whether it's any good. **The owner and a friend have won a run of v0.3.0 on Normal, three acts of nine stops, in an hour and a half, and found it really easy.** Every act took them less time than the one before. The bigger bases, the outposts and the enemy's growth are the answer to that, and nobody has played against them yet. Nobody has played an expedition or the campaign either, or with bots, or on the new maps.

## To do next

1. **Install it and run `tests/engine.py`** on a computer with the game, because of the above.
2. **Play an act through, twice, once with a bot.** The first chapter of the campaign is a good one to start with. Write down where it drags, where it's hopeless, and which rewards you never want. The numbers to change are in `mods/requiem/data/`.
3. **Play it with somebody.** Two people, two computers, one whole act.
4. **Try it on the FAF client again.** A friend tried v0.3.0 there, and nothing came on screen: `xpcall`, which every second of a run went through, doesn't exist in the original game. That's fixed in v0.4.0. If something else is wrong, ask for a log with warnings on.
5. **Give it to someone** who hasn't heard the idea. If you can, watch without helping.

### What to look at first

The scripted player in `dev/balance.lua` wins about half of the ordinary fights on Normal: 9 of 15 in act 1, 7 of 15 in acts 2 and 3, and 4 of 10 in acts 4 and 5. It nearly always holds out or protects the gate, kills the hunters half of the time, and seldom takes the middle or destroys a foundry. It hardly uses its commander, never upgrades it, and sends its tanks a few at a time, so a person should do much better. If you don't, the enemy is too strong: `Waves` and `Strength.grows` in `data/opponents.lua` are the first things to turn down. Elites and bosses, Easy and Hard haven't been measured since the enemy got its bases.

The six newer kinds of fight were measured in acts 1 to 3, six times each. It brings the carrier home in four of them, stops the convoys and holds the three hills in two or three, and captures the archive, repairs the gate and destroys the beacons in one or two. Look at the last three first: `Posts` in `data/sectors.lua` is who guards them, and `health` is how much they take.

**Holding out and protecting the gate may be too easy.** Against the waves the bot won all twelve of those in acts 1 to 3, and its commander was hardly scratched. It sits in its base, which now has its defences in front, so a player who goes out to fight may see something else. If they're easy for you too, `Waves` in `data/opponents.lua` makes every fight harder, and `time` in `data/sectors.lua` makes these longer.

## Not started

Custom units as rewards, playing as The Reclaimed, and sixteen players. The first two are described under [Planned](../README.md#planned).
