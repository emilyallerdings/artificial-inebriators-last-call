class_name UpdateJob
extends RefCounted
## Looks for a newer build and prepares it: everything that takes time, meant for a thread (`run`).
## The new files are put together in `.update/build-N/` next to the game and checked there; the running game's
## own files are only read. UpdateInstaller swaps them in later.
##
## Order for every file: pieces already prepared by an earlier, interrupted try; pieces the installed copy has;
## the rest from the release, as byte ranges. The finished file must match the release's SHA-256. If it doesn't, it is
## downloaded whole once.

enum State { IDLE, CHECKING, UP_TO_DATE, NEEDS_KEY, DOWNLOADING, READY, FAILED }

const STAGE_DIR := ".update"
const READY_FILE := "ready.json"
const RELEASE_HOST_SUFFIX := ".githubusercontent.com"
const MAX_TRIES := 5
const SPARE_BYTES := 128 * 1024 * 1024
const LOCK_STALE_SECONDS := 40.0

var config := UpdateConfig.new()
var api: String = UpdateConfig.API
var current_build: int = 0
var install_dir: String = ""
## The running game's files (a friend may have renamed the exe).
var exe_name: String = ""
## A build not to try again (it didn't start on this computer).
var skip_build: int = 0
## Testing: use this instead of looking for a sign-in.
var fixed_token: String = ""
## Set from the main thread while a match is on: no downloading or disk work then.
var paused: bool = false

var http := UpdateHttp.new()
var access := UpdateAccess.new()

var _lock := Mutex.new()
var _state: State = State.IDLE
var _build: int = 0
var _done: int = 0
var _total: int = 0
var _message: String = ""
var _token: String = ""
var _urls: Dictionary[int, String] = {}
var _was_paused: bool = false
var _lock_id: String = ""
var _lock_at: float = 0.0


# ------------------------------------------------------------------ main thread


## {state, build, done, total, message}: safe to call from any thread.
func status() -> Dictionary:
	_lock.lock()
	var d := {"state": _state, "build": _build, "done": _done, "total": _total, "message": _message}
	_lock.unlock()
	return d


func cancel() -> void:
	http.cancelled = true
	access.cancelled = true


func stage_root() -> String:
	return install_dir.path_join(STAGE_DIR)


## A build that was fully prepared earlier and is still newer than this one, or 0.
static func prepared_build(root: String, current: int, skip: int) -> int:
	var d := DirAccess.open(root)
	var best := 0
	if d == null:
		return 0
	d.include_hidden = true
	for sub: String in d.get_directories():
		var n := UpdateConfig.number_from_tag(sub)
		if UpdateConfig.is_newer(n, current) and n != skip and n > best \
				and int(UpdateFiles.read_json(root.path_join(sub).path_join(READY_FILE)).get("build", 0)) == n:
			best = n
	return best


# ------------------------------------------------------------------ the thread


func run() -> void:
	_set_state(State.CHECKING)
	var why := _work()
	_unlock()
	http.close()
	if why != "":
		_set_state(State.FAILED, "" if http.cancelled else why)


func _set_state(s: State, message: String = "") -> void:
	_lock.lock()
	_state = s
	_message = message
	_lock.unlock()


func _progress(done: int, total: int) -> void:
	_lock.lock()
	_done = done
	_total = total
	_lock.unlock()


## "" when it ended normally (the state says how), else what went wrong, for the player.
func _work() -> String:
	var releases: Array = []
	var got := _find_releases(releases)
	if got != "":
		return got
	if status()["state"] == State.NEEDS_KEY:
		return ""
	var release := pick_release(releases, config.required)
	var build := int(release.get("build", 0))
	if not UpdateConfig.is_newer(build, current_build) or build == skip_build:
		_set_state(State.UP_TO_DATE)
		return ""
	var ids: Dictionary = release["assets"]
	var body := PackedByteArray()
	var m_err := _small_asset(int(ids[UpdateManifest.ASSET_NAME]), body)
	if m_err != "":
		return m_err
	var digest := String(release["digest"])
	if digest != "" and digest != "sha256:" + _sha256_bytes(body):
		return "The update's file list arrived damaged"
	var m := UpdateManifest.parse(body.get_string_from_utf8(), config.required)
	if m.error != "":
		return "The update isn't usable (%s)" % m.error
	if m.build != build:
		return "The update isn't usable (its numbers don't match)"
	for it: UpdateManifest.Item in m.files:
		if not ids.has(it.asset):
			return "The update isn't complete (%s)" % it.path
	return _prepare(m, ids)


