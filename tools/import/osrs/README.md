# The Wilderness out of Old School RuneScape

Uses the classes of OSRS Environment Exporter 2.4.2 (github.com/ConnorDY/OSRS-Environment-Exporter) and a cache of the game it downloads
(openrs2.org, number 1724 of 2024-02-28, revision 220). Its own export is not used: it misreads 35 kinds of objects in that cache (sounds
have one byte more there), and doesn't say which triangle belongs to what. Needs Java 17.

    JAR=osrs-environment-exporter-2.4.2.jar   CACHE=caches/openrs2-1724-2024-02-28
    java -cp $JAR Defs.java $CACHE defs.txt                                  # the raw definitions of all objects
    python fix_defs.py defs.txt fixed.txt                                    # the same without the sounds; must say "bad 0"
    java -Xmx5g -cp $JAR Dump.java $CACHE dump 45 53 54 62 fixed.txt         # map squares x 45-53, y 54-62: the Wilderness and what is seen round it
    java -cp $JAR Moves.java $CACHE fixed.txt 26783 7141 dump/moves_26783.tsv   # the runes of the Fountain of Rune: object, its animation
    java -cp $JAR Moves.java $CACHE fixed.txt 11852 523 dump/moves_11852.tsv    # smoke over lava
    java -cp $JAR Moves.java $CACHE fixed.txt s660 3942 dump/moves_s660.tsv     # an effect instead of an object: the volcano's fireball
    java -cp $JAR Moves.java $CACHE fixed.txt s659 3941 dump/moves_s659.tsv     # and where it lands
    blender -b --factory-startup -P ../fit_osrs.py -- dump pieces
    godot --path . --windowed res://tools/import/osrs_bake.tscn -- --nosteam --from=pieces --pictures=<Textures of a normal export>
    godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --wild
    godot --headless --fixed-fps 60 --path . res://tools/check/enclosed.tscn -- --nosteam --wild --walk   (also --throw=1, --fence=0, --lava, --fire, --ladders)

The Mage Arena counts as BAD in --walk: only its lever leads in.

For Lumbridge, Moves for `1779 472`, `5626 472` (sails and axle), `1778 1731`, `1784 1731` (millstones and shaft) and `5589`, `5590`, `5591`, `5594` with
`1729` (water wheel). The rest is the same with squares `48 52 48 52`, `lumbridge` after the two folders of fit_osrs.py, `--area=lumbridge` for the bake, and `--lum`
in place of `--wild`. Another part of the world needs an entry in SET in fit_osrs.py and a map that extends GielinorMap.
