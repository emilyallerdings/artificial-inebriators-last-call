extends RefCounted
## A body that has given up: it turns as it was struck, falls flat wherever it lands, and its limbs swing after it on slack springs.
## Every machine works out its own; where the fighter is stays the engine's business. Needs the buff field "limp" (see Body.animate).

## joint: [hang (swing, spread), least, most, how much it is thrown about]
const LIMBS := {
	"arm_l": [Vector2(35, 62), Vector2(-55, 4), Vector2(170, 112), 1.0], "arm_r": [Vector2(12, 70), Vector2(-55, 4), Vector2(170, 112), 1.0],
	"leg_l": [Vector2(4, 24), Vector2(-42, 0), Vector2(100, 58), 0.7], "leg_r": [Vector2(14, 20), Vector2(-42, 0), Vector2(100, 58), 0.7],
	"fore_l": [Vector2(22, 0), Vector2(0, 0), Vector2(135, 0), 1.2], "fore_r": [Vector2(30, 0), Vector2(0, 0), Vector2(135, 0), 1.2],
	"shin_l": [Vector2(16, 0), Vector2(0, 0), Vector2(130, 0), 1.1], "shin_r": [Vector2(26, 0), Vector2(0, 0), Vector2(130, 0), 1.1],
	"head": [Vector2(-8, 14), Vector2(-48, -50), Vector2(42, 50), 0.5], "spine": [Vector2(-6, 0), Vector2(-30, -24), Vector2(34, 24), 0.25],
}

var _turn: Quaternion
var _w := Vector3.ZERO ## Turning, radians a second.
var _last := Vector3.ZERO
var _at := {}
var _speed := {}


func _init(f: Fighter) -> void:
	_turn = Quaternion(Vector3.UP, f.facing)
	_last = f.velocity
	_w = _turn * Vector3.RIGHT * -2.5
	f.body.limp_high = f.def.height * 0.5
	for j: String in LIMBS:
		_at[j] = LIMBS[j][0] * 0.3
		_speed[j] = Vector2.ZERO


func tick(f: Fighter, dt: float) -> void:
	var v := f.velocity
	var jolt := v - _last
	_last = v
	var hard := jolt.length()
	if hard > 5.0: # Struck, or bounced off something: spins the way it goes now.
		var axis := Vector3.UP.cross(v)
		if axis.length() > 0.5:
			_w = axis.normalized() * clampf(v.length() * 0.5, 2.0, 13.0) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(hard * 0.15, 4.0)
	var floor_ := f.grounded() and absf(v.y) < 2.0
	if floor_: # Lies down, whichever way is shorter.
		var up := _turn * Vector3.UP
		var flat := up * Vector3(1, 0, 1)
		flat = flat.normalized() if flat.length() > 0.12 else _turn * Vector3.BACK * Vector3(1, 0, 1)
		_w = _w.lerp(up.cross(flat.normalized()) * 11.0, 1.0 - exp(-dt * 14.0))
	if _w.length() > 0.001:
		_turn = (Quaternion(_w.normalized(), _w.length() * dt) * _turn).normalized()
	f.body.limp_turn = Quaternion(Vector3.UP, -f.body.rotation.y) * _turn
	f.body.limp_high = lerpf(f.body.limp_high, f.def.radius * 0.8 if floor_ else f.def.height * 0.5, 1.0 - exp(-dt * 12.0))
	var push := _turn.inverse() * -jolt.limit_length(40.0)
	var pose := {}
	for j: String in LIMBS:
		var l: Array = LIMBS[j]
		var kick := Vector2(-push.z, absf(push.x) + push.y * 0.6) * 24.0 * float(l[3]) * (1.0 if j.ends_with("_l") else 0.8)
		var fling := Vector2(6.0, 14.0) * _w.length() * float(l[3]) * (0.0 if floor_ else 1.0) # Turning throws them outward.
		_speed[j] += kick + ((l[0] - _at[j]) * 42.0 + fling * 18.0 - _speed[j] * 5.0) * dt
		_speed[j] = _speed[j].limit_length(1400.0)
		var to: Vector2 = _at[j] + _speed[j] * dt
		_at[j] = to.clamp(l[1], l[2])
		if _at[j] != to: # As far as the joint goes.
			_speed[j] *= -0.25
		pose[j] = Vector3(_at[j].x, _at[j].y, 0)
	pose.fist_l = Vector3(0.25, 0, 0)
	pose.fist_r = Vector3(0.2, 0, 0)
	f.body.limp_pose = pose
