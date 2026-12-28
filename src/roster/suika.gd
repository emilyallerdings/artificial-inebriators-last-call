extends "res://src/roster/parts/guest.gd"
## Touhou 7.5: the oni who gathers and scatters. Chains, a gourd that never empties, mountains thrown, and she grows.

const Rope := preload("res://src/roster/parts/rope.gd")
const Mist := preload("res://src/roster/parts/mist.gd")
const RISE := 9.0 ## As mist: metres a second up and down.
const CEILING := 9.0 ## How high above the last floor she was on.


func setup() -> void:
	guest("SUIKA IBUKI", "Hasn't been sober in centuries.", "Brawler", Weight.MEDIUM, Color("ffa348"), 1.51, 0.4)
	attack = [_yoyo(), _reel()]
	special = Arts.shots("Throwing Mt. Togakushi", "Gathers a mountain in one hand and throws it.", "MOUNTAIN", 6.0, {"made": Props.boulder.bind(0.7), "color": Color("9c9184"), "dmg": 14.0, "knock": 17.0, "speed": 21.0, "up": 4.0, "gravity": 15.0, "life": 1.8, "radius": 0.9, "spin": 240.0, "shot_sound": "boulder"})
	trick = Arts.hear(Arts.boost("Mist", "Turns into mist: nobody can see her in it, she is hard to hurt, and she flies. Jump goes up, and in the air she goes where she looks.", "MIST", 9.0, 2.2, {"unseen": true, "vanish": true, "taken": 0.25, "speed": 1.5, "tough": true}), "charge") \
		.at(0.15, func(c: Cast) -> void: c.fx().smoke(c.f.center(), 2.0, Color(0.95, 0.8, 0.85, 0.5), 26, 1.6))
	power = Arts.hear(Arts.cone("Fire Breath", "A mouthful from the Ibuki gourd, and a spark.", "SAKE", 6.0, 5.5, 55.0, 7, {"dmg": 1.7, "knock": 13.0}, func(c: Cast, _i: int) -> void:
		Kit2.flame(c.fx(), c.f.muzzle(0.4, 0.0) + Vector3.UP * 0.2, c.aim(), 5.0, 20.0)), "gulp")
	gadget = Arts.shout(Arts.piledriver("Mt. Ooe", "Massacre on Mt. Ooe: slam, slam, and then the big one.", "OOE", 7.5, 11.0, 19.0, 8.0, 2), "MASSACRE ON MT. OOE", 0.1, 0.9)
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.boost("Missing Power", "Gathers herself until she fills the room, for six seconds.", "GIANT", 0.0, 6.0, {"size": 2.0, "damage": 1.6, "knock": 1.3, "taken": 0.6, "speed": 0.9, "tough": true})), "ult_suika", 6.0), "MISSING POWER", 0.0, 1.4) \
		.at(0.35, func(c: Cast) -> void:
			c.sound("grow", 2.0)
			c.blast({"radius": 6.0, "dmg": 14.0, "knock": 20.0, "lift": 0.6})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 6.0, Color("a65bff"), 0.5)
			c.fx().dust(c.f.global_position, 30))


## Throws the weight at somebody and pulls it back out of them: it hits both ways, and the way back brings them along.
func _yoyo() -> Move:
	var back := {"spine": [-6, -10], "chest": [-10, -36], "head": [-2, 40], "arm_r": [150, 50], "fore_r": 90, "arm_l": [50, 30], "fore_l": 60}
	var out := {"spine": [16, 8], "chest": [14, 34], "head": [-24, -34], "arm_r": [94, -4], "fore_r": 0, "arm_l": [-20, 50], "fore_l": 30}
	var pull := {"spine": [-10, -8], "chest": [-12, -30], "head": [4, 28], "arm_r": [20, 34], "fore_r": 124, "arm_l": [60, 40], "fore_l": 30}
	return blow("Oni Chain", "Throws the weight, then pulls it back through them. It comes with company.", "CHAIN", 0.8, 0.58, 3.2, Clip.make(0.8, [[0.0, {}], [0.12, back], [0.2, out, "in"], [0.38, out, "line"], [0.46, pull, "in"], [0.62, pull], [0.8, {}]]), {"lunge": 2.4}) \
		.at(0.14, func(c: Cast) -> void: c.sound("fling", -1.0)) \
		.at(0.22, func(c: Cast) -> void:
			c.melee({"dmg": 4.8, "knock": 2.0, "lift": 0.2, "reach": 3.5, "arc": 50.0, "key": "out", "sound": "sfx/suika/clunk"})
			c.f.body.squash(0.08)) \
		.at(0.4, func(c: Cast) -> void: c.sound("yank", -2.0)) \
		.at(0.44, func(c: Cast) -> void:
			c.melee({"dmg": 4.8, "knock": 10.0, "lift": 0.3, "reach": 3.5, "arc": 60.0, "key": "back", "dir": -c.flat(), "sound": "sfx/suika/clunk"})
			c.f.body.squash(-0.1))


