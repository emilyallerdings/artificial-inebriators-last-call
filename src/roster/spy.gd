extends "res://src/roster/parts/guest.gd"
## The Spy from Team Fortress 2. The model is the owner's (2026-12-29, tools/import/fit_spy.py), and so is the list of what he can do;
## his things are made in tools/import/make_spy_tools.py.

const Pistol := preload("res://src/roster/parts/pistol.gd")
const Sight := preload("res://src/roster/trickshot.gd")
const Photos := preload("res://src/roster/parts/spy_photos.gd")
const Smokes := preload("res://src/roster/parts/spy_smokes.gd")
const Disguise := preload("res://src/roster/parts/disguise.gd")
const Outline := preload("res://src/roster/parts/spy_outline.gd")
const Face := preload("res://src/roster/parts/spy_face.gd")
const RED := Color("c8433f")
const SMOKE := Color(0.62, 0.42, 0.42, 0.4)
const SFX := "sfx/spy/"

## The basic attack: a revolver, and a knife for whoever is close. What a click turns out to be is worked out by the owner and goes to everybody as its step.
const SHOT := 500
const KNIFE := 1000 ## Which cut of the string on top.
const STAB := 2000 ## The knife into somebody's back.
const CLOSE := 2.6 ## From here on he takes the knife.
const BULLET := 6.0
const SLICE := 7.0
const THRUST := 10.0
const BEHIND := 2.0 ## Times as much from behind.
const TURNED := 0.35 ## How much they have to look the way he comes from (cosine): 70 degrees to either side.
const FIRES := 0.1

const MASK := "Disguise"
const CLOAK := "Cloaked"
const HIDDEN := 8.0
const REWIND := 12.0 ## The watch, from the moment he can be seen again.

const WIDE := 4.5 ## The folder: metres.
const STUN := 1.5

## The ultimate: when it is settled who, when he steps out behind them, and when he stabs.
const GONE := "Behind you"
const MARK := 0.3
const OUT := 0.8
const HIT := 1.06
const FAR := 25.0
const TIMES := 8.0 ## As much as a thrust. Out of a disguise it stops at 120, the most a single hit counts for online.

const _STANCE := {"hips": Vector3(0, -14, 0), "spine": Vector3(9, -4, 0), "chest": Vector3(5, 4, 0), "head": Vector3(-9, 12, 0), "arm_r": Vector3(34, 14, 0), "fore_r": Vector3(74, 0, 0), "arm_l": Vector3(20, 20, 0), "fore_l": Vector3(84, 0, 0),
	"leg_l": Vector3(22, 6, 6), "leg_r": Vector3(-12, 9, 20), "shin_l": Vector3(28, 0, 0), "shin_r": Vector3(26, 0, 0), "hips_at": Vector3(0, -0.06, 0), "fist_l": Vector3(0.45, 0, 0), "fist_r": Vector3(1, 0, 0)}
## A back within reach: the knife goes up.
const _POISED := {"arm_r": Vector3(118, 34, 0), "fore_r": Vector3(104, 0, 0), "chest": Vector3(4, -14, 0), "head": Vector3(-8, 26, 0)}


func setup() -> void:
	guest("SPY", "Right behind you.", "Trickster", Weight.MEDIUM, RED, 1.86, 0.4)
	speed = 9.0
	stance = _STANCE
	gait = {"stride": 2.5, "lean": 14.0, "twist": 7.0, "sway": 2.0, "arm": 34.0, "elbow": 84.0, "spread": 14.0}
	sounds = {"punch": "sfx/koishi/prick", "punch_heavy": "sfx/koishi/knife"}
	_gun = _revolver()
	_cuts = [_slice(0), _slice(1), _thrust()]
	_back = _backstab()
	attack = [_gun, _cuts[0], _cuts[1], _cuts[2], _back]
	for m: Move in attack: # Whoever these kill falls down on the spot.
		m.drops = true
	special = _watch()
	_off = _uncloak()
	trick = _kit()
	power = _folder()
	gadget = _cigarette()
	ult = Arts.tune(Arts.ult(_behind_you()), "ult_spy", 3.4)


