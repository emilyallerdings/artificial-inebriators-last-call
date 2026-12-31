extends "res://src/roster/parts/guest.gd"
## Sonic.exe. He gathers speed for four seconds and stops dead, his legs whirl round his knees, and what comes out of his chest does the
## fighting. Which kind of a move it is goes along as its step (see version): 100 and up, the blow of the string for the first three.
## Fighter.mem: run (0-1, how fast he is), combo (the next blow of the string), sprung (thrown up by his spring since), flung (whom his spring threw).

const ExeBody := preload("res://src/roster/parts/exe/exe_body.gd")
const Goner := preload("res://src/roster/parts/exe/goner.gd")
const Screens := preload("res://src/roster/parts/exe/screens.gd")
const Spring := preload("res://src/roster/parts/exe/spring.gd")

const RED := Color("ff1f2e")
const RAMP := 4.0 ## Seconds to his top speed.
const FIRST := 0.56 ## How much of it he has with the first step.
const POSES := 5.0 ## Seconds he stands still before he strikes his pose.
const STRING := [3.45, 3.45, 11.5]
const REACH := 4.4
const IN_TIME := 0.9 ## Seconds after a blow in which the next one goes on with the string.
const UNDER := 110
const SLAM := 120
const SNATCH := 130
## The three stages of the spin: [least damage, most, metres, metres a second, knock, how fast it can be steered in radians a second]
const SPIN := [[5.0, 7.0, 10.0, 9.0, 3.0, 2.6], [7.0, 15.0, 17.0, 14.0, 11.0, 1.5], [15.0, 25.0, 24.0, 20.0, 24.0, 0.7]]
const UP := 23.7 ## m/s: ten metres high.
const PAD_LIFE := 8.0
const BEAST := 12.0 ## Seconds he is the other thing.
const BEAST_TOP := 8.2 ## m/s.
const HIDE := 0.25 ## How much of what others do to it gets through to the beast.
const BITE := 7.5 ## Damage every quarter of a second: 30 a second.
const PRESS := 0.17 ## How much each press of the button frees whoever he eats.

var under: Array[Move] = []
var slam: Move
var snatch: Move


func setup() -> void:
	guest("Sonic.exe", "He is faster than you. He stops faster, too.", "Trickster", Weight.LIGHT, RED, 1.75, 0.42)
	tough = 100.0
	ult_time = Fighter.ULT_TIME * 1.1
	sounds = {"punch": "sfx/rewrite_sonic/cut", "punch_heavy": "sfx/rewrite_sonic/cut_big", "whoosh": "", "jump": "sfx/rewrite_sonic/jump", "step": "sfx/rewrite_sonic/step", "ult_start": ""}
	stance = {"spine": Vector3(4, 0, 0), "chest": Vector3(2, 0, 0), "head": Vector3(-3, 0, 0), "arm_l": Vector3(4, 16, 0), "arm_r": Vector3(4, 16, 0), "fore_l": Vector3(18, 0, 0), "fore_r": Vector3(18, 0, 0),
		"leg_l": Vector3(4, 7, 8), "leg_r": Vector3(-2, 7, 8), "shin_l": Vector3(4, 0, 0), "shin_r": Vector3(4, 0, 0), "foot_l": Vector3(-2, 0, 0), "foot_r": Vector3(2, 0, 0), "hips_at": Vector3(0, -0.01, 0),
		"fist_l": Vector3(0.35, 0, 0), "fist_r": Vector3(0.35, 0, 0)}
	gait = {"leg": 24.0, "arm": 10.0, "elbow": 20.0, "spread": 18.0, "lean": 16.0, "twist": 4.0, "sway": 1.0, "lift": 0.02}
	for i in 3:
		attack.append(_scratch(i))
		under.append(_scratch(i, true))
	special = _spin()
	slam = _slam()
	trick = _spring()
	power = _goner()
	gadget = _chomp()
	ult = _transform()
	snatch = _snatch()


func make_body() -> Body:
	return ExeBody.new()


static func _body(f: Fighter) -> ExeBody:
	return f.body as ExeBody


# --- Which move it is ------------------------------------------------------------------------------------------------

func version(f: Fighter, slot: int, _step: int) -> int:
	var n: int = f.mem.get("combo", 0)
	if slot == 0:
		return SNATCH if f.has_buff("beast") else (UNDER if f.mem.has("sprung") else 100) + n
	return SLAM if slot == 1 and f.mem.has("sprung") else 100


