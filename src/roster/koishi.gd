extends "res://src/roster/parts/guest.gd"
## Touhou 11: the satori who closed her third eye. Nobody notices her until the phone rings.

const Ring := preload("res://src/roster/parts/danmaku_ring.gd")
const Look := preload("res://src/roster/parts/koishi_look.gd")
const ROSE := Color("ff5fa8")
## Each ring of her ultimate: a blue one, then a red one, turning the other way. When, and how much of the ring blooms (degrees).
const ROSES := [[0.7, 60.0], [1.25, 60.0], [1.8, 75.0], [2.35, 75.0], [2.9, 95.0], [3.45, 95.0], [4.0, 120.0]]
const HEARTS := 16 ## In one ring.


func setup() -> void:
	guest("KOISHI KOMEIJI", "You didn't notice her. Nobody does.", "Trickster", Weight.LIGHT, Color("7be08a"), 1.62, 0.38)
	gait = {"kind": "skip", "stride": 6.6, "lift": 0.17, "lean": 3.0, "twist": 9.0, "sway": 4.5, "arm": 34.0, "elbow": 26.0, "spread": 30.0}
	attack = [_prick(0), _twirl(), _prick(1), _prick(2), _surprise()]
	special = Arts.hear(_release(), "power", 0.0, -3.0)
	trick = Arts.hear(Arts.boost("Subconscious", "Closes her eye: nobody can see her for seven seconds. Attacking shows her for a moment, then she is gone again. A blow out of hiding hits 25% harder.", "HIDE", 18.0, 7.0, {"unseen": true, "vanish": true, "shy": true, "peek": 0.5, "speed": 1.25, "ambush": 1.25}), "vanish")
	power = Arts.hear(Arts.shots("Rorschach in Danmaku", "Two halves of an ink blot fold together on somebody.", "BLOT", 6.0, {}, 0), "power", 0.12) \
		.every(0.17, 0.09, 4, func(c: Cast, i: int) -> void:
			var from := c.f.muzzle(0.6, 0.0)
			var to := c.arena.aim_point(c.f) - from
			var way := to.normalized()
			var far := from.distance_to(c.target.center()) if is_instance_valid(c.target) and c.target.alive() else to.length()
			var meet := clampf(far, 4.0, 20.0) / 17.5 # Seconds until the halves fold together.
			for side: float in [-1.0, 1.0]: # Mirror images: they swing out and meet again.
				var turn := deg_to_rad(52.0 - i * 9.0) * side
				c.shoot({"look": "orb", "color": color if i % 2 else ROSE, "scale": 1.1, "from": from, "dir": way.rotated(Vector3.UP, turn), "speed": 20.0, "life": meet * 1.3, "dmg": 2.6, "knock": 3.0,
					"on_tick": func(s: Shot, dt: float) -> void: s.velocity = s.velocity.rotated(Vector3.UP, -turn * dt * 2.0 / meet)})
			c.sound("danmaku", -5.0))
	gadget = Arts.behind("I'm Behind You Now", "The phone rings three times. Then she is behind you.", "PHONE", 11.0, 16.0, 1.9, {"dmg": 15.0, "knock": 14.0, "radius": 2.6, "word": "BEHIND YOU", "sound": "sfx/koishi/knife"}, 3, "ring") \
		.at(1.75, func(c: Cast) -> void: c.voice("behind"))
	ult = Arts.tune(Arts.ult(_subterranean_rose()), "ult_koishi", 5.2)


# --- The knife -------------------------------------------------------------------------------------------------------

const PULLED := {"spine": [4, -10], "chest": [0, -34], "head": [-2, 34], "arm_r": [-52, 16], "fore_r": 128, "hand_r": [0, 0, 0], "arm_l": [58, 6], "fore_l": 46, "fist_l": 0.2}
const THRUST := {"spine": [20, 14], "chest": [13, 40], "head": [-24, -44], "arm_r": [94, -8], "fore_r": 2, "hand_r": [0, 0, 0], "arm_l": [-34, 22], "fore_l": 60, "fist_l": 0.3}
const LOW := {"spine": [16, -14], "chest": [10, -30], "head": [-18, 34], "arm_r": [-40, 26], "fore_r": 70, "arm_l": [44, 20], "fore_l": 70, "fist_l": 0.2}
const UP := {"spine": [14, 14], "chest": [2, 38], "head": [-14, -42], "arm_r": [104, -12], "fore_r": 4, "arm_l": [-26, 26], "fore_l": 50, "fist_l": 0.3}
const DRIVE := {"spine": [20, 6], "chest": [12, 10], "head": [-28, -12], "arm_r": [96, -14], "fore_r": 6, "arm_l": [94, -26], "fore_l": 24, "hips": [8, 0, 0], "hips_at": [0, -0.2, 0.22], "leg_l": [66, 5, 0], "shin_l": 74, "foot_l": -4, "leg_r": [-42, 8, 12], "shin_r": 12, "foot_r": 32}


