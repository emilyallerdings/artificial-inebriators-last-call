extends "res://src/roster/parts/guest.gd"
## Filthy Frank's Rat Chef: a pan, a lot of olive oil, a fire, a tortilla, and rats.

const Oil := preload("res://src/roster/parts/oil.gd")
const Lane := preload("res://src/roster/parts/rat_lane.gd")
const Wrap := preload("res://src/roster/parts/tortilla_wrap.gd")
const FIRE := Color("ff8a2a")
const DOUGH := Color("ecd9a6")

const RAT_SPEED := 46.0
const RAT_LEAD := 0.5 ## Between letting go of the button and the rat.

## The pan is level in front of him, as over a stove.
const LEVEL := {"arm_r": [52, 12], "fore_r": [40, -78], "hand_r": [0, 0, 48]}


func setup() -> void:
	guest("RAT CHEF", "Today on the menu: rat.", "Trickster", Weight.MEDIUM, Color("f0e2c0"), 2.0, 0.45)
	stance = {"fist_r": Vector3(1, 0, 0), "hand_r": Vector3(0, 0, 25)}
	attack = [_dinner_bell(), _order_up()]
	special = _flambe()
	trick = _rat_pack()
	power = _tortilla()
	gadget = _olive_oil()
	ult = _giant_rat()
	orbit_fire = false


func dress(f: Fighter, body: Body) -> void:
	var pan := body.attach("frying_pan", "DEF-hand.R", "blade", Vector3(-0.012, -0.012, 0.0), Vector3(0, -22, 0), 1.15)
	f.set_meta("pan", pan)
	var full := Kit.disc(0.135, 0.02, Oil.gloss())
	full.position = Vector3(0, 0.022, 0.3)
	pan.add_child(full)
	tuck_away(f, "full", full)
	var dough := Props.tortilla()
	body.dress(dough)
	body.socket("DEF-hand.R", "blade").add_child(dough)
	dough.position = Vector3(-0.3, -0.02, 0.05)
	tuck_away(f, "dough", dough)


## The middle of the pan, in the world.
static func _pan(f: Fighter) -> Vector3:
	return (f.get_meta("pan") as Node3D).global_transform * Vector3(0, 0.05, 0.3)


## Dinner is served: four flat smacks on the top of a head. Only the arm with the pan moves; the other one stays where it is.
func _dinner_bell() -> Move:
	var up := {"spine": [-2, -4], "chest": [-4, -12], "arm_r": [142, 20], "fore_r": [70, -50], "hand_r": [0, 0, 6], "head": [-4, 10, 8]}
	var down := {"spine": [8, 2], "chest": [10, 6], "arm_r": [92, 2], "fore_r": [6, -80], "hand_r": [0, 0, 62], "head": [-14, -6, -4]}
	var keys := [[0.0, {}], [0.07, up]]
	for i in 4:
		keys.append([0.115 + i * 0.11, down, "in"])
		if i < 3:
			keys.append([0.17 + i * 0.11, up.merged({"arm_r": [122, 14 - 10 * (i % 2)], "chest": [-1, -8 + 10 * (i % 2)]}, true)])
	keys.append_array([[0.52, down], [0.66, {}]])
	return blow("Frying Pan", "Rings the dinner bell on somebody's head, four times.", "PAN", 0.66, 0.5, 2.4, Clip.make(0.66, keys)) \
		.every(0.11, 0.11, 4, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 2.2, "knock": 1.0, "lift": 0.0, "reach": 2.6, "arc": 90.0, "key": "d%d" % i, "flurry": i < 3, "sound": "sfx/rat_chef/ding"})
			c.fx().slash(c.f, color, 2.3, -46.0, 36.0, 82.0, 0.12)
			c.sound("whoosh", -9.0, 1.4 + 0.08 * i)
			c.f.body.squash(-0.05))


