extends MapKit
## The Wilderness of Old School RuneScape, 538 x 538 m: its real tiles, objects, colours and textures, from the ditch in the south to the sea
## in the north, taken out of the game's own files (tools/import/osrs/README.md says how). 1.2 m to a tile. The fight starts at the crossroads
## by the Graveyard of Shadows. What is this game's own: the sky, open doors, and water round the edges where the world was cut.
## Gimmicks: lava burns and throws people up (with map tricks on), the obelisks take people to another obelisk and the levers in and out of the Mage
## Arena, as they do there.
## Bots' paths are in paths.res (memekit_paths.tscn -- --wild), which leave the lava out.

const FOLDER := "res://assets/maps/wilderness/"
## The middles of the six obelisks, by the level of the Wilderness they stand in: 13, 19, 27, 35, 44, 50.
const OBELISKS: Array[Vector2] = [Vector2(5.4, 59.4), Vector2(90.6, 3.0), Vector2(-54.6, -149.4), Vector2(-139.8, -75.0), Vector2(-205.8, -235.8), Vector2(186.6, -295.8)]

## Ladders: x and z of the middle, the floors they join, from which side they are climbed, and where people step off.
const LADDERS := [
	[-155.4, 53.4, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-155.4, 53.4, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-155.4, 53.4, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-155.4, 37.8, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-155.4, 37.8, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-155.4, 37.8, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-138.6, 53.4, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-138.6, 53.4, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-138.6, 53.4, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-138.6, 37.8, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-138.6, 37.8, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-138.6, 37.8, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-31.8, 43.8, 3.07, 5.33, Vector3.RIGHT, Vector3.RIGHT], [-31.8, 36.6, 3.07, 5.33, Vector3.RIGHT, Vector3.RIGHT],
	[-30.6, 61.8, 5.33, 7.57, Vector3.RIGHT, Vector3.RIGHT], [-30.6, 53.4, 5.33, 7.57, Vector3.RIGHT, Vector3.RIGHT], [-25.8, 43.8, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT],
	[-25.8, 36.6, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT], [-10.2, 61.8, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT], [-10.2, 53.4, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT],
	[39.0, 71.4, 5.85, 8.1, Vector3.RIGHT, Vector3.RIGHT], [39.0, 71.4, 8.1, 10.35, Vector3.RIGHT, Vector3.RIGHT], [39.0, 71.4, 10.35, 12.6, Vector3.RIGHT, Vector3.RIGHT],
	[3.0, -88.2, 2.25, 5.33, Vector3.RIGHT, Vector3.LEFT],
]

var _high := PackedFloat32Array()
var _hot := PackedByteArray()
var _corner := Vector2.ZERO ## The south-western one. North is -z.
var _tile := 1.2


