extends "res://src/roster/parts/guest.gd"
## League of Legends: a furious little yordle on a cowardly lizard. As long as he rides, the health is hers. When it runs out she bolts and he
## goes on by himself, small, with a pistol and health of his own (last_stand). Every blow he lands then brings back her courage, and with all
## of it she comes back for him. Mounted or not stands in Fighter.mem.foot; the host decides both.

const Rope := preload("res://src/roster/parts/rope.gd")

const GOLD := Color("f0a63a")
const TEAL := Color("4fc9b4")
const HIS := 45.0 ## His own health. It never comes back in the same life.
const LEAST := 12.0 ## ...but he never climbs down with less.
const HERS := 55.0 ## What she has when she comes back.
const SMALL := 0.62
const COMES := 0.65 ## Seconds from the whistle until he is in the saddle.
const TUG := 1.3 ## Seconds from the trap to the yank...
const LONG := 13.0 ## ...unless they are further away than the rope is long, in metres.
const JOUST := 26.0
const AGAIN := 3.0 ## Seconds in which he can joust back.
const REST := 7.0
const FIRST := 1001
const SECOND := 1002
const HACK := 7.0 ## Damage of the axe from the saddle...
const CHOP := 4.2 ## ...and on foot.
const MAD := Color("ff5a30")
const PLAIN := 100 ## What version() calls the blows of the axe: from here on the usual ones...
const WILD := 200 ## ...and from here on the four of his passive.
const BRAVE := {"chop": 0.08, "wild": 0.08, "wildest": 0.15, "pellet": 0.05} ## How much of her courage a hit brings back.

var foot_attack: Array[Move] = []
var wild_attack: Array[Move] = []
var pistol: Move
var back_again: Move


func setup() -> void:
	guest("Kled", "The Cantankerous Cavalier. And Skaarl.", "Brawler", Weight.MEDIUM, GOLD, 2.1, 0.6)
	tough = 90.0
	speed = 9.0
	voice_db = -7.0 # His recordings are that much louder than everybody else's.
	sounds = {"punch": "sfx/kled/cut", "punch_heavy": "sfx/kled/rip_big", "launch": "", "dash": "sfx/kled/joust", "whoosh": "", "jump": "sfx/kled/saddle", "land": "sfx/kled/land", "step": "", "ult_start": ""}
	attack = [_hack(0), _hack(1), _kick()]
	foot_attack = [_chop(0), _chop(1)]
	for i in 4:
		wild_attack.append(_wild(i))
	special = _beartrap()
	pistol = _pistol()
	trick = _joust(false)
	back_again = _joust(true)
	power = _frenzy()
	gadget = _juice()
	ult = _charge()
	for m: Move in attack + foot_attack + [special, trick, back_again]: # Whoever these kill falls down on the spot.
		m.drops = true


func make_body() -> Body:
	return KledBody.new()


func dress(f: Fighter, body: Body) -> void:
	var jug := _jug()
	jug.visible = false
	body.add_child(jug)
	f.set_meta("jug", jug)
	(body as KledBody).jug = jug


func pick(f: Fighter, slot: int, step: int) -> Move:
	var foot: bool = f.mem.has("foot")
	match slot:
		0:
			if step >= WILD or (step < PLAIN and f.mem.has("wild")): # Below PLAIN somebody only asks what the button would do now.
				return wild_attack[(step - WILD) % 4 if step >= WILD else _nth(f)]
			step = step - PLAIN if step >= PLAIN else step
			return foot_attack[step % 2] if foot else attack[step % 3]
		1: return pistol if foot else special
		2: return back_again if step == SECOND or (step != FIRST and f.mem.has("again")) else trick
	return super(f, slot, step)


## Which of the four wild blows is next.
static func _nth(f: Fighter) -> int:
	return clampi(4 - int(f.mem.wild.left), 0, 3)


## Whether the axe is wild, and which of the two jousts it is, in the words of whoever plays him: elsewhere the time for it may already be up.
func version(f: Fighter, slot: int, step: int) -> int:
	if slot == 0:
		return WILD + _nth(f) if f.mem.has("wild") else PLAIN + step
	return step if slot != 2 else SECOND if f.mem.has("again") else FIRST


