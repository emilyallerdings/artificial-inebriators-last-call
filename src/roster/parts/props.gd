extends RefCounted
## Things the guest fighters hold, throw and drop, built from simple shapes. Held things: grip at the origin, +Z forward.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")


static func _cone(r: float, tall: float, sides := 8) -> CylinderMesh:
	return Kit2.tube(r, 0.0, tall, sides)


## A model file, turned to fly nose first (shots face -Z, models +Z).
static func file(path: String, size := 1.0) -> Node3D:
	var n := Node3D.new()
	var m: Node3D = (Keep.file("res://assets/%s.glb" % path) as PackedScene).instantiate()
	m.rotation.y = PI
	m.scale = Vector3.ONE * size
	n.add_child(m)
	return n


static func text(words: String, color: Color, size := 1.0) -> Node3D:
	var l := Label3D.new()
	l.text = words
	l.font = Type.bold()
	l.font_size = 72
	l.outline_size = 16
	l.outline_modulate = Color(0.03, 0.03, 0.06, 0.9)
	l.modulate = color
	l.pixel_size = 0.005 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return Kit2.group([l])


static func gordo() -> Node3D:
	var n := Kit2.group([Kit.orb(0.36, Kit.matte(Color("23263f"), 0.5))])
	var spike := Kit.matte(Color("e8c94e"), 0.4)
	for i in 14: # Spread evenly over the ball.
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var d := Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
		var p := Kit.shape(_cone(0.1, 0.24), spike)
		p.quaternion = Quaternion(Vector3.UP, d)
		p.position = d * 0.44
		n.add_child(p)
	for x: float in [-0.12, 0.12]:
		var eye := Kit.orb(0.08, Kit.glow(Color.WHITE, 0.7))
		eye.position = Vector3(x, 0.08, -0.31)
		n.add_child(eye)
	return n


static func star(color: Color, size := 0.4) -> Node3D:
	var n := Node3D.new()
	var m := Kit.glow(color, 1.8)
	for i in 5:
		var p := Kit.shape(_cone(0.42 * size, size, 4), m)
		p.scale.z = 0.4
		p.rotation.z = i * TAU / 5.0
		p.position = Vector3(-sin(p.rotation.z), cos(p.rotation.z), 0) * size * 0.6
		n.add_child(p)
	return n


## A long cut gem, like the ones on Flandre's wings.
static func gem(color: Color, size := 1.0) -> Node3D:
	var up := Kit.shape(_cone(0.13 * size, 0.42 * size, 6), Kit.glow(color, 1.9))
	var down := Kit.shape(_cone(0.13 * size, 0.24 * size, 6), Kit.glow(color.lightened(0.25), 1.9))
	up.rotation.x = -PI * 0.5
	up.position.z = -0.21 * size
	down.rotation.x = PI * 0.5
	down.position.z = 0.12 * size
	return Kit2.group([up, down])


static func heart(color: Color, size := 1.0) -> Node3D:
	var m := Kit.glow(color, 1.5)
	var n := Node3D.new()
	for x: float in [-1.0, 1.0]:
		var b := Kit.orb(0.16 * size, m)
		b.position = Vector3(x * 0.115, 0.08, 0) * size
		n.add_child(b)
	var tip := Kit.shape(_cone(0.245 * size, 0.38 * size, 16), m)
	tip.rotation.z = PI
	tip.scale.z = 0.62
	tip.position.y = -0.17 * size
	n.add_child(tip)
	return n


static func eye(color: Color) -> Node3D:
	var ball := Kit.orb(0.26, Kit.glow(color, 1.8, 0.85))
	var pupil := Kit.orb(0.12, Kit.glow(Color("16000a"), 0.0))
	pupil.position.z = 0.2
	return Kit2.group([ball, pupil])


static func plasma_grenade() -> Node3D:
	var core := Kit.orb(0.15, Kit.glow(Color("49b8ff"), 4.0))
	var shell := Kit.shape(Kit2.hoop(0.12, 0.18), Kit.matte(Color("3b3f66"), 0.4))
	return Kit2.group([core, shell])


