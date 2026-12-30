extends "res://src/roster/parts/guest.gd"
## Master Yoda. Slow on his feet and quick in the air, where he has three jumps and turns every strike into a spin. His saber sends shots back,
## the needle puts his pain off until later, and what he endures becomes a shield. At the end there is a car.
## Which strike it is goes along as its step (see version): 100 and up, the ones in the air.
## Fighter.mem: owed (what he still has to suffer: [by whom, how much is left, how much a second]), due (host: seat -> what has come due but not been
## taken yet), pay (host: seconds until it is), rose (how fast he went up a tick ago).

const Saber := preload("res://src/roster/parts/saber.gd")
const Civic := preload("res://src/roster/parts/civic.gd")

const GREEN := Color("3dff57")
const KETAMINE := Color("c9f58a")
const PAIN := Color("ff4a3d")
const SFX := "sfx/yoda/"
const WALK := 5.6 ## m/s on the ground.
const FLIES := 1.95 ## So many times as fast in the air.
const STRIKES := [4.0, 4.0, 4.0, 9.0]
const SPINS := 5.0 ## Damage of each strike in the air.
const HOLDS := 3.0 ## Seconds he can keep deflecting.
const PUSH_FAR := 9.0
const PUSH_WIDE := 34.0 ## Degrees to each side.
const HIGH_FOR := 8.0 ## Seconds the ketamine works.
const LATER := 10.0 ## Seconds over which what it puts off comes back.
const ENDURES := 3.0
const SHIELD_FOR := 8.0 ## Seconds the shield stays once he is through with enduring.
const GETS_IN := 0.6
const DRIVES := 1.7 ## Seconds at the wheel.
const FAST := 26.0 ## m/s.
const RUN_OVER := 12.0
const THROWN := 8.0
const CRASHED := 28.0


func setup() -> void:
	guest("Master Yoda", "Ketamine, he needs. Your car, it is not.", "Trickster", Weight.LIGHT, GREEN, 1.05, 0.38)
	tough = 80.0
	speed = WALK
	air_jumps = 2
	sounds = {"whoosh": SFX + "swing", "punch": "sfx/master_chief/sword_hit", "punch_heavy": "sfx/master_chief/sword_hit"}
	stance = {"spine": Vector3(14, 0, 0), "chest": Vector3(6, -8, 0), "head": Vector3(-16, 8, 0), "arm_l": Vector3(26, 22, 0), "fore_l": Vector3(74, 0, 0), "arm_r": Vector3(24, 34, 0), "fore_r": Vector3(56, 0, 0), "hand_r": Vector3(0, 0, 36),
		"leg_l": Vector3(16, 9, 10), "leg_r": Vector3(-6, 10, 12), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(18, 0, 0), "fist_l": Vector3(0.35, 0, 0), "fist_r": Vector3(1, 0, 0)}
	gait = {"stride": 1.35, "leg": 30.0, "knee": 46.0, "arm": 18.0, "elbow": 60.0, "sway": 5.0, "lean": 8.0, "lift": 0.03, "tread": 0.9}
	for i in 4:
		attack.append(_strike(i))
	for i in 2:
		spins.append(_spin(i))
	special = _deflect()
	trick = _push()
	power = _ketamine()
	gadget = _pain()
	ult = _drive()


var spins: Array[Move] = []


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("saber", Saber.on(body))
	tuck_away(f, "needle", body.attach("syringe", "DEF-hand.L", "blade", Vector3(0, 0, 0.05), Vector3.ZERO, 1.25))


# --- How he moves ----------------------------------------------------------------------------------------------------

func nature(f: Fighter, key: String) -> float:
	return FLIES if key == "speed" and not f.is_on_floor() and not f.climbing else 1.0


const FLIP := 0.42

func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	_suffers(f, dt)
	var saber: Saber = f.get_meta("saber")
	var was := saber.out
	saber.visible = not _at_the_wheel(f)
	saber.out = move_toward(saber.out, 0.0 if f.safe > 1.0 or _at_the_wheel(f) or f.state == Fighter.S.HELD else 1.0, dt * 5.0)
	if was < 0.05 and saber.out >= 0.05:
		Sfx.at(SFX + "ignite", f.center(), -6.0)
	var rises := f.velocity.y - float(f.mem.get("rose", 0.0)) > 5.0 and f.velocity.y > 7.0
	f.mem.rose = f.velocity.y
	if rises and not f.grounded() and f.cast == null and f.state == Fighter.S.FREE and not f.climbing and f.dodge_t <= 0.0:
		f.body.play(_flip())
	if f.has_buff("ketamine") and Engine.get_physics_frames() % 9 == 0:
		f.arena.fx.burst(f.head_point(), {"count": 1, "dir": Vector3.UP, "spread": 60.0, "speed": 0.9, "color": Color(KETAMINE, 0.6), "size": 0.13, "life": 0.9, "gravity": -1.2, "box": 0.25})
	if f.has_buff("enduring") and Engine.get_physics_frames() % 4 == 0:
		f.arena.fx.burst(f.center(), {"count": 3, "dir": Vector3.UP, "spread": 35.0, "speed": 3.0, "color": Color(PAIN * 1.5, 0.8), "size": 0.1, "life": 0.45, "gravity": -5.0, "box": 0.35})


