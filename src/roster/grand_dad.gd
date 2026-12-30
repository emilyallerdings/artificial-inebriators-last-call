extends "res://src/roster/parts/guest.gd"
## 7 GRAND DAD, the bootleg cartridge: a plumber's face on a caveman, and the scream it got out of a streamer.

const Bowling := preload("res://src/roster/parts/bowling.gd")


func setup() -> void:
	guest("GRAND DAD", "7 GRAND DAD. FLEENTSTONES?!", "Brawler", Weight.HEAVY, Color("ff9a3c"), 1.8, 0.5)
	tough = 100.0
	# A caveman: hunched, arms wide of a big belly, the club low and out to the side instead of in front of his face.
	stance = {"spine": Vector3(11, 0, 0), "chest": Vector3(5, 0, 0), "head": Vector3(-13, 0, 0), "arm_l": Vector3(12, 34, 0), "arm_r": Vector3(-6, 38, 0), "fore_l": Vector3(58, 0, 0), "fore_r": Vector3(54, 0, 0), "fist_l": Vector3(0.6, 0, 0)}
	gait = {"stride": 1.9, "lean": 9.0, "sway": 6.0, "lift": 0.07, "arm": 30.0, "elbow": 46.0, "spread": 36.0}
	sounds = {"punch": "sfx/grand_dad/knock", "punch_heavy": "sfx/grand_dad/bonk", "launch": "sfx/grand_dad/zip", "dash": "sfx/grand_dad/feet", "whoosh": "", "ult_start": ""} # His song and his scream are the fanfare.
	attack = [_bowl(0), _bowl(1), _bowl(2), _bowl(3), _bowl(4), _bowl(5), _strike()]
	special = _scream()
	trick = _car()
	power = _cartridge()
	gadget = _trap()
	ult = _homer()
	for m: Move in attack + [power, gadget]: # Whoever these kill falls down on the spot.
		m.drops = true

const HAND := 60.0 ## Wrist, sideways: brings the club in line with the arm instead of across it.
const BOWLING := "Throws a bowling ball that bounces off walls, off other balls and off people. Look up to lob it. The seventh is the big one."
const GLITCH := ["glitch", 1.8, {"speed": 0.45, "damage": 0.75, "color": Color("c04aff")}]
const COPIES := 5
const COPIES_LAST := 8.0 ## Seconds.
const BOT_LOST := 2.0 ## Seconds a computer player doesn't know which one he is. It sees no copies.
const TEAL := Color("49c6c0")
const SCALE: Array[String] = ["do", "re", "mi", "fa", "so", "la", "ti"]


## One bar of a real xylophone. Not through Sfx.at, which plays everything a little too high or low: a scale has to be in tune.
func _note(c: Cast, i: int, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/grand_dad/note_" + SCALE[i])
	p.bus = &"Sfx"
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.volume_db = db
	c.arena.add_child(p)
	p.global_position = c.f.center()
	p.play()
	p.finished.connect(p.queue_free)


## Four steps in one, on tiptoe, out of the left hand (the club is in the other): right foot ahead, the left one swept behind it.
static func _delivery(secs: float, off: float, deep := 1.0) -> Clip:
	var back := {"hips_at": [0, 0.02, -0.04], "spine": [16, 0], "chest": [12, 24], "head": [-24, -18], "arm_l": [-74, 6], "fore_l": 0, "arm_r": [30, 54], "fore_r": 60, "leg_r": [34, 4], "shin_r": 58, "foot_r": 30, "leg_l": [-6, 6], "shin_l": 6, "foot_l": 40}
	var go := {"hips_at": [0, -0.26 * deep, 0.1], "spine": [32 * deep, 0], "chest": [18, -8], "head": [-40, 4], "arm_l": [34, 0], "fore_l": 0, "arm_r": [-24, 66], "fore_r": 40, "leg_r": [66, 4], "shin_r": 76, "leg_l": [-34, -20], "shin_l": 34, "foot_l": 40}
	var done := {"hips_at": [0, -0.2 * deep, 0.12], "spine": [22 * deep, 0], "chest": [6, -22], "head": [-24, 14], "arm_l": [150, -8], "fore_l": 34, "arm_r": [-30, 70], "fore_r": 40, "leg_r": [58, 4], "shin_r": 66, "leg_l": [-40, -26], "shin_l": 44, "foot_l": 46}
	return Clip.make(secs, [[0.0, {}], [off * 0.62, back], [off, go, "in"], [off + 0.09, done], [secs - 0.16, done, "line"], [secs, {}]])


## Slower than any bullet, but it comes back.
func _ball(c: Cast, size: float, o: Dictionary) -> void:
	var high := 0.13 * size
	var shot := {"made": Props.file.bind("weapons/bowling_ball", size), "color": TEAL, "trail": false, "lift": 0.0, "dir": c.level(), "tag": "ball", "wide": high + 0.2}
	shot.merge(Bowling.shot_of(c, high))
	shot.merge(o, true)
	var s := c.shoot(shot)
	Bowling.put_in(s, high, size > 3.0)
	s.sound("sfx/grand_dad/roll", -7.0)
	c.sound("sfx/grand_dad/drop", -4.0)
	c.fx().dust(c.f.global_position + c.flat() * 0.9, 3, c.flat())


func _bowl(i: int) -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "BOWL", 0.62, 0.44, 22.0, _delivery(0.62, 0.21), {"lunge": 0.0, "walk": 0.75}) \
		.at(0.21, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 2.3, {"dmg": 5.5, "knock": 1.0, "sound": "sfx/grand_dad/pin"})
			_note(c, i, -3.0)), "ball") # Up the scale, one short of the top.


