extends Node3D
## Rat Chef's olive oil: the patches one throw leaves on the floor. Patches that touch flow together. Everybody slides on them;
## whoever stood in them is "oiled up" for a while and takes more damage from fire; and once lit, all of it burns. Fire jumps to oil
## that lies close by, and oily people who touch it burn for a while and light whatever oil they get to.
## Every machine keeps its own copy; only the thrower's machine decides whom the fire hurts.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Self := preload("res://src/roster/parts/oil.gd")

const MOST := 32 ## Patches in one throw, as in the shader.
const LASTS := 9.0 ## Seconds a patch lies there...
const BURNS := 4.5 ## ...and how long it burns.
const JUMPS := 1.3 ## How far fire gets from the edge of one patch to the next, in metres...
const JUMP_SPEED := 5.0 ## ...and how fast.
const ALIGHT_FOR := 3.0 ## How long oily people carry it.
const SLICK := {"speed": 0.55, "grip": 0.09}
const OILED := {"fire": 1.75}
const OILED_FOR := 6.0
const GOLD := Color(0.6, 0.38, 0.0)
const HOT := Color("ff8a2a")

const SURFACE := "shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec4 blobs[32]; // x, z, radius, how hot
uniform float level[32]; // y
uniform int count = 0;
instance uniform int me = 0;
varying vec3 w;
varying vec3 up;
float part(int i, vec2 p) {
	if (blobs[i].z < 0.02 || abs(level[i] - level[me]) > 0.45) { return 0.0; }
	vec2 d = p - blobs[i].xy;
	float q = max(1.0 - dot(d, d) / (blobs[i].z * blobs[i].z * 2.25), 0.0);
	return q * q;
}
float pool(vec2 p) { float s = 0.0; for (int i = 0; i < count; i++) { s += part(i, p); } return s; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() {
	vec2 p = w.xz + vec2(sin(w.z * 5.1 + w.x * 2.3), sin(w.x * 4.7 - w.z * 1.9)) * 0.055;
	float mine = part(me, p);
	float sum = 0.0;
	float heat = 0.0;
	for (int i = 0; i < count; i++) { // Each bit of a joined pool is drawn by the patch that is strongest there.
		float o = part(i, p);
		if (o > mine || (o == mine && i < me)) { discard; }
		sum += o;
		heat += o * blobs[i].w;
	}
	if (sum < 0.3086) { discard; }
	heat /= sum;
	float e = 0.03;
	float ripple = sin(w.x * 7.0 + TIME * 1.3) * sin(w.z * 6.0 - TIME * 1.1) * 0.05;
	vec2 slope = vec2(pool(p + vec2(e, 0.0)) - sum, pool(p + vec2(0.0, e)) - sum) / e;
	float rim = 1.0 - smoothstep(0.3086, 0.52, sum);
	vec3 n = normalize(up - vec3(slope.x, 0.0, slope.y) * (0.05 + rim * 0.55) + vec3(ripple, 0.0, ripple));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 oil = mix(vec3(0.38, 0.235, 0.0), vec3(0.14, 0.08, 0.0), rim);
	float lick = 0.6 + 0.4 * sin(w.x * 9.0 + TIME * 11.0) * sin(w.z * 8.0 - TIME * 9.0);
	ALBEDO = mix(oil, vec3(0.12, 0.05, 0.01), heat);
	EMISSION = oil * 0.3 + vec3(1.5, 0.34, 0.02) * heat * lick;
	ROUGHNESS = 0.07;
	SPECULAR = 0.8;
	ALPHA = mix(0.56, 0.9, rim);
}"

static var _shader: Shader

var c: Cast
var age := 0.0
var patches: Array[Dictionary] = [] ## at, r, from (when it lands), lit (when it catches fire), node, flames
var waiting := true ## The blob is still in the air.

var _mat := ShaderMaterial.new()
var _light: OmniLight3D
var _hurt := {} ## seat -> when the fire bites again
var _drops: Array[Dictionary] = []


## The oil of a new throw: it exists from the start, so that the drops on the way have somewhere to go.
static func spill(cast: Cast) -> Node3D:
	var o: Node3D = Self.new()
	o.c = cast
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SURFACE
	o._mat.shader = _shader
	o._mat.render_priority = -1
	var th := cast.thing({"at": Vector3.ZERO, "look": o, "life": 60.0, "tick": func(t: Thing, dt: float) -> void:
		o._tick(dt)
		if not o.waiting and o.patches.is_empty() and o._drops.is_empty():
			t.finish()})
	th.set_meta("oil", o)
	return o


## Everything this fighter has thrown that is still there.
static func of(f: Fighter) -> Array:
	return f.arena.things.values().filter(func(t: Thing) -> bool: return t.has_meta("oil") and t.cast.f == f).map(func(t: Thing) -> Node3D: return t.get_meta("oil"))


static func gloss(alpha := 0.93) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(GOLD, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = 0.05
	m.metallic_specular = 0.9
	m.emission_enabled = true
	m.emission = GOLD
	m.emission_energy_multiplier = 0.12
	m.rim_enabled = true
	m.rim = 0.25
	return m


## A drop that flies off and leaves a patch where it lands.
func drop(from: Vector3, vel: Vector3, r: float, size := 0.07) -> void:
	var p := from
	var v := vel
	var t := 0.0
	var way := PackedVector3Array([p])
	var ground := {}
	while t < 1.6 and ground.is_empty():
		var q := p + v * 0.04
		v.y -= 18.0 * 0.04
		t += 0.04
		var hit := c.arena.ray(p, q)
		if not hit.is_empty():
			if hit.normal.y > 0.6:
				ground = hit
				q = hit.position
			else: # Runs down a wall.
				q = hit.position + hit.normal * 0.06
				v = Vector3(0, minf(v.y, 0.0), 0)
		p = q
		way.append(p)
	var ball := Kit.orb(size, gloss())
	add_child(ball)
	ball.global_position = from
	_drops.append({"node": ball, "way": way, "t": 0.0})
	if not ground.is_empty():
		puddle(ground.position, ground.normal, r, t)


func puddle(at: Vector3, normal: Vector3, r: float, wait := 0.0) -> void:
	if patches.size() >= MOST:
		return
	var m := PlaneMesh.new()
	m.size = Vector2.ONE * r * 3.1
	m.subdivide_width = 0
	var n := Kit.shape(m, _mat)
	add_child(n)
	n.global_position = at + normal * (0.022 + 0.0007 * patches.size())
	n.global_basis = Basis(Quaternion(Vector3.UP, normal))
	n.reset_physics_interpolation()
	patches.append({"at": at, "r": r, "from": age + wait, "lit": INF, "node": n})
	_number()


func _number() -> void:
	for i in patches.size():
		(patches[i].node as MeshInstance3D).set_instance_shader_parameter("me", i)


## The blob bursts: a big patch underneath, and drops all round.
func pop(at: Vector3) -> void:
	waiting = false
	var rng := RandomNumberGenerator.new() # Its own, so that it is the same everywhere whenever it happens.
	rng.seed = c.id
	var fx := c.arena.fx
	fx.burst(at, {"count": 60, "speed": 10.5, "color": Color(0.8, 0.52, 0.03, 0.9), "add": false, "size": 0.24, "life": 0.7, "gravity": 17.0, "grow": 0.5})
	fx.burst(at, {"count": 18, "speed": 6.5, "color": Color(1.4, 1.2, 0.5, 0.8), "size": 0.07, "stretch": 5.0, "life": 0.5, "gravity": 14.0})
	fx.ring(at, 3.8, Color("e8c22e"), 0.3)
	Sfx.at("sfx/rat_chef/splat", at, 1.0)
	var below := c.arena.ray(at + Vector3.UP * 0.25, at + Vector3.DOWN * 9.0)
	if not below.is_empty():
		puddle(below.position, below.normal, 3.1, sqrt(maxf(at.y - below.position.y, 0.0) * 0.11))
	for i in 11:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + rng.randf_range(-0.3, 0.3)) / 11.0)
		drop(at + Vector3.UP * 0.2, way * rng.randf_range(5.6, 9.4) + Vector3.UP * rng.randf_range(2.8, 5.2), rng.randf_range(0.85, 1.4), rng.randf_range(0.13, 0.22))


