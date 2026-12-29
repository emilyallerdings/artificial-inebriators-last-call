extends "res://src/roster/parts/guest.gd"
## A 2009 montage: quickscopes, 360s, a tomahawk across the map, and a killstreak that ends the game.

const Rifle := preload("res://src/roster/parts/trickshot_rifle.gd")
const LOB := 18.0 ## How hard the grenade falls.

# The arms are mostly the rifle's business (parts/trickshot_rifle.gd); these are for the rest of the body.
## Snaps into the scope, is pushed back by the shot, then rolls the gun over a little to work the bolt.
static var _SCOPE := Clip.make(1.14, [[0.0, {}], [0.05, {"spine": [9, -14], "chest": [7, -18], "head": [6, 27, 9]}], [0.1, {"spine": [0, -18], "chest": [-7, -24], "head": [-4, 34, 5]}],
	[0.28, {"spine": [6, -14], "chest": [5, -17], "head": [4, 27, 7]}], [0.56, {"spine": [5, -20], "chest": [3, -24, 5], "head": [8, 34, 3]}], [0.82, {"spine": [7, -13], "chest": [6, -16], "head": [5, 27, 6]}], [1.14, {}]])
## Down, up with the knees pulled in, a hard stop with the shot, legs out for the landing.
static var _SPIN := Clip.make(0.75, [[0.0, {}], [0.07, {"spine": [14, -20], "chest": [8, -22], "head": [-6, 30], "leg_l": [50, 8], "leg_r": [30, 8], "shin_l": 70, "shin_r": 70, "hips_at": [0, -0.16, 0]}],
	[0.2, {"spine": [12, -8], "chest": [8, -10], "head": [2, 22, 8], "leg_l": [74, 6], "leg_r": [36, 10], "shin_l": 104, "shin_r": 88, "foot_l": 30, "foot_r": 30}], [0.4, {"spine": [8, -12], "chest": [6, -14], "head": [4, 25, 8], "leg_l": [58, 12], "leg_r": [4, 14], "shin_l": 80, "shin_r": 60, "foot_l": 26, "foot_r": 30}, "line"],
	[0.46, {"spine": [-6, -18], "chest": [-10, -24], "head": [-2, 36, 4], "leg_l": [44, 18], "leg_r": [-14, 18], "shin_l": 40, "shin_r": 40, "foot_r": 34}], [0.62, {"spine": [4, -14], "chest": [2, -16], "head": [0, 27], "leg_l": [26, 12], "leg_r": [-8, 12], "shin_l": 30, "shin_r": 24}], [0.75, {}]])
## Over the left shoulder and out, with a step of the whole trunk behind it.
static var _HATCHET := Clip.make(0.5, [[0.0, {}], [0.11, {"spine": [-8, 16], "chest": [-12, 34], "head": [2, -30], "arm_l": [176, 28], "fore_l": 84, "fist_l": 1}],
	[0.17, {"spine": [12, -18], "chest": [16, -30], "head": [-10, 34], "arm_l": [98, 0], "fore_l": 6, "fist_l": 0.6}, "in"], [0.3, {"spine": [16, -22], "chest": [18, -36], "head": [-14, 42], "arm_l": [48, -18], "fore_l": 10, "fist_l": 0.2}], [0.5, {}]])
## Head back, down in one.
static var _DEW := Clip.make(0.45, [[0.0, {}], [0.08, {"head": [4, 22]}], [0.18, {"spine": [-3, -12], "chest": [-9, -12], "head": [-22, 20]}], [0.31, {"spine": [-4, -12], "chest": [-10, -12], "head": [-25, 20]}, "line"], [0.45, {}]])
## Calls it in over the radio, ducked, and looks up at what is coming.
static var _CALL := Clip.make(0.7, [[0.0, {}], [0.13, {"spine": [10, -10], "chest": [10, -10], "head": [8, 16, 8]}], [0.4, {"spine": [11, -10], "chest": [11, -10], "head": [6, 16, 8]}, "line"], [0.54, {"spine": [-2, -14], "chest": [-6, -14], "head": [-24, 26]}], [0.7, {}]])
## Leans into the tube, is shoved back, brings it down to reload.
static var _TUBE := Clip.make(0.6, [[0.0, {}], [0.12, {"spine": [2, -16], "chest": [-4, -18], "head": [2, 28, 6]}], [0.18, {"spine": [-6, -22], "chest": [-12, -28], "head": [-2, 38, 4]}], [0.34, {"spine": [8, -16], "chest": [8, -20], "head": [12, 28, 4]}], [0.6, {}]])


