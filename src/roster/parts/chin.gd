extends Node3D
## Who Frank calls for his ultimate. He hangs in the air and drinks the dark out of the room, lets it all go at once, and in the dark he goes
## from one to the next: whoever is nearest, three of them, or as many as there are. Then he takes the dark away with him.
## Every machine runs its own; Frank's owner decides whom he goes for, whether he gets hold of them, and when he leaves (Arena.tell).

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const MODEL := "res://assets/fighters/frank_chin.glb"
const VIOLET := Color("8d3bff")
const BLACK := Color(0.02, 0.008, 0.04, 0.62)

const MOST := 3 ## People in one visit.
const CHARGE := 2.6
const STUNNED := 0.75 ## From the wave to the first one he goes for.
const SPEED := 70.0
const GIVE_UP := 4.0 ## Somebody who dodges this long is let off.
const PATIENCE := 4.6 ## So long he waits for somebody to come back from a knockout.
const TALL := 1.75
const FIRST := 0.6 ## The first blow after the grab.
const STEP := 0.135
const BLOWS := 8
const DRAW := FIRST + STEP * BLOWS + 0.04 ## He draws back for the last one...
const LAST := DRAW + 0.26 ## ...and it lands.
const REST := 0.32

enum Do { CHARGE, WAIT, GO, COMBO, LEAVE }

var c: Cast
var f: Fighter
var arena: Arena
var thing: Thing
var body: Body
var doing := Do.CHARGE
var t := 0.0
var prey: Fighter
var done: Array[int] = []
var quota := 0
var let_go := false ## The wave is out.
var _anchor := Vector3.ZERO
var _lift := 2.0
var _way := Vector3.FORWARD
var _tries := 0
var _hit := 0
var _vel := Vector3.ZERO
var _ghost := 0.0
var _drink: Array[GPUParticles3D] = []
var _core: MeshInstance3D
var _glow := OmniLight3D.new()
var _dark := false


static func summon(c_: Cast) -> void:
	var old: Variant = c_.f.get_meta("chin") if c_.f.has_meta("chin") else null
	if is_instance_valid(old):
		old.thing.finish()
	var n: Node3D = new()
	n.c = c_
	n.f = c_.f
	n.arena = c_.arena
	var at := c_.f.global_position + c_.flat() * 1.6
	var wall := c_.arena.ray(c_.f.center(), at + Vector3.UP)
	if not wall.is_empty():
		at = c_.f.global_position
	var up := c_.arena.ray(at + Vector3.UP, at + Vector3.UP * 5.6)
	at.y += clampf(up.position.y - at.y - TALL - 0.3, 0.4, 2.9) if not up.is_empty() else 2.9
	n.top_level = true
	c_.f.set_meta("chin", n)
	n.thing = c_.thing({"at": at, "life": 60.0, "look": n, "tick": func(_t: Thing, dt: float) -> void: n.tick(dt), "end": func(_t: Thing) -> void: n.over(), "gone": func(_t: Thing) -> void: n.over()})
	n.global_position = at
	n.rotation.y = c_.f.intent.yaw
	n.reset_physics_interpolation()
	n.arrive()


func arrive() -> void:
	add_to_group("in_the_dark")
	var d := FighterDef.new()
	d.id = "frank_chin"
	d.height = TALL
	body = Body.new()
	add_child(body)
	body.setup(d, MODEL)
	body.stance.merge({"spine": Vector3(4, 0, 0), "head": Vector3(6, 0, 0), "arm_l": Vector3(8, 24, 0), "arm_r": Vector3(8, 24, 0), "fore_l": Vector3(24, 0, 0), "fore_r": Vector3(24, 0, 0), "fist_l": Vector3(0.3, 0, 0), "fist_r": Vector3(0.3, 0, 0)}, true)
	body.wear(Game.alt_of(Game.seats, f.seat))
	body.play(_CHARGING)
	var rim := ShaderMaterial.new() # So that he can be made out in his own dark.
	rim.shader = _rim_paint()
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = rim
	_glow.light_color = VIOLET
	_glow.light_energy = 0.0
	_glow.omni_range = 9.0
	add_child(_glow)
	_glow.position = Vector3(0, 1.1, -0.5)
	_core = Kit2.part(Kit2.ball(1.0), _core_paint(), Vector3(0, 1.08, -0.42), Vector3.ZERO, false)
	_core.scale = Vector3.ONE * 0.01
	add_child(_core)
	_drink = [_stream(46, 5.5, 1.1, Vector2(0.5, 0.5), BLACK, false), _stream(60, 6.5, 0.85, Vector2(0.05, 0.6), Color(1.5, 0.5, 3.2, 0.8), true)]
	arena.fx.smoke(global_position + Vector3.UP, 1.6, BLACK, 26, 1.0)
	arena.fx.light(global_position + Vector3.UP, VIOLET, 6.0, 8.0, 0.4)
	_sound("sfx/koishi/vanish", 0.0, 0.6)
	_sound("sfx/suika/charge", 2.0, 0.85)
	_sound("sfx/yandere_dev/aura", -4.0, 0.6)


