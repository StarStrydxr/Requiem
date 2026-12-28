# Where the mod stands

What's built, what has been shown to work, and what to do next. Update it with every release.

## Built

- [x] The gate: everything is removed, the playable area moves, and a new commander and base arrive
- [x] Three acts on generated maps, for one to eight players against as many opponents
- [x] The route with votes, elites, events, the merchant and the workshop
- [x] Five fights, three elites and three bosses, with bonus goals
- [x] RQ, 15 technologies, 15 relics, 7 base modules, blueprints and RAS fragments
- [x] Three difficulties, and strength that follows the number of players
- [x] A price for losing your commander in co-op, which grows with the difficulty
- [x] Saving after every stop, and continuing in the same act or the next
- [x] A debug panel, a log to follow a run from, and checks after every gate
- [x] Releases that GitHub tests and publishes by itself

## What has been shown, and how

| Shown on RTS Core Engine 0.5.8 with FAF 3841 | How |
|---|---|
| Whole acts, all four factions, alone and with eight players | `tests/engine.py`, without fighting: every fight is won with the debug commands |
| Every fight can be won and lost by its own goal | `tests/engine.py`, two players |
| Two computers stay in step through every fight of an act | `tests/engine.py`, two copies over the network. Four went through act 1 once, by hand |
| Eight players with eight opponents don't slow the game down | About 1 ms for a tick of 100 ms, with the players idle |
| Fights aren't hopeless and don't win themselves | [`dev/balance.lua`](../dev/balance.lua). With no orders, the commander dies in 20 of the 27 fights, after 2½ to 7 minutes |

None of that says whether it's any good. **No person has played these three acts yet.**

## To do next

1. **Play an act through, twice.** Write down where it drags, where it's hopeless, and which rewards you never want. The numbers to change are in `mods/requiem/data/`.
2. **Play it with somebody.** Two people, two computers, one whole act.
3. **Try it on the FAF client.** Nothing has been run there yet.
4. **Give it to someone** who hasn't heard the idea. If you can, watch without helping.

### What to look at first

The scripted player in `dev/balance.lua` wins two thirds of the ordinary fights, most sieges, and hardly any other elite or boss. It hardly uses its commander, never upgrades it, and builds nothing but tanks, so a person should do much better. If you don't, the enemy is too strong: `Waves` in `data/opponents.lua` is the first thing to turn down.

## Not started

Expedition, the campaign, faction progress, modifiers, custom units, and sixteen players. They're described under [Planned](../README.md#planned). Leave them until the acts are fun without them.
