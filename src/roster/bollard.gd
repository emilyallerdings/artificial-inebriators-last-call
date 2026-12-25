extends FighterDef
## Unloads ships by hand. The rope brings you to him, and once he has you, you are cargo.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const YELLOW := Color("ffc02e")
const ROPE := Color("c9a878")


func setup() -> void:
	name = "BOLLARD"
	tagline = "Handle with care? Never heard of it."
	role = "Heavy"
	weight = Weight.HEAVY
	color = YELLOW
	height = 2.1
	radius = 0.55
	speed = 7.3
	stance = {
		"hips_at": Vector3(0, -0.13, 0), "spine": Vector3(12, 0, 0), "chest": Vector3(8, 0, 0), "head": Vector3(-14, 0, 0),
		"arm_l": Vector3(48, 46, 0), "arm_r": Vector3(40, 50, 0), "fore_l": Vector3(66, 0, 0), "fore_r": Vector3(72, 0, 0),
		"leg_l": Vector3(26, 20, 20), "leg_r": Vector3(8, 24, 26), "shin_l": Vector3(40, 0, 0), "shin_r": Vector3(38, 0, 0),
		"fist_l": Vector3(0.25, 0, 0), "fist_r": Vector3(0.25, 0, 0),
	}
	gait = {"stride": 3.0, "leg": 40.0, "knee": 92.0, "lift": 0.1, "lean": 13.0, "twist": 15.0, "sway": 8.0, "arm": 26.0, "elbow": 72.0, "spread": 42.0}
	var chop := Clip.make(0.54, [
		[0.0, {}],
		[0.13, {"chest": [-12, -34], "spine": -6, "arm_r": [158, 34], "fore_r": 70, "arm_l": [70, 20], "fore_l": 40, "head": [4, 20], "fist_r": 0.1, "fist_l": 0.3}],
		[0.2, {"chest": [26, 34], "spine": 18, "arm_r": [52, -24], "fore_r": 8, "arm_l": [-20, 50], "fore_l": 70, "head": [-14, -20], "fist_r": 0.1}, "in"],
		[0.36, {"chest": [24, 30], "spine": 16, "arm_r": [46, -24], "fore_r": 12, "arm_l": [-16, 50], "fore_l": 70, "head": [-14, -20], "fist_r": 0.1}], [0.54, {}]])
	var back := Clip.make(0.54, [
		[0.0, {}],
		[0.13, {"chest": [10, -44], "spine": 10, "arm_l": [74, -34], "fore_l": 96, "arm_r": [-10, 40], "fore_r": 60, "head": [-6, 30], "fist_l": 1}],
		[0.2, {"chest": [-2, 40], "spine": 2, "arm_l": [84, 62], "fore_l": 4, "arm_r": [30, 50], "fore_r": 90, "head": [-4, -16], "fist_l": 1}, "in"],
		[0.36, {"chest": [-4, 46], "arm_l": [80, 74], "fore_l": 8, "arm_r": [30, 50], "fore_r": 90, "head": [-4, -16], "fist_l": 1}], [0.54, {}]])
	var axe := Clip.make(0.74, [
		[0.0, {}],
		[0.2, {"hips_at": [0, 0.02, -0.08], "chest": -22, "spine": -16, "head": 6, "arm_l": [176, -4], "arm_r": [176, -4], "fore_l": 62, "fore_r": 62, "leg_l": [34, 12], "shin_l": 60, "leg_r": [-12, 14], "shin_r": 14, "fist_l": 1, "fist_r": 1}],
		[0.28, {"hips_at": [0, -0.32, 0.12], "chest": 36, "spine": 34, "head": -34, "arm_l": [70, -8], "arm_r": [70, -8], "fore_l": 8, "fore_r": 8, "leg_l": [66, 18], "shin_l": 78, "leg_r": [-20, 18], "shin_r": 44, "fist_l": 1, "fist_r": 1}, "in"],
		[0.52, {"hips_at": [0, -0.34, 0.12], "chest": 34, "spine": 34, "head": -34, "arm_l": [62, -8], "arm_r": [62, -8], "fore_l": 12, "fore_r": 12, "leg_l": [66, 18], "shin_l": 80, "leg_r": [-20, 18], "shin_r": 46, "fist_l": 1, "fist_r": 1}], [0.74, {}]])
	attack = [
		_hand("Heave", 6.0, 3.5, chop, -1.0),
		_hand("Haul", 6.0, 3.5, back, 1.0),
		Move.new("Dead Weight", "Heave, haul, and both fists down like a crate: that one launches.").time(0.74, 0.56).with({"reach": 2.5, "lunge": 3.0, "icon": "✊", "anim": axe, "walk": 0.1}) \
			.at(0.26, func(c: Cast) -> void:
				c.melee({"dmg": 11.0, "knock": 15.0, "reach": 2.8, "arc": 110.0, "lift": 0.45, "word": "STOWED"})
				var at := c.f.global_position + c.flat() * 1.5
				c.fx().ring(at + Vector3.UP * 0.08, 2.6, YELLOW, 0.3)
				c.fx().dust(at, 14)
				c.fx().slash(c.f, YELLOW, 2.8, 18.0, -18.0, 90.0)
				c.sound("slam", -2.0)),
	]
	special = Move.new("Over the Side", "Grabs whoever is right in front of him and dumps them over his shoulder like a sack.").time(1.25, 1.08).with(
		{"cooldown": 7.0, "reach": 2.5, "walk": 0.5, "lunge": 2.4, "icon": "CARGO", "tough": true, "anim": _REACH}) \
		.at(0.0, func(c: Cast) -> void: c.sound("whoosh", -4.0, 0.7)) \
		.at(0.24, func(c: Cast) -> void:
			c.melee({"dmg": 3.0, "knock": 0.0, "reach": 2.6, "arc": 100.0, "hold": 0.95, "flurry": true, "key": "grab", "sound": "grab"})
			c.fx().slash(c.f, Color("ffd0a0"), 2.0, 60.0, -60.0, 0.0, 0.14)) \
		.during(0.24, 0.5, func(c: Cast, _dt: float) -> void:
			if not c.data.has("got") and not Kit.held(c).is_empty():
				c.data.got = true
				c.t = maxf(c.t, 0.38)
				c.f.body.play(_HEAVE)) \
		.at(0.6, func(c: Cast) -> void:
			if not c.data.has("got"):
				c.finish()) \
		.during(0.4, 0.88, _heave) \
		.at(0.88, func(c: Cast) -> void:
			var behind := -c.flat()
			var at := c.f.global_position + behind * 1.6
			for v in Kit.held(c):
				c.hit(v, {"dmg": 13.0, "knock": 19.0, "lift": 0.6, "key": "slam", "word": "OVERBOARD", "dir": behind})
			Kit.let_go(c)
			c.blast({"at": at + Vector3.UP * 0.5, "radius": 2.6, "dmg": 6.0, "knock": 12.0, "lift": 0.6, "key": "slam"})
			c.fx().explosion(at + Vector3.UP * 0.2, 1.8, Color("ffb070"))
			c.fx().dust(at, 12)
			c.sound("slam", 3.0, 0.8)) \
		.after(func(c: Cast) -> void: Kit.let_go(c))
	trick = Move.new("Mooring Line", "Throws a rope and hauls the first person it catches right up to him.").time(1.05, 0.85).with(
		{"cooldown": 7.0, "reach": 12.0, "reach_min": 3.0, "walk": 0.25, "icon": "ROPE", "anim": _CAST}) \
		.at(0.0, func(c: Cast) -> void: c.sound("whoosh", -5.0, 0.8)) \
		.at(0.26, func(c: Cast) -> void:
			var from := c.f.muzzle(0.5, 0.2)
			var to := c.arena.aim_point(c.f)
			c.data.where = {}
			for v in c.arena.enemies(c.f):
				c.data.where[v.seat] = v.global_position
			_catch(c, from, (to - from).normalized())
			c.sound("whoosh", 0.0, 1.2)) \
		.during(0.26, 0.86, _reel) \
		.at(0.8, func(c: Cast) -> void:
			for v in Kit.held(c):
				c.hit(v, {"dmg": 6.0, "knock": 4.0, "stun": 0.45, "key": "land", "flurry": true})
			Kit.let_go(c)) \
		.after(func(c: Cast) -> void:
			Kit.let_go(c)
			if is_instance_valid(c.data.get("rope")):
				c.data.rope.queue_free())
	ult = Move.new("Special Delivery", "Scoops up everyone near him, rides the crane out of sight and comes down where he aims, on a shipping container.").time(2.5, 2.35).with(
		{"reach": 4.0, "walk": 0.0, "lunge": 3.0, "tough": true, "icon": "CRANE", "anim": _HUG}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.toll(c, 0.6)
			Kit.jam(c, "music/ult_test_mage_brawler", 2.2)) \
		.at(0.34, func(c: Cast) -> void:
			c.melee({"dmg": 4.0, "knock": 0.0, "reach": 4.2, "arc": 360.0, "hold": 1.75, "flurry": true, "key": "grab", "sound": "grab"})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.9, 4.2, YELLOW, 0.25)
			c.data.y = c.f.global_position.y
			c.sound("grab")) \
		.at(0.55, func(c: Cast) -> void:
			c.f.body.play(_BOMB)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 5.0, Color("ffd0a0"), 0.4)
			c.fx().dust(c.f.global_position, 10)
			c.f.body.squash(0.35)
			c.sound("launcher", 0.0, 0.6)) \
		.during(0.55, 2.02, _drop) \
		.at(2.02, func(c: Cast) -> void:
			for v in Kit.held(c):
				c.hit(v, {"dmg": 32.0, "knock": 24.0, "lift": 0.7, "key": "slam", "word": "DELIVERED"})
			Kit.let_go(c)
			var at := c.f.global_position
			c.blast({"at": at + Vector3.UP * 0.5, "radius": 5.5, "dmg": 18.0, "knock": 20.0, "lift": 0.6, "key": "slam"})
			c.fx().explosion(at + Vector3.UP * 0.4, 4.6, Color("ff7a3c"))
			c.fx().ring(at + Vector3.UP * 0.1, 8.0, YELLOW, 0.6)
			c.fx().dust(at, 18)
			c.f.body.play(_LAND)
			c.f.body.squash(-0.35)
			c.sound("slam", 5.0, 0.65)) \
		.after(func(c: Cast) -> void: Kit.let_go(c))


