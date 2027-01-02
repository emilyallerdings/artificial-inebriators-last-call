# Tsukuba Circuit, from the owner's Assetto Corsa track

`T="custom maps/Tsukuba Circuit/ogp_tsukuba/ogp_tsukuba"`, everything from the project folder, with numpy and Pillow.

1. `py tools/import/tsukuba/fit.py "$T" --pictures` writes `world.glb`, `look.json` and `tex/`. `kn5.py` reads the track's files. 1 unit is 1 m, nothing is moved.
   New pictures need `compress/mode=2` and `mipmaps/generate=true` in their `.import`. Then `godot --headless --path . --import`.
2. `py tools/import/tsukuba/ground.py <tmp> "$T"`, then `py tools/import/tsukuba/drive.py <tmp> "$T" [picture.png]`: the RX-7's lap, `drive.json`. It must say "touches 0 things".
   `car.py "custom maps/Tsukuba Circuit/rx7/mazda_rx-7.glb"` makes `rx7.glb` (brake calipers that stay put), `rx7_sounds.py <tmp>` its tyres,
   `rx7_engine.py <tmp>` its engine for the whole lap: again after every change to `drive.json`, or it no longer fits.
3. `godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --tsukuba`: the bots' paths, without the hollow space under the raised track (that is why the ground is a solid of its own).
4. `spawns.tscn -- --nosteam --map=tsukuba --sections` writes `tsukuba_spawns.gd`; without `--sections` it checks them.
5. Checks: `rx7.tscn` (`--part=kill`, `--part=lap`, `--out=folder --at=30` for pictures), `enclosed.tscn -- --tsukuba --walk` and `--throw=1 --rounds=10`.

`edge.json` is the line nobody gets over, clockwise; the copy in `assets/maps/tsukuba` is the one the game reads.
The picture in the menu is the car at 30 s, not what `--faces=tsukuba` takes: that one shows the pits. Put it back after taking all of them.

Changed from the original: the start arrows of Assetto Corsa and two cones in the gate the car goes through are left out. Plants, flags, the paper crowd,
loose cones, wires and the picture of the Dunlop arch stop nobody.
