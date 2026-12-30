# The Reclaimed's models

Everything in `mods/requiem/units/` that isn't text is made here. Nothing in this folder goes into a release.

| File | What it is |
|---|---|
| `reclaimed/blend/` | A Blender file for each unit: both meshes, their bones, and the game's textures |
| `reclaimed/units.py` | What each T1 unit is built from, part by part and bone by bone |
| `reclaimed/tier2.py` | The same for the T2 units |
| `reclaimed/buildings.py` | The same for the commander, the T1 buildings and the T2 factories |
| `reclaimed/tier2_buildings.py` | The same for the other T2 buildings and the Pigeon Loft's missile |
| `reclaimed/ships.py` | The same for the ships |
| `reclaimed/kit.py` | The parts and materials they share: tracks, wheels, pipes, cranes, plates, rust |
| `reclaimed/build.py` | Turns both into the files the game loads, and into the Blender files |
| `reclaimed/export.py` | Writes the game's formats. Also exports a Blender file you changed by hand |
| `reclaimed/walk.py` | The Rivet's and the Foreman's walks, the Nodder's and the Wildcat's pumps, the Stoker's wheels, the Brolly's umbrella, the Bottle Rocket's rack, and the Mudlark's paddle wheel |
| `reclaimed/grow.py` | How the T1 factories unfold into their T2 ones, and how three other T2 buildings come up round their T1 ones |

## Changing a model

There are two ways. **Pick one for each unit:** building it again replaces what you changed by hand.

**By hand.** Open `reclaimed/blend/<id>.blend` in Blender 5.3 or newer (an older one may not open them), change it, save it, then:

```sh
blender art/reclaimed/blend/RCL0201.blend --background --python art/reclaimed/export.py -- mods/requiem/units/RCL0201
```

That writes the meshes. The textures are ordinary `.dds` files, which you can paint on directly.

**From the parts.** Change `units.py`, `tier2.py`, `buildings.py`, `tier2_buildings.py`, `ships.py` or `kit.py`, then build it. It takes about a minute for a unit and four for a factory, or less with `--fast`, which makes rough textures:

```sh
pip install bpy numpy etcpak
python art/reclaimed/build.py RCL0201
```

Then `python tests/run.py` checks that every bone a weapon names is still there, and `dev\play.bat` shows it. **Debug > The Reclaimed on/off** makes every opponent one of them.

## Factories that upgrade

The Foundry and the Crow's Nest, and their support factories, the Body Shop and the Perch, have no model of their own to edit. The Chop Shop and the Roost carry the T2 parts folded up, under the floor or inside a container, and `grow.py` says where each part goes and when. Building the T1 factory also writes:

- **The animations**, `_Aupgrade.sca` for the HQ and `_Aupgrade2.sca` for the support factory. FAF plays them by how far the upgrade is.
- **The T2 factories' meshes**: the T1 model with every part where the animation ends, so nothing jumps when the new factory takes over. They use the T1 factory's textures, as FAF's own HQs do.

The support factories leave some parts folded, and their blueprints make them 90% of the size. `build.py` leaves out a T2 factory that has no blueprint in the mod.

Build the T1 factories from the parts, not by hand: a changed mesh has to match both of its T2 ones.

## Buildings that are outgrown

The Wildcat, Both Ears and the Harbourmaster do have models of their own. `RISE` in `grow.py` says how each part gets to where it rests, round the T1 building that's still standing there, and `build.py` writes that as `_Agrow.sca`. The script hides the T1 building at a set point: `Outgrown(…, 0.56)` in `RCB1103_script.lua`, and the same in `RCB3101` and `RCB3102`. Move one and look at the other.

## What the game wants

- **Meshes** are `.scm`, version 5. The far one, `_lod1`, has about 260 triangles (up to 1,300 for a factory), and the same bones in the same order.
- **Size:** the mesh is ten times the size in Blender, and `UniformScale` in the blueprint takes it back down. The commander, the buildings and the ships are all made to one scale, 2.1 in Blender for 1 in the game.
- **Directions:** in Blender a unit faces -Y with +Z up. +X is its left. The water is at 0 for a ship.
- **Every corner belongs to one bone.** Parts don't bend.
- **Tracks** use the bottom tenth of the texture, a strip for each side. The game slides it while the unit drives.
- **`_albedo`** is the colour. The shader treats everything that isn't team colour as metal and nearly doubles its brightness, so ours goes in at 70%.
- **`_specTeam`**: green is smoothness, blue is glow, alpha is team colour. Red is a shine, and turns a part white above .65, so ours stays under .6.
- **`_normalsTS`**: green is the tilt up the texture, alpha the tilt across it.

Don't put anything from the game in here, not even to work from: no models, textures or sounds.