static func energy_sword() -> Node3D:
	var m := Kit.glow(Color("7fd4ff"), 3.0, 0.85)
	var n := Kit2.group([Kit.bar(Vector3(0.26, 0.05, 0.08), Kit.matte(Color("44486a"), 0.4))])
	for x: float in [-1.0, 1.0]:
		var root := Kit.bar(Vector3(0.09, 0.025, 0.4), m)
		root.position = Vector3(x * 0.14, 0, 0.22)
		root.rotation.y = x * 0.16
		var tip := Kit.shape(_cone(0.06, 0.62, 4), m)
		tip.scale.z = 0.3
		tip.rotation.x = PI * 0.5
		tip.position = Vector3(x * 0.15, 0, 0.7)
		n.add_child(root)
		n.add_child(tip)
	return n


static func leek() -> Node3D:
	var white := Kit2.part(Kit2.tube(0.035, 0.04, 0.42), Kit.matte(Color("f3f5e4"), 0.6), Vector3(0, 0, 0.1), Vector3(90, 0, 0))
	var green := Kit2.part(Kit2.tube(0.04, 0.05, 0.3), Kit.matte(Color("6fb84a"), 0.6), Vector3(0, 0, 0.45), Vector3(90, 0, 0))
	var n := Kit2.group([white, green])
	for i in 4:
		var leaf := Kit.bar(Vector3(0.07, 0.012, 0.42), Kit.matte(Color("2f8a3a"), 0.6))
		leaf.position = Vector3((i - 1.5) * 0.05, 0.02 * (i % 2), 0.78)
		leaf.rotation = Vector3(-0.12 + 0.12 * (i % 2), (i - 1.5) * 0.22, 0)
		n.add_child(leaf)
	return n


static func microphone() -> Node3D:
	var stem := Kit2.part(Kit2.tube(0.03, 0.045, 0.32), Kit.matte(Color("1c1c20"), 0.4), Vector3(0, 0, 0.12), Vector3(90, 0, 0))
	var head := Kit2.part(Kit2.ball(0.085), Kit.matte(Color("9aa0a8"), 0.35), Vector3(0, 0, 0.32))
	return Kit2.group([stem, head])


## Lies flat.
static func pizza() -> Node3D:
	var n := Kit2.group([Kit.disc(0.42, 0.04, Kit.matte(Color("f2c14b"))), Kit.shape(Kit2.hoop(0.38, 0.48), Kit.matte(Color("b5722f")))])
	for i in 6:
		var p := Kit.disc(0.075, 0.03, Kit.matte(Color("b3261e")))
		p.position = Vector3(cos(i * 2.4) * (0.1 + 0.035 * i), 0.03, sin(i * 2.4) * (0.1 + 0.035 * i))
		n.add_child(p)
	return n


static func tortilla() -> Node3D:
	var n := Kit2.group([Kit.disc(0.46, 0.03, Kit.matte(Color("ecd9a6")))])
	for i in 7:
		var p := Kit.disc(0.05, 0.034, Kit.matte(Color("a9793f")))
		p.position = Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.06 + 0.05 * i)
		n.add_child(p)
	return n


static func tofu() -> Node3D:
	return Kit2.group([Kit.bar(Vector3(0.36, 0.26, 0.36), Kit.matte(Color("fbf6e6"), 0.5))])


static func boulder(r := 0.6) -> Node3D:
	var n := Node3D.new()
	for i in 5:
		var s := Kit2.ball(r * (1.0 if i == 0 else 0.6))
		s.radial_segments = 9
		s.rings = 5
		var p := Kit2.part(s, Kit.matte(Color("7d766c").darkened(0.06 * i)), Vector3(cos(i * 2.1), sin(i * 1.7), sin(i * 2.1)) * (0.0 if i == 0 else r * 0.5), Vector3(i * 40, i * 70, 0))
		n.add_child(p)
	return n


## A Stone Age car: two rollers, two logs, a hide roof.
static func footmobile() -> Node3D:
	var stone := Kit.matte(Color("9b958a"))
	var wood := Kit.matte(Color("7a4f2b"))
	var n := Node3D.new()
	for z: float in [-0.95, 0.95]:
		n.add_child(Kit2.part(Kit2.tube(0.36, 0.36, 1.5), stone, Vector3(0, 0.36, z), Vector3(0, 0, 90)))
	for x: float in [-0.72, 0.72]:
		n.add_child(Kit2.part(Kit2.tube(0.12, 0.12, 2.6, 10), wood, Vector3(x, 0.62, 0), Vector3(90, 0, 0)))
		for z: float in [-0.7, 0.7]:
			n.add_child(Kit2.part(Kit2.tube(0.05, 0.05, 1.5, 8), wood, Vector3(x, 1.4, z)))
	var roof := Kit.bar(Vector3(1.7, 0.08, 1.8), Kit.matte(Color("d8a24a")))
	roof.position.y = 2.15
	n.add_child(roof)
	return n


