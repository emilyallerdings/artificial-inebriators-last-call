class_name UpdateInstaller
extends RefCounted
## Hands a prepared build over to apply_update.ps1, which swaps the files once the game has closed (Windows
## won't let a running program replace itself), and reads afterwards how that went.

const SCRIPT_PATH := "res://src/update/apply_update.ps1"
const STATE_DIR := "user://update"
const BACKUP_DIR := "previous"
## The helper makes this file once it runs.
const READY_FILE := "helper_ready"
## Steam sets these when it starts the game, and connecting to Steam changes them. The last one is ours (src/net/steam_boot.gd).
const STEAM_ENV: Array[String] = ["SteamAppId", "SteamGameId", "SteamOverlayGameId", "SteamEnv", "EnableConfiguratorSupport", "SteamVirtualGamepadInfo",
	"SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD", "SDL_GAMECONTROLLER_IGNORE_DEVICES", "SDL_JOYSTICK_HIDAPI_STEAMXBOX", "LAST_CALL_SECOND_START"]

## The variables above as they were when the game started (null = not set).
var original_env: Dictionary[String, Variant] = {}
## Testing: no window.
var quiet: bool = false


func _init() -> void:
	var ours := OS.has_environment("LAST_CALL_SECOND_START") # Then none of them were there at first.
	for n: String in STEAM_ENV:
		original_env[n] = OS.get_environment(n) if OS.has_environment(n) and not ours else null


static func state_path(file: String) -> String:
	return ProjectSettings.globalize_path(STATE_DIR).path_join(file)


## What the helper is told. Kept separate so tests can look at it.
func make_plan(build: int, install_dir: String, exe_name: String, title: String) -> Dictionary:
	var stage := install_dir.path_join(UpdateJob.STAGE_DIR).path_join("build-%d" % build)
	var ready := UpdateFiles.read_json(stage.path_join(UpdateJob.READY_FILE))
	var files: Array = []
	for v: Variant in ready.get("files", []) as Array:
		var f: Dictionary = v
		var target := String(f["target"])
		if not UpdateManifest.safe_path(String(f["path"])) or target.contains("..") or target.count("/") > 1 or target.contains(":") or target.contains("\\"):
			return {}
		# The .pck last: it is the one that decides which build this is.
		var row := {"path": f["path"], "target": target, "sha256": f["sha256"]}
		if String(f["path"]).get_extension() == "pck":
			files.push_back(row)
		else:
			files.push_front(row)
	if files.is_empty() or int(ready.get("build", 0)) != build:
		return {}
	return {"pid": OS.get_process_id(), "build": build, "title": title, "install_dir": install_dir, "exe": exe_name,
		"env": original_env, "stage_dir": stage, "backup_dir": install_dir.path_join(UpdateJob.STAGE_DIR).path_join(BACKUP_DIR), "files": files,
		"state_dir": state_path(""), "healthy": state_path("healthy.json"), "result": state_path("result.json"), "ready": state_path(READY_FILE),
		"exit_seconds": 60, "retry_seconds": 20, "quiet": quiet}


## Starts the helper. The game must quit as soon as `helper_ready` is true. Returns "" or what went wrong.
func launch(plan: Dictionary) -> String:
	if plan.is_empty():
		return "The prepared update is incomplete"
	var script := FileAccess.get_file_as_string(SCRIPT_PATH)
	if script == "":
		return "This copy of the game can't update itself"
	DirAccess.make_dir_recursive_absolute(state_path(""))
	var ps1 := state_path("apply_update.ps1")
	var f := FileAccess.open(ps1, FileAccess.WRITE)
	if f == null:
		return "Couldn't write to the disk"
	f.store_string(script)
	f.close()
	if not UpdateFiles.write_json(state_path("plan.json"), plan):
		return "Couldn't write to the disk"
	for old: String in ["result.json", READY_FILE]:
		if FileAccess.file_exists(state_path(old)):
			DirAccess.remove_absolute(state_path(old))
	var shell := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var pid := OS.create_process(shell, ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", ps1, "-Plan", state_path("plan.json")])
	return "" if pid > 0 else "Couldn't start the installer (PowerShell)"


static func helper_ready() -> bool:
	return FileAccess.file_exists(state_path(READY_FILE))


## How the last installation went: {build, ok, reason}, or {}.
static func last_result() -> Dictionary:
	return UpdateFiles.read_json(state_path("result.json"))
