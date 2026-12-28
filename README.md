# Requiem

A path-based roguelike mod for Supreme Commander: Forged Alliance, for one to eight players.

Your commander gates into hostile ground, fights through a short objective, and gates out again. You choose the route, collect technology, relics and base parts along it, and try to beat three acts. If your commander dies, the run is over.

> **Status: a prototype.** You can play one short run of five sectors ([how](#play-the-prototype)). The rest of this README describes the planned mod: there's no route, merchant, money or co-op yet, and every number is a starting value to be changed by playtesting.

**Contents:** [Play the prototype](#play-the-prototype) · [The short version](#the-short-version) · [How to play](#how-to-play) · [Your commander](#your-commander) · [Your base](#your-base) · [Rewards](#rewards) · [The merchant](#the-merchant) · [Co-op](#co-op) · [Modes and difficulty](#modes-and-difficulty) · [Installing](#installing) · [Known limits](#known-limits) · [Still undecided](#still-undecided)

## Play the prototype

You need the game, the FAF client's files, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine). Requiem is an ordinary mod, so it runs on the engine you already have.

1. Download the newest zip from [Releases](https://github.com/StarStrydxr/Requiem/releases), and copy its `mods` and `maps` folders into `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`.
2. Start your engine. Turn on **Requiem** in the **Mods Manager**.
3. Choose **Skirmish**, pick the map **Requiem prototype** and your faction, and launch.

| Sector | To win it |
|---|---|
| 1. The landing | Hold out for 4 minutes |
| 2. The foundry | Destroy 3 factories |
| 3. The hunter | Kill a support commander. It comes for you after 3½ minutes |
| 4. The gatekeeper | Protect a quantum gate for 4½ minutes |
| 5. The warden | Kill the enemy commander. It comes for you after 4 minutes |

Waves keep coming, and each is bigger than the last. After every sector but the last you choose one of three technologies, then one of three relics. Then you gate out: your base, your army and any upgrades you built stay behind, and your commander arrives at full health with only what its relics give. If it dies, or the quantum gate is lost, the run is over.

The build menu only shows what you've unlocked.

Two players can share a run, but the enemies don't get stronger for it yet. Both need the mod from the same zip.

It hasn't been tried in the FAF client's own game yet.

If you're working on the mod, install it from this repository with `dev\install.bat` instead ([more](MAINTAINING.md#running-it)).

## The short version

- A run is **three acts of five stops**. Fights last 5 to 8 minutes, an act about 30.
- **You keep** your commander, technology, relics, base modules, blueprints and money.
- **You lose** your base, your army and every commander upgrade at each gate.
- Your commander starts every sector at **full health**.
- You start each sector with a **ready-made base** that improves as the run goes on.
- You earn **Requisition (RQ)** and spend it at the **merchant**.

## How to play

### 1. Set up the run

Pick a faction, a mode, a difficulty and a run length (one act or three) in the lobby. The mod decides when the run is won or lost, whatever victory condition is set.

### 2. Pick your route

Each act has five stops, and you choose your way through stops 2, 3 and 4. The middle path lets you switch sides. The outer ones don't: a second-stop elite leads to another elite, and an event leads to a merchant.

| Stop | What you can find there |
|---|---|
| 1 | A fight |
| 2 | An elite fight, a fight or an event |
| 3 | An elite fight, a fight or a merchant |
| 4 | A merchant or a workshop |
| 5 | The act's boss |

| Kind of stop | What happens | Pays |
|---|---|---|
| Fight | One main goal and one bonus goal | 50 RQ, and one of three technologies |
| Elite fight | A harder fight with a harder bonus goal | 90 RQ, and one of three relics |
| Event | A short choice, often a trade | About 25 RQ, or something stranger |
| Merchant | Spend RQ | |
| Workshop | Improves one relic or base module you own | |
| Boss | The act's final fight | 120 RQ, and one of three base modules |

Any bonus goal pays 15 RQ more. An elite's bonus goal also drops a [RAS fragment](#ras-the-jackpot).

### 3. Clear the sector

Your commander gates in, your base is already standing, and the main goal appears. Goals include holding out, destroying a base, killing a target, capturing something, and protecting something.

Finish the main goal to win the sector. The bonus goal is optional and gone for good once you leave. If the main goal fails but your commander lives, you move on without a reward.

Kills pay nothing, so there's no reason to stay longer than you need.

### 4. Gate out

Pick your reward, then your next stop. The commander gates out, and everything else stays behind.

### 5. Beat the boss

Beating the boss ends the act and improves your base. The next act is a new map. Beat the third boss to win.

## Your commander

Your commander survives from sector to sector and keeps its veterancy. It arrives at full health, but **every upgrade is stripped at the gate**. You start each sector with none, unless an item gives you one.

You can't build upgrades freely either. An upgrade is locked unless you own something that unlocks it.

| Faction | Never a starting upgrade | An item can give at the start |
|---|---|---|
| UEF | Personal shield, shield field, tactical missiles, tactical nuke, teleport | Gun, T2 and T3 engineering, nano-repair, drones |
| Aeon | Chrono dampener, both personal shields, teleport, second-stage RAS | Gun range, gun speed, T2 and T3 engineering, sensors |
| Cybran | Microwave laser, cloak, teleport | Gun, T2 and T3 engineering, stealth, nano-repair, torpedoes |
| Seraphim | Splash gun, tactical missiles, teleport, second-stage RAS | Gun, T2 and T3 engineering, both stages of nano-repair and regen field |

First-stage RAS can also be a starting upgrade, but only through fragments (below).

**Blueprints** are how you get the banned ones. A blueprint lets you build that upgrade during a sector, at its normal cost and build time. The next gate strips it, and you can build it again in the next sector.

The usual slot rules still apply. If two items need the same slot, the newer one is on at the start.

### RAS, the jackpot

The first stage of the Resource Allocation System is the only economy upgrade you can start with, and the hardest item in the game to get.

- It takes **three RAS fragments**.
- A fragment drops only from an **elite fight's bonus goal**. Miss the goal and that fragment is gone.
- There are at most two elites on a route through an act, so the earliest you can finish it is act 2.
- It is never sold, never a normal reward, and never carried between runs.

It gives 12 to 18 mass and 1,700 to 2,700 energy a second depending on faction. That's worth two or three T2 mass extractors before you count the energy.

## Your base

You never rebuild from nothing. Each sector starts with a finished base for your faction, and it gets a little better twice an act.

| From | Added | Total worth in mass |
|---|---|---|
| Act 1, stop 1 | 4 T1 mexes, 4 T1 power generators, a land factory, 2 engineers | 788 |
| Act 1, stop 3 | Point defence | 1,038 |
| Act 2, stop 1 | Air factory, radar | 1,328 |
| Act 2, stop 3 | Anti-air turret, 2 engineers | 1,582 |
| Act 3, stop 1 | 2 T1 mexes, mass storage | 1,854 |
| Act 3, stop 3 | Point defence, anti-air turret | 2,254 |

These free steps are all T1. **Base modules** are where the better parts come from. Each one changes your base for the rest of the run:

- One of your mexes arrives as a T2 mex (6 mass a second instead of 2)
- A T2 power generator
- A T2 land factory
- A shield generator
- A hydrocarbon plant
- Tactical missile defence

## Rewards

| Reward | What it does | Lasts |
|---|---|---|
| **Technology** | Unlocks units and buildings you can build. You start with a small T1 set | The whole run |
| **Relic** | A buff, or a rule change such as a unit gaining a new trick | The whole run |
| **Base module** | A better part for your starting base | The whole run |
| **Commander item** | Gives an allowed upgrade at the start of every sector | The whole run |
| **Blueprint** | Lets you build a banned upgrade during a sector | The whole run, but you rebuild it each sector |
| **RAS fragment** | Three make first-stage RAS a starting upgrade | The whole run |

Commander items appear among the relics. Custom units and buildings are planned for a later version, as technology rewards.

## The merchant

Every route through an act passes at least one chance to visit a merchant: at stop 3 after a fight or an event, or at stop 4 in place of the workshop.

| For sale | In stock | Price in RQ |
|---|---|---|
| Technology | 3 | 60 to 180 |
| Relic | 2 | 60 to 180 |
| Base module | 1 | 90 to 150 (a T2 mex is 150) |
| Blueprint | 1 | 180 |
| New stock | Any number | 20, then 10 more each time you do it on that visit |

In act 1, expect about 75 to 130 RQ at the stop 3 merchant, or 150 to 275 at stop 4. That's one or two purchases, so you're choosing, not collecting.

RQ you don't spend carries to the next act.

## Co-op

- One to eight players, each with their own commander, base, technology, relics, RQ and shop stock.
- Everyone votes on the next stop. A tie is broken at random.
- You can give RQ to another player at a merchant.
- When the team earns a RAS fragment, everyone gets one.
- More players means **more attack lanes and more goals**, not tougher enemies. The starting rule is one lane for every two players.
- If your commander dies while a teammate's survives, you miss that sector's rewards and RQ, and come back at the next gate. The run ends when every commander is down.

Sixteen players is a possible later goal. It would only work on RTS Core Engine: the original game allows 16 armies in total, enemies included.

## Modes and difficulty

| Mode | Players | What carries into the next run |
|---|---|---|
| **Roguelike** | 1 to 8 | Only new unlocks, which join the reward pool |
| **Expedition** | 1 | A capped loadout of items and buffs, chosen at your hub |
| **Campaign** | 1 | Story progress, along a fixed route with dialogue |

**Difficulty** changes how strong the enemy is: 75% on Easy, 100% on Normal, 130% on Hard. Winning on Hard opens **modifiers** you can stack, such as higher prices, no workshops, or tougher bosses.

**Faction progress** is tracked separately for each faction. Playing one unlocks new starting commanders for it, each with a different first relic and technology set.

RAS fragments can't be taken into an Expedition.

## Installing

For the prototype, see [above](#play-the-prototype). This is how the finished mod will be installed:

1. You need Supreme Commander: Forged Alliance (Steam or GOG) and either the [FAF client](https://www.faforever.com) or [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine) with FAF's Lua. The mod is being written for both. So far it has only been run on RTS Core Engine.
2. Put the `requiem` folder in your `mods` folder and the three `requiem_act` folders in your `maps` folder. On Windows both are in `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. Don't rename the folders.
3. Start the game, open a lobby, turn on **Requiem** in the mod list, and choose the act 1 map.

In a co-op game, everyone needs the same version of the mod and the maps.

To play co-op on RTS Core Engine, the host opens **Multiplayer LAN > Create** and shares the join code it copies to the clipboard. Everyone else pastes it into the address box, with port 1.

### Continuing a saved run

A run is saved after every stop. Open the lobby with the act's map and choose **Continue run**. In co-op the host's save is used, and players should take the same slots as before.

## Known limits

- **You can't save in the middle of a sector in co-op.** The game doesn't allow saves in networked games. If you stop mid-sector, you restart that stop.
- **Co-op players return to the lobby between acts**, because leaving a game ends the connection.
- **The menus are in the game, not the main menu.** Mods aren't loaded there, so the route map, the merchant and the Expedition hub all open once a game has started.

## Still undecided

- Is the workshop the right choice to offer against the stop 4 merchant? It replaced a repair bay, which had no use once commanders arrived at full health.
- Is missing one sector's rewards the right penalty for dying in co-op?
- Should the commander keep its veterancy? Planned as yes.

## For contributors

[MAINTAINING.md](MAINTAINING.md) covers how the mod is put together, how to run it, add content, test it and release it. [docs/step-1.md](docs/step-1.md) is what's being worked on now.

Not affiliated with or endorsed by Square Enix, Gas Powered Games or FAForever. No licence has been chosen yet, so please ask before reusing any of it.