## The granite maul: a wooden shaft that comes out of the top, through a long grey block with its edges cut off. Struck with the
## ends of the block, which are along Y.
static func granite_maul() -> Node3D:
	var rock := Kit.matte(Color("96969a"))
	var wood := Kit.matte(Color("71613c"))
	var n := Kit2.group([Kit2.part(Kit2.tube(0.026, 0.03, 1.42, 6), wood, Vector3(0, 0, 0.27), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.045, 0.03, 0.08, 6), wood, Vector3(0, 0, -0.44), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.03, 0.05, 0.08, 6), wood, Vector3(0, 0, 1.0), Vector3(90, 0, 0))])
	for part: Array in [[-0.27, 0.15, -0.21, 0.2], [-0.21, 0.2, 0.21, 0.2], [0.21, 0.2, 0.27, 0.15]]: # [from, half width, to, half width]
		n.add_child(Kit2.part(Kit2.tube(part[1], part[3], part[2] - part[0], 4), rock, Vector3(0, (part[0] + part[2]) * 0.5, 0.83), Vector3(0, 45, 0)))
	return n



## The Armadyl godsword: a white hooked and barbed blade, a grey guard with raised wings, a blue grip and a fan of blue
## feathers under the hand. Blade along +Z, wings along Y, the hand at the origin.
static func godsword() -> Node3D:
	var white := Kit.glow(Color("f6f7fb"), 0.45)
	var grey := Kit.matte(Color("a4a6b2"), 0.45)
	var blue := Kit.matte(Color("5f93ee"), 0.5)
	var n := Node3D.new()
	# Half outlines in picture units: [from the middle, along the sword]. The other half is mirrored.
	n.add_child(_plate([[0, 495], [18, 425], [18, 250], [15, 230], [14, 212], [37, 206], [16, 178], [14, 170], [38, 150], [15, 138], [17, 65], [0, 65]], 14.0, white, true))
	n.add_child(_plate([[14, 256], [50, 262], [82, 242], [72, 200], [66, 236], [48, 248], [24, 240], [14, 226]], 7.0, white))
	n.add_child(_plate([[14, 62], [22, 62], [56, 58], [70, 70], [71, 78], [66, 82], [44, 84], [58, 100], [77, 84], [78, 60], [80, 58], [75, 44], [68, 50], [64, 42], [56, 48], [46, 42], [14, 44]], 10.0, grey))
	n.add_child(_rod(22, 68, 22, 42, grey))
	n.add_child(_rod(18, 42, 10, -43, blue))
	n.add_child(_rod(11, -43, 27, -62, grey))
	n.add_child(_rod(27, -62, 27, -70, grey))
	n.add_child(_plate([[0, -58], [24, -66], [0, -94]], 26.0, grey, true))
	n.add_child(_plate([[8, -66], [56, -64], [54, -70], [36, -76], [55, -86], [32, -84], [40, -106], [18, -92], [8, -84]], 9.0, blue))
	n.add_child(_plate([[1, -88], [12, -88], [38, -146], [26, -156], [8, -98]], 9.0, blue))
	n.add_child(_plate([[0, -86], [4, -98], [15, -160], [2, -163], [0, -163]], 11.0, blue, true))
	return n


## Metres per unit of the godsword's outline.
const _AGS := 0.0026


