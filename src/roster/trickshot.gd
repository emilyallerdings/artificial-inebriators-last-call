extends "res://src/roster/parts/guest.gd"
## A 2009 montage: two machine pistols, a sniper rifle that only counts if you spin, a tomahawk across the map, and whatever the crate has in it.
## Shots of the rifle and the tomahawk look for heads, and after a full turn they do SPUN times as much. The streaks are in
## parts/trickshot_streaks.gd, what goes on his screen in parts/montage.gd and parts/streak_lens.gd, what he holds in parts/trickshot_arms.gd.

const Arms := preload("res://src/roster/parts/trickshot_arms.gd")
const Arsenal := preload("res://src/roster/parts/arsenal.gd")
const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const Montage := preload("res://src/roster/parts/montage.gd")
const Hands := preload("res://src/roster/parts/hands.gd")
const Light := preload("res://src/roster/parts/smonk_light.gd")
const Lens := preload("res://src/roster/parts/streak_lens.gd")
const Show := preload("res://src/roster/parts/trickshot_show.gd")
const Magnet := preload("res://src/roster/parts/trickshot_magnet.gd")
const Marks := preload("res://src/roster/parts/trickshot_marks.gd")

const FUEL := "Smonk"
const FUEL_FOR := 5.0
const FUELLED := {"speed": 2.0, "quick": 1.6, "color": Color("7dff3a")} ## quick: the pistols.

const CLIP := 40 ## Rounds, both pistols together.
const RELOAD := 1.7
const EVERY := 0.072 ## Between two shots; the pistols take turns.

const ZOOM := 0.75 ## Seconds from behind his shoulder into first person; then the rifle goes off.
const REST := 2.6 ## Seconds between two shots of the rifle.
const HEAD := 35.0
const BODY := 15.0
const SPUN := 3.6 ## How much more everything does after a whole turn.
const WHOLE := 345.0 ## Degrees that count as one.
const QUICK := 180.0 ## Degrees a second it takes on his feet.
const GOOD_FOR := 1.5 ## Seconds a turn on his feet counts.
const HIP := 3.2 ## How far off the rifle may shoot in degrees; nobody ever looks through its scope. Exactly what the crosshair shows.
const TRAIL := 0.025 ## What the rifle's shot leaves in the air, in metres; only to look at...
const TRAIL_SHOWS := 0.35 ## ...and how much of it is there.
const LOOSE := 1.9 ## The same for the pistols.
const DRAW := 1.0 ## The M16 comes out.
const ACROSS_MAP := 30.0 ## Metres from where he threw the tomahawk: a head that far away gets the song without a turn.
const LOB := 18.0 ## How hard the grenade falls.
const PARTY := 3.8 ## Seconds of celebration.

# The arms are mostly trickshot_arms.gd's business; these are for the rest of the body.
## Cheek to the rifle, for as long as it takes.
static var _AIMS := Clip.make(9.0, [[0.0, {}], [0.14, {"spine": [9, -14], "chest": [7, -18], "head": [6, 27, 9]}], [8.8, {"spine": [9, -14], "chest": [7, -18], "head": [6, 27, 9]}, "line"], [9.0, {}]])
## Is pushed back by the shot, then rolls the gun over a little to work the bolt.
static var _SCOPE := Clip.make(1.14, [[0.0, {}], [0.05, {"spine": [9, -14], "chest": [7, -18], "head": [6, 27, 9]}], [0.1, {"spine": [0, -18], "chest": [-7, -24], "head": [-4, 34, 5]}],
	[0.28, {"spine": [6, -14], "chest": [5, -17], "head": [4, 27, 7]}], [0.56, {"spine": [5, -20], "chest": [3, -24, 5], "head": [8, 34, 3]}], [0.82, {"spine": [7, -13], "chest": [6, -16], "head": [5, 27, 6]}], [1.14, {}]])
## Over the left shoulder and out, with a step of the whole trunk behind it.
static var _HATCHET := Clip.make(0.5, [[0.0, {}], [0.11, {"spine": [-8, 16], "chest": [-12, 34], "head": [2, -30], "arm_l": [176, 28], "fore_l": 84, "fist_l": 1}],
	[0.17, {"spine": [12, -18], "chest": [16, -30], "head": [-10, 34], "arm_l": [98, 0], "fore_l": 6, "fist_l": 0.6}, "in"], [0.3, {"spine": [16, -22], "chest": [18, -36], "head": [-14, 42], "arm_l": [48, -18], "fore_l": 10, "fist_l": 0.2}], [0.5, {}]])
