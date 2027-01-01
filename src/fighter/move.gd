class_name Move
extends RefCounted
## One thing a fighter can do: a timeline of what happens when. Built in a fighter's setup():
##   Move.new("Right Hook").time(0.45).clip(...).at(0.12, func(c): c.melee({dmg = 5}))
## Every machine plays the whole timeline; only the machine that owns the fighter decides what it hits.

var name := ""
var info := "" ## One sentence for the move list.
var cooldown := 0.0
var duration := 0.4
var cancel := 0.3 ## After this many seconds another move or a jump may cut it short.
var walk := 0.35 ## How much of the walking speed is left meanwhile.
var turn := true ## Keeps turning toward the aim.
var tough := false ## Hits don't interrupt it (damage still counts, launches above 16 still break it).
var light := false ## Never ties them down (see heavy), whatever the rest says.
var hold := 0.0 ## If above 0: waits here (seconds on the timeline) until the button is let go...
var hold_max := 1.0 ## ...or this long. Cast.charge runs 0-1.
var no_dodge := false ## No dodging out of it. With hold: until the button is let go.
var lunge := 0.0 ## Slides up to this far to the aimed target at the start.
var reach := 2.6 ## For bots and the lunge: how far away this is useful.
var reach_min := 0.0
var air := true ## May be started in the air.
var hover := false ## Falls slowly meanwhile.
var passive := false ## Works by itself (see the fighter's drive): the button does nothing.
var pedal := false ## Held down for what the fighter's own drive makes of it: it never starts as a move.
var on_dodge := false ## With pedal: it is on the dodge button, and the button of its slot does nothing.
var semi := false ## One go for each press of the button: holding it down does nothing more.
var keeps := false ## Starts again by itself, as soon as it can, for as long as its button is held down. A press of anything else goes first.
var slides := false ## With hold: a dodge never ends it while the button is held, and with keeps it may start in the middle of one.
var drops := false ## Whoever it kills isn't thrown but falls down on the spot (see "drops" in Cast). Goes for everything it hits with.
var icon := "" ## One or two letters or a symbol for the interface.
var anim: Clip
var events: Array = []
var spans: Array = []
var ends: Array[Callable] = []


func _init(name_ := "", info_ := "") -> void:
	name = name_
	info = info_


func time(total: float, cancel_after := -1.0) -> Move:
	duration = total
	cancel = cancel_after if cancel_after >= 0.0 else total * 0.75
	return self


## Whether it ties the fighter down: no jumping out of it, and a dodge ends it. Everything else goes on while jumping and dodging.
## Heavy are ultimates, charged moves, whatever flies or plants the feet, and tough moves that aren't made for walking about.
func heavy(slot: int) -> bool:
	return slot == 3 or (slot != 0 and not light and (hold > 0.0 or hover or walk <= 0.3 or (tough and walk < 0.8)))


## The walking speed left while it is used in this slot: light moves never bring anybody to a halt.
func pace(slot: int) -> float:
	if heavy(slot):
		return walk
	return maxf(walk, 0.6 if slot == 0 else 0.5)


func clip(c: Clip) -> Move:
	anim = c
	return self


## Sets any of the fields above: .with({cooldown = 6.0, reach = 12.0})
func with(fields: Dictionary) -> Move:
	for k: String in fields:
		assert(k in self, "Move has no field " + k)
		set(k, fields[k])
	return self


## Once, at this moment. The callable gets the Cast.
func at(t: float, what: Callable) -> Move:
	events.append([t, what])
	events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return self


## Every tick between two moments. The callable gets the Cast and the tick length.
func during(from: float, to: float, what: Callable) -> Move:
	spans.append([from, to, what])
	return self


## Repeats: count times, every step seconds, from this moment. The callable gets the Cast and the index.
func every(from: float, step: float, count: int, what: Callable) -> Move:
	for i in count:
		at(from + step * i, func(c: Cast) -> void: what.call(c, i))
	return self


## When it is over, however it ended. For cleaning up.
func after(what: Callable) -> Move:
	ends.append(what)
	return self
