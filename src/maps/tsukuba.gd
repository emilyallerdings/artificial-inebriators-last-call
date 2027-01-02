extends MapKit
## Tsukuba Circuit at its true size, 2 km round: the owner's Assetto Corsa track "OGP Tsukuba Circuit" with its drift layout (tools/import/tsukuba/README.md).
## A match begins with everybody close together in a random part of it (`sections`). What is this game's own: the light, the see-through wall behind
## the outer fences, and that the picture of the Dunlop bridge, cones, plants and the paper crowd stop nobody.
## Gimmick: the RX-7 in the pits (parts/rx7.gd). It drives a lap sideways and parks again. Whoever it touches is dead.
## Bots' paths are in paths.res (memekit_paths.tscn -- --tsukuba), needed again after every change to what is solid.

const Spots := preload("res://src/maps/parts/tsukuba_spawns.gd")
const FOLDER := "res://assets/maps/tsukuba/"
const LID := 34.0
const FIRST := 15.0 ## Seconds into the match at which it pulls out...
const EVERY := 120.0 ## ...and how often. Its lap takes 94.
const WARN := 3.0
const RED := Color("ff3b30")

var _wall: SeeWall
var car: DriftCar


func build() -> void:
	title = "Tsukuba Circuit"
	info = "The whole track, pits and all. When the RX-7 pulls out, get off the road."
	size = 40.0
	kill_y = -14.0
	slim = true
	paths = FOLDER + "paths.res"
	orbit = Vector3(5.5, 2.4, -0.4)
	middle = Vector3(-22, 0.4, 2)
	roams = true
	pointers = true
	spawns = Spots.PLACES.duplicate()
	sections = Spots.SECTIONS
	ways = Spots.WAYS
	drink_spots = [Vector3(-40, 0.4, 2), Vector3(-10, 0.4, 2), Vector3(-22, 0.4, -10)] # Until the match begins: then they are wherever people are.
	king_spots = [Vector3(-22, 0.4, -10), Vector3(-50, 0.4, -10), Vector3(10, 0.4, -10)]
	_light()
	_world()
	_close()
	car = DriftCar.new()
	add_child(car)


## Late afternoon, as in the picture that came with the track.
func _light() -> void:
	heavens(Color("4f7fb8"), Color("e8b48c"), Color("ffcf7a"), {"stars": 0.0, "clouds": 0.75, "cloud_color": Color("f6c9a8"), "cloud_speed": 0.003, "moon_dir": Vector3(-0.86, 0.3, 0.42), "moon_color": Color("fff0c8"), "moon_size": 0.04, "moon_glow": 1.5},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_light_color": Color("e0b890"), "fog_density": 0.0008, "fog_sky_affect": 0.0, "adjustment_contrast": 1.04, "adjustment_saturation": 1.08})
	ambient(Color("c9cbe0"), 0.75)
	var l := sun(-20, -64, Color("ffdcae"), 2.2, 0.0)
	l.directional_shadow_max_distance = 90.0


# --- The track -------------------------------------------------------------------------------------------------------

func _world() -> void:
	var look: Dictionary = (Keep.file(FOLDER + "look.json") as JSON).data
	var by := {}
	for k: String in look:
		by[int(look[k].i)] = _surface(k, look[k])
	var n := prop(FOLDER + "world.glb", Vector3.ZERO)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = by[int(str(m.name).get_slice("_", 0))]
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if m.get_aabb().size.y < 0.4: # Flat on the ground.
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
		if c.shape is ConcavePolygonShape3D:
			(c.shape as ConcavePolygonShape3D).backface_collision = true # Fences are single sheets.


func _picture(name_: String, cut: bool) -> Texture2D:
	return load(FOLDER + "tex/%s.%s" % [name_, "webp" if cut else "jpg"])


func _surface(name_: String, d: Dictionary) -> Material:
	var m := StandardMaterial3D.new()
	m.resource_name = name_
	m.albedo_texture = _picture(d.pic, d.alpha != "")
	# How light the original draws it, out of its own numbers.
	var light := clampf((float(d.amb) + float(d.dif)) / 0.5, 0.55, 1.15) * 0.82
	m.albedo_color = Color(light, light, light)
	m.uv1_scale = Vector3.ONE * float(d.times)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.55 if float(d.shiny) > 5.0 else 0.88
	m.metallic_specular = 0.3
	match str(d.alpha):
		"cut":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"blend":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.6
	if d.has("fine"): # The land all round: one picture from above, and close up gravel and soil on it.
		m.detail_enabled = true
		m.detail_albedo = _picture(d.fine, false)
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.uv2_triplanar = true
		m.uv2_world_triplanar = true
		m.uv2_scale = Vector3.ONE * 0.3
		m.albedo_color = Color(1.6, 1.6, 1.6)
	return m


func _close() -> void:
	var edge: Array = (Keep.file(FOLDER + "edge.json") as JSON).data
	var ends := []
	for i in edge.size():
		var a := Vector2(edge[i][0], edge[i][1])
		var q: Array = edge[(i + 1) % edge.size()]
		var b := Vector2(q[0], q[1])
		ends.append([a, b])
		var out := (b - a).normalized().rotated(-PI / 2)
		var mid := (a + b) * 0.5 + out
		unseen(Vector3(mid.x, -12.0, mid.y), Vector3(a.distance_to(b) + 1.5, LID + 14.0, 2.0), -rad_to_deg((b - a).angle()))
	unseen(Vector3(10, LID, 165), Vector3(620, 2, 440))
	_wall = SeeWall.new(ends, -2.0, LID)
	add_child(_wall)


# --- The RX-7 --------------------------------------------------------------------------------------------------------

func start() -> void:
	car.arena = arena
	arena.knocked_out.connect(func(v: Fighter, _a: Fighter, how: String) -> void:
		if how == "car":
			car.hit_show(v))


func tick(dt: float) -> void:
	_wall.show_round(arena)
	if not Game.rules.hazards:
		return
	if now_is("warn", EVERY, FIRST - WARN):
		arena.announced.emit("RX-7!", RED)
	var t := time - FIRST
	car.go(fposmod(t + WARN, EVERY) - WARN if t > -WARN else -INF, dt)