func string(f: Fighter) -> Array:
	return foot_attack if f.mem.has("foot") else attack


func ready(f: Fighter, slot: int) -> bool:
	return not (f.mem.has("foot") and slot in [2, 3]) # Those are hers.


## The hits he has left while he is wild.
func stage(f: Fighter, slot: int) -> Vector2i:
	return Vector2i(int(f.mem.wild.left), 4) if slot == 4 and f.mem.has("wild") else Vector2i.ZERO


func pool(f: Fighter) -> Array:
	if not f.mem.has("foot"):
		return []
	var out: Array = ["SKAARL'S COURAGE", float(f.mem.get("brave", 0.0)), TEAL]
	if f.mem.has("comes"):
		out.append("HERE SHE COMES")
	return out


# --- With her and without ----------------------------------------------------------------------------------------------

func last_stand(f: Fighter) -> bool:
	return not f.mem.has("foot") and f.global_position.y > f.arena.map.kill_y + 3.0


func told(f: Fighter, what: String, a: Vector3, _b: Vector3) -> void:
	match what:
		"last_stand":
			f.mem.foot = true
			f.mem.brave = 0.0
			f.mem.bail = 3 # Ticks: the hit that did it still has to arrive.
			f.mem.erase("again")
			f.safe = 0.6
			f.buff("bail", 0.35, {"deathless": true})
			_let_loose(f)
		"wild":
			f.mem.wild = {"left": 4, "for": WILD_FOR}
			f.buff("wild", WILD_FOR + 0.6, {"color": MAD})
			Sfx.at("sfx/kled/frenzy", f.center(), -2.0)
			if a.x < 0.6:
				Sfx.voice(f, id, "frenzy")
		"calm":
			f.mem.erase("wild")
			f.unbuff("wild")
			f.cooldowns[4] = WILD_REST
			f.cooldown_full[4] = WILD_REST
		"whistle":
			f.mem.comes = COMES
			f.mem.brave = 1.0
			KledBody.lizard(f, Basis(Vector3.UP, f.facing) * Vector3.FORWARD, true, COMES)
			Sfx.at("sfx/kled/coming", f.center(), 0.0)
			Sfx.voice(f, id, "back")
			f.arena.fx.word("SKAARL!", f.top() + Vector3.UP * 0.4, TEAL, 1.2, 0.9)
		"remount":
			if not f.mem.has("foot"):
				return
			f.mem.own = maxf(f.health, LEAST)
			for k in ["foot", "comes", "brave"]:
				f.mem.erase(k)
			f.unbuff("foot")
			f.stop_cast()
			f.safe = maxf(f.safe, 0.4)
			f.cooldowns[2] = 0.0
			f.body.play(KledBody.act("Mount_On_To_Run", 0.5, 0.0, 0.6))
			f.body.squash(-0.3)
			f.arena.fx.ring(f.global_position + Vector3.UP * 0.1, 3.0, TEAL, 0.35)
			f.arena.fx.dust(f.global_position, 20)
			Sfx.at("sfx/kled/mount", f.center(), 0.0)


## Every machine, a moment after her health ran out: she is gone, he sits on the floor.
func _bail(f: Fighter) -> void:
	f.mem.erase("bail")
	f.stop_cast()
	f.buff("foot", 9999.0, {"size": SMALL, "speed": 0.95})
	KledBody.lizard(f, Basis(Vector3.UP, f.facing) * Vector3(0.45, 0, 1.0), false, 1.5)
	f.body.play(KledBody.act("Spell3", 0.5, 0.4, 0.95))
	f.arena.fx.dust(f.global_position, 20)
	f.arena.fx.word("SKAARL BOLTS!", f.top() + Vector3.UP * 0.5, TEAL, 1.2, 1.1)
	Sfx.at("sfx/kled/bolt", f.center(), 0.0)
	Sfx.voice(f, id, "flee" if randf() < 0.7 else "alone")
	if f.is_local:
		f.velocity.y = 7.5
	if f.arena.host():
		f.arena.set_health.rpc(f.seat, float(f.mem.get("own", HIS)))


