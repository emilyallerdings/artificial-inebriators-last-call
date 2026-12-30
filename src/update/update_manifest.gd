class_name UpdateManifest
extends RefCounted
## manifest.json of a release: which files the build consists of, their hashes, and the pieces ("segments")
## each one is made of. Everything in it is checked before use: names can't leave the game's folder.

const FORMAT := 1
const GAME := "last_call"
const ASSET_NAME := "manifest.json"
const MAX_BYTES := 16 * 1024 * 1024
const MAX_FILE_SIZE := 4 * 1024 * 1024 * 1024
const EXTENSIONS: Array[String] = ["exe", "pck", "dll"]
## Names Windows keeps for devices.
const RESERVED: Array[String] = ["con", "prn", "aux", "nul", "com1", "com2", "com3", "com4", "lpt1", "lpt2", "lpt3"]


## A run of bytes in a file. `md5` is empty for a run of zeros (padding).
class Segment:
	extends RefCounted
	var offset: int = 0
	var size: int = 0
	var md5: String = ""


class Item:
	extends RefCounted
	var path: String = ""
	var asset: String = ""
	var size: int = 0
	var sha256: String = ""
	var segments: Array[Segment] = []


## A range of a file to download.
class Span:
	extends RefCounted
	var start: int = 0
	var size: int = 0

	func end() -> int:
		return start + size


var error: String = ""
var build: int = 0
var commit: String = ""
var files: Array[Item] = []


static func parse(text: String, required: PackedStringArray = []) -> UpdateManifest:
	var m := UpdateManifest.new()
	m.error = m._parse(text, required)
	if m.error != "":
		m.files.clear()
	return m


func total_size() -> int:
	var n := 0
	for it: Item in files:
		n += it.size
	return n


func _parse(text: String, required: PackedStringArray) -> String:
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return "not JSON"
	var d: Dictionary = json.data
	if _int(d.get("format")) != FORMAT:
		return "made for another updater (format %s)" % str(d.get("format"))
	if str(d.get("game")) != GAME:
		return "for another game"
	build = _int(d.get("build"))
	if build <= 0:
		return "no build number"
	commit = str(d.get("commit", "")).left(40)
	if not (d.get("files") is Array):
		return "no files"
	var seen: Dictionary[String, bool] = {}
	for v: Variant in d["files"] as Array:
		if not (v is Dictionary):
			return "bad file entry"
		var it := Item.new()
		var why := _parse_item(v as Dictionary, it)
		if why != "":
			return why
		if seen.has(it.path.to_lower()):
			return "%s is listed twice" % it.path
		seen[it.path.to_lower()] = true
		files.append(it)
	for need: String in required:
		if not seen.has(need.to_lower()):
			return "%s is missing" % need
	return ""


func _parse_item(d: Dictionary, it: Item) -> String:
	it.path = str(d.get("path", ""))
	if not safe_path(it.path):
		return "unsafe file name"
	it.asset = str(d.get("asset", ""))
	if not _plain_name(it.asset):
		return "unsafe asset name"
	it.size = _int(d.get("size"))
	if it.size <= 0 or it.size > MAX_FILE_SIZE:
		return "%s has a bad size" % it.path
	it.sha256 = str(d.get("sha256", "")).to_lower()
	if it.sha256.length() != 64 or not it.sha256.is_valid_hex_number():
		return "%s has no hash" % it.path
	if not (d.get("segments") is Array):
		return "%s has no segments" % it.path
	var at := 0
	for v: Variant in d["segments"] as Array:
		var s := Segment.new()
		s.offset = at
		if v is Array and (v as Array).size() == 2:
			s.size = _int((v as Array)[0])
			s.md5 = str((v as Array)[1])
			if s.md5.length() != 32 or not s.md5.is_valid_hex_number():
				return "%s has a bad segment" % it.path
		else:
			s.size = _int(v)
		if s.size <= 0:
			return "%s has a bad segment" % it.path
		at += s.size
		it.segments.append(s)
	return "" if at == it.size else "%s has segments that don't add up" % it.path


## True for "game.exe" or "sub/library.dll": plain names, at most one folder down, only file types a build
## consists of.
static func safe_path(path: String) -> bool:
	var parts := path.split("/")
	if parts.size() > 2:
		return false
	for p: String in parts:
		if not _plain_name(p):
			return false
	return EXTENSIONS.has(path.get_extension().to_lower())


static func _plain_name(n: String) -> bool:
	if n.is_empty() or n.length() > 100 or n.begins_with(".") or n.begins_with(" ") or n.ends_with(".") or n.ends_with(" "):
		return false
	for i in n.length():
		var c := n[i]
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "." or c == "_" or c == "-" or c == " "):
			return false
	return not n.contains("..") and not RESERVED.has(n.get_slice(".", 0).to_lower())


static func _int(v: Variant) -> int:
	return int(v) if v is int or v is float else 0


# ------------------------------------------------------------------ what to ask the server for


## Joins missing segments into as few requests as makes sense: pieces closer together than `gap` are fetched as
## one (the bytes in between are cheaper than another request). The gap grows until there are at most
## `max_requests`.
static func spans(missing: Array[Segment], gap: int = 128 * 1024, max_requests: int = 160) -> Array[Span]:
	var out: Array[Span] = []
	while true:
		out.clear()
		for s: Segment in missing:
			var last: Span = out.back() if not out.is_empty() else null
			if last != null and s.offset - last.end() <= gap:
				last.size = maxi(last.end(), s.offset + s.size) - last.start
			else:
				var n := Span.new()
				n.start = s.offset
				n.size = s.size
				out.append(n)
		if out.size() <= max_requests:
			break
		gap *= 2
	return out


static func span_bytes(list: Array[Span]) -> int:
	var n := 0
	for s: Span in list:
		n += s.size
	return n


# ------------------------------------------------------------------ making one (tools/release/make_manifest.gd)


## Segments for a file, as they go into the JSON: a .pck is cut along the files inside it, anything else into
## 4 MB pieces.
static func segments_for(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var cuts: Array[Vector2i] = []
	if path.get_extension().to_lower() == "pck":
		var t := PckTable.read(path)
		if t.error != "":
			push_error("%s: %s" % [path, t.error])
			return []
		for e: PckTable.Entry in t.entries:
			if e.size > 0:
				cuts.append(Vector2i(e.offset, e.size))
		cuts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	else:
		var p := 0
		while p < f.get_length():
			cuts.append(Vector2i(p, mini(4 * 1024 * 1024, f.get_length() - p)))
			p += 4 * 1024 * 1024
	var out: Array = []
	var at := 0
	for c: Vector2i in cuts:
		if c.x < at:
			continue  # Two names for the same bytes.
		_add_gap(f, at, c.x - at, out)
		out.append([c.y, UpdateFiles.md5_of(f, c.x, c.y)])
		at = c.x + c.y
	_add_gap(f, at, f.get_length() - at, out)
	return out


static func _add_gap(f: FileAccess, at: int, size: int, out: Array) -> void:
	if size <= 0:
		return
	if size < 4096:
		f.seek(at)
		if f.get_buffer(size).count(0) == size:
			out.append(size)
			return
	out.append([size, UpdateFiles.md5_of(f, at, size)])