## The patch a point is in, if any. lit: only burning ones; otherwise only ones that don't burn yet.
func under(p: Vector3, wide: float, lit: bool, high: float) -> bool:
	for e in patches:
		var d: Vector3 = p - e.at
		if d.y <= -0.7 or d.y >= high or age < e.from or (age >= e.lit) != lit:
			continue
		var gap := Vector2(d.x, d.z).length() - wide
		if gap < e.r and gap < _size(e): # It never gets bigger than r.
			return true
	return false


## Where fire from a pan would reach this oil: the nearest point in a wedge. Vector3.INF if it doesn't.
func reached(from: Vector3, way: Vector3, far: float, half: float) -> Vector3:
	for e in patches:
		var d: Vector3 = e.at - from
		var flat := Vector3(d.x, 0, d.z)
		var gap := flat.length() - float(e.r)
		if age >= e.from and e.lit == INF and absf(d.y) < 2.6 and gap < far and (gap < 0.6 or way.angle_to(flat) < half + asin(clampf(float(e.r) / flat.length(), 0.0, 1.0))):
			return e.at
	return Vector3.INF


## The fire runs through all of it from there.
func ignite(at: Vector3) -> void:
	var fresh := patches.any(func(e: Dictionary) -> bool: return e.lit == INF)
	for e in patches:
		e.lit = minf(e.lit, maxf(age, e.from) + at.distance_to(e.at) / 15.0)
	if not fresh: # Burns already, or has nothing left to burn.
		return
	Sfx.at("sfx/rat_chef/oil_fire", at, 1.0)
	c.arena.fx.light(at + Vector3.UP, HOT, 12.0, 9.0, 0.4)


