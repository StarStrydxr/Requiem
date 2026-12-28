# Maintaining Requiem

For whoever looks after the mod. Players want the [README](README.md), which also defines the terms used here.

> **Status: the step 1 prototype works** on RTS Core Engine 0.5.8 with FAF 3841 (28 December 2026). The FAF client hasn't been tried. [Files](#files) marks what exists. The rest of this page is the plan it should follow. When code and this page disagree, fix whichever is wrong in the same change.

| If you want to | Go to |
|---|---|
| Understand how it fits together | [How it works](#how-it-works), [Files](#files) |
| Add a technology, relic, sector or act | [Adding content](#adding-content) |
| Change prices, income or the starting base | [Balance numbers](#balance-numbers) |
| Know what breaks when FAF updates | [What it relies on](#what-it-relies-on) |
| Avoid desyncs | [Co-op rules for code](#co-op-rules-for-code) |
| Run, debug, test or release it | [Running it](#running-it), [Debugging](#debugging), [Testing](#testing), [Releasing](#releasing) |
| See what's next and what's unproven | [docs/step-1.md](docs/step-1.md), [Unproven parts](#unproven-parts), [Build order](#build-order) |

## How it works

### One act is one game session

An act is a single game on one large map. Each stop on the route is a **sector** of that map. Moving on means shrinking the playable area to the next sector and gating the commander in there.

It works this way because of two limits:

- **Mods don't load in the main menu.** The mod can't show a route map or a hub until a game has started.
- **Leaving a game closes the co-op connection.** One session per stop would send everyone back to the lobby after every fight.

So players only return to the lobby between acts.

### What drives a run

`modules/sim/Run.lua` is a state machine. One thread calls `Update` once a second, and nothing it calls may wait:

| Phase | What's going on | What comes next |
|---|---|---|
| `sector` | `Sector.lua` checks the goal and sends waves | `reward`, or `won` after the last sector, or `lost` |
| `reward` | Each player picks (`Rewards.lua`) | `gate`, once everyone has |
| `gate` | A countdown | `moving` |
| `moving` | One second with nothing on the map | `sector` |
| `won`, `lost` | The result is on screen | The score screen |

Because nothing waits, each second runs inside `pcall`. An error is logged and the run goes on, instead of the thread dying and the game standing still. After ten failures in a row it gives up and says so.

A map starts a run by having a `requiem = { act = 1 }` table in its scenario file. It also needs an enemy army called `REQUIEM`, which `ExtraArmies` in the same file adds. The mod sets the victory condition, prebuilt units and no-rush itself, whatever the lobby says. With the mod switched on, every other map plays as usual.

### What happens at a gate

1. The sector's main goal ends. Commanders can't be hurt any more. The sim pays RQ and offers rewards.
2. Each player picks. Everyone votes on the next stop.
3. The sim notes each commander's veterancy, then removes all of that player's units with `Destroy()`. Use `Destroy()`, not `Kill()`, so commanders don't explode.
4. A second later, the playable area moves to the new sector. In the same second, new buildings would touch old ones that are half gone, which FAF's adjacency code can't handle.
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
| `data/sectors.lua` | The sectors: goals, places, waves, rewards | The prototype's five |
| `data/enemies.lua` | Which units the enemy's tanks, factories and so on are, per faction | Yes |
| `data/tech.lua`, `relics.lua` | Technology, relics and commander items | Yes |
| `data/modules.lua`, `prices.lua` | Base modules, RQ income and prices | Step 2 |
| `data/difficulty.lua` | Difficulty, modifiers and player scaling | Step 3 |
| `modules/sim/Run.lua` | The run's phases, gates, and what the interface is told | Yes. Saving is step 4 |
| `modules/sim/Sector.lua` | One sector: its goal and its clock | Yes |
| `modules/sim/Enemies.lua` | The enemy army: placing it, waves, orders | Yes |
| `modules/sim/Commander.lua` | Starting upgrades, blueprints, fragments, what may be built, gating in | Yes. Nothing gives blueprints or fragments yet |
| `modules/sim/Base.lua` | Placing the base | Yes, without modules |
| `modules/sim/Tech.lua`, `Relics.lua` | Who owns what, and what it does | Yes |
| `modules/sim/Rewards.lua` | Offers and picks | Yes |
| `modules/sim/Random.lua` | The mod's only source of random numbers | Yes |
| `modules/sim/Log.lua`, `Debug.lua` | The log, the debug commands, and the checks after a gate | Yes |
| `modules/sim/Shop.lua` | The merchant | Step 2 |
| `modules/sim/Route.lua` | Building the route, votes | Step 4 |
| `modules/ui/` | The panel at the top, the reward cards, the debug panel | Yes |
| `hook/lua/` | The few places FAF's own files are extended | `simInit`, `SimCallbacks`, `ACUUnit`, `gamemain` |
| `lua/AI/LobbyOptions/lobbyoptions.lua` | The mod's lobby settings | Debugging |
| **`maps/requiem_proto/`** | The prototype's map. Borrows Seton's Clutch from your own copy of the game | Yes |
| **`tests/run.py`** | Checks the rules and data without the game | Yes |
| **`tests/engine.py`**, `tests/engine/` | Plays whole runs in the real engine | Yes |
| **`dev/install.bat`** | Copies the mod and map to where the game looks for them, with debugging on | Yes |
| **`dev/play.bat`** | Does that, then starts the prototype on your engine | Yes |
| `dev/READ ME FIRST.txt` | What testers get in the zip | Yes |

Released maps will be folders of their own (`requiem_act1.v0001`), uploaded separately.

Keep rules out of `data/` and numbers out of `modules/`. Someone balancing the game shouldn't need to read code.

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

**The build menu hides locked upgrades.** It reads `GetRestricted()` in `/lua/enhancementcommon.lua`, which is separate on each player's machine, so `modules/ui/Main.lua` fills it with that player's own locks. That only hides them. The hook is what stops them.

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

**A new kind of goal** is an entry in `Goals` in `modules/sim/Sector.lua`: what it places, when it's won or lost, and the line the panel shows. FAF's own `/lua/SimObjectives.lua` isn't used, because its panel only exists in campaign games.

**Enemies that players see coming** need entries a tank can drive from. Nothing checks that for you, so play the sector and watch: an entry on a cliff leaves its wave standing there.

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
| `SetPlayableArea` | `/lua/ScenarioFramework.lua` | Gating between sectors fails |
| `PlayCommanderWarpInEffect`, which shows a commander after 2.1 seconds | `/lua/sim/units/CommandUnit.lua` | Commanders arrive invisible, or their upgrades show before they do |
| `ShouldCreateInitialArmyUnits`, asked by `InitializeArmies` | `/lua/sim/ScenarioUtilities.lua` | The game adds a commander of its own at the start |
| `IgnoreRestrictions` | `/lua/game.lua` | Parts of the starting base vanish |
| `CreateUI` and its `mapGroup` | `/lua/ui/game/gamemain.lua` | The mod has no screens |
| `VictoryForArmy`, `DefeatForArmy`, `EndGame` | `/lua/sim/VictoryCondition` | A finished run doesn't reach the score screen |
| A map folder needs a `.scmap`, `_save.lua`, `_scenario.lua` and `_script.lua` | FAF's `init_faf.lua` | The map isn't in the lobby. The prototype has two stand-ins for this |
| Buffs | `/lua/sim/Buff.lua` | Relics fail |
| `Callbacks`, `GetCurrentCommandSourceArmy` | `/lua/SimCallbacks.lua` | Shop, votes and reward picks fail |
| `AddOnSyncHashedCallback` | `/lua/UserSync.lua` | The mod's screens stay empty |
| `AIOpts` in `lobbyoptions.lua`, read from every installed mod | `/lua/ui/lobby/lobby.lua` | The mod's lobby settings disappear |
| `sandbox` victory condition | `/lua/sim/VictoryCondition` | The game ends when a commander is removed at a gate |

After each FAF release, update your checkout of FAForever/fa and run `python tests/run.py` first. It names any commander upgrade that was added, renamed or removed.

## Running it

Requiem runs on your own engine, like any other mod. You need Supreme Commander: Forged Alliance and the FAF client, installed and each run once, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine/releases).

**`dev\install.bat`** copies `mods/requiem` and `maps/requiem_proto` to your game's folders. Run it again after every change. It uses the FAF client's folder if you've set one there, and otherwise `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. It only ever replaces its own earlier copies. Then turn Requiem on in the Mods Manager and pick the map in a skirmish.

**`dev\play.bat`** does that and starts the prototype straight away, without the lobby. The first time, it asks where your engine is, and remembers the answer in `dev/engine-path.txt`, which git ignores. Setting `RTS_ENGINE` overrides it. You can name a faction, then any of the engine's own options:

```bat
dev\play.bat cybran --speed 2
```

When the game closes, it shows any errors from the log, which is `game.log` in this repository's folder.

**Don't link the game's folder to this repository.** The FAF client can delete a mod folder it wants to replace, and through a link that would be your work.

**Don't use `--vault` on this repository while the mod is installed.** The installed copy is the one that gets used, so you'd be testing old code.

**On other systems**, copy the two folders yourself and start the engine with the options in `dev/requiem.ps1`.

## Debugging

Debugging is off for players, and on in the copy that `dev\install.bat` and `dev\play.bat` install. **Requiem: debugging** in the lobby's options changes it either way. The run reads the setting once, when it starts.

### In the game

**Debug**, beside the panel at the top, opens a window that can win, lose, restart or leave the sector, skip 30 seconds, send a wave, kill every enemy, fill your storage, make your commander safe or nearly dead, and give any technology or relic. It also shows how many errors there have been, and the last lines of the log.

The buttons are listed in `modules/ui/Debug.lua`. What they do is in `modules/sim/Debug.lua`. To add one, add a line to both. Every player can use them, so nobody should have it on in a serious co-op game.

### In the log

| Lines starting | Say |
|---|---|
| `Requiem:` | What happened in the run, with the game's time: arrivals, waves, offers, picks, results |
| `Requiem debug:` | Details, and the result of the checks below |
| `Requiem error:` | Something broke, with where in the code. The run goes on if it can |
| `Requiem state:` | Everything about the run, from **Write state to the log** |

Four seconds after every gate, the mod checks each player: the commander is alive, at full health, with exactly the upgrades its items give; the whole base is there; and nothing is outside the sector. If not, that's a `Requiem error`.

### Playing the same run again

Offers and waves come from the run's seed, which the log names. To repeat a run, put it in the map's scenario file: `requiem = { act = 1, seed = 22606 }`. Take it out again afterwards.

### Stepping through the code

RTS Core Engine has a Lua debugger for VS Code, with breakpoints in both the sim and the interface. Start with `dev\play.bat uef --lua-debug`, and follow [its guide](https://github.com/ThomasMonkman/rts-core-engine/blob/develop/docs/guides/debugging-lua.md). The files it has open are the installed copies.

## Testing

### After any change

1. Run the checks that don't need the game. They take under a second:

   ```sh
   pip install lupa
   python tests/run.py
   ```

   With [FAForever/fa](https://github.com/FAForever/fa) cloned beside this repository (or named with `--fa <folder>`), this also compares the mod with FAF's blueprints: every upgrade has a rule, and every base part exists and costs what the README says.

2. Install it, then play whole runs in the real engine. It takes under a minute and opens no window:

   ```sh
   dev\install.bat
   python tests/engine.py --engine <rts-core-engine.exe>
   ```

   | Test | What it does |
   |---|---|
   | `full_run_uef` and the other three | Goes through all five sectors. Before every gate it damages the commander and gives it a banned upgrade, and after it checks that both are gone. The UEF run is done twice, and must end up identical |
   | `goals` | Ends every kind of sector as a fight would, and loses in both ways |
   | `interface` | Clicks its way through a sector: the panel, the cards, the build menu, the debug panel |

   Name one to run only that one. To see what happened, look in the logs it names at the end.

3. Play it in a window, through at least two gates.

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

### A test version, on GitHub

1. If a version with this number has been released before, raise `version` in `mod_info.lua` and give it a new `uid`, there and in the maps' scripts.
2. Update `dev/READ ME FIRST.txt`, and commit everything.
3. Make the zip, from the commit:

   ```sh
   git archive --format=zip --output Requiem-v1.zip --add-file "dev/READ ME FIRST.txt" HEAD mods maps
   ```

4. Install from that zip, not from the repository, and play through one gate. It's what your testers get.
5. Push, then make a release on GitHub with the tag `v1`, marked as a pre-release, with the zip attached.

To play co-op with a tester, install from the zip too. The copy from `dev\install.bat` isn't identical, and the engine compares them.

### The FAF vault

1. Go through [the list above](#before-a-release).
2. Raise `version` in `mod_info.lua` (whole numbers only) **and give it a new `uid`**, there and in the maps' scripts. The FAF client treats each version as a separate mod. Keep the name and folder the same.
3. If a map changed, raise its folder's version too (`requiem_act1.v0002`). Maps and mod are uploaded separately, so upload maps first.
4. If the saved run's format changed, raise its format number and either convert old saves or refuse them clearly.
5. Update both documents.
6. Leave `maps/requiem_proto` out. It's only for the prototype.
7. Upload to the FAF vault. RTS Core Engine's lobby also downloads missing maps and mods from there.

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
| Does all of it work on the FAF client? | The mod is meant for both | Fix what differs. RTS Core Engine alone would do for the prototype |
| Do gates work with more than two players in one sector? | Two went through all five sectors over a network without a desync, but without fighting | One session per stop, with a lobby in between |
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
| 2026-12-28 | The mod runs on the player's own engine, installed like any other mod | Owner's decision |
| 2026-12-28 | A technology and a relic after every prototype sector | Proposed: with no route yet, there are no elites to give relics |

Still open: the questions under "Still undecided" in the [README](README.md#still-undecided).