const IDLY := "Stab stab. A twirl. Stab stab, stab stab. Then nothing at all, and then the knife. She isn't thinking about any of it."
const HIDDEN := {"spine": [-4, 0, 0], "chest": [-6, 0, 0], "head": [2, 0, 24], "arm_r": [-34, 6], "fore_r": 60, "arm_l": [-34, 6], "fore_l": 60, "fist_l": 0.3}


## In and out twice before anybody has noticed the first one.
func _prick(i: int) -> Move:
	var tilt: float = [10.0, -14.0, 18.0][i]
	var a := PULLED.merged({"head": [-2, 34, tilt]}, true)
	var b := THRUST.merged({"head": [-14, -40, tilt]}, true)
	var c2 := UP.merged({"head": [-10, -38, -tilt]}, true)
	var clip := Clip.make(0.42, [[0.0, {}], [0.045, a], [0.08, b, "in"], [0.12, b, "line"], [0.16, LOW], [0.2, c2, "in"], [0.28, c2], [0.42, {}]])
	return blow("Unconscious Knife", IDLY, "KNIFE", 0.42, [0.28, 0.24, 0.4][i], 2.2, clip, {"lunge": 3.2}) \
		.every(0.07, 0.12, 2, func(c: Cast, k: int) -> void:
			c.melee({"dmg": 2.2, "knock": 1.5, "lift": 0.3, "reach": 2.4, "arc": 80.0, "key": "p%d" % k, "sound": "sfx/koishi/prick"})
			_streak(c, 0.16 * k - 0.04, 2.3, 0.045)
			c.sound("whoosh", -8.0, 1.6 + 0.15 * k))


## Turns on one foot with her arms out, because it is a nice day. One of the arms has a knife in it.
func _twirl() -> Move:
	var out := {"hips": [0, 0, 4], "spine": [0, 0, 4], "chest": [-6, 0, 0], "head": [-8, 0, -16], "arm_r": [30, 86], "fore_r": 4, "arm_l": [30, 86], "fore_l": 10, "fist_l": 0, "leg_l": [-6, 6], "shin_l": 8, "foot_l": 34, "leg_r": [46, 8], "shin_r": 100, "foot_r": 24, "hips_at": [0, 0.05, 0]}
	return pirouette(blow("Unconscious Knife", IDLY, "KNIFE", 0.54, 0.38, 2.2, Clip.make(0.54, [[0.0, {}], [0.09, out], [0.36, out, "line"], [0.54, {}]], {"aims": false})), 0.04, 0.38) \
		.at(0.17, func(c: Cast) -> void:
			c.melee({"dmg": 5.0, "knock": 4.0, "lift": 0.4, "reach": 2.5, "arc": 360.0, "sound": "sfx/koishi/knife"})
			c.fx().slash(c.f, color, 2.4, -150.0, 30.0, 2.0)
			c.fx().slash(c.f, ROSE, 2.4, 30.0, 210.0, 2.0)
			c.fx().burst(c.f.center(), {"count": 7, "speed": 4.0, "color": ROSE, "add": false, "size": 0.1, "life": 0.7, "gravity": 2.0})
			c.sound("twirl", -2.0))


## Hands behind her back, head on one side, humming. Then all of her is behind the knife.
func _surprise() -> Move:
	return blow("Unconscious Knife", IDLY, "KNIFE", 0.78, 0.56, 2.3, Clip.make(0.78, [[0.0, {}], [0.09, HIDDEN], [0.27, HIDDEN, "line"], [0.32, DRIVE, "in"], [0.56, DRIVE], [0.78, {}]]), {"lunge": 0.0}) \
		.at(0.24, func(c: Cast) -> void:
			if c.mine():
				c.lunge(3.6, 0.09)) \
		.at(0.31, func(c: Cast) -> void:
			c.melee({"dmg": 8.6, "knock": 13.0, "lift": 0.4, "reach": 2.7, "sound": "sfx/koishi/knife"})
			_streak(c, 0.0, 2.9, 0.08)
			c.f.body.squash(0.12)
			c.sound("whoosh", 0.0, 1.1))


## The mark a stab leaves in the air: a thin straight spike from her hand on.
static func _streak(c: Cast, rise: float, far: float, wide: float) -> void:
	var way := (c.aim() + Vector3.UP * rise).normalized()
	var spike := CylinderMesh.new()
	spike.bottom_radius = wide
	spike.top_radius = 0.0
	spike.height = far - 0.8
	spike.radial_segments = 6
	spike.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.75, 1.0, 0.85, 0.75)
	var n := Kit.shape(spike, m)
	c.fx().add_child(n)
	n.global_position = c.f.global_position + Vector3.UP * c.f.def.height * 0.72 * c.f.size() + way * (0.8 + (far - 0.8) * 0.5) * c.f.size()
	n.quaternion = Quaternion(Vector3.UP, way)
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "scale", Vector3(0.1, 1.15, 0.1), 0.13)
	t.tween_property(m, "albedo_color:a", 0.0, 0.13)
	t.chain().tween_callback(n.queue_free)


