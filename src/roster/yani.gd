extends "res://src/roster/parts/guest.gd"
## The chain-smoking cat girl from the manga, with what she does in the first game (content/characters/yani there): Smoke Puff, Diarrhea Jump, Smoke Bomb,
## Nicotine Rush, Cat Climb and Smoke Break. Times, distances and speeds are the original's; damage is fitted to the health people have here.

const Hands := preload("res://src/roster/parts/smoke_hands.gd")
const Jet := preload("res://src/roster/parts/yani_jet.gd")
const ASH := Color(0.72, 0.7, 0.68, 0.5)
const EMBER := Color("ff7326")

# Smoke Puff: [a tap, a full drag]
const DRAG := 1.0 ## Seconds until her lungs are full.
const PUFF_REACH := [3.0, 8.5]
const PUFF_WIDE := [18.0, 38.0] ## Degrees to each side.
const PUFF_DMG := [4.2, 14.0]
const PUFF_FAR := 0.7 ## Of it at the far end.
const PUFF_COUGH := 0.6 ## From so much of a drag on it makes them cough.
const BURN := [2.0, 0.5, 0.9] ## Seconds, every, damage each time.

const COUGH := ["cough", 0.8, {"speed": 0.75, "coughing": true}] ## They see next to nothing (choking.gd) and shoot wide (shot.gd).
const CHOKE := ["choke", 0.8, {"speed": 0.7, "coughing": true}]

const PACK_FILLS := 0.6 ## Seconds until she throws as far as she can.
const PACK := {"speed": 15.0, "more": 0.9, "gravity": 18.0}

const RUSH_COSTS := 1.3 ## Health every half second.
const BREAK_LASTS := 9.0
const BREAK_HEALS := 2.6 ## Every half second.

const CLIMBS := 7.5 ## m/s
const CLIMBS_FOR := 2.2
const GRABS := 1.0 ## Metres to the wall.
const CLIMB_WAIT := 3.5 ## Seconds, from when she is done.

static var _up: Clip
static var _down: Clip


func setup() -> void:
	guest("YANI NEKO", "Outside, on her ninth smoke break.", "Trickster", Weight.LIGHT, Color("c9b3a0"), 1.6, 0.38)
	tough = 130.0
	speed = 10.2 # Light ones have 9.2.
	# Slouches, one paw hung in front of her, the other forgotten at her side. Runs low, like something that is after a bird.
	stance = {"spine": Vector3(13, 0, 0), "chest": Vector3(9, 5, 0), "head": Vector3(-17, -5, 5), "arm_l": Vector3(4, 13, 0), "fore_l": Vector3(26, 0, 0), "fist_l": Vector3(0.35, 0, 0),
		"arm_r": Vector3(24, 10, 0), "fore_r": Vector3(98, 0, 0), "hand_r": Vector3(46, 0, 0), "fist_r": Vector3(0.45, 0, 0),
		"leg_l": Vector3(14, 6, 8), "leg_r": Vector3(-5, 8, 14), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(18, 0, 0)}
	gait = {"kind": "flow", "stride": 2.9, "leg": 47.0, "knee": 86.0, "lift": 0.035, "lean": 21.0, "twist": 8.0, "sway": 7.0, "arm": 30.0, "elbow": 88.0, "spread": 9.0, "head": -5.0}
	sounds = {"punch": "sfx/yani/bap", "punch_heavy": "sfx/yani/rake", "launch": "", "slam": "", "dash": "sfx/yani/leap", "whoosh": "", "jump": "sfx/yani/swipe", "land": "sfx/yani/land", "ult_start": "sfx/yani/lighter"}
	attack = [_smoke_puff()]
	special = _diarrhea_jump()
	trick = _nicotine_rush()
	gadget = _cat_climb()
	power = _smoke_bomb()
	ult = _smoke_break()
	for m: Move in attack + [special, power]: # Whoever these kill falls down on the spot.
		m.drops = true
	_pounces()


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("hands", Hands.give(f, body, {"drag": attack[0].anim, "light": trick.anim}))


func _lips(c: Cast) -> Vector3:
	return c.f.get_meta("hands").lips()


