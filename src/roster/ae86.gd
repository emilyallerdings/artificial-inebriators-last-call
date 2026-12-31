extends "res://src/roster/parts/guest.gd"
## Initial D's tofu delivery car, as it was in the first game: a real car. It goes where its wheels point, can't sidestep, and its weapon is
## its bumper. When the ultimate comes, Asgore takes the wheel. How it drives and hits: parts/ae86_driving.gd. How it rolls, leans and
## sounds: parts/ae86_chassis.gd. How it ends: death_acts.gd.

const Chassis := preload("res://src/roster/parts/ae86_chassis.gd")
const Driving := preload("res://src/roster/parts/ae86_driving.gd")
const ORANGE := Color("ff8c26")
const KING_FOR := 8.0
const HORN := 7.0 ## Metres.
const OIL := 3.4 ## Metres.
const OIL_FOR := 7.0


func setup() -> void:
	guest("AE86 TRUENO", "It drives like a car. It hits people with itself.", "Brawler", Weight.HEAVY, Color("f2f2f2"), 1.26, 0.9)
	sounds = {"punch": "sfx/ae86/bump", "punch_heavy": "sfx/ae86/sideswipe", "launch": "", "dash": "sfx/ae86/chirp", "whoosh": "", "jump": "sfx/ae86/blip", "land": "sfx/ae86/land",
		"step": "", "star": "sfx/ae86/pull", "ult_start": ""}
	tough = 90.0 # Less than anybody its weight, as in the first game: whoever stops it has it.
	speed = Driving.TOP
	wheels = true
	view_back = 6.2
	view_side = 0.0
	attack = [Move.new("Nitro", "Hold for more speed, in the air too. Ram people: twice as fast hits four times as hard, and a long straight run-up makes it faster and faster. Drifting fills the tank.") \
		.with({"pedal": true, "icon": "N2O", "reach": 3.0})]
	special = _horn()
	trick = _oil()
	power = Move.new("Handbrake", "Hold and steer to drift. A long drift fills the nitro and ends in a burst of speed.").with({"pedal": true, "on_dodge": true, "icon": "DRIFT", "reach": 3.0})
	gadget = _gas()
	ult = _king()
	crumples = false


## La Cucaracha.
func _horn() -> Move:
	return Arts._move("Horn", "HONK! Pushes everybody close by away, and the fright slows them down.", "BEEP", 7.0, 0.4, HORN - 1.0, null, {"walk": 1.0}) \
		.at(0.0, func(c: Cast) -> void:
			var at := c.f.global_position + Vector3.UP * 0.6
			c.sound("horn", 1.0)
			c.sound("honk", -2.0)
			c.f.body.squash(-0.14)
			c.fx().word("HONK!", c.f.top() + Vector3.UP * 0.3, Color("ffe566"), 1.2, 0.8)
			for i in 3:
				c.fx().ring(at, HORN * (0.5 + 0.25 * i), Color("ffe566"), 0.25 + 0.1 * i)
			if not c.mine():
				return
			for v in c.arena.targets(c.f):
				var gap := maxf(v.center().distance_to(at) - v.radius(), 0.0)
				if gap > HORN or c.arena.wall_between(at, v.center()):
					continue
				var hard := lerpf(1.0, 0.6, gap / HORN)
				c.hit(v, {"dmg": 3.0 * hard, "knock": 10.5 * hard, "lift": 0.35, "stun": 0.36, "melee": false, "sound": "", "word": "!?", "buff": ["startled", 1.4, {"speed": 0.6}]})
			c.arena.whack(c.f, at, 3.5, {"dmg": 3.0}))


