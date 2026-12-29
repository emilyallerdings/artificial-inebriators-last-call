extends Node3D
## Spilled milk. It lies on the real floor (steps, ramps and edges too), slows down whoever stands in it and soaks them: white blobs that
## drip, and a little damage. Every machine lays its own; only the owner's decides whom it hurts.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const MILK := Color(0.95, 0.94, 0.89)
const SPOKES := 48
const RINGS := 12
const EVERY := 0.5
const SOAKED := ["drenched", 1.0, {"speed": 0.55, "jump": 0.8}]

static var _drop: Shader

var c: Cast
var full := 2.6
var runs := 0.35 ## Seconds until it has run all the way.
var lasts := 10.0
var wave := 0.0 ## Damage of the front, if it carries people off.
var bites := true
var age := 0.0
var _mat := ShaderMaterial.new()
var _carried := {}


## at: somewhere above the floor. o: wave, bites, runs.
static func spill(cast: Cast, at: Vector3, radius: float, secs: float, o := {}) -> void:
	var floor_ := cast.arena.ray(at + Vector3.UP * 0.6, at + Vector3.DOWN * 9.0)
	if floor_.is_empty() or floor_.normal.y < 0.5:
		return
	var n: Node3D = (load("res://src/roster/parts/milk.gd") as GDScript).new()
	n.c = cast
	n.full = radius
	n.lasts = secs
	for k: String in o:
		n.set(k, o[k])
	var th := cast.thing({"at": floor_.position, "look": n, "life": secs, "tick": func(_t: Thing, dt: float) -> void: n._tick(dt)})
	th.set_meta("milk", n)
	n._lay()


static func shader() -> Shader:
	if _drop == null:
		_drop = load("res://src/fx/shaders/milk_drop.gdshader")
	return _drop


static func stuff(wobble := 0.28) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("seed", randf())
	return m


## Once per arena, far below everything: one of each, so that the graphics card has seen it all before the first real one.
static func rehearse(a: Arena) -> void:
	if a.has_meta("milk_seen") or DisplayServer.get_name() == "headless":
		return
	a.set_meta("milk_seen", true)
	var Dev := load("res://src/roster/parts/dev_props.gd") as GDScript
	var all := Node3D.new()
	a.fx.add_child(all)
	all.global_position = Vector3(0, -900, 0)
	for i in 5:
		all.add_child(Dev.code(i))
		all.add_child(Dev.code(i, 1.5, true))
	all.add_child(Dev.toothbrush())
	all.add_child(splash())
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/milk_puddle.gdshader")
	all.add_child(Kit.shape(QuadMesh.new(), m))
	var g := ShaderMaterial.new()
	g.shader = load("res://src/fx/shaders/ghosting.gdshader")
	a.set_meta("ghosting", g) # Kept, so that it stays built.
	all.add_child(Dev.flames())
	Dev.error(a.fx, all.global_position)
	Dev.polygons(a.fx, all.global_position)
	Dev.glitch(a.fx, all.global_position)
	(load("res://src/roster/parts/chalice.gd") as GDScript).shatter(a.fx, all.global_position)
	burst(a.fx, all.global_position, 1.0)
	a.fx._later(1.0, all)


## What flies out of the cup: a big blob and a few that try to keep up.
static func splash() -> Node3D:
	var n := Node3D.new()
	for k: Array in [[0.19, Vector3.ZERO], [0.11, Vector3(0.1, 0.07, 0.24)], [0.085, Vector3(-0.12, -0.03, 0.34)], [0.06, Vector3(0.03, -0.09, 0.5)]]:
		var b := Kit.orb(k[0], stuff(0.3))
		b.position = k[1]
		b.scale.z = 1.35
		n.add_child(b)
	return n


## Drops everywhere.
static func burst(fx: Fx, at: Vector3, much: float, dir := Vector3.UP, spread := 70.0) -> void:
	fx.burst(at, {"count": int(26 * much), "dir": dir, "spread": spread, "speed": 5.0 + 3.0 * much, "color": Color(MILK, 0.95), "add": false, "size": 0.16, "life": 0.75, "gravity": 18.0, "grow": 0.4, "drag": 0.5})
	fx.burst(at, {"count": int(14 * much), "dir": dir, "spread": spread * 0.8, "speed": 6.0 + 3.5 * much, "color": Color(MILK, 0.9), "add": false, "size": 0.07, "stretch": 4.0, "life": 0.6, "gravity": 18.0, "drag": 0.3})


