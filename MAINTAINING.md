# Maintaining Requiem

For whoever looks after the mod. Players want the [README](README.md), which also defines the terms used here.

> **Status: just started.** The code that exists is marked in [Files](#files). The rest of this page is the plan it should follow. Both were checked against FAF's Lua (tag 3841) and the RTS Core Engine source on 28 December 2026, but nothing has been run in a game yet. When code and this page disagree, fix whichever is wrong in the same change.

| If you want to | Go to |
|---|---|
| Understand how it fits together | [How it works](#how-it-works), [Files](#files) |
| Add a technology, relic, sector or act | [Adding content](#adding-content) |
| Change prices, income or the starting base | [Balance numbers](#balance-numbers) |
| Know what breaks when FAF updates | [What it relies on](#what-it-relies-on) |
| Avoid desyncs | [Co-op rules for code](#co-op-rules-for-code) |
| Run, test or release it | [Running it](#running-it), [Testing](#testing), [Releasing](#releasing) |
| See what's next and what's unproven | [docs/step-1.md](docs/step-1.md), [Unproven parts](#unproven-parts), [Build order](#build-order) |

## How it works

### One act is one game session

An act is a single game on one large map. Each stop on the route is a **sector** of that map. Moving on means shrinking the playable area to the next sector and gating the commander in there.

It works this way because of two limits:

- **Mods don't load in the main menu.** The mod can't show a route map or a hub until a game has started.
- **Leaving a game closes the co-op connection.** One session per stop would send everyone back to the lobby after every fight.

So players only return to the lobby between acts.

### What happens at a gate

1. The sector's main goal ends. The sim pays RQ and offers rewards.
2. Each player picks. Everyone votes on the next stop.
3. The sim notes each commander's veterancy, then removes all of that player's units with `Destroy()`. Use `Destroy()`, not `Kill()`, so commanders don't explode.
4. The playable area moves to the new sector.
5. For each player, the sim creates a **new** commander at full health with the saved veterancy, then gives it the starting upgrades that player owns.
6. The sim places each player's base and starts the goals.
7. The interface saves the run.

Making a new commander each time is deliberate. It guarantees that no upgrade and no damage survives, without having to undo either.

### Where things are kept

| What | Where | Why |
|---|---|---|
| The run: seed, route, stop, and each player's RQ, items and veterancy | The sim | Every player's game must agree on it |
| What the screens show | Copied from the sim through `Sync` | The interface can't read sim tables |
| The saved run, unlocks and faction progress | Each player's profile, with `SetToCurrentProfile` and `SavePreferences` | It's the only storage a mod has between games |

To continue a run, the host's interface sends its saved run to the sim with a `SimCallback` in the first seconds. The sim checks it, then starts from it. Sending it as a callback means every player receives the same data at the same moment.

Players can edit their own profile. That's fine for a co-op mod against the computer, but the sim must still reject a broken or impossible save instead of crashing.

## Files

The repository is laid out like a FAF vault (`mods/` and `maps/`), so the engine can load it directly. The mod's folder must stay `requiem`, because the mod loads its own files by that path.

| File | What it's for | Now |
|---|---|---|
| **`mods/requiem/`** | | |
| `mod_info.lua` | Name, version and `uid` | Yes |
| `data/upgrades.lua` | Which commander upgrades are banned, allowed, or need fragments | Yes |
| `data/bases.lua` | The starting base at each step, per faction | Yes |
| `data/sectors.lua` | Goals, bonus goals and enemies | Step 1 |
| `data/tech.lua`, `relics.lua` | Technology, relics and commander items | Step 1 |
| `data/modules.lua`, `prices.lua` | Base modules, RQ income and prices | Step 2 |
| `data/difficulty.lua` | Difficulty, modifiers and player scaling | Step 3 |
| `modules/sim/Run.lua` | The run's state, saving and loading | Starts a run, nothing more |
| `modules/sim/Commander.lua` | Starting upgrades, blueprints, fragments, what may be built | The rules, without the gate |
| `modules/sim/Base.lua` | Placing the base | Yes, without modules |
| `modules/sim/Sector.lua`, `Enemies.lua` | Starting and ending a sector, waves and enemy bases | Step 1 |
| `modules/sim/Random.lua` | The mod's only source of random numbers | Step 1 |
| `modules/sim/Rewards.lua` | Offering and giving rewards | Step 1 |
| `modules/sim/Shop.lua` | The merchant | Step 2 |
| `modules/sim/Route.lua` | Building the route, votes | Step 4 |
| `modules/ui/` | The screens: rewards, merchant, route map, saving | From step 1 |
| `hook/lua/` | The few places FAF's own files are extended | `simInit.lua`, `sim/units/ACUUnit.lua` |
| `lua/AI/LobbyOptions/lobbyoptions.lua` | The mod's lobby settings | Step 3 |
| **`maps/requiem_proto/`** | The prototype's map. Borrows Seton's Clutch from your own copy of the game | Yes |
| **`tests/run.py`** | Checks the rules and data without the game | Yes |
| **`dev/play.bat`** | Plays the prototype | Yes |

Released maps will be folders of their own (`requiem_act1.v0001`), uploaded separately.

Keep rules out of `data/` and numbers out of `modules/`. Someone balancing the game shouldn't need to read code.

A map starts a run by having a `requiem = { act = 1 }` table in its scenario file. With the mod switched on, every other map plays as usual.

## The rules that must hold

These four came from the mod's owner. Don't change them as a side effect of something else. `tests/run.py` checks the ones that can be checked without the game.

### 1. Upgrades never survive a gate

The commander arrives at full health with only what its items give. `data/upgrades.lua` gives every upgrade one of three rules:

| Rule | Meaning |
|---|---|
| `start` | An item may give it at the start of every sector |
| `never` | It can't be a starting upgrade. A blueprint unlocks building it during a sector, and the next gate strips it |
| `ras` | Only three RAS fragments give it at the start |

An upgrade that isn't listed can't be given or built, so one that FAF adds stays locked until someone decides about it.

**Building upgrades needs our own check.** FAF's `RestrictEnhancements` has one list for the whole game, so it can't lock an upgrade for one player and not another. The hook on `ACUUnit.OnWorkBegin` asks `Commander.MayBuild` instead. That leaves computer-controlled commanders alone, and always allows names ending in `Remove`, because players need those to swap upgrades.

**The build menu still shows locked upgrades.** Choosing one does nothing. The menu reads `GetRestricted()` in `/lua/enhancementcommon.lua`, which is separate on each player's machine, so the mod's interface can fill it with that player's own locks. That's part of step 1.

At a gate, call `CreateEnhancement` for each name from `Commander.StartingUpgrades`, in order. `CreateEnhancement` doesn't check slots or prerequisites, so that function does: prerequisites come first, and the newer of two items wins a shared slot.

### 2. First-stage RAS takes three fragments

- Only an elite's bonus goal drops a fragment, and each goal drops one at most.
- The merchant, normal rewards, events and Expedition loadouts must never offer one.
- In co-op, every player gets a fragment when the team earns one.
- Second-stage RAS (`ResourceAllocationAdvanced`, Aeon and Seraphim) is never a starting upgrade. Its blueprint doesn't unlock building the first stage either.

### 3. The base never survives a gate

Every sector starts from `data/bases.lua` plus the player's base modules. Free steps stay T1. T2 parts come only from modules.

Mass extractors must stand on deposits. Either build enough deposits into every sector's start area, or create them with `CreateResourceDeposit`. Allow at least six per player, because the last step has six mexes.

### 4. RQ is decided by the sim

The interface only asks. The sim checks the price, the stock and the player's RQ, then sells. The army comes from the command source, never from the message, so no one can spend another player's RQ:

```lua
-- hook/lua/SimCallbacks.lua
Callbacks.RequiemBuy = function(data)
    local army = GetCurrentCommandSourceArmy()
    if not army then return end
    import('/mods/requiem/modules/sim/Shop.lua').Buy(army, data.Slot)
end
```

Kills never pay RQ. If they did, the best way to play would be to stall.

## Adding content

Every entry needs a unique, permanent `id`. Saved runs refer to it, so **never rename or reuse an id**. To retire something, mark it `retired = true` and leave the entry in place.

| To add | Edit | Also check |
|---|---|---|
| A technology | `tech.lua`: id, name, factions, unit categories, price | Its units can be built from something the player already has |
| A relic | `relics.lua`: id, name, text, price, and a buff or a function | Whether it stacks, and with what. What a workshop improves about it |
| A commander item | `relics.lua`, with the upgrade's name | It's marked `start` in `upgrades.lua`. Price T3 engineering and Seraphim's second stages as rare |
| A blueprint | Nothing: every `never` upgrade gets one automatically | |
| A base module | `modules.lua`: the part, and what it replaces | All four factions have the unit |
| A sector | `sectors.lua`: goal, bonus goal, enemies, area name | It works with one player and with eight |
| An act | A new map with named areas, then `sectors.lua` | Start areas, deposits, enemy spawns, and room to gate in |
| A custom unit | `units/`, then `tech.lua` | It loads for every player from the start of the game |

**Custom units can't be created during a game.** Blueprints load before the first tick, so the mod ships every unit and unlocks it later.

**Relics** should use FAF's buff system (`/lua/sim/Buff.lua`). It already handles health, regeneration, damage, range, fire rate, speed, build rate, vision and income, and it works alongside veterancy. Setting a unit's health directly doesn't: veterancy recalculates it.

**Goals** should use `/lua/SimObjectives.lua`, which already shows them in the interface:

| Kind of sector | Function |
|---|---|
| Hold out | `Timer` |
| Protect something | `Protect` |
| Destroy a base or a target | `Kill` |
| Capture | `Capture`, `KillOrCapture` |
| Reach or clear an area | `SpecificUnitsInArea`, `CategoriesInArea` |

## Balance numbers

All starting values. Change them in `data/`, then update the README's tables.

### Income in one act

| Source | RQ |
|---|---|
| Fight | 50 |
| Elite fight | 90 |
| Any bonus goal | 15 |
| Event | About 25 |
| Boss | 120 |

What a player holds on reaching a merchant in act 1, with nothing spent:

| Route | Without bonus goals | With all of them |
|---|---|---|
| Fight, event, merchant at stop 3 | 75 | 90 |
| Fight, fight, merchant at stop 3 | 100 | 130 |
| Fight, fight, fight, merchant at stop 4 | 150 | 195 |
| Fight, fight, elite, merchant at stop 4 | 190 | 235 |
| Fight, elite, elite, merchant at stop 4 | 230 | 275 |

The aim is **one or two purchases per merchant**. If playtesters regularly buy three things, raise prices before cutting income, because small payouts feel worse than high prices.

Boss RQ is spent in the next act, so acts 2 and 3 start 120 richer.

### The base

Mass values from the FAF blueprints. All four factions cost the same for every part listed.

| Part | Mass | | Part | Mass |
|---|---|---|---|---|
| T1 mex | 36 | | T1 point defence | 250 |
| T1 power generator | 75 | | T1 anti-air turret | 150 |
| T1 land factory | 240 | | Radar | 80 |
| T1 air factory | 210 | | Mass storage | 200 |
| T1 engineer | 52 | | T2 mex | 900 |

A T2 mex makes 6 mass a second against a T1 mex's 2, so one module is worth 240 extra mass a minute.

### RAS

| Faction | Mass a second | Energy a second |
|---|---|---|
| UEF | 14 | 2,500 |
| Aeon | 18 | 1,700 |
| Cybran | 12 | 2,700 |
| Seraphim | 16 | 2,000 |

For comparison, a T2 power generator makes 500 energy a second.

### Scaling with players

Starting rules, for `data/difficulty.lua`:

- **Attack lanes:** players divided by two, rounded up.
- **Enemy strength:** the sector's value × difficulty (0.75, 1 or 1.3) × (1 + 0.8 for each player after the first).

Don't raise enemy health for bigger groups. It makes fights longer without making them more interesting.

## Co-op rules for code

Every player's machine runs the whole sim. One different result ends the game in a desync.

- **Never loop over a table whose keys are units, tables or functions** when the order matters. The order can differ between machines ([rts-core-engine issue #284](https://github.com/ThomasMonkman/rts-core-engine/issues/284)). Keep a numbered list and loop over that.
- **Only use random numbers in the sim, through `Random.lua`.** Rolls for the route, rewards and shop come from the run's seed, so a continued run offers the same things.
- **Never use the clock, the player's settings or their language in the sim.** Settings arrive through the lobby or a callback.
- **The interface never changes the run.** It sends a `SimCallback`, and the sim decides.
- **Check every callback.** Assume the data is missing, wrong or sent twice.

## What it relies on

If FAF changes one of these, this is what breaks.

| It relies on | Where | If it changes |
|---|---|---|
| Upgrade names, slots and prerequisites | `/units/UEL0001`, `UAL0001`, `URL0001`, `XSL0001` | New upgrades are locked for everyone until they're listed. Renamed ones stop working |
| `ACUUnit.OnWorkBegin` and `OnWorkFail` | `/lua/sim/units/ACUUnit.lua` | Locked upgrades become buildable |
| `CreateEnhancement` | `/lua/sim/Unit.lua` | Starting upgrades don't appear |
| `GetRestricted`, `RestrictList` | `/lua/enhancementcommon.lua` | The build menu shows locked upgrades |
| `AddRestriction`, `RemoveRestriction` (per army) | `/lua/ScenarioFramework.lua` | Technology unlocks fail |
| `FakeGateInUnit`, `SetPlayableArea` | `/lua/ScenarioFramework.lua` | Gating between sectors fails |
| Goal functions | `/lua/SimObjectives.lua` | Sectors can't start or finish |
| Buffs | `/lua/sim/Buff.lua` | Relics fail |
| `Callbacks`, `GetCurrentCommandSourceArmy` | `/lua/SimCallbacks.lua` | Shop, votes and reward picks fail |
| `OnSync` | `/lua/UserSync.lua` | The mod's screens stay empty |
| `AIOpts` in `lobbyoptions.lua`, read from every installed mod | `/lua/ui/lobby/lobby.lua` | The mod's lobby settings disappear |
| `sandbox` victory condition | `/lua/sim/VictoryCondition` | The game ends when a commander is removed at a gate |

After each FAF release, update your checkout of FAForever/fa and run `python tests/run.py` first. It names any commander upgrade that was added, renamed or removed.

## Running it

You need Supreme Commander: Forged Alliance and the FAF client, installed and each run once. Then, on Windows:

```bat
dev\play.bat
```

The first run downloads RTS Core Engine (about 85 MB) into the `engine` folder, which git ignores. It gets the version for your processor, x64 or ARM, and checks the file before using it. Add a faction (`aeon`, `cybran`, `seraphim`) to play as one other than UEF.

If something goes wrong, the window stays open and says what. If the game itself fails, look in `game.log` in this repository's folder.

**Which engine it uses** is set by four lines near the top of `play.bat`: the version, the build name, and a SHA-256 for each processor. Everyone working on the mod should use the same one, so commit the change when you move to a newer release.

**To use an engine you built yourself**, set `RTS_ENGINE` to its `rts-core-engine.exe` before running `play.bat`. You only need this when you're changing the engine too. Building it is described in [its own guide](https://github.com/ThomasMonkman/rts-core-engine/blob/develop/CONTRIBUTING.md). On an ARM PC that also needs LLVM's `clang` on `PATH`, or the build stops at `ring`.

**On other systems**, download the engine from [its releases](https://github.com/ThomasMonkman/rts-core-engine/releases) and start it with the options on the `"%ENGINE%"` line of that file.

**What you should see now:** your commander on Seton's Clutch with 4 mexes, 4 power generators, a land factory and 2 engineers around it. Ordering any commander upgrade does nothing. `game.log`, in this repository's folder, has the line `Requiem: act 1 starts for army 1 with a base of 11 units`.

Adding `--enable-disk-watch` to the options in `play.bat` reloads files as you edit them, in a local game.

## Testing

### After any change

1. Run the checks that don't need the game. They take under a second:

   ```sh
   pip install lupa
   python tests/run.py
   ```

   With [FAForever/fa](https://github.com/FAForever/fa) cloned beside this repository (or named with `--fa <folder>`), this also compares the mod with FAF's blueprints: every upgrade has a rule, and every base part exists and costs what the README says.

2. Run a sector without a window, from this repository's folder, and look for Lua errors:

   ```sh
   engine/<release>/rts-core-engine --headless-with-ui --vault . --mod <uid from mod_info.lua> \
       --map /maps/requiem_proto/requiem_proto_scenario.lua \
       --player 1 --armies 1 --victory sandbox --seed 1 --ticks 6000 --log run.log
   grep -n ERROR run.log
   ```

   Use `--headless-with-ui`, not `--headless`, once the mod has screens of its own. 6,000 ticks is ten minutes of game time.

3. Run it again with the same seed. The checksums in the log must match.
4. Play it in a window, and gate at least twice once there are gates.

### Before a release

- [ ] `python tests/run.py` passes with FAF's current release
- [ ] Each faction: every upgrade and all damage is gone after a gate, and each `never` upgrade is absent at the start
- [ ] A blueprint lets only its owner build the upgrade
- [ ] Two players with different items see different build menus
- [ ] Three fragments give first-stage RAS, two don't
- [ ] The base matches the table at all six steps, for each faction, with every mex on a deposit
- [ ] Buying without enough RQ, buying twice quickly, and buying an empty slot all do nothing
- [ ] A commander dying ends a solo run, and doesn't end a co-op run while a teammate lives
- [ ] Leave after each stop and continue: same route, items, RQ and shop
- [ ] A save from the previous version still loads, or is refused with a clear message
- [ ] A full act with two players on different computers, with no desync
- [ ] An eight-player act, watching game speed: the slowest computer sets the pace
- [ ] All of it on RTS Core Engine and on the FAF client

## Releasing

1. Raise `version` in `mod_info.lua` (whole numbers only) **and give it a new `uid`**, there and in `dev/play.bat`. The FAF client treats each version as a separate mod. Keep the name and folder the same.
2. If a map changed, raise its folder's version too (`requiem_act1.v0002`). Maps and mod are uploaded separately, so upload maps first.
3. If the saved run's format changed, raise its format number and either convert old saves or refuse them clearly.
4. Update both documents.
5. Leave `maps/requiem_proto` out. It's for development only.
6. Upload to the FAF vault. RTS Core Engine's lobby also downloads missing maps and mods from there.

## The two engines

The mod should be ordinary FAF Lua that runs on both the FAF client and RTS Core Engine. Anything only one engine has must be optional: check that it exists, and play on without it.

| | FAF client | RTS Core Engine |
|---|---|---|
| Armies, enemies included | 16 | 63 |
| Player slots in FAF's lobby | 16 | 16 |
| Custom mesh shaders for elite units | Only by replacing the game's whole shader file | Yes, one file per effect, in its own format |
| Saving in a networked game | Not supported | Not supported |

**Keep the mod out of the engine's repository.** Only general improvements belong there, each as its own small pull request. The most useful one would keep a co-op group connected from one game to the next, so an act change wouldn't go through the lobby.

## Unproven parts

Check these first, because the design depends on them.

| Question | Why it matters | If it fails |
|---|---|---|
| Does removing and recreating commanders mid-game upset FAF's scoring, alerts or defeat checks? | It happens at every gate | Move the same commander and strip each upgrade with its `Remove` version |
| Can the playable area jump between distant sectors cleanly, for several players? | One act per session needs it | One session per stop, with a lobby in between |
| Is a sector fun in 5 to 8 minutes? | The whole format rests on it | Fewer, longer sectors |
| Do eight bases and their enemies fit in one sector? | Sets map size | Split players across linked areas |
| Does a continued run arrive before the first sector starts? | Saving depends on it | Hold the start until it does |

## Build order

| Step | Done when |
|---|---|
| 1. One map, UEF only, four fights and a boss ([what's in it](docs/step-1.md)) | A stranger finishes it and wants another go |
| 2. The gate: stripped commander, fresh base, RQ, merchant | The first four checks under [Before a release](#before-a-release) pass for UEF |
| 3. Two players, then eight | A full act runs without a desync |
| 4. Three acts, all factions, saving between acts | A run can be stopped and continued at any stop |
| 5. Expedition hub, campaign, custom units | Each one ships separately |

Leave step 5 alone until step 1 is fun without it.

## Decisions

Add a line whenever a rule changes, so nobody reopens it by accident.

| Date | Decision | Why |
|---|---|---|
| 2026-12-28 | The commander carries over, its upgrades don't | Owner's decision |
| 2026-12-28 | Banned starting upgrades: laser, tactical missiles, tactical nuke, shields, chrono, splash gun | Owner's decision |
| 2026-12-28 | Only first-stage RAS can be a starting upgrade, and it must be very hard to get | Owner's decision |
| 2026-12-28 | The base is replaced at every gate by one that slowly improves, and rewards can upgrade it | Owner's decision |
| 2026-12-28 | A merchant and a currency | Owner's decision |
| 2026-12-28 | Blueprints can unlock banned upgrades for building during a sector | Owner's decision |
| 2026-12-28 | Teleport and cloak join the banned starting upgrades. T3 engineering doesn't | Owner's decision |
| 2026-12-28 | Commander damage doesn't carry over between sectors | Owner's decision |
| 2026-12-28 | A workshop replaces the repair bay, and the merchant doesn't sell healing | Proposed: healing has no use at full health |
| 2026-12-28 | Dying in co-op costs that sector's rewards, not health | Proposed, for the same reason |
| 2026-12-28 | Three fragments for RAS, from elite bonus goals only | Proposed, not confirmed |
| 2026-12-28 | The mod is called Requiem | Owner's decision |
| 2026-12-28 | One act is one game session | Mods don't load in the main menu, and leaving a game ends the co-op connection |

Still open: the questions under "Still undecided" in the [README](README.md#still-undecided).