static var _REACH := Clip.make(0.62, [
	[0.0, {}],
	[0.18, {"chest": -14, "spine": -6, "head": 4, "arm_l": [70, 84], "arm_r": [70, 84], "fore_l": 26, "fore_r": 26, "fist_l": 0, "fist_r": 0}],
	[0.25, {"chest": 20, "spine": 22, "head": -24, "arm_l": [82, 10, 70], "arm_r": [82, 10, 70], "fore_l": 44, "fore_r": 44, "fist_l": 0.8, "fist_r": 0.8}, "in"],
	[0.5, {"chest": 20, "spine": 24, "head": -24, "arm_l": [74, 16, 80], "arm_r": [74, 16, 80], "fore_l": 74, "fore_r": 74, "fist_l": 0.8, "fist_r": 0.8}], [0.62, {}]])
static var _HEAVE := Clip.make(0.9, [
	[0.0, {"hips_at": [0, -0.35, 0], "spine": 24, "chest": 14, "arm_l": [62, 20, 80], "arm_r": [62, 20, 80], "fore_l": 66, "fore_r": 66, "leg_l": [70, 22], "leg_r": [70, 22], "shin_l": 90, "shin_r": 90}],
	[0.14, {"hips_at": [0, -0.05, 0.05], "spine": -8, "chest": -10, "head": 4, "arm_l": [100, 18, 60], "arm_r": [100, 18, 60], "fore_l": 50, "fore_r": 50, "leg_l": [20, 22], "leg_r": [20, 22], "shin_l": 30, "shin_r": 30}],
	[0.34, {"hips_at": [0, -0.2, 0.3], "hips": -34, "spine": -30, "chest": -30, "head": -34, "arm_l": [176, 16], "arm_r": [176, 16], "fore_l": 24, "fore_r": 24, "leg_l": [30, 24], "leg_r": [30, 24], "shin_l": 74, "shin_r": 74}],
	[0.5, {"hips_at": [0, -0.42, 0.4], "hips": -52, "spine": -40, "chest": -34, "head": -40, "arm_l": [190, 20], "arm_r": [190, 20], "fore_l": 10, "fore_r": 10, "leg_l": [30, 26], "leg_r": [30, 26], "shin_l": 104, "shin_r": 104, "foot_l": 24, "foot_r": 24}, "in"],
	[0.7, {"hips_at": [0, -0.42, 0.4], "hips": -52, "spine": -40, "chest": -34, "head": -40, "arm_l": [190, 24], "arm_r": [190, 24], "fore_l": 10, "fore_r": 10, "leg_l": [30, 26], "leg_r": [30, 26], "shin_l": 104, "shin_r": 104, "foot_l": 24, "foot_r": 24}], [0.9, {}]], {"aims": false})