## Head back, down in one.
static var _DEW := Clip.make(0.45, [[0.0, {}], [0.08, {"head": [4, 22]}], [0.18, {"spine": [-3, -12], "chest": [-9, -12], "head": [-22, 20]}], [0.31, {"spine": [-4, -12], "chest": [-10, -12], "head": [-25, 20]}, "line"], [0.45, {}]])
## Calls it in over the radio, ducked, and looks up at what is coming.
static var _CALL := Clip.make(0.7, [[0.0, {}], [0.13, {"spine": [10, -10], "chest": [10, -10], "head": [8, 16, 8]}], [0.4, {"spine": [11, -10], "chest": [11, -10], "head": [6, 16, 8]}, "line"], [0.54, {"spine": [-2, -14], "chest": [-6, -14], "head": [-24, 26]}], [0.7, {}]])
## Leans into the tube, is shoved back, brings it down to reload.
static var _TUBE := Clip.make(1.46, [[0.0, {}], [0.25, {"spine": [10, 10], "chest": [6, 12], "head": [8, -8]}], [0.7, {"spine": [6, -8], "chest": [4, -12], "head": [4, 20, 6]}], [0.98, {"spine": [2, -16], "chest": [-4, -18], "head": [2, 28, 6]}], [1.04, {"spine": [-6, -22], "chest": [-12, -28], "head": [-2, 38, 4]}], [1.2, {"spine": [8, -16], "chest": [8, -20], "head": [12, 28, 4]}], [1.46, {}]])




func setup() -> void:
	guest("xX_360_N0SC0PE_Xx", "Only counts if you spin.", "Shooter", Weight.MEDIUM, Color("9fd33f"), 1.83, 0.42)
	stance = {"spine": Vector3(5, 0, 0), "chest": Vector3(4, 0, 0), "head": Vector3(-4, 0, 0)}
	sounds = {"punch": "sfx/trickshot/impact", "punch_heavy": "sfx/trickshot/impact_heavy", "launch": "", "star": "", "ult_start": ""}
	attack = [_scorpions()]
	special = _intervention()
	trick = _tomahawk()
	power = Move.new(FUEL, "Twice as fast on his feet, nothing takes time to aim, and the pistols fire and reload faster.") \
		.time(0.45, 0.34).with({"cooldown": 12.0, "reach": 9.0, "icon": "SMONK", "walk": 0.8, "anim": _DEW}) \
		.at(0.0, func(c: Cast) -> void:
			Montage.draw_logo(c)
			Hands.play(c.f, "smonk")) \
		.at(0.15, func(c: Cast) -> void: fuel(c.f))
	Arts.hear(Arts.hear(Arts.hear(power, "can", 0.0, -2.0), "drink", 0.14, -3.0), "crunch", 0.34)
	power.at(0.34, _crumbs)
	gadget = _noob_tube()
	ult = Streaks.package(_CALL)
	faces_aim = true
	ult_voice = false # "Tactical nuke incoming": only when it is one.
	for m: Move in attack + [special, trick]: # Whoever these kill falls down on the spot.
		m.drops = true


static func fuel(f: Fighter) -> void:
	f.buff(FUEL, FUEL_FOR, FUELLED)
	f.arena.fx.ring(f.global_position + Vector3.UP * 0.1, 2.2, f.def.color, 0.4)
	f.arena.fx.burst(f.center(), {"count": 20, "speed": 4.0, "color": f.def.color, "size": 0.12, "life": 0.7, "gravity": -4.0})


static func _arms(f: Fighter) -> Arms:
	return f.get_meta("arms")


# --- What is under the crosshair --------------------------------------------------------------------------------------

## How far off a shot may go right now, in degrees: the crosshair opens this far.
static func spread(f: Fighter) -> float:
	var moves := clampf(Vector2(f.velocity.x, f.velocity.z).length() / 9.0, 0.0, 1.0)
	if f.mem.get("wonder", 0) > 0 and not (f.cast and f.cast.slot in [1, 5]):
		return 0.5
	if f.cast and f.cast.slot == 1:
		return HIP + 0.8 * moves
	return LOOSE + 0.7 * moves


## Where he looks from and which way. For a person that is the very line through the middle of their screen.
static func _line_of_sight(f: Fighter) -> Array:
	var chest := f.center()
	if f.pad:
		for w: Variant in f.arena.views:
			if w is View and w.f == f:
				var ahead: Vector3 = -w.cam.global_basis.z
				return [w.cam.global_position + ahead * maxf((chest - w.cam.global_position).dot(ahead), 0.0), ahead]
	return [f.global_position + Vector3.UP * f.def.height * f.size() * 0.93, f.aim()]


