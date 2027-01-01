extends Node
## Controllers and Steam. Connecting to Steam puts Steam Input between the game and every controller: the real ones go quiet, and what
## Steam gives instead goes by the layout each person has for app 480. Those are made for Spacewar ("fire lasers", "turn left"), so most
## give no gamepad at all. So this keeps Steam Input out: it connects to Steam and starts the game a second time straight away, with the
## variables that tell Steam's overlay and SDL to leave the real controllers alone (hands_off). What a program connected to Steam starts
## counts as started by Steam, so the overlay is there as well. Started from the Steam library the layout is the person's own: nothing is changed then.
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
	hands_off()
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


## Has to come before Steam's overlay gets into the program: it looks only once.
static func hands_off() -> void:
	OS.set_environment("EnableConfiguratorSupport", "0") # No kind of controller goes through Steam Input.
	OS.set_environment("SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD", "0")
	OS.unset_environment("SDL_GAMECONTROLLER_IGNORE_DEVICES") # Steam lists the real ones here.
	OS.unset_environment("SteamVirtualGamepadInfo")


## Whether Steam itself started the game (from the library), and not this.
static func from_steam() -> bool:
	return not OS.has_environment(MARK) and (OS.has_environment("SteamClientLaunch") or OS.has_environment("SteamOverlayGameId"))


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