static var _HUG := Clip.make(0.7, [
	[0.0, {}],
	[0.24, {"hips_at": [0, -0.2, 0], "chest": -26, "spine": -14, "head": -16, "arm_l": [60, 100], "arm_r": [60, 100], "fore_l": 30, "fore_r": 30, "leg_l": [30, 26], "leg_r": [30, 26], "shin_l": 50, "shin_r": 50, "fist_l": 0, "fist_r": 0}],
	[0.36, {"hips_at": [0, -0.3, 0], "chest": 16, "spine": 16, "arm_l": [76, 22, 80], "arm_r": [76, 22, 80], "fore_l": 92, "fore_r": 92, "leg_l": [50, 24], "leg_r": [50, 24], "shin_l": 90, "shin_r": 90}, "in"],
	[0.7, {"hips_at": [0, -0.42, 0], "chest": 20, "spine": 20, "arm_l": [74, 22, 80], "arm_r": [74, 22, 80], "fore_l": 96, "fore_r": 96, "leg_l": [66, 24], "leg_r": [66, 24], "shin_l": 106, "shin_r": 106}]], {"aims": false})
static var _BOMB := Clip.make(1.6, [
	[0.0, {"hips_at": [0, -0.4, 0], "leg_l": [66, 24], "leg_r": [66, 24], "shin_l": 106, "shin_r": 106, "arm_l": [74, 22, 80], "arm_r": [74, 22, 80], "fore_l": 96, "fore_r": 96}],
	[0.12, {"spine": -6, "chest": [-6, 14], "head": -30, "arm_r": [178, 6], "fore_r": 4, "arm_l": [70, 22, 80], "fore_l": 92, "leg_l": [30, 10], "leg_r": [-12, 6], "shin_l": 60, "shin_r": 16, "foot_l": 40, "foot_r": 50}],
	[0.8, {"spine": -6, "chest": [-6, 14], "head": -30, "arm_r": [178, 6], "fore_r": 4, "arm_l": [70, 22, 80], "fore_l": 92, "leg_l": [30, 10], "leg_r": [-12, 6], "shin_l": 60, "shin_r": 16, "foot_l": 40, "foot_r": 50}],
	[1.0, {"hips_at": [0, -0.3, 0], "spine": 14, "chest": 10, "head": 4, "arm_l": [40, 80], "arm_r": [40, 80], "fore_l": 30, "fore_r": 30, "leg_l": [50, 26], "leg_r": [40, 26], "shin_l": 80, "shin_r": 76}],
	[1.6, {"hips_at": [0, -0.32, 0], "spine": 14, "chest": 10, "head": 6, "arm_l": [50, 92], "arm_r": [50, 92], "fore_l": 30, "fore_r": 30, "leg_l": [52, 26], "leg_r": [42, 26], "shin_l": 82, "shin_r": 78}]], {"aims": false})
