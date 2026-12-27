class_name Intent
extends RefCounted
## What a fighter's brain (a person's pad, or a bot) wants this tick.

const ATTACK := 1
const SPECIAL := 2
const TRICK := 4
const ULT := 8
const JUMP := 16
const DODGE := 32
const TAUNT := 64
const POWER := 128
const GADGET := 256
## The button of each move slot: string, special, trick, ultimate, power, gadget.
const SLOTS: Array[int] = [ATTACK, SPECIAL, TRICK, ULT, POWER, GADGET]

var move := Vector3.ZERO ## World direction on the floor, length 0-1.
var yaw := 0.0
var pitch := 0.0
var held := 0
var pressed := 0
var assist := 0.0 ## Aim help in degrees (pads and bots).


static func dir_of(yaw_: float, pitch_: float) -> Vector3:
	return Basis.from_euler(Vector3(pitch_, yaw_, 0.0)) * Vector3.FORWARD


func aim() -> Vector3:
	return dir_of(yaw, pitch)


func set_buttons(now: int) -> void:
	pressed = now & ~held
	held = now


func look_toward(dir: Vector3, turn: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var d := dir.normalized()
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), turn)
	pitch = lerpf(pitch, asin(clampf(d.y, -1.0, 1.0)), turn)