func build() -> void:
	title = "Wilderness"
	info = "The real one, from the ditch to level 56. Mind the lava, and don't bring anything you can't lose."
	size = 40.0
	kill_y = -6.0
	slim = true
	paths = FOLDER + "paths.res"
	heavens(Color("14141a"), Color("2c2a2e"), Color("4a423e"), {"stars": 0.15, "clouds": 0.9, "cloud_color": Color("4a4446"), "cloud_speed": 0.004, "moon_dir": Vector3(-0.5, 0.55, -0.4), "moon_color": Color("e8e0d4"), "moon_size": 0.03, "moon_glow": 0.8},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_mode": Environment.FOG_MODE_DEPTH, "fog_light_color": Color("4a423e"), "fog_density": 1.0, "fog_depth_begin": 50.0, "fog_depth_end": 430.0, "fog_depth_curve": 1.0, "fog_sky_affect": 0.0, "ssao_enabled": false, "adjustment_contrast": 1.0, "adjustment_saturation": 1.0})
	ambient(Color.WHITE, 1.0)
	var light := sun(-52, -128, Color("fffaf4"), 1.6, 0.0)
	light.shadow_bias = 0.6 # Its surfaces all claim to face up, see the shader.
	light.directional_shadow_max_distance = 55.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var world: Node3D = (Keep.file(FOLDER + "world.scn") as PackedScene).instantiate()
	add_child(world)
	_high = world.get_meta("high")
	_hot = world.get_meta("hot")
	_corner = world.get_meta("corner")
	_tile = world.get_meta("tile")
	add_child((Keep.file(FOLDER + "solid.scn") as PackedScene).instantiate())
	_sea(world.get_meta("sea"), world.get_meta("pictures"))
	orbit = _on(-13.0, 15.0, 6.5)
	spawns = [_on(-9, -2), _on(9, 2), _on(-3, 4), _on(4, -3), _on(-10, 5), _on(12, -4), _on(-15, 1), _on(16, 4)]
	drink_spots = [_on(0, 1), _on(-24, 2), _on(24, 0)]
	king_spots = [_on(0, 0), _on(-20, 3), _on(20, 1)]
	for l: Array in LADDERS:
		var c := Vector3(l[0], l[2], l[1])
		ladder(c + l[4] * 0.45, -l[4], l[3], Vector3(l[0], l[3], l[1]) + l[5] * 1.1)
	for i in OBELISKS.size():
		var goals: Array[Vector3] = []
		for k in range(1, OBELISKS.size()):
			var q := OBELISKS[(i + k) % OBELISKS.size()]
			goals.append(_on(q.x + 4.2, q.y, 0.2))
		warp(_on(OBELISKS[i].x, OBELISKS[i].y, 0.05), "OBELISK", goals)
	# The Mage Arena is closed all round. As there, one lever takes people in and another out.
	var inside: Array[Vector3] = [_on(-54.0, -337.5, 0.2)]
	var outside: Array[Vector3] = [_on(-59.0, -342.0, 0.2)]
	warp(_on(-57.0, -342.6, 0.05), "LEVER", inside)
	warp(_on(-55.8, -337.8, 0.05), "LEVER", outside)


## Water beyond the edges, in the same texture as the game's.
func _sea(level: float, pictures: Texture2DArray) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/maps/shaders/gielinor.gdshader")
	m.set_shader_parameter("textured", true)
	m.set_shader_parameter("pictures", pictures)
	var a := _corner.x
	var b := a + 448.0 * _tile
	var south := _corner.y
	var north := south - 448.0 * _tile
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.66, 1.0 / 255.0, 0.0))
	for r: Array in [[a - 700, north - 700, a, south + 700], [b, north - 700, b + 700, south + 700], [a, north - 700, b, north], [a, south, b, south + 700]]:
		for p: Vector2 in [Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
			st.set_uv((p - _corner) / _tile)
			st.add_vertex(Vector3(p.x, level, p.y))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


# --- Where things are ------------------------------------------------------------------------------------------------

## The height of the ground.
func _h(x: float, z: float) -> float:
	var p := (Vector2(x - _corner.x, _corner.y - z) / _tile).clamp(Vector2.ZERO, Vector2(447.99, 447.99))
	var n := int(p.y) * 449 + int(p.x)
	var u := p.x - int(p.x)
	return lerpf(lerpf(_high[n], _high[n + 1], u), lerpf(_high[n + 449], _high[n + 450], u), p.y - int(p.y))


func _on(x: float, z: float, up := 0.15) -> Vector3:
	return Vector3(x, _h(x, z) + up, z)


func _burns(x: float, z: float) -> bool:
	var i := int(floorf((x - _corner.x) / _tile * 2.0))
	var k := int(floorf((_corner.y - z) / _tile * 2.0))
	return i >= 0 and k >= 0 and i < 896 and k < 896 and _hot[k * 896 + i] == 1


# --- Lava ------------------------------------------------------------------------------------------------------------

func tick(_dt: float) -> void:
	if not Game.rules.hazards or not arena.host():
		return
	for f in arena.fighters:
		var p := f.global_position
		if not f.alive() or not f.is_on_floor() or not _burns(p.x, p.z) or p.y > _h(p.x, p.z) + 0.5 or f.mem.get("lava_t", -9.0) > arena.clock - 0.6:
			continue
		f.mem.lava_t = arena.clock
		# Out toward the nearest solid ground.
		var out := Vector3.ZERO
		for r: float in [1.0, 2.0, 3.0, 4.0, 6.0, 8.0]:
			for k in 12:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 12.0)
				if not _burns(p.x + d.x * r, p.z + d.z * r) and (r > 5.0 or _h(p.x + d.x * r, p.z + d.z * r) > _h(p.x, p.z) + 0.15): # Up the shore, not under a bridge.
					out += d
			if out != Vector3.ZERO:
				break
		arena.map_hit(f, 8.0, out.normalized() * 5.0 + Vector3.UP * 13.0, "HOT!")
		arena.fx.burst(p, {"count": 16, "dir": Vector3.UP, "spread": 50.0, "speed": 6.0, "color": Color("ff8a30"), "size": 0.12, "life": 0.6, "gravity": -9.0})
