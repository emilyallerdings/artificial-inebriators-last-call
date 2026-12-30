extends Node
## apply_update.ps1 for Wine and Proton, where there is no PowerShell: the same job, done by a second, windowless copy of the
## game's own exe, with this script as all it runs (UpdateInstaller._launch_own puts it together). Nothing else of the project is
## in there, only update_files.gd. Swaps a prepared update in while the game is closed, starts it, and puts the old version back
## if the new one doesn't start.
## Unlike the .ps1 it checks the files while the game is still open: it has no window to show while that takes its time.

const Files := preload("res://src/update/update_files.gd")

var p: Dictionary
var _log: FileAccess


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plan="):
			p = Files.read_json(a.trim_prefix("--plan="))
	if not p.is_empty():
		_log = FileAccess.open(String(p.state_dir).path_join("apply.log"), FileAccess.WRITE)
		_work()
	get_tree().quit()


func _say(t: String) -> void:
	if _log:
		_log.store_line("%s %s" % [Time.get_time_string_from_system(), t])
		_log.flush()


## broken: this build doesn't work here, so the game should wait for the next one.
func _result(ok: bool, reason: String, broken := false) -> void:
	Files.write_json(p.result, {"build": int(p.build), "ok": ok, "reason": reason, "broken": broken})
	_say("result ok=%s %s" % [ok, reason])


func _work() -> void:
	_say("own installer, for Wine")
	# 1. The prepared files must still be what the release said.
	for f: Dictionary in p.files:
		if Files.sha256_of(String(p.stage_dir).path_join(f.path)) != f.sha256:
			_not_ready()
			_result(false, "%s was damaged on the disk; it will be downloaded again" % f.path)
			return
	# The game closes once it sees this: from here on somebody is taking care of the rest.
	FileAccess.open(p.ready, FileAccess.WRITE).close()
	var until := Time.get_ticks_msec() + int(float(p.exit_seconds) * 1000.0)
	while FileAccess.file_exists(p.open) and DirAccess.remove_absolute(p.open) != OK: # Can't be deleted while the game has it open.
		if Time.get_ticks_msec() > until:
			_result(false, "the game didn't close")
			return
		OS.delay_msec(50)
	OS.delay_msec(500)
	_say("game closed")
	# 2. Swap. The old files are kept.
	for f: Dictionary in p.files:
		if not _swap(f):
			_restore()
			_not_ready()
			_result(false, "a file is in use. Close other copies of the game and try again")
			_start()
			return
		_say("swapped %s" % f.target)
	# 3. Start it. It writes the `healthy` file once its menu is up.
	if FileAccess.file_exists(p.healthy):
		DirAccess.remove_absolute(p.healthy)
	var pid := _start()
	var fine := false
	while pid > 0 and not fine:
		var over := not OS.is_process_running(pid)
		# Closed on purpose before the menu came up is not a failure.
		fine = FileAccess.file_exists(p.healthy) or over and OS.get_process_exit_code(pid) == 0
		if over:
			break
		OS.delay_msec(200)
	if fine:
		_result(true, "")
		_clean()
		return
	_say("the new version ended before its menu")
	if not _restore():
		# The old files stay in .update/previous. Starting the broken build again would help nobody.
		_result(false, "build %d didn't start and the old one couldn't be put back" % int(p.build), true)
		if not p.quiet:
			OS.alert("The update didn't work and couldn't be undone. Download the game again and put it in the same folder.", p.title)
		return
	_result(false, "build %d didn't start on this computer, so the old one was put back" % int(p.build), true)
	_clean()
	_start()


func _not_ready() -> void:
	DirAccess.remove_absolute(String(p.stage_dir).path_join("ready.json"))


func _clean() -> void:
	var root := String(p.stage_dir).get_base_dir()
	Files.remove_tree(p.stage_dir, root)
	Files.remove_tree(p.backup_dir, root)


func _swap(f: Dictionary) -> bool:
	var live := String(p.install_dir).path_join(f.target)
	var old := String(p.backup_dir).path_join(f.target)
	DirAccess.make_dir_recursive_absolute(old.get_base_dir())
	DirAccess.make_dir_recursive_absolute(live.get_base_dir())
	if FileAccess.file_exists(live):
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
		if not _move(live, old):
			return false
	return _move(String(p.stage_dir).path_join(f.path), live)


## Whatever is in the backup goes back to where it was.
func _restore() -> bool:
	_say("putting the old version back")
	var all := true
	for f: Dictionary in p.files:
		var old := String(p.backup_dir).path_join(f.target)
		if FileAccess.file_exists(old) and not _move(old, String(p.install_dir).path_join(f.target)):
			all = false
			_say("could not restore %s" % f.target)
	return all


## A slow exit can hold a file for a moment.
func _move(from: String, to: String) -> bool:
	var until := Time.get_ticks_msec() + int(float(p.retry_seconds) * 1000.0)
	while true:
		var e := DirAccess.rename_absolute(from, to)
		if e == OK:
			return true
		if Time.get_ticks_msec() > until:
			_say("%s to %s: %s" % [from, to, error_string(e)])
			return false
		OS.delay_msec(250)
	return false


func _start() -> int:
	# As it was before the game connected to Steam: Steam's own values, or none.
	for n: String in p.env:
		if p.env[n] == null or String(p.env[n]) == "":
			OS.unset_environment(n)
		else:
			OS.set_environment(n, p.env[n])
	_say("starting %s" % p.exe)
	return OS.create_process(String(p.install_dir).path_join(p.exe), PackedStringArray(p.args))