## The newest finished release: {build, assets: {name: id}, digest} (digest of the manifest), or {}.
static func pick_release(releases: Array, required: PackedStringArray) -> Dictionary:
	var best: Dictionary = {}
	for v: Variant in releases:
		if not (v is Dictionary):
			continue
		var r: Dictionary = v
		var n := UpdateConfig.number_from_tag(str(r.get("tag_name", "")))
		if n <= int(best.get("build", 0)) or r.get("draft", false) == true or not (r.get("assets") is Array):
			continue
		var ids: Dictionary = {}
		var digest := ""
		for a: Variant in r["assets"] as Array:
			if a is Dictionary and str((a as Dictionary).get("state", "uploaded")) == "uploaded":
				ids[str((a as Dictionary).get("name", ""))] = int((a as Dictionary).get("id", 0))
				if str((a as Dictionary).get("name", "")) == UpdateManifest.ASSET_NAME and (a as Dictionary).get("digest") is String:
					digest = str((a as Dictionary)["digest"])
		if ids.has(UpdateManifest.ASSET_NAME) and ids.size() > required.size():
			best = {"build": n, "assets": ids, "digest": digest}
	return best


# ------------------------------------------------------------------ GitHub


func _find_releases(out: Array) -> String:
	var url := "%s/repos/%s/releases?per_page=10" % [api, config.repo]
	# The repository is public: first without any sign-in. The others only matter if it is ever hidden again, or when
	# this address has asked too often for now.
	_token = ""
	var open := _api_get(url, "application/vnd.github+json")
	if http.cancelled:
		return "cancelled"
	var busy: bool = open.code == 429 or open.code == 403 and open.headers.get("x-ratelimit-remaining", "1") == "0"
	if not busy and not (open.code in [401, 403, 404]):
		return _read_releases(open, out)
	var looks := access.sources()
	if fixed_token != "":
		looks = [func() -> String: return fixed_token]
	for look: Callable in looks:
		_token = look.call()
		if http.cancelled:
			return "cancelled"
		if _token == "":
			continue
		var r := _api_get(url, "application/vnd.github+json")
		if r.code == 401 or r.code == 404 or (r.code == 403 and r.headers.get("x-ratelimit-remaining", "1") != "0"):
			# This sign-in can't see the repository; perhaps the next one can.
			continue
		return _read_releases(r, out)
	_token = ""
	if busy:
		return "GitHub is busy, it will be tried again later"
	_set_state(State.NEEDS_KEY)
	return ""


func _read_releases(r: UpdateHttp.Reply, out: Array) -> String:
	if r.code == 0:
		return "Couldn't reach GitHub to look for updates"
	if r.code != 200 or r.error != "":
		return "GitHub couldn't say whether there is an update (%s)" % (r.error if r.error != "" else str(r.code))
	var json := JSON.new()
	if json.parse(r.body.get_string_from_utf8()) != OK or not (json.data is Array):
		return "GitHub's answer made no sense"
	out.append_array(json.data as Array)
	return ""


## A request to GitHub's API: the only place the sign-in is ever sent. A renamed repository answers with a
## redirect to its new place in the API (/repos/… or /repositories/…); no other redirect is followed.
func _api_get(url: String, accept: String) -> UpdateHttp.Reply:
	var headers := PackedStringArray(["Accept: " + accept, "X-GitHub-Api-Version: 2022-11-28"])
	if _token != "":
		headers.append("Authorization: Bearer " + _token)
	var r: UpdateHttp.Reply
	for hop in 3:
		if not url.begins_with(api + "/"):
			break
		r = http.get_url(url, headers)
		var to := String(r.headers.get("location", ""))
		if not (r.code in [301, 302, 307, 308]) or not to.begins_with(api + "/repo"):
			break
		url = to
	return r


## The address the file itself can be fetched from. It carries its own short-lived permission, so no sign-in is
## sent there.
func _asset_url(id: int, fresh: bool = false) -> String:
	if _urls.has(id) and not fresh:
		return _urls[id]
	var r := _api_get("%s/repos/%s/releases/assets/%d" % [api, config.repo, id], "application/octet-stream")
	var to := String(r.headers.get("location", ""))
	if not (r.code in [302, 307]) or not allowed_download(to):
		return ""
	_urls[id] = to
	return to


func allowed_download(url: String) -> bool:
	var u := http.split_url(url)
	if u.is_empty():
		return false
	return String(u["host"]).ends_with(RELEASE_HOST_SUFFIX) or (http.allow_loopback and u["host"] == "127.0.0.1")


func _small_asset(id: int, out: PackedByteArray) -> String:
	for attempt in 3:
		var url := _asset_url(id, attempt > 0)
		if url != "":
			var r := http.get_url(url, PackedStringArray(), Callable(), Callable(), UpdateManifest.MAX_BYTES)
			if r.code == 200 and r.error == "":
				out.append_array(r.body)
				return ""
		if not _wait(attempt):
			return "cancelled"
	return "Couldn't download the update's file list"


