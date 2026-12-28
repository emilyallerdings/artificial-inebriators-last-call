# Koyo Nishi Park

The map `src/maps/koyo_nishi_park.gd` puts itself together from `assets/maps/koyo_nishi_park/ground.png` and `park.json`, which `fit_koyo_nishi_park.py` works out from public data. To make them again, put these into one folder:

- `gsi_X_Y.jpg`: aerial photo, X 229568-229571, Y 104110-104112, from `https://cyberjapandata.gsi.go.jp/xyz/seamlessphoto/18/X/Y.jpg`
- `dem_13013.txt`, `dem_13014.txt`: heights, from `https://cyberjapandata.gsi.go.jp/xyz/dem5a/15/28696/13013.txt` and `13014.txt`
- `osm.json`: OpenStreetMap round 34.68777 N 135.26620 E, through an Overpass server, as JSON with `out geom`

Then:

    blender -b --factory-startup -P fit_koyo_nishi_park.py -- <that folder> <game>/assets/maps/koyo_nishi_park [compare.png]
    godot --headless --path . --import
    godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --park

The last line makes the bots' paths. It is needed again after every change to what is solid on the map.

`compare.png` shows the result above the photo. The photo itself is not in the game.