func tick(dt: float) -> void:
	t += dt
	if arena.phase == Arena.Phase.OVER and doing != Do.LEAVE:
		_leave()
	match doing:
		Do.CHARGE: _charging(dt)
		Do.WAIT: _waiting()
		Do.GO: _going(dt)
		Do.COMBO: _combo()
		Do.LEAVE:
			body.fade(clampf(t / 0.55, 0.0, 1.0))
			position.y += dt * 1.5
			if t > 0.9:
				thing.finish()
				return
	body.animate(dt, _vel, "air", 0.0)
	_glow.light_energy = lerpf(_glow.light_energy, 5.0 if doing == Do.CHARGE else 2.2 if doing != Do.LEAVE else 0.0, dt * 4.0)


## What Frank's owner says. a: x is the seat. b: a place.
func told(what: String, a: Vector3, b: Vector3) -> void:
	if doing == Do.LEAVE:
		return
	if not let_go:
		_release()
	match what:
		"chin_go":
			prey = arena.by_seat(int(a.x))
			if prey == null:
				return
			_to(Do.GO)
			_tries = 0
			_sound("sfx/flowery/dash_go", 2.0, 0.6)
			_sound("sfx/koishi/vanish", -3.0, 1.3)
			_puff(center(), 0.9)
		"chin_grab":
			prey = arena.by_seat(int(a.x))
			if prey == null:
				return
			done.append(prey.seat)
			_anchor = b
			var up := arena.ray(b + Vector3.UP * 0.9, b + Vector3.UP * (2.3 + prey.def.height))
			_lift = clampf(up.position.y - b.y - prey.def.height - 0.15, 0.0, 2.1) if not up.is_empty() else 2.1
			_hit = 0
			_way = ((b - global_position) * Vector3(1, 0, 1)).normalized()
			if _way.length() < 0.5:
				_way = Vector3.FORWARD
			_to(Do.COMBO)
			body.play(_CHOKE)
			_sound("sfx/frank/chin_grab", 3.0, 0.8)
			_shake(0.35)
		"chin_next":
			if prey and prey.seat not in done:
				done.append(prey.seat)
			prey = null
			_to(Do.WAIT)
			t = STUNNED - REST
		"chin_leave":
			_leave()


## Where somebody he has by the throat hangs; null if he has nobody.
func holds(v: Fighter) -> Variant:
	if doing == Do.LEAVE:
		return null
	if doing != Do.COMBO or v != prey: # The word of it isn't here yet.
		return v.global_position
	var sway := Vector3.ZERO
	if t > FIRST:
		var i := (t - FIRST) / STEP
		sway = _side(int(i)) * -0.28 * (1.0 - fposmod(i, 1.0)) if i < BLOWS else Vector3.ZERO
	return _anchor + Vector3.UP * _lift * smoothstep(0.08, 0.5, t) + sway


func center() -> Vector3:
	return global_transform * Vector3(0, TALL * 0.52, 0)


func over() -> void:
	if _dark:
		_dark = false
		Darkness.end(arena, center())


# --- What he does ----------------------------------------------------------------------------------------------------

func _to(what: Do) -> void:
	doing = what
	t = 0.0
	_vel = Vector3.ZERO


func _charging(dt: float) -> void:
	var x := clampf(t / CHARGE, 0.0, 1.0)
	position.y += sin(t * 2.2) * 0.22 * dt
	var shiver := x * x * 0.03
	body.position = Vector3(sin(t * 71.0), sin(t * 83.0), 0) * shiver
	_core.scale = Vector3.ONE * (0.05 + 0.5 * x * x * (1.0 + 0.08 * sin(t * 40.0)))
	if Engine.get_physics_frames() % maxi(2, 9 - int(x * 7.0)) == 0: # It comes from everywhere.
		var way := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.8), randf_range(-1, 1)).normalized()
		var mid := _core.global_position
		var knee := mid + way.rotated(Vector3.UP, 0.35) * randf_range(1.0, 1.8)
		arena.fx.beam(mid + way * randf_range(2.6, 4.2), knee, VIOLET, 0.025, 0.12)
		arena.fx.beam(knee, mid, VIOLET, 0.035, 0.12)
	if t > CHARGE - 0.5:
		for p in _drink:
			p.emitting = false
	if t >= CHARGE and not let_go:
		_release()


