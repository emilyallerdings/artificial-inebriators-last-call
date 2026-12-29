class_name ChildWrath
extends Node3D
## What follows when somebody hits Gorilla World's child (zoo_child.gd). He stops crying and stares, goes up in black smoke, the sky turns to blood, and he
## comes back behind the fence as tall as a house. Harambe goes for his throat; he snatches him out of the air, tears him in two and throws a half at whoever did it. It follows them wherever they
## run, and it takes them out of the zoo. The knockout is for whoever hurt them last in this life (Arena.punish).
## Every machine plays the whole thing by itself from the moment the host says so; only the host decides that it hits. Whoever did it watches it through
## a film camera (frame(), called by View) until the throw and gets the legs back for the last second and a half; for everybody else the fight goes on
## under that sky. With the rule "cutscene" off nobody's camera or legs are taken: they play on, can be hit, and if something else kills them first they have paid.
## One per match, made at the start and used again.
## Pictures: tools/check/child.tscn -- --windowed --film=folder

const Demon := preload("res://src/maps/parts/wrath_demon.gd")
const Ape := preload("res://src/maps/parts/wrath_ape.gd")
const Guts := preload("res://src/maps/parts/wrath_guts.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

# When what happens, in seconds after the hit.
const STARE := 1.5
const GONE := 2.3
const RISE := 2.9
const ROAR := 4.45
const GRAB := 6.2
const PULL := 7.05
const SNAP := 7.85
const THROW := 9.1
const FREE := THROW + 0.6 ## They can run again.
const HIT := 11.0
const BYE_SHOT := HIT + 2.7 ## So long they watch themselves go.
const SINK := 12.9
const END := 14.6

const APE := 3.4 ## Harambe is as large as that up there, so that he can be seen; the half that flies shrinks on its way to
const FLIES := 2.5
const TORN := 4.7 ## Each half, once it is one: only half as much to see.
const HOLD := 0.40 ## He is held this far from his waist,
const HANG := 0.66 ## and a half of him nearer to its end, so that the hand does not cover it.
const AWAY := 58.0 ## Metres from whoever did it to the demon, if there is room.
const LEAP := 36.0 ## Harambe jumps at him from this far off,
const JUMP := GRAB - 0.95 ## and then.
const BYE := 130.0 ## m/s
const BLOOD := Color(0.30, 0.004, 0.010)

var arena: Arena
var on := false
var t := 0.0
var seats: Array[int] = [] ## Whoever hit him.
var film := true ## The cutscene, or all of it only around them.
var _paid := {} ## Without the cutscene: seat -> true, once they have died of something else meanwhile.
var _last := {} ## seat -> where they were last seen alive.
var _sat := Vector3.ZERO ## Where he sat and cried.
var _foot := Vector3.ZERO ## Where the demon stands.
var _to := Vector3.FORWARD ## Which way he looks.
var _spot := Vector3.ZERO ## Where Harambe jumps up at him from.
var _catch := Vector3.ZERO ## And where he is caught.
var _demon: Demon
var _apes: Array[Ape] = [] ## The second and further ones only if more than two hit him.
var _guts: Guts
var _dome: MeshInstance3D
var _sky := ShaderMaterial.new()
var _embers: GPUParticles3D
var _fumes: GPUParticles3D
var _cues: Array = [] ## [when, what], in order.
var _env: Environment
var _sun: DirectionalLight3D
var _usual := {}
var _flash := 0.0
var _flash_way := Vector3.UP
var _hum: Array[AudioStreamPlayer] = []
var _flying: Array[Dictionary] = []
var _lenses := {} ## View -> what is before its picture.
var _splash := 0.0
var _near_cam := Vector3.ZERO ## Where the camera stands for the first picture.
var _quiet := false
var _roofed := false ## Trees between whoever did it and the demon.


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_demon = Demon.new()
	add_child(_demon)
	_demon.learn(END, _acts())
	_guts = Guts.new()
	add_child(_guts)
	_apes.append(_ape())
	_dome = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 200.0
	ball.height = 400.0
	_dome.mesh = ball
	_sky.shader = load("res://src/maps/shaders/hell_sky.gdshader")
	_sky.render_priority = -100
	_dome.material_override = _sky
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_dome)
	_embers = _cloud(900, 5.0, Vector3(46, 9, 40), Fx._sprite(Vector2.ONE * 0.09, Color(3.4, 0.75, 0.12), true, Fx.dot()), Vector3(0.6, 1.6, 0.3), 1.2)
	_fumes = _cloud(110, 4.2, Vector3(13, 1.5, 13), Fx._sprite(Vector2.ONE * 11.0, Color(0.055, 0.012, 0.012, 0.55), false, Fx.puff()), Vector3(0, 1.6, 0), 3.0)
	_rest()


func _ape() -> Ape:
	var a := Ape.new()
	add_child(a)
	a.visible = false
	return a


func _cloud(count: int, life: float, box: Vector3, mesh: Mesh, pull: Vector3, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.gravity = pull
	m.spread = 180.0
	m.initial_velocity_max = speed
	m.scale_min = 0.4
	m.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.2, Color.WHITE)
	g.add_point(0.6, Color.WHITE)
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	p.draw_pass_1 = mesh
	p.amount = count
	p.lifetime = life
	p.emitting = false
	p.visibility_aabb = AABB(Vector3.ONE * -70.0, Vector3.ONE * 140.0)
	add_child(p)
	return p


## Everything out of sight, until next time.
func _rest() -> void:
	on = false
	visible = false
	_demon.visible = false
	_demon.fires(false)
	_embers.emitting = false
	_fumes.emitting = false
	_guts.clear()
	for a in _apes:
		a.whole()
		a.visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _exit_tree() -> void:
	_clear_up()


# --- Beginning -------------------------------------------------------------------------------------------------------