## The floor, felt with rays from the middle outward. Where there is none, or a step too high, there is no milk.
func _lay() -> void:
	var a := c.arena
	var mid := global_position
	var wide := full * 1.16
	var spokes := SPOKES if full > 4.0 else 28
	var rings := RINGS if full > 4.0 else 5
	# Ring by ring: milk gets to a place from the ones next to it, so it runs round a table leg and closes behind it.
	var high: Array[PackedFloat32Array] = []
	for i in spokes:
		var line := PackedFloat32Array()
		line.resize(rings + 1)
		line.fill(-99.0)
		line[0] = 0.0
		high.append(line)
	var most_up := maxf(0.3, wide / rings * 0.7)
	var spot := func(i: int, k: int) -> Vector3:
		return mid + Vector3(cos(TAU * i / spokes), 0, sin(TAU * i / spokes)) * wide * k / rings
	var runs_to := func(i: int, k: int, from_i: int, from_k: int) -> void:
		var last := high[from_i][from_k]
		if last < -50.0 or high[i][k] > -50.0:
			return
		var p: Vector3 = spot.call(i, k) + Vector3.UP * last
		var h := a.ray(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.2)
		if h.is_empty() or h.normal.y < 0.5:
			return
		var y: float = h.position.y - mid.y
		if y - last > most_up or last - y > 0.8 or a.wall_between(spot.call(from_i, from_k) + Vector3.UP * (last + 0.4), p + Vector3.UP * 0.4): # Not up walls, not down cliffs.
			return
		high[i][k] = y
	for k in range(1, rings + 1):
		for i in spokes:
			for by: int in [0, 1, -1]:
				runs_to.call(i, k, posmod(i + by, spokes), k - 1)
		for i in spokes * 2:
			runs_to.call(i % spokes, k, posmod(i - 1, spokes), k)
		for i in range(spokes * 2, 0, -1):
			runs_to.call(i % spokes, k, (i + 1) % spokes, k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := 4 # Rows of the mesh for each ring of rays, so that the wave has something to lift.
	for i in spokes:
		var u := Vector2.from_angle(TAU * i / spokes)
		var v := Vector2.from_angle(TAU * (i + 1) / spokes)
		var l := high[i]
		var r := high[(i + 1) % spokes]
		for k in rings:
			var h: Array[float] = [l[k], r[k], r[k + 1], l[k + 1]]
			var most := maxf(maxf(h[0], h[1]), maxf(h[2], h[3]))
			if most < -50.0:
				continue
			var on: Array[float] = [1.0, 1.0, 1.0, 1.0]
			for j in 4: # Half missing: it goes on level, and the shader rounds it off before the end.
				if h[j] < -50.0:
					h[j] = most
					on[j] = 0.0
			for q in fine:
				var x0 := q / float(fine)
				var x1 := (q + 1) / float(fine)
				var near := wide * (k + x0) / rings
				var far := wide * (k + x1) / rings
				var pts := [Vector3(u.x * near, lerpf(h[0], h[3], x0), u.y * near), Vector3(v.x * near, lerpf(h[1], h[2], x0), v.y * near),
					Vector3(v.x * far, lerpf(h[1], h[2], x1), v.y * far), Vector3(u.x * far, lerpf(h[0], h[3], x1), u.y * far)]
				var is_: Array[float] = [lerpf(on[0], on[3], x0), lerpf(on[1], on[2], x0), lerpf(on[1], on[2], x1), lerpf(on[0], on[3], x1)]
				for j: int in [0, 1, 2, 0, 2, 3]:
					st.set_uv(Vector2(is_[j], 0))
					st.set_uv2(Vector2(wide / rings, 0))
					st.set_normal(Vector3.UP)
					st.add_vertex(pts[j])
	st.index()
	_mat.shader = load("res://src/fx/shaders/milk_puddle.gdshader")
	_mat.set_shader_parameter("full", full)
	_mat.set_shader_parameter("seed", c.rng.randf() * 20.0)
	_mat.set_shader_parameter("reach", 0.05)
	var g := Kit.shape(st.commit(), _mat)
	g.position.y = 0.022 + 0.002 * (c.id % 7)
	g.custom_aabb = AABB(Vector3(-wide, -4, -wide), Vector3(wide * 2, 9, wide * 2))
	add_child(g)


## Metres it has run by now.
func _far() -> float:
	return full * (1.0 - pow(1.0 - clampf(age / runs, 0.0, 1.0), 2.0))


func _tick(dt: float) -> void:
	age += dt
	var far := _far()
	var dry := smoothstep(lasts - 1.1, lasts, age)
	_mat.set_shader_parameter("reach", maxf(far, 0.05))
	_mat.set_shader_parameter("dry", dry)
	_mat.set_shader_parameter("wave", (0.55 if wave > 0.0 else 0.06) * clampf((runs * 1.25 - age) / runs * 1.6, 0.0, 1.0))
	var child := c.arena.bystander
	if (wave > 0.0 or bites) and c.mine() and child and child.here:
		var to := child.global_position - global_position
		if absf(to.y) < 2.0 and Vector2(to.x, to.z).length() < far * (1.0 - dry):
			c.hit(child, {"key": "soak%.2f" % age})
	var feet := PackedVector4Array()
	for v in c.arena.fighters:
		if not v.alive():
			continue
		var d := v.global_position - global_position
		var flat := Vector2(d.x, d.z)
		if d.y < -2.0 or d.y > 2.6 or flat.length() > far * (1.0 - dry) or not v.grounded():
			continue
		var fast := Vector2(v.velocity.x, v.velocity.z).length()
		if feet.size() < 8:
			feet.append(Vector4(flat.x, flat.y, fast, 0))
		if fast > 3.0 and (Engine.get_physics_frames() + v.seat) % 12 == 0:
			c.arena.fx.burst(v.global_position + Vector3.UP * 0.05, {"count": 5, "spread": 50.0, "speed": 3.4, "color": Color(MILK, 0.9), "add": false, "size": 0.09, "life": 0.45, "gravity": 15.0, "grow": 0.4})
		if not c.mine() or not v in c.arena.enemies(c.f):
			continue
		if wave > 0.0 and age < runs * 1.1 and flat.length() > far - 2.2 and not _carried.has(v.seat): # The front takes them along.
			_carried[v.seat] = true
			c.hit(v, {"dmg": wave, "knock": 13.0, "lift": 0.5, "dir": d, "melee": false, "key": "wave", "buff": SOAKED})
		if bites:
			var last: Dictionary = c.f.mem.get_or_add("soaking", {}) # One bite at a time, however many puddles there are.
			if c.arena.clock >= float(last.get(v.seat, 0.0)):
				last[v.seat] = c.arena.clock + EVERY
				c.hit(v, {"dmg": 1.3, "knock": 0.0, "stun": 0.0, "quiet": true, "melee": false, "flurry": true, "key": "soak%.2f" % age, "tag": "soak", "buff": SOAKED})
	var many := feet.size()
	feet.resize(8)
	_mat.set_shader_parameter("feet", feet)
	_mat.set_shader_parameter("count", many)


# --- On people -------------------------------------------------------------------------------------------------------

const PLACES: Array = [["DEF-head", Vector3(0.05, 0.17, 0.06), 0.07], ["DEF-head", Vector3(-0.08, 0.1, 0.02), 0.05], ["DEF-spine.003", Vector3(0.1, 0.1, 0.1), 0.085], ["DEF-spine.003", Vector3(-0.12, 0.04, -0.08), 0.08],
	["DEF-spine.001", Vector3(-0.07, 0.05, 0.12), 0.08], ["DEF-upper_arm.L", Vector3(0, 0.08, 0.05), 0.06], ["DEF-upper_arm.R", Vector3(0, 0.12, 0.05), 0.06], ["DEF-forearm.R", Vector3(0, 0.08, 0.04), 0.045],
	["DEF-thigh.L", Vector3(0, 0.12, 0.08), 0.075], ["DEF-thigh.R", Vector3(0, 0.2, 0.08), 0.07], ["DEF-shin.L", Vector3(0, 0.1, 0.05), 0.065], ["DEF-shin.R", Vector3(0, 0.16, 0.05), 0.06]]


## Every tick, for one fighter: blobs on whoever is soaked, gone a moment after it is over.
static func show_on(v: Fighter) -> void:
	var on := v.alive() and v.has_buff("drenched")
	if v.has_meta("blobs") and v.get_meta("blobs_of") != v.body: # They turned into somebody else: over to the new one.
		for b: Variant in v.get_meta("blobs"):
			if is_instance_valid(b):
				b.queue_free()
		v.remove_meta("blobs")
	if on and not v.has_meta("blobs"):
		var all: Array[Node3D] = []
		if v.body.poser:
			var s := v.def.height / 1.8
			for p: Array in PLACES:
				if v.body.poser._find(p[0]) < 0:
					continue
				var b := Kit.orb(p[2] * s, stuff(0.16))
				v.body.socket(p[0], "milk").add_child(b)
				b.position = p[1] * s
				b.scale = Vector3.ONE * 0.1
				b.create_tween().tween_property(b, "scale", Vector3(1.0, 1.25, 0.75), 0.25)
				all.append(b)
		v.set_meta("blobs", all)
		v.set_meta("blobs_of", v.body)
		Sfx.at("sfx/yandere_dev/spill", v.center(), -8.0)
	elif on and (Engine.get_physics_frames() + v.seat * 7) % 14 == 0:
		v.arena.fx.burst(v.center(), {"count": 3, "dir": Vector3.DOWN, "spread": 60.0, "speed": 0.8, "color": Color(MILK, 0.95), "add": false, "size": 0.06, "stretch": 2.2, "life": 0.6, "gravity": 12.0, "box": v.radius() * 0.8})
	elif not on and v.has_meta("blobs"):
		for b: Variant in v.get_meta("blobs"):
			if is_instance_valid(b):
				var t := (b as Node3D).create_tween()
				t.tween_property(b, "scale", Vector3.ONE * 0.05, 0.4)
				t.tween_callback(b.queue_free)
		v.remove_meta("blobs")