## Head over heels, with every jump in the air.
static var _turns: Clip
static func _flip() -> Clip:
	if _turns == null:
		var ball := {"spine": 36, "chest": 18, "head": 24, "arm_l": [70, 10], "arm_r": [60, 60], "fore_l": 110, "fore_r": 40, "leg_l": [96, 8], "leg_r": [88, 8], "shin_l": 112, "shin_r": 106}
		_turns = Clip.make(FLIP, [[0.0, {"hips": 0}], [0.07, ball.merged({"hips": 70, "hips_at": [0, 0.1, 0]})], [0.32, ball.merged({"hips": 320, "hips_at": [0, 0.1, 0]}), "line"], [FLIP, {"hips": 360}]], {"aims": false})
	return _turns


# --- LMB: Lightsabre Strike ------------------------------------------------------------------------------------------

func version(f: Fighter, slot: int, step: int) -> int:
	return step % 2 + 100 if slot == 0 and not f.is_on_floor() else step % 100


func pick(f: Fighter, slot: int, step: int) -> Move:
	return spins[(step - 100) % 2] if slot == 0 and step >= 100 else super(f, slot, step)


func _strike(i: int) -> Move:
	var last := i == 3
	var secs := 0.44 if last else 0.27
	var hits := 0.15 if last else 0.08
	var s := 1.0 if i % 2 == 0 else -1.0
	var back := {"chest": Vector3(0, -40 * s, 0), "spine": Vector3(4, -14 * s, 0), "head": Vector3(-6, 44 * s, 0), "arm_r": Vector3(76, 84, 0) if s > 0.0 else Vector3(80, -46, 0), "fore_r": Vector3(44, 0, 0), "arm_l": Vector3(10, 44, 0)}
	var through := {"chest": Vector3(10, 44 * s, 0), "spine": Vector3(10, 16 * s, 0), "head": Vector3(-10, -48 * s, 0), "arm_r": Vector3(82, -44, 0) if s > 0.0 else Vector3(78, 82, 0), "fore_r": Vector3(8, 0, 0), "arm_l": Vector3(-12, 50, 0)}
	if last:
		back = {"spine": Vector3(-10, 0, 0), "chest": Vector3(-16, -12, 0), "head": Vector3(6, 10, 0), "arm_r": Vector3(190, 10, 0), "fore_r": Vector3(50, 0, 0), "arm_l": Vector3(160, 14, 0), "fore_l": Vector3(50, 0, 0)}
		through = {"spine": Vector3(26, 0, 0), "chest": Vector3(22, 10, 0), "head": Vector3(-34, -8, 0), "arm_r": Vector3(54, 0, 0), "fore_r": Vector3(0, 0, 0), "arm_l": Vector3(40, 10, 0)}
	var clip := Clip.make(secs, [[0.0, {}], [hits * 0.55, back], [hits + 0.03, through], [secs * 0.8, through, "line"], [secs, {}]])
	var m := blow("Lightsabre Strike", "Quick strikes while he keeps moving: 4, 4, 4 and 9. In the air each one is a spin that hits everybody around him for 5.", "SABER", secs, secs * 0.8, 2.3, clip, {"lunge": 3.2 if last else 2.4, "walk": 1.0, "drops": true})
	return m.at(hits, func(c: Cast) -> void:
		if last:
			c.fx().slash(c.f, GREEN, 2.5, -70.0, 60.0, 86.0, 0.2, 0.8)
		else:
			c.fx().slash(c.f, GREEN, 2.3, 80.0 * s, -80.0 * s, [14.0, -18.0, 4.0][i], 0.17, 0.7)
		c.sound(SFX + "swing", -3.0, 0.85 if last else 1.1 + 0.08 * i)
		c.melee({"dmg": STRIKES[i], "knock": 9.0 if last else 2.0, "reach": 2.3, "arc": 130.0, "height": 2.0, "flurry": not last}))