func pick(f: Fighter, slot: int, step: int) -> Move:
	if step < 100: # Somebody only asks what the button would do now.
		if f.has_buff("beast") and slot != 3:
			return snatch if slot == 0 else null
		if slot < 2 and f.mem.has("sprung"):
			return slam if slot == 1 else under[step % 3]
		return super(f, slot, step)
	if slot == 0:
		return snatch if step == SNATCH else under[(step - UNDER) % 3] if step >= UNDER else attack[(step - 100) % 3]
	return slam if step == SLAM else super(f, slot, 0)


func ready(f: Fighter, slot: int) -> bool:
	return not (slot == 0 and f.has_buff("beast") and (_meal(f) != null or f.arena.clock < f.mem.get("full", 0.0)))


func stage(f: Fighter, slot: int) -> Vector2i:
	if slot != 1 or not _charging(f):
		return Vector2i.ZERO
	return Vector2i(_stage_of(f.cast.charge) + 1, 3)


static func _charging(f: Fighter) -> bool:
	return f.cast != null and f.cast.slot == 1 and f.cast.move.hold > 0.0 and not f.cast.released


static func _stage_of(charge: float) -> int:
	return clampi(int(charge * 3.0 + 0.001), 0, 2)


# --- Every tick ------------------------------------------------------------------------------------------------------

func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var b := _body(f)
	var beast := f.has_buff("beast")
	if beast != b.beast:
		b.beast = beast
		f.arena.fx.smoke(f.center(), 1.6, Color(0.12, 0.0, 0.03, 0.7), 22, 0.8)
		if not beast:
			Sfx.at("sfx/rewrite_sonic/back", f.center())
			f.mem.erase("munch")
	b.rolling = 0.0
	b.grab = 0.0
	b.dark = 0.0
	var meal := _meal(f)
	b.eats = beast and meal != null
	if b.eats: # What he has begun he finishes.
		f.buffs.beast.left = maxf(f.buffs.beast.left, 0.2)
	if f.mem.has("sprung") and f.arena.clock - f.mem.sprung > 0.3 and (f.grounded() or f.state != Fighter.S.FREE or beast or f.climbing):
		f.mem.erase("sprung")
	b.sprung = f.mem.has("sprung") and f.state == Fighter.S.FREE
	_stands(f, b, dt)
	if not f.is_local:
		return
	_gathers(f, dt)
	if f.mem.get("combo", 0) > 0 and f.cast == null and f.arena.clock - f.mem.get("combo_t", 0.0) > IN_TIME:
		f.mem.combo = 0
	_landings(f)
	if b.eats:
		f.mem.munch = f.mem.get("munch", 0.0) + dt
		if f.mem.munch >= 0.25:
			f.mem.munch -= 0.25
			f.arena.report_hit(f, meal, {"dmg": BITE, "knock": 0.0, "quiet": true, "tag": "munch", "drops": true, "more": true}, meal.global_position - f.global_position, 3)
	elif f.mem.has("munch"):
		f.mem.erase("munch")
		f.mem.full = f.arena.clock + 1.2


## Five seconds of nothing, and he strikes his pose.
func _stands(f: Fighter, b: ExeBody, dt: float) -> void:
	var calm := f.state == Fighter.S.FREE and f.cast == null and f.grounded() and f.dodge_t <= 0.0 and not b.beast and Vector2(f.velocity.x, f.velocity.z).length() < 0.4
	b.still = b.still + dt if calm else 0.0
	if calm and b.still > POSES and b.clip == null:
		b.play(ExeBody.STANDS)
	elif not calm and b.clip == ExeBody.STANDS:
		b.stop()


## Speed: more with every moment he runs, none at all the moment he doesn't.
func _gathers(f: Fighter, dt: float) -> void:
	var goes := f.intent.move.length() > 0.1 and f.state == Fighter.S.FREE and not f.flag("root") and not f.flag("frozen")
	f.mem.run = minf(f.mem.get("run", 0.0) + dt / RAMP, 1.0) if goes else 0.0


## The less he has run, the slower; and on the ground he turns and stops at once.
func nature(f: Fighter, key: String) -> float:
	if key == "speed" and not f.has_buff("beast"):
		return lerpf(FIRST, 1.0, f.mem.get("run", 0.0))
	return 40.0 if key == "grip" and f.state == Fighter.S.FREE and f.is_on_floor() else 1.0


## Whoever his spring threw up pays when they come down.
func _landings(f: Fighter) -> void:
	var flung: Dictionary = f.mem.get("flung", {})
	for seat: int in flung.keys():
		var v := f.arena.by_seat(seat)
		var secs: float = f.arena.clock - flung[seat]
		if v == null or not v.alive() or secs > 5.0:
			flung.erase(seat)
		elif secs > 0.45 and v.grounded():
			flung.erase(seat)
			f.arena.report_hit(f, v, {"dmg": 12.0, "knock": 3.0, "stun": 0.4, "melee": false, "tag": "fell", "sound": "sfx/rewrite_sonic/slam"}, Vector3.UP, 2)


