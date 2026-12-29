extends "res://src/maps/meme_kit.gd"
## Meme Kit PvP 2 (meme2_minecraft.glb, supplied by the owner): halls, arenas and a tree as large as a hill on 460 x 500 m of grass. The fight
## starts inside the tree. Eleven of its signs have no text any more
## (slurs) and two swastikas are gone, see tools/import/blank_signs.py. Bots' paths:
## memekit_paths.tscn -- --meme2

const Climbs := preload("res://src/maps/parts/meme2_climbs.gd")
## Where its [Warp] signs lead. RKO and AMANDA are up in the air, as they were.
const GOALS := {
	"RKO": Vector3(-187.83, 25.3, 49.94), "TOP MEME": Vector3(-117.5, 59.1, 120.5), "MAZE": Vector3(26.5, 83.1, 89.5), "FALL": Vector3(-114.5, 85.1, 87.5),
	"OUTSIDE": Vector3(190.5, 22.1, -11.5), "AMANDA": Vector3(-120.0, 26.3, 83.06), "ARENA": Vector3(-38.5, 59.1, 22.5),
	"NEW ARENA": Vector3(-134.5, 4.1, -6.5), "WINNER": Vector3(-129.81, 7.1, -10.25), "TREE": Vector3(66, 20.1, 40),
}
const STEPS := [
	["RKO", -187.5, 6, 52.5], ["TOP MEME", -117.5, 4, 119.5], ["MAZE", -95.5, 2, 51.5], ["FALL", 43.5, 95, 117.5], ["OUTSIDE", 192.5, 20, -11.5],
	["SPAWNS", -94.5, 7, 24.5], ["SPAWNS", -15.5, 4, -128.5], ["SPAWNS", 11.5, 5, 0.5],
	# And one back to the fight wherever they lead, some of those places have no way out.
	["TREE", -191.5, 6, 51.5], ["TREE", -117.5, 59, 124.5], ["TREE", 26.5, 83, 93.5], ["TREE", -114.5, 85, 83.5], ["TREE", 188.5, 21, -11.5],
	["TREE", -121.5, 2, 79.5], ["TREE", -42.5, 59, 22.5], ["TREE", -134.5, 4, -3.5], ["TREE", -133.5, 4.5, -10.5],
]


func build() -> void:
	title = "Meme Kit PvP 2"
	info = "The sequel, and far too large. The fight starts inside a tree the size of a hill."
	folder = "res://assets/maps/meme2/"
	parts = ["world_a", "world_b"] # Under 100 MB each, for GitHub (tools/import/split_glb.py).
	paths = folder + "paths.res"
	size = 40.0
	kill_y = -12.0
	slim = true
	for v: Array in Climbs.ALL:
		ladder(Vector3(v[0], v[1], v[2]), Vector3(v[3], 0, v[4]), v[5], Vector3(v[6], v[7], v[8]), {"vine": v[9] < 2, "hang": v[9] % 2 == 1})
	_warps(STEPS, GOALS, ["ARENA", "NEW ARENA", "AMANDA", "WINNER"])
	orbit = Vector3(86, 27, 46)
	var at_ := func(x: float, z: float) -> Vector3: return Vector3(x, 20.1, z)
	fixed = true
	spawns = [at_.call(40, 42), at_.call(44, 34), at_.call(52, 44), at_.call(56, 36), at_.call(66, 40), at_.call(74, 34), at_.call(78, 42), at_.call(70, 48)]
	drink_spots = [at_.call(60, 38), at_.call(46, 44), at_.call(74, 46)]
	king_spots = [at_.call(62, 42), at_.call(50, 40), at_.call(76, 38), at_.call(44, 46)]
	heavens(Color("3a78c8"), Color("8fbce8"), Color("dce8f0"), {"stars": 0.0, "clouds": 0.6, "cloud_color": Color.WHITE}, {"volumetric_fog_enabled": false, "fog_enabled": false})
	ambient(Color.WHITE, 0.8)
	sun(-68, 35, Color("fff4e4"), 0.55, 0.0)
	_world()
	for q: Array in [["crate", 48, 40], ["keg", 62, 46], ["crate", 70, 38], ["keg", 42, 46], ["keg", 76, 46], ["crate", 58, 40]]:
		loose(q[0], at_.call(q[1], q[2]), rng.randf() * 60.0)