func _release() -> void:
	let_go = true
	for p in _drink:
		p.emitting = false
	_core.visible = false
	body.position = Vector3.ZERO
	body.play(_RELEASE)
	_to(Do.WAIT)
	# How many there are to fight. Who is only knocked out for a moment counts, who is out of the match doesn't.
	var there := arena.fighters.filter(func(v: Fighter) -> bool: return v != f and (f.team < 0 or v.team != f.team) and (v.alive() or Game.rules.mode != Game.Mode.LAST_CALL or arena.lives[v.seat] > 0))
	quota = mini(MOST, there.size())
	var mid := center()
	_dark = true
	Darkness.begin(arena, mid)
	arena.fx.light(mid, VIOLET, 22.0, 30.0, 0.7)
	arena.fx.ring(mid, 16.0, VIOLET, 0.55)
	arena.fx.ring(mid, 11.0, Color("d8b0ff"), 0.4, Vector3.RIGHT)
	arena.fx.ring(mid, 11.0, Color("d8b0ff"), 0.4, Vector3.BACK)
	arena.fx.burst(mid, {"count": 60, "speed": 34.0, "color": Color(1.6, 0.6, 3.4), "size": 0.07, "stretch": 9.0, "life": 0.7, "gravity": 0.0, "drag": 3.0})
	arena.fx.burst(mid, {"count": 44, "speed": 22.0, "color": BLACK, "add": false, "size": 1.3, "life": 1.1, "gravity": 0.0, "drag": 5.0, "grow": 2.4})
	_sound("sfx/frank/chin_boom", 6.0, 0.75)
	_sound("sfx/frank/chin_thunder", 4.0, 0.7)
	_sound("common/time_stop", 2.0, 0.5)
	for w: Variant in arena.views:
		w.shake_at(w.cam.global_position if w.get("cam") is Camera3D else mid, 0.7)


func _waiting() -> void:
	_stand_up()
	if not f.is_local or t < STUNNED:
		return
	if done.size() >= quota:
		arena.tell.rpc(f.seat, "chin_leave", Vector3.ZERO, Vector3.ZERO)
		return
	var best: Fighter = null
	var near := INF
	for v in arena.enemies(f):
		var far := v.global_position.distance_to(global_position) + (500.0 if v.flag("unseen") else 0.0)
		if v.seat not in done and v.safe <= 0.0 and far < near:
			near = far
			best = v
	if best:
		arena.tell.rpc(f.seat, "chin_go", Vector3(best.seat, 0, 0), Vector3.ZERO)
	elif t > STUNNED + PATIENCE:
		arena.tell.rpc(f.seat, "chin_leave", Vector3.ZERO, Vector3.ZERO)


## Straight at them, through whatever is in the way.
func _going(dt: float) -> void:
	if not is_instance_valid(prey) or not prey.alive():
		if f.is_local: # Somebody else was quicker. It doesn't count as one of his.
			prey = null
			_to(Do.WAIT)
			t = STUNNED - 0.1
		return
	var to := prey.center() - center()
	var far := to.length()
	var way := to / maxf(far, 0.01)
	var pace := SPEED * smoothstep(-0.05, 0.16, t)
	var go := minf(maxf(far - 1.0, 0.0), pace * dt)
	_vel = way * go / dt
	var at := center() + way * go
	if far > 2.4: # Head first.
		var b := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.97 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -1.35)
		_put(at, b)
		if body.clip != _FLYING:
			body.play(_FLYING)
		_ghost -= dt
		if _ghost <= 0.0:
			_ghost = 0.03
			body.ghost(arena.fx, VIOLET, 0.35)
			_puff(at, 0.45)
	else:
		_put(at, _facing(way))
	if f.is_local and far < 2.0 + prey.radius():
		_tries += 1
		if c.hit(prey, {"dmg": 4.0, "knock": 0.0, "stun": 0.5, "hold": LAST + 0.5, "melee": false, "key": "grab%d_%d" % [done.size(), _tries], "sound": "grab"}):
			arena.tell.rpc(f.seat, "chin_grab", Vector3(prey.seat, 0, 0), prey.global_position)
			return
	if f.is_local and t > GIVE_UP:
		arena.tell.rpc(f.seat, "chin_next", Vector3.ZERO, Vector3.ZERO)


