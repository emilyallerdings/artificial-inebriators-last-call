extends Node3D
## Attacks that don't throw whoever they kill ("drops" in Cast): everybody killed by one falls down where they are and stays on the floor.
## Jotaro's Ora punch still throws them, and what doesn't kill is as it was.
##   godot --headless --path . --fixed-fps 60 res://tools/check/drops.tscn -- --nosteam [--only=a,b]    (--out=folder in a window: pictures)
##   ... -- --nosteam --moves=all|a,b    (instead: every move in LIST kills somebody with its first and with its last hit)

const MOVES := [["jotaro", 2]] ## Who, and the button of the move.

## All that must not throw: the buttons (see Intent.SLOTS). Nothing else may.
const LIST := {"jotaro": [2], "miku": [0, 1, 4], "master_chief": [0, 1, 4], "cyborg": [0, 5], "dedede": [0], "epic_gamer": [0], "flandre": [0, 1, 2, 4],
	"flowery": [0, 5], "freddy_fazbear": [0, 1], "harambe": [0], "jerma": [0, 1, 2, 4, 5], "josuke": [], "kled": [0, 1, 2], "koishi": [0, 4],
	"lowtiergod": [], "ogreman": [0, 1, 5], "rat_chef": [0, 1, 4, 5], "rewrite_sonic": [0], "roaring_knight": [0, 2], "spy": [0, 3], "suika": [0, 4], "trickshot": [0, 1, 2], "foxtrot": [0, 4, 5], "frank": [0, 1], "pink": [0], "salamander": [], "grand_dad": [0, 4, 5], "pker": [0, 1, 4],
	"yandere_dev": [0, 1, 2, 4], "steve": [], "vergil": [], "yoda": [0], "yani": [0, 1, 4], "zangief": [0, 2]}

var arena: Arena
var hits: Array[Dictionary] = []
var bad := 0
var casts := 5


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var only: PackedStringArray = str(Game.args.get("only", "")).split(",", false)
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	if Game.args.has("moves"):
		for id: String in Game.all_fighters():
			if Game.args.moves == "all" or id in str(Game.args.moves).split(","):
				await _all_moves(id)
		print("DROPS %d wrong" % bad)
		get_tree().quit(bad)
		return
	for id: String in Game.all_fighters():
		if not only.is_empty() and id not in only:
			continue
		for m: Array in MOVES:
			await _try(id, m[0], m[1], cam)
	print("DROPS %d wrong" % bad)
	get_tree().quit(bad)


