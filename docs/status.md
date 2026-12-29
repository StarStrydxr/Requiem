# Where the mod stands

What's built, what has been shown to work, and what to do next. Update it with every release.

## Built

- [x] The gate: everything is removed, the playable area moves, and a new commander and base arrive
- [x] What players see of a gate: the area that opens, where they arrive, and where the enemy is
- [x] Five maps on land from the Neroxis Map Generator, for one to eight players against as many opponents
- [x] Runs of one to five acts, with five, seven or nine stops
- [x] The route with votes, elites, events, the merchant and the workshop
- [x] Five fights, three elites and five bosses, with bonus goals
- [x] Coalition Coins, supplies after every stop, 15 technologies, 23 relics, 7 base modules, blueprints and RAS fragments
- [x] Screens in the style of the player's faction, with icons
- [x] The enemy's faction as an option
- [x] The Reclaimed as an enemy: 20 units of the mod's own, T1 and T2, eleven of them in the waves
- [x] Their commander, the Foreman, as a boss, and all 14 T1 buildings, four of them in enemy bases
- [x] Their T2 land and air factories, HQs and support, which the T1 factories unfold into. No enemy builds one yet
- [x] Three difficulties, and strength that follows the number of players
- [x] A price for losing your commander in co-op, which grows with the difficulty
- [x] Service to each faction, which opens 16 commanders to start as and 8 relics of the factions' own
- [x] Eight burdens to stack on Hard, unlocked one at a time
- [x] Expedition: a vault, a hold that takes so much, and a choice after every act to go home or on
- [x] A campaign of five chapters, with four decisions and three endings
- [x] Saving after every stop, and continuing in the same act or the next. Each mode has its own saved run
- [x] A debug panel, a log to follow a run from, and checks after every gate
- [x] Releases that GitHub tests and publishes by itself

## What has been shown, and how

| Shown on RTS Core Engine 0.5.8 with FAF 3841 | How |
|---|---|
| Whole acts, all four factions and all five maps, alone and with eight players | `tests/engine.py`, without fighting: every fight is won with the debug commands |
| Every fight can be won and lost by its own goal | `tests/engine.py`, two players |
| Every chapter of the campaign from the briefing to the end, every line in it, and trying again after a death | `tests/engine.py`, without fighting |
| An expedition that goes home, one that's lost, and one that goes on | `tests/engine.py`, without fighting |
| Two computers stay in step through every fight of an act | `tests/engine.py`, two copies over the network. Four went through act 1 once, by hand |
| Eight players with eight opponents don't slow the game down | About 1 ms for a tick of 100 ms, with the players idle |
| The Reclaimed's units arrive, go where they're sent, hit what they should and leave wrecks | `tests/engine.py` for the first two. The rest once by hand, beside FAF's own units |
| Their T2 factories upgrade, allow and forbid each other as FAF's do, and build all nine T2 units | Once by hand. `tests/engine.py` checks the upgrades |
| Their commander and buildings build, shoot, make and store what their blueprints say, and all three factories send their units out | Once by hand, beside the UEF's own. `tests/engine.py` checks that the land buildings stand and that the Foreman is the boss in every act |
| Every deposit can be built on, and none is made outside the parts of the map that are played on | `CanBuildStructureAt` in the engine for all five maps, with one player and with eight. `tests/run.py` checks where they are |
| Fights aren't hopeless and don't win themselves | [`dev/balance.lua`](../dev/balance.lua), in all five acts |
| The lobby's options do what they say | A game launched from the lobby once, by hand |

None of that says whether it's any good. **The owner has played one debug run of v0.2.0. Nobody has played the maps, the longer acts, acts 4 and 5, an expedition or the campaign yet.**

## To do next

1. **Play an act through, twice.** The first chapter of the campaign is a good one to start with. Write down where it drags, where it's hopeless, and which rewards you never want. The numbers to change are in `mods/requiem/data/`.
2. **Play it with somebody.** Two people, two computers, one whole act.
3. **Try it on the FAF client.** Nothing has been run there yet.
4. **Give it to someone** who hasn't heard the idea. If you can, watch without helping.

### What to look at first

The scripted player in `dev/balance.lua` wins about three quarters of the ordinary fights, most sieges, and a fifth of the other elites and bosses. It hardly uses its commander, never upgrades it, and builds nothing but tanks, so a person should do much better. If you don't, the enemy is too strong: `Waves` in `data/opponents.lua` is the first thing to turn down.

## Not started

Custom units as rewards, playing as The Reclaimed, and sixteen players. The first two are described under [Planned](../README.md#planned).
