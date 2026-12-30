extends "res://src/roster/parts/guest.gd"
## Halo: battle rifle, energy sword, bubble shield, laser, plasma grenade, and the gravity hammer.

const TwoHander := preload("res://src/roster/parts/two_hander.gd")

## How long the laser charges: as long as the charge can be heard in sfx/master_chief/laser.
const CHARGE := 2.5
const THROWS := [2, 5] ## The buttons he needs his left hand for.
## From sticking to going off: exactly as long as the whine in sfx/master_chief/grenade_fuse.
const FUSE := 1.0
const PLASMA := Color("49b8ff")
const RED := Color("ff1414")
const GRAVITY := Color("9cc2ff")
## The moment the hammer lands.
const LANDS := 0.3
## Up over the right shoulder, a held breath, and straight down into the floor. See two_hander.gd for the numbers.
const HAMMER_PATH := [[0.0, 58, Vector3(-0.12, 1.0, 0.34), 14], [0.13, 158, Vector3(-0.16, 1.58, 0.06), 20], [0.21, 176, Vector3(-0.16, 1.62, 0.0), 20], [0.25, 128, Vector3(-0.12, 1.66, 0.22), 14],
	[0.275, 58, Vector3(-0.07, 1.36, 0.5), 8], [LANDS, -31, Vector3(-0.02, 0.74, 0.6), 2], [0.35, -24, Vector3(-0.02, 0.8, 0.58), 2], [0.41, -31, Vector3(-0.02, 0.74, 0.6), 2],
	[0.64, -30, Vector3(-0.02, 0.75, 0.59), 2], [0.95, 58, Vector3(-0.12, 1.0, 0.34), 14]]


func setup() -> void:
	guest("MASTER CHIEF", "Finishing this fight. Then a drink.", "Shooter", Weight.HEAVY, Color("7fae4a"), 2.05, 0.5)
	stance = RIFLE
	sounds = {"punch": "sfx/master_chief/rifle_hit", "punch_heavy": "sfx/master_chief/shield_pop", "launch": "", "dash": "sfx/master_chief/thruster",
		"jump": "sfx/master_chief/jump", "land": "sfx/master_chief/land", "step": "sfx/master_chief/step", "ult_start": ""} # His ultimate has the choir.
	attack = [Arts.gun("Battle Rifle", "The BR: three rounds a pull, straight and far.", "BR", {"dmg": 1.49, "knock": 1.5, "speed": 95.0, "life": 0.5, "spread": 0.5, "scale": 0.7, "color": Color("ffd27a"), "shot_sound": "rifle", "one_sound": true, "barrel": 0.65}, 3, 0.06, 0.42)]
	gadget = Arts.shots("Plasma Grenade", "Sticks to whatever it touches, people too. A second later it goes off.", "STICKY", 6.0, {"made": Props.plasma_grenade, "color": Color("49b8ff"), "dmg": 4.0, "knock": 2.0, "speed": 24.0, "up": 3.0, "gravity": 14.0, "life": 4.0, "fuse": FUSE, "word": "STUCK!", "shot_sound": "grenade_toss", "sound": "sfx/master_chief/grenade_stick", "on_stick": _stuck, "on_tick": _glow,
		"blast": {"radius": 3.4, "dmg": 14.0, "knock": 16.0, "lift": 0.6, "sound": ""}}) # Silent here, or everybody it hits plays the bang once more.
	trick = _bubble()
	power = Arts.wield(_laser(), "laser", "rifle")
	special = Arts.wield(_sword(), "sword", "rifle")
	ult = Arts.wield(Arts.shout(Arts.hear(Arts.tune(Arts.ult(_hammer()), "ult_master_chief", 2.6), "hammer_grab", 0.0, -3.0), "GRAVITY HAMMER", 0.0, 1.3), "hammer", "rifle")

	attack[0].anim = BURST
	power.anim = _brace()
	gadget.anim = TOSS
	Arts.hear(gadget, "grenade_light")
	_in_left_hand(gadget, "grenade", 0.17)
	_in_left_hand(trick, "puck", 0.16)
	for m: Move in [special, power, ult]:
		m.after(func(c: Cast) -> void:
			if c.f.alive(): # The rifle is back in his hands.
				c.sound("rifle_back", -9.0))
	for m: Move in attack + [special, power]: # Whoever these kill falls down on the spot.
		m.drops = true


