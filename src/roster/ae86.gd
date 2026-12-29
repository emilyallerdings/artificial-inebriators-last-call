extends "res://src/roster/parts/guest.gd"
## Initial D's tofu delivery car, and the song about driving in a car: when the ultimate comes, Asgore takes the wheel.
## How it rolls, leans and sounds while driving: parts/ae86_chassis.gd.

const Chassis := preload("res://src/roster/parts/ae86_chassis.gd")
const GAS := "Gas Gas Gas"


func setup() -> void:
	guest("AE86 TRUENO", "Tofu delivery. Don't spill the water.", "Brawler", Weight.HEAVY, Color("f2f2f2"), 1.26, 0.9)
	sounds = {"punch": "sfx/ae86/bump", "punch_heavy": "sfx/ae86/sideswipe", "launch": "", "dash": "sfx/ae86/chirp", "whoosh": "", "jump": "sfx/ae86/blip", "land": "sfx/ae86/land",
		"step": "", "star": "sfx/ae86/pull", "ult_start": ""}
	attack = [_tap(), _flick()]
	special = _gutter()
	trick = _drift()
	power = _tofu()
	gadget = _gas()
	ult = _drive()
	crumples = false # On his nose he would stand there like a gravestone.
	for m: Move in [power]: # Whoever these kill falls down on the spot.
		m.drops = true


## The car on its wheels, for poses.
static func _car(f: Fighter) -> Chassis:
	return f.get_meta("chassis")


## A foot off the brake: it squats on its rear wheels and rams, nose down.
func _tap() -> Move:
	return blow("Bumper Tap", "Rolls back and rams with the bumper.", "BUMP", 0.46, 0.34, 2.8, null, {"lunge": 4.2}) \
		.at(0.02, func(c: Cast) -> void:
			c.sound("chirp", -9.0, 1.15)
			_car(c.f).burn = 1.0) \
		.during(0.0, 0.46, func(c: Cast, _dt: float) -> void:
			var squat := smoothstep(0.0, 0.09, c.t) * (1.0 - smoothstep(0.09, 0.14, c.t))
			var dive := smoothstep(0.1, 0.15, c.t) * (1.0 - smoothstep(0.18, 0.44, c.t))
			_car(c.f).pose(0.0, 8.0 * dive - 7.0 * squat, 0.45 * dive - 0.35 * squat)) \
		.at(0.13, func(c: Cast) -> void:
			c.melee({"dmg": 6.8, "knock": 6.0, "lift": 0.35, "reach": 3.0, "arc": 80.0, "sound": "sfx/ae86/bump"})
			c.fx().sparks(c.f.global_position + c.flat() * 1.6 + Vector3.UP * 0.4, c.flat() + Vector3.UP * 0.4, Color("ffb648"), 8)
			c.fx().dust(c.f.global_position - c.flat() * 1.2, 6, -c.flat())
			c.f.body.squash(-0.1))


## Handbrake: the tail comes all the way round on smoking tyres, and he catches it again facing the way he was.
func _flick() -> Move:
	return blow("Tail Flick", "Handbrake up: the tail goes round and takes everybody close with it.", "TAIL", 0.7, 0.52, 2.8, null, {"lunge": 1.5}) \
		.at(0.03, func(c: Cast) -> void: c.sound("skid", -2.0)) \
		.during(0.0, 0.7, func(c: Cast, _dt: float) -> void:
			var x := smoothstep(0.02, 0.5, c.t)
			_car(c.f).pose(360.0 * x, 0.0, 0.0, 7.0 * sin(x * PI))
			_car(c.f).burn = 1.0 if c.t < 0.45 else 0.0) \
		.at(0.24, func(c: Cast) -> void:
			c.melee({"dmg": 10.2, "knock": 14.0, "lift": 0.4, "reach": 3.1, "arc": 360.0, "sound": "sfx/ae86/sideswipe"})
			c.f.body.squash(0.08))


## The left wheels drop into the gutter and hold the line, the right ones come off the road.
func _gutter() -> Move:
	var hit := {"dmg": 11.0, "knock": 16.0, "reach": 2.6, "arc": 170.0, "lift": 0.55}
	return Arts.shout(Arts._move("Gutter Run", "Hooks the inside wheels in the gutter and shoots past everybody.", "GUTTER", 6.0, 0.62, 10.5, null, {"walk": 0.0}), "DEJA VU!", 0.06) \
		.at(0.02, func(c: Cast) -> void: c.sound("pull", -1.0, 1.1)) \
		.at(0.06, func(c: Cast) -> void:
			c.dash(c.flat() * 25.0, 0.42, false)
			c.sound("gutter", -5.0)) \
		.during(0.06, 0.5, func(c: Cast, _dt: float) -> void: c.melee(hit)) \
		.during(0.0, 0.62, func(c: Cast, _dt: float) -> void:
			var hook := smoothstep(0.04, 0.13, c.t) * (1.0 - smoothstep(0.44, 0.6, c.t))
			_car(c.f).pose(5.0 * hook, -5.0 * smoothstep(0.0, 0.05, c.t) * (1.0 - smoothstep(0.06, 0.2, c.t)), 0.0, -11.0 * hook + sin(c.t * 48.0) * 0.8 * hook)) \
		.during(0.06, 0.46, func(c: Cast, _dt: float) -> void:
			c.fx().sparks(_car(c.f).point(Vector3(0.8, 0.1, -0.8)), -c.flat() + Vector3.UP * 0.5, Color("ffb648"), 4, 10.0))


