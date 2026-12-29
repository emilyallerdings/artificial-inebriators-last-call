extends MapKit
## Meme Kit PVP, a map the owner supplied (memekitpvp_minecraft.glb): a whole world of halls, gardens and stranger places, built of metre-wide
## blocks with pixel pictures. Everything in it is there and open; the fight starts in the hall where its paths cross. Its light is painted
## on, so nothing of it throws a shadow, only the fighters do. Where bots walk is in paths.res (memekit_paths.gd). meme2.gd builds on this.

var folder := "res://assets/maps/memekit_blocks/"
var parts := ["world"]
## These shine by themselves.
const BRIGHT := ["mkp_lamp", "mkp_skyday", "mkp_skydusk", "mkp_skynight", "mkp_screen", "mkp_lava", "mkp_flame", "Glowing"]
const Vines := preload("res://src/maps/parts/meme_kit_vines.gd")
var vines: Array = Vines.BLOCKS
## Where its [Warp] signs lead (the points come from the original world, three of them moved out of the wall).
const PLACES := {
	"HOME": Vector3(-10.73, 142.1, -89.2), "DOWN": Vector3(-45.5, 20.1, -97.9), "MID": Vector3(-44.4, 108.6, -96.5), "UP": Vector3(59.4, 121.1, -20.6),
	"PVP": Vector3(6.63, 78.1, -6.38), "#1": Vector3(-26.77, 96.1, 17.82), "#2": Vector3(13.04, 135.1, -0.11), "#3": Vector3(-7.47, 141.1, -44.47),
	"#4": Vector3(4.46, 142.1, -75.37), "SANIC": Vector3(83.2, 75.1, -20.03), "SISTER LOCATION": Vector3(-44.42, 109.1, -50.54),
	"PARKOUR": Vector3(-21.5, 71.1, 6.5), "MEXI": Vector3(6.1, 78.1, -6.5),
}
## A plate at the foot of every one of those signs. The two [menu] Spawns signs lead to the places no sign names.
const PLATES := [
	["HOME", -59.5, 109, -52.5], ["MID", -47, 20, -100.4], ["UP", -44, 20, -100.4], ["DOWN", -46, 108.5, -98.4], ["UP", -43, 108.5, -98.4],
	["DOWN", 58, 119, -28.4], ["MID", 61, 119, -28.4], ["#2", -33.5, 96, 3.5], ["PVP", -26.5, 58, -27.5], ["PVP", -11.5, 51, -5.5], ["#3", -5.5, 96, -16.5],
	["SISTER LOCATION", -0.5, 141, -101.5], ["PVP", 42.5, 71, -32.5], ["#1", 53.5, 67, -56.5], ["SANIC", 87.5, 68, 38.5],
	["SPAWNS", 8.5, 140, 2.5], ["SPAWNS", 43.5, 70, -14.5],
]
const HALL := 75.0 ## The floor of the hall.
## Its ladders: x, lowest y and z of the metre they hang in, which way the wall is (x, z), how high they go, and where one steps off up there.
const LADDERS := [
	[-94.5, 40, 61.5, -1, 0, 44, -95.5, 44, 61.5], [-92.5, 40, 48.5, 0, -1, 44, -92.5, 44, 47.5], [-80.5, 40, 44.5, 0, -1, 44, -80.5, 44, 43.5],
	[-76.5, 40, 67.5, 0, 1, 44, -76.5, 44, 68.5], [-74.5, 40, 57.5, 1, 0, 44, -73.5, 44, 57.5], [-49.5, 66.07, -29.5, -1, 0, 74, -49.5, 75, -28.5],
	[-43.5, 54, -23.5, -1, 0, 64, -43.5, 62.92, -22.5], [-38.5, 54, -27.5, 1, 0, 63, -37.5, 63, -27.5], [-36.5, 74, -6.5, -1, 0, 82, -37.5, 82, -6.5],
	[-29.5, 75, -55.5, 1, 0, 78, -28.5, 78, -55.5], [-24.5, 62, -60.5, -1, 0, 75, -25.5, 75, -60.5], [-18.5, 141, -61.5, -1, 0, 145, -19.5, 145, -61.5],
	[-17.5, 75, -55.5, -1, 0, 78, -18.5, 78, -55.5], [-16.5, 141, -51.5, -1, 0, 145, -17.5, 145, -51.5], [-9.5, 54, -55.5, 0, -1, 68, -9.5, 68, -56.5],
	[0.5, 141, -48.5, 0, 1, 145, 0.5, 145, -47.5], [4.5, 130, -31.5, 0, -1, 133, 4.5, 134, -32.5], [5.5, 141, -64.5, 1, 0, 145, 6.5, 145, -64.5],
	[7.5, 77, 88.5, 0, -1, 80, 7.5, 80, 87.5], [7.5, 42, 89.5, 0, 1, 80, 7.5, 80, 87.5], [8.5, 77, 88.5, 0, -1, 80, 8.5, 80, 87.5],
	[8.5, 42, 89.5, 0, 1, 80, 8.5, 80, 87.5], [20.5, 76, -75.5, 0, -1, 80, 19.5, 80, -75.5], [21.5, 76, -75.5, 0, -1, 80, 22.5, 80, -75.5],
	[40.5, 76.5, 61.5, 0, -1, 83, 40.5, 84, 60.5], [61.5, 119, -26.5, 1, 0, 123, 62.5, 124, -26.5],
]