## A flat piece cut to half an outline and its mirror image. whole: the two halves meet in the middle, thicker there.
static func _plate(half: Array, thick: float, m: Material, whole := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var out := PackedVector2Array()
	for p: Array in half:
		out.append(Vector2(p[0], p[1]) * _AGS)
	var tris := Geometry2D.triangulate_polygon(out)
	var t := thick * 0.5 * _AGS
	for side: float in [1.0, -1.0]:
		var at := func(i: int, face: float) -> Vector3:
			var deep := t * (0.35 if whole and out[i].x > 0.001 else 1.0)
			return Vector3(deep * face, out[i].x * side, out[i].y)
		for face: float in [1.0, -1.0]:
			for k in range(0, tris.size(), 3):
				_tri(st, at.call(tris[k], face), at.call(tris[k + 1], face), at.call(tris[k + 2], face), Vector3(face, 0, 0))
		for i in out.size():
			var j := (i + 1) % out.size()
			var edge := out[j] - out[i]
			var away := Vector2(edge.y, -edge.x) * (-1.0 if Geometry2D.is_polygon_clockwise(out) else 1.0)
			var normal := Vector3(0, away.x * side, away.y)
			_tri(st, at.call(i, 1.0), at.call(j, 1.0), at.call(i, -1.0), normal)
			_tri(st, at.call(j, 1.0), at.call(j, -1.0), at.call(i, -1.0), normal)
	st.generate_normals()
	return Kit.shape(st.commit(), m)


## One triangle, wound so that it faces along `toward`.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	for p: Vector3 in ([a, b, c] if (c - a).cross(b - a).dot(toward) > 0.0 else [a, c, b]):
		st.add_vertex(p)


## A round piece between two places along the sword: [radius, place] twice.
static func _rod(r1: float, z1: float, r2: float, z2: float, m: Material) -> MeshInstance3D:
	return Kit2.part(Kit2.tube(r2 * _AGS, r1 * _AGS, absf(z1 - z2) * _AGS, 10), m, Vector3(0, 0, (z1 + z2) * 0.5 * _AGS), Vector3(90, 0, 0))



## A rune crossbow: grip at the origin, bolt along +Z, limbs level.
static func crossbow() -> Node3D:
	var rune := Kit.matte(Color("4aa3b5"), 0.4)
	var wood := Kit.matte(Color("6b4426"))
	var cord := Kit.matte(Color("e6e0cf"))
	var n := Kit2.group([Kit.bar(Vector3(0.04, 0.13, 0.05), wood)])
	var stock := Kit.bar(Vector3(0.055, 0.065, 0.62), wood)
	stock.position = Vector3(0, 0.075, 0.13)
	n.add_child(stock)
	var nose := Kit.bar(Vector3(0.075, 0.085, 0.07), rune)
	nose.position = Vector3(0, 0.08, 0.43)
	n.add_child(nose)
	var nut := Vector3(0, 0.115, 0.1)
	for x: float in [-1.0, 1.0]:
		var a := Vector3(x * 0.02, 0.09, 0.43)
		var b := Vector3(x * 0.2, 0.09, 0.4)
		var c := Vector3(x * 0.34, 0.09, 0.27)
		for part: Array in [[a, b, 0.05, rune], [b, c, 0.036, rune], [c, nut, 0.01, cord]]:
			var d: Vector3 = part[1] - part[0]
			var limb := Kit.bar(Vector3(part[2], part[2], d.length() + part[2] * 0.4), part[3])
			limb.transform = Transform3D(Basis.looking_at(d), (part[0] + part[1]) * 0.5)
			n.add_child(limb)
	var bolt := Kit2.group([Kit2.part(Kit2.tube(0.01, 0.01, 0.4, 6), cord, Vector3(0, 0.12, 0.3), Vector3(90, 0, 0)),
		Kit2.part(_cone(0.024, 0.07, 4), Kit.glow(Color("bfefff"), 1.2), Vector3(0, 0.12, 0.53), Vector3(90, 0, 0))])
	bolt.name = "Bolt"
	n.add_child(bolt)
	return n


## The ancient staff: orb at the foot, a grey shaft that is thick in its lower half, and an eight-sided wheel with a cross in
## it and four flared prongs. Along +Z with the hand at the origin; the wheel lies in the YZ plane.
static func ancient_staff() -> Node3D:
	var purple := Kit.glow(Color("4e0c60"), 0.3)
	var grey := Kit.matte(Color("7d7472"), 0.6)
	var u := 0.0027 # Metres per unit of the picture it was measured from.
	var hand := 215.0
	var n := Node3D.new()
	n.add_child(Kit2.part(Kit2.ball(18 * u), purple, Vector3(0, 0, -hand * u)))
	for part: Array in [[14, 6, 248, 17], [248, 17, 262, 8], [262, 8, 452, 6]]: # [from, radius, to, radius]
		n.add_child(Kit2.part(Kit2.tube(part[1] * u, part[3] * u, (part[2] - part[0]) * u, 8), grey, Vector3(0, 0, ((part[0] + part[2]) * 0.5 - hand) * u), Vector3(90, 0, 0)))
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position.z = (532 - hand) * u
	n.add_child(wheel)
	for i in 8:
		var a := Vector3(0, sin(i * TAU / 8), cos(i * TAU / 8))
		var b := Vector3(0, sin((i + 1) * TAU / 8), cos((i + 1) * TAU / 8))
		var rim := Kit.bar(Vector3(13, 13, 53) * u, purple)
		rim.transform = Transform3D(Basis.looking_at(b - a, Vector3.RIGHT), (a + b) * 0.5 * 62 * u)
		wheel.add_child(rim)
		var thorn := Kit2.tube(4 * u, 11 * u, 24 * u, 6) if i % 2 == 0 else Kit2.tube(13 * u, 4 * u, 58 * u, 4)
		var out := Kit2.part(thorn, purple, a * (72.0 if i % 2 == 0 else 29.0) * u)
		out.basis = Basis(Vector3.RIGHT, a, Vector3.RIGHT.cross(a))
		wheel.add_child(out)
	return n



## A handful of the pale diamonds that come down with Ice Barrage.
static func ice() -> Node3D:
	var n := Node3D.new()
	var m := Kit.glow(Color("a9c4d4"), 0.1, 0.85)
	for i in 12:
		var far := 0.35 + 0.9 * fmod(i * 0.618, 1.0)
		n.add_child(Kit2.group([Kit2.part(_cone(0.09, 0.26, 4), m, Vector3(0, 0.13, 0)), Kit2.part(_cone(0.09, 0.14, 4), m, Vector3(0, -0.07, 0), Vector3(180, 0, 0))]))
		(n.get_child(i) as Node3D).position = Vector3(cos(i * 2.4) * far, 0.3 + 2.4 * fmod(i * 0.382, 1.0), sin(i * 2.4) * far)
	return n


## The block somebody is frozen into: four rough-cut sides, a little wider here and narrower there. One metre wide and tall,
## standing on the origin.
static func ice_block() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for r: Array in [[0.0, 0.47], [0.3, 0.5], [0.42, 0.45], [0.55, 0.5], [0.72, 0.46], [0.94, 0.5], [1.0, 0.43]]: # [height, half width]
		var ring := []
		for i in 8: # Corners and the middles of the sides.
			var way := Vector3([1, 1, 1, 0, -1, -1, -1, 0][i], 0, [-1, 0, 1, 1, 1, 0, -1, -1][i])
			ring.append(way * (r[1] + 0.025 * sin(i * 2.3 + float(r[0]) * 11.0)) + Vector3.UP * r[0])
		rings.append(ring)
	for j in rings.size() - 1:
		for i in 8:
			var k := (i + 1) % 8
			for v: Vector3 in [rings[j][i], rings[j][k], rings[j + 1][k], rings[j][i], rings[j + 1][k], rings[j + 1][i]]:
				st.add_vertex(v)
	for i in 8:
		for v: Vector3 in [rings[-1][i], rings[-1][(i + 1) % 8], Vector3.UP]:
			st.add_vertex(v)
	st.set_smooth_group(-1)
	st.generate_normals()
	var m := Kit.glow(Color("dde8ee"), 0.12, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return Kit.shape(st.commit(), m)



static func tomahawk() -> Node3D:
	var n := Kit2.group([Kit2.part(Kit2.tube(0.022, 0.022, 0.5, 8), Kit.matte(Color("20221f")), Vector3.ZERO, Vector3(90, 0, 0))])
	var head := Kit.bar(Vector3(0.025, 0.26, 0.13), Kit.matte(Color("8d949b"), 0.3))
	head.position = Vector3(0, 0.06, -0.2)
	n.add_child(head)
	return n


static func bomb(size := 1.0) -> Node3D:
	var green := Kit.matte(Color("4b5a3a"), 0.5)
	var n := Kit2.group([Kit2.part(Kit2.tube(0.3, 0.3, 1.2), green), Kit2.part(Kit2.ball(0.3), Kit.matte(Color("e0b43a"), 0.5), Vector3(0, -0.6, 0))])
	for i in 4:
		n.add_child(Kit2.part(BoxMesh.new(), green, Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5)) * 0.3 + Vector3.UP * 0.7, Vector3(0, -i * 90.0, 0)))
		((n.get_child(-1) as MeshInstance3D).mesh as BoxMesh).size = Vector3(0.4, 0.4, 0.04)
	n.scale = Vector3.ONE * size
	return Kit2.group([n])