## Six ordinary ones lead up to this one.
func _strike() -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "7", 0.9, 0.62, 22.0, _delivery(0.9, 0.34, 1.25), {"lunge": 0.0, "walk": 0.6}) \
		.at(0.0, func(c: Cast) -> void: c.sound("tiptoe", -7.0)) \
		.at(0.34, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 4.0, {"dmg": 9.0, "knock": 2.5, "word": "STRIKE!", "sound": "sfx/grand_dad/strike"})
			_note(c, 6, -1.0)
			c.f.body.squash(-0.14)), "ball")


## Hands on the wheel, and the feet do the driving. The song goes with it and stops with it.
func _car() -> Move:
	const SECS := 4.0
	const FAST := 21.0
	const TURNS := 3.2 ## Radians a second.
	const AGAIN := 1.5 ## Seconds until it can run over the same person once more.
	var keys := [[0.0, {}]]
	for i in int((SECS + 0.06) / 0.06):
		var a := "l" if i % 2 else "r"
		var b := "r" if i % 2 else "l"
		keys.append([0.05 + 0.06 * i, {"hips_at": [0, -0.02 - 0.03 * (i % 2), 0], "spine": [12, 0], "chest": [8, 0], "head": [-16, 0, 4 if i % 2 else -4], "arm_l": [62, -2], "arm_r": [62, -2], "fore_l": 26, "fore_r": 26, "fist_l": 1, "fist_r": 1,
			"leg_" + a: [58, 4], "shin_" + a: 52, "foot_" + a: -10, "leg_" + b: [-38, 4], "shin_" + b: 34, "foot_" + b: 34}, "line"])
	keys.append([SECS + 0.2, {}])
	return Arts.wield(Move.new("Footmobile", "Runs people over in a car with no floor for four seconds. Look where you want to go. Dodge to get out.").time(SECS + 0.2, SECS) \
		.with({"cooldown": 10.0, "reach": 13.0, "icon": "YABBA", "walk": 0.0, "turn": false, "anim": Clip.make(SECS + 0.2, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.way = c.flat()
			c.f.facing = c.f.intent.yaw
			c.voice("trick")
			var p := AudioStreamPlayer3D.new()
			p.stream = Sfx.clip("music/grand_dad_car")
			p.bus = &"Music"
			p.unit_size = 30.0
			p.max_distance = 160.0
			p.volume_db = 4.0
			c.f.add_child(p)
			p.play()
			c.data.song = p) \
		.at(0.06, func(c: Cast) -> void: c.dash(c.data.way * FAST, 0.2, false)) \
		.every(0.06, 1.2, 3, func(c: Cast, _i: int) -> void: c.sound("car", -5.0)) \
		.during(0.06, SECS + 0.06, func(c: Cast, dt: float) -> void:
			var way: Vector3 = c.data.way
			way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(c.flat(), Vector3.UP), -TURNS * dt, TURNS * dt)).normalized()
			c.data.way = way
			c.f.facing = atan2(-way.x, -way.z)
			c.dash(way * FAST, 0.1, false)
			if c.f.bot and c.f.is_on_floor(): # A computer player gets out before it drives off the edge.
				var ahead := c.f.center() + way * 3.5
				if c.arena.ray(ahead, ahead + Vector3.DOWN * 7.0).is_empty() and c.arena.ray(c.f.center(), ahead).is_empty():
					c.arena.show_dodge.rpc(c.f.seat, -way)
					return
			c.melee({"key": "run%d" % int(c.t / AGAIN), "dir": way, "dmg": 11.0, "knock": 10.0, "lift": 0.55, "reach": 2.4, "arc": 170.0, "sound": "sfx/grand_dad/run_over"})
			if int(c.t * 60.0) % 5 == 0:
				c.fx().dust(c.f.global_position - way, 3, -way)) \
		.after(func(c: Cast) -> void:
			var p: Variant = c.data.get("song")
			if is_instance_valid(p):
				var tw: Tween = p.create_tween()
				tw.tween_property(p, "volume_db", -40.0, 0.25)
				tw.tween_callback(p.queue_free)) \
		.during(0.0, SECS + 0.2, func(c: Cast, _dt: float) -> void: # Rears up as it sets off, and rattles.
			var car := c.f.get_meta("car") as Node3D
			var rear := 0.16 * smoothstep(0.0, 0.1, c.t) * (1.0 - smoothstep(0.1, 0.34, c.t))
			car.rotation = Vector3(rear, 0, 0.02 * sin(c.t * 90.0))
			car.position.y = rear * 0.95 + 0.03 * absf(sin(c.t * 50.0))), "car", "club")