func wiped(f: Fighter) -> void:
	_body(f).reset()


func on_hurt(f: Fighter, _by: Fighter, dmg: float) -> void:
	if dmg <= 0.0:
		return
	f.mem.combo = 0


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	match tag:
		"goner":
			Goner.done(f)
			Screens.flash(v)
		"spring":
			_kick(f)
			f.mem.get_or_add("flung", {})[v.seat] = f.arena.clock
			_up(v)
		"fell":
			f.arena.fx.dust(v.global_position, 14)
			f.arena.fx.ring(v.global_position + Vector3.UP * 0.1, 2.0, Color("ff7a14"))
		"munch":
			var at := v.center()
			f.arena.fx.burst(at, {"count": 12, "speed": 5.0, "spread": 80.0, "color": Color(0.6, 0.0, 0.04, 0.95), "add": false, "size": 0.12, "life": 0.5, "gravity": 14.0, "box": 0.2})
			Sfx.at("sfx/rewrite_sonic/munch", at)
			if v.health <= 0.0:
				Screens.film(v)


func told(f: Fighter, what: String, a: Vector3, _b: Vector3) -> void:
	match what:
		"slammed":
			f.arena.fx.explosion(a, 1.4, RED)
			f.arena.fx.ring(a + Vector3.UP * 0.1, 3.2, RED)
			f.arena.fx.dust(a, 18)
			Sfx.at("sfx/rewrite_sonic/slam", a, 2.0)
			for w: Variant in f.arena.views:
				w.shake_at(a, 0.4)
			if f.cast and f.cast.move == slam:
				f.cast.finish()
		"stopped": # Dead still, on the spot.
			if f.cast and f.cast.move == special:
				f.cast.finish()
			Sfx.at("sfx/rewrite_sonic/stop", a)
			f.arena.fx.dust(a, 12)
		"sprung":
			f.mem.sprung = f.arena.clock
			_kick(f)


# --- LMB: Scratch ----------------------------------------------------------------------------------------------------

const HEAVE := [{"chest": Vector3(-16, 20, 0), "spine": Vector3(-8, 8, 0), "head": Vector3(8, -16, 0)}, {"chest": Vector3(-16, -20, 0), "spine": Vector3(-8, -8, 0), "head": Vector3(8, 16, 0)}, {"chest": Vector3(-26, 0, 0), "spine": Vector3(-12, 0, 0), "head": Vector3(16, 0, 0)}]

func _scratch(n: int, down := false) -> Move:
	var secs: float = [0.42, 0.42, 0.62][n]
	var hits: float = secs * 0.42
	var arms := {"arm_l": Vector3(-28, 46, 0), "arm_r": Vector3(-28, 46, 0), "fore_l": Vector3(20, 0, 0), "fore_r": Vector3(20, 0, 0), "fist_l": Vector3.ZERO, "fist_r": Vector3.ZERO}
	var out: Dictionary = arms.merged(HEAVE[n])
	var clip := Clip.make(secs, [[0.0, {}], [secs * 0.25, out], [secs * 0.7, out, "line"], [secs, {}]], {"aims": false})
	var way := 3 if down else n
	var m := blow("Scratch", "A clawed limb rakes everything in front of him: 3.45, 3.45, then 11.5. A miss or a hit on him starts it over.", "///", secs, secs * 0.86, REACH, clip,
		{"lunge": 0.0, "walk": 0.9, "drops": true})
	m.during(0.0, secs, func(c: Cast, _dt: float) -> void: _body(c.f).whip(way, c.t / secs, 0.0 if down else c.f.intent.pitch))
	m.at(0.0, func(c: Cast) -> void:
		if c.mine():
			c.f.mem.combo = 0
		c.sound("sfx/rewrite_sonic/whip", 0.0, [1.0, 1.1, 0.8][n]))
	m.at(hits, func(c: Cast) -> void:
		_lines(c, n, down)
		if not c.mine():
			return
		var o := {"dmg": STRING[n], "knock": [2.0, 2.0, 10.0][n], "reach": REACH, "arc": 130.0, "height": 2.8, "tag": "scratch"}
		if down:
			for v in c.arena.targets(c.f):
				var d := v.global_position - c.f.global_position
				if d.y < 0.8 and d.y > -REACH - 2.2 and Vector2(d.x, d.z).length() < 1.8 + v.radius() and not c.arena.wall_between(c.f.center(), v.center()):
					c.hit(v, o)
			c.arena.whack(c.f, c.f.global_position + Vector3.DOWN * 1.8, 2.2, o)
		else:
			c.melee(o)
		if c.landed > 0:
			c.f.mem.combo = (n + 1) % 3
			c.f.mem.combo_t = c.arena.clock + secs * 0.58)
	return m.after(func(c: Cast) -> void: _body(c.f).claw.visible = false)


