# Agent notes

Requiem is a roguelike mod for Supreme Commander: Forged Alliance, in FAF's Lua. It should run on the FAF client and on [rts-core-engine](https://github.com/ThomasMonkman/rts-core-engine).

- [README.md](README.md): the rules of the game, as players read them. It defines the terms.
- [MAINTAINING.md](MAINTAINING.md): how it's built, what must hold, and what it relies on in FAF. Read it before changing code.
- [docs/status.md](docs/status.md): what's built, what has been shown to work, and what to do next.
- [docs/wiki](docs/wiki/Home.md): the wiki of The Reclaimed. A change to one of their units changes its page too.
- [CHANGELOG.md](CHANGELOG.md): what's new for players. Add to it, under "Unreleased", in the commit that changes something they notice.

## Rules

- **The owner's rules** (MAINTAINING.md, "The rules that must hold") change only when the owner says so. Anything marked "Proposed" in its Decisions table can be questioned.
- **What's under "Not started" in `docs/status.md` stays unstarted** until the owner asks for it.
- **Content is data.** Numbers and lists go in `mods/requiem/data/`, rules in `modules/`.
- **Everyone's game must agree.** Never loop over a table keyed by units, tables or functions where order matters. In the sim, no clock, no player settings, and random numbers only from `Random.lua`. The interface asks through a `SimCallback`, and the sim checks and decides.
- **Don't change FAF's files.** Extend them in `hook/lua/`, as little as possible.
- **Don't add mod code to rts-core-engine.** General engine improvements go there as their own pull requests, by its own rules.
- **The maps are made by `dev/maps.py`**, out of land from the Neroxis Map Generator, and the icons by `dev/icons.py`. Change those and run them, never what they made.
- **Ids are for ever.** Saved runs name them. If what `Save.lua` packs changes, raise its `Format`.
- **No game files in this repository:** no models, textures, sounds, maps or scripts copied from the game.

## Lua here is not modern Lua

The original game runs a changed Lua 5.0.

- `#` starts a comment. Use `table.getn(t)`.
- There's no `%` operator. Use `math.mod(a, b)`.
- Varargs are `arg`, not `...` in an expression.
- A hook file is added to the end of FAF's file, so it sees that file's locals. Keep its own names inside `do ... end`.
- `import('/mods/requiem/...')` returns the file's globals. Mark everything else `local`.
- Nothing that waits (`WaitSeconds`, `WaitTicks`) can run inside `pcall`, so nothing called from `Run.Update` can wait.
- Reading a global that doesn't exist is an error in the game.
- RTS Core Engine has functions that the original game hasn't: `xpcall`, `select`, `os`, `string.match`, `math.huge` and more. A mod that uses one runs there and dies on the FAF client. `tests/run.py` knows them.
- `SetPlayableArea`, buffs, goals and many other helpers already exist in FAF's Lua. Look there first.

## Checking work

1. `python tests/run.py` (needs `pip install lupa`). It uses stand-ins for the game, so passing it doesn't show that something works in it.
2. `dev\install.bat`, then `python tests/engine.py --engine <your engine>`. It plays whole acts in the real engine without a window, in a few minutes.
3. `dev\play.bat` for anything on screen, and to feel how it plays.
4. `dev/balance.lua` before and after a change to how strong anything is.

Say which of these you did. New rules need a test in the first, and new steps of a run a check in `tests/engine/`.

The mod runs on the player's own engine, as any mod does. Don't make it need a particular build or copy of one.

**A release is made by pushing** a new version in `CHANGELOG.md` (MAINTAINING.md, "Releasing"). Only get one ready when the owner asks for a release.

Commits: `feat:`, `fix:`, `docs:`, `chore:`, as in rts-core-engine, with no co-author lines. Update the documents in the same commit as the rule or number they describe.