## Somebody on fire got to it: only what lies right there. The rest catches from that (_spread).
func spark(at: Vector3) -> void:
	for e in patches:
		if age >= e.from and e.lit == INF and at.distance_to(e.at) < e.r + 1.0:
			_light_up(e, 0.0)


func _light_up(e: Dictionary, wait: float) -> void:
	if not patches.any(func(o: Dictionary) -> bool: return o.lit < INF): # The first of this throw.
		Sfx.at("sfx/rat_chef/oil_fire", e.at, -2.0)
	e.lit = age + wait


func burning() -> bool:
	return patches.any(func(e: Dictionary) -> bool: return age >= e.lit)


func _size(e: Dictionary) -> float:
	var grown := 1.0 - pow(1.0 - clampf((age - e.from) / 0.35, 0.0, 1.0), 3.0)
	return e.r * grown * clampf((_over(e) - age) / 0.6, 0.0, 1.0)


func _over(e: Dictionary) -> float:
	return e.lit + BURNS if e.lit < INF else e.from + LASTS


func _tick(dt: float) -> void:
	age += dt
	for i in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		d.t += dt / 0.04
		var k := int(d.t)
		if k + 1 >= d.way.size():
			d.node.queue_free()
			_drops.remove_at(i)
		else:
			d.node.global_position = d.way[k].lerp(d.way[k + 1], d.t - k)
	var gone := false
	for i in range(patches.size() - 1, -1, -1):
		var e := patches[i]
		if age > _over(e):
			e.node.queue_free()
			if e.has("flames"):
				e.flames.queue_free()
			patches.remove_at(i)
			gone = true
		elif age >= e.lit:
			if not e.has("flames"):
				e.flames = _flames(e)
			for p: GPUParticles3D in e.flames.get_children():
				p.emitting = age < _over(e) - 0.7
	if gone:
		_number()
	_spread()
	_show()
	_touch()


## Oil that burning oil touches or nearly touches catches fire too, whichever throw it is from.
func _spread() -> void:
	if (Engine.get_physics_frames() + get_index()) % 8 != 0:
		return
	for o: Node3D in of(c.f):
		for a: Dictionary in o.patches:
			if o.age < a.lit or o.age > o._over(a) - 0.5:
				continue
			for e in patches:
				var gap: float = e.at.distance_to(a.at) - e.r - a.r
				if e.lit == INF and age >= e.from and gap < JUMPS:
					_light_up(e, 0.05 + maxf(gap, 0.0) / JUMP_SPEED)
					if gap > 0.15:
						var over: Vector3 = e.at - a.at
						c.arena.fx.burst(a.at + over.normalized() * a.r + Vector3.UP * 0.2, {"count": 8, "dir": over.normalized() + Vector3.UP * 0.7, "spread": 18.0, "speed": 5.0, "color": Color(2.4, 0.9, 0.2, 0.9), "size": 0.16, "stretch": 2.0, "life": 0.4, "gravity": 9.0})