## Every tick, every machine.
func tick(f: Fighter, dt: float) -> void:
	Jet.tick(f, dt)
	if f.mem.has("leapt"):
		f.mem.leapt += dt
		if f.mem.leapt > 0.15 and f.grounded():
			f.mem.erase("leapt")
			if f.body.clip == _up:
				f.body.play(_down)
	if f.is_local and f.mem.has("lit"):
		_burn(f, dt)
	if f.arena.host() and f.arena.running():
		_smokes(f, dt)


func wiped(f: Fighter) -> void:
	Jet.end(f)
	f.climbing = false
	f.mem.erase("leapt")


func drive(f: Fighter, dt: float) -> bool:
	return Jet.drive(f, dt) or _climbs(f) or _leaps(f, dt)


func told(f: Fighter, what: String, _a: Vector3, _b: Vector3) -> void:
	if what == "pounce":
		f.mem.leapt = 0.0
		f.body.play(_up)
		Sfx.at("sfx/yani/climb", f.center(), -2.0)
		f.arena.fx.dust(f.global_position, 9)
	elif what == "claws":
		Sfx.at("sfx/yani/climb", f.center(), -2.0)


## Whoever breathes her smoke coughs, but not over their own coughing. What she has set on fire goes on burning.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag in ["puffed", "lungful"] and f.is_local:
		f.mem.get_or_add("lit", {})[victim.seat] = {"left": BURN[0], "wait": BURN[1]}
	if not tag in ["smoked", "lungful"]:
		return
	var coughs: Dictionary = f.mem.get_or_add("coughs", {})
	if f.arena.clock - float(coughs.get(victim.seat, -9.0)) < 1.4 and f.arena.clock >= float(coughs.get(victim.seat, -9.0)):
		return
	coughs[victim.seat] = f.arena.clock
	Sfx.at("sfx/yani/cough", victim.top(), -2.0)


# --- Smoke Puff ------------------------------------------------------------------------------------------------------

