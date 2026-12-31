extends RefCounted
## Steve's things, all designed for this game: a crystal blade, a round shield, building blocks, a drumstick, and the Rooster Raider
## (an imp in a cooking pot on a fat teal rooster). Held things point along +Z, creatures look along -Z.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const VIOLET := Color("9a6bff")
const BRASS := Color("c79a3f")
const BLOCK := 1.2 ## Metres along each edge.
const STUFF := [["Planks", "Planks040", Color("d9a765")], ["Dirt", "Ground103", Color("a97c55")], ["Cobbles", "PavingStones151", Color("a9adb2")], ["Stone", "Rock063", Color("9aa1aa")]]


static func _iron(c: Color, rough := 0.35) -> StandardMaterial3D:
	var m := Kit.matte(c, rough)
	m.metallic = 0.85
	return m


static func _oval(size: Vector3, m: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := Kit2.part(Kit2.ball(0.5), m, at, turn)
	b.scale = size
	return b


static func sword() -> Node3D:
	var gem := Kit.matte(VIOLET, 0.12)
	gem.emission_enabled = true
	gem.emission = VIOLET
	gem.emission_energy_multiplier = 0.35
	var blade := Kit2.part(Kit2.tube(0.075, 0.055, 0.72, 6), gem, Vector3(0, 0, 0.5), Vector3(90, 0, 0))
	var tip := Kit2.part(Kit2.tube(0.055, 0.0, 0.2, 6), gem, Vector3(0, 0, 0.96), Vector3(90, 0, 0))
	for p: Node3D in [blade, tip]:
		p.scale = Vector3(0.42, 1, 1)
	var n := Kit2.group([blade, tip, Kit2.part(Kit2.tube(0.022, 0.022, 0.24, 10), Kit.matte(Color("3c2a4d"), 0.8), Vector3.ZERO, Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.038), _iron(BRASS), Vector3(0, 0, -0.13))])
	for s: float in [-1.0, 1.0]: # A guard like two horns.
		n.add_child(Kit2.part(Kit2.tube(0.026, 0.01, 0.17, 8), _iron(BRASS), Vector3(0, 0.075 * s, 0.155), Vector3(52 if s > 0.0 else 128, 0, 0)))
	n.set_meta("gem", gem)
	return n


## Its middle is where the hand holds it, and it faces +X.
static func shield() -> Node3D:
	var n := Node3D.new()
	var steel := _iron(Color("5d6b82"), 0.42)
	n.add_child(Kit2.part(Kit2.tube(0.46, 0.43, 0.045, 40), steel, Vector3.ZERO, Vector3(0, 0, -90)))
	n.add_child(Kit2.part(Kit2.hoop(0.41, 0.48), _iron(BRASS), Vector3.ZERO, Vector3(0, 0, 90)))
	var boss := _oval(Vector3(0.16, 0.3, 0.3), _iron(BRASS), Vector3(0.03, 0, 0))
	n.add_child(boss)
	for i in 8:
		var a := TAU * i / 8.0
		n.add_child(Kit2.part(Kit2.ball(0.022), _iron(BRASS), Vector3(0.03, cos(a) * 0.34, sin(a) * 0.34)))
	return n


static func block(kind: int) -> Node3D:
	var made: Array = STUFF[kind % STUFF.size()]
	var m := Kit2.stuff(made[1], made[2], 1.2)
	var n := Node3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * (BLOCK - 0.05)
	n.add_child(Kit2.part(b, m, Vector3.UP * BLOCK * 0.5))
	var edge := Kit.matte((made[2] as Color).darkened(0.55), 0.8)
	for i in 4: # Dark battens along the edges hold it together.
		var a := PI * 0.5 * i + PI * 0.25
		var bar := BoxMesh.new()
		bar.size = Vector3(0.09, BLOCK, 0.09)
		n.add_child(Kit2.part(bar, edge, Vector3(sin(a), 0, cos(a)) * (BLOCK - 0.08) * 0.7071 + Vector3.UP * BLOCK * 0.5))
	return n


static func drumstick() -> Node3D:
	var crust := Kit.matte(Color("c1521d"), 0.5)
	crust.emission_enabled = true
	crust.emission = Color("ff5a14")
	crust.emission_energy_multiplier = 0.5
	return Kit2.group([_oval(Vector3(0.2, 0.2, 0.27), crust, Vector3(0, 0, 0.16)), Kit2.part(Kit2.tube(0.02, 0.026, 0.18, 8), Kit.matte(Color("f3ead6"), 0.7), Vector3(0, 0, -0.03), Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.036), Kit.matte(Color("f3ead6"), 0.7), Vector3(0, 0.02, -0.12)), Kit2.part(Kit2.ball(0.036), Kit.matte(Color("f3ead6"), 0.7), Vector3(0, -0.02, -0.12))])