func _show() -> void:
	var blobs := PackedVector4Array()
	var level := PackedFloat32Array()
	blobs.resize(MOST)
	level.resize(MOST)
	var hot := 0.0
	var mid := Vector3.ZERO
	for i in patches.size():
		var e := patches[i]
		var heat := clampf((age - e.lit) / 0.25, 0.0, 1.0) if e.lit < INF else 0.0
		blobs[i] = Vector4(e.at.x, e.at.z, _size(e), heat)
		level[i] = e.at.y
		var share: float = heat * _size(e) * _size(e)
		hot += share
		mid += (e.at as Vector3) * share
	_mat.set_shader_parameter("blobs", blobs)
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("count", patches.size())
	if hot > 0.01:
		if _light == null:
			_light = OmniLight3D.new()
			_light.light_color = HOT
			_light.omni_range = 9.0
			add_child(_light)
		_light.global_position = mid / hot + Vector3.UP * 1.1
		_light.light_energy = minf(hot, 6.0) * (0.75 + 0.25 * sin(age * 23.0) * sin(age * 17.0))
	elif _light:
		_light.light_energy = 0.0


## Two layers of flames over a patch: orange tongues, and a yellow heart.
func _flames(e: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = e.at + Vector3.UP * 0.1
	var area: float = e.r * e.r
	for k: Array in [[10.0 + 15.0 * area, 0.62, Color(1.0, 0.27, 0.0, 0.9), 0.52, 3.4, false], [4.0 + 5.0 * area, 0.4, Color(2.4, 1.15, 0.15, 0.6), 0.3, 2.3, true]]:
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		m.emission_ring_axis = Vector3.UP
		m.emission_ring_height = 0.05
		m.emission_ring_radius = e.r * 0.92
		m.emission_ring_inner_radius = 0.0
		m.direction = Vector3.UP
		m.spread = 12.0
		m.initial_velocity_min = k[4] * 0.5
		m.initial_velocity_max = k[4]
		m.gravity = Vector3(0, 1.6, 0)
		m.damping_min = 1.0
		m.damping_max = 2.0
		m.scale_min = 0.6
		m.scale_max = 1.25
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.45))
		curve.add_point(Vector2(0.25, 1.0))
		curve.add_point(Vector2(1, 0.05))
		var ct := CurveTexture.new()
		ct.curve = curve
		m.scale_curve = ct
		p.process_material = m
		p.draw_pass_1 = Fx._sprite(Vector2(k[3], k[3] * 1.7), k[2], k[5], Fx.dot())
		p.amount = int(k[0])
		p.lifetime = k[1]
		p.visibility_aabb = AABB(Vector3(-4.5, -1, -4.5), Vector3(9, 5, 9))
		n.add_child(p)
	n.reset_physics_interpolation()
	return n


func _touch() -> void:
	var child := c.arena.bystander
	if c.mine() and child and child.here and under(child.global_position, 0.25, true, 1.4):
		c.hit(child, {"key": "oil%.2f" % age})
	for v in c.arena.fighters:
		if not v.alive():
			continue
		var at := v.global_position
		var dry := under(at, 0.12, false, 0.5)
		var fire := under(at, v.radius() * 0.5, true, 1.4)
		if v.grounded() and (dry or under(at, 0.12, true, 0.5)):
			_keep(v, "slick", 0.2, SLICK)
			var fast := Vector2(v.velocity.x, v.velocity.z).length()
			if fast > 2.5 and (Engine.get_physics_frames() + v.seat) % 9 == 0:
				c.arena.fx.burst(at + Vector3.UP * 0.08, {"count": 4, "dir": Vector3.UP - v.velocity.normalized() * 0.6, "spread": 40.0, "speed": 3.4, "color": Color(0.8, 0.52, 0.03, 0.85), "add": false, "size": 0.1, "life": 0.4, "gravity": 14.0, "grow": 0.5})
		if dry and v.grounded():
			oil_up(c.arena, v)
		if c.mine() and v.has_buff("oiled up") and not v.untouchable():
			if (fire or v.has_buff("ablaze")) and (not v.has_buff("alight") or v.buffs.alight.left < ALIGHT_FOR - 0.5):
				c.arena.tell.rpc(c.f.seat, "catch", Vector3(v.seat, 0, 0), Vector3.ZERO)
			if v.has_buff("alight") and under(at, 0.5, false, 1.4):
				c.arena.tell.rpc(c.f.seat, "spark", at, Vector3.ZERO)
		if fire and c.mine() and v in c.arena.enemies(c.f) and c.arena.clock >= float(_hurt.get(v.seat, 0.0)) and not v.untouchable():
			# One bite at a time, however many patches and throws burn there.
			for o: Node3D in of(c.f):
				o._hurt[v.seat] = c.arena.clock + 0.3
			c.hit(v, {"dmg": 3.5, "knock": 0.0, "stun": 0.0, "quiet": true, "melee": false, "flurry": true, "fire": true, "key": "oil%.2f" % age, "buff": ["ablaze", 0.8, {"color": HOT}]})


