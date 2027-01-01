class_name TimeStop
extends Node
## Time stops, as in the anime: a ball bursts out of the one who did it and swallows the place, everything seen through it is a
## negative that swims. It falls back into him, and what it leaves is cold and grey, except for him. When time goes on, the colours
## run back out from him. Looks only. One per arena; the last one to stop time has it.

const WIDE := 75.0 ## Metres the ball gets to: every map fits.
const OUT := 0.78
const BACK := 0.42
const AGAIN := 0.4

static var _now: TimeStop

var arena: Arena
var f: Fighter
var secs := 2.5
var _t := 0.0
var _pace := 1.0 ## A short stop gets it over with sooner.
var _began := 0.0
var _mid := Vector3.ZERO
var _world: WorldEnvironment
var _lens: TimeStopLens
var _over := -1.0


static func begin(f_: Fighter, secs_: float) -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return
	if is_instance_valid(_now):
		_now._end()
	var w := f_.arena.map.find_children("*", "WorldEnvironment", true, false)
	if w.is_empty():
		return
	var n := TimeStop.new()
	_now = n
	n.arena = f_.arena
	n.f = f_
	n.secs = secs_
	n._pace = minf(secs_ / 2.5, 1.0)
	n._world = w[0]
	n._mid = f_.center()
	n._began = f_.arena.clock
	f_.arena.add_child(n)


func _ready() -> void:
	_lens = TimeStopLens.new()
	var c := Compositor.new()
	c.compositor_effects = [_lens]
	_world.compositor = c
	Sfx.step_back(true)
	_process(0.0)


func _end() -> void:
	_clear()
	queue_free()


func _exit_tree() -> void:
	_clear()


func _clear() -> void:
	if _lens == null:
		return
	_lens = null
	if is_instance_valid(_world):
		_world.compositor = null
	Sfx.step_back(false)


func _process(dt: float) -> void:
	if _lens == null:
		return
	_t += dt
	if not is_instance_valid(f):
		_end()
		return
	var feet := f.get_global_transform_interpolated().origin
	var mid := _mid
	var r := 0.0
	var inside := 1.0
	var outside := 0.0
	if _over < 0.0 and (arena.clock - _began >= secs or not f.mem.has("stop")): # Also when he is knocked out before that.
		_over = _t
	if _over >= 0.0:
		var x := (_t - _over) / AGAIN
		if x >= 1.0:
			_end()
			return
		mid = feet + Vector3.UP
		r = WIDE * x * x
		inside = 0.0
		outside = 2.0
	elif _t < OUT * _pace: # A moment as a small ball round him, then everywhere at once.
		var x := _t / (OUT * _pace)
		r = 2.3 * (1.0 - pow(1.0 - minf(x * 3.0, 1.0), 3.0)) + WIDE * pow(x, 4.6)
	else:
		var x := minf((_t - OUT * _pace) / (BACK * _pace), 1.0)
		mid = _mid.lerp(feet + Vector3.UP, x)
		r = WIDE * pow(1.0 - x, 2.6)
		outside = 2.0
	_lens.show({"ball": Vector4(mid.x, mid.y, mid.z, r), "who": Vector4(feet.x, feet.y, feet.z, f.def.height * f.size()), "look": Vector4(inside, outside, _t, 1.0)})
