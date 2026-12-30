extends SceneTree
## Puts the prepared models of the last release in place of freshly imported ones, where nothing they are made from has
## changed since. Godot numbers a model's parts at random with every import, so without this every player would have to
## download every model again with every build. Run by reuse_models.ps1, after the import.
##   godot --headless --path . -s res://tools/release/reuse_models.gd -- <old .pck> <file: what git says changed, 0 between names>


func _init() -> void:
	quit(_run(OS.get_cmdline_user_args()))


func _run(args: PackedStringArray) -> int:
	if args.size() < 2 or not FileAccess.file_exists(args[1]):
		printerr("FAIL: needs the old .pck and the list of changed files")
		return 1
	var changed := FileAccess.get_file_as_bytes(args[1])
	var names := PackedStringArray()
	var from := 0
	for i in changed.size():
		if changed[i] == 0:
			names.append("res://" + changed.slice(from, i).get_string_from_utf8())
			from = i + 1
	for tool: String in ["get_godot.ps1", "common.ps1"]:
		if names.has("res://tools/release/" + tool):
			print("Another Godot, perhaps: all models stay as they were imported now")
			return 0
	var table := PckTable.read(args[0])
	if table.error != "":
		printerr("FAIL: the last release: ", table.error)
		return 1
	var had: Dictionary[String, PckTable.Entry] = {}
	for e: PckTable.Entry in table.entries:
		had[e.path.trim_prefix("res://")] = e
	var pck := FileAccess.open(args[0], FileAccess.READ)
	var kept := 0
	var fresh := PackedStringArray()
	for source: String in _models("res://assets"):
		var settings := ConfigFile.new()
		if settings.load(source + ".import") != OK:
			continue
		var made := str(settings.get_value("remap", "path", ""))
		if made.get_extension() != "scn" or not FileAccess.file_exists(made):
			continue
		var e: PckTable.Entry = had.get(made.trim_prefix("res://"))
		if e == null or _touched(source, names) or not _put(pck, e, source, made):
			fresh.append(source.get_file())
		else:
			kept += 1
	print("PASS: %d models as in the last release, %d new or changed%s" % [kept, fresh.size(), ": " + ", ".join(fresh.slice(0, 20)) if fresh.size() > 0 else ""])
	return 0


## The model, its import settings, or a texture that came out of it (model_name.png).
func _touched(source: String, names: PackedStringArray) -> bool:
	for n in names:
		if n.begins_with(source.get_basename() + ".") or n.begins_with(source.get_basename() + "_"):
			return true
	return false


## False: the new one stays. The .md5 file beside it has to fit, or the export imports the model again.
func _put(pck: FileAccess, e: PckTable.Entry, source: String, made: String) -> bool:
	var note := made.get_basename() + ".md5"
	if e.size < 8 or not FileAccess.file_exists(note):
		return false
	var temp := made + ".tmp"
	var to := FileAccess.open(temp, FileAccess.WRITE)
	if to == null:
		return false
	var md5 := UpdateFiles.copy_piece(pck, e.offset, to, 0, e.size)
	to.close()
	if md5 != e.md5 or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(made)) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	var f := FileAccess.open(note, FileAccess.WRITE)
	return f != null and f.store_string("source_md5=\"%s\"\ndest_md5=\"%s\"\n\n" % [FileAccess.get_md5(source), md5])


func _models(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in ["glb", "gltf", "fbx", "blend", "obj", "dae"] and FileAccess.file_exists(dir.path_join(f) + ".import"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_models(dir.path_join(d)))
	return out
