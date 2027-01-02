class_name DriftCar
extends Node3D
## The Mazda RX-7 of Tsukuba Circuit (model by wallon, supplied by the owner). Parked in front of the pit garages it is as solid as any car. go() says
## where it is so many seconds into its lap: out of the pits, round the track sideways, back into its box. Where it is, how it slides, steers,
## leans and smokes was worked out beforehand (tools/import/tsukuba/drive.py), so it is the same on every machine.
## Whoever it touches while it moves is dead at once and gone over the horizon; only the host decides that.

const FILE := "res://assets/maps/tsukuba/rx7.glb"
const DRIVE := "res://assets/maps/tsukuba/drive.json"
const SCALE := 0.389 ## The model is 11 units long, the car 4.28 m.
const FLOOR := 1.771 ## Where the tyres end in the model...
const MIDDLE := 3.333 ## ...and the middle between its axles.
const WHEELS := ["front left wheel", "front right wheel", "rear left wheel", "rear right wheel"]
const AXES := [Vector3(0.8304, 0.0758, 0.552), Vector3(0.8304, -0.0758, 0.552), Vector3(0.9971, 0.0758, 0.0), Vector3(0.9971, -0.0758, 0.0)] ## Their axles, measured on the tyres: modelled steering to one side and leaning in. A little off, and they wobble.
const CAMBER := 0.0759
const TYRE := 0.354 ## Radius.
const HALF := Vector3(0.9, 0.66, 2.12) ## Half of its width, height and length.
const SENT := 210.0 ## m/s: how fast whoever it hits leaves. Nothing else in the game is faster.
const MARKS := 900
const MARK := 0.55 ## Metres of each piece of a tyre mark.

var arena: Arena
var length := 0.0 ## Seconds its lap takes.
var speed := 0.0
var moving := false

var _rows := PackedFloat32Array()
var _wide := 0 ## Numbers in a row.
var _rate := 30.0
var _shell: Node3D
var _hubs: Array[Node3D] = []
var _spins: Array[Node3D] = []
var _rest: Array[Basis] = []
var _solid: CollisionShape3D
var _was := Transform3D.IDENTITY
var _smoke: Array[GPUParticles3D] = []
var _marks: MultiMesh
var _mark := 0
var _mark_at: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _lamps: Array[Light3D] = []
var _motor: AudioStreamPlayer3D
var _skid: AudioStreamPlayer3D
var _chirp: AudioStreamPlayer3D
var _sliding := false
var _gone := {} ## Host: seat -> when it was hit.


func _ready() -> void:
	var d: Dictionary = (Keep.file(DRIVE) as JSON).data
	_wide = (d.rows as Array).size()
	_rate = d.rate
	_rows = PackedFloat32Array(d.data)
	length = (_rows.size() / _wide - 1) / _rate
	_build()
	_place(0.0)
	_was = transform


