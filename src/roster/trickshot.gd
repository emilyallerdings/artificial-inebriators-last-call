extends "res://src/roster/parts/guest.gd"
## A 2009 montage: quickscopes, 360s, a tomahawk across the map, and a killstreak that ends the game.

const LOB := 18.0 ## How hard the grenade falls.


func setup() -> void:
	guest("xX_360_N0SC0PE_Xx", "Only counts if you spin.", "Shooter", Weight.MEDIUM, Color("9fd33f"), 1.83, 0.42)
	stance = RIFLE
	attack = [Arts.gun("Quickscope", "One shot from the Intervention, scoped for a tenth of a second.", "SCOPE", {"dmg": 7.5, "knock": 6.0, "speed": 120.0, "life": 0.4, "scale": 0.9, "color": Color("fff0b0"), "shot_sound": "sniper", "shot_db": -5.0, "barrel": 0.65}, 1, 0.1, 0.8, 24.0)]
	special = Arts.shout(_no_scope(), "360 NO SCOPE", 0.42, 1.2)
	trick = Arts.shots("Cross-Map Tomahawk", "Bounces off three walls and still counts.", "TOMA", 5.5, {"made": Props.tomahawk, "color": Color("c8d0d8"), "dmg": 11.0, "knock": 12.0, "speed": 38.0, "up": 1.5, "gravity": 7.0, "life": 2.4, "bounces": 3, "bounce": 0.95, "spin": -1400.0, "shot_sound": "tomahawk"})
	power = Arts.shout(Arts.hear(Arts.boost("Dew and Doritos", "Gamer fuel: faster, and everything reloads faster.", "DEW", 12.0, 5.0, {"speed": 1.35, "haste": 1.8, "jump": 1.25}), "gulp"), "GAMER FUEL", 0.1, 0.9)
	gadget = Arts.shout(_noob_tube(), "NOOB TUBE", 0.12, 0.9)
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.fall("Tactical Nuke", "Twenty-five kills in a row. Two seconds to get away from the ring. Whoever it finishes off leaves the map.", "NUKE", 0.0, {"made": Props.bomb.bind(2.2), "color": Color("ffd23a"), "radius": 7.5, "lead": 2.0, "far": 18.0, "after": _airhorn}, {"dmg": 42.0, "knock": 27.0, "through": true, "orbit": 130.0, "word": "GET REKT"})), "ult_trickshot", 3.0), "TACTICAL NUKE INCOMING", 0.0, 1.3)
	shouldered(attack[0])
	shouldered(special)
	shouldered(gadget)
	left_handed(trick)
	for i in 5:
		Arts.hear(ult, "common/countdown", 0.1 + i * 0.12, 2.0)


func _no_scope() -> Move:
	var m := Move.new("360 No Scope", "Jumps, spins once all the way round, and fires without looking.").time(0.75, 0.65).with({"cooldown": 5.0, "reach": 24.0, "reach_min": 2.0, "icon": "360", "walk": 0.7, "hover": false, "anim": Clip.make(0.75, [[0.0, {}], [0.08, Arts._AIM.keys[1][1]], [0.6, Arts._AIM.keys[2][1]], [0.75, {}]])})
	return m.at(0.0, func(c: Cast) -> void:
			c.hop(9.0)
			c.sound("whoosh", 0.0, 1.3)) \
		.during(0.0, 0.42, func(c: Cast, _dt: float) -> void: Kit2.twirl(c.f, 360.0 * c.t / 0.42)) \
		.at(0.42, func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			var from := c.f.muzzle(0.95, 0.2)
			var way := c.arena.aim_point(c.f) - from
			if is_instance_valid(c.target) and c.target.alive() and (way * Vector3(1, 0, 1)).angle_to((c.target.center() - from) * Vector3(1, 0, 1)) < 0.2:
				way = c.target.center() - from # He is above them by now.
			c.line({"from": from, "dir_line": way, "length": 45.0, "width": 0.3, "dmg": 14.0, "knock": 16.0, "melee": false})
			c.fx().beam(from, c.data.line_end, Color("fff0b0"), 0.06, 0.25)
			c.fx().light(from, Color("ffd27a"), 6.0, 7.0, 0.1)
			c.sound("sniper")) \
		.after(func(c: Cast) -> void: Kit2.twirl(c.f, 0.0))


## The launcher under the barrel. The grenade goes up and over and comes down where he aims, later the farther away that is.
func _noob_tube() -> Move:
	var o := {"made": _grenade, "color": Color("ffb03a"), "gravity": LOB, "life": 5.0, "radius": 0.3,
		"blast": {"radius": 3.6, "dmg": 16.0, "knock": 18.0, "lift": 0.55, "word": "TUBED"}}
	return Move.new("Noob Tube", "A grenade out of the launcher under his rifle. It flies in a high arc, a long way, and blows up on whatever it hits.") \
		.time(0.6, 0.45).with({"cooldown": 7.0, "reach": 24.0, "reach_min": 4.5, "icon": "TUBE", "walk": 0.6}) \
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
			c.sound("launcher", 0.0, 0.8))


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
	Sfx.at("sfx/trickshot/airhorn", at, 2.0)
	for i in 5: # The mushroom.
		c.arena.fx.smoke(at + Vector3.UP * (1.0 + i * 1.6), 1.6 if i < 4 else 4.5, Color(1.0, 0.62, 0.25, 0.55), 14, 1.8)


## Every hit ticks.
func on_hit(f: Fighter, victim: Fighter, _tag: String) -> void:
	Sfx.at("sfx/trickshot/hitmarker", f.center(), 0.0)
	f.arena.fx.word("X", victim.center(), Color.WHITE, 0.7, 0.18)


func dress(f: Fighter, body: Body) -> void:
	var rifle := Props.sniper_rifle()
	var dark := Kit.matte(Color("1b1d22"), 0.5)
	rifle.add_child(Kit2.part(Kit2.tube(0.034, 0.034, 0.4, 14), dark, Vector3(0, 0.05, 0.72), Vector3(90, 0, 0))) # The noob tube.
	rifle.add_child(Kit2.part(Kit2.tube(0.04, 0.04, 0.05, 14), dark, Vector3(0, 0.05, 0.9), Vector3(90, 0, 0)))
	LongGun.hold(f, body, rifle, {"butt": Vector3(0, 0.07, -0.29), "fore": Vector3(0, -0.02, 0.4), "fire": [0, 1, 5], "free_left": [2, 3, 4]})
