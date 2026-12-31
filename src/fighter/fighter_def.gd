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
var tough := 0.0 ## Health, if it isn't what the weight says.
var color := Color("ffb03a") ## Accent for effects and interface.
var height := 1.8
var radius := 0.42
var speed := 8.5
var air_jumps := 1 ## Jumps they have left once they are in the air.
var ult_time := Fighter.ULT_TIME ## Seconds until the ultimate is full.
var stance := {} ## Changes to Body.STANCE
var gait := {} ## Changes to Body.GAIT
## Their own sound in place of a shared one, by its short name: {"punch": "sfx/suika/fist", "launch": ""}; "" is silence. Theirs to replace are the
## hits they land (punch, punch_heavy, launch), dash, whoosh, jump, land, step, ult_start, and every shared name their moves play with Cast.sound().
var sounds := {}
var voice_db := 0.0 ## Louder or quieter recorded lines.
var keeps_talking := false ## A blow doesn't interrupt what they are saying with a cry of pain.
var ult_voice := true ## Says their "ult" line with every ultimate. Otherwise a move has to do it.
var crumples := true ## Falls over when a blow kills them without throwing them (see "drops" in Cast). Otherwise they just stay standing there.
var faces_aim := false ## Always turned to where they look, whichever way they run. Others only while they attack.
var wheels := false ## A car: it stays turned the way its own drive() turned it, there is no dodge (drive() may use the button), and it dies where it is.
var view_back := 0.0 ## Metres the camera stays behind them, if not the usual.
var view_side := 1.0 ## How far it is over their shoulder. 0: right behind them.
var orbit_fire := true ## Whoever they knock out of the map (see "orbit" in Cast) burns on the way. Otherwise only smoke.
var ult_ring := true ## The coloured ring on the floor when the ultimate starts. Off: it brings a look of its own.
var changes := false ## E, R and F turn them into somebody with other attacks. Who they are stands in Fighter.mem.who.
var placeholder := false ## No model yet: Body shows a plain capsule in the accent colour.
var attack: Array[Move] = [] ## The string: pressed again in time, the next one follows.
var special: Move
var trick: Move
var power: Move
var gadget: Move
var ult: Move


## Which act of death_acts.gd they die with when a blow kills them without throwing them. Those with several bodies have one for each.
func dies_as(_f: Fighter) -> String:
	return id


## The shared sound of this name, or their own in its place (see sounds).
func noise(event: String) -> String:
	return sounds.get(event, event)


## Whether they have to get close to hit anybody with the basic attack.
func melee() -> bool:
	return role != "Shooter" and not attack.is_empty() and attack[0].reach < 6.5


func setup() -> void:
	pass


## What they look like is up to a Body; somebody who isn't a model brings another kind (see FilmBody).
func make_body() -> Body:
	return Body.new()


## Once per spawned fighter: weapons in hands, extra parts.
func dress(_f: Fighter, _body: Body) -> void:
	pass


## The recording to play when they are knocked out.
func last_words(_f: Fighter) -> String:
	return "death"


## The string of basic attacks they have right now.
func string(_f: Fighter) -> Array:
	return attack


## Which move a button gives right now. Override for fighters whose moves change.
func pick(_f: Fighter, slot: int, step: int) -> Move:
	match slot:
		0: return attack[step % attack.size()] if not attack.is_empty() else null
		1: return special
		2: return trick
		4: return power
		5: return gadget
	return ult


## What goes to every machine as the step of a move, and so to pick(): for moves that come in versions, which one it is. Only runs on the owner's machine.
func version(_f: Fighter, _slot: int, step: int) -> int:
	return step


## Every tick on every machine.
func tick(_f: Fighter, _dt: float) -> void:
	pass


## Every machine: whether they say their "kill" line now, with so many knockouts in this life.
func brags(_f: Fighter, _kills: int) -> bool:
	return true


## Every machine, when a life ends and when the next one begins, with their buffs gone already. tick doesn't run in between, so whatever
## it shows for a buff has to be put away here.
func wiped(_f: Fighter) -> void:
	pass


## Takes over walking (vehicles). Return true if it did. Only runs on the owner's machine.
func drive(_f: Fighter, _dt: float) -> bool:
	return false


## Every machine: a dodge of their own in place of the usual one. Return true if they have one.
func dodges(_f: Fighter, _dir: Vector3) -> bool:
	return false


## Every machine, when one of this fighter's hits lands. tag is what the hit carried.
func on_hit(_f: Fighter, _victim: Fighter, _tag: String) -> void:
	pass


## Every machine: a hit on somebody time stands still for, which only counts later (on_hit comes then, once for all of them). Only looks.
func struck(_f: Fighter, _victim: Fighter, _tag: String) -> void:
	pass


## Every machine, when the fighter's owner says so with Arena.tell: something that has to be in the same place for everybody.
func told(_f: Fighter, _what: String, _a: Vector3, _b: Vector3) -> void:
	pass


