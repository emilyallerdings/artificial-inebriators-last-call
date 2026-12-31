extends Node
## Every sound. Clips are found by event name in assets/audio/index.json; a missing one is silent.

const INDEX := "res://assets/audio/index.json"

var index := {}
var tune := "" ## The song that is on: its file below assets/audio.
var _last := {}
var _music: AudioStreamPlayer
var _music_event := ""
var _voices := {}
var _sought := -9999 ## When keep_time last had to jump.
var _over := 0 ## How many songs of somebody's own are playing over the music.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(INDEX):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if data is Dictionary:
			index = data
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)


# --- Unpacked sounds -------------------------------------------------------------------------------------------------

## Starting an .ogg takes half a millisecond each time, because its decoder is set up anew; a fight starts dozens a second. So short ones
## are unpacked once, on the side, and played as plain samples from then on. Until that is done the packed one is heard: it is the same.
const SHORT := 8.0 ## Seconds. Longer ones start too rarely to be worth the memory.

var _plain := {} ## Path of a recording: the same as an AudioStreamWAV, or null while it is being unpacked.
var _jobs: Array[int] = []
var _closing := false


## What to play in place of a recording.
func plain(s: AudioStream) -> AudioStream:
	if not s is AudioStreamOggVorbis or s.loop or s.resource_path == "":
		return s
	if _plain.has(s.resource_path):
		return _plain[s.resource_path] if _plain[s.resource_path] else s
	if s.get_length() <= SHORT:
		_unpack([s.resource_path])
	return s


## Before a match: everything these fighters say and do, so that nothing is left to unpack once they fight.
func prepare(who: Array) -> void:
	var paths: Array[String] = []
	for event: String in index:
		var bits := event.split("/")
		if bits[0] == "common" or (bits[0] in ["sfx", "voice"] and bits.size() > 1 and bits[1] in who):
			var entry: Variant = index[event]
			for f: Variant in (entry.files if entry is Dictionary else entry):
				var path: String = f.file if f is Dictionary else f
				paths.append(path if path.begins_with("res://") else "res://assets/audio/" + path)
	_unpack(paths)


## After a match: the next one may be between others.
func forget() -> void:
	_plain.clear()


func _unpack(paths: Array[String]) -> void:
	var todo: Array[String] = []
	for p in paths:
		if p.ends_with(".ogg") and not _plain.has(p) and not p in todo:
			todo.append(p)
	if todo.is_empty() or DisplayServer.get_name() == "headless": # The checks read which file is heard off the player.
		return
	for p in todo:
		_plain[p] = null
	var rate := int(AudioServer.get_mix_rate())
	_jobs.append(WorkerThreadPool.add_group_task(func(i: int) -> void:
		if _closing or not ResourceLoader.exists(todo[i]):
			return
		var s := load(todo[i]) as AudioStreamOggVorbis
		if s and s.get_length() <= SHORT:
			_unpacked.call_deferred(todo[i], s, _samples(s, rate)), todo.size(), -1, false, "Unpacking sounds"))


func _unpacked(path: String, s: AudioStream, w: AudioStreamWAV) -> void:
	if _plain.has(path):
		_plain[path] = w
		Keep.keep(path, s)


static func _samples(s: AudioStream, rate: int) -> AudioStreamWAV:
	var from := s.instantiate_playback()
	from.start()
	var most := ceili(s.get_length() * rate)
	var all := from.mix_audio(1.0, most)
	var both := false
	for i in range(0, all.size(), 5):
		if all[i].x != all[i].y:
			both = true
			break
	var out := PackedByteArray()
	out.resize(all.size() * (4 if both else 2))
	var at := 0
	for v in all:
		out.encode_s16(at, int(clampf(v.x, -1.0, 1.0) * 32767.0))
		at += 2
		if both:
			out.encode_s16(at, int(clampf(v.y, -1.0, 1.0) * 32767.0))
			at += 2
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = both
	w.data = out
	return w


func _process(_dt: float) -> void:
	for i in range(_jobs.size() - 1, -1, -1):
		if WorkerThreadPool.is_group_task_completed(_jobs[i]):
			WorkerThreadPool.wait_for_group_task_completion(_jobs[i])
			_jobs.remove_at(i)


func _exit_tree() -> void:
	_closing = true
	for j in _jobs:
		WorkerThreadPool.wait_for_group_task_completion(j)


# --- Playing ---------------------------------------------------------------------------------------------------------

func has(event: String) -> bool:
	return index.has(event)


## Picks a clip, never the same one twice in a row.
func clip(event: String) -> AudioStream:
	if not index.has(event):
		return null
	var entry: Variant = index[event]
	var files: Array = entry.files if entry is Dictionary else entry
	if files.is_empty():
		return null
	var i := randi() % files.size()
	if files.size() > 1 and i == _last.get(event, -1):
		i = (i + 1) % files.size()
	_last[event] = i
	var f: Variant = files[i]
	var path: String = f.file if f is Dictionary else f
	if not path.begins_with("res://"):
		path = "res://assets/audio/" + path
	return Keep.file(path) if ResourceLoader.exists(path) else null


## Which part of the clip that was picked last is to be heard, for a recording that is kept whole: {"from": , "secs": } or nothing.
func _part(event: String) -> Dictionary:
	var entry: Variant = index[event]
	var f: Variant = (entry.files if entry is Dictionary else entry)[_last[event]]
	return f if f is Dictionary else {}


