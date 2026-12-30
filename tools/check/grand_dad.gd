extends Node3D
## Grand Dad's bouncing balls and the copies his cartridge makes, counted.
##   godot --headless --path . --fixed-fps 60 res://tools/check/grand_dad.tscn -- --nosteam [--part=balls|copies] [--map=valhalla]
## Or filmed, as the one who is fooled and as somebody else sees it:  godot --path . --fixed-fps 60 res://tools/check/grand_dad.tscn -- --nosteam --windowed --film=folder

var arena: Arena
var bad := 0
var casts := 5


func _ready() -> void:
	var part: String = Game.args.get("part", "all")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "grand_dad"), Game.seat(Game.Kind.HUMAN, "miku" if Game.args.has("film") else "sandbag"), Game.seat(Game.Kind.BOT, "jotaro")]
	Game.seats[1].peer = 1
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	await _wait(30)
	arena.phase = Arena.Phase.FIGHT
	if Game.args.has("film"):
		await _film(Game.args.film)
	else:
		if part in ["all", "balls"]:
			await _balls()
		if part in ["all", "copies"]:
			await _copies()
		if part in ["all", "trap"]:
			await _trap()
		if part in ["all", "ult"]:
			await _ult()
		if part in ["all", "car"]:
			await _car()
		print("GRAND DAD %d wrong" % bad)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _say(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("%s %s" % ["ok " if ok else "BAD", what])


func _cast(who: int, slot: int, step := 0) -> void:
	casts += 1
	var f := arena.fighters[who]
	f.stop_cast()
	f.cooldowns.fill(0.0)
	arena.cast_move.rpc(who, slot, step, f.global_position, f.intent.yaw, f.intent.pitch, -1, casts)


func _put(who: int, at: Vector3, yaw := 0.0) -> void:
	var f := arena.fighters[who]
	f.stop_cast()
	f.state = Fighter.S.FREE
	f.buffs.clear()
	f.velocity = Vector3.ZERO
	f.global_position = at
	f.intent.yaw = yaw
	f.intent.pitch = 0.0
	f.health = f.def.max_health()
	f.safe = 0.0


func _far(who: int) -> void: # Out of everything's way.
	arena.fighters[who].safe = 9999.0


func _balls() -> void:
	var starts := arena.map.spawns
	var turns := 0
	var long := 0.0
	var through := 0
	var ends := 0
	var most := 0.0
	var count := 0
	for n in mini(starts.size(), 6):
		for k in 4:
			_put(0, starts[n] + Vector3.UP * 0.1, TAU * k / 4.0)
			_far(1)
			_far(2)
			arena.fighters[0].intent.pitch = [0.0, 0.0, 0.5, -0.4][k]
			await _wait(8)
			_cast(0, 0, 6 if k == 1 else 0)
			var s: Shot = null
			for i in 40:
				await _wait(1)
				if not arena.shots.is_empty():
					s = arena.shots.values()[0]
					break
			if s == null:
				_say(false, "no ball")
				continue
			count += 1
			var b: RigidBody3D = s.get_meta("ball")
			var was := b.global_position
			var way := b.linear_velocity
			var ticks := 0
			while is_instance_valid(s) and is_instance_valid(b) and ticks < 420:
				if not arena.ray(was, b.global_position).is_empty():
					through += 1
				long += was.distance_to(b.global_position)
				var now := b.linear_velocity
				most = maxf(most, now.length())
				if ticks > 0 and (now * Vector3(1, 0, 1)).length() > 1.0 and (way * Vector3(1, 0, 1)).length() > 1.0 and (now * Vector3(1, 0, 1)).angle_to(way * Vector3(1, 0, 1)) > 0.35:
					turns += 1
				was = b.global_position
				way = now
				ticks += 1
				await _wait(1)
			ends += int(ticks <= 310)
	_say(through == 0, "%d balls, went through a wall or a floor %d times" % [count, through])
	_say(turns >= count or Game.rules.map == "square_one", "bounced off something %d times, %.0f m each, fastest %.1f m/s" % [turns, long / count, most])
	_say(ends == count, "gone after five seconds: %d of %d" % [ends, count])
	_say(arena.shots.is_empty(), "none left")
	# At somebody.
	var spot := _spot(5)
	var at: Vector3 = spot[0]
	var open: float = spot[1]
	_put(0, at, open)
	_put(1, at + Vector3.FORWARD.rotated(Vector3.UP, open) * 5.0)
	var v := arena.fighters[1]
	await _wait(5)
	_cast(0, 0, 0)
	var lost: Array[float] = []
	var health := v.health
	var turned := false
	for i in 330:
		await _wait(1)
		if v.health < health:
			lost.append(health - v.health)
			health = v.health
			var b: RigidBody3D = arena.shots.values()[0].get_meta("ball")
			await _wait(1)
			turned = turned or b.linear_velocity.dot(Vector3.FORWARD.rotated(Vector3.UP, open)) < 0.0
	_say(not lost.is_empty() and lost[0] > 5.0 and lost[0] < 6.0 and lost.max() < 6.1, "hits somebody for %s" % str(lost.map(func(x: float) -> float: return snappedf(x, 0.1))))
	_say(turned, "comes back off them")
	# Time stands still.
	_far(1)
	_put(0, at, open)
	_cast(0, 0, 0)
	await _wait(20)
	var s: Shot = arena.shots.values()[0]
	var b: RigidBody3D = s.get_meta("ball")
	arena.fighters[0].buff("hold", 1.0, {"stopped": true})
	await _wait(2)
	var where := b.global_position
	await _wait(40)
	_say(b.global_position.distance_to(where) < 0.01, "hangs in the air while time stands still")
	await _wait(25)
	_say(b.global_position.distance_to(where) > 2.0, "and goes on")
	# Hit back.
	_put(0, at, open)
	arena.bat_shot.rpc(s.key, 1, Vector3.UP * 0.3 + Vector3.FORWARD.rotated(Vector3.UP, open + 2.0))
	await _wait(3)
	_say(s.owner_f == v and b.linear_velocity.length() > 20.0, "can be sent back: %.0f m/s" % b.linear_velocity.length())
	arena.call_off(v)
	arena.call_off(arena.fighters[0])
	await _wait(3)
	# All seven, over and over.
	var slowest := 0.0
	for i in 21:
		_cast(0, 0, i % 7)
		for j in 26:
			var t := Time.get_ticks_usec()
			await _wait(1)
			slowest = maxf(slowest, (Time.get_ticks_usec() - t) / 1000.0)
	_say(arena.shots.size() >= 10, "%d at the same time, slowest tick %.1f ms" % [arena.shots.size(), slowest])
	arena.call_off(arena.fighters[0])
	await _wait(5)


func _throw(pitch: float) -> Thing:
	arena.fighters[0].intent.pitch = pitch
	var before := arena.things.keys()
	_cast(0, 5)
	for i in 30:
		await _wait(1)
		for k: String in arena.things:
			if k not in before:
				return arena.things[k]
	return null


func _trap() -> void:
	var spot := _spot(5)
	var at: Vector3 = spot[0]
	var way := Vector3.FORWARD.rotated(Vector3.UP, spot[1])
	var g := arena.fighters[0]
	var v := arena.fighters[1]
	v.pad = Pad.new(Pad.KBM)
	_far(2)
	_put(1, at + Vector3(0, 30, 0))
	for pitch: float in [-0.5, -0.3, 0.6]:
		_put(0, at, spot[1])
		var t: Thing = await _throw(pitch)
		var top := -INF
		for i in 90:
			if t.mem.trap >= 0.0:
				break
			top = maxf(top, t.global_position.y - at.y)
			await _wait(1)
			_far(1)
			v.global_position = at + Vector3(0, 30, 0)
		var floor_ := arena.ray(t.global_position + Vector3.UP * 0.3, t.global_position + Vector3.DOWN * 0.3)
		var want := 1.96 / tan(-pitch) if pitch < 0.0 else 16.0
		_say(t.mem.trap >= 0.0 and not floor_.is_empty() and top > 1.0, "looking %.0f degrees: lands %.1f m away (reticle at %.1f), %.1f m high on the way" % [rad_to_deg(pitch), (t.global_position - at).length(), want, top])
	_say(arena.things.size() == 3, "three of them")
	_put(0, at, spot[1])
	var fourth: Thing = await _throw(-0.5)
	_say(arena.things.size() == 3, "never four")
	for i in 60:
		await _wait(1)
		v.global_position = at + Vector3(0, 30, 0)
	var parts := fourth.look.find_children("*", "VisualInstance3D", true, false)
	var usual: Array = parts.map(func(m: VisualInstance3D) -> int: return m.layers)
	for i in 60:
		await _wait(1)
		v.global_position = at + Vector3(0, 30, 0)
	_say(not parts.is_empty() and usual.all(func(l: int) -> bool: return l & Body.eyes(1)) and parts.all(func(m: VisualInstance3D) -> bool: return m.layers & Body.eyes(0) and not m.layers & Body.eyes(1) and not m.layers & Body.eyes(2)), "seen by all at first, then only by him")
	_put(0, at - way * 0.1, spot[1])
	g.global_position = fourth.global_position
	await _wait(10)
	_say(is_instance_valid(fourth) and g.health == g.def.max_health(), "he can walk over it")
	_put(0, at, spot[1])
	_far(0)
	_put(1, fourth.global_position + Vector3.UP * 3.2)
	v.velocity.y = 2.0
	await _wait(4)
	_say(v.health == v.def.max_health(), "nothing happens high above it")
	_put(1, fourth.global_position + way.rotated(Vector3.UP, PI * 0.5) * (2.0 + v.radius() + 0.3))
	await _wait(4)
	_say(v.health == v.def.max_health(), "nor just outside its circle")
	_put(1, fourth.global_position + way.rotated(Vector3.UP, PI * 0.5) * (2.0 + v.radius() - 0.2))
	_put(2, fourth.global_position + way.rotated(Vector3.UP, -PI * 0.5) * 2.7) # Didn't set it off, but is near.
	var other := arena.fighters[2]
	g.cooldowns[5] = 5.0
	var slow := 0 # Not counting the hit-stop, when nobody moves anyway.
	for i in 50:
		await _wait(1)
		slow += int(v.freeze <= 0.0 and is_equal_approx(v.stat("speed") / v.def.nature(v, "speed"), 0.2))
	_say(slow >= 11 and slow <= 14, "80%% slower for %d ticks" % slow)
	_say(other.health == other.def.max_health() - 10.0, "whoever is around gets it too")
	_say(g.cooldowns[5] > 3.0, "the mine itself gives no cooldown back: %.1f" % g.cooldowns[5])
	_say(not arena.fx.get_children().any(func(n: Node) -> bool: return n is MeshInstance3D and n.material_override is ShaderMaterial), "the static is gone again")
	_far(2)
	_say(v.health == v.def.max_health() - 10.0 and v.has_buff("glitch") and not is_instance_valid(fourth), "next to it: %.1f damage, glitched, and it is used up" % (v.def.max_health() - v.health))
	_say(arena.phantoms.size() == 5, "%d copies" % arena.phantoms.size())
	g.safe = 0.0
	g.die(Vector3.ZERO)
	await _wait(60)
	_say(arena.things.is_empty(), "gone when he is knocked out")
	g.spawn(at, 0.0)
	v.pad = null


func _ult() -> void:
	var spot := _spot(5)
	var at: Vector3 = spot[0]
	var way := Vector3.FORWARD.rotated(Vector3.UP, spot[1])
	var g := arena.fighters[0]
	var v := arena.fighters[1]
	v.pad = null
	v.bot = null
	_far(2)
	for wall: bool in [false, true]:
		_put(0, at, spot[1])
		_put(1, at + way * 3.0)
		var b := StaticBody3D.new()
		if wall: # In their way, 12 m off.
			var s := CollisionShape3D.new()
			var x := BoxShape3D.new()
			x.size = Vector3(60, 60, 2)
			s.shape = x
			b.add_child(s)
			add_child(b)
			b.global_position = at + way * 15.0
			b.rotation.y = spot[1]
		await _wait(3)
		_cast(0, 3)
		var fast := 0.0
		var heard := 0
		var hit := -1
		var free := -1
		var hp := v.health
		var first := 0.0
		for i in 330:
			await _wait(1)
			v._buffer[Intent.JUMP] = 0.16 # Hammers it all along.
			if hit < 0 and v.health < hp:
				hit = i
				first = hp - v.health
			fast = maxf(fast, v.velocity.length())
			heard = maxi(heard, v.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D and n.stream == Sfx.clip("sfx/grand_dad/yahoo")).size())
			if hit >= 0 and v.state != Fighter.S.LAUNCHED:
				free = i - hit
				break
			if not v.alive():
				break
			if v.global_position.y < arena.map.kill_y + 8.0: # Over the edge: only the time counts here.
				v.global_position.y = at.y + 20.0
		var gone := hp - v.health
		_say(first == 6.0 and fast > 50.0 and heard >= 1, "%s: %.0f damage, %.0f m/s, heard %d" % ["wall" if wall else "open", first, fast, heard])
		_say(free > 175 and free < 200, "  out of it after %.2f s, however much they jump" % (free / 60.0))
		if wall:
			_say(is_equal_approx(gone, 51.0), "  the wall makes it %.0f altogether" % gone)
		b.queue_free()
		await _wait(5)


