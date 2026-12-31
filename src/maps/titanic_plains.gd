extends MapKit
## Titanic Plains of Risk of Rain 2, brought over from the owner's own game THE AMALGAMATE (its sector Petrichor V): the land, boulders and ruins of
## the real stage, in place, at 55% of their size, with their textures, about 97 x 86 m. A low plain by a lake, a long ramp up to the high plain, and
## ledges only the geysers reach. The shaders titanic_*.gdshader come from there as well.
## Gimmick: chests and shops (src/arena/loot.gd) turn up at loot_spots. None with the rule "hazards" (Map gimmick) off; the geysers stay, they are the way up.
## Bots' paths are in paths.res (tools/import/memekit_paths.tscn -- --nosteam --titanic), needed again when what people bump into changes.

const FOLDER := "res://assets/maps/titanic_plains/"
const HALF := Vector2(48.5, 43.0)
const LID := 75.0
const LAKE := -1.1
const DAIS := Vector2(28.6, 9.9) ## Where the teleporter stands.
## Where things are is given in metres of the original stage, see _u().
const GEYSERS := [[72.0, -4.0, 94.0, 0.0], [5.0, 5.0, -12.0, 24.0], [60.0, -101.0, 93.0, -100.0], [45.0, -98.0, 50.0, -83.0], [90.0, -106.0, 110.0, -90.0]]
const LOOT := [[-20, -60], [10, -98], [45, -104], [93, -97], [-12, 30], [5, 42], [40, 35], [70, 40], [74, -18], [25, -60], [55, -78], [85, -75], [92, 8], [100, 40], [133, 14], [113, -14],
	[140, 0], [146, -40], [110, -84], [4, -30], [-22, -10], [140, -72], [110, 26]]
const CELL := 0.5
const NX := 206
const NZ := 184

var _heights := PackedFloat32Array() ## Of the land, every CELL metres.
var _wall: SeeWall


func build() -> void:
	title = "Titanic Plains"
	info = "Chests and shops drop in, and everything is free. You keep it until somebody knocks you out."
	size = 36.0
	kill_y = -20.0
	roams = true
	paths = FOLDER + "paths.res"
	_light()
	_land()
	_water()
	_plants()
	_places()
	_fence()


## Metres of the original stage -> this map.
static func _u(x: float, z: float) -> Vector2:
	return Vector2((x - 60.0) * 0.55, -(z + 30.0) * 0.55)


func _on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, high(x, z) + up, z)


func _at(x: float, z: float, up := 0.0) -> Vector3:
	var p := _u(x, z)
	return _on(p.x, p.y, up)


func _places() -> void:
	for p: Array in LOOT:
		loot_spots.append(_at(p[0], p[1]))
	spawns = [Vector3(19.0, 23.0, -20.1), Vector3(0.2, 17.7, 19.0), Vector3(17.1, 18.1, 25.8), Vector3(-4.3, -0.4, -29.4), Vector3(26.6, 20.7, 7.6), Vector3(-2.8, -1.4, -16.7), Vector3(12.1, 18.4, -0.4),
		Vector3(32.0, 22.8, -19.7), Vector3(11.3, 18.4, 15.0), Vector3(-27.8, 2.9, -21.6), Vector3(6.0, -0.5, -8.1), Vector3(-17.6, 13.3, 20.7), Vector3(-30.8, 4.6, -7.4), Vector3(7.7, -0.3, -26.1), Vector3(-27.2, 9.1, 6.7),
		Vector3(-15.1, 0.2, -33.7), Vector3(28.3, 22.7, -30.8), Vector3(41.3, 21.1, -9.2), Vector3(37.5, 20.2, 22.6), Vector3(-14.8, -0.6, 30.7), Vector3(-6.6, 15.4, 27.1), Vector3(37.6, 20.2, 9.0)]
	looks = [135, 0, 30, -165, 75, -165, 90, 120, 30, -135, 150, -45, -105, 165, -75, -150, 135, 105, 60, -30, 0, 75]
	middle = _at(60, -30)
	orbit = _at(20, -70, 9.0)
	drink_spots = [_at(30, 25, 0.1), _at(40, -70, 0.1), _at(98, 12, 0.1)]
	king_spots = [_at(10, -35, 0.1), _at(70, -70, 0.1), _at(104, 38, 0.1), _at(142, -20, 0.1)]
	var stone := _stone(0.3, 0.6)
	for g: Array in GEYSERS:
		var p := Geyser.new()
		p.stone = stone
		p.to = _at(g[2], g[3], 0.2)
		p.high = 3.5
		add_child(p)
		p.position = _at(g[0], g[1])
	var ring := LootBox.sized("teleporter", 1.0)
	add_child(ring)
	ring.scale = Vector3.ONE * 12.0 / _wide(ring)
	ring.position = _on(DAIS.x, DAIS.y, -0.15)
	for mi: MeshInstance3D in ring.find_children("*", "MeshInstance3D", true, false):
		_solid(_faces(mi, ring))