static func _sha256_bytes(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not b.is_empty():
		h.update(b)
	return h.finish().hex_encode()


# ------------------------------------------------------------------ putting the build together


## The name a file of the release has on this computer.
func installed_name(path: String) -> String:
	if path == config.game_file + ".exe":
		return exe_name
	if path == config.game_file + ".pck":
		return exe_name.get_basename() + ".pck"
	return path


func _prepare(m: UpdateManifest, ids: Dictionary) -> String:
	var root := stage_root()
	var dir := root.path_join("build-%d" % m.build)
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return "Can't write to the game's folder. Move the game to a folder of your own (not Program Files)"
	if not _take_lock():
		return "Another copy of the game is already updating"
	# Leftovers of builds that were overtaken.
	var d := DirAccess.open(root)
	d.include_hidden = true
	for sub: String in d.get_directories():
		if UpdateConfig.number_from_tag(sub) != 0 and sub != dir.get_file():
			UpdateFiles.remove_tree(root.path_join(sub), root)
	var todo: Array[UpdateManifest.Item] = []
	for it: UpdateManifest.Item in m.files:
		if not _already_installed(it):
			todo.append(it)
	var need := SPARE_BYTES
	for it: UpdateManifest.Item in todo:
		need += it.size - mini(it.size, _length(dir.path_join(it.path)))
	var free := d.get_space_left()
	if free > 0 and free < need:
		return "Not enough disk space to update: %d MB more needed" % ceili((need - free) / 1048576.0)
	_lock.lock()
	_state = State.DOWNLOADING
	_build = m.build
	_done = 0
	_total = 0
	_lock.unlock()
	var listed: Array = []
	for it: UpdateManifest.Item in todo:
		var why := _make_file(it, dir.path_join(it.path), int(ids[it.asset]))
		if why != "":
			return why
		listed.append({"path": it.path, "target": installed_name(it.path), "size": it.size, "sha256": it.sha256})
	if listed.is_empty():
		return "The update is the same as this copy"
	if not UpdateFiles.write_json(dir.path_join(READY_FILE), {"build": m.build, "commit": m.commit, "files": listed}):
		return "Couldn't write to the disk"
	_set_state(State.READY)
	return ""


## The .pck holds the build number, so it always differs; no need to read all of it to find out.
func _already_installed(it: UpdateManifest.Item) -> bool:
	if it.path.get_extension().to_lower() == "pck":
		return false
	var mine := install_dir.path_join(installed_name(it.path))
	return _length(mine) == it.size and UpdateFiles.sha256_of(mine) == it.sha256


static func _length(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	return f.get_length() if f else 0


func _make_file(it: UpdateManifest.Item, path: String, asset_id: int) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var resuming := _length(path) == it.size
	if resuming and UpdateFiles.sha256_of(path, _working) == it.sha256:
		return ""
	if not resuming:
		var fresh := FileAccess.open(path, FileAccess.WRITE)
		if fresh == null or fresh.resize(it.size) != OK:
			return "Couldn't write to the disk (is it full?)"
		fresh.close()
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	if f == null:
		return "Couldn't write to the disk"
	var missing := _fill_locally(it, f, resuming)
	if http.cancelled:
		return "cancelled"
	for attempt in 3:
		if missing.is_empty():
			break
		var spans := UpdateManifest.spans(missing)
		var base := int(status()["done"])
		_progress(base, base + UpdateManifest.span_bytes(spans))
		for s: UpdateManifest.Span in spans:
			var why := _download(it, asset_id, f, s.start, s.size)
			if why == "no ranges":
				break
			if why != "":
				return why
		f.flush()
		missing = missing.filter(func(s: UpdateManifest.Segment) -> bool: return UpdateFiles.md5_of(f, s.offset, s.size) != s.md5)
	f.close()
	if UpdateFiles.sha256_of(path, _working) == it.sha256:
		return ""
	if http.cancelled:
		return "cancelled"
	# The pieces don't add up to the release's file: take the whole thing.
	f = FileAccess.open(path, FileAccess.WRITE_READ)
	if f == null or f.resize(it.size) != OK:
		return "Couldn't write to the disk (is it full?)"
	_progress(0, it.size)
	var whole := _download(it, asset_id, f, 0, it.size)
	f.close()
	if whole != "":
		return whole
	if UpdateFiles.sha256_of(path, _working) != it.sha256:
		if not http.cancelled:
			DirAccess.remove_absolute(path)
		return "The download was damaged. It will be tried again next time"
	return ""


## Copies in every piece the installed game already has. Returns the ones it doesn't.
func _fill_locally(it: UpdateManifest.Item, f: FileAccess, resuming: bool) -> Array[UpdateManifest.Segment]:
	var missing: Array[UpdateManifest.Segment] = []
	var mine := install_dir.path_join(installed_name(it.path))
	var old := FileAccess.open(mine, FileAccess.READ) if FileAccess.file_exists(mine) else null
	var known: Dictionary[String, PckTable.Entry] = {}
	var is_pck := it.path.get_extension().to_lower() == "pck"
	if old != null and is_pck:
		known = PckTable.read(mine).by_md5()
	for s: UpdateManifest.Segment in it.segments:
		if not _working():
			break
		if s.md5 == "":
			if resuming:
				var zeros := PackedByteArray()
				zeros.resize(s.size)
				f.seek(s.offset)
				f.store_buffer(zeros)
			continue
		if resuming and UpdateFiles.md5_of(f, s.offset, s.size) == s.md5:
			continue
		if old != null:
			var from := -1
			if is_pck:
				var e: PckTable.Entry = known.get("%s:%d" % [s.md5, s.size])
				from = e.offset if e else -1
			elif s.offset + s.size <= old.get_length():
				from = s.offset
			if from >= 0 and UpdateFiles.copy_piece(old, from, f, s.offset, s.size) == s.md5:
				continue
		missing.append(s)
	f.flush()
	return missing


## Fetches one range of an asset into the same place in `f`, picking up where it was cut off.
func _download(it: UpdateManifest.Item, asset_id: int, f: FileAccess, start: int, size: int) -> String:
	var at := [start]
	var disk_full := [false]
	var no_ranges := [false]
	var whole := start == 0 and size == it.size
	var tries := 0
	var fresh := false
	while at[0] < start + size:
		if not _working():
			return "cancelled"
		var before: int = at[0]
		var url := _asset_url(asset_id, fresh)
		var code := 0
		if url != "":
			var ranged := not whole or before > 0
			var headers := PackedStringArray(["Range: bytes=%d-%d" % [before, start + size - 1]]) if ranged else PackedStringArray()
			f.seek(before)
			var accept := func(r: UpdateHttp.Reply) -> bool:
				if not ranged:
					return r.code == 200
				if r.code == 206:
					return String(r.headers.get("content-range", "")) == "bytes %d-%d/%d" % [before, start + size - 1, it.size]
				if r.code == 200 and whole:
					at[0] = 0
					f.seek(0)
					return true
				no_ranges[0] = r.code == 200
				return false
			var sink := func(chunk: PackedByteArray) -> bool:
				if not _working() or at[0] + chunk.size() > start + size:
					return false
				if not f.store_buffer(chunk):
					disk_full[0] = true
					return false
				at[0] += chunk.size()
				_add_done(chunk.size())
				return true
			code = http.get_url(url, headers, sink, accept).code
		if disk_full[0]:
			return "Couldn't write to the disk (is it full?)"
		if no_ranges[0]:
			return "no ranges"
		if at[0] >= start + size:
			break
		fresh = url == "" or code >= 400
		if at[0] > before or _was_paused:
			tries = 0
			_was_paused = false
		else:
			tries += 1
		if tries >= MAX_TRIES:
			return "The download was cut off. It carries on where it stopped next time"
		if not _wait(tries):
			return "cancelled"
	return ""


func _add_done(n: int) -> void:
	_lock.lock()
	_done += n
	_lock.unlock()


## Waits out a running match. False = stop.
func _working() -> bool:
	while paused and not http.cancelled:
		_was_paused = true
		_touch_lock()
		OS.delay_msec(50)
	_touch_lock()
	return not http.cancelled


func _wait(attempt: int) -> bool:
	var until := Time.get_ticks_msec() + 500 * (1 << mini(attempt, 4))
	while Time.get_ticks_msec() < until and not http.cancelled:
		OS.delay_msec(20)
	return not http.cancelled


# ------------------------------------------------------------------ one copy at a time


func _lock_path() -> String:
	return stage_root().path_join("lock.json")


func _take_lock() -> bool:
	var other := UpdateFiles.read_json(_lock_path())
	if not other.is_empty() and absf(Time.get_unix_time_from_system() - float(other.get("time", 0.0))) < LOCK_STALE_SECONDS:
		return false
	_lock_id = "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_lock_at = 0.0
	_touch_lock()
	return true


func _touch_lock() -> void:
	var now := Time.get_unix_time_from_system()
	if _lock_id != "" and now - _lock_at > 5.0:
		_lock_at = now
		UpdateFiles.write_json(_lock_path(), {"id": _lock_id, "time": now})


func _unlock() -> void:
	if _lock_id != "":
		_lock_id = ""
		DirAccess.remove_absolute(_lock_path())
