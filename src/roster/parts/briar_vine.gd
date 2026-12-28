extends "res://src/roster/parts/star_vine.gd"
## Koishi's thorny vine. It grows and is steered just like Star Platinum's arm; only it stays lying there, and flowers.

const Briar := preload("res://src/roster/parts/briar_vine.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const RADIUS := 0.06
const ROUND := 5
const LOOSE := 1.8 ## So many metres of it bend to her hand.

var grown := false
var _by: Fighter
var _off := Vector3.ZERO ## From where it starts to her hand, for as long as it grows.
var _glow := 1.0 ## All of it shines while it is being steered.
var _skin: StandardMaterial3D
var _built := -1.0
var _head: MeshInstance3D


static func sprout(f: Fighter, from: Vector3, way_: Vector3) -> Node3D:
	var n: Node3D = Briar.new()
	n.arena = f.arena
	n._by = f
	n.way = way_
	n.speed = 32.0
	n.bend = 8.0
	n.path.append(from)
	n.along.append(0.0)
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	if DisplayServer.get_name() == "headless":
		return
	var m := Kit.matte(Color("44661f")).duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color("8dff4a")
	_skin = m
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tube = Kit.shape(null, m)
	_tube.extra_cull_margin = 3.0
	add_child(_tube)
	_head = Kit.orb(0.2, Kit.glow(Color("ff2f5c"), 2.4)) # A shining bud leads the way.
	_head.scale = Vector3(0.8, 0.8, 1.4)
	add_child(_head)
	var l := OmniLight3D.new()
	l.light_color = Color("ff5a7c")
	l.light_energy = 3.0
	l.omni_range = 4.0
	_head.add_child(l)
	_head.add_child(Fx.trail(Color("ff5a7c"), 0.3))


## Winds a little about the way it went.
func on_it(s: float) -> Vector3:
	return at(s) + Vector3(sin(s * 2.1) * 0.1, 0.06 + cos(s * 1.7) * 0.1, sin(s * 2.7) * 0.1)


## Where her hand is. Looks only: what it touches goes by the path.
func _hand_off() -> Vector3:
	if not is_instance_valid(_by) or not _by.alive() or _by.body.poser == null:
		return _off
	var sk := _by.body.poser.sk
	return (sk.global_transform * sk.get_bone_global_pose(_by.body.poser._find("DEF-hand.R")).origin - on_it(0.0)).limit_length(LOOSE)


func _process(dt: float) -> void:
	global_transform = Transform3D.IDENTITY
	if _tube == null:
		return
	_head.visible = not grown
	_glow = move_toward(_glow, 0.0 if grown else 1.0, dt * 6.0)
	_skin.emission_energy_multiplier = 0.9 * _glow
	if _built == shown or shown < 0.1:
		return
	_built = shown
	if not grown:
		_off = _hand_off()
	var n := clampi(int(shown * 4.0), 3, 90)
	var line := PackedVector3Array()
	for i in n + 1:
		var s := shown * i / n
		line.append(on_it(s) + _off * (1.0 - smoothstep(0.0, minf(LOOSE, shown), s)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := Vector3.ZERO
	var rims := []
	for i in n + 1:
		var d := (line[mini(i + 1, n)] - line[maxi(i - 1, 0)]).normalized()
		u = u - d * u.dot(d) if u.length() > 0.1 else (d.cross(Vector3.UP) if absf(d.y) < 0.95 else Vector3.RIGHT)
		u = u.normalized()
		var v := d.cross(u)
		var rim := []
		for k in ROUND + 1:
			var out := u * cos(TAU * k / ROUND) + v * sin(TAU * k / ROUND)
			rim.append([line[i] + out * RADIUS * lerpf(1.15, 0.6, float(i) / n), out])
		rims.append(rim)
		if i > 0:
			for k in ROUND:
				for p: Array in [rims[i - 1][k], rim[k], rim[k + 1], rims[i - 1][k], rim[k + 1], rims[i - 1][k + 1]]:
					st.set_normal(p[1])
					st.add_vertex(p[0])
			var thorn := u.rotated(d, i * 2.4)
			for flat: Vector3 in [d, thorn.cross(d)]: # Two crossed blades.
				st.set_normal(thorn)
				for p: Vector3 in [line[i] - flat * 0.05, line[i] + flat * 0.05, line[i] + thorn * 0.22]:
					st.add_vertex(p)
	_tube.mesh = st.commit()
	var ahead := (line[n] - line[n - 1]).normalized()
	_head.global_transform = Transform3D(Basis.looking_at(ahead, Vector3.UP if absf(ahead.y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(0.8, 0.8, 1.4)), line[n])