func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if f.mem.has("foot") and BRAVE.has(tag):
		_cheer(f, BRAVE[tag])
	match tag:
		"trap": _snag(f, victim)
		"yank":
			f.arena.fx.dust(victim.global_position, 12)
		"joust":
			if f.cast and f.cast.slot == 2 and f.cast.move != back_again:
				f.mem.again = AGAIN
				f.mem.jousted = victim
				f.cooldowns[2] = 0.0


## Every machine counts it by the hits that count everywhere, and the host says when it is enough.
func _cheer(f: Fighter, much: float) -> void:
	if not f.mem.has("comes"):
		f.mem.brave = minf(float(f.mem.get("brave", 0.0)) + much, 1.0)


func tick(f: Fighter, dt: float) -> void:
	var body := f.body as KledBody
	body.on_foot = f.mem.has("foot") and not f.mem.has("bail")
	body.grown = f.size() / SMALL if f.has_buff("foot") else 1.0
	if f.mem.has("bail"):
		f.mem.bail -= 1
		if f.mem.bail <= 0:
			_bail(f)
	elif f.mem.has("foot"):
		if f.mem.has("comes"):
			f.mem.comes -= dt
			if f.mem.comes <= 0.0 and f.arena.host():
				f.arena.tell.rpc(f.seat, "remount", Vector3.ZERO, Vector3.ZERO)
				f.arena.set_health.rpc(f.seat, HERS)
		elif float(f.mem.get("brave", 0.0)) >= 0.999 and f.arena.host() and f.arena.running():
			f.arena.tell.rpc(f.seat, "whistle", Vector3.ZERO, Vector3.ZERO)
	if f.mem.has("again"):
		f.mem.again -= dt
		if f.mem.again <= 0.0:
			f.mem.erase("again")
			f.cooldowns[2] = REST - AGAIN
			f.cooldown_full[2] = REST
	if f.is_local and f.mem.has("wild"):
		f.mem.wild["for"] -= dt
		if f.mem.wild["for"] <= 0.0 and not (f.cast and f.cast.slot == 0 and f.cast.step >= WILD):
			f.arena.tell.rpc(f.seat, "calm", Vector3.ZERO, Vector3.ZERO)
	_tug(f, dt)
	_steps(f, dt)


## Her claws and his boots, by how far they went.
func _steps(f: Fighter, dt: float) -> void:
	var fast := Vector2(f.velocity.x, f.velocity.z).length()
	if fast < 1.5 or not f.grounded() or f.flag("unseen"):
		return
	f.mem.trod = float(f.mem.get("trod", 0.0)) + fast * dt
	var foot: bool = f.mem.has("foot")
	if f.mem.trod > (1.0 if foot else 1.9 if fast < 12.0 else 2.6):
		f.mem.trod = 0.0
		Sfx.at("sfx/kled/foot_step" if foot else "sfx/kled/step" if fast < 12.0 else "sfx/kled/gallop", f.global_position, -9.0)


func wiped(f: Fighter) -> void:
	_let_loose(f)
	(f.get_meta("jug") as Node3D).visible = false
	(f.body as KledBody).sip = 0.0


# --- Axe ---------------------------------------------------------------------------------------------------------------

func _hack(i: int) -> Move:
	return blow("Axe and Claw", "Two swings of the axe, then Skaarl kicks. Without her: quick little chops that bring back her courage.", "AXE", 0.42, 0.34, 3.0, KledBody.act(["Attack1", "Attack2"][i], 0.42, 0.0, 0.75), {"walk": 0.8, "lunge": 1.6}) \
		.at(0.08, func(c: Cast) -> void: c.sound("hack", -2.0)) \
		.at(0.17, func(c: Cast) -> void:
			c.melee({"dmg": HACK, "knock": 3.0, "reach": 3.0, "arc": 120.0, "tag": "axe", "sound": "sfx/kled/cut"})
			var way := 1.0 if i == 0 else -1.0
			c.fx().slash(c.f, GOLD, 3.0, -70.0 * way, 70.0 * way, 10.0 * way, 0.2, 0.62)
			_temper(c))


