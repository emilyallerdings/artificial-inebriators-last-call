extends "res://src/roster/parts/guest.gd"
## The owner's own cyborg: half a man, all hardware. Everything he fights with is built in: pistons, a jet pack,
## an eye that burns, and a reactor that takes canisters or, with somebody pinned under him, all of it at once.

const RED := Color("ff2a1c")
const JET := Color("ff8a2a")
const Reactor := preload("res://src/roster/parts/fent_reactor.gd")
const Cloud := preload("res://src/roster/parts/reactor_cloud.gd")
const JetPack := preload("res://src/roster/parts/jet_pack.gd")
const Plasma := preload("res://src/roster/parts/plasma_beam.gd")
const PIN := "res://src/roster/cyborg_pin.tres" ## Where the foe lies under Reactor Bomb: made to be edited in the inspector.
const Trail := preload("res://src/roster/parts/burn_trail.gd")
const Reentry := preload("res://src/roster/parts/reentry.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")
## Fent Reactor: when the canister goes in, when it takes hold, and for how long.
const PLUGS := 0.58
const FUSED := 1.02
const FENT_FOR := 7.0
## What leaks out of it meanwhile: this much, this often, to everybody in the cloud.
const LEAK := 0.8
const LEAKS := 0.5

## Jet pack: seconds until it is too hot, seconds to cool down from there if he stops in time, and if he doesn't.
const FUEL := 3.2
const COOLS := 4.5
const OVERHEATED := 10.0
const CLIMB := 8.0 ## m/s
const CEILING := 11.0 ## Metres above the last floor he stood on.

## Plasma beam: when it starts and stops, how fast he can turn it (degrees a second), and how long the burns glow before they blow.
const LIT := 0.5
const DARK := 3.1
const SWING := 150.0
const FUSE := 0.95

## Reactor Bomb: the grab, when he has them over his head, on the floor, and when it goes off.
const GRAB := 0.52
const OVER := 1.12
const DOWN := 1.36
const BLOW := 2.4

## His ultimate: when he takes off, how fast and how long he flies, and when it all goes up.
const OFF := 0.95
const FAST := 44.0
const FLIES := 0.55
const GRASP := 2.5 ## Metres round his fist in which he takes people along.
const SLAM := OFF + FLIES + 0.04 ## Something stops him, or he runs out of fuel and it blows right there.
const BOOM := SLAM + 0.3 ## If it was a wall, it blows now.

var _beam_air: Clip


func setup() -> void:
	guest("THE DROYD", "Half man. Fully upgraded.", "Heavy", Weight.HEAVY, Color("ff4530"), 1.98, 0.47)
	sounds = {"punch": "sfx/cyborg/press", "punch_heavy": "sfx/cyborg/hit", "launch": "", "dash": "sfx/cyborg/burst", "whoosh": "sfx/cyborg/servo", "jump": "sfx/cyborg/jump", "land": "sfx/cyborg/land",
		"step": "sfx/cyborg/step", "ult_start": ""} # Nobody but him sounds like steel, pistons and jets. His ultimate has the turbine for a fanfare.
	gait = {"stride": 2.5, "lean": 9.0, "twist": 7.0, "lift": 0.06, "arm": 40.0}
	attack = [_piston(0), _piston(1)]
	special = _reactor_bomb()
	trick = _jet_pack()
	power = _fent_reactor()
	gadget = _plasma_beam()
	ult = Arts.shout(Arts.tune(Arts.ult(_terminal_velocity()), "ult_cyborg", 2.6), "TERMINAL VELOCITY", 0.0, 1.3)
	for m: Move in attack + [gadget]: # Whoever these kill falls down on the spot.
		m.drops = true


func dress(f: Fighter, body: Body) -> void:
	var eye := Node3D.new()
	body.socket("DEF-head").add_child(eye)
	eye.position = Vector3(0.042, 0.092, 0.13)
	f.set_meta("eye", eye)
	for m in body.materials:
		if m.resource_name.begins_with("gold"): # Real gold needs a room to mirror; out here it turns to cream.
			m.albedo_color = Color(0.74, 0.52, 0.14)
			m.metallic = 0.6
			m.roughness = 0.38
			m.metallic_specular = 0.6
		elif m.resource_name.begins_with("M_") and m.resource_name != "M_skin":
			m.albedo_color = Color(0.74, 0.75, 0.78) # Gunmetal, as in the owner's pictures.
	f.set_meta("reactor", Reactor.on(f, body))
	f.set_meta("cloud", Cloud.round(f))
	f.set_meta("jet_pack", JetPack.on_back(f, body))
	if f.arena: # Not in the menus.
		Seismic.rehearse(f.arena)


## The jet pack and the leaking reactor, on every machine. Who burns fuel and who is poisoned is up to his owner's.
func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var pack: Node3D = f.get_meta("jet_pack")
	var fent := f.has_buff("fent") and f.alive()
	(f.get_meta("cloud") as Node3D).on = fent
	if f.is_local and f.mem.get("jet", false) and Engine.get_physics_frames() - int(f.mem.get("jet_tick", 0)) > 1: # Hit, held, frozen or gone.
		_jets(f, false)
	var on: bool = f.mem.get("jet", false)
	var heat: float = f.mem.get("heat", 0.0)
	if on:
		heat += dt / FUEL
		f.mem.cool = 0.4
		if Engine.get_physics_frames() % 5 == 0:
			var i := Engine.get_physics_frames() / 5 % 2
			f.arena.fx.smoke(pack.nozzle(i) + Vector3.DOWN * 0.9, 0.22 + 0.2 * heat, Color(0.42, 0.42, 0.45, 0.16 + 0.3 * heat), 2, 0.7)
	else:
		f.mem.cool = float(f.mem.get("cool", 0.0)) - dt
		if f.mem.cool <= 0.0:
			heat -= dt / COOLS
	f.mem.heat = clampf(heat, 0.0, 1.0)
	pack.on = on
	pack.heat = f.mem.heat
	pack.blue = _blue(f)
	f.body.hang = _hanging(f) if on else {}
	if fent:
		_leak(f, dt)


## Hangs from the pack and leans where he is going.
func _hanging(f: Fighter) -> Dictionary:
	var v := f.velocity * f.body.global_basis
	var on_ := clampf(-v.z / 9.0, -1.0, 1.0)
	var side := clampf(v.x / 9.0, -1.0, 1.0)
	var bob := sin(Time.get_ticks_msec() * 0.006 + f.seat) * 3.0
	return {"hips": Vector3(24.0 * on_, 0, -16.0 * side), "spine": Vector3(8.0 * on_ + 2.0, 0, -4.0 * side), "chest": Vector3(-4, 0, 0), "head": Vector3(-22.0 * on_ - 2.0, 0, 8.0 * side),
		"arm_l": Vector3(-14.0 - bob, 34.0 + bob, 0), "arm_r": Vector3(-14.0 + bob, 34.0 - bob, 0), "fore_l": Vector3(34, 0, 0), "fore_r": Vector3(34, 0, 0),
		"leg_l": Vector3(12.0 - 16.0 * on_ + bob, 6, 0), "leg_r": Vector3(-4.0 - 16.0 * on_ - bob, 6, 0), "shin_l": Vector3(26.0 + 12.0 * on_, 0, 0), "shin_r": Vector3(38.0 + 12.0 * on_, 0, 0),
		"foot_l": Vector3(26, 0, 0), "foot_r": Vector3(30, 0, 0)}


