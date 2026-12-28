# Agent notes

Gatefall is a roguelike mod for Supreme Commander: Forged Alliance, in FAF's Lua. It should run on the FAF client and on [rts-core-engine](https://github.com/ThomasMonkman/rts-core-engine).

- [README.md](README.md): the rules of the game, as players read them. It defines the terms.
- [MAINTAINING.md](MAINTAINING.md): how it's built, what must hold, and what it relies on in FAF. Read it before changing code.
- [docs/step-1.md](docs/step-1.md): what to work on now, in order.

## Rules

- **The owner's rules** (MAINTAINING.md, "The rules that must hold") change only when the owner says so. Anything marked "Proposed" in its Decisions table can be questioned.
- **Stay inside the current step.** Don't build ahead of `docs/step-1.md`.
- **Content is data.** Numbers and lists go in `mods/gatefall/data/`, rules in `modules/`.
- **Everyone's game must agree.** Never loop over a table keyed by units, tables or functions where order matters. In the sim, no clock, no player settings, and random numbers only from `Random.lua`. The interface asks through a `SimCallback`, and the sim checks and decides.
- **Don't change FAF's files.** Extend them in `hook/lua/`, as little as possible.
- **Don't add mod code to rts-core-engine.** General engine improvements go there as their own pull requests, by its own rules.
- **No game files in this repository:** no models, textures, sounds, maps or scripts copied from the game.

## Lua here is not modern Lua

The original game runs a changed Lua 5.0.

- `#` starts a comment. Use `table.getn(t)`.
- There's no `%` operator. Use `math.mod(a, b)`.
- Varargs are `arg`, not `...` in an expression.
- A hook file is added to the end of FAF's file, so it sees that file's locals. Keep its own names inside `do ... end`.
- `import('/mods/gatefall/...')` returns the file's globals. Mark everything else `local`.
- `SetPlayableArea`, buffs, goals and many other helpers already exist in FAF's Lua. Look there first.

## Checking work

`python tests/run.py` (needs `pip install lupa`), then `dev\play.bat`. The tests use stand-ins for the game, so passing them doesn't show that something works in it. Say which of the two you did.

Commits: `feat:`, `fix:`, `docs:`, `chore:`, as in rts-core-engine, with no co-author lines. Update the documents in the same commit as the rule or number they describe.