static func _wide(n: Node3D) -> float:
	var most := 0.1
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := _to(mi, n) * mi.get_aabb()
		most = maxf(most, maxf(b.size.x, b.size.z))
	return most


## Where a part of a model is, seen from the model's parent.
static func _to(part: Node3D, root: Node3D) -> Transform3D:
	var t := part.transform
	var p := part
	while p != root:
		p = p.get_parent()
		t = p.transform * t
	return t


static func _faces(mi: MeshInstance3D, root: Node3D) -> PackedVector3Array:
	return _to(mi, root) * mi.mesh.get_faces()


# --- Light -----------------------------------------------------------------------------------------------------------

func _light() -> void:
	heavens(Color("3f8fae"), Color("7fb8c4"), Color("a8d4d2"), {"stars": 0.0, "clouds": 0.6, "cloud_color": Color("dff2ee"), "cloud_speed": 0.004, "moon_dir": Vector3(-0.64, 0.72, 0.26), "moon_color": Color("f2fbff"), "moon_size": 0.03, "moon_glow": 0.9},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_light_color": Color("7fb0b8"), "fog_density": 0.0024, "fog_sky_affect": 0.0, "ssao_enabled": true, "adjustment_contrast": 1.0, "adjustment_saturation": 1.05})
	ambient(Color("93aed8"), 0.95)
	sun(-46, -112, Color("cfe4ee"), 2.3, 0.0)


# --- Land ------------------------------------------------------------------------------------------------------------

func _tex(name_: String) -> Texture2D:
	return load(FOLDER + name_ + ".png")


func _stone(metres: float, bias: float) -> ShaderMaterial:
	return shader("titanic_stone", {"body": _tex("rock"), "body_n": _tex("rock_n"), "moss": _tex("grass"), "metres": metres, "bias": bias, "tint": Color(0.52, 0.76, 0.88)})


func _land() -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 256
	noise.height = 256
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 5
	noise.noise = n
	noise.generate_mipmaps = true
	var land := shader("titanic_land", {"grass": _tex("grass"), "lichen": _tex("dirt"), "rock": _tex("rock"), "mud_n": _tex("mud_n"), "noise": noise, "tint": Color(0.79, 0.77, 0.83)})
	var rock := _stone(0.142, -1.0)
	var ruin := shader("titanic_stone", {"body": _tex("ruin_trim"), "body_n": _tex("ruin_n"), "moss": _tex("grass"), "by_uv": true, "bias": -1.0})
	_heights.resize(NX * NZ)
	_heights.fill(-99.0)
	for part: Array in [["gp_land", land], ["gp_rocks", rock], ["gp_ruins", ruin], ["gp_far_land", land], ["gp_far_rocks", rock], ["gp_far_ruins", ruin]]:
		var root := prop(FOLDER + part[0] + ".glb", Vector3.ZERO)
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = part[1]
			mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			if part[0].begins_with("gp_far"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			var f := _faces(mi, root)
			_solid(f)
			if part[0] == "gp_land":
				_measure(f)
	for i in range(1, _heights.size()): # Under no triangle: as next to it.
		if _heights[i] < -90.0:
			_heights[i] = _heights[i - 1]


## What people bump into, of the part they can get to.
func _solid(f: PackedVector3Array) -> void:
	var box := AABB(Vector3(-51, -25, -46), Vector3(102, 125, 92))
	var keep := PackedVector3Array()
	for i in range(0, f.size(), 3):
		if AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2]).grow(0.01).intersects(box):
			keep.append_array(f.slice(i, i + 3))
	if keep.is_empty():
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(keep)
	var c := CollisionShape3D.new()
	c.shape = s
	var b := StaticBody3D.new()
	b.add_child(c)
	add_child(b)


func _measure(f: PackedVector3Array) -> void:
	var o := Vector2(NX, NZ) * CELL * 0.5
	for i in range(0, f.size(), 3):
		var a := f[i]
		var b := f[i + 1]
		var c := f[i + 2]
		var det := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(det) < 0.00001:
			continue
		for j in range(maxi(0, ceili((minf(a.z, minf(b.z, c.z)) + o.y) / CELL)), mini(NZ - 1, floori((maxf(a.z, maxf(b.z, c.z)) + o.y) / CELL)) + 1):
			for k in range(maxi(0, ceili((minf(a.x, minf(b.x, c.x)) + o.x) / CELL)), mini(NX - 1, floori((maxf(a.x, maxf(b.x, c.x)) + o.x) / CELL)) + 1):
				var x := k * CELL - o.x - c.x
				var z := j * CELL - o.y - c.z
				var p := ((b.z - c.z) * x + (c.x - b.x) * z) / det
				var q := ((c.z - a.z) * x + (a.x - c.x) * z) / det
				if p >= -0.001 and q >= -0.001 and p + q <= 1.001:
					_heights[j * NX + k] = maxf(_heights[j * NX + k], p * a.y + q * b.y + (1.0 - p - q) * c.y)