## From the knee up and over, as if they were a pancake. What was left in the pan goes with them.
func _order_up() -> Move:
	var low := {"hips": [6, -14], "spine": [18, -16], "chest": [12, -26], "arm_r": [-24, 30], "fore_r": 26, "hand_r": [0, 0, 60], "head": [-24, 40], "hips_at": [0, -0.16, 0], "leg_l": [44, 10, 6], "shin_l": 58, "leg_r": [-4, 12, 14], "shin_r": 46}
	var high := {"hips": [-4, 14], "spine": [-10, 12], "chest": [-14, 24], "arm_r": [150, 0], "fore_r": [12, -70], "hand_r": [0, 0, 40], "head": [-6, -26], "hips_at": [0, 0.05, 0.08], "leg_l": [18, 10, 6], "shin_l": 12, "leg_r": [-18, 10, 14], "shin_r": 10, "foot_r": 36, "foot_l": 14}
	return blow("Order Up", "Flips them like a pancake.", "FLIP", 0.72, 0.52, 2.4, Clip.make(0.72, [[0.0, {}], [0.15, low], [0.22, high, "in"], [0.48, high], [0.72, {}]])) \
		.at(0.2, func(c: Cast) -> void:
			c.melee({"dmg": 8.8, "knock": 13.0, "lift": 0.7, "reach": 2.7, "sound": "sfx/rat_chef/pan"})
			c.fx().slash(c.f, color, 2.6, 50.0, -70.0, -82.0)
			c.fx().burst(_pan(c.f), {"count": 14, "dir": Vector3.UP + c.flat() * 0.4, "spread": 30.0, "speed": 9.0, "color": Color(0.95, 0.75, 0.22, 0.95), "add": false, "size": 0.08, "stretch": 1.6, "life": 0.7, "gravity": 18.0, "grow": 0.6})
			c.sound("toss", -2.0)
			c.f.body.squash(0.18))


# --- Flambé ----------------------------------------------------------------------------------------------------------

func _flambe() -> Move:
	var hold := {"spine": 4, "chest": [4, 8], "head": [-8, -8]}
	hold.merge(LEVEL)
	var out := {"spine": 8, "chest": [8, 14], "head": [-12, -14], "arm_r": [104, 2], "fore_r": [14, -78], "hand_r": [0, 0, 62]}
	var clip := Clip.make(1.15, [[0.0, {}], [0.1, hold], [0.17, out, "in"], [0.95, out, "line"], [1.15, {}]])
	return Arts.hear(Arts.cone("Flambé", "The pan catches fire, and so does any olive oil it can reach.", "FLAMBE", 5.5, 5.5, 50.0, 8,
		{"dmg": 1.5, "knock": 13.0, "fire": true, "buff": ["ablaze", 1.0, {"speed": 0.8, "color": FIRE}]}, func(c: Cast, _i: int) -> void:
			var at := _pan(c.f)
			Kit2.flame(c.fx(), at, c.aim(), 5.0, 18.0)
			c.fx().burst(at, {"count": 5, "dir": Vector3.UP, "spread": 25.0, "speed": 2.5, "color": Color(2.4, 0.9, 0.2, 0.8), "size": 0.26, "life": 0.3, "gravity": -3.0, "box": 0.14})
			if c.mine():
				for o: Node3D in Oil.of(c.f):
					var where: Vector3 = o.reached(c.f.global_position, c.flat(), 5.5, deg_to_rad(28.0))
					if where != Vector3.INF:
						c.arena.tell.rpc(c.f.seat, "fire", where, Vector3.ZERO), clip), "flames")


# --- Olive oil -------------------------------------------------------------------------------------------------------

