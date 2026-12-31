extends RefCounted
## Goner Miles: a see-through somebody a bit shorter than him, who drifts after the nearest player and bends his way only a little.

const ExeBody := preload("res://src/roster/parts/exe/exe_body.gd")
const MARK := 0.8 ## Not his own: the box round him must leave the ghost alone, and the other way round.
const MODEL := "res://assets/npc/goner_miles.glb"
const FROM := 15.0
const SPEED := 8.5 ## What most people run at (FighterDef.speed).
const TURNS := 1.05 ## Radians a second.
const LIFE := 6.5
const POSE := {"hips": [16, 0, 0], "spine": [8, 0, 0], "chest": [6, 0, 0], "head": [-18, 0, 9], "arm_l": [82, 12, 0], "arm_r": [66, 14, 0], "fore_l": [18, 0, 0], "fore_r": [34, 0, 0], "hand_l": [-18, 0, 0], "hand_r": [30, 0, 0],
	"fist_l": 0.25, "fist_r": 0.3, "leg_l": [-10, 3, 0], "leg_r": [-26, 3, 0], "shin_l": [18, 0, 0], "shin_r": [34, 0, 0], "foot_l": [40, 0, 0], "foot_r": [46, 0, 0]}


static func look() -> Node3D:
	var turn := Node3D.new()
	var n: Node3D = (Keep.file(MODEL) as PackedScene).instantiate()
	n.name = "Model"
	n.rotation.y = PI
	turn.add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = 2
		for i in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(i) as BaseMaterial3D
			var s := ExeBody._skin(was)
			s.set_shader_parameter("mark", MARK)
			s.set_shader_parameter("holes", true)
			m.set_surface_override_material(i, s)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	(box.mesh as BoxMesh).size = Vector3(3.2, 2.8, 3.2)
	box.position.y = 0.9
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := ShaderMaterial.new()
	veil.shader = ExeBody.PIXELS
	veil.render_priority = -101
	veil.set_shader_parameter("mark", MARK)
	veil.set_shader_parameter("solid", 0.0)
	box.material_override = veil
	turn.add_child(box)
	turn.set_meta("veil", veil)
	turn.set_meta("sk", sk)
	return turn


## Every machine: whoever is nearest to a point.
static func nearest(c: Cast, at: Vector3) -> Fighter:
	var best: Fighter = null
	for v in c.arena.enemies(c.f):
		if v.alive() and (best == null or v.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = v
	return best


static func send(c: Cast) -> void:
	var v := nearest(c, c.f.global_position)
	var at := c.f.global_position + c.flat() * 1.5
	if v:
		# Out of the air 15 metres from them, on a side where there is room if there is one.
		var way := Vector3.FORWARD.rotated(Vector3.UP, c.rng.randf() * TAU)
		for i in 8:
			var d := Vector3.FORWARD.rotated(Vector3.UP, c.rng.randf() * TAU)
			var there := v.global_position + d * FROM
			if c.arena.ray(v.center(), there + Vector3.UP).is_empty() and not c.arena.ray(there + Vector3.UP, there + Vector3.DOWN * 3.0).is_empty():
				way = d
				break
		at = v.global_position + way * FROM
	var t := c.thing({"at": at, "look": look(), "life": LIFE, "sync": true, "tick": _drift, "end": _gone, "gone": _gone})
	t.mem.goner = true
	t.velocity = ((v.global_position - at) if v else c.flat()).normalized() * SPEED
	Sfx.at("sfx/rewrite_sonic/goner", at, 4.0)
	_puff(c, at)


static func _puff(c: Cast, at: Vector3) -> void:
	c.fx().burst(at + Vector3.UP * 0.8, {"count": 18, "speed": 2.6, "spread": 180.0, "color": Color(0.55, 0.6, 0.68, 0.6), "add": false, "size": 0.16, "life": 0.7, "gravity": -1.5, "drag": 2.0, "box": 0.5})


static func _drift(t: Thing, dt: float) -> void:
	var c := t.cast
	var v := nearest(c, t.global_position)
	var dir := t.velocity.normalized() if t.velocity.length() > 0.1 else Vector3.FORWARD
	if v:
		var to := v.global_position - t.global_position
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		var want := Vector3(to.x, 0, to.z)
		if want.length() > 0.3 and flat.length() > 0.1:
			flat = flat.rotated(Vector3.UP, clampf(flat.signed_angle_to(want.normalized(), Vector3.UP), -TURNS * dt, TURNS * dt))
		dir = (flat + Vector3.UP * clampf(to.y / maxf(want.length(), 1.5), -0.8, 0.8)).normalized()
	t.velocity = dir * SPEED
	t.global_position += t.velocity * dt
	t.look.rotation = Vector3(0, atan2(-dir.x, -dir.z), sin(t.age * 1.8) * 0.12)
	t.look.position.y = 0.12 + sin(t.age * 2.6) * 0.1
	var seen := smoothstep(0.0, 0.5, t.age) * smoothstep(0.0, 0.6, t.life)
	(t.look.get_meta("veil") as ShaderMaterial).set_shader_parameter("solid", 0.62 * seen * (1.0 if randf() > 0.06 else 0.4))
	var sk: Skeleton3D = t.look.get_meta("sk")
	if not t.mem.has("posed"): # Not before he is in the world: a skeleton outside of it keeps nothing.
		t.mem.posed = true
		Poser.new(sk).apply(Clip.make(1.0, [[0.0, POSE]]).keys[0][1])
	for i in range(1, 7):
		var b := sk.find_bone("Tail%d" % i)
		if b >= 0:
			sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.FORWARD, sin(t.age * 3.2 - i * 0.7) * 0.2))
	if not c.mine() or t.age < 0.35:
		return
	for w in c.arena.targets(c.f):
		if w.center().distance_to(t.global_position + Vector3.UP * 0.85) < 0.75 + w.radius():
			if c.hit(w, {"dmg": 18.0, "knock": 6.0, "lift": 0.2, "melee": false, "dir": t.velocity, "tag": "goner", "key": t.key, "sound": "sfx/rewrite_sonic/goner_hit"}):
				return


static func _gone(t: Thing) -> void:
	_puff(t.cast, t.global_position)


## Every machine: he has got somebody.
static func done(f: Fighter) -> void:
	for t: Thing in f.arena.things.values():
		if t.cast.f == f and t.mem.has("goner"):
			t.finish()
			return
