extends "res://tests/update/checks.gd"
## The updater against a pretend GitHub on this computer: an installed copy, a newer release, and everything
## that can go wrong in between.

const FakeGithub := preload("res://tests/update/fake_github.gd")
const TOKEN := "test_token_0123456789abcdef"

var gh: FakeGithub
var other_host: FakeGithub
var root: String
var install: String
var config: UpdateConfig
var new_files: Dictionary[String, PackedByteArray]


func before_each() -> void:
	root = ProjectSettings.globalize_path("user://update_job_test/%d" % Time.get_ticks_usec())
	install = root.path_join("install")
	DirAccess.make_dir_recursive_absolute(install)
	config = UpdateConfig.new()
	config.repo = "someone/game"
	config.game_file = "game"
	config.required = ["game.exe", "game.pck", "steam_api64.dll"]
	gh = FakeGithub.new()
	gh.token = TOKEN
	gh.start()
	# The installed copy, build 1. The friend renamed the exe.
	var big := _noise(300000, 1)
	_install("My Game.exe", _noise(50000, 2))
	_install("My Game.pck", _pck("old", {"res://big.bin": big, "res://same.txt": _noise(3000, 3), "res://changed.txt": _noise(2000, 4)}))
	_install("steam_api64.dll", _noise(4000, 5))
	# Build 2: one file inside the .pck changed, one is new, and so is the Steam library.
	new_files = {"game.exe": _noise(50000, 2), "steam_api64.dll": _noise(4100, 6),
		"game.pck": _pck("new", {"res://added.txt": _noise(1500, 7), "res://big.bin": big, "res://changed.txt": _noise(2500, 8), "res://same.txt": _noise(3000, 3)})}
	gh.add_build(2, new_files, root)


func after_each() -> void:
	gh.stop()
	if other_host != null:
		other_host.stop()
		other_host = null
	UpdateFiles.remove_tree(root, root.get_base_dir())


func _noise(size: int, seed_value: int) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := PackedByteArray()
	b.resize(size)
	for i in size:
		b[i] = rng.randi() & 0xff
	return b


func _pck(label: String, files: Dictionary[String, PackedByteArray]) -> PackedByteArray:
	var path := root.path_join(label + ".pck")
	var p := PCKPacker.new()
	p.pck_start(path)
	var i := 0
	for inside: String in files:
		var src := root.path_join("%s_%d" % [label, i])
		i += 1
		var f := FileAccess.open(src, FileAccess.WRITE)
		f.store_buffer(files[inside])
		f.close()
		p.add_file(inside, src)
	p.flush()
	return FileAccess.get_file_as_bytes(path)