func _spin(i: int) -> Move:
	var secs := 0.32
	var s := 1.0 if i == 0 else -1.0
	var tuck := {"spine": Vector3(10, 0, 14 * s), "chest": Vector3(6, 0, 10 * s), "head": Vector3(-8, 0, 0), "arm_r": Vector3(20, 92, 0), "fore_r": Vector3(6, 0, 0), "arm_l": Vector3(10, 80, 0), "fore_l": Vector3(40, 0, 0), "leg_l": Vector3(70, 10, 0), "leg_r": Vector3(40, 10, 0), "shin_l": Vector3(100, 0, 0), "shin_r": Vector3(90, 0, 0)}
	var m := blow("Lightsabre Strike", "In the air each strike is a spin that hits everybody around him for 5.", "SABER", secs, secs * 0.92, 2.4, Clip.make(secs, [[0.0, tuck], [secs * 0.85, tuck, "line"], [secs, {}]], {"aims": false}), {"lunge": 0.0, "walk": 1.0, "turn": false, "drops": true})
	pirouette(m, 0.0, secs - 0.04, 360.0)
	return m.at(0.09, func(c: Cast) -> void:
		for half in 2: # All the way round.
			c.fx().slash(c.f, GREEN, 2.3, -10.0 + 180.0 * half, 180.0 + 180.0 * half, 16.0 * s, 0.2, 0.6, 1.3)
		c.sound(SFX + "swing", -3.0, 1.25 + 0.1 * i)
		c.melee({"dmg": SPINS, "knock": 3.0, "reach": 2.3, "arc": 363.0, "height": 2.3, "flurry": true, "lift": 0.6}))


# --- RMB: Deflect ----------------------------------------------------------------------------------------------------

func _deflect() -> Move:
	var a := {"chest": Vector3(2, -30, 0), "arm_r": Vector3(120, 62, 0), "fore_r": Vector3(50, 0, 0), "hand_r": Vector3(20, 0, 0)}
	var b := {"chest": Vector3(6, 34, 0), "arm_r": Vector3(70, -40, 0), "fore_r": Vector3(34, 0, 0), "hand_r": Vector3(-20, 0, 0)}
	var c_ := {"chest": Vector3(2, 24, 0), "arm_r": Vector3(124, -26, 0), "fore_r": Vector3(60, 0, 0), "hand_r": Vector3(20, 0, 0)}
	var d := {"chest": Vector3(8, -34, 0), "arm_r": Vector3(44, 58, 0), "fore_r": Vector3(24, 0, 0), "hand_r": Vector3(-20, 0, 0)}
	var whirl := Clip.make(0.4, [[0.0, a], [0.1, b, "line"], [0.2, c_, "line"], [0.3, d, "line"], [0.4, a, "line"]], {"loop": true})
	var m := Move.new("Deflect", "Hold up to %d s, on the run and in the air as well: shots go back to whoever fired them. Blows and blasts get through." % int(HOLDS)).time(0.2, 0.16) \
		.with({"cooldown": 6.0, "icon": "BACK", "hold": 0.1, "hold_max": HOLDS, "light": true, "walk": 0.85, "reach": 30.0, "reach_min": 4.0})
	m.at(0.0, func(c: Cast) -> void:
		c.data.next = 0.0
		c.data.n = 0
		c.f.body.play(whirl))
	m.during(0.0, 0.2, func(c: Cast, dt: float) -> void:
		Kit2.keep_buff(c.f, "deflecting", 0.12, {"deflects": true})
		c.data.next -= dt
		if c.data.next > 0.0:
			return
		c.data.next = 0.13
		var n: int = c.data.n
		c.data.n = n + 1
		var s := 1.0 if n % 2 == 0 else -1.0
		c.fx().slash(c.f, GREEN, 1.5, 150.0 * s, -150.0 * s, [58.0, -58.0, 20.0, -84.0][n % 4], 0.18, 0.65, 0.7)
		if n % 3 == 0:
			c.sound(SFX + "swing", -8.0, 1.15 + 0.1 * (n % 2)))
	return m.after(func(c: Cast) -> void:
		c.f.unbuff("deflecting")
		if c.f.body.clip == whirl:
			c.f.body.stop())


# --- E: Force Push ---------------------------------------------------------------------------------------------------

func _push() -> Move:
	var gathers := {"chest": Vector3(-6, 24, 0), "spine": Vector3(-4, 8, 0), "head": Vector3(-8, -26, 0), "arm_l": Vector3(20, 40, 0), "fore_l": Vector3(120, 0, 0), "fist_l": Vector3(0.3, 0, 0), "hand_l": Vector3(-40, 0, 0)}
	var shoves := {"chest": Vector3(10, -30, 0), "spine": Vector3(10, -8, 0), "head": Vector3(-14, 34, 0), "arm_l": Vector3(92, 0, 0), "fore_l": Vector3(2, 0, 0), "fist_l": Vector3(0, 0, 0), "hand_l": Vector3(-78, 0, 0), "arm_r": Vector3(-24, 40, 0)}
	var m := Move.new("Force Push", "Throws back everybody in front of him, up to %d metres. The first wall they fly into costs them 18." % int(PUSH_FAR)).time(0.55, 0.36) \
		.with({"cooldown": 9.0, "icon": "PUSH", "walk": 0.7, "reach": 7.5, "anim": Clip.make(0.55, [[0.0, {}], [0.14, gathers], [0.2, shoves], [0.4, shoves, "line"], [0.55, {}]])})
	return m.at(0.17, func(c: Cast) -> void:
		var from := c.f.center()
		var way := c.aim().normalized()
		c.sound(SFX + "push", 1.0)
		_wave(c, from, way)
		if not c.mine():
			return
		for v in c.arena.targets(c.f):
			var to := v.center() - from
			if to.length() - v.radius() > PUSH_FAR or (to.length() > 1.2 and way.angle_to(to) > deg_to_rad(PUSH_WIDE) + atan2(v.radius(), to.length())) or c.arena.wall_between(from, v.center()):
				continue
			var out := (way + to.normalized()) * Vector3(1, 0, 1)
			c.hit(v, {"dmg": 4.0, "knock": 27.0, "lift": 0.26, "stun": 0.3, "melee": false, "dir": out if out.length() > 0.1 else c.flat(), "tag": "push", "sound": "", "buff": ["reeling", 0.9, {"reeling": true, "splat": 18.0}]})
		for i in 3:
			c.arena.whack(c.f, from + way * (1.5 + 2.8 * i), 1.2 + 1.1 * i, {"dmg": 4.0, "knock": 27.0, "dir": way}))


