# Requiem

A path-based roguelike mod for Supreme Commander: Forged Alliance, for one to eight players.

Your commander gates into hostile ground, fights through a short objective, and gates out again. You choose the route, collect technology, relics and base parts along it, and try to beat three acts. If your commander dies, the run is over.

> **Status: a test version.** The roguelike mode is all there: three acts, the route, the merchant, co-op for up to eight, and saved runs. It has been tested on RTS Core Engine but hardly played, so every number is a guess. [What isn't there yet](#planned).

**Contents:** [Installing](#installing) · [The short version](#the-short-version) · [How to play](#how-to-play) · [Your commander](#your-commander) · [Your base](#your-base) · [Rewards](#rewards) · [The merchant](#the-merchant) · [The enemy](#the-enemy) · [Co-op](#co-op) · [Saved runs](#saved-runs) · [Planned](#planned) · [Known limits](#known-limits) · [Still undecided](#still-undecided)

## Installing

You need the game (Steam or GOG), the [FAF client](https://www.faforever.com) installed and run once, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine). Requiem is an ordinary mod, so it runs on the engine you already have. It's written for the FAF client's own game too, but nobody has tried it there yet.

1. Download the newest zip from [Releases](https://github.com/StarStrydxr/Requiem/releases), and copy its `mods` and `maps` folders into `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. Don't rename anything inside them.
2. Start your engine. Turn on **Requiem** in the **Mods Manager**.
3. Choose **Skirmish**, pick the map **Requiem act 1: The Verge** and your faction, leave the slots nobody plays empty, and launch.

In co-op, everyone needs the mod and maps from the same zip. The host opens **Multiplayer LAN > Create** and shares the join code it copies to the clipboard. Everyone else pastes it into the address box, with port 1.

If you're working on the mod, install it from this repository with `dev\install.bat` instead ([more](MAINTAINING.md#running-it)).

## The short version

- A run is **three acts of five stops**. Each act is a map of its own. Fights last about 5 minutes, an act about 30.
- **You keep** your commander, technology, relics, base modules, blueprints and money.
- **You lose** your base, your army and every commander upgrade at each gate.
- Your commander starts every sector at **full health**.
- You start each sector with a **ready-made base** that improves as the run goes on.
- You earn **Requisition (RQ)** and spend it at the **merchant**.

Three things worth knowing before the first fight:

- **Build at once.** Your base is ready, and the first wave leaves after 40 seconds.
- **Overcharge** support commanders. It does most of the work, and your base has the energy storage it needs. Keep that storage alive.
- **The build menu only shows what you've unlocked.** That's meant to be so.

## How to play

### 1. Pick your route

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
| Elite fight | A harder fight | 90 RQ, and one of three relics |
| Event | A short choice, often a trade | About 25 RQ, or something stranger |
| Merchant | Spend RQ | |
| Workshop | Improves one relic or base module you own, for nothing | |
| Boss | The act's final fight | 120 RQ, and one of three base modules |

The bonus goal of a fight or an elite pays 15 RQ more. An elite's also drops a [RAS fragment](#ras-the-jackpot).

### 2. Win the fight

Your commander gates in, your base is already standing, and the panel at the top says what to do. Click it to see where.

| Fight | To win it |
|---|---|
| The landing | Hold out for 4½ minutes |
| The foundry | Destroy every enemy factory |
| The hunter | Kill the support commanders. They come for you after 3½ minutes |
| The gatekeeper | Protect a quantum gate for 4½ minutes |
| The relay | Hold the middle with ground units, for a minute in all, with no enemy in it |
| **Elite:** The stronghold | Destroy every factory, behind real defences |
| **Elite:** The siege | Hold out for 6 minutes, against more |
| **Elite:** The pack | Kill the support commanders. They come sooner, with company |
| **Bosses** | Kill the enemy commanders: The warden, The marshal and Requiem |

The bonus goal is optional: win quickly, keep every commander above half its health, take extra mass points, destroy a factory, or lose none. If you lose the quantum gate but your commander lives, you move on without a reward.

Waves keep coming and keep growing, and kills pay nothing, so there's no reason to stay longer than you need.

### 3. Gate out

Pick your reward, then your next stop. The commander gates out, and everything else stays behind.

### 4. Beat the boss

That ends the act, and [saves your run](#saved-runs) for the next one. Beat the third boss to win.

## Your commander

Your commander survives from sector to sector and keeps its veterancy. It arrives at full health, but **every upgrade is stripped at the gate**. You start each sector with none, unless an item gives you one.

You can't build upgrades freely either. An upgrade is locked unless you own something that unlocks it.

| Faction | Never a starting upgrade | An item can give at the start |
|---|---|---|
| UEF | Personal shield, shield field, tactical missiles, tactical nuke, teleport | Gun, T2 and T3 engineering, nano-repair |
| Aeon | Chrono dampener, both personal shields, teleport, second-stage RAS | Gun, T2 and T3 engineering |
| Cybran | Microwave laser, cloak, teleport | Gun, T2 and T3 engineering, nano-repair |
| Seraphim | Splash gun, tactical missiles, teleport, second-stage RAS | Gun, T2 and T3 engineering, both stages of nano-repair |

First-stage RAS can also be a starting upgrade, but only through fragments (below).

**Blueprints** are how you get the banned ones. A blueprint lets you build that upgrade during a sector, at its normal cost and build time. The next gate strips it, and you can build it again in the next sector. The merchant sells them, and an event can hold one.

The usual slot rules still apply. If two items need the same slot, the newer one is on at the start, and you can build the older one again during the fight.

### RAS, the jackpot

The first stage of the Resource Allocation System is the only economy upgrade you can start with, and the hardest item in the game to get.

- It takes **three RAS fragments**.
- A fragment drops only from an **elite fight's bonus goal**. Miss the goal and that fragment is gone.
- There are at most two elites on a route through an act, so the earliest you can finish it is act 2.
- It is never sold, never a normal reward, and never carried between runs.

It gives 12 to 18 mass and 1,700 to 2,700 energy a second depending on faction. That's worth two or three T2 mass extractors before you count the energy. It takes a slot, though: the gun's for UEF and Seraphim, and nano-repair's for Cybran.

## Your base

You never rebuild from nothing. Each sector starts with a finished base for your faction, and it gets a little better twice an act.

| From | Added | Total worth in mass |
|---|---|---|
| Act 1, stop 1 | 4 T1 mexes, 4 T1 power generators, an energy storage, a land factory, 2 engineers | 1,038 |
| Act 1, stop 3 | Point defence | 1,288 |
| Act 2, stop 1 | Air factory, radar | 1,578 |
| Act 2, stop 3 | Anti-air turret, 2 engineers | 1,832 |
| Act 3, stop 1 | 2 T1 mexes, mass storage | 2,104 |
| Act 3, stop 3 | Point defence, anti-air turret | 2,504 |

These free steps are all T1. **Base modules** are where the better parts come from. Each one changes your base for the rest of the run, and a workshop can improve the first four:

- One of your mexes arrives as a T2 mex (6 mass a second instead of 2)
- A T2 power generator
- Your land factory arrives as a T2 factory
- Two more point defences
- A shield generator, and the power to run it
- A hydrocarbon plant
- Tactical missile defence and two more anti-air turrets

## Rewards

| Reward | What it does | Lasts |
|---|---|---|
| **Technology** | Unlocks units and buildings you can build. You start with a small T1 set | The whole run |
| **Relic** | A buff, a commander upgrade, or something new such as tanks that gate in with you | The whole run |
| **Base module** | A better part for your starting base | The whole run |
| **Blueprint** | Lets you build a banned upgrade during a sector | The whole run, but you rebuild it each sector |
| **RAS fragment** | Three make first-stage RAS a starting upgrade | The whole run |

There are 15 technologies, 15 relics and 7 base modules. Three of the technologies, T3 land among them, are only offered from act 2 on.

## The merchant

Every route through an act passes at least one chance to visit a merchant: at stop 3 after a fight or an event, or at stop 4 in place of the workshop. Each player has their own stock.

| For sale | In stock | Price in RQ |
|---|---|---|
| Technology | 3 | 60 to 180 |
| Relic | 2 | 70 to 150 |
| Base module | 1 | 90 to 150 (a T2 mex is 150) |
| Blueprint | 1 | 180 |
| New stock | Any number | 20, then 10 more each time you do it on that visit |

In act 1, expect about 75 to 130 RQ at the stop 3 merchant, or 150 to 275 at stop 4. That's one or two purchases, so you're choosing, not collecting.

RQ you don't spend carries to the next act.

## The enemy

There's **one opponent for every player**, up to eight. Each has an army, a base, one of the four factions and one of four styles:

| Style | Sends |
|---|---|
| Line | Tanks, with some artillery |
| Swarm | Many cheap units |
| Battery | Artillery and missiles, which outrange your turrets |
| Raiders | Tanks and aircraft |

An opponent sends a wave about every half minute, and each is bigger than the last. Every third one comes from the side. An opponent whose factories are all destroyed sends no more.

**Difficulty** is in the lobby's options. Easy has three quarters of the enemy, and Hard nearly a third more. In [co-op](#co-op) it also decides what losing your commander costs.

## Co-op

- One to eight players, each with their own commander, base, technology, relics, RQ and shop stock.
- Everyone votes on the next stop. A tie is broken at random.
- You can give RQ to another player at a merchant.
- When a bonus goal drops a RAS fragment, everyone whose commander lives gets one.
- More players means **more opponents, not tougher ones**. The opponents of a group are each a little weaker, down to about 80% with eight players.
- The run ends when every commander is down. If yours dies while a teammate's survives, you come back at the next gate, at a price that depends on the difficulty:

| Difficulty | What losing your commander costs you |
|---|---|
| Easy | That sector's rewards and pay |
| Normal | The same, and half your RQ |
| Hard | The same as Normal, and your newest relic |

RAS fragments are never taken, but a relic goes with the commander upgrade it gave.

Sixteen players is a possible later goal. It would only work on RTS Core Engine: the original game allows 16 armies in total, enemies included.

## Saved runs

A run is saved after every stop, on the computer of the player in the first slot. There's one saved run at a time.

- **To the next act:** back in the lobby, pick the next act's map, set **Requiem: run** to **Continue** in the options, and launch.
- **To stop and go on later:** the same, with the map of the act you're in. You're back at the choice of route after the last stop you finished.

In co-op, everyone takes the same slot and faction as before.

## Planned

None of this exists yet:

- **Expedition**, for one player: a capped loadout of items and buffs, chosen at a hub, carries into the next run. RAS fragments can't be taken along.
- **Campaign**, for one player: a story along a fixed route.
- **Faction progress:** playing a faction unlocks new starting commanders for it, each with a different first relic and technology.
- **Modifiers** to stack after winning on Hard, such as higher prices, no workshops, or tougher bosses.
- **Custom units and buildings**, as technology rewards.

## Known limits

- **You can't save in the middle of a fight.** If you stop there, you're back at the choice of route before it.
- **You return to the lobby between acts.** Each act is a map, and leaving a game ends a co-op connection.
- **The menus are in the game, not the main menu.** Mods aren't loaded there.
- **Saves don't always survive a new version** of the mod. One that doesn't is refused, and says so.

## Still undecided

- Should the commander keep its veterancy? It does now.
- Are three fragments the right price for first-stage RAS?

## For contributors

[MAINTAINING.md](MAINTAINING.md) covers how the mod is put together, how to run it, add content, test it and release it. [docs/status.md](docs/status.md) says what's built and what's next, and [CHANGELOG.md](CHANGELOG.md) what changed.

Not affiliated with or endorsed by Square Enix, Gas Powered Games or FAForever. No licence has been chosen yet, so please ask before reusing any of it.
