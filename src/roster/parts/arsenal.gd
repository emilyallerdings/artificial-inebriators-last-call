extends RefCounted
## What the 360 noscoper carries and calls in, put together from plain shapes. Held guns: muzzle along +Z, pistol grip at the origin (see
## long_gun.gd). Everything that stands or flies by itself: front along -Z, like people.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const SCORPION_TIP := Vector3(0, 0.062, 0.235)
const M16_TIP := Vector3(0, 0.062, 0.68)
const TUBE_TIP := Vector3(0, 0.005, 0.5)
const WONDER_TIP := Vector3(0, 0.057, 0.92)


static func _box(n: Node3D, at: Vector3, size: Vector3, m: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var p := Kit2.part(b, m, at, turn)
	n.add_child(p)
	return p


## A round bar along Z: r at its back end, r2 at its front (+Z) end.
static func _rod(n: Node3D, at: Vector3, r: float, r2: float, long: float, m: Material, sides := 14, turn := Vector3.ZERO) -> MeshInstance3D:
	var p := Kit2.part(Kit2.tube(r, r2, long, sides), m, at, Vector3(90, 0, 0) + turn)
	n.add_child(p)
	return p


# --- In his hands ----------------------------------------------------------------------------------------------------

## A little machine pistol: wooden grip, curved magazine ahead of the trigger, wire stock folded over the top.
static func scorpion() -> Node3D:
	var n := Node3D.new()
	var steel := Kit.matte(Color("23262c"), 0.45)
	var dark := Kit.matte(Color("111317"), 0.6)
	var wood := Kit.matte(Color("6b3d20"), 0.6)
	_box(n, Vector3(0, 0.055, 0.035), Vector3(0.036, 0.05, 0.2), steel)
	_box(n, Vector3(0, 0.082, 0.03), Vector3(0.03, 0.014, 0.19), dark)
	_box(n, Vector3(0, 0.026, 0.055), Vector3(0.03, 0.026, 0.11), steel)
	_rod(n, Vector3(0, 0.062, 0.18), 0.0125, 0.0125, 0.1, dark)
	_rod(n, SCORPION_TIP - Vector3(0, 0, 0.012), 0.016, 0.016, 0.024, steel)
	_box(n, Vector3(0, -0.03, -0.022), Vector3(0.034, 0.1, 0.046), wood, Vector3(16, 0, 0))
	for i in 5: # The magazine bends forward on its way down.
		_box(n, Vector3(0, 0.0 - 0.027 * i, 0.09 + 0.0035 * i * i), Vector3(0.024, 0.032, 0.04), dark, Vector3(-4.0 * i, 0, 0))
	_box(n, Vector3(0, -0.012, 0.035), Vector3(0.008, 0.006, 0.055), steel)
	_box(n, Vector3(0, 0.003, 0.03), Vector3(0.006, 0.028, 0.007), dark, Vector3(-14, 0, 0))
	for x: float in [-0.017, 0.017]:
		_rod(n, Vector3(x, 0.1, 0.045), 0.0035, 0.0035, 0.23, steel, 6)
		_box(n, Vector3(x, 0.082, -0.068), Vector3(0.006, 0.04, 0.01), steel)
		_rod(n, Vector3(x * 1.25, 0.07, 0.0), 0.007, 0.007, 0.012, steel, 8, Vector3(0, 0, 90))
	_box(n, Vector3(0, 0.1, 0.16), Vector3(0.04, 0.012, 0.012), steel)
	_box(n, Vector3(0, 0.095, 0.115), Vector3(0.007, 0.02, 0.007), dark)
	return n


## A black rifle with a carry handle, and the grenade launcher under its barrel.
static func m16() -> Node3D:
	var n := Node3D.new()
	var black := Kit.matte(Color("1a1c20"), 0.65)
	var steel := Kit.matte(Color("30343a"), 0.45)
	var poly := Kit.matte(Color("22241f"), 0.8)
	_box(n, Vector3(0, 0.055, 0.06), Vector3(0.042, 0.07, 0.24), steel)
	_box(n, Vector3(0, 0.022, 0.05), Vector3(0.036, 0.035, 0.2), black)
	_box(n, Vector3(0, -0.045, -0.018), Vector3(0.032, 0.105, 0.045), poly, Vector3(18, 0, 0))
	_box(n, Vector3(0, -0.07, 0.112), Vector3(0.026, 0.17, 0.062), black, Vector3(-7, 0, 0))
	_box(n, Vector3(0, -0.012, 0.045), Vector3(0.012, 0.006, 0.075), black)
	_box(n, Vector3(0, 0.05, -0.235), Vector3(0.042, 0.075, 0.09), poly)
	_box(n, Vector3(0, 0.034, -0.31), Vector3(0.04, 0.118, 0.13), poly, Vector3(3, 0, 0))
	_rod(n, Vector3(0, 0.062, -0.13), 0.019, 0.019, 0.16, black)
	for z: float in [-0.02, 0.15]: # The carry handle.
		_box(n, Vector3(0, 0.108, z), Vector3(0.018, 0.045, 0.026), black, Vector3(-18 if z < 0.0 else 18, 0, 0))
	_box(n, Vector3(0, 0.134, 0.065), Vector3(0.02, 0.014, 0.2), black)
	_box(n, Vector3(0, 0.15, -0.02), Vector3(0.028, 0.022, 0.02), steel)
	_rod(n, Vector3(0, 0.068, 0.3), 0.03, 0.026, 0.26, poly, 16)
	for i in 8:
		_rod(n, Vector3(0, 0.068, 0.2 + i * 0.028), 0.0315, 0.0305, 0.008, black, 16)
	_rod(n, Vector3(0, 0.062, 0.55), 0.0095, 0.0095, 0.26, steel, 10)
	_rod(n, M16_TIP - Vector3(0, 0, 0.02), 0.0135, 0.0135, 0.05, black, 10)
	_box(n, Vector3(0, 0.098, 0.455), Vector3(0.012, 0.075, 0.022), black, Vector3(-14, 0, 0))
	_box(n, Vector3(0, 0.128, 0.448), Vector3(0.022, 0.014, 0.016), black)
	# The launcher.
	_rod(n, Vector3(0, 0.005, 0.37), 0.027, 0.027, 0.26, steel, 18)
	_rod(n, Vector3(0, 0.005, 0.499), 0.022, 0.022, 0.004, Kit.matte(Color("060607"), 1.0), 18)
	for i in 6:
		_rod(n, Vector3(0, 0.005, 0.29 + i * 0.022), 0.0305, 0.0305, 0.01, poly, 18)
	_box(n, Vector3(0, 0.014, 0.21), Vector3(0.036, 0.046, 0.075), black)
	_box(n, Vector3(0, -0.03, 0.2), Vector3(0.008, 0.045, 0.01), black, Vector3(-20, 0, 0))
	_box(n, Vector3(0.026, 0.12, 0.33), Vector3(0.004, 0.06, 0.03), steel)
	return n


## The owner's own file (tools/import/wunderwaffe.py).
static func wonder() -> Node3D:
	return Kit.model("wunderwaffe")


## The tablet or remote control he holds while something flies or drives for him.
static func remote() -> Node3D:
	var n := Node3D.new()
	var black := Kit.matte(Color("191b1f"), 0.6)
	_box(n, Vector3(0, 0, 0.03), Vector3(0.16, 0.025, 0.11), black)
	_box(n, Vector3(0, 0.014, 0.03), Vector3(0.11, 0.004, 0.075), Kit.glow(Color("9fe8b0"), 1.4))
	_box(n, Vector3(0.07, 0.07, 0.06), Vector3(0.005, 0.14, 0.005), black)
	return n


# --- Out of the crate -------------------------------------------------------------------------------------------------

static func crate() -> Node3D:
	var n := Node3D.new()
	var green := Kit.matte(Color("55603a"), 0.85)
	var strap := Kit.matte(Color("1d1f1a"), 0.8)
	_box(n, Vector3(0, 0.45, 0), Vector3(1.1, 0.86, 1.1), green)
	for x: float in [-0.3, 0.3]:
		_box(n, Vector3(x, 0.45, 0), Vector3(0.09, 0.89, 1.13), strap)
	for y: float in [0.04, 0.86]:
		_box(n, Vector3(0, y, 0), Vector3(1.16, 0.08, 1.16), Kit.matte(Color("454f30"), 0.85))
	return n


## Three legs, a motor and six barrels. "Head" turns, "Barrels" spin; `mat` paints all of it, for the one that shows where it will stand.
static func sentry(mat: Material = null) -> Node3D:
	var n := Node3D.new()
	var tan_ := mat if mat else Kit.matte(Color("8c8464"), 0.6)
	var dark := mat if mat else Kit.matte(Color("24262a"), 0.5)
	var steel := mat if mat else Kit.matte(Color("555b61"), 0.4)
	for i in 3:
		var a := TAU * i / 3.0 + PI
		var foot := Vector3(sin(a) * 0.62, 0.03, cos(a) * 0.62)
		var leg := Kit2.part(Kit2.tube(0.028, 0.036, 1.0, 10), tan_, Vector3.ZERO)
		n.add_child(leg)
		var top := Vector3(sin(a) * 0.07, 0.62, cos(a) * 0.07)
		leg.transform = Transform3D(Basis(Quaternion(Vector3.UP, (top - foot).normalized())).scaled_local(Vector3(1, top.distance_to(foot), 1)), (top + foot) * 0.5)
		n.add_child(Kit2.part(Kit2.tube(0.08, 0.06, 0.04, 14), dark, foot))
		_box(n, foot.lerp(top, 0.45), Vector3(0.07, 0.07, 0.07), dark, Vector3(0, rad_to_deg(a), 0))
	n.add_child(Kit2.part(Kit2.tube(0.09, 0.09, 0.16, 18), dark, Vector3(0, 0.66, 0)))
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = 0.92
	n.add_child(head)
	for x: float in [-0.17, 0.17]:
		_box(head, Vector3(x, -0.06, 0.02), Vector3(0.035, 0.3, 0.16), tan_)
	_box(head, Vector3(0, -0.19, 0.02), Vector3(0.37, 0.04, 0.18), tan_)
	_box(head, Vector3(0, 0.02, 0.1), Vector3(0.27, 0.23, 0.46), tan_)
	_box(head, Vector3(0, 0.02, -0.16), Vector3(0.21, 0.19, 0.1), dark)
	_box(head, Vector3(-0.27, -0.03, 0.13), Vector3(0.17, 0.27, 0.32), mat if mat else Kit.matte(Color("4b5236"), 0.7))
	_box(head, Vector3(-0.17, 0.1, 0.02), Vector3(0.09, 0.05, 0.1), steel)
	_box(head, Vector3(0.09, 0.2, -0.02), Vector3(0.1, 0.12, 0.2), dark)
	_rod(head, Vector3(0.09, 0.2, -0.125), 0.036, 0.036, 0.03, mat if mat else Kit.glow(Color("ff3524"), 2.4), 14)
	head.add_child(Kit2.part(Kit2.tube(0.005, 0.004, 0.45, 6), dark, Vector3(-0.1, 0.35, 0.27)))
	var drum := Node3D.new()
	drum.name = "Barrels"
	drum.position = Vector3(0, 0.02, -0.2)
	head.add_child(drum)
	for i in 6:
		var a := TAU * i / 6.0
		_rod(drum, Vector3(cos(a) * 0.055, sin(a) * 0.055, -0.3), 0.017, 0.017, 0.6, steel, 8)
	for z: float in [-0.12, -0.34, -0.57]:
		_rod(drum, Vector3(0, 0, z), 0.085, 0.085, 0.03, dark, 18)
	return n


## A gunship: two seats one behind the other, stub wings with rockets, a cannon under the chin. "Rotor", "TailRotor" and "Chin" move.
static func gunship() -> Node3D:
	var n := Node3D.new()
	var green := Kit.matte(Color("3a4030"), 0.7)
	var dark := Kit.matte(Color("1c1f1c"), 0.6)
	var glass := Kit.matte(Color("202c33"), 0.15)
	_box(n, Vector3(0, 0, -0.4), Vector3(1.35, 1.6, 5.4), green)
	_box(n, Vector3(0, -0.25, -3.7), Vector3(1.1, 1.05, 1.6), green, Vector3(5, 0, 0))
	_rod(n, Vector3(0, -0.4, -4.75), 0.42, 0.3, 0.7, dark, 14, Vector3(180, 0, 0))
	_box(n, Vector3(0, 0.5, -3.2), Vector3(0.98, 0.75, 1.5), glass, Vector3(13, 0, 0))
	_box(n, Vector3(0, 0.95, -1.9), Vector3(1.0, 0.75, 1.5), glass, Vector3(9, 0, 0))
	for z: float in [-3.9, -2.55, -1.2]:
		_box(n, Vector3(0, 0.62 + (z + 3.9) * 0.17, z), Vector3(1.06, 0.72, 0.09), green)
	for x: float in [-1.0, 1.0]:
		_rod(n, Vector3(x * 0.98, 0.72, 0.5), 0.46, 0.4, 2.5, green, 16)
		_rod(n, Vector3(x * 0.98, 0.72, -0.76), 0.33, 0.33, 0.06, dark, 16)
		_box(n, Vector3(x * 1.85, -0.1, -0.4), Vector3(2.4, 0.16, 1.05), green, Vector3(0, 0, -4 * x))
		_rod(n, Vector3(x * 1.75, -0.62, -0.5), 0.33, 0.33, 1.7, dark, 14)
		_rod(n, Vector3(x * 1.75, -0.62, -1.36), 0.28, 0.28, 0.04, Kit.matte(Color("0b0c0b"), 1.0), 14)
		for i in 4: # Missiles in two rows.
			_rod(n, Vector3(x * (2.62 + 0.3 * (i % 2)), -0.42 - 0.3 * (i / 2), -0.5), 0.1, 0.1, 1.7, dark, 8)
		_box(n, Vector3(x * 0.95, -1.0, -2.2), Vector3(0.14, 1.0, 0.18), dark, Vector3(0, 0, 18 * x))
		n.add_child(Kit2.part(Kit2.tube(0.36, 0.36, 0.24, 16), dark, Vector3(x * 1.12, -1.45, -2.2), Vector3(0, 0, 90)))
		_box(n, Vector3(x * 0.95, 0.35, 6.5), Vector3(1.7, 0.09, 0.62), green)
	_rod(n, Vector3(0, 0.25, 4.6), 0.3, 0.62, 5.2, green, 12, Vector3(180, 0, 0))
	_box(n, Vector3(0, 1.3, 7.1), Vector3(0.16, 2.3, 0.95), green, Vector3(26, 0, 0))
	n.add_child(Kit2.part(Kit2.tube(0.16, 0.13, 1.0, 12), dark, Vector3(0, 1.4, -0.2)))
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 1.95, -0.2)
	n.add_child(rotor)
	rotor.add_child(Kit2.part(Kit2.tube(0.36, 0.3, 0.22, 14), dark))
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.y = i * PI * 0.5
		rotor.add_child(arm)
		_box(arm, Vector3(3.75, 0.02, 0), Vector3(7.0, 0.05, 0.48), dark, Vector3(4, 0, -1.2))
	rotor.add_child(Kit2.part(Kit2.tube(7.2, 7.2, 0.01, 48), Kit2.light_mat(Color("8a9088"), 0.35, 0.10), Vector3(0, 0.05, 0), Vector3.ZERO, false))
	var tail := Node3D.new()
	tail.name = "TailRotor"
	tail.position = Vector3(0.22, 1.95, 7.35)
	n.add_child(tail)
	for i in 2:
		_box(tail, Vector3.ZERO, Vector3(0.05, 2.5, 0.2), dark, Vector3(i * 90, 0, 0))
	var chin := Node3D.new()
	chin.name = "Chin"
	chin.position = Vector3(0, -0.95, -2.9)
	n.add_child(chin)
	chin.add_child(Kit2.part(Kit2.ball(0.26), dark))
	_rod(chin, Vector3(0, -0.08, -0.95), 0.06, 0.06, 1.7, dark, 10)
	return n