## Lets the oil out on the road behind it.
func _oil() -> Move:
	return Arts._move("Oil Slick", "Drops a puddle that slows everybody else in it to half their speed. It lies there for 7 seconds.", "OIL", 11.0, 0.35, 5.0, null, {"walk": 1.0}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("latch", -3.0)
			c.sound("splat", -3.0, 0.8)
			var floor_ := c.arena.ray(c.f.global_position + Vector3.UP * 0.6, c.f.global_position + Vector3.DOWN * 14.0)
			if floor_.is_empty():
				return
			var up: Vector3 = floor_.normal
			var look := Node3D.new()
			var ink := StandardMaterial3D.new()
			ink.albedo_color = Color(0.02, 0.02, 0.03)
			ink.metallic = 0.9
			ink.metallic_specular = 1.0
			ink.roughness = 0.08
			ink.rim_enabled = true
			ink.rim = 0.6
			look.add_child(Kit.disc(OIL * 0.9, 0.02, ink))
			for i in 7: # Its edge isn't round.
				var spot := Kit.disc(OIL * c.rng.randf_range(0.22, 0.4), 0.018, ink)
				look.add_child(spot)
				spot.position = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + c.rng.randf_range(-0.3, 0.3)) / 7.0) * OIL * 0.72 + Vector3.DOWN * 0.002 * i
			look.quaternion = Quaternion(Vector3.UP, up) if up.dot(Vector3.UP) < 0.9999 else Quaternion.IDENTITY
			c.fx().burst(floor_.position + Vector3.UP * 0.2, {"count": 26, "speed": 6.0, "color": Color(0.03, 0.03, 0.05, 0.95), "add": false, "size": 0.16, "life": 0.5, "gravity": 16.0})
			c.thing({"at": floor_.position + up * 0.03, "look": look, "life": OIL_FOR, "tick": _slick}))


## Every machine works it out for itself: it doesn't hurt, it only slows.
static func _slick(t: Thing, dt: float) -> void:
	t.look.scale = Vector3.ONE * maxf(1.0 - pow(1.0 - minf(t.age / 0.3, 1.0), 3.0), 0.05) * clampf(t.life / 0.4, 0.05, 1.0)
	t.mem.wait = t.mem.get("wait", 0.0) - dt
	if t.mem.wait > 0.0:
		return
	t.mem.wait = 0.1
	for v in t.cast.arena.enemies(t.cast.f):
		var d := v.global_position - t.global_position
		if v.untouchable() or absf(d.y) > 1.2 or Vector2(d.x, d.z).length() > OIL + 0.2 or not v.grounded():
			continue
		if not v.has_buff("slipping"):
			Sfx.at("sfx/ae86/splat", v.global_position, -8.0, 1.2)
		Kit2.keep_buff(v, "slipping", 1.2, {"speed": 0.5})
		if v.velocity.length() > 2.0:
			t.cast.arena.fx.burst(v.global_position + Vector3.UP * 0.08, {"count": 3, "dir": Vector3.UP, "spread": 45.0, "speed": 3.0, "color": Color(0.03, 0.03, 0.05, 0.9), "add": false, "size": 0.09, "life": 0.35, "gravity": 14.0})


## Foot down, eurobeat on. The exhaust spits fire for as long as it lasts (see the chassis).
func _gas() -> Move:
	var m := Arts._move("Overclock", "GAS GAS GAS! 8 seconds: faster, quicker off the mark, and hitting people doesn't slow it down.", "GAS", 20.0, 0.4, 9.0, null, {"walk": 1.0}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.buff(Driving.GAS, KING_FOR, {"speed": 1.3, "color": ORANGE})
			c.sound("pull", 0.0, 1.1)
			Chassis.of(c.f).rev = 1.0
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.6, ORANGE, 0.4)
			c.fx().burst(c.f.center(), {"count": 24, "speed": 5.0, "color": Color(2.4, 1.2, 0.4), "size": 0.12, "life": 0.6, "gravity": -4.0}))
	return Arts.tune(Arts.shout(m, "GAS GAS GAS!", 0.02, 1.3), "ae86_gas", KING_FOR)


## He has had a beer, and nobody else touches the wheel until it is empty. The song is the owner's recording (music/ult_ae86).
func _king() -> Move:
	var m := Arts.ult(Arts._move("King Asgore", "Asgore drives for 8 seconds, faster than ever, and runs everybody over. Whoever he hits lies flat for a while.", "KING", 0.0, 0.5, 40.0, null, {"walk": 1.0})) \
		.at(0.0, func(c: Cast) -> void:
			c.f.buff(Driving.KING, KING_FOR, {"speed": 1.6, "taken": 0.6, "anchored": true, "color": Color("ffd94d")})
			c.sound("truck", 0.0)
			Chassis.of(c.f).rev = 1.0
			c.fx().word("KING ASGORE TAKES THE WHEEL!", c.f.top() + Vector3.UP * 1.1, Color("ffd94d"), 1.3, 1.6))
	return Arts.tune(m, "ult_ae86", KING_FOR, true)