## Rings of pushed air that grow as they fly.
static func _wave(c: Cast, from: Vector3, way: Vector3) -> void:
	c.fx().dust(c.f.global_position, 14, way)
	c.fx().burst(from + way * 0.6, {"count": 30, "dir": way, "spread": PUSH_WIDE * 0.8, "speed": 24.0, "color": Color(0.75, 0.95, 1.0, 0.5), "size": 0.06, "stretch": 8.0, "life": 0.36, "gravity": 0.0})
	for i in 4:
		var mat := Kit2.light_mat(Color("bfe9ff"), 0.9, 0.0)
		var hoop := Kit2.part(Kit2.hoop(0.86, 1.0), mat, Vector3.ZERO, Vector3.ZERO, false)
		c.fx().add_child(hoop)
		hoop.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way) if way.y > -0.999 else Quaternion(Vector3.RIGHT, PI)), from + way * 0.5)
		hoop.reset_physics_interpolation()
		var tw := hoop.create_tween()
		tw.tween_interval(0.045 * i)
		tw.tween_method(func(x: float) -> void:
			hoop.global_position = from + way * (0.5 + (PUSH_FAR - 1.0) * x)
			hoop.basis = hoop.basis.orthonormalized().scaled(Vector3.ONE * (0.35 + 4.2 * x))
			mat.albedo_color.a = 0.42 * (1.0 - x) * smoothstep(0.0, 0.1, x), 0.0, 1.0, 0.36).set_ease(Tween.EASE_OUT)
		tw.tween_callback(hoop.queue_free)


# --- F: Ketamine -----------------------------------------------------------------------------------------------------

func _ketamine() -> Move:
	var arm := {"arm_r": Vector3(58, -6, 0), "fore_r": Vector3(56, 0, 0), "hand_r": Vector3(0, 0, 40), "fist_l": Vector3(1, 0, 0)} # Into his right arm, and he looks at it.
	var up := arm.merged({"head": Vector3(2, 4, 6), "chest": Vector3(0, 14, 0), "arm_l": Vector3(98, 34, 0), "fore_l": Vector3(70, 0, 0)})
	var jab := arm.merged({"head": Vector3(12, -14, -8), "chest": Vector3(6, -6, 0), "arm_l": Vector3(64, 4, 0), "fore_l": Vector3(68, 0, 0)})
	var m := Move.new("Ketamine", "For %d s nothing hurts yet: every hit is spread over the %d s after it. It all counts for whoever dealt it." % [int(HIGH_FOR), int(LATER)]).time(0.75, 0.5) \
		.with({"cooldown": 20.0, "icon": "KET", "walk": 0.8, "light": true, "reach": 40.0, "anim": Clip.make(0.75, [[0.0, {}], [0.14, up], [0.26, jab], [0.55, jab, "line"], [0.75, {}]], {"aims": false})})
	Arts.wield(m, "needle")
	m.at(0.0, func(c: Cast) -> void: c.voice("ketamine"))
	return m.at(0.26, func(c: Cast) -> void:
		c.sound(SFX + "inject", 0.0)
		c.f.buff("ketamine", HIGH_FOR, {"color": KETAMINE})
		c.f.buff("ghosting", 1.8, {}) # It gets to his eyes first.
		c.fx().ring(c.f.center(), 1.6, KETAMINE)
		c.fx().burst(c.f.head_point(), {"count": 16, "speed": 2.4, "spread": 180.0, "color": Color(KETAMINE, 0.8), "size": 0.12, "life": 0.7, "gravity": -1.0, "box": 0.2}))


# --- R: Maximum Pain I Must Endure -----------------------------------------------------------------------------------

