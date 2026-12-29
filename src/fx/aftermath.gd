class_name Aftermath
extends Node
## What a tactical nuke leaves: a white flash, everything slow, and a match without colours, which come back while people do. Every machine has
## its own; all of them are slow for the same stretch, so their clocks stay together. Looks and pace only: who dies is Arena.wipe_out's business.

const SLOW := 0.22
const HOLD := 2.4 ## Real seconds of slow motion...
const EASE := 0.7 ## ...and until everything is as fast as before.
const GREY := 5.6 ## Real seconds until the colours are back.

static var _now: Aftermath

var arena: Arena
var _t := 0.0
var _pace := 1.0 ## How fast the game ran before.
var _env: Environment
var _was := [true, 1.0, 1.0] ## The adjustments of the map: on, brightness, saturation.


static func begin(arena_: Arena, _at: Vector3) -> void:
	if is_instance_valid(_now):
		_now._put_back()
		_now.queue_free()
	var n := Aftermath.new()
	_now = n
	n.arena = arena_
	arena_.add_child(n)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pace = Engine.time_scale
	for w: WorldEnvironment in arena.map.find_children("*", "WorldEnvironment", true, false):
		if w.environment:
			_env = w.environment
			_was = [_env.adjustment_enabled, _env.adjustment_brightness, _env.adjustment_saturation]
			_env.adjustment_enabled = true
	_process(0.0)


func _process(dt: float) -> void:
	if Engine.time_scale > 0.0:
		_t += dt / Engine.time_scale
	if arena.phase == Arena.Phase.OVER or _t > GREY:
		_put_back()
		queue_free()
		return
	Engine.time_scale = _pace * lerpf(SLOW, 1.0, smoothstep(HOLD, HOLD + EASE, _t))
	if _env:
		_env.adjustment_brightness = float(_was[1]) * (1.0 + 7.0 * pow(maxf(1.0 - _t / 0.7, 0.0), 2.0))
		_env.adjustment_saturation = lerpf(0.02, _was[2], smoothstep(GREY - 1.4, GREY, _t))


func _put_back() -> void:
	Engine.time_scale = _pace
	if _env:
		_env.adjustment_enabled = _was[0]
		_env.adjustment_brightness = _was[1]
		_env.adjustment_saturation = _was[2]
		_env = null


func _exit_tree() -> void:
	if _now == self:
		_put_back()
		_now = null
