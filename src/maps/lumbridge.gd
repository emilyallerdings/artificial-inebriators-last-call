extends GielinorMap
## Lumbridge of Old School RuneScape: its real tiles, objects, colours and textures, taken out of the game's own files
## (tools/import/osrs/README.md says how). 1.2 m to a tile. People can be in Lumbridge itself, along the
## line the owner drew on the world map ("outline" in tools/import/fit_osrs.py), about 165 x 155 m; a fence with a lid goes round it, which shows itself to
## whoever comes near (gielinor_map.gd), and the land beyond is only there to be seen. The windmill's sails and millstones and the watermill's wheel turn.
## The fight starts before the castle's gate. What is this game's own: the sky, open doors, and that people can wade.
## Bots' paths are in paths.res (memekit_paths.tscn -- --lum).

const FOLDER := "res://assets/maps/lumbridge/"

## Ladders and the castle's winding stairs: x and z of the middle, the floors they join, from which side they are climbed and how far
## from the middle, and where people step off.
const LADDERS := [
	[-37.2, 13.2, 4.35, 6.6, Vector3.RIGHT, 1.7, Vector3.FORWARD, 1.7], [-37.2, 13.2, 6.6, 8.85, Vector3.FORWARD, 1.7, Vector3.RIGHT, 1.7],
	[-37.2, -13.2, 4.35, 6.6, Vector3.RIGHT, 1.7, Vector3.BACK, 1.7], [-37.2, -13.2, 6.6, 8.85, Vector3.BACK, 1.7, Vector3.RIGHT, 1.7],
	[-7.8, 6.6, 2.25, 4.5, Vector3.BACK, 0.45, Vector3.FORWARD, 1.1], [-7.8, 6.6, 4.5, 6.75, Vector3.FORWARD, 0.45, Vector3.BACK, 1.1],
	[-7.8, -6.6, 2.25, 4.5, Vector3.BACK, 0.45, Vector3.FORWARD, 1.1], [-7.8, -6.6, 4.5, 6.75, Vector3.FORWARD, 0.45, Vector3.BACK, 1.1],
	[-29.4, -28.2, 2.25, 4.5, Vector3.FORWARD, 0.45, Vector3.FORWARD, 1.1], [-114.6, -103.8, 3.15, 5.4, Vector3.BACK, 0.45, Vector3.FORWARD, 1.1],
	[-85.8, -106.2, 6.0, 8.25, Vector3.BACK, 0.45, Vector3.BACK, 1.1], [-85.8, -106.2, 8.25, 10.5, Vector3.RIGHT, 0.8, Vector3.RIGHT, 1.1],
]
## Holes in the floors round them, closed so that nobody drops through: x, y, z, how wide.
const LIDS := [[-37.2, 6.6, 13.2, 2.4], [-37.2, 8.85, 13.2, 2.4], [-37.2, 6.6, -13.2, 2.4], [-37.2, 8.85, -13.2, 2.4], [-7.8, 4.5, 6.6, 1.2], [-7.8, 4.5, -6.6, 1.2], [-85.8, 8.25, -106.2, 1.2], [-85.8, 10.5, -106.2, 1.2]]


func build() -> void:
	title = "Lumbridge"
	info = "Where everybody starts, and where everybody wakes up. The cows have seen worse."
	size = 40.0
	kill_y = -12.0
	slim = true
	paths = FOLDER + "paths.res"
	heavens(Color("3a78c0"), Color("86b8e0"), Color("c4dcea"), {"stars": 0.0, "clouds": 0.55, "cloud_color": Color.WHITE, "cloud_speed": 0.004, "moon_dir": Vector3(0.5, 0.6, 0.45), "moon_color": Color("fff4d8"), "moon_size": 0.03, "moon_glow": 1.0},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_mode": Environment.FOG_MODE_DEPTH, "fog_light_color": Color("bcd6e6"), "fog_density": 1.0, "fog_depth_begin": 70.0, "fog_depth_end": 330.0, "fog_depth_curve": 1.0, "fog_sky_affect": 0.0, "ssao_enabled": false, "adjustment_contrast": 1.0, "adjustment_saturation": 1.0})
	ambient(Color.WHITE, 1.0)
	var light := sun(-52, 48, Color("fffaf4"), 1.6, 0.0)
	light.shadow_bias = 0.6 # Its surfaces all claim to face up, see the shader.
	light.directional_shadow_max_distance = 55.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gielinor(FOLDER)
	orbit = Vector3(17.0, 8.5, -5.0)
	middle = Vector3(-0.2, 2.7, 0.4)
	roams = true
	spawns = [Vector3(-63.3, 3.7, -89.7), Vector3(-42.9, 3, -52.4), Vector3(-17.7, 2, -65.9), Vector3(-56, 3.1, -15.5), Vector3(-9.1, 6.9, 5.7), Vector3(13.8, 2.3, -77.9), Vector3(-39.1, 1.6, -91.8),
		Vector3(12.7, 3.1, -52), Vector3(-101.9, 3.3, -92.2), Vector3(-63.8, 3.4, 4.3), Vector3(19.7, 3.2, -14), Vector3(-100.8, 2.9, -50.9), Vector3(-114.6, 1.9, -70.9), Vector3(-102.6, 3.1, -26.1),
		Vector3(-71.5, 2.2, -53.4), Vector3(-80.8, 3, -12), Vector3(-86.8, 5.2, -74.7), Vector3(-81.2, 5.7, -32.8), Vector3(-100.9, 2.3, -2.2), Vector3(-6.7, 2.6, -36), Vector3(-117.8, 2.8, -108.1),
		Vector3(25.8, 2.4, -35.1), Vector3(19.5, 2.5, 16.5), Vector3(32.8, 2.3, -66.4), Vector3(-4.3, 1.6, -14.6), Vector3(-38.8, 2.9, -30.5), Vector3(-46.7, 2, 18.5), Vector3(-50.1, 2, -73.4),
		Vector3(-89.3, 5.1, -110.2)]
	looks = [-150, -135, 165, -120, -60, 165, -165, -180, -135, -90, 120, -90, -120, -105, -75, -30, -135, -105, -60, -135, -75, -150, -15, 150, -165, -135, 0, -150, -180]
	drink_spots = [_on(1, 0), _on(-18, 0), _on(12, 14)]
	king_spots = [_on(1, 0), _on(-14, 0), _on(2, -13)]
	for l: Array in LADDERS:
		var c := Vector3(l[0], l[2], l[1])
		ladder(c + l[4] * l[5], -l[4], l[3], Vector3(l[0], l[3], l[1]) + l[6] * l[7])
	var closed := StaticBody3D.new()
	add_child(closed)
	for h: Array in LIDS:
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(h[3], 0.1, h[3])
		s.shape = b
		s.position = Vector3(h[0], h[1] - 0.05, h[2])
		closed.add_child(s)
