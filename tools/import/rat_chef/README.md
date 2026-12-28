# Rat Chef's Kitchen, from the owner's game Rat Chef

The restaurant is built by Rat Chef's own scripts when a round starts, so the way to get the original is to let them build it and write down what comes out.

1. Unpack the game (1.3.10, its data lies inside the exe, not encrypted): `python unpack.py "C:/Games/Rat Chef/1.3.10/RatChef/ratchef.exe" <folder>`
2. In that folder delete `project.binary`, `addons` and `.godot/extension_list.cfg` (no Steam, no updater), and put in `project.godot.txt` as `project.godot`,
   `export.gd.txt` as `x_export.gd`, and an `x_export.tscn` with one Node3D that has that script. The other name keeps it away from Rat Chef's own settings.
3. `godot --path <folder> --windowed res://x_export.tscn -- --export --out=<game>/assets/maps/rat_chefs_kitchen` writes `world.scn` and `solid.scn` (about a minute).
   It has to have a window: without one Godot forgets where repeated pieces stand.
4. `godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --rat` for the bots' paths.
5. `enclosed.tscn -- --rat --walk` and `--rat --throw=1`.

What the export changes: everything is four times as large (`S`); swing doors, back door, walk-in door and the restaurant's front door stand open;
pieces that share a look are joined, plain colours into one; the shape people bump into is made from what is seen, not from the game's own (it has none for the guests).
`LAYOUT` picks one of the game's arrangements of the counters.