## A little car with too much on its back. Four "Wheel"s, and an aerial with a light on it.
static func rc_car() -> Node3D:
	var n := Node3D.new()
	var body := Kit.matte(Color("7d1f16"), 0.4)
	var dark := Kit.matte(Color("15171a"), 0.7)
	var clay := Kit.matte(Color("d6cfae"), 0.8)
	_box(n, Vector3(0, 0.13, 0), Vector3(0.24, 0.05, 0.52), dark)
	_box(n, Vector3(0, 0.185, -0.17), Vector3(0.25, 0.07, 0.2), body, Vector3(-9, 0, 0))
	_box(n, Vector3(0, 0.215, 0.03), Vector3(0.24, 0.13, 0.2), body)
	_box(n, Vector3(0, 0.245, -0.068), Vector3(0.2, 0.07, 0.03), Kit.matte(Color("26343c"), 0.2), Vector3(-28, 0, 0))
	_box(n, Vector3(0, 0.19, 0.2), Vector3(0.25, 0.08, 0.16), body)
	for x: float in [-0.06, 0.0, 0.06]: # What it is all about.
		_box(n, Vector3(x, 0.265, 0.19), Vector3(0.052, 0.07, 0.15), clay)
	_box(n, Vector3(0, 0.265, 0.19), Vector3(0.19, 0.075, 0.025), dark)
	_box(n, Vector3(0, 0.31, 0.19), Vector3(0.05, 0.02, 0.05), Kit.glow(Color("ff2a1a"), 3.0))
	for x: float in [-0.08, 0.08]:
		_box(n, Vector3(x, 0.19, -0.272), Vector3(0.05, 0.032, 0.012), Kit.glow(Color("fff2c8"), 2.4))
	for i in 4:
		var w := Node3D.new()
		w.name = "Wheel%d" % i
		w.position = Vector3(0.165 if i % 2 else -0.165, 0.09, -0.17 if i < 2 else 0.18)
		n.add_child(w)
		w.add_child(Kit2.part(Kit2.tube(0.09, 0.09, 0.075, 18), dark, Vector3.ZERO, Vector3(0, 0, 90)))
		w.add_child(Kit2.part(Kit2.tube(0.045, 0.045, 0.08, 8), Kit.matte(Color("b9bdc2"), 0.35), Vector3.ZERO, Vector3(0, 0, 90)))
	n.add_child(Kit2.part(Kit2.tube(0.004, 0.003, 0.42, 6), dark, Vector3(0.09, 0.47, 0.08)))
	n.add_child(Kit2.part(Kit2.ball(0.014), Kit.glow(Color("ff4a2a"), 3.0), Vector3(0.09, 0.69, 0.08), Vector3.ZERO, false))
	return n


static func missile(size := 1.0) -> Node3D:
	var n := Node3D.new()
	var grey := Kit.matte(Color("9aa09a"), 0.5)
	var dark := Kit.matte(Color("2a2d2b"), 0.6)
	_rod(n, Vector3(0, 0, 0), 0.16, 0.16, 2.2, grey, 18)
	_rod(n, Vector3(0, 0, -1.3), 0.16, 0.02, 0.42, dark, 18, Vector3(180, 0, 0))
	_rod(n, Vector3(0, 0, -0.7), 0.165, 0.165, 0.08, Kit.matte(Color("d9b23a"), 0.5), 18)
	for i in 4:
		var fin := Node3D.new()
		fin.rotation.z = PI * 0.25 + i * PI * 0.5
		n.add_child(fin)
		_box(fin, Vector3(0.32, 0, 0.9), Vector3(0.4, 0.025, 0.4), dark)
		_box(fin, Vector3(0.25, 0, -0.1), Vector3(0.24, 0.02, 0.24), dark)
	n.add_child(Kit2.part(Kit2.ball(0.17), Kit.glow(Color("ffb24a"), 6.0), Vector3(0, 0, 1.12), Vector3.ZERO, false))
	n.scale = Vector3.ONE * size
	return Kit2.group([n])
