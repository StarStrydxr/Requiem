# Changelog

What's new for players, newest first. While working, add to a "## Unreleased" section above the
newest version. `dev/release.bat` turns that into the next version, and GitHub publishes it.

## v0.4.0

Delete every folder in `maps` that starts with `requiem_` before you install it. Runs saved in v0.3.0 can be
continued.

- **It should run in the FAF client's own game now.** In v0.3.0 nothing happened there: a run stopped one second after
  the start, before anything was on screen, because the mod used a function that only RTS Core Engine has. The fix is
  tested outside the game, not in it yet, so please say how it goes.
- **The enemy has real bases.** Up to eight turrets behind walls, several factories spread out behind them,
  extractors, power and radar, and from act 2 on air factories, T2 factories and turrets, shields and flak.
- **It expands.** It holds mass points outside its base, and its engineers build more of these outposts for
  as long as you let them. Each one makes its waves 5% bigger. Raid them, or kill the engineers.
- **It grows with every stop, all the way through a run:** by 10% on Normal, which is a little more than you
  do, 15% on Hard and 6% on Easy. Until now every act started nearly from the beginning again, so
  later acts were easier than the first.
- **New ground on every map.** The maps have four or five sectors of different sizes, with plains, mountains, valleys,
  lakes, plateaus and broken land, and the bases lie side by side, far apart, near each other or in opposite
  corners. The cards of the route say which ground each place is on, and you can arrive on either side of it.
- **M28AI can play along.** Turn its mod on, put it in a slot, and it plays its own fights as your teammate.
- **Or against you.** A new option has M28AI command the enemy. The waves still come, and it builds an army of its own on
  top of them. That's a lot harder.
- **Six new kinds of fight:** stop convoys, capture an archive and keep it, bring a carrier across the sector,
  hold three hills, destroy three beacons, and repair a broken gate. Two of them are elites too.
- **Ten new bonus goals,** from raiding outposts and hunting engineers to a commander that does the fighting itself.
- **Six new technologies:** Escort (mobile flak and shields), Air assault (transports), Strike wing (T2
  fighter-bombers), Air supremacy (T3 air) and Bastion (T3 power and shields) from act 3 on, and from act 4 on the
  Prototype: one experimental in every fight, and the Coalition pays two thirds of it.
- **Eight new relics:** Drill sergeants (your units start as veterans), Marked targets (you see outposts and are paid for
  them), Scavenger's rights (more mass from wrecks), Saboteurs (the enemy's factories start switched off), Rear guard (the
  first units you lose come back), Capacitors (cheaper overcharge), Siege doctrine (artillery and missiles reach further) and
  Glass cannon (more damage, less health). A workshop improves each of them.
- **Every technology and relic has an icon.** What you have is listed with them, and the mouse over one says what
  it does.
- **Ten more maps, in series.** The five you know are now The Long Road. The Red Line goes through mining
  colonies, and The Quiet Land through farmland that somebody has left. A run stays in its series, or you
  vote on the next map after every act, or it's random.
- **The lobby only shows the maps you can use:** the ones for act 1, and the one your saved run goes on on.
  After an act it's all set up for the next one: just launch.
- **Bots.** Put an AI in a slot and it's a teammate, with a commander, a base and coins of its own. The enemy
  grows with it.
- **Trading.** Between stops you can give another player, or a bot, a technology, a relic or coins, for
  something of theirs. Relics of one faction stay with it.
- **Every act starts with a relic:** one of three.
- **A new relic, the Airlift.** Every 3 minutes a transport brings six T2 units to wherever you click. From a
  workshop it brings T3.
- **Settlements.** About half of the fights have civilian buildings in them. Protect or capture the neutral
  ones, or destroy or capture the hostile ones, for the bonus goal. An option turns either kind off.
- **The enemy loses patience.** In fights without a clock of their own, transports bring it reinforcements
  after 8 minutes on Easy, 6½ on Normal and 5 on Hard, and more every 75 seconds.
- **Holding out takes longer on Normal, and longer still on Hard.** Easy is as it was.
- **Your base faces the enemy.** Point defences stand in front, behind walls, with anti-air and shields right
  behind them, and everything else is at the back.
- **Make your own commander.** Before a run you can make an avatar: a name, one of eight emblems, one basic
  relic and one basic technology. You can keep four, and send them for any faction.
- **The panel at the top can be made small.** The − in its corner leaves a single line, and the game
  remembers that.
- **Nothing is in the way when the operation area expands.** The panel is gone until you've arrived, and the
  countdown to the gate is under the caption.
