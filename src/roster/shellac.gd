extends FighterDef
## Maestro Shellac: a gramophone in a tailcoat. Never stands still, fights on the beat.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const BRASS := Color("ffb84a")
const ROSE := Color("ff5470")


func setup() -> void:
	name = "Maestro Shellac"
	tagline = "Seventy-eight punches a minute."
	role = "Shooter"
	weight = Weight.LIGHT
	color = BRASS
	height = 1.85
	speed = 9.3
	stance = {
		"hips": Vector3(0, 14, 5), "spine": Vector3(-4, -8, -5), "chest": Vector3(-5, -4, 0), "head": Vector3(4, 0, 6),
		"arm_l": Vector3(30, 52, 0), "arm_r": Vector3(-6, 30, 0), "fore_l": Vector3(96, 0, 0), "fore_r": Vector3(62, 0, 0),
		"leg_l": Vector3(16, 5, 14), "leg_r": Vector3(-8, 7, 22), "shin_l": Vector3(30, 0, 0), "shin_r": Vector3(6, 0, 0), "foot_l": Vector3(20, 0, 0),
		"fist_l": Vector3(0.2, 0, 0), "fist_r": Vector3(0.3, 0, 0),
	}
	gait = {"stride": 2.0, "leg": 50.0, "knee": 96.0, "lift": 0.12, "lean": 2.0, "twist": 18.0, "sway": 9.0, "arm": 34.0, "elbow": 96.0, "spread": 40.0}
	attack = [_note(0), _note(1), _note(2)]
	special = Move.new("Needle Drop", "Three beats thump out of the floor, each wider than the last: jump them or fly.").time(1.25, 1.12).with(
		{"cooldown": 6.5, "reach": 4.6, "walk": 0.55, "icon": "♫", "anim": Clip.make(1.25, [
			[0.0, {}], [0.16, {"hips_at": [0, 0.04, 0], "leg_r": [72, 6], "shin_r": 96, "arm_l": [150, 34], "arm_r": [150, 34], "fore_l": 30, "fore_r": 30, "chest": -12}],
			[0.26, {"hips_at": [0, -0.16, 0], "leg_r": [26, 8], "shin_r": 40, "leg_l": [22, 10], "shin_l": 46, "arm_l": [20, 80], "arm_r": [20, 80], "chest": 18}],
			[0.50, {"hips_at": [0, 0.04, 0], "leg_l": [72, 6], "shin_l": 96, "arm_l": [150, 34], "arm_r": [20, 90], "fore_l": 30, "fore_r": 20, "chest": [-12, 20]}],
			[0.60, {"hips_at": [0, -0.16, 0], "leg_l": [26, 8], "shin_l": 40, "leg_r": [22, 10], "shin_r": 46, "arm_l": [10, 90], "arm_r": [140, 40], "chest": [18, -20]}],
			[0.84, {"hips_at": [0, 0.14, 0], "leg_l": [60, 20], "leg_r": [60, 20], "shin_l": 110, "shin_r": 110, "arm_l": [170, 30], "arm_r": [170, 30], "chest": -18}],
			[0.95, {"hips_at": [0, -0.3, 0], "leg_l": [50, 26], "leg_r": [50, 26], "shin_l": 86, "shin_r": 86, "arm_l": [10, 96], "arm_r": [10, 96], "fore_l": 6, "fore_r": 6, "chest": 24, "head": -14}],
			[1.12, {"hips_at": [0, -0.28, 0], "leg_l": [50, 26], "leg_r": [50, 26], "shin_l": 86, "shin_r": 86, "arm_l": [10, 96], "arm_r": [10, 96], "fore_l": 6, "fore_r": 6, "chest": 22, "head": -14}], [1.25, {}, "in"]])}) \
		.every(0.26, 0.345, 3, func(c: Cast, i: int) -> void:
			var r := 2.6 + i * 1.5
			Kit.quake(c, c.f.global_position, 0.0, r, {"dmg": [4.0, 4.0, 8.0][i], "knock": [5.0, 5.0, 16.0][i], "lift": 0.6, "stun": 0.4, "key": i, "flurry": i < 2})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.12, r, ROSE if i == 2 else BRASS, 0.34)
			c.fx().dust(c.f.global_position, 8)
			c.fx().light(c.f.center(), BRASS, 5.0, 7.0, 0.2)
			c.sound("slam", 0.0, 1.0 - i * 0.12))
	trick = Move.new("Record Skate", "Hops on a spinning record and carves straight through people.").time(0.62, 0.5).with(
		{"cooldown": 6.5, "reach": 8.0, "turn": false, "icon": "SKATE", "anim": Clip.make(0.62, [
			[0.0, {}], [0.08, {"hips_at": [0, 0.1, 0], "hips": [0, 70, 0], "chest": [0, -20], "head": [0, -46], "leg_l": [10, 26], "leg_r": [10, 26], "shin_l": 40, "shin_r": 40, "arm_l": [20, 84], "arm_r": [20, 84], "fore_l": 20, "fore_r": 20}],
			[0.5, {"hips_at": [0, 0.0, 0], "hips": [0, 80, 12], "chest": [0, -20], "head": [0, -54], "leg_l": [16, 32], "leg_r": [26, 24], "shin_l": 34, "shin_r": 62, "arm_l": [10, 104], "arm_r": [20, 70], "fore_l": 10, "fore_r": 30}, "line"], [0.62, {}, "in"]], {"aims": false})}) \
		.at(0.06, func(c: Cast) -> void:
			var disc := Kit.model("vinyl")
			c.f.add_child(disc)
			disc.scale = Vector3.ONE * 1.6
			disc.position.y = 0.07
			c.data.disc = disc
			var to := c.f.intent.move if c.f.intent.move.length() > 0.3 else c.flat()
			c.dash(to.normalized() * 15.0, 0.46)
			c.sound("dash")) \
		.during(0.06, 0.52, func(c: Cast, dt: float) -> void:
			if is_instance_valid(c.data.get("disc")):
				c.data.disc.rotate_y(dt * 26.0)
			c.melee({"dmg": 8.0, "knock": 11.5, "reach": 1.5, "arc": 360.0, "lift": 0.55})) \
		.every(0.08, 0.07, 6, func(c: Cast, _i: int) -> void: c.fx().sparks(c.f.global_position + Vector3.UP * 0.1, Vector3.UP - c.flat(), BRASS, 5, 6.0)) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("disc")):
				c.data.disc.queue_free())
	ult = Move.new("Encore", "Drops a dance floor of a record: every beat throws whoever has both feet on it.").time(0.9, 0.7).with(
		{"reach": 7.0, "icon": "ENCORE", "walk": 0.0, "tough": true, "anim": Clip.make(0.9, [
			[0.0, {}], [0.2, {"chest": [-10, -50], "arm_r": [30, 110], "arm_l": [100, 0], "fore_r": 20, "fore_l": 90, "leg_l": [40, 6], "shin_l": 70}],
			[0.36, {"chest": [20, 50], "arm_r": [100, -10], "arm_l": [-20, 60], "fore_r": 0, "hips_at": [0, -0.2, 0], "leg_l": [44, 8], "shin_l": 60, "leg_r": [-26, 10], "shin_r": 30}],
			[0.7, {"chest": [14, 40], "arm_r": [100, -10], "arm_l": [-20, 60], "fore_r": 0, "hips_at": [0, -0.18, 0], "leg_l": [44, 8], "shin_l": 60, "leg_r": [-26, 10], "shin_r": 30}], [0.9, {}]])}) \
		.at(0.34, func(c: Cast) -> void:
			var at := Kit.aim_floor(c, 9.0)
			c.sound("drink_appears")
			var t := c.thing({"at": at, "life": 5.0, "look": "vinyl", "scale": 0.5, "tick": _floor_tick, "end": func(x: Thing) -> void: c.fx().smoke(x.global_position, 2.0)})
			t.create_tween().tween_property(t.look, "scale", Vector3(17.5, 7.0, 17.5), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


func _floor_tick(t: Thing, dt: float) -> void:
	t.look.rotate_y(dt * 2.4)
	t.look.position.y = 0.05
	var beat := int((t.age - 0.2) / 0.78)
	if t.age > 0.9 and beat != t.mem.get("beat", 0) and beat <= 6:
		t.mem.beat = beat
		var last := beat >= 6
		var c := t.cast
		Kit.quake(c, t.global_position, 0.0, 6.0, {"dmg": 14.0 if last else 5.0, "knock": 23.0 if last else 10.5, "lift": 0.95 if not last else 0.7, "key": "beat%d" % beat, "flurry": not last, "melee": false})
		c.fx().ring(t.global_position + Vector3.UP * 0.2, 6.3, ROSE if beat % 2 == 0 else BRASS, 0.4)
		c.fx().burst(t.global_position + Vector3.UP * 0.2, {"count": 24, "dir": Vector3.UP, "spread": 12.0, "speed": 9.0, "color": BRASS * 2.0, "size": 0.12, "life": 0.6, "gravity": 12.0, "box": 5.0})
		Sfx.at("slam", t.global_position, 3.0)


func _note(i: int) -> Move:
	var s := -1.0 if i == 1 else 1.0
	var a := "arm_r" if i != 1 else "arm_l"
	var b := "arm_l" if i != 1 else "arm_r"
	var secs := 0.34 if i < 2 else 0.5
	return Move.new("Brass Notes", "Conducts bouncing notes at people; the third beat sends two.").time(secs, secs * 0.85).with({"reach": 15.0, "walk": 0.85, "icon": "♪", "anim": Clip.make(secs, [
		[0.0, {}], [0.06, {"chest": [-6, -24 * s], "head": [0, 14 * s, 8 * s], a: [150, 40], a.replace("arm", "fore"): 60, b: [30, 60]}],
		[0.13, {"chest": [10, 26 * s], "head": [2, -20 * s, -8 * s], a: [86, 6], a.replace("arm", "fore"): 4, b: [-24, 66], b.replace("arm", "fore"): 40}],
		[secs * 0.8, {"chest": [6, 20 * s], "head": [2, -16 * s, -8 * s], a: [82, 12], a.replace("arm", "fore"): 12, b: [-20, 64]}], [secs, {}, "in"]])}) \
		.at(0.11, func(c: Cast) -> void:
			for k: int in ([0] if i < 2 else [-1, 1]):
				c.shoot({"dmg": 3.4 if i < 2 else 2.7, "knock": 2.0, "speed": 27.0, "radius": 0.4, "life": 1.5, "bounces": 3, "bounce": 0.95, "look": "orb", "scale": 0.3, "on_tick": func(n: Shot, _dt: float) -> void: Kit.note(n, BRASS if i != 1 else ROSE), "color": BRASS if i != 1 else ROSE, "from": c.f.muzzle(0.7, 0.2 * s + k * 0.3)})
			c.fx().ring(c.f.muzzle(0.8, 0.2 * s), 0.6, BRASS, 0.16, c.aim())
			c.sound("bell", -3.0, 1.0 + i * 0.19))


func tick(f: Fighter, _dt: float) -> void:
	if f.cast == null and f.velocity.length() < 1.0:
		var b := sin(f.arena.clock * 8.0) ## Bobs to a song only he hears.
		f.body.turner.position.y = absf(b) * 0.04
