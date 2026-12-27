extends Node
## What a fighter says on the side, so that it never gets in the way: only while they aren't saying anything else, and not all the
## time. Their proper lines (Cast.voice) cut it short. Every machine picks for itself.

const PAUSE := 1.6 ## Seconds between two remarks, not counting grunts.

var f: Fighter
var _next := ""
var _left := 0.0
var _rest := 0.0


static func on(who: Fighter) -> Node:
	var n: Node = new()
	n.f = who
	who.add_child(n)
	return n


## A short noise, right now or not at all.
func grunt(event: String, chance: float) -> void:
	if randf() < chance and _next == "" and not Sfx.talking(f):
		Sfx.voice(f, f.def.id, event)


## A remark. It waits until they have finished talking, but no longer than `wait` seconds.
func remark(event: String, chance: float, wait := 1.4) -> void:
	if _next == "" and _rest <= 0.0 and randf() < chance:
		_next = event
		_left = wait


func _process(dt: float) -> void:
	_rest = maxf(_rest - dt, 0.0)
	if _next == "":
		return
	_left -= dt
	if _left <= 0.0 or not f.alive():
		_next = ""
	elif not Sfx.talking(f):
		var p := Sfx.voice(f, f.def.id, _next)
		_rest = PAUSE + (p.stream.get_length() if p else 0.0)
		_next = ""
