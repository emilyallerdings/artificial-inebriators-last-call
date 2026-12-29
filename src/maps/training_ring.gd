extends MapKit
## A boxing ring in a dark hall, for the attack showcase. Not in Game.MAPS, so no match is ever played here.

const HALF := 8.0

var rig := Vector3(0, 6.4, -5.5) ## Something to hook on to.
const RED := Color("ff3f5a")
const BLUE := Color("35a6ff")


func build() -> void:
	title = "Training Ring"
	info = "Four corners and somebody who doesn't hit back."
	music = "showcase"
	size = 11.0
	kill_y = -12.0
	fixed = true
	spawns = [Vector3(0, 0.1, 3.5), Vector3(0, 0.1, -1.0)]
	drink_spots = [Vector3(0, 0, 3.5)]
	king_spots = [Vector3.ZERO]
	orbit = Vector3(12, 6, 10)
	_light()
	_ring()
	_hall()
	pack()


func _light() -> void:
	heavens(Color("05040a"), Color("0b0812"), Color("0b0812"), {"stars": 0.0, "clouds": 0.0, "moon_glow": 0.0, "moon_size": 0.0}, {"volumetric_fog_density": 0.012, "volumetric_fog_albedo": Color("d8ccff")})
	ambient(Color("a8a2c8"), 1.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			spot(Vector3(x * 5.5, 10.4, z * 5.5), Vector3(x * 1.2, 0, z * 1.2), Color("fff0dc"), 15.0, 44.0, 20.0, x * z > 0.0, 0.8)
	lamp(Vector3(HALF + 5, 3, 0), RED, 7.0, 14.0)
	lamp(Vector3(-HALF - 5, 3, 0), BLUE, 7.0, 14.0)
	bounce(Vector3(0, 4, 0), Vector3(44, 18, 44))


func _ring() -> void:
	var cloth := mat("Fabric085", Color("4d5670"), 1.6, {"albedo_texture": null})
	var skirt := mat("Fabric087", Color("33203f"), 1.4, {"albedo_texture": null})
	var iron := mat("Metal063", Color("4a4c58"), 1.4)
	floor_at(Vector3.ZERO, Vector3(HALF * 2 + 2.0, 0.3, HALF * 2 + 2.0), cloth)
	box(Vector3(0, -1.5, 0), Vector3(HALF * 2 + 1.8, 1.2, HALF * 2 + 1.8), skirt)
	for r: Array in [[3.0, 3.16, RED], [3.32, 3.4, Color("f2ead8")]]:
		lathe([Vector2(r[0], 0.0), Vector2(r[0], 0.006), Vector2(r[1], 0.006), Vector2(r[1], 0.0)], Vector3.ZERO, paint(r[2], 0.8), false, 72)
	# Lights over the far side, strong enough to swing from.
	box(rig, Vector3(9.0, 0.35, 0.35), iron)
	for x: float in [-4.35, 4.35]:
		cyl(Vector3(x, rig.y, rig.z), 0.05, 9.0, iron, -1, false, 8)
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		ball(Vector3(x, rig.y - 0.3, rig.z), 0.16, paint(Color("ffe6b0"), 0.3))
	var words := sign_text("LAST CALL", Vector3(0, 0.012, 0), 0, Color("3a2348"), 0.0105, 1.0)
	words.rotation_degrees = Vector3(-90, 90, 0)
	for i in 4:
		var yaw := i * 90.0
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		var c := RED if i % 2 == 0 else BLUE
		# Post, pad and ropes of one corner and the side next to it.
		var corner := b * Vector3(HALF + 0.35, 0, HALF + 0.35)
		cyl(corner - Vector3.UP * 1.4, 0.13, 3.1, iron, -1, false, 16)
		ball(corner + Vector3.UP * 1.75, 0.17, paint(Color("c8923a"), 0.3, 0.9))
		box(corner.lerp(Vector3.ZERO, 0.035) + Vector3.UP * 0.25, Vector3(0.55, 1.25, 0.24), paint(c.darkened(0.15), 0.6), yaw + 45.0, Vector3.ZERO, false, 0.08)
		var next := b * Vector3(HALF + 0.35, 0, -HALF - 0.35)
		for k in 3:
			var h := Vector3.UP * (0.5 + 0.45 * k)
			bar(corner + h, next + h, 0.032, paint([Color("f2ead8"), c, Color("f2ead8")][k], 0.5))
		unseen(b * Vector3(HALF + 0.45, 0, 0), Vector3(0.6, 12.0, HALF * 2 + 2.0), yaw)
		sign_text("ARTIFICIAL INEBRIATORS", b * Vector3(HALF + 0.93, -0.9, 0), yaw + 90.0, Look.AMBER, 0.006, 1.5)


func _hall() -> void:
	floor_at(Vector3(0, -1.5, 0), Vector3(60, 0.4, 60), mat("Concrete048", Color("4a4452"), 3.0))
	var step := paint(Color("1d1824"), 0.9)
	var seats := RandomNumberGenerator.new()
	seats.seed = 7
	var people := []
	var heads := []
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		for row in 5:
			var out := HALF + 5.0 + row * 1.5
			var up := -1.5 + row * 0.75
			box(b * Vector3(out, -1.5, 0), Vector3(1.5, up + 1.5 + 0.4, 25.0 + row * 2.0), step, i * 90.0, Vector3.ZERO, false)
			for n in 22 + row * 2:
				if seats.randf() < 0.16:
					continue
				var p := b * Vector3(out + seats.randf_range(-0.2, 0.2), up + 0.4, (n - 10.5 - row) * 1.08 + seats.randf_range(-0.2, 0.2))
				var s := seats.randf_range(0.88, 1.1)
				people.append(at(p + Vector3.UP * 0.55 * s, 0, Vector3.ONE * s))
				heads.append(at(p + Vector3.UP * 1.26 * s, 0, Vector3.ONE * s))
	var trunk := CapsuleMesh.new()
	trunk.radius = 0.27
	trunk.height = 1.15
	trunk.radial_segments = 10
	trunk.rings = 3
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.33
	head.radial_segments = 10
	head.rings = 6
	many(trunk, paint(Color("2b2436"), 0.9), people, [], false)
	many(head, paint(Color("3b3038"), 0.8), heads, [], false)
	# The lights hang from a square of girders.
	var iron := paint(Color("23222b"), 0.5, 0.4)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		for y: float in [10.6, 11.2]:
			bar(b * Vector3(6, y, -6.4), b * Vector3(6, y, 6.4), 0.06, iron)
		for n in 5:
			var p := b * Vector3(6, 10.5, (n - 2) * 2.6)
			cyl(p - Vector3.UP * 0.35, 0.2, 0.4, iron, 0.14, false, 14)
			cyl(p - Vector3.UP * 0.37, 0.17, 0.03, glow(Color("fff0dc"), 3.0), -1, false, 14)
	dust(Vector3(0, 4, 0), Vector3(16, 8, 16), Color(1, 0.95, 0.85, 0.35), 90)