## Host: a place for him outside the fence, far enough off to be seen whole, with nothing in between.
static func place(a: Arena, v: Vector3) -> Vector3:
	var map: Variant = a.map
	var best := Vector3.ZERO
	var most := -INF
	for i in map.edge.size():
		var from: Vector2 = map.edge[i]
		var to: Vector2 = map.edge[(i + 1) % map.edge.size()]
		var out := (to - from).normalized().rotated(-PI * 0.5)
		for k in maxi(int(from.distance_to(to) / 7.0), 1):
			for off: float in [9.0, 16.0, 24.0]:
				var p := from.lerp(to, (k + 0.5) / maxf(int(from.distance_to(to) / 7.0), 1.0)) + out * off
				var at: Vector3 = map.on(p.x, p.y)
				var score := -absf(Vector2(at.x - v.x, at.z - v.z).length() - AWAY)
				if not a.ray_from_above(v + Vector3.UP * 2.5, at + Vector3.UP * 26.0).is_empty():
					score -= 30.0
				if score > most:
					most = score
					best = at
	return best


## Every machine.
func begin(sat: Vector3, seat: int, foot: Vector3) -> void:
	_clear_up()
	_rest()
	seats.clear()
	_flying.clear()
	_paid.clear()
	_last.clear()
	film = Game.rules.get("cutscene", true)
	on = true
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	t = 0.0
	_flash = 0.0
	_splash = 0.0
	_sat = sat
	_foot = foot
	add(seat)
	var v := arena.by_seat(seat)
	_to = ((v.global_position - foot) * Vector3(1, 0, 1)).normalized()
	_demon.global_transform = Transform3D(Basis.looking_at(-_to), foot)
	_demon.act(GRAB, 0.0, 0.0)
	_catch = _demon.palm(0)
	var map: Variant = arena.map
	_spot = map.on(foot.x + _to.x * LEAP, foot.z + _to.z * LEAP)
	_dome.global_position = Vector3(map.stage.get_center().x, 0, map.stage.get_center().y)
	_embers.global_position = _dome.global_position + Vector3.UP * 9.0
	_fumes.global_position = foot + Vector3.UP * 2.0
	_sky.set_shader_parameter("eye_way", (foot + Vector3.UP * 52.0 - v.global_position).normalized())
	_near_cam = _place_near(v)
	_roofed = _under_trees(v.global_position)
	_remember()
	_cues = _plan()
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## One more who hit him while he cried.
func add(seat: int) -> void:
	if seat in seats:
		return
	seats.append(seat)
	var v := arena.by_seat(seat)
	_last[seat] = v.center()
	if not film:
		return
	v.stop_cast()
	v.buff("doomed", HIT + 1.5 - t, {"only": ZooChild.SEAT}) # Nobody else gets at them any more.
	v.buff("dread", FREE - t, {"helpless": true})


func open() -> bool: ## Whether he can still be hit.
	return on and t < STARE


func _remember() -> void:
	var w := arena.map.find_children("*", "WorldEnvironment", true, false)
	var s := arena.map.find_children("*", "DirectionalLight3D", true, false)
	_env = (w[0] as WorldEnvironment).environment if not w.is_empty() else null
	_sun = s[0] if not s.is_empty() else null
	if _env:
		for k: String in ["fog_light_color", "fog_density", "ambient_light_color", "ambient_light_energy", "adjustment_contrast", "adjustment_saturation", "glow_intensity"]:
			_usual[k] = _env.get(k)
	if _sun:
		_usual.sun = _sun.light_color
		_usual.sun_energy = _sun.light_energy


## The world as it was. Safe to call at any time.
func _clear_up() -> void:
	if not _usual.is_empty():
		_world(0.0)
	_usual = {}
	if _quiet:
		Sfx.step_back(false)
		_quiet = false
	for p in _hum:
		if is_instance_valid(p):
			p.queue_free()
	_hum.clear()
	for v: Variant in _lenses:
		if is_instance_valid(v):
			(v as View).hud.visible = true
		if is_instance_valid(_lenses[v]):
			_lenses[v].queue_free()
	_lenses.clear()


# --- What happens when -----------------------------------------------------------------------------------------------

