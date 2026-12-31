extends Node
## One machine of an online match played by bots. tools/check/net.sh starts several of these on this PC and says what differs.
##   --net --host | --join=127.0.0.1    --local (this PC only)   --port=N   --id=name   --out=folder
##   --people=N on this machine   --machines=N to wait for (host)   --bots=N (host)   --time=seconds   --map=id
##   --lag=ms --loss=percent   a bad line between this machine and the host
##   --leave=N   this machine is gone after N seconds of fighting    --slow=N   takes N seconds longer to load
##   --child   on Gorilla World: this machine's fighter hits the child 3 s after he has come
##   --song   chooses songs at the jukebox, at 4 and 6 s one after the other and at 9 s all at once, and prints when each song began for whoever listens here
##   --rude   sends nonsense and speaks for other people's fighters; nobody fights in this one

var a: Dictionary
var menus: Menus
var log_ := {"id": "", "samples": [], "kos": [], "results": [], "final": {}, "closed": "", "loot": []}
var _second := -1
var _kid_there := 0
var _line: BadLine


func _ready() -> void:
	a = Game.args
	log_.id = a.get("id", "x")
	menus = Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	Net.match_ready.connect(_bots_play)
	Net.entered.connect(func() -> void: print("AT THE TABLE"))
	Net.closed.connect(func(t: String) -> void:
		print("CLOSED ", t)
		log_.closed = t
		_write()
		await get_tree().create_timer(1.0).timeout
		print("SCREEN ", menus.top().get_script().get_global_name(), ", arena gone: ", menus.arena == null)
		get_tree().quit())
	Net.said.connect(func(t: String) -> void: print("SAID ", t))
	Net.match_starting.connect(func() -> void: _second = -1)
	await get_tree().create_timer(1.0).timeout
	Net.my_devices.assign(range(int(a.get("people", "1"))))
	if a.has("host"):
		await _host()
	else:
		await get_tree().create_timer(float(a.get("wait", "0.5"))).timeout
		var port := int(a.get("port", Net.PORT))
		if a.has("lag") or a.has("loss"):
			_line = BadLine.new(port, float(a.get("lag", "0")), float(a.get("loss", "0")))
			port = _line.port
		Net.join_address("%s:%d" % [a.join, port])


func _host() -> void:
	Net.open_lan()
	Net.clear_table()
	for d in Net.my_devices:
		Net.sit(d)
	while Net.machines() < int(a.get("machines", "2")):
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	for i in int(a.get("bots", "0")):
		for s in Net.PLACES:
			if Net.seats[s].kind == Game.Kind.EMPTY:
				Net.add_bot(s)
				break
	var cast: PackedStringArray = str(a.get("fighters", "jotaro,harambe,holler,kernel")).split(",")
	for s in Net.PLACES:
		Net.seats[s].fighter = cast[s % cast.size()]
		Net.seats[s].kit = int(a.get("kit", 0))
	Net.set_rule("minutes", float(a.get("time", "30")) / 60.0)
	Net.set_rule("map", a.get("map", "last_call"))
	Net.set_rule("mode", int(a.get("mode", "0")))
	Net.set_rule("cutscene", not a.has("live"))
	print("TABLE ", _table())
	Net.start_match()
	if not Net.playing:
		print("PROBLEM ", Net.problem())


func _table() -> Array:
	var out := []
	for s in Net.seats:
		if s.kind != Game.Kind.EMPTY:
			out.append("%s %s" % ["bot" if s.kind == Game.Kind.BOT else "person", s.name])
	return out


func _bots_play() -> void:
	var arena := menus.arena
	print("ARENA ", arena.get_path())
	for f in arena.fighters:
		if f.pad:
			f.pad = null
			if not a.has("rude") and not a.has("idle"):
				f.bot = Bot.new(f, 1)
	arena.knocked_out.connect(func(v: Fighter, by: Fighter, how: String) -> void: log_.kos.append([v.seat, by.seat if by else -1, how]))
	if arena.loot: # Who took what out of the chests and shops.
		arena.loot.got.connect(func(f: Fighter, item: String) -> void: log_.loot.append([f.seat, item]))
	arena.stolen.connect(func(t: Fighter, r: Fighter, v: Fighter) -> void: print("STOLEN by %d from %d: %d, who has %d%% now, played here: %s" % [t.seat, r.seat, v.seat, r.ult, r.is_local]))
	if a.has("steal"): # The host says so, whoever is on the other machine is robbed.
		get_tree().create_timer(9.0).timeout.connect(func() -> void:
			var far := arena.fighters.filter(func(f: Fighter) -> bool: return not f.is_local)
			arena.steal.rpc(0, far[0].seat, 1))
	arena.finished.connect(_done)