## Red lines in the air where the talons go through it.
func _lines(c: Cast, n: int, down: bool) -> void:
	for i in 3:
		var far := REACH * (1.0 - 0.13 * i)
		var secs := 0.3 + 0.05 * i
		if down:
			c.fx().slash(c.f, RED, far, 25.0, 88.0, 90.0 + 14.0 * (i - 1), secs, 0.6, 0.22)
		elif n == 2:
			c.fx().slash(c.f, RED, far, -80.0, 12.0, 90.0 + 9.0 * (i - 1), secs, 0.6, 0.22)
		else:
			var s := -1.0 if n == 0 else 1.0
			c.fx().slash(c.f, RED, far, 75.0 * s, -75.0 * s, 7.0 * (i - 1), secs, 0.6 + 0.09 * (i - 1), 0.22)


# --- RMB: Spin Dash --------------------------------------------------------------------------------------------------

func _spin() -> Move:
	var m := Move.new("Spin Dash", "Hold up to 1.7 s: further, faster and harder in three stages, but harder to steer. Blows do not stop him.").time(2.2, 2.2).with({"cooldown": 6.0, "icon": "@",
		"hold": 0.1, "hold_max": 2.0 / 1.15, "walk": 0.0, "turn": false, "reach": 13.0})
	m.at(0.0, func(c: Cast) -> void:
		c.data.next = 0.0
		if c.mine():
			c.f.mem.run = 0.0)
	m.during(0.0, 2.2, func(c: Cast, _dt: float) -> void: c.f.buff("spinning", 0.1, {"braced": true})) # Blows hurt him, but only a grab gets him out of it.
	m.during(0.0, 0.2, func(c: Cast, dt: float) -> void: # While it waits its clock stands still at the moment of `hold`, or a tick after it.
		if c.released and c.t > 0.1:
			return
		c.f.facing = c.f.intent.yaw
		_body(c.f).rolling = lerpf(2.0, 11.0, c.charge)
		c.data.next -= dt
		if c.data.next <= 0.0:
			c.data.next = 0.2
			c.sound("sfx/rewrite_sonic/charge", -3.0, 0.8 + 0.9 * c.charge)
			var back := -Intent.dir_of(c.f.facing, 0.0)
			c.fx().burst(c.f.global_position + back * 0.4 + Vector3.UP * 0.1, {"count": 10, "dir": back + Vector3.UP * 0.4, "spread": 24.0, "speed": 5.0 + 6.0 * c.charge, "color": [Color.WHITE, Color("ff9a3c"), RED][_stage_of(c.charge)], "size": 0.09, "life": 0.35, "gravity": 8.0}))
	m.during(0.1, 2.2, func(c: Cast, dt: float) -> void:
		if c.released:
			_rolls(c, dt))
	return m


func _rolls(c: Cast, dt: float) -> void:
	var f := c.f
	var s: Array = SPIN[_stage_of(c.charge)]
	_body(f).rolling = float(s[3]) / (TAU * ExeBody.BALL)
	if not c.data.has("dir"):
		c.data.dir = c.flat()
		c.data.gone = 0.0
		c.data.slow = 0
		c.data.last = f.global_position
		c.sound("sfx/rewrite_sonic/release", 0.0, [0.85, 1.0, 1.2][_stage_of(c.charge)])
	c.data.puff = c.data.get("puff", 0.0) - dt
	if c.data.puff <= 0.0:
		c.data.puff = 0.07
		c.fx().burst(f.global_position + Vector3.UP * 0.3, {"count": 4, "speed": 1.0, "color": Color(RED, 0.7), "size": 0.3, "life": 0.3, "gravity": 0.0, "box": 0.25})
	if not c.mine():
		return
	var want := c.flat()
	var dir: Vector3 = c.data.dir
	dir = dir.rotated(Vector3.UP, clampf(dir.signed_angle_to(want, Vector3.UP), -s[5] * dt, s[5] * dt)).normalized()
	c.data.dir = dir
	f.facing = atan2(-dir.x, -dir.z)
	var moved: Vector3 = (f.global_position - c.data.last) * Vector3(1, 0, 1)
	c.data.last = f.global_position
	c.data.gone += float(s[3]) * dt
	c.data.slow = c.data.slow + 1 if c.data.gone > 0.6 and moved.dot(dir) < float(s[3]) * dt * 0.25 and f.freeze <= 0.0 else 0
	if c.data.gone >= s[2] or c.data.slow > 4: # As far as it goes, or a wall.
		f.dash(Vector3.ZERO, 0.02, false)
		f.velocity = Vector3(0, minf(f.velocity.y, 0.0), 0)
		f.mem.run = 0.0
		c.arena.tell.rpc(f.seat, "stopped", f.global_position, Vector3.ZERO)
		return
	f.dash(dir * float(s[3]), 0.1, false)
	var part := clampf(c.charge * 3.0 - _stage_of(c.charge), 0.0, 1.0)
	var o := {"dmg": lerpf(s[0], s[1], part), "knock": s[4], "lift": 0.45, "dir": dir, "tag": "spin", "sound": "sfx/rewrite_sonic/spin_hit"}
	for v in c.arena.targets(f):
		var d := v.global_position - f.global_position
		if absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < 0.85 + v.radius() and not c.arena.wall_between(f.center(), v.center()):
			c.hit(v, o)
	c.data.whack = c.data.get("whack", 0.0) - dt
	if c.data.whack <= 0.0:
		c.data.whack = 0.35
		c.arena.whack(f, f.global_position + Vector3.UP * 0.5, 0.8, o)