## Loses her balance, and makes a turn of it.
func _reel() -> Move:
	var tip := {"hips": [0, 0, 12], "spine": [6, -14, 10], "chest": [4, -26, 8], "head": [-6, 40, -20], "arm_r": [40, 90], "fore_r": 30, "arm_l": [30, 70], "fore_l": 40, "leg_l": [30, 6], "shin_l": 60, "leg_r": [4, 14, 10], "shin_r": 20, "hips_at": [0.08, -0.06, 0]}
	var round_ := {"hips": [-4, 0, -10], "spine": [-8, 0, -8], "chest": [-12, 0, -6], "head": [-18, 0, 18], "arm_r": [60, 88], "fore_r": 0, "arm_l": [80, 80], "fore_l": 20, "leg_l": [10, 18], "shin_l": 16, "leg_r": [34, 14], "shin_r": 70, "foot_l": 20, "hips_at": [-0.06, 0.0, 0]}
	var catch := {"hips": [10, 10, 6], "spine": [16, 6, 6], "chest": [8, 14, 6], "head": [-20, -20, 16], "arm_r": [60, 60], "fore_r": 40, "arm_l": [-10, 80], "fore_l": 20, "leg_l": [46, 16, 8], "shin_l": 50, "leg_r": [-14, 18, 12], "shin_r": 34, "hips_at": [0, -0.14, 0.06]}
	return pirouette(blow("Oni Chain", "Loses her balance and makes a turn of it, chain and all.", "CHAIN", 0.76, 0.54, 2.9, Clip.make(0.76, [[0.0, {}], [0.12, tip], [0.2, round_, "in"], [0.44, round_, "line"], [0.54, catch], [0.76, {}]], {"aims": false})), 0.12, 0.46) \
		.at(0.14, func(c: Cast) -> void: c.sound("chain", -1.0, 0.85)) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": 8.8, "knock": 13.0, "lift": 0.45, "reach": 3.2, "arc": 360.0, "sound": "sfx/suika/clunk"})
			c.fx().slash(c.f, color, 3.0, -150.0, 30.0, 6.0)
			c.fx().slash(c.f, color, 3.0, 30.0, 210.0, -6.0)
			c.sound("whoosh", 0.0, 0.7)
			c.f.body.squash(-0.12))


## Mist flies: jump takes her up, and in the air she goes where she looks, or hangs there. Owner's machine only.
func drive(f: Fighter, dt: float) -> bool:
	if f.is_on_floor() or not f.mem.has("ground"):
		f.mem.ground = f.global_position.y
	if not f.has_buff("Mist") or f.state != Fighter.S.FREE or f.dodge_t > 0.0 or f._dash_left > 0.0 or f.flag("root"):
		return false
	var up := f.intent.held & Intent.JUMP != 0
	if f.is_on_floor() and not up:
		return false
	f._buffer.erase(Intent.JUMP)
	f._coyote = 0.0
	f._air_jumps = 1 # Still there when she is herself again.
	var walk := f.cast.move.pace(f.cast.slot) if f.cast else 1.0
	var pitch := signf(f.intent.pitch) * maxf(absf(f.intent.pitch) - 0.2, 0.0) # The usual view is a little downwards.
	var climb := f.intent.move.dot(Vector3(-sin(f.intent.yaw), 0, -cos(f.intent.yaw))) * sin(pitch) * speed * f.stat("speed")
	if up:
		climb = RISE
	elif f.pad and f.pad.sinks():
		climb = -RISE
	climb = clampf(climb, -RISE, RISE * clampf((float(f.mem.ground) + CEILING - f.global_position.y) / 2.0, 0.0, 1.0))
	var flat := Vector3(f.velocity.x, 0, f.velocity.z).move_toward(f.intent.move * speed * f.stat("speed") * walk, 60.0 * f.stat("grip") * dt)
	f.velocity = Vector3(flat.x, move_toward(f.velocity.y, climb, 60.0 * dt), flat.z)
	f._fall = 0.0
	return true


## Computer players float a little above the floor, and over the edge back up.
func bot_holds(f: Fighter) -> int:
	return Intent.JUMP if f.has_buff("Mist") and f.global_position.y < float(f.mem.get("ground", f.global_position.y)) + 1.5 else 0


## Her outline in the skirt, [height, radius]: chains lie on it instead of hanging through it.
const SHELL: PackedVector2Array = [Vector2(0.26, 0.36), Vector2(0.55, 0.27), Vector2(0.72, 0.19), Vector2(0.84, 0.105), Vector2(1.05, 0.1)]


