# Maintaining Requiem

For whoever looks after the mod. Players want the [README](README.md), which also defines the terms used here.

> **Status:** everything described here is built and runs on RTS Core Engine 0.5.8 with FAF 3841 (29 December 2026), except where it says "planned". On the FAF client v0.3.0 failed, and the fix in v0.4.0 hasn't been tried there yet. [docs/status.md](docs/status.md) says what has been shown and how. When code and this page disagree, fix whichever is wrong in the same change.

| If you want to | Go to |
|---|---|
| Understand how it fits together | [How it works](#how-it-works), [Files](#files) |
| Add a technology, relic, fight, event or map | [Adding content](#adding-content) |
| Change how bots play, or which maps come after which | [Bots](#bots), [Which map comes next](#which-map-comes-next) |
| Change the enemy's bases and outposts | [The opponents](#the-opponents) |
| Keep it working with M28AI | [M28AI](#m28ai) |
| Change prices, income or the starting base | [Balance numbers](#balance-numbers) |
| Know what breaks when FAF updates | [What it relies on](#what-it-relies-on) |
| Avoid desyncs | [Co-op rules for code](#co-op-rules-for-code) |
| Run, debug, test or release it | [Running it](#running-it), [Debugging](#debugging), [Testing](#testing), [Releasing](#releasing) |
| See what's next and what's unproven | [docs/status.md](docs/status.md), [Unproven parts](#unproven-parts) |

## How it works

### One act is one game session

An act is a single game on one large map with four **sectors**. Each stop with a fight uses one of them, in an order that's different in every run. Moving on means moving the playable area to the next sector and gating the commander in there. An act with more than four fights comes back to a sector for another half of it, so a map has room for eight. The other stops, such as the merchant, are only a screen.

It works this way because of two limits:

- **Mods don't load in the main menu.** The mod can't show a route map or a hub until a game has started.
- **Leaving a game closes the co-op connection.** One session per stop would send everyone back to the lobby after every fight.

So players only return to the lobby between acts.

### What drives a run

`modules/sim/Run.lua` is a state machine. One thread calls `Update` once a second, and nothing it calls may wait:

| Phase | What's going on | What comes next |
|---|---|---|
| `starting` | Every player's [record](#what-lasts-longer-than-a-run) arrives from their interface, and a seed. Four seconds at most | `muster` |
| `muster` | A new run: everyone chooses who goes. On an expedition also what comes along, on Hard the burdens, and in the campaign it's the chapter's briefing. At the start of every act: a relic (`Muster.lua`) | `sector`, once everyone is done |
| `waiting` | Continuing: the first player's interface sends the saved run | `route`, `muster` for a new act, or `refused` |
| `sector` | A fight. `Sector.lua` runs its clock, its goals and the waves | `stop`, or `lost`. In the modes for one player, `debrief` |
| `stop` | Everyone has something on screen: rewards, the merchant, a workshop or an event | `route`, once everyone is done |
| `route` | Everyone votes. The run has just been saved | `gate` before a fight, or `stop` for anything else. After a boss it's `won`, `vote` or `debrief` instead |
| `gate` | A countdown. The playable area has grown by where the gate leads, and the camera flies over it | `moving` |
| `moving` | One second with nothing on the map | `sector` |
| `vote` | Everyone votes on the next act's map, if the lobby's option says so (`Atlas.lua`) | `won` |
| `debrief` | Expedition and campaign: the act is over or the commander dead, and the player decides something | Whatever they chose |
| `won`, `lost`, `refused` | The result is on screen | The score screen |

Because nothing waits, each second runs inside `pcall`. An error is logged and the run goes on, instead of the thread dying and the game standing still. After ten failures in a row it gives up and says so.

**Everything a player is asked is a screen** (`modules/sim/Screens.lua`): a title, a text, and choices. Rewards, the merchant, the workshop, events and the vote are all made of them, so the interface only knows how to draw one thing. One can also ask for a line of text, which comes with the choice, and is any text at all until it's checked. A screen's `OnPick` does what was chosen and can return the next screen. A trade puts a screen on top of whatever another player has open. What was there comes back after it, made again with its `Again` if it has one, because coins may have changed hands.

A map starts a run by having a `requiem = { act = 1, map = 'act1' }` table in its scenario file, with its name in `data/maps.lua`. The mod sets the victory condition, prebuilt units and no-rush itself, whatever the lobby says. With the mod switched on, every other map plays as usual.

### The three modes

The lobby's option picks one, and `Run.lua` runs all of them. They share the route, the fights, the shops and the rewards, and differ in what comes before the first fight and after the last:

| | Roguelike | Expedition | Campaign |
|---|---|---|---|
| Players | 1 to 8, and bots | 1, and bots | 1, and bots |
| Before | Who goes, and burdens | The same, and the vault (`Expedition.HoldScreen`) | The briefing (`Story.BriefingScreen`) |
| Route | From `data/route.lua` | The same | From `data/campaign.lua`: one place at every stop |
| Who's fought | Anyone, or the lobby's choice | The same | What the chapter says |
| After an act | Saved for the next | Home or on (`CrossroadsScreen`) | What the player reads, then saved |
| When the commander dies | Over | One thing is saved, and it's over | Try again, or leave and continue later |

### What lasts longer than a run

Each player has a **record** (`modules/sim/Record.lua`): service to each faction, how many burdens they may carry, the vault, and the avatars they made.

1. As the game starts, each player's interface reads it from their profile and sends it with a `SimCallback`.
2. The sim checks it. Anything that's missing, wrong or doesn't exist any more is left out, because a record is never refused: it isn't worth losing for one bad entry.
3. The sim changes it as things happen, and sends it back through `Sync` whenever it changed. The interface keeps it.

A record that didn't arrive in time is never sent back. Otherwise a slow start would replace what a player has with nothing. Someone watching a replay doesn't keep anything either.

Players can edit their profile and give themselves everything. That only spoils their own fun, and the checks make sure it can't break a co-op game.

### Bots

FAF's AIs plan for a game on one piece of land, with a base that stays. Here both change every five minutes, so the mod plays its bots itself (`modules/sim/Bots.lua`).

- **An AI in one of the players' slots is a bot,** whichever AI it is. The hook on `OnCreateArmyBrain` notes that and takes its personality away, so FAF doesn't start plans of its own for it. An M28 keeps its own ([below](#m28ai)).
- **To everything else it's a player.** `Run.Players` lists people and bots, in the order of their slots, and the map, the opponents and the strength go by that number. Only three things look at who's a person: whose records are waited for, who the first player is, and how many people the modes for one player allow.
- **Once a second it answers its screens and plays.** It takes the dearest thing it can pay for, or any card. It doesn't vote: a screen with a `Map` or a `Vote` is closed without a choice.
- **It has every faction's commanders and relics** (`Veteran`), for variety. Nothing of it is kept.
- **It hardly upgrades anything during a fight,** only when its storage is nearly full. Upgrading as soon as it could cost it a fifth of its ordinary fights.
- **It builds anti-air once aircraft come,** half as many as there are, which stay at home. Without it, a few bombers got every commander in the end.
- **To destroy a base it gathers first** (`Gathers`), and then goes whatever comes the other way.
- **`dev/balance.lua` has it play for everyone.** So changing how it plays changes what that measures.

### M28AI

[M28AI](https://github.com/maudlin27/M28AI) plays its own fights, as a teammate or as the enemy (`modules/sim/M28.lua`). It looks at the map once, as a game starts, and plans for the whole of it. Five things make that work here, and all of them use M28's own functions:

- **It takes a run for a campaign mission** (`bIsCampaignMap`). Only its code for those copes with a playable area that changes.
- **At every gate it's told where everyone is now** (`Move`), before the first unit is there, and it works out again who's near whom.
- **Every new commander has to be given to it** (`TakeOver`). It looks for one only as a game starts.
- **Which upgrades it may have is asked of `Commander.MayBuild`.** It only knows restrictions that hold for everybody.
- **It can't upgrade its only land factory.** With T2 unlocked it began every fight with that, and had no army for half of it.

The mod sends its army at the goal once that's big enough (`Bots.Press`), because M28 plays for a long game and holds what it has. While they're on the way, M28 leaves those units alone. Everything else about it is a bot's.

**As the enemy** (`RequiemCommander` in the lobby, `modules/sim/Generals.lua`), it commands as many of the `REQUIEM_` armies as there are players and bots. The hook on `OnCreateArmyBrain` makes them M28's before the game starts, so it can't change during one. The mod still builds the base, sends the waves and places what the fight is about.

- **The waves still come, and nobody but the mod commands those.** M28 has nothing to send for the first two minutes, and by itself it was hardly harder than the waves. `MostAlive` counts the waves' units alone.
- **Its economy follows the waves.** With every wave `Fund` works out what that costs, and M28 has 2.4 times as much as income until the next one, whatever its own extractors make: it's given what's missing, and what's too much is taken away. Without that it had 21 factories and 150 tanks after eight minutes of act 1.
- **That mass has to become an army.** M28 plans for half an hour, so left alone it put nearly all of it into engineers, better extractors and power, and was easier to beat than the waves. So it's told what it's given (`M28.Credit`), its base has two more land factories, its factories are as fast as it takes to spend three quarters of it (`SpeedUp`), what only pays off later is forbidden, and it may add only so many extractors, engineers and scouts (`Limited`).
- **What it may build goes by the act** (`Forbidden`). FAF destroys a unit that an army isn't allowed to build, so everything the mod places for such an opponent goes through `Enemies.Place`, which lifts that for a moment.
- **It can't build factories, only upgrade them,** so the goal of destroying them all stays the same. An upgraded factory is another unit, so what counts as destroyed is what was killed (`Razed`).
- **On every second wave its army goes** for a player or the goal (`Press`), once that's ten units, or it would hold what it has. M28 leaves those units alone for as long as they need to get there, and 20 seconds of the fight. With less than that it calls them back halfway.
- **What stays the mod's:** whatever `Enemies.Place` is told to hold. M28 is told to leave that alone for good. `Enemies.LeaveOut` is for what's in its army but isn't its own, such as the archive.

M28AI isn't in this repository, and its licence (CC BY-NC-SA 4.0) wouldn't go with putting it here. Nothing of it is copied. Everything in `M28.lua` checks first that it's there. Version 332 is what this was written for, and it's updated often, so run `tests/engine.py --m28 <uid>` with a new one, and once more after `dev\install.bat m28`.

### Trading

`modules/sim/Trade.lua`. An offer names what each side gives. It's checked when it's made and again when it's taken, because either side can have changed since. `CanGive` has the rules: the giver has it and needs it for nothing else, it isn't one faction's, and the other could be offered it.

### Which map comes next

A run doesn't know the lobby, and the lobby doesn't know the run. Three things connect them:

1. `Atlas.lua` names the next act's map: the next of the series, the winner of a vote, or a random one. It's in the saved run (`Map`), with how the one after that is found (`Way`). `Save.Unpack` refuses a run on any other map, and names the right one.
2. `modules/ui/Saves.lua` leaves the lobby ready: it sets `LastScenario`, and what FAF's lobby remembers of the mod's own options, to go on with the run.
3. `modules/ui/MapList.lua` filters the lobby's list of maps. FAF's lobby reads the mod's options from `lobbyoptions.lua` before it makes that list, so that file puts the filter in place, around `EnumerateSkirmishScenarios`. If anything goes wrong there, the list is as it was. `dev\play.bat` starts any map without it.

### What happens at a gate

1. The fight's main goal ends. Commanders can't be hurt any more. The sim pays coins and offers rewards.
2. Each player picks. The run is saved. Everyone votes on the next stop, and can buy supplies first.
3. The playable area grows to take in the next part of the map (`Gate.Open`). FAF's "Operation area expanded" plays, and each player's camera goes there.
4. The sim notes each commander's veterancy, then removes all of that player's units with `Destroy()`. Use `Destroy()`, not `Kill()`, so commanders don't explode.
5. A second later, the playable area shrinks to the new part. In the same second, new buildings would touch old ones that are half gone, which FAF's adjacency code can't handle.
6. For each player, the sim creates a **new** commander at full health with the saved veterancy, then gives it the starting upgrades that player owns.
7. The sim places each player's base, then the opponents and the goal.
8. `Gate.Mark` shows each player where they are and where their enemy is: two pings, a named marker on the enemy's base that stays, and 12 seconds of sight there. `modules/ui/Camera.lua` moves the camera to that base and back to the commander.

Steps 3 and 8 are what FAF's co-op missions do when a mission goes on somewhere else, with the same functions and the same black bars. FAF warns against changing the playable area during a cinematic, so the interface stays usable and only the camera moves.

Making a new commander each time is deliberate. It guarantees that no upgrade and no damage survives, without having to undo either.

### Where things are kept

| What | Where | Why |
|---|---|---|
| The run: seed, route, stop, length, and each player's coins, items and veterancy | The sim | Every player's game must agree on it |
| What the screens show | Copied from the sim through `Sync` | The interface can't read sim tables |
| The saved run | The profile of the player in the first slot, under `RequiemRun`, `RequiemExpedition` or `RequiemCampaign` | It's the only storage a mod has between games |
| Each player's record | Their own profile, under `RequiemRecord` | The same |

`Save.Pack` turns the run into a plain table, which goes to the interface once, and `modules/ui/Saves.lua` keeps it. To continue, that interface sends it back with a `SimCallback`, so every player's game receives the same data at the same moment, and `Save.Unpack` checks it and starts from it.

Players can edit their own profile. That's fine for a co-op mod against the computer, but a broken or impossible save has to be refused with a reason, not crash. If you change what's in it, raise `Format` in `Save.lua`.

### The opponents

`modules/sim/Enemies.lua` runs up to eight armies, `REQUIEM_1` to `REQUIEM_8`, which every map adds with `ExtraArmies`. In a fight there's one for each player. Each gets a random faction (or the one from the lobby) and a random style, and sends waves of units worth a certain mass, for as long as it has a factory. Eight players and eight opponents are 16 armies, which is all the original game has.

When a fight without a clock drags on, each also gets `Reinforcements`: units worth a share of its next wave, brought by transports from behind its base (`Airlift.lua`). They don't need a factory. That's what stops a player from sitting in front of an empty base for ever.

They aren't FAF's AI, and they have no economy: a fight lasts five minutes and has to be as hard as its data says. What they build during a fight is up to their engineers, and nothing else.

**Their bases** are `modules/sim/Strongholds.lua` and `data/strongholds.lua`. A fight names a kind of base (`camp`, `works`, `fortress` or `citadel`), and the act and the difficulty add to it. `Spots` says where each part stands, towards the players and to the side, as for the players' own base.

- **Outposts** stand on the mass points further out, nearest first. Opponents that share a sector take them in turns. None is within 60 of a settlement, or its turrets would raze it.
- **Real engineers build the later ones,** with the time that takes. Killing the engineers ends it. They put lost turrets and extractors up again too, a few times.
- **Each standing outpost adds 5% to that opponent's waves** (`Expansion.stronger`). That's the reason to raid them, because kills pay nothing.

### Settlements

`modules/sim/Civilians.lua`. Every fight has places for one beside the way between the two bases, at the markers `C1` to `C4`, and gets one half of the time. The campaign has none, because its fights have goals of their own.

- **Neutral ones need an army that's nobody's enemy.** That's an opponent nobody fights here, the last one. So with eight players and bots there are none, and every settlement is hostile.
- **They take the place of the bonus goal** (`Settlements` in `sectors.lua`), so a fight never has two.
- **A goal that needs those places itself** has `Far` in `Goals.lua`, and then there's no settlement.
- They can't be reclaimed, or that would be the best way to raze one.

### The maps

The land comes from FAF's own [Neroxis Map Generator](https://github.com/FAForever/Neroxis-Map-Generator) (MIT). A map is 1024 by 1024 and cut into four or five sectors of different sizes, by one of the five `LAYOUTS` in `dev/maps.py`. That program has the generator make each sector, cuts it to its size, joins them, and does what a run needs on top:

- **Each sector has its own style of land, and its own way for the two sides to face each other** (`MAPS_OF`): across it, along it, or from corner to corner, and nearer or further apart.
- **A big sector has eight places on each side, a small one four.** It finds them and levels the ground there. The edge of that ground is gentle on purpose: shots don't get over a step, and both sides then fire into the hill for ever.
- **No two bases of different sides are nearer than 116.** At less, turrets reach the other base.
- It puts six mass points and a hydrocarbon deposit at every place on both sides, and more further out, only where the ground can be built on and walked to.
- It checks that everyone can reach everyone, for every number of players, inside the part of the sector that's played on. A generated map that fails is thrown away and the next one tried.

**The scenario file tells the mod about the sectors:** where they are, how many places they have, and what the cards on the route call the ground. `Route.lua` gives every place on the route a part of the map, from either side, and doesn't repeat one until all were used. A saved run has them. If the map has changed since, that place gets another.

The markers' names are explained at the top of the file. The mod shrinks a sector to what the group needs (`modules/sim/Places.lua`).

**The deposits aren't in the map.** The mod makes them as the game starts, only for the bases in use and the parts of the map this run can go to. In v0.2.0 they were ordinary markers, so half of what showed on the map was outside the playable area, where nobody could build. It has to be at the start, because RTS Core Engine sends its interface the list of deposits only once.

Don't edit the maps by hand. Change `dev/maps.py` and run it. It needs the generator's `.jar` and Java 25, and takes from one to twenty minutes for each map, because many attempts fail:

```sh
pip install numpy scipy
python dev/maps.py --neroxis NeroxisGen_1.23.0.jar --java <java 25> --map red2   # one, or all without --map
python dev/maps.py --texts      # only their names and descriptions
python dev/maps.py --check      # only checks the maps that are there, as GitHub does
```

There are three series of five, `SERIES` and `MAPS_OF` at the top of the file. `data/maps.lua` has the same names for the mod, and `tests/run.py` compares the two with the folders. The first series' maps are called `act1` to `act5`, because they were there before there were series.

The maps name the game's textures and props but hold none. The only textures in them are the generator's own shadows. `dev/scmap.py` reads and writes the map format.

## Files

The repository is laid out like a FAF vault (`mods/` and `maps/`), so the engine can load it directly. The mod's folder must stay `requiem`, because the mod loads its own files by that path.

| File | What it's for |
|---|---|
| **`mods/requiem/`** | |
| `mod_info.lua` | Name, version and `uid` |
| `data/upgrades.lua` | Which commander upgrades are banned, allowed, or need fragments |
| `data/bases.lua`, `modules.lua` | The starting base at each step, and what base modules change |
| `data/tech.lua`, `relics.lua` | Technology, relics and commander items, with their prices |
| `data/route.lua` | The routes, one for each length of act, what each kind of stop pays, what a death costs, and what's for sale |
| `data/sectors.lua` | The fights, elites and bosses, who guards what they're about, and the bonus goals |
| `data/strongholds.lua` | What's in the enemy's bases and outposts, and what its engineers do |
| `data/events.lua` | The events |
| `data/commanders.lua`, `service.lua` | Who can be sent, what they bring, and what it takes to open them |
| `data/burdens.lua` | What makes Hard harder |
| `data/expedition.lua` | The hold, what's brought home, and the first vault |
| `data/maps.lua` | The maps and their series |
| `data/civilians.lua` | What settlements are made of, and how likely one is |
| `data/campaign.lua` | The story: chapters, their routes and fights, everything that's said, and the endings |
| `data/factions.lua` | The colours of the mod's screens for each faction, and how they put things |
| `data/opponents.lua`, `enemies.lua` | Styles, wave sizes and difficulty, and which unit each faction uses |
| `modules/sim/Run.lua` | The run's phases, gates, pay, and what the interface is told |
| `modules/sim/Route.lua`, `Screens.lua` | The route and votes, and what players are being asked |
| `modules/sim/Sector.lua`, `Goals.lua`, `Bonuses.lua` | One fight: its clock, what it's about, and the goal on the side |
| `modules/sim/Losses.lua` | What each player has lost in a fight |
| `modules/sim/Places.lua` | Where things are on the map, and its deposits |
| `modules/sim/Atlas.lua` | Which map comes after this one |
| `modules/sim/Gate.lua` | What players see of a gate: the area that opens, pings, and the enemy's marker |
| `modules/sim/Enemies.lua` | The opponents: waves, reinforcements, orders |
| `modules/sim/Strongholds.lua` | Their bases, outposts and engineers |
| `modules/sim/Civilians.lua` | The settlement of a fight |
| `modules/sim/Airlift.lua` | Whatever comes by transport: the enemy's reinforcements, and the Airlift relic |
| `modules/sim/Bots.lua` | Bots: what they pick, and how they play |
| `modules/sim/M28.lua` | What M28AI has to be told, whichever side it's on |
| `modules/sim/Generals.lua` | Opponents that M28AI commands: their income, what they may build, when they attack |
| `units/`, `projectiles/`, `icons/units/` | [The Reclaimed's units](#the-reclaimeds-units): blueprints, scripts, meshes and textures |
| `modules/units/Parts.lua` | Wheels, fans and hinges that those units share |
| `modules/units/Structures.lua` | Chimneys, and factories whose cranes work, that their buildings share |
| `modules/sim/Commander.lua` | Starting upgrades, blueprints, fragments, what may be built, gating in |
| `modules/sim/Base.lua`, `Modules.lua`, `Tech.lua`, `Relics.lua`, `Wallet.lua` | What each player has, and what it does |
| `modules/sim/Goods.lua` | Everything that can be given to a player, asked for in one way |
| `modules/sim/Rewards.lua`, `Shop.lua`, `Workshop.lua`, `Events.lua` | The screens that give it |
| `modules/sim/Trade.lua` | Trading between players |
| `modules/sim/Deaths.lua` | What losing a commander takes, and the screen that says so |
| `modules/sim/Record.lua` | What stays with a player between runs |
| `modules/sim/Muster.lua` | The screens before the first fight |
| `modules/sim/Avatars.lua` | The commanders players make: the screens, and checking what's in a record |
| `modules/sim/Burdens.lua`, `Expedition.lua`, `Story.lua` | The rules and screens of burdens, the Expedition and the campaign |
| `modules/sim/Save.lua` | Packing a run, and checking one that comes back |
| `modules/sim/Random.lua` | The mod's only source of random numbers |
| `modules/sim/Log.lua`, `Debug.lua` | The log, the debug commands, and the checks after a gate |
| `modules/ui/` | The panel at the top, the screens, the camera, what's said in the campaign, what's kept in the profile, the lobby's list of maps, the button for airlifts, the debug panel. `Style.lua` has what they share |
| `textures/icons/` | The mod's icons. Made by `dev/icons.py` |
| `hook/lua/` | The few places FAF's own files are extended: `simInit`, `SimCallbacks`, `ACUUnit`, `OverchargeProjectile`, `gamemain` |
| `lua/AI/LobbyOptions/lobbyoptions.lua` | The mod's lobby settings |
| **`maps/requiem_act1.v0003/`** and the others | The maps. Made by `dev/maps.py` |
| **`tests/run.py`** | Checks the rules and data without the game |
| **`tests/engine.py`**, `tests/engine/` | Plays whole acts in the real engine |
| **`dev/install.bat`**, `play.bat` | Install the mod from here with debugging on, and start an act |
| **`dev/release.bat`**, `release.py` | Get a release ready, and check and pack it |
| `dev/maps.py`, `scmap.py`, `icons.py` | Make the maps and the icons |
| `dev/balance.lua` | Measures how hard the fights are |
| **`art/reclaimed/`** | Where those units' models come from, with a Blender file of each. Not in the release |
| `dev/READ ME FIRST.txt` | What players get in the zip |
| **`docs/wiki/`** | [The wiki](#the-wiki) of The Reclaimed |
| **`dev/wiki.bat`**, `wiki.ps1` | Put those pages on GitHub |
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
| `ras` | Only RAS fragments give it at the start |

An upgrade that isn't listed can't be given or built, so one that FAF adds stays locked until someone decides about it.

**Building upgrades needs our own check.** FAF's `RestrictEnhancements` has one list for the whole game, so it can't lock an upgrade for one player and not another. The hook on `ACUUnit.OnWorkBegin` asks `Commander.MayBuild` instead. That leaves computer-controlled commanders alone, and always allows names ending in `Remove`, because players need those to swap upgrades.

**The build menu hides locked upgrades.** It reads `GetRestricted()` in `/lua/enhancementcommon.lua`, which is separate on each player's machine, so `modules/ui/Main.lua` fills it with that player's own locks. That only hides them. The hook is what stops them.

At a gate, call `CreateEnhancement` for each name from `Commander.StartingUpgrades`, in order. `CreateEnhancement` doesn't check slots or prerequisites, so that function does: prerequisites come first, and the newer of two items wins a shared slot.

### 2. First-stage RAS takes three fragments or more

- Only an elite's bonus goal drops a fragment, and each goal drops one at most.
- It takes half of all the fragments a run could have, and never fewer than three (`Fragments` in `data/route.lua`). A longer run has more elites, and it mustn't get easier with that. That's three in a normal run and ten in the longest.
- The merchant, normal rewards and events must never offer one. It can't be brought home from an expedition or taken on one, and no commander starts with one.
- In co-op, every player whose commander lives gets one when the goal is done.
- Second-stage RAS (`ResourceAllocationAdvanced`, Aeon and Seraphim) is never a starting upgrade. Its blueprint doesn't unlock building the first stage either.

### 3. The base never survives a gate

Every sector starts from `data/bases.lua` plus the player's base modules. Free steps stay T1. T2 parts come only from modules.

`Spots` in that file says where each part stands, as how far towards the enemy and how far to the side. **What defends the base is between it and the enemy.** Opponents are always straight ahead, along one of the map's two axes, so a spot must be clear of the deposits in all four directions. `tests/run.py` checks both.

Mass extractors must stand on deposits. `dev/maps.py` puts six at every player's place and a hydrocarbon deposit beside them, because the last step has six mexes. The bonus goal "expand" asks for seven, so it takes one from further out.

### 4. Money is decided by the sim

The interface only sends which choice was clicked, and on which screen. The sim checks that this player has that screen, that the choice is on it and can be afforded, and does it. The army comes from the command source, never from the message, so no one can spend another player's coins:

```lua
-- hook/lua/SimCallbacks.lua
Callbacks.RequiemPick = function(data)
    local army = GetCurrentCommandSourceArmy()
    if army and data and ScenarioInfo.requiem then
        if import(Requiem .. 'Screens.lua').Pick(army, data.Number, data.Choice, data.Text) then
```

Kills never pay anything. If they did, the best way to play would be to stall.

## Adding content

Every entry needs a unique, permanent `id`. Saved runs refer to it, so **never rename or reuse an id**. The top of each data file explains its fields.

| To add | Edit | Also check |
|---|---|---|
| A technology | `tech.lua`: units, price, what it needs, and from which act | Its units can be built from something the player already has. An icon, `tech_` and its id |
| A relic | `relics.lua`: a buff, more damage, a commander upgrade, or an effect in `modules/sim/Relics.lua` | What a workshop makes of it. That it does something: `tests/engine/gear.lua` measures it. An icon, `relic_` and its id |
| A commander item | `relics.lua`, with the upgrade's name for each faction | It's marked `start` in `upgrades.lua` |
| A relic of one faction | The same, with its `faction` and the service `level` that opens it | Every level opens one thing for every faction: `tests/run.py` checks |
| A commander to send | `commanders.lua`: a relic and a technology they can use from the start | Together they cost 130 to 270 CC. The README's table |
| Something an avatar can start with | `Avatars` in `commanders.lua` | It's among the cheapest there is, and every faction can use it. The README's table |
| A burden | `burdens.lua`, and `Burdens.Of` where its number is used | No two set the same number. The README's table |
| A chapter, or a line in one | `campaign.lua`. Its top explains the fields | [Below](#the-campaigns-story) |
| A blueprint | Nothing: every `never` upgrade is one. Its name is in `upgrades.lua` | |
| A base module | `modules.lua`: parts to add or replace | All four factions have the unit |
| A fight | `sectors.lua`: its goal, and which kind of base every opponent has | `dev/balance.lua`, with one player and with four |
| A bonus goal | `sectors.lua` and `Bonuses.lua` | It can be done in the fights it goes with, or says when it can't (`Possible`). `tests/engine/bonuses.lua` does what it asks for |
| An event | `events.lua` | One option costs nothing. It never gives a fragment |
| Something in the enemy's bases, or another kind of base | `strongholds.lua` | Its spots are clear of the others and of the deposits: `tests/run.py` checks. `dev/balance.lua` |
| A style of opponent | `opponents.lua` | It sends something in each of the first three acts. Later ones send the same as the third, and more of it |
| A faction to fight | A column in `enemies.lua`, and `OwnStyles` in `opponents.lua` if it has any | Every row of `Units` has it |
| A unit of The Reclaimed | `units/`, [as below](#the-reclaimeds-units), then their column in `enemies.lua`, and its section in [the wiki](#the-wiki) | `dev/balance.lua`. `tests/engine/goals.lua` lists every unit |
| A stop, or another shape or length of route | `route.lua`, and the lobby's option | Every place can be reached, and no more than eight stops have fights: that's what a map has room for |
| A map, or a series | `MAPS_OF` and `SERIES` in `dev/maps.py`, and `data/maps.lua` | A series has one map for every act. The README's table |
| Another way to cut a map | `LAYOUTS` in `dev/maps.py` | At least seven parts to fight on for a small group, and two sectors with eight places |
| Something for a settlement | `civilians.lua` | All four factions have it, and it stays clear of the others |
| An act | A map for it in every series, `MostActs` in `route.lua`, the lobby's option | It needs a boss, a health for every target, `Waves`, and steps of the base |
| An icon | `dev/icons.py` | It's white. The interface colours it |
| A custom unit as a reward (planned) | `units/`, then `tech.lua` | It loads for every player from the start of the game |

**Custom units can't be created during a game.** Blueprints load before the first tick, so the mod ships every unit and unlocks it later.

**Relics** should use FAF's buff system (`/lua/sim/Buff.lua`). It handles health, regeneration, range, fire rate, speed, build rate, vision and income, and it works alongside veterancy. Setting a unit's health directly doesn't: veterancy recalculates it. **Not for damage:** FAF's `Damage` buff changes a number that projectiles don't look at, so a relic's `damage` goes through `AddDamageMod` instead.

**A relic that does something else** has an `effect`, and its numbers are at the top of `modules/sim/Relics.lua`. Some go through a method of the unit's own, which FAF asks: `GetReclaimCosts` for scavenger's rights, and `DamageAsEnergy` and `EnergyAsDamage` of the overcharge's projectile for the capacitors.

**A new kind of goal** is an entry in `Main` in `modules/sim/Goals.lua`: what it places, when it's won or lost, the line the panel shows, and where the enemy and the bots go for it. The table there explains the fields. Give it a finish in `tests/engine/goals.lua`, and look at every part of every map: `Fairest`, `PlanRoad` and the carrier's way choose among the places a sector has, and those are different everywhere. FAF's own `/lua/SimObjectives.lua` isn't used, because its panel only exists in campaign games.

### The campaign's story

All of it is in `data/campaign.lua`, and none of it in code.

- **A decision is a flag.** An option of an event sets it, and later a line is heard only `with` or `without` it, or an enemy, a strength or some help is `{ flag = ..., yes = ..., no = ... }`. A flag that nothing asks about, or that nothing sets, fails a test.
- **Lines come at a second (`at`), at half the target's health (`half`), or after the fight (`won`).** They queue up, and what hasn't been said by the end of a fight never is. So keep three or four in a fight, the first at 4 seconds, and none that the player needs to win.
- **Who speaks:** Control sends the player, and is short and tired. Sorrel commands the army that gets there first. FOREMAN writes in capitals, is polite about it, and never lies. There are at most 150 letters in a line.
- **Chapter `kit`s** are what someone gets who starts there. Keep them close to what a player has who came the long way.
- **The player's faction is never named**, because it can be any. `rival` is whichever of FAF's factions comes after it.

### The Reclaimed's units

They're ordinary FAF units in the mod's folder. The ids are `RCL` for land, `RCA` for air, `RCS` for ships and `RCB` for buildings, then FAF's number for that kind of unit.

- **They call themselves UEF, but aren't in its category.** `General.FactionName` is `UEF`, because FAF's unit view fails on a faction it doesn't know once a unit is a veteran. `Categories` has `RECLAIMED` instead of `UEF`, or UEF factories would list them.
- **They use FAF's UEF classes, weapons, sounds and effects**, by path. Nothing is copied.
- **Their wrecks have a `MassMult` of 0.6.** FAF's T1 units have 0.9.
- **Radar and sonar ranges are multiples of 4**, or FAF warns about the grid.
- **A weapon that charges and has to fire every time** needs `RackSalvoFiresAfterCharge`. Without it the Slinger skipped every other shot.
- **Buildings cost, make and store what FAF's do**, with the same adjacency bonuses and the same space, so bases and walls fit together. They have about 5% more health.
- **What several of them do is in `modules/units/`:** wheels, fans, claws, guns that stand up and weapons that throw parts of the unit in `Parts.lua`, chimneys, factories, upgrades and stations in `Structures.lua`.
- **A transport has no `AttachPoint` bone**, though every other unit needs one. The game hangs a unit on every bone with that in its name, so it would carry one too many.
- **An aircraft needs `RULEUCC_CallTransport` as well as `RULEUCC_Dock`**, or the order to land on an air staging pad is refused.
- **FAF's Lua differs between releases.** Look a function up in the release that players have (`gamedata/lua.nx2`), not only in FAForever/fa. The Shrike's script asks which of two it has.
- **Factories move through `Working`** in `modules/units/Structures.lua`: a list of cranes and arms, and the places each goes in turn while the factory builds. The order is fixed, not random.
- **The Roost's units are built 1.33 above the ground.** `RaisedPlatforms` in its blueprint is what engineers drive down, so it has to match the ramp in the model. The same goes for the Chop Shop's yard.
- **The T2 factories are the T1 factories, unfolded.** The Chop Shop and the Roost carry the T2 parts under the floor and inside their containers. FAF's `UpgradingState` plays `AnimationUpgradeTable` by how far the upgrade is, and the new factory's mesh is where that ends, in the T1 factory's textures. Change them together: `art/reclaimed/grow.py` makes both.
- **Support factories stand at 90%** of the HQ's size. An animation can't shrink the whole mesh, so dust covers the last step (`Support` in `Structures.lua`). Their ids are `ZCB9501` and `ZCB9502`, because FAF works out a support factory's id from its HQ's.
- **An HQ of theirs counts as a UEF one**, because FAF's list of HQs goes by `FactionName`. So it also unlocks UEF support factories, for whoever has UEF units too. Ours it doesn't unlock: FAF only does that for the four factions it knows, so `Headquarters` in `Structures.lua` does.
- **The Nodder, the Big Ear and the Diving Bell are outgrown, not unfolded.** Their T2 version is a model of its own that comes up round them. FAF hides a building that's being upgraded to until it's done, so `Outgrown` in `Structures.lua` shows it from the start and plays its `AnimationGrow` by how far it is. At a set point it hides the old one. `RISE` in `art/reclaimed/grow.py` is where the parts come from, and has to fit with that point.
- **The Crucible and the Pit Stop are T1 in their categories**, as FAF's mass fabricator and air staging facility are. A T1 engineer can build the Pit Stop, and only a T2 one the Crucible.
- **The Old Hand works as the Cybrans' Hive does, with UEF beams.** FAF has no class for a UEF building that builds without a drone, so `Station` in `Structures.lua` does what an engineer's class does. RTS Core Engine built from its source on 2026-12-29 has a bug that stops every station from working, FAF's Hive too: it takes the station for a builder that's stuck inside a building.
- **The ships are only tested by hand**, because `tests/engine/goals.lua` fights on land. After changing one, try it on any map with a sea.
- **A ship that dies sinks without an animation**, as FAF's T1 submarines do, and leaves its wreck on the bottom. FAF gives every ship without a `Wreckage` one worth 90%, so theirs say 0.6 themselves.
- **The Pigeon Loft has a missile of its own**, `RCPigeon01`, with the UEF's flight and price. Missile defence only shoots at what has the `TACTICAL` and `MISSILE` categories. Its script counts the missiles once a second, because some arrive without an event.
- **The Barricade has three looks in one mesh.** Its script hides two, by where it stands, and turns it along its neighbours. Its wreck shows all three.
- **The Foreman has one upgrade, Overbore**, because every boss arrives with the `gun` relic's upgrade. It's in `relics.lua`, `upgrades.lua` and its own blueprint. A commander without one couldn't be a boss.
- **Storage gauges don't use `CreateStorageManip`**: rts-core-engine 0.5.8 doesn't move the bone. The Skip's heap and the Battery's needle ask for the stored amount once a second.

What they still take from the UEF is in the last column of `data/enemies.lua`. To replace a part, put the new id there.

[art/README.md](art/README.md) says how to change a model, and what the game wants from meshes and textures.

### The wiki

[The wiki](https://github.com/StarStrydxr/Requiem/wiki) is about The Reclaimed, for players and for whoever designs the next unit. It's made in `docs/wiki/`. **Run `dev\wiki.bat` after changing a page:** it puts them on GitHub, whose wiki is a repository of its own.

- **Change the pages in `docs/wiki/`, not on GitHub.** The next `dev\wiki.bat` replaces what's changed there. A page that's only there stays.
- **Every unit has a section**, with a picture and a table of numbers. `tests/run.py` works the numbers out from the blueprints and fails if a page says something else. It also checks the links and pictures.
- **Pictures are renders of the finished models**, all from the same side, 640 by 480, with teal as the team colour.
- **"In a run" is by hand.** It comes from `Units` in `enemies.lua` and `OwnStyles` in `opponents.lua`, so change it with them.

## Balance numbers

All starting values. Change them in `data/`, then update the README's tables.

### Income in one act

| Source | CC |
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

The aim is **one or two purchases by the time they reach a merchant**. If playtesters regularly buy three things, raise prices before cutting income, because small payouts feel worse than high prices.

A boss's coins are spent in the next act, so every act after the first starts 120 richer. Longer acts pay more, because they have more fights. Their enemy grows further too.

### Losing a commander in co-op

`Deaths` in `data/route.lua` says what each difficulty takes: a share of the player's coins, and how many of their newest relics. The sector's rewards are gone on all of them. Each difficulty has to cost more than the one below it, and `tests/run.py` checks that. The lobby's texts, the README's table and `dev/READ ME FIRST.txt` name the costs too.

### Service

`Pays` and `Levels` in `data/service.lua`. An act of five stops is worth about 13 points, so the second commander comes in the second act, and everything a faction has takes six acts, or two runs of three. There are four factions, so that's about eight runs for everything.

### Expedition

`data/expedition.lua`. The hold takes 200 CC at first, against the 130 to 270 that a commander brings anyway. It must stay less than two boss rewards' worth, or the first act plays itself. What's taken makes the enemy stronger, 8% for every 100 CC. Whoever goes home after act 1 keeps two things, and only what the vault doesn't have is asked about, so the first few expeditions fill it quickly and later ones look for the expensive things.

### The base

Mass values from the FAF blueprints. All four factions cost the same for every part listed.

| Part | Mass | | Part | Mass |
|---|---|---|---|---|
| T1 mex | 36 | | T1 point defence | 250 |
| T1 power generator | 75 | | T1 anti-air turret | 150 |
| T1 land factory | 240 | | Radar | 80 |
| T1 air factory | 210 | | Mass storage | 200 |
| T1 engineer | 52 | | Energy storage | 250 |
| T2 mex | 900 | | Hydrocarbon plant | 160 |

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

> difficulty (0.75, 1 or 1.25) × kind (fight 1, elite 1.35, boss 1.2) × how far into the run × players × events × burdens × what an expedition took along × what the campaign says

- **How far into the run:** (1 + g × the stops of the acts before) × (1 + g × the stops before this one in this act), where g is 0.06, 0.1 or 0.15 for Easy, Normal and Hard. That's 2.8 at the last stop of a normal run of three acts on Normal, on top of each act's bigger `Waves`.
- **It goes by stops, and not by what players have.** Otherwise a find would make things worse for whoever took it, and saving up would be the best way to play.
- **Players:** each opponent of a group is a little weaker, (1 + 0.9 for every player after the first) ÷ players, because players help each other.
- **Events** can make the next fight stronger. What each player chose adds up, shared between the opponents.

`dev/balance.lua` has a [bot](#bots) play every fight of an act and logs how it went. How to run it is at its top. It gets what players have found by each stop, going by the recording of a real run: a technology and a relic at every other stop, and a base module at every fourth. Compare before and after a change, with a few seeds, because one fight says little.

**On Normal the bot should win about half of the ordinary fights.** Of the first five kinds it wins 9 of 15 in act 1, 7 of 15 in acts 2 and 3, and 4 of 10 in acts 4 and 5 ([how](docs/status.md#what-to-look-at-first)). Of the six newer ones it wins about two in five in the first three acts: it's bad at going somewhere and staying there. With M28 in command it's a lot harder: of 24 fights to hold out, protect a gate, hold the middle or kill a hunter in acts 1 to 3, the bot wins 21 against the waves alone and 11 against M28. To see how fast players grow, multiply the enemy's strength until the bot starts to lose: at the enemy's old size, that was 2.4 times at a run's first stop and more than 8 times at its last. That's where the 10% for every stop comes from. All of it was measured without the game's own models ([docs/status.md](docs/status.md)), so measure again with them.

**Fights that are over after a time** (`time` in `sectors.lua`) take longer on Normal than on Easy, and longer still on Hard. **The others** bring `Reinforcements`, sooner on harder difficulties. The first is 0.7 of the wave that opponent would send by then, and each one after it 0.35 more.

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
| `AddDamageMod`, and `Blueprint` on a weapon | `/lua/sim/Weapon.lua` | Hot barrels and the glass cannon do nothing |
| `GetReclaimCosts`, and `IsWreckage` on a wreck | `/lua/sim/Unit.lua`, `/lua/wreckage.lua` | Scavenger's rights does nothing |
| `DamageAsEnergy`, `EnergyAsDamage`, and `EnergyRequired` on the weapon | `/lua/sim/projectiles/OverchargeProjectile.lua`, `/lua/sim/weapons/OverchargeWeapon.lua`, `/lua/ui/game/orders.lua` | The capacitors do nothing |
| `AddVetExperience`, `VetThresholds` | `/lua/sim/Unit.lua` and its veterancy component | Drill sergeants does nothing, or an error for every new unit |
| `OnKilledUnit`, called once without experience | `/lua/sim/Unit.lua` | One bonus goal counts wrong |
| `AddUnitCallback(..., 'OnKilled')` | `/lua/sim/Unit.lua` | Nothing counts as lost: the rear guard, two bonus goals, and factories of an enemy that M28 commands |
| `Economy_Reclaimed_Mass` from `GetArmyStat` | The engine | One bonus goal can't be done |
| Units from FAF's campaigns: `UEC0001`, `OPE6003`, `OPE3001`, `URC1901`, `UEC1904`, `UAC1902`, `URC1902`, `XSC1902` | `/units/` | Convoys, the carrier, the supply pod, the archive or the beacons aren't there |
| `SetDeathWeaponEnabled` | `/lua/sim/Unit.lua` | Killing an enemy commander up close kills yours too |
| `GetRestricted`, `RestrictList` | `/lua/enhancementcommon.lua` | The build menu shows locked upgrades |
| `AddRestriction`, `RemoveRestriction` (per army) | `/lua/ScenarioFramework.lua` | Technology unlocks fail |
| `SetPlayableArea` | `/lua/ScenarioFramework.lua` | Gating between sectors fails |
| `CreateResourceDeposit`, and the deposits' prop and splat | The engine, and `CreateResources` in `/lua/sim/ScenarioUtilities.lua` | There's nothing to build extractors on |
| `SpawnPing`, `SpawnSpecialPing`, `UpdateMarker` | `/lua/SimPing.lua` | No pings, and no marker on the enemy's base |
| `ShowNISBars`, `HideNISBars`, `defaultZoom` | `/lua/ui/game/gamemain.lua` | No black bars, or an error at every gate |
| `SetColorMask` on bitmaps, from FAF's patch of the game | The engine | The icons are white |
| `PlayCommanderWarpInEffect`, which shows a commander after 2.1 seconds | `/lua/sim/units/CommandUnit.lua` | Commanders arrive invisible, or their upgrades show before they do |
| `OnCreateArmyBrain` and `AIPersonality` | `/lua/simInit.lua` | FAF's AI plays the bots too, or they do nothing |
| M28AI's `M28Map`, `M28Overseer`, `M28Team`, `M28ACU` and `M28Micro`, if it's there | `/mods/M28AI/lua/AI/` | An M28 stands still, or fights where the last sector was |
| `__active_mods`, with a mod's `location` | The engine | M28 can't be the enemy's commander |
| `AttachUnitsToTransports`, and `IssueTransportUnload` | `/lua/ScenarioFramework.lua`, the engine | Reinforcements and airlifts never arrive |
| `ShouldCreateInitialArmyUnits`, asked by `InitializeArmies` | `/lua/sim/ScenarioUtilities.lua` | The game adds a commander of its own at the start |
| `IgnoreRestrictions` | `/lua/game.lua` | Parts of the starting base vanish |
| `CreateUI` and its `mapGroup` | `/lua/ui/game/gamemain.lua` | The mod has no screens |
| `VictoryForArmy`, `DefeatForArmy`, `EndGame` | `/lua/sim/VictoryCondition` | A finished run doesn't reach the score screen |
| A map folder needs a `.scmap`, `_save.lua`, `_scenario.lua` and `_script.lua` | FAF's `init_faf.lua` | The maps aren't in the lobby |
| `ExtraArmies` in a scenario file | The lobby and the engine | There are no opponents, and the run says so and doesn't start |
| Buffs | `/lua/sim/Buff.lua` | Relics fail |
| `Callbacks`, `GetCurrentCommandSourceArmy` | `/lua/SimCallbacks.lua` | Every pick and vote fails |
| The UEF's unit and weapon classes | `/lua/terranunits.lua`, `/lua/terranweapons.lua` | The Reclaimed's units don't load, or don't fire |
| `UIFile`, which looks for icons in mods too | `/lua/ui/uiutil.lua` | Their build icons are missing |
| `SetToCurrentProfile`, `GetFromCurrentProfile`, `SavePreferences` | `/lua/user/prefs.lua` | Runs aren't saved |
| `AddOnSyncHashedCallback` | `/lua/UserSync.lua` | The mod's screens stay empty |
| `AIOpts` in `lobbyoptions.lua`, read from every installed mod | `/lua/ui/lobby/lobby.lua` | The mod's lobby settings disappear |
| `EnumerateSkirmishScenarios`, asked for through its module | `/lua/ui/maputil.lua`, `/lua/ui/dialogs/mapselect.lua` | The lobby shows every map of the mod's |
| `LastScenario`, and `LobbyOpt_` before an option's key, in the profile | `/lua/ui/lobby/lobby.lua` | Players pick the next map and Continue by hand |
| `sandbox` victory condition | `/lua/sim/VictoryCondition` | The game ends when a commander is removed at a gate |

After each FAF release, update your checkout of FAForever/fa and run `python tests/run.py` first. It names any commander upgrade that was added, renamed or removed.

## Running it

Requiem runs on your own engine, like any other mod. You need Supreme Commander: Forged Alliance and the FAF client, installed and each run once, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine/releases).

**`dev\install.bat`** copies the mod and its maps to your game's folders. Run it again after every change. It uses the FAF client's folder if you've set one there, and otherwise `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. It only ever replaces its own earlier copies. Then turn Requiem on in the Mods Manager and pick a map for act 1 in a skirmish.

**`dev\install.bat m28`** does the same, with M28AI as the enemy's commander from the start, for testing that.

**`dev\play.bat`** does that and starts an act straight away, without the lobby. The first time, it asks where your engine is, and remembers the answer in `dev/engine-path.txt`, which git ignores. Setting `RTS_ENGINE` overrides it. You can name an act or a map, a faction and a mode, then any of the engine's own options:

```bat
dev\play.bat 2 cybran --speed 2
dev\play.bat red2
dev\play.bat 1 uef campaign
```

When the game closes, it shows any errors from the log, which is `game.log` in this repository's folder.

**Don't link the game's folder to this repository.** The FAF client can delete a mod folder it wants to replace, and through a link that would be your work.

**Don't use `--vault` on this repository while the mod is installed.** The installed copy is the one that gets used, so you'd be testing old code.

**On other systems**, copy the folders yourself and start the engine with the options in `dev/requiem.ps1`.

## Debugging

Debugging is off for players, and on in the copy that `dev\install.bat` and `dev\play.bat` install. **Requiem: debugging** in the lobby's options changes it either way. The run reads the setting once, when it starts.

### In the game

**Debug**, beside the panel at the top, opens a window that can win, lose, restart or leave the fight, start any other in its place, make every opponent The Reclaimed, start over with a settlement, skip 30 seconds, send a wave or reinforcements, kill every enemy, fill your storage, make your commander safe or nearly dead, and give coins, a fragment, service with a burden to carry, or any technology, relic or base module. It also shows how many errors there have been, and the last lines of the log.

The buttons are listed in `modules/ui/Debug.lua`. What they do is in `modules/sim/Debug.lua`. To add one, add a line to both. Every player can use them, so nobody should have it on in a serious co-op game.

### In the log

| Lines starting | Say |
|---|---|
| `Requiem:` | What happened in the run, with the game's time: arrivals, waves, offers, picks, results |
| `Requiem debug:` | Details, and the result of the checks below |
| `Requiem error:` | Something broke, with where in the code. The run goes on if it can |
| `Requiem state:` | Everything about the run, from **Write state to the log** |

On the FAF client, F9 opens the log. Errors are warnings there, so somebody who sends you a log needs to have **warnings** switched on in that window. Without them it only says what went well. The last `Requiem:` line then tells you how far it came.

Four seconds after every gate, the mod checks each player: the commander is alive, at full health, with exactly the upgrades its items give; the whole base is there; and nothing is outside the sector. If not, that's a `Requiem error`.

### Playing the same run again

The route, offers and waves come from the run's seed, which the log names. To repeat a run, put it in the installed map's scenario file: `requiem = { act = 1, map = 'act1', seed = 22606 }`. Take it out again afterwards.

### Stepping through the code

RTS Core Engine has a Lua debugger for VS Code, with breakpoints in both the sim and the interface. Start with `dev\play.bat 1 uef --lua-debug`, and follow [its guide](https://github.com/ThomasMonkman/rts-core-engine/blob/develop/docs/guides/debugging-lua.md). The files it has open are the installed copies.

## Testing

### After any change

1. Run the checks that don't need the game. They take a few seconds, and GitHub runs them too after every push:

   ```sh
   pip install lupa
   python tests/run.py
   ```

   With [FAForever/fa](https://github.com/FAForever/fa) cloned beside this repository (or named with `--fa <folder>`), this also compares the mod with FAF's blueprints: every upgrade has a rule, and every base part exists and costs what the README says. The mod's own units are checked without it: that their files are there, and that weapons name bones their meshes have.

2. Install it, then play whole acts in the real engine. It takes a few minutes and opens no window:

   ```sh
   dev\install.bat
   python tests/engine.py --engine <rts-core-engine.exe>
   ```

   | Test | What it does |
   |---|---|
   | `full_run_...` | Goes through an act: every faction, every kind of stop, all five acts, once with eight players, twice with bots, and on the later maps of the other two series. Acts 4 and 5 are as long as an act can be. Before every gate it damages the commander and gives it a banned upgrade, and after it checks that both are gone. It also saves the run and continues it, trades, checks that the base faces the enemy, and that bots build an army |
   | `goals_act1` to `5` | Ends every fight of an act as a player would, and loses by its gate and by its commanders. It also calls in reinforcements and airlifts, watches the enemy build outposts, does every bonus goal of a settlement, fights The Reclaimed, and checks that each of their units arrives and goes where it's sent. Act 1 is done twice, and must go exactly the same |
   | `bonuses_act1`, `3` | Does every bonus goal, or what makes it fail |
   | `gear_...` | For each faction: gives the relics and technologies that do something of their own, and measures it. It builds an experimental, too |
   | `expedition_act1` to `3` | Takes something from the vault along. In act 1 it goes home, in act 2 it's lost, and in act 3 it goes on |
   | `campaign_act1` to `5` | Goes through each chapter: who's fought, every line, the decisions, and what comes after. In chapter 1 the commander dies and tries again, and in chapter 2 it leaves |
   | `interface` | Clicks its way through a fight: making an avatar, the relic an act starts with, the panel, the cards, an airlift, the build menu, the debug panel, the saved run |
   | `m28` | Only with `--m28 <uid>`, and M28AI installed. M28 plays four fights by itself, against half the enemy, beside a player who does nothing, and has to build a base and an army in each, inside the sector |
   | `two_computers`, `two_computers_bots` | Play the fights, and an act with two bots, on two copies of the engine over the network, which must agree |

   Installed with `dev\install.bat m28`, M28AI commands the enemy unless the lobby says otherwise. Then `goals_...` with `--m28 <uid>` goes through every fight against it.

   Name one to run only that one. To see what happened, look in the logs it names at the end.

3. Play it in a window, through at least two gates.

### Before a release

The tests cover most of the rules, so this is what's left for people:

- [ ] `python tests/run.py` with FAF's current release beside it, and `python tests/engine.py`
- [ ] An act in a window, from the lobby, with a copy installed from the zip. The lobby shows only the maps for act 1 before it, and has the next act's chosen after it
- [ ] The same with a bot, and a trade with it
- [ ] A chapter of the campaign in a window, reading everything
- [ ] Service and the vault are still there after the game was closed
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

**Don't raise `Format` in `modules/sim/Record.lua`** unless you also convert the old one: players would lose everything they've unlocked. A new field doesn't need it. It's simply empty in an old record.

### The FAF vault

Not done yet, because the mod hasn't been shown to work on the FAF client. When it is: upload the map folders first, each as a map of its own, and then the mod's folder. The vault wants the same new `version` and `uid`. If a map changed, raise its folder's version too (`requiem_act1.v0003`). RTS Core Engine's lobby also downloads missing maps and mods from there.

## The two engines

The mod should be ordinary FAF Lua that runs on both the FAF client and RTS Core Engine. Anything only one engine has must be optional: check that it exists, and play on without it.

| | FAF client | RTS Core Engine |
|---|---|---|
| Armies, enemies included | 16 | 63 |
| Player slots in FAF's lobby | 16 | 16 |
| Custom mesh shaders for elite units | Only by replacing the game's whole shader file | Yes, one file per effect, in its own format |
| Saving in a networked game | Not supported | Not supported |
| Functions of newer Lua: `xpcall`, `select`, `os`, `string.match`, `math.huge`... | None of them | All of them |
| An error caught with `pcall` | Says where it came from, call by call | Says the file and the line |

The missing functions are the easiest thing to get wrong, because everything works on RTS Core Engine. v0.3.0 ran each second of a run inside `xpcall`, so on the FAF client every run stopped in its first second, with nothing on screen. `test_functions_the_original_game_has` in `tests/run.py` now lists them. Add to it whatever else turns up.

**Keep the mod out of the engine's repository.** Only general improvements belong there, each as its own small pull request. Three would help this mod most:

- Hiding deposits outside the playable area, as the original game does. Until then `Camera.lua` limits how far out players can zoom.
- Telling the interface about deposits that are made later.
- Keeping a co-op group connected from one game to the next, so an act change wouldn't go through the lobby.

## Unproven parts

Check these first, because the design depends on them.

| Question | Why it matters | If it fails |
|---|---|---|
| Is it fun? | Only the owner has played it, for one debug run | Change the numbers first, then the fights |
| Does all of it work on the FAF client? | The mod is meant for both. v0.3.0 stopped in its first second there. Since that's fixed, whole runs go through in a rebuild of the game's Lua, but nobody has tried it in the game itself | Ask for the log with warnings on, and fix what differs |
| Is the enemy too strong now, or still too weak? | Its growth is measured with a bot, and people play better and worse than that | `Strength.grows` and `Waves` in `opponents.lua` |
| Does M28 cope with every version of itself? | It was tried with version 332 only | `M28.lua`, or take it out: without it, an M28 is one of the mod's own bots |
| Are bots any help, or only more enemies? | One adds an opponent and has to be worth it | `Bots.lua`, or `perPlayer` in `opponents.lua` |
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
| 2026-12-28 | The something is half the player's coins on Normal, and their newest relic too on Hard | Owner's decision, confirmed on 2026-12-29 |
| 2026-12-28 | Three fragments for RAS, from elite bonus goals only | Proposed, not confirmed |
| 2026-12-28 | The mod is called Requiem | Owner's decision |
| 2026-12-28 | One act is one game session | Mods don't load in the main menu, and leaving a game ends the co-op connection |
| 2026-12-28 | The mod runs on the player's own engine, installed like any other mod | Owner's decision |
| 2026-12-28 | Maps are generated, for up to eight players and as many opponents | Owner's decision |
| 2026-12-28 | One opponent for every player, instead of one attack lane for every two | From the above. Groups' opponents are each a little weaker |
| 2026-12-28 | The opponents are scripted, not FAF's AI | Proposed: a five-minute fight has to be as hard as its data says |
| 2026-12-28 | Losing the quantum gate costs the reward, not the run | Proposed: only the commander's death ends a run |
| 2026-12-28 | The base has an energy storage from the start | Proposed: without one nobody can overcharge, and support commanders are nearly unbeatable |
| 2026-12-28 | The Reclaimed: a faction of the mod's own, made of scrap, first as an enemy | Owner's decision |
| 2026-12-28 | What they can't build yet is the UEF's | Proposed: they broke away from it, and it lets them be fought now |
| 2026-12-28 | One opponent in five is The Reclaimed, with styles that only they have | Proposed |
| 2026-12-29 | The Reclaimed's commander and all 14 T1 buildings are their own | Owner's decision |
| 2026-12-29 | Their T1 factories turn into T2 HQs with an animation, and support factories look like smaller HQs | Owner's decision |
| 2026-12-29 | Nine T2 units of their own | Owner's decision |
| 2026-12-29 | All 15 T2 buildings of theirs, by the pictures and numbers the owner approved | Owner's decision |
| 2026-12-29 | The Yard Dog takes the Triad's place in their bases | Proposed. Since enemy bases got bigger, their flak, shield and artillery are in them too |
| 2026-12-29 | The Reclaimed have a wiki on GitHub | Owner's decision. That it's made in `docs/wiki/` is proposed, so that it changes together with the units |
| 2026-12-29 | Their T2 anti-air, missiles and gunship join the waves in act 3, and their T2 tank in act 2 | Proposed: act 2 keeps showing the T1 ones |
| 2026-12-29 | The Tinker hides what's around it from radar, instead of showing blips that aren't there as the UEF's does | Owner's decision |
| 2026-12-29 | The Foreman has one upgrade, the UEF's gun upgrade under another name | Proposed: a boss needs one. More would be a design of their own |
| 2026-12-29 | The maps' land comes from the Neroxis Map Generator | Owner's decision |
| 2026-12-29 | A gate shows where it leads, as FAF's co-op missions do, and players are shown where the enemy is | Owner's decision |
| 2026-12-29 | Radar and hydrocarbon plants from the start | Owner's decision |
| 2026-12-29 | The money is called Coalition Coins, and technologies and base modules can be bought with it | Owner's decision |
| 2026-12-29 | They can be bought after every stop, and relics and blueprints only from a merchant | Proposed, so that a merchant is still worth a stop |
| 2026-12-29 | Longer acts and one to five acts, as options | Owner's decision. That fragments get rarer with the length is proposed |
| 2026-12-29 | The lobby can choose the enemy's faction | Owner's decision |
| 2026-12-29 | The interface takes the style of the player's faction | Owner's decision |
| 2026-12-29 | Expedition, the campaign, faction progress and modifiers are built | Owner's decision. Everything below about them is proposed |
| 2026-12-29 | Every commander brings a relic and a technology, the first one too, so every run starts with a choice | Owner's decision |
| 2026-12-29 | Players can make avatars, each with one very basic relic and one very basic technology | Owner's decision. Four of each to choose from, all at the lowest prices, and four avatars a player are proposed |
| 2026-12-29 | The panel at the top can be made small, and is gone while the operation area expands | Owner's decision |
| 2026-12-29 | A relic that calls in a transport of T2 units, T3 once it's improved | Owner's decision. What's aboard and how often are proposed |
| 2026-12-29 | The starting base's defences stand between it and the enemy's | Owner's decision. The walls are proposed |
| 2026-12-29 | Civilian settlements, neutral or hostile, with bonus goals for both | Owner's decision. That half of the fights have one, and what the goals are, is proposed |
| 2026-12-29 | Everyone gets a relic at the start of each act | Owner's decision. That it's one of three is proposed |
| 2026-12-29 | Maps come in series. Players choose or randomise what they get, and the lobby only shows the next one | Owner's decision. The campaign stays on the first series: proposed, because it's told about those places |
| 2026-12-29 | The enemy calls in reinforcements in waves when a fight takes too long | Owner's decision. Fights with a clock of their own don't: proposed |
| 2026-12-29 | Timed goals are longer on Normal, and longer than that on Hard | Owner's decision. By about a fifth each time, with Easy as it was, is proposed |
| 2026-12-29 | Bots can play along, and the enemy scales to players and bots | Owner's decision. That the mod plays them, and that they don't vote, is proposed |
| 2026-12-29 | Technologies and relics that aren't one faction's can be traded | Owner's decision. Coins in a trade are proposed |
| 2026-12-29 | The enemy's bases are bigger | Owner's decision. What's in them, and that they expand with outposts that make the waves bigger, is proposed |
| 2026-12-29 | The enemy grows slightly more than the players on Normal, and a lot more on Hard | Owner's decision. That it goes by stops and not by what players own is proposed, and so are the numbers |
| 2026-12-29 | The mod works with M28AI | Owner's decision. That it plays as a teammate and not as the enemy is proposed |
| 2026-12-29 | Every map has sectors of several sizes and kinds of land | Owner's decision |
| 2026-12-29 | Service is earned by winning fights, in every mode, and never lost | Proposed: losing a run should still get you somewhere |
| 2026-12-29 | Modifiers are called burdens. They're only for Hard, unlocked one at a time, and pay nothing | Proposed |
| 2026-12-29 | What an expedition takes along leaves the vault and is lost with it, all but one thing | Owner's decision |
| 2026-12-29 | An expedition's enemy gets stronger with what's taken along | Proposed, so that taking less is a choice too |
| 2026-12-29 | In the campaign a lost fight can be tried again | Proposed: a story you can lose after two hours is one nobody finishes |
| 2026-12-29 | FOREMAN is the campaign's enemy, and what it wants is to close every gate | Proposed |
| 2026-12-29 | A saved run keeps its difficulty | Proposed. Otherwise a run could be won on Easy and count as Hard |
| 2026-12-28 | GitHub publishes a release when a new version is in the changelog | Owner's decision to have a pipeline. How it works is proposed |

Still open: the questions under "Still undecided" in the [README](README.md#still-undecided).