## Fingers on the cigarette while she pulls at it; then it comes out of her mouth, and everything she has in her with it.
func _smoke_puff() -> Move:
	var full := {"spine": [-8, -4], "chest": [-16, -10], "head": [-12, 6], "arm_l": [6, 18], "fore_l": 40, "fist_r": 0.75, "two_r": 0.85}
	var out := {"spine": [14, 4], "chest": [16, 8], "head": [-20, -10], "arm_l": [-18, 24], "fore_l": 46, "fist_r": 0.75, "two_r": 0.85}
	var hold := {"chest": [2, 0], "head": [-4, 0], "fist_r": 0.75, "two_r": 0.85}
	var clip := Clip.make(1.2, [[0.0, {}], [0.1, hold], [0.2, full], [0.3, out, "in"], [0.84, out, "line"], [1.04, hold, "line"], [1.09, hold, "line"], [1.2, {}]])
	return Move.new("Smoke Puff", "Hold to take a drag, let go to blow a cone of smoke that burns. A full one (1 s) goes 8.5 m instead of 3, hits more than three times as hard and makes them cough.") \
		.time(0.5, 0.3).with({"hold": 0.03, "hold_max": 60.0, "reach": 6.0, "icon": "PUFF", "walk": 0.9, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: c.data.drag = 0.0) \
		.during(0.0, 0.064, func(c: Cast, dt: float) -> void:
			if c.released:
				return
			c.f.body.clip_t = minf(c.f.body.clip_t, 0.19) # Until she lets go.
			var was: float = c.data.drag
			c.data.drag = minf(was + dt * c.f.stat("quick") / DRAG, 1.0)
			if was < 0.12 and c.data.drag >= 0.12: # Not for a tap.
				c.sound("drag", -4.0)
			if int(was * 10.0) != int(c.data.drag * 10.0):
				c.fx().burst(_lips(c), {"count": 3 + int(6.0 * c.data.drag), "dir": Vector3.UP, "spread": 40.0, "speed": 1.4, "color": Color(EMBER, 1.0), "size": 0.03 + 0.03 * c.data.drag, "life": 0.3, "gravity": -2.0})
			if was < 1.0 and c.data.drag >= 1.0:
				c.sound("lighter", -5.0)
				c.fx().light(_lips(c), EMBER, 2.5, 3.0, 0.2)) \
		.at(0.065, func(c: Cast) -> void: # Later than one tick after the hold begins, however quick she is.
			c.f.body.clip_t = maxf(c.f.body.clip_t, 0.2)
			c.f.body.clip_rate = 2.2
			_blow(c, c.data.drag))


func _blow(c: Cast, full: float) -> void:
	var from := _lips(c)
	var dir := c.arena.aim_point(c.f, 60.0) - from
	dir = dir.normalized() if dir.length() > 0.5 else c.aim()
	if dir.dot(c.aim()) < 0.5: # Somebody is standing on her feet.
		dir = c.aim()
	var reach := lerpf(PUFF_REACH[0], PUFF_REACH[1], full)
	var wide := lerpf(PUFF_WIDE[0], PUFF_WIDE[1], full)
	var dmg := lerpf(PUFF_DMG[0], PUFF_DMG[1], full)
	if c.mine():
		for v in c.arena.targets(c.f):
			var feet := v.global_position
			var d := Geometry3D.get_closest_points_between_segments(from, from + dir * reach, feet + Vector3.UP * 0.3, feet + Vector3.UP * v.def.height * 0.85 * v.size())[1] - from
			if d.length() - v.radius() > reach or (d.length() > 1.2 and rad_to_deg(dir.angle_to(d)) > wide) or c.arena.wall_between(c.f.center(), v.center()):
				continue
			var h := {"dmg": dmg * lerpf(1.0, PUFF_FAR, clampf(d.length() / reach, 0.0, 1.0)), "knock": 3.0, "lift": 0.15, "stun": 0.1, "melee": false, "fire": true, "sound": "sfx/yani/sizzle", "tag": "puffed", "dir": d}
			if full >= PUFF_COUGH:
				h.merge({"tag": "lungful", "buff": COUGH}, true)
			c.hit(v, h)
		c.arena.whack(c.f, from + dir * reach * 0.5, reach * 0.45, {"dmg": dmg, "dir": dir})
	c.sound("exhale", -3.0 + 4.0 * full, 1.25 - 0.25 * full)
	if full >= PUFF_COUGH:
		c.sound("puff", -5.0)
	var side := tan(deg_to_rad(wide))
	c.fx().burst(from, {"count": 12 + int(26.0 * full), "dir": dir, "spread": wide * 0.8, "speed": reach * 2.6, "color": Color(0.86, 0.87, 0.84, 0.55), "add": false, "size": 0.35 + 0.25 * full, "life": 0.8, "gravity": -0.8, "drag": 4.5, "grow": 4.0})
	c.fx().burst(from, {"count": 5 + int(10.0 * full), "dir": dir, "spread": wide * 0.6, "speed": reach * 1.8, "color": EMBER, "size": 0.05, "life": 0.45, "gravity": 1.0, "drag": 2.0})
	var n := 3 + roundi(4.0 * full)
	for i in n: # What hangs in the air, wider and wider.
		var k := (i + 0.5) / n
		c.fx().smoke(from + dir * reach * k, 0.35 + reach * k * side * 0.7, Color(0.8, 0.8, 0.78, 0.5), 7 + int(9.0 * k), 1.3)


## Her own machine: everybody who still burns loses a little every half second.
func _burn(f: Fighter, dt: float) -> void:
	for seat: int in f.mem.lit.keys():
		var b: Dictionary = f.mem.lit[seat]
		var v := f.arena.by_seat(seat)
		b.left -= dt
		b.wait -= dt
		if v == null or not v.alive():
			f.mem.lit.erase(seat)
			continue
		if b.wait <= 0.0:
			b.wait += BURN[1]
			f.arena.report_hit(f, v, {"dmg": BURN[2] / maxf(f.stat("damage"), 0.1), "knock": 0.0, "stun": 0.0, "melee": false, "quiet": true, "flurry": true, "fire": true, "drops": true, "tag": "burns", "buff": ["burn", 0.6, {"color": Color("ff6a2a")}]}, Vector3.UP, 0, hash([f.seat, "lit"]))
			f.arena.fx.burst(v.center(), {"count": 8, "box": 0.4, "speed": 1.5, "color": EMBER, "size": 0.07, "life": 0.5, "gravity": -3.0})
		if b.left <= 0.0:
			f.mem.lit.erase(seat)


# --- Diarrhea Jump ---------------------------------------------------------------------------------------------------

func _diarrhea_jump() -> Move:
	var squat := {"hips_at": [0, -0.3, 0], "hips": [14, 0], "spine": [26, 0], "chest": [10, 0], "head": [-36, 0], "leg_l": [84, 16], "leg_r": [84, 16], "shin_l": 100, "shin_r": 100, "arm_l": [30, 30], "arm_r": [30, 30], "fore_l": 100, "fore_r": 100}
	return Move.new("Diarrhea Jump", "Takes off on a jet of it, floats for 1.6 s and steers. Whoever is under her loses 2 every 0.15 s and is slowed to about half.") \
		.time(0.22, 0.1).with({"cooldown": 7.0, "reach": 5.0, "icon": "POO", "walk": 1.0, "turn": false, "anim": Clip.make(0.22, [[0.0, squat], [0.1, squat], [0.22, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: Jet.begin(c))


# --- Smoke Bomb ------------------------------------------------------------------------------------------------------

## A whole pack of them, lit.
func _smoke_bomb() -> Move:
	var back := {"chest": [-14, -24], "spine": -8, "head": [0, 20], "arm_r": [165, 24], "fore_r": 78, "arm_l": [60, 10], "fore_l": 30}
	var thrown := {"chest": [18, 24], "spine": 12, "head": [-8, -18], "arm_r": [78, 0], "fore_r": 8, "arm_l": [-10, 30]}
	return Move.new("Smoke Bomb", "Hold to throw it farther (0.6 s). 7 damage to whoever it hits, and a cloud of smoke for 6 s: 1.4 damage every half second, and nobody in it can see or aim.") \
		.time(0.5, 0.34).with({"cooldown": 10.0, "reach": 24.0, "reach_min": 2.0, "hold": 0.12, "hold_max": 60.0, "light": true, "icon": "BOMB", "walk": 0.85, "anim": Clip.make(0.55, [[0.0, {}], [0.12, back], [0.2, thrown, "in"], [0.34, thrown], [0.55, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.pull = 0.0
			c.sound("lighter", -3.0)
			if c.f.pad:
				c.data.ring = _mark(c)) \
		.during(0.1, 0.15, func(c: Cast, dt: float) -> void:
			if c.released:
				return
			c.f.body.clip_t = minf(c.f.body.clip_t, 0.12)
			c.data.pull = minf(c.data.pull + dt / PACK_FILLS, 1.0)
			if c.data.has("ring"):
				_show_mark(c)) \
		.at(0.16, func(c: Cast) -> void:
			c.f.body.clip_t = maxf(c.f.body.clip_t, 0.16)
			var t := _throw(c)
			c.sound("swipe", -2.0)
			c.shoot({"from": t[0], "dir": t[1], "up": t[3], "made": _pack, "color": Color("9ea39a"), "dmg": 7.0, "knock": 4.0, "speed": t[2], "gravity": PACK.gravity, "radius": 0.25, "life": 4.0, "spin": 500.0, "sound": "sfx/yani/bap",
				"on_end": func(k: Cast, at: Vector3) -> void: _cloud(k, at, 5.5, 6.0, {"dmg": 1.4, "buff": COUGH}, Color("9ea39a"))})) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("ring")):
				c.data.ring.queue_free())


## Where it leaves her hand, which way, how fast, and how much up: so that it comes down under the reticle, if that is near enough (see Shot.launch).
static func _throw(c: Cast) -> Array:
	var fast: float = PACK.speed * (1.0 + PACK.more * c.data.pull)
	var from := c.f.muzzle()
	var way := c.arena.aim_point(c.f, fast * 2.0, fast) - from
	return [from, way.normalized(), fast, minf(PACK.gravity * way.length() / fast * 0.5, fast * 0.45)]


static func _mark(c: Cast) -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = Kit2.hoop(0.9, 1.0)
	m.material_override = Kit.glow(Color("c8ccc0"), 1.4, 0.75)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	c.arena.fx.add_child(m)
	m.layers = 1 << (Body.PRIVATE + c.f.seat) # Only she sees it.
	return m


static func _show_mark(c: Cast) -> void:
	var t := _throw(c)
	var at: Vector3 = t[0]
	var v: Vector3 = t[1] * t[2] + Vector3.UP * t[3]
	var ring: Node3D = c.data.ring
	ring.visible = false
	for i in 60:
		var next := at + v * 0.05
		v.y -= PACK.gravity * 0.05
		var hit := c.arena.ray(at, next)
		if not hit.is_empty():
			ring.visible = true
			ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, hit.normal)) if (hit.normal as Vector3).y > -0.99 else Basis.IDENTITY, hit.position + hit.normal * 0.06)
			ring.scale = Vector3(1.0, 0.4, 1.0)
			return
		at = next


static func _pack() -> Node3D:
	var n := Kit2.group([Kit.bar(Vector3(0.17, 0.17, 0.08), Kit.matte(Color("e9e4d8"), 0.6)), Kit2.part(_box(Vector3(0.174, 0.08, 0.084)), Kit.matte(Color("c02a2a"), 0.5), Vector3(0, 0.05, 0))])
	for i in 4:
		var one := Props.cigarette(1.5)
		one.rotation_degrees.x = 90.0
		one.position = Vector3(-0.05 + 0.033 * i, 0.11, 0)
		n.add_child(one)
	return n


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## Thick smoke that stays where it is. Everybody in it is hurt a little and chokes, every half second.
static func _cloud(c: Cast, at: Vector3, r: float, life: float, hit: Dictionary, tone: Color) -> void:
	at = Kit.floor_at(c.arena, at)
	Sfx.at("sfx/yani/smoke", at, 1.0)
	var look := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/fx/shaders/gas.gdshader")
	mat.set_shader_parameter("low", Vector3(tone.r, tone.g, tone.b) * 0.3)
	mat.set_shader_parameter("high", Vector3(tone.r, tone.g, tone.b) * 0.95)
	mat.set_shader_parameter("thick", 0.62)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	var puffs := []
	var count := 34 if r < 8.0 else 46
	for i in count:
		var p := MeshInstance3D.new()
		p.mesh = sheet
		p.material_override = mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.set_instance_shader_parameter("seed", i * 1.73)
		var big := r * (0.24 + 0.12 * fposmod(i * 0.37, 1.0))
		puffs.append([p, Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * r * 0.86 * sqrt((i + 0.5) / count) + Vector3.UP * (0.5 + 2.0 * fposmod(i * 0.618, 1.0)), big])
		look.add_child(p)
	c.thing({"at": at, "life": life, "look": look, "tick": func(t: Thing, _dt: float) -> void:
		var out := 1.0 - pow(1.0 - minf(t.age / 0.6, 1.0), 3.0)
		mat.set_shader_parameter("age", t.age)
		mat.set_shader_parameter("level", minf(t.age / 0.25, 1.0) * clampf((life - t.age) / 0.9, 0.0, 1.0))
		for i in puffs.size():
			var p: Array = puffs[i]
			p[0].position = p[1] * Vector3(out, 1.0, out) + Vector3(sin(t.age * 0.8 + i), sin(t.age * 1.1 + i * 2.0) * 0.5, cos(t.age * 0.7 + i * 3.0)) * 0.3
			p[0].scale = Vector3.ONE * p[2] * (0.4 + 0.6 * out)
		var beat := int((t.age + 0.35) / 0.5)
		if beat <= int(t.mem.get("beat", 0)):
			return
		t.mem.beat = beat
		if not c.mine():
			return
		for v in c.arena.targets(c.f):
			var d := v.center() - (at + Vector3.UP * 0.6)
			if d.length() - v.radius() > r or absf(d.y) > 4.5:
				continue
			c.hit(v, {"knock": 0.0, "stun": 0.0, "melee": false, "quiet": true, "flurry": true, "tag": "smoked", "key": "%s/%d" % [t.key, beat], "dir": Vector3.UP}.merged(hit))})


# --- Nicotine Rush ---------------------------------------------------------------------------------------------------

## Both paws round the lighter, one deep drag, and her eyes go wide.
func _nicotine_rush() -> Move:
	var hunch := {"spine": [22, 0], "chest": [18, 0], "head": [2, 0], "fist_l": 0.35, "fist_r": 0.6}
	var wide := {"spine": [-8, 0], "chest": [-14, 0], "head": [-16, 0], "arm_l": [-26, 34], "arm_r": [-26, 34], "fore_l": 44, "fore_r": 44, "hand_l": -20, "hand_r": -20, "fist_l": 0.1, "fist_r": 0.1}
	return Move.new("Nicotine Rush", "One more, quickly: 6 s of smoking half as fast again and running 30% faster. It costs her about 16 health.") \
		.time(0.45, 0.36).with({"cooldown": 12.0, "reach": 9.0, "icon": "RUSH", "walk": 0.8, "anim": Clip.make(0.8, [[0.0, {}], [0.09, hunch], [0.27, hunch, "line"], [0.36, wide, "in"], [0.56, wide, "line"], [0.8, {}]], {"aims": false})}) \
		.at(0.05, func(c: Cast) -> void: 
			c.sound("lighter")
			c.sound("rush", 2.0)) \
		.at(0.1, func(c: Cast) -> void:
			c.sound("drag", -1.0)
			c.fx().burst(_lips(c), {"count": 9, "dir": Vector3.UP, "spread": 25.0, "speed": 1.6, "color": Color("ff9a3a"), "size": 0.05, "life": 0.25, "gravity": -2.0})) \
		.at(0.15, func(c: Cast) -> void: c.f.buff("Nicotine Rush", 6.0, {"speed": 1.3, "quick": 1.5, "basic": 1.5, "color": Color("ffd966")})) \
		.at(0.35, func(c: Cast) -> void: # Out of her nose, both ways, and down past her knees.
			var side := c.flat().cross(Vector3.UP)
			for way: float in [-1.0, 1.0]:
				c.fx().burst(_lips(c), {"count": 12, "dir": (c.flat() + side * way * 0.9 + Vector3.DOWN * 0.7).normalized(), "spread": 9.0, "speed": 5.0, "color": Color(ASH, 0.6), "add": false, "size": 0.22, "life": 0.6, "gravity": -0.6, "drag": 4.0, "grow": 3.0})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.2, color, 0.4))


## The host: what the rush costs her, and what the break gives back.
func _smokes(f: Fighter, dt: float) -> void:
	for one: Array in [["Nicotine Rush", "rushes"], ["Smoke Break", "rests"]]:
		if not f.has_buff(one[0]):
			f.mem.erase(one[1])
			continue
		f.mem[one[1]] = float(f.mem.get(one[1], 0.0)) + dt
		if f.mem[one[1]] < 0.5:
			continue
		f.mem[one[1]] -= 0.5
		if one[1] == "rushes":
			f.arena.harm(f, RUSH_COSTS, {"q": true, "k": Vector3.ZERO, "st": 0.0})
			if not f.alive():
				return
		elif f.health < f.whole():
			f.arena.set_health.rpc(f.seat, minf(f.health + BREAK_HEALS, f.whole()))


# --- Cat Climb -------------------------------------------------------------------------------------------------------

func _cat_climb() -> Move:
	return Move.new("Cat Climb", "Hold it at a wall to run straight up (2.2 s at most) and jump off over the top. With no wall in front of her she pounces.") \
		.time(0.08, 0.06).with({"cooldown": CLIMB_WAIT, "reach": 30.0, "reach_min": 7.0, "hold": 0.02, "hold_max": CLIMBS_FOR + 0.1, "icon": "CLIMB", "walk": 1.0, "turn": false}) \
		.at(0.0, func(c: Cast) -> void:
			if not c.mine():
				return
			var f := c.f
			Jet.end(f)
			var way := f.intent.move.normalized() if f.intent.move.length() > 0.1 else c.flat()
			var wall := _wall(f, way)
			if wall == Vector3.ZERO:
				f.velocity = way * 12.0 + Vector3.UP * 5.0
				f.mem.leaping = way
				f.arena.tell.rpc(f.seat, "pounce", way, Vector3.ZERO)
				f.arena.release.rpc(f.seat)
			else:
				c.data.wall = wall
				f.climbing = true
				f.arena.tell.rpc(f.seat, "claws", Vector3.ZERO, Vector3.ZERO)) \
		.at(0.05, func(c: Cast) -> void: # Let go of it, or up long enough.
			if c.data.has("wall") and c.mine() and not c.data.get("tired", false):
				_vault(c)) \
		.after(func(c: Cast) -> void:
			c.f.climbing = false
			c.f.cooldowns[5] = CLIMB_WAIT)


## Which way the wall in front of her looks; zero: there is none.
static func _wall(f: Fighter, way: Vector3, heights := [0.5, 1.2]) -> Vector3:
	for high: float in heights:
		var from := f.global_position + Vector3.UP * high
		var hit := f.arena.ray(from, from + way * (GRABS + f.radius()))
		if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.5:
			return ((hit.normal as Vector3) * Vector3(1, 0, 1)).normalized()
	return Vector3.ZERO


static func _vault(c: Cast) -> void:
	c.f.velocity = -(c.data.wall as Vector3) * 6.0 + Vector3.UP * 5.5
	c.f.mem.leaping = -(c.data.wall as Vector3)
	c.f.mem.over = 0.4
	c.data.erase("wall")
	c.f.climbing = false


## Her own machine: up the wall.
func _climbs(f: Fighter) -> bool:
	var c := f.cast
	if c == null or c.slot != 5 or not c.data.has("wall") or c.released:
		return false
	var into := -(c.data.wall as Vector3)
	f.facing = lerp_angle(f.facing, atan2(-into.x, -into.z), 0.3)
	f._fall = 0.0
	if _wall(f, into, [0.15, 0.5, 1.2]) == Vector3.ZERO: # That was the top.
		_vault(c)
		f.arena.release.rpc(f.seat)
		return true
	f.velocity = Vector3.UP * CLIMBS * f.stat("speed") + into * 1.5
	if c._held >= CLIMBS_FOR:
		c.data.tired = true
		f.arena.release.rpc(f.seat)
	return true


## And through the air: she keeps her speed until she lands, dashes, jumps or is hit.
func _leaps(f: Fighter, dt: float) -> bool:
	if not f.mem.has("leaping"):
		return false
	if f.state != Fighter.S.FREE or f.dodge_t > 0.0 or f._want(Intent.JUMP) or (f.is_on_floor() and f.velocity.y <= 0.0) or f.flag("root"):
		f.mem.erase("leaping")
		f.mem.erase("over")
		return false
	var flat := Vector3(f.velocity.x, 0, f.velocity.z) + f.intent.move * 7.0 * dt
	if f.mem.get("over", 0.0) > 0.0: # The edge of the wall takes her speed; she keeps pushing until she is over it.
		f.mem.over -= dt
		var into: Vector3 = f.mem.leaping
		flat += into * maxf(6.0 - flat.dot(into), 0.0)
	flat = flat.limit_length(12.0 * maxf(f.stat("speed"), 1.0))
	f.velocity = Vector3(flat.x, f.velocity.y - Fighter.GRAVITY * f.stat("gravity") * dt, flat.z)
	f._fall = f.velocity.y
	return true


## All four feet off the floor, stretched out long; comes down claws first and lands on her paws.
static func _pounces() -> void:
	if _up:
		return
	var gather := {"hips": [34, 0], "hips_at": [0, -0.3, -0.06], "spine": [18, 0], "chest": [10, 0], "head": [-54, 0], "arm_l": [72, 10], "arm_r": [72, 10], "fore_l": 40, "fore_r": 40, "hand_l": -20, "hand_r": -20, "fist_l": 0.2, "fist_r": 0.2,
		"leg_l": [100, 14, 8], "leg_r": [92, 14, 8], "shin_l": 112, "shin_r": 108, "foot_l": -8, "foot_r": -4}
	var long := {"hips": [66, 0], "hips_at": [0, 0, 0], "spine": [-6, 0], "chest": [-8, 0], "head": [-44, 0], "arm_l": [160, 8], "arm_r": [160, 8], "fore_l": 12, "fore_r": 12, "hand_l": -10, "hand_r": -10, "fist_l": 0.2, "fist_r": 0.2,
		"leg_l": [-14, 5], "leg_r": [4, 5], "shin_l": 18, "shin_r": 46, "foot_l": 40, "foot_r": 40}
	var claws := {"hips": [38, 0], "hips_at": [0, 0, 0], "spine": [16, 0], "chest": [12, 0], "head": [-46, 0], "arm_l": [104, 16], "arm_r": [104, 16], "fore_l": 26, "fore_r": 26, "hand_l": 34, "hand_r": 34, "fist_l": 0.3, "fist_r": 0.3,
		"leg_l": [78, 10], "leg_r": [62, 10], "shin_l": 84, "shin_r": 88, "foot_l": 10, "foot_r": 10}
	_up = Clip.make(1.7, [[0.0, {}], [0.07, gather], [0.17, long], [0.46, long], [0.64, claws, "in"], [1.7, claws]], {"aims": false})
	var paws := gather.merged({"hips": [44, 0], "hips_at": [0, -0.4, 0], "arm_l": [44, 12], "arm_r": [44, 12], "fore_l": 14, "fore_r": 14, "hand_l": -40, "hand_r": -40}, true)
	_down = Clip.make(0.6, [[0.0, claws], [0.07, paws], [0.26, paws, "line"], [0.6, {}, "line"]], {"aims": false})


# --- Smoke Break -----------------------------------------------------------------------------------------------------

## The longest drag of her life, and out it comes, all over the place.
func _smoke_break() -> Move:
	var deep := {"spine": [-10, 0], "chest": [-20, 0], "head": [-20, 0], "arm_l": [-10, 26], "arm_r": [-10, 26], "fore_l": 50, "fore_r": 50, "fist_l": 0.6, "fist_r": 0.6}
	var out := {"spine": [14, 0], "chest": [14, 0], "head": [-26, 0, 6], "arm_l": [30, 62], "arm_r": [30, 62], "fore_l": 30, "fore_r": 30, "fist_l": 0.1, "fist_r": 0.1}
	var m := Arts.ult(Move.new("Smoke Break", "Fills 11 m round her with smoke for 9 s: 2 damage every half second, and nobody in it can see or aim. Meanwhile she heals, hits 30% harder and runs 20% faster.") \
		.time(1.0, 0.7).with({"reach": 8.0, "icon": "BREAK", "walk": 0.5, "anim": Clip.make(1.0, [[0.0, {}], [0.16, deep], [0.3, deep, "line"], [0.4, out, "in"], [0.78, out, "line"], [1.0, {}]], {"aims": false})}))
	return Arts.shout(Arts.tune(m, "ult_yani", BREAK_LASTS), "SMOKE BREAK", 0.0, 1.4) \
		.at(0.0, func(c: Cast) -> void: c.sound("smoke_break", 1.0)) \
		.at(0.34, func(c: Cast) -> void:
			c.f.buff("Smoke Break", BREAK_LASTS, {"damage": 1.3, "speed": 1.2, "color": Color("b8ccb2")})
			_cloud(c, c.f.global_position, 11.0, BREAK_LASTS, {"dmg": 2.0, "buff": CHOKE}, Color("868a82")))


# --- As a computer player --------------------------------------------------------------------------------------------

## Holds the button as long as the drag or the throw needs.
func bot_holds(f: Fighter) -> int:
	var c := f.cast
	if c == null or c.released or f.bot == null:
		return 0
	if c.slot == 4:
		return Intent.POWER if float(c.data.get("pull", 0.0)) < clampf((f.bot.far - 7.0) / 16.0, 0.0, 1.0) else 0
	if c.slot != 0:
		return 0
	var drag: float = c.data.get("drag", 0.0)
	var reaches := f.bot.sight and f.bot.to.length() < lerpf(PUFF_REACH[0], PUFF_REACH[1], drag)
	var go := reaches and (drag >= 0.95 or (drag >= PUFF_COUGH and f.bot._sore > 0.0))
	if go:
		f.bot._buttons = 0
	return 0 if go else Intent.ATTACK


## Smoke in their faces from as far as a full drag goes; over their heads when they are close, and a smoke bomb or a pounce when they aren't.
func habits(f: Fighter, b: Bot) -> void:
	var up := f.mem.has("jet")
	b.from[0] = Vector2(0.0, 10.0)
	b.want = {1: 1.6 if b.far < 5.0 else 0.0, 2: 1.4 if Bot.life(f) > 0.45 and b.far < 12.0 else 0.0, 4: 1.6 if b.far > 4.0 else 0.5, 5: 1.0 if b.far > 9.0 and not up and absf(b.to.y) < 3.0 and b.floor_at(Vector3(b.to.x, 0, b.to.z).normalized() * 5.0) else 0.0}
	b.want[3] = 1.0 if b.far < 8.0 else 0.0
	b.keep = Vector2(2.5, 6.0)
	if up: # Right over them.
		b.keep = Vector2.ZERO
		b.go = Vector3(b.to.x, 0, b.to.z).limit_length(1.0)
	elif f.has_buff("Smoke Break"): # Stays in it.
		b.keep = Vector2(0.0, 6.0)