## Skimmed like a flat stone, backhand, from the left: it is in his hand until it flies.
func _cartridge() -> Move:
	var back := {"spine": [8, -8], "chest": [8, -34], "head": [-10, 34], "arm_l": [40, -44], "fore_l": 78, "arm_r": [-14, 44], "fore_r": 50, "leg_l": [30, 8], "shin_l": 34, "leg_r": [-14, 12], "shin_r": 30, "hips_at": [0, -0.09, -0.05]}
	var out := {"spine": [12, 8], "chest": [6, 34], "head": [-12, -34], "arm_l": [86, 26], "fore_l": 4, "fist_l": 0.1, "arm_r": [-34, 50], "fore_r": 40, "leg_l": [44, 8], "shin_l": 46, "leg_r": [-28, 12], "shin_r": 26, "hips_at": [0, -0.12, 0.1]}
	return Arts.wield(Move.new("Bootleg Cartridge", "Throws the game itself. Whoever it hits starts to glitch, and sees five more of him that aren't there. Hit one and it is gone. A hit also makes Bargain Bin ready again.").time(0.5, 0.4) \
		.with({"cooldown": 6.5, "reach": 24.0, "reach_min": 2.0, "icon": "7 IN 1", "walk": 0.6, "anim": Clip.make(0.5, [[0.0, {}], [0.12, back], [0.17, out, "in"], [0.34, out], [0.5, {}]])}) \
		.at(0.17, func(c: Cast) -> void:
			(c.f.get_meta("cartridge") as Node3D).visible = false
			var from := c.f.muzzle(0.6, -0.25)
			c.shoot({"from": from, "made": Props.file.bind("weapons/cartridge", 3.2), "color": Color("9a7bd0"), "dmg": 7.0, "knock": 2.5, "speed": 34.0, "life": 0.9, "spin": 800.0,
				"buff": GLITCH, "tag": "bootleg", "word": "GLITCHED", "sound": "sfx/grand_dad/glitch"})
			c.fx().ring(from + c.flat() * 0.3, 0.5, Color("9a7bd0"), 0.15, c.aim())
			c.sound("fling", -2.0)), "cartridge")


const TRAP_LASTS := 25.0
const TRAPS := 3 ## At a time.
const TRAP_SHOWS := 1.0 ## Seconds on the floor until only he still sees it.
const FALLS := 28.0
const TRAP_NEAR := 2.0 ## Metres round it: whoever comes in there sets it off...
const TRAP_REACH := 3.0 ## ...and everybody in here gets it.
const TRAP_COLOR := Color("c04aff")
const FUZZ := ["glitch", 1.8, {"damage": 0.75, "color": TRAP_COLOR}] ## The rest of being glitched. It slows by itself, see on_hit.
const STATIC := preload("res://src/fx/tv_static.gdshader")