static var _LAND := Clip.make(0.5, [
	[0.0, {"hips_at": [0, -0.5, 0], "spine": 34, "chest": 20, "head": -20, "arm_l": [50, 60], "arm_r": [84, 4], "fore_l": 30, "fore_r": 0, "leg_l": [92, 26], "leg_r": [20, 30], "shin_l": 96, "shin_r": 104}],
	[0.28, {"hips_at": [0, -0.5, 0], "spine": 34, "chest": 20, "head": -20, "arm_l": [50, 60], "arm_r": [84, 4], "fore_l": 30, "fore_r": 0, "leg_l": [92, 26], "leg_r": [20, 30], "shin_l": 96, "shin_r": 104}],
	[0.5, {}]], {"aims": false})
static var _CAST := Clip.make(1.05, [
	[0.0, {}],
	[0.12, {"chest": [-8, -34], "spine": -6, "arm_r": [150, 40], "fore_r": 70, "arm_l": [70, 10], "fore_l": 30, "head": [0, 24]}],
	[0.19, {"chest": [-12, -40], "spine": -8, "arm_r": [196, 30], "fore_r": 80, "arm_l": [80, 10], "fore_l": 20, "head": [0, 28]}],
	[0.26, {"chest": [20, 34], "spine": 16, "arm_r": [86, -4], "fore_r": 0, "arm_l": [10, 40], "fore_l": 60, "head": [-14, -22]}, "in"],
	[0.4, {"chest": [16, 20], "spine": 12, "arm_r": [84, 0], "fore_r": 6, "arm_l": [80, 6, 40], "fore_l": 20, "head": [-14, -14]}],
	[0.55, {"chest": [-10, -20], "spine": -10, "arm_r": [50, 20], "fore_r": 100, "arm_l": [88, 4, 40], "fore_l": 4, "head": [-4, 12]}],
	[0.7, {"chest": [-14, 24], "spine": -14, "arm_l": [44, 20], "fore_l": 104, "arm_r": [88, 4, 40], "fore_r": 10, "head": [-2, -12]}],
	[0.86, {"chest": [-12, -10], "spine": -12, "arm_r": [50, 20], "fore_r": 100, "arm_l": [60, 16], "fore_l": 90}], [1.05, {}]])