func _kick() -> Move:
	return blow("Axe and Claw", "", "AXE", 0.6, 0.5, 2.9, KledBody.act("Crit", 0.6, 0.0, 0.95), {"walk": 0.7, "lunge": 2.2}) \
		.at(0.12, func(c: Cast) -> void: c.sound("kick", -1.0)) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": 9.0, "knock": 11.0, "stun": 0.3, "reach": 2.9, "arc": 100.0, "tag": "kick", "sound": "sfx/kled/kicked"})
			c.fx().dust(c.f.global_position + c.flat() * 1.4, 7, c.flat())
			c.f.body.squash(-0.08)
			_temper(c))


func _chop(i: int) -> Move:
	return blow("Chop Chop", "", "AXE", 0.3, 0.25, 2.1, KledBody.act(["Attack1", "Attack2"][i], 0.3, 0.1, 0.7), {"walk": 0.9, "lunge": 1.6}) \
		.at(0.05, func(c: Cast) -> void: c.sound("foot_hack", -2.0)) \
		.at(0.12, func(c: Cast) -> void:
			c.melee({"dmg": CHOP, "knock": 2.0, "reach": 2.1 / SMALL, "height": 2.4 / SMALL, "arc": 120.0, "tag": "chop", "sound": "sfx/kled/foot_cut"})
			var way := 1.0 if i == 0 else -1.0
			c.fx().slash(c.f, TEAL, 2.1, -60.0 * way, 60.0 * way, 14.0 * way, 0.15, 0.5)
			_temper(c))


# --- Beartrap on a Rope --------------------------------------------------------------------------------------------------

func _beartrap() -> Move:
	return Arts._move("Beartrap on a Rope", "Throws a trap on a rope. Whoever it snaps shut on is yanked to him a moment later, unless they get far enough away.", "TRAP", 6.5, 0.5, 14.0, KledBody.act("Spell1", 0.5, 0.0, 0.37), {"walk": 0.7, "reach_min": 2.0}) \
		.at(0.0, func(c: Cast) -> void:
			if c.rng.randf() < 0.5:
				c.voice("trap")) \
		.at(0.2, func(c: Cast) -> void:
			c.sound("throw")
			c.sound("trap_flies")
			c.f.mem.trap_id = c.id
			var s := c.shoot({"made": _trap.bind(false), "trail": false, "color": GOLD, "speed": 34.0, "life": 0.42, "radius": 0.5, "dmg": 5.0, "knock": 2.0, "stun": 0.1, "tag": "trap", "more": true, "steady": true,
				"buff": ["trapped", TUG, {"speed": 0.7}], "sound": "sfx/kled/snap", "word": "SNAP!"})
			_let_loose(c.f)
			_tie(c.f, s))