func _slam() -> Move:
	var m := Move.new("Spin Slam", "Straight down from the air above his spring: 15 damage to whoever is below.").time(1.7, 1.7).with({"cooldown": 6.0, "icon": "@", "walk": 0.0, "turn": false, "reach": 6.0})
	m.at(0.0, func(c: Cast) -> void:
		c.f.mem.erase("sprung")
		c.sound("sfx/rewrite_sonic/release", 0.0, 1.25))
	m.during(0.0, 1.7, func(c: Cast, _dt: float) -> void:
		var f := c.f
		_body(f).rolling = 9.0
		if not c.mine() or c.data.has("down"):
			return
		if c.t > 0.05 and f.is_on_floor():
			c.data.down = true
			c.blast({"at": f.global_position + Vector3.UP * 0.6, "radius": 2.5, "dmg": 15.0, "knock": 16.0, "lift": 0.7, "tag": "slam"})
			f.velocity = Vector3.ZERO
			c.arena.tell.rpc(f.seat, "slammed", f.global_position, Vector3.ZERO)
			return
		f.dash(Vector3.DOWN * (6.0 if c.t < 0.08 else 36.0), 0.1, false)
		for v in c.arena.targets(f):
			var d := v.global_position - f.global_position
			if d.y > -2.4 and d.y < 1.0 and Vector2(d.x, d.z).length() < 0.9 + v.radius():
				c.hit(v, {"dmg": 15.0, "knock": 16.0, "lift": 0.3, "tag": "slam"}))
	return m


# --- E: Spring -------------------------------------------------------------------------------------------------------