func _hand(label: String, dmg: float, knock: float, clip: Clip, way: float) -> Move:
	return Move.new(label, "Heave, haul, and both fists down like a crate: that one launches.").time(0.54, 0.4).with(
		{"reach": 2.4, "lunge": 2.8, "icon": "✊", "anim": clip}) \
		.at(0.17, func(c: Cast) -> void:
			c.melee({"dmg": dmg, "knock": knock, "reach": 2.6, "arc": 115.0, "stun": 0.32})
			c.fx().slash(c.f, YELLOW, 2.5, -70.0 * way, 70.0 * way, 24.0 if way < 0.0 else -6.0)
			c.sound("whoosh", -3.0, 0.8))


## Carries them in a half circle over his head.
func _heave(c: Cast, _dt: float) -> void:
	if not c.data.has("got"):
		return
	var x := clampf((c.t - 0.4) / 0.48, 0.0, 1.0)
	x = x * x * (3.0 - 2.0 * x)
	var ahead := Basis(Vector3.UP, c.f.facing) * Vector3.FORWARD
	var near := c.f.radius() + 0.55
	for v in Kit.held(c):
		var to := ahead * (cos(x * PI) * 1.2 - near) + Vector3.UP * (sin(x * PI) * 1.7 - 0.25 * x)
		Kit.carry(c, v, to, Vector3(-175.0 * x, rad_to_deg(c.f.facing + PI - v.facing), 0))