func _plan() -> Array:
	var fx := arena.fx
	var v := arena.by_seat(seats[0])
	var out: Array = [
		[0.0, func() -> void: _hear("sfx/child/cry", 1.0)],
		[0.5, func() -> void:
			_quiet = true
			Sfx.step_back(true)],
		[STARE - 0.3, func() -> void: # The crying runs down like a tape.
			if not _hum.is_empty() and is_instance_valid(_hum[0]):
				var p := _hum[0]
				var w := create_tween()
				w.tween_property(p, "pitch_scale", 0.2, 0.55)
				w.parallel().tween_property(p, "volume_db", -30.0, 0.7)
				w.tween_callback(p.stop)],
		[STARE + 0.1, func() -> void: _hear("sfx/child/hell", -6.0, 1.3)],
		[GONE, func() -> void:
			for i in 3:
				_big(fx.burst(_sat + Vector3.UP * 0.5, {"count": 26, "speed": 3.0 + i * 3.0, "color": Color(0.03, 0.012, 0.014, 0.42), "add": false, "size": 0.7 + 0.3 * i, "life": 1.6, "gravity": -2.6, "grow": 2.2, "drag": 5.0, "box": 0.35}))
			fx.burst(_sat + Vector3.UP * 0.5, {"count": 60, "speed": 9.0, "color": Color(4.0, 0.6, 0.1), "size": 0.09, "life": 1.3, "gravity": -3.0, "box": 0.3})
			fx.ring(_sat + Vector3.UP * 0.1, 5.0, Color("ff2a10"), 0.5)
			fx.light(_sat + Vector3.UP, Color("ff2010"), 14.0, 16.0, 0.8)
			_hear("sfx/child/braam", 3.0)
			_strike(true)
			_embers.emitting = true
			arena.announced.emit("%s MADE HIM CRY" % _name(v).to_upper(), Color("ff2a1c"))
			_shake(0.7)],
		[RISE - 0.1, func() -> void:
			_demon.visible = true
			_demon.fires(true)
			_fumes.emitting = true
			for a in _apes:
				a.visible = true
			_hear("sfx/child/grab", 3.0, 0.5)
			_hear("sfx/child/thunder", 0.0, 0.8)
			for i in 2:
				_big(fx.burst(_foot + Vector3.UP * 2.0, {"count": 90, "speed": 30.0 + 12.0 * i, "dir": Vector3.UP, "spread": 42.0, "color": Color(0.10, 0.045, 0.03) if i == 0 else Color(3.5, 0.8, 0.15), "add": i == 1, "size": 1.3 - i, "life": 3.0, "gravity": 20.0, "box": 9.0, "grow": 0.7}))],
		[ROAR, func() -> void:
			_hear("sfx/child/roar", 6.0)
			_shake(1.0)
			_strike(true)],
		[ROAR + 0.55, func() -> void: _strike(false)],
		[JUMP, func() -> void:
			_hear("sfx/harambe/roar", 3.0, 1.0)
			_hear("sfx/child/throw", -2.0, 1.4)],
		[GRAB, func() -> void:
			_hear("sfx/child/grab", 4.0, 0.8)
			_shake(0.8)
			_big(fx.burst(_catch, {"count": 40, "speed": 14.0, "color": Color(3.0, 0.7, 0.15), "size": 0.22, "stretch": 5.0, "life": 0.7, "gravity": 12.0, "box": 1.0}))],
		[GRAB + 0.2, func() -> void: _hear("sfx/harambe/grunt", 0.0, 1.25)],
		[PULL, func() -> void:
			_hear("sfx/child/strain", 4.0, 0.85)
			_hear("sfx/harambe/roar", 0.0, 1.35)],
		[PULL + 0.42, func() -> void: # The first of what is inside comes out.
			for i in 6:
				_guts.rope(_apes[0].halves[0], Vector3(-0.13 + 0.05 * i, 0.03, 0.06 * sin(i * 2.0) + 0.03), _apes[0].halves[1], Vector3(0.12 - 0.045 * i, -0.03, 0.07 * cos(i * 1.7) + 0.03), 0.34 + 0.05 * i, 0.020 + 0.006 * (i % 3), SNAP - PULL - 0.42 + 0.08 + 0.07 * i)],
		[SNAP, func() -> void:
			_apes[0].tear()
			_hear("sfx/child/rip", 8.0)
			_hear("sfx/child/braam", 2.0, 1.2)
			_strike(true)
			_shake(1.0)
			_splash = 1.0 if film else 0.0 # On the glass of a camera that isn't there.
			for i in 3:
				_guts.rope(_apes[0].halves[1], Vector3(-0.08 + 0.08 * i, -0.02, 0.05), null, Vector3.ZERO, 0.55 + 0.2 * i, 0.026)
			var mid := (_apes[0].halves[0].global_position + _apes[0].halves[1].global_position) * 0.5
			for i in 4:
				_big(fx.burst(mid, {"count": 120, "speed": 11.0 + 8.0 * i, "color": BLOOD * (1.0 + 0.3 * (i % 2)), "add": false, "size": 1.15 - 0.25 * i, "stretch": 1.4 + i * 1.3, "life": 1.2, "gravity": 21.0, "grow": 0.5, "box": 0.9, "dir": _to + Vector3.UP * 0.6, "spread": 100.0}))
			_big(fx.burst(mid, {"count": 14, "speed": 5.0, "color": Color(0.32, 0.0, 0.01, 0.32), "add": false, "size": 3.2, "life": 0.7, "gravity": 2.0, "grow": 2.0, "drag": 4.0, "box": 1.0}))
			for i in 5:
				_pool(_catch * Vector3(1, 0, 1) + Vector3(sin(i * 2.4) * (1.0 + i), _spot.y, cos(i * 2.4) * (1.0 + i)), 5.0 - 0.5 * i, i)],
		[SNAP + 0.5, func() -> void: _hear("sfx/child/laugh", 5.0, 0.42)],
		[THROW - 0.18, func() -> void: _hear("sfx/child/throw", 5.0, 0.95)],
		[THROW, func() -> void:
			_hear("sfx/child/roar", 1.0, 1.25)
			_let_fly()
			_shake(0.6)],
		[THROW + 0.75, func() -> void: _hear("sfx/child/fly", 3.0, 1.1)],
		[HIT + 0.5, func() -> void: _hear("sfx/child/laugh", 5.0, 0.38)],
		[HIT + 0.55, func() -> void: _strike(false)],
		[SINK, func() -> void:
			_hear("sfx/child/grab", 1.0, 0.45)
			_embers.emitting = false
			_demon.fires(false)],
		[SINK + 0.7, func() -> void: _fumes.emitting = false],
	]
	return out