## Hold jump and he flies. Owner's machine only: it says so to the others.
func drive(f: Fighter, dt: float) -> bool:
	var floor_now := f.is_on_floor()
	if floor_now or not f.mem.has("ground"):
		f.mem.ground = f.global_position.y
	if f.intent.pressed & Intent.JUMP:
		f.mem.jet_wait = 0.17 if f._coyote > 0.0 else 0.0 # Off the floor he jumps first; a tap is just a jump.
	f.mem.jet_wait = maxf(float(f.mem.get("jet_wait", 0.0)) - dt, 0.0)
	var good: bool = f.cooldowns[2] <= 0.0
	if good and not floor_now and f._coyote <= 0.0:
		f._air_jumps = 0 # The jets are his second jump. While they are too hot he has the usual one.
	var firing := f.cast != null and f.cast.slot == 5
	if firing and f._want(Intent.JUMP) and (floor_now or f._coyote > 0.0) and f.state == Fighter.S.FREE and not f.flag("root"): # Nothing else jumps out of a heavy move.
		f._buffer.erase(Intent.JUMP)
		f._coyote = 0.0
		f.velocity.y = Fighter.JUMP * f.stat("jump")
		f.arena.show_jump.rpc(f.seat, false)
	var busy := f.cast != null and not f.cast.slot in [0, 4, 5]
	var on: bool = f.intent.held & Intent.JUMP != 0 and good and not floor_now and f.mem.jet_wait <= 0.0 and f.state == Fighter.S.FREE and not busy and f.dodge_t <= 0.0 and not f.flag("root")
	if on and float(f.mem.get("heat", 0.0)) >= 1.0:
		on = false
		f.cooldowns[2] = OVERHEATED
		f.cooldown_full[2] = OVERHEATED
		f._air_jumps = 1
		f.arena.tell.rpc(f.seat, "hot", Vector3.ZERO, Vector3.ZERO)
	if on != f.mem.get("jet", false):
		_jets(f, on)
	if not on:
		return false
	f.mem.jet_tick = Engine.get_physics_frames()
	f._buffer.erase(Intent.JUMP)
	var room: float = float(f.mem.ground) + CEILING - f.global_position.y
	var top := CLIMB * f.stat("jump") * clampf(room / 2.5, 0.0, 1.0)
	if f.velocity.y > top:
		f.velocity.y = maxf(f.velocity.y - 28.0 * dt, top)
	else:
		f.velocity.y = move_toward(f.velocity.y, top, (62.0 if f.velocity.y < 0.0 else 34.0) * dt)
	var walk := (0.8 if firing else f.cast.move.walk) if f.cast else 1.0
	var flat := Vector3(f.velocity.x, 0, f.velocity.z)
	if f._dash_left > 0.0: # A punch pulls him along up here too.
		flat = Vector3(f._dash.x, 0, f._dash.z)
		f._dash_left -= dt
	else:
		flat = flat.move_toward(f.intent.move * speed * 1.2 * f.stat("speed") * maxf(walk, 0.5), 52.0 * f.stat("grip") * dt)
	f.velocity.x = flat.x
	f.velocity.z = flat.z
	f._fall = f.velocity.y
	return true


func _jets(f: Fighter, on: bool) -> void:
	f.mem.jet_tick = Engine.get_physics_frames()
	f.arena.tell.rpc(f.seat, "jet", Vector3(float(on), f.mem.get("heat", 0.0), 0), Vector3.ZERO)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	var pack: Node3D = f.get_meta("jet_pack")
	if what == "jet":
		f.mem.jet = a.x > 0.5
		f.mem.heat = clampf(a.y, 0.0, 1.0)
		if f.mem.jet:
			for i in 2:
				f.arena.fx.burst(pack.nozzle(i), {"count": 8, "dir": Vector3.DOWN, "spread": 22.0, "speed": 7.0, "color": Color(0.4, 1.4, 3.0) if _blue(f) else Color(2.6, 1.1, 0.3), "size": 0.2, "life": 0.2, "gravity": 0.0})
			Sfx.at("sfx/cyborg/jet_start", f.center(), -4.0)
		else:
			Sfx.at("sfx/cyborg/jet_stop", f.center(), -9.0)
	elif what == "caught":
		Sfx.at("sfx/cyborg/ult_grab", a, 3.0)
		f.arena.fx.sparks(a, Vector3.UP, JET, 22, 14.0)
		Reentry.shock(f.arena.fx, a, Vector3.UP, 3.0, 0.25, _blue(f))
	elif what == "crash" and f.cast and f.cast.slot == 3:
		var c := f.cast
		if b != Vector3.ZERO:
			c.data.wall = [a, b.normalized()]
		if c.t < SLAM: # On to that part of it.
			c.t = SLAM
			f.body.clip_t = SLAM - 0.02
		elif c.data.has("wall") and not c.data.has("blown"):
			_into_wall(c)
	elif what == "hot":
		f.mem.jet = false
		f.mem.heat = 0.0
		for i in 2:
			f.arena.fx.smoke(pack.nozzle(i), 0.55, Color(0.16, 0.15, 0.15, 0.5), 10, 1.3)
			f.arena.fx.sparks(pack.nozzle(i), Vector3.DOWN, JET, 10, 6.0)
		f.arena.fx.word("OVERHEATED", f.top() + Vector3.UP * 0.3, JET, 0.8, 0.8)
		Sfx.at("sfx/cyborg/overheat", f.center(), 1.0)


func gauge(f: Fighter, slot: int) -> float:
	return f.mem.get("heat", 0.0) if slot == 2 else -1.0


## Computer players fly back from over the edge, and now and then up to somebody or across the room.
func bot_holds(f: Fighter) -> int:
	if f.cooldowns[2] > 0.0 or f.state != Fighter.S.FREE:
		return 0
	var heat: float = f.mem.get("heat", 0.0)
	var over := f.arena.ray(f.global_position + Vector3.UP * 0.3, f.global_position + Vector3.DOWN * 14.0).is_empty()
	if over:
		return Intent.JUMP if f.velocity.y < 1.0 or f.global_position.y < float(f.mem.get("ground", 0.0)) + 2.0 else 0
	var up := float(f.bot.memo.get("up", 0.0))
	return Intent.JUMP if up > 0.0 and f.global_position.y < float(f.mem.get("ground", f.global_position.y)) + up and heat < 0.92 else 0


## Up in the air as long as the jets allow, burning whoever is below. The reactor goes in before he does, and the big one waits until somebody
## stands right in its way.
func habits(f: Fighter, b: Bot) -> void:
	var heat: float = f.mem.get("heat", 0.0)
	var jets: bool = f.cooldowns[2] <= 0.0
	var fent := f.has_buff("fent")
	var beam := b.doing(5)
	var ready_beam := b.wait_for(5) < 0.6
	b.tilt = 1.35
	b.want = {3: 0.0, 1: 2.0}
	# Up: to burn them from there, and now and then only to come down somewhere else.
	if float(b.memo.get("up", 0.0)) > 0.0:
		if not beam and (heat > 0.85 or f.arena.clock > float(b.memo.get("up_till", 0.0))) or not jets or (beam and heat > 0.92):
			b.memo.up = 0.0
	elif jets and heat < 0.25 and f.cast == null and f.is_on_floor() and b.sight and b.far < 18.0 and (ready_beam or b.chance(0.12)):
		b.memo.up = randf_range(4.5, 6.5)
		b.memo.up_till = f.arena.clock + (1.7 if ready_beam else randf_range(0.8, 1.5))
		f._buffer[Intent.JUMP] = 0.1
	var above := f.global_position.y - b.goal.global_position.y
	if float(b.memo.get("up", 0.0)) > 0.0 or beam:
		b.keep = Vector2(4.5, 9.0)
		b.want[5] = 30.0 if above > 2.6 else 0.0
		b.from[5] = Vector2(2.5, 22.0)
		b.want[1] = 0.0
		b.want[4] = 0.0
	else:
		b.want[5] = 0.0 if jets else 0.6
		b.want[4] = 6.0 if b.far > 4.0 and b.far < 15.0 else 0.4 # And then in.
	if fent:
		b.want[1] = 6.0
	# The ultimate.
	if b.doing(3) and f.cast.t < OFF:
		b.stick()
		b.look = _meets(f, b.goal, OFF - f.cast.t)
		return
	if f.ult < 100.0:
		b.memo.erase("full")
		return
	b.memo.full = float(b.memo.get("full", 0.0)) + b.dt
	if _lined_up(f, b):
		b.want[3] = 20.0
	elif b.memo.full > 2.0 and not beam and float(b.memo.get("up", 0.0)) <= 0.0:
		b.keep = Vector2(5.0, 12.0) # Looks for the line.


## Where they are going to be when his fist gets there.
static func _meets(f: Fighter, v: Fighter, wait: float) -> Vector3:
	var secs := wait + v.global_position.distance_to(f.global_position) / FAST
	return f.bot.at(v) + v.center() - v.global_position + (f.bot.seen(v)[2] as Vector3) * Vector3(1, 0, 1) * minf(secs, 1.0) * 0.8


## He flies flat and straight: they have to be as high as he is, not too close, with nothing in between, and not running across. The longer he
## has had to wait for that, the less he asks.
func _lined_up(f: Fighter, b: Bot) -> bool:
	if not b.sight or b.far < 3.5 or b.far > 17.0 or absf(b.to.y) > 1.6 or not f.grounded() or b.goal.untouchable():
		return false
	var there := _meets(f, b.goal, OFF)
	var way := (there - f.center()) * Vector3(1, 0, 1)
	if f.arena.wall_between(f.center(), f.center() + way):
		return false
	var across := absf((b.seen(b.goal)[2] as Vector3).dot(way.normalized().cross(Vector3.UP)))
	return b.busy(b.goal) or float(b.memo.get("full", 0.0)) > 7.0 or across < 2.0 + float(b.memo.get("full", 0.0)) * 0.7