func _car() -> void:
	var spot := _spot(5)
	var g := arena.fighters[0]
	var v := arena.fighters[1]
	var songs := func() -> int: return g.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D and n.bus == &"Music").size()
	_far(2)
	_put(0, spot[0], spot[1])
	_put(1, spot[0] + Vector3.FORWARD.rotated(Vector3.UP, spot[1]) * 4.0)
	await _wait(5)
	_cast(0, 2)
	var health := v.health
	var hits: Array[float] = []
	var far := 0.0
	var turned := 0.0
	var secs := 0.0
	var was := g.global_position
	var heard := 0
	while g.cast and secs < 8.0:
		g.intent.yaw += 2.0 / 60.0 # Round in a circle.
		await _wait(1)
		secs += 1.0 / 60.0
		far += was.distance_to(g.global_position)
		was = g.global_position
		turned = maxf(turned, absf(wrapf(g.facing - float(spot[1]), -PI, PI)))
		heard = maxi(heard, songs.call())
		if v.health < health:
			hits.append(snappedf(secs, 0.1))
			health = v.health
	_say(secs > 4.0 and secs < 4.5 and far > 45.0 and turned > 2.5, "drives %.1f s, %.0f m, turns up to %.0f degrees" % [secs, far, rad_to_deg(turned)])
	_say(not hits.is_empty(), "ran somebody over at %s" % [hits])
	await _wait(25)
	_say(heard == 1 and songs.call() == 0, "one song, and it stops with him")
	_put(0, spot[0], spot[1])
	_cast(0, 2)
	await _wait(60)
	arena.show_dodge.rpc(0, Vector3.RIGHT)
	await _wait(30)
	_say(g.cast == null and songs.call() == 0 and not g.get_meta("car").visible, "a dodge ends it, the song too")
	# A computer player on an open platform.
	var fell := 0
	g.bot = Bot.new(g, 3)
	for k in 8:
		_put(0, spot[0], TAU * k / 8.0)
		g.ult = 0.0
		_cast(0, 2)
		for i in 250:
			await _wait(1)
			fell += int(g.global_position.y < arena.map.kill_y + 1.0 or g.state == Fighter.S.DEAD)
			if fell:
				break
	_say(fell == 0, "a computer player stays on the map")


