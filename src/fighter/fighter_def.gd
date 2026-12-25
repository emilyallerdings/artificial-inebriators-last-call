class_name FighterDef
extends RefCounted
## Base of every fighter. A fighter is one script in src/roster that fills these in from setup(). Shared by everybody
## playing that fighter, so anything that changes during a match goes in Fighter.mem, not here.

enum Weight { LIGHT, MEDIUM, HEAVY }

var id := ""
var name := "?"
var tagline := "" ## A few words under the name.
var role := "Brawler" ## Brawler, Heavy, Shooter, Trickster
var weight := Weight.MEDIUM
var color := Color("ffb03a") ## Accent for effects and interface.
var height := 1.8
var radius := 0.42
var speed := 8.5
var stance := {} ## Changes to Body.STANCE
var gait := {} ## Changes to Body.GAIT
var attack: Array[Move] = [] ## The string: pressed again in time, the next one follows.
var special: Move
var trick: Move
var ult: Move


func setup() -> void:
	pass


## Once per spawned fighter: weapons in hands, extra parts.
func dress(_f: Fighter, _body: Body) -> void:
	pass


## Which move a button gives right now. Override for fighters whose moves change.
func pick(_f: Fighter, slot: int, step: int) -> Move:
	match slot:
		0: return attack[step % attack.size()] if not attack.is_empty() else null
		1: return special
		2: return trick
	return ult


## Every tick on every machine.
func tick(_f: Fighter, _dt: float) -> void:
	pass


## Takes over walking (vehicles). Return true if it did. Only runs on the owner's machine.
func drive(_f: Fighter, _dt: float) -> bool:
	return false


## Every machine, when one of this fighter's hits lands. tag is what the hit carried.
func on_hit(_f: Fighter, _victim: Fighter, _tag: String) -> void:
	pass


## Every machine, when this fighter is hit.
func on_hurt(_f: Fighter, _by: Fighter, _dmg: float) -> void:
	pass


func max_health() -> float:
	return [85.0, 100.0, 125.0][weight]


func heft() -> float:
	return [0.85, 1.0, 1.25][weight]
