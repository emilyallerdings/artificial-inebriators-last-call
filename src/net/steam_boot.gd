extends Node
## Controllers and Steam. Connecting to Steam puts Steam Input between the game and every controller: the real ones go quiet and
## Steam's own appear instead. Godot only notices those if Steam was there before it looked for controllers, which is the case when
## Steam started the game, but not with a shortcut. So then this connects to Steam and starts the game a second time straight away:
## what a program connected to Steam starts counts as started by Steam (it gets Steam's variables and its overlay from the first moment).
## Autoload, before all others, so hardly anything is loaded twice. Not with Steam Input switched off for app 480: nothing is in the way then.

const MARK := "LAST_CALL_SECOND_START"
## Arguments a person may start the game with. With others it is a check from tools/, which wants the program it started.
const PLAIN := ["--steam", "--no-update"]


func _init() -> void:
	if not _needed():
		return
	var s := Engine.get_singleton("Steam")
	if not s.call("isSteamRunning") or int((s.call("steamInitEx", SteamLink.APP, false) as Dictionary).get("status", 1)) != 0:
		return
	if int(OS.get_environment("EnableConfiguratorSupport")) == 0:
		return
	OS.set_environment(MARK, "1")
	var line := PackedStringArray()
	if OS.has_feature("editor"):
		line.append_array(["--path", ProjectSettings.globalize_path("res://")])
	line.append("--")
	line.append_array(OS.get_cmdline_user_args())
	var pid := OS.create_process(OS.get_executable_path(), line)
	if pid <= 0:
		OS.unset_environment(MARK)
		return
	s.call("steamShutdown")
	if _just_updated():
		_wait_for(pid)
	OS.kill(OS.get_process_id())


static func _needed() -> bool:
	if not OS.has_feature("windows") or DisplayServer.get_name() == "headless" or EngineDebugger.is_active():
		return false
	if OS.has_environment(MARK) or OS.has_environment("SteamClientLaunch") or OS.has_environment("SteamOverlayGameId"):
		return false
	for a in OS.get_cmdline_user_args():
		if not a in PLAIN:
			return false
	for a in OS.get_cmdline_args():
		if a.ends_with(".tscn"):
			return false
	var f := ConfigFile.new()
	return Engine.has_singleton("Steam") and (f.load(Game.SETTINGS_FILE) != OK or bool(f.get_value("settings", "steam", true)))


## The helper that installs updates (apply_update.ps1) watches the program it started until its menu is up, and puts the old build
## back if that fails. So this one has to stay until it is clear how the second one does.
static func _just_updated() -> bool:
	return FileAccess.file_exists(UpdateInstaller.state_path("plan.json")) and not FileAccess.file_exists(UpdateInstaller.state_path("result.json"))


static func _wait_for(pid: int) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	while not FileAccess.file_exists(UpdateInstaller.state_path("healthy.json")):
		if not OS.is_process_running(pid):
			if OS.get_process_exit_code(pid) != 0:
				OS.crash("The second start failed.")
			return
		OS.delay_msec(100)