## The reactor isn't tight. Everybody in the cloud loses a little, again and again.
func _leak(f: Fighter, dt: float) -> void:
	f.mem.leak = float(f.mem.get("leak", 0.0)) + dt
	if f.mem.leak < LEAKS:
		return
	f.mem.leak -= LEAKS
	for v in f.arena.targets(f):
		if v.global_position.distance_to(f.global_position) - v.radius() > Cloud.RADIUS or f.arena.wall_between(f.center(), v.center()):
			continue
		f.arena.fx.burst(v.center(), {"count": 9, "speed": 1.6, "box": 0.45, "color": Color(0.2, 1.3, 1.6, 0.8), "size": 0.13, "life": 0.6, "gravity": -3.0})
		f.arena.fx.smoke(v.center() + Vector3.UP * 0.3, 0.4, Color(0.15, 0.7, 0.8, 0.22), 3, 0.7)
		if f.is_local and not v.untouchable():
			f.arena.report_hit(f, v, {"dmg": LEAK / f.stat("damage"), "knock": 0.0, "stun": 0.0, "quiet": true, "flurry": true, "melee": false}, v.center() - f.center(), -1, f.mem.get("leak_id", 0))


# --- Built in --------------------------------------------------------------------------------------------------------

static func _bone(f: Fighter, bone: String) -> Vector3:
	var sk := f.body.poser.sk
	return sk.global_transform * sk.get_bone_global_pose(f.body.poser._find(bone)).origin


## Every lamp on him, 1 is as usual.
static func _shine(f: Fighter, much: float) -> void:
	f.set_meta("lamp_power", much) # fent_reactor.gd looks after them.


static func _jet(c: Cast, at: Vector3, dir: Vector3, size := 1.0) -> void:
	var blue := _blue(c.f)
	c.fx().burst(at, {"count": 4, "dir": dir, "spread": 9.0, "speed": 9.0 * size, "color": Color(0.25, 0.9, 2.6, 0.8) if blue else Color(2.2, 0.8, 0.2, 0.8), "size": 0.24 * size, "life": 0.2, "gravity": 0.0, "grow": 0.2})
	c.fx().burst(at, {"count": 2, "dir": dir, "spread": 5.0, "speed": 6.0 * size, "color": Color(1.4, 2.2, 2.8, 0.9) if blue else Color(2.6, 2.1, 1.4, 0.9), "size": 0.14 * size, "life": 0.12, "gravity": 0.0, "grow": 0.1})


static func _soles(c: Cast, size := 1.0) -> void:
	for s: String in ["DEF-foot.L", "DEF-foot.R"]:
		_jet(c, _bone(c.f, s), Vector3.DOWN, size)


## A sound that belongs to a move and ends with it, whatever ends it.
static func _hum(c: Cast, event: String, db := 0.0) -> void:
	_hush(c)
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/cyborg/" + event)
	p.bus = &"Sfx"
	p.volume_db = db
	p.unit_size = 14.0
	p.max_distance = 90.0
	c.f.add_child(p)
	p.position.y = 1.3
	p.play()
	c.data.hum = p


static func _hush(c: Cast) -> void:
	if is_instance_valid(c.data.get("hum")):
		c.data.hum.queue_free()
	c.data.erase("hum")


# --- Moves -----------------------------------------------------------------------------------------------------------

const FIRES := 0.27 ## When the piston goes off.


## The fist lands and stays there, and then the piston behind it goes off. Every punch hits twice.
func _piston(i: int) -> Move:
	var cocked := {"hips": [0, -10], "spine": [2, -10], "chest": [-2, -30], "head": [0, 38], "arm_r": [-44, 22], "fore_r": 128, "arm_l": [70, 14], "fore_l": 90}
	var lands := {"hips": [2, 8], "spine": [8, 8], "chest": [6, 14], "head": [-10, -22], "arm_r": [72, 30], "fore_r": 36, "arm_l": [10, 30], "fore_l": 110}
	# The arm swings out by as much as the shoulders turn in, or the fist would end up beside them instead of on them.
	var fires := {"hips": [4, 16], "spine": [10, 14], "chest": [8, 30], "head": [-12, -44], "arm_r": [102, 58], "fore_r": 0, "arm_l": [-34, 34], "fore_l": 118}
	var kicks := fires.merged({"chest": [2, 20], "spine": [4, 10], "arm_r": [108, 40], "fore_r": 34, "head": [-6, -28]}, true) # Its own recoil.
	var clip := Clip.make(0.62, [[0.0, {}], [0.09, cocked], [0.14, lands, "in"], [FIRES - 0.02, lands, "line"], [FIRES + 0.02, fires, "in"], [FIRES + 0.1, fires, "line"], [FIRES + 0.17, kicks], [0.62, {}]])
	var side := "L" if i == 1 else "R"
	return blow("Piston Fists", "Puts a fist on somebody. Then the piston behind it goes off.", "PISTON", 0.62, 0.46, 2.5, clip.mirrored() if i == 1 else clip) \
		.at(0.13, func(c: Cast) -> void:
			c.melee({"dmg": 2.6, "knock": 0.5, "lift": 0.0, "reach": 2.6, "arc": 90.0, "key": "press", "more": true, "sound": "sfx/cyborg/press"})
			c.sound("servo", -8.0)) \
		.during(FIRES - 0.05, FIRES + 0.1, func(c: Cast, _dt: float) -> void:
			var elbow := _bone(c.f, "DEF-forearm." + side)
			_jet(c, elbow, (elbow - _bone(c.f, "DEF-hand." + side)).normalized(), 0.9)) \
		.at(FIRES, func(c: Cast) -> void:
			c.melee({"dmg": 5.6, "knock": 11.0 if i == 1 else 6.0, "lift": 0.35, "reach": 2.9, "arc": 90.0, "key": "fire", "sound": "sfx/cyborg/hit"})
			var fist := _bone(c.f, "DEF-hand." + side)
			c.fx().burst(fist + c.flat() * 0.4, {"count": 12, "dir": c.flat(), "spread": 24.0, "speed": 13.0, "color": Color(2.4, 1.1, 0.4, 0.9), "size": 0.09, "stretch": 4.0, "life": 0.2, "gravity": 0.0})
			for way: float in [-1.0, 1.0]: # Steam out of both sides of the arm.
				c.fx().burst(_bone(c.f, "DEF-forearm." + side), {"count": 5, "dir": c.flat().rotated(Vector3.UP, way * 1.5) + Vector3.UP * 0.4, "spread": 14.0, "speed": 5.0, "color": Color(0.92, 0.94, 0.97, 0.5), "add": false, "size": 0.24, "life": 0.5, "gravity": -1.0, "grow": 2.4, "drag": 6.0})
			c.sound("fire", -1.0)
			c.f.body.squash(-0.12))


## Shown in the slot of E, but it isn't a button: see drive().
func _jet_pack() -> Move:
	return Move.new("Jet Pack", "Always on: hold jump to fly, let go to drop. Too long and it overheats.").with({"passive": true, "reach": 0.0, "icon": "JETS"})