## By the throat and up, eight blows from eight sides, and one that ends it.
func _combo() -> void:
	if not is_instance_valid(prey) or not prey.alive():
		if f.is_local:
			arena.tell.rpc(f.seat, "chin_next", Vector3.ZERO, Vector3.ZERO)
		return
	var mid := prey.center()
	if t < FIRST - 0.06:
		_put(mid - _way * 0.95 + Vector3.DOWN * 0.18, _facing(_way))
	elif _hit < BLOWS:
		if t >= FIRST + STEP * _hit - 0.04 and body.get_meta("blow", -1) != _hit: # There, before the last picture of him has faded.
			body.set_meta("blow", _hit)
			body.ghost(arena.fx, VIOLET, 0.3)
			var side := _side(_hit)
			_put(mid + side * 1.0 + Vector3.UP * [0.1, 0.45, -0.25, 0.2][_hit % 4], _facing(-side))
			reset_physics_interpolation()
			body.play(_BLOWS[_hit % _BLOWS.size()])
			_sound("whoosh", -5.0, 1.3)
		if t >= FIRST + STEP * _hit:
			var way := (mid - center()).normalized()
			c.hit(prey, {"dmg": 2.2, "knock": 2.0, "stun": 0.3, "melee": false, "dir": way, "key": "blow%d_%d" % [done.size(), _hit], "sound": "sfx/jotaro/punch"})
			var across := way.cross(Vector3.UP).rotated(way, _hit * 1.1) * 1.1
			arena.fx.beam(mid - across, mid + across, VIOLET, 0.05, 0.14)
			arena.fx.smoke(mid, 0.45, BLACK, 5, 0.5)
			_shake(0.14)
			_hit += 1
	elif t < LAST:
		if body.clip != _FINISH:
			body.ghost(arena.fx, VIOLET, 0.3)
			body.play(_FINISH)
			reset_physics_interpolation()
		_put(mid - _way * (1.9 - 0.9 * smoothstep(LAST - 0.08, LAST, t)) + Vector3.UP * 0.15, _facing(_way))
	elif _hit == BLOWS:
		_hit += 1
		body.set_meta("blow", -1)
		c.hit(prey, {"dmg": 12.0, "knock": 24.0, "lift": 0.45, "melee": false, "dir": _way, "key": "end%d" % done.size(), "sound": "sfx/frank/chin_last"})
		arena.fx.ring(mid, 3.6, VIOLET, 0.35, _way)
		arena.fx.burst(mid, {"count": 30, "dir": _way, "spread": 40.0, "speed": 20.0, "color": Color(1.6, 0.6, 3.4), "size": 0.06, "stretch": 8.0, "life": 0.5, "gravity": 0.0})
		arena.fx.smoke(mid, 1.4, BLACK, 18, 0.9)
		_shake(0.7)
	elif t > LAST + REST and f.is_local:
		arena.tell.rpc(f.seat, "chin_next", Vector3.ZERO, Vector3.ZERO)


func _leave() -> void:
	_to(Do.LEAVE)
	prey = null
	_stand_up()
	for p in _drink:
		p.emitting = false
	body.position = Vector3.ZERO
	body.play(_CURL)
	arena.fx.smoke(center(), 1.6, BLACK, 26, 1.0)
	_sound("common/power_down", 2.0, 0.8)
	_sound("sfx/koishi/vanish", 2.0, 0.7)
	over()


# --- Small things ----------------------------------------------------------------------------------------------------

func _side(i: int) -> Vector3:
	return (-_way).rotated(Vector3.UP, i * 2.4 + 0.9)


func _facing(way: Vector3) -> Basis:
	var flat := way * Vector3(1, 0, 1)
	return Basis.looking_at(flat.normalized(), Vector3.UP) if flat.length() > 0.05 else global_basis.orthonormalized()


## Middle of the body and how he is turned.
func _put(mid: Vector3, b: Basis) -> void:
	global_transform = Transform3D(b, mid - b * Vector3(0, TALL * 0.52, 0))


func _stand_up() -> void:
	if global_basis.y.y < 0.999:
		var ahead := -global_basis.z if absf(global_basis.z.y) < 0.9 else global_basis.y
		_put(center(), _facing(ahead))