## His part, as in Clip: how he comes up, roars, bends down, pulls, throws.
static func _acts() -> Array:
	var low := {"hips": [30, 0], "spine": [26, 0], "chest": [20, 0], "head": [10, 0], "arm_r": [60, 30], "arm_l": [60, 30], "fore_r": 60, "fore_l": 60}
	var both := {"hips": 4, "spine": 8, "chest": 6, "head": [14, 0], "jaw": 8, "arm_r": [62, 10], "arm_l": [62, 10], "fore_r": [66, 0], "fore_l": [66, 0], "fist_r": 1, "fist_l": 1}
	return [
		[0.0, low], [RISE, low],
		[RISE + 1.0, {"hips": 6, "spine": 8, "chest": 4, "head": [-16, 0], "arm_r": [30, 58], "arm_l": [30, 58], "fore_r": 58, "fore_l": 58}],
		[ROAR - 0.12, {"hips": 12, "spine": 20, "chest": 20, "head": [14, 0], "arm_r": [58, 24], "arm_l": [58, 24], "fore_r": 88, "fore_l": 88, "fist_r": 0.9, "fist_l": 0.9}],
		[ROAR + 0.12, {"hips": -6, "spine": -12, "chest": -14, "neck": 4, "head": [6, 0], "jaw": 42, "arm_r": [-16, 66], "arm_l": [-16, 66], "fore_r": 70, "fore_l": 70, "fist_r": 0.45, "fist_l": 0.45}],
		[ROAR + 0.95, {"hips": -2, "spine": -8, "chest": -10, "neck": 6, "head": [12, 0], "jaw": 38, "arm_r": [-8, 70], "arm_l": [-8, 70], "fore_r": 60, "fore_l": 60, "fist_r": 0.45, "fist_l": 0.45}, "line"],
		[GRAB - 0.45, {"hips": 2, "spine": 4, "chest": [0, -24], "neck": 0, "head": [6, 22], "jaw": 10, "arm_r": [20, 92], "arm_l": [30, 40], "fore_r": 60, "fore_l": 60, "fist_r": 0.0}],
		[GRAB, {"hips": 8, "spine": 10, "chest": [6, 18], "neck": 0, "head": [2, -14], "jaw": 26, "arm_r": [84, 16], "arm_l": [-6, 46], "fore_r": 12, "fore_l": 70, "fist_r": 0.05}, "in"],
		[GRAB + 0.1, {"hips": 10, "spine": 12, "chest": [8, 26], "neck": 0, "head": [4, -20], "jaw": 14, "arm_r": [80, 4], "arm_l": [-10, 46], "fore_r": 16, "fore_l": 70, "fist_r": 0.85}],
		[PULL - 0.25, {"hips": 2, "spine": 2, "chest": [0, -4], "head": [10, 0], "jaw": 10, "arm_r": [74, 16], "arm_l": [50, 34], "fore_r": 62, "fore_l": 70, "fist_r": 0.85, "fist_l": 0.0}, "over"],
		[PULL, both],
		[SNAP - 0.01, both.merged({"arm_r": [62, 13], "arm_l": [62, 13], "fore_r": [67, 0], "fore_l": [67, 0], "chest": -2, "head": [20, 0], "jaw": 20}, true), "line"],
		[SNAP + 0.16, {"hips": -4, "spine": -8, "chest": -12, "head": [0, 0], "jaw": 40, "arm_r": [50, 82], "arm_l": [50, 82], "fore_r": 30, "fore_l": 30, "fist_r": 0.9, "fist_l": 0.9}],
		[SNAP + 0.65, {"hips": -4, "spine": -8, "chest": -12, "neck": -6, "head": [-14, 0], "jaw": 36, "arm_r": [50, 88], "arm_l": [50, 88], "fore_r": 44, "fore_l": 44, "fist_r": 0.9, "fist_l": 0.9}, "line"],
		[THROW - 0.18, {"hips": [-6, -16], "spine": [-8, -14], "chest": [-10, -30], "neck": 0, "head": [8, 46], "jaw": 12, "arm_r": [-6, 104], "arm_l": [84, 24], "fore_r": 84, "fore_l": 14, "fist_r": 0.9, "fist_l": 0.9}],
		[THROW, {"hips": [22, 14], "spine": [16, 12], "chest": [12, 30], "neck": 0, "head": [-18, -40], "jaw": 40, "arm_r": [118, 20], "arm_l": [10, 40], "fore_r": 4, "fore_l": 60, "fist_r": 0.1, "fist_l": 0.9}, "in"],
		[THROW + 0.35, {"hips": [30, 20], "spine": [20, 14], "chest": [14, 34], "neck": -6, "head": [-34, -44], "jaw": 34, "arm_r": [66, -14], "arm_l": [-20, 40], "fore_r": 20, "fore_l": 60, "fist_r": 0.3, "fist_l": 0.9}],
		[HIT - 0.4, {"hips": 12, "spine": 18, "chest": 14, "neck": -6, "head": [-14, 8, 16], "jaw": 14, "arm_r": [24, 22], "arm_l": [24, 22], "fore_r": 40, "fore_l": 40, "fist_l": 0.9}],
		[HIT + 0.4, {"hips": -2, "spine": -4, "chest": -8, "neck": -4, "head": [-14, 0, -10], "jaw": 32, "arm_r": [14, 40], "arm_l": [14, 40], "fore_r": 70, "fore_l": 70, "fist_l": 0.6}],
		[SINK, {"hips": 6, "spine": 8, "chest": 8, "head": [0, 0, 14], "jaw": 20, "arm_r": [20, 30], "arm_l": [20, 30], "fore_r": 50, "fore_l": 50}, "line"],
		[END, low, "line"],
	]


func _fury() -> float:
	if t < ROAR or t > SINK:
		return 0.25
	if t < ROAR + 1.0:
		return 1.0
	if t < PULL:
		return 0.3
	if t < SNAP:
		return 0.45 + 0.5 * (t - PULL) / (SNAP - PULL)
	return 1.0 if t < SNAP + 0.6 else 0.6


func _process(dt: float) -> void:
	if not on:
		return
	if not arena.running(): # The match ended meanwhile: the sun comes out for the winners.
		_clear_up()
		_rest()
		return
	t += dt
	while not _cues.is_empty() and t >= float(_cues[0][0]):
		(_cues.pop_front()[1] as Callable).call()
	if t >= END:
		_clear_up()
		_rest()
		return
	_flash = maxf(_flash - dt * (3.2 + 3.0 * absf(sin(t * 60.0))), 0.0)
	_splash = maxf(_splash - dt * 0.42, 0.0)
	_world(smoothstep(GONE - 0.05, GONE + 1.3, t) * (1.0 - smoothstep(SINK + 0.2, END, t)))
	if _demon.visible:
		_move_demon(dt)
		_move_ape(dt)
	if film:
		_hold_them(dt)
	else:
		_see_who_paid()
	_fly(dt)