## Each round of the burst pushes him back a little. Arms: see long_gun.gd.
static var BURST := Clip.make(0.6, [[0.0, {}], [0.05, {"spine": [7, -14], "chest": [8, -17], "head": [2, 26, 7]}], [0.09, {"spine": [5, -13], "chest": [3, -14], "head": [5, 23, 7]}],
	[0.2, {"spine": [2, -12], "chest": [-1, -12], "head": [9, 20, 8]}, "line"], [0.36, {"spine": [6, -14], "chest": [6, -16], "head": [2, 25, 6]}], [0.5, {"spine": [6, -14], "chest": [6, -16], "head": [2, 25, 6]}], [0.6, {}]])
## Overarm with the left, the rifle stays in the right.
static var TOSS := Clip.make(0.5, [[0.0, {}], [0.11, {"spine": [-6, 8], "chest": [-10, 26], "head": [6, -28], "arm_l": [128, 52], "fore_l": 92, "fist_l": 0.7}],
	[0.17, {"spine": [12, -16], "chest": [14, -30], "head": [-14, 38], "arm_l": [112, 0], "fore_l": 8, "fist_l": 0.3}, "in"], [0.3, {"spine": [18, -20], "chest": [18, -34], "head": [-22, 44], "arm_l": [44, -26], "fore_l": 24, "fist_l": 0.2}], [0.5, {}]])
## Off the belt, and slammed on the floor in front of him.
static var DROP := Clip.make(0.4, [[0.0, {}], [0.08, {"spine": [-2, 0], "chest": [-6, 8], "head": [10, -4], "arm_l": [58, 26], "fore_l": 112, "fist_l": 0.8}],
	[0.16, {"spine": [30, -14], "chest": [24, -22], "head": [-22, 28], "arm_l": [56, 4], "fore_l": 4, "fist_l": 0.6}, "in"], [0.27, {"spine": [30, -14], "chest": [22, -22], "head": [-26, 28], "arm_l": [52, 10], "fore_l": 8, "fist_l": 0.0}], [0.4, {}]])
## Blade ahead, low and long, then across.
static var LUNGE := Clip.make(0.48, [[0.0, {}], [0.06, {"hips": [4, -10], "spine": [6, -10], "chest": [2, -34], "head": [-6, 50], "arm_r": [40, 62], "fore_r": 74, "arm_l": [60, 10], "fore_l": 70, "leg_l": [48, 6], "shin_l": 56, "leg_r": [-20, 8], "shin_r": 40, "foot_r": 20, "hips_at": [0, -0.1, 0]}],
	[0.12, {"hips": [10, 0], "spine": [16, -4], "chest": [10, -6], "head": [-24, 10], "arm_r": [114, 24], "fore_r": 6, "arm_l": [-10, 34], "fore_l": 50, "leg_l": [66, 6], "shin_l": 60, "leg_r": [-27, 8], "shin_r": 8, "foot_r": 38, "hips_at": [0, -0.2, 0.05]}, "line"],
	[0.24, {"hips": [10, 10], "spine": [16, 12], "chest": [10, 34], "head": [-22, -48], "arm_r": [110, -46], "fore_r": 16, "arm_l": [-34, 40], "fore_l": 36, "leg_l": [64, 6], "shin_l": 64, "leg_r": [-27, 8], "shin_r": 8, "foot_r": 38, "hips_at": [0, -0.22, 0.05]}, "in"],
	[0.36, {"hips": [8, 10], "spine": [14, 14], "chest": [8, 38], "head": [-18, -52], "arm_r": [100, -54], "fore_r": 26, "arm_l": [-28, 38], "fore_l": 40, "leg_l": [56, 6], "shin_l": 58, "leg_r": [-24, 8], "shin_r": 12, "foot_r": 32, "hips_at": [0, -0.18, 0.03]}], [0.48, {}]])


