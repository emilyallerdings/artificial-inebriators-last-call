class_name View
extends SubViewportContainer
## One person's window onto the arena: camera, shake, and their interface.

const BACK := 5.0
const UP := 0.62
const SIDE := 0.62

var f: Fighter
var own: Fighter ## Whose screen this is, whoever it follows; null if somebody is only watching.
var arena: Arena
var port := SubViewport.new()
var cam := Camera3D.new()
var hud: Hud
var watching := 0
var _shake := 0.0
var _kick := Vector3.ZERO
var _far := BACK
var _pivot := Vector3.ZERO
var _fov := 74.0
var _t := 0.0
var _stood := 0.0 ## How high the last ground was.


func setup(arena_: Arena, f_: Fighter) -> void:
	arena = arena_
	f = f_
	own = f_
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


func _exit_tree() -> void:
	if is_instance_valid(arena):
		arena.views.erase(self)


func _input(e: InputEvent) -> void:
	if is_instance_valid(f) and f.pad:
		f.pad.press(e)
	if e is InputEventMouseMotion and f and f.pad and f.pad.device == Pad.KBM and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		f.pad.mouse += (e as InputEventMouseMotion).relative


func shake_at(at: Vector3, amount: float) -> void:
	var near := 1.0 - clampf(cam.global_position.distance_to(at) / 28.0, 0.0, 1.0)
	_shake = minf(_shake + amount * near * float(Game.settings.shake), 1.0)


func on_hit(h: Dictionary) -> void:
	if h.v == f.seat or h.a == f.seat:
		_shake = minf(_shake + clampf(h.d * 0.022 + (0.16 if h.l else 0.0), 0.05, 0.55) * float(Game.settings.shake), 1.0)
		_kick += (h.k as Vector3).normalized() * (0.28 if h.l else 0.08)
	hud.on_hit(h)


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(f):
		return
	Ghosting.keep(self)
	Drowsy.keep(self)
	cam.cull_mask = Body.eyes(own.seat if is_instance_valid(own) else -1)
	var who := f
	var pos := who.get_global_transform_interpolated().origin
	var tall := who.def.height * who.size()
	var goal := pos + Vector3.UP * (tall * 0.86 + UP)
	if who.state == Fighter.S.DEAD:
		goal = _pivot
	elif who.noclip or who.is_on_floor():
		_stood = pos.y
	elif pos.y < _stood - 2.0 and arena.ray(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 30.0).is_empty():
		# Over the edge with nothing below: stay up here and watch them go.
		goal.y = maxf(goal.y, _stood + 0.4)
	# Follows at once along the floor, softly up and down, so hops don't shake the picture.
	_pivot.x = goal.x
	_pivot.z = goal.z
	_pivot.y = lerpf(_pivot.y, goal.y, 1.0 - exp(-dt * 14.0))
	if who.noclip or _pivot.distance_to(goal) > 6.0:
		_pivot = goal
	var yaw := who.pad.intent.yaw if who.pad else who.intent.yaw
	var pitch := who.pad.intent.pitch if who.pad else who.intent.pitch
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var scale_up := clampf(tall / 1.8, 0.9, 1.7)
	var side := b.x * SIDE * scale_up
	var want := BACK * scale_up
	var space := arena.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 0 if who.noclip else 1
	cam.far = 900.0 if who.noclip else 260.0
	q.transform.origin = _pivot
	q.motion = side
	side *= space.cast_motion(q)[0]
	q.transform.origin = _pivot + side
	q.motion = b.z * want
	var clear := space.cast_motion(q)[0] * want
	_far = clear if clear < _far else lerpf(_far, clear, 1.0 - exp(-dt * 6.0))
	_kick = _kick.lerp(Vector3.ZERO, 1.0 - exp(-dt * 13.0))
	_shake = move_toward(_shake, 0.0, dt * 1.9)
	var s := _shake * _shake
	var jitter := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), sin(_t * 59.0 + 2.0)) * s
	cam.global_transform = Transform3D(b, _pivot + side + b.z * _far + _kick)
	var drop := cam.global_position.y - pos.y
	if who.state != Fighter.S.DEAD and drop > 5.0:
		var down := cam.global_transform.looking_at(pos, Vector3.UP).basis if Vector2(pos.x - cam.global_position.x, pos.z - cam.global_position.z).length() > 0.5 else cam.global_transform.basis
		cam.global_transform.basis = cam.global_transform.basis.orthonormalized().slerp(down.orthonormalized(), clampf((drop - 5.0) / 5.0, 0.0, 1.0))
	if who.state == Fighter.S.DEAD and who.velocity.length() > Fx.ORBIT and pos.distance_to(cam.global_position) > 1.0: # Watch yourself go.
		var bye := cam.global_transform.looking_at(pos, Vector3.UP).basis
		cam.global_transform.basis = cam.global_transform.basis.orthonormalized().slerp(bye.orthonormalized(), smoothstep(2.0, 45.0, pos.distance_to(cam.global_position)))
	cam.rotation += Vector3(jitter.x * 0.045, jitter.y * 0.045, jitter.z * 0.06)
	var fast := Vector2(who.velocity.x, who.velocity.z).length()
	_fov = lerpf(_fov, 74.0 + clampf(fast - 9.0, 0.0, 16.0) * 0.8, 1.0 - exp(-dt * 7.0))
	cam.fov = _fov
