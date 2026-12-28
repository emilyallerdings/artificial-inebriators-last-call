extends Node3D
## A bag of Doritos: in the air, and then at somebody's mouth until they have had them all.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const CHIP := Color("ffa51e")
const SECS := 1.0

var _who: Fighter
var _t := 0.0
var _next := 0.0
var _bites := 0


## Blown up like a pillow, with a pressed seam at the top and the bottom.
static func bag() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W := 10
	const H := 14
	var size := Vector2(0.44, 0.6)
	var at := func(i: int, j: int, side: float) -> Vector3:
		var u := i / float(W) * 2.0 - 1.0
		var v := j / float(H) * 2.0 - 1.0
		var puff := pow(maxf(1.0 - u * u, 0.0), 0.5) * pow(maxf(1.0 - pow(absf(v) / 0.88, 4.0), 0.0), 0.6)
		var crease := 0.006 * sin(u * 23.0) * absf(v)
		return Vector3(u * size.x * 0.5 * (1.0 - 0.1 * puff), v * size.y * 0.5, side * (0.105 * puff + 0.004) + crease)
	for side: float in [1.0, -1.0]:
		for i in W:
			for j in H:
				var q: Array[Vector3] = [at.call(i, j, side), at.call(i + 1, j, side), at.call(i + 1, j + 1, side), at.call(i, j + 1, side)]
				var seam := j == 0 or j == H - 1
				st.set_color(Color("8a0f12") if seam else Color("c8161a").lerp(Color("5c0a10"), 0.55 * absf(j / float(H) - 0.5) * 2.0))
				for k: int in ([0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]):
					st.add_vertex(q[k])
	st.index()
	st.generate_normals()
	var foil := StandardMaterial3D.new()
	foil.vertex_color_use_as_albedo = true
	foil.vertex_color_is_srgb = true
	foil.roughness = 0.32
	foil.metallic = 0.25
	foil.emission_enabled = true
	foil.emission = Color("5c0a0c")
	foil.emission_energy_multiplier = 0.35
	var n := Node3D.new()
	var body := Kit.shape(st.commit(), foil)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.add_child(body)
	for side: float in [1.0, -1.0]:
		var face := Node3D.new()
		face.rotation.y = 0.0 if side > 0.0 else PI
		n.add_child(face)
		for c: Array in [[Vector3(0, -0.075, 0.1), 0.3], [Vector3(-0.07, -0.16, 0.103), -0.5], [Vector3(0.08, -0.15, 0.106), 1.2]]:
			var one := chip(0.085)
			face.add_child(one)
			one.position = c[0]
			one.rotation = Vector3(PI / 2, 0, c[1])
		var name_ := Label3D.new()
		name_.text = "DORITOS"
		name_.font = Type.bold()
		name_.font_size = 64
		name_.outline_size = 22
		name_.outline_modulate = Color("120506")
		name_.pixel_size = 0.0017
		name_.double_sided = false
		name_.position = Vector3(0, 0.07, 0.118)
		name_.rotation.z = 0.12
		face.add_child(name_)
	return n


## One tortilla chip: a triangle with a bit of thickness, lying flat.
static func chip(size: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = size
	c.bottom_radius = size
	c.height = size * 0.16
	c.radial_segments = 3
	c.rings = 1
	return Kit.shape(c, Kit.matte(CHIP, 0.8))


## Holds a bag at somebody's mouth.
static func feed(v: Fighter) -> void:
	for n in v.arena.fx.get_children(): # One bag at a time.
		if n.has_meta("eater") and n.get_meta("eater") == v.seat:
			n.queue_free()
	var me := (load("res://src/roster/parts/chip_bag.gd") as GDScript).new() as Node3D
	me.set_meta("eater", v.seat)
	me._who = v
	me.add_child(bag())
	v.arena.fx.add_child(me)
	me._process(0.0)


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(_who) or not _who.alive() or _t > SECS + 0.45:
		if _t > SECS + 0.45 and is_instance_valid(_who) and _who.alive():
			Sfx.at("sfx/epic_gamer/burp", _who.head_point(), -2.0)
		queue_free()
		return
	if _t > SECS: # All gone. It has to go down, and then something comes up.
		if visible:
			visible = false
			Sfx.at("sfx/epic_gamer/gulp", _who.head_point(), 1.0)
		return
	var ahead := Basis(Vector3.UP, _who.facing) * Vector3.FORWARD
	var mouth := _who.head_point() - Vector3.UP * 0.05 * _who.size() + ahead * 0.16 * _who.size()
	var gulp := absf(sin(_t * 19.0))
	# Tipped up, its open end pushed into their face.
	global_transform = Transform3D(Basis(Vector3.UP, _who.facing) * Basis(Vector3.RIGHT, deg_to_rad(58.0 + 12.0 * gulp)), mouth + ahead * (0.24 - 0.07 * gulp) + Vector3.UP * 0.17)
	_next -= dt
	if _next <= 0.0:
		_next = 0.11
		_who.arena.fx.burst(mouth + ahead * 0.08, {"count": 7, "dir": ahead + Vector3.UP * 0.5, "spread": 65.0, "speed": 3.2, "color": CHIP, "add": false, "size": 0.07, "life": 0.6, "gravity": 12.0, "grow": 0.7})
		_who.body.squash(0.07)
		if _bites % 2 == 0: # A mouthful lasts two bites.
			Sfx.at("sfx/epic_gamer/crunch", mouth, 1.0)
		_bites += 1