func _olive_oil() -> Move:
	var low := {"spine": [16, -6], "chest": [12, -10], "head": [-16, 8], "arm_r": [30, 10], "fore_r": [38, -78], "hand_r": [0, 0, 60], "hips_at": [0, -0.12, 0], "leg_l": [34, 9], "leg_r": [4, 12], "shin_l": 48, "shin_r": 40}
	var high := {"spine": [-8, 4], "chest": [-10, 10], "head": [-6, -8], "arm_r": [122, 8], "fore_r": [26, -78], "hand_r": [0, 0, 10]}
	var clip := Clip.make(0.75, [[0.0, {}], [0.17, low], [0.27, high, "in"], [0.5, high], [0.75, {}]])
	return Move.new("Olive Oil", "Flicks a blob of it out of the pan. Nobody keeps their feet in it, and it burns.") \
		.time(0.75, 0.55).with({"cooldown": 8.0, "reach": 14.0, "reach_min": 2.0, "icon": "OIL", "walk": 0.4, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void:
			(c.f.get_meta("full") as Node3D).visible = true
			c.voice("trick")) \
		.at(0.25, func(c: Cast) -> void:
			(c.f.get_meta("full") as Node3D).visible = false
			var from := c.f.muzzle(0.55, 0.3) + Vector3.UP * 0.35 * c.f.size()
			var to := Kit.aim_floor(c, 15.0)
			var g := 17.0
			var t := clampf(from.distance_to(to) / 10.5, 0.62, 1.35)
			var way := (to - from) / t + Vector3.UP * 0.5 * g * t
			var oil := Oil.spill(c)
			c.shoot({"from": from, "dir": way, "speed": way.length(), "gravity": g, "life": 3.5, "radius": 0.45, "made": _blob, "trail": false, "color": Oil.GOLD, "on_tick": _drip.bind(oil),
				"on_end": func(cast: Cast, at: Vector3) -> void:
					if not is_instance_valid(oil):
						return
					oil.pop(at)
					cast.blast({"at": at, "radius": 2.4, "dmg": 4.0, "knock": 4.0, "melee": false, "key": "pop", "tag": "oil", "sound": "splash"})})
			c.fx().burst(from, {"count": 14, "dir": way.normalized(), "spread": 30.0, "speed": 7.0, "color": Color(0.8, 0.52, 0.03, 0.9), "add": false, "size": 0.12, "life": 0.5, "gravity": 14.0, "grow": 0.5})
			c.f.body.squash(0.18)
			c.sound("splash", -3.0, 1.3)
			c.sound("whoosh", -3.0, 0.8)) \
		.after(func(c: Cast) -> void: (c.f.get_meta("full") as Node3D).visible = false)


static var _wobble: Shader


static func _blob() -> Node3D:
	if _wobble == null:
		_wobble = Shader.new()
		_wobble.code = "shader_type spatial; render_mode depth_prepass_alpha;\nvoid vertex() { float w = sin(VERTEX.x * 9.0 + TIME * 13.0) * sin(VERTEX.y * 8.0 - TIME * 11.0) + 0.7 * sin(VERTEX.z * 10.0 + TIME * 9.0); VERTEX += NORMAL * w * 0.055; NORMAL = normalize(NORMAL + 0.25 * vec3(cos(VERTEX.x * 9.0 + TIME * 13.0), cos(VERTEX.y * 8.0 - TIME * 11.0), cos(VERTEX.z * 10.0 + TIME * 9.0))); }\nvoid fragment() { float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = mix(vec3(0.5, 0.3, 0.0), vec3(0.22, 0.12, 0.0), e); EMISSION = vec3(0.7, 0.36, 0.0) * (0.06 + 0.22 * e); ROUGHNESS = 0.05; SPECULAR = 0.85; ALPHA = 0.86; }"
	var m := ShaderMaterial.new()
	m.shader = _wobble
	var n := Node3D.new()
	for k: Array in [[0.34, Vector3.ZERO], [0.19, Vector3(0.1, -0.07, 0.36)], [0.11, Vector3(-0.09, 0.04, 0.62)]]: # The rest of it trails behind.
		var o := Kit.orb(k[0], m)
		o.position = k[1]
		n.add_child(o)
	return n


## Drops fall off the blob and leave their own patches along the way.
static func _drip(s: Shot, dt: float, oil: Variant) -> void:
	var age: float = s.get_meta("age", 0.0) + dt
	s.set_meta("age", age)
	var grown := clampf(0.3 + age * 6.0, 0.0, 1.0) # Pan-sized at first.
	s._look.scale = Vector3(1.0 - 0.08 * sin(age * 19.0), 1.0 + 0.08 * sin(age * 19.0), 1.1 + 0.1 * sin(age * 14.0)) * grown
	var gone: float = s.get_meta("gone", 0.6) + s.velocity.length() * dt
	if gone > 1.25 and is_instance_valid(oil):
		gone = 0.0
		var n: int = s.get_meta("n", 0)
		s.set_meta("n", n + 1)
		oil.drop(s.global_position + Vector3.DOWN * 0.35, Vector3(s.velocity.x * 0.12, -0.5, s.velocity.z * 0.12), 0.38 + 0.14 * absf(sin(n * 2.4 + 1.0)), 0.09)
	s.set_meta("gone", gone)


# --- Rat Pack --------------------------------------------------------------------------------------------------------

func _rat_pack() -> Move:
	var clip := Clip.make(0.55, [[0.0, {}], [0.1, {"spine": -6, "chest": [-6, 14], "arm_l": [150, 20], "fore_l": 60, "fist_l": 0.2, "head": [4, -8]}], [0.18, {"spine": 14, "chest": [12, -14], "arm_l": [70, 0], "fore_l": 4, "fist_l": 0, "head": [-16, 10]}, "in"],
		[0.36, {"spine": 14, "chest": [12, -14], "arm_l": [68, 0], "fore_l": 6, "fist_l": 0, "head": [-16, 10]}], [0.55, {}]])
	return Move.new("Rat Pack", "Three rats scurry about, find somebody each, and burst.") \
		.time(0.55, 0.42).with({"cooldown": 7.0, "reach": 20.0, "reach_min": 2.0, "icon": "RATS", "walk": 0.6, "anim": clip}) \
		.at(0.17, func(c: Cast) -> void:
			for i in 3:
				c.shoot({"made": Props.file.bind("npc/rat", 1.3), "color": Color("b9b4b0"), "trail": false, "dmg": 3.0, "knock": 3.0, "speed": 11.0, "life": 5.0, "bounces": 30, "bounce": 1.0,
					"dir": c.flat().rotated(Vector3.UP, deg_to_rad(65.0 * (1 - i))), "on_tick": _scurry.bind(i), "blast": {"radius": 1.9, "dmg": 4.0, "knock": 9.0, "lift": 0.6}})
			c.sound("whoosh", -4.0))


## This way and that, never quite straight, but always closer to somebody; each rat to somebody else if there are enough people.
static func _scurry(s: Shot, dt: float, i: int) -> void:
	var m: Dictionary = s.get_meta("m") if s.has_meta("m") else {}
	var a := s.cast.arena
	if m.is_empty():
		m.rng = RandomNumberGenerator.new()
		m.rng.seed = hash([s.cast.id, i])
		m.t = 0.0
		m.next = 0.25
		m.off = 0.0
		m.fast = 1.0
		m.prey = null
		s.set_meta("m", m)
	m.t += dt
	if m.t >= m.next: # Changes its mind.
		m.next = m.t + m.rng.randf_range(0.18, 0.5)
		m.off = m.rng.randf_range(-1.8, 1.8)
		m.fast = m.rng.randf_range(0.65, 1.35)
	if not is_instance_valid(m.prey) or not m.prey.alive():
		var from := s.global_position if m.has("had") else s.cast.f.global_position
		var all := a.enemies(s.owner_f)
		all.sort_custom(func(x: Fighter, y: Fighter) -> bool: return x.global_position.distance_squared_to(from) < y.global_position.distance_squared_to(from))
		m.prey = null if all.is_empty() else all[(0 if m.has("had") else i) % all.size()]
		m.had = true
	var want := s.velocity * Vector3(1, 0, 1)
	if m.prey:
		if not m.prey.untouchable(): # Whoever could not be bitten a moment ago can be now.
			s._hits.erase(m.prey.seat)
		var to: Vector3 = (m.prey.global_position - s.global_position) * Vector3(1, 0, 1)
		if to.length() > 0.2:
			want = to.normalized().rotated(Vector3.UP, m.off * clampf((to.length() - 1.0) / 3.5, 0.1, 1.0))
	elif want.length() > 0.1:
		want = want.normalized().rotated(Vector3.UP, m.off * dt * 4.0)
	var have := s.velocity * Vector3(1, 0, 1)
	have = have.normalized() if have.length() > 0.1 else want.normalized()
	var ahead := s.global_position + have * 1.3
	if a.ray(ahead + Vector3.UP * 1.1, ahead + Vector3.DOWN * 4.0).is_empty() and not a.ray(s.global_position + Vector3.UP, s.global_position + Vector3.DOWN).is_empty():
		want = -have.rotated(Vector3.UP, 0.5 if i % 2 == 0 else -0.5) # Not over the edge.
		have = want
	var turn := have.signed_angle_to(want, Vector3.UP)
	have = have.rotated(Vector3.UP, clampf(turn, -dt * 9.0, dt * 9.0))
	s.velocity = have * 11.0 * float(m.fast) + Vector3.UP * s.velocity.y
	Arts.crawl(s, dt, 0.05)
	s._look.rotation = Vector3(sin(m.t * 26.0 + i) * 0.08, sin(m.t * 24.0 + i) * 0.16, 0)
	s._look.position.y = absf(sin(m.t * 22.0 + i)) * 0.07


# --- Tortilla --------------------------------------------------------------------------------------------------------

func _tortilla() -> Move:
	var back := {"spine": [6, 14], "chest": [8, 34], "head": [-8, -40], "arm_r": [78, -52], "fore_r": [92, -70], "hand_r": [0, 0, -10], "fist_r": 0.45, "arm_l": [-16, 26], "fore_l": 60}
	var out := {"spine": [4, -10], "chest": [4, -30], "head": [-6, 32], "arm_r": [82, 26], "fore_r": [4, -80], "hand_r": [0, 0, 40], "fist_r": 0.05, "arm_l": [-10, 34], "fore_l": 50}
	var after := {"spine": [4, -12], "chest": [4, -38], "head": [-6, 38], "arm_r": [80, 52], "fore_r": [8, -80], "hand_r": [0, 0, 30], "fist_r": 0.1, "arm_l": [-10, 34], "fore_l": 50}
	var clip := Clip.make(0.7, [[0.0, {}], [0.18, back], [0.26, out, "in"], [0.34, after], [0.5, after], [0.7, {}]])
	return Arts.wield(Move.new("Tortilla", "Thrown like a frisbee. Wraps somebody up to go.") \
		.time(0.7, 0.52).with({"cooldown": 7.0, "reach": 20.0, "reach_min": 2.0, "icon": "WRAP", "walk": 0.6, "anim": clip}) \
		.at(0.25, func(c: Cast) -> void:
			(c.f.get_meta("dough") as Node3D).visible = false
			c.shoot({"made": Props.tortilla, "color": DOUGH, "trail": false, "dmg": 6.0, "knock": 2.0, "speed": 25.0, "life": 1.1, "radius": 0.5, "word": "WRAPPED", "tag": "wrap", "on_tick": _float})
			c.sound("whoosh", -2.0, 1.25)), "dough", "pan")


## Flat, spinning, leaning a little into the air.
static func _float(s: Shot, dt: float) -> void:
	var age: float = s.get_meta("age", 0.0) + dt
	s.set_meta("age", age)
	s._look.basis = Basis(Vector3.BACK, 0.2 * cos(age * 5.0)) * Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.UP, -age * 24.0)


