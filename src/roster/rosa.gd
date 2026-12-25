extends FighterDef
## Rosa Rollin: waddles, but the pin has a very long reach.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const CRUST := Color("ffb067")
const DOUGH := Color("f3deb0")


func setup() -> void:
	name = "Rosa Rollin"
	tagline = "Kneads must."
	role = "Heavy"
	weight = Weight.HEAVY
	color = CRUST
	height = 2.0
	radius = 0.58
	speed = 7.2
	stance = {
		"spine": Vector3(-6, 0, 0), "chest": Vector3(-4, 0, 0), "head": Vector3(6, 0, 0), "arm_r": Vector3(6, 34, 0), "fore_r": Vector3(100, 0, 0), "arm_l": Vector3(-20, 50, 0), "fore_l": Vector3(84, 0, 0),
		"leg_l": Vector3(4, 10, 16), "leg_r": Vector3(-2, 10, 16), "shin_l": Vector3(6, 0, 0), "shin_r": Vector3(6, 0, 0), "hand_r": Vector3(0, -40, 0),
	}
	gait = {"kind": "waddle", "stride": 1.7, "leg": 30.0, "knee": 40.0, "lift": 0.06, "lean": -2.0, "twist": 12.0, "sway": 7.0, "arm": 22.0, "elbow": 80.0, "spread": 40.0}
	attack = [
		Move.new("Backhand Roll", "Two enormous swings of the pin; the second one launches.").time(0.6, 0.48).with({"reach": 3.4, "lunge": 3.4, "icon": "PIN", "anim": Clip.make(0.6, [
			[0.0, {}], [0.17, {"chest": [-4, 62], "spine": [0, 24], "arm_r": [80, -34], "fore_r": 70, "arm_l": [20, 40], "head": [0, -50]}],
			[0.25, {"chest": [10, -56], "spine": [6, -24], "arm_r": [70, 74], "fore_r": 0, "hand_r": [0, 0, 70], "arm_l": [-20, 60], "head": [0, 40]}], [0.46, {"chest": [8, -50], "spine": [6, -22], "arm_r": [64, 80], "fore_r": 6, "hand_r": [0, 0, 70], "arm_l": [-20, 60], "head": [0, 38]}], [0.6, {}, "in"]])}) \
			.at(0.21, func(c: Cast) -> void:
				c.melee({"dmg": 7.0, "knock": 5.0, "reach": 3.5, "arc": 150.0, "stun": 0.4})
				c.fx().slash(c.f, CRUST, 3.4, 80.0, -90.0, -6.0, 0.24)
				c.sound("whoosh", 0.0, 0.75)),
		Move.new("Overhead Slam", "Two enormous swings of the pin; the second one launches.").time(0.85, 0.7).with({"reach": 3.4, "lunge": 3.0, "icon": "PIN", "anim": Clip.make(0.85, [
			[0.0, {}], [0.26, {"chest": [-24, -10], "spine": -14, "arm_r": [186, 6], "fore_r": 50, "arm_l": [176, 0], "fore_l": 60, "head": 14, "hips_at": [0, 0.06, 0], "leg_l": [30, 10], "shin_l": 40}],
			[0.36, {"chest": [30, 8], "spine": 24, "arm_r": [70, 0], "fore_r": 0, "hand_r": [0, 0, 70], "arm_l": [66, -6], "fore_l": 10, "head": -26, "hips_at": [0, -0.18, 0], "leg_l": [44, 12], "shin_l": 54, "leg_r": [-10, 12], "shin_r": 40}, "in"],
			[0.66, {"chest": [28, 8], "spine": 22, "arm_r": [66, 0], "fore_r": 4, "hand_r": [0, 0, 70], "arm_l": [62, -6], "fore_l": 14, "head": -24, "hips_at": [0, -0.17, 0], "leg_l": [44, 12], "shin_l": 54, "leg_r": [-10, 12], "shin_r": 40}], [0.85, {}, "in"]])}) \
			.at(0.35, func(c: Cast) -> void:
				var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.0)
				c.melee({"dmg": 11.0, "knock": 15.5, "reach": 3.4, "arc": 100.0, "lift": 0.6})
				c.fx().ring(at + Vector3.UP * 0.1, 2.4, CRUST, 0.3)
				c.fx().dust(at, 16)
				c.sound("slam"))]
	special = Move.new("Proving Ball", "Bats a ball of dough across the room; hit it back and it is your problem no more.").time(0.8, 0.62).with(
		{"cooldown": 6.5, "reach": 16.0, "reach_min": 2.0, "icon": "DOUGH", "anim": Clip.make(0.8, [
			[0.0, {}], [0.12, {"arm_l": [90, 10], "fore_l": 30, "chest": [0, 20]}], [0.28, {"arm_l": [176, 10], "fore_l": 4, "arm_r": [30, 110], "fore_r": 80, "chest": [-14, -56], "spine": [0, -16], "head": [-10, 44]}],
			[0.4, {"arm_r": [96, -30], "fore_r": 0, "arm_l": [-20, 70], "chest": [12, 58], "spine": [6, 18], "head": [0, -46]}], [0.62, {"arm_r": [110, -46], "fore_r": 26, "arm_l": [-20, 70], "chest": [10, 54], "spine": [6, 16], "head": [0, -44]}], [0.8, {}, "in"]])}) \
		.at(0.14, func(c: Cast) -> void:
			var b := Kit.orb(0.42, Kit.matte(DOUGH))
			c.f.add_child(b)
			b.position = Basis(Vector3.UP, c.f.intent.yaw) * Vector3(0, 1.3, -0.95)
			b.create_tween().tween_property(b, "position:y", 2.1, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			c.data.ball = b) \
		.at(0.37, func(c: Cast) -> void:
			if is_instance_valid(c.data.get("ball")):
				c.data.ball.queue_free()
			c.shoot({"look": "ball", "scale": 2.1, "color": DOUGH, "speed": 26.0, "gravity": 9.0, "up": 1.5, "radius": 0.75, "life": 3.2, "bounces": 5, "bounce": 0.85, "bat": true, "trail": false, "dmg": 14.0, "knock": 16.0, "lift": 0.45, "word": "SPLAT!",
				"on_tick": _dough, "on_end": func(k: Cast, at: Vector3) -> void: k.fx().burst(at, {"count": 26, "speed": 7.0, "color": Color(DOUGH, 0.9), "add": false, "size": 0.26, "life": 0.7, "gravity": 16.0, "grow": 0.4})})
			c.fx().smoke(c.f.muzzle(1.2, 0.0), 0.9, Color(1, 0.97, 0.88, 0.5), 10, 0.7)
			c.sound("punch_heavy")) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("ball")):
				c.data.ball.queue_free())
	trick = Move.new("Dough Hook", "Slings a sticky rope of dough and hauls whoever it catches in, glued to the floor.").time(0.7, 0.5).with(
		{"cooldown": 8.0, "reach": 10.0, "reach_min": 3.0, "icon": "HOOK", "anim": Clip.make(0.7, [
			[0.0, {}], [0.16, {"chest": [-10, 50], "arm_l": [-50, 70], "fore_l": 60}], [0.24, {"chest": [16, -44], "arm_l": [92, -4], "fore_l": 0, "arm_r": [-20, 60]}], [0.36, {"chest": [14, -40], "arm_l": [92, -4], "fore_l": 0, "arm_r": [-20, 60]}],
			[0.48, {"chest": [-16, 44], "spine": -12, "arm_l": [40, 30], "fore_l": 120}], [0.7, {}, "in"]])}) \
		.at(0.22, func(c: Cast) -> void:
			var from := c.f.muzzle(0.8, -0.35)
			c.line({"from": from, "dir_line": c.arena.aim_point(c.f) - from, "length": 10.0, "width": 0.6, "dmg": 6.0, "knock": 9.5, "lift": 0.3, "stun": 0.5, "dir": -c.flat(), "buff": ["glued", 1.0, {"speed": 0.35, "jump": 0.5, "color": DOUGH}]})
			Kit.strand(c, from, c.data.line_end, Vector2(0.11, 0.11), Kit.matte(DOUGH), 16, 0.4)
			c.fx().burst(c.data.line_end, {"count": 12, "speed": 4.0, "color": Color(DOUGH, 0.9), "add": false, "size": 0.2, "life": 0.5, "gravity": 14.0})
			c.sound("whoosh"))
	var push := {"spine": 26, "chest": 14, "head": -26, "arm_r": [58, 14], "arm_l": [58, 14], "fore_r": 20, "fore_l": 20, "hand_r": [0, 0, -70]}
	ult = Move.new("Rolling Out", "Puts the pin flat and rolls over everybody in the way, who come out rather thin.").time(3.6, 3.4).with(
		{"reach": 9.0, "icon": "ROLL", "walk": 0.0, "tough": true, "anim": Clip.make(3.6, [[0.0, {}], [0.3, {"chest": -24, "arm_r": [176, 10], "arm_l": [176, 10], "fore_r": 30, "fore_l": 30}], [0.42, push], [2.95, push, "line"],
			[3.08, {"chest": -26, "arm_r": [180, 10], "arm_l": [180, 10], "fore_r": 40, "fore_l": 40}], [3.18, {"spine": 24, "chest": 30, "arm_r": [60, 0], "arm_l": [60, 0], "fore_r": 0, "fore_l": 0}, "in"], [3.4, {"spine": 24, "chest": 28, "arm_r": [58, 0], "arm_l": [58, 0]}], [3.6, {}]], {"aims": false})}) \
		.at(0.4, func(c: Cast) -> void:
			c.f.get_meta("pin").visible = false
			var hold := Node3D.new()
			c.f.add_child(hold)
			var p := Kit.model("rolling_pin")
			hold.add_child(p)
			p.scale = Vector3.ONE * 2.2
			p.rotation_degrees.y = 90.0
			p.position = Vector3(-1.75, 0, 0)
			c.data.pin = hold) \
		.during(0.4, 2.95, func(c: Cast, dt: float) -> void:
			c.dash(c.flat() * 10.5, 0.1, false)
			var h: Node3D = c.data.get("pin")
			if is_instance_valid(h):
				h.position = Basis(Vector3.UP, c.f.intent.yaw) * Vector3(0, 0.32, -1.35)
				h.rotation.y = c.f.intent.yaw
				h.get_child(0).rotate_object_local(Vector3.BACK, dt * 22.0)) \
		.every(0.45, 0.4, 6, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 5.0, "knock": 7.0, "lift": 0.15, "reach": 2.7, "arc": 170.0, "key": i, "flurry": true, "stun": 0.45, "buff": ["flat", 2.5, {"size": 0.6, "speed": 0.8}]})
			c.fx().dust(c.f.global_position + c.flat() * 1.3, 10, -c.flat())
			c.sound("land")) \
		.at(3.16, func(c: Cast) -> void:
			c.blast({"at": c.f.global_position + c.flat() * 2.0 + Vector3.UP * 0.6, "radius": 4.0, "dmg": 14.0, "knock": 23.0, "lift": 0.55, "key": "end", "word": "WELL DONE!"})
			c.fx().explosion(Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.0), 3.2, CRUST)
			c.sound("slam", 3.0)) \
		.after(func(c: Cast) -> void:
			c.f.get_meta("pin").visible = true
			if is_instance_valid(c.data.get("pin")):
				c.data.pin.queue_free())


## The flying ball: matte and wobbling, not a glossy marble.
func _dough(s: Shot, _dt: float) -> void:
	if not s.has_meta("dough"):
		s.set_meta("dough", true)
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = Kit.matte(DOUGH)
	var w := sin(s.life * 26.0) * 0.12
	s.get_child(0).scale = Vector3(1.0 + w, 1.0 - w, 1.0 + w) * 2.1


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("pin", body.attach("rolling_pin", "DEF-hand.R", "blade"))
