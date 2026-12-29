extends MapKit
## The school of Yandere Simulator, taken out of the owner's copy of the game (tools/import/yandere_high/README.md) at its true size:
## three floors round a courtyard, the roof, gym, pool, gardens, hedge maze and the way up from the gate. The fight starts in the courtyard.
## Ours: the doors stand open, nobody is in, pictures and dolls of characters are left out, a see-through wall runs along the school's own wall.
## Bots' paths are in paths.res (memekit_paths.tscn -- --yandere).

const FOLDER := "res://assets/maps/yandere_high/"
const LID := 34.0
## So many pictures of a pile are in its file, the rest in <pile>_more.res. Direct3D 12 crashes on more than 4096 pictures times sizes in one
## texture (512 px: ten sizes each).
const SPLIT := 400
## Where the grounds end, clockwise: the wall round the school, and the lane of cherry trees down to the gate. x, z.
const EDGE := [Vector2(-72.4, -141.9), Vector2(72.4, -141.9), Vector2(72.4, 49.6), Vector2(13.6, 49.6), Vector2(13.6, 98.8), Vector2(-13.6, 98.8), Vector2(-13.6, 49.6), Vector2(-72.4, 49.6)]

var _wall: SeeWall


func build() -> void:
	title = "Yandere High"
	info = "Class is out, the doors are open. Three floors, a roof, a pool and a maze."
	size = 40.0
	kill_y = -14.0
	slim = true
	paths = FOLDER + "paths.res"
	orbit = Vector3(0, 9, 15)
	middle = Vector3(0, 0.1, 0)
	roams = true
	spawns = [Vector3(-32.9, 0.1, -104.6), Vector3(6.2, 0.1, -114.7), Vector3(0.6, 0.1, 76.9), Vector3(34.6, 0.1, -100.5), Vector3(44.6, 0.1, -27.1), Vector3(25.7, 0.1, -119.8), Vector3(26.5, 12.1, 35.7),
		Vector3(-6.4, 0.1, -91.2), Vector3(12.2, 12.1, -22.4), Vector3(-22.8, 12.1, 32.5), Vector3(-0.6, 0.1, -133.9), Vector3(29.6, 0.1, -67.9), Vector3(-4.5, 0.1, 44.2), Vector3(-13.8, 12.1, -26.4),
		Vector3(20.1, 12.1, 13.8), Vector3(-9.3, 3.8, -72.2), Vector3(1.2, 0.1, -41.6), Vector3(-21.9, 12.1, 9.7), Vector3(-21.6, 0.1, -126.5), Vector3(-47.2, 0.1, -24.9), Vector3(1.4, 12.1, 25.6),
		Vector3(37.3, 0.1, 39.8), Vector3(-38.2, 0.7, 16.2), Vector3(-26.4, 12.1, -10.5), Vector3(38.1, 0.1, -5.8), Vector3(-26.5, 0.1, -35.4), Vector3(-26.2, 0.1, 44)]
	looks = [-165, -180, 0, 150, 120, 165, 45, -135, 150, -30, -180, 120, 15, -150, 60, -165, 120, -60, -165, -150, 15, 15, -15, -105, 165, -75, -75]
	drink_spots = [Vector3(0, 0.1, 13), Vector3(0, 12.1, -24), Vector3(0, 0.1, 40)]
	king_spots = [Vector3(0, 0.1, 13), Vector3(0, 12.1, -24), Vector3(0, 0.1, 40)]
	_light()
	var world: Node = (Keep.file(FOLDER + "world.scn") as PackedScene).instantiate()
	_join_piles(world)
	add_child(world)
	add_child((Keep.file(FOLDER + "solid.scn") as PackedScene).instantiate())
	_close()


## Gives the looks of the world the second half of their pictures, where there is one.
static func _join_piles(world: Node) -> void:
	var seen := {}
	for n in world.get_children():
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D else null)
		for i in mesh.get_surface_count() if mesh else 0:
			var m := mesh.surface_get_material(i) as ShaderMaterial
			if m == null or seen.has(m):
				continue
			seen[m] = true
			var pile: Resource = m.get_shader_parameter("pile")
			var more := pile.resource_path.get_basename() + "_more.res" if pile else ""
			if more != "" and ResourceLoader.exists(more):
				m.set_shader_parameter("more", Keep.file(more))
				m.set_shader_parameter("split", float(SPLIT))


## Even light from everywhere and one sun, as in the game.
func _light() -> void:
	var sky_look := ProceduralSkyMaterial.new()
	sky_look.sky_top_color = Color(0.28, 0.55, 0.9)
	sky_look.sky_horizon_color = Color(0.78, 0.88, 0.97)
	sky_look.sky_curve = 0.12
	sky_look.ground_horizon_color = Color(0.72, 0.82, 0.86)
	sky_look.ground_bottom_color = Color(0.4, 0.5, 0.42)
	sky_look.sun_angle_max = 12.0
	var e := Environment.new()
	e.sky = Sky.new()
	e.sky.sky_material = sky_look
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.92, 1.0)
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.3
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 1.8
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.5
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var l := sun(-48, 145, Color(1.0, 0.96, 0.88), 0.85)
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.directional_shadow_max_distance = 64.0


func _close() -> void:
	var ends := []
	for i in EDGE.size():
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[(i + 1) % EDGE.size()]
		ends.append([a, b])
		var out := (b - a).normalized().rotated(-PI / 2)
		var mid := (a + b) * 0.5 + out
		unseen(Vector3(mid.x, -12.0, mid.y), Vector3(a.distance_to(b), LID + 14.0, 2.0), -rad_to_deg((b - a).angle()))
	unseen(Vector3(0, LID, -21), Vector3(150, 2, 246))
	_wall = SeeWall.new(ends, -1.0, LID)
	add_child(_wall)


func tick(_dt: float) -> void:
	_wall.show_round(arena)
