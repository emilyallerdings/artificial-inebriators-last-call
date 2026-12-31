class_name Pad
extends RefCounted
## Reads one person's controls: keyboard and mouse (device -1) or a controller (0 and up).

const KBM := -1
const KEYS := {
	Intent.JUMP: [KEY_SPACE], Intent.DODGE: [KEY_SHIFT], Intent.TRICK: [KEY_E], Intent.ULT: [KEY_Q], Intent.TAUNT: [KEY_T],
	Intent.POWER: [KEY_F], Intent.GADGET: [KEY_R],
}
const MOUSE := {Intent.ATTACK: MOUSE_BUTTON_LEFT, Intent.SPECIAL: MOUSE_BUTTON_RIGHT}
const BUTTONS := {
	Intent.JUMP: [JOY_BUTTON_A], Intent.DODGE: [JOY_BUTTON_B], Intent.POWER: [JOY_BUTTON_LEFT_SHOULDER], Intent.GADGET: [JOY_BUTTON_X],
	Intent.TRICK: [JOY_BUTTON_RIGHT_SHOULDER], Intent.ULT: [JOY_BUTTON_Y], Intent.TAUNT: [JOY_BUTTON_DPAD_UP],
}

## What to press for each move slot (see Intent.SLOTS).
const SLOT_KEYS := ["LMB", "RMB", "E", "Q", "F", "R"]
const SLOT_BUTTONS := ["RT", "LT", "RB", "Y", "LB", "X"]

## Up down left right left right B A switches flying through walls on and off (Fighter._fly). Arrow keys or the D-pad.
const CODE := "UDLRLRBA"
const CODE_KEYS := {"U": KEY_UP, "D": KEY_DOWN, "L": KEY_LEFT, "R": KEY_RIGHT, "B": KEY_B, "A": KEY_A}
const CODE_BUTTONS := {"U": JOY_BUTTON_DPAD_UP, "D": JOY_BUTTON_DPAD_DOWN, "L": JOY_BUTTON_DPAD_LEFT, "R": JOY_BUTTON_DPAD_RIGHT, "B": JOY_BUTTON_B, "A": JOY_BUTTON_A}

const LOW := -1.2

var device := KBM
var _typed := "" ## The last of those pressed.
var _typed_at := 0
var _code_done := false
var slow := 0.0 ## 1 while a target is under the reticle: the stick turns slower then.
var fine := 1.0 ## How fast looking around goes just now: less than 1 behind the camera of a streak.
var low := LOW ## How far down he can look just now: farther from the nose of a missile.
var blocked := false
var intent := Intent.new()


## m: the move in it, which may be on another button (see Move.on_dodge).
static func label(device_: int, slot: int, m: Move = null) -> String:
	if m and m.on_dodge:
		return "SHIFT" if device_ == KBM else "B"
	if m and m.passive and slot != 2: # The Jet Pack in there goes on with jump.
		return "AUTO"
	return SLOT_KEYS[slot] if device_ == KBM else SLOT_BUTTONS[slot]


func _init(device_ := KBM) -> void:
	device = device_


## Turns by the mouse, the moment it moves (from the view). Not in read(): that only runs 60 times a second, and turning would look like 60 fps.
func turn_mouse(moved: Vector2) -> void:
	if not blocked and device == KBM:
		_turn(moved * 0.0022 * float(Game.settings.mouse_speed))


## Turns by the right stick, once for every drawn picture (from the view).
func turn_stick(dt: float) -> void:
	if blocked or device == KBM:
		return
	var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	# A gentle curve, and slower while a target is under the reticle.
	_turn(r * r.length() * Vector2(3.9, 2.6) * dt * lerpf(1.0, 0.55, slow) * float(Game.settings.pad_speed))


func _turn(look: Vector2) -> void:
	if Game.settings.invert_y:
		look.y = -look.y
	look *= fine
	intent.yaw = wrapf(intent.yaw - look.x, -PI, PI)
	intent.pitch = clampf(intent.pitch - look.y, low, 1.05)


## Everything but turning, once a tick.
func read() -> Intent:
	var stick := Vector2.ZERO
	var now := 0
	if blocked:
		pass
	elif device == KBM:
		stick.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		stick.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		stick = stick.limit_length(1.0)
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
		for b: int in BUTTONS:
			for k: int in BUTTONS[b]:
				if Input.is_joy_button_pressed(device, k):
					now |= b
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.35:
			now |= Intent.ATTACK
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.35:
			now |= Intent.SPECIAL
	intent.move = Basis(Vector3.UP, intent.yaw) * Vector3(stick.x, 0.0, stick.y)
	intent.set_buttons(now)
	intent.assist = 7.0 if device != KBM else 2.0
	return intent


## Whether any button of a move is down, also while this is blocked.
func pressing() -> bool:
	if device == KBM:
		return MOUSE.values().any(func(b: int) -> bool: return Input.is_mouse_button_pressed(b)) \
			or KEYS.values().any(func(l: Array) -> bool: return l.any(func(k: int) -> bool: return Input.is_physical_key_pressed(k)))
	return BUTTONS.values().any(func(l: Array) -> bool: return l.any(func(k: int) -> bool: return Input.is_joy_button_pressed(device, k)))


## Every press, from the view: read() could miss a quick one when frames are slow.
func press(e: InputEvent) -> void:
	if blocked or not e.is_pressed() or e.is_echo():
		return
	var c: Variant = null
	if e is InputEventKey and device == KBM:
		c = CODE_KEYS.find_key(e.physical_keycode)
	elif e is InputEventJoypadButton and e.device == device:
		c = CODE_BUTTONS.find_key(e.button_index)
	if c == null:
		return
	var now := Time.get_ticks_msec()
	if now - _typed_at > 1500:
		_typed = ""
	_typed_at = now
	_typed = (_typed + str(c)).right(CODE.length())
	if _typed == CODE:
		_typed = ""
		_code_done = true


## True once after the code was entered.
func code() -> bool:
	var done := _code_done
	_code_done = false
	return done


## Straight down while flying: Ctrl, or the left stick pressed.
func sinks() -> bool:
	return not blocked and (Input.is_physical_key_pressed(KEY_CTRL) if device == KBM else Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_STICK))


func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	return stick_of(device, x, y)


static func stick_of(device_: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device_, x), Input.get_joy_axis(device_, y))
	var l := v.length()
	return Vector2.ZERO if l < 0.16 else v / l * minf((l - 0.16) / 0.8, 1.0)