func _install(n: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(install.path_join(n), FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _job(current: int = 1) -> UpdateJob:
	var j := UpdateJob.new()
	j.config = config
	j.api = gh.url()
	j.http.allow_loopback = true
	j.fixed_token = TOKEN
	j.current_build = current
	j.install_dir = install
	j.exe_name = "My Game.exe"
	return j


func _run(j: UpdateJob) -> Dictionary:
	j.run()
	return j.status()


func _stage() -> String:
	return install.path_join(".update/build-2")


func _assert_ready(j: UpdateJob) -> void:
	assert_eq(j.status()["state"], UpdateJob.State.READY, str(j.status()))
	for n: String in ["game.pck", "steam_api64.dll"]:
		assert_eq(FileAccess.get_file_as_bytes(_stage().path_join(n)), new_files[n], n + " is the release's")
	assert_false(FileAccess.file_exists(_stage().path_join("game.exe")), "an unchanged exe isn't fetched")
	assert_eq(UpdateJob.prepared_build(install.path_join(".update"), 1, 0), 2)
	assert_false(FileAccess.file_exists(install.path_join(".update/lock.json")), "lock is gone")


func test_downloads_only_what_changed() -> void:
	var j := _job()
	_run(j)
	_assert_ready(j)
	assert_lt(gh.sent, 60000, "300 KB of the .pck came from the installed copy")
	var ready := UpdateFiles.read_json(_stage().path_join("ready.json"))
	var targets: Array = (ready["files"] as Array).map(func(f: Dictionary) -> String: return f["target"])
	assert_has(targets, "My Game.pck", "the renamed game keeps its name")
	assert_has(targets, "steam_api64.dll")


func test_the_sign_in_only_goes_to_the_api() -> void:
	other_host = FakeGithub.new()
	other_host.start()
	other_host.assets = gh.assets
	gh.redirect_to = other_host.url()
	var j := _job()
	_run(j)
	_assert_ready(j)
	assert_true(other_host.log.size() > 0)
	for r: Dictionary in other_host.log:
		assert_eq(r["auth"], "", "the download host never sees it")
	assert_eq(gh.log[0]["auth"], "", "asks without one first")
	for r: Dictionary in gh.log.slice(1):
		assert_eq(r["auth"], "Bearer " + TOKEN)


func test_without_ranges_it_downloads_everything() -> void:
	gh.ranges_supported = false
	var j := _job()
	_run(j)
	_assert_ready(j)


func test_a_cut_connection_carries_on() -> void:
	gh.cut_after = 1000
	gh.cuts_left = 4
	var j := _job()
	_run(j)
	_assert_ready(j)
	assert_eq(gh.cuts_left, 0)


func test_an_interrupted_update_reuses_what_it_has() -> void:
	var first := _job()
	_run(first)
	DirAccess.remove_absolute(_stage().path_join("ready.json"))
	# As if it had stopped in the middle: a piece of the .pck is still empty.
	var f := FileAccess.open(_stage().path_join("game.pck"), FileAccess.READ_WRITE)
	f.seek(f.get_length() - 400)
	var hole := PackedByteArray()
	hole.resize(300)
	f.store_buffer(hole)
	f.close()
	gh.sent = 0
	var j := _job()
	_run(j)
	_assert_ready(j)
	assert_lt(gh.sent, 20000)


func test_a_damaged_download_is_refused() -> void:
	var id := gh.asset_id("steam_api64.dll")
	var bad := gh.assets[id].duplicate()
	bad[100] ^= 0xff
	gh.assets[id] = bad
	var s := _run(_job())
	assert_eq(s["state"], UpdateJob.State.FAILED)
	assert_has(s["message"], "damaged")
	assert_eq(UpdateJob.prepared_build(install.path_join(".update"), 1, 0), 0, "nothing to install")
	assert_eq(FileAccess.get_file_as_bytes(install.path_join("steam_api64.dll")), _noise(4000, 5), "the game itself is untouched")


func test_a_damaged_installed_copy_is_repaired_by_the_update() -> void:
	var mine := FileAccess.get_file_as_bytes(install.path_join("My Game.pck"))
	mine[mine.size() / 2] ^= 0xff
	_install("My Game.pck", mine)
	var j := _job()
	_run(j)
	_assert_ready(j)


func test_nothing_to_do_and_no_downgrade() -> void:
	assert_eq(_run(_job(2))["state"], UpdateJob.State.UP_TO_DATE, "same build")
	assert_eq(_run(_job(3))["state"], UpdateJob.State.UP_TO_DATE, "an older release is never installed")
	var j := _job()
	j.skip_build = 2
	assert_eq(_run(j)["state"], UpdateJob.State.UP_TO_DATE, "a build that failed here waits for the next one")
	assert_false(DirAccess.dir_exists_absolute(install.path_join(".update")))


func test_asks_for_a_key_when_the_repository_is_hidden() -> void:
	var j := _job()
	j.fixed_token = "wrong_token_0123456789abcdef"
	assert_eq(_run(j)["state"], UpdateJob.State.NEEDS_KEY)


func test_a_public_repository_needs_no_key() -> void:
	gh.token = ""
	var j := _job()
	j.fixed_token = "wrong_token_0123456789abcdef"
	assert_eq(_run(j)["state"], UpdateJob.State.READY)
	for r: Dictionary in gh.log:
		assert_eq(r["auth"], "", "no sign-in was sent")


func test_offline_ends_quietly() -> void:
	var j := _job()
	j.api = "http://127.0.0.1:9"
	j.http.connect_timeout_msec = 500
	assert_eq(_run(j)["state"], UpdateJob.State.FAILED)


func test_refuses_other_hosts() -> void:
	var j := UpdateJob.new()
	assert_true(j.allowed_download("https://release-assets.githubusercontent.com/x?y=1"))
	for bad: String in ["http://release-assets.githubusercontent.com/x", "https://githubusercontent.com.evil.example/x", "https://evilgithubusercontent.com/x",
			"https://user@release-assets.githubusercontent.com/x", "http://127.0.0.1:80/x", "ftp://x", ""]:
		assert_false(j.allowed_download(bad), bad)


func test_a_bad_manifest_changes_nothing() -> void:
	var id := gh.asset_id("manifest.json")
	gh.assets[id] = gh.assets[id].get_string_from_utf8().replace("steam_api64.dll", "..\\\\evil.dll").to_utf8_buffer()
	var s := _run(_job())
	assert_eq(s["state"], UpdateJob.State.FAILED)
	assert_false(DirAccess.dir_exists_absolute(install.path_join(".update")))


func test_only_one_copy_updates_at_a_time() -> void:
	DirAccess.make_dir_recursive_absolute(install.path_join(".update"))
	UpdateFiles.write_json(install.path_join(".update/lock.json"), {"id": "other", "time": Time.get_unix_time_from_system()})
	assert_has(_run(_job())["message"], "Another copy")
	UpdateFiles.write_json(install.path_join(".update/lock.json"), {"id": "other", "time": Time.get_unix_time_from_system() - 1000.0})
	var j := _job()
	_run(j)
	_assert_ready(j)


func test_the_plan_for_the_helper() -> void:
	_run(_job())
	var i := UpdateInstaller.new()
	var plan := i.make_plan(2, install, "My Game.exe", "GAME")
	var files: Array = plan["files"]
	assert_eq(files.back()["path"], "game.pck", "the .pck goes last")
	assert_eq(files.back()["target"], "My Game.pck")
	assert_eq(plan["env"].keys(), UpdateInstaller.STEAM_ENV as Array, "Steam's variables are put back")
	assert_eq(i.make_plan(3, install, "My Game.exe", "GAME"), {}, "nothing prepared, no plan")


func test_the_newest_finished_release_wins() -> void:
	var one: Dictionary = gh.releases[0]
	var draft := one.duplicate(true)
	draft["tag_name"] = "build-9"
	draft["draft"] = true
	var empty := {"tag_name": "build-8", "draft": false, "assets": []}
	var other := one.duplicate(true)
	other["tag_name"] = "v99"
	assert_eq(UpdateJob.pick_release([draft, empty, other, one], config.required)["build"], 2)
	assert_eq(UpdateJob.pick_release([], config.required), {})
