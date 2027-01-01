extends Node
## Keeps the game up to date. Autoload "Updater". For the menu:
##
##   signal changed(text, progress)   One line to show ("" = nothing), and 0 to 1 while downloading, otherwise -1.
##   var text, var progress           The same, for a menu that opens later.
##   var build                        Number to show in a corner. 0 = run from the project folder: hide everything here.
##   var ready_build                  Above 0: that build is downloaded. Show a button that calls install_and_restart().
##   var needs_key                    True: show a text field and give what is typed to use_key(), which says if it can be a key.
##   func can_check()                 False in a copy that never updates itself: hide the button for check().
##   func check()                     Looks now and says what it finds. Not needed for updating: that happens by itself.
##   func install_and_restart()       Closes the game, swaps the files, starts it again. Refuses during a match or online.
##
## By itself it looks shortly after the start and then every 20 minutes, downloads in the background, and installs a build
## that was ready the next time the game starts. It never does anything during a match. Offline: the game just plays.

signal changed(text: String, progress: float)

const FIRST_CHECK := 1.0
const CHECK_AGAIN := 20.0 * 60.0
const HELPER_TIMEOUT := 20.0
const OWN_TIMEOUT := 180.0 ## Under Wine the helper first checks the files.
const LOOKING := "Looking for updates..."
const NO_KEY := "To get updates, enter the update key you got from the owner of the game."

var build := UpdateConfig.build_number()
var text := ""
var progress := -1.0
var ready_build := 0
var needs_key := false

var _job: UpdateJob
var _thread: Thread
var _installer := UpdateInstaller.new()
var _config := UpdateConfig.new()
var _enabled := false
var _next_check := FIRST_CHECK
var _asked := false ## Somebody pressed "check", so also say when there is nothing new.
var _helper_wait := -1.0
var _healthy_in := 1.0
var _tick := 0.0
var _args := OS.get_cmdline_user_args()
var _test_api := "" ## tools/release/test_update.ps1: "--update-api=http://127.0.0.1:PORT", this computer only.


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for a in _args:
		if a.begins_with("--update-api=http://127.0.0.1:"):
			_test_api = a.trim_prefix("--update-api=")
			_installer.own = _installer.own or OS.has_environment("UPDATE_TEST_OWN")
	var real := OS.has_feature("template") and OS.has_feature("windows") and build > 0
	set_process(real)
	_enabled = real and not _args.has("--no-update") and (DisplayServer.get_name() != "headless" or _test_api != "")
	if not _enabled:
		return
	var last := UpdateInstaller.last_result()
	var failed: bool = last.get("ok", true) == false and int(last.get("build", 0)) > build
	if failed:
		_say("Update: %s." % last.get("reason", "it didn't work"))
	var waiting := UpdateJob.prepared_build(_dir().path_join(UpdateJob.STAGE_DIR), build, _skip())
	if waiting > 0:
		ready_build = waiting
		if failed:
			_say_ready() # It went wrong last time: only when somebody asks.
		else:
			install_and_restart()


func can_check() -> bool:
	return _enabled


func check() -> void:
	if not _enabled or _helper_wait >= 0.0:
		return
	if _thread != null: # Already looking by itself: from now on also say what comes of it.
		_asked = true
		if _job.status().state == UpdateJob.State.CHECKING:
			_say(LOOKING)
		return
	if ready_build > 0:
		_say_ready()
		return
	_asked = true
	_start()


func use_key(key: String) -> bool:
	if not UpdateAccess.save_key(key):
		return false
	needs_key = false
	check()
	return true


func install_and_restart() -> void:
	if ready_build == 0 or _helper_wait >= 0.0:
		return
	if _in_match() or _online():
		_say("Finish playing first, then update.")
		return
	var title := String(ProjectSettings.get_setting("application/config/name"))
	var plan := _installer.make_plan(ready_build, _dir(), OS.get_executable_path().get_file(), title)
	var why := _installer.launch(plan)
	if why != "":
		ready_build = 0
		_say("Update: %s." % why)
		return
	_helper_wait = 0.0
	_say("Installing build %d..." % ready_build)


func _process(dt: float) -> void:
	if _healthy_in > 0.0:
		_watch_start(dt)
	if not _enabled:
		return
	if _helper_wait >= 0.0:
		_wait_for_helper(dt)
		return
	if _job != null:
		_job.paused = _in_match()
	_tick += dt
	if _tick < 0.2:
		return
	_next_check -= _tick
	_tick = 0.0
	if _thread != null:
		_follow()
	elif _next_check <= 0.0 and ready_build == 0 and not _in_match():
		_start()


