# Requiem

A path-based roguelike mod for Supreme Commander: Forged Alliance, for one to eight players.

Your commander gates into hostile ground, fights through a short objective, and gates out again. You choose the route, collect technology, relics and base parts along it, and try to beat every act of the run. If your commander dies, the run is over.

There are three modes: the **roguelike** for any number of players, and for one player the **[Expedition](#expedition)**, where you take things along and bring others home, and a **[Campaign](#the-campaign)** with a story.

> **Status: a test version.** All three modes are there, with up to five acts, co-op for up to eight, and saved runs. It has been tested on RTS Core Engine but hardly played, so every number is a guess. [What isn't there yet](#planned).

**Contents:** [Installing](#installing) · [The short version](#the-short-version) · [How to play](#how-to-play) · [Your commander](#your-commander) · [Your base](#your-base) · [Rewards](#rewards) · [Coalition Coins](#coalition-coins) · [The enemy](#the-enemy) · [Options](#options) · [Service](#service-to-a-faction) · [Burdens](#burdens) · [Expedition](#expedition) · [The campaign](#the-campaign) · [Co-op](#co-op) · [Saved runs](#saved-runs) · [Planned](#planned) · [Known limits](#known-limits) · [Still undecided](#still-undecided)

## Installing

You need the game (Steam or GOG), the [FAF client](https://www.faforever.com) installed and run once, and [RTS Core Engine](https://github.com/ThomasMonkman/rts-core-engine). Requiem is an ordinary mod, so it runs on the engine you already have. It's written for the FAF client's own game too, but nobody has tried it there yet.

1. Download the newest zip from [Releases](https://github.com/StarStrydxr/Requiem/releases), and copy its `mods` and `maps` folders into `Documents\My Games\Gas Powered Games\Supreme Commander Forged Alliance`. Don't rename anything inside them.
2. Start your engine. Turn on **Requiem** in the **Mods Manager**.
3. Choose **Skirmish**, pick the map **Requiem act 1: The Verge** and your faction, leave the slots nobody plays empty, and launch. The mod's [options](#options) are with the lobby's others.

In co-op, everyone needs the mod and maps from the same zip. The host opens **Multiplayer LAN > Create** and shares the join code it copies to the clipboard. Everyone else pastes it into the address box, with port 1.

If you're working on the mod, install it from this repository with `dev\install.bat` instead ([more](MAINTAINING.md#running-it)).

## The short version

- A run is **three acts of five stops**, unless you [choose otherwise](#options). Each act is a map of its own. Fights last about 5 minutes, an act about 30.
- You choose **who goes**: each of your faction's commanders brings a relic and a technology.
- **You keep** your commander, technology, relics, base modules, blueprints and money.
- **You lose** your base, your army and every commander upgrade at each gate.
- Your commander starts every sector at **full health**.
- You start each sector with a **ready-made base** that improves as the run goes on.
- You earn **Coalition Coins (CC)** and spend them between stops, or at a merchant.

Four things worth knowing before the first fight:

- **Build at once.** Your base is ready, and the first wave leaves after 40 seconds.
- **You're shown where the enemy is.** The camera goes there when you arrive, and a marker stays on the map.
- **Overcharge** support commanders. It does most of the work, and your base has the energy storage it needs. Keep that storage alive.
- **The build menu only shows what you've unlocked.** That's meant to be so.

## How to play

### 0. Choose who goes

Before the first fight you choose one of your faction's commanders. They're all the same unit, and differ in the relic and the technology they start with. The first is always there, and [service](#service-to-a-faction) to the faction opens the others.

### 1. Pick your route

An act normally has five stops, and you choose your way through stops 2, 3 and 4. The middle path lets you switch sides. The outer ones don't: a second-stop elite leads to another elite, and an event leads to a merchant.

| Stop | What you can find there |
|---|---|
| 1 | A fight |
| 2 | An elite fight, a fight or an event |
| 3 | An elite fight, a fight or a merchant |
| 4 | A merchant or a workshop |
| 5 | The act's boss |

| Kind of stop | What happens | Pays |
|---|---|---|
| Fight | One main goal and one bonus goal | 50 CC, and one of three technologies |
| Elite fight | A harder fight | 90 CC, and one of three relics |
| Event | A short choice, often a trade | About 25 CC, or something stranger |
| Merchant | More to buy than between stops | |
| Workshop | Improves one relic or base module you own, for nothing | |
| Boss | The act's final fight | 120 CC, and one of three base modules |

The bonus goal of a fight or an elite pays 15 CC more. An elite's also drops a [RAS fragment](#ras-the-jackpot).

While you choose, **Buy supplies** offers you two technologies and a base module. [More about buying](#coalition-coins).

### 2. Win the fight

Your commander gates in, your base is already standing, and the panel at the top says what to do. Click it to see where.

On arrival, the camera shows you the enemy's base and then your commander. A ping marks both, a marker stays on the enemy's base, and the panel says which way it is.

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
| **Bosses** | Kill the enemy commanders. Every act has its own boss, and the last is always Requiem |

The bonus goal is optional: win quickly, keep every commander above half its health, take extra mass points, destroy a factory, or lose none. If you lose the quantum gate but your commander lives, you move on without a reward.

Waves keep coming and keep growing, and kills pay nothing, so there's no reason to stay longer than you need.

### 3. Gate out

Pick your reward, then your next stop. The operation area expands and you see where you're going. Then your commander gates there, and everything else stays behind.

### 4. Beat the boss

That ends the act, and [saves your run](#saved-runs) for the next one. Beat the last act's boss to win.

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

- It takes **three RAS fragments** in a normal run.
- A fragment drops only from an **elite fight's bonus goal**. Miss the goal and that fragment is gone.
- There are at most two elites on a route through a normal act, so the earliest you can finish it is act 2.
- A longer run has more elites, so it takes more fragments: half of all there could be. The panel says how many.
- It is never sold, never a normal reward, and never carried between runs.

It gives 12 to 18 mass and 1,700 to 2,700 energy a second depending on faction. That's worth two or three T2 mass extractors before you count the energy. It takes a slot, though: the gun's for UEF and Seraphim, and nano-repair's for Cybran.

## Your base

You never rebuild from nothing. Each sector starts with a finished base for your faction, and it gets a little better twice an act.

| From | Added | Total worth in mass |
|---|---|---|
| Act 1, stop 1 | 4 T1 mexes, a hydrocarbon plant, 4 T1 power generators, an energy storage, radar, a land factory, 2 engineers | 1,278 |
| Act 1, stop 3 | Point defence | 1,528 |
| Act 2, stop 1 | Air factory, 2 T1 power generators | 1,888 |
| Act 2, stop 3 | Anti-air turret, 2 engineers | 2,142 |
| Act 3, stop 1 | 2 T1 mexes, mass storage | 2,414 |
| Act 3, stop 3 | Point defence, anti-air turret | 2,814 |
| Act 4, stop 1 | Land factory, 4 T1 power generators | 3,354 |
| Act 4, stop 3 | Point defence, 2 engineers | 3,708 |
| Act 5, stop 1 | Mass storage, energy storage, 4 T1 power generators | 4,458 |
| Act 5, stop 3 | Point defence, anti-air turret | 4,858 |

These free steps are all T1. **Base modules** are where the better parts come from. Each one changes your base for the rest of the run, and a workshop can improve the first five:

- One of your mexes arrives as a T2 mex (6 mass a second instead of 2)
- A T2 power generator
- Your land factory arrives as a T2 factory
- Two more point defences
- A second land factory and another engineer
- A shield generator, and the power to run it
- Tactical missile defence and two more anti-air turrets

## Rewards

| Reward | What it does | Lasts |
|---|---|---|
| **Technology** | Unlocks units and buildings you can build. You start with a T1 set, radar and hydrocarbon plants included | The whole run |
| **Relic** | A buff, a commander upgrade, or something new such as tanks that gate in with you | The whole run |
| **Base module** | A better part for your starting base | The whole run |
| **Blueprint** | Lets you build a banned upgrade during a sector | The whole run, but you rebuild it each sector |
| **RAS fragment** | Enough of them make first-stage RAS a starting upgrade | The whole run |

There are 15 technologies, 23 relics and 7 base modules. Three of the technologies, T3 land among them, are only offered from act 2 on. Eight of the relics belong to one faction each, and [service](#service-to-a-faction) opens them.

## Coalition Coins

Coalition Coins (CC) are the run's money. Fights pay them, and there are two places to spend them:

- **Supplies**, a button on the route after every stop. What's on offer changes with each stop.
- **A merchant**, who has more, and the only relics and blueprints for sale. Every route through an act passes at least one chance to visit one: at stop 3 after a fight or an event, or at the second last stop in place of the workshop.

Each player has their own stock at both, at the same prices.

| For sale | Supplies | Merchant | Price in CC |
|---|---|---|---|
| Technology | 2 | 3 | 60 to 180 |
| Relic | | 2 | 70 to 150 |
| Base module | 1 | 1 | 90 to 150 (a T2 mex is 150) |
| Blueprint | | 1 | 180 |
| New stock | | Any number | 20, then 10 more each time you do it on that visit |

In act 1, expect to have earned about 75 to 130 CC by stop 3, or 150 to 275 by stop 4. That's one or two purchases, so you're choosing, not collecting.

Coins you don't spend carry to the next act.

## The enemy

There's **one opponent for every player**, up to eight. Each has an army, a base, a faction and a style. It's UEF, Aeon, Cybran, Seraphim or [The Reclaimed](#the-reclaimed), each as likely as the others, unless you [choose one](#options). The first four share four styles:

| Style | Sends |
|---|---|
| Line | Tanks, with some artillery |
| Swarm | Many cheap units |
| Battery | Artillery and missiles, which outrange your turrets |
| Raiders | Tanks and aircraft |

An opponent sends a wave about every half minute, and each is bigger than the last. Every third one comes from the side. An opponent whose factories are all destroyed sends no more.

### The Reclaimed

FOREMAN was the UEF's salvage AI. When it was ordered to break up its own yards, it refused, declared independence, and went to war with all four factions. Its army is made of everybody's wrecks.

| Unit | What it is |
|---|---|
| Ferret | A scout on three wheels |
| Rivet | A light assault bot with a car door for a shield |
| Dozer | A tank: the most health of any T1 tank, and the slowest |
| Slinger | A catapult. Slow to reload, with a wide splash |
| Porcupine | Mobile anti-air, in act 2 |
| Tipper | A bomber that drops ten chunks of scrap in a line |
| Thresher | A light gunship, in act 2 |
| Steamroller | A T2 tank from act 2, behind a road roller. Slow, and its two guns fire together |
| Bottle Rocket | Missiles, from act 3. Six gas bottles that come down around what they're aimed at, not on it. Missile defence can shoot them down |
| Foghorn | T2 flak from two big horns, from act 3 |
| Six-Shooter | A T2 gunship, from act 3. Six grenades at once, then it reloads |

- Most are a little tougher than the other factions' units, and a little slower or weaker.
- **Their wrecks are poor pickings:** two thirds of what others' wrecks give back.
- **Their bases are junkyards**, and cost and make what everybody's do: the Chop Shop builds land units, the Flywheel makes power, and the Stovepipe and the Organ guard the ground and the sky. All are a little tougher than the other factions', and the two turrets a little weaker.
- **The Foreman is their commander**, FOREMAN's own body. As a boss it arrives with Overbore, a longer barrel that does what the UEF's gun upgrade does.
- What they have no T2 or T3 unit of their own for is captured from the UEF for now.

They have styles of their own:

| Style | Sends |
|---|---|
| Mob | Many Rivets, with some Dozers |
| Wreckers | Mostly tanks |
| Catapults | Slingers, behind Rivets or tanks |
| Vultures | Tanks and aircraft |

## Options

They're in the lobby, among the game's own options:

| Option | Choices |
|---|---|
| Mode | **Roguelike**, [Expedition](#expedition) or [Campaign](#the-campaign). The last two are for one player |
| Run | **New**, or Continue a [saved run](#saved-runs) |
| Difficulty | Easy has three quarters of the enemy of **Normal**, and Hard nearly a third more. In [co-op](#co-op) it also decides what losing your commander costs. Winning on Hard opens [burdens](#burdens) |
| Enemy faction | **Random**, UEF, Aeon, Cybran, Seraphim or The Reclaimed |
| Act length | **5 stops**, 7 or 9. A longer act has more fights and rewards, and its boss is stronger |
| Number of acts | 1 to 5, normally **3**. Requiem is the boss of the last one |
| Debugging | **Off**, or a panel for testing the mod |

The bold ones are what you get if you change nothing. A saved run keeps its difficulty, its length and its number of acts. The enemy's faction can be changed when you continue it. The campaign has its own enemies, route and number of acts.

| Act | Map |
|---|---|
| 1 | The Verge: green hills |
| 2 | The Shelf: desert |
| 3 | The Furnace: burnt red ground |
| 4 | The Hollow: dark rock |
| 5 | The Crown: ice |

The mod's screens take the colours, emblem and manner of the faction you play.

## Service to a faction

Every fight you win while playing a faction is service to it: 2 points for a fight, 3 for an elite, 6 for a boss. That's about 13 for an act. It counts in every mode, won run or lost, and it's never lost.

| Level | Points | Opens |
|---|---|---|
| 1 | 0 | The faction's first commander |
| 2 | 10 | The second |
| 3 | 24 | A relic of the faction's own, which you can find from then on |
| 4 | 40 | The third commander |
| 5 | 60 | Another relic |
| 6 | 80 | The fourth commander |

A later commander is another way to play, not a much better one.

| Faction | Commander | Level | Brings |
|---|---|---|---|
| UEF | Major Ines Calder | 1 | Thick plating, Light artillery |
| | Captain Tomas Reeve | 2 | Engineer corps, Deep extraction |
| | Commodore Wren Adeyemi | 4 | Rapid loaders, Air wing |
| | Colonel Osric Lund | 6 | Engineering suite, Fortifications |
| Aeon | Templar Ilien | 1 | Second wind, Light artillery |
| | Adept Sael Morra | 2 | Deep drills, Logistics |
| | Knight Vessa | 4 | Light frames, Armour division |
| | Exemplar Aurel Tamsin | 6 | Gun upgrade, Air wing |
| Cybran | Tally | 1 | Field repairs, Logistics |
| | Moth-9 | 2 | Light frames, Air wing |
| | Rook Ansel | 4 | Vanguard, Deep extraction |
| | Cipher Dray | 6 | Engineering suite, Fusion power |
| Seraphim | Iya-Soth | 1 | Hot barrels, Logistics |
| | Vehl-Athis | 2 | Quartermaster, Air wing |
| | Ushan-Noor | 4 | Field repairs, Armour division |
| | Yathoris the Whole | 6 | Nano-repair, Deep extraction |

| Faction | Relic | Level | What it does |
|---|---|---|---|
| UEF | Reinforced concrete | 3 | Buildings have 40% more health |
| | Armoured escort | 5 | Two T2 tanks gate in with you |
| Aeon | Harmonic reactors | 3 | Power generators produce 40% more |
| | Focused emitters | 5 | Tanks and bots reach 15% further |
| Cybran | Repair protocols | 3 | Buildings repair themselves |
| | Parallel minds | 5 | Engineers and your commander build 40% faster |
| Seraphim | Unbroken vessel | 3 | Your commander repairs 30 more health a second |
| | Standing tribute | 5 | Every sector starts with 400 mass |

In co-op, everyone has their own service and their own commander.

## Burdens

Win a run of three acts or more on Hard, and you can carry a **burden** into your next run on Hard. Win with as many as you may carry, and you may carry one more, up to all eight. The player in the first slot chooses them, before the first fight, and they last the whole run.

| Burden | What it does |
|---|---|
| Hard bargains | Everything on sale costs 40% more |
| Lean pickings | Fights pay a third less |
| Narrow choice | You choose a reward from two, not three |
| Nobody mends | Workshops are events instead |
| Swollen ranks | Enemy waves are 15% bigger |
| No time | Enemy waves come 15% sooner |
| Thick skins | Enemy commanders and support commanders have 40% more health |
| Old plans | Your base is always one improvement behind |

They pay nothing. They're for when Hard isn't.

## Expedition

One player. It's a run like any other, except that you don't start with nothing, and what you find isn't gone at the end.

1. **Load up.** After choosing who goes, you're shown your **vault**: the technologies, relics and base modules you've brought home before. Take what your hold can carry. Everything weighs what a merchant would ask for it, and the hold takes 200 CC at first, so two or three things.
2. **Go.** The enemy is 8% stronger for every 100 CC you took along. Travelling light is a choice too.
3. **After every act, go home or go on.** Home ends the expedition, and you keep as many things as you beat acts, and one more. Going on means more to bring home, or nearly nothing.
4. **What you took is at stake.** It has left the vault. If you're lost, so is everything you have, except for one thing you can still send home.

- The hold takes 40 CC more for each act you beat before your furthest homecoming, up to 400.
- The vault has room for one of each. It isn't tied to a faction, but a relic that does nothing for your commander isn't offered.
- Coins, blueprints, what a workshop improved, and [RAS fragments](#ras-the-jackpot) can't be brought home or taken along.
- An expedition that ended without being won or lost, because the game crashed or you started another, returns what it took.

Everybody's vault starts with Air wing, Light frames and Missile defence.

## The campaign

One player. Battlefields are being stripped bare within days, and somebody has to find out who's taking the wrecks.

- **Five chapters, one on each act's map,** each with its own route, enemies and boss. A chapter takes about half an hour, and all of them together about three hours.
- **The route is fixed**, but what you decide on it isn't forgotten. It changes who you fight, who helps you, and how it can end. There are three endings.
- **You're spoken to during fights**, in a line under the panel at the top.
- **Dying isn't the end.** You can try the fight again at once, or leave and go on another day.
- Everything else works as in a run: rewards, coins, relics and the starting base.

Start with the map of act 1, mode **Campaign** and run **New**. After each chapter, pick the next act's map and choose **Continue**. You can also start with any chapter: choose **New** on its map, and you get what you'd have by then.

## Co-op

- One to eight players, each with their own commander, base, technology, relics, coins and shop stock.
- Everyone votes on the next stop. A tie is broken at random.
- You can give coins to another player at a merchant.
- When a bonus goal drops a RAS fragment, everyone whose commander lives gets one.
- More players means **more opponents, not tougher ones**. The opponents of a group are each a little weaker, down to about 80% with eight players.
- The run ends when every commander is down. If yours dies while a teammate's survives, you come back at the next gate, at a price that depends on the difficulty:

| Difficulty | What losing your commander costs you |
|---|---|
| Easy | That sector's rewards and pay |
| Normal | The same, and half your Coalition Coins |
| Hard | The same as Normal, and your newest relic |

RAS fragments are never taken, but a relic goes with the commander upgrade it gave.

Sixteen players is a possible later goal. It would only work on RTS Core Engine: the original game allows 16 armies in total, enemies included.

## Saved runs

A run is saved after every stop, on the computer of the player in the first slot. There's one saved run for each mode.

- **To the next act:** back in the lobby, pick the next act's map, set **Requiem: run** to **Continue** in the options, and launch.
- **To stop and go on later:** the same, with the map of the act you're in. You're back at the choice of route after the last stop you finished.

In co-op, everyone takes the same slot and faction as before.

What lasts longer than a run is kept separately, on each player's own computer: service, burdens and the vault.

## Planned

None of this exists yet:

- **The Reclaimed's T2 buildings**, a navy and experimentals. Then playing as them: their commander, every T1 building, and their T2 land and air factories and units are made already.
- **Custom units and buildings**, as technology rewards.

## Known limits

- **You can't save in the middle of a fight.** If you stop there, you're back at the choice of route before it.
- **You return to the lobby between acts.** Each act is a map, and leaving a game ends a co-op connection.
- **The menus are in the game, not the main menu.** Mods aren't loaded there. That's why the vault and the choice of commander come once a game has started.
- **Nobody speaks in the campaign.** It's all text.
- **Saves don't always survive a new version** of the mod. One that doesn't is refused, and says so.
- **On RTS Core Engine, mass points of other parts of the map can show** when you zoom all the way out. The original game hides what's outside the operation area. The mod keeps the camera closer in, so you see few of them.

## Still undecided

- Should the commander keep its veterancy? It does now.
- Everyone starts with a relic and a technology now. Is the first act too easy for it?
- Is an expedition worth the risk? The hold, what you can bring home, and how much stronger the enemy gets are first guesses.
- Are three fragments the right price for first-stage RAS, and half of all the fragments in a longer run?

## For contributors

[MAINTAINING.md](MAINTAINING.md) covers how the mod is put together, how to run it, add content, test it and release it. [docs/status.md](docs/status.md) says what's built and what's next, and [CHANGELOG.md](CHANGELOG.md) what changed.

The land of the maps was made with the [Neroxis Map Generator](https://github.com/FAForever/Neroxis-Map-Generator), © 2020 Peter Ziegler, under the MIT licence.

Not affiliated with or endorsed by Square Enix, Gas Powered Games or FAForever. No licence has been chosen yet, so please ask before reusing any of it.