static func _keep(v: Fighter, id: String, secs: float, fields: Dictionary) -> void:
	if v.has_buff(id):
		v.buffs[id].left = maxf(v.buffs[id].left, secs)
	else:
		v.buff(id, secs, fields)


## Every machine: covered in oil. Fire hurts them more until it has run off.
static func oil_up(arena: Arena, v: Fighter) -> void:
	if not v.has_buff("oiled up"):
		arena.fx.word("OILED UP", v.top() + Vector3.UP * 0.3, Color("ffd83a"), 0.95, 0.9)
		Sfx.at("sfx/rat_chef/splat", v.center(), -9.0, 1.4)
	_keep(v, "oiled up", OILED_FOR, OILED)


## Every machine: somebody covered in oil touched the fire, and takes it along.
static func catch_fire(arena: Arena, v: Fighter) -> void:
	if v == null or not v.alive():
		return
	if not v.has_buff("alight"):
		Sfx.at("sfx/rat_chef/singe", v.center(), -4.0)
	_keep(v, "alight", ALIGHT_FOR, {"color": HOT})


static func _dry(v: Fighter) -> void:
	var was: Array = v.get_meta("shine")
	v.remove_meta("shine")
	if not is_instance_valid(v.get_meta("shine_of")): # That body is no more.
		return
	var b: Body = v.get_meta("shine_of")
	for i in mini(was.size(), b.materials.size()):
		b.materials[i].roughness = was[i][0]
		b.materials[i].metallic_specular = was[i][1]
		b.materials[i].clearcoat_enabled = was[i][2]


## How it shows on people: they shine and drip, and burn with more than one flame. Called every tick for one fighter.
static func show_on(v: Fighter) -> void:
	var on := v.alive() and v.has_buff("oiled up")
	if v.has_meta("shine") and on and v.get_meta("shine_of") != v.body: # They turned into somebody else: over to the new one.
		_dry(v)
	if on != v.has_meta("shine"):
		if on:
			v.set_meta("shine_of", v.body)
			v.set_meta("shine", v.body.materials.map(func(m: BaseMaterial3D) -> Array: return [m.roughness, m.metallic_specular, m.clearcoat_enabled]))
			for m in v.body.materials:
				m.roughness = minf(m.roughness, 0.22)
				m.metallic_specular = 0.75
				m.clearcoat_enabled = true
				m.clearcoat = 1.0
				m.clearcoat_roughness = 0.08
		else:
			_dry(v)
	if not v.alive():
		return
	var k := Engine.get_physics_frames() + v.seat * 5
	if on and k % 7 == 0:
		v.arena.fx.burst(v.center() + Vector3(randf_range(-1, 1), randf_range(-0.6, 1.2), randf_range(-1, 1)) * v.radius() * 0.9, {"count": 2, "dir": Vector3.DOWN, "spread": 20.0, "speed": 0.6, "color": Color(0.8, 0.52, 0.03, 0.95),
			"add": false, "size": 0.09, "stretch": 1.7, "life": 0.55, "gravity": 9.0, "grow": 0.7})
	if (v.has_buff("ablaze") or v.has_buff("alight")) and k % 4 == 0:
		v.arena.fx.burst(v.global_position + Vector3.UP * v.def.height * 0.35, {"count": 14 if v.has_buff("alight") else 9 if on else 5, "dir": Vector3.UP, "spread": 25.0, "speed": 2.6, "color": Color(1.0, 0.3, 0.0, 0.9), "add": false, "size": 0.55 if v.has_buff("alight") else 0.42 if on else 0.32, "life": 0.45,
			"gravity": -4.0, "drag": 1.0, "grow": 0.1, "box": v.radius() * (1.9 if v.has_buff("alight") else 1.3)})