var _gun: Move
var _cuts: Array[Move] = []
var _off: Move
var _back: Move


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("knife", body.attach("spy_knife", "DEF-hand.R", "blade", Vector3(0, 0, 0.02)))
	body.attach("spy_watch", "DEF-hand.L", "blade", Vector3(-0.115, 0.02, 0), Vector3(0, 90, 0), 1.15)
	var gun := Pistol.arm(f, body, "spy_revolver", Vector3(0, 0.079, 0.272), {"fire": [0], "free_left": [0, 1, 2, 3, 4, 5], "fires_at": FIRES, "jump": 2.0, "_left": 0.0})
	f.set_meta("revolver", gun)
	tuck_away(f, "gun", gun.piece)
	f.set_meta("face", Face.on(f, body))
	f.set_meta("own", body)
	Smokes.first(body)


# --- The knife -------------------------------------------------------------------------------------------------------

const LABEL := "Revolver / Trickstab"
const INFO := "A shot from afar, the knife from close up. Everything counts double from behind: when the knife goes up, somebody has their back to you."
const DRAWN := {"spine": [6, -8], "chest": [4, -40], "head": [-6, 40], "arm_r": [66, 74], "fore_r": 66, "arm_l": [44, 10], "fore_l": 70}
const ACROSS := {"spine": [12, 8], "chest": [8, 36], "head": [-14, -36], "arm_r": [86, -34], "fore_r": 26, "arm_l": [-14, 30], "fore_l": 50}
const WOUND := {"spine": [8, 10], "chest": [4, 44], "head": [-8, -44], "arm_r": [80, -48], "fore_r": 84, "arm_l": [-10, 26], "fore_l": 60}
const BACKHAND := {"spine": [10, -6], "chest": [6, -30], "head": [-12, 30], "arm_r": [84, 56], "fore_r": 10, "arm_l": [40, 14], "fore_l": 74}
const PULLED := {"spine": [0, -12], "chest": [0, -36], "head": [-2, 40], "arm_r": [-34, 16], "fore_r": 118, "arm_l": [62, 4], "fore_l": 40, "fist_l": 0.2}
const LUNGED := {"spine": [22, 10], "chest": [12, 34], "head": [-28, -34], "arm_r": [92, -6], "fore_r": 2, "arm_l": [-40, 24], "fore_l": 40, "hips": [6, 0, 0], "hips_at": [0, -0.18, 0.2], "leg_l": [62, 5, 0], "shin_l": 70, "foot_l": -4, "leg_r": [-40, 8, 14], "shin_r": 12, "foot_r": 30}
const RAISED := {"spine": [-4, -10], "chest": [-8, -26], "head": [-2, 30], "arm_r": [158, 26], "fore_r": 88, "arm_l": [70, 10], "fore_l": 40, "fist_l": 0.1}
const BURIED := {"spine": [24, 8], "chest": [20, 22], "head": [-26, -20], "arm_r": [66, -14], "fore_r": 18, "arm_l": [96, 8], "fore_l": 26, "fist_l": 0.4, "hips_at": [0, -0.1, 0.12], "leg_l": [44, 5, 0], "shin_l": 46, "leg_r": [-26, 8, 14], "shin_r": 14, "foot_r": 24}


func _slice(i: int) -> Move:
	var a: Dictionary = [DRAWN, WOUND][i]
	var b: Dictionary = [ACROSS, BACKHAND][i]
	var clip := Clip.make(0.38, [[0.0, {}], [0.07, a], [0.13, b, "in"], [0.22, b], [0.38, {}]])
	return blow(LABEL, INFO, "KNIFE", 0.38, 0.27, 2.2, clip, {"lunge": 2.4}) \
		.at(0.07, func(c: Cast) -> void: c.sound("sfx/frank/swish", -5.0, 1.25)) \
		.at(0.12, func(c: Cast) -> void:
			_cut(c, 2.4, 100.0, {"dmg": SLICE, "knock": 2.5, "lift": 0.3})
			c.fx().slash(c.f, Color(1.0, 0.93, 0.9), 2.0, -60.0 if i == 0 else 60.0, 60.0 if i == 0 else -60.0, 10.0 if i == 0 else -8.0, 0.14, 0.72, 0.4))


