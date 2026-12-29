extends MapKit
## The restaurant of the owner's game Rat Chef, taken out of it as the game itself builds it (tools/import/rat_chef/README.md) and made four
## times as large, so that everybody is about the size of a rat: the kitchen where the fight starts, the walk-in fridge, the dining room with
## its guests, the roofs, the alley and the street. A double jump gets onto a counter.
## Gimmick: griddle and burner are on. They burn whoever stands on them, as they burn the rat there.
## Ours: the doors stand open, jump pads lead to the roofs, and a see-through wall closes the alley and the street.
## Bots' paths are in paths.res (memekit_paths.tscn -- --rat).

const FOLDER := "res://assets/maps/rat_chefs_kitchen/"
const LID := 31.0 ## Under the lowest of the roofs round it.
const INSIDE := 4 ## Render layer of the shop across the street, which the sun leaves alone.
## Where nobody gets on, and an invisible wall stands: from, to.
const ENDS := [[Vector2(-35.6, 47.9), Vector2(-17.4, 47.9)], [Vector2(53.0, 67.9), Vector2(78.4, 67.9)], [Vector2(53.0, -67.9), Vector2(78.4, -67.9)]]
const BURN := "scorched"
const BURNS := 2.6
const BURN_EACH := 1.5 ## Half a second.

var _hot: Array = [] ## Transform of a hot plate and half its size.
var _wall: SeeWall
var _flame_t := 0.0


func build() -> void:
	title = "Rat Chef's Kitchen"
	info = "Order up! You are the size of a rat, the griddle is on, and there are guests next door."
	indoors = true
	size = 34.0
	kill_y = -12.0
	paths = FOLDER + "paths.res"
	orbit = Vector3(-9.5, 7.6, 9.0)
	middle = Vector3(0, 0.1, -0.2)
	roams = true
	spawns = [Vector3(-23.5, 0.1, 27.9), Vector3(-20.4, 0.1, -23.1), Vector3(46.3, 0, 26.9), Vector3(11.8, 0, -23.4), Vector3(49.5, 0, -26.4), Vector3(18.1, 0, 26.1), Vector3(-25.8, 0.1, -8.7),
		Vector3(-6.4, 0, -24.6), Vector3(32.8, 0, 23.1), Vector3(0.3, 0, 28.6), Vector3(-4.8, 0.1, -3.5), Vector3(28.1, 0, -18.8), Vector3(28.2, 0.1, -4.8), Vector3(-21.7, 0.1, 13.5),
		Vector3(6.4, 0.1, 5.8), Vector3(49.1, 0, 9.2), Vector3(-29.8, 0.1, 42.1), Vector3(11.2, 0.1, -9.2), Vector3(21, 0.1, 9.8)]
	looks = [-30, -105, 60, 105, 120, 60, -180, -120, 75, -15, -150, 90, 105, 45, 75, -15, -30, 135, -45]
	drink_spots = [Vector3(-2, 0.1, 4), Vector3(-6.4, 0.1, 18.5), Vector3(29.5, 0.1, -3.4)]
	king_spots = [Vector3(-1, 0.1, 3), Vector3(29.5, 0.1, -3.4), Vector3(-6.4, 0.1, 18.8), Vector3(-26, 0.1, -12)]
	_light()
	var world: Node3D = (Keep.file(FOLDER + "world.scn") as PackedScene).instantiate()
	add_child(world)
	for id: String in ["griddle", "burner"]:
		var h: Array = world.get_meta(id)
		_hot.append([Transform3D(Basis(Vector3.UP, h[1]), h[0]), (h[2] as Vector3) * 0.5])
	add_child((Keep.file(FOLDER + "solid.scn") as PackedScene).instantiate())
	_close()
	jump_pad(Vector3(-20.6, 0, 19.5), Vector3(-12.5, 11.5, 9.5), 3.5)
	jump_pad(Vector3(50.6, 0, -19.5), Vector3(40, 12.3, -9), 3.5)


## The game's own sky, sun and colours.
func _light() -> void:
	var sky_look := ProceduralSkyMaterial.new()
	sky_look.sky_top_color = Color(0.32, 0.5, 0.78)
	sky_look.sky_horizon_color = Color(0.93, 0.78, 0.62)
	sky_look.sky_curve = 0.12
	sky_look.ground_horizon_color = Color(0.6, 0.5, 0.42)
	sky_look.ground_bottom_color = Color(0.25, 0.22, 0.2)
	sky_look.sun_angle_max = 20.0
	var e := Environment.new()
	e.sky = Sky.new()
	e.sky.sky_material = sky_look
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.85, 0.9)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.2
	e.ssao_enabled = true
	e.ssao_radius = 2.0
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.6
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	e.adjustment_contrast = 1.04
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var l := sun(-60, 35, Color(1.0, 0.93, 0.82), 0.85)
	l.light_cull_mask &= ~INSIDE
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.directional_shadow_max_distance = 64.0


func _close() -> void:
	unseen(Vector3(21, LID, 0), Vector3(125, 2, 142))
	for p: Array in ENDS:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var mid := (a + b) * 0.5
		unseen(Vector3(mid.x, -1.0, mid.y + signf(mid.y)), Vector3(a.distance_to(b) + 4.0, LID + 2.0, 2.0))
	_wall = SeeWall.new(ENDS, -0.5, LID)
	add_child(_wall)


func tick(dt: float) -> void:
	_wall.show_round(arena)
	_flames(dt)
	if arena.host():
		_scorch()
		if Game.rules.hazards:
			_fry()


## Host: whoever stands on something hot is thrown off it, burning.
func _fry() -> void:
	for f in arena.fighters:
		if not f.alive() or not f.is_on_floor() or f.mem.get("fry_t", -9.0) > arena.clock - 0.6:
			continue
		for h: Array in _hot:
			var x: Transform3D = h[0]
			var p := x.affine_inverse() * f.global_position
			if absf(p.x) < h[1].x and absf(p.z) < h[1].z and p.y > -0.2 and p.y < 1.6:
				f.mem.fry_t = arena.clock
				if not f.has_buff(BURN):
					f.mem.scorch_t = arena.clock
				arena.map_hit(f, 8.0, x.basis.z * 6.0 + Vector3.UP * 11.0, "SIZZLE!", {"f": true, "b": [BURN, BURNS, {"color": Color("ff7a20")}]}) # Off the front, into the room.


## Host: whoever burns loses health, a little at a time.
func _scorch() -> void:
	for f in arena.fighters:
		if f.alive() and f.has_buff(BURN) and f.mem.get("scorch_t", arena.clock) <= arena.clock - 0.5:
			f.mem.scorch_t = arena.clock
			arena.map_hit(f, BURN_EACH, Vector3.ZERO, "", {"f": true, "q": true})


## Everywhere: flames on them.
func _flames(dt: float) -> void:
	_flame_t -= dt
	if _flame_t > 0.0:
		return
	_flame_t = 0.12
	for f in arena.fighters:
		if f.alive() and f.has_buff(BURN):
			arena.fx.burst(f.center(), {"count": 7, "dir": Vector3.UP, "spread": 40.0, "speed": 2.6, "color": Color("ff8a30"), "size": 0.32, "life": 0.5, "gravity": -5.0, "box": f.radius()})
