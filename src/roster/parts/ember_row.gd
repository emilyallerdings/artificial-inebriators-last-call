extends Node3D
## A row of embers left hanging in the air where a burning blade went by. They wait a moment, then drift off together, quicker and
## quicker, until they meet a wall or burn out. All of a row is drawn in one go. Every machine flies its own copy; only the
## shooter's machine decides whom it hits.

const Ring := preload("res://src/roster/parts/danmaku_ring.gd") # For its bullet and the shader that turns it to the camera.
const COUNT := 10
const WAIT := 0.4 ## Seconds they hang still.
const SPEED := 6.5 ## m/s in the end.
const GAIN := 0.9 ## Seconds until they are that fast.
const LIFE := 3.4
const SIZE := 0.27
const EVERY := 0.3 ## Nobody is hurt by two of them (of any row) within this many seconds.

static var _paint: ShaderMaterial

var cast: Cast
var age := 0.0
var _row := 0
var _way := Vector3.ZERO
var _from := PackedVector3Array()
var _far := PackedFloat32Array() ## How far each gets before it meets a wall.
var _embers := MultiMesh.new()
var _before := 0.0
var _frame := 0


## along: the way the blade points now. way: where they drift to. near, far: the part of the blade that leaves them.
static func leave(c: Cast, row: int, along: Vector3, way: Vector3, near: float, far: float) -> void:
	var r: Node3D = new()
	r.cast = c
	r._row = row
	r._way = way.normalized()
	var mid := c.f.center()
	var wall := c.arena.ray(mid, mid + along * far)
	var open := far if wall.is_empty() else mid.distance_to(wall.position) - 0.3
	for i in COUNT:
		var out := lerpf(near, far, pow(float(i) / (COUNT - 1), 0.8)) # Closer together toward the tip.
		if out > open:
			break
		var p := mid + along * out
		var down := c.arena.ray(p, p + Vector3.DOWN * 3.0)
		if not down.is_empty(): # Down a step with the floor, but level out over a drop.
			p.y = maxf(down.position.y + 0.95, p.y - 1.2)
		r._from.append(p - mid)
		var most: float = SPEED * LIFE
		var stop := c.arena.ray(p, p + r._way * most)
		r._far.append(most if stop.is_empty() else p.distance_to(stop.position))
	c.thing({"at": mid, "look": r, "life": LIFE, "tick": func(_t: Thing, dt: float) -> void: r.fly(dt)})


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Moves by its own clock, below.
	_embers.transform_format = MultiMesh.TRANSFORM_3D
	_embers.mesh = Ring._mesh("dot")
	_embers.instance_count = COUNT
	var m := MultiMeshInstance3D.new()
	m.multimesh = _embers
	m.material_override = _glow()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	_draw(0.0)


## Red at the rim, yellow inside, as if cut out of the fire.
static func _glow() -> ShaderMaterial:
	if _paint == null:
		_paint = Ring._material("dot", Color("f0260a")).duplicate()
		_paint.set_shader_parameter("heart", Color("ffc45a"))
		_paint.set_shader_parameter("bright", 1.5)
	return _paint


## Metres from where it was left, after t seconds.
static func gone(t: float) -> float:
	var x := maxf(t - WAIT, 0.0)
	return SPEED * (x * x / (2.0 * GAIN) if x < GAIN else x - GAIN * 0.5)


func fly(dt: float) -> void:
	_before = age
	age += dt
	_frame = Engine.get_physics_frames()
	if cast.mine() and is_instance_valid(cast.f):
		_touch(gone(_before), gone(age))


func _process(_dt: float) -> void:
	_draw(lerpf(_before, age, Engine.get_physics_interpolation_fraction()) if Engine.get_physics_frames() - _frame <= 1 else age)


func _draw(t: float) -> void:
	var d := gone(t)
	var size := SIZE * minf(0.3 + t * 7.0, 1.0) * clampf((LIFE - t) / 0.3, 0.0, 1.0)
	var k := 0
	for i in _from.size():
		if d < _far[i]:
			_embers.set_instance_transform(k, Ring._facing(_from[i] + _way * d, _way, size))
			k += 1
	_embers.visible_instance_count = k


func _touch(from: float, to: float) -> void:
	var last: Dictionary = cast.data.get_or_add("burnt", {}) # seat -> when, for all rows of this swing.
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	for v in cast.arena.enemies(cast.f):
		if now - float(last.get(v.seat, -9.0)) < EVERY:
			continue
		var d := v.center() - global_position
		var tall := Vector3.UP * v.def.height * 0.38 * v.size()
		for i in _from.size():
			if to > _far[i]:
				continue
			var near := Geometry3D.get_closest_points_between_segments(_from[i] + _way * from, _from[i] + _way * to, d - tall, d + tall)
			if near[0].distance_to(near[1]) > SIZE * 0.85 + v.radius():
				continue
			if cast.arena.wall_between(v.center() - _way * 0.8, v.center()):
				break
			if cast.hit(v, {"dmg": 7.0, "knock": 4.0, "stun": 0.1, "melee": false, "flurry": true, "fire": true, "key": "ember%d-%d" % [_row, i], "dir": _way, "sound": "sfx/flandre/shard"}):
				last[v.seat] = now
			break
