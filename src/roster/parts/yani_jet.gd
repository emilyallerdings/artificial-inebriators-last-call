extends RefCounted
## Yani's Diarrhea Jump, as in the first game: up she goes, floats and steers for 1.6 s, and whoever is in the column under her is sprayed and slowed.
## It isn't a move that goes on (she can smoke up there) but a state: f.mem.jet, on every machine. Moving her is her owner's business (drive).

const SECS := 1.6
const LAUNCH := 10.0 ## m/s
const FALLS := 11.0 ## m/s², a third of what pulls at others...
const THRUST := 6.0 ## ...and the spray holds her up once she sinks.
const STEER := 0.8 ## Of her walking speed.
const TICK := 0.15
const WIDE := 2.4
const DEEP := 9.0
const DMG := 2.0
const SOILED := ["soiled", 2.0, {"speed": 0.55, "color": Color("6a4319")}]
const BROWN := Color(0.3, 0.17, 0.05)
const SQUAT := {"hips": Vector3(16, 0, 0), "spine": Vector3(20, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(-34, 0, 0), "leg_l": Vector3(74, 22, 0), "leg_r": Vector3(74, 22, 0), "shin_l": Vector3(88, 0, 0), "shin_r": Vector3(88, 0, 0),
	"arm_l": Vector3(10, 64, 0), "arm_r": Vector3(10, 64, 0), "fore_l": Vector3(40, 0, 0), "fore_r": Vector3(40, 0, 0)}

static var _blob: ArrayMesh
static var _wet: StandardMaterial3D


static func begin(c: Cast) -> void:
	end(c.f)
	c.f.mem.jet = {"t": 0.0, "next": 0.0, "n": 0, "cast": c, "stream": _stream(c.f)}
	c.f.body.hang = SQUAT
	c.sound("jump", 2.0)
	c.fx().burst(c.f.global_position + Vector3.UP * 0.3, {"count": 26, "dir": Vector3.DOWN, "spread": 80.0, "speed": 9.0, "color": Color(BROWN, 0.95), "add": false, "size": 0.24, "life": 0.6, "gravity": 16.0, "grow": 0.6})
	if c.mine():
		c.f.velocity.y = LAUNCH


static func end(f: Fighter) -> void:
	if not f.mem.has("jet"):
		return
	var s: CPUParticles3D = f.mem.jet.stream
	if is_instance_valid(s):
		s.emitting = false
		s.create_tween().tween_callback(s.queue_free).set_delay(0.6)
	f.mem.erase("jet")
	f.body.hang = {}
	if f.is_local: # It doesn't fling her across the map afterwards.
		var flat := Vector2(f.velocity.x, f.velocity.z).limit_length(f.def.speed * f.stat("speed"))
		f.velocity = Vector3(flat.x, f.velocity.y, flat.y)


## Every machine, every tick.
static func tick(f: Fighter, dt: float) -> void:
	if not f.mem.has("jet"):
		return
	var j: Dictionary = f.mem.jet
	j.t += dt
	if j.t >= SECS or (j.t > 0.3 and f.grounded()) or f.state in [Fighter.S.LAUNCHED, Fighter.S.HELD]:
		end(f)
		return
	if j.t >= j.next:
		j.next = j.t + TICK
		j.n += 1
		_spray(f, j)


## Her owner's machine. False: she isn't up there.
static func drive(f: Fighter, dt: float) -> bool:
	if not f.mem.has("jet"):
		return false
	if f.dodge_t > 0.0 or f._dash_left > 0.0: # A dash gets her out of it.
		end(f)
		return false
	f.velocity.y -= FALLS * dt
	if f.velocity.y < 0.0:
		f.velocity.y = minf(0.0, f.velocity.y + THRUST * dt)
	var wish := f.intent.move.limit_length(1.0) * f.def.speed * STEER * f.stat("speed") if f.state == Fighter.S.FREE and not f.flag("root") else Vector3.ZERO
	var flat := Vector3(f.velocity.x, 0, f.velocity.z).lerp(Vector3(wish.x, 0, wish.z), clampf(6.0 * dt, 0.0, 1.0))
	f.velocity = Vector3(flat.x, f.velocity.y, flat.z)
	f._fall = f.velocity.y
	return true


static func _spray(f: Fighter, j: Dictionary) -> void:
	var c: Cast = j.cast
	var at := f.global_position
	if c.mine():
		for v in f.arena.targets(f):
			var d := v.global_position - at
			if d.y > 0.6 or d.y < -DEEP or Vector2(d.x, d.z).length() > WIDE + v.radius() or f.arena.wall_between(f.center(), v.center()):
				continue
			c.hit(v, {"key": "jet%d" % j.n, "dmg": DMG, "knock": 0.0, "stun": 0.0, "melee": false, "quiet": true, "flurry": true, "dir": Vector3.DOWN, "buff": SOILED})
		f.arena.whack(f, at + Vector3.DOWN * 1.5, 2.0, {"dmg": DMG, "dir": Vector3.DOWN, "from_shot": true})
	if int(j.n) % 2 == 1:
		c.sound("fart", 1.0, randf_range(0.9, 1.1))
	var floor_hit := f.arena.ray(at + Vector3.UP * 0.3, at + Vector3.DOWN * DEEP)
	if floor_hit.is_empty():
		return
	var n: Vector3 = floor_hit.normal
	var fx := f.arena.fx
	fx.burst(floor_hit.position + n * 0.1, {"count": 12, "dir": n, "spread": 65.0, "speed": 6.5, "color": Color(BROWN.darkened(0.15), 0.95), "add": false, "size": 0.2, "life": 0.6, "gravity": 18.0, "grow": 0.5})
	fx.smoke(floor_hit.position + n * 0.5, 0.8, Color(0.42, 0.28, 0.1, 0.3), 4, 0.7)
	if int(j.n) % 2 == 1:
		_mess(fx, floor_hit.position + Vector3(sin(j.t * 13.0), 0, cos(j.t * 17.0)) * 0.5, n, 1.1 * (0.8 + 0.4 * absf(sin(j.t * 7.0))), j.t)


## What pours out of her.
static func _stream(f: Fighter) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.local_coords = false
	s.amount = 220
	s.lifetime = 0.42
	s.direction = Vector3.DOWN
	s.spread = 13.0
	s.initial_velocity_min = 17.0
	s.initial_velocity_max = 24.0
	s.gravity = Vector3(0, -30, 0)
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.14
	s.scale_amount_min = 0.25
	s.scale_amount_max = 0.6
	s.color = Color(BROWN.lightened(0.06), 0.9)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Fx.puff()
	quad.material = m
	s.mesh = quad
	s.position = Vector3(0, 0.62, 0.1)
	f.add_child(s)
	return s


## A brown puddle with drops round it, for six seconds.
static func _mess(fx: Fx, at: Vector3, n: Vector3, r: float, turn: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _blot()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(m)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, turn * 9.0), at + n * 0.012)
	m.scale = Vector3(0.1, 1.0, 0.1)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(r, 1.0, r), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_interval(4.9)
	tw.tween_property(m, "scale", Vector3(0.02, 0.1, 0.02), 1.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)


static func _blot() -> ArrayMesh:
	if _blob:
		return _blob
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := [[Vector2.ZERO, 0.72]]
	for i in 11:
		spots.append([Vector2.from_angle(i * 2.4) * (0.82 + 0.3 * fposmod(i * 0.618, 1.0)), 0.05 + 0.08 * fposmod(i * 0.37, 1.0)])
	for s: Array in spots:
		var big: bool = s[1] > 0.5
		var sides := 40 if big else 9
		var edge := func(i: int) -> Vector3:
			var a := TAU * i / sides
			var q: Vector2 = s[0] + Vector2.from_angle(a) * s[1] * (1.0 + (0.1 * sin(a * 5.0) + 0.09 * sin(a * 9.0 + 1.0) + 0.05 * sin(a * 14.0) if big else 0.0))
			return Vector3(q.x, 0.0, q.y)
		for i in sides:
			for p: Vector3 in [Vector3(s[0].x, 0.02, s[0].y), edge.call(i), edge.call(i + 1)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	if _wet == null:
		_wet = StandardMaterial3D.new()
		_wet.albedo_color = BROWN.darkened(0.25)
		_wet.roughness = 0.35
		_wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(_wet)
	_blob = st.commit()
	return _blob