## The first thing a bullet meets that leaves `off` (radians, right and up) beside the middle of the crosshair:
## {from, at, v (null: nobody), head (whether it is their head)}. help: how much of the usual aim help counts.
static func under_sight(f: Fighter, off := Vector2.ZERO, help := 1.0, head_too := false) -> Dictionary:
	var line := _line_of_sight(f)
	var from: Vector3 = line[0]
	var way: Vector3 = line[1]
	if is_instance_valid(f.target) and f.target.alive():
		var goal := f.target.head_point() if head_too else f.target.center()
		if way.angle_to(goal - from) < deg_to_rad(f.intent.assist * help):
			way = (goal - from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	way = (way + side * tan(off.x) + side.cross(way) * tan(off.y)).normalized()
	var far := 160.0
	var wall := f.arena.ray(from, from + way * far)
	if not wall.is_empty():
		far = from.distance_to(wall.position)
	var out := {"from": from, "at": from + way * far, "v": null, "head": false}
	for v in f.arena.enemies(f):
		var tall := v.def.height * v.size()
		var near := Geometry3D.get_closest_points_between_segments(from, from + way * far, v.global_position + Vector3.UP * v.radius() * 0.8, v.global_position + Vector3.UP * maxf(tall * 0.94 - v.radius() * 0.6, v.radius()))
		var skull := v.head_point()
		var by := Geometry3D.get_closest_point_to_segment(skull, from, from + way * far)
		var head := by.distance_to(skull) < skull_size(v)
		if not head and near[0].distance_to(near[1]) > v.radius() * 0.95:
			continue
		var there := by if head else near[0]
		if from.distance_to(there) < from.distance_to(out.at) or out.v == null:
			out.merge({"at": there, "v": v, "head": head}, true)
			if from.distance_to(there) < far:
				far = from.distance_to(there) + 0.4
	return out


static func skull_size(v: Fighter) -> float:
	return v.def.height * v.size() * 0.115 + 0.02


## Played by a computer on the last level, which is meant to be unfair. Every machine knows.
static func _cheats(f: Fighter) -> bool:
	if f.seat < 0 or f.seat >= Game.seats.size():
		return false
	var s := Game.seats[f.seat]
	return s.kind == Game.Kind.BOT and s.level == Game.LEVELS.size() - 1


## Somewhere inside the crosshair. The same on every machine.
static func _stray(c: Cast, degrees: float) -> Vector2:
	if c.f.mem.has("dead_on"): # For checks.
		return Vector2.ZERO
	if _cheats(c.f):
		degrees *= 0.12
	return Vector2.from_angle(c.rng.randf() * TAU) * sqrt(c.rng.randf()) * deg_to_rad(degrees)


# --- The moves -------------------------------------------------------------------------------------------------------

func _scorpions() -> Move:
	var m := Move.new("Akimbo Scorpions", "A machine pistol in each hand, forty rounds between them. They reload by themselves when he stops or runs dry.") \
		.time(EVERY * 2.0, EVERY * 2.0).with({"reach": 16.0, "walk": 0.85, "icon": "AKIMBO"})
	for i in 2:
		m.at(EVERY * i, func(c: Cast) -> void: _spit(c, "R" if i == 0 else "L"))
	return m


static func _spit(c: Cast, side: String) -> void:
	var f := c.f
	if int(f.mem.get("rounds", CLIP)) <= 0:
		return
	f.mem.rounds = int(f.mem.get("rounds", CLIP)) - 1
	f.mem.idle = 0.0
	var arms := _arms(f)
	arms.kick[side] = 1.0
	var from := f.muzzle(0.75, 0.24 if side == "R" else -0.24)
	var to: Vector3 = under_sight(f, _stray(c, spread(f))).at
	if _cheats(f) and is_instance_valid(f.target):
		to += f.target.velocity * from.distance_to(to) / 130.0
	c.shoot({"from": from, "dir": to - from, "dmg": 1.1, "knock": 1.0, "speed": 130.0, "life": 0.32, "radius": 0.1, "scale": 0.42, "color": Color("ffe2a0"), "trail": false, "tag": "spit"})
	c.fx().burst(arms.muzzle(side), {"count": 2, "dir": c.aim(), "spread": 14.0, "speed": 4.0, "color": Color(3.0, 2.0, 0.8), "size": 0.16, "life": 0.05, "gravity": 0.0})
	var out := Basis(Vector3.UP, f.intent.yaw) * Vector3(1 if side == "R" else -1, 0.9, 0)
	c.fx().burst(from - c.aim() * 0.25, {"count": 1, "dir": out, "spread": 14.0, "speed": 3.0, "color": Color("d9a441"), "add": false, "size": 0.035, "life": 0.5, "gravity": 14.0})
	c.sound("scorpion", -5.0, 1.04 if side == "L" else 1.0)
	if f.mem.rounds == 0:
		_reload(f)


static func _reload(f: Fighter) -> void:
	if f.mem.get("reload", 0.0) > 0.0 or f.mem.get("rounds", CLIP) >= CLIP:
		return
	f.mem.reload = RELOAD
	f.mem.reload_full = RELOAD
	Sfx.at("sfx/trickshot/clip_out", f.center(), -2.0)


## The rifle. Never scoped: the wait is his way into first person. A tap goes off as soon as he is there, a held button when it is let go.
func _intervention() -> Move:
	var m := Move.new("Intervention", "Tap: into first person, and it goes off the moment he is there. Hold: he fires when you let go. Always a no scope, so it lands anywhere in the crosshair. Heads count three times as much, and after a full turn, standing or in the air, everything counts %.1f times." % SPUN) \
		.time(ZOOM + 1.0, ZOOM + 0.36).with({"cooldown": REST, "reach": 34.0, "reach_min": 3.0, "icon": "360", "walk": 0.75, "tough": true, "light": true, "hold": ZOOM, "hold_max": 7.0, "anim": _AIMS})
	return m.at(0.02, func(c: Cast) -> void: c.sound("scope", -3.0)) \
		.during(0.0, ZOOM, func(c: Cast, _dt: float) -> void:
			if c.f.has_buff(FUEL) and c.t >= 0.04 and not c.data.has("go"):
				c.data.go = true
				c.released = true
				c.t = ZOOM) \
		.at(ZOOM + 0.03, func(c: Cast) -> void:
			c.f.cooldowns[1] = REST
			c.f.cooldown_full[1] = REST
			var off := _stray(c, spread(c.f))
			if c.mine():
				_bang(c, off)
			c.data.shot = true
			c.f.body.play(_SCOPE)) \
		.at(ZOOM + 0.45, func(c: Cast) -> void: c.sound("bolt_back", -3.0)).at(ZOOM + 0.57, _brass).at(ZOOM + 0.71, func(c: Cast) -> void: c.sound("bolt_forward", -3.0))


## How much of its aim help a computer player gets. None after a turn, but for the level that never misses.
static func _help(f: Fighter, spun: bool) -> float:
	return 1.0 if not spun or float(f.bot.brain.get("miss", 0.0)) <= 0.0 else 0.0


## Owner's machine: where the bullet goes and whom it hits.
static func _bang(c: Cast, off: Vector2) -> void:
	var f := c.f
	var lucky := f.bot != null and randf() < (0.5 if f.mem.get("spun", false) else 0.12) + 0.5 * float(f.bot.brain.get("skill", 0.0))
	var spun: bool = f.mem.get("spun", false)
	var hit := under_sight(f, off, _help(f, spun) if f.bot else 0.6, lucky)
	var way: Vector3 = hit.at - hit.from
	if hit.v and not hit.v.untouchable():
		var o := {"dmg": (HEAD if hit.head else BODY) * (SPUN if spun else 1.0), "knock": 12.0 if hit.head or spun else 8.0, "lift": 0.3, "melee": false, "bullet": true, "drops": true, "tag": "snipe" + ("_head" if hit.head else "") + ("_360" if spun else "")}
		f.arena.report_hit(f, hit.v, o, way, 1, c.id)
		c.landed += 1
	f.arena.whack(f, hit.at, 0.4, {"dmg": BODY, "dir": way, "from_shot": true})
	for t: Thing in f.arena.things.values(): # On the way there, too.
		if t.health > 0.0 and t.cast.f != f and Geometry3D.get_closest_point_to_segment(t.global_position, hit.from, hit.at).distance_to(t.global_position) < float(t.o.get("wide", 0.6)) and t.global_position.distance_to(hit.at) > 0.4 + float(t.o.get("wide", 0.6)):
			f.arena.hurt_thing.rpc(t.key, BODY)
	f.arena.tell.rpc(f.seat, "bang", hit.at, Vector3(1.0 if spun else 0.0, 0, 0))


func _tomahawk() -> Move:
	return Move.new("Cross-Map Tomahawk", "Bounces off three walls and still counts. Aim for the head; a full turn first counts here as well.") \
		.time(0.5, 0.36).with({"cooldown": 5.5, "reach": 26.0, "reach_min": 2.0, "icon": "TOMA", "walk": 0.8, "anim": _HATCHET}) \
		.at(0.15, func(c: Cast) -> void:
			var spun: bool = c.f.mem.get("spun", false)
			var from := c.f.muzzle(0.7, -0.2)
			var on := under_sight(c.f, Vector2.ZERO, 0.0)
			var to: Vector3 = on.at if c.f.pad and on.v else under_sight(c.f, Vector2.ZERO, _help(c.f, spun) if c.f.bot else 1.0).at # On somebody already: exactly there, their head too. They have thought of where the others are going.
			c.shoot({"from": from, "dir": to - from, "made": Props.tomahawk, "color": Color("ffd23a") if spun else Color("c8d0d8"), "dmg": 12.0, "knock": 12.0, "speed": 38.0, "up": minf((to - from).length() * 7.0 / 38.0 * 0.5, 1.5), "gravity": 7.0, "life": 2.4,
				"bounces": 3, "bounce": 0.95, "spin": -1400.0, "steady": true, "sound": "sfx/trickshot/tomahawk_hit", "judge": func(_s: Shot, v: Fighter, a: Vector3, b: Vector3, h: Dictionary) -> void:
					var skull := v.head_point()
					var head := Geometry3D.get_closest_point_to_segment(skull, a, b + (b - a).normalized() * v.radius()).distance_to(skull) < skull_size(v) + 0.12
					h.dmg = (20.0 if head else 12.0) * (SPUN if spun else 1.0)
					h.tag = "toma" + ("_head" if head else "") + ("_far" if from.distance_to(v.center()) > ACROSS_MAP else "") + ("_360" if spun else "")})
			c.sound("tomahawk"))


## He pulls out an M16, and that takes as long as it takes. The grenade goes up and over and comes down where he aims, later the farther away that is.
func _noob_tube() -> Move:
	var o := {"made": _grenade, "color": Color("ffb03a"), "gravity": LOB, "life": 5.0, "radius": 0.3,
		"blast": {"radius": 3.6, "dmg": 14.5, "knock": 18.0, "lift": 0.55, "sound": ""}, "on_end": func(_c: Cast, at: Vector3) -> void: Sfx.at("sfx/trickshot/tube_boom", at, 1.0)}
	return Move.new("Noob Tube", "Pulls out an M16 with a launcher under the barrel. The grenade flies in a high arc, a long way, and blows up on whatever it hits.") \
		.time(DRAW + 0.46, DRAW + 0.31).with({"cooldown": 7.0, "reach": 24.0, "reach_min": 4.5, "icon": "TUBE", "walk": 0.6, "anim": _TUBE}) \
		.at(0.0, func(c: Cast) -> void:
			if c.f.has_buff(FUEL):
				c.t = DRAW - 0.04
			else:
				c.sound("m16_out", -2.0)) \
		.at(DRAW, func(c: Cast) -> void:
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
	if c.f.bot and is_instance_valid(c.f.bot.goal) and c.f.bot.goal.alive():
		return _will_be(c.f, c.f.bot.goal, 0.0)
	var at: Vector3 = under_sight(c.f).at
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



## Three shots, one more set of them, and then the pistols come back out.
static var _wonder: Move
static func wonder_waffle() -> Move:
	if _wonder == null:
		_wonder = Move.new("Wunderwaffle", "A bolt of lightning that goes through everybody in its way. Three in the gun, six more in his pocket. A full turn first counts here as well.") \
			.time(0.85, 0.8).with({"reach": 34.0, "walk": 0.7, "icon": "WAFFLE", "semi": true, "drops": true}) \
			.at(0.05, func(c: Cast) -> void:
				var f := c.f
				if f.mem.get("wonder", 0) <= 0:
					return
				f.mem.wonder -= 1
				var spun: bool = f.mem.get("spun", false)
				var hit := under_sight(f, _stray(c, spread(f)))
				var way: Vector3 = (hit.at - hit.from).normalized()
				c.line({"from": hit.from, "dir_line": way, "length": 90.0, "width": 0.25, "dmg": 15.0 * (SPUN if spun else 1.0), "knock": 9.0, "lift": 0.3, "melee": false, "bullet": true, "tint": Color("8fd6ff"), "tag": "wonder_360" if spun else "wonder"})
				if c.mine():
					var end: Vector3 = c.data.line_end
					for t: Thing in f.arena.things.values():
						if t.health > 0.0 and t.cast.f != f and Geometry3D.get_closest_point_to_segment(t.global_position, hit.from, end).distance_to(t.global_position) < float(t.o.get("wide", 0.6)) + 0.3:
							f.arena.hurt_thing.rpc(t.key, 15.0)
				Streaks.lightning(f.arena, _arms(f).muzzle("gun"), c.data.line_end)
				f.body.squash(-0.08)
				c.sound("wonder")
				if f.mem.wonder % 3 == 0:
					f.mem.wonder_wait = 1.5 if f.mem.wonder > 0 else 0.0) \
			.at(0.5, func(c: Cast) -> void:
				if c.f.mem.get("wonder_wait", 0.0) > 0.0:
					c.sound("wonder_up", -3.0))
	return _wonder


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 0 and f.mem.get("wonder", 0) > 0:
		return wonder_waffle()
	return super(f, slot, step)


func ready(f: Fighter, slot: int) -> bool:
	if slot != 0:
		return true
	if f.mem.get("wonder", 0) > 0:
		return f.mem.get("wonder_wait", 0.0) <= 0.0
	return f.mem.get("reload", 0.0) <= 0.0


## What is in the clips.
func pool(f: Fighter) -> Array:
	if f.mem.get("wonder", 0) > 0:
		var left: int = f.mem.wonder
		var here := (left - 1) % 3 + 1 if f.mem.get("wonder_wait", 0.0) <= 0.0 else 0
		return ["WAFFLE", here / 3.0, Color("8fd6ff"), "%d / %d" % [here, left - here]]
	if f.mem.get("reload", 0.0) > 0.0:
		return ["RELOADING", 1.0 - f.mem.reload / RELOAD, Color(1, 1, 1, 0.6), ""]
	var have: int = f.mem.get("rounds", CLIP)
	return ["AMMO", have / float(CLIP), Color("ffd23a") if have > 10 else Color("ff5a3a"), "%d | %d" % [have / 2, have - have / 2]]


# --- Every tick ------------------------------------------------------------------------------------------------------

func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var m := f.mem
	var fast := 2.2 if f.has_buff(FUEL) else 1.0
	m.idle = m.get("idle", 0.0) + dt
	if m.get("reload", 0.0) > 0.0:
		m.reload -= dt * fast * f.stat("basic")
		if m.reload <= 0.0:
			m.rounds = CLIP
			Sfx.at("sfx/trickshot/clip_in", f.center(), -2.0)
	elif m.idle > 1.1 and m.get("rounds", CLIP) < CLIP and f.cast == null:
		_reload(f)
	m.wonder_wait = maxf(m.get("wonder_wait", 0.0) - dt * fast, 0.0)
	m.party = maxf(m.get("party", 0.0) - dt, 0.0)
	# His eyes take the whole wait to get behind the rifle, and are back over his shoulder much sooner.
	var c := f.cast if f.cast and f.cast.slot == 1 else null
	if c and not c.data.has("shot") and not c.data.has("go"):
		m.first = clampf(c.t / ZOOM, 0.0, 1.0)
	else:
		var looks := c != null and c.t < ZOOM + 0.5
		m.first = move_toward(m.get("first", 0.0), 1.0 if looks else 0.0, dt * (6.5 if looks else 4.5))
	if f.is_local:
		_bot_spins(f, dt)
		_count_turns(f, dt)


## Once all the way round by hand, either way. In the air he may take his time, and it counts until he has landed. On his feet it has to be one
## quick turn, so that running circles round somebody is none, and it counts for GOOD_FOR.
func _count_turns(f: Fighter, dt: float) -> void:
	var m := f.mem
	var yaw := f.intent.yaw
	var by := angle_difference(m.get("yaw", yaw), yaw)
	m.yaw = yaw
	m.spun_for = maxf(m.get("spun_for", 0.0) - dt, 0.0)
	if f.state != Fighter.S.FREE or f.cast != null and f.cast.slot == 3:
		m.turned = 0.0
		m.landed = m.get("landed", 0.0) + dt
		if m.landed > 0.2 and m.spun_for <= 0.0:
			m.spun = false
		return
	if f.grounded():
		m.landed = m.get("landed", 0.0) + dt
		if m.get("spun", false):
			if m.landed > 0.2 and m.spun_for <= 0.0:
				m.spun = false
				m.turned = 0.0
			return
		m.slow = 0.0 if absf(by) > deg_to_rad(QUICK) * dt else m.get("slow", 0.0) + dt
		if m.slow > 0.2 or absf(by) > 0.02 and by * m.get("turned", 0.0) < 0.0: # Stopped, or the other way round.
			m.turned = 0.0
	else:
		m.landed = 0.0
	m.turned = m.get("turned", 0.0) + by
	if absf(m.turned) >= deg_to_rad(WHOLE) and not m.get("spun", false):
		m.spun = true
		m.spun_for = GOOD_FOR
		f.arena.tell.rpc(f.seat, "spun", Vector3.ZERO, Vector3.ZERO)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	match what:
		"bang":
			var from := _arms(f).muzzle("gun") if f.mem.get("first", 0.0) < 0.5 or f.pad == null else f.global_position + Vector3.UP * f.def.height * 0.84 + f.aim() * 0.8 + Basis(Vector3.UP, f.intent.yaw).x * 0.12
			f.arena.fx.beam(from, a, Color(Color("ffd23a") if b.x > 0.0 else Color("fff0b0"), TRAIL_SHOWS), TRAIL, 0.25)
			f.arena.fx.light(from, Color("ffd27a"), 6.0, 7.0, 0.1)
			f.arena.fx.sparks(a, (from - a).normalized(), Color("ffe2a0"), 6)
			Sfx.at("sfx/trickshot/intervention", f.center())
		"spun":
			f.mem.spun_at = f.arena.clock
			Sfx.at("sfx/trickshot/spin", f.center(), 1.0)
		_:
			Streaks.told(f, what, a, b)


## Every hit ticks. Heads fill the ultimate, and some kills are worth a celebration.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	var snipe := tag.begins_with("snipe")
	if snipe or tag in ["spit", "sentry", "missile", "chopper", "car"]:
		Streaks.tick(f, tag in ["missile", "chopper", "car"])
	else:
		Sfx.at("sfx/trickshot/hitmarker", f.center(), 0.0)
	var head := "head" in tag
	if snipe and head:
		f.gain_ult(30.0)
	var toma := tag.begins_with("toma")
	if toma and head and "far" in tag and victim != f:
		_swagger(f)
	if victim.health > 0.0 or victim == f:
		return
	var spun := tag.ends_with("360")
	if spun and (toma or snipe and head):
		_swagger(f)
	if spun and head and (snipe or toma):
		_party(f)
	elif snipe:
		Sfx.at("sfx/trickshot/airhorns", f.center(), 2.0)
		if head:
			Sfx.at("sfx/trickshot/crowd", f.center(), 3.0)


## The song for the best kills, and for a tomahawk to the head from the other side of the map. It stays with him, and a new one starts it over.
static func _swagger(f: Fighter) -> void:
	var old := f.get_node_or_null("Swagger")
	if old:
		old.free()
	var p := AudioStreamPlayer3D.new()
	p.name = "Swagger"
	p.stream = Sfx.clip("sfx/trickshot/swagger")
	p.bus = &"Sfx"
	p.unit_size = 18.0
	p.max_distance = 110.0
	p.max_db = 0.0 # As loud as it gets up close.
	f.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func _party(f: Fighter) -> void:
	f.mem.party = PARTY
	Sfx.at("sfx/trickshot/airhorns_long", f.center(), 2.0)
	Sfx.at("sfx/trickshot/crowd", f.center(), 3.0)
	Sfx.at("sfx/trickshot/cat", f.center(), -2.0)
	fuel(f)


# --- His screen ------------------------------------------------------------------------------------------------------

func camera(f: Fighter, v: View, dt: float) -> void:
	var into := smoothstep(0.0, 1.0, f.mem.get("first", 0.0))
	if into > 0.0: # From behind his shoulder to his own eyes. Never through the scope.
		var eye := f.get_global_transform_interpolated().origin + Vector3.UP * f.def.height * f.size() * 0.93
		v.cam.global_position = v.cam.global_position.lerp(eye, into)
		v.cam.fov = lerpf(v.cam.fov, 65.0, into)
	if f.pad and not f.grounded() and Streaks.eye(f) == "":
		f.pad.fine *= AIRY
	Magnet.lean(f, v, dt)
	Streaks.camera(f, v, dt)


func screen(f: Fighter, v: View) -> void:
	Montage.keep(f, v)
	Hands.keep(v)
	Light.keep(f, v, FUEL)
	Lens.keep(f, v)


func sights(f: Fighter, hud: Hud) -> int:
	return Marks.draw(f, hud, spread(f))


## For the attack showcase, see ShowcaseStage: he opens a crate and uses what is in it.
func demo(f: Fighter) -> void:
	Show.open(f)


func demo_goes_on(f: Fighter, v: Fighter, dt: float) -> bool:
	return Show.go(f, v, dt)


## Whether he looks through something else than his own eyes.
func demo_eye(f: Fighter) -> bool:
	return Streaks.eye(f) != ""


## "Oh baby, a triple."
func brags(f: Fighter, kills: int) -> bool:
	return kills == 3 and f.alive()


func wiped(f: Fighter) -> void:
	Streaks.put_away(f)


# --- How he looks ----------------------------------------------------------------------------------------------------

func dress(f: Fighter, body: Body) -> void:
	var g := Arms.new()
	g.zoom = ZOOM
	g.draw = DRAW
	g.sniper = Props.sniper_rifle()
	g.bolt.assign(g.sniper.get_children().slice(-2))
	g.m16 = Arsenal.m16()
	g.wonder = Arsenal.wonder()
	g.can = body.attach(_can(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0), Vector3.ZERO, 1.25)
	g.radio = body.attach(_radio(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0.03))
	g.remote = body.attach(Arsenal.remote(), "DEF-hand.L", "blade", Vector3(-0.08, 0.02, 0.05))
	g.hawk = body.attach(Props.tomahawk(), "DEF-hand.L", "blade", Vector3(0, -0.03, 0.12), Vector3(0, 180, 90))
	g.put_on(f, body)
	f.set_meta("arms", g)


static func _can() -> Node3D:
	return Kit2.group([Kit2.part(Kit2.tube(0.033, 0.033, 0.115, 16), Kit.matte(Color("5fd035"), 0.35), Vector3.ZERO, Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.034, 0.034, 0.035, 16), Kit.matte(Color("d8262c"), 0.35), Vector3(0, 0, 0.012), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.028, 0.028, 0.125, 16), Kit.matte(Color("c9ced6"), 0.3), Vector3.ZERO, Vector3(90, 0, 0))])


