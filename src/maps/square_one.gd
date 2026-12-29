extends MapKit
## A large flat square in the evening sky, and nothing else: no walls, no heights, no gimmick. Open edges.
## Good for trying things out, and for fights with nowhere to hide.

const HALF := 30.0
const LINE := 10.0 ## Metres between the lines on the floor, to judge distance by.


func build() -> void:
	title = "Square One"
	info = "One large flat square. Nowhere to hide, nothing to blame."
	size = HALF
	kill_y = -14.0
	orbit = Vector3(26, 21, 42)
	for i in 12: # A wide ring and four further in.
		var a := (i + 0.5) * TAU / 8.0 if i < 8 else i * TAU / 4.0
		var far := 23.0 if i < 8 else 9.0
		spawns.append(Vector3(cos(a) * far, 0.1, sin(a) * far))
	drink_spots = [Vector3.ZERO, Vector3(-18, 0, 18), Vector3(18, 0, -18)]
	king_spots = [Vector3.ZERO, Vector3(-16, 0, -16), Vector3(16, 0, 16), Vector3(-16, 0, 16), Vector3(16, 0, -16)]
	_light()
	_slab()
	pack()


func _light() -> void:
	heavens(Color("1c2a66"), Color("7a5aa8"), Color("ffa878"), {"moon_dir": Vector3(-0.6, 0.35, -0.7), "moon_color": Color("fff0d8"), "moon_size": 0.05, "moon_glow": 0.8,
		"stars": 0.5, "clouds": 0.5, "cloud_color": Color("e890a0"), "cloud_speed": 0.004}, {"volumetric_fog_density": 0.002, "volumetric_fog_albedo": Color("ffd0d0")})
	ambient(Color("a9a4d8"), 0.95)
	sun(-42, 140, Color("ffe0c0"), 2.0, 0.0)
	bounce(Vector3(0, 6, 0), Vector3(HALF * 2 + 8, 26, HALF * 2 + 8))
	cloud_sea(-26.0, [Color("5a4a8c"), Color("c07a9c"), Color("ffc09a")])
	mountains(300.0, 46.0, -30.0, Color("8a6aa8"), 5)
	mountains(230.0, 26.0, -30.0, Color("5c4a8c"), 9)


func _slab() -> void:
	var stone := ground("Concrete048", Color("a9adbd"), 4.0, {"dirt": 0.35, "stain": Color("6c6f86")})
	var side := mat("Concrete047A", Color("6c6a80"), 2.4)
	var line := paint(Color("e4e6f2"), 0.8)
	floor_at(Vector3.ZERO, Vector3(HALF * 2, 1.0, HALF * 2), stone)
	box(Vector3(0, -2.6, 0), Vector3(HALF * 2 - 1.6, 1.6, HALF * 2 - 1.6), side, 0.0, Vector3.ZERO, false)
	var n := int(HALF / LINE)
	for i in range(1 - n, n):
		for yaw: float in [0.0, 90.0]:
			var p := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(i * LINE, -0.03, 0)
			box(p, Vector3(0.16, 0.046 if yaw == 0.0 else 0.044, HALF * 2 - 1.2), line, yaw, Vector3.ZERO, false, 0.001)
	lathe([Vector2(4.0, 0.0), Vector2(4.0, 0.015), Vector2(4.16, 0.015), Vector2(4.16, 0.0)], Vector3.ZERO, paint(Color("e4e6f2"), 0.75), false, 96) # Its own paint: pack() loses boxes that share one with a lathe.
	# The edge shows where the floor ends, from far away and at a glance.
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var c := Look.PINK if i % 2 == 0 else Look.AMBER
		box(b * Vector3(HALF - 0.3, -0.03, 0), Vector3(0.4, 0.05, HALF * 2 - 0.6), glow(c, 2.2), i * 90.0, Vector3.ZERO, false, 0.001)
		box(b * Vector3(HALF + 0.01, -0.6, 0), Vector3(0.06, 0.16, HALF * 2), glow(c, 2.2), i * 90.0, Vector3.ZERO, false, 0.001)