func _hit_with_it() -> void:
	arena.report_hit(arena.fighters[0], arena.fighters[1], {"dmg": 7.0, "knock": 0.0, "buff": ["glitch", 1.8, {"speed": 0.45}], "tag": "bootleg"}, Vector3.FORWARD, 4, casts)


## Somewhere with a level floor and nothing in the way for so many metres: [where, which way].
func _spot(far: int) -> Array:
	for s in arena.map.spawns:
		for k in 16:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
			var good := arena.ray(s + Vector3.UP * 0.5, s + Vector3.UP * 0.5 + way * (far + 1.0)).is_empty()
			for i in (far + 1) * 2:
				var h := arena.ray(s + way * i * 0.5 + Vector3.UP * 0.5, s + way * i * 0.5 + Vector3.DOWN * 0.5)
				good = good and not h.is_empty() and absf(h.position.y - s.y) < 0.25
			if good:
				return [s + Vector3.UP * 0.1, TAU * k / 16.0]
	_say(false, "no room on this map")
	return [arena.map.spawns[0], 0.0]


func _copies() -> void:
	var spot := _spot(5)
	var at: Vector3 = spot[0]
	var turn := Basis(Vector3.UP, float(spot[1]))
	var g := arena.fighters[0]
	var v := arena.fighters[1]
	var o := arena.fighters[2]
	v.pad = Pad.new(Pad.KBM)
	_say(g.def.max_health() == 100.0 and g.health == 100.0, "%.0f health" % g.health)
	_put(0, at)
	_put(1, at + turn * Vector3(0, 0, 3.0)) # Behind him: it goes all the way round.
	_cast(0, 1)
	await _wait(40)
	_say(is_equal_approx(v.health, v.def.max_health() - 8.0), "his scream is on the right mouse button: %.1f" % (v.def.max_health() - v.health))
	_put(0, at, spot[1])
	_put(1, at + turn * Vector3(0, 0, -4.0))
	_far(2)
	await _wait(5)
	g.cooldowns[5] = 20.0
	_cast(0, 4)
	for i in 60:
		await _wait(1)
		if not arena.phantoms.is_empty():
			break
	await _wait(15)
	_say(g.cooldowns[5] == 0.0 and g.cooldowns[4] > 0.0, "it makes the mine ready again, not itself")
	_say(arena.phantoms.size() == 5, "his cartridge makes %d copies" % arena.phantoms.size())
	var mask := 1 << (Body.PRIVATE + 1)
	var seen := 0
	var parts := 0
	for p in arena.phantoms:
		for m: VisualInstance3D in p.find_children("*", "VisualInstance3D", true, false):
			parts += 1
			seen += int(m.layers != mask)
	_say(seen == 0 and Body.eyes(1) & mask and not Body.eyes(0) & mask and not Body.eyes(2) & mask and not Body.eyes(-1) & mask, "%d parts, %d of them seen by others" % [parts, seen])
	_say(arena.targets(v).size() == 7 and arena.targets(o).size() == 2 and arena.enemies(v).size() == 2, "only the one who is fooled can hit them, and nothing aims at them")
	# What they do does nothing.
	_far(0)
	g.stop_cast()
	var health := v.health
	v.safe = 0.0
	var did := {}
	var jumped := 0
	var went := 0.0
	var foreign := 0
	var was := {}
	for i in 420:
		await _wait(1)
		v.safe = 0.0
		for p in arena.phantoms:
			if p.cast:
				did[p.cast.slot] = did.get(p.cast.slot, 0) + int(p.cast.t < 0.02)
			jumped += int(not p.is_on_floor())
			if was.has(p):
				went += p.global_position.distance_to(was[p])
			was[p] = p.global_position
			for s: Variant in p._mine:
				if is_instance_valid(s):
					for m: VisualInstance3D in s.find_children("*", "VisualInstance3D", true, false):
						foreign += int(m.layers != mask)
	_say(v.health == health and o.health == o.def.max_health(), "seven seconds among them: lost %.1f health" % (health - v.health))
	_say(did.size() >= 2 and jumped > 30 and went > 40.0, "they used %s, were in the air for %d ticks, went %.0f m" % [did, jumped, went])
	_say(arena.shots.is_empty() and foreign == 0, "their balls are in nobody's way and nobody else sees them")
	await _wait(175)
	_say(arena.phantoms.is_empty() and _left() == 0, "gone by themselves, %d left" % _left())
	# Struck: by a blow, a blast, a line and a shot.
	for how: String in ["melee", "blast", "line", "shot", "report"]:
		_put(0, at + turn * Vector3(0, 0, -5))
		_far(0)
		_put(1, at)
		_hit_with_it()
		await _wait(17)
		_far(0)
		var p := arena.phantoms[0]
		for q in arena.phantoms: # Stand still.
			q.moves = []
			q.global_position = at + Vector3(0, 60, 0)
			q.set_physics_process(false)
		p.global_position = v.global_position + turn * Vector3(0, 0, -1.6)
		v.intent.yaw = spot[1]
		var c := Cast.new()
		c.f = v
		c.arena = arena
		c.move = v.def.pick(v, 0, 0)
		c.id = 4000 + how.length()
		var hits := 0
		match how:
			"melee": hits = c.melee({"dmg": 5.0}).size()
			"blast": hits = c.blast({"dmg": 5.0}).size()
			"line": hits = c.line({"dmg": 5.0, "dir_line": turn * Vector3.FORWARD}).size()
			"shot":
				c.shoot({"dmg": 5.0, "dir": turn * Vector3.FORWARD, "from": v.center()})
				await _wait(6)
				hits = 0 if arena.shots.size() == 1 else 9 # Flies on.
			"report": arena.report_hit(v, p, {"dmg": 5.0}, Vector3.FORWARD)
		_say(p.going >= 0.0 and hits == 0 and arena.phantoms.size() == 4, "a %s: it goes, and counts as nothing" % how)
		p.set_physics_process(true)
		await _wait(45)
		_say(not is_instance_valid(p), "  and is gone")
		for q in arena.phantoms.duplicate():
			q.set_physics_process(true)
			q.leave()
		await _wait(45)
	# Whatever ends it.
	for how: String in ["he dies", "the fooled one dies", "the fight ends", "again"]:
		_put(0, at + turn * Vector3(0, 0, -5))
		_put(1, at)
		_hit_with_it()
		await _wait(100)
		match how:
			"he dies": g.die(Vector3.ZERO)
			"the fooled one dies": v.die(Vector3.ZERO)
			"the fight ends": arena.phase = Arena.Phase.INTRO
			"again":
				_hit_with_it()
				await _wait(17)
				_say(arena.phantoms.size() == 5, "hit again: still %d" % arena.phantoms.size())
				continue
		await _wait(60)
		_say(_left() == 0, "%s: %d left" % [how, _left()])
		arena.phase = Arena.Phase.FIGHT
		g.spawn(at + turn * Vector3(0, 0, -5), 0.0)
		v.spawn(at, 0.0)
	# A computer player loses him for a moment.
	v.pad = null
	v.bot = Bot.new(v, 3)
	_hit_with_it()
	await _wait(2)
	_say(g.def.fools(g, v) and not g.def.fools(g, o), "a computer player doesn't know which one he is")
	await _wait(130)
	_say(not g.def.fools(g, v), "and then it does")