## Under the weight of the laser, leaning into it more and more, and shoved back when it goes off.
static func _brace() -> Clip:
	var up := {"spine": [6, -14], "chest": [5, -16], "head": [4, 26, 7]}
	var ready := {"spine": [12, -15], "chest": [10, -18], "head": [-6, 28, 9]}
	var kick := {"hips": [-3, 0], "spine": [-9, -10], "chest": [-12, -8], "head": [12, 18, 4]}
	return Clip.make(CHARGE + 0.75, [[0.0, {}], [0.2, up], [CHARGE, ready, "line"], [CHARGE + 0.06, kick], [CHARGE + 0.3, {"spine": [2, -13], "chest": [0, -14], "head": [4, 25, 7]}, "line"], [CHARGE + 0.5, up], [CHARGE + 0.75, {}]])


## Something his left hand holds from the start of a move until he lets go of it.
static func _in_left_hand(m: Move, what: String, until: float) -> void:
	m.at(0.0, func(c: Cast) -> void: (c.f.get_meta(what) as Node3D).visible = true)
	m.at(until, func(c: Cast) -> void: (c.f.get_meta(what) as Node3D).visible = false)
	m.after(func(c: Cast) -> void: (c.f.get_meta(what) as Node3D).visible = false)


## Drops the puck at his feet, and the dome comes up out of it.
func _bubble() -> Move:
	const R := 3.2
	return Move.new("Bubble Shield", "Drops a dome that nobody else can shoot into.").time(0.4, 0.32) \
		.with({"cooldown": 11.0, "reach": 9.0, "reach_min": 4.0, "walk": 0.45, "icon": "BUBBLE", "anim": DROP}) \
		.at(0.16, func(c: Cast) -> void:
			var ball := Kit2.part(Kit2.ball(R), Kit2.bubble(c.f.def.color.lerp(Color("ffc85a"), 0.6), 0.9), Vector3.ZERO, Vector3.ZERO, false)
			c.sound("bubble_up")
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position), "look": Kit2.group([ball, _puck()]), "life": 6.0, "tick": func(th: Thing, _dt: float) -> void:
				ball.scale = Vector3.ONE * minf(th.age * 6.0, 1.0)
				for s: Shot in c.arena.shots.values():
					if s.owner_f in c.arena.enemies(c.f) and s.global_position.distance_to(th.global_position) < R and s._flown > 0.5 and s.host == null:
						c.arena.fx.ring(s.global_position, 0.7, c.f.def.color, 0.2, s.global_position - th.global_position)
						Sfx.at("sfx/master_chief/bubble_block", s.global_position, -3.0)
						s.o.erase("blast") # Stopped, not set off.
						s.end(s.global_position, Vector3.UP),
				"end": func(th: Thing) -> void:
					c.arena.fx.ring(th.global_position + Vector3.UP, R, c.f.def.color, 0.3)
					Sfx.at("sfx/master_chief/bubble_down", th.global_position)}))


static func _puck() -> Node3D:
	return Kit.disc(0.3, 0.12, Kit.matte(Color("50545c"), 0.4))


## The plasma grenade has stuck: the rising whine, and on people no way to shake it off.
static func _stuck(s: Shot, v: Fighter) -> void:
	s.sound("sfx/master_chief/grenade_fuse", 3.0)
	if v == null: # On people the hit makes this sound.
		s.sound("sfx/master_chief/grenade_stick", -2.0)
	s.cast.arena.fx.ring(s.global_position, 0.8, PLASMA, 0.2)