func _sound(event: String, db := 0.0, pitch := 1.0) -> void:
	Sfx.at(event, center(), db, pitch)


func _shake(much: float) -> void:
	for w: Variant in arena.views:
		w.shake_at(center(), much)


func _puff(at: Vector3, size: float) -> void:
	arena.fx.burst(at, {"count": 5, "speed": 1.4, "color": BLACK, "add": false, "size": size, "life": 0.5, "gravity": 0.0, "grow": 1.6, "box": 0.3})


## Something that comes in from all round and is gone when it reaches him.
func _stream(count: int, far: float, secs: float, size: Vector2, color: Color, thin: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	m.emission_sphere_radius = far
	m.gravity = Vector3.ZERO
	m.radial_velocity_min = -far / secs
	m.radial_velocity_max = -far / secs
	m.orbit_velocity_min = 0.03
	m.orbit_velocity_max = 0.1
	m.scale_min = 0.5
	m.scale_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0.9))
	g.add_point(0.35, Color(1, 1, 1, 0.9))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	m.color_ramp = ramp
	var mesh := Fx._sprite(size, color, thin, Fx.dot() if thin else Fx.puff())
	if thin:
		m.particle_flag_align_y = true
		(mesh.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		(mesh.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	p.draw_pass_1 = mesh
	p.process_material = m
	p.amount = count
	p.lifetime = secs
	p.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	add_child(p)
	p.position = Vector3(0, 1.08, -0.42)
	return p


const RIM_CODE := "shader_type spatial; render_mode unshaded, blend_add, shadows_disabled;
void fragment() { float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); ALBEDO = vec3(0.75, 0.25, 2.0) * e * (0.8 + 0.2 * sin(TIME * 9.0)); }"
static var _rim: Shader

static func _rim_paint() -> Shader:
	if _rim == null:
		_rim = Shader.new()
		_rim.code = RIM_CODE
	return _rim


const PAINT_CODE := "shader_type spatial; render_mode unshaded, shadows_disabled;
void fragment() { float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); ALBEDO = vec3(0.004, 0.0, 0.01) + vec3(0.75, 0.22, 2.2) * e * (1.4 + 0.5 * sin(TIME * 31.0)); }"
static var _paint: Shader

static func _core_paint() -> ShaderMaterial:
	if _paint == null:
		_paint = Shader.new()
		_paint.code = PAINT_CODE
	var m := ShaderMaterial.new()
	m.shader = _paint
	return m


const _TIGHT := {"hips": [18, 0], "spine": [26, 0], "chest": [20, 0], "head": [22, 0], "arm_l": [62, -8], "arm_r": [62, -8], "fore_l": 74, "fore_r": 74, "fist_l": 0.15, "fist_r": 0.15, "leg_l": [84, 6], "leg_r": [66, 6], "shin_l": 104, "shin_r": 92, "foot_l": 30, "foot_r": 30}
const _OPEN := {"hips": [-8, 0], "spine": [-16, 0], "chest": [-24, 0], "head": [-34, 0], "arm_l": [-10, 104], "arm_r": [-10, 104], "fore_l": 6, "fore_r": 6, "fist_l": 0.0, "fist_r": 0.0, "leg_l": [-6, 14], "leg_r": [-16, 14], "shin_l": 14, "shin_r": 26, "foot_l": 36, "foot_r": 36}

static var _CHARGING := Clip.make(9.0, [[0.0, {}], [0.7, {"spine": [-4, 0], "chest": [-8, 0], "head": [14, 0], "arm_l": [20, 58], "arm_r": [20, 58], "fore_l": 34, "fore_r": 34, "fist_l": 0.05, "fist_r": 0.05, "leg_l": [14, 6], "leg_r": [2, 6], "shin_l": 26, "shin_r": 38, "foot_l": 34, "foot_r": 34}],
	[CHARGE - 0.35, _TIGHT, "in"], [9.0, _TIGHT]])
