class_name Pad
extends RefCounted
## Reads one person's controls: keyboard and mouse (device -1) or a controller (0 and up).

const KBM := -1
const KEYS := {
	Intent.JUMP: [KEY_SPACE], Intent.DODGE: [KEY_SHIFT], Intent.TRICK: [KEY_E], Intent.ULT: [KEY_Q], Intent.TAUNT: [KEY_T],
}
const MOUSE := {Intent.ATTACK: MOUSE_BUTTON_LEFT, Intent.SPECIAL: MOUSE_BUTTON_RIGHT}
const BUTTONS := {
	Intent.JUMP: [JOY_BUTTON_A], Intent.DODGE: [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER], Intent.ATTACK: [JOY_BUTTON_X],
	Intent.TRICK: [JOY_BUTTON_RIGHT_SHOULDER], Intent.ULT: [JOY_BUTTON_Y], Intent.TAUNT: [JOY_BUTTON_DPAD_UP],
}

var device := KBM
var mouse := Vector2.ZERO ## Movement since the last read, fed by the view.
var blocked := false
var intent := Intent.new()


func _init(device_ := KBM) -> void:
	device = device_


func read(dt: float, near_target := 0.0) -> Intent:
	var stick := Vector2.ZERO
	var look := Vector2.ZERO
	var now := 0
	var s := Game.settings
	if blocked:
		mouse = Vector2.ZERO
	elif device == KBM:
		stick.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		stick.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		stick = stick.limit_length(1.0)
		look = mouse * 0.0022 * float(s.mouse_speed)
		mouse = Vector2.ZERO
		for b: int in KEYS:
			for k: int in KEYS[b]:
				if Input.is_physical_key_pressed(k):
					now |= b
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			for b: int in MOUSE:
				if Input.is_mouse_button_pressed(MOUSE[b]):
					now |= b
	else:
		stick = _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		# A gentle curve, and slower while a target is under the reticle.
		var speed := lerpf(1.0, 0.55, near_target) * float(s.pad_speed)
		look = r * r.length() * Vector2(3.9, 2.6) * dt * speed
		for b: int in BUTTONS:
			for k: int in BUTTONS[b]:
				if Input.is_joy_button_pressed(device, k):
					now |= b
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.35:
			now |= Intent.ATTACK
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.35:
			now |= Intent.SPECIAL
	if s.invert_y:
		look.y = -look.y
	intent.yaw = wrapf(intent.yaw - look.x, -PI, PI)
	intent.pitch = clampf(intent.pitch - look.y, -1.2, 1.05)
	intent.move = Basis(Vector3.UP, intent.yaw) * Vector3(stick.x, 0.0, stick.y)
	intent.set_buttons(now)
	intent.assist = 7.0 if device != KBM else 2.0
	return intent


func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, x), Input.get_joy_axis(device, y))
	var l := v.length()
	return Vector2.ZERO if l < 0.16 else v / l * minf((l - 0.16) / 0.8, 1.0)