func _spring() -> Move:
	var m := Move.new("Jump Pad", "Throws him 10 m up: attack strikes downward, the spin dash slams. Enemies who step on it fall for 12.").time(0.3, 0.12).with({"cooldown": 9.0, "icon": "PAD", "walk": 0.9, "light": true, "reach": 7.0})
	return m.at(0.0, func(c: Cast) -> void:
		var f := c.f
		var old: Variant = f.get_meta("pad") if f.has_meta("pad") else null
		if is_instance_valid(old):
			old.finish()
		var at := f.global_position
		var floor_ := c.arena.ray(at + Vector3.UP * 0.4, at + Vector3.DOWN * 40.0)
		var look := Spring.new()
		var t := c.thing({"at": at, "look": look, "life": PAD_LIFE if not floor_.is_empty() else 1.0, "tick": _waits, "end": _pad_gone, "gone": _pad_gone})
		t.mem.floor = floor_.position.y if not floor_.is_empty() else at.y - 60.0
		f.set_meta("pad", t)
		look.scale = Vector3.ONE * 0.1
		look.create_tween().tween_property(look, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if c.mine():
			_up(f)
			t.mem[f.seat] = c.arena.clock
			c.arena.tell.rpc(f.seat, "sprung", f.global_position, Vector3.ZERO))


## The machine of whoever is thrown up.
static func _up(v: Fighter) -> void:
	v.body.squash(0.35)
	if v.is_local and v.alive() and v.state != Fighter.S.HELD and not v.flag("anchored"):
		v.leave_ladder()
		v._dash_left = 0.0
		v.velocity.y = UP


static func _kick(f: Fighter) -> void:
	var t: Variant = f.get_meta("pad") if f.has_meta("pad") else null
	if is_instance_valid(t):
		(t.look as Spring).kick()
		Sfx.at("sfx/rewrite_sonic/spring", t.global_position)
		f.arena.fx.ring(t.global_position + Vector3.UP * 0.3, 1.8, Color("ff9a3c"))


static func _pad_gone(t: Thing) -> void:
	t.cast.fx().smoke(t.global_position + Vector3.UP * 0.2, 0.6, Color(0.9, 0.85, 0.8, 0.5), 8, 0.5)


func _waits(t: Thing, dt: float) -> void:
	(t.look as Spring).step(dt)
	var f := t.cast.f
	if t.global_position.y > t.mem.floor + 0.01: # Made in the air: down it goes.
		t.mem.fall = t.mem.get("fall", 0.0) + 28.0 * dt
		t.global_position.y = maxf(t.global_position.y - t.mem.fall * dt, t.mem.floor)
	if t.age < 0.25:
		return
	for v in f.arena.fighters:
		if not v.alive() or v.state == Fighter.S.HELD or t.mem.get(v.seat, -9.0) > f.arena.clock - 1.0:
			continue
		var d := v.global_position - t.global_position
		if d.y < -0.4 or d.y > 0.8 or Vector2(d.x, d.z).length() > 0.85 + v.radius() * 0.6 or v.velocity.y > 4.0:
			continue
		if v == f:
			if v.is_local and v.state == Fighter.S.FREE and not v.has_buff("beast"):
				t.mem[v.seat] = f.arena.clock
				_up(v)
				f.arena.tell.rpc(f.seat, "sprung", v.global_position, Vector3.ZERO)
		elif f.team >= 0 and v.team == f.team:
			t.mem[v.seat] = f.arena.clock
			_kick(f)
			_up(v)
		elif f.is_local and not v.untouchable():
			t.mem[v.seat] = f.arena.clock
			if f.mem.get("flung", {}).has(v.seat): # Coming down on it again is coming down. They get a second to step off.
				continue
			f.arena.report_hit(f, v, {"dmg": 0.0, "knock": 0.0, "quiet": true, "melee": false, "tag": "spring"}, Vector3.UP, 2)


# --- F: Goner --------------------------------------------------------------------------------------------------------

func _goner() -> Move:
	var calls := Clip.make(0.6, [[0.0, {}], [0.14, {"arm_r": Vector3(150, 30, 0), "fore_r": Vector3(30, 0, 0), "head": Vector3(-18, 0, 0), "chest": Vector3(-10, 0, 0), "fist_r": Vector3.ZERO}], [0.3, {"arm_r": Vector3(92, 0, 0), "fore_r": Vector3(4, 0, 0), "head": Vector3(8, 0, 0), "fist_r": Vector3.ZERO}], [0.6, {}]])
	return Move.new("Goner", "A ghost drifts at the nearest player from 15 m away: 18 damage and a nasty surprise. Step aside.").time(0.6, 0.35).with({"cooldown": 9.0, "icon": "GONE", "walk": 0.8, "reach": 30.0, "anim": calls}) \
		.at(0.22, func(c: Cast) -> void: Goner.send(c))


# --- R: Chomp --------------------------------------------------------------------------------------------------------

func _chomp() -> Move:
	var secs := 0.74
	var bend := {"spine": Vector3(26, 0, 0), "chest": Vector3(16, 0, 0), "head": Vector3(-26, 0, 0), "arm_l": Vector3(-60, 34, 0), "arm_r": Vector3(-60, 34, 0), "fore_l": Vector3(10, 0, 0), "fore_r": Vector3(10, 0, 0), "fist_l": Vector3.ZERO, "fist_r": Vector3.ZERO}
	var clip := Clip.make(secs, [[0.0, {}], [0.16, {"spine": Vector3(-16, 0, 0), "chest": Vector3(-10, 0, 0), "head": Vector3(-6, 0, 0), "arm_l": Vector3(30, 40, 0), "arm_r": Vector3(30, 40, 0)}], [0.3, bend], [0.52, bend, "line"], [secs, {}]], {"aims": false})
	var m := Move.new("Chomp", "His eyes go black, and he lurches forward and bites: 10 damage and 1.5 s of stun.").time(secs, 0.6).with({"cooldown": 7.0, "icon": "VVV", "walk": 0.2, "reach": 3.8, "anim": clip})
	m.during(0.0, secs, func(c: Cast, _dt: float) -> void:
		var b := _body(c.f)
		b.dark = smoothstep(0.0, 0.08, c.t) * (1.0 - smoothstep(0.55, 0.72, c.t))
		b.maw.bite(c.t / secs))
	m.at(0.02, func(c: Cast) -> void: c.sound("sfx/rewrite_sonic/open"))
	m.at(0.18, func(c: Cast) -> void:
		if c.mine():
			c.dash(c.flat() * 11.0, 0.17, false))
	m.at(0.36, func(c: Cast) -> void:
		c.sound("sfx/rewrite_sonic/chomp", 2.0)
		c.melee({"dmg": 10.0, "knock": 3.0, "reach": 2.1, "arc": 80.0, "stun": 1.5, "buff": ["chomped", 1.5, {"root": true, "helpless": true}], "tag": "chomp", "sound": "sfx/rewrite_sonic/cut_big"}))
	return m.after(func(c: Cast) -> void: _body(c.f).maw.visible = false)


# --- Q: Transform ----------------------------------------------------------------------------------------------------

func _transform() -> Move:
	var writhe := func(s: float) -> Dictionary: return {"spine": Vector3(24, 12 * s, 0), "chest": Vector3(20, 14 * s, 0), "head": Vector3(26, -20 * s, 22 * s), "arm_l": Vector3(70, 20, 0), "arm_r": Vector3(70, 20, 0), "fore_l": Vector3(120, 0, 0), "fore_r": Vector3(120, 0, 0), "fist_l": Vector3(0.8, 0, 0), "fist_r": Vector3(0.8, 0, 0)}
	var clip := Clip.make(1.1, [[0.0, {}], [0.12, writhe.call(1.0)], [0.24, writhe.call(-1.0)], [0.36, writhe.call(1.0)], [0.48, writhe.call(-1.0)], [0.58, {"spine": Vector3(-26, 0, 0), "chest": Vector3(-26, 0, 0), "head": Vector3(-40, 0, 0), "arm_l": Vector3(20, 90, 0), "arm_r": Vector3(20, 90, 0)}], [1.1, {}]], {"aims": false})
	var m := Move.new("Transform", "12 s as what was inside him. Attack grabs one person and eats them alive: hammer jump to get away.").time(1.1, 1.1).with({"icon": "EYE", "walk": 0.0, "reach": 14.0, "anim": clip})
	m.during(0.0, 0.6, func(c: Cast, _dt: float) -> void:
		_body(c.f).dark = 1.0
		if Engine.get_physics_frames() % 6 == 0:
			c.fx().burst(c.f.center(), {"count": 5, "speed": 3.0, "spread": 180.0, "color": Color(0.1, 0.0, 0.02, 0.9), "add": false, "size": 0.2, "life": 0.5, "gravity": -2.0, "box": 0.4}))
	m.at(0.0, func(c: Cast) -> void: c.sound("sfx/rewrite_sonic/writhe"))
	m.at(0.6, func(c: Cast) -> void:
		c.f.mem.erase("sprung")
		c.f.mem.go = 0.0
		c.f.mem.heading = c.f.intent.yaw
		c.f.buff("beast", BEAST + 0.5, {"size": 1.5, "tough": true})
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 5.0, Color("35f2c0"))
		c.sound("sfx/rewrite_sonic/roar", 4.0)
		for w: Variant in c.arena.views:
			w.shake_at(c.f.global_position, 0.6))
	return m


