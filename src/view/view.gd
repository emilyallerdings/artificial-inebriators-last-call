class_name View
extends SubViewportContainer
## One person's window onto the arena: camera, shake, and their interface.

const Ring := preload("res://src/roster/parts/storm_stage.gd")
const AbsentDad := preload("res://src/roster/parts/absent_dad.gd")
const BACK := 5.0
const UP := 0.62
const SIDE := 0.62
const BALL := 0.24 ## The camera keeps this far from walls: more than the corners of its near plane.

## Whoever is knocked out: the camera goes along with their body. false: it stays where it happened and watches them go.
const RIDES := true

var f: Fighter
var own: Fighter ## Whose screen this is, whoever it follows; null if somebody is only watching.
var arena: Arena
var port := SubViewport.new()
var cam := Camera3D.new()
var hud: Hud
var jukebox: JukeboxMenu ## While they choose a song.
var watching := 0
var line := [] ## Through the middle of the picture, without the shaking: [where the camera is, the way it looks]. Empty while something else has the camera. See Arena.sight.
var _shake := 0.0
var _kick := Vector3.ZERO
var _far := BACK
var _pivot := Vector3.ZERO
var _fov := 74.0
var _t := 0.0
var _stood := 0.0 ## How high the last ground was.
var _probe := PhysicsShapeQueryParameters3D.new()
var _inside: Fighter ## Whose body the camera is in, see _hide_body().
var _with := true ## The camera was at them, not up at an edge watching them fall.


func setup(arena_: Arena, f_: Fighter) -> void:
	arena = arena_
	f = f_
	own = f_
	var ball := SphereShape3D.new()
	ball.radius = BALL
	_probe.shape = ball
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(port)
	port.audio_listener_enable_3d = true
	port.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	port.use_taa = false
	port.world_3d = arena.get_world_3d()
	port.add_child(cam)
	cam.current = true
	cam.far = 260.0
	cam.near = 0.08
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arena.views.append(self)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	_pivot = f.global_position + Vector3.UP * 1.7
	_stood = f.global_position.y


## Flying off after a knockout: nothing stops the body then, so nothing may stop the camera either.
func _rides(who: Fighter) -> bool:
	return RIDES and _with and who.state == Fighter.S.DEAD and not who._limp and not who._death


func _exit_tree() -> void:
	if is_instance_valid(arena):
		arena.views.erase(self)


func _input(e: InputEvent) -> void:
	if is_instance_valid(f) and f.pad:
		f.pad.press(e)
	if e is InputEventMouseMotion and _turns() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		f.pad.turn_mouse((e as InputEventMouseMotion).relative)


func _turns() -> bool:
	return is_instance_valid(f) and f == own and f.pad != null and f.state != Fighter.S.DEAD


func shake_at(at: Vector3, amount: float) -> void:
	var near := 1.0 - clampf(cam.global_position.distance_to(at) / 28.0, 0.0, 1.0)
	_shake = minf(_shake + amount * near * float(Game.settings.shake), 1.0)


