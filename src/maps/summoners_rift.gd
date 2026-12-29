extends MapKit
## Summoners Rift, from a model the owner supplied (League of Legends, see tools/import/fit_summoners_rift.py): three lanes, the jungle, the
## river and both bases, 150 m across. The fight starts in the middle lane. The model has only holes where turrets, inhibitors and nexuses
## belong; those here are this game's own, except that the turrets are made of a ruin in its scenery. They only stand there.
## Its light is painted on. Clumps of trees block people, rocks and walls can be climbed, and an invisible fence goes round it all.
## Bots' paths are in paths.res (memekit_paths.tscn -- --rift).

const FOLDER := "res://assets/maps/summoners_rift/"
const BLUE := Color("4aa8ff")
const RED := Color("ff4a52")
## x, z and the height of the ground.
const TURRETS := {
	"blue": [[-68.97, -31.79], [-63.31, 7.61], [-66.95, 32.83], [-17.68, 10.73], [-26.07, 27.43], [-40.76, 39.0], [31.4, 67.15], [-6.37, 62.4], [-33.74, 65.0], [-60.84, 54.21], [-56.29, 59.09]],
	"red": [[-33.8, -67.86], [4.36, -62.73], [31.01, -65.52], [15.02, -11.44], [23.47, -28.28], [37.83, -39.91], [66.56, 30.75], [61.04, -8.52], [64.22, -33.22], [53.43, -59.67], [58.11, -54.73]],
}
const INHIBITORS := {"blue": [[-67.02, 40.37], [-45.63, 44.2], [-42.77, 65.07]], "red": [[39.2, -65.72], [42.84, -44.59], [64.03, -40.82]]}
const NEXUS := {"blue": [-63.05, 60.65], "red": [60.0, -61.17]}

var _spins: Array[Node3D] = []