## A wrestler's grab with a long wind-up. Over his head, onto the floor, a knee on their leg and both hands on their chest
## until the reactor blows, which sends him flying as well.
func _reactor_bomb() -> Move:
	var fists := {"fist_l": 0.3, "fist_r": 0.3}
	var wide := {"hips": [-4, 0], "spine": -10, "chest": -14, "head": [6, 0], "arm_l": [70, 82], "arm_r": [70, 82], "fore_l": 34, "fore_r": 34, "leg_l": [34, 16], "leg_r": [2, 20], "shin_l": 52, "shin_r": 44, "hips_at": [0, -0.16, -0.05]}
	var wider := wide.duplicate()
	wider.merge({"spine": -14, "chest": -20, "arm_l": [64, 100], "arm_r": [64, 100], "hips_at": [0, -0.22, -0.1]}, true)
	var dive := {"hips": [26, 0], "spine": 20, "chest": 12, "head": -44, "arm_l": [92, 14], "arm_r": [92, 14], "fore_l": 12, "fore_r": 12, "leg_l": [58, 8], "leg_r": [-34, 8], "shin_l": 60, "shin_r": 30, "foot_r": 30, "hips_at": [0, -0.16, 0.05]}
	var trip := {"hips": [30, 0], "spine": 30, "chest": 18, "head": -30, "arm_l": [60, 40], "arm_r": [40, 50], "fore_l": 20, "fore_r": 30, "leg_l": [66, 10], "leg_r": [-20, 12], "shin_l": 70, "shin_r": 40, "hips_at": [0, -0.24, 0.05]}
	var hoist := {"spine": -12, "chest": -14, "head": [-10, 0], "arm_l": [158, 12], "arm_r": [158, 12], "fore_l": 24, "fore_r": 24, "leg_l": [14, 18], "leg_r": [6, 20], "shin_l": 24, "shin_r": 24, "hips_at": [0, -0.06, 0]}
	var knee := {"hips": [16, 0], "spine": 26, "chest": 16, "head": [-20, 0], "arm_l": [66, 6], "arm_r": [66, 6], "fore_l": 8, "fore_r": 8, "leg_l": [92, 26], "leg_r": [20, 10], "shin_l": 100, "shin_r": 112, "foot_r": 40, "hips_at": [0, -0.5, 0.0]}
	var press := knee.duplicate()
	press.merge({"spine": 31, "chest": 20, "head": [-6, 10], "hips_at": [0, -0.53, 0.02]}, true)
	var flung := {"spine": -20, "chest": -16, "head": -20, "arm_l": [70, 90], "arm_r": [80, 84], "fore_l": 20, "fore_r": 26, "leg_l": [60, 22], "leg_r": [44, 20], "shin_l": 40, "shin_r": 60}
	for p: Dictionary in [wide, wider, dive, trip, hoist, knee, press, flung]:
		p.merge(fists)
	var all := BLOW + 0.85
	var miss := Clip.make(all, [[0.0, {}], [0.2, wide], [GRAB - 0.05, wider, "line"], [GRAB + 0.06, dive, "in"], [0.82, dive, "line"], [0.95, trip], [1.3, {}], [all, {}]], {"aims": false})
	var keys := [[0.0, dive], [GRAB + 0.2, dive], [OVER - 0.08, hoist], [OVER + 0.06, hoist, "line"], [DOWN, knee, "in"]]
	for i in 9: # Bears down on them, again and again, as it gets worse.
		keys.append([lerpf(DOWN + 0.1, BLOW - 0.03, (i + 1) / 9.0), press if i % 2 == 0 else knee])
	keys.append_array([[BLOW + 0.05, flung, "in"], [BLOW + 0.5, flung, "line"], [all, {}]])
	var got := Clip.make(all, keys, {"aims": false})
	var m := Move.new("Reactor Bomb", "Grabs and slams somebody, then kneels on their leg until his reactor blows and sends him flying too.").time(all, BLOW + 0.45) \
		.with({"cooldown": 10.0, "reach": 4.6, "walk": 0.12, "tough": true, "turn": false, "icon": "PIN", "anim": miss})
	m.during(0.0, GRAB, func(c: Cast, _dt: float) -> void: # The warning.
		c.data.way = c.flat()
		_face(c)
		_shine(c.f, 1.0 + 4.0 * c.t / GRAB)
		if Engine.get_physics_frames() % 3 == 0:
			for s: String in ["DEF-hand.L", "DEF-hand.R"]:
				c.fx().burst(_bone(c.f, s), {"count": 3, "speed": 1.2, "color": Color(0.3, 1.0, 2.8) if _blue(c.f) else Color(2.6, 0.5, 0.15), "size": 0.16, "life": 0.2, "gravity": -2.0}))
	m.at(0.0, func(c: Cast) -> void:
		c.data.pin = _pin()
		c.sound("hydraulic", 1.0, 0.85)
		c.sound("alarm", -2.0, 0.8)
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.4, _tint(c.f), 0.45))
	m.at(GRAB, func(c: Cast) -> void:
		c.dash(c.data.way * 19.0, 0.24, false)
		for i in 2:
			_jet(c, (c.f.get_meta("jet_pack") as Node3D).nozzle(i), -c.data.way, 1.5)
		c.fx().dust(c.f.global_position, 12, -c.data.way))
	m.during(GRAB, GRAB + 0.28, func(c: Cast, _dt: float) -> void:
		if not c.mine() or c.landed > 0:
			return
		var best: Fighter = null
		var near := 1.35
		for v in c.arena.targets(c.f):
			var d := v.global_position - c.f.global_position
			var far := Vector2(d.x, d.z).length() - v.radius() - c.f.radius()
			if absf(d.y) < 1.7 and far < near and (far < 0.2 or c.data.way.angle_to(Vector3(d.x, 0, d.z)) < 0.95) and v.state != Fighter.S.HELD and not c.arena.wall_between(c.f.center(), v.center()):
				best = v
				near = far
		if best and c.hit(best, {"dmg": 2.0, "knock": 0.0, "hold": BLOW - c.t + 0.4, "flurry": true, "key": "grab", "sound": "sfx/cyborg/clamp"}):
			c.dash(Vector3.ZERO, 0.02, false))
	m.during(GRAB, BLOW, func(c: Cast, dt: float) -> void:
		if c.t >= BLOW:
			return
		var who := Kit2.held(c)
		if who.is_empty():
			if c.t > 1.3 or c.data.has("got"): # Missed, or somebody pulled them out.
				c.finish()
			return
		if not c.data.has("got"):
			c.data.got = c.t
			c.f.body.play(got)
			c.f.body.clip_t = c.t
			c.sound("hydraulic", 0.0, 1.15)
		_face(c)
		if c.mine():
			c.f.velocity = Vector3(0, minf(c.f.velocity.y, 0.0) if c.t < DOWN - 0.1 else -20.0, 0)
		for v in who:
			_hold_down(c, v)
		if c.t > DOWN:
			_overload(c, (c.t - DOWN) / (BLOW - DOWN), dt))
	m.at(DOWN, func(c: Cast) -> void:
		if not c.data.has("got"):
			return
		var at: Vector3 = c.f.global_position + c.data.way * 1.1
		for v in Kit2.held(c):
			c.hit(v, {"dmg": 6.0, "knock": 0.0, "flurry": true, "key": "slam", "sound": "", "word": "SLAM!"})
		c.fx().dust(at, 22)
		c.fx().ring(at + Vector3.UP * 0.1, 3.0, Color("fff1da"), 0.3)
		c.f.body.squash(-0.3)
		c.sound("slam", 3.0)
		_hum(c, "overload", 1.0)
		for w: Variant in c.arena.views:
			w.shake_at(at, 0.4))
	for i in 7: # Warnings, quicker and quicker.
		var x := i / 7.0
		m.at(lerpf(DOWN + 0.08, BLOW, 1.0 - (1.0 - x) * (1.0 - x)), func(c: Cast) -> void:
			if c.data.has("got"):
				c.sound("alarm", -3.0, 0.9 + 0.08 * i)
				c.fx().ring(c.f.global_position + c.data.way * 0.8 + Vector3.UP * 0.12, 1.2 + 0.5 * i, _tint(c.f), 0.25))
	m.at(BLOW, func(c: Cast) -> void:
		if not c.data.has("got"):
			return
		_core(c, false)
		_hush(c)
		var way: Vector3 = c.data.way
		var at: Vector3 = c.f.global_position + way * 0.9 + Vector3.UP * 0.6
		for v in Kit2.held(c):
			c.hit(v, {"dmg": 20.0, "knock": 27.0, "lift": 0.6, "dir": way, "key": "boom", "word": "KABOOM!", "sound": ""})
		c.blast({"at": at, "radius": 4.2, "dmg": 10.0, "knock": 16.0, "lift": 0.55, "key": "boom", "sound": ""})
		var tint := _tint(c.f)
		c.fx().explosion(at, 4.6, JET if not _blue(c.f) else tint)
		c.fx().explosion(at + Vector3.UP * 1.2, 2.6, tint)
		c.fx().ring(at, 6.0, Color.WHITE, 0.3)
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 5.5, tint, 0.5)
		c.fx().smoke(at, 1.9, Color(0.16, 0.14, 0.14, 0.5), 18, 1.7)
		c.fx().burst(at, {"count": 26, "speed": 15.0, "color": Color(0.5, 1.6, 3.2) if _blue(c.f) else Color(3.0, 1.0, 0.2), "size": 0.16, "life": 0.9, "gravity": 20.0, "stretch": 2.0})
		c.sound("boom", 5.0)
		_shine(c.f, 1.0)
		c.dash(-way * 19.0, 0.75, true) # And off he goes himself.
		c.hop(14.0))
	m.during(BLOW, BLOW + 0.72, func(c: Cast, _dt: float) -> void: # Heels over head, once round.
		if not c.data.has("got"):
			return
		_flip(c.f, -360.0 * smoothstep(0.0, 1.0, (c.t - BLOW) / 0.7))
		if Engine.get_physics_frames() % 3 == 0:
			c.fx().smoke(c.f.center(), 0.4, Color(0.2, 0.18, 0.18, 0.4), 3, 0.8))
	m.after(func(c: Cast) -> void:
		_shine(c.f, 1.0)
		_hush(c)
		_core(c, false)
		if c.data.has("got"):
			_flip(c.f, 0.0)
		if c.t < BLOW: # Knocked off them: they are free.
			for v in Kit2.held(c):
				if v.is_local:
					v.state = Fighter.S.FREE
					v.held_by = null
		Kit2.let_go(c))
	return m