## It burns brighter and brighter until it goes off. The bang belongs to its last tick: one that a bubble shield stops makes none.
static func _glow(s: Shot, dt: float) -> void:
	if s.life <= dt:
		Sfx.at("sfx/master_chief/grenade_boom", s.global_position)
	if not s.stuck or not is_instance_valid(s._look):
		return
	var x := clampf(1.0 - s.life / FUSE, 0.0, 1.0)
	var orb := s._look.get_child(0) as Node3D
	orb.scale = Vector3.ONE * (1.0 + 0.7 * x * x + 0.12 * sin(x * x * 90.0))
	var fx := s.cast.arena.fx
	if Engine.get_physics_frames() % 4 == 0:
		fx.burst(s.global_position, {"count": 3, "speed": 1.5 + 4.0 * x, "color": PLASMA.lerp(Color.WHITE, x * 0.6), "size": 0.08 + 0.12 * x, "life": 0.25, "gravity": -3.0})
		fx.light(s.global_position, PLASMA, 2.0 + 7.0 * x, 3.0 + 3.0 * x, 0.12)


## One swing, the way it falls in Halo 3: no time to see it coming, then the floor gives way.
func _hammer() -> Move:
	var up := {"hips": [-6, -8], "spine": [-12, -8], "chest": [-18, -22], "head": [12, 26], "leg_l": [36, 6], "shin_l": 44, "leg_r": [-16, 10], "shin_r": 18, "hips_at": [0, 0.03, -0.06], "fist_l": 1.0, "fist_r": 1.0}
	var down := {"hips": [16, 6], "spine": [30, 6], "chest": [26, 10], "head": [-36, -10], "leg_l": [64, 8], "shin_l": 74, "leg_r": [-22, 12], "shin_r": 10, "foot_r": 40, "hips_at": [0, -0.26, 0.12], "fist_l": 1.0, "fist_r": 1.0}
	return Move.new("Gravity Hammer", "One swing of a Brute chieftain's hammer. Gravity does the rest.").time(0.95, 0.8) \
		.with({"reach": 4.6, "lunge": 4.0, "walk": 0.25, "icon": "HAMMER",
			"anim": Clip.make(0.95, [[0.0, {}], [0.13, up], [0.21, up, "line"], [LANDS, down, "in"], [0.64, down, "line"], [0.95, {}]], {"aims": false})}) \
		.at(0.03, func(c: Cast) -> void: c.sound("hammer_swing", 3.0)) \
		.at(LANDS - 0.05, func(c: Cast) -> void: c.fx().slash(c.f, GRAVITY, 3.6, -100.0, 40.0, 86.0, 0.18, 0.5)) \
		.at(LANDS, func(c: Cast) -> void:
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.0)
			var mid := at + Vector3.UP * 0.8
			var blow := {"dmg": 40.0, "knock": 34.0, "lift": 0.55, "sound": "sfx/master_chief/hammer_hit"}
			if c.mine(): # Like blast(), but away from him: whoever stands close must not fly back over his head.
				for v in c.arena.targets(c.f):
					if v.center().distance_to(mid) - v.radius() <= 4.6 and not c.arena.wall_between(mid, v.center()):
						c.hit(v, blow)
				c.arena.whack(c.f, mid, 4.6, blow)
			c.sound("hammer", 4.0)
			c.fx().explosion(at + Vector3.UP * 0.4, 3.0, GRAVITY)
			c.fx().ring(at + Vector3.UP * 0.08, 6.2, GRAVITY, 0.4)
			c.fx().ring(at + Vector3.UP * 0.5, 4.6, Color.WHITE, 0.22)
			c.fx().burst(at + Vector3.UP * 0.2, {"count": 40, "dir": Vector3.UP, "spread": 70.0, "speed": 17.0, "color": Color(0.5, 0.47, 0.44, 0.9), "add": false, "size": 0.2, "life": 0.9, "gravity": 24.0, "grow": 0.6})
			c.fx().dust(at, 26)
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.6)
			c.f.body.squash(-0.3)) \
		.at(LANDS + 0.09, func(c: Cast) -> void: # The second wave.
			c.fx().ring(c.f.global_position + c.flat() * 2.0 + Vector3.UP * 0.15, 7.6, Color(GRAVITY, 0.6), 0.5))