func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag == "wrap":
		Wrap.around(victim)
	elif tag == "oil":
		Oil.oil_up(f.arena, victim)


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	for v in f.arena.fighters:
		Oil.show_on(v)
		if not v.alive() and v.has_meta("wrap"):
			if is_instance_valid(v.get_meta("wrap")):
				(v.get_meta("wrap") as Node).queue_free()
			v.remove_meta("wrap")


# --- The Giant Rat ---------------------------------------------------------------------------------------------------

func _giant_rat() -> Move:
	var call := {"spine": 2, "chest": [2, -8], "head": [-6, 6], "arm_l": [96, 2], "fore_l": 6, "fist_l": 0.9, "two_l": 0.6, "arm_r": [20, 24], "fore_r": 70}
	var go := {"spine": 14, "chest": [14, 12], "head": [-18, -10], "arm_l": [70, 40], "fore_l": 0, "fist_l": 0, "arm_r": [150, 20], "fore_r": 20}
	var aiming := Clip.make(7.0, [[0.0, {}], [0.14, call], [7.0, call, "line"]])
	var sent := Clip.make(0.8, [[0.0, call], [0.1, go, "in"], [0.55, go], [0.8, {}]])
	return Move.new("The Giant Rat", "Hold to see its way across the room. Let go, and it comes.") \
		.time(1.0, 0.85).with({"reach": 26.0, "reach_min": 3.0, "icon": "RAT KING", "walk": 0.55, "tough": true, "hold": 0.15, "hold_max": 6.0, "anim": aiming}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.set_meta("rat", c)
			c.sound("ult_start", -2.0)) \
		.during(0.02, 0.2, func(c: Cast, _dt: float) -> void:
			if not c.mine() or c.data.has("sent"):
				return
			_aim_rat(c)
			if c.f.bot == null: # Only who is aiming sees it.
				if not c.data.has("lane"):
					c.data.lane = Lane.draw(c.arena)
				c.data.lane.lay(Lane.path(c.arena, c.data.at, c.data.way))) \
		.at(0.21, func(c: Cast) -> void:
			c.data.sent = true
			c.f.body.play(sent)
			c.fx().word("THE GIANT RAT", c.f.top() + Vector3.UP * 0.35, c.f.def.color, 1.4, 0.9)
			Kit2.jam(c, "music/ult_rat_chef", 2.6)
			if c.mine():
				if not c.data.has("at"):
					_aim_rat(c)
				c.arena.tell.rpc(c.f.seat, "rat", c.data.at, c.data.way)) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("lane")):
				(c.data.lane as Node).queue_free()
			if not c.data.has("sent") and c.f.alive(): # Knocked away before letting go: the rat is still there.
				c.f.ult = 100.0)


