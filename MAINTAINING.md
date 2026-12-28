# Maintaining Requiem

For whoever looks after the mod. Players want the [README](README.md), which also defines the terms used here.

> **Status:** everything described here is built and runs on RTS Core Engine 0.5.8 with FAF 3841 (28 December 2026), except where it says "planned". The FAF client hasn't been tried. [docs/status.md](docs/status.md) says what has been shown and how. When code and this page disagree, fix whichever is wrong in the same change.

| If you want to | Go to |
|---|---|
| Understand how it fits together | [How it works](#how-it-works), [Files](#files) |
| Add a technology, relic, fight, event or map | [Adding content](#adding-content) |
| Change prices, income or the starting base | [Balance numbers](#balance-numbers) |
| Know what breaks when FAF updates | [What it relies on](#what-it-relies-on) |
| Avoid desyncs | [Co-op rules for code](#co-op-rules-for-code) |
| Run, debug, test or release it | [Running it](#running-it), [Debugging](#debugging), [Testing](#testing), [Releasing](#releasing) |
| See what's next and what's unproven | [docs/status.md](docs/status.md), [Unproven parts](#unproven-parts) |

## How it works

### One act is one game session

An act is a single game on one large map with four **sectors**. Each stop with a fight uses one of them. Moving on means moving the playable area to the next sector and gating the commander in there. The other stops, such as the merchant, are only a screen.

It works this way because of two limits:

- **Mods don't load in the main menu.** The mod can't show a route map or a hub until a game has started.
- **Leaving a game closes the co-op connection.** One session per stop would send everyone back to the lobby after every fight.

So players only return to the lobby between acts.

### What drives a run

`modules/sim/Run.lua` is a state machine. One thread calls `Update` once a second, and nothing it calls may wait:

| Phase | What's going on | What comes next |
|---|---|---|
| `starting` | The first second, so that a seed can arrive | `sector` |
| `waiting` | Continuing: the first player's interface sends the saved run | `route`, `moving` for a new act, or `refused` |
| `sector` | A fight. `Sector.lua` runs its clock, its goals and the waves | `stop`, or `lost` |
| `stop` | Everyone has something on screen: rewards, the merchant, a workshop or an event | `route`, once everyone is done |
| `route` | Everyone votes. The run has just been saved | `gate` before a fight, `stop` for anything else, or `won` after a boss |
| `gate` | A countdown | `moving` |
| `moving` | One second with nothing on the map | `sector` |
| `won`, `lost`, `refused` | The result is on screen | The score screen |

Because nothing waits, each second runs inside `pcall`. An error is logged and the run goes on, instead of the thread dying and the game standing still. After ten failures in a row it gives up and says so.

**Everything a player is asked is a screen** (`modules/sim/Screens.lua`): a title, a text, and choices. Rewards, the merchant, the workshop, events and the vote are all made of them, so the interface only knows how to draw one thing. A screen's `OnPick` does what was chosen and can return the next screen.

A map starts a run by having a `requiem = { act = 1 }` table in its scenario file. The mod sets the victory condition, prebuilt units and no-rush itself, whatever the lobby says. With the mod switched on, every other map plays as usual.

### What happens at a gate

1. The fight's main goal ends. Commanders can't be hurt any more. The sim pays RQ and offers rewards.
2. Each player picks. The run is saved. Everyone votes on the next stop.
3. The sim notes each commander's veterancy, then removes all of that player's units with `Destroy()`. Use `Destroy()`, not `Kill()`, so commanders don't explode.
4. A second later, the playable area moves to the new sector. In the same second, new buildings would touch old ones that are half gone, which FAF's adjacency code can't handle.
5. For each player, the sim creates a **new** commander at full health with the saved veterancy, then gives it the starting upgrades that player owns.
6. The sim places each player's base, then the opponents and the goal.

Making a new commander each time is deliberate. It guarantees that no upgrade and no damage survives, without having to undo either.

### Where things are kept

| What | Where | Why |
|---|---|---|
| The run: seed, route, stop, and each player's RQ, items and veterancy | The sim | Every player's game must agree on it |
| What the screens show | Copied from the sim through `Sync` | The interface can't read sim tables |
| The saved run | The profile of the player in the first slot, under `RequiemRun` | It's the only storage a mod has between games |

`Save.Pack` turns the run into a plain table, which goes to the interface once, and `modules/ui/Saves.lua` keeps it. To continue, that interface sends it back with a `SimCallback`, so every player's game receives the same data at the same moment, and `Save.Unpack` checks it and starts from it.

Players can edit their own profile. That's fine for a co-op mod against the computer, but a broken or impossible save has to be refused with a reason, not crash. If you change what's in it, raise `Format` in `Save.lua`.

### The opponents

`modules/sim/Enemies.lua` runs up to eight armies, `REQUIEM_1` to `REQUIEM_8`, which every map adds with `ExtraArmies`. In a fight there's one for each player. Each gets a base from the fight's data, a random faction and a random style, and sends waves of units worth a certain mass, for as long as it has a factory. Eight players and eight opponents are 16 armies, which is all the original game has.

They aren't FAF's AI. They don't build or gather, because a fight lasts five minutes and has to be as hard as its data says.

### The maps

`dev/maps.py` makes the three maps from nothing: ground, water, textures, trees, mass points and markers. Each sector has places for eight players on one side and eight opponents on the other, and the mod shrinks it to what the group needs (`modules/sim/Places.lua`). The markers' names are explained at the top of `dev/maps.py`.

Don't edit the maps by hand. Change `dev/maps.py` and run it, and it checks that land units can reach every place. It names the game's textures and props but copies none.

## Files

The repository is laid out like a FAF vault (`mods/` and `maps/`), so the engine can load it directly. The mod's folder must stay `requiem`, because the mod loads its own files by that path.

| File | What it's for |
|---|---|
| **`mods/requiem/`** | |
| `mod_info.lua` | Name, version and `uid` |
| `data/upgrades.lua` | Which commander upgrades are banned, allowed, or need fragments |
| `data/bases.lua`, `modules.lua` | The starting base at each step, and what base modules change |
| `data/tech.lua`, `relics.lua` | Technology, relics and commander items, with their prices |
| `data/route.lua` | The shape of an act, what each kind of stop pays, what a death costs, and the merchant's stock |
| `data/sectors.lua` | The fights, elites and bosses, and the bonus goals |
| `data/events.lua` | The events |
| `data/opponents.lua`, `enemies.lua` | Styles, wave sizes and difficulty, and which unit each faction uses |
| `modules/sim/Run.lua` | The run's phases, gates, pay, and what the interface is told |
| `modules/sim/Route.lua`, `Screens.lua` | The route and votes, and what players are being asked |
| `modules/sim/Sector.lua`, `Goals.lua`, `Places.lua` | One fight: its clock, its goals, and where things are on the map |
| `modules/sim/Enemies.lua` | The opponents: bases, waves, orders |
| `modules/sim/Commander.lua` | Starting upgrades, blueprints, fragments, what may be built, gating in |
| `modules/sim/Base.lua`, `Modules.lua`, `Tech.lua`, `Relics.lua`, `Wallet.lua` | What each player has, and what it does |
| `modules/sim/Goods.lua` | Everything that can be given to a player, asked for in one way |
| `modules/sim/Rewards.lua`, `Shop.lua`, `Workshop.lua`, `Events.lua` | The screens that give it |
| `modules/sim/Deaths.lua` | What losing a commander takes, and the screen that says so |
| `modules/sim/Save.lua` | Packing a run, and checking one that comes back |
| `modules/sim/Random.lua` | The mod's only source of random numbers |
| `modules/sim/Log.lua`, `Debug.lua` | The log, the debug commands, and the checks after a gate |
| `modules/ui/` | The panel at the top, the screens, the saved run, the debug panel |
| `hook/lua/` | The few places FAF's own files are extended: `simInit`, `SimCallbacks`, `ACUUnit`, `gamemain` |
| `lua/AI/LobbyOptions/lobbyoptions.lua` | The mod's lobby settings |
| **`maps/requiem_act1.v0001/`** and the others | The maps. Made by `dev/maps.py` |
| **`tests/run.py`** | Checks the rules and data without the game |
| **`tests/engine.py`**, `tests/engine/` | Plays whole acts in the real engine |
| **`dev/install.bat`**, `play.bat` | Install the mod from here with debugging on, and start an act |
| **`dev/release.bat`**, `release.py` | Get a release ready, and check and pack it |
| `dev/maps.py`, `balance.lua` | Make the maps, and measure how hard the fights are |
| `dev/READ ME FIRST.txt` | What players get in the zip |
| **`.github/workflows/`** | Tests on every push, and releases |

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
- The merchant, normal rewards and events must never offer one. Neither must Expedition loadouts, once there are any.
- In co-op, every player whose commander lives gets one when the goal is done.
- Second-stage RAS (`ResourceAllocationAdvanced`, Aeon and Seraphim) is never a starting upgrade. Its blueprint doesn't unlock building the first stage either.

### 3. The base never survives a gate

Every sector starts from `data/bases.lua` plus the player's base modules. Free steps stay T1. T2 parts come only from modules.

Mass extractors must stand on deposits. `dev/maps.py` puts six at every player's place, because the last step has six mexes. The bonus goal "expand" asks for seven, so it takes one from further out.

### 4. RQ is decided by the sim

The interface only sends which choice was clicked, and on which screen. The sim checks that this player has that screen, that the choice is on it and can be afforded, and does it. The army comes from the command source, never from the message, so no one can spend another player's RQ:

```lua
-- hook/lua/SimCallbacks.lua
Callbacks.RequiemPick = function(data)
    local army = GetCurrentCommandSourceArmy()
    if army and data and ScenarioInfo.requiem then
        if import(Requiem .. 'Screens.lua').Pick(army, data.Number, data.Choice) then
```

Kills never pay RQ. If they did, the best way to play would be to stall.

## Adding content

Every entry needs a unique, permanent `id`. Saved runs refer to it, so **never rename or reuse an id**. The top of each data file explains its fields.

| To add | Edit | Also check |
|---|---|---|
| A technology | `tech.lua`: units, price, what it needs, and from which act | Its units can be built from something the player already has |
| A relic | `relics.lua`: a buff, more damage, a commander upgrade, or an effect in `modules/sim/Relics.lua` | What a workshop makes of it. That it does something: `tests/engine/goals.lua` measures a few |
| A commander item | `relics.lua`, with the upgrade's name for each faction | It's marked `start` in `upgrades.lua` |
| A blueprint | Nothing: every `never` upgrade is one. Its name is in `upgrades.lua` | |
| A base module | `modules.lua`: parts to add or replace | All four factions have the unit |
| A fight | `sectors.lua`: its goal, and every opponent's base | `dev/balance.lua`, with one player and with four |
| A bonus goal | `sectors.lua` and `Bonus` in `Goals.lua` | It can be done in the fights it goes with |
| An event | `events.lua` | One option costs nothing. It never gives a fragment |
| A style of opponent | `opponents.lua` | It sends something in all three acts |
| A stop, or another shape of route | `route.lua` | Every place can be reached, and stop 4 has no fight: there are only four sectors |
| A map | `ACTS` in `dev/maps.py` | The act needs a boss in `sectors.lua`, and `Acts` in `Run.lua` |
| A custom unit (planned) | `units/`, then `tech.lua` | It loads for every player from the start of the game |

**Custom units can't be created during a game.** Blueprints load before the first tick, so the mod ships every unit and unlocks it later.

**Relics** should use FAF's buff system (`/lua/sim/Buff.lua`). It handles health, regeneration, range, fire rate, speed, build rate, vision and income, and it works alongside veterancy. Setting a unit's health directly doesn't: veterancy recalculates it. **Not for damage:** FAF's `Damage` buff changes a number that projectiles don't look at, so a relic's `damage` goes through `AddDamageMod` instead.

**A new kind of goal** is an entry in `Main` in `modules/sim/Goals.lua`: what it places, when it's won or lost, and the line the panel shows. FAF's own `/lua/SimObjectives.lua` isn't used, because its panel only exists in campaign games.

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

### Losing a commander in co-op

`Deaths` in `data/route.lua` says what each difficulty takes: a share of the player's RQ, and how many of their newest relics. The sector's rewards are gone on all of them. Each difficulty has to cost more than the one below it, and `tests/run.py` checks that. The lobby's texts, the README's table and `dev/READ ME FIRST.txt` name the costs too.

### The base

Mass values from the FAF blueprints. All four factions cost the same for every part listed.

| Part | Mass | | Part | Mass |
|---|---|---|---|---|
| T1 mex | 36 | | T1 point defence | 250 |
| T1 power generator | 75 | | T1 anti-air turret | 150 |
| T1 land factory | 240 | | Radar | 80 |
| T1 air factory | 210 | | Mass storage | 200 |
| T1 engineer | 52 | | Energy storage | 250 |
| T2 mex | 900 | | | |

A T2 mex makes 6 mass a second against a T1 mex's 2, so one module is worth 240 extra mass a minute.

The energy storage is there because a commander needs 7,500 energy to overcharge, more than it can hold by itself, and overcharging is how players kill a support commander.

### RAS

| Faction | Mass a second | Energy a second |
|---|---|---|
| UEF | 14 | 2,500 |
| Aeon | 18 | 1,700 |
| Cybran | 12 | 2,700 |
| Seraphim | 16 | 2,000 |

For comparison, a T2 power generator makes 500 energy a second.

### The enemy

All in `data/opponents.lua`. A wave's mass is what `Waves` says for the act and the wave's number, times the **strength** of the fight, which the log names when it starts:

> difficulty (0.75, 1 or 1.3) × kind (fight 1, elite 1.35, boss 1.2) × 0.1 more for every stop after the first × players × events

- **Players:** each opponent of a group is a little weaker, (1 + 0.8 for every player after the first) ÷ players, because players help each other.
- **Events** can make the next fight stronger. What each player chose adds up, shared between the opponents.

`dev/balance.lua` puts a plain scripted player into every fight of an act and logs how it went. How to run it is at its top. Compare before and after a change, with a few seeds, because one fight says little. On normal, it now wins two thirds of the ordinary fights, most sieges, and hardly any other elite or boss.

Don't raise enemy health for bigger groups. It makes fights longer without making them more interesting.

## Co-op rules for code

Every player's machine runs the whole sim. One different result ends the game in a desync.

- **Never loop over a table whose keys are units, tables or functions** when the order matters. The order can differ between machines ([rts-core-engine issue #284](https://github.com/ThomasMonkman/rts-core-engine/issues/284)). Keep a numbered list and loop over that.
- **Only use random numbers in the sim, through `Random.lua`.** Rolls for the route, rewards, shop and waves come from the run's seed, and where the numbers were is part of the saved run.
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
| `AddDamageMod`, and `Blueprint` on a weapon | `/lua/sim/Weapon.lua` | Hot barrels does nothing |
| `SetDeathWeaponEnabled` | `/lua/sim/Unit.lua` | Killing an enemy commander up close kills yours too |
| `GetRestricted`, `RestrictList` | `/lua/enhancementcommon.lua` | The build menu shows locked upgrades |
| `AddRestriction`, `RemoveRestriction` (per army) | `/lua/ScenarioFramework.lua` | Technology unlocks fail |
| `SetPlayableArea` | `/lua/ScenarioFramework.lua` | Gating between sectors fails |
| `PlayCommanderWarpInEffect`, which shows a commander after 2.1 seconds | `/lua/sim/units/CommandUnit.lua` | Commanders arrive invisible, or their upgrades show before they do |
| `ShouldCreateInitialArmyUnits`, asked by `InitializeArmies` | `/lua/sim/ScenarioUtilities.lua` | The game adds a commander of its own at the start |
| `IgnoreRestrictions` | `/lua/game.lua` | Parts of the starting base vanish |
| `CreateUI` and its `mapGroup` | `/lua/ui/game/gamemain.lua` | The mod has no screens |
| `VictoryForArmy`, `DefeatForArmy`, `EndGame` | `/lua/sim/VictoryCondition` | A finished run doesn't reach the score screen |
| A map folder needs a `.scmap`, `_save.lua`, `_scenario.lua` and `_script.lua` | FAF's `init_faf.lua` | The maps aren't in the lobby |
| `ExtraArmies` in a scenario file | The lobby and the engine | There are no opponents, and the run says so and doesn't start |
| Buffs | `/lua/sim/Buff.lua` | Relics fail |
| `Callbacks`, `GetCurrentCommandSourceArmy` | `/lua/SimCallbacks.lua` | Every pick and vote fails |
| `SetToCurrentProfile`, `GetFromCurrentProfile`, `SavePreferences` | `/lua/user/prefs.lua` | Runs aren't saved |
| `AddOnSyncHashedCallback` | `/lua/UserSync.lua` | The mod's screens stay empty |
| `AIOpts` in `lobbyoptions.lua`, read from every installed mod | `/lua/ui/lobby/lobby.lua` | The mod's lobby settings disappear |
| `sandbox` victory condition | `/lua/sim/VictoryCondition` | The game ends when a commander is removed at a gate |

After each FAF release, update your checkout of FAForever/fa and run `python tests/run.py` first. It names any commander upgrade that was added, renamed or removed.

## Running it

Requiem runs on your own engine, like any other mod. You need Supreme Commander: Forged Alliance and the FAF client, installed and each run once, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine/releases).

**`dev\install.bat`** copies the mod and its maps to your game's folders. Run it again after every change. It uses the FAF client's folder if you've set one there, and otherwise `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. It only ever replaces its own earlier copies. Then turn Requiem on in the Mods Manager and pick an act's map in a skirmish.

**`dev\play.bat`** does that and starts an act straight away, without the lobby. The first time, it asks where your engine is, and remembers the answer in `dev/engine-path.txt`, which git ignores. Setting `RTS_ENGINE` overrides it. You can name an act and a faction, then any of the engine's own options:

```bat
dev\play.bat 2 cybran --speed 2
```

When the game closes, it shows any errors from the log, which is `game.log` in this repository's folder.

**Don't link the game's folder to this repository.** The FAF client can delete a mod folder it wants to replace, and through a link that would be your work.

**Don't use `--vault` on this repository while the mod is installed.** The installed copy is the one that gets used, so you'd be testing old code.

**On other systems**, copy the folders yourself and start the engine with the options in `dev/requiem.ps1`.

## Debugging

Debugging is off for players, and on in the copy that `dev\install.bat` and `dev\play.bat` install. **Requiem: debugging** in the lobby's options changes it either way. The run reads the setting once, when it starts.

### In the game

**Debug**, beside the panel at the top, opens a window that can win, lose, restart or leave the fight, skip 30 seconds, send a wave, kill every enemy, fill your storage, make your commander safe or nearly dead, and give RQ, a fragment, or any technology, relic or base module. It also shows how many errors there have been, and the last lines of the log.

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

The route, offers and waves come from the run's seed, which the log names. To repeat a run, put it in the installed map's scenario file: `requiem = { act = 1, seed = 22606 }`. Take it out again afterwards.

### Stepping through the code

RTS Core Engine has a Lua debugger for VS Code, with breakpoints in both the sim and the interface. Start with `dev\play.bat 1 uef --lua-debug`, and follow [its guide](https://github.com/ThomasMonkman/rts-core-engine/blob/develop/docs/guides/debugging-lua.md). The files it has open are the installed copies.

## Testing

### After any change

1. Run the checks that don't need the game. They take a few seconds, and GitHub runs them too after every push:

   ```sh
   pip install lupa
   python tests/run.py
   ```

   With [FAForever/fa](https://github.com/FAForever/fa) cloned beside this repository (or named with `--fa <folder>`), this also compares the mod with FAF's blueprints: every upgrade has a rule, and every base part exists and costs what the README says.

2. Install it, then play whole acts in the real engine. It takes about a minute and opens no window:

   ```sh
   dev\install.bat
   python tests/engine.py --engine <rts-core-engine.exe>
   ```

   | Test | What it does |
   |---|---|
   | `full_run_...` | Goes through an act: every faction, every kind of stop, all three acts, and once with eight players. Before every gate it damages the commander and gives it a banned upgrade, and after it checks that both are gone. It also saves the run and continues it |
   | `goals_act1` to `3` | Ends every fight of an act as a player would, and loses in the two ways there are. Act 1 is done twice, and must go exactly the same |
   | `interface` | Clicks its way through a fight: the panel, the cards, the build menu, the debug panel, the saved run |
   | `two_computers` | Plays the fights on two copies of the engine over the network, which must agree |

   Name one to run only that one. To see what happened, look in the logs it names at the end.

3. Play it in a window, through at least two gates.

### Before a release

The tests cover most of the rules, so this is what's left for people:

- [ ] `python tests/run.py` with FAF's current release beside it, and `python tests/engine.py`
- [ ] An act in a window, from the lobby, with a copy installed from the zip
- [ ] Two players with different items see different build menus
- [ ] Stop after a stop, start the game again, and continue
- [ ] A full act with two players on different computers, with no desync
- [ ] An eight-player act, watching game speed: the slowest computer sets the pace
- [ ] The same on the FAF client, once it's known to work there

## Releasing

GitHub publishes a release by itself when a new version in `CHANGELOG.md` reaches `main`.

1. **While working**, write what's new for players in `CHANGELOG.md`, under `## Unreleased` above the newest version.
2. **To release**, run `dev\release.bat v0.3.0`. It turns "Unreleased" into that version, raises the mod's own `version`, and gives it a new `uid`.
3. Look over `dev/READ ME FIRST.txt` and `docs/status.md`, commit everything, and push.
4. Watch it under [Actions](https://github.com/StarStrydxr/Requiem/actions). About a minute later the release is there, with the zip and what the changelog says.

What the workflow does (`.github/workflows/release.yml`): it asks `dev/release.py` whether the newest version has a tag yet, runs `tests/run.py`, and packs the zip from what's committed. Then it makes the tag and the release. A version below v1.0.0 is marked as a pre-release.

It stops without releasing anything if a test fails, if debugging is on, if the changelog says nothing about the version, or if the mod still has the version or `uid` of an earlier release. Fix it, commit and push again. Every push checks, and a push without a new version does nothing.

**It can't run the game.** Run `tests/engine.py` yourself before step 3.

**Two versions of the mod have to have two `uid`s.** The game and the FAF client treat mods with the same one as the same mod. To play co-op with somebody, install from the zip: the copy from `dev\install.bat` has debugging on, and the engine compares them.

**If the saved run changed**, raise `Format` in `modules/sim/Save.lua`, so that old runs are refused instead of misread, and say so in the changelog.

### The FAF vault

Not done yet, because the mod hasn't been tried on the FAF client. When it is: upload the three map folders first, each as a map of its own, and then the mod's folder. The vault wants the same new `version` and `uid`. If a map changed, raise its folder's version too (`requiem_act1.v0002`). RTS Core Engine's lobby also downloads missing maps and mods from there.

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
| Is it fun? | Nobody has played the three acts yet | Change the numbers first, then the fights |
| Does all of it work on the FAF client? | The mod is meant for both | Fix what differs |
| Do eight people have room in one sector? | It works with eight commanders standing still | Bigger sectors, which means bigger maps |
| Does a game with eight people stay in step for half an hour? | Two and four copies on one computer did, for a few minutes | Find what differs with the engine's checksums |

What isn't built is listed in [docs/status.md](docs/status.md#not-started).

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
| 2026-12-28 | A workshop replaces the repair bay, and the merchant doesn't sell healing | Owner's decision. Healing has no use at full health |
| 2026-12-28 | Dying in co-op costs that sector's rewards on Easy, something more on Normal, and something more again on Hard | Owner's decision |
| 2026-12-28 | The something is half the player's RQ on Normal, and their newest relic too on Hard | Proposed, not confirmed |
| 2026-12-28 | Three fragments for RAS, from elite bonus goals only | Proposed, not confirmed |
| 2026-12-28 | The mod is called Requiem | Owner's decision |
| 2026-12-28 | One act is one game session | Mods don't load in the main menu, and leaving a game ends the co-op connection |
| 2026-12-28 | The mod runs on the player's own engine, installed like any other mod | Owner's decision |
| 2026-12-28 | Maps are generated, for up to eight players and as many opponents | Owner's decision |
| 2026-12-28 | One opponent for every player, instead of one attack lane for every two | From the above. Groups' opponents are each a little weaker |
| 2026-12-28 | The opponents are scripted, not FAF's AI | Proposed: a five-minute fight has to be as hard as its data says |
| 2026-12-28 | Losing the quantum gate costs the reward, not the run | Proposed: only the commander's death ends a run |
| 2026-12-28 | The base has an energy storage from the start | Proposed: without one nobody can overcharge, and support commanders are nearly unbeatable |
| 2026-12-28 | GitHub publishes a release when a new version is in the changelog | Owner's decision to have a pipeline. How it works is proposed |

Still open: the questions under "Still undecided" in the [README](README.md#still-undecided).