static func _tint(f: Fighter) -> Color:
	return Reactor.BLUE if _blue(f) else RED


## Turns him head over heels round his own middle.
static func _flip(f: Fighter, degrees: float) -> void:
	var b := Basis(Vector3.RIGHT, deg_to_rad(degrees))
	var mid := Vector3.UP * f.def.height * 0.5
	f.body.model.basis = b * Basis(Vector3.UP, PI) * Basis.from_scale(f.body.model.scale)
	f.body.model.position = mid - b * mid


## Read anew each time while the game runs from the project, so that a saved change shows at once.
static func _pin() -> PinPose:
	return ResourceLoader.load(PIN, "", ResourceLoader.CACHE_MODE_IGNORE if OS.has_feature("editor") else ResourceLoader.CACHE_MODE_REUSE) as PinPose


## Where the one he has is: across his hands over his head, then flat on their back across in front of him, head to his left,
## with a leg under his knee.
static func _hold_down(c: Cast, v: Fighter) -> void:
	var ahead := Basis(Vector3.UP, c.f.facing)
	var pin: PinPose = c.data.pin
	var half := v.def.height * 0.5
	var from := c.f.radius() + 0.55 # How far in front the hold point is, and 0.35 up.
	var up := smoothstep(float(c.data.got) + 0.05, OVER - 0.04, c.t)
	var down := clampf((c.t - OVER - 0.04) / (DOWN - OVER - 0.04), 0.0, 1.0)
	down *= down
	var over := Vector3(0, 2.25 - 0.35 - half, from) # Across his hands.
	var flat := Vector3(pin.side * v.def.height / 1.8, pin.up - 0.35 - half, from - pin.ahead)
	var at := (over * up).lerp(flat, down)
	at.y += sin(down * PI) * 0.25
	var shake := 0.0
	if c.t > DOWN:
		shake = 0.02 + 0.03 * (c.t - DOWN)
		at += Vector3(sin(c.t * 91.0), 0.0, cos(c.t * 77.0)) * shake
	Kit2.carry(c, v, ahead * at, Vector3(90.0 * up + pin.lean * down, rad_to_deg(c.f.facing - v.facing) + 180.0 + lerpf(90.0, pin.turn, down) * up, 0))


## The reactor in his chest on its way up: brighter, louder, and the air shakes.
static func _overload(c: Cast, x: float, _dt: float) -> void:
	_shine(c.f, 2.0 + 9.0 * x * (0.7 + 0.3 * sin(c.t * 60.0)))
	_core(c, true, x)
	var at := _bone(c.f, "DEF-spine.003")
	if Engine.get_physics_frames() % 4 == 0:
		c.fx().light(at, _tint(c.f), 3.0 + 9.0 * x, 6.0, 0.12)
		c.fx().sparks(at + c.data.way * 0.2, c.data.way + Vector3.UP, _tint(c.f), 3 + int(5 * x), 7.0)
	if Engine.get_physics_frames() % 7 == 0:
		c.fx().smoke(at, 0.3, Color(0.3, 0.28, 0.28, 0.3), 3, 0.9)
		for w: Variant in c.arena.views:
			w.shake_at(at, 0.05 + 0.08 * x)


## The ball of light that grows between them.
static func _core(c: Cast, on: bool, x := 0.0) -> void:
	if not on:
		if is_instance_valid(c.data.get("core")):
			c.data.core.queue_free()
		c.data.erase("core")
		return
	if not c.data.has("core"):
		var t := _tint(c.f)
		var n := Kit2.group([Kit2.part(Kit2.ball(1.0), Kit2.bubble(t, 1.0, 0.5), Vector3.ZERO, Vector3.ZERO, false), Kit2.part(Kit2.ball(0.45), Kit2.light_mat(t.lerp(Color.WHITE, 0.6), 2.5, 0.9), Vector3.ZERO, Vector3.ZERO, false)])
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		c.fx().add_child(n)
		c.data.core = n
	c.data.core.global_position = _bone(c.f, "DEF-spine.003") + c.data.way * 0.28 + Vector3.UP * 0.05
	c.data.core.scale = Vector3.ONE * (0.08 + 0.42 * x * x) * (1.0 + 0.12 * sin(c.t * 70.0))


## Out from behind his back, into the shoulder, and when it is empty out again and away with it.
func _fent_reactor() -> Move:
	# His hand really is where the canister is: these two were worked out for SOCKET and LEAN in fent_reactor.gd.
	var high := {"arm_r": [138.4, -26.9, -7.9], "fore_r": [30.5, 77.1], "hand_r": [-19.8, 16.4, -30.0], "fist_r": 0.8}
	var in_ := {"arm_r": [116.0, -19.3, -17.0], "fore_r": [77.4, 85.0], "hand_r": [-16.6, 37.6, -14.9], "fist_r": 0.8}
	var show := high.duplicate()
	show.merge({"spine": -4, "chest": [-6, 6], "head": [4, 16, 8], "arm_l": [10, 26], "fore_l": 60})
	var slam := in_.duplicate()
	slam.merge({"spine": 14, "chest": [12, -4], "head": [6, -12, 12], "arm_l": [6, 30], "fore_l": 84, "leg_l": [30, 12], "leg_r": [16, 14], "shin_l": 46, "shin_r": 38, "hips_at": [0, -0.12, 0], "fist_l": 1.0})
	var surge := in_.duplicate()
	surge.merge({"spine": -10, "chest": [-14, 0], "head": [-24, -8, 6], "arm_l": [-6, 52], "fore_l": 74, "leg_l": [16, 16], "leg_r": [8, 18], "shin_l": 22, "shin_r": 22, "hips_at": [0, -0.04, 0], "fist_l": 1.0})
	var shiver := surge.duplicate()
	shiver.merge({"chest": [-11, 4], "head": [-28, -3, 3], "arm_l": [-2, 57]}, true)
	var out := high.duplicate()
	out.merge({"spine": -2, "chest": [-4, -6], "head": [0, 4], "arm_l": [4, 34], "fore_l": 70, "fist_l": 1.0})
	var toss := {"spine": 2, "chest": [2, -26], "head": [-4, 22], "arm_r": [40, 84], "fore_r": 14, "fist_r": 0.2, "arm_l": [4, 34], "fore_l": 70, "fist_l": 1.0}
	var anim := Clip.make(1.85, [[0.0, {}], [0.16, {"chest": [4, -22], "head": [0, 14], "arm_r": [-38, 20], "fore_r": 74, "fist_r": 0.8}], [0.42, show], [0.5, show, "line"], [PLUGS, slam, "in"], [0.68, slam, "line"],
		[0.76, surge], [0.83, shiver], [0.9, surge], [0.97, shiver], [1.04, surge], [1.12, in_], [1.2, in_, "line"], [1.32, out], [1.46, toss, "in"], [1.6, toss, "line"], [1.85, {}]], {"aims": false})
	return Move.new("Fent Reactor", "A canister in the shoulder: harder, faster, higher, and a cloud that poisons everybody near him.").time(1.85, 1.5) \
		.with({"cooldown": 16.0, "reach": 14.0, "walk": 0.4, "tough": true, "icon": "REACTOR", "anim": anim}) \
		.at(0.16, func(c: Cast) -> void:
			c.f.get_meta("reactor").take()
			c.sound("take", -4.0)) \
		.at(PLUGS, func(c: Cast) -> void:
			c.f.get_meta("reactor").plug()
			c.f.body.squash(-0.16)
			c.sound("plug", 2.0)
			c.fx().sparks(_port(c.f), Vector3.UP, Reactor.BLUE, 12, 6.0)) \
		.during(PLUGS + 0.06, 1.02, func(c: Cast, _dt: float) -> void: # It runs into him.
			c.f.get_meta("reactor").filling = clampf((c.t - PLUGS - 0.06) / 0.36, 0.0, 1.0)
			if Engine.get_physics_frames() % 5 == 0:
				c.fx().burst(_port(c.f), {"count": 4, "dir": Vector3.UP, "spread": 60.0, "speed": 2.4, "color": Color(0.4, 1.3, 3.0), "size": 0.07, "life": 0.3, "gravity": 4.0})) \
		.at(PLUGS + 0.08, func(c: Cast) -> void: c.sound("fill", -2.0)) \
		.at(FUSED, func(c: Cast) -> void:
			c.f.mem.leak_id = c.id
			c.f.buff("fent", FENT_FOR, {"damage": 1.3, "speed": 1.35, "jump": 1.3, "quick": 1.4, "color": Reactor.BLUE})
			c.fx().word("REACTOR ONLINE", c.f.top() + Vector3.UP * 0.35, Reactor.BLUE, 1.1, 0.9)
			c.fx().light(c.f.center(), Reactor.BLUE, 10.0, 9.0, 0.5)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 3.6, Reactor.BLUE, 0.45)
			c.fx().ring(c.f.center(), 2.0, Reactor.BLUE, 0.3)
			c.fx().dust(c.f.global_position, 14)
			c.f.body.squash(0.2)
			c.sound("online", 2.0)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.25)) \
		.at(1.2, func(c: Cast) -> void:
			c.f.get_meta("reactor").pull()
			c.fx().smoke(_port(c.f), 0.25, Color(0.7, 0.85, 1.0, 0.4), 8, 0.6)
			c.sound("pull", -3.0)) \
		.at(1.44, func(c: Cast) -> void:
			var side := c.flat().cross(Vector3.UP)
			c.f.get_meta("reactor").toss(side * 4.0 - c.flat() * 0.8 + Vector3.UP * 3.0)
			c.sound("servo", -8.0, 1.1)) \
		.after(func(c: Cast) -> void: c.f.get_meta("reactor").away())