## On the lock with the foot down, leaning on its outer wheels.
func _drift() -> Move:
	return Arts.hear(Arts.spin("Inertia Drift", "Throws the tail out and drifts a full circle through everybody.", "DRIFT", 7.0, 4, 3.4, 2.5), "drift", 0.0, -1.0) \
		.during(0.0, 0.99, func(c: Cast, _dt: float) -> void:
			var lean := smoothstep(0.02, 0.16, c.t) * (1.0 - smoothstep(0.78, 0.96, c.t))
			_car(c.f).pose(0.0, 0.0, 0.0, 8.0 * lean + sin(c.t * 30.0) * lean)
			_car(c.f).burn = 1.0 if c.t < 0.84 else 0.0)


## Swings the boot round to face them, lets the tofu go, and swings on until it looks at them again.
func _tofu() -> Move:
	var m := Arts.shots("Tofu Delivery", "Three blocks of Fujiwara tofu out of the boot. It gets everywhere.", "TOFU", 6.0, {"made": Props.tofu, "color": Color("fbf6e6"), "dmg": 4.5, "knock": 6.0, "speed": 26.0, "up": 4.0, "gravity": 18.0, "life": 1.4, "spin": 300.0,
		"shot_sound": "boot", "sound": "", "on_end": _crumbs, "buff": ["tofu", 1.4, {"speed": 0.55}]}, 3, 26.0)
	m.anim = null
	return m.at(0.0, func(c: Cast) -> void: c.sound("chirp", -9.0)) \
		.at(0.07, func(c: Cast) -> void: c.sound("latch", -5.0)) \
		.during(0.0, 0.5, func(c: Cast, _dt: float) -> void:
			var brake := smoothstep(0.12, 0.17, c.t) * (1.0 - smoothstep(0.2, 0.34, c.t))
			_car(c.f).pose(180.0 * smoothstep(0.0, 0.15, c.t) + 180.0 * smoothstep(0.25, 0.48, c.t), 7.0 * brake)
			_car(c.f).burn = 0.8 if c.t < 0.4 else 0.0)


static func _crumbs(c: Cast, at: Vector3) -> void:
	Sfx.at("sfx/ae86/splat", at, -2.0)
	c.fx().burst(at, {"count": 12, "speed": 5.0, "color": Color("fbf6e6"), "add": false, "size": 0.13, "life": 0.6, "gravity": 14.0})


## Foot down: the rear wheels spin, the nose comes up, and the exhaust spits fire for as long as it lasts (see tick).
func _gas() -> Move:
	var m := Arts.hear(Arts.boost(GAS, "Eurobeat on, foot down: faster for four seconds.", "GAS", 11.0, 4.0, {"speed": 1.5, "haste": 1.5, "damage": 1.1}), "nitro")
	m.anim = null
	return m.during(0.0, 0.45, func(c: Cast, _dt: float) -> void:
		var up := smoothstep(0.03, 0.15, c.t) * (1.0 - smoothstep(0.25, 0.45, c.t))
		_car(c.f).pose(sin(c.t * 40.0) * 2.0 * up, -7.0 * up)
		_car(c.f).burn = 1.0
		_car(c.f).rev = 1.0)


## He has had a beer: the car goes straight, but it doesn't look like it. The song is the owner's recording (music/ult_ae86).
func _drive() -> Move:
	var m := Arts.ult(Arts.steer("Driving in My Car", "King Asgore takes the wheel, right after a beer. Aim to steer.", "ASGORE", 0.0, 24.0, 2.2, {"dmg": 36.0, "knock": 25.0, "reach": 3.0, "sound": "sfx/ae86/crash"}, {"noise": "truck"}))
	m.anim = null
	Arts.shout(m, "DRIVING IN MY CAR", 0.1, 1.3)
	m.during(0.0, 2.4, func(c: Cast, _dt: float) -> void:
		var drunk := smoothstep(0.1, 0.5, c.t) * (1.0 - smoothstep(2.0, 2.35, c.t))
		var up := smoothstep(0.0, 0.1, c.t) * (1.0 - smoothstep(0.2, 0.5, c.t))
		_car(c.f).pose(sin(c.t * 7.5) * 13.0 * drunk, -9.0 * up, 0.0, sin(c.t * 7.5 + 0.9) * 4.0 * drunk)
		_car(c.f).rev = 1.0)
	return Arts.wield(Arts.tune(m, "ult_ae86", 2.6), "asgore")


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	if not f.has_buff(GAS) or f.flag("unseen"):
		return
	f.mem.flame = f.mem.get("flame", 0.0) - dt
	if f.mem.flame <= 0.0:
		f.mem.flame = 0.09
		var pipe := _car(f).point(Vector3(0.5, 0.24, -2.15))
		f.arena.fx.burst(pipe, {"count": 5, "dir": -_car(f).body.model.global_basis.z, "spread": 9.0, "speed": 7.0, "color": Color(2.6, 1.1, 0.3, 0.8), "size": 0.2, "life": 0.18, "gravity": -1.0, "drag": 4.0, "grow": 0.4})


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
	tuck_away(f, "asgore", king)


# --- As a computer player --------------------------------------------------------------------------------------------

## Gas, then through them, then round them, and out the other side.
func habits(f: Fighter, b: Bot) -> void:
	var gas := f.has_buff(GAS)
	b.want = {5: 3.0 if b.sight and not gas else 0.0, 1: 3.0 if gas else 1.2, 2: 2.0, 4: 1.0 if b.far > 7.0 else 0.0}
	b.from[5] = Vector2(5.0, 18.0)
	b.from[1] = Vector2(3.5, 10.5)
	b.want[3] = 2.0 if b.far > 5.0 and absf(b.to.y) < 1.5 else 0.0