## In the world. Names without a folder are shared sounds: "punch" is "common/punch".
func at(event: String, where: Vector3, db := 0.0, pitch := 1.0, bus := &"Sfx") -> void:
	event = event if "/" in event else "common/" + event
	var s := clip(event)
	var arena := Arena.current
	if s == null or arena == null:
		return
	var part := _part(event)
	var p := AudioStreamPlayer3D.new()
	p.stream = plain(s)
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch * (1.0 if part.has("from") else randf_range(0.95, 1.06)) # Those are to sound as they were recorded.
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.attenuation_filter_cutoff_hz = 20500.0
	arena.add_child(p)
	p.global_position = where
	p.play(part.get("from", 0.0))
	p.finished.connect(p.queue_free)
	if part.get("secs", 0.0) > 0.0:
		var t := p.create_tween()
		t.tween_interval(part.secs)
		t.tween_property(p, "volume_db", -40.0, 0.12)
		t.tween_callback(p.queue_free)


func ui(event: String, db := 0.0, bus := &"Ui") -> void:
	var s := clip(event if "/" in event else "common/" + event)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = plain(s)
	p.bus = &"Voice" if event.begins_with("announcer/") else bus
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## How many recordings there are of an event.
func count(event: String) -> int:
	if not index.has(event):
		return 0
	var entry: Variant = index[event]
	return (entry.files if entry is Dictionary else entry).size()


## One certain recording of an event, in the menus. The player is given back so that it can be cut short.
func line(event: String, which: int, db := 0.0) -> AudioStreamPlayer:
	if not index.has(event):
		return null
	var entry: Variant = index[event]
	var files: Array = entry.files if entry is Dictionary else entry
	if which >= files.size():
		return null
	var f: Variant = files[which]
	var path: String = f.file if f is Dictionary else f
	if not path.begins_with("res://"):
		path = "res://assets/audio/" + path
	if not ResourceLoader.exists(path):
		return null
	var p := AudioStreamPlayer.new()
	p.stream = Keep.file(path)
	p.bus = &"Voice"
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## A fighter's recorded line. One at a time per fighter, so nobody talks over themselves.
func voice(who: Node3D, id: String, event: String) -> AudioStreamPlayer3D:
	var s := clip("voice/%s/%s" % [id, event])
	if s == null:
		return null
	var old: Variant = _voices.get(who)
	if is_instance_valid(old):
		old.queue_free()
	var p := AudioStreamPlayer3D.new()
	p.stream = plain(s)
	p.bus = &"Voice"
	p.unit_size = 18.0
	p.max_distance = 110.0
	if who is Fighter: # The cap too: up close Godot turns every sound up as far as that.
		p.volume_db = (who as Fighter).def.voice_db
		p.max_db += p.volume_db
	who.add_child(p)
	p.position.y = 1.5
	p.play()
	p.finished.connect(p.queue_free)
	_voices[who] = p
	return p


## The match music steps back while somebody has a song of their own (true), and returns (false).
func step_back(on: bool) -> void:
	_over = maxi(_over + (1 if on else -1), 0)
	_music.create_tween().tween_property(_music, "volume_db", -20.0 if _over > 0 else 0.0, 0.6)


## Whether a fighter is in the middle of a line.
func talking(who: Node3D) -> bool:
	return is_instance_valid(_voices.get(who))


## Keeps a song at the place where a map wants it, for one that drops when the map does. Small slips are caught up unheard,
## larger ones than `jump` seconds at once.
func keep_time(event: String, at: float, jump := 0.3) -> void:
	if event != _music_event or not _music.playing or Engine.time_scale != 1.0:
		return
	var secs := _music.stream.get_length()
	var heard := _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var off := fposmod(at - heard + secs * 0.5, secs) - secs * 0.5
	var now := Time.get_ticks_msec()
	if absf(off) > jump and now > _sought + 4000: # Not over and over on a machine that cannot keep up.
		_sought = now
		_music.pitch_scale = 1.0
		_music.seek(fposmod(at + AudioServer.get_output_latency(), secs))
	else:
		_music.pitch_scale = 1.0 + (clampf(off * 0.1, -0.008, 0.008) if absf(off) > 0.025 else 0.0)


func music(event: String, fade := 0.6) -> void:
	if event == _music_event:
		return
	var s := clip("music/" + event)
	if s == null and event != "":
		return
	_music_event = event
	if s and "loop" in s:
		s.set("loop", true)
	tune = s.resource_path.trim_prefix("res://assets/audio/") if s else ""
	_change(s, fade)


## One certain song from the list in Tunes, instead of what is on. The next music() replaces it.
## from: how many seconds of it are over already, for whoever gets to hear of it late.
func play_tune(file: String, from := 0.0, fade := 0.4) -> void:
	var path := "res://assets/audio/" + file
	if file == tune or not ResourceLoader.exists(path):
		return
	var s := (Keep.file(path) as AudioStream).duplicate() as AudioStream # Its own: ultimates play the same recordings, and those must not start to loop.
	if "loop" in s:
		s.set("loop", true)
	_music_event = file
	_sought = -9999
	tune = file
	_change(s, fade)
	if from > 0.0:
		_music.seek(fposmod(from + AudioServer.get_output_latency(), s.get_length()))
	if _over > 0:
		_music.volume_db = -20.0 # Somebody has a song of their own just now, see step_back.


func _change(s: AudioStream, fade: float) -> void:
	var old := _music
	create_tween().tween_property(old, "volume_db", -50.0, fade).finished.connect(old.queue_free)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	if s:
		_music.stream = s
		_music.play()
