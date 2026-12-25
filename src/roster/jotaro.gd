extends FighterDef
## Jotaro stands with his hands in his pockets. Star Platinum does the work beside him.

const PURPLE := Color("a66bff")


func setup() -> void:
	name = "Jotaro Kujo"
	tagline = "Good grief."
	role = "Brawler"
	color = PURPLE
	height = 1.95
	speed = 8.2
	stance = {
		"spine": Vector3(-3, 0, 0), "chest": Vector3(-3, 10, 0), "head": Vector3(6, -10, 4),
		"arm_l": Vector3(-14, 20, 0), "arm_r": Vector3(-14, 20, 0), "fore_l": Vector3(42, 0, 0), "fore_r": Vector3(42, 0, 0),
		"leg_l": Vector3(8, 7, 10), "leg_r": Vector3(-6, 9, 16), "shin_l": Vector3(8, 0, 0), "shin_r": Vector3(10, 0, 0),
	}
	gait = {"arm": 0.0, "lean": 7.0, "leg": 40.0}
	var point := Clip.make(0.42, [[0.0, {"arm_r": [30, 20], "fore_r": 60}], [0.08, {"arm_r": [92, 4], "fore_r": 6, "chest": [4, 24], "head": [2, -20]}],
		[0.3, {"arm_r": [92, 4], "fore_r": 6, "chest": [4, 24], "head": [2, -20]}], [0.42, {}, "in"]])
	attack = [_punch("Ora", 5.0, 3.0, 0), _punch("Ora ora", 5.0, 3.0, 1), _punch("ORA!", 9.0, 13.0, 2)]
	special = Move.new("Ora Rush", "Star Platinum throws a wall of punches, and the last one launches.").time(1.25, 1.1).with(
		{"cooldown": 6.5, "reach": 3.4, "walk": 0.45, "tough": true, "icon": "ORA", "lunge": 3.0, "anim": Clip.make(1.25, [
			[0.0, {}], [0.1, {"chest": [8, 20], "arm_r": [70, 12], "fore_r": 40, "head": [4, -16]}], [1.0, {"chest": [8, 20], "arm_r": [70, 12], "fore_r": 40, "head": [4, -16]}],
			[1.08, {"chest": [16, -26], "arm_r": [100, 0], "fore_r": 0}], [1.25, {}, "in"]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("special")
			_stand(c, "rush", 1.2)) \
		.every(0.14, 0.075, 11, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 0.8, "knock": 0.6, "reach": 3.4, "arc": 80.0, "stun": 0.22, "flurry": true, "key": i})
			c.fx().sparks(c.f.muzzle(2.2, c.rng.randf_range(-0.6, 0.6)) + Vector3.UP * c.rng.randf_range(-0.5, 0.4), c.aim(), PURPLE, 4, 7.0)
			c.sound("whoosh", -8.0, 1.3)) \
		.at(1.08, func(c: Cast) -> void:
			c.melee({"dmg": 7.0, "knock": 19.0, "reach": 3.8, "arc": 90.0, "key": "end", "word": "ORA!"})
			c.fx().slash(c.f, PURPLE, 3.2))
	trick = Move.new("Star Finger", "A finger shoots out twelve metres and pulls whoever it hits closer.").time(0.42, 0.3).with(
		{"cooldown": 6.0, "reach": 12.0, "icon": "☛", "anim": point}) \
		.at(0.1, func(c: Cast) -> void:
			_stand(c, "point", 0.3)
			var from := c.f.muzzle(0.9, 0.5)
			var to := c.arena.aim_point(c.f)
			c.line({"from": from, "dir_line": to - from, "length": 12.0, "width": 0.45, "dmg": 7.0, "knock": 9.0, "lift": 0.35, "stun": 0.4,
				"dir": c.f.global_position - to})
			c.fx().beam(from, c.data.line_end, PURPLE, 0.09, 0.22)
			c.sound("whoosh"))
	ult = Move.new("ZA WARUDO", "Time stops for everyone else for 2.5 seconds. Every hit lands when it starts again.").time(0.5, 0.4).with(
		{"reach": 14.0, "icon": "WORLD", "walk": 0.0, "tough": true, "anim": Clip.make(0.5, [[0.0, {}], [0.1, {"arm_l": [70, 80], "arm_r": [70, 80], "fore_l": 90, "fore_r": 90, "chest": 14, "hips_at": [0, -0.12, 0]}],
			[0.24, {"arm_l": [0, 110], "arm_r": [0, 110], "fore_l": 10, "fore_r": 10, "chest": -20, "head": -16}], [0.42, {"arm_l": [0, 110], "arm_r": [0, 110], "fore_l": 10, "fore_r": 10, "chest": -20, "head": -16}], [0.5, {}]])}) \
		.at(0.24, func(c: Cast) -> void:
			c.sound("time_stop")
			c.fx().ring(c.f.global_position + Vector3.UP, 40.0, PURPLE, 0.7)
			c.f.mem.stop = 2.5
			c.f.mem.stored = {}
			for v in c.arena.enemies(c.f):
				v.stop_cast()
				v.buff("time", 2.5, {"frozen": true, "color": PURPLE}))


func _punch(label: String, dmg: float, knock: float, i: int) -> Move:
	var side := -1.0 if i == 1 else 1.0
	var k := Clip.make(0.34 if i < 2 else 0.5, [
		[0.0, {}], [0.07, {"chest": [2, -14 * side], "head": [4, 6 * side]}], [0.13, {"chest": [8, 20 * side], "head": [2, -14 * side], "spine": 6}], [0.34 if i < 2 else 0.5, {}, "in"]])
	return Move.new(label, "Star Platinum punches: three hits, the last one launches.").time(0.34 if i < 2 else 0.5, 0.27 if i < 2 else 0.42).with(
		{"reach": 3.0, "lunge": 3.4, "icon": "✊", "anim": k}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, ["left", "right", "smash"][i], 0.34 if i < 2 else 0.5)) \
		.at(0.1 if i < 2 else 0.16, func(c: Cast) -> void:
			c.melee({"dmg": dmg, "knock": knock, "reach": 3.1, "arc": 105.0, "lift": 0.3 if i < 2 else 0.42})
			c.fx().slash(c.f, PURPLE, 2.6 if i < 2 else 3.2, -60.0 * side, 60.0 * side, 10.0 * side)
			c.sound("whoosh", -3.0))