## 0: the world as it always is, 1: hell.
func _world(much: float) -> void:
	_sky.set_shader_parameter("much", much)
	_sky.set_shader_parameter("age", t)
	_sky.set_shader_parameter("flash", _flash)
	_sky.set_shader_parameter("flash_way", _flash_way)
	_dome.visible = much > 0.001
	if _usual.is_empty():
		return
	if is_instance_valid(_env):
		_env.fog_light_color = (_usual.fog_light_color as Color).lerp(Color(0.20, 0.035, 0.032), much)
		_env.fog_density = lerpf(_usual.fog_density, 0.0052, much)
		_env.ambient_light_color = (_usual.ambient_light_color as Color).lerp(Color(0.66, 0.34, 0.36), much)
		_env.ambient_light_energy = lerpf(_usual.ambient_light_energy, 0.72, much) + _flash * 0.5
		_env.adjustment_contrast = lerpf(_usual.adjustment_contrast, 1.10, much)
		_env.adjustment_saturation = lerpf(_usual.adjustment_saturation, 0.98, much)
		_env.glow_intensity = lerpf(_usual.glow_intensity, 0.55, much)
	if is_instance_valid(_sun):
		_sun.light_color = (_usual.sun as Color).lerp(Color(1.0, 0.47, 0.34).lerp(Color(1.0, 0.75, 0.7), minf(_flash, 1.0)), much)
		_sun.light_energy = lerpf(_usual.sun_energy, 0.95, much) + _flash * 1.6


func _move_demon(dt: float) -> void:
	var up := 1.0 - pow(1.0 - clampf((t - RISE) / 1.35, 0.0, 1.0), 3.0)
	var down := smoothstep(SINK, END - 0.2, t)
	_demon.global_position = _foot + Vector3.UP * (-42.0 * (1.0 - up) - 44.0 * down * down)
	if up < 0.95 or (down > 0.0 and down < 0.9):
		_shake(dt * 2.6, false)
	_demon.act(t, dt, _fury())


## Where Harambe is, in one piece and in two.
func _move_ape(dt: float) -> void:
	var a := _apes[0]
	if t < GRAB: # Nobody does that to his zoo: he goes for the thing's throat.
		a.halves[0].visible = t > JUMP
		a.act("leap", t, dt)
		a.place(0, _leap(clampf((t - JUMP) / (GRAB - JUMP), 0.0, 1.0)))
		return
	var r := _demon.palm(0)
	var l := _demon.palm(1)
	if t < PULL:
		var x := smoothstep(GRAB, GRAB + 0.2, t)
		a.act("fight", t, dt)
		var free := _at(r, (Vector3.UP + _to.cross(Vector3.UP) * 0.35 * sin(t * 9.0)).normalized(), (_to + _to.cross(Vector3.UP) * 0.8).normalized(), APE)
		var b := _leap(1.0)
		a.place(0, Transform3D(Basis(b.basis.get_rotation_quaternion().slerp(free.basis.get_rotation_quaternion(), x)).scaled(Vector3.ONE * APE), b.origin.lerp(r, x)))
		return
	var axis := (r - l).normalized() if r.distance_to(l) > 0.1 else Vector3.UP
	if t < SNAP:
		var x := smoothstep(PULL, PULL + 0.18, t)
		a.act("stretch", t, dt)
		a.strain(smoothstep(PULL + 0.2, SNAP, t))
		var long := clampf(r.distance_to(l) / (2.0 * HOLD * APE), 1.0, 1.4)
		var b := _at(r.lerp((r + l) * 0.5, x), Vector3.UP.slerp(axis, x) if axis.dot(Vector3.UP) > -0.99 else axis, _to, APE)
		b.basis = b.basis * Basis.from_scale(Vector3(1.0 / sqrt(long), long, 1.0 / sqrt(long)))
		a.place(0, b)
		a.halves[1].global_transform = b
		return
	a.act("limp", t, dt)
	var hang := smoothstep(SNAP + 0.1, SNAP + 0.7, t)
	var large := lerpf(APE, TORN, smoothstep(SNAP, SNAP + 0.35, t))
	var hold := lerpf(HOLD, HANG, smoothstep(SNAP, SNAP + 0.35, t))
	if not _flying.any(func(m: Dictionary) -> bool: return m.half == a.halves[0]):
		var up := axis.slerp(Vector3.UP, hang)
		a.place(0, _at(r - up * hold * large, up, _to, large))
	if not _flying.any(func(m: Dictionary) -> bool: return m.half == a.halves[1]):
		var up := axis.slerp(Vector3.DOWN.rotated(_to, 0.12 * sin(t * 6.0)), hang * 0.98)
		a.place(1, _at(l + up * hold * large, up, _to, large))


## Where he is on his way up. Smaller at first: down there nobody is as large as he will be next to that hand.
func _leap(x: float) -> Transform3D:
	var from := _spot + Vector3.UP * 9.0 # Out of the treetops.
	var p := from.lerp(_catch, x) + Vector3.UP * sin(PI * x) * 7.0
	var lean := lerpf(0.35, 1.25, sin(PI * minf(x * 1.2, 1.0)))
	return _at(p, Vector3.UP.rotated(_to.cross(Vector3.UP), lean), -_to.rotated(_to.cross(Vector3.UP), lean), lerpf(2.2, APE, x))


static func _at(p: Vector3, up: Vector3, face: Vector3, s: float) -> Transform3D:
	var x := up.cross(face)
	x = x.normalized() if x.length() > 0.01 else up.cross(Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, up, x.cross(up)).scaled(Vector3.ONE * s), p)


# --- The throw -------------------------------------------------------------------------------------------------------

func _let_fly() -> void:
	for i in seats.size():
		var a := _apes[0]
		var half := i
		if i > 1: # Nobody goes without.
			if _apes.size() < i:
				_apes.append(_ape())
			a = _apes[i - 1]
			a.visible = true
			a.tear()
			a.halves[1].visible = false
			a.bleed(1, false)
			a.act("limp", t, 0.0)
			half = 0
		var from := _demon.palm(0 if half == 0 else 1)
		var v := arena.by_seat(seats[i])
		_flying.append({"seat": seats[i], "ape": a, "half": a.halves[half], "i": half, "from": from, "goal": v.center() if v and not _paid.has(seats[i]) else _last[seats[i]], "at": from, "vel": Vector3.ZERO, "hit": false, "drip": 0.0, "late": 0.14 * i})
		for k in 5:
			_guts.rope(a.halves[half], Vector3(-0.12 + 0.06 * k, 0.0, 0.05 * sin(k * 2.0)), null, Vector3.ZERO, 0.6 + 0.16 * k, 0.03)