## The rope, from the saddle to the trap, or to where that was last. Only looks.
func _tie(f: Fighter, trap: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var r := Rope.make(Rope.links(0.31, 0.06, 0.026, Kit.matte(Color("7d5a38"), 0.95)), 44, 0.27)
	r.taut = true
	var last: Array[Vector3] = [f.center()]
	var rider: WeakRef = weakref(f.body)
	var end: WeakRef = weakref(trap)
	r.from = func() -> Vector3:
		var body: KledBody = rider.get_ref()
		return body.bone("Mount_Neck1" if body.sk.find_bone("Mount_Neck1") >= 0 else "Root") if body and body.is_inside_tree() else last[0]
	r.to = func() -> Vector3:
		var there: Node3D = end.get_ref()
		if there and there.is_inside_tree():
			last[0] = there.global_position
		return last[0]
	f.arena.fx.add_child(r)
	f.set_meta("rope", r)
	r.set_meta("until", f.arena.clock + 0.5)


func _let_loose(f: Fighter) -> void:
	var r: Variant = f.get_meta("rope") if f.has_meta("rope") else null
	if is_instance_valid(r):
		(r as Node).queue_free()
	f.set_meta("rope", null)
	if f.mem.has("caught"):
		if is_instance_valid(f.mem.caught.get("jaws")):
			(f.mem.caught.jaws as Node).queue_free()
		f.mem.erase("caught")


func _snag(f: Fighter, v: Fighter) -> void:
	_let_loose(f)
	if f.mem.has("foot"):
		return
	f.mem.caught = {"v": v, "left": TUG}
	Sfx.at("sfx/kled/rope", v.center(), 0.0)
	var jaws := _trap(true)
	v.body.turner.add_child(jaws)
	jaws.position = Vector3(0, v.def.height * 0.3, 0)
	jaws.scale = Vector3.ONE * clampf(v.radius() * 2.4, 0.9, 2.0)
	f.mem.caught.jaws = jaws
	_tie(f, jaws)


func _tug(f: Fighter, dt: float) -> void:
	if not f.mem.has("caught"):
		var r: Variant = f.get_meta("rope") if f.has_meta("rope") else null
		if is_instance_valid(r) and f.arena.clock > float((r as Node).get_meta("until")):
			_let_loose(f)
		return
	var got: Dictionary = f.mem.caught
	var v: Fighter = got.v
	got.left -= dt
	var apart := f.global_position.distance_to(v.global_position) if is_instance_valid(v) else 99.0
	if not is_instance_valid(v) or not v.alive() or apart > LONG:
		Sfx.at("sfx/kled/rope_off", f.center(), 0.0)
		_let_loose(f)
		return
	if got.left > 0.0:
		return
	if f.is_local:
		var hard := clampf(apart * 1.7, 16.0, 22.0)
		f.arena.report_hit(f, v, {"dmg": 9.0, "knock": hard, "far": hard * 1.2, "lift": 0.34, "melee": false, "tag": "yank", "word": "YANK!", "sound": "sfx/kled/yank", "last": true, "drops": true}, f.global_position - v.global_position, 1, int(f.mem.get("trap_id", 0)))
	_let_loose(f)


## Two iron jaws full of teeth, on a plate. Open they lie flat, shut they stand up against each other.
static func _trap(shut: bool) -> Node3D:
	var iron := Kit.matte(Color("6d6a68"), 0.45)
	iron.metallic = 0.8
	var parts := [Kit2.part(Kit2.tube(0.12, 0.12, 0.04, 12), iron)]
	for side: float in [-1.0, 1.0]:
		var jaw := Node3D.new()
		for i in 12:
			var from := Vector3(cos(PI * i / 12.0), 0, sin(PI * i / 12.0)) * 0.34
			var to := Vector3(cos(PI * (i + 1) / 12.0), 0, sin(PI * (i + 1) / 12.0)) * 0.34
			var piece := Kit2.part(Kit2.tube(0.026, 0.026, from.distance_to(to) + 0.02, 6), iron, (from + to) * 0.5)
			piece.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
			jaw.add_child(piece)
			if i > 0 and i % 2 == 0:
				jaw.add_child(Kit2.part(Kit2.tube(0.03, 0.0, 0.13, 5), iron, from + Vector3(0, 0.07, 0)))
		jaw.rotation = Vector3(-1.25 if shut else -0.25, 0.0 if side > 0.0 else PI, 0)
		parts.append(jaw)
	return Kit2.group(parts)


# --- Pocket Pistol -------------------------------------------------------------------------------------------------------

func _pistol() -> Move:
	return Arts._move("Pocket Pistol", "On foot: five pellets, and the recoil carries him backward. Each one that hits brings back some of Skaarl's courage.", "GUN", 4.0, 0.45, 8.0, KledBody.act("Spell1", 0.45, 0.0, 0.37), {"walk": 0.6}) \
		.at(0.18, func(c: Cast) -> void:
			c.sound("pistol")
			var from := c.f.muzzle(0.9, 0.2)
			for i in 5:
				c.shoot({"look": "bolt", "from": from, "color": GOLD, "scale": 0.7, "speed": 62.0, "life": 0.22, "radius": 0.22, "spread": 0.0 if i == 0 else 7.0, "dmg": 3.2, "knock": 3.0, "tag": "pellet", "flurry": true, "sound": "sfx/kled/pellet"})
			c.fx().burst(from, {"count": 12, "dir": c.aim(), "spread": 22.0, "speed": 8.0, "color": Color(3.0, 1.8, 0.7), "size": 0.18, "life": 0.12, "gravity": 0.0})
			c.fx().smoke(from, 0.5, Color(0.7, 0.68, 0.64, 0.4), 8, 0.7)
			c.dash(-c.flat() * 12.0, 0.22)
			c.hop(4.0))


# --- Jousting --------------------------------------------------------------------------------------------------------------

func _joust(again: bool) -> Move:
	return Arts._move("Jousting", "A charge straight through people. If it hits, he can turn round and do it again.", "JOUST", REST, 0.62, 8.5, KledBody.act("Spell3", 0.62, 0.12, 1.05), {"walk": 0.3, "turn": false, "reach_min": 1.0}) \
		.at(0.0, func(c: Cast) -> void:
			var way := c.flat()
			var v: Variant = c.f.mem.get("jousted")
			if again and is_instance_valid(v) and (v as Fighter).alive() and c.f.global_position.distance_to(v.global_position) < 14.0:
				way = ((v.global_position - c.f.global_position) * Vector3(1, 0, 1)).normalized()
			c.f.mem.erase("again")
			c.data.way = way if way != Vector3.ZERO else c.flat()
			c.f.facing = atan2(-c.data.way.x, -c.data.way.z)
			c.sound("saddle", -2.0)) \
		.at(0.16, func(c: Cast) -> void:
			c.dash(c.data.way * JOUST, 0.35, false)) \
		.during(0.16, 0.52, func(c: Cast, _dt: float) -> void:
			c.blast({"at": c.f.center() + c.data.way * 0.8, "radius": 1.5, "dmg": 6.0, "knock": 6.0, "stun": 0.35, "tag": "joust", "dir": c.data.way, "sound": "sfx/kled/jousted"}))


# --- Violent Tendencies ------------------------------------------------------------------------------------------------------

const WILD_REST := 7.5 ## Seconds from the end of it until it is ready again.
const WILD_FOR := 4.0 ## Seconds he has for his four hits.
const WILD_LAST := 8.0 ## More damage for the fourth.

## Works by itself: with the axe he sets it off (see _temper), and it changes what the axe does (see pick).
func _frenzy() -> Move:
	return Move.new("Violent Tendencies", "Always on: when it is ready, his next axe hit sets him off. The four after it come twice as fast, and the last sends people flying.") \
		.with({"cooldown": WILD_REST, "passive": true, "reach": 3.1, "icon": "MAD"})


## After every blow with the axe, on the machine that plays him: whether it sets him off, or was one of the four. Only hits count, and one blow
## is one hit however many people it meets.
func _temper(c: Cast) -> void:
	var f := c.f
	if not c.mine() or c.landed == 0:
		return
	if f.mem.has("wild"):
		if c.step >= WILD:
			f.mem.wild.left -= 1
			if f.mem.wild.left <= 0:
				c.arena.tell.rpc(f.seat, "calm", Vector3.ZERO, Vector3.ZERO)
	elif f.cooldowns[4] <= 0.0:
		c.arena.tell.rpc(f.seat, "wild", Vector3(c.rng.randf(), 0, 0), Vector3.ZERO)


## One of the four. Its hits count as those of slot 4, because no basic attack can launch anybody (Arena._weigh).
func _wild(i: int) -> Move:
	var last := i == 3
	var way := 1.0 if i % 2 == 0 else -1.0
	return blow("Violent Tendencies", "", "MAD", 0.5 if last else 0.28, 0.42 if last else 0.21, 3.1, KledBody.act("Spell2_%d" % (i + 1), 0.46 if last else 0.22, 0.0, 0.9 if last else 0.52), {"walk": 0.9, "lunge": 2.0, "drops": not last}) \
		.at(0.01, func(c: Cast) -> void: c.sound("wild%d" % (i + 1), -1.0)) \
		.at(0.16 if last else 0.12, func(c: Cast) -> void:
			var foot: bool = c.f.mem.has("foot")
			var k := 0.85 / SMALL if foot else 1.0
			c.melee({"dmg": (CHOP if foot else HACK) + (WILD_LAST if last else 0.0), "knock": 18.0 if last else 1.5, "lift": 0.45, "stun": 0.2, "reach": 3.1 * k, "height": 2.4 * k, "arc": 130.0, "slot": 4, "flurry": not last, "tag": "wildest" if last else "wild",
				"sound": "sfx/kled/rip_big" if last else "sfx/kled/rip"})
			c.fx().slash(c.f, MAD, 3.1 * k * c.f.size(), -80.0 * way, 80.0 * way, 75.0 if last else 18.0 * way, 0.26 if last else 0.16, 0.6)
			c.f.body.squash(-0.14 if last else -0.06)
			_temper(c))


# --- Mushroom Juice ------------------------------------------------------------------------------------------------------------

func _juice() -> Move:
	return Arts._move("Mushroom Juice", "A swig from the jug: faster feet and a faster axe for five seconds. On foot it gives Skaarl courage as well.", "JUICE", 16.0, 1.15, 14.0, KledBody.act("Idle3", 1.15, 0.0, 1.15), {"walk": 0.6}) \
		.at(0.0, func(c: Cast) -> void: (c.f.get_meta("jug") as Node3D).visible = true) \
		.during(0.0, 1.1, func(c: Cast, _dt: float) -> void: (c.f.body as KledBody).sip = smoothstep(0.0, 0.25, c.t) * smoothstep(1.1, 0.9, c.t)) \
		.every(0.35, 0.25, 2, func(c: Cast, _i: int) -> void: c.sound("gulp", -3.0)) \
		.at(0.85, func(c: Cast) -> void:
			c.voice("juice")
			c.f.buff("juice", 5.0, {"speed": 1.2, "quick": 1.25, "color": TEAL})
			if c.f.mem.has("foot"):
				_cheer(c.f, 0.3)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.0, TEAL, 0.35)
			c.fx().burst(c.f.head_point(), {"count": 14, "speed": 3.5, "color": Color(TEAL, 0.8), "size": 0.1, "life": 0.6, "gravity": -2.0})) \
		.after(func(c: Cast) -> void:
			(c.f.body as KledBody).sip = 0.0
			(c.f.get_meta("jug") as Node3D).visible = false)