static func _radio() -> Node3D:
	var black := Kit.matte(Color("17191d"), 0.6)
	return Kit2.group([Kit2.part(Kit.bar(Vector3(0.035, 0.065, 0.17), black).mesh, black), Kit2.part(Kit2.tube(0.007, 0.005, 0.16, 8), black, Vector3(0, 0.02, 0.16), Vector3(90, 0, 0)),
		Kit2.part(Kit2.ball(0.008), Kit.glow(Color("ff3a2a"), 1.5), Vector3(0, -0.02, 0.09))])


# --- As a computer player --------------------------------------------------------------------------------------------

func bot_holds(f: Fighter) -> int:
	return f.mem.get("bot_holds", 0)


## How often somebody of this level goes for the whole turn, whenever there is a shot to be had.
const TRIES := [0.0, 0.0, 0.3, 0.6, 0.85, 0.95, 1.0, 1.0]
const AIRY := 2.0 ## How much faster he looks around in the air, for whoever plays him.
const DIZZY := 13.0 ## Degrees a computer player's aim wanders more after a whole turn. The best one never gets dizzy.
const TURN := 0.42 ## Seconds a computer player needs to go round.


## Drinks first, then shoots. Rifle and tomahawk are for turning in the air, the launcher for where they are going to be, the pistols for the rest.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(5.0, 11.0) # Close enough to find a head.
	if b.near < 4.0:
		b.go = b.away()
	var fuelled := f.has_buff(FUEL) or f.cast != null and f.cast.slot == 4
	# In reach of a turn, rifle and tomahawk are only ever fired from further down; the rifle without the Dew turns on its own (_bot_spins).
	b.want = {0: 1.0, 1: 0.0 if fuelled and b.far < 20.0 else (2.0 if b.far > 4.0 else 0.6), 2: 0.0 if b.far < 16.0 else 1.0, 4: 0.0, 5: 2.0 if f.has_buff(FUEL) or b.busy(b.goal) and b.far > 8.0 else (1.1 if b.far > 6.0 else 0.3)} # A second to draw it, unless he has had his Dew.
	b.from[1] = Vector2(3.0, 26.0) # Farther away it hardly ever hits.
	b.want[3] = 3.0
	b.from[3] = Vector2(0.0, 60.0)
	b.anywhere = [3]
	Streaks.habits(f, b)
	if f.cast and f.cast.slot == 5 and not f.cast.data.has("streak"):
		b.look = _will_be(f, b.goal)
	if f.cast and f.cast.slot == 3 or f.mem.get("wonder", 0) > 0:
		b.memo.erase("turn")
		return
	var free := (f.cast == null or f.cast.slot == 0) and f.state == Fighter.S.FREE and b.sight
	if free and f.cooldowns[4] <= 0.0 and not f.has_buff(FUEL) and b.far < 22.0 and b.near > 2.5 and not b.memo.has("turn"):
		b.want = {0: 0.0, 1: 0.0, 2: 0.0, 3: 3.0, 4: 0.0, 5: 0.0}
		b._buttons = 0
		if b.chance(1.5 + 16.0 * float(b.brain.skill)):
			b.hold |= Intent.POWER
		return
	# The turn comes before the button here: with the Dew the rifle goes off at once, and the tomahawk always does.
	if free and not b.memo.has("turn"):
		var slot := 0
		if f.has_buff(FUEL) and b.wait_for(1) <= 0.0 and b.far > 2.5 and b.far < 20.0:
			slot = 1
		elif b.wait_for(2) <= 0.0 and b.wait_for(1) > 0.8 and b.far > 3.5 and b.far < 16.0:
			slot = 2
		if slot > 0:
			b.want[0] = 0.0 # The pistols down first.
			b.want[slot] = 0.0
			b._buttons = 0
			if f.cast == null and f.grounded() and b.chance(12.0):
				if randf() < TRIES[b.level]:
					b.memo.turn = {"slot": slot, "t": 0.0}
					f._buffer[Intent.JUMP] = 0.1
				else:
					b.hold |= Intent.SLOTS[slot]
	if b.memo.has("turn"):
		b.want = {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
		b._buttons = 0
		b.stick()
		if f.mem.get("spun", false) or b.memo.turn.get("air", 0.0) > TURN + 0.14:
			b.hold |= Intent.SLOTS[b.memo.turn.slot]


## Where somebody will be when a grenade fired now comes down: on along the floor, but not through walls, and down again if they are in the air.
static func _will_be(f: Fighter, v: Fighter, waits := -1.0) -> Vector3:
	var b := f.bot
	if waits < 0.0: # It isn't even out of the gun yet.
		waits = maxf(DRAW - f.cast.t, 0.0) if f.cast else 0.0
	var from := v.global_position
	var go := (b.seen(v)[2] as Vector3) * Vector3(1, 0, 1)
	go = go.limit_length(14.0) * (1.0 if b.level >= 3 else 0.5)
	var at := from
	for i in 3:
		at = from + go * (minf(waits, 0.35) + 0.3 + f.global_position.distance_to(at) / 38.0)
	var chest := Vector3.UP * v.def.height * 0.5
	var wall := f.arena.ray(from + chest, at + chest)
	if not wall.is_empty():
		at = wall.position - chest - go.normalized() * 0.4
	var floor_ := f.arena.ray(at + Vector3.UP * 0.8, at + Vector3.DOWN * 9.0)
	if not floor_.is_empty():
		at = floor_.position
	return b.astray(f.center(), at + Vector3.UP * 0.3, 1.0, v)


## The head of whoever he is after, as far as his level can tell. Ahead of them for what has to fly there.
static func _at_the_head(f: Fighter, v: Fighter, speed: float) -> Vector3:
	var at := v.head_point()
	if speed > 0.0:
		at += (f.bot.seen(v)[2] as Vector3) * Vector3(1, 0, 1) * (f.global_position.distance_to(at) / speed)
	return f.bot.astray(f.global_position + Vector3.UP * f.def.height * f.size() * 0.93, at, 1.0 + DIZZY / maxf(float(f.bot.brain.get("miss", 0.0)), 0.1), v)


## All the way round, so that he looks at their head again just when it goes off.
static func _whirl(f: Fighter, x: float, speed := 0.0) -> void:
	var to := _at_the_head(f, f.bot.goal, speed) - (f.global_position + Vector3.UP * f.def.height * f.size() * 0.93)
	f.intent.yaw = wrapf(atan2(-to.x, -to.z) + (0.0 if f.mem.get("spun", false) else TAU * clampf(x, 0.0, 1.35)), -PI, PI) # They run round him: on until it counts.
	f.intent.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _bot_spins(f: Fighter, dt: float) -> void:
	if f.bot == null:
		return
	var b := f.bot
	if not is_instance_valid(b.goal) or not b.goal.alive() or f.state != Fighter.S.FREE:
		b.memo.erase("turn")
		return
	if b.memo.has("turn"):
		var s: Dictionary = b.memo.turn
		s.t += dt
		if not f.grounded(): # Only what he turns in the air counts.
			s.air = s.get("air", 0.0) + dt
		_whirl(f, s.get("air", 0.0) / TURN, 38.0 if s.slot == 2 else 0.0)
		var gone: bool = f.cast != null and f.cast.slot == s.slot and (f.cast.data.has("shot") or s.slot == 2 and f.cast.t > 0.17)
		if gone or s.t > 1.2 or s.t > 0.3 and f.grounded() and f.cast == null:
			b.memo.erase("turn")
		return
	if f.cast == null or f.cast.slot != 1:
		return
	# Without the Dew: the button first, and the turn just before the rifle goes off.
	var c := f.cast
	if not c.data.has("shows_off"):
		c.data.shows_off = randf() < TRIES[b.level]
	if not c.data.shows_off or c.data.has("shot") or c.data.has("go"):
		return
	if c.t >= ZOOM - TURN - 0.12 and not c.data.has("hopped"):
		c.data.hopped = true
		if not f.grounded():
			c.data.shows_off = false
			return
		f.velocity.y = Fighter.JUMP
	if c.data.has("hopped") and not f.grounded():
		c.data.air = c.data.get("air", 0.0) + dt
		_whirl(f, c.data.air / TURN)


func fancies(_f: Fighter, v: Fighter) -> float:
	return (1.0 - Bot.life(v)) * 4.0