## Lobbed underhand to where he looks, and there it lies in wait.
func _trap() -> Move:
	var back := {"spine": [14, 0], "chest": [8, 18], "head": [-14, -14], "arm_l": [-62, 10], "fore_l": 10, "arm_r": [10, 44], "fore_r": 56, "leg_l": [-10, 8], "shin_l": 20, "leg_r": [26, 8], "shin_r": 34, "hips_at": [0, -0.1, 0]}
	var out := {"spine": [-2, 0], "chest": [-4, -16], "head": [-4, 14], "arm_l": [128, 4], "fore_l": 10, "fist_l": 0.0, "arm_r": [-18, 48], "fore_r": 40, "leg_l": [-20, 8], "shin_l": 26, "leg_r": [24, 8], "shin_r": 20, "hips_at": [0, -0.02, 0.06]}
	return Arts.wield(Move.new("Bargain Bin", "Lobs a cartridge onto the floor where he looks. After a second nobody but him can see it. Whoever comes close sets off a burst of static that hurts and glitches everybody around it.").time(0.55, 0.42) \
		.with({"cooldown": 7.0, "reach": 14.0, "icon": "TRAP", "walk": 0.7, "anim": Clip.make(0.55, [[0.0, {}], [0.13, back], [0.2, out, "in"], [0.36, out], [0.55, {}]])}) \
		.at(0.2, func(c: Cast) -> void:
			(c.f.get_meta("cartridge") as Node3D).visible = false
			var mine := c.arena.things.values().filter(func(t: Thing) -> bool: return t.cast.f == c.f and t.mem.has("trap"))
			if mine.size() >= TRAPS:
				mine[0].finish()
			var from := c.f.muzzle(0.6, -0.25)
			var way := _aimed(c) - from
			var secs := clampf(way.length() / 17.0, 0.3, 0.85)
			var th := c.thing({"at": from, "look": Kit2.group([Props.file("weapons/cartridge", 8.5)]), "life": TRAP_LASTS, "tick": _lurk, "end": _snap_shut})
			th.mem.trap = -1.0 # Seconds on the floor; below 0: still in the air.
			th.velocity = way / secs + Vector3.UP * FALLS * secs * 0.5
			th.rotation.y = c.f.intent.yaw
			c.sound("fling", -3.0, 0.85)), "cartridge")


## The floor under the reticle, at most 16 m away; or somebody's feet, if it is on them.
static func _aimed(c: Cast) -> Vector3:
	var line := c.arena.sight(c.f)
	var eye: Vector3 = line[0]
	var way: Vector3 = line[1]
	if is_instance_valid(c.target) and c.target.alive() and way.angle_to(c.target.center() - eye) < 0.08 and c.target.center().distance_to(eye) < 16.0:
		return Kit.floor_at(c.arena, c.target.global_position)
	var hit := c.arena.ray(eye, eye + way * 60.0)
	var to: Vector3 = (hit.position + hit.normal * 0.3 if not hit.is_empty() else eye + way * 60.0) - c.f.global_position
	var far := (to * Vector3(1, 0, 1)).limit_length(16.0)
	return Kit.floor_at(c.arena, c.f.global_position + Vector3(far.x, clampf(to.y, -12.0, 6.0) if (to * Vector3(1, 0, 1)).length() <= 16.0 else 0.0, far.z))