func _see_who_paid() -> void:
	for seat in seats:
		var v := arena.by_seat(seat)
		if _paid.has(seat):
			continue
		if v and v.alive():
			_last[seat] = v.center()
		elif t < HIT:
			_paid[seat] = true


func _fly(dt: float) -> void:
	for m in _flying:
		var half: Node3D = m.half
		var v := arena.by_seat(m.seat)
		if m.hit:
			_tumble(m, dt)
			continue
		if v and v.alive() and not _paid.has(m.seat): # There is no getting away from it.
			m.goal = v.get_global_transform_interpolated().origin + (v.center() - v.global_position)
		var x := clampf((t - THROW) / (HIT + float(m.late) - THROW), 0.0, 1.0)
		var was: Vector3 = m.at
		m.at = (m.from as Vector3).lerp(m.goal, pow(x, 1.25)) + Vector3.UP * sin(PI * x) * 6.0
		if dt > 0.0 and (m.at as Vector3).distance_to(was) > 0.001:
			m.vel = ((m.at as Vector3) - was) / dt
		var way := (m.vel as Vector3).normalized() if (m.vel as Vector3).length() > 0.1 else -_to
		if m.i == 1:
			way = -way # Feet first.
		half.global_transform = _at(m.at, way.rotated(way.cross(Vector3.UP).normalized() if absf(way.y) < 0.98 else Vector3.RIGHT, 0.35 * sin(t * 8.0)), Vector3.UP.rotated(way, t * 6.5), lerpf(TORN, FLIES, x))
		if m.ape != _apes[0]:
			m.ape.act("limp", t, dt)
		m.drip -= dt
		if m.drip <= 0.0:
			m.drip = 0.045
			_big(arena.fx.burst(m.at, {"count": 9, "speed": 4.0, "color": BLOOD, "add": false, "size": 0.65, "stretch": 1.6, "life": 1.3, "gravity": 13.0, "grow": 0.6, "box": 0.5}))
			_big(arena.fx.burst(m.at, {"count": 2, "speed": 0.6, "color": Color(0.32, 0.0, 0.01, 0.35), "add": false, "size": 2.4, "life": 0.9, "gravity": 0.5, "grow": 1.9}))
		if x >= 1.0:
			_meet(m, v)


func _meet(m: Dictionary, v: Fighter) -> void:
	m.hit = true
	var fx := arena.fx
	var at: Vector3 = m.goal
	var way := ((m.vel as Vector3) * Vector3(1, 0, 1)).normalized() if (m.vel as Vector3).length() > 1.0 else -_to
	for i in 3:
		_big(fx.burst(at, {"count": 90, "speed": 12.0 + 9.0 * i, "color": BLOOD * (1.0 + 0.3 * i), "add": false, "size": 0.75 - 0.2 * i, "stretch": 1.0 + 1.6 * i, "life": 1.2, "gravity": 20.0, "grow": 0.6, "box": 0.4, "dir": way + Vector3.UP * 0.7, "spread": 75.0}))
	fx.burst(at, {"count": 16, "speed": 4.0, "color": Color(0.34, 0.0, 0.01, 0.6), "add": false, "size": 2.6, "life": 0.9, "gravity": 1.0, "grow": 2.0, "drag": 4.0})
	fx.ring(at, 8.0, Color("ff3018"), 0.45, way)
	fx.ring(at + Vector3.DOWN * 0.8, 11.0, Color("ff6030"), 0.6)
	fx.light(at, Color("ff3018"), 7.0, 20.0, 0.5)
	Sfx.at("sfx/child/splat", at, 8.0)
	Sfx.at("sfx/harambe/slam", at, 5.0, 0.75)
	_strike(true)
	for i in 6:
		_pool(at + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.8 * i, 4.2 - 0.45 * i, 9 + i)
	for w: Variant in arena.views:
		if w.f == v and not _paid.has(m.seat):
			_splash = 1.0
			w._shake = float(Game.settings.shake)
		else:
			w.shake_at(at, 1.0)
	m.vel = way * 7.0 + Vector3.UP * 8.0
	if v and v.alive() and not _paid.has(m.seat):
		arena.punish.call_deferred(v, (way + Vector3.UP * 0.62).normalized() * BYE) # Does nothing but on the host.


## What is left of it falls down where it hit, and stays for a while.
func _tumble(m: Dictionary, dt: float) -> void:
	var half: Node3D = m.half
	m.vel += Vector3.DOWN * 22.0 * dt
	var next: Vector3 = m.at + (m.vel as Vector3) * dt
	var hit := arena.ray(m.at, next + Vector3.DOWN * 0.45)
	if not hit.is_empty() and (m.vel as Vector3).y < 0.0:
		next = (hit.position as Vector3) + Vector3.UP * 0.45
		if (m.vel as Vector3).length() > 5.0:
			_pool(next, 3.0, int(t * 10.0))
			Sfx.at("sfx/jerma/splat", next, 0.0, 0.7)
		m.vel = (m.vel as Vector3).bounce(hit.normal) * Vector3(0.45, 0.25, 0.45)
	m.at = next
	var fast := minf((m.vel as Vector3).length(), 9.0)
	if fast > 0.6:
		var over := (m.vel as Vector3).cross(Vector3.UP)
		if over.length() > 0.1:
			half.global_basis = Basis(over.normalized(), -fast * 0.9 * dt) * half.global_basis
	half.global_position = m.at
	if t > END - 0.7:
		half.scale *= 1.0 - minf(dt * 5.0, 0.9)


# --- Those who did it ------------------------------------------------------------------------------------------------

## They can't take their eyes off it.
func _hold_them(dt: float) -> void:
	for i in seats.size():
		var v := arena.by_seat(seats[i])
		if v == null or not v.alive() or not v.is_local or t > FREE + 0.05:
			continue
		var to: Vector3 = _sat if t < GONE else _flying[i].at if t > THROW and i < _flying.size() else _demon.head_point() if t > RISE + 0.3 else _foot + Vector3.UP * 26.0
		var d := to - v.head_point()
		var near := 1.0 - exp(-dt * (6.0 if t < THROW else 30.0))
		v.intent.yaw = lerp_angle(v.intent.yaw, atan2(-d.x, -d.z), near)
		v.intent.pitch = lerpf(v.intent.pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.12, -1.2, 1.2), near)