## Through the place under the reticle, across the view, from the side that is further away. That side is kept while aiming.
static func _aim_rat(c: Cast) -> void:
	var p := c.arena.aim_point(c.f)
	var v := c.f.target
	if is_instance_valid(v) and v.alive(): # Right through somebody near the reticle, unless it is on the floor in front of them.
		var to := (v.global_position - c.f.global_position) * Vector3(1, 0, 1)
		if c.flat().angle_to(to) < 0.12 and ((p - c.f.global_position) * Vector3(1, 0, 1)).length() > to.length() * 0.75:
			p = v.center()
	var flat := (p - c.f.global_position) * Vector3(1, 0, 1)
	p = c.f.global_position + flat.limit_length(40.0) + Vector3.UP * clampf(p.y - c.f.global_position.y, -6.0, 6.0)
	var floor_here := c.arena.ray(p + Vector3.UP * 0.4 - flat.normalized() * 0.3, p + Vector3.DOWN * 14.0 - flat.normalized() * 0.3)
	if floor_here.is_empty():
		p.y = c.f.global_position.y
	else:
		p.y = floor_here.position.y
	if not c.data.has("side"):
		var a: Array = Lane.reach(c.arena, p, c.flat().rotated(Vector3.UP, 1.2))
		var b: Array = Lane.reach(c.arena, p, c.flat().rotated(Vector3.UP, -1.2))
		c.data.side = 1.0 if a[1] >= b[1] else -1.0
	c.data.at = p
	c.data.way = c.flat().rotated(Vector3.UP, 1.2 * c.data.side)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	if what == "fire":
		for o: Node3D in Oil.of(f):
			o.ignite(a)
	elif what == "rat" and f.has_meta("rat") and b.length() > 0.1:
		_send_rat(f.get_meta("rat"), Lane.path(f.arena, a, b))