## Where the canister goes in, wherever his shoulder is right now.
static func _port(f: Fighter) -> Vector3:
	var p := f.body.poser
	var b := p._find("DEF-spine.003")
	return p.sk.global_transform * p.sk.get_bone_global_pose(b) * (p.sk.get_bone_global_rest(b).affine_inverse() * Reactor.SOCKET)


static func _blue(f: Fighter) -> bool:
	return f.get_meta("reactor").level > 0.5


## A needle of plasma out of the eye that isn't his. He walks slowly behind it, or flies: his jets still work. What it touches glows
## on, and when he is done all of that blows up at once.
func _plasma_beam() -> Move:
	const TICK := 0.1
	var brace := {"spine": 14, "chest": [8, -4], "head": [-20, 4], "arm_l": [-30, 40], "arm_r": [-30, 40], "fore_l": 46, "fore_r": 46, "fist_l": 1.0, "fist_r": 1.0, "leg_l": [34, 14], "leg_r": [-18, 16], "shin_l": 44, "shin_r": 26, "hips_at": [0, -0.13, 0]}
	var shake := brace.duplicate()
	shake.merge({"spine": 12, "chest": [6, -4], "head": [-16, 4], "arm_l": [-33, 43], "arm_r": [-33, 43]}, true)
	var spent := brace.duplicate() # The kick is gone: he sags forward, then straightens up.
	spent.merge({"spine": 22, "chest": [16, -4], "head": [2, 0], "arm_l": [-8, 24], "arm_r": [-8, 24], "fore_l": 26, "fore_r": 26}, true)
	var keys := [[0.0, {}], [0.3, {"spine": -6, "chest": [-8, -4], "head": [-2, 4], "arm_l": [-14, 40], "arm_r": [-14, 40], "fore_l": 60, "fore_r": 60, "leg_l": [30, 14], "leg_r": [-10, 16], "shin_l": 40, "shin_r": 30, "hips_at": [0, -0.1, 0]}], [LIT, brace, "in"]]
	for i in 26:
		keys.append([LIT + 0.1 * (i + 1), shake if i % 2 == 0 else brace])
	keys.append([DARK + 0.2, spent])
	keys.append([DARK + 0.5, {}])
	var stand := Clip.make(DARK + 0.5, keys)
	_beam_air = Clip.make(DARK + 0.5, keys.map(func(e: Array) -> Array: # The same without legs: those hang from the jets.
		var p := {}
		for j: String in e[1]:
			if not Poser.LOWER.has(j):
				p[j] = e[1][j]
		return [e[0], p, e[2] if e.size() > 2 else "snap"]))
	var m := Move.new("Plasma Beam", "A needle of white heat out of his eye. Jets work meanwhile. The burns it leaves all blow up at once when it is over.").time(DARK + 0.5, DARK + 0.15) \
		.with({"cooldown": 12.0, "reach": 20.0, "reach_min": 2.5, "walk": 0.3, "turn": false, "tough": true, "icon": "BEAM", "anim": stand})
	m.at(0.0, func(c: Cast) -> void:
		_hum(c, "beam_charge", 1.0))
	m.during(0.0, LIT, func(c: Cast, _dt: float) -> void:
		var eye: Vector3 = (c.f.get_meta("eye") as Node3D).global_position
		c.data.way = (c.arena.aim_point(c.f, 26.0) - eye).normalized()
		_face(c)
		_shine(c.f, 1.0 + 5.0 * c.t / LIT)
		var x := c.t / LIT
		c.fx().burst(eye, {"count": 2, "speed": 0.6, "color": Color(0.4, 1.4, 3.2) if _blue(c.f) else Color(3.0, 0.7, 0.2), "size": 0.08 + 0.5 * x, "life": 0.09, "gravity": 0.0})
		if Engine.get_physics_frames() % 2 == 0: # Drawn in from all round.
			var off := Vector3(c.rng.randf_range(-1, 1), c.rng.randf_range(-1, 1), c.rng.randf_range(-1, 1)).normalized() * 0.8
			c.fx().burst(eye + off, {"count": 2, "dir": -off, "spread": 4.0, "speed": 4.5, "drag": 0.0, "color": Color(0.4, 1.4, 3.2) if _blue(c.f) else Color(3.0, 0.9, 0.3), "size": 0.05, "stretch": 4.0, "life": 0.18, "gravity": 0.0}))
	m.at(LIT, func(c: Cast) -> void:
		var blue := _blue(c.f)
		c.data.beam = Plasma.make(c.fx(), blue)
		c.data.beam.who = c.f
		c.data.trail = Trail.make(c.fx(), blue)
		c.data.burnt = {}
		var trail: Node3D = c.data.trail
		c.thing({"at": c.f.global_position, "life": 20.0, "tick": _smoulder, "end": func(_t: Thing) -> void:
			if is_instance_valid(trail):
				trail.queue_free(), "gone": func(_t: Thing) -> void:
			if is_instance_valid(trail):
				trail.queue_free()})
		c.f.body.squash(-0.15)
		c.sound("beam_start", 3.0)
		for w: Variant in c.arena.views:
			w.shake_at(c.f.center(), 0.45))
	m.during(0.0, DARK + 0.5, func(c: Cast, _dt: float) -> void: # Legs apart on the floor, hanging in the air.
		if c.f.body.clip in [stand, _beam_air]:
			c.f.body.clip = _beam_air if c.f.mem.get("jet", false) or not c.f.grounded() else stand)
	m.during(LIT, DARK, func(c: Cast, dt: float) -> void: _stream(c, dt))
	m.every(LIT + 0.06, TICK, 25, func(c: Cast, i: int) -> void:
		if not c.mine() or not c.data.has("path"):
			return
		var last := i == 24
		for v in c.arena.targets(c.f):
			if _off_path(c.data.path, v) > 0.32 + v.radius():
				continue
			# It shoves them a little now and then; the rest only burns.
			c.hit(v, {"dmg": 1.15, "knock": 12.0 if last else (2.0 if i % 4 == 0 else 0.0), "stun": 0.1, "melee": false, "fire": true, "flurry": not last, "quiet": not last and i % 4 != 0, "sound": "sfx/cyborg/burn", "dir": c.data.way, "key": "e%d" % i}))
	m.at(DARK, _cut_beam)
	m.during(DARK, DARK + 0.45, func(c: Cast, _dt: float) -> void: # The eye cools down and smokes.
		var x := (c.t - DARK) / 0.45
		_face(c)
		_shine(c.f, lerpf(6.0, 1.0, x))
		if Engine.get_physics_frames() % 4 == 0:
			c.fx().smoke((c.f.get_meta("eye") as Node3D).global_position + Vector3.UP * 0.05, 0.13, Color(0.5, 0.47, 0.46, 0.4), 2, 0.9))
	m.after(func(c: Cast) -> void:
		_shine(c.f, 1.0)
		_hush(c)
		_cut_beam(c))
	return m


## The power goes, at the end or because something ended it.
static func _cut_beam(c: Cast) -> void:
	if c.data.has("cut") or not is_instance_valid(c.data.get("beam")):
		return
	c.data.cut = true
	var eye: Node3D = c.f.get_meta("eye")
	c.data.beam.go(eye)
	c.sound("beam_end", 1.0)
	c.fx().sparks(eye.global_position, c.data.way, Reactor.BLUE if _blue(c.f) else JET, 14, 7.0)
	for w: Variant in c.arena.views:
		w.shake_at(eye.global_position, 0.2)