func films(w: View) -> bool:
	if not on or not film or not is_instance_valid(w.f) or w.f.seat not in seats:
		return false
	return t > 0.22 and t < FREE if w.f.alive() else t > HIT + 0.05 and t < BYE_SHOT and w.f.velocity.length() > 40.0


## Every frame, from every View. True: the camera has been placed.
func frame(w: View, dt: float) -> bool:
	if not on:
		return false
	var mine := films(w)
	var red := _splash if is_instance_valid(w.own) and w.own.seat in seats or is_instance_valid(w.f) and w.f.seat in seats else 0.0
	if (mine or red > 0.0) and not _lenses.has(w):
		_lenses[w] = _lens(w)
	if _lenses.has(w) and is_instance_valid(_lenses[w]):
		var m: ShaderMaterial = _lenses[w].material
		var much := move_toward(float(m.get_shader_parameter("much")), 1.0 if mine else 0.0, dt * 4.0)
		m.set_shader_parameter("much", much)
		m.set_shader_parameter("blood", red)
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("wide", w.size.x / maxf(w.size.y, 1.0))
		m.set_shader_parameter("rush", _rush() if mine else 0.0)
		m.set_shader_parameter("black", 0.0)
		_lenses[w].visible = much > 0.0 or red > 0.0
	w.hud.visible = not mine
	if not mine:
		return false
	var s := _shot(w.f)
	var b := Basis.looking_at(s[1] - s[0]) if absf((s[1] - s[0]).normalized().y) < 0.999 else Basis.IDENTITY
	# Somebody is holding this camera, and the ground shakes under them.
	w._shake = move_toward(w._shake, 0.0, dt * 0.9)
	var k := w._shake * w._shake
	b = b * Basis.from_euler(Vector3(0.006 * sin(t * 1.7) + 0.05 * k * sin(t * 67.0), 0.007 * sin(t * 1.3 + 1.0) + 0.05 * k * sin(t * 59.0 + 1.0), (s[3] if s.size() > 3 else 0.0) + 0.004 * sin(t * 0.9) + 0.05 * k * sin(t * 73.0)))
	w.cam.global_transform = Transform3D(b, s[0] + b * Vector3(sin(t * 71.0), sin(t * 63.0 + 2.0), 0) * 0.2 * k)
	w.cam.fov = s[2]
	return true


func _rush() -> float:
	if t > ROAR and t < ROAR + 1.0:
		return 0.55 * (1.0 - (t - ROAR))
	if t > SNAP and t < SNAP + 0.4:
		return 1.0 - (t - SNAP) / 0.4
	if t > THROW and t < FREE:
		return 0.7
	return maxf(0.9 - (t - HIT) * 2.5, 0.0) if t > HIT else 0.0


func _lens(w: View) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/wrath_lens.gdshader")
	m.set_shader_parameter("view", w.port.get_texture())
	m.set_shader_parameter("much", 0.0)
	r.material = m
	w.add_child(r)
	w.move_child(r, w.hud.get_index())
	return r


## Where to see his face from: close, low, nothing in between, and on the side of whoever did it, so that he stares into the picture.
func _place_near(v: Fighter) -> Vector3:
	var face := _sat + Vector3.UP * 0.7
	var to := ((v.global_position - _sat) * Vector3(1, 0, 1)).normalized()
	var best := face + to * 2.4
	var most := -INF
	for i in 24:
		var way := (to if to.length() > 0.5 else Vector3.FORWARD).rotated(Vector3.UP, TAU * i / 24.0)
		var p := face + way * 2.4 + Vector3.UP * 0.1
		var score := way.dot(to) * 2.0
		if arena.wall_between(face, p + way * 0.4):
			score -= 10.0
		for tree: Array in arena.map._d.trees:
			if Vector2(tree[0] - p.x, tree[1] - p.z).length() < 0.9:
				score -= 4.0
		for shrub: Array in arena.map._d.shrubs:
			if Vector2(shrub[0] - p.x, shrub[1] - p.z).length() < 1.3:
				score -= 3.0
		if score > most:
			most = score
			best = p
	return best


func _under_trees(me: Vector3) -> bool:
	var there := Vector2(_foot.x - me.x, _foot.z - me.z).normalized()
	for tree: Array in arena.map._d.trees:
		var d := Vector2(tree[0] - me.x, tree[1] - me.z)
		var along := d.dot(there)
		if along > -8.0 and along < 26.0 and absf(d.cross(there)) < 4.0:
			return true
	return false