## How high the land is there, without the boulders and ruins on it.
func high(x: float, z: float) -> float:
	var fx := clampf(x / CELL + NX * 0.5, 0.0, NX - 1.001)
	var fz := clampf(z / CELL + NZ * 0.5, 0.0, NZ - 1.001)
	var k := int(fz) * NX + int(fx)
	return lerpf(lerpf(_heights[k], _heights[k + 1], fx - int(fx)), lerpf(_heights[k + NX], _heights[k + NX + 1], fx - int(fx)), fz - int(fz))


func _water() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(900, 900)
	var lake := _place(p, Vector3(0, LAKE, 0), Vector3.ZERO, shader("titanic_water", {"waves": _tex("water_n"), "large": _tex("water_l"), "foam": _tex("foam")}), null)
	(lake.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Its own grass, flowers and dry bushes, where it is flat and dry. In squares, so only what is looked at gets drawn.
func _plants() -> void:
	for d: Array in [["gp_grass", 700, 0.42, 0.6, 0.45, Color("8d9a3a")], ["flower", 90, 0.5, 0.8, 0.5, Color.WHITE], ["dry_bush", 34, 0.16, 0.34, 0.5, Color("c8d0dc")]]:
		var by := {}
		for i: int in d[1]:
			var x := rng.randf_range(-47, 47)
			var z := rng.randf_range(-42, 42)
			var s := rng.randf_range(d[2], d[3])
			var yaw := rng.randf() * TAU
			var h := high(x, z)
			if h < LAKE + 0.5 or Vector2(x, z).distance_to(DAIS) < 7.5 or [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)].any(func(o: Vector2) -> bool: return absf(high(x + o.x, z + o.y) - h) > d[4]):
				continue
			var up := Vector3(high(x - 1.0, z) - high(x + 1.0, z), 2.0, high(x, z - 1.0) - high(x, z + 1.0)).normalized()
			var side := up.cross(Vector3.FORWARD).normalized()
			(by.get_or_add(Vector2i(floori(x / 24.0), floori(z / 24.0)), []) as Array).append(Transform3D((Basis(side, up, side.cross(up)) * Basis(Vector3.UP, yaw)).scaled(Vector3.ONE * s), _on(x, z, -0.04)))
		var n := (load(FOLDER + d[0] + ".glb") as PackedScene).instantiate() as Node3D
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var own := mi.get_active_material(0) as BaseMaterial3D
			var m := shader("titanic_grass", {"tex": own.albedo_texture if own else null, "tint": d[5]})
			var local := _to(mi, n)
			for k: Vector2i in by:
				var centre := Vector3((k.x + 0.5) * 24.0, 0, (k.y + 0.5) * 24.0)
				var out := many(mi.mesh, m, by[k].map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin - centre) * local), [], false)
				out.position = centre
				out.visibility_range_end = 77.0
		n.free()


# --- The end of it ---------------------------------------------------------------------------------------------------

func _fence() -> void:
	var tall := LID + 25.0
	for s: float in [-1.0, 1.0]:
		unseen(Vector3(s * (HALF.x + 1.0), -25, 0), Vector3(2, tall, HALF.y * 2 + 4))
		unseen(Vector3(0, -25, s * (HALF.y + 1.0)), Vector3(HALF.x * 2 + 4, tall, 2))
	unseen(Vector3(0, LID, 0), Vector3(HALF.x * 2 + 4, 1, HALF.y * 2 + 4))
	var c := [Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y), Vector2(-HALF.x, HALF.y)]
	_wall = SeeWall.new(range(4).map(func(i: int) -> Array: return [c[i], c[(i + 1) % 4]]), LAKE, LID, func(p: Vector2) -> float: return high(p.x, p.y) - 0.2)
	add_child(_wall)


func tick(_dt: float) -> void:
	_wall.show_round(arena)


## Works like a jump pad, but is a hole in the rock with water coming out of it.
class Geyser extends JumpPad:
	var stone: Material

	func _ready() -> void:
		_plate = MeshInstance3D.new()
		add_child(_plate)
		var n := LootBox.sized("geyser", 0.8)
		add_child(n)
		n.position.y = -0.35
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = stone
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.45, 0.1, 0.45)
		m.direction = Vector3.UP
		m.spread = 5.0
		m.initial_velocity_min = 5.0
		m.initial_velocity_max = 9.0
		m.gravity = Vector3(0, -7, 0)
		m.scale_min = 0.6
		m.scale_max = 1.5
		p.process_material = m
		p.amount = 28
		p.lifetime = 1.1
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		s.albedo_color = Color(0.85, 0.97, 1.0, 0.35)
		s.albedo_texture = load(FOLDER + "smoke.png")
		q.material = s
		p.draw_pass_1 = q
		p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 9, 4))
		add_child(p)

	func _go(f: Fighter) -> void:
		super(f)
		Sfx.at("sfx/titanic/geyser", global_position)
		Arena.current.fx.burst(global_position + Vector3.UP * 0.3, {"count": 30, "speed": 13.0, "spread": 12.0, "dir": Vector3.UP, "color": Color(0.85, 0.97, 1.0, 0.7), "size": 0.35, "life": 0.8, "gravity": 12.0})