## A thin sight while it charges, then one thick red beam. Charge and shot are one recording, so it runs exactly with the move.
## It burns for a moment, but only the first instant hurts.
func _laser() -> Move:
	return Move.new("Spartan Laser", "A red dot, a rising whine, then a hole in everything.").time(CHARGE + 0.75, CHARGE + 0.4) \
		.with({"cooldown": 8.0, "reach": 34.0, "reach_min": 5.0, "walk": 0.45, "tough": true, "icon": "LASER"}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.noise = _play(c.f, "sfx/master_chief/laser", -3.0)) \
		.after(func(c: Cast) -> void:
			if c.t < CHARGE and is_instance_valid(c.data.get("noise")): # Knocked out of it: no shot, so no bang either.
				c.data.noise.queue_free()) \
		.during(0.0, CHARGE, func(c: Cast, _dt: float) -> void:
			var from := _lens(c.f)
			var stop := c.arena.ray(from, c.arena.aim_point(c.f, 33.0))
			var x := c.t / CHARGE
			if is_instance_valid(c.data.noise) and absf(c.data.noise.get_playback_position() - c.t) > 0.12:
				c.data.noise.seek(c.t) # He was held up by a hit.
			c.fx().beam(from, stop.position if not stop.is_empty() else from + (c.arena.aim_point(c.f, 33.0) - from).limit_length(34.0), RED, 0.008 + 0.014 * x * x, 0.04)
			if c.rng.randf() < 0.3 + 0.5 * x:
				c.fx().burst(from, {"count": 2, "speed": 1.6, "color": RED, "size": 0.05 + 0.09 * x, "life": 0.18, "gravity": 0.0})) \
		.at(CHARGE, func(c: Cast) -> void:
			var from := c.f.muzzle()
			c.line({"from": from, "dir_line": c.arena.aim_point(c.f, 33.0) - from, "length": 34.0, "width": 0.55, "dmg": 24.0, "knock": 22.0, "melee": false})
			c.fx().light(_lens(c.f), RED, 9.0, 9.0, 0.5)
			c.fx().burst(c.data.line_end, {"count": 34, "speed": 11.0, "color": RED, "size": 0.2, "life": 0.6, "gravity": 7.0})
			c.f.body.squash(-0.2)) \
		.during(CHARGE, CHARGE + 0.5, func(c: Cast, _dt: float) -> void:
			if not c.data.has("beam"):
				c.data.beam = _beam(c.arena.fx)
			var x := (c.t - CHARGE) / 0.5
			var from := _lens(c.f)
			var d: Vector3 = c.data.line_end - from
			var fat := maxf(0.34 * (1.0 - x * x * x) * (1.0 + 0.07 * sin(c.t * 70.0)), 0.001)
			(c.data.beam as Node3D).global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(fat, d.length(), fat)), from + d * 0.5)) \
		.after(func(c: Cast) -> void:
			if c.data.has("beam"):
				c.data.beam.queue_free())


## One solid red beam with a hotter middle, a metre long and wide.
static func _beam(where: Node3D) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for layer: Array in [[1.0, Color(0.72, 0.0, 0.01, 0.75)], [0.7, Color(0.95, 0.0, 0.01, 0.9)], [0.22, Color(1.0, 0.22, 0.2, 1.0)]]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = layer[1]
		m.render_priority = n.get_child_count()
		n.add_child(Kit.shape(Kit2.tube(layer[0], layer[0], 1.0, 20), m))
	where.add_child(n)
	return n


## The front of the laser.
func _lens(f: Fighter) -> Vector3:
	var gun: Node3D = f.get_meta("laser")
	return gun.global_transform * Vector3(0, 0.175, 0.42)