# --- Danmaku ---------------------------------------------------------------------------------------------------------

## A ball of light that swells on her chest just before a ring leaves.
static func _charge(c: Cast, col: Color, big: float) -> void:
	var m := Kit.glow(col, 2.2, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var n := Kit.orb(big, m)
	c.f.add_child(n)
	n.position.y = c.f.def.height * 0.62
	n.scale = Vector3.ONE * 0.2
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE, 0.13).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, 0.12)
	t.tween_callback(n.queue_free)
	c.fx().light(c.f.center(), col, 6.0, 7.0, 0.25)


## Instinct "Release of the Id": ring after ring of hearts opens out of her like a flower.
func _release() -> Move:
	var clip := Clip.make(1.55, [[0.0, {}], [0.16, {"spine": 14, "chest": 10, "head": 14, "arm_l": [58, -22], "arm_r": [58, -22], "fore_l": 116, "fore_r": 116}],
		[0.28, {"spine": -8, "chest": -12, "head": -10, "arm_l": [36, 84], "arm_r": [36, 84], "fore_l": 14, "fore_r": 14, "fist_l": 0.0, "hand_l": [-20, 0, 0]}, "over"],
		[1.15, {"spine": -8, "chest": -10, "head": [-8, 0, 8], "arm_l": [30, 96], "arm_r": [30, 96], "fore_l": 20, "fore_r": 20, "fist_l": 0.0, "hand_l": [-20, 0, 0]}, "line"], [1.55, {}]], {"aims": false})
	return Move.new("Release of the Id", "Rings of hearts burst out of her on every side.").time(1.55, 1.2).with({"cooldown": 6.5, "reach": 9.0, "icon": "HEART", "walk": 0.45, "anim": clip}) \
		.every(0.24, 0.19, 5, func(c: Cast, i: int) -> void:
			var from := c.f.center()
			var to := c.arena.aim_point(c.f) - from
			if is_instance_valid(c.target) and c.target.alive():
				to = c.target.center() - from
			var ahead := Vector3(to.x, 0, to.z)
			var slope := clampf(to.y / maxf(ahead.length(), 1.5), -0.5, 0.5)
			ahead = ahead.normalized() if ahead.length() > 0.1 else c.flat()
			var last := i == 4
			var swirl := 1.5 if i % 2 else -1.5
			var aside := swirl * exp(-(clampf(Vector2(to.x, to.z).length(), 1.0, 12.0) - 0.5) / 2.2) # So one heart gets to them in spite of the swirl.
			_charge(c, Color("ff7ac0"), 0.75)
			Ring.launch(c, "id%d" % i, from, {"count": HEARTS, "look": "heart", "color": Color("9a45b8"), "speed": 17.0, "slow": 7.5, "life": 1.7, "size": 0.44,
				"turn": atan2(-ahead.x, -ahead.z) + aside + [0.0, 0.3, 0.15, -0.15, 0.0][i] * TAU / HEARTS, "swirl": swirl, "ahead": ahead, "slope": slope,
				"hit": {"dmg": 5.0 if last else 3.0, "knock": 11.0 if last else 2.0, "lift": 0.4, "stun": 0.22, "sound": "sfx/koishi/hit"}})
			c.sound("danmaku", -6.0, 1.0 + 0.05 * i))