- **The Reclaimed have T2 buildings:** fifteen of them, from a steam engine that makes power to an umbrella
  that holds up a shield. In their bases you'll meet that one, the Yard Dog, which is three odd barrels in a kennel,
  church bells that shoot flak, and a chimney that's artillery. The rest are for when you can play as them. All of them
  are in [their wiki](https://github.com/StarStrydxr/Requiem/wiki).
- **The Reclaimed have two ships:** a river steamer with a stolen tank turret, and a railway tank wagon that dives. They
  wait for playing as them too, because every fight is on land.
- Fixed: a card's text could run into the word at its foot.

## v0.3.0

Runs saved in v0.2.0 can't be continued in this version. Delete `mods\requiem` and every folder in
`maps` that starts with `requiem_` before you install it.

- **A campaign, for one player.** Somebody is stripping the battlefields bare. Five chapters, one on each
  map, with a story, decisions that matter later, and three endings. You can try a lost fight again.
- **Expeditions, for one player.** Take a few things from your vault along, and bring better ones home.
  After every act you go home or go on, and if you're lost, so is what you took.
- **You choose who goes.** Every faction has four commanders who each start with another relic and
  technology. One is there from the start, and playing the faction opens the others.
- **Eight new relics**, two for each faction, which playing it opens too.
- **Burdens, for when Hard isn't.** Win a run on Hard and you can make the next one harder: dearer shops,
  no workshops, tougher commanders and five more. Win with as many as you may carry, and carry one more.
- **New maps, on land from FAF's Neroxis Map Generator.** Five of them: The Verge, The Shelf and The
  Furnace are new, and The Hollow and The Crown are acts 4 and 5.
- **Every mass point you see in a fight can be built on.** Before, half of them were outside the area.
- **You see where you're going.** At a gate the operation area expands, the camera flies over it, and a
  ping marks where you arrive.
- **You're shown where the enemy is.** The camera goes there first, and a marker stays on its base.
- **Radar and hydrocarbon plants are yours from the start**, and your base has one of each. The Logistics
  technology now gives mass storage and T2 radar. The hydrocarbon base module is gone, and Second line,
  another land factory, is new.
- **RQ is now Coalition Coins**, and you can buy technologies and a base module after every stop. The
  merchant still has more, and the only relics and blueprints for sale.
- **Longer runs.** In the lobby's options, an act can have 5, 7 or 9 stops, and a run one to five acts.
  Two new bosses, and Requiem is always the last. First-stage RAS takes more fragments in a longer run.
- **Choose who you fight:** any faction, or one of the five.
- **The mod's screens look like your faction**, and the route has icons.
- **A fifth enemy: The Reclaimed.** A salvage AI that quit the UEF, and its army made of everybody's
  wrecks: bulldozers, walking rivet guns, catapults and flying skips. They have eleven new units, a base
  of junkyard buildings, a commander, the Foreman, and four styles of their own. Four of the units are
  T2: a tank behind a road roller, a truck that fires gas bottles, flak from two horns, and a gunship
  with a revolver. The rest of their T2 and all of their T3 is captured from the UEF for now.
- **Losing your commander in co-op costs more on higher difficulties.** Easy: that sector's rewards, as
  before. Normal: half your coins too. Hard: also your newest relic. A screen now tells you what you lost.
- The panel at the top says when your commander fell, and that your team can still win.
- A saved run keeps its difficulty.

## v0.2.0

The run as it was planned: three acts, a route you choose, money, and up to eight players.
v0.1.0 and this version don't work together. Delete `mods\requiem` and `maps\requiem_proto` before
you install it.

- **Three acts, on maps of their own.** The Verge, The Shelf and The Furnace each have room for eight
  players and eight opponents. A sector is only as big as the group needs.
- **You choose the route.** Five stops in each act: fights, elite fights, events, a merchant, a
  workshop, and a boss. In co-op everyone votes.
- **Real opponents.** There's one for every player, each with a base, a faction and a style. Destroy
  its factories and it stops sending waves. Three difficulties.
- **New fights.** Hold out, destroy the factories, hunt support commanders, protect the gate, or hold
  the middle. Three elite fights and three bosses. Every fight has a bonus goal too.
- **RQ, the run's money.** Fights pay it, and the merchant sells for it. In co-op you can give it away.
- **More to collect.** 15 technologies, 15 relics, 7 base modules that improve the base you gate in
  with, and blueprints for the upgrades you never start with. The workshop improves a relic or a module.
- **First-stage RAS.** Three fragments, one from the bonus goal of each elite fight.
- **Runs are saved.** After every stop, by the player in the first slot. Choose Continue in the lobby's
  options to go on, or to take a run into the next act.
- Your base has an energy storage from the start, so your commander can overcharge.
- Fixed: Hot barrels did nothing.

## v0.1.0

The first test version: five sectors in a row, with a choice of rewards after each.