func _pain() -> Move:
	var takes_it := {"spine": Vector3(-10, 0, 0), "chest": Vector3(-20, 0, 0), "head": Vector3(-30, 0, 0), "arm_l": Vector3(-10, 72, 0), "arm_r": Vector3(-10, 72, 0), "fore_l": Vector3(24, 0, 0), "fore_r": Vector3(24, 0, 0), "fist_l": Vector3.ZERO}
	var m := Move.new("Maximum Pain I Must Endure", "For %d s nothing hurts or moves him. All of that damage becomes a shield that lasts %d s longer." % [int(ENDURES), int(SHIELD_FOR)]).time(0.6, 0.3) \
		.with({"cooldown": 18.0, "icon": "PAIN", "walk": 0.8, "light": true, "reach": 5.0, "anim": Clip.make(0.6, [[0.0, {}], [0.12, takes_it], [0.42, takes_it, "line"], [0.6, {}]], {"aims": false})})
	return m.at(0.0, func(c: Cast) -> void:
		c.voice("pain")
		c.f.buff("enduring", ENDURES, {"braced": true, "color": PAIN})
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.6, PAIN)
		c.fx().light(c.f.center(), PAIN, 6.0, 6.0, 0.4)
		c.f.body.squash(0.25))


func endures(f: Fighter, h: Dictionary, d: float) -> float:
	if f.has_buff("enduring"):
		f.arena.tell.rpc(f.seat, "endured", Vector3(d, 0, 0), Vector3.ZERO)
		return 0.0
	if f.has_buff("ketamine") and not h.has("paid"):
		f.arena.tell.rpc(f.seat, "owes", Vector3(d, -1.0 if h.get("own", false) else float(h.a), 0), Vector3.ZERO)
		return 0.0
	return d


## What the ketamine has put off comes due, a little all the time. The host takes it twice a second, in the name of whoever it is from.
func _suffers(f: Fighter, dt: float) -> void:
	var owed: Array = f.mem.get("owed", [])
	if owed.is_empty() and not f.mem.has("due"):
		return
	var due: Dictionary = f.mem.get_or_add("due", {})
	for o: Array in owed:
		var now := minf(o[1], o[2] * dt)
		o[1] -= now
		due[o[0]] = float(due.get(o[0], 0.0)) + now
	f.mem.owed = owed.filter(func(o: Array) -> bool: return o[1] > 0.0001)
	f.mem.pay = f.mem.get("pay", 0.5) - dt
	if f.mem.pay > 0.0 or f.safe > 0.0 or f.shut_in() >= 0 or f.flag("stopped"):
		return
	f.mem.pay = 0.5
	f.mem.erase("due")
	if not f.arena.host():
		return
	for by: int in due:
		if not f.alive() or due[by] <= 0.0:
			continue
		var h := {"a": by, "v": f.seat, "d": due[by], "k": Vector3.ZERO, "st": 0.0, "melee": false, "q": true, "r": true, "n": -1, "t": "owed", "paid": true, "dr": true}
		if by < 0:
			h.own = true
		f.arena._judge(h)


static func _debt(f: Fighter) -> float:
	var all := 0.0
	for o: Array in f.mem.get("owed", []):
		all += o[1]
	return all


func pool(f: Fighter) -> Array:
	if f.has_buff("enduring"):
		return ["PAIN", f.buffs.enduring.left / ENDURES, PAIN, "%d" % ceili(f.shield())]
	var debt := _debt(f)
	if debt > 0.0 or f.has_buff("ketamine"):
		return ["KETAMINE", clampf(debt / maxf(f.health, 1.0), 0.0, 1.0), KETAMINE, "-%d" % ceili(debt)]
	return []


func wiped(f: Fighter) -> void:
	for key: String in ["owed", "due", "pay"]:
		f.mem.erase(key)
	_out_of_the_car(f)


# --- What everybody has to know --------------------------------------------------------------------------------------

func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	var fx := f.arena.fx
	match what:
		"deflected":
			var way := (b - a).normalized() if a.distance_to(b) > 0.1 else Vector3.UP
			Sfx.at(SFX + "deflect", a, 0.0, randf_range(0.95, 1.08))
			fx.sparks(a, way, GREEN, 16, 14.0)
			fx.light(a, GREEN, 5.0, 5.0, 0.12)
			fx.slash(f, GREEN, 1.7, 80.0, -80.0, randf_range(-50.0, 50.0), 0.18, 0.7)
			f.body.squash(-0.06)
		"owes":
			f.mem.get_or_add("owed", []).append([int(a.y), a.x, a.x / LATER])
			fx.burst(f.center(), {"count": 8, "speed": 2.0, "spread": 180.0, "color": Color(KETAMINE, 0.7), "size": 0.12, "life": 0.6, "gravity": -1.0, "box": 0.3})
		"endured":
			var left: float = f.buffs.enduring.left if f.has_buff("enduring") else 0.0
			f.buff("shield", left + SHIELD_FOR, {"shield": f.shield() + a.x})
			fx.ring(f.center(), 1.3, PAIN, 0.22)
		"go":
			_goes(f, b)
		"crashed":
			_crashed(f, a, b)
		"brakes":
			if f.cast and f.cast.move == ult:
				Sfx.at("sfx/ae86/skid", a, -4.0)
				f.cast.finish()


# --- Q: 2001 Honda Civic ---------------------------------------------------------------------------------------------
# c.data: car, dir (which way he drives, once he does), dead (when it hit the wall), slow, whack.

