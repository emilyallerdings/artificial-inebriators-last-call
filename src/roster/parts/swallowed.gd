extends Node3D
## Somebody Dedede has swallowed. They shrink into his mouth and are gone ("inside": nobody else can get at them there); when he spits them
## out they are a star that shoots through the air ("starred") and hits whoever is in its way, and then they are themselves again, which hurts.
## A wall in its way ends it at once and hurts on top of that (see Arena._splat).
## The two buffs come with his hits, so every machine has them; this shows them and tidies up, whatever happens to either of the two.

const Self := preload("res://src/roster/parts/swallowed.gd")
const GOLD := Color("ffd84a")
const BACK := 12.0 ## Damage for turning back.

static var _mesh: ArrayMesh

var v: Fighter
var by: Fighter
var cast_id := 0
var _age := 0.0
var _star := Node3D.new()
var _flying := 0.0
var _met := {}


static func begin(v_: Fighter, by_: Fighter) -> void:
	if v_.has_meta("swallowed") and is_instance_valid(v_.get_meta("swallowed")):
		return
	var n: Node3D = Self.new()
	n.v = v_
	n.by = by_
	n.cast_id = by_.cast.id if by_.cast else 0
	v_.set_meta("swallowed", n)
	v_.arena.add_child(n)
	n._build()


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gulp_down()
	v.body.visible = false
	var m := MeshInstance3D.new()
	m.mesh = star()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = GOLD
	skin.roughness = 0.35
	skin.emission_enabled = true
	skin.emission = Color("ffb800")
	skin.emission_energy_multiplier = 0.9
	m.material_override = skin
	_star.add_child(m)
	for x: float in [-0.13, 0.13]: # Two eyes on either side, like those in Dream Land have.
		for z: float in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.055
			s.height = 0.24
			e.mesh = s
			var black := StandardMaterial3D.new()
			black.albedo_color = Color("20120a")
			black.roughness = 0.3
			e.material_override = black
			e.position = Vector3(x, 0.08, 0.235 * z)
			e.scale.z = 0.5
			_star.add_child(e)
	var glow := OmniLight3D.new()
	glow.light_color = GOLD
	glow.light_energy = 2.0
	glow.omni_range = 5.0
	_star.add_child(glow)
	_star.add_child(Fx.trail(GOLD, 0.4))
	_star.visible = false
	add_child(_star)


## A picture of them, drawn long and small into his mouth.
func _gulp_down() -> void:
	if v.body.model == null or DisplayServer.get_name() == "headless":
		return
	var g := v.body.model.duplicate(0) as Node3D
	for n in g.find_children("*", "", true, false):
		if n is AudioStreamPlayer3D:
			n.stream = null
		elif n is Light3D or n is GPUParticles3D:
			n.visible = false
	add_child(g)
	g.global_transform = v.body.model.global_transform
	var from := g.global_transform
	var tw := g.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(by):
			var to := by.muzzle(0.45, 0.0)
			var small := lerpf(1.0, 0.06, k * k)
			g.global_transform = Transform3D(Basis(Vector3.UP, k * 5.0) * from.basis.scaled(Vector3(small, small, small)), from.origin.lerp(to, k)), 0.0, 1.0, 0.2)
	tw.tween_callback(g.queue_free)


## A plump star with five points, about a metre across.
static func star() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	const N := 10
	for i in N: # Blunt points: two corners each.
		var a := TAU * i / N
		if i % 2 == 0:
			for d: float in [-0.09, 0.09]:
				rim.append(Vector3(sin(a + d), cos(a + d), 0) * 0.66)
		else:
			rim.append(Vector3(sin(a), cos(a), 0) * 0.37)
	for side: float in [1.0, -1.0]:
		for i in rim.size():
			var p := rim[i]
			var q := rim[(i + 1) % rim.size()]
			var mid := Vector3(0, 0, 0.27 * side)
			var pi_ := p * 0.62 + Vector3(0, 0, 0.21 * side)
			var qi := q * 0.62 + Vector3(0, 0, 0.21 * side)
			for tri: Array in [[mid, pi_, qi], [pi_, p, q], [pi_, q, qi]]:
				if side > 0.0:
					tri.reverse()
				for w: Vector3 in tri:
					st.set_smooth_group(0)
					st.add_vertex(w)
	st.index()
	st.generate_normals()
	_mesh = st.commit()
	return _mesh


func _physics_process(dt: float) -> void:
	_age += dt
	if not is_instance_valid(v):
		queue_free()
		return
	var starred := v.has_buff("starred")
	if not v.alive() or (not starred and (v.state != Fighter.S.HELD or v.held_by != by) and (_flying > 0.0 or _age > 0.06)):
		_out()
		return
	v.body.visible = false
	if not starred:
		return
	v.unbuff("inside")
	v.safe = 0.0 # Touching the floor as a star is no getting up: turning back has to hurt.
	if _flying == 0.0:
		_star.visible = true
		_star.scale = Vector3.ONE * 0.3
	_flying += dt
	var at := v.center()
	if by and is_instance_valid(by) and by.is_local and v.velocity.length() > 5.0:
		for o in v.arena.targets(by):
			if o != v and not o.has_buff("starred") and not _met.has(o.seat) and o.center().distance_to(at) < 1.1 + o.radius() and not o.untouchable():
				_met[o.seat] = true
				v.arena.report_hit(by, o, {"dmg": 10.0, "knock": 18.0, "lift": 0.45, "melee": false, "tint": GOLD, "sound": "sfx/dedede/bop", "word": "BONK!"}, v.velocity, 2, cast_id)
	# Whoever would fall out of the world as a star can't be blamed for not doing anything about it.
	if _flying > 0.4 and v.velocity.y < 0.0 and v.arena.ray(at, at + Vector3.DOWN * 14.0).is_empty():
		v.unbuff("starred")


func _process(dt: float) -> void:
	if not _star.visible or not is_instance_valid(v):
		return
	_star.global_position = v.center()
	_star.scale = _star.scale.lerp(Vector3.ONE * clampf(v.def.height / 1.5, 0.9, 1.4), 1.0 - exp(-dt * 16.0))
	var fast := v.velocity.length()
	var axis := v.velocity.cross(Vector3.UP)
	_star.rotation.y = lerp_angle(_star.rotation.y, atan2(axis.x, axis.z) if axis.length() > 1.0 else _star.rotation.y + dt, 1.0 - exp(-dt * 12.0))
	_star.rotation.z -= dt * (2.0 + fast * 0.9)
	if v.buffs.has("starred") and v.buffs.starred.left < 0.35: # About to be somebody again.
		_star.scale *= 1.0 + 0.12 * sin(_age * 60.0)


## Themselves again.
func _out() -> void:
	v.unbuff("inside")
	v.unbuff("starred")
	v.body.visible = true
	if v.alive() and _flying > 0.0:
		var fx := v.arena.fx
		fx.burst(v.center(), {"count": 22, "speed": 7.0, "color": GOLD, "size": 0.2, "life": 0.5, "gravity": 4.0})
		fx.ring(v.center(), 1.5, GOLD, 0.25)
		v.body.squash(0.35)
		if is_instance_valid(by) and by.is_local:
			v.arena.report_hit(by, v, {"dmg": BACK, "knock": 5.0, "lift": 0.6, "stun": 0.3, "melee": false, "tint": GOLD, "sound": "sfx/dedede/bop"}, v.velocity, 2, cast_id)
		Sfx.at("common/star", v.center(), 0.0)
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(v) and v.has_meta("swallowed") and v.get_meta("swallowed") == self:
		v.remove_meta("swallowed")