func on_hit(h: Dictionary) -> void:
	if h.v == f.seat or h.a == f.seat:
		_shake = minf(_shake + clampf(h.d * 0.022 + (0.16 if h.l else 0.0), 0.05, 0.55) * float(Game.settings.shake), 1.0)
		_kick += (h.k as Vector3).normalized() * (0.28 if h.l else 0.08)
	hud.on_hit(h)
	if is_instance_valid(jukebox):
		jukebox.on_hit(h)


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(f):
		return
	Ghosting.keep(self)
	Drowsy.keep(self)
	Choking.keep(self)
	f.def.screen(f, self)
	cam.cull_mask = Body.eyes(own.seat if is_instance_valid(own) else -1)
	BlackRoom.look(cam, own)
	if _turns():
		f.pad.turn_stick(dt)
	line = []
	if Ring.frame(self, dt) or AbsentDad.frame(self, dt):
		return
	if arena.director and arena.director.frame(self, dt):
		cam.far = 260.0
		_hide_body(f, f.get_global_transform_interpolated().origin, f.def.height * f.size())
		return
	var who := f
	var pos := who.get_global_transform_interpolated().origin
	var tall := who.def.height * who.size()
	var goal := pos + Vector3.UP * (tall * 0.86 + UP)
	if who.state == Fighter.S.DEAD:
		if not RIDES or not _with or not who.visible: # Not there any more: stay where they were last seen.
			goal = _pivot
	elif who.noclip or who.is_on_floor():
		_stood = pos.y
		_with = true
	elif pos.y < _stood - 2.0 and arena.ray(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 30.0).is_empty():
		# Over the edge with nothing below: stay up here and watch them go.
		goal.y = maxf(goal.y, _stood + 0.4)
		_with = false
	else:
		_with = true
	# Follows at once along the floor, softly up and down, so hops don't shake the picture.
	_pivot.x = goal.x
	_pivot.z = goal.z
	_pivot.y = lerpf(_pivot.y, goal.y, 1.0 - exp(-dt * 14.0))
	if who.noclip or _rides(who) or _pivot.distance_to(goal) > 6.0:
		_pivot = goal
	var yaw := who.pad.intent.yaw if who.pad else who.intent.yaw
	var pitch := who.pad.intent.pitch if who.pad else who.intent.pitch
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var scale_up := clampf(tall / 1.8, 0.9, 1.7)
	var side := b.x * SIDE * scale_up * who.def.view_side
	var want := who.def.view_back if who.def.view_back > 0.0 else BACK * scale_up
	# A spring arm: from the chest up to over the head, to the shoulder, then back, each as far as there is room. SpringArm3D does
	# the same, but only 60 times a second.
	cam.far = 900.0 if who.noclip or _rides(who) else 260.0
	var chest := pos + Vector3.UP * tall * 0.55
	_probe.collision_mask = 8 # Under stairs one can stand inside such a wall (ArenaMap.camera_wall): then it doesn't count.
	_probe.transform.origin = chest
	var within := not arena.get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()
	_probe.collision_mask = 0 if who.noclip or _rides(who) else 1 | 4 | (0 if within else 8) # The map, and kegs, stools and crates.
	var head := _pivot
	if who.state != Fighter.S.DEAD and _pivot.distance_to(chest) < tall + UP + 1.0: # Not while watching them fall from up here.
		head = chest + _free(chest, _pivot - chest)
	var shoulder := head + _free(head, side)
	var clear := _free(shoulder, b.z * want).length()
	_far = clear if clear < _far else lerpf(_far, clear, 1.0 - exp(-dt * 6.0))
	_kick = _kick.lerp(Vector3.ZERO, 1.0 - exp(-dt * 13.0))
	_shake = move_toward(_shake, 0.0, dt * 1.9)
	var s := _shake * _shake
	var jitter := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), sin(_t * 59.0 + 2.0)) * s
	cam.global_transform = Transform3D(b, shoulder + b.z * _far + _free(shoulder + b.z * _far, _kick))
	var drop := cam.global_position.y - pos.y
	if who.state != Fighter.S.DEAD and drop > 5.0:
		var down := cam.global_transform.looking_at(pos, Vector3.UP).basis if Vector2(pos.x - cam.global_position.x, pos.z - cam.global_position.z).length() > 0.5 else cam.global_transform.basis
		cam.global_transform.basis = cam.global_transform.basis.orthonormalized().slerp(down.orthonormalized(), clampf((drop - 5.0) / 5.0, 0.0, 1.0))
	if who.state == Fighter.S.DEAD and not _rides(who) and who.velocity.length() > Fx.ORBIT and pos.distance_to(cam.global_position) > 1.0: # Watch yourself go.
		var bye := cam.global_transform.looking_at(pos, Vector3.UP).basis
		cam.global_transform.basis = cam.global_transform.basis.orthonormalized().slerp(bye.orthonormalized(), smoothstep(2.0, 45.0, pos.distance_to(cam.global_position)))
	var calm := cam.global_basis
	cam.rotation += Vector3(jitter.x * 0.045, jitter.y * 0.045, jitter.z * 0.06)
	calm = calm * cam.global_basis.inverse() # Takes the shaking out again.
	var fast := Vector2(who.velocity.x, who.velocity.z).length()
	_fov = lerpf(_fov, 74.0 + clampf(fast - 9.0, 0.0, 16.0) * 0.8, 1.0 - exp(-dt * 7.0))
	cam.fov = _fov
	if f.pad:
		f.pad.fine = 1.0
		f.pad.low = Pad.LOW
	if who.state != Fighter.S.DEAD:
		who.def.camera(who, self, dt)
	line = [cam.global_position, -(calm * cam.global_basis).z.normalized()]
	_hide_body(who, pos, tall)


## As much of that way as the camera can go without touching the map.
func _free(from: Vector3, way: Vector3) -> Vector3:
	_probe.transform.origin = from
	_probe.motion = way
	return way * arena.get_world_3d().direct_space_state.cast_motion(_probe)[0]


## With their back to a wall the camera ends up inside them: then they are not drawn, in this view only.
func _hide_body(who: Fighter, feet: Vector3, tall: float) -> void:
	var at := cam.global_position
	var near := Geometry3D.get_closest_point_to_segment(at, feet, feet + Vector3.UP * tall * 0.95)
	var hide_it := who.state != Fighter.S.DEAD and at.distance_to(near) < who.radius() + (0.35 if _inside == who else 0.22)
	var seat := own.seat if is_instance_valid(own) else who.seat
	if is_instance_valid(_inside) and (_inside != who or not hide_it) and _inside.body.hidden_from == seat:
		_inside.body.hide_from(-1)
	_inside = who if hide_it else null
	if hide_it:
		who.body.hide_from(seat)
		cam.cull_mask &= ~(1 << (Body.OTHERS + seat))
