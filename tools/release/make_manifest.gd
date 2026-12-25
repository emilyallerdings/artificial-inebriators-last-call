extends SceneTree
## Writes manifest.json for an exported build: every file, its hashes and the pieces it consists of
## (what lets the game download only what changed; read back by src/update).
##   godot --headless --path . -s res://tools/release/make_manifest.gd -- "C:/…/bin/release" 14 <commit>


func _init() -> void:
	quit(_run(OS.get_cmdline_user_args()))


func _run(args: PackedStringArray) -> int:
	if args.size() < 3 or int(args[1]) <= 0:
		printerr("FAIL: needs a folder, a build number and a commit")
		return 1
	var dir := args[0].replace("\\", "/")
	var config := UpdateConfig.new()
	var files: Array = []
	for path: String in _list(dir, ""):
		var full := dir.path_join(path)
		var segments := UpdateManifest.segments_for(full)
		if segments.is_empty():
			printerr("FAIL: can't describe ", path)
			return 1
		var size := FileAccess.open(full, FileAccess.READ).get_length()
		if size >= 2 * 1024 * 1024 * 1024:
			printerr("FAIL: %s is over GitHub's 2 GB limit for one release file" % path)
			return 1
		files.append({"path": path, "asset": path.replace("/", "-").replace(" ", "."), "size": size,
			"sha256": UpdateFiles.sha256_of(full), "segments": segments})
		print("  %s  %.1f MB, %d pieces" % [path, size / 1048576.0, segments.size()])
	var data := {"format": UpdateManifest.FORMAT, "game": UpdateManifest.GAME, "build": int(args[1]), "commit": args[2],
		"godot": Engine.get_version_info()["string"], "files": files}
	var text := JSON.stringify(data)
	var check := UpdateManifest.parse(text, config.required)
	if check.error != "":
		printerr("FAIL: the game would refuse this build: ", check.error)
		return 1
	var f := FileAccess.open(dir.path_join(UpdateManifest.ASSET_NAME), FileAccess.WRITE)
	if f == null or not f.store_string(text):
		printerr("FAIL: can't write the manifest")
		return 1
	print("PASS: manifest for build %d, %d files, %.1f MB" % [check.build, check.files.size(), check.total_size() / 1048576.0])
	return 0


func _list(dir: String, sub: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var d := DirAccess.open(dir.path_join(sub))
	for f: String in d.get_files():
		if UpdateManifest.EXTENSIONS.has(f.get_extension().to_lower()) and not f.ends_with(".console.exe"):
			out.append(f if sub == "" else sub.path_join(f))
	if sub == "":
		for s: String in d.get_directories():
			out.append_array(_list(dir, s))
	return out