static func _lurk(th: Thing, dt: float) -> void:
	var c := th.cast
	var arena := c.arena
	if th.mem.trap < 0.0:
		if th.velocity == Vector3.ZERO: # Whoever threw it says that it lies there.
			_lie(th)
			return
		th.velocity.y -= FALLS * dt
		var to := th.global_position + th.velocity * dt
		var hit := arena.ray(th.global_position, to)
		if hit.is_empty():
			th.global_position = to
			th.look.rotate_x(-14.0 * dt)
			if to.y < arena.map.kill_y:
				th.o.erase("end")
				th.finish()
		elif hit.normal.y > 0.6:
			th.global_position = hit.position + hit.normal * 0.04
			th.velocity = Vector3.ZERO
			_lie(th)
		else: # Off a wall and down.
			th.global_position = hit.position + hit.normal * 0.1
			th.velocity = th.velocity.bounce(hit.normal) * 0.3
		return
	var was: float = th.mem.trap
	th.mem.trap = was + dt
	if was < TRAP_SHOWS and th.mem.trap >= TRAP_SHOWS:
		Fx.keep_for(th.look, 1 << (Body.PRIVATE + c.f.seat))
		for g: GeometryInstance3D in th.look.find_children("*", "GeometryInstance3D", true, false):
			g.transparency = 0.5
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif was < TRAP_SHOWS: # Flickers before it goes.
		th.look.visible = was < 0.6 or int(was * 30.0) % 2 == 0
	else:
		th.look.visible = true
	if not c.mine():
		return
	if int(was) != int(th.mem.trap): # Should the others have it somewhere else.
		arena.move_thing.rpc(th.key, th.global_position, Vector3.ZERO)
	for v in arena.enemies(c.f):
		var d := v.global_position - th.global_position
		if v.untouchable() or d.y < -1.0 or d.y > 1.2 or Vector2(d.x, d.z).length() > TRAP_NEAR + v.radius() or arena.wall_between(th.global_position + Vector3.UP * 0.4, v.center()):
			continue
		c.blast({"at": th.global_position + Vector3.UP * 0.4, "radius": TRAP_REACH, "dmg": 10.0, "knock": 2.0, "lift": 0.3, "stun": 0.35, "melee": false, "key": th.key, "buff": FUZZ, "tag": "cart", "word": "GLITCHED", "sound": "sfx/grand_dad/glitch"})
		arena.hurt_thing.rpc(th.key, 1.0)
		return