## One tick of the beam: turn it toward his aim, find out where it gets to, and burn what is there.
static func _stream(c: Cast, dt: float) -> void:
	if not is_instance_valid(c.data.get("beam")):
		return
	var eye: Vector3 = (c.f.get_meta("eye") as Node3D).global_position
	var way: Vector3 = c.data.way
	var want := (c.arena.aim_point(c.f, 26.0) - eye).normalized()
	var off := way.angle_to(want)
	if off > 0.0005:
		way = way.slerp(want, minf(1.0, deg_to_rad(SWING) * dt / off)).normalized()
	c.data.way = way
	_face(c)
	_shine(c.f, 6.0 + 2.0 * sin(c.t * 50.0))
	var t := c.t - LIT
	var far := minf(26.0, 0.5 + t * Plasma.SPEED)
	var stop := c.arena.ray(eye, eye + way * far)
	if not stop.is_empty():
		far = eye.distance_to(stop.position)
	var path := PackedVector3Array([eye, eye + way * far])
	c.data.path = path
	c.data.beam.shine(eye, way, far, Vector3.ZERO if stop.is_empty() else stop.normal, t)
	var hot := Color(0.6, 1.8, 4.2) if _blue(c.f) else Color(4.2, 1.5, 0.35)
	var n := Engine.get_physics_frames()
	if not stop.is_empty():
		c.data.trail.touch(stop.position, stop.normal)
		if n % 2 == 0: # Cuts like a torch: hard thin sparks, thrown off the surface.
			c.fx().burst(stop.position + stop.normal * 0.05, {"count": 12, "dir": way.bounce(stop.normal) + stop.normal * 0.4, "spread": 46.0, "speed": 17.0, "color": hot, "size": 0.045, "life": 0.45, "gravity": 22.0, "stretch": 8.0})
		if n % 5 == 0:
			c.fx().smoke(stop.position + stop.normal * 0.2, 0.45, Color(0.16, 0.14, 0.14, 0.3), 3, 1.0)
	if n % 10 == 0:
		for w: Variant in c.arena.views:
			w.shake_at(eye, 0.09)
	for v in c.arena.enemies(c.f):
		if _off_path(path, v) < 0.32 + v.radius() and not v.untouchable():
			c.data.burnt[v] = true
			if n % 3 == 0:
				c.fx().burst(v.center() - way * v.radius(), {"count": 11, "dir": -way + Vector3.UP * 0.4, "spread": 60.0, "speed": 13.0, "color": hot, "size": 0.05, "life": 0.4, "gravity": 18.0, "stretch": 7.0})


static func _off_path(path: PackedVector3Array, v: Fighter) -> float:
	var best := INF
	for i in path.size() - 1:
		best = minf(best, v.off_line(path[i], path[i + 1]))
	return best


## The burns: they wait for the beam to end, heat up, and blow.
static func _smoulder(th: Thing, dt: float) -> void:
	var c := th.cast
	var trail: Node3D = c.data.trail
	var burnt: Dictionary = c.data.burnt
	if not c.done:
		trail.burn(dt, 0.0)
		return
	if trail.spots.is_empty() and burnt.is_empty():
		th.finish()
		return
	if not th.mem.has("lit"):
		th.mem.lit = 0.0
		var spot: Vector3 = trail.spots[trail.spots.size() / 2] if not trail.spots.is_empty() else th.global_position # Out there, not where he stood.
		Sfx.at("sfx/cyborg/fuse", spot, 0.0)
	th.mem.lit += dt
	var x := clampf(th.mem.lit / FUSE, 0.0, 1.0)
	trail.burn(dt, x * x)
	var who: Array = burnt.keys().filter(func(v: Variant) -> bool: return is_instance_valid(v) and v.alive())
	var fx := c.arena.fx
	if Engine.get_physics_frames() % 4 == 0:
		for v: Fighter in who: # They glow as well.
			fx.burst(v.center(), {"count": 6, "speed": 1.8, "box": 0.4, "color": Color(0.4, 1.4, 3.2) if _blue(c.f) else Color(3.2, 0.9, 0.15), "size": 0.1 + 0.16 * x, "life": 0.35, "gravity": -4.0})
			fx.light(v.center(), JET, 2.0 + 5.0 * x, 3.5, 0.1)
		if not trail.spots.is_empty():
			var s: int = randi() % trail.spots.size()
			fx.sparks(trail.spots[s], trail.normals[s], JET, 3 + int(5 * x), 5.0)
	if x < 1.0:
		return
	var tint := Reactor.BLUE if _blue(c.f) else JET
	var places: Array = trail.apart(1.7)
	for i in mini(places.size(), 14):
		var at: Vector3 = places[i][0] + places[i][1] * 0.4
		if i < 6:
			fx.explosion(at, 1.9, tint)
		else:
			fx.burst(at, {"count": 16, "speed": 9.0, "color": Color(3.0, 1.2, 0.3), "size": 0.6, "life": 0.3, "gravity": 0.0, "drag": 12.0})
			fx.smoke(at, 1.2)
		if i < 4:
			Sfx.at("sfx/cyborg/blast", at, 1.0 if i == 0 else -7.0, randf_range(0.85, 1.2))
	for v: Fighter in who:
		fx.explosion(v.center(), 1.9, tint)
		if places.is_empty():
			Sfx.at("sfx/cyborg/blast", v.center(), 1.0)
	if c.mine():
		for v in c.arena.targets(c.f):
			var near := INF
			var from := v.center()
			for s: Vector3 in trail.spots:
				if s.distance_to(v.center()) < near:
					near = s.distance_to(v.center())
					from = s
			if near < 1.9 + v.radius() or v in who:
				c.hit(v, {"dmg": 7.5, "knock": 14.0, "lift": 0.65, "melee": false, "fire": true, "key": "after", "word": "BOOM!", "sound": "sfx/cyborg/hit", "dir": v.center() - from if near < 1.9 + v.radius() else c.data.way})
	th.finish()