## Whoever hangs in his jaws.
static func _meal(f: Fighter) -> Fighter:
	for v in f.arena.fighters:
		if v.state == Fighter.S.HELD and is_instance_valid(v.held_by) and v.held_by == f:
			return v
	return null


func holds(f: Fighter, _v: Fighter) -> Variant:
	if not f.has_buff("beast") or f.state != Fighter.S.FREE:
		return null
	return f.global_position + Basis(Vector3.UP, f.facing) * Vector3(sin(f.arena.clock * 26.0) * 0.07, 0.85 + absf(sin(f.arena.clock * 13.0)) * 0.12, -1.45)


func struggle(f: Fighter, _v: Fighter) -> float:
	return PRESS if f.has_buff("beast") else 0.0


func _snatch() -> Move:
	var m := Move.new("Snatch", "Grabs whoever is in front of him and starts eating.").time(0.62, 0.55).with({"icon": "EAT", "walk": 1.0, "reach": 4.2, "semi": true})
	m.at(0.0, func(c: Cast) -> void: c.sound("sfx/rewrite_sonic/growl"))
	m.during(0.0, 0.42, func(c: Cast, _dt: float) -> void: _body(c.f).grab = smoothstep(0.0, 0.14, c.t))
	m.during(0.13, 0.36, func(c: Cast, _dt: float) -> void:
		if not c.mine() or c.data.has("got"):
			return
		var best: Fighter = null
		var near := 3.1
		for v in c.arena.targets(c.f):
			var d := v.global_position - c.f.global_position
			var flat := Vector3(d.x, 0, d.z)
			var far := flat.length() - v.radius()
			if absf(d.y) < 2.6 and far < near and (flat.length() < 1.0 or c.flat().angle_to(flat) < deg_to_rad(55.0)) and not v.untouchable() and not c.arena.wall_between(c.f.center(), v.center()):
				best = v
				near = far
		if best:
			c.data.got = true
			c.hit(best, {"dmg": 3.0, "knock": 0.0, "hold": 5.0, "tag": "snatch", "more": true, "sound": "sfx/rewrite_sonic/cut_big"}))
	return m