func _thrust() -> Move:
	var clip := Clip.make(0.56, [[0.0, {}], [0.1, PULLED], [0.18, LUNGED, "in"], [0.32, LUNGED], [0.56, {}]])
	return blow(LABEL, INFO, "KNIFE", 0.56, 0.4, 2.3, clip, {"lunge": 3.0}) \
		.at(0.1, func(c: Cast) -> void: c.sound("sfx/frank/swish", -3.0, 1.0)) \
		.at(0.17, func(c: Cast) -> void:
			_cut(c, 2.7, 80.0, {"dmg": THRUST, "knock": 10.5, "lift": 0.35, "sound": "sfx/koishi/knife"})
			_streak(c))


## The line a thrust leaves in the air.
static func _streak(c: Cast) -> void:
	var from := c.f.muzzle(0.9, 0.12)
	c.fx().beam(from, from + c.aim() * 1.5, Color(1.0, 0.92, 0.88), 0.016, 0.1)


func _backstab() -> Move:
	var clip := Clip.make(0.6, [[0.0, RAISED], [0.08, RAISED], [0.13, BURIED, "in"], [0.36, BURIED], [0.6, {}]])
	return blow(LABEL, INFO, "KNIFE", 0.6, 0.42, CLOSE, clip, {"lunge": 2.2}) \
		.at(0.05, func(c: Cast) -> void: c.sound("sfx/frank/swish", -2.0, 0.8)) \
		.at(0.13, func(c: Cast) -> void: _cut(c, 2.8, 90.0, {"dmg": THRUST, "knock": 6.0, "lift": 0.2, "stun": 0.35, "sound": "sfx/koishi/knife"}))


## The knife: everybody in a wedge in front, and twice as much for those who have their back to him.
static func _cut(c: Cast, reach: float, arc: float, o: Dictionary) -> void:
	if not c.mine():
		return
	var ahead := c.flat()
	for v in c.arena.targets(c.f):
		var d := v.global_position - c.f.global_position
		if absf(d.y) > 2.4 or c.arena.wall_between(c.f.center(), v.center()):
			continue
		d.y = 0.0
		if d.length() - v.radius() > reach or (d.length() > 0.9 and ahead.angle_to(d) > deg_to_rad(arc) * 0.5):
			continue
		c.hit(v, _from_behind(v, d, o))
	c.arena.whack(c.f, c.f.global_position + ahead * reach * 0.6 + Vector3.UP, reach * 0.75, o)


## The same hit, or what it is worth on somebody's back. way: where it is going.
static func _from_behind(v: Fighter, way: Vector3, o: Dictionary) -> Dictionary:
	return o.merged({"dmg": o.dmg * BEHIND, "tag": "stab"}, true) if _back_to(v, way) else o


static func _back_to(v: Fighter, way: Vector3) -> bool:
	return (Basis(Vector3.UP, v.facing) * Vector3.FORWARD).dot((way * Vector3(1, 0, 1)).normalized()) > TURNED


## Whoever is in front of him and close enough for the knife; backs: only with their back to him. null: nobody.
static func close_by(f: Fighter, backs := false) -> Fighter:
	var look := f.aim() * Vector3(1, 0, 1)
	var best: Fighter = null
	var near := INF
	for v in f.arena.enemies(f):
		if not v.alive() or v.untouchable() or v.state == Fighter.S.LAUNCHED:
			continue
		var to := v.global_position - f.global_position
		if absf(to.y) > 1.6:
			continue
		to.y = 0.0
		var gap := to.length() - v.radius()
		if gap > CLOSE or gap >= near or to.length() < 0.05 or look.angle_to(to) > deg_to_rad(55.0):
			continue
		if (backs and not _back_to(v, to)) or f.arena.wall_between(f.center(), v.center()):
			continue
		best = v
		near = gap
	return best


func version(f: Fighter, slot: int, step: int) -> int:
	match slot:
		0: return STAB if close_by(f, true) else KNIFE + step % 3 if close_by(f) else SHOT
		1: return 1 if f.has_buff(CLOAK) else 0
		2: return _whom(f)
	return step