static func cigarette(size := 1.0) -> Node3D:
	var n := Kit2.group([
		Kit2.part(Kit2.tube(0.02, 0.02, 0.2, 10), Kit.matte(Color("f7f4ee")), Vector3(0, 0, -0.1), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.021, 0.021, 0.08, 10), Kit.matte(Color("d08a3e")), Vector3(0, 0, 0.04), Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.023), Kit.glow(Color("ff5a1f"), 6.0), Vector3(0, 0, -0.2))])
	n.scale = Vector3.ONE * size
	return Kit2.group([n])


## The Ibuki gourd, on its strap.
static func gourd() -> Node3D:
	var skin := Kit.matte(Color("9a5fb0"), 0.4)
	return Kit2.group([Kit2.part(Kit2.ball(0.17), skin, Vector3(0, -0.28, 0)), Kit2.part(Kit2.ball(0.115), skin, Vector3(0, -0.07, 0)),
		Kit2.part(Kit2.tube(0.03, 0.03, 0.08, 8), Kit.matte(Color("e9d9b0")), Vector3(0, 0.06, 0)), Kit.shape(Kit2.hoop(0.07, 0.09), Kit.matte(Color("d23b3b")))])


## Links along +Z with a weight at the end.
static func chain(links := 6) -> Node3D:
	var iron := Kit.matte(Color("8f939b"), 0.35)
	var n := Node3D.new()
	for i in links:
		n.add_child(Kit2.part(Kit2.hoop(0.035, 0.06), iron, Vector3(0, 0, 0.1 + i * 0.1), Vector3(0, 0, 90.0 * (i % 2))))
	n.add_child(Kit2.part(Kit2.ball(0.13), Kit.matte(Color("d9a441"), 0.4), Vector3(0, 0, 0.18 + links * 0.1)))
	return n


