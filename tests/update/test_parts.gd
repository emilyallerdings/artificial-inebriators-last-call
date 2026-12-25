extends "res://tests/update/checks.gd"
## The updater's small parts: reading a .pck's table, checking a manifest, planning downloads, comparing builds.

const DIR := "user://update_test"
const REQUIRED: PackedStringArray = ["game.exe", "game.pck", "steam_api64.dll"]


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func _pck(name: String, files: Dictionary[String, String]) -> String:
	var path := ProjectSettings.globalize_path(DIR.path_join(name))
	var p := PCKPacker.new()
	assert_eq(p.pck_start(path), OK)
	var i := 0
	for inside: String in files:
		var src := ProjectSettings.globalize_path(DIR.path_join("src_%s_%d.txt" % [name, i]))
		i += 1
		var f := FileAccess.open(src, FileAccess.WRITE)
		f.store_string(files[inside])
		f.close()
		assert_eq(p.add_file(inside, src), OK)
	assert_eq(p.flush(), OK)
	return path


func test_pck_table_finds_every_file() -> void:
	var files: Dictionary[String, String] = {"res://a.txt": "first", "res://dir/b.txt": "second file, longer".repeat(50), "res://ünï.txt": "x"}
	var path := _pck("a.pck", files)
	var t := PckTable.read(path)
	assert_eq(t.error, "")
	assert_eq(t.entries.size(), 3)
	var f := FileAccess.open(path, FileAccess.READ)
	for e: PckTable.Entry in t.entries:
		var key := e.path if e.path.begins_with("res://") else "res://" + e.path
		assert_true(files.has(key), "knows " + e.path)
		f.seek(e.offset)
		assert_eq(f.get_buffer(e.size).get_string_from_utf8(), files.get(key, ""), "right place for " + e.path)
		assert_eq(UpdateFiles.md5_of(f, e.offset, e.size), e.md5, "right hash for " + e.path)