static func rooster() -> Node3D:
	var n := Node3D.new()
	var teal := Kit.matte(Color("2f9a92"), 0.85)
	var dark := Kit.matte(Color("1d4f63"), 0.85)
	var cream := Kit.matte(Color("f0dfb4"), 0.85)
	var horn := Kit.matte(Color("f0a428"), 0.5)
	var red := Kit.matte(Color("d6335c"), 0.6)
	n.add_child(_oval(Vector3(0.78, 0.72, 0.95), teal, Vector3(0, 0.66, 0)))
	n.add_child(_oval(Vector3(0.58, 0.54, 0.5), cream, Vector3(0, 0.6, -0.27)))
	n.add_child(_oval(Vector3(0.34, 0.6, 0.36), teal, Vector3(0, 1.02, -0.4), Vector3(-14, 0, 0)))
	n.add_child(_oval(Vector3(0.36, 0.34, 0.36), teal, Vector3(0, 1.3, -0.48)))
	n.add_child(Kit2.part(Kit2.tube(0.08, 0.0, 0.24, 8), horn, Vector3(0, 1.27, -0.74), Vector3(-90, 0, 0)))
	n.add_child(_oval(Vector3(0.07, 0.18, 0.09), red, Vector3(0, 1.12, -0.67)))
	for i in 3:
		n.add_child(_oval(Vector3(0.07, 0.24 - 0.04 * i, 0.15), red, Vector3(0, 1.49 - 0.03 * i, -0.56 + 0.12 * i), Vector3(-16 + 22 * i, 0, 0)))
	for i in 5:
		n.add_child(_oval(Vector3(0.1, 0.72, 0.2), [dark, horn, red, horn, dark][i], Vector3(0.09 * (i - 2), 0.98, 0.52), Vector3(38, 0, -13 * (i - 2))))
	for s: float in [-1.0, 1.0]:
		n.add_child(_oval(Vector3(0.14, 0.4, 0.62), dark, Vector3(0.38 * s, 0.7, 0.05), Vector3(14, 0, 8 * s)))
		n.add_child(_oval(Vector3(0.1, 0.12, 0.1), Kit.matte(Color.WHITE, 0.3), Vector3(0.14 * s, 1.35, -0.58)))
		n.add_child(_oval(Vector3(0.05, 0.06, 0.05), Kit.matte(Color("15101a"), 0.2), Vector3(0.165 * s, 1.35, -0.63)))
		var leg := Node3D.new()
		leg.name = "leg_%s" % ("r" if s > 0.0 else "l")
		leg.position = Vector3(0.18 * s, 0.42, 0)
		leg.add_child(Kit2.part(Kit2.tube(0.03, 0.04, 0.42, 8), horn, Vector3(0, -0.2, 0)))
		for k in 3:
			leg.add_child(Kit2.part(Kit2.tube(0.026, 0.01, 0.2, 6), horn, Vector3(0.06 * (k - 1), -0.4, -0.08), Vector3(-90, -26 * (k - 1), 0)))
		n.add_child(leg)
	return n


static func imp() -> Node3D:
	var n := Node3D.new()
	var skin := Kit.matte(Color("f07f35"), 0.7)
	var vest := Kit.matte(Color("5b3a7a"), 0.9)
	var dark := Kit.matte(Color("1b1420"), 0.3)
	n.add_child(_oval(Vector3(0.34, 0.42, 0.28), vest, Vector3(0, 0.42, 0)))
	n.add_child(_oval(Vector3(0.44, 0.38, 0.4), skin, Vector3(0, 0.78, -0.03)))
	n.add_child(Kit2.part(Kit2.tube(0.25, 0.23, 0.2, 24), _iron(Color("767c86"), 0.4), Vector3(0, 0.95, 0)))
	n.add_child(Kit2.part(Kit2.hoop(0.235, 0.27), _iron(Color("767c86"), 0.4), Vector3(0, 0.86, 0)))
	n.add_child(Kit2.part(Kit2.tube(0.02, 0.026, 0.3, 8), dark, Vector3(0.36, 0.96, 0.1), Vector3(0, 20, 90)))
	n.add_child(_oval(Vector3(0.24, 0.07, 0.05), dark, Vector3(0, 0.69, -0.21)))
	for s: float in [-1.0, 1.0]:
		n.add_child(_oval(Vector3(0.11, 0.12, 0.06), Kit2.light_mat(Color("fff08a"), 1.2, 1.0), Vector3(0.09 * s, 0.81, -0.2)))
		n.add_child(_oval(Vector3(0.03, 0.09, 0.03), dark, Vector3(0.085 * s, 0.81, -0.235)))
		n.add_child(Kit2.part(Kit2.tube(0.05, 0.0, 0.24, 6), skin, Vector3(0.29 * s, 0.8, 0), Vector3(0, 0, -72 * s)))
		n.add_child(Kit2.part(Kit2.tube(0.0, 0.016, 0.07, 5), Kit.matte(Color.WHITE, 0.4), Vector3(0.05 * s, 0.66, -0.235)))
		var arm := Node3D.new()
		arm.name = "arm_%s" % ("r" if s > 0.0 else "l")
		arm.position = Vector3(0.17 * s, 0.54, 0)
		arm.add_child(_oval(Vector3(0.1, 0.1, 0.36), skin, Vector3(0, 0, -0.16)))
		arm.add_child(_oval(Vector3(0.13, 0.12, 0.13), skin, Vector3(0, 0, -0.34)))
		n.add_child(arm)
		var leg := Node3D.new()
		leg.name = "leg_%s" % ("r" if s > 0.0 else "l")
		leg.position = Vector3(0.09 * s, 0.27, 0)
		leg.add_child(_oval(Vector3(0.12, 0.3, 0.13), skin, Vector3(0, -0.12, 0)))
		leg.add_child(_oval(Vector3(0.14, 0.08, 0.2), dark, Vector3(0, -0.24, -0.03)))
		n.add_child(leg)
	return n