## "Subterranean Rose": she stands in a red circle, and blue and red rings of bullets leave her in turn. Part of each ring
## blooms into roses that sweep round it: the small bullets sting, the roses throw.
func _subterranean_rose() -> Move:
	var over: float = ROSES[-1][0] + 0.7
	var open := {"spine": -6, "chest": -8, "head": -6, "arm_l": [16, 82], "arm_r": [16, 82], "fore_l": 12, "fore_r": 12, "fist_l": 0.0, "hand_l": [-16, 0, 0],
		"leg_l": [8, 4, 0], "shin_l": 18, "foot_l": 38, "leg_r": [26, 3, 0], "shin_r": 62, "foot_r": 34, "hips_at": [0, 0.3, 0]}
	var high := open.duplicate()
	high.merge({"hips_at": [0, 0.4, 0], "arm_l": [16, 92], "arm_r": [16, 92], "head": [-10, 0, 7]}, true)
	var keys := [[0.0, {}], [0.3, {"spine": 16, "chest": 12, "head": 18, "arm_l": [60, -24], "arm_r": [60, -24], "fore_l": 118, "fore_r": 118, "leg_l": [14, 4, 0], "leg_r": [10, 4, 0], "shin_l": 26, "shin_r": 26, "hips_at": [0, -0.06, 0]}], [0.62, open, "over"]]
	var t := 1.4
	while t < over - 0.5: # Sways up and down as she floats.
		keys.append([t, high if keys.size() % 2 else open, "line"])
		t += 0.8
	keys.append([over - 0.3, open, "line"])
	keys.append([over, {}])
	var m := Move.new("Subterranean Rose", "Blue and red rings of bullets grow out of her, and roses bloom on them and sweep round. Jump them, or slip between.") \
		.time(over, over).with({"reach": 13.0, "icon": "ROSE", "walk": 0.0, "hover": true, "anim": Clip.make(over, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("spell_card", -2.0)
			var at := Kit.floor_at(c.arena, c.f.global_position)
			c.data.at = at + Vector3.UP * 1.0
			var look := Ring.circle(3.6, Color("ff2a3c"))
			look.scale = Vector3.ONE * 0.01
			c.thing({"at": at + Vector3.UP * 0.07, "look": look, "life": over + 0.3, "tick": func(th: Thing, dt: float) -> void:
				if c.done:
					th.life = minf(th.life, 0.25)
				look.rotation.y += dt * 0.7
				var s := minf(th.age / 0.45, 1.0) * clampf(th.life / 0.25, 0.01, 1.0)
				look.scale = Vector3.ONE * maxf(1.0 - pow(1.0 - s, 3.0), 0.01)}))
	for i in ROSES.size():
		m.at(ROSES[i][0] - 0.12, func(c: Cast) -> void: _charge(c, Color("3a5bff") if i % 2 == 0 else Color("ff3040"), 1.0))
		m.at(ROSES[i][0], func(c: Cast) -> void: _rose_ring(c, i))
	return m


func _rose_ring(c: Cast, i: int) -> void:
	var blue := i % 2 == 0
	var last := i >= ROSES.size() - 2
	var arc := deg_to_rad(ROSES[i][1])
	var sweep := -2.3 if blue else 2.3
	var fields := {"count": 40, "look": "dot", "color": Color("0a1cff") if blue else Color("d4061a"), "speed": 7.4, "life": 2.9, "size": 0.27, "hug": true,
		"hit": {"dmg": 3.5, "knock": 3.0, "stun": 0.2, "lift": 0.2, "sound": "sfx/koishi/hit"},
		"rose_color": Color("0a2ee0") if blue else Color("f07800"), "arc": arc, "sweep": sweep, "rose_size": 0.72,
		"rose_hit": {"dmg": 15.0, "knock": 22.0 if last else 14.0, "lift": 0.45, "stun": 0.4, "word": "ROSE", "sound": "sfx/koishi/petals"}}
	if not c.data.has("ground"): # They all leave from the same spot.
		c.data.ground = Ring.survey(c.arena, c.data.at, fields.count, 0.0, 7.4 * 2.9 + 1.0)
	fields.ground = c.data.ground
	# The roses come round to whoever she looks at just as the ring gets there, more or less.
	var to: Vector3 = c.flat() * 8.0
	if is_instance_valid(c.target) and c.target.alive():
		to = c.target.global_position - c.data.at
	var lead := Ring.when(fields, Vector2(to.x, to.z).length())
	fields.start = atan2(-to.x, -to.z) - sweep * lead + signf(sweep) * arc * c.rng.randf_range(0.1, 1.0)
	Ring.launch(c, "rose%d" % i, c.data.at, fields)
	c.sound("rose", -4.0, 1.0 if blue else 1.12)
	c.sound("danmaku", -5.0)
	c.fx().burst(c.data.at, {"count": 14, "dir": Vector3.UP, "spread": 80.0, "speed": 5.0, "color": fields.rose_color, "size": 0.09, "life": 0.9, "gravity": 3.0})


## An attack, and everybody sees her again.
func came_out(f: Fighter, _id: String) -> void:
	var fx := f.arena.fx
	fx.burst(f.center(), {"count": 16, "speed": 5.0, "color": ROSE, "add": false, "size": 0.12, "life": 0.5, "gravity": 0.0})
	fx.ring(f.center(), 1.6, color, 0.25)
	Sfx.at("sfx/koishi/aocf_bloom", f.center(), -6.0, 1.3)


func dress(f: Fighter, body: Body) -> void:
	Look.on(f, body)
	body.attach("knife", "DEF-hand.R", "blade", Vector3.ZERO, Vector3(0, -72, 0)) # Pointing out along her arm, ready to stab.
	for look: String in ["heart", "dot", "rose"]: # Made now, so the first ring doesn't have to wait for them.
		Ring._mesh(look)