func setup() -> void:
	guest("xX_360_N0SC0PE_Xx", "Only counts if you spin.", "Shooter", Weight.MEDIUM, Color("9fd33f"), 1.83, 0.42)
	stance = RIFLE
	sounds = {"punch": "sfx/trickshot/impact", "punch_heavy": "sfx/trickshot/impact_heavy", "launch": "", "star": "", "ult_start": ""}
	attack = [Arts.gun("Quickscope", "One shot from the Intervention, scoped for a tenth of a second.", "SCOPE", {"dmg": 5.0, "knock": 6.0, "speed": 120.0, "life": 0.4, "scale": 0.9, "color": Color("fff0b0"), "shot_sound": "sniper", "shot_db": -5.0, "barrel": 0.65}, 1, 0.1, 1.087, 24.0)] # A shot a second.
	attack[0].anim = _SCOPE
	attack[0].at(0.42, func(c: Cast) -> void: c.sound("bolt_back", -3.0)).at(0.54, _brass).at(0.68, func(c: Cast) -> void: c.sound("bolt_forward", -3.0))
	special = Arts.shout(_no_scope(), "360 NO SCOPE", 0.42, 1.2)
	trick = Arts.shots("Cross-Map Tomahawk", "Bounces off three walls and still counts.", "TOMA", 5.5, {"made": Props.tomahawk, "color": Color("c8d0d8"), "dmg": 10.0, "knock": 12.0, "speed": 38.0, "up": 1.5, "gravity": 7.0, "life": 2.4, "bounces": 3, "bounce": 0.95, "spin": -1400.0, "shot_sound": "tomahawk", "sound": "sfx/trickshot/tomahawk_hit"})
	trick.anim = _HATCHET
	power = Arts.shout(Arts.boost("Dew and Doritos", "Gamer fuel: faster, and everything reloads faster.", "DEW", 12.0, 5.0, {"speed": 1.35, "haste": 1.8, "jump": 1.25}), "GAMER FUEL", 0.1, 0.9)
	power.anim = _DEW
	Arts.hear(Arts.hear(Arts.hear(power, "can", 0.0, -2.0), "drink", 0.14, -3.0), "crunch", 0.34)
	power.at(0.34, _crumbs)
	gadget = Arts.shout(_noob_tube(), "NOOB TUBE", 0.12, 0.9)
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.fall("Tactical Nuke", "Twenty-five kills in a row. Two seconds to get away from the ring. Whoever it finishes off leaves the map.", "NUKE", 0.0, {"made": Props.bomb.bind(2.2), "color": Color("ffd23a"), "radius": 7.5, "lead": 2.0, "far": 18.0, "noise": "sfx/trickshot/nuke", "after": _airhorn}, {"dmg": 42.0, "knock": 27.0, "through": true, "orbit": 130.0, "word": "GET REKT", "sound": ""})), "ult_trickshot", 3.0), "TACTICAL NUKE INCOMING", 0.0, 1.3)
	ult.anim = _CALL
	Arts.hear(ult, "nuke_siren", 0.18, -5.0) # Two beats of it, and then it lands.