static var _RELEASE := Clip.make(1.1, [[0.0, _TIGHT], [0.07, _OPEN], [0.7, _OPEN], [1.1, {}]])
static var _FLYING := Clip.make(9.0, [[0.0, {}], [0.07, {"spine": -8, "chest": -10, "head": -42, "arm_l": [168, 10], "arm_r": [176, 6], "fore_l": 8, "fore_r": 4, "fist_l": 0.1, "fist_r": 0.1, "leg_l": [-6, 4], "leg_r": [4, 4], "shin_l": 10, "shin_r": 28, "foot_l": 40, "foot_r": 40}], [9.0, {"spine": -8, "chest": -10, "head": -42, "arm_l": [168, 10], "arm_r": [176, 6], "fore_l": 8, "fore_r": 4, "leg_l": [-6, 4], "leg_r": [4, 4], "shin_l": 10, "shin_r": 28, "foot_l": 40, "foot_r": 40}]])
static var _CHOKE := Clip.make(FIRST, [[0.0, {"chest": [4, 20], "arm_r": [70, 0], "fore_r": 60}], [0.06, {"spine": 6, "chest": [6, 26], "head": [-6, -22], "arm_r": [104, -4], "fore_r": 4, "fist_r": 0.7, "arm_l": [-20, 34], "fore_l": 40, "leg_l": [22, 6], "shin_l": 40, "leg_r": [-10, 6], "shin_r": 30, "foot_l": 30, "foot_r": 34}],
	[FIRST, {"spine": -6, "chest": [-6, 26], "head": [-16, -22], "arm_r": [118, -4], "fore_r": 2, "fist_r": 0.8, "arm_l": [-26, 40], "fore_l": 60, "leg_l": [18, 6], "shin_l": 40, "leg_r": [-14, 6], "shin_r": 34, "foot_l": 30, "foot_r": 34}, "line"]], {"aims": false})
static var _HOOK := Clip.make(0.3, [[0.0, {"chest": [-8, -44], "spine": [-4, -10], "arm_r": [40, 70], "fore_r": 110, "head": [0, 34]}], [0.045, {"chest": [14, 48], "spine": [10, 14], "arm_r": [92, -18], "fore_r": 14, "arm_l": [-30, 40], "fore_l": 90, "head": [-10, -40], "leg_l": [44, 6], "shin_l": 60, "leg_r": [-34, 8], "shin_r": 20}, "in"], [0.3, {"chest": [12, 42], "arm_r": [84, -14], "fore_r": 24, "leg_l": [40, 6], "shin_l": 60, "leg_r": [-30, 8], "shin_r": 24}]], {"aims": false})
static var _KNEE := Clip.make(0.3, [[0.0, {"chest": -10, "arm_l": [120, 10], "arm_r": [120, 10], "leg_r": [-30, 6], "shin_r": 80}], [0.045, {"spine": 22, "chest": 16, "head": -20, "arm_l": [50, 0], "arm_r": [50, 0], "fore_l": 60, "fore_r": 60, "leg_r": [112, 2], "shin_r": 128, "leg_l": [-14, 6], "shin_l": 14, "foot_l": 40}, "in"], [0.3, {"spine": 16, "leg_r": [96, 2], "shin_r": 120, "leg_l": [-14, 6], "shin_l": 20}]], {"aims": false})
static var _BLOWS: Array[Clip] = [_HOOK, _HOOK.mirrored(), _KNEE, _HOOK, _KNEE.mirrored(), _HOOK.mirrored()]
static var _FINISH := Clip.make(0.75, [[0.0, {"chest": [-14, -50], "spine": [-10, -16], "arm_r": [-50, 40], "fore_r": 128, "arm_l": [94, 10], "fore_l": 6, "head": [0, 44], "leg_l": [30, 8], "shin_l": 50, "leg_r": [-24, 8], "shin_r": 50}], [0.17, {"chest": [-18, -56], "spine": [-12, -18], "arm_r": [-60, 44], "fore_r": 134, "arm_l": [98, 10], "fore_l": 4, "head": [0, 48], "leg_l": [36, 8], "shin_l": 60, "leg_r": [-28, 8], "shin_r": 60}],
	[0.25, {"chest": [22, 58], "spine": [16, 18], "arm_r": [98, 6], "fore_r": 0, "fist_r": 0.1, "arm_l": [-40, 40], "fore_l": 80, "head": [-16, -52], "leg_l": [62, 6], "shin_l": 70, "leg_r": [-44, 8], "shin_r": 10, "foot_r": 40}, "in"], [0.75, {"chest": [18, 50], "spine": [12, 14], "arm_r": [92, 8], "fore_r": 6, "fist_r": 0.1, "arm_l": [-34, 40], "fore_l": 80, "head": [-12, -46], "leg_l": [56, 6], "shin_l": 70, "leg_r": [-40, 8], "shin_r": 16, "foot_r": 40}]], {"aims": false})
static var _CURL := Clip.make(9.0, [[0.0, {}], [0.4, _TIGHT], [9.0, _TIGHT]])