func _drive() -> Move:
	var sits := {"hips_at": Vector3(0, 0.02, 0), "hips": Vector3(-6, 0, 0), "spine": Vector3(4, 0, 0), "chest": Vector3(2, 0, 0), "head": Vector3(-2, 0, 0), "leg_l": Vector3(84, 10, 0), "leg_r": Vector3(84, 8, 0), "shin_l": Vector3(50, 0, 0), "shin_r": Vector3(44, 0, 0),
		"arm_l": Vector3(74, 12, 0), "arm_r": Vector3(74, 12, 0), "fore_l": Vector3(20, 0, 0), "fore_r": Vector3(20, 0, 0), "fist_l": Vector3(1, 0, 0), "fist_r": Vector3(1, 0, 0)}
	var hop := {"spine": Vector3(20, 0, 0), "leg_l": Vector3(80, 10, 0), "leg_r": Vector3(80, 10, 0), "shin_l": Vector3(110, 0, 0), "shin_r": Vector3(110, 0, 0), "arm_l": Vector3(60, 50, 0), "arm_r": Vector3(60, 50, 0)}
	var secs := GETS_IN + DRIVES + 0.6
	var bounce: Array = [[0.0, {}], [0.2, hop], [0.42, sits, "in"]]
	for i in 9: # The suspension has seen better days.
		bounce.append([GETS_IN + 0.1 + i * 0.2, sits.merged({"head": Vector3(-2 + 5 * (i % 2), 0, 3 - 6 * (i % 2))}, true), "line"])
	bounce.append([secs, sits, "line"])
	var m := Move.new("2001 Honda Civic", "Straight ahead, over everybody in the way, and they come along on the bonnet: %d. Into a wall with them: %d more. Jump or dodge to get out early." % [int(RUN_OVER), int(CRASHED)]) \
		.time(secs, secs).with({"icon": "CIVIC", "walk": 0.0, "turn": false, "tough": true, "reach": 26.0, "anim": Clip.make(secs, bounce, {"aims": false})})
	m.at(0.0, func(c: Cast) -> void:
		var car := Civic.new()
		c.data.car = car
		c.f.set_meta("civic", car)
		c.f.add_child(car)
		car.position.y = 5.0
		_place(c, 0.0)
		car.reset_physics_interpolation())
	m.during(0.0, GETS_IN, func(c: Cast, _dt: float) -> void:
		c.f.facing = c.f.intent.yaw
		if c.mine():
			c.f.velocity = Vector3(0, minf(c.f.velocity.y, 0.0), 0))
	m.at(0.3, func(c: Cast) -> void: # It lands on its wheels, more or less.
		c.fx().dust(c.f.global_position, 22)
		c.sound("sfx/ae86/bump", 2.0)
		for w: Variant in c.arena.views:
			w.shake_at(c.f.global_position, 0.35))
	m.at(GETS_IN - 0.25, func(c: Cast) -> void: c.sound(SFX + "engine", 2.0))
	m.at(GETS_IN, func(c: Cast) -> void:
		if c.mine():
			c.arena.tell.rpc(c.f.seat, "go", c.f.global_position, c.flat()))
	m.during(0.0, secs, func(c: Cast, dt: float) -> void:
		_place(c, dt)
		if c.data.has("dir"):
			_drives(c, dt))
	return m.after(func(c: Cast) -> void:
		_throw_off(c)
		Kit2.let_go(c)
		_out_of_the_car(c.f)
		if c.f.alive() and c.mine():
			c.f._dash_left = 0.0
			c.f._air_jumps = air_jumps
			c.f.velocity = Vector3(0, 9.0, 0))


func _goes(f: Fighter, dir: Vector3) -> void:
	if f.cast and f.cast.move == ult and not f.cast.data.has("dir"):
		f.cast.data.dir = (dir * Vector3(1, 0, 1)).normalized()
		Sfx.at("sfx/ae86/skid", f.global_position, -4.0, 1.1)


static func _at_the_wheel(f: Fighter) -> bool:
	return f.has_meta("civic")