static func present() -> Node3D:
	var red := Kit.matte(Color("d8384a"), 0.5)
	var gold := Kit.glow(Color("ffd84a"), 0.6)
	var box := Kit.bar(Vector3(0.6, 0.5, 0.6), red)
	box.position.y = 0.25
	var a := Kit.bar(Vector3(0.62, 0.52, 0.1), gold)
	a.position.y = 0.25
	var b := Kit.bar(Vector3(0.1, 0.52, 0.62), gold)
	b.position.y = 0.25
	var bow := Kit.orb(0.1, gold)
	bow.position.y = 0.56
	return Kit2.group([box, a, b, bow])


static func cage_wall(size: Vector3) -> Node3D:
	var iron := Kit.matte(Color("5a6067"), 0.35)
	var n := Node3D.new()
	for y: float in [0.1, size.y * 0.5, size.y - 0.1]:
		var rail := Kit.bar(Vector3(size.x, 0.12, 0.14), iron)
		rail.position.y = y
		n.add_child(rail)
	var count := int(size.x / 0.3)
	for i in count + 1:
		n.add_child(Kit2.part(Kit2.tube(0.045, 0.045, size.y, 8), iron, Vector3(lerpf(-0.5, 0.5, i / float(count)) * size.x, size.y * 0.5, 0)))
	var board := Kit.bar(Vector3(size.x * 0.6, 0.72, 0.16), Kit.matte(Color("2f5a3a"), 0.7))
	board.position.y = size.y * 0.72
	n.add_child(board)
	for side: float in [-1.0, 1.0]:
		var words := text("PLEASE DO NOT\nTAP ON THE GLASS", Color("ffe9a8"), 0.62)
		for l: Label3D in words.find_children("*", "Label3D", true, false):
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.double_sided = false
		words.position = Vector3(0, size.y * 0.72, 0.1 * side)
		words.rotation.y = 0.0 if side > 0.0 else PI
		n.add_child(words)
	return n


