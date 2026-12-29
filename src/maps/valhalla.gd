extends MapKit
## Valhalla, brought over from the first Artificial Inebriators: a long green valley between two towers, a river, a hill with a wrecked
## dropship on it. By far the largest map. Its shapes come from there (tools/import/fit_valhalla.py), the rest is this game's own.
## Gimmick: the man cannon at each tower throws people up the hill.

const BLUE := Color("5cc8ff")


func build() -> void:
	title = "Valhalla"
	info = "A long green valley between two towers. Man cannons throw you up the hill."
	size = 34.0
	kill_y = -14.0
	orbit = Vector3(17, 15, 21)
	middle = Vector3(0, 1.5, 0.2)
	roams = true
	spawns = [Vector3(-35.1, 2.6, -4.9), Vector3(33.6, 2.5, 4.1), Vector3(36.5, 1.9, -11.7), Vector3(15.1, 0.5, 8.1), Vector3(-5.8, 4, -7), Vector3(-40.1, 2.4, 11.8), Vector3(-17.1, 0.2, 7),
		Vector3(-19, 0.3, -8.7), Vector3(19.2, 0.4, -7.3), Vector3(-2.3, 0.6, 13.7), Vector3(46.7, 2.3, 12.2), Vector3(-50, 2.6, -9.7), Vector3(28.5, 0.2, 19.2), Vector3(-27, -0, 19.6),
		Vector3(-33.2, 0.2, -19.4), Vector3(6.3, 1.3, -15.4), Vector3(-8.6, 0.4, -20.3), Vector3(48.6, 2.6, -2.8), Vector3(50.6, 0.2, -17.4)]
	looks = [-105, 90, 105, 105, -165, -75, -105, -165, 150, -60, 75, -105, 60, -60, -120, 90, 150, 105, 90]
	drink_spots = [_on(4.5, -8.5), _on(-44, 10), _on(44, -10)]
	king_spots = [_on(0, 3), _on(-27, 0), _on(27, 0), _on(0, 15)]
	_light()
	_valley()
	_towers()
	_green()
	_things()
	pack()


## The height of the ground, by the formula its shape was made with.
static func high(x: float, z: float) -> float:
	var y := -z
	var flat := smoothstep(0.0, 1.0, 1.0 - (Vector2(absf(x) - 44.0, y).length() - 11.0) / 8.0)
	var h := 2.5 * flat + 5.5 * exp(-pow(Vector2(x, y - 4.0).length() / 11.0, 2.0))
	if absf(x) < 34.0:
		h -= 1.3 * maxf(0.0, 1.0 - absf(y - _river(x)) / 3.5) * minf(1.0, (34.0 - absf(x)) / 6.0)
	if absf(y) > 21.0:
		h += pow((absf(y) - 21.0) / 5.0, 2.0) * 14.0
	if absf(x) > 52.0:
		h += pow((absf(x) - 52.0) / 4.0, 2.0) * 12.0
	return h + 0.25 * sin(x * 0.31) * cos(y * 0.27) * (1.0 - flat)


static func _river(x: float) -> float:
	return -9.0 + 5.0 * sin(x / 13.0)


static func _on(x: float, z: float, up := 0.05) -> Vector3:
	return Vector3(x, high(x, z) + up, z)


func _light() -> void:
	heavens(Color("2a66c0"), Color("7fb2e6"), Color("d8e8f2"), {"moon_dir": Vector3(0.58, 0.67, 0.33), "moon_color": Color("fff6e0"), "moon_size": 0.03, "moon_glow": 1.2, "stars": 0.0, "clouds": 0.75, "cloud_color": Color("ffffff"), "cloud_speed": 0.003},
		{"volumetric_fog_density": 0.003, "volumetric_fog_albedo": Color("e4f0ff")})
	ambient(Color("a8c4ea"), 0.85)
	sun(-48, 60, Color("fff2dc"), 2.3, 0.0)
	bounce(Vector3(0, 10, 0), Vector3(116, 36, 56))