## Puts the car under him and him into the car, and leans both with the ground.
func _place(c: Cast, dt: float) -> void:
	var f := c.f
	var car: Civic = c.data.car
	if not is_instance_valid(car):
		return
	if c.data.has("dir"):
		f.facing = atan2(-c.data.dir.x, -c.data.dir.z)
	var ahead := Intent.dir_of(f.facing, 0.0)
	var pitch := 0.0
	var front := c.arena.ray(f.global_position + ahead * 1.3 + Vector3.UP * 1.4, f.global_position + ahead * 1.3 + Vector3.DOWN * 1.6)
	var rear := c.arena.ray(f.global_position - ahead * 1.3 + Vector3.UP * 1.4, f.global_position - ahead * 1.3 + Vector3.DOWN * 1.6)
	if not front.is_empty() and not rear.is_empty():
		pitch = clampf(atan2(front.position.y - rear.position.y, 2.6), -0.6, 0.6)
	c.data.pitch = lerpf(c.data.get("pitch", 0.0), pitch, 1.0 - exp(-dt * 14.0))
	var fall := clampf(c.t / 0.3, 0.0, 1.0)
	var dive := 0.0 # The nose goes down as it stops, and it shakes as it goes.
	if c.data.has("dead"):
		dive = -0.16 * exp(-(c.t - float(c.data.dead)) * 7.0)
	elif c.data.has("dir"):
		dive = sin(c.t * 41.0) * 0.012
	car.basis = Basis(Vector3.UP, f.facing + PI) * Basis(Vector3.RIGHT, -(c.data.pitch + dive))
	car.position = Vector3.UP * (5.0 * (1.0 - fall * fall) + absf(sin(c.t * 29.0)) * (0.02 if c.data.has("dir") else 0.0))
	car.speed = 0.0 if c.data.has("dead") else FAST if c.data.has("dir") else 0.0
	var inside := smoothstep(0.12, 0.42, c.t)
	f.body.position = (car.position + car.basis * Civic.SEAT) * inside + Vector3.UP * sin(inside * PI) * 0.9 * (1.0 - inside)
	for v in Kit2.held(c): # Face down on the bonnet, looking in at him.
		v.facing = f.facing + PI
		Kit2.carry(c, v, Vector3.ZERO, Vector3(-68.0, 0.0, 9.0 * sin(c.t * 23.0 + v.seat)))


static func _out_of_the_car(f: Fighter) -> void:
	if not f.has_meta("civic"):
		return
	var car: Variant = f.get_meta("civic")
	f.remove_meta("civic")
	f.body.position = Vector3.ZERO
	if is_instance_valid(car):
		for i in 3:
			f.arena.fx.smoke(car.global_position + car.global_basis.z * (i - 1) * 1.5 + Vector3.UP * 0.7, 1.3, Color(0.75, 0.75, 0.75, 0.6), 12, 0.9)
		car.queue_free()


## Everybody on the bonnet has a place there.
func holds(f: Fighter, v: Fighter) -> Variant:
	if not f.alive() or f.cast == null or f.cast.move != ult or not is_instance_valid(f.cast.data.get("car")):
		return null
	var n := Kit2.held(f.cast).find(v)
	var at: Vector3 = [Vector3(0, 1.2, 1.55), Vector3(0.62, 1.15, 1.35), Vector3(-0.62, 1.15, 1.35), Vector3(0, 1.75, 0.0)][clampi(n, 0, 3)]
	var car: Civic = f.cast.data.car
	return f.global_position + car.position + car.basis * at + Vector3.DOWN * v.def.height * 0.5


func _drives(c: Cast, dt: float) -> void:
	var f := c.f
	var dir: Vector3 = c.data.dir
	if c.data.has("dead"):
		if c.mine():
			f.dash(Vector3.ZERO, 0.05, false)
			if c.t - float(c.data.dead) > 0.3:
				c.arena.tell.rpc(f.seat, "brakes", f.global_position, Vector3.ZERO)
		return
	c.data.puff = c.data.get("puff", 0.0) - dt
	if c.data.puff <= 0.0:
		c.data.puff = 0.06
		c.fx().smoke(f.global_position - dir * 2.3 + Vector3.UP * 0.25, 0.4, Color(0.25, 0.25, 0.27, 0.45), 3, 0.7)
	if not c.mine():
		return
	var side := dir.cross(Vector3.UP)
	for v in c.arena.targets(f):
		var d := v.global_position - f.global_position
		var flat := d * Vector3(1, 0, 1)
		if absf(flat.dot(side)) < Civic.WIDE + v.radius() and flat.dot(dir) > -1.4 and flat.dot(dir) < Civic.NOSE + 0.3 + v.radius() and d.y > -v.def.height * v.size() * 0.9 and d.y < 1.5 and not c.arena.wall_between(f.center() + Vector3.UP * 0.4, v.center()):
			c.hit(v, {"dmg": RUN_OVER, "knock": 0.0, "stun": 0.4, "hold": 4.0, "melee": false, "dir": dir, "tag": "civic", "more": true, "drops": true, "sound": "sfx/ae86/splat"})
	c.data.whack = c.data.get("whack", 0.0) - dt
	if c.data.whack <= 0.0:
		c.data.whack = 0.15
		c.arena.whack(f, f.global_position + dir * 1.8 + Vector3.UP * 0.6, 1.1, {"dmg": RUN_OVER, "knock": 20.0, "dir": dir})
	var moved: Vector3 = (f.global_position - c.data.get("last", f.global_position)) * Vector3(1, 0, 1)
	c.data.slow = int(c.data.get("slow", 0)) + 1 if c.data.has("last") and moved.dot(dir) < FAST * dt * 0.25 and f.freeze <= 0.0 else 0
	c.data.last = f.global_position
	var wall := _wall_ahead(c, dir, side, FAST * dt)
	if not wall.is_empty() or c.data.slow > 3:
		c.arena.tell.rpc(f.seat, "crashed", wall.position if not wall.is_empty() else f.global_position + dir * Civic.NOSE + Vector3.UP * 0.6, dir)
		return
	var stops := c.t > GETS_IN + DRIVES
	if f.bot: # They know where the floor ends.
		var edge := f.global_position + dir * 4.5 + Vector3.UP * 0.8
		stops = stops or c.arena.ray(edge, edge + Vector3.DOWN * 8.0).is_empty()
	elif c.t > GETS_IN + 0.25:
		stops = stops or f._want(Intent.JUMP) or f._want(Intent.DODGE)
	if stops:
		c.arena.tell.rpc(f.seat, "brakes", f.global_position, Vector3.ZERO)
		return
	f.dash(dir * FAST, 0.1, false)