## The skull that hangs over whoever casts Vengeance: a big round red cranium on a narrow face, black slanted eyes, and a loose
## jaw (node "Jaw", hinged at the ears). About 1.1 tall, looks along -Z, the teeth just above the origin. Every part shares one of
## three materials, kept in the meta "mats", so it can be faded.
static func vengeance_skull() -> Node3D:
	var red := Kit.glow(Color("b02c2a"), 0.08)
	var black := Kit.matte(Color("0c0606"))
	var bone := Kit.matte(Color("efe3b4"))
	for m: StandardMaterial3D in [red, black, bone]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	var n := Node3D.new()
	n.set_meta("mats", [red, black, bone])
	# Rings from the bottom up: [height, half width, front, back].
	n.add_child(Kit.shape(_loft([[0.45, 0.2, -0.05, 0.3], [0.5, 0.33, -0.34, 0.4], [0.62, 0.37, -0.39, 0.44], [0.8, 0.36, -0.36, 0.41], [0.95, 0.27, -0.24, 0.29], [1.03, 0.14, -0.11, 0.16]]), red))
	n.add_child(Kit.shape(_loft([[0.08, 0.12, -0.36, -0.14], [0.2, 0.15, -0.38, -0.1], [0.27, 0.24, -0.35, -0.04], [0.36, 0.29, -0.33, 0.0], [0.52, 0.3, -0.35, 0.0]]), red))
	for side: float in [1.0, -1.0]:
		var eye := Kit2.part(Kit2.ball(0.1), black, Vector3(0.135 * side, 0.41, -0.29), Vector3(0, -24 * side, 20 * side), false)
		eye.scale = Vector3(1.0, 0.52, 0.5)
		n.add_child(eye)
	n.add_child(Kit2.part(_cone(0.05, 0.09, 3), black, Vector3(0, 0.27, -0.335), Vector3(-10, 180, 0), false))
	for i in 6:
		var a := (i - 2.5) * 0.42
		n.add_child(Kit2.part(_cone(0.024, 0.07, 4), bone, Vector3(sin(a) * 0.105, 0.06, -0.24 - cos(a) * 0.1), Vector3(180, 0, 0), false))
	var jaw := Node3D.new()
	jaw.name = "Jaw"
	jaw.position = Vector3(0, 0.32, -0.02)
	n.add_child(jaw)
	var line := [Vector3(0.25, 0.04, 0.02), Vector3(0.21, -0.2, -0.03), Vector3(0.11, -0.33, -0.26), Vector3(-0.11, -0.33, -0.26), Vector3(-0.21, -0.2, -0.03), Vector3(-0.25, 0.04, 0.02)]
	for i in line.size() - 1:
		var way: Vector3 = line[i + 1] - line[i]
		var b := Kit.bar(Vector3(0.06, 0.09, way.length() + 0.05), red)
		b.transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.8 else Vector3.BACK), (line[i] + line[i + 1]) * 0.5)
		jaw.add_child(b)
	jaw.add_child(Kit2.part(_cone(0.1, 0.12, 5), red, Vector3(0, -0.4, -0.26), Vector3(180, 0, 0), false))
	for i in 6:
		var a := (i - 2.5) * 0.42
		jaw.add_child(Kit2.part(_cone(0.022, 0.07, 4), bone, Vector3(sin(a) * 0.12, -0.26, -0.15 - cos(a) * 0.11), Vector3.ZERO, false))
	return n


