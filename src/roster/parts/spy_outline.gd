extends RefCounted
## What gives the Spy away while he is invisible: hurt, or touching somebody, his outline shimmers for a second, for everybody to see.
## Every machine draws it by itself out of what it sees. He stays invisible as far as aiming, bots and name plates are concerned.

const SECS := 1.0 ## The owner's number (2026-12-30), from the last time he was hurt or touched somebody.
const FADES := 0.2
const LOOK := preload("res://src/fx/shaders/spy_outline.gdshader")


static func show(f: Fighter) -> void:
	var o: Dictionary = f.mem.get("outline", {})
	if not o.is_empty() and o.body == f.body:
		o.left = SECS
		return
	clear(f)
	var mat := ShaderMaterial.new()
	mat.shader = LOOK
	var twins: Array[MeshInstance3D] = []
	for m: MeshInstance3D in f.body.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var t := MeshInstance3D.new() # On the usual layer: his own meshes are on the one that only he sees.
		t.mesh = m.mesh
		t.skin = m.skin
		t.material_override = mat
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(t)
		var bones := m.get_node_or_null(m.skeleton)
		if bones is Skeleton3D:
			t.skeleton = t.get_path_to(bones)
		twins.append(t)
	f.mem.outline = {"left": SECS, "body": f.body, "mat": mat, "twins": twins}


static func tick(f: Fighter, dt: float) -> void:
	var o: Dictionary = f.mem.get("outline", {})
	if o.is_empty():
		return
	o.left -= dt
	if o.left <= 0.0 or not is_instance_valid(o.body) or o.body != f.body:
		clear(f)
	else:
		(o.mat as ShaderMaterial).set_shader_parameter("amount", minf(o.left / FADES, 1.0))


static func clear(f: Fighter) -> void:
	for t: Variant in f.mem.get("outline", {}).get("twins", []):
		if is_instance_valid(t):
			t.queue_free()
	f.mem.erase("outline")


## Whether he is running into anybody. People pass through each other in this game, so it is whether their bodies overlap.
static func touches(f: Fighter) -> bool:
	for v: Fighter in f.arena.fighters:
		if v == f or not v.alive() or not v.visible or v.shut_in() >= 0:
			continue
		var to := v.global_position - f.global_position
		if to.y < f.def.height * f.size() and -to.y < v.def.height * v.size() and Vector2(to.x, to.z).length() < f.radius() + v.radius():
			return true
	return false