# --- What makes it a car ---------------------------------------------------------------------------------------------

func drive(f: Fighter, dt: float) -> bool:
	return Driving.go(f, dt)


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	Driving.tick(f, dt)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	Driving.told(f, what, a, b)


func ready(f: Fighter, slot: int) -> bool:
	return slot != 0 or Driving.tank(f) > 0.0


func pool(f: Fighter) -> Array:
	return ["NITRO", Driving.tank(f) / Driving.TANK, Color("66ccff")]


## Nothing of it is aimed.
func sights(_f: Fighter, _hud: Hud) -> int:
	return 1


func camera(f: Fighter, v: View, dt: float) -> void:
	if v.own == f:
		Driving.follow(f, dt)


## A push doesn't stop three quarters of a ton that is rolling.
func took(f: Fighter, h: Dictionary) -> void:
	if f.is_local and f.state == Fighter.S.HURT and h.a != f.seat:
		var going: Vector3 = f.mem.get("going", Vector3.ZERO)
		f.velocity = going * 0.8 + (h.k as Vector3) * 0.6


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	var fx := f.arena.fx
	match tag:
		"ram":
			fx.sparks(v.center(), Vector3.UP, Color("ffb648"), 14)
			f.body.squash(-0.12)
		"flat":
			fx.dust(v.global_position, 16)
			f.body.squash(0.2)


func dress(f: Fighter, body: Body) -> void:
	var d := FighterDef.new()
	d.id = "ae86_asgore"
	d.height = 2.3
	d.stance = {"arm_l": Vector3(160, 24, 0), "arm_r": Vector3(62, -4, 0), "fore_l": Vector3(20, 0, 0), "fore_r": Vector3(30, 0, 0), "leg_l": Vector3(52, 2, 0), "leg_r": Vector3(52, 2, 0),
		"shin_l": Vector3(84, 0, 0), "shin_r": Vector3(84, 0, 0), "hips_at": Vector3.ZERO}
	var king := Body.new()
	Chassis.on(f, body, king)
	king.setup(d)
	king.scale = Vector3.ONE * 0.72
	king.rotation.y = PI # Inside the car, whose front is the other way.
	king.position = Vector3(-0.16, 0.38, -0.3)
	king.visible = false


# --- As a computer player --------------------------------------------------------------------------------------------

## A run-up, through them at full speed, out the other side, and round again. It steers by itself towards where the bot wants to go.
func habits(f: Fighter, b: Bot) -> void:
	var nose := Driving.ahead(f)
	var there := (b.to * Vector3(1, 0, 1)).normalized()
	var off := nose.angle_to(there) if there != Vector3.ZERO else 0.0
	var fast := Driving.along(f)
	var hit := f.arena.clock - float(f.mem.get("rammed", {}).get(b.goal.get_instance_id(), -99.0)) < 0.7
	var level := b.sight and absf(b.to.y) < 2.0
	if hit or (level and b.far < 7.0 and off > 0.7 and fast > 3.0):
		b.go = nose
	elif level:
		b.go = there
	if level and off < 0.25 and b.far > 4.0 and Driving.tank(f) > 12.0:
		b.hold |= Intent.ATTACK
	elif level and off > 1.0 and fast > 9.0 and b.far > 6.0: # Round with the handbrake.
		b.hold |= Intent.DODGE
	b.want = {1: 2.0 if fast < 8.0 else 0.5, 2: 3.0 if off > 1.6 and b.far < 12.0 else 0.0, 5: 2.0 if b.sight and b.far > 5.0 and not Driving.king(f) else 0.0, 3: 2.0}
	b.from[2] = Vector2(0.0, 12.0)
	b.from[5] = Vector2(4.0, 30.0)
	b.from[3] = Vector2(0.0, 40.0)


## It can't sidestep, but it can hop, and jump on out of the air.
func answer(f: Fighter, _b: Bot, _v: Fighter, _slot: int) -> int:
	return Intent.JUMP if Driving.may_hop(f) else Intent.DODGE
