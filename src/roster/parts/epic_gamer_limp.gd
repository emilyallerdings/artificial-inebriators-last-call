extends "res://src/roster/parts/limp.gd"
## The same for a man with a belly: on the floor he rolls onto it, or onto his back, and arms and legs lie down flat beside him.

const PRONE := {"arm_l": Vector2(100, 80), "arm_r": Vector2(92, 74), "fore_l": Vector2(18, 0), "fore_r": Vector2(30, 0), "leg_l": Vector2(-8, 26), "leg_r": Vector2(-8, 20), "shin_l": Vector2(6, 0), "shin_r": Vector2(12, 0), "head": Vector2(-30, 26), "spine": Vector2(-8, 0)}
const SUPINE := {"arm_l": Vector2(-14, 78), "arm_r": Vector2(-14, 66), "fore_l": Vector2(14, 0), "fore_r": Vector2(24, 0), "leg_l": Vector2(4, 26), "leg_r": Vector2(6, 20), "shin_l": Vector2(8, 0), "shin_r": Vector2(18, 0), "head": Vector2(8, 24), "spine": Vector2(-6, 0)}


func tick(f: Fighter, dt: float) -> void:
	var high := f.body.limp_high
	super(f, dt)
	if not f.grounded() or absf(f.velocity.y) >= 2.0:
		return
	var front := _turn * Vector3.FORWARD
	var prone := front.y < 0.25 # On his side he falls forward: that is where the weight is.
	var goal := Vector3.DOWN if prone else Vector3.UP
	var axis := front.cross(goal)
	if axis.length() > 0.01:
		_turn = (Quaternion(axis.normalized(), front.angle_to(goal) * (1.0 - exp(-dt * 9.0))) * _turn).normalized()
		f.body.limp_turn = Quaternion(Vector3.UP, -f.body.rotation.y) * _turn
	f.body.limp_high = lerpf(high, 0.25 if prone else 0.2, 1.0 - exp(-dt * 12.0)) # Down on the floor, not over it.
	var flat: Dictionary = PRONE if prone else SUPINE
	for j: String in flat:
		_speed[j] *= exp(-dt * 9.0)
		_at[j] = (_at[j] as Vector2).lerp(flat[j], 1.0 - exp(-dt * 10.0))
		f.body.limp_pose[j] = Vector3(_at[j].x, _at[j].y, 0)