static func _lie(th: Thing) -> void:
	th.mem.trap = 0.0
	th.look.rotation = Vector3.ZERO # Flat, with the label up.
	th.reset_physics_interpolation()
	Sfx.at("sfx/grand_dad/knock", th.global_position, -8.0, 0.8)
	var edge := MeshInstance3D.new() # How near is too near.
	var t := TorusMesh.new()
	t.inner_radius = TRAP_NEAR - 0.05
	t.outer_radius = TRAP_NEAR
	t.rings = 48
	t.ring_segments = 4
	edge.mesh = t
	edge.material_override = Kit.glow(TRAP_COLOR, 1.2, 0.6)
	(edge.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge.scale.y = 0.3
	th.look.add_child(edge)
	th.cast.fx().dust(th.global_position, 4)
	if th.cast.mine():
		th.cast.arena.move_thing.rpc(th.key, th.global_position, Vector3.ZERO)


static func _snap_shut(th: Thing) -> void:
	if th.health < 0.0: # Somebody came too near. Else its time is over, and nobody has to know where it was.
		_static(th.cast.arena, th.global_position + Vector3.UP * 0.4)
		th.cast.fx().burst(th.global_position + Vector3.UP * 0.2, {"count": 24, "dir": Vector3.UP, "spread": 60.0, "speed": 6.0, "color": TRAP_COLOR * 1.6, "size": 0.12, "life": 0.5, "gravity": 8.0, "box": 0.3})
		th.cast.fx().ring(th.global_position + Vector3.UP * 0.1, TRAP_REACH, Color("9a7bd0"), 0.3)


## A ball of television snow that swells up and breaks apart.
static func _static(arena: Arena, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	m.mesh = s
	var mat := ShaderMaterial.new()
	mat.shader = STATIC
	mat.set_shader_parameter("gone", 0.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.fx.add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * 0.4
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * TRAP_REACH, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "shader_parameter/gone", 1.0, 0.45).from(0.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)
	arena.fx.light(at, Color("d8c8ff"), 9.0, 9.0, 0.25)
	for c: Color in [Color(2.0, 2.0, 2.2), Color(0.15, 0.15, 0.2)]: # White and black flakes.
		arena.fx.burst(at, {"count": 26, "speed": 9.0, "spread": 180.0, "color": c, "size": 0.12, "life": 0.4, "gravity": 0.0, "box": 0.5})
	Sfx.at("sfx/grand_dad/static", at, 3.0)
	Sfx.at("sfx/epic_gamer/zap", at, -2.0)


## Breathes in, and then the whole body is behind it: head out, arms thrown back, shaking.
func _scream() -> Move:
	var keys := [[0.0, {}], [0.15, {"hips_at": [0, 0.03, -0.08], "spine": [-14, 0], "chest": [-16, 0], "head": [-4, 0], "arm_l": [40, 40], "arm_r": [-10, 64], "fore_l": 110, "fore_r": 44, "leg_l": [18, 10], "shin_l": 20, "leg_r": [-6, 12], "shin_r": 12}]]
	for i in 5:
		var side := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.22 + 0.06 * i, {"hips_at": [0, -0.16, 0.08], "spine": [24, 0], "chest": [14, 0], "head": [-36, 5 * side, 7 * side], "arm_l": [-38, 46], "arm_r": [-38, 46], "fore_l": 14, "fore_r": 14, "fist_l": 0.0, "leg_l": [40, 14, 8], "shin_l": 52, "leg_r": [-6, 18, 14], "shin_r": 46}, "in" if i == 0 else "line"])
	keys.append([0.6, {}])
	return Arts.shout(Move.new("GRAND DAD?!", "Screams the title. Nobody is ready for it.").time(0.6, 0.48) \
		.with({"cooldown": 7.0, "reach": 5.0 * 0.85, "icon": "?!", "walk": 0.45, "anim": Clip.make(0.6, keys, {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void: c.voice("kill")) \
		.at(0.22, func(c: Cast) -> void:
			c.blast({"radius": 5.0, "dmg": 8.0, "knock": 10.0, "lift": 0.5, "sound": "sfx/grand_dad/take"}) # Everybody's face when they hear it.
			c.fx().ring(c.f.global_position + Vector3.UP * 0.3, 5.0, color, 0.35)
			c.f.body.squash(0.2)) \
		.every(0.22, 0.08, 3, func(c: Cast, i: int) -> void: c.fx().ring(c.f.muzzle(0.9 + 0.7 * i, 0.0), 1.0 + 0.7 * i, color, 0.25, c.flat())), "GRAND DAD?!", 0.12, 1.5)


const REELS := 3.0 ## Seconds nobody gets out of being sent flying by it.
const SPLATS := 45.0 ## What the first wall they fly into does.


## The club over his shoulder, and then one swing for the fences: tung. The blow is nothing; the wall is what hurts.
func _homer() -> Move:
	const HITS := 0.5
	var ready := {"hips": [0, -28, 0], "hips_at": [0, -0.12, -0.05], "spine": [4, -18], "chest": [2, -38], "head": [-6, 62], "arm_r": [96, 74], "fore_r": 104, "arm_l": [96, -46], "fore_l": 84, "leg_l": [22, 12], "shin_l": 34, "leg_r": [-10, 16], "shin_r": 34}
	var coil: Dictionary = ready.merged({"hips": [0, -44, 0], "chest": [0, -52], "head": [-6, 84], "leg_l": [58, 10], "shin_l": 70, "hips_at": [0, -0.04, -0.12]}, true)
	var swung := {"hips": [0, 34, 0], "hips_at": [0, -0.22, 0.16], "spine": [10, 18], "chest": [6, 48], "head": [-10, -44], "arm_r": [88, -34], "fore_r": 8, "hand_r": [0, 0, HAND], "arm_l": [80, 34], "fore_l": 30, "leg_l": [46, 10], "shin_l": 46, "leg_r": [-30, 14], "shin_r": 40, "foot_r": 34}
	var after: Dictionary = swung.merged({"chest": [-4, 66], "arm_r": [120, -52], "fore_r": 70, "arm_l": [110, 30], "fore_l": 80}, true)
	var m := Arts.ult(Move.new("Grand Slam", "One swing of the club. It barely hurts, but it sends everybody in front of him across the map, and for three seconds they can't get out of it. Flying into a wall does the damage.").time(1.17, 1.07) \
		.with({"reach": 4.2, "icon": "TUNG", "walk": 0.9, "anim": Clip.make(1.17, [[0.0, {}], [0.16, ready], [0.38, coil], [HITS, swung, "in"], [0.67, after], [0.92, after], [1.17, {}]])})) \
		.at(0.0, func(c: Cast) -> void: c.voice("ult")) \
		.during(0.0, 1.17, func(c: Cast, _dt: float) -> void: # A bigger bat for it.
			(c.f.get_meta("club") as Node3D).scale = Vector3.ONE * (1.0 + 1.1 * smoothstep(0.0, 0.25, c.t) * (1.0 - smoothstep(0.92, 1.12, c.t)))) \
		.after(func(c: Cast) -> void: (c.f.get_meta("club") as Node3D).scale = Vector3.ONE) \
		.at(0.38, func(c: Cast) -> void:
			if c.mine():
				c.lunge(7.0, 0.12)) \
		.at(HITS - 0.05, func(c: Cast) -> void:
			c.sound("swing", 0.0)
			c.fx().slash(c.f, color, 3.8, -100.0, 100.0, 8.0, 0.28, 0.6, 1.6)) \
		.at(HITS, func(c: Cast) -> void:
			c.f.body.squash(-0.24)
			c.fx().dust(c.f.global_position + c.flat(), 14, c.flat())
			c.melee({"dmg": 6.0, "knock": 60.0, "far": 60.0, "lift": 0.3, "reach": 4.2, "arc": 190.0, "height": 3.0, "dir": c.flat(), "tag": "homer", "word": "TUNG!", "sound": "sfx/tung_sahur/tung_three",
				"buff": ["reeling", REELS, {"reeling": true, "splat": SPLATS}]}))
	return Arts.tune(m, "ult_grand_dad", 1.2)


## Heard from whoever is flying, all the way.
static func _yahoo(v: Fighter) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/grand_dad/yahoo")
	p.bus = &"Sfx"
	p.unit_size = 45.0
	p.max_distance = 250.0
	p.volume_db = 6.0
	p.max_db = 6.0
	v.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("club", body.attach("branch_club", "DEF-hand.R", "blade", Vector3(-0.11, -0.02, 0.0))) # The middle of his big glove.
	tuck_away(f, "cartridge", body.attach(Props.file("weapons/cartridge", 3.2), "DEF-hand.L", "blade", Vector3(0.08, 0.0, 0.12)))
	tuck_away(f, "ball", body.attach("bowling_ball", "DEF-hand.L", "blade", Vector3.ZERO, Vector3.ZERO, 1.9))
	var car := Props.footmobile()
	body.add_child(car)
	tuck_away(f, "car", car)


# --- The copies ------------------------------------------------------------------------------------------------------

func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super(f, v, tag)
	if tag == "homer":
		_yahoo(v)
		f.arena.fx.light(v.center(), color, 9.0, 9.0, 0.3)
		f.arena.fx.ring(v.center(), 3.0, color, 0.3, f.aim())
	if tag == "bootleg":
		f.cooldowns[5] = 0.0 # The thrown one gives him the one for the floor back.
	if tag == "cart":
		v.buff("static", 0.2, {"speed": 0.2})
	if not tag in ["bootleg", "cart"] or not v.alive():
		return
	if v.is_local and v.pad:
		_split(f, v)
	elif v.bot:
		f.mem.get_or_add("lost", {})[v.seat] = f.arena.clock + BOT_LOST
		if v.bot.goal == f:
			v.bot.goal = null


## They all step out of him, so nobody can tell which one stays: a moment apart, because making them all in one tick can be felt. Whichever are still about from the last time stay as well.
func _split(f: Fighter, v: Fighter) -> void:
	var have := 0
	for p in f.arena.phantoms:
		if p.of == f and p.fooled == v:
			p.left = COPIES_LAST + randf()
			have += 1
	var turn := randf() * TAU
	if have >= COPIES:
		return
	var tw := f.arena.create_tween()
	for i in range(have, COPIES):
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * (i + randf_range(-0.25, 0.25)) / COPIES)
		tw.tween_callback(func() -> void:
			if f.alive() and v.alive() and f.arena.phantoms.filter(func(p: Phantom) -> bool: return p.of == f and p.fooled == v).size() < COPIES: # Two hits in a row don't add up.
				Phantom.split(f, v, way, [0, 0, 0, 0, 0, 1, 2], COPIES_LAST + randf(), "voice/grand_dad/taunt"))
		tw.tween_interval(0.04)


func fools(f: Fighter, by: Fighter) -> bool:
	return float(f.mem.get("lost", {}).get(by.seat, 0.0)) > f.arena.clock


# --- As a computer player --------------------------------------------------------------------------------------------

## Bowls from a distance. Who comes too close gets screamed at, and there is a trap about here and there; the car takes him in or out.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(6.0, 12.0)
	b.want = {1: 4.0 if b.near < 4.0 else 0.0, 5: 1.2 if b.far < 12.0 else 0.4, 2: 1.0 if b.far > 5.0 else 0.0, 4: 1.3 if b.far > 4.0 else 0.0}
	b.want[3] = 3.0 if b.far < 6.0 else 0.0