func build() -> void:
	title = "Summoners Rift"
	info = "Three lanes, a jungle and a river. The fight starts in mid. Please don't feed."
	size = 40.0
	kill_y = -18.0
	paths = FOLDER + "paths.res"
	orbit = Vector3(-13.0, 6.5, 13.0)
	var on := func(x: float, z: float) -> Vector3: return Vector3(x, 0.15, z)
	middle = Vector3(-0.4, 0.1, 0)
	roams = true
	spawns = [Vector3(-1.6, 0.1, 2.5), Vector3(44.5, 0.6, -50.7), Vector3(-41.3, 0.6, 58), Vector3(-56.7, 0.1, -49.6), Vector3(41.3, 1.5, 49.7), Vector3(-18.4, 0.1, -50.2), Vector3(-6.6, 1.6, -30.7),
		Vector3(31.5, -1.2, 27.6), Vector3(-46.9, 0.1, -24.7), Vector3(61.3, 0.1, 11.4), Vector3(-43.8, 0.1, 3.5), Vector3(31.6, 0.1, -32.1), Vector3(9.6, -0, 22.7), Vector3(-18.7, 0.1, 19.9),
		Vector3(17.7, 0.1, -65.3), Vector3(-62.6, 0.6, 66.7), Vector3(-26.8, -1.2, -13.3), Vector3(62.4, 0.1, -20.2), Vector3(-66.6, 0.1, -13.2), Vector3(25.1, 0.1, 66.5), Vector3(67, 0.6, -53.2),
		Vector3(61.5, 0.1, 37.7), Vector3(-21.4, 0.1, 42.8), Vector3(26, 0.1, 5.7), Vector3(-21, 0.1, 69.4), Vector3(-68.8, 0.1, 16.1)]
	looks = [-30, 120, -15, -135, 45, 135, -165, 45, -105, 30, 0, 150, 30, -45, 150, -75, -105, 75, -150, 60, 135, 0, -30, 75, -30, -135]
	drink_spots = [on.call(0, 0), on.call(-20, 20), on.call(19, -19)]
	king_spots = [on.call(0, 0), on.call(-12, 11), on.call(12, -12)]
	heavens(Color("3f86c4"), Color("8fc4dc"), Color("cfe8e6"), {"stars": 0.0, "clouds": 0.6, "cloud_color": Color.WHITE, "moon_dir": Vector3(-0.45, 0.7, 0.35), "moon_color": Color("fff4d8"), "moon_size": 0.03, "moon_glow": 1.0},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_light_color": Color("a8d0d4"), "fog_density": 0.0012, "fog_sky_affect": 0.0})
	ambient(Color("eef6ff"), 1.35)
	sun(-52, -38, Color("fff0d0"), 1.5, 0.0)
	_world()
	for side: String in ["blue", "red"]:
		var color := BLUE if side == "blue" else RED
		for p: Array in TURRETS[side]:
			_turret(Vector3(p[0], _ground(p[0], p[1]), p[1]), color)
		for p: Array in INHIBITORS[side]:
			_crystal(Vector3(p[0], _ground(p[0], p[1]), p[1]), color, 2.1, 2.6)
		_crystal(Vector3(NEXUS[side][0], _ground(NEXUS[side][0], NEXUS[side][1]), NEXUS[side][1]), color, 3.1, 5.0)
	for q: Array in [["crate", -7.0, 12.0], ["keg", 7.0, -13.0], ["keg", -8.0, 3.0], ["crate", 8.0, -4.0], ["keg", -16.0, 20.0], ["crate", 17.0, -22.0]]:
		loose(q[0], on.call(q[1], q[2]), rng.randf() * 60.0)


func tick(_dt: float) -> void:
	for i in _spins.size():
		var n := _spins[i]
		n.rotation.y = time * 0.6 + i
		n.position.y = float(n.get_meta("y")) + 0.12 * sin(time * 1.3 + i)


## The bases lie a little higher than the lanes.
static func _ground(x: float, z: float) -> float:
	return 0.35 if (x < -33.0 and z > 32.0) or (x > 30.0 and z < -33.0) else 0.0


func _world() -> void:
	var clear: Array = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "see_through.json"))
	for m: MeshInstance3D in prop(FOLDER + "world.glb", Vector3.ZERO).find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var id := str(m.name)
		m.material_override = _paint(id, clear.has(id))
		if id.contains("periph") or id.contains("horizon") or id.contains("grnd"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id.contains("horizon"): # The model has mountains only on two sides. The same ones, turned round, close the ring.
			var other := m.duplicate() as MeshInstance3D
			m.get_parent().add_child(other)
			other.rotation.y = PI
	prop(FOLDER + "solid.glb", Vector3.ZERO)
	# Under the scenery, which has gaps.
	var below := PlaneMesh.new()
	below.size = Vector2(900, 900)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("1c3a2c")
	_place(below, Vector3(0, -26, 0), Vector3.ZERO, dark, null)


func _paint(id: String, clear: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Keep.file(FOLDER + id + ".webp")
	m.roughness = 0.95
	m.metallic_specular = 0.15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
	if id.contains("horizon"):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	return m


func _turret(at_: Vector3, color: Color) -> void:
	var stone := _paint("periph_east_d2", true)
	stone.albedo_color = Color(1.5, 1.5, 1.5)
	var n := prop(FOLDER + "turret.glb", at_, rng.randf() * 360.0)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = stone
	_pillar(at_, 2.0, 2.9)
	_pillar(at_, 1.25, 5.4)
	_gem(at_ + Vector3.UP * 6.5, color, 0.42, 1.0)
	lamp(at_ + Vector3.UP * 6.2, color, 2.5, 8.0)


## An inhibitor or a nexus: a crystal that hangs over a round stone base.
func _crystal(at_: Vector3, color: Color, wide: float, tall: float) -> void:
	var stone := mat("Rock063", Color("6c8088"), 2.4)
	lathe([Vector2(wide, -0.6), Vector2(wide, 0.25), Vector2(wide * 0.86, 0.35), Vector2(wide * 0.84, 0.6), Vector2(wide * 0.5, 0.75), Vector2(0.0, 0.75)], at_, stone, true, 8)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var out := Vector3(cos(a), 0, sin(a))
		box(at_ + out * wide * 0.78, Vector3(0.45, tall * 0.42, 0.45), stone, -rad_to_deg(a), Vector3(0, 0, 10))
	_gem(at_ + Vector3.UP * (0.9 + tall * 0.5), color, wide * 0.36, tall * 0.5)
	_pillar(at_, wide * 0.42, 0.8 + tall)
	lamp(at_ + Vector3.UP * (1.0 + tall * 0.5), color, 2.0, wide * 4.0)


func _gem(at_: Vector3, color: Color, wide: float, half: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.55)
	m.emission_enabled = true
	m.emission = Color.from_hsv(color.h, 0.88, 0.9)
	m.emission_energy_multiplier = 0.85
	m.roughness = 0.2
	var n := Node3D.new()
	add_child(n)
	n.position = at_
	n.set_meta("y", at_.y)
	for up: float in [1.0, -1.0]:
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 1
		mesh.top_radius = 0.0
		mesh.bottom_radius = wide
		mesh.height = half
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = m
		part.rotation.x = 0.0 if up > 0.0 else PI
		part.position.y = up * half * 0.5
		n.add_child(part)
	_spins.append(n)


func _pillar(at_: Vector3, radius: float, tall: float) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = tall + 1.0
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at_ + Vector3.UP * (tall - 1.0) * 0.5