## A stone jug with a cork's worth of mushroom on the label.
static func _jug() -> Node3D:
	var clay := Kit.matte(Color("a56a3c"), 0.6)
	var glaze := Kit.matte(Color("e6d8b8"), 0.4)
	return Kit2.group([Kit2.part(Kit2.tube(0.085, 0.1, 0.15), clay), Kit2.part(Kit2.tube(0.1, 0.035, 0.07), glaze, Vector3(0, 0.11, 0)), Kit2.part(Kit2.tube(0.032, 0.038, 0.05), glaze, Vector3(0, 0.17, 0)),
		Kit2.part(Kit2.tube(0.018, 0.022, 0.05), glaze, Vector3(0, 0.0, 0.1)), Kit2.part(Kit2.ball(0.042), Kit.matte(Color("c8322c")), Vector3(0, 0.035, 0.092))])


# --- Chaaaaaaaarge!!! ------------------------------------------------------------------------------------------------------------

const WINDS := 0.5
const RUNS := 4.4
const SLOW := 11.25 ## m/s as they set off...
const FAST := 20.25 ## ...and once she has got going.
const TURNS := 3.25 ## Radians a second.

func _charge() -> Move:
	var m := Arts.ult(Arts._move("Chaaaaaaaarge!!!", "Rides down everybody in the way. The longer the run, the harder it hits. Aim to steer; she turns slowly.", "CHARGE", 0.0, WINDS + RUNS + 0.3, 20.0, KledBody.act("Spell4_Into", WINDS, 0.4, 1.53), {"walk": 0.0, "turn": false, "reach_min": 3.0}))
	return Arts.shout(m, "CHAAAAAAAARGE!!!", 0.0, 1.5) \
		.at(0.0, func(c: Cast) -> void:
			c.data.way = c.flat()
			c.f.facing = c.f.intent.yaw
			c.voice("charge")
			c.sound("charge")
			c.f.buff("charge", WINDS + RUNS + 0.1, {"taken": 0.6, "color": GOLD})) \
		.during(0.0, WINDS, func(c: Cast, _dt: float) -> void: # Until she is off, he may still turn her.
			c.data.way = c.flat()
			c.f.facing = c.f.intent.yaw) \
		.at(WINDS, func(c: Cast) -> void:
			c.sound("charge_run")
			c.f.body.play(KledBody.act("Spell4", RUNS, 0.0, RUNS * 1.7 * 0.75))) \
		.at(WINDS + 2.9, func(c: Cast) -> void: c.sound("charge_run", -1.0)) \
		.during(WINDS, WINDS + RUNS, func(c: Cast, dt: float) -> void:
			var x := clampf((c.t - WINDS) / 1.1, 0.0, 1.0)
			var way: Vector3 = c.data.way
			var off := way.signed_angle_to(c.flat(), Vector3.UP)
			way = way.rotated(Vector3.UP, clampf(off, -TURNS * dt, TURNS * dt)).normalized()
			c.data.way = way
			c.f.facing = atan2(-way.x, -way.z)
			c.dash(way * lerpf(SLOW, FAST, x), 0.1, false)
			c.blast({"at": c.f.center() + way * 1.1, "radius": 1.9, "dmg": lerpf(22.0, 40.0, x), "knock": lerpf(18.0, 26.0, x), "lift": 0.5, "tag": "ram", "dir": way, "word": "TRAMPLED!" if x > 0.6 else "", "sound": "sfx/kled/ram"})
			if int(c.t * 60.0) % 4 == 0:
				c.fx().dust(c.f.global_position, 4, -way)
				c.fx().burst(c.f.center() + way * 1.2, {"count": 5, "dir": -way, "spread": 28.0, "speed": 10.0, "color": Color(GOLD, 0.8), "size": 0.07, "stretch": 7.0, "life": 0.25, "gravity": 0.0, "box": 0.8})) \
		.at(WINDS + RUNS, func(c: Cast) -> void:
			c.f.body.play(KledBody.act("Spell4_OutAttack", 0.3, 0.1, 0.8))) \
		.after(func(c: Cast) -> void: c.f.unbuff("charge"))