func _build() -> void:
	_shell = Node3D.new()
	add_child(_shell)
	var model: Node3D = (Keep.file(FILE) as PackedScene).instantiate()
	_shell.add_child(model)
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3(0, -FLOOR, -MIDDLE) * SCALE)
	for i in 4:
		var w := model.find_child(WHEELS[i], true, false) as Node3D
		var on := w.transform
		var p := w.get_parent()
		while p != _shell:
			on = (p as Node3D).transform * on
			p = p.get_parent()
		var hub := Node3D.new()
		add_child(hub)
		hub.position = on.origin
		var spin := Node3D.new()
		hub.add_child(spin)
		w.get_parent().remove_child(w)
		w.owner = null
		spin.add_child(w)
		w.transform = Transform3D(Basis(Quaternion((AXES[i] as Vector3).normalized(), Vector3.RIGHT)) * on.basis, Vector3.ZERO)
		var brake := w.find_child("*caliper*", true, false) as Node3D # That one stays where it is when the wheel goes round.
		if brake:
			w.remove_child(brake)
			brake.owner = null
			hub.add_child(brake)
			brake.transform = w.transform * brake.transform
		_hubs.append(hub)
		_spins.append(spin)
		_rest.append(Basis(Vector3.BACK, CAMBER * (1.0 if i % 2 == 0 else -1.0)))
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.visibility_range_end = 420.0
	var body := StaticBody3D.new()
	_solid = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HALF * 2.0
	_solid.shape = box
	_solid.position.y = HALF.y
	body.add_child(_solid)
	add_child(body)
	for x: float in [-0.68, 0.68]: # Pop-ups up when it drives, and red at the back when it brakes.
		var l := SpotLight3D.new()
		l.light_color = Color("fff1d6")
		l.light_energy = 0.0
		l.spot_range = 26.0
		l.spot_angle = 26.0
		_shell.add_child(l)
		l.position = Vector3(x, 0.66, HALF.z + 0.05)
		l.rotation = Vector3(0.09, PI, 0) # Lights shine along -z.
		_lamps.append(l)
	var red := OmniLight3D.new()
	red.light_color = Color(1.0, 0.08, 0.04)
	red.light_energy = 0.0
	red.omni_range = 4.5
	_shell.add_child(red)
	red.position = Vector3(0, 0.75, -HALF.z - 0.35)
	_lamps.append(red)
	for i in 2:
		_smoke.append(_cloud(i))
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_colors = true
	var q := PlaneMesh.new()
	q.size = Vector2(0.24, 1.0)
	_marks.mesh = q
	_marks.instance_count = MARKS
	_marks.visible_instance_count = 0
	var all := MultiMeshInstance3D.new()
	all.multimesh = _marks
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.015, 0.015, 0.017)
	rubber.vertex_color_use_as_albedo = true
	rubber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rubber.roughness = 1.0
	rubber.metallic_specular = 0.0
	rubber.render_priority = -1
	all.material_override = rubber
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.top_level = true
	all.custom_aabb = AABB(Vector3(-400, -10, -200), Vector3(800, 40, 700))
	all.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(all)