## The rope flies out; the first person along it (and only them) is caught.
func _catch(c: Cast, from: Vector3, dir: Vector3) -> void:
	var best: Fighter = null
	var far := 12.5
	var stop := c.arena.ray(from, from + dir * far)
	if not stop.is_empty():
		far = from.distance_to(stop.position)
	c.data.end = from + dir * far
	for v in c.arena.enemies(c.f):
		var along := (v.center() - from).dot(dir)
		if along > 0.0 and along < far + 0.5 and (from + dir * along).distance_to(v.center()) < 0.7 + v.radius():
			far = along
			best = v
	if best:
		c.data.end = best.center()
		c.hit(best, {"dmg": 4.0, "knock": 0.0, "hold": 0.72, "flurry": true, "key": "rope", "sound": "grab", "word": "HAUL"})


func _reel(c: Cast, _dt: float) -> void:
	var rope: Node3D = c.data.get("rope")
	if rope == null:
		rope = Kit.group([Kit.part(Kit.tube(0.035, 0.035, 1.0, 8), Kit.stuff("Fabric087", ROPE, 0.3)), Kit.part(Kit.hoop(0.3, 0.37), Kit.stuff("Fabric087", ROPE, 0.3))])
		c.arena.add_child(rope)
		c.data.rope = rope
	var hand := c.f.body.socket("DEF-hand.R").global_position
	var x := smoothstep(0.38, 0.74, c.t)
	var end: Vector3 = hand.lerp(c.data.end, clampf((c.t - 0.26) / 0.08, 0.0, 1.0))
	var who := Kit.held(c)
	if who.is_empty():
		end = end.lerp(hand, clampf((c.t - 0.45) / 0.25, 0.0, 1.0))
	for v in who:
		var from: Vector3 = c.data.where.get(v.seat, v.global_position)
		var far := (from - c.f.hold_point()) * (1.0 - x)
		Kit.carry(c, v, far + Vector3.UP * sin(x * PI) * 0.7, Vector3(sin(x * PI) * 40.0, 0, 0))
		end = c.f.hold_point() + far + Vector3.UP * (v.def.height * 0.55 + sin(x * PI) * 0.7)
	if hand.distance_to(end) > 0.1:
		Kit.span(rope.get_child(0), hand, end)
	(rope.get_child(1) as Node3D).global_position = end