func dress(f: Fighter, body: Body) -> void:
	var d := FighterDef.new()
	d.id = "jotaro_star_platinum"
	d.height = 2.1
	var s := Body.new()
	body.add_child(s)
	s.setup(d)
	s.position = Vector3(0.55, 0.2, -0.75)
	s.visible = false
	for m in s.materials:
		m.emission_enabled = true
		m.emission = PURPLE
		m.emission_energy_multiplier = 0.25
	f.set_meta("stand", s)


static var _POSES := {
	"left": Clip.make(0.34, [[0.0, {"arm_l": [40, 30], "fore_l": 110}], [0.07, {"chest": [10, 34], "arm_l": [30, 40], "fore_l": 125, "arm_r": [70, 10], "fore_r": 60}],
		[0.12, {"chest": [18, -38], "arm_l": [96, 0], "fore_l": 0, "arm_r": [10, 30], "fore_r": 110}], [0.34, {"chest": [10, -26], "arm_l": [86, 6], "fore_l": 20}]]),
	"smash": Clip.make(0.5, [[0.0, {}], [0.11, {"chest": [-16, -44], "spine": -10, "arm_r": [-30, 50], "fore_r": 120, "arm_l": [80, 10], "fore_l": 30}],
		[0.17, {"chest": [26, 46], "spine": 18, "arm_r": [108, 0], "fore_r": 0, "arm_l": [-20, 40], "fore_l": 100}, "in"], [0.5, {"chest": [20, 36], "arm_r": [96, 4], "fore_r": 12}]]),
	"rush": Clip.make(1.2, _rush_keys()),
	"point": Clip.make(0.3, [[0.0, {}], [0.06, {"chest": [10, 30], "arm_r": [92, 0], "fore_r": 0}], [0.3, {"chest": [10, 30], "arm_r": [92, 0], "fore_r": 0}]]),
}


static func _rush_keys() -> Array:
	var keys := [[0.0, {}]]
	for i in 12:
		var a := "arm_l" if i % 2 == 0 else "arm_r"
		var b := "arm_r" if i % 2 == 0 else "arm_l"
		keys.append([0.1 + i * 0.075, {a: [92 + (i * 37 % 30) - 15, (i * 53 % 24)], a.replace("arm", "fore"): 0, b: [20, 40], b.replace("arm", "fore"): 125, "chest": [14, -26 if i % 2 == 0 else 26]}, "line"])
	keys.append([1.02, {"chest": [-12, -46], "arm_r": [-30, 50], "fore_r": 120}])
	keys.append([1.09, {"chest": [26, 46], "arm_r": [112, 0], "fore_r": 0, "arm_l": [-20, 40], "fore_l": 90}])
	keys.append([1.2, {"chest": [24, 40], "arm_r": [104, 0], "fore_r": 6}])
	return keys


func _stand(c: Cast, pose: String, secs: float) -> void:
	var s: Body = c.f.get_meta("stand")
	_POSES.right = _POSES.get("right", _POSES.left.mirrored())
	s.visible = true
	s.fade(0.12)
	s.play(_POSES[pose])
	c.f.mem.stand = secs + 0.12


func tick(f: Fighter, dt: float) -> void:
	var s: Body = f.get_meta("stand")
	if f.mem.get("stand", 0.0) > 0.0:
		f.mem.stand -= dt
		s.fade(clampf(1.0 - f.mem.stand * 7.0, 0.12, 1.0))
	else:
		s.visible = false
	if s.visible:
		s.animate(dt, Vector3.ZERO, "ground", f.intent.pitch)
	if f.mem.get("stop", 0.0) > 0.0:
		f.mem.stop -= dt
		if f.mem.stop <= 0.0:
			f.arena.fx.ring(f.center(), 30.0, PURPLE, 0.4)
			Sfx.at("sfx/jotaro/time_resume", f.center())