## What comes off a rear tyre: thick and low at first, then it rises, spreads and drifts away.
func _cloud(i: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.22
	m.direction = Vector3(0, 0.45, -1)
	m.spread = 32.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 4.5
	m.inherit_velocity_ratio = 0.16
	m.gravity = Vector3(0.5, 0.75, 0.25)
	m.damping_min = 1.4
	m.damping_max = 2.6
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -35.0
	m.angular_velocity_max = 35.0
	m.scale_min = 0.8
	m.scale_max = 1.35
	m.scale_curve = Fx._curve(0.35, 1.0, 1.0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.06, 0.35, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = fade
	m.color_ramp = t
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.9
	m.turbulence_noise_scale = 2.2
	m.turbulence_influence_min = 0.03
	m.turbulence_influence_max = 0.1
	p.process_material = m
	p.draw_pass_1 = Fx._sprite(Vector2.ONE * 4.2, Color(0.93, 0.92, 0.91, 1.0), false, Fx.puff())
	var s: StandardMaterial3D = (p.draw_pass_1 as QuadMesh).material
	s.proximity_fade_enabled = true # Or the ground cuts every puff off in a straight line.
	s.proximity_fade_distance = 1.1
	p.amount = 130
	p.lifetime = 2.6
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	add_child(p)
	p.position = Vector3(_hubs[2 + i].position.x, 0.12, _hubs[2 + i].position.z - 0.25)
	return p


# --- Where it is -----------------------------------------------------------------------------------------------------

## Column k of the drive, t seconds into it.
func _at(t: float, k: int) -> float:
	var f := clampf(t, 0.0, length) * _rate
	var i := mini(int(f), _rows.size() / _wide - 2)
	return lerpf(_rows[i * _wide + k], _rows[(i + 1) * _wide + k], f - i)


func _place(t: float) -> void:
	# The nose points along +z. In the drive 0 is +x and it grows to the right.
	var b := Basis(Vector3.UP, PI * 0.5 - _at(t, 3)) * Basis(Vector3.RIGHT, -_at(t, 4)) * Basis(Vector3.BACK, _at(t, 5))
	transform = Transform3D(b, Vector3(_at(t, 0), _at(t, 1), _at(t, 2)))
	var high := Vector3(0, 0.35, 0) # On its springs it leans round a point just above the axles.
	var tilt := Basis(Vector3.RIGHT, _at(t, 13)) * Basis(Vector3.BACK, -_at(t, 12))
	_shell.transform = Transform3D(tilt, high - tilt * high)
	for i in 4:
		_hubs[i].basis = (Basis(Vector3.UP, -_at(t, 6)) if i < 2 else Basis.IDENTITY) * _rest[i]
		_spins[i].basis = Basis(Vector3.RIGHT, fposmod(_at(t, 7 if i < 2 else 8) / TYRE, TAU))


## Every tick on every machine. t: seconds into its lap; below 0 it waits with the engine running, -INF: parked.
func go(t: float, dt: float) -> void:
	_was = transform
	moving = t > 0.0 and t < length
	_place(t if moving else 0.0)
	speed = _at(t, 11) if moving else 0.0
	_solid.disabled = moving
	var smoke := _at(t, 9) if moving else 0.0
	for p in _smoke:
		p.emitting = smoke > 0.08
		p.amount_ratio = clampf(smoke, 0.15, 1.0)
	var on := is_finite(t) and t > -3.0 and t < length + 1.0
	for i in 2:
		_lamps[i].light_energy = 5.0 if on else 0.0
	_lamps[2].light_energy = 2.5 if moving and _at(t, 10) < 0.12 else 0.0
	if moving and smoke > 0.12:
		_rubber(smoke)
	else:
		_mark_at.fill(Vector3.INF)
	_engine(t, dt, smoke)
	if moving and arena and arena.host():
		_run_over()


func _rubber(much: float) -> void:
	for i in 2:
		var at := transform * Vector3(_hubs[2 + i].position.x, 0.03, _hubs[2 + i].position.z)
		var from := _mark_at[i]
		if not from.is_finite() or from.distance_to(at) > 4.0:
			_mark_at[i] = at
			continue
		var d := at - from
		if d.length() < MARK:
			continue
		var up := transform.basis.y
		var z := d.normalized()
		var x := up.cross(z).normalized()
		_marks.set_instance_transform(_mark, Transform3D(Basis(x * 1.1, up, z * (d.length() + 0.06)), (from + at) * 0.5))
		_marks.set_instance_color(_mark, Color(1, 1, 1, 0.3 + 0.45 * much))
		_mark = (_mark + 1) % MARKS
		_marks.visible_instance_count = maxi(_marks.visible_instance_count, _mark)
		if _mark == 0:
			_marks.visible_instance_count = MARKS
		_mark_at[i] = at


## How far a place is from where it drives.
func off(p: Vector3) -> float:
	var best := INF
	for i in range(0, _rows.size() / _wide, 2):
		best = minf(best, Vector2(_rows[i * _wide] - p.x, _rows[i * _wide + 2] - p.z).length())
	return best


# --- Whoever is in its way -------------------------------------------------------------------------------------------

## Whether somebody is touched by it between the last tick and this one.
func touches(f: Fighter) -> bool:
	var wide := f.radius()
	var tall := f.def.height * f.size()
	var steps := maxi(ceili(_was.origin.distance_to(transform.origin) / 0.5), 1)
	for i in range(1, steps + 1):
		var p := _was.interpolate_with(transform, float(i) / steps).affine_inverse() * f.global_position
		if p.y > HALF.y * 2.0 - 0.1 or p.y + tall < 0.1:
			continue
		var near := Vector2(maxf(absf(p.x) - HALF.x, 0.0), maxf(absf(p.z) - HALF.z, 0.0))
		if near.length() < wide:
			return true
	return false


## Nothing saves them: no health, shield, last stand or armour. Only who has just come back or is in the middle of a dodge isn't there to be hit.
func _run_over() -> void:
	if arena.phase != Arena.Phase.FIGHT:
		return
	for f in arena.fighters:
		if not f.alive() or f.untouchable() or f.shut_in() >= 0 or not touches(f):
			continue
		var way := (transform.origin - _was.origin) * Vector3(1, 0, 1)
		way = way.normalized() if way.length() > 0.001 else transform.basis.z
		var by := f.last_hit_by if arena.clock - f.last_hit_time < 6.0 else -1 # Throwing somebody under it counts.
		arena.set_health.rpc(f.seat, 0.0)
		arena._ko(f.seat, by, (way + Vector3.UP * 0.5).normalized() * SENT, "car")


## Every machine, when somebody was hit by it (map.gd asks).
func hit_show(f: Fighter) -> void:
	Sfx.at("sfx/ae86/crash", f.center(), 6.0, 1.0)
	Sfx.at("sfx/ae86/bump", f.center(), 4.0, 0.8)
	if arena:
		arena.fx.word("KANSEI DORIFTO!", f.center() + Vector3.UP * 2.0, Color("ff3b30"), 2.0, 1.1)


# --- The engine ------------------------------------------------------------------------------------------------------

## The engine is one piece of sound for the whole lap (tools/import/tsukuba/rx7_engine.py), which begins this many seconds before it.
const BEFORE := 3.0

var _heard := -INF ## Where in the lap it was last tick.


func _engine(t: float, dt: float, smoke: float) -> void:
	if arena == null:
		return
	if _motor == null:
		_motor = _loop("sfx/rx7/lap", 20.0, 190.0, false)
		_motor.volume_db = -2.0
		_skid = _loop("sfx/rx7/squeal", 18.0, 160.0)
		_chirp = _loop("sfx/rx7/chirp", 18.0, 160.0, false)
	var on := is_finite(t) and t > -BEFORE and t < length + 2.4 and arena.phase != Arena.Phase.OVER
	if not on:
		for p: AudioStreamPlayer3D in [_motor, _skid]:
			if p.playing:
				p.stop()
		_sliding = false
		_heard = -INF
		return
	var still := t == _heard # Time stands still.
	_heard = t
	_motor.stream_paused = still
	_skid.stream_paused = still
	if still:
		return
	if not _skid.playing:
		_skid.play()
	# It keeps up with the car: a little faster or slower if it is off, and only if it is far off it jumps.
	var at := t + BEFORE
	if not _motor.playing:
		if at < _motor.stream.get_length() - 0.1:
			_motor.play(at)
	else:
		var late := at - _motor.get_playback_position()
		if absf(late) > 0.6:
			_motor.seek(at)
		_motor.pitch_scale = clampf(1.0 + signf(late) * maxf(absf(late) - 0.1, 0.0) * 0.3, 0.9, 1.1)
	# Rubber: a yelp as the tail steps out, then it howls as long as it slides, higher the faster it goes over the road.
	if smoke > 0.35 and not _sliding:
		_sliding = true
		_chirp.volume_db = 0.0
		_chirp.play()
	elif smoke < 0.1:
		_sliding = false
	var loud := linear_to_db(maxf(smoothstep(0.08, 0.9, smoke), 0.0001)) + 1.0
	_skid.volume_db = move_toward(_skid.volume_db, loud, dt * (220.0 if loud > _skid.volume_db else 90.0))
	_skid.pitch_scale = lerpf(0.86, 1.08, clampf(speed / 32.0, 0.0, 1.0)) + 0.025 * sin(t * 3.7)


func _loop(event: String, near: float, far: float, again := true) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s := Sfx.clip(event)
	if s:
		s = s.duplicate()
		s.set("loop", again)
	p.stream = s
	p.bus = &"Sfx"
	p.unit_size = near
	p.max_distance = far
	p.volume_db = -60.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(p)
	p.position.y = 0.5
	return p