func build() -> void:
	title = "Meme Kit PVP"
	info = "A whole world of halls and gardens. The fight starts in the middle. Don't get lost."
	size = 40.0
	kill_y = 1.0
	paths = folder + "paths.res"
	slim = true
	for l: Array in LADDERS:
		ladder(Vector3(l[0], l[1], l[2]), Vector3(l[3], 0, l[4]), l[5], Vector3(l[6], l[7], l[8]))
	for v: Array in vines:
		ladder(Vector3(v[0], v[1], v[2]), Vector3(v[3], 0, v[4]), v[5], Vector3(v[6], v[7], v[8]), {"vine": true, "hang": v[9] == 1})
	_warps(PLATES, PLACES, ["#4", "PARKOUR", "MEXI"])
	orbit = Vector3(14.6, HALL + 4.4, 3.4)
	var at_ := func(x: float, z: float) -> Vector3: return Vector3(x, HALL + 0.1, z)
	fixed = true
	spawns = [at_.call(6.5, -27), at_.call(6.5, 14), at_.call(-14, -6.5), at_.call(26, -6.5), at_.call(-1, -13), at_.call(14, 1), at_.call(-1, 1), at_.call(14, -13)]
	drink_spots = [at_.call(6.5, -20), at_.call(-10, -6.5), at_.call(6.5, 9)]
	king_spots = [at_.call(0, -6.5), at_.call(6.5, -22), at_.call(20, -6.5), at_.call(6.5, 6)]
	heavens(Color("3a78c8"), Color("8fbce8"), Color("dce8f0"), {"stars": 0.0, "clouds": 0.6, "cloud_color": Color.WHITE}, {"volumetric_fog_enabled": false, "fog_enabled": false})
	ambient(Color.WHITE, 0.8)
	sun(-68, 35, Color("fff4e4"), 0.55, 0.0)
	_world()
	for q: Array in [["crate", -2.5, -15.0], ["keg", 15.5, -15.0], ["crate", 15.5, 2.0], ["keg", -2.5, 2.0], ["keg", 9.5, -24.0], ["crate", -12.0, -9.0], ["crate", 22.0, -4.0], ["keg", 3.5, 11.0]]:
		loose(q[0], at_.call(q[1], q[2]), rng.randf() * 60.0)


## others: where the SPAWNS plates lead, in turn.
func _warps(plates: Array, places: Dictionary, others: Array) -> void:
	for p: Array in plates:
		var goals: Array[Vector3] = []
		for place: String in (others if p[0] == "SPAWNS" else [p[0]]):
			goals.append(places[place])
		warp(Vector3(p[1], p[2], p[3]), p[0], goals)


## The model itself.
func _world() -> void:
	for part: String in parts:
		var n := prop(folder + part + ".glb", Vector3.ZERO)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			for i in m.mesh.get_surface_count():
				_paint(m.mesh.surface_get_material(i) as BaseMaterial3D)


func _paint(m: BaseMaterial3D) -> void:
	if m == null:
		return
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.metallic_specular = 0.25
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if BRIGHT.has(m.resource_name) else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS # Sharp pixels.
	if m.resource_name in ["Blocks", "Cutout"]: # Its painted light leaves the gardens pitch dark: nobody could see who hits them.
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.14