## A closed low-poly body through egg-shaped rings: [height, half width, front, back], from the bottom up.
static func _loft(rings: Array, sides := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var at := func(j: int, i: int) -> Vector3:
		var r: Array = rings[j]
		var a := TAU * i / sides
		return Vector3(sin(a) * r[1], r[0], (r[2] + r[3]) * 0.5 - cos(a) * (r[3] - r[2]) * 0.5)
	var low := Vector3(0, rings[0][0], (rings[0][2] + rings[0][3]) * 0.5)
	var top := Vector3(0, rings[-1][0], (rings[-1][2] + rings[-1][3]) * 0.5)
	for i in sides:
		for j in rings.size() - 1:
			for v: Vector3 in [at.call(j, i), at.call(j, i + 1), at.call(j + 1, i + 1), at.call(j, i), at.call(j + 1, i + 1), at.call(j + 1, i)]:
				st.add_vertex(v)
		for v: Vector3 in [low, at.call(0, i + 1), at.call(0, i), top, at.call(rings.size() - 1, i), at.call(rings.size() - 1, i + 1)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A long bolt-action sniper rifle: skeleton stock on two rails, big scope, box magazine, open carry handle under the barrel, folded
## bipod leg and a brake on the muzzle. Pistol grip at the origin, muzzle along +Z.
static func sniper_rifle() -> Node3D:
	var steel := Kit.matte(Color("262a33"), 0.5)
	var dark := Kit.matte(Color("14161b"), 0.65)
	var glass := Kit.glow(Color("5a86c8"), 0.5)
	var u := 0.00105 # Metres per unit of the side view it was measured from.
	var n := Node3D.new()
	var spot := func(x: float, y: float) -> Vector3: return Vector3(0, (350.0 - y) * u, (x - 310.0) * u)
	# [from x, to x, top y, bottom y, thickness, material]
	for b: Array in [[365, 640, 208, 292, 52, steel], [365, 615, 194, 208, 34, dark], [440, 582, 224, 246, 56, dark], [345, 470, 285, 334, 40, steel], [322, 366, 214, 300, 44, steel],
		[448, 578, 292, 408, 38, dark], [610, 650, 255, 350, 34, steel], [612, 822, 342, 358, 20, steel], [796, 862, 266, 300, 34, steel], [796, 806, 296, 346, 18, steel],
		[866, 900, 206, 300, 62, steel], [872, 892, 300, 455, 20, dark], [28, 58, 200, 356, 44, dark], [52, 160, 200, 296, 36, dark], [150, 255, 203, 226, 34, dark], [96, 122, 310, 436, 22, dark],
		[410, 440, 172, 200, 40, dark], [530, 560, 172, 200, 40, dark]]:
		n.add_child(Kit2.part(Kit.bar(Vector3(b[4], b[3] - b[2], b[1] - b[0]) * u, b[5]).mesh, b[5], spot.call((b[0] + b[1]) * 0.5, (b[2] + b[3]) * 0.5)))
	# Round parts along the barrel: [from x, radius, to x, radius, y, material]
	for r: Array in [[640, 27, 1062, 29, 240, steel], [1062, 16, 1450, 13, 238, dark], [1450, 19, 1530, 19, 237, dark], [256, 30, 350, 27, 155, dark], [350, 19, 560, 19, 153, dark], [560, 19, 660, 34, 155, dark], [660, 34, 816, 37, 157, dark]]:
		n.add_child(Kit2.part(Kit2.tube(r[1] * u, r[3] * u, (r[2] - r[0]) * u, 12), r[5], spot.call((r[0] + r[2]) * 0.5, r[4]), Vector3(90, 0, 0)))
	for x: float in [255.0, 817.0]:
		n.add_child(Kit2.part(Kit2.tube(27 * u, 27 * u, 3 * u, 12), glass, spot.call(x, 156), Vector3(90, 0, 0)))
	n.add_child(Kit2.part(Kit2.tube(20 * u, 20 * u, 52 * u, 10), dark, spot.call(483, 126)))
	n.add_child(Kit2.part(Kit2.tube(17 * u, 17 * u, 44 * u, 10), dark, spot.call(478, 152) + Vector3(-26 * u, 0, 0), Vector3(0, 0, 90)))
	for side: float in [-1.0, 1.0]: # The rails the stock slides on.
		n.add_child(Kit2.part(Kit2.tube(6 * u, 6 * u, 210 * u, 6), steel, spot.call(240, 290) + Vector3(13 * u * side, 0, 0), Vector3(90, 0, 0)))
	for i in 5: # Holes in the handle, and slots in the brake.
		n.add_child(Kit2.part(Kit2.tube(7 * u, 7 * u, 22 * u, 8), dark, spot.call(664 + i * 28, 346), Vector3(0, 0, 90)))
	for i in 3:
		n.add_child(Kit2.part(Kit.bar(Vector3(40, 10, 9) * u, steel).mesh, steel, spot.call(1468 + i * 20, 237)))
	var brace := Kit2.part(Kit.bar(Vector3(18, 12, 70) * u, steel).mesh, steel, spot.call(842, 328), Vector3(-48, 0, 0))
	n.add_child(brace)
	n.add_child(Kit2.part(Kit2.ball(20 * u), dark, spot.call(882, 470)))
	n.add_child(Kit2.part(Kit.bar(Vector3(36, 110, 50) * u, dark).mesh, dark, spot.call(305, 360), Vector3(14, 0, 0)))
	n.add_child(Kit2.part(Kit2.tube(6 * u, 6 * u, 70 * u, 6), steel, spot.call(318, 284) + Vector3(-42 * u, 0, 0), Vector3(0, 0, 60)))
	n.add_child(Kit2.part(Kit2.ball(13 * u), dark, spot.call(312, 304) + Vector3(-72 * u, 0, 0)))
	return n
