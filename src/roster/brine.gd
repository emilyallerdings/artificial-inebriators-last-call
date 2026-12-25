extends FighterDef
## Captain Brine: slow boots, steady gun, very heavy anchor.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const SEA := Color("4fe0cf")
const HOT := Color("ffc46a")


func setup() -> void:
	name = "Captain Brine"
	tagline = "Came up for one drink in 1911."
	role = "Shooter"
	color = SEA
	height = 1.92
	radius = 0.48
	speed = 7.7
	stance = {
		"spine": Vector3(6, 16, 0), "chest": Vector3(4, 12, 0), "head": Vector3(-4, -26, 0), "arm_r": Vector3(48, 10, 0), "fore_r": Vector3(52, 0, 0), "arm_l": Vector3(66, -8, 0), "fore_l": Vector3(58, 0, 0),
		"leg_l": Vector3(20, 12, 10), "leg_r": Vector3(-12, 14, 22), "shin_l": Vector3(22, 0, 0), "shin_r": Vector3(18, 0, 0),
	}
	gait = {"stride": 2.0, "leg": 34.0, "knee": 60.0, "lift": 0.08, "lean": 7.0, "twist": 6.0, "sway": 7.0, "arm": 0.0}
	var hold := {"arm_r": [84, 6], "fore_r": 10, "arm_l": [88, -14], "fore_l": 30, "chest": [6, 14], "head": [2, -20]}
	var kick := {"arm_r": [96, 8], "fore_r": 26, "arm_l": [98, -14], "fore_l": 40, "chest": [-4, 16], "head": [-2, -20]}
	var keys := [[0.0, {}], [0.06, hold]]
	for i in 4:
		keys.append([0.09 + i * 0.09, kick, "snap"])
		keys.append([0.16 + i * 0.09, hold, "line"])
	keys.append([0.72, hold, "line"])
	keys.append([0.92, {}, "in"])
	attack = [Move.new("Rivet Burst", "Four red-hot rivets in a tight burst; the pressure drops off if you spray.").time(0.92, 0.84).with({"reach": 20.0, "walk": 0.7, "icon": "RIVET", "anim": Clip.make(0.92, keys)}) \
		.every(0.08, 0.09, 4, func(c: Cast, i: int) -> void:
			c.shoot({"dmg": 2.0, "knock": 1.4, "speed": 58.0, "radius": 0.24, "life": 0.9, "spread": 0.3 + i * 0.35, "color": HOT, "scale": 0.7, "from": c.f.muzzle(1.1, 0.2)})
			c.fx().burst(c.f.muzzle(1.15, 0.2), {"count": 4, "dir": c.aim(), "spread": 20.0, "speed": 5.0, "color": HOT * 2.0, "size": 0.18, "life": 0.09, "gravity": 0.0})
			c.sound("metal_hit", -4.0))]
	special = Move.new("Limpet Charge", "Lobs a charge that clings to walls and floors, then goes off.").time(0.55, 0.4).with(
		{"cooldown": 6.0, "reach": 14.0, "reach_min": 3.0, "icon": "LIMP", "anim": Clip.make(0.55, [[0.0, {}], [0.14, {"chest": [-14, 44], "spine": [-6, 10], "arm_l": [-44, 60], "fore_l": 70, "arm_r": [70, 10]}],
			[0.24, {"chest": [20, -36], "spine": 12, "arm_l": [116, 4], "fore_l": 0, "arm_r": [10, 30]}], [0.44, {"chest": [16, -28], "arm_l": [84, 10], "fore_l": 14}], [0.55, {}, "in"]])}) \
		.at(0.2, func(c: Cast) -> void:
			c.shoot({"look": "sticky_flask", "scale": 1.4, "speed": 21.0, "up": 4.0, "gravity": 17.0, "radius": 0.45, "life": 1.5, "stick": true, "spin": 500.0, "color": SEA.darkened(0.6), "from": c.f.muzzle(0.7, -0.35), "dmg": 2.0, "knock": 1.0,
				"blast": {"radius": 3.4, "dmg": 13.0, "knock": 16.0, "lift": 0.55}})
			c.sound("whoosh"))
	trick = Move.new("Air Pocket", "Curls up in a bubble that soaks up hits, then pops and shoves everyone off.").time(1.0, 0.86).with(
		{"cooldown": 8.0, "reach": 3.4, "walk": 0.6, "hover": true, "tough": true, "icon": "AIR", "anim": Clip.make(1.0, [[0.0, {}], [0.12, {"hips_at": [0, 0.15, 0], "hips": 20, "spine": 34, "head": 16, "arm_l": [70, 10], "arm_r": [70, 10], "fore_l": 126, "fore_r": 126, "leg_l": [96, 6], "leg_r": [86, 6], "shin_l": 116, "shin_r": 108}],
			[0.74, {"hips_at": [0, 0.24, 0], "hips": 20, "spine": 36, "head": 16, "arm_l": [70, 10], "arm_r": [70, 10], "fore_l": 126, "fore_r": 126, "leg_l": [96, 6], "leg_r": [86, 6], "shin_l": 116, "shin_r": 108}, "line"],
			[0.8, {"spine": -20, "chest": -14, "arm_l": [40, 100], "arm_r": [40, 100], "fore_l": 0, "fore_r": 0, "leg_l": [10, 34], "leg_r": [10, 34]}], [1.0, {}, "in"]], {"aims": false})}) \
		.at(0.04, func(c: Cast) -> void:
			c.hop(6.0)
			c.f.buff("bubble", 0.8, {"taken": 0.3, "tough": true})
			var m := Kit.glow(SEA, 0.25, 0.16)
			m.roughness = 0.05
			m.rim_enabled = true
			m.rim = 1.0
			var b := Kit.orb(1.35, m)
			c.f.add_child(b)
			b.position.y = 1.0
			b.scale = Vector3.ONE * 0.2
			b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			c.data.bubble = b
			c.sound("splash")) \
		.at(0.78, func(c: Cast) -> void:
			c.blast({"radius": 3.4, "dmg": 6.0, "knock": 13.5, "lift": 0.5})
			c.fx().ring(c.f.center(), 3.4, SEA, 0.35)
			c.fx().burst(c.f.center(), {"count": 46, "speed": 9.0, "color": Color(0.7, 1.0, 0.96, 0.8), "size": 0.13, "life": 0.6, "gravity": 14.0, "box": 1.2})
			c.sound("splash")) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("bubble")
			if is_instance_valid(c.data.get("bubble")):
				c.data.bubble.queue_free())
	var spin := [[0.0, {}], [0.3, {"chest": [-10, -50], "arm_r": [60, 80], "arm_l": [100, 0], "fore_r": 10, "fore_l": 40, "hips_at": [0, -0.12, 0], "leg_l": [30, 16], "leg_r": [-14, 20], "shin_l": 44, "shin_r": 30}]]
	for i in 6:
		spin.append([0.3 + (i + 1) * 0.38, {"hips": [0, 360.0 * (i + 1), 0], "chest": [0, -20], "arm_r": [80, 40], "arm_l": [80, 10], "fore_r": 4, "fore_l": 26, "hips_at": [0, -0.12, 0], "leg_l": [22, 20], "leg_r": [4, 22], "shin_l": 34, "shin_r": 30}, "line"])
	spin.append([2.76, {"hips": [0, 2160, 0], "chest": [-24, -20], "arm_r": [178, 6], "arm_l": [176, 6], "fore_r": 24, "fore_l": 24, "hips_at": [0, 0.1, 0]}])
	for t: float in [2.9, 3.2]:
		spin.append([t, {"hips": [18, 2160, 0], "spine": 24, "chest": 26, "head": -30, "arm_r": [66, 0], "arm_l": [66, 0], "fore_r": 0, "fore_l": 0, "hips_at": [0, -0.34, 0], "leg_l": [66, 14], "leg_r": [4, 16], "shin_l": 82, "shin_r": 60}, "in" if t < 3.0 else "line"])
	spin.append([3.5, {"hips": [0, 2160, 0]}, "in"])
	ult = Move.new("Haul Anchor", "Whirls the ship's anchor round and round, then brings it down.").time(3.5, 3.3).with({"reach": 5.0, "icon": "ANCHOR", "walk": 0.85, "tough": true, "turn": false, "anim": Clip.make(3.5, spin, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.get_meta("gun").visible = false
			c.f.get_meta("anchor").visible = true) \
		.every(0.42, 0.32, 7, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 3.0, "knock": 5.0, "reach": 4.2, "arc": 360.0, "key": i, "flurry": true, "stun": 0.4, "lift": 0.2, "dir": Vector3.ZERO})
			c.fx().slash(c.f, SEA, 4.2, 170.0 - i * 40, -170.0 - i * 40, 4.0, 0.34, 0.5)
			c.sound("whoosh")) \
		.at(2.9, func(c: Cast) -> void:
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.2)
			c.blast({"at": at + Vector3.UP * 0.6, "radius": 5.0, "dmg": 17.0, "knock": 24.0, "lift": 0.6, "key": "slam", "word": "CLANG!"})
			c.fx().explosion(at, 4.0, SEA.darkened(0.55))
			c.fx().burst(at, {"count": 70, "dir": Vector3.UP, "spread": 34.0, "speed": 14.0, "color": Color(0.75, 0.95, 1.0, 0.7), "add": false, "size": 0.3, "life": 0.9, "gravity": 20.0})
			c.sound("smash", 3.0)) \
		.after(func(c: Cast) -> void:
			c.f.get_meta("gun").visible = true
			c.f.get_meta("anchor").visible = false)


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("gun", body.attach("rivet_gun", "DEF-hand.R", "gun", Vector3(0, 0.02, 0)))
	var a := body.attach("anchor", "DEF-hand.R", "gun", Vector3(0, 0, 1.1), Vector3.ZERO, 1.5)
	var rope := Kit.bar(Vector3(0.05, 0.05, 1.0), Kit.glow(Color("3c4044"), 0.0))
	a.add_child(rope)
	rope.position.z = -0.45
	a.visible = false
	f.set_meta("anchor", a)
