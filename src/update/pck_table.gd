class_name PckTable
extends RefCounted
## The list of files inside a Godot .pck: where each one's bytes are and their MD5. Lets the updater
## take unchanged files out of the copy a player already has instead of downloading them again.

const MAGIC := 0x43504447
const FLAG_ENCRYPTED_DIR := 1
const FLAG_RELATIVE := 2
const MAX_ENTRIES := 200000


class Entry:
	extends RefCounted
	var path: String = ""
	## From the start of the .pck file.
	var offset: int = 0
	var size: int = 0
	var md5: String = ""


var error: String = ""
var format: int = 0
var file_size: int = 0
var entries: Array[Entry] = []


## Reads the table. Check `error` ("" = fine): a file that isn't a plain .pck is refused, never guessed at.
static func read(path: String) -> PckTable:
	var t := PckTable.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		t.error = "can't open %s" % path.get_file()
		return t
	t._parse(f)
	if t.error != "":
		t.entries.clear()
	return t


func _parse(f: FileAccess) -> void:
	file_size = f.get_length()
	if file_size < 100 or f.get_32() != MAGIC:
		error = "not a .pck"
		return
	format = f.get_32()
	f.seek(f.get_position() + 12)
	if format < 2 or format > 4:
		error = "unknown .pck format %d" % format
		return
	var flags := f.get_32()
	var base := f.get_64()
	if flags & FLAG_ENCRYPTED_DIR:
		error = "encrypted .pck"
		return
	var table := f.get_64() if format >= 3 else f.get_position() + 64
	if table < 0 or table + 4 > file_size:
		error = "damaged .pck table"
		return
	f.seek(table)
	var count := f.get_32()
	if count == 0 or count > MAX_ENTRIES:
		error = "damaged .pck table"
		return
	for i in count:
		var length := f.get_32()
		if length > 4096 or f.get_position() + length + 36 > file_size:
			error = "damaged .pck table"
			return
		var e := Entry.new()
		e.path = f.get_buffer(length).get_string_from_utf8()
		e.offset = f.get_64()
		if format >= 3 or flags & FLAG_RELATIVE:
			e.offset += base
		e.size = f.get_64()
		e.md5 = f.get_buffer(16).hex_encode()
		f.get_32()
		if e.offset < 0 or e.size < 0 or e.offset + e.size > file_size:
			error = "damaged .pck table"
			return
		entries.append(e)


## md5 -> entry, for finding a piece by its content.
func by_md5() -> Dictionary[String, Entry]:
	var out: Dictionary[String, Entry] = {}
	for e: Entry in entries:
		if e.size > 0:
			out["%s:%d" % [e.md5, e.size]] = e
	return out