# --- Computer players --------------------------------------------------------------------------------------------------------------

func habits(f: Fighter, b: Bot) -> void:
	if f.mem.has("foot"):
		b.from[1] = Vector2(0.0, 7.5)
		b.want[1] = 2.0
		if float(f.mem.get("brave", 0.0)) < 0.7:
			b.want[5] = 2.0
			if b.near > 6.0:
				b.anywhere.append(5)
		if f.has_buff("bail") or f.mem.has("comes"): # Stays out of it until she is there.
			b.keep = Vector2(5.0, 9.0)
		return
	b.from[1] = Vector2(3.0, 12.5)
	b.want[1] = 1.4 if b.goal and b.shy(b.goal) else 1.0
	b.want[2] = 4.0 if f.mem.has("again") else 1.2
	b.from[2] = Vector2(0.0, 13.0) if f.mem.has("again") else Vector2(2.0, 8.5)
	b.from[3] = Vector2(5.0, 22.0)
	b.want[5] = 1.0 if b.far < 12.0 else 0.0
	if f.cast and f.cast.slot == 3 and b.goal:
		b.stick()
		b.look = b.at(b.goal) + b.goal.center() - b.goal.global_position + (b.seen(b.goal)[2] as Vector3) * 0.2
		if not b.floor_at(Intent.dir_of(f.facing, 0.0) * 9.0): # The run is longer than most floors: back to the middle of it.
			b.look = Vector3(0, f.center().y, 0)