func pick(f: Fighter, slot: int, step: int) -> Move:
	match slot:
		0:
			if step < SHOT: # Nobody has decided yet: the one it would be now.
				step = version(f, 0, step) if is_instance_valid(f) and f.arena and f.is_inside_tree() else SHOT
			return _back if step >= STAB else _cuts[(step - KNIFE) % 3] if step >= KNIFE else _gun
		1: return _off if step == 1 or (is_instance_valid(f) and f.has_buff(CLOAK)) else special
	return super(f, slot, step)


## Nobody attacks while they are invisible.
func ready(f: Fighter, slot: int) -> bool:
	match slot:
		0, 4: return not f.has_buff(CLOAK)
		2: return _whom(f) != f.seat
		3: return not f.has_buff(CLOAK) and _prey(f) != null
	return true


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super(f, v, tag)
	if tag != "stab":
		return
	Sfx.at("sfx/koishi/cut_hit", v.center(), -3.0, 0.85)
	f.arena.fx.burst(v.center() + Vector3.UP * 0.2, {"count": 18, "dir": (v.center() - f.center()).normalized(), "spread": 40.0, "speed": 6.0, "color": Color("a01818"), "add": false, "size": 0.08, "life": 0.6, "gravity": 12.0})
	f.get_meta("face").glad = 2.5
	if randf() < 0.3:
		Sfx.voice(f, id, "stab")


func brags(f: Fighter, _kills: int) -> bool:
	f.get_meta("face").glad = 3.0
	return true


# --- The revolver ----------------------------------------------------------------------------------------------------

func _revolver() -> Move:
	var clip := Clip.make(0.56, [[0.0, {}], [0.06, {"chest": [2, -24], "head": [-6, 34], "arm_l": [-10, 22], "fore_l": 80}], [0.46, {"chest": [2, -24], "head": [-6, 34], "arm_l": [-10, 22], "fore_l": 80}, "line"], [0.56, {}]])
	return Arts.wield(Move.new(LABEL, INFO).time(0.56, 0.5) \
		.with({"reach": 24.0, "icon": "GUN", "walk": 0.85, "anim": clip}) \
		.at(FIRES, func(c: Cast) -> void:
			var from: Vector3 = c.f.get_meta("revolver").muzzle()
			c.fx().burst(from, {"count": 3, "dir": c.aim(), "spread": 12.0, "speed": 5.0, "color": Color(3.0, 1.9, 0.7), "size": 0.24, "life": 0.06, "gravity": 0.0})
			c.fx().light(from, Color("ffc870"), 5.0, 5.0, 0.08)
			c.sound("sfx/test_gunner/revolver", -7.0, 1.08)
			if c.mine():
				_shoot(c)), "gun", "knife")


## Owner's machine: where it goes and whom it hits.
static func _shoot(c: Cast) -> void:
	var f := c.f
	var hit := Sight.under_sight(f, Vector2.ZERO, 1.0 if f.bot else 0.6)
	var way: Vector3 = hit.at - hit.from
	if hit.v and not hit.v.untouchable():
		c.hit(hit.v, _from_behind(hit.v, way, {"dmg": BULLET, "knock": 2.5, "lift": 0.25, "melee": false, "bullet": true, "dir": way, "tag": "shot"}))
	f.arena.whack(f, hit.at, 0.4, {"dmg": BULLET, "dir": way, "from_shot": true})
	f.arena.tell.rpc(f.seat, "shot", hit.at, Vector3.ZERO)


# --- The watch -------------------------------------------------------------------------------------------------------

func _watch() -> Move:
	var look := {"spine": [6, -4], "chest": [6, -10], "head": [16, 14], "arm_l": [58, -26], "fore_l": 92, "arm_r": [30, -6], "fore_r": 96}
	return Move.new("Stealth Watch", "Nobody can see you for %d seconds, but you can't attack either. Getting hurt or bumping into somebody shows your outline for a second. Press it again to come out sooner." % int(HIDDEN)) \
		.time(0.4, 0.25).with({"cooldown": 0.6, "reach": 14.0, "icon": "CLOAK", "walk": 0.9, "anim": Clip.make(0.4, [[0.0, {}], [0.12, look], [0.28, look, "line"], [0.4, {}]], {"aims": false})}) \
		.at(0.14, func(c: Cast) -> void:
			c.sound(SFX + "cloak")
			_shimmer(c.f, 26)
			c.f.mem.cloaked = true
			c.f.buff(CLOAK, HIDDEN, {"unseen": true, "vanish": true, "speed": 1.15}))