func _valley() -> void:
	var metal := mat("MetalPlates013", Color("c8d0da"), 2.4, {"metallic": 0.15, "roughness": 0.7})
	var dark := mat("Concrete048", Color("8a94a4"), 3.0, {"metallic": 0.1})
	var stone := ground("Rock063", Color("b4b2b0"), 11.0, {"dirt": 0.45, "stain": Color("6c7068")})
	var looks := {"ValleyGrass": ground("Grass005", Color("8f9a78"), 3.4, {"dirt": 0.8, "stain": Color("8a7a4c")}), "ValleyRock": stone, "Forerunner": metal, "ForerunnerDark": dark,
		"PelicanHull": mat("MetalPlates013", Color("9aa884"), 1.8, {"metallic": 0.15, "roughness": 0.75}), "EnergyBlue": glow(BLUE, 3.0)}
	var valley := prop("res://assets/maps/valhalla.glb", Vector3.ZERO)
	for m: MeshInstance3D in valley.find_children("*", "MeshInstance3D", true, false):
		var id := str(m.mesh.surface_get_material(0).resource_name)
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		m.visible = looks.has(id)
		m.material_override = looks.get(id)
		if id == "EnergyBlue":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var river := PlaneMesh.new()
	river.size = Vector2(76, 26)
	_place(river, Vector3(0, -0.5, 9), Vector3.ZERO, shader("water", {"deep": Color("0a2f3c"), "shallow": Color("2c7078"), "flow": Vector2(1.0, 0.1), "speed": 0.7, "size": 0.7, "foamy": 0.16, "alpha": 0.8, "wave": 0.02}), null)


func _towers() -> void:
	for s: float in [-1.0, 1.0]:
		var pad := _on(s * 34.0, 0, 0.15)
		jump_pad(pad, _on(s * 7.0, 1.5, 0.1), 7.0, BLUE)
		lamp(Vector3(s * 47.0, 6.5, 0), BLUE, 3.0, 11.0)


func _green() -> void:
	var needles := []
	var bark := mat("Wood095", Color("5a4234"), 1.0)
	for i in 22:
		for s: float in [-1.0, 1.0]:
			var x := -50.0 + i * 4.8 + rng.randf_range(-1.0, 1.0)
			var at_ := _on(x, s * (21.6 + (i % 3) * 0.9), -0.3)
			var tall := rng.randf_range(7.0, 12.0)
			cyl(at_, tall * 0.03, tall * 0.9, bark, tall * 0.01, true, 8)
			for k in 8:
				var t := k / 7.0
				needles.append(at(at_ + Vector3.UP * tall * lerpf(0.2, 0.95, t), k * 61.0 + i * 17.0, Vector3(1, lerpf(0.55, 1.5, t), 1) * tall * lerpf(0.25, 0.05, t)))
	many(canopy_mesh(), shader("leaves", {"tint": Color("1f4a34"), "tint2": Color("4a7a44"), "sway": 0.04}), needles)
	# Tall grass in tufts, in pieces, so only what is looked at gets drawn.
	var blade := QuadMesh.new()
	blade.size = Vector2(0.12, 1.0)
	blade.center_offset = Vector3(0, 0.5, 0)
	var green := shader("leaves", {"tint": Color("4c7a2c"), "tint2": Color("a8c060"), "blade": 1.0, "sway": 0.07})
	for part in 6:
		var list := []
		for i in 150:
			var x := -50.0 + (part + rng.randf()) * 16.6
			var z := rng.randf_range(-20.5, 20.5)
			if Vector2(absf(x) - 44.0, z).length() < 11.0 or absf(-z - _river(x)) < 3.2 or Vector2(x, z + 4.0).length() < 6.5:
				continue
			for k in 9:
				var p := _on(x + rng.randf_range(-0.7, 0.7), z + rng.randf_range(-0.7, 0.7), -0.03)
				list.append(at(p, rng.randf() * 360.0, Vector3(1.3, 0.42 * rng.randf_range(0.6, 1.5), 1)))
		many(blade, green, list, [], false)
	weather("petals", Vector3(0, 7, 0), Vector3(90, 10, 40), 60, Color(0.95, 1.0, 0.8, 0.7))
	mountains(120, 46, -6, Color("7f95a8"), 5, 0.35)
	mountains(210, 92, -10, Color("a8bed4"), 11, 0.6)


func _things() -> void:
	for q: Array in [["keg", -34.0, 6.0], ["keg", 34.0, -6.0], ["keg", -8.0, -10.0], ["keg", 6.0, 12.0], ["crate", -20.0, 18.0], ["crate", 20.0, -18.0], ["crate", 24.0, 4.0], ["crate", -24.0, -4.0],
			["crate", -39.5, -2.6], ["crate", 39.5, 2.6], ["keg", 9.0, 2.0], ["keg", -9.5, -1.0]]:
		loose(q[0], _on(q[1], q[2], 0.1), rng.randf() * 60.0)
	# Sparks and smoke where the dropship lies.
	weather("steam", _on(1.0, -7.5, 1.0), Vector3(2, 0.5, 2), 8, Color(0.25, 0.25, 0.27, 0.3))
