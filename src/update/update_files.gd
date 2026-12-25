class_name UpdateFiles
extends RefCounted
## Small file helpers for the updater: hashing part of a file, copying a piece, reading and writing JSON.

const BLOCK := 1024 * 1024


static func md5_of(f: FileAccess, offset: int, size: int) -> String:
	return _hash(f, offset, size, HashingContext.HASH_MD5)


static func sha256_of(path: String, keep_going: Callable = Callable()) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return _hash(f, 0, f.get_length(), HashingContext.HASH_SHA256, keep_going) if f else ""


static func _hash(f: FileAccess, offset: int, size: int, type: HashingContext.HashType, keep_going: Callable = Callable()) -> String:
	var h := HashingContext.new()
	h.start(type)
	f.seek(offset)
	var left := size
	while left > 0:
		if keep_going.is_valid() and not keep_going.call():
			return ""
		var b := f.get_buffer(mini(left, BLOCK))
		if b.is_empty():
			return ""
		h.update(b)
		left -= b.size()
	return h.finish().hex_encode()


## Copies `size` bytes and returns their MD5 ("" when the disk refused, e.g. full).
static func copy_piece(from: FileAccess, from_offset: int, to: FileAccess, to_offset: int, size: int) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	from.seek(from_offset)
	to.seek(to_offset)
	var left := size
	while left > 0:
		var b := from.get_buffer(mini(left, BLOCK))
		if b.is_empty() or not to.store_buffer(b):
			return ""
		h.update(b)
		left -= b.size()
	return h.finish().hex_encode()


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return {}
	return json.data


## Written beside and renamed over, so a crash never leaves half a file.
static func write_json(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.close()
	return ok and DirAccess.rename_absolute(path + ".new", path) == OK


## Deletes a folder of the updater's own making. `path` must be inside `root`.
static func remove_tree(path: String, root: String) -> void:
	if path.contains("..") or not path.begins_with(root) or path.length() <= root.length() + 1:
		return
	var d := DirAccess.open(path)
	if d == null or d.is_link(path):
		return
	d.include_hidden = true
	for sub: String in d.get_directories():
		if not d.is_link(sub):
			remove_tree(path.path_join(sub), root)
	for file: String in d.get_files():
		d.remove(file)
	DirAccess.remove_absolute(path)