## Every machine: the ground shakes, a hole opens in the wall, and the rat goes straight along the lane.
static func _send_rat(c: Cast, way: PackedVector3Array) -> void:
	var a := c.arena
	var dir := ((way[-1] - way[0]) * Vector3(1, 0, 1)).normalized()
	var length := Vector2(way[-1].x - way[0].x, way[-1].z - way[0].z).length()
	var lane := Lane.draw(a)
	lane.lay(way)
	lane.fade(RAT_LEAD + length / RAT_SPEED)
	a.fx.dust(way[0], 26, dir)
	Sfx.at("slam", way[0], 0.0, 0.5)
	var rat := Kit2.group([Props.file("npc/giant_rat", 1.9)])
	rat.visible = false
	var th := a.add_thing(c, "%d:rat" % c.id, {"at": way[0], "look": rat, "life": RAT_LEAD + length / RAT_SPEED + 0.05, "tick": func(t: Thing, dt: float) -> void:
			var before := maxf(t.age - dt - RAT_LEAD, 0.0) * RAT_SPEED
			var now := (t.age - RAT_LEAD) * RAT_SPEED
			var beat := int(t.age * 60.0)
			if now < 0.0:
				if beat % 6 == 0:
					a.fx.dust(way[0], 8, dir)
					for w: Variant in a.views:
						w.shake_at(way[0], 0.14)
				return
			if not rat.visible:
				rat.visible = true
				a.fx.explosion(way[0] + Vector3.UP, 1.8, Color("ffb35a"))
				a.fx.debris(way[0] + Vector3.UP)
				Sfx.at("explosion", way[0], 2.0, 0.7)
			var at := _along(way, now / length)
			t.global_transform = Transform3D(Basis.looking_at(dir), at)
			rat.position.y = absf(sin(now * 0.55)) * 0.25
			rat.rotation = Vector3(sin(now * 1.1) * 0.13, 0, sin(now * 0.55) * 0.06)
			a.fx.dust(at - dir, 7, -dir + Vector3.UP * 0.3)
			a.fx.burst(at + Vector3.UP * 1.1, {"count": 5, "dir": -dir, "spread": 6.0, "speed": 5.0, "color": Color(1.5, 1.2, 0.8, 0.5), "size": 0.06, "stretch": 22.0, "life": 0.22, "gravity": 0.0, "box": 1.4})
			if beat % 5 == 0:
				Sfx.at("slam", at, 1.0, 0.7)
				for w: Variant in a.views:
					w.shake_at(at, 0.35)
			if not c.mine():
				return
			var from := _along(way, before / length) + Vector3.UP * 1.3
			var to := at + dir * 2.4 + Vector3.UP * 1.3 # Its nose.
			for v in a.enemies(c.f):
				var near := Geometry3D.get_closest_point_to_segment(v.center(), from, to)
				var gap := v.center() - near
				if Vector2(gap.x, gap.z).length() < Lane.HALF + v.radius() and absf(gap.y) < 2.6:
					var side := gap - dir * gap.dot(dir)
					c.hit(v, {"dmg": 65.0, "knock": 12.0, "orbit": 130.0, "lift": 0.5, "melee": false, "dir": dir + side * Vector3(0.25, 0, 0.25), "word": "RAT!", "sound": "punch_heavy", "key": "rat"})
			if beat % 3 == 0:
				a.whack(c.f, at + Vector3.UP * 0.6, 1.8, {"dmg": 40.0, "dir": dir + Vector3.UP * 0.3, "from_shot": true}),
		"end": func(t: Thing) -> void:
			if t.age > RAT_LEAD + 0.1:
				a.fx.dust(t.global_position, 30, dir)
				a.fx.smoke(t.global_position + Vector3.UP, 2.0, Color(0.6, 0.55, 0.5, 0.5), 16, 0.9)
				Sfx.at("slam", t.global_position, 2.0, 0.6)})
	th.reset_physics_interpolation()


static func _along(way: PackedVector3Array, x: float) -> Vector3:
	var k := clampf(x, 0.0, 1.0) * (way.size() - 1)
	var i := mini(int(k), way.size() - 2)
	return way[i].lerp(way[i + 1], k - i)