func _drop(c: Cast, _dt: float) -> void:
	var x := c.t - 0.55
	var a: Vector3 = c.flat() * -(c.f.radius() + 0.1)
	for v in Kit.held(c):
		Kit.carry(c, v, a * 0.5, Vector3(0, 0, 0))
	if not c.data.has("mark"):
		c.data.mark = true
		var cable := Kit.part(Kit.tube(0.03, 0.03, 1.0, 8), ArenaMap.paint(Color("3b3d42"), 0.5, 0.8))
		c.thing({"look": Kit.group([cable]), "life": 0.95, "tick": func(_t: Thing, _d: float) -> void:
			var hand := c.f.body.socket("DEF-hand.R").global_position
			Kit.span(cable, hand, hand + Vector3.UP * 30.0)})
		c.thing({"look": _container(), "life": 1.75, "tick": func(t: Thing, _d: float) -> void:
			t.visible = t.age > 0.9
			if t.age < 1.4:
				t.global_position = c.f.global_position - Vector3.UP * 2.5
				t.rotation.y = c.f.facing
				var under := Kit.floor_at(c.arena, c.f.global_position, 30.0)
				t.mem.y = under.y
				if t.global_position.y < under.y:
					t.look.scale.y = clampf((c.f.global_position.y - under.y) / 2.5, 0.1, 1.0)
					t.global_position.y = under.y
			else:
				t.global_position.y = t.mem.get("y", t.global_position.y)
				t.look.scale = Vector3(1.12, 0.1, 1.12) * minf(t.life * 6.0, 1.0)})
		c.data.spot = Kit.group([Kit.part(Kit.hoop(4.9, 5.2), Kit.light_mat(YELLOW, 1.6, 0.7), Vector3.ZERO, Vector3.ZERO, false),
			Kit.part(Kit.tube(5.0, 5.0, 0.02, 48), Kit.light_mat(YELLOW, 0.3, 0.14), Vector3.ZERO, Vector3.ZERO, false)])
		c.thing({"look": c.data.spot, "life": 1.47, "tick": func(t: Thing, _d: float) -> void:
			t.global_position = Kit.floor_at(c.arena, Vector3(c.f.global_position.x, c.data.y + 0.5, c.f.global_position.z)) + Vector3.UP * 0.06
			t.scale = Vector3.ONE * (1.25 - 0.25 * minf(t.age / 0.5, 1.0))})
	if not c.mine():
		return
	var wish := c.f.intent.move
	if wish.length() < 0.1 and is_instance_valid(c.target) and c.target.alive() and c.target.state != Fighter.S.HELD:
		wish = (c.target.global_position - c.f.global_position) * Vector3(1, 0, 1)
	c.f.dash(wish.limit_length(1.0) * 12.0, 0.05, false)
	if x < 0.55:
		c.f.velocity.y = lerpf(34.0, 14.0, x / 0.55)
	elif x < 1.0:
		c.f.velocity.y = 0.5
	else:
		var under := Kit.floor_at(c.arena, c.f.global_position, 30.0)
		c.f.velocity.y = -maxf((c.f.global_position.y - under.y) / maxf(1.44 - x, 0.02), 6.0)


static func _container() -> Node3D:
	var steel := ArenaMap.mat("CorrugatedSteel009", Color("e0762a"), 1.4, {"uv1_world_triplanar": false, "metallic_texture": null, "metallic": 0.2, "roughness_texture": null, "roughness": 0.7})
	var edge := ArenaMap.paint(Color("8a3f16"), 0.7, 0.3)
	var g := Kit.group([Kit.part(ArenaMap.bevel_box(Vector3(5.0, 2.4, 2.4), 0.04), steel, Vector3(0, 1.25, 0))])
	for y: float in [0.08, 2.42]:
		for z: float in [-1.2, 1.2]:
			g.add_child(Kit.part(ArenaMap.bevel_box(Vector3(5.1, 0.16, 0.16), 0.03), edge, Vector3(0, y, z)))
		for x: float in [-2.5, 2.5]:
			g.add_child(Kit.part(ArenaMap.bevel_box(Vector3(0.16, 0.16, 2.5), 0.03), edge, Vector3(x, y, 0)))
	for x: float in [-2.5, 2.5]:
		for z: float in [-1.2, 1.2]:
			g.add_child(Kit.part(ArenaMap.bevel_box(Vector3(0.16, 2.5, 0.16), 0.03), edge, Vector3(x, 1.25, z)))
	return g


func dress(_f: Fighter, body: Body) -> void:
	# A coil of rope over his shoulder.
	if body.poser:
		var coil := Node3D.new()
		for i in 3:
			coil.add_child(Kit.part(Kit.hoop(0.3 - i * 0.012, 0.36 - i * 0.012), Kit.stuff("Fabric087", ROPE, 0.3), Vector3(0, i * 0.05, 0)))
		body.attach(coil, "DEF-spine.003", "blade", Vector3(0.1, 0.05, 0.02), Vector3(8, 0, 58))


func tick(f: Fighter, _dt: float) -> void:
	# He stomps: the floor feels every step.
	var side := int(f.body.phase / PI)
	if side != f.mem.get("foot", 0):
		f.mem.foot = side
		if f.grounded() and Vector2(f.velocity.x, f.velocity.z).length() > 4.0:
			f.arena.fx.dust(f.global_position, 4)
			Sfx.at("step", f.global_position, -7.0, 0.65)