## On all fours he gathers speed again after every stop, and the faster he is the wider his turns.
func drive(f: Fighter, dt: float) -> bool:
	if not f.has_buff("beast") or f.state != Fighter.S.FREE or (f.cast and f.cast.slot == 3):
		return false
	var wish := f.intent.move
	var eats := _body(f).eats
	var go: float = f.mem.get("go", 0.0)
	var heading: float = f.mem.get("heading", f.facing)
	if wish.length() > 0.1 and not f.flag("root"):
		var to := atan2(-wish.x, -wish.z)
		if go < 0.5:
			heading = lerp_angle(heading, to, 0.5)
		var turn := lerpf(7.0, 1.7, clampf(go / BEAST_TOP, 0.0, 1.0)) * dt
		heading += clampf(angle_difference(heading, to), -turn, turn)
		var off := absf(angle_difference(heading, to))
		go = move_toward(maxf(go, 3.0), 1.8 if eats else BEAST_TOP if off < 1.6 else 4.0, (30.0 if eats else 2.2 if off < 1.6 else 9.0) * dt)
	else:
		go = move_toward(go, 0.0, 30.0 * dt)
	var ahead := Intent.dir_of(heading, 0.0)
	var speed_ := go * f.stat("speed")
	if f.cast and f.cast.slot == 0 and f.cast.t < 0.3 and not eats and not f.flag("root"): # Throws himself at them.
		ahead = f.cast.flat()
		heading = atan2(-ahead.x, -ahead.z)
		speed_ = maxf(speed_, 10.0)
	f.mem.go = go
	f.mem.heading = heading
	f.velocity.x = ahead.x * speed_
	f.velocity.z = ahead.z * speed_
	f.velocity.y = maxf(f.velocity.y - Fighter.GRAVITY * f.stat("gravity") * (1.25 if f.velocity.y < 0.0 else 1.0) * dt, -38.0 * f.stat("fall"))
	f.dodge_wait = maxf(f.dodge_wait, 0.1) # Too large for that.
	if f._want(Intent.JUMP) and f.is_on_floor() and not eats and not f.flag("root"):
		f._buffer.erase(Intent.JUMP)
		f.velocity.y = Fighter.JUMP * 1.1
		f.arena.show_jump.rpc(f.seat, false)
	f._fall = f.velocity.y
	return true


func takes(f: Fighter) -> float:
	return HIDE if f.has_buff("beast") else 1.0


# --- The rest --------------------------------------------------------------------------------------------------------

func cheer() -> Clip:
	return ExeBody.WAGS


func bot_holds(f: Fighter) -> int:
	return Intent.SPECIAL if _charging(f) and f.cast.charge < f.mem.get("winds", 0.5) else 0


func habits(f: Fighter, b: Bot) -> void:
	if f.has_buff("beast"):
		b.keep = Vector2(0.0, 1.5)
		b.want = {0: 3.0}
		if _meal(f):
			b.go = b.away() * 0.3
		return
	b.keep = Vector2(2.0, 4.0)
	b.from = {1: Vector2(4.0, 19.0), 4: Vector2(0.0, 60.0), 5: Vector2(0.0, 4.0), 3: Vector2(0.0, 11.0), 2: Vector2(0.0, 4.0)}
	b.want = {4: 1.5, 5: 3.0 if b.busy(b.goal) else 1.2, 1: 0.35 if b.near < 5.0 else 1.0, 2: 0.4, 3: 2.0}
	b.anywhere = [4]
	if not _charging(f):
		f.mem.winds = 0.3 if b.far < 8.0 else 0.62 if b.far < 14.0 else 0.97
	if f.mem.has("sprung"): # Above them: down on their head.
		b.go = ((b.goal.global_position - f.global_position) * Vector3(1, 0, 1)).limit_length(1.0)
		b.want = {1: 3.0}
		b.from = {1: Vector2(0.0, 13.0) if b.far < 2.0 else Vector2(90.0, 91.0)}