func _uncloak() -> Move:
	return Move.new("Stealth Watch", special.info).time(0.2, 0.12).with({"cooldown": REWIND, "reach": 14.0, "icon": "SEEN", "walk": 1.0}) \
		.at(0.0, func(c: Cast) -> void: c.f.unbuff(CLOAK))


static func _shimmer(f: Fighter, count: int) -> void:
	f.arena.fx.burst(f.center(), {"count": count, "speed": 1.4, "color": Color(1.0, 0.42, 0.38), "size": 0.07, "life": 0.5, "gravity": -1.5, "box": 0.5})


func on_hurt(f: Fighter, by: Fighter, dmg: float) -> void:
	super(f, by, dmg)
	if f.has_buff(CLOAK): # A flicker, for whoever has an eye for it.
		_shimmer(f, 12)
		Outline.show(f)


## There he is again, with the sound everybody knows, and the watch has to be wound up.
static func _seen(f: Fighter) -> void:
	f.mem.cloaked = false
	f.cooldowns[1] = REWIND
	f.cooldown_full[1] = REWIND
	Sfx.at(SFX + "uncloak", f.center())
	_shimmer(f, 22)


# --- The disguise ----------------------------------------------------------------------------------------------------

func _kit() -> Move:
	var hide := {"spine": [14, 0], "chest": [12, 0], "head": [18, 0], "arm_l": [96, -24], "fore_l": 112, "arm_r": [96, -24], "fore_r": 112}
	return Move.new("Disguise", "You look like whoever you are aiming at, or else the one closest to you, with their name and health over your head. It lasts until you attack, and that attack deals double damage.") \
		.time(0.5, 0.3).with({"cooldown": 10.0, "reach": 40.0, "icon": "MASK", "walk": 0.8, "anim": Clip.make(0.5, [[0.0, {}], [0.12, hide], [0.26, hide, "line"], [0.5, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound(SFX + "disguise")
			c.fx().smoke(c.f.center(), 0.7, SMOKE, 16, 0.8)) \
		.at(0.2, func(c: Cast) -> void:
			var v := c.arena.by_seat(c.step)
			if v == null or v == c.f:
				return
			c.fx().smoke(c.f.center(), 0.9, SMOKE, 20, 0.8)
			Disguise.put_on(c.f, v)
			c.f.mem.like = v.seat
			c.f.buff(MASK, 99999.0, {"shy": true, "keeps": [1, 2, 5], "damage": 2.0}))


## Whose looks: the seat of whoever he aims at, or of the nearest. His own: there is nobody.
static func _whom(f: Fighter) -> int:
	if is_instance_valid(f.target) and f.target.alive():
		return f.target.seat
	var best := f.seat
	var near := INF
	for v in f.arena.enemies(f):
		var d := v.global_position.distance_to(f.global_position)
		if d < near:
			near = d
			best = v.seat
	return best


func poses_as(f: Fighter) -> Fighter:
	return f.arena.by_seat(f.mem.get("like", -1)) if f.arena and f.has_buff(MASK) and Disguise.on(f) else null


func fools(f: Fighter, by: Fighter) -> bool:
	return poses_as(f) != null and by.last_hit_by != f.seat and by.global_position.distance_to(f.global_position) > 3.5


static func _unmask(f: Fighter) -> void:
	Disguise.take_off(f)
	f.arena.fx.smoke(f.center(), 0.8, SMOKE, 16, 0.7)


## At once, because the attack that gave him away already belongs to his own body.
func came_out(f: Fighter, _id: String) -> void:
	_unmask(f)


# --- The folder ------------------------------------------------------------------------------------------------------

func _folder() -> Move:
	var up := {"spine": [-6, 4], "chest": [-10, 20], "head": [0, -16], "arm_l": [150, 20], "fore_l": 60, "fist_l": 0.6}
	var down := {"spine": [20, -4], "chest": [16, -16], "head": [-20, 14], "arm_l": [48, -6], "fore_l": 8, "fist_l": 0.0}
	return Move.new("Pornography of your Mother", "Throws down a file of photographs. Everybody within %.1f metres of it has to look, and is stunned for %.1f seconds." % [WIDE, STUN]) \
		.time(0.62, 0.45).with({"cooldown": 14.0, "reach": 4.5, "icon": "MOM", "walk": 0.6, "anim": Clip.make(0.62, [[0.0, {}], [0.14, up], [0.22, down, "in"], [0.42, down], [0.62, {}]])}) \
		.at(0.0, func(c: Cast) -> void: c.voice("mother")) \
		.at(0.2, func(c: Cast) -> void:
			var to := c.f.global_position + c.flat() * 1.5
			if c.arena.wall_between(c.f.center(), to + Vector3.UP):
				to = c.f.global_position
			c.data.at = Kit.floor_at(c.arena, to)
			Photos.throw(c, c.f.body.socket("DEF-hand.L").global_position, c.data.at, 0.13)
			c.sound("sfx/frank/swish", -4.0, 0.8)) \
		.at(0.34, func(c: Cast) -> void:
			c.sound("sfx/epic_gamer/bag", 0.0, 1.2)
			c.fx().dust(c.data.at, 6)
			c.fx().ring(c.data.at + Vector3.UP * 0.08, WIDE, Color(1.0, 0.55, 0.6), 0.35)
			c.blast({"at": c.data.at + Vector3.UP * 0.8, "radius": WIDE, "dmg": 0.0, "knock": 0.0, "stun": STUN, "melee": false, "tag": "mother", "sound": ""}))


# --- The cigarettes --------------------------------------------------------------------------------------------------

## As many as he likes. How many he has had in this life stands in mem.smoked, those that still burn in mem.smokes.
func _cigarette() -> Move:
	var lit := {"spine": [6, 0], "chest": [6, 0], "head": [14, 8, 0], "arm_l": [70, -34], "fore_l": 128, "fist_l": 0.6, "arm_r": [30, 6], "fore_r": 84}
	return Move.new("Cigarette", "Lights another one. Each gives back %d health over %d seconds and takes %d off the most health you can have, until you are knocked out. There is no limit to how many fit in your mouth." % [int(Smokes.GIVES), int(Smokes.BURNS), int(Smokes.TAKES)]) \
		.time(0.6, 0.4).with({"cooldown": 1.0, "reach": 40.0, "icon": "CIG", "walk": 0.8, "anim": Clip.make(0.6, [[0.0, {}], [0.14, lit], [0.4, lit, "line"], [0.6, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void: c.sound("sfx/yani/lighter", -3.0)) \
		.at(0.3, func(c: Cast) -> void: Smokes.another(c.f, c.f.get_meta("own")))


func most(f: Fighter) -> float:
	return Smokes.most(f)


func gives_back(f: Fighter) -> float:
	return Smokes.left(f) if f.alive() else 0.0


# --- Always ----------------------------------------------------------------------------------------------------------

func wiped(f: Fighter) -> void:
	super(f)
	Outline.clear(f)
	Disguise.take_off(f)
	Smokes.out(f)
	f.get_meta("knife").visible = true
	f.get_meta("gun").visible = false


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	Smokes.burn(f, dt)
	if f.mem.get("cloaked", false) and not f.has_buff(CLOAK):
		_seen(f)
	if f.has_buff(CLOAK) and f.alive():
		if Outline.touches(f) or f.health < f.mem.get("had", f.health) - 0.01 and f.health < most(f) - 0.01: # Any damage, whoever did it. Smoking away his health is none.
			Outline.show(f)
	else:
		Outline.clear(f)
	f.mem.had = f.health
	Outline.tick(f, dt)
	f.mem.look = f.mem.get("look", 0.0) - dt
	if f.mem.look <= 0.0:
		f.mem.look = 0.05
		var own: Body = f.get_meta("own")
		var up := f.state == Fighter.S.FREE and not f.has_buff(CLOAK) and (f.cast == null or f.cast.slot == 0) and close_by(f, true) != null
		for j: String in _POISED:
			own.stance[j] = _POISED[j] if up else _STANCE[j]


# --- Right Behind You ------------------------------------------------------------------------------------------------

func _behind_you() -> Move:
	var end := HIT + 0.55
	return Move.new("Right Behind You", "Steps out behind whoever you are aiming at, or the nearest within %d metres, and stabs them for %d times the damage. Smoke at their back and the sound of the watch tell them to get away." % [int(FAR), int(TIMES)]) \
		.time(end, end).with({"reach": 18.0, "icon": "SPY", "walk": 0.0, "turn": false, "anim": Clip.make(0.5, [[0.0, {}], [0.14, {"head": [10, -10], "arm_l": [58, -26], "fore_l": 92, "chest": [6, -10]}], [0.5, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.mark = -1
			c.f.mem.out = false) \
		.at(0.2, func(c: Cast) -> void:
			c.sound(SFX + "cloak")
			_vanish(c.f)) \
		.at(MARK, func(c: Cast) -> void:
			if c.mine():
				var v := _prey(c.f)
				c.arena.tell.rpc(c.f.seat, "mark", Vector3(v.seat if v else -1, 0, 0), Vector3.ZERO)) \
		.at(OUT, func(c: Cast) -> void:
			var v := c.arena.by_seat(c.f.mem.get("mark", -1))
			if c.mine() and v and v.alive():
				var at := _at_back(c.arena, v)
				c.arena.tell.rpc(c.f.seat, "out", at, (v.global_position - at) * Vector3(1, 0, 1))) \
		.at(HIT, func(c: Cast) -> void:
			if not c.f.mem.get("out", false):
				return
			c.melee({"dmg": minf(THRUST * TIMES, 120.0 / c.f.stat("damage")), "knock": 9.0, "lift": 0.3, "stun": 0.5, "reach": 2.2, "arc": 120.0, "tag": "stab", "drops": true, "sound": "sfx/koishi/knife"})
			c.fx().slash(c.f, Color(1.0, 0.5, 0.45), 2.3, -70.0, 70.0, 60.0, 0.16)
			c.sound("sfx/frank/swish", 0.0, 0.85)) \
		.during(0.0, HIT + 0.2, _between) \
		.after(func(c: Cast) -> void:
			c.f.mem.mark = -1
			if c.f.has_buff(GONE):
				c.f.unbuff(GONE)
				_shimmer(c.f, 20))


static func _vanish(f: Fighter) -> void:
	f.buff(GONE, 9.0, {"unseen": true, "vanish": true})
	f.arena.fx.smoke(f.center(), 0.8, SMOKE, 14, 0.6)


## Whoever he aims at, or the nearest. null: nobody within reach.
static func _prey(f: Fighter) -> Fighter:
	if is_instance_valid(f.target) and f.target.alive() and f.target.global_position.distance_to(f.global_position) < FAR:
		return f.target
	var best: Fighter = null
	var near := FAR
	for v in f.arena.enemies(f):
		var far := v.global_position.distance_to(f.global_position)
		if v.alive() and far < near and not v.flag("unseen") and v.shut_in() < 0:
			near = far
			best = v
	return best


## Where he steps out: a pace behind them, or as far as the wall or the edge lets him.
static func _at_back(arena: Arena, v: Fighter) -> Vector3:
	var back := Basis(Vector3.UP, v.facing) * Vector3(0, 0, 1.05 + v.radius())
	if arena.wall_between(v.center(), v.center() + back * 1.25) or (v.grounded() and arena.ray(v.center() + back, v.center() + back + Vector3.DOWN * 3.0).is_empty()):
		back = back.normalized() * 0.35
	return v.global_position + back + Vector3.UP * 0.05


## Every tick of it: he hangs where he is, nobody can touch him while he is gone, and smoke gathers behind whoever is next.
static func _between(c: Cast, _dt: float) -> void:
	var f := c.f
	if c.mine():
		f.velocity = Vector3.ZERO
	if not f.has_buff(GONE):
		return
	f.safe = maxf(f.safe, 0.06)
	var v := c.arena.by_seat(f.mem.get("mark", -1))
	if v and v.alive() and Engine.get_physics_frames() % 4 == 0:
		c.fx().smoke(_at_back(c.arena, v) + Vector3.UP * randf_range(0.3, 1.4), 0.35, Color(SMOKE, 0.65), 4, 0.5)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	match what:
		"shot":
			var from: Vector3 = f.get_meta("revolver").muzzle()
			f.arena.fx.beam(from, a, Color(1.6, 1.3, 0.8), 0.03, 0.09)
			f.arena.fx.sparks(a, (from - a).normalized(), Color("ffd9a0"), 6, 7.0)
		"mark":
			f.mem.mark = int(a.x)
			var v := f.arena.by_seat(int(a.x))
			if v:
				Sfx.at(SFX + "uncloak", v.center(), -4.0, 1.5)
		"out":
			f.mem.mark = -1
			if f.cast == null or f.cast.slot != 3:
				return
			f.mem.out = true
			f.unbuff(GONE)
			f.safe = 0.0
			f.global_position = a
			f._net_pos = a
			f.velocity = Vector3.ZERO
			f.facing = atan2(-b.x, -b.z)
			f.intent.yaw = f.facing
			if f.pad:
				f.pad.intent.yaw = f.facing
			f.reset_physics_interpolation()
			f.body.play(_LEAP)
			f.arena.fx.smoke(a + Vector3.UP, 0.7, SMOKE, 12, 0.5)
			f.arena.fx.burst(a + Vector3.UP * 1.75, {"count": 1, "speed": 0.0, "color": Color(3.0, 2.8, 2.6), "size": 0.5, "life": 0.16, "gravity": 0.0}) # The blade catches the light.


static var _LEAP := Clip.make(0.48, [[0.0, RAISED], [HIT - OUT - 0.05, RAISED, "line"], [HIT - OUT, BURIED, "in"], [0.4, BURIED], [0.48, {}]])


# --- Computer players ------------------------------------------------------------------------------------------------

func habits(f: Fighter, b: Bot) -> void:
	var hidden := f.has_buff(CLOAK)
	var hurt := Bot.life(f) < 0.35
	var backs := close_by(f, true) != null
	b.own_way = hidden or f.has_buff(MASK) # Sneaks up on them. With the gun out and nothing on, he keeps off like other shooters.
	b.want = {1: 0.0 if hidden else 2.0 if hurt or b.far > 7.0 else 0.2, 2: 1.6 if b.far > 9.0 and not f.has_buff(MASK) else 0.0, 3: 0.0 if b.goal.untouchable() else 2.0, 4: 2.0 if b.near < 3.8 and b.near > 0.5 else 0.0,
		5: 2.5 if b.near > 7.0 and f.health < most(f) - 14.0 and f.mem.get("smoked", 0) < 5 else 0.0}
	b.from = {0: Vector2(0.0, 30.0), 1: Vector2(0.0, 40.0), 2: Vector2(0.0, 60.0), 3: Vector2(0.0, 22.0), 5: Vector2(0.0, 99.0)}
	if hidden and hurt:
		b.go = b.away()
		return
	if hidden and (backs or b.far < 2.2):
		b.want[1] = 9.0
	if (hidden or f.has_buff(MASK)) or b.far < 6.0 and (b.busy(b.goal) or not b.faces(b.goal)):
		if not hidden and f.has_buff(MASK):
			b.want[0] = 1.0 if backs or b.far < 2.0 else 0.0 # Nothing that gives him away before it counts.
			b.want[4] = 0.0
		if b.far < 9.0 and absf(b.to.y) < 2.0: # Round them, to their back. On another floor he has to get there first.
			var back := b.goal.global_position + Basis(Vector3.UP, b.goal.facing) * Vector3(0, 0, 1.5)
			var way := (back - f.global_position) * Vector3(1, 0, 1)
			if way.length() > 0.3 and b.floor_at(way.normalized() * 1.5):
				b.go = way.normalized()