func _left() -> int:
	return arena.get_children().filter(func(n: Node) -> bool: return n is Phantom and not n.is_queued_for_deletion() or n is Shot).size()


func _film(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	if Game.args.get("part", "") == "new":
		await _film_new(folder)
		return
	if Game.args.get("part", "") == "hud":
		await _film_hud(folder)
		return
	var c := Camera3D.new()
	add_child(c)
	c.fov = 65
	c.make_current()
	var at := arena.map.spawns[0] + Vector3.UP * 0.1
	var v := arena.fighters[1]
	v.pad = Pad.new(Pad.KBM)
	_put(0, at)
	_put(1, at + Vector3(0, 0, -6), PI)
	_far(2)
	c.global_position = at + Vector3(3.0, 5.0, -12)
	c.look_at(at + Vector3.UP)
	await _wait(20)
	_cast(0, 4)
	var slowest := 0.0
	for i in 40:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		print("%d %.1f ms, %d copies" % [i, (Time.get_ticks_usec() - t) / 1000.0, arena.phantoms.size()])
		slowest = maxf(slowest, (Time.get_ticks_usec() - t) / 1000.0)
	print("slowest frame while they appear: %.1f ms" % slowest)
	for i in 12:
		await _wait(9)
		if i == 7:
			arena.phantoms[0].struck()
			arena.phantoms[0].struck()
		for who: int in [1, 2]:
			c.cull_mask = Body.eyes(who)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, i, "fooled" if who == 1 else "other"])