func _exit_tree() -> void:
	if _line:
		_line.stop()


func _physics_process(_dt: float) -> void:
	var arena := menus.arena if menus else null
	if arena == null or not arena.running():
		return
	var s := int(arena.clock * 2.0)
	if s == _second:
		return
	_second = s
	var kid := arena.bystander
	if kid and kid.here:
		_kid_there += 1
		print("CHILD at %d s: %.1v, wrath %s %s" % [s / 2, kid.global_position, kid.wrath.on, kid.wrath._foot])
		if a.has("child") and _kid_there == 6:
			for f in arena.fighters:
				if f.is_local and f.alive():
					print("HITS THE CHILD: seat %d, last hurt by %d" % [f.seat, f.last_hit_by])
					arena.report_hit(f, kid, {"dmg": 1.0, "knock": 1.0}, Vector3.FORWARD)
					break
	log_.samples.append([s, arena.fighters.map(func(f: Fighter) -> Array:
		return [snappedf(f.global_position.x, 0.01), snappedf(f.global_position.y, 0.01), snappedf(f.global_position.z, 0.01), snappedf(f.health, 0.01), f.state])])
	if a.has("leave") and arena.clock > float(a.leave):
		print("LEAVES")
		get_tree().quit()
	if a.has("song"):
		_song(arena, s)
	if a.has("rude") and s % 2 == 0:
		_be_rude(arena)


func _song(arena: Arena, s: int) -> void:
	var mine := 0
	while not arena.fighters[mine].is_local or Game.seats[mine].kind != Game.Kind.HUMAN:
		mine += 1
	var all := Tunes.all()
	if s == (8 if a.has("host") else 12) or s == 18:
		arena.choose_tune(arena.fighters[mine], all[(5 + mine * 3 + s) % all.size()].file)
	var m := Sfx._music
	if arena.tune != "" and Sfx.tune == arena.tune and m.playing:
		var heard := m.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		# Everybody here is on the same PC, so its clock tells who is early.
		print("SONG %d %s %.4f %.4f" % [s, Sfx.tune, fposmod(Time.get_unix_time_from_system(), 86400.0) - heard, m.stream.get_length()])


func _be_rude(arena: Arena) -> void:
	arena._fell.rpc_id(1, 0)
	arena._splat.rpc_id(1, 0, Vector3.ZERO, Vector3.UP, 99.0)
	arena._splat.rpc_id(1, 77, Vector3.ZERO, Vector3.UP, 99.0)
	arena._ask_drink.rpc_id(1, 0)
	arena._ask_tune.rpc_id(1, 0, "music/menu_1.ogg")
	arena.play_tune.rpc_id(1, 0, "music/menu_1.ogg", 0.0)
	arena.cast_move.rpc_id(1, 0, 1, 0, Vector3.ZERO, 0.0, 0.0, 1, 5)
	arena.cast_move.rpc_id(1, -4, 9, -1, Vector3(NAN, 0, 0), NAN, 0.0, 99, 5)
	arena.show_dodge.rpc_id(1, 55, Vector3(INF, 0, 0))
	arena.throw_prop.rpc_id(1, -1, 0, Vector3.UP)
	arena.states.rpc_id(1, PackedByteArray([1, 2, 3]))
	var fake := arena.fighters[0].pack()
	fake.encode_float(2, 900.0)
	arena.states.rpc_id(1, fake)
	for h: Dictionary in [{}, {"a": 0, "v": 1, "d": 50.0, "k": Vector3.UP, "st": 1.0}, {"a": 1, "v": 0, "d": NAN, "k": Vector3.UP, "st": 1.0},
			{"a": 1, "v": 0, "d": 5.0, "k": Vector3(NAN, 0, 0), "st": 1.0}, {"a": "x", "v": [], "d": 5.0, "k": 3, "st": 1.0}, {"a": 1, "v": 42, "d": 5.0, "k": Vector3.UP, "st": 1.0}]:
		arena._ask_hit.rpc_id(1, h)
	Net._ask.rpc_id(1, "fighter", 0, "nobody", "x")
	Net._ask.rpc_id(1, "stand", 99, null, "x")
	Net._ask.rpc_id(1, "sit", "a", {}, "x")


