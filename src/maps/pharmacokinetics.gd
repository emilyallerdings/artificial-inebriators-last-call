extends MapKit
## Pharmacokinetics, a level the owner supplied (Cruelty Squad's Level1.map, see tools/import/fit_pharmacokinetics.py): the headquarters of
## a drug company, the street before it and everything behind its doors, all of which stand open. The fight starts in the lobby and on
## the floor above. Street, alley and courtyard have no roof, there invisible walls and a lid keep people in. Bots' paths are in paths.res
## (memekit_paths.tscn -- --pharma).

const FOLDER := "res://assets/maps/pharmacokinetics/"
const UP := 12.0 ## The upper floor.
const GLASS := {"base_glass1": Color(0.95, 0.35, 0.95, 0.22), "base_glass_green": Color(0.45, 1.0, 0.4, 0.25)}


func build() -> void:
	title = "Pharmacokinetics"
	info = "The head office of a drug company. Every door is open. Nobody gets out."
	indoors = true
	size = 34.0
	kill_y = -12.0
	slim = true
	paths = FOLDER + "paths.res"
	orbit = Vector3(9.5, 5.5, 3.5)
	var low := func(x: float, z: float) -> Vector3: return Vector3(x, 0.1, z)
	var high := func(x: float, z: float) -> Vector3: return Vector3(x, UP + 0.1, z)
	middle = Vector3(-0.5, 6.1, 0.2)
	roams = true
	spawns = [Vector3(-1.3, 12.1, 15.1), Vector3(-24.7, 0.1, 1.2), Vector3(6.4, 12.1, -18), Vector3(-52.5, 16.1, 26.5), Vector3(-24.4, 0.1, 17.8), Vector3(-52.9, 16.1, -30.5), Vector3(-22.1, 0.1, -16),
		Vector3(-11.5, 12.1, -10.2), Vector3(7.6, 0.1, -0.2), Vector3(35.2, 12.1, -17.3), Vector3(-52.3, 16.1, -6.7), Vector3(4.1, 0.1, 37.4), Vector3(-29.6, 0.1, 34), Vector3(-7, 4.1, 12.4),
		Vector3(33.2, 3.1, -10.9), Vector3(28.1, 0.1, 36.7), Vector3(11.2, 12.1, -2.3), Vector3(-49.2, 0.2, -2.8), Vector3(-44, 0.1, 16.4)]
	looks = [0, -15, 165, -60, -15, -120, -180, -135, 30, 120, -90, 90, -15, 15, 30, 90, 105, -165, -75]
	drink_spots = [low.call(4, -3), high.call(0, 14), high.call(-3, -20)]
	king_spots = [low.call(4.5, 0), high.call(0, 12), high.call(-11, -4), high.call(0, -19)]
	ladder(Vector3(-50.5, 0, -10.5), Vector3(-1, 0, 0), 16.0, Vector3(-51.8, 16, -10.5))
	heavens(Color("3b5a3a"), Color("a8a850"), Color("e8c890"), {"stars": 0.0, "clouds": 0.8, "cloud_color": Color("f0d8a0")}, {"volumetric_fog_enabled": false, "fog_enabled": false})
	ambient(Color("fff6ea"), 0.75)
	sun(-52, -62, Color("ffeec0"), 1.1, 0.0)
	_world()
	for q: Vector3 in [Vector3(0, 7.5, 2), Vector3(-1, UP + 8, 10), Vector3(-1, UP + 8, -14)]:
		lamp(q, Color("ffe8c8"), 2.0, 20.0)
	for q: Array in [["crate", low.call(-3, -7)], ["keg", low.call(6.5, 4)], ["crate", low.call(7, -4)], ["keg", high.call(-9, 8)], ["crate", high.call(6, 12)], ["keg", high.call(9, -12)], ["crate", high.call(-6, -20)], ["keg", high.call(4, 20)]]:
		loose(q[0], q[1], rng.randf() * 60.0)


func _world() -> void:
	var n := prop(FOLDER + "world.glb", Vector3.ZERO)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in m.mesh.get_surface_count():
			var look := m.mesh.surface_get_material(i) as StandardMaterial3D
			if look:
				_paint(look)


func _paint(m: StandardMaterial3D) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC # Sharp pixels.
	m.roughness = 0.85
	m.metallic = 0.0
	m.metallic_specular = 0.25
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	match m.resource_name:
		"base_glass1", "base_glass_green": # Their picture only says GLASS.
			m.albedo_texture = null
			m.albedo_color = GLASS[m.resource_name]
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.1
		"base_water":
			m.albedo_color = Color(1, 1, 1, 0.75)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.15
		"base_chainlink":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"base_light1": # And this one's LIGHT.
			m.albedo_texture = null
			m.albedo_color = Color("fff4d8")
			m.emission_enabled = true
			m.emission = Color("fff4d8")
			m.emission_energy_multiplier = 1.6