func dress(f: Fighter, body: Body) -> void:
	body.attach(Props.gourd(), "DEF-hand.L")
	var iron := Kit.matte(Color("c3c6cf"), 0.35)
	# The chains modelled onto her are one stiff piece with her clothes. Swapped for the same ones with physics.
	for m: MeshInstance3D in body.model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(i)
			if was and was.resource_name == "Material34":
				var gone := StandardMaterial3D.new()
				gone.albedo_color = Color(0, 0, 0, 0)
				gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				gone.alpha_scissor_threshold = 1.0
				m.set_surface_override_material(i, gone)
	for side: Array in [["L", 0.369], ["R", -0.367]]:
		_loop(body, "DEF-forearm." + side[0], Vector3(side[1], 1.045, -0.015), 0.036, Vector3(0, 0, 90), iron)
		_chain(body, "DEF-forearm." + side[0], Vector3(side[1], 1.045, -0.05), iron, 7)
	_loop(body, "DEF-hips", Vector3(-0.022, 0.842, 0.1), 0.022, Vector3(40, 0, 0), iron)
	_loop(body, "DEF-hips", Vector3(-0.047, 0.849, -0.055), 0.022, Vector3(-40, 0, 0), iron)
	_chain(body, "DEF-hips", Vector3(-0.022, 0.825, 0.112), iron, 6)
	var belt := _chain(body, "DEF-hips", Vector3(-0.028, 0.825, 0.112), iron, 17)
	belt.to = Rope.follow(body, "DEF-hips", Vector3(-0.055, 0.838, -0.066))
	# The one she fights with: a weight on a long chain from her right fist.
	var flail := Rope.hang(body, "DEF-hand.R", _fist(body), Rope.links(0.125, 0.062, 0.0105, Kit.matte(Color("8f939b"), 0.35)), 30, 0.088) # About as long as her swing reaches.
	flail.rigid = true
	flail.shell = SHELL
	flail.weight = Kit2.part(Kit2.ball(0.12), Kit.matte(Color("d9a441"), 0.4))
	flail.weight.top_level = true
	flail.weight.layers = 2
	flail.weight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	flail.weight_size = 0.12
	flail.add_child(flail.weight)
	f.set_meta("flail", flail)


func _fist(body: Body) -> Vector3:
	return body.poser.sk.get_bone_global_rest(body.poser._find("DEF-hand.R")).origin + Vector3(-0.07, -0.02, 0.02)


func _chain(body: Body, bone: String, at: Vector3, iron: Material, count: int) -> MultiMeshInstance3D:
	var r := Rope.hang(body, bone, at, Rope.links(0.044, 0.022, 0.0037, iron), count, 0.0315)
	r.rigid = true
	r.shell = SHELL
	return r


func _loop(body: Body, bone: String, at: Vector3, r: float, turn: Vector3, iron: Material) -> void:
	var rest := body.poser.sk.get_bone_global_rest(body.poser._find(bone))
	var s := body.socket(bone)
	var ring := Kit2.part(Kit2.hoop(r - 0.007, r), iron)
	ring.layers = 2
	s.add_child(ring)
	ring.transform = (rest * s.transform).affine_inverse() * Transform3D(Basis.from_euler(turn * PI / 180.0), at)


## Throws the weight round with each swing: out along the arc of the hit, then it falls back on its own.
func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var mist := f.has_buff("Mist") and f.alive()
	if mist and not f.has_meta("mist"):
		f.set_meta("mist", Mist.wrap(f, Color(0.93, 0.84, 0.89, 0.42)))
	if f.has_meta("mist"):
		for m: GPUParticles3D in f.get_meta("mist"):
			m.emitting = mist
	var flail: MultiMeshInstance3D = f.get_meta("flail")
	var c := f.cast
	flail.pull = Vector3.INF
	if c == null or c.slot != 0:
		return
	var out := 0.0 # How far the weight is out, in metres, and which way.
	var turn := 0.0
	if c.move == attack[0]:
		if c.t < 0.14 or c.t > 0.5:
			return
		out = lerpf(0.8, 3.0, smoothstep(0.14, 0.22, c.t)) if c.t < 0.38 else lerpf(3.0, 0.7, smoothstep(0.38, 0.48, c.t))
	else:
		if c.t < 0.12 or c.t > 0.48:
			return
		out = 2.7
		turn = 360.0 * smoothstep(0.12, 0.46, c.t) - 100.0
	flail.throw_to(f.global_position + (Vector3.UP * f.def.height * 0.62 + Basis(Vector3.UP, f.intent.yaw + deg_to_rad(turn)) * Vector3(0, 0, -out)) * f.size())