func _try(id: String, who: String, slot: int, cam: Camera3D) -> void:
	if arena:
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, who), Game.seat(Game.Kind.BOT, id)]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	cam.make_current()
	arena.phase = Arena.Phase.FIGHT
	await ticks(60)
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	var home := me.global_position
	var way := (-home * Vector3(1, 0, 1)).normalized()
	for high: float in [0.0, 3.0]: # On the floor, and in the air.
		v.stop_cast()
		v.buffs.clear()
		me.stop_cast()
		me.cooldowns.fill(0.0)
		me.global_position = home
		me.velocity = Vector3.ZERO
		v.global_position = home + way * 4.0 + Vector3.UP * high
		v.velocity = Vector3.ZERO
		v.safe = 0.0
		v.health = 1.0
		if id == "vergil": # Standing still he would parry it.
			v.buff("off", 99.0, {"helpless": true})
		if id == "kled": # Riding, he only loses Skaarl.
			v.mem.foot = true
			await ticks(2)
			v.global_position = home + way * 4.0 + Vector3.UP * high
			v.velocity = Vector3.ZERO
		var from := v.global_position
		cam.look_at_from_position(home + way * 4.0 + way.cross(Vector3.UP) * 5.0 + Vector3.UP * 2.0, home + way * 4.0 + Vector3.UP * 0.7)
		var to := v.center() - (me.global_position + Vector3.UP * 1.9)
		casts += 1
		me.intent.yaw = atan2(-way.x, -way.z)
		me.intent.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		me.target = v
		me.intent.assist = 40.0
		arena.cast_move.rpc(0, slot, 0, home, me.intent.yaw, me.intent.pitch, 1, casts)
		var n := 0
		while v.alive() and n < 90:
			await ticks(1)
			n += 1
		if v.alive():
			if v.def.last_stand(v) or v.mem.has("killer"):
				print("     %s refuses to die" % id)
			else:
				bad += 1
				print("BAD  %s was not killed (%.0f health)" % [id, v.health])
			continue
		var most := 0.0
		for i in 122: # Death.SECS is 2.15 s, that is 129.
			await ticks(1)
			var off := v.global_position - from
			most = maxf(most, Vector2(off.x, off.z).length())
			if Game.args.has("out") and high == 0.0 and i in [6, 24, 60, 110]:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [Game.args.out, id, i])
		var ok := most < 0.3 and absf(v.global_position.y - home.y) < 0.3 and v.visible
		bad += int(not ok)
		print("%s %s from %.0f m up: moved %.2f m, feet at %.2f m" % ["ok  " if ok else "BAD ", id, high, most, v.global_position.y - home.y])
		await ticks(12)
		if v.visible:
			bad += 1
			print("BAD  %s does not go away" % id)
		arena._back.erase(1)
		arena.respawn.rpc(1, home + way * 4.0, 0.0)
		await ticks(50)
		if v.state == Fighter.S.DEAD or v.body.turner.basis.get_rotation_quaternion().get_angle() > 0.1 and id != "suika":
			bad += 1
			print("BAD  %s is not upright in the next life" % id)
	# A blow that throws still does, also with a finger in the same stopped moment.
	for kept: bool in [false, true]:
		v.safe = 0.0
		v.health = 1.0
		v.buffs.clear()
		if id == "vergil":
			v.buff("off", 99.0, {"helpless": true})
		if kept:
			v.buff("stopped", 5.0, {"stopped": true})
			arena.report_hit(me, v, {"dmg": 3.0, "knock": 2.0, "drops": true}, way)
		arena.report_hit(me, v, {"dmg": 30.0, "knock": 20.0}, way)
		if kept:
			v.buffs.clear()
			arena._let_go(1)
		var speed := v.velocity.length()
		if v.state == Fighter.S.DEAD and speed < 28.0 and not v.def.wheels: # A wreck stays where it is.
			bad += 1
			print("BAD  %s: another blow threw them only at %.0f m/s (kept %s)" % [id, speed, kept])
		arena._back.erase(1)
		arena.respawn.rpc(1, home + way * 4.0, 0.0)
		await ticks(10)


## Stands in for a View.
func on_hit(h: Dictionary) -> void:
	if h.v == 1 and h.a == 0:
		hits.append(h)


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func _all_moves(id: String) -> void:
	var ways := [{}] # Some have more than one set of moves: what they have to remember for it.
	match id:
		"kled": ways = [{}, {"foot": true}]
		"frank": ways = [{}, {"who": 1}, {"who": 2}]
		"yandere_dev": ways = [{}, {"free": true}]
		"trickshot": ways = [{}, {"wonder": 9}, {"in_the_crate": 0}, {"in_the_crate": 2}, {"in_the_crate": 3}]
	for way: Dictionary in ways:
		_enter(id)
		await ticks(60)
		var me := arena.fighters[0]
		_is(me, way)
		if way.has("in_the_crate"):
			await _kills(id, 3, 0, me.def.ult, way)
			continue
		for slot in 6:
			var m := me.def.pick(me, slot, 0)
			if m == null or m.passive:
				continue
			var must: bool = slot in LIST.get(["frank", "pink", "salamander"][way.get("who", 0)] if id == "frank" else id, []) and m.name != "Pocket Pistol"
			var steps: int = me.def.string(me).size() if slot == 0 else 1
			for step in steps:
				m = me.def.pick(me, slot, step)
				if m.name in ["Belly Bump", "Jet Hammer"]: # The only blows of a string that throw.
					if m.drops:
						bad += 1
						print("BAD  %s is marked" % m.name)
					continue
				if m.drops != must:
					bad += 1
					print("BAD  %s/%s %d is%s marked" % [id, m.name, step, "" if m.drops else " not"])
				elif must:
					await _kills(id, slot, step, m, way)


