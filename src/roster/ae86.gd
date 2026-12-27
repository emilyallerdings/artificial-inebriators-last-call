extends "res://src/roster/parts/guest.gd"
## Initial D's tofu delivery car, and the song about driving in a car: when the ultimate comes, Asgore takes the wheel.


func setup() -> void:
	guest("AE86 TRUENO", "Tofu delivery. Don't spill the water.", "Brawler", Weight.HEAVY, Color("f2f2f2"), 1.26, 0.9)
	attack = [_tap(), _flick()]
	special = Arts.shout(Arts.hear(Arts.rush("Gutter Run", "Hooks the inside wheels in the gutter and shoots past everybody.", "GUTTER", 6.0, 25.0, 0.42, {"dmg": 11.0, "knock": 16.0, "reach": 2.6}), "slip"), "DEJA VU!", 0.06) \
		.during(0.06, 0.46, func(c: Cast, _dt: float) -> void: c.fx().sparks(c.f.global_position + Basis(Vector3.UP, c.f.facing) * Vector3(-0.8, 0.1, 0.8), -c.flat() + Vector3.UP * 0.5, Color("ffb648"), 4, 10.0))
	trick = Arts.hear(Arts.spin("Inertia Drift", "Throws the tail out and drifts a full circle through everybody.", "DRIFT", 7.0, 4, 3.4, 2.5), "slip") \
		.every(0.1, 0.08, 8, func(c: Cast, _i: int) -> void: c.fx().smoke(c.f.global_position + Vector3.UP * 0.2, 1.2, Color(0.9, 0.9, 0.92, 0.45), 5, 0.9))
	power = Arts.shots("Tofu Delivery", "Three blocks of Fujiwara tofu out of the boot. It gets everywhere.", "TOFU", 6.0, {"made": Props.tofu, "color": Color("fbf6e6"), "dmg": 4.5, "knock": 6.0, "speed": 26.0, "up": 4.0, "gravity": 18.0, "life": 1.4, "spin": 300.0,
		"buff": ["tofu", 1.4, {"speed": 0.55}]}, 3, 26.0)
	gadget = Arts.hear(Arts.boost("Gas Gas Gas", "Eurobeat on, foot down: faster for four seconds.", "GAS", 11.0, 4.0, {"speed": 1.5, "haste": 1.5, "damage": 1.1}), "nitro")
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.steer("Driving in My Car", "King Asgore takes the wheel, right after a beer. Aim to steer.", "ASGORE", 0.0, 24.0, 2.2, {"dmg": 36.0, "knock": 25.0, "reach": 3.0, "sound": "sfx/ae86/crash"})), "ult_ae86", 2.6), "DRIVING IN MY CAR", 0.1, 1.3)
	Arts.wield(ult, "asgore")


## A foot off the brake: it squats on its rear wheels and rams, nose down.
func _tap() -> Move:
	return blow("Bumper Tap", "Rolls back and rams with the bumper.", "BUMP", 0.46, 0.34, 2.8, null, {"lunge": 4.2}) \
		.at(0.02, func(c: Cast) -> void: c.sound("skid", -10.0, 1.3)) \
		.during(0.0, 0.46, func(c: Cast, _dt: float) -> void:
			var squat := smoothstep(0.0, 0.09, c.t) * (1.0 - smoothstep(0.09, 0.14, c.t))
			var dive := smoothstep(0.1, 0.15, c.t) * (1.0 - smoothstep(0.18, 0.44, c.t))
			_lean(c.f, 0.0, 9.0 * dive - 8.0 * squat, 0.45 * dive - 0.35 * squat)) \
		.at(0.13, func(c: Cast) -> void:
			c.melee({"dmg": 6.8, "knock": 6.0, "lift": 0.35, "reach": 3.0, "arc": 80.0, "sound": "sfx/ae86/bump"})
			c.fx().sparks(c.f.global_position + c.flat() * 1.6 + Vector3.UP * 0.4, c.flat() + Vector3.UP * 0.4, Color("ffb648"), 8)
			c.fx().dust(c.f.global_position - c.flat() * 1.2, 6, -c.flat())
			c.f.body.squash(-0.1)) \
		.after(func(c: Cast) -> void: _lean(c.f, 0.0, 0.0, 0.0))


## Handbrake: the tail comes all the way round on smoking tyres, and he catches it again facing the way he was.
func _flick() -> Move:
	return blow("Tail Flick", "Handbrake up: the tail goes round and takes everybody close with it.", "TAIL", 0.7, 0.52, 2.8, null, {"lunge": 1.5}) \
		.at(0.03, func(c: Cast) -> void: c.sound("skid", 0.0)) \
		.during(0.0, 0.7, func(c: Cast, _dt: float) -> void:
			var x := smoothstep(0.02, 0.5, c.t)
			_lean(c.f, 360.0 * x, 0.0, 0.0, -9.0 * sin(x * PI))) \
		.every(0.08, 0.05, 8, func(c: Cast, _i: int) -> void:
			var tail := Basis(Vector3.UP, c.f.facing + TAU * smoothstep(0.02, 0.5, c.t)) * Vector3(0, 0, 1.5)
			c.fx().smoke(c.f.global_position + tail + Vector3.UP * 0.15, 0.8, Color(0.92, 0.92, 0.94, 0.42), 4, 0.8)) \
		.at(0.24, func(c: Cast) -> void:
			c.melee({"dmg": 10.2, "knock": 14.0, "lift": 0.4, "reach": 3.1, "arc": 360.0, "sound": "sfx/ae86/sideswipe"})
			c.f.body.squash(0.08)) \
		.after(func(c: Cast) -> void: _lean(c.f, 0.0, 0.0, 0.0))


## The car itself, turned (degrees), nose down (degrees), moved ahead (metres), leaning (degrees).
static func _lean(f: Fighter, turn: float, nose: float, ahead: float, roll := 0.0) -> void:
	var m := f.body.model
	m.rotation = Vector3(deg_to_rad(nose), PI + deg_to_rad(turn), deg_to_rad(roll))
	m.position.z = -ahead


func dress(f: Fighter, body: Body) -> void:
	var d := FighterDef.new()
	d.id = "ae86_asgore"
	d.height = 2.3
	d.stance = {"arm_l": Vector3(70, -4, 0), "arm_r": Vector3(70, -4, 0), "fore_l": Vector3(30, 0, 0), "fore_r": Vector3(30, 0, 0)}
	var king := Body.new()
	body.add_child(king)
	king.setup(d)
	king.scale = Vector3.ONE * 0.72
	king.position = Vector3(0, 0.45, 0.1)
	tuck_away(f, "asgore", king)