func _done(results: Array) -> void:
	log_.results = results.map(func(r: Dictionary) -> Array: return [r.seat, r.score, r.falls, snappedf(r.damage, 0.1)])
	await get_tree().create_timer(1.5).timeout
	var arena := menus.arena
	log_.final = {"health": arena.fighters.map(func(f: Fighter) -> float: return snappedf(f.health, 0.01)), "scores": arena.scores, "falls": arena.falls, "lives": arena.lives,
		"fighters": arena.fighters.map(func(f: Fighter) -> String: return f.def.id + str(f.mem.get("who", "")))}
	_write()
	print("KNOCKOUTS ", log_.kos)
	print("DONE ", log_.id)
	if a.has("host"):
		await get_tree().create_timer(2.0).timeout
		_compare()
		if a.has("again"):
			Net.end_match()
			await get_tree().create_timer(3.0).timeout
			print("TABLE AFTER ", _table())
		get_tree().quit()
	else:
		await get_tree().create_timer(12.0).timeout
		get_tree().quit()


func _write() -> void:
	var f := FileAccess.open("%s/%s.json" % [a.get("out", "user://"), log_.id], FileAccess.WRITE)
	f.store_string(JSON.stringify(log_))
	f.close()


func _compare() -> void:
	print("FINAL ", JSON.stringify(log_.final))
	for file in DirAccess.get_files_at(a.out):
		if not file.ends_with(".json") or file == log_.id + ".json":
			continue
		var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [a.out, file]))
		if o.results.is_empty():
			print("COMPARE %s: left early (%s)" % [o.id, o.closed])
			continue
		var mine: Dictionary = JSON.parse_string(JSON.stringify(log_))
		var theirs := {}
		for s: Array in o.samples:
			theirs[int(s[0])] = s[1]
		var far: Array[float] = []
		var health_off := 0
		var state_off := 0
		var n := 0
		for s: Array in mine.samples:
			if not theirs.has(int(s[0])):
				continue
			for i: int in s[1].size():
				var p: Array = s[1][i]
				var q: Array = theirs[int(s[0])][i]
				n += 1
				if int(p[4]) != Fighter.S.DEAD and int(q[4]) != Fighter.S.DEAD:
					far.append(Vector3(p[0], p[1], p[2]).distance_to(Vector3(q[0], q[1], q[2])))
				health_off += int(absf(p[3] - q[3]) > 0.1)
				state_off += int(p[4] != q[4])
		far.sort()
		print("COMPARE %s with %s: results %s, final %s, knockouts %s (%d)" % [log_.id, o.id, _same(mine.results, o.results), _same(mine.final, o.final), _same(mine.kos, o.kos), mine.kos.size()])
		if not mine.loot.is_empty() or not o.loot.is_empty():
			print("  items taken %s (%d)" % [_same(mine.loot, o.loot), mine.loot.size()])
		if not far.is_empty():
			print("  positions apart: half under %.2f m, 90%% under %.2f m, worst %.2f m; at the same moment health differs %d of %d, state %d" % [far[far.size() / 2], far[far.size() * 9 / 10], far.back(), health_off, n, state_off])
		if mine.final != o.final:
			print("  ", mine.final, "\n  ", o.final)


func _same(x: Variant, y: Variant) -> String:
	return "SAME" if x == y else "DIFFERENT"


## A bad connection: everything between this machine and the host arrives late, and some of it never.
class BadLine:
	extends RefCounted

	var port := 0
	var _in := PacketPeerUDP.new()
	var _out := PacketPeerUDP.new()
	var _thread := Thread.new()
	var _lag := 0.0
	var _loss := 0.0
	var _stop := false

	func _init(to: int, lag: float, loss: float) -> void:
		_lag = lag
		_loss = loss / 100.0
		port = 30000 + randi() % 9000
		_in.bind(port, "127.0.0.1")
		_out.connect_to_host("127.0.0.1", to)
		_thread.start(_run)

	func stop() -> void:
		_stop = true
		_thread.wait_to_finish()

	func _run() -> void:
		var late := []
		while not _stop:
			var now := Time.get_ticks_usec() / 1000.0
			while _in.get_available_packet_count() > 0:
				var p := _in.get_packet()
				_in.set_dest_address(_in.get_packet_ip(), _in.get_packet_port())
				if randf() >= _loss:
					late.append([now + _lag + randf() * _lag * 0.3, _out, p])
			while _out.get_available_packet_count() > 0:
				var p := _out.get_packet()
				if randf() >= _loss:
					late.append([now + _lag + randf() * _lag * 0.3, _in, p])
			var i := 0
			while i < late.size():
				if late[i][0] <= now:
					late[i][1].put_packet(late[i][2])
					late.remove_at(i)
				else:
					i += 1
			OS.delay_msec(1)