func test_pck_table_refuses_damaged_files() -> void:
	var path := _pck("b.pck", {"res://a.txt": "first"})
	var bytes := FileAccess.get_file_as_bytes(path)
	var broken := ProjectSettings.globalize_path(DIR.path_join("broken.pck"))
	for change: Array in [[0, 0x41, "magic"], [4, 99, "format"], [20, 3, "encrypted"], [bytes.size() - 60, 0xff, "table"]]:
		var b := bytes.duplicate()
		b[int(change[0])] = int(change[1])
		var f := FileAccess.open(broken, FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
		var t := PckTable.read(broken)
		# A changed byte in the table may still be readable, but must never point outside the file.
		for e: PckTable.Entry in t.entries:
			assert_true(e.offset >= 0 and e.offset + e.size <= bytes.size(), "%s: stays inside" % change[2])
		if change[2] != "table":
			assert_ne(t.error, "", "%s: refused" % change[2])
	for cut: int in [0, 50, 110, bytes.size() - 20]:
		var f := FileAccess.open(broken, FileAccess.WRITE)
		f.store_buffer(bytes.slice(0, cut))
		f.close()
		assert_ne(PckTable.read(broken).error, "", "cut at %d is refused" % cut)
	assert_ne(PckTable.read("user://update_test/none.pck").error, "")


func test_segments_cover_the_whole_file() -> void:
	var path := _pck("c.pck", {"res://a.txt": "first", "res://b.txt": "second".repeat(100)})
	var total := 0
	var hashed: Array[String] = []
	for s: Variant in UpdateManifest.segments_for(path):
		if s is Array:
			total += int((s as Array)[0])
			hashed.append(str((s as Array)[1]))
		else:
			total += int(s)
	assert_eq(total, FileAccess.open(path, FileAccess.READ).get_length())
	for e: PckTable.Entry in PckTable.read(path).entries:
		assert_has(hashed, e.md5, "a file inside is a piece of its own")


func _manifest(change: Callable = Callable()) -> UpdateManifest:
	var files: Array = []
	for n: String in REQUIRED:
		files.append({"path": n, "asset": n, "size": 10, "sha256": "a".repeat(64), "segments": [[6, "b".repeat(32)], 4]})
	var d := {"format": 1, "game": UpdateManifest.GAME, "build": 7, "commit": "abc", "files": files}
	if change.is_valid():
		change.call(d)
	return UpdateManifest.parse(JSON.stringify(d), REQUIRED)


func test_manifest_accepts_a_good_one() -> void:
	var m := _manifest()
	assert_eq(m.error, "")
	assert_eq(m.build, 7)
	assert_eq(m.files.size(), 3)
	assert_eq(m.files[0].segments[1].offset, 6)
	assert_eq(m.files[0].segments[1].md5, "", "padding needs no download")


func test_manifest_refuses_bad_ones() -> void:
	var cases: Dictionary[String, Callable] = {
		"another format": func(d: Dictionary) -> void: d["format"] = 2,
		"another game": func(d: Dictionary) -> void: d["game"] = "spacewar",
		"no build": func(d: Dictionary) -> void: d["build"] = 0,
		"no Steam library": func(d: Dictionary) -> void: (d["files"] as Array).pop_back(),
		"short hash": func(d: Dictionary) -> void: d["files"][0]["sha256"] = "abc",
		"pieces don't add up": func(d: Dictionary) -> void: d["files"][0]["size"] = 11,
		"listed twice": func(d: Dictionary) -> void: d["files"][1]["path"] = "GAME.exe",
		"negative piece": func(d: Dictionary) -> void: d["files"][0]["segments"] = [[20, "b".repeat(32)], -10],
	}
	for n: String in cases:
		var m := _manifest(cases[n])
		assert_ne(m.error, "", n)
		assert_eq(m.files.size(), 0, n)
	assert_ne(UpdateManifest.parse("<html>").error, "", "not JSON")


func test_manifest_names_stay_in_the_game_folder() -> void:
	for bad: String in ["../game.exe", "..\\game.exe", "C:/x.exe", "/x.exe", "a/b/c.dll", "a/../x.dll", "game.bat", "x.exe.", ".hidden.dll",
			"con.dll", "a:b.dll", "x\n.dll", "", "dir/", "~x.ps1", "a//b.dll"]:
		assert_false(UpdateManifest.safe_path(bad), "refuses %s" % bad.c_escape())
	for good: String in ["LastCall.exe", "LastCall.pck", "steam_api64.dll", "libgodotsteam.windows.template_release.x86_64.dll", "x86_64/D3D12Core.dll"]:
		assert_true(UpdateManifest.safe_path(good), "accepts " + good)


func _segs(list: Array) -> Array[UpdateManifest.Segment]:
	var out: Array[UpdateManifest.Segment] = []
	for a: Array in list:
		var s := UpdateManifest.Segment.new()
		s.offset = a[0]
		s.size = a[1]
		out.append(s)
	return out


func test_planner_joins_near_pieces_only() -> void:
	var spans := UpdateManifest.spans(_segs([[0, 100], [150, 50], [10000, 10]]), 64)
	assert_eq(spans.size(), 2)
	assert_eq([spans[0].start, spans[0].size], [0, 200])
	assert_eq([spans[1].start, spans[1].size], [10000, 10])
	assert_eq(UpdateManifest.span_bytes(spans), 210)
	assert_eq(UpdateManifest.spans(_segs([])).size(), 0)


func test_planner_limits_the_number_of_requests() -> void:
	var many: Array = []
	for i in 1000:
		many.append([i * 5000, 10])
	var spans := UpdateManifest.spans(_segs(many), 64, 20)
	assert_true(spans.size() <= 20)
	var i := 0
	for a: Array in many:
		while spans[i].end() < int(a[0]) + int(a[1]):
			i += 1
		assert_true(spans[i].start <= int(a[0]), "every piece is in a request")


func test_builds_only_go_up() -> void:
	assert_true(UpdateConfig.is_newer(8, 7))
	assert_false(UpdateConfig.is_newer(7, 7))
	assert_false(UpdateConfig.is_newer(6, 7), "no downgrade")
	assert_false(UpdateConfig.is_newer(8, 0), "a development copy never updates itself")
	assert_eq(UpdateConfig.number_from_tag("build-12"), 12)
	for bad: String in ["build-", "build--3", "v12", "build-1x", "build-99999999999"]:
		assert_eq(UpdateConfig.number_from_tag(bad), 0, bad)


func test_this_copy_is_a_development_copy() -> void:
	assert_eq(UpdateConfig.build_number(), 0, "project.godot has no build number in it")


func test_keys_are_checked_before_use() -> void:
	assert_eq(UpdateAccess.clean("  github_pat_" + "A1b2".repeat(10) + "\r\n"), "github_pat_" + "A1b2".repeat(10))
	assert_eq(UpdateAccess.clean("short"), "")
	assert_eq(UpdateAccess.clean("github_pat_aaaaaaaaaaaaaaaaaaaaaa\r\nX-Evil: 1"), "", "can't add a header")


func test_config_asks_for_the_steam_library() -> void:
	var c := UpdateConfig.new()
	assert_eq(c.repo.count("/"), 1, "owner/name")
	assert_has(c.required, "steam_api64.dll")
	assert_has(c.required, "libgodotsteam.windows.template_release.x86_64.dll")
