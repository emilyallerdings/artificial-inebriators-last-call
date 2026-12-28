# The Wilderness out of Old School RuneScape

Uses the classes of OSRS Environment Exporter 2.4.2 (github.com/ConnorDY/OSRS-Environment-Exporter) and a cache of the game it downloads
(openrs2.org, number 1724 of 2024-02-28, revision 220). Its own export is not used: it misreads 35 kinds of objects in that cache (sounds
have one byte more there), and doesn't say which triangle belongs to what. Needs Java 17.

    JAR=osrs-environment-exporter-2.4.2.jar   CACHE=caches/openrs2-1724-2024-02-28
    java -cp $JAR Defs.java $CACHE defs.txt                                  # the raw definitions of all objects
    python fix_defs.py defs.txt fixed.txt                                    # the same without the sounds; must say "bad 0"
    java -Xmx5g -cp $JAR Dump.java $CACHE dump 46 52 55 61 fixed.txt         # map squares x 46-52, y 55-61: the Wilderness
    blender -b --factory-startup -P ../fit_wilderness.py -- dump pieces
    godot --path . --windowed res://tools/import/wilderness_bake.tscn -- --nosteam --from=pieces --pictures=<Textures of a normal export>
    godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --wild
    godot --headless --fixed-fps 60 --path . res://tools/check/enclosed.tscn -- --nosteam --wild --walk   (also --throw=1, --lava, --ladders)

The Mage Arena counts as BAD in --walk: only its lever leads in.