## [camera, what it looks at, field of view, lean]
func _shot(v: Fighter) -> Array:
	var side := Vector3.UP.cross(_to) # His left.
	var up := Vector3.UP
	var me := v.get_global_transform_interpolated().origin
	if t < GONE + 0.3: # The boy.
		var face := _sat + up * lerpf(0.62, 0.74, smoothstep(STARE - 0.1, STARE + 0.25, t))
		var x := smoothstep(0.2, GONE, t)
		if t > GONE: # The blast throws the camera back.
			return [face + (_near_cam - face) * lerpf(1.0, 1.5, minf((t - GONE) * 6.0, 1.0)), face + up * 0.3, 62.0, 0.12]
		return [face + (_near_cam - face) * lerpf(1.0, 0.46, x), face, lerpf(46.0, 34.0, x), 0.09 * smoothstep(STARE, GONE, t)]
	if t < ROAR - 0.02: # Behind whoever did it, up over the trees, while he comes out of the ground.
		var x := smoothstep(GONE + 0.3, ROAR + 0.2, t)
		if _roofed: # From above the crowns, forward.
			var there := ((_foot - me) * Vector3(1, 0, 1)).normalized()
			return [me + up * lerpf(17.0, 21.0, x) - there * lerpf(9.0, 1.0, x), _foot + up * lerpf(9.0, 23.0, x), lerpf(64.0, 54.0, x), 0.05]
		var low := me + up * 1.15
		var back := -((_foot - me) * Vector3(1, 0, 1)).normalized()
		var off := back.cross(up) * 0.75
		var room := arena.ray(low, low + back * 4.4 + off)
		var far := 4.4 if room.is_empty() else maxf(low.distance_to(room.position) - 0.4, 1.2)
		var from := low + (back * 4.4 + off).normalized() * far
		var to := _foot + up * lerpf(15.0, 25.0, x)
		return [from + up * 11.0 * x * x + back * 3.0 * x * x, to, lerpf(66.0, 52.0, x)]
	var head := _demon.head_point()
	if t > HIT:
		var f: Dictionary = _flying[mini(seats.find(v.seat), _flying.size() - 1)]
		var from: Vector3 = f.goal
		if t < HIT + 1.25: # Up over the trees after them.
			var x := smoothstep(0.0, 0.35, t - HIT)
			var way := ((me - from) * Vector3(1, 0, 1)).normalized()
			return [from - way * 5.0 + up * lerpf(3.0, 15.0, x), me, lerpf(74.0, 40.0, smoothstep(0.1, 1.2, t - HIT)), 0.06]
		return [head + _to * 25.0 - up * 9.0 - side * 6.0, head - up * 3.0, 50.0, 0.07] # He finds it funny.
	if t < JUMP: # The roar.
		var x := (t - ROAR) / (JUMP - ROAR)
		return [head + _to * lerpf(19.0, 14.0, x) - up * 5.0 + side * 4.0, head - up * 0.6, 50.0, -0.07]
	if t < PULL - 0.3: # Beside Harambe, all the way up.
		var x := clampf((t - JUMP) / (GRAB - JUMP), 0.0, 1.0)
		var him := _leap(x).origin if t < GRAB else _catch.lerp(_demon.palm(0), smoothstep(GRAB, GRAB + 0.4, t))
		var from := him + _to * lerpf(8.5, 11.0, x) - side * lerpf(6.5, 11.0, x) + up * lerpf(-2.2, -4.0, x)
		from.y = maxf(from.y, _spot.y + 13.5)
		return [from, him.lerp(head, 0.36), lerpf(74.0, 62.0, x), -0.10]
	var mid := (_demon.palm(0) + _demon.palm(1)) * 0.5
	if t > PULL + 0.28 and t < SNAP - 0.12: # His belly.
		return [mid + _to * 6.6 + up * 1.2 - side * 2.0, mid, 52.0, 0.12 * (t - PULL)]
	if t < THROW - 0.52: # Both of them.
		var x := smoothstep(PULL - 0.3, THROW - 0.52, t)
		var m := mid.lerp(head, 0.42)
		if t > SNAP: # Back, to see both halves of him.
			var y := 1.0 - pow(1.0 - clampf((t - SNAP) / 0.55, 0.0, 1.0), 3.0)
			return [m + _to * lerpf(17.5, 27.0, y) + side * 3.0 - up * lerpf(1.5, 3.0, y), m.lerp(head - up * 3.0, y), lerpf(50.0, 62.0, y), 0.05 * y - 0.04]
		return [m + _to * lerpf(21.0, 16.5, x) + side * 3.5 - up * 1.5, m, 50.0, -0.04]
	if t < THROW + 0.08: # Over his shoulder: how small they are down there.
		var from := head - side * 6.0 + up * 5.5 - _to * 17.0
		return [from, me.lerp(head + _to * 12.0, 0.45), 66.0, 0.05]
	var f: Dictionary = {}
	for m in _flying:
		if m.seat == v.seat:
			f = m
	if f.is_empty():
		return [head + _to * 20.0, head, 50.0]
	var way := ((f.goal as Vector3) - (f.from as Vector3)).normalized() # Right behind it.
	return [(f.at as Vector3) - way * 7.5 + up * 2.6, (f.at as Vector3).lerp(f.goal, 0.4), 78.0, 0.12 * sin(t * 5.0)]


# --- Small things ----------------------------------------------------------------------------------------------------

func _name(v: Fighter) -> String:
	var n: String = Game.seats[v.seat].name
	return n if n != "" else v.def.name


## Heard by everybody, wherever they are.
func _hear(event: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.clip(event)
	p.bus = &"Sfx"
	p.volume_db = db - 4.0
	p.pitch_scale = pitch
	add_child(p)
	if p.stream:
		p.play()
	_hum.append(p)
	return p


func _strike(loud: bool) -> void:
	_flash = 1.7 if loud else 1.1
	_flash_way = ((_foot + Vector3.UP * 45.0 - _dome.global_position).normalized() + Vector3(randf_range(-0.7, 0.7), randf_range(-0.1, 0.4), randf_range(-0.7, 0.7))).normalized()
	_hear("sfx/child/thunder", 0.0 if loud else -5.0, randf_range(0.85, 1.05))


func _shake(much: float, at_once := true) -> void:
	for w: Variant in arena.views:
		var share := 1.0 if films(w) else 0.45
		w._shake = minf(maxf(w._shake, much * share * float(Game.settings.shake)) if at_once else w._shake + much * share * float(Game.settings.shake), 0.9)


static func _big(p: GPUParticles3D) -> void:
	p.visibility_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)


## Blood on the ground.
func _pool(at: Vector3, wide: float, i: int) -> void:
	var down := arena.ray(at + Vector3.UP * 1.2, at + Vector3.DOWN * 7.0)
	if down.is_empty() or absf((down.normal as Vector3).y) < 0.8:
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/puddle.gdshader")
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * wide
	var pool := MeshInstance3D.new()
	pool.mesh = sheet
	pool.material_override = m
	pool.set_instance_shader_parameter("seed", i * 1.9)
	arena.fx.add_child(pool)
	pool.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, down.normal)), (down.position as Vector3) + Vector3.UP * (0.02 + (i % 20) * 0.0008))
	pool.scale = Vector3(0.05, 1.0, 0.05)
	var w := pool.create_tween()
	w.tween_property(pool, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT)
	w.tween_property(pool, "scale", Vector3(0.02, 1.0, 0.02), 1.0).set_delay(6.0)
	w.tween_callback(pool.queue_free)