## Every machine: attacking has just ended a buff of theirs with "shy" (see Fighter.buff).
func came_out(_f: Fighter, _id: String) -> void:
	pass


## Whose name and health stand over them instead of their own, while they look like somebody else. null: their own.
func poses_as(_f: Fighter) -> Fighter:
	return null


## Whether a computer player takes them for somebody it has nothing against.
func fools(_f: Fighter, _by: Fighter) -> bool:
	return false


## Every machine, when this fighter is hit.
func on_hurt(_f: Fighter, _by: Fighter, _dmg: float) -> void:
	pass


## Every machine, once a hit on this fighter has done its work. h: the hit as the host decided it (d damage, k knock, l launches, a who).
func took(_f: Fighter, _h: Dictionary) -> void:
	pass


## The host, when this fighter is about to be knocked out. True: not yet; "last_stand" is told to every machine (see told), and from then on
## a buff with "deathless" keeps them going until their own script calls Arena.expire.
func last_stand(_f: Fighter) -> bool:
	return false


## Where somebody they hold hangs, on every machine. null: nobody has hold of them any more.
func holds(f: Fighter, _v: Fighter) -> Variant:
	return f.hold_point() if f.alive() else null


## What they are by nature, on top of every buff: a factor for one of the numbers in Fighter.stat.
func nature(_f: Fighter, _key: String) -> float:
	return 1.0


## How much of a blow from another fighter gets through to them (1: all of it). Not asked for the map, falls and what they do to themselves.
func takes(_f: Fighter) -> float:
	return 1.0


## The host: how much of this damage reaches them now, after everything else and before their shield. For those who put it off or make something
## of it. h: the hit (a who, -1 nobody; how: "map", "wall"; "paid": damage they put off earlier, which now comes due). What becomes of the rest
## has to be told to every machine (Arena.tell).
func endures(_f: Fighter, _h: Dictionary, d: float) -> float:
	return d


## How much of the way out of their hold each press of the jump button is for whoever they hold, 0-1 (see Fighter.mash). 0: nobody gets out by themselves.
func struggle(_f: Fighter, _v: Fighter) -> float:
	return 0.0


## How they celebrate on the results screen. null: like everybody.
func cheer() -> Clip:
	return null


## Health a move that is ready would give back right now. Everybody sees it, as another part of the health bar.
func gives_back(_f: Fighter) -> float:
	return 0.0


## How far something of theirs has run up (heat, 0-1), for the interface. Below 0: nothing to show in this slot.
func gauge(_f: Fighter, _slot: int) -> float:
	return -1.0


## For a move that gets better in stages: (which one it is at, how many there are), for the interface. (0, 0): it has none.
func stage(_f: Fighter, _slot: int) -> Vector2i:
	return Vector2i.ZERO


## While something of theirs goes where they look: how much of that is left, 1-0. Below 0: nothing does.
func steering(_f: Fighter) -> float:
	return -1.0


## Every picture of whoever follows them, after the camera has its place: puts it somewhere else (into a scope, into something that flies).
func camera(_f: Fighter, _v: View, _dt: float) -> void:
	pass


## Every picture of whoever follows them: the moment to put something over their screen (see Ghosting.keep).
func screen(_f: Fighter, _v: View) -> void:
	pass


## Their own crosshair and marks, drawn with the draw_ functions of the interface. 0: none, 1: in place of the usual dot, 2: the names over
## people go as well.
func sights(_f: Fighter, _hud: Hud) -> int:
	return 0


## Whether they have what a move needs besides its cooldown (see pool). False: the button does nothing yet and shows it.
func ready(_f: Fighter, _slot: int) -> bool:
	return true


## Something they carry that fills and empties, for the interface: [name, 0-1, colour, words in place of the percentage (may be left out)]. Empty: nothing.
func pool(_f: Fighter) -> Array:
	return []


## Buttons a computer player should hold down as well right now (Intent bits).
func bot_holds(_f: Fighter) -> int:
	return 0


## How a computer player should play them: every tick, as long as it has a goal. Fills in keep, want, from, anywhere, go, look, hold and tilt of
## the bot (see bot.gd), which also knows a few things worth asking: far, near, sight, life(), around(), busy(), away().
func habits(_f: Fighter, _b: Bot) -> void:
	pass


## How much rather than others a computer player goes for this one, in metres.
func fancies(_f: Fighter, _v: Fighter) -> float:
	return 0.0


## A computer player has seen an attack of v's coming (slot: which one, -1: something flying at it). The buttons it answers with; 0: it dodges.
func answer(_f: Fighter, _b: Bot, _v: Fighter, _slot: int) -> int:
	return 0


## The most health they can have right now.
func most(f: Fighter) -> float:
	return f.whole()


func max_health() -> float:
	return tough if tough > 0.0 else [85.0, 100.0, 125.0][weight]


func heft() -> float:
	return [0.85, 1.0, 1.25][weight]