## A lunge with one cut. It sounds different when it finds somebody: every machine hears about the hit in on_hit().
func _sword() -> Move:
	var fast := 26.0
	var secs := 0.28
	return Move.new("Energy Sword", "Lunges across the room with a sword made of light.").time(0.48, 0.36) \
		.with({"cooldown": 6.5, "reach": fast * secs, "walk": 0.0, "icon": "SWORD",
			"anim": LUNGE}) \
		.at(0.06, func(c: Cast) -> void: c.dash(c.flat() * fast, secs, false)) \
		.during(0.06, secs + 0.08, func(c: Cast, _dt: float) -> void:
			c.melee({"reach": 2.4, "arc": 170.0, "dmg": 12.0, "knock": 16.0, "lift": 0.55, "tag": "sword", "sound": "sfx/master_chief/sword_hit"})
			if int(c.t * 60.0) % 5 == 0:
				c.fx().sparks(c.f.global_position + Vector3.UP * 0.15, -c.flat() + Vector3.UP * 0.3, Color("7fd4ff"), 3, 6.0)) \
		.at(0.16, func(c: Cast) -> void:
			if not c.data.has("struck"): # The recording takes a moment to swell. Cut off again if he does hit somebody.
				c.data.miss = _play(c.f, "sfx/master_chief/sword_miss", 4.0)) \
		.at(0.14, func(c: Cast) -> void: c.fx().slash(c.f, Color("7fd4ff"), 3.0, -80.0, 80.0, 10.0))


func on_hit(f: Fighter, _victim: Fighter, tag: String) -> void:
	if tag == "sword" and f.cast:
		f.cast.data.struck = true
		if is_instance_valid(f.cast.data.get("miss")):
			f.cast.data.miss.queue_free()


## A sound that can be stopped, at exactly the speed it was recorded. It waits when time stands still for him.
static func _play(f: Fighter, event: String, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip(event)
	p.bus = &"Sfx"
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.volume_db = db
	p.position.y = 1.4
	f.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	p.create_tween().set_loops().tween_callback(func() -> void: p.stream_paused = f.flag("stopped")).set_delay(0.03)
	return p


func dress(f: Fighter, body: Body) -> void:
	var rifle := LongGun.hold(f, body, "battle_rifle", {"butt": Vector3(0, 0.08, -0.4), "fore": Vector3(0, -0.015, 0.36), "fire": [0], "free_left": THROWS})
	f.set_meta("rifle", rifle.piece)
	var laser := LongGun.hold(f, body, "spartan_laser", {"butt": Vector3(0.1, -0.08, -0.3), "fore": Vector3(0, 0.0, 0.29), "fire": [4], "free_left": THROWS})
	tuck_away(f, "laser", laser.piece)
	tuck_away(f, "sword", body.attach(Props.energy_sword(), "DEF-hand.R", "gun")) # Straight out of the fist.
	tuck_away(f, "grenade", body.attach(Props.plasma_grenade(), "DEF-hand.L"))
	tuck_away(f, "puck", body.attach(_puck(), "DEF-hand.L", "blade", Vector3.ZERO, Vector3.ZERO, 0.6))
	var head := Node3D.new() # Hands on the shaft at the origin, blunt face toward the floor when it comes down.
	var hammer := (Keep.file("res://assets/weapons/gravity_hammer.glb") as PackedScene).instantiate() as Node3D
	head.add_child(hammer)
	hammer.scale = Vector3.ONE * 0.092
	hammer.rotation_degrees = Vector3(90, 0, 0)
	hammer.position = Vector3(0, 0, -0.62)
	var swing := TwoHander.swing(f, body, head, 3, HAMMER_PATH)
	swing.gap = 0.42
	tuck_away(f, "hammer", head)


# --- As a computer player --------------------------------------------------------------------------------------------

## Holds the middle distance with the rifle. The sword is for whoever comes close or is nearly down, the dome for when he is the one being shot at.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(8.0, 14.0)
	if f.ult >= 100.0:
		b.keep = Vector2(0.0, 4.5) # The hammer has to get there.
	b.want = {1: 3.0 if b.far < 5.0 or Bot.life(b.goal) < 0.35 else 0.0, 4: 2.0 if b.busy(b.goal) else (0.6 if b.far > 9.0 else 0.0), 5: 1.3}
	b.want[2] = 2.0 if b.near > 3.5 and (Bot.life(f) < 0.5 or not b.goal.def.melee()) else 0.0
	b.from[2] = Vector2(3.5, 20.0)
