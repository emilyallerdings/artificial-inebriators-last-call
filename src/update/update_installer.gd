class_name UpdateInstaller
extends RefCounted
## Hands a prepared build over to apply_update.ps1, which swaps the files once the game has closed (Windows
## won't let a running program replace itself), and reads afterwards how that went. Under Wine and Proton (Linux, Mac) there is
## no PowerShell, only an empty stand-in, so apply_update.gd does it there.

const SCRIPT_PATH := "res://src/update/apply_update.ps1"
const OWN_SCRIPTS := ["res://src/update/apply_update.gd", "res://src/update/update_files.gd"]
const OWN_DIR := "helper" ## In .update.
const OWN_NAME := "LastCallUpdate"
const STATE_DIR := "user://update"
const BACKUP_DIR := "previous"
## The helper makes this file once it runs.
const READY_FILE := "helper_ready"
const OPEN_FILE := "game_open"
## Steam sets these when it starts the game, and connecting to Steam changes them. The last one is ours (src/net/steam_boot.gd).
const STEAM_ENV: Array[String] = ["SteamAppId", "SteamGameId", "SteamOverlayGameId", "SteamEnv", "EnableConfiguratorSupport", "SteamVirtualGamepadInfo",
	"SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD", "SDL_GAMECONTROLLER_IGNORE_DEVICES", "SDL_JOYSTICK_HIDAPI_STEAMXBOX", "LAST_CALL_SECOND_START"]

## The variables above as they were when the game started (null = not set).
var original_env: Dictionary[String, Variant] = {}
## Testing: no window.
var quiet: bool = false
## Without PowerShell.
var own: bool = on_wine()
var _open: FileAccess ## Held until the game has closed: how the helper without PowerShell notices that. Godot only knows about programs it started itself.


func _init() -> void:
	var ours := OS.has_environment("LAST_CALL_SECOND_START") # Then none of them were there at first.
	for n: String in STEAM_ENV:
		original_env[n] = OS.get_environment(n) if OS.has_environment(n) and not ours else null


## Whether this is Wine or Proton and not Windows: every Wine has its own settings program there.
static func on_wine() -> bool:
	var system := OS.get_environment("SystemRoot").path_join("System32")
	return OS.has_feature("windows") and (FileAccess.file_exists(system.path_join("winecfg.exe")) or FileAccess.file_exists(system.path_join("wineboot.exe")))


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
		"exit_seconds": 60, "retry_seconds": 20, "quiet": quiet, "args": _arguments(), "open": state_path(OPEN_FILE)}


## Starts the helper. The game must quit as soon as `helper_ready` is true. Returns "" or what went wrong.
func launch(plan: Dictionary) -> String:
	if plan.is_empty():
		return "The prepared update is incomplete"
	if own:
		return _launch_own(plan)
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


## What the game was started with, as far as it can tell (the .ps1 finds out by itself).
static func _arguments() -> PackedStringArray:
	var line := OS.get_cmdline_args()
	if DisplayServer.get_name() == "headless" and not "--headless" in line:
		line.append("--headless")
	if not OS.get_cmdline_user_args().is_empty():
		line.append("--")
		line.append_array(OS.get_cmdline_user_args())
	return line


## A copy of the game's exe with a tiny .pck of its own beside it. It can't be the game's own exe, because that gets replaced.
func _launch_own(plan: Dictionary) -> String:
	var dir := String(plan.install_dir).path_join(UpdateJob.STAGE_DIR).path_join(OWN_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.make_dir_recursive_absolute(state_path(""))
	for old: String in ["result.json", READY_FILE]:
		if FileAccess.file_exists(state_path(old)):
			DirAccess.remove_absolute(state_path(old))
	var exe := dir.path_join(OWN_NAME + ".exe")
	if not UpdateFiles.write_json(state_path("plan.json"), plan) or not _pack_own(dir.path_join(OWN_NAME + ".pck")) \
			or DirAccess.copy_absolute(OS.get_executable_path(), exe) != OK:
		return "Couldn't write to the disk"
	_open = FileAccess.open(state_path(OPEN_FILE), FileAccess.WRITE)
	if _open == null:
		return "Couldn't write to the disk"
	return "" if OS.create_process(exe, ["--headless", "--", "--plan=" + state_path("plan.json")]) > 0 else "Couldn't start the installer"


static func _pack_own(path: String) -> bool:
	var user := String(ProjectSettings.get_setting("application/config/custom_user_dir_name", ""))
	var made := {
		"res://project.godot": "config_version=5\n[application]\nconfig/name=\"%s\"\nrun/main_scene=\"res://main.tscn\"\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name=\"%s\"\n[debug]\nfile_logging/enable_file_logging=false\nfile_logging/enable_file_logging.pc=false\n" % [OWN_NAME, user],
		"res://main.tscn": "[gd_scene load_steps=2 format=3]\n[ext_resource type=\"Script\" path=\"%s\" id=\"1\"]\n[node name=\"Main\" type=\"Node\"]\nscript = ExtResource(\"1\")\n" % OWN_SCRIPTS[0]}
	var all: Dictionary[String, PackedByteArray] = {}
	for at: String in made:
		all[at] = String(made[at]).to_utf8_buffer()
	for script: String in OWN_SCRIPTS:
		for at: String in [script, script + ".remap", script.get_basename() + ".gdc"]: # An exported project has the last two.
			if FileAccess.file_exists(at):
				all[at] = FileAccess.get_file_as_bytes(at)
	var p := PCKPacker.new()
	if p.pck_start(path) != OK:
		return false
	for at: String in all:
		if p.add_file_from_buffer(at, all[at]) != OK:
			return false
	return p.flush() == OK


## The helper can't delete itself. Does nothing while it still runs.
static func clean_up(install_dir: String) -> void:
	var root := install_dir.path_join(UpdateJob.STAGE_DIR)
	if DirAccess.dir_exists_absolute(root.path_join(OWN_DIR)):
		UpdateFiles.remove_tree(root.path_join(OWN_DIR), root)


static func helper_ready() -> bool:
	return FileAccess.file_exists(state_path(READY_FILE))


## How the last installation went: {build, ok, reason}, or {}.
static func last_result() -> Dictionary:
	return UpdateFiles.read_json(state_path("result.json"))