func _no_scope() -> Move:
	var m := Move.new("360 No Scope", "Jumps, spins once all the way round, and fires without looking.").time(0.75, 0.65).with({"cooldown": 6.7, "reach": 24.0, "reach_min": 2.0, "icon": "360", "walk": 0.7, "hover": false, "anim": _SPIN})
	return m.at(0.0, func(c: Cast) -> void:
			c.hop(9.0)
			c.sound("spin", 1.0)) \
		.during(0.0, 0.42, func(c: Cast, _dt: float) -> void: Kit2.twirl(c.f, 360.0 * c.t / 0.42)) \
		.at(0.42, func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			var from := c.f.muzzle(0.95, 0.2)
			var way := c.arena.aim_point(c.f) - from
			if is_instance_valid(c.target) and c.target.alive() and (way * Vector3(1, 0, 1)).angle_to((c.target.center() - from) * Vector3(1, 0, 1)) < 0.2:
				way = c.target.center() - from # He is above them by now.
			c.line({"from": from, "dir_line": way, "length": 45.0, "width": 0.3, "dmg": 12.5, "knock": 11.0, "melee": false})
			c.fx().beam(from, c.data.line_end, Color("fff0b0"), 0.06, 0.25)
			c.fx().light(from, Color("ffd27a"), 6.0, 7.0, 0.1)
			c.sound("sniper")) \
		.after(func(c: Cast) -> void: Kit2.twirl(c.f, 0.0))


## The launcher under the barrel. The grenade goes up and over and comes down where he aims, later the farther away that is.
func _noob_tube() -> Move:
	var o := {"made": _grenade, "color": Color("ffb03a"), "gravity": LOB, "life": 5.0, "radius": 0.3,
		"blast": {"radius": 3.6, "dmg": 14.5, "knock": 18.0, "lift": 0.55, "word": "TUBED", "sound": ""}, "on_end": func(_c: Cast, at: Vector3) -> void: Sfx.at("sfx/trickshot/tube_boom", at, 1.0)}
	return Move.new("Noob Tube", "A grenade out of the launcher under his rifle. It flies in a high arc, a long way, and blows up on whatever it hits.") \
		.time(0.6, 0.45).with({"cooldown": 7.0, "reach": 24.0, "reach_min": 4.5, "icon": "TUBE", "walk": 0.6, "anim": _TUBE}) \
		.at(0.14, func(c: Cast) -> void:
			var from := c.f.muzzle(0.95, 0.2)
			var way := (_lands(c) - from).limit_length(55.0)
			var secs := 0.3 + way.length() / 38.0
			var go := way / secs + Vector3.UP * LOB * secs * 0.5
			var one := o.duplicate()
			one.merge({"from": from, "dir": go, "speed": go.length()})
			c.shoot(one)
			c.fx().smoke(from, 0.35, Color(0.8, 0.8, 0.78, 0.4), 8, 0.6)
			c.fx().light(from, Color("ffd27a"), 5.0, 5.0, 0.1)
			c.f.body.squash(-0.1)
			c.sound("tube"))


## Where the grenade should come down: on whoever is in the crosshair, or else on what is behind it. A bullet would hit them on
## the way there, but this goes over their heads.
static func _lands(c: Cast) -> Vector3:
	var at := c.arena.aim_point(c.f)
	var eye := c.f.global_position + Vector3.UP * (c.f.def.height * 0.95 * c.f.size() + 0.25)
	var near := 0.1
	for v in c.arena.enemies(c.f):
		var to := v.center() - eye
		var off := (at - eye).angle_to(to)
		if off < maxf(near, atan2(v.radius() + 0.4, to.length())) and to.length() < eye.distance_to(at) and not v.flag("unseen"):
			near = minf(near, off)
			at = eye + (at - eye).normalized() * to.length()
	return at


static func _grenade() -> Node3D:
	return Kit2.group([Kit2.part(Kit2.tube(0.055, 0.055, 0.13, 14), Kit.matte(Color("4d5a34"), 0.5), Vector3(0, 0, -0.05), Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.055), Kit.matte(Color("d9a441"), 0.4), Vector3(0, 0, 0.02))])


static func _airhorn(c: Cast, at: Vector3) -> void:
	c.arena.create_tween().tween_callback(func() -> void: Sfx.at("sfx/trickshot/airhorn", at, 2.0)).set_delay(0.5) # Once the bang is over.
	for i in 5: # The mushroom.
		c.arena.fx.smoke(at + Vector3.UP * (1.0 + i * 1.6), 1.6 if i < 4 else 4.5, Color(1.0, 0.62, 0.25, 0.55), 14, 1.8)


