# Gorilla World

The map `src/maps/gorilla_world.gd` puts itself together from `assets/maps/gorilla_world/ground.png` and `park.json`, which `fit_gorilla_world.py` works out from public data. To make them again, put these into one folder:

- `dem.tif`: heights (USGS 3DEP), from `https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer/exportImage?bbox=-84.5118,39.1436,-84.5086,39.1460&bboxSR=4326&imageSR=3857&size=350,338&format=tiff&pixelType=F32&interpolation=RSP_BilinearInterpolation&f=image`
- `osm.json`: OpenStreetMap from 39.1430 N 84.5125 W to 39.1466 N 84.5080 W, through an Overpass server, as JSON with `out geom`

Then:

    blender -b --factory-startup -P fit_gorilla_world.py -- <that folder> <game>/assets/maps/gorilla_world [debug.png]
    godot --headless --path . --import
    godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --gorilla

The last line makes the bots' paths. It is needed again after every change to what is solid on the map.

The child's ways (`child.json`), also after every change to what is solid:

    godot --headless --path . res://tools/import/gorilla_world/child_paths.tscn -- --nosteam

The demon he turns into (`demon.glb`), then `--import`:

    blender -b --factory-startup -P tools/import/make_demon_child.py -- <game>/assets/maps/gorilla_world/demon.glb
