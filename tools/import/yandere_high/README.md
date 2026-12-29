# Yandere High, from the owner's copy of Yandere Simulator

The school is the game's own `SchoolScene` (level12, Unity 6000.2.8f1), read straight from the installed game. The game itself is only read, never changed.

1. A Python with UnityPy: `python -m pip install --only-binary=:all: --target C:/Games/_devtools/unitypy UnityPy numpy` (that path is written at the top of the scripts).
2. `python -I -X utf8 scene.py "<..._Data>" level12 level12.pkl` reads the scene: what stands where.
3. `python -I -X utf8 export.py level12.pkl "<..._Data>" <this folder> <out>` takes out shapes, pictures and what people bump into (a few minutes).
4. `godot --path . --windowed res://tools/import/yandere_high/build.tscn -- --nosteam --from=<out> --pictures` writes `assets/maps/yandere_high`. It needs a window. `--pictures` only after pictures have changed.
5. `godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam --yandere` for the bots' paths, needed again after every change to what is solid.
6. `enclosed.tscn -- --yandere --walk` and `--throw=1`.

What the export changes: doors stand open; present-day rooms, not the game's 1980s mode; no people, weapons or story things; pictures, dolls and clothes of characters are left out (`OFF`, `TEX_OFF`);
bump maps, moving grass and the game's own water are not taken along; pictures are made smaller where nobody can tell and put into piles (`Texture2DArray`), so that a whole room is one piece to draw.
A pile holds at most 400 pictures; the rest go into `<pile>_more.res`, because Direct3D 12 crashes on bigger ones. Only the solid piles (`o...`) may be that big.
People bump into the game's own boxes (it has ramps over its stairs) and the walls and floors one sees.
