extends MapKit
## Square One's little brother indoors: a flat, bright room with four walls and a ceiling, and nothing in it. No heights, no gimmick, no edges.
## Good for trying out what happens at a wall, in a corner or under a ceiling.

const HALF := 20.0
const TALL := 12.0
const LINE := 10.0 ## Metres between the lines on the floor, the same as on Square One.
const UP := 4.0 ## And between those on the walls.
const LAMPS := 10.0 ## How far from the middle the outer lights hang.


func build() -> void:
	title = "Square Two"
	info = "One flat room. Four walls, good lights, no excuses."
	size = HALF
	indoors = true
	kill_y = -14.0
	orbit = Vector3(17.5, 8.5, 17.5)
	for i in 12: # A ring and four further in.
		var a := (i + 0.5) * TAU / 8.0 if i < 8 else i * TAU / 4.0
		var far := 16.0 if i < 8 else 6.0
		spawns.append(Vector3(cos(a) * far, 0.1, sin(a) * far))
	drink_spots = [Vector3.ZERO, Vector3(-12, 0, 12), Vector3(12, 0, -12)]
	king_spots = [Vector3.ZERO, Vector3(-11, 0, -11), Vector3(11, 0, 11), Vector3(-11, 0, 11), Vector3(11, 0, -11)]
	_light()
	_floor()
	_walls()
	_ceiling()
	pack()


func _light() -> void:
	heavens(Color("0a0a12"), Color("12121c"), Color("1a1a26"), {"stars": 0.0, "clouds": 0.0, "moon_glow": 0.0, "moon_size": 0.0}, {"volumetric_fog_density": 0.003, "volumetric_fog_albedo": Color("e8ecff")})
	ambient(Color("ccd0ea"), 1.25)
	# The one in the middle and four round it throw the shadows, the rest only fill in between.
	for x in range(-1, 2):
		for z in range(-1, 2):
			var from := Vector3(x * LAMPS, TALL - 0.5, z * LAMPS)
			var main := (x == 0) == (z == 0)
			spot(from, Vector3(from.x, 0, from.z), Color("fff1de") if main else Color("e6ecff"), 12.0 if main else 7.0, 60.0, 22.0, main, 0.5)
	# Along each wall: white from above, colour from the strip at its foot.
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		for z: float in [-10.0, 10.0]:
			spot(b * Vector3(HALF - 6.0, TALL - 0.6, z), b * Vector3(HALF, 4.5, z), Color("fff4e6"), 9.0, 62.0, 18.0, false, 0.0)
		for z: float in [-15.0, -5.0, 5.0, 15.0]:
			lamp(b * Vector3(HALF - 2.4, 0.9, z), _color(i), 1.5, 8.5)
	bounce(Vector3(0, TALL * 0.5, 0), Vector3(HALF * 2 + 1, TALL + 1, HALF * 2 + 1))


func _color(side: int) -> Color:
	return Look.PINK if side % 2 == 0 else Look.AMBER


func _floor() -> void:
	var line := paint(Color("e4e6f2"), 0.8)
	floor_at(Vector3.ZERO, Vector3(HALF * 2 + 2, 1.0, HALF * 2 + 2), ground("Concrete048", Color("a9adbd"), 4.0, {"dirt": 0.25, "stain": Color("7c7f96")}))
	var n := int(HALF / LINE)
	for i in range(1 - n, n):
		for yaw: float in [0.0, 90.0]:
			var p := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(i * LINE, -0.03, 0)
			box(p, Vector3(0.16, 0.046 if yaw == 0.0 else 0.044, HALF * 2 - 0.6), line, yaw, Vector3.ZERO, false, 0.001)
	lathe([Vector2(4.0, 0.0), Vector2(4.0, 0.015), Vector2(4.16, 0.015), Vector2(4.16, 0.0)], Vector3.ZERO, paint(Color("e4e6f2"), 0.75), false, 96) # Its own paint: pack() loses boxes that share one with a lathe.


## Flat on purpose, so nobody hangs on anything: whatever is on them is a few centimetres deep and not solid.
func _walls() -> void:
	var stone := mat("Plaster003", Color("a4a9c2"), 4.0)
	var foot := mat("Metal063", Color("4a4c5c"), 1.6)
	var line := paint(Color("d4d7e6"), 0.8)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var yaw := i * 90.0
		box(b * Vector3(HALF + 0.5, -1.0, 0), Vector3(1.0, TALL + 2.0, HALF * 2 + 2), stone, yaw, Vector3.ZERO, true, 0.001)
		box(b * Vector3(HALF, 0, 0), Vector3(0.08, 0.5, HALF * 2), foot, yaw, Vector3.ZERO, false, 0.001)
		box(b * Vector3(HALF, 0.5, 0), Vector3(0.1, 0.09, HALF * 2), glow(_color(i), 2.4), yaw, Vector3.ZERO, false, 0.001)
		box(b * Vector3(HALF, TALL - 0.45, 0), Vector3(0.16, 0.12, HALF * 2), glow(_color(i), 2.4), yaw, Vector3.ZERO, false, 0.001)
		for y: float in [UP, UP * 2.0]:
			box(b * Vector3(HALF, y - 0.05, 0), Vector3(0.03, 0.1, HALF * 2), line, yaw, Vector3.ZERO, false, 0.001)
			for z: float in [-15.0, 15.0]:
				sign_text("%d M" % int(y), b * Vector3(HALF - 0.04, y + 0.5, z), yaw - 90.0, Color("d4d7e6"), 0.006, 1.0)
		for k in range(1 - int(HALF / LINE), int(HALF / LINE)):
			box(b * Vector3(HALF, 0.6, k * LINE), Vector3(0.028, TALL - 1.0, 0.1), line, yaw, Vector3.ZERO, false, 0.001)


func _ceiling() -> void:
	var iron := paint(Color("2c2d38"), 0.55, 0.4)
	box(Vector3(0, TALL, 0), Vector3(HALF * 2 + 2, 1.0, HALF * 2 + 2), mat("Plaster003", Color("7c8098"), 4.0), 0.0, Vector3.ZERO, true, 0.001)
	for k in range(-1, 2):
		for yaw: float in [0.0, 90.0]:
			box(Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(k * LAMPS, TALL - (0.2 if yaw == 0.0 else 0.18), 0), Vector3(0.3, 0.2, HALF * 2), iron, yaw, Vector3.ZERO, false, 0.001)
	# Big square panels where the spots are, so the light comes from something.
	for x in range(-1, 2):
		for z in range(-1, 2):
			var p := Vector3(x * LAMPS, TALL - 0.38, z * LAMPS)
			var main := (x == 0) == (z == 0)
			var wide := 3.4 if main else 2.2
			box(p, Vector3(wide + 0.3, 0.22, wide + 0.3), iron, 0.0, Vector3.ZERO, false, 0.02)
			box(p - Vector3.UP * 0.03, Vector3(wide, 0.05, wide), glow(Color("fff1de") if main else Color("e6ecff"), 2.6), 0.0, Vector3.ZERO, false, 0.001)