## The game counts as working once its first screen has been up for a moment. The helper that installed this build puts the
## old one back if that never happens; tools/release/smoke.ps1 reads the facts.
func _watch_start(dt: float) -> void:
	var main := get_tree().current_scene
	if main == null or main.get_child_count() == 0:
		return
	_healthy_in -= minf(dt, 0.1)
	if _healthy_in > 0.0:
		return
	var facts := {"build": build}
	if _args.has("--smoke"):
		var broken := []
		for id in Game.all_fighters():
			if Game.def(id) == null:
				broken.append(id)
		for id in Game.maps():
			var map: GDScript = load("res://src/maps/%s.gd" % id)
			if map == null or not map.can_instantiate():
				broken.append(id)
		broken.append_array(_missing_parts("res://assets"))
		var link: GDScript = load("res://src/net/steam_link.gd")
		facts.merge({"steam": Engine.has_singleton("Steam"), "steam_app_id": link.get_script_constant_map().get("APP", 0) if link else 0,
			"fighters": Game.all_fighters().size(), "maps": Game.maps().size(), "broken": broken})
	UpdateFiles.write_json(UpdateInstaller.state_path("healthy.json"), facts)


## Textures and other files that imported models need but this build doesn't have. Godot exports such models without a word.
static func _missing_parts(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_missing_parts(dir.path_join(sub)))
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".glb.import"):
			for d in ResourceLoader.get_dependencies(dir.path_join(file.trim_suffix(".import"))):
				var part := d.get_slice("::", d.get_slice_count("::") - 1)
				if not ResourceLoader.exists(part):
					out.append(part)
	return out


func _start() -> void:
	_next_check = CHECK_AGAIN
	UpdateInstaller.clean_up(_dir())
	_job = UpdateJob.new()
	_job.config = _config
	_job.current_build = build
	_job.install_dir = _dir()
	_job.exe_name = OS.get_executable_path().get_file()
	_job.skip_build = _skip()
	if _test_api != "":
		_job.api = _test_api
		_job.http.allow_loopback = true
		_job.fixed_token = OS.get_environment("UPDATE_TEST_TOKEN")
	_thread = Thread.new()
	_thread.start(_job.run, Thread.PRIORITY_LOW)
	if _asked:
		_say(LOOKING)


## Puts what the thread is doing into words.
func _follow() -> void:
	var over := not _thread.is_alive()
	var s := _job.status()
	needs_key = s.state == UpdateJob.State.NEEDS_KEY
	match s.state:
		UpdateJob.State.DOWNLOADING:
			var total := int(s.total)
			if total > 0:
				var part := clampf(float(s.done) / total, 0.0, 1.0)
				_say("Downloading build %d: %d%% of %s" % [s.build, int(part * 100.0), String.humanize_size(total)], part)
			else:
				_say("Preparing build %d..." % s.build)
		UpdateJob.State.READY:
			ready_build = int(s.build)
			_say_ready()
		UpdateJob.State.NEEDS_KEY:
			_say(NO_KEY)
		UpdateJob.State.UP_TO_DATE:
			if _asked:
				_say("You have the newest version.")
		UpdateJob.State.FAILED:
			# Being offline is only worth a word to somebody who asked.
			if s.message != "" and (_asked or not String(s.message).begins_with("Couldn't reach")):
				_say("Update: %s." % s.message)
	if over:
		_thread.wait_to_finish()
		_thread = null
		_job = null
		_asked = false
		if ready_build > 0 and _test_api != "" and _args.has("--update-now"):
			install_and_restart()


## Closes the game once the helper runs. If it never does (a virus scanner, a locked-down PC) the game stays open.
func _wait_for_helper(dt: float) -> void:
	_helper_wait += dt
	if UpdateInstaller.helper_ready():
		get_tree().quit()
	elif UpdateInstaller.last_result().get("ok", true) == false: # Already over, and the game never closed.
		_helper_wait = -1.0
		ready_build = 0
		_next_check = FIRST_CHECK
		_say("Update: %s." % UpdateInstaller.last_result().get("reason", "it didn't work"))
	elif _helper_wait > (OWN_TIMEOUT if _installer.own else HELPER_TIMEOUT):
		_helper_wait = -1.0
		ready_build = 0
		_say("Update: the installer didn't run." if _installer.own else "Update: Windows didn't let the installer run.")


func _say_ready() -> void:
	_say("Build %d is ready. Restart to install it." % ready_build)


func _say(t: String, p := -1.0) -> void:
	if t == text and p == progress:
		return
	text = t
	progress = p
	changed.emit(text, progress)


func _skip() -> int:
	var r := UpdateInstaller.last_result()
	return int(r.get("build", 0)) if r.get("broken", false) == true else 0


static func _dir() -> String:
	return OS.get_executable_path().get_base_dir()


func _in_match() -> bool:
	return Arena.current != null


func _online() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not peer is OfflineMultiplayerPeer and peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func _exit_tree() -> void:
	if _job != null:
		_job.cancel()
	if _thread != null:
		_thread.wait_to_finish()