func _enter(id: String) -> void:
	if arena:
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT


## Once to see all it does to somebody, then twice for real.
func _kills(id: String, slot: int, step: int, m: Move, way: Dictionary) -> void:
	var name_ := "%s/%s%s %d" % [id, m.name, " %s" % way if way else "", step]
	var all: Array = []
	var roll := 0
	for i in 16: # Some leave it to chance whether they hurt anybody.
		casts += 1
		roll = casts
		await _use(slot, step, roll, 9000.0, way)
		all = hits.filter(func(h: Dictionary) -> bool: return h.d > 0.0)
		if not all.is_empty():
			break
	if all.is_empty():
		bad += 1
		print("BAD  %s never hit" % name_)
		return
	var sum := 0.0
	for h: Dictionary in all:
		sum += h.d
	var unmarked := all.filter(func(h: Dictionary) -> bool: return not h.get("dr", false)).size()
	var far: Array[String] = []
	var ok := unmarked == 0
	for health: float in [0.01, maxf(sum - float(all[-1].d) * 0.5, 0.01)]:
		var moved: float = await _use(slot, step, roll, health, way)
		ok = ok and moved >= 0.0 and moved < 0.3
		far.append("%.2f m" % moved if moved >= 0.0 else "alive")
	bad += int(not ok)
	print("%s %s: %d hits, %.1f damage, %d unmarked; body moved %s" % ["ok  " if ok else "BAD ", name_, all.size(), sum, unmarked, ", ".join(far)])


func _is(f: Fighter, way: Dictionary) -> void:
	f.mem.merge(way, true)
	if way.has("free"):
		f.buff("free", 60.0, {})


## How far the body goes, -1: they lived.
func _use(slot: int, step: int, roll: int, health: float, way: Dictionary) -> float:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	arena.forget_kept()
	for t: Variant in arena.things.values() + arena.shots.values():
		if is_instance_valid(t):
			t.queue_free()
	arena.things.clear()
	arena.shots.clear()
	arena._back.clear()
	for f: Fighter in [me, v]:
		f.stop_cast()
		f.spawn(Vector3.ZERO, 0.0)
		f.buffs.clear()
		f.safe = 0.0
		f.intent.set_buttons(0)
		f.reset_physics_interpolation()
	_is(me, way)
	var spot := Vector3(0, 0, -2.4)
	v.global_position = spot
	v.health = health
	hits.clear()
	me.target = v
	v.intent.yaw = PI # Face to face: some only hurt who looks.
	v.facing = PI
	me.intent.yaw = 0.0
	me.intent.assist = 40.0
	me.intent.pitch = -0.35
	await ticks(3)
	me.global_position = Vector3.ZERO
	arena.cast_move.rpc(0, slot, step, me.global_position, 0.0, me.intent.pitch, 1, roll)
	var n := 0
	while v.alive() and n < 330:
		if n == 20 and me.cast:
			me.cast.released = true
		if n == 40:
			match way.get("in_the_crate", -1): # As if he had aimed it at them.
				0: arena.tell.rpc(0, "placed", Vector3(0, 0, 3), 0.0 * Vector3.ONE)
				2: arena.tell.rpc(0, "shell", Vector3(0, 30, 10), spot)
				3: arena.tell.rpc(0, "car", spot + Vector3(1, 0, 0), Vector3.ZERO)
		if n > 60 and me.cast == null and arena.things.is_empty() and arena.shots.is_empty() and n > 150:
			break
		v.global_position = spot
		v.velocity = Vector3.ZERO
		await ticks(1)
		n += 1
	if v.alive():
		return -1.0
	var from := v.global_position
	var most := 0.0
	for i in 45:
		await ticks(1)
		var off := v.global_position - from
		most = maxf(most, Vector2(off.x, off.z).length())
	return most
