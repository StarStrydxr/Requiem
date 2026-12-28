# Step 1: the prototype

**The question it answers:** is one short sector fun by itself?

One map (`maps/gatefall_proto`), UEF only, one player. Four fights and a boss, one after another, with no choice of route. It's done when somebody who hasn't seen it finishes a run and wants another go.

## Ready

- [x] The mod loads, and only acts on its own maps
- [x] The commander's upgrade rules, with tests
- [x] The first base is placed at the start

None of these has been seen in the game yet. Run `dev\play.bat` before building on them, and compare it with "What you should see now" in [MAINTAINING.md](../MAINTAINING.md#running-it).

## To do, in this order

1. **Prove a gate works.** After 60 seconds, remove everything the player has, move the playable area to another start position on the map, and give them a new commander and base there. Do it twice in a row. Most of the design rests on this, so try it before anything else.
2. **One fight, start to finish.** "Hold out for five minutes" against waves from army 2, using `Timer` in `/lua/SimObjectives.lua`. Then the gate.
3. **Losing.** The run ends when the commander dies.
4. **Three more fights and a boss.** Destroy a base, kill a target, protect something, and one large enemy for the boss.
5. **Pick one of three.** A reward screen after each fight. About 12 technologies and 10 relics, some of them commander items.
6. **Hide locked upgrades** in the build menu.
7. **Give it to someone** who hasn't heard the idea, and watch without helping.

## Not in step 1

RQ and the merchant, base modules, blueprints, RAS fragments, the route map, other factions, co-op, saving, difficulty, and custom units. Write ideas for these down, and leave them there.