## What the one who is fooled has on their screen, names and all.
func _film_hud(folder: String) -> void:
	var at := arena.map.spawns[0] + Vector3.UP * 0.1
	var v := arena.fighters[1]
	v.pad = Pad.new(Pad.KBM)
	_put(0, at)
	_put(1, at + Vector3(0, 0, -7), PI)
	_far(2)
	var split := Split.new()
	add_child(split)
	split.setup(arena)
	await _wait(20)
	_cast(0, 4)
	for i in 10:
		await _wait(16)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/hud_%02d.png" % [folder, i])


## The ultimate, and the trap: as he sees it and as the others do.
func _film_new(folder: String) -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 55
	c.make_current()
	c.cull_mask = Body.eyes(0)
	var at := arena.map.spawns[0] + Vector3.UP * 0.1
	_far(2)
	_put(0, at)
	_put(1, at + Vector3(0, 0, -3.0), PI)
	await _wait(20)
	c.global_position = at + Vector3(-6.0, 2.2, -3.5)
	c.look_at(at + Vector3(0, 1.0, -1.5))
	_cast(0, 3)
	for i in 12:
		await _wait(6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/ult_%02d.png" % [folder, i])
	await _wait(200)
	_put(0, at)
	_put(1, at + Vector3(0, 0, 6.0))
	_far(1)
	arena.fighters[0].intent.pitch = -0.5
	c.global_position = at + Vector3(-3.0, 1.8, -5.0)
	c.look_at(at + Vector3(0, 0.6, -2.4))
	_cast(0, 5)
	for i in 8:
		await _wait(14)
		for who: int in [0, 1]:
			c.cull_mask = Body.eyes(who)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/trap%d_%02d.png" % [folder, who, i])
	c.cull_mask = Body.eyes(1)
	_put(1, arena.things.values()[0].global_position + Vector3(1.6, 0, 0))
	for i in 8:
		await _wait(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/boom_%02d.png" % [folder, i])