## The empty case flies out to the right.
static func _brass(c: Cast) -> void:
	var case := Kit2.part(Kit2.tube(0.014, 0.011, 0.09, 8), Kit.glow(Color("d9a441"), 0.35), Vector3.ZERO, Vector3.ZERO, false)
	c.fx().add_child(case)
	var from := c.f.muzzle(0.3, 0.25)
	var go := Basis(Vector3.UP, c.f.intent.yaw) * Vector3(2.3, 2.4, 0.5)
	var tw := case.create_tween()
	tw.tween_method(func(t: float) -> void:
		case.global_position = from + go * t + Vector3.DOWN * 7.0 * t * t
		case.rotation = Vector3(t * 17.0, 0.0, t * 11.0), 0.0, 0.62, 0.62)
	tw.tween_callback(case.queue_free)


static func _crumbs(c: Cast) -> void:
	var ahead := c.flat()
	c.fx().burst(c.f.head_point() + ahead * 0.22 + Vector3.DOWN * 0.1, {"count": 12, "dir": ahead + Vector3.UP * 0.5, "spread": 60.0, "speed": 3.0, "color": Color("ffa51e"), "add": false, "size": 0.07, "life": 0.6, "gravity": 12.0, "grow": 0.7})


## Every hit ticks.
func on_hit(f: Fighter, victim: Fighter, _tag: String) -> void:
	Sfx.at("sfx/trickshot/hitmarker", f.center(), 0.0)
	f.arena.fx.word("X", victim.center(), Color.WHITE, 0.7, 0.18)


func dress(f: Fighter, body: Body) -> void:
	var rifle := Props.sniper_rifle()
	var g := Rifle.new()
	g.bolt.assign(rifle.get_children().slice(-2))
	var dark := Kit.matte(Color("1b1d22"), 0.5)
	for part: Array in [[0.034, 0.4, 0.72], [0.04, 0.05, 0.9]]: # The noob tube.
		g.tube.append(Kit2.part(Kit2.tube(part[0], part[0], part[1], 14), dark, Vector3(0, 0.05, part[2]), Vector3(90, 0, 0)))
		rifle.add_child(g.tube[-1])
	g.butt = Vector3(0, 0.07, -0.29)
	g.fore = Vector3(0, -0.02, 0.4)
	g.fire = [0, 1, 5]
	g.free_left = [2, 3, 4]
	g.can = body.attach(_can(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0), Vector3.ZERO, 1.25)
	g.radio = body.attach(_radio(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0.03))
	g.hawk = body.attach(Props.tomahawk(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0.12), Vector3(0, 180, 90))
	g.put_on(f, body, rifle)


static func _can() -> Node3D:
	return Kit2.group([Kit2.part(Kit2.tube(0.033, 0.033, 0.115, 16), Kit.matte(Color("5fd035"), 0.35), Vector3.ZERO, Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.034, 0.034, 0.035, 16), Kit.matte(Color("d8262c"), 0.35), Vector3(0, 0, 0.012), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.028, 0.028, 0.125, 16), Kit.matte(Color("c9ced6"), 0.3), Vector3.ZERO, Vector3(90, 0, 0))])


static func _radio() -> Node3D:
	var black := Kit.matte(Color("17191d"), 0.6)
	return Kit2.group([Kit2.part(Kit.bar(Vector3(0.035, 0.065, 0.17), black).mesh, black), Kit2.part(Kit2.tube(0.007, 0.005, 0.16, 8), black, Vector3(0, 0.02, 0.16), Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.008), Kit.glow(Color("ff3a2a"), 1.5), Vector3(0, -0.02, 0.09))])


# --- As a computer player --------------------------------------------------------------------------------------------

## A rifle wants room.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(11.0, 18.0)
	if b.near < 8.0:
		b.go = b.away()
	b.want = {1: 1.6 if b.far < 9.0 else 0.8, 2: 1.0, 4: 2.0 if b.sight and not f.has_buff("Dew and Doritos") else 0.0, 5: 2.0 if b.around(16.0) > 1 or b.busy(b.goal) else 0.8}
	b.from[4] = Vector2(0.0, 22.0)
	b.want[3] = 0.0 if b.far < 6.0 else (4.0 if b.busy(b.goal) else 0.5) # Not on his own head.


func fancies(_f: Fighter, v: Fighter) -> float:
	return (1.0 - Bot.life(v)) * 4.0
