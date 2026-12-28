# Step 1: the prototype

**The question it answers:** is one short sector fun by itself?

One map (`maps/requiem_proto`), meant for one player. A second can join. Four fights and a boss, one after another, with no choice of route. It's done when somebody who hasn't seen it finishes a run and wants another go.

## Built

- [x] The mod loads like any other, and only acts on its own maps
- [x] The gate: everything is removed, the playable area moves, and a new commander and base arrive
- [x] Five sectors with four kinds of goal: hold out, destroy, hunt, protect
- [x] Waves that grow and come from different sides
- [x] Losing: the commander dies, or what you protect does
- [x] One of three technologies, then one of three relics, after each fight. 12 technologies and 11 relics
- [x] The build menu hides locked units and upgrades
- [x] A debug panel, a log to follow a run from, and checks after every gate

`tests/engine.py` runs all of this on RTS Core Engine, for all four factions. That shows it works, not that it's any good.

## To do

1. **Play it through, twice.** Write down where it drags, where it's hopeless, and which rewards you never want. The numbers to change are in `mods/requiem/data/`.
2. **Try it on the FAF client.** Nothing has been run there yet.
3. **Give it to someone** who hasn't heard the idea. The first test version is `v1`, under Releases on GitHub. If you can, watch without helping.

### What to look at first

With no orders at all, a UEF commander got through the first sector with just under half its health, and died after 3 to 5 minutes in each of the others. So the pressure is real, but nobody has yet measured how much a normal player has to spare.

## Not in step 1

RQ and the merchant, base modules, blueprints, RAS fragments, the route map, co-op, saving, difficulty, and custom units. Write ideas for these down, and leave them there.