## The first thing the front of the car would run into: no slope, and not a wall it only brushes past.
static func _wall_ahead(c: Cast, dir: Vector3, side: Vector3, step: float) -> Dictionary:
	var at := c.f.global_position
	for x: float in [0.0, -0.7, 0.7]:
		for y: float in [0.55, 1.2]:
			var from := at + side * x + Vector3.UP * y
			var hit := c.arena.ray(from, from + dir * (Civic.NOSE + step))
			if not hit.is_empty() and hit.normal.y < 0.5 and hit.normal.dot(dir) < (-0.35 if x == 0.0 else -0.6):
				return hit
	return {}


func _crashed(f: Fighter, at: Vector3, dir: Vector3) -> void:
	var c := f.cast
	if c == null or c.move != ult or c.data.has("dead"):
		return
	c.data.dead = c.t
	c.data.dir = dir
	var fx := f.arena.fx
	fx.explosion(at, 2.2, Color("ffb35a"))
	fx.debris(at, "crate")
	fx.burst(at, {"count": 36, "dir": -dir + Vector3.UP * 0.7, "spread": 60.0, "speed": 9.0, "color": Color(0.8, 0.9, 0.95, 0.8), "add": false, "size": 0.07, "life": 0.9, "gravity": 14.0})
	Sfx.at("sfx/ae86/crash", at, 4.0)
	Sfx.at("common/glass", at, 0.0)
	for w: Variant in f.arena.views:
		w.shake_at(at, 0.9)
	if not c.mine():
		return
	f._dash_left = 0.0
	f.velocity = Vector3.ZERO
	for v in Kit2.held(c):
		c.hit(v, {"key": "crash", "dmg": CRASHED, "knock": 15.0, "lift": 0.7, "dir": -dir, "stun": 0.5, "melee": false, "last": true, "tag": "crashed"})


## Whoever still hangs on when he stops flies on without him.
static func _throw_off(c: Cast) -> void:
	if not c.mine() or not c.data.has("dir") or c.data.has("dead"):
		return
	for v in Kit2.held(c):
		c.hit(v, {"key": "off", "dmg": THROWN, "knock": 18.0, "lift": 0.45, "dir": c.data.dir, "stun": 0.4, "melee": false, "last": true, "tag": "off"})


# --- Computer players ------------------------------------------------------------------------------------------------

func bot_holds(f: Fighter) -> int:
	return Intent.SPECIAL if f.cast and f.cast.move == special and not f.cast.released and f.cast.charge < 0.9 and (f.cast.charge < 0.25 or _shot_at(f)) else 0


## Whether something is on its way to him, or somebody with a gun looks at him from afar.
static func _shot_at(f: Fighter) -> bool:
	for s: Shot in f.arena.shots.values():
		if s.owner_f != f and not s.stuck and (f.center() - s.global_position).dot(s.velocity) > 0.0 and s.global_position.distance_to(f.center()) < 16.0:
			return true
	return false


func answer(f: Fighter, _b: Bot, _v: Fighter, slot: int) -> int:
	return Intent.SPECIAL if slot < 0 and f.can_use(1) else 0


func habits(f: Fighter, b: Bot) -> void:
	var hurt := b.life(f)
	b.guard = f.can_use(1)
	b.from = {1: Vector2(4.0, 30.0), 2: Vector2(0.0, 7.5), 3: Vector2(3.0, 24.0), 4: Vector2(0.0, 14.0), 5: Vector2(0.0, 5.0)}
	b.want = {1: 3.0 if _shot_at(f) else 0.0, 2: 1.4, 3: 2.5 if b.busy(b.goal) else 1.0, 4: 2.5 if hurt < 0.75 and b.near < 9.0 else 0.0, 5: 3.0 if b.near < 5.0 and (hurt < 0.6 or _debt(f) > 15.0) else 0.2}
	if b.far > 6.0 or not f.is_on_floor(): # On foot he gets nowhere.
		var way := f.intent.move
		if way.length() > 0.3 and f.velocity.y < 1.0 and b.chance(9.0) and (f.is_on_floor() or f.velocity.y < -2.0) and b.floor_at(way.normalized() * 6.0):
			b.hold |= Intent.JUMP