## Every jet he has lights up; then he is a missile himself, and the air in front of him burns. Whoever he meets comes along. If a wall
## is in the way he puts them into it, and it blows with them in between; otherwise it blows where he runs out.
func _terminal_velocity() -> Move:
	var fist := {"fist_l": 1.0, "fist_r": 1.0}
	var load_ := {"hips": [10, -16], "spine": [16, -14], "chest": [14, -26], "head": [-30, 48], "arm_r": [-40, 26], "fore_r": 100, "arm_l": [84, -10], "fore_l": 30, "leg_l": [62, 10], "shin_l": 84, "leg_r": [-14, 12], "shin_r": 62, "foot_r": 34, "hips_at": [0, -0.3, -0.12]}
	var tight := load_.duplicate()
	tight.merge({"spine": [20, -18], "chest": [18, -32], "head": [-36, 56], "hips_at": [0, -0.38, -0.2]}, true)
	var flying := {"hips": [58, 0], "spine": [8, 6], "chest": [4, 16], "head": [-52, -14], "arm_r": [164, 0], "fore_r": 0, "arm_l": [-14, 16], "fore_l": 14, "leg_l": [-6, 4], "shin_l": 8, "leg_r": [4, 4], "shin_r": 26, "foot_l": 40, "foot_r": 40, "hips_at": [0, 0.22, 0.1]}
	var done := {"spine": [16, 8], "chest": [14, 20], "head": [-22, -20], "arm_r": [106, 30], "fore_r": 6, "arm_l": [-30, 34], "fore_l": 40, "leg_l": [56, 8], "shin_l": 66, "leg_r": [-32, 10], "shin_r": 34, "foot_r": 30, "hips_at": [0, -0.22, 0.1]}
	var bears := done.duplicate()
	bears.merge({"spine": [24, 14], "chest": [20, 30], "arm_r": [114, 46], "fore_r": 0, "arm_l": [-44, 40], "hips_at": [0, -0.28, 0.24]}, true)
	for p: Dictionary in [load_, tight, flying, done, bears]:
		p.merge(fist)
	var all := BOOM + 0.75
	var m := Move.new("Terminal Velocity", "Every jet at once. He takes whoever is in front along, and if there is a wall, he puts them into it before it blows.").time(all, BOOM + 0.5) \
		.with({"reach": 16.0, "walk": 0.12, "turn": false, "hover": true, "icon": "TERMINAL",
			"anim": Clip.make(all, [[0.0, {}], [0.25, load_], [OFF - 0.04, tight, "line"], [OFF + 0.05, flying, "in"], [SLAM - 0.02, flying, "line"], [SLAM + 0.04, done, "in"], [BOOM - 0.02, bears, "line"], [BOOM + 0.06, done], [BOOM + 0.4, done, "line"], [all, {}]], {"aims": false})})
	m.during(0.0, OFF, func(c: Cast, _dt: float) -> void:
		var x := c.t / OFF
		c.data.way = c.flat()
		_face(c)
		_shine(c.f, 1.0 + 5.0 * x)
		var elbow := _bone(c.f, "DEF-forearm.R")
		var n := Engine.get_physics_frames()
		if n % 2 == 0:
			_jet(c, elbow, -c.flat(), 0.4 + x)
			_soles(c, 0.3 + 0.8 * x)
			Reentry.inhale(c.fx(), c.f.center(), x, _blue(c.f))
		if n % 12 == 0:
			c.fx().dust(c.f.global_position, 5 + int(6 * x), -c.flat())
			c.fx().light(elbow, _flame(c), 3.0 + 8.0 * x, 7.0, 0.25)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.center(), 0.05 + 0.12 * x))
	for i in 5: # Warnings, quicker and quicker.
		m.at([0.05, 0.32, 0.54, 0.7, 0.82][i], func(c: Cast) -> void: c.sound("alarm", -4.0, 0.9 + 0.1 * i))
	m.at(0.0, func(c: Cast) -> void: _hum(c, "ult_spool", 3.0))
	m.at(OFF, func(c: Cast) -> void:
		_hush(c)
		var way: Vector3 = c.data.way
		var from := c.f.center()
		c.dash(way * FAST, FLIES, false)
		c.hop(2.0)
		c.data.shell = Reentry.fly(c.f, way, _blue(c.f))
		c.fx().explosion(c.f.global_position + Vector3.UP * 0.5 - way * 0.8, 2.6, _flame(c))
		for i in 3: # The sound barrier.
			Reentry.shock(c.fx(), from - way * 1.1 * i, way, 6.0 - 1.4 * i, 0.45 + 0.1 * i, _blue(c.f))
		if c.f.grounded():
			Seismic.hit(c.arena, c.f.global_position, Vector3.UP, 2.6, 0.2)
		for w: Variant in c.arena.views:
			w.shake_at(from, 0.6)
		c.sound("ult_launch", 5.0))
	m.during(OFF, SLAM, func(c: Cast, _dt: float) -> void: _fly(c))
	m.at(SLAM, func(c: Cast) -> void:
		if is_instance_valid(c.data.get("shell")):
			c.data.shell.stop()
		if c.data.has("wall"):
			_into_wall(c)
		else:
			_blow_up(c))
	m.during(SLAM, BOOM, func(c: Cast, _dt: float) -> void: # Grinds them into it, every jet still on.
		if not c.data.has("wall"):
			return
		var way: Vector3 = c.data.way
		_face(c)
		_jet(c, c.f.center() - way * 0.9, -way, 2.4)
		_soles(c, 1.0)
		if Engine.get_physics_frames() % 2 == 0:
			c.fx().sparks(c.data.wall[0], c.data.wall[1], _flame(c), 14, 15.0)
			for w: Variant in c.arena.views:
				w.shake_at(c.data.wall[0], 0.16))
	m.at(BOOM, func(c: Cast) -> void:
		if c.data.has("wall"):
			_blow_up(c))
	m.after(func(c: Cast) -> void:
		if is_instance_valid(c.data.get("shell")):
			c.data.shell.stop()
		_hush(c)
		_shine(c.f, 1.0))
	return m


static func _flame(c: Cast) -> Color:
	return Reactor.BLUE if _blue(c.f) else JET


## One tick of the flight. His owner's machine takes people along and says when something is in the way.
static func _fly(c: Cast) -> void:
	_face(c)
	var f := c.f
	var way: Vector3 = c.data.way
	_jet(c, f.center() - way * 0.9, -way, 2.2)
	_soles(c, 0.8)
	if Engine.get_physics_frames() % 5 == 0:
		Reentry.shock(c.fx(), f.center() - way * 0.5, way, 3.4, 0.35, _blue(f))
	if not c.mine() or c.t > SLAM - 0.03:
		return
	for v in c.blast({"at": f.center() + way * 1.0, "radius": GRASP, "dmg": 5.0, "knock": 0.0, "hold": BOOM - c.t + 0.4, "flurry": true, "key": "grab", "sound": ""}): # "caught" sounds.
		f.arena.tell.rpc(f.seat, "caught", v.center(), Vector3.ZERO)
	var room := 1.0 if Kit2.held(c).is_empty() else 1.9 # Between him and the wall, for whoever he brings.
	var step := FAST / Engine.physics_ticks_per_second
	var wall := c.arena.ray(f.center(), f.center() + way * (room + step))
	if not wall.is_empty() and wall.normal.y < 0.6 and way.dot(wall.normal) < -0.35:
		var left := f.center().distance_to(wall.position) - room
		if left > 0.0:
			f.global_position += way * left
		_stop(f, wall.position, wall.normal)
		return
	for i in f.get_slide_collision_count(): # Something the ray went over or past.
		var hit := f.get_slide_collision(i)
		if hit.get_normal().y < 0.5 and way.dot(hit.get_normal()) < -0.6 and hit.get_collider() is StaticBody3D and c.t > OFF + 0.05:
			_stop(f, hit.get_position(), hit.get_normal())
			return
	var ahead := f.global_position + way * 1.6 + Vector3.UP
	if c.arena.ray(ahead, ahead + Vector3.DOWN * 14.0).is_empty(): # The edge: he stops there, they don't.
		_stop(f, f.center() + way, Vector3.ZERO)


static func _stop(f: Fighter, at: Vector3, out: Vector3) -> void:
	f.dash(Vector3.ZERO, 0.6, false)
	f.velocity = Vector3.ZERO
	f.arena.tell.rpc(f.seat, "crash", at, out)


## The wall gives way before they do.
static func _into_wall(c: Cast) -> void:
	var at: Vector3 = c.data.wall[0]
	var out: Vector3 = c.data.wall[1]
	var who := Kit2.held(c)
	Seismic.hit(c.arena, at, out, 5.4 if who.is_empty() else 6.8, 0.75 if who.is_empty() else 1.0)
	c.sound("ult_slam", 6.0)
	c.fx().light(at + out, Color.WHITE, 30.0, 16.0, 0.12)
	Reentry.shock(c.fx(), at + out * 0.2, out, 8.0, 0.5, _blue(c.f))
	c.fx().burst(at, {"count": 40, "dir": out, "spread": 80.0, "speed": 24.0, "color": Reentry.hot(_blue(c.f)), "size": 0.07, "stretch": 9.0, "life": 0.6, "gravity": 18.0})
	c.f.body.squash(-0.35)
	c.f.freeze = maxf(c.f.freeze, 0.09 if who.is_empty() else 0.17) # The whole world stops on it for a moment.
	for v in who:
		v.freeze = maxf(v.freeze, 0.17)
		v.body.squash(-0.6)
		if c.mine():
			c.hit(v, {"dmg": 24.0, "knock": 1.0, "hold": BOOM - SLAM + 0.5, "dir": out, "key": "wall", "word": "CRUNCH!", "sound": ""})


static func _blow_up(c: Cast) -> void:
	if c.data.has("blown"):
		return
	c.data.blown = true
	var way: Vector3 = c.data.way
	var walled: bool = c.data.has("wall")
	var out: Vector3 = c.data.wall[1] if walled else Vector3.ZERO
	var at: Vector3 = c.data.wall[0] + out * 0.6 if walled else c.f.center() + way * 1.2
	if c.mine():
		var away := (out - out * Vector3.UP * out.y).normalized() if walled else way
		for v in Kit2.held(c):
			c.hit(v, {"dmg": 30.0 if walled else 42.0, "knock": 36.0 if walled else 32.0, "lift": 0.45, "dir": away, "key": "boom", "word": "BOOM!", "sound": ""})
	c.blast({"at": at + out * 0.6, "radius": 4.6, "dmg": 20.0, "knock": 20.0, "lift": 0.55, "key": "boom", "sound": ""})
	Reentry.blow(c.arena, at, out, _blue(c.f), 1.0 if walled else 0.85)
	if c.f.grounded():
		Reentry.shock(c.fx(), c.f.global_position + Vector3.UP * 0.12, Vector3.UP, 8.0, 0.55, _blue(c.f))
	c.f.body.squash(-0.25)
	c.sound("ult_boom", 6.0)


static func _face(c: Cast) -> void:
	c.f.facing = atan2(-c.data.way.x, -c.data.way.z)
