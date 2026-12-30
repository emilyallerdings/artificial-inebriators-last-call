extends "res://src/roster/parts/guest.gd"
## Jerma985, cut out of the green screen footage he gave away: a flat man who shows every camera the right side of himself (FilmBody).
## Everything he does is something he was filmed doing, and everything he says is out of the same clips.

const GREEN := Color("38ff62")
const RANKS := 5 ## The stampede: rows of people...
const FILES := 6 ## ...and how many run side by side.
const RUN := 17.0 ## m/s
const RUSH := 2.5 ## s
const ALL := 985 ## With the tiny ones, who only run along: the big ones do all the hitting.


func setup() -> void:
	guest("JERMA985", "Shot on location in front of a green screen.", "Trickster", Weight.MEDIUM, GREEN, 1.8, 0.42)
	sounds = {"punch": "sfx/jerma/smack", "punch_heavy": "sfx/jerma/wallop", "jump": "sfx/jerma/hup"}
	tough = 150.0
	attack = [_shout()]
	special = Arts.shout(_gas(), "GAS", 0.0, 1.0)
	trick = _wheel()
	power = Arts.shout(_loot(), "LOOT GET", 0.0, 1.0)
	gadget = Arts.shout(_peep(), "PEEP THE HORROR", 0.0, 1.2)
	ult = Arts.shout(Arts.ult(_stampede()), "985 OF HIM", 0.0, 1.4)
	for m: Move in attack + [special, trick, power, gadget]: # Whoever these kill falls down on the spot.
		m.drops = true


func make_body() -> Body:
	return FilmBody.new()


const PowerGlow := preload("res://src/roster/parts/power_glow.gd")
const Laughing := preload("res://src/roster/parts/laughing.gd")
const Bleeding := preload("res://src/roster/parts/bleeding.gd")
const FOODS := {"Coffee": Color("2aa4ff"), "Cheetos": Color("ff5a00"), "Chicken": Color("48ff3a")} ## Everything about a food is in its colour: fast, strong, healthy.


## What he ate shows for as long as it works: he burns in its colour, a ring on the floor runs down, two of it circle him and tiny ones
## float up all round him.
func dress(f: Fighter, _body: Body) -> void:
	var rings := {}
	var all_bits := {}
	for food: String in FOODS:
		PowerGlow.on(f, food, FOODS[food])
		var ring := Node3D.new()
		for i in 2:
			var one: Node3D = {"Coffee": _coffee, "Cheetos": _cheetos, "Chicken": _chicken}[food].call()
			one.position = Vector3(0.85 if i else -0.85, 0, 0)
			one.scale = Vector3.ONE * 0.85
			ring.add_child(one)
		ring.visible = false
		f.add_child(ring)
		rings[food] = ring
		var bits := _bits(food)
		f.add_child(bits)
		all_bits[food] = bits
	f.set_meta("rings", rings)
	f.set_meta("bits", all_bits)


## Tiny ones of a food that rise around him, turn and fade out.
static func _bits(food: String) -> GPUParticles3D:
	if not _tiny.has(food):
		var whole: Node3D = {"Coffee": _coffee, "Cheetos": _cheetos, "Chicken": _chicken}[food].call()
		var paints := {} # One surface for each colour.
		for n: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			var mat: Material = n.material_override
			if not paints.has(mat):
				paints[mat] = SurfaceTool.new()
			paints[mat].append_from(n.mesh, 0, n.transform)
		var mesh := ArrayMesh.new()
		for mat: StandardMaterial3D in paints:
			paints[mat].commit(mesh)
			var faint: StandardMaterial3D = mat.duplicate()
			faint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			faint.vertex_color_use_as_albedo = true
			mesh.surface_set_material(mesh.get_surface_count() - 1, faint)
		whole.free()
		_tiny[food] = mesh
	var p := GPUParticles3D.new()
	p.draw_pass_1 = _tiny[food]
	p.amount = 26
	p.lifetime = 1.7
	p.local_coords = true
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 1.0
	m.emission_ring_inner_radius = 0.45
	m.emission_ring_height = 0.9
	m.direction = Vector3.UP
	m.spread = 12.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.ZERO
	m.orbit_velocity_min = 0.0
	m.orbit_velocity_max = 0.0
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -200.0
	m.angular_velocity_max = 200.0
	m.scale_min = 0.24
	m.scale_max = 0.42
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	m.color_ramp = ramp
	p.process_material = m
	p.position.y = 0.55
	return p


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	_powered(f)


func wiped(f: Fighter) -> void:
	super(f)
	if f.has_meta("rings"):
		_powered(f)


func _powered(f: Fighter) -> void:
	var shine := Color.BLACK
	var much := 0.0
	for food: String in FOODS:
		var ring: Node3D = f.get_meta("rings")[food]
		var on := f.alive() and f.has_buff(food) and not f.flag("unseen") and f.shut_in() < 0
		ring.visible = on
		var bits: GPUParticles3D = f.get_meta("bits")[food]
		if bits.emitting != on:
			bits.emitting = on
		bits.visible = f.alive() and not f.flag("unseen")
		if not on:
			continue
		var left: float = f.buffs[food].left
		var gone: float = float(f.buffs[food].full) - left
		ring.position.y = f.def.height * 0.62 * f.size() + 0.12 * sin(gone * 3.0)
		ring.rotation.y = gone * 3.4
		ring.scale = Vector3.ONE * f.size() * maxf(smoothstep(0.55, 0.95, gone) * smoothstep(0.0, 0.3, left), 0.01) # After he has held it up.
		for one: Node3D in ring.get_children():
			one.rotation.y = -gone * 5.0
		shine = FOODS[food]
		much = minf(gone * 4.0, 1.0) * (1.0 if left > 1.3 or sin(left * 27.0) > -0.2 else 0.35)
		if Engine.get_physics_frames() % 5 == 0 and Vector2(f.velocity.x, f.velocity.z).length() > 5.0:
			f.body.ghost(f.arena.fx, shine, 0.3)
	if f.body is FilmBody:
		(f.body as FilmBody).power(shine, much)


const VOWELS := [["aa", Color("ff4a30"), 7.0], ["ee", Color("ffd52e"), 15.0], ["oo", Color("35b4ff"), 4.0]] ## Sound, colour, how it trembles.
const VOICE := 10.0 ## Metres.
const VOICE_FAST := 25.0 ## m/s
const VOICE_WIDE := 25.0 ## Degrees to each side.
const VOICE_DMG := 0.8 ## A letter, nine of them in all.
const JUNGLE_DMG := 5.0 ## A ring, three of them.
const SHOUT_EVERY := 2.2 ## Seconds from the start of one to the start of the next. It takes 1.3 to say.
const SAYS := [0.0, 0.42, 0.84] ## When AA, EE and OO begin.
const JUNGLE := 0.2 ## How often something else comes out of his mouth, instead of all three...
const JUNGLE_FAR := 14.0
const JUNGLE_WIDE := 33.0
const LEAF := Color("4fd12e")


## The basic attack: one click is all of AA, EE, OO, three letters of each, which fly off in a cone, growing, and hit whoever they reach when
## they reach them. Or it is all of AUDIO JUNGLE: three big rings on the same beats.
func _shout() -> Move:
	const SECS := 1.34
	var parts := []
	for i in 3:
		var to: float = SAYS[i + 1] if i < 2 else SECS
		parts.append(["point", SAYS[i], to, SAYS[i] + 0.09])
	var m := blow("AA EE OO", "Shouts AA, EE and OO at people. Once in a while it is AUDIO JUNGLE instead, which is much bigger.", "AAEEOO", SECS, SECS - 0.06, VOICE, FilmClip.cut(SECS, parts), {"lunge": 0.0, "walk": 0.75, "cooldown": SHOUT_EVERY}) \
		.at(0.0, func(c: Cast) -> void: c.data.jungle = c.rng.randf() < JUNGLE) \
		.at(0.05, func(c: Cast) -> void:
			if c.data.jungle:
				c.sound("jungle", 5.0)
				c.fx().word("AUDIO JUNGLE", c.f.top() + Vector3.UP * 0.5, LEAF, 1.5, 1.3))
	for i in 3:
		m.at(SAYS[i] + 0.05, func(c: Cast) -> void:
			c.f.body.squash(0.07)
			if not c.data.jungle:
				c.sound(VOWELS[i][0], 2.0)
				return
			for w: Variant in c.arena.views:
				w.shake_at(c.f.center(), 0.35)
			c.fx().burst(_mouth(c) + c.aim() * 1.2, {"count": 30, "dir": c.aim(), "spread": 32.0, "speed": 17.0, "color": Color("2f8f22"), "add": false, "size": 0.17, "life": 1.0, "gravity": 5.0, "drag": 1.5}))
		for k in 3:
			m.at(SAYS[i] + 0.07 + k * 0.09, func(c: Cast) -> void:
				if not c.data.jungle:
					_wave(c, i, k, false)
				elif k == 0:
					_wave(c, i, i, true))
	return m


static func _mouth(c: Cast) -> Vector3:
	return c.f.muzzle(0.3, 0.0) + Vector3.UP * 0.25


static func _wave(c: Cast, i: int, k: int, jungle: bool) -> void:
	var mouth := _mouth(c)
	var way := (c.arena.aim_point(c.f, JUNGLE_FAR if jungle else VOICE) - mouth).normalized()
	var right := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.98 else Vector3.RIGHT
	var up := right.cross(way)
	var reach := JUNGLE_FAR if jungle else VOICE
	var angle := deg_to_rad(JUNGLE_WIDE if jungle else VOICE_WIDE)
	var color: Color = LEAF if jungle else VOWELS[i][1]
	var look := Node3D.new()
	var shapes := []
	for echo in 2: # And a fainter one close behind.
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/fx/shaders/voice_wave.gdshader")
		mat.set_shader_parameter("color", color)
		mat.set_shader_parameter("shiver", VOWELS[i][2])
		mat.set_shader_parameter("bars", 1.0 if jungle else 0.0)
		mat.set_shader_parameter("fade", 0.0)
		var n := Kit2.part(_bars() if jungle else _letter(i), mat)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		look.add_child(n)
		shapes.append([n, mat, echo * 0.55])
	var stop := c.arena.ray(mouth, mouth + way * reach)
	var far := reach if stop.is_empty() else mouth.distance_to(stop.position)
	var last := k == 2 and i == 2
	var o := {"dmg": JUNGLE_DMG if jungle else VOICE_DMG, "knock": (15.0 if last else 4.0) if jungle else (9.0 if last else 1.0), "lift": 0.35 if last else 0.1, "stun": 0.3 if jungle else 0.2, "melee": false, "key": "v%d" % (i * 3 + k),
		"flurry": not last, "tint": color, "sound": "sfx/jerma/wallop" if k == 2 or jungle else ("sfx/jerma/smack" if k == 0 else "")}
	if c.mine() and (k == 0 or jungle):
		c.arena.whack(c.f, mouth + way * far * 0.5, 5.0 if jungle else 3.5, o)
	c.thing({"at": mouth, "life": reach / VOICE_FAST, "look": look, "tick": func(t: Thing, _dt: float) -> void:
		var front := t.age * VOICE_FAST
		for s: Array in shapes:
			var on: float = front - s[2]
			s[0].visible = on > 1.3 and on < far # Not before it is clear of him.
			var half := (0.10 + on * tan(angle)) * (0.95 if jungle else 0.8)
			var lift := maxf(half * 1.05 - 1.35, 0.0) if way.y > -0.35 else 0.0 # It rolls along the floor instead of sinking into it.
			s[0].position = way * on + Vector3.UP * lift
			s[0].basis = Basis(right * half, up * half, -way * half)
			s[1].set_shader_parameter("age", t.age)
			s[1].set_shader_parameter("fade", smoothstep(1.3, 2.6, on) * pow(clampf(1.0 - on / reach, 0.0, 1.0), 0.6) * (0.95 if s[2] == 0.0 else 0.35))
		if not c.mine():
			return
		for v in c.arena.targets(c.f):
			var d := v.center() - mouth
			var near := d.length() - v.radius()
			if near > front or near < front - 1.6 or (d.length() > 1.2 and way.angle_to(d) > angle + atan(v.radius() / d.length())):
				continue
			if not c.arena.wall_between(mouth, v.center()):
				var h := o.duplicate()
				h.dir = way
				c.hit(v, h)})


## An A, an E or an O, two high, bent out of a tube.
static func _letter(i: int) -> ArrayMesh:
	if _letters.is_empty():
		var o := []
		for k in 97:
			o.append(Vector2(sin(k * TAU / 96.0) * 0.78, cos(k * TAU / 96.0)))
		for lines: Array in [[[Vector2(-0.8, -1), Vector2(0, 1), Vector2(0.8, -1)], [Vector2(-0.52, -0.3), Vector2(0.52, -0.3)]],
				[[Vector2(0.62, 1), Vector2(-0.62, 1), Vector2(-0.62, -1), Vector2(0.62, -1)], [Vector2(-0.62, 0.03), Vector2(0.45, 0.03)]], [o]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for line: Array in lines:
				for n in line.size() - 1:
					_pipe(st, line[n], line[n + 1], 0.055, line.size() < 9)
			_letters.append(st.commit())
	return _letters[i]


## A straight piece of tube in the plane of the letter, in short steps so that it can tremble, with round ends that fill the corners.
static func _pipe(st: SurfaceTool, a: Vector2, b: Vector2, r: float, ends := true) -> void:
	var along := (b - a).normalized()
	var side := Vector3(-along.y, along.x, 0)
	var rings := [[-0.95 * r, 0.3 * r], [-0.6 * r, 0.8 * r]] if ends else []
	var steps := maxi(int(a.distance_to(b) / 0.05), 1)
	for n in steps + 1:
		rings.append([a.distance_to(b) * n / steps, r])
	if ends:
		rings.append([a.distance_to(b) + 0.6 * r, 0.8 * r])
		rings.append([a.distance_to(b) + 0.95 * r, 0.3 * r])
	for n in rings.size() - 1:
		for k in 12:
			var q := []
			for p: Array in [[n, k], [n, k + 1], [n + 1, k + 1], [n + 1, k]]:
				var out := side * cos(p[1] * TAU / 12.0) + Vector3.BACK * sin(p[1] * TAU / 12.0)
				var mid: Vector2 = a + along * rings[p[0]][0]
				q.append([Vector3(mid.x, mid.y, 0) + out * rings[p[0]][1], out])
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[j][1])
				st.add_vertex(q[j][0])


## A ring of forty bars that point outwards.
static func _bars() -> ArrayMesh:
	if _ring == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 40:
			var a := (k + 0.5) * TAU / 40.0
			var out := Vector2(cos(a), sin(a))
			_pipe(st, out * 0.78, out * 0.97, 0.03)
		_ring = st.commit()
	return _ring


# --- Gas -------------------------------------------------------------------------------------------------------------

const GAS := 5.0 ## Metres around where he stood.
const GAS_LASTS := 5.5
const GAS_DMG := 2.2 ## Every half second.


## A cloud of nerve gas where he stands. It stays there and doesn't care who made it.
func _gas() -> Move:
	return Arts._move("Gas", "Lets out a cloud of nerve gas. It hurts everybody in it for as long as they stay. Him too.", "GAS", 10.0, 0.7, GAS, FilmClip.of("summon", 0.7), {"walk": 0.5}) \
		.at(0.05, func(c: Cast) -> void: c.sound("gas", 3.0)) \
		.at(0.28, func(c: Cast) -> void:
			var at := Kit2.floor_at(c.arena, c.f.global_position)
			c.sound("hiss", -4.0)
			c.fx().ring(at + Vector3.UP * 0.1, GAS, Color("b8d02a"), 0.5)
			var cloud := Node3D.new()
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://src/fx/shaders/gas.gdshader")
			var puffs := []
			for i in 34:
				var puff := MeshInstance3D.new()
				puff.mesh = _sheet()
				puff.material_override = mat
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				puff.set_instance_shader_parameter("seed", i * 1.73)
				var spot := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * GAS * 0.86 * sqrt((i + 0.5) / 34.0) + Vector3.UP * (0.45 + 1.5 * fposmod(i * 0.618, 1.0))
				puffs.append([puff, spot, 1.25 + 0.75 * fposmod(i * 0.37, 1.0)])
				cloud.add_child(puff)
			c.thing({"at": at, "life": GAS_LASTS, "look": cloud, "tick": func(t: Thing, _dt: float) -> void:
				var out := 1.0 - pow(1.0 - minf(t.age / 0.7, 1.0), 3.0)
				mat.set_shader_parameter("age", t.age)
				mat.set_shader_parameter("level", minf(t.age / 0.25, 1.0) * clampf((GAS_LASTS - t.age) / 0.9, 0.0, 1.0))
				for p: Array in puffs:
					p[0].position = p[1] * Vector3(out, 1.0, out) + Vector3(sin(t.age * 0.8 + p[2] * 9.0), sin(t.age * 1.1 + p[2] * 5.0) * 0.5, cos(t.age * 0.7 + p[2] * 7.0)) * 0.3
					p[0].scale = Vector3.ONE * p[2] * (0.4 + 0.6 * out)
				var beat := int(t.age / 0.5)
				if beat <= int(t.mem.get("beat", 0)):
					return
				t.mem.beat = beat
				var child := c.arena.bystander
				if c.mine() and child and child.here and absf(child.global_position.y - at.y) < 2.5 and Vector2(child.global_position.x - at.x, child.global_position.z - at.z).length() < GAS:
					c.hit(child, {"key": "gas%d" % beat})
				for v in c.arena.fighters:
					var d := v.global_position - at
					if not v.alive() or Vector2(d.x, d.z).length() > GAS + v.radius() * 0.5 or d.y < -1.5 or d.y > 3.0:
						continue
					if v == c.f:
						c.arena.harm(v, GAS_DMG, {"q": true, "k": Vector3.ZERO, "st": 0.0})
					elif v in c.arena.enemies(c.f):
						c.hit(v, {"dmg": GAS_DMG, "knock": 0.0, "stun": 0.0, "melee": false, "quiet": true, "flurry": true, "key": "gas%d" % beat, "dir": Vector3.UP})
					else:
						continue
					c.fx().burst(v.center(), {"count": 5, "speed": 1.5, "color": Color(0.7, 0.82, 0.16, 0.6), "add": false, "size": 0.16, "life": 0.5, "gravity": -2.0})
					if (beat + v.seat) % 3 == 0:
						Sfx.at("sfx/jerma/cough", v.center(), -3.0, [1.2, 0.86, 1.36, 0.76, 1.0, 1.1, 1.5, 0.92][v.seat % 8])}))


static func _sheet() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	return _quad


## A real cartwheel, filmed at great personal risk, through whoever stands there.
func _wheel() -> Move:
	return Arts._move("Cartwheel", "Cartwheels through people. He was sure he would get hurt doing this one.", "WHEEL", 6.5, 0.85, 8.0, FilmClip.of("wheel", 0.85), {"walk": 0.0, "tough": true, "turn": false}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.way = c.flat()
			c.sound("grunt", 1.0)
			c.sound("dash", -6.0)) \
		.during(0.05, 0.66, func(c: Cast, _dt: float) -> void:
			c.dash(c.data.way * 14.0, 0.1, false)
			c.melee({"dmg": 11.5, "knock": 13.0, "lift": 0.5, "reach": 2.0, "arc": 200.0, "key": "wheel", "dir": c.data.way, "sound": "sfx/jerma/wallop"}) # Once each: he is past them at once.
			if int(c.t * 60.0) % 4 == 0:
				c.fx().dust(c.f.global_position, 2, -c.data.way))


# --- Loot Get ----------------------------------------------------------------------------------------------------------

const OPENS := 0.62 ## When the lid flies off.
const BLOOD := Color("7d0410")
const FOOD_LASTS := 7.0
static var _foil: NoiseTexture2D
static var _letters: Array[ArrayMesh] = []
static var _ring: ArrayMesh
static var _tiny := {} ## Food -> all of it in one mesh, for particles.
static var _quad: QuadMesh
static var _small: ShaderMaterial ## The tiny ones of the 985...
static var _lots := {} ## ...and where they run around a big one.
const SPILL := 4.0 ## Metres around the cube.


## Kneels down at a cube covered in silver foil. Three things to eat, or not.
func _loot() -> Move:
	return Arts._move("Loot Get", "Opens a dork cube. Coffee: faster. Cheetos: hits harder. Chicken: heals and protects. Or there's blood in the box.", "LOOT", 9.0, 1.45, 5.0,
			FilmClip.cut(1.45, [["open", 0.0, OPENS], ["get", OPENS, 1.45]]), {"walk": 0.0, "turn": false}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.loot = ["coffee", "cheetos", "chicken", "blood"][c.rng.randi_range(0, 3)]
			var cube := _cube()
			c.arena.add_child(cube)
			cube.global_position = Kit2.floor_at(c.arena, c.f.global_position + c.flat() * 0.85)
			cube.rotation.y = c.f.intent.yaw
			c.data.cube = cube
			c.fx().burst(cube.global_position + Vector3.UP * 0.3, {"count": 14, "speed": 4.0, "color": Color("dfe6f2"), "size": 0.1, "life": 0.4, "gravity": 2.0})
			c.sound("drink_appears", -4.0)) \
		.during(0.0, OPENS, func(c: Cast, _dt: float) -> void: # It shakes harder the nearer he gets.
			var cube: Node3D = c.data.cube
			cube.scale = Vector3.ONE * smoothstep(0.0, 0.14, c.t)
			cube.rotation.z = sin(c.t * 55.0) * 0.09 * smoothstep(0.25, OPENS, c.t)) \
		.at(OPENS, _open) \
		.during(OPENS, 1.45, func(c: Cast, _dt: float) -> void:
			var k := (c.t - OPENS) / 0.83
			var lid: Node3D = c.data.cube.get_node("Lid")
			lid.position = Vector3(0.0, 0.62 + k * 3.4 - k * k * 3.0, -k * 1.3)
			lid.rotation.x = -k * 9.0
			if c.data.has("food"):
				var food: Node3D = c.data.food
				var from: Vector3 = c.data.cube.global_position + Vector3.UP * 0.4
				food.global_position = from.lerp(c.f.global_position + c.flat() * 0.72 + Vector3.UP * 1.18, smoothstep(0.0, 0.75, k))
				food.rotation.y = c.t * 5.0) \
		.after(func(c: Cast) -> void:
			for what: String in ["cube", "food"]:
				if c.data.has(what):
					c.fx().burst(c.data[what].global_position + Vector3.UP * 0.2, {"count": 8, "speed": 3.0, "color": Color("dfe6f2"), "size": 0.08, "life": 0.3})
					c.data[what].queue_free()
					c.data.erase(what))


func _open(c: Cast) -> void:
	c.sound("lid", 0.0)
	var over := c.f.top() + Vector3.UP * 0.5
	if c.data.loot == "blood":
		_spill(c)
		c.fx().word("THERE'S BLOOD IN THE BOX", over, Color("ff2a3a"), 1.15, 1.2)
		return
	var food: Node3D = {"coffee": _coffee, "cheetos": _cheetos, "chicken": _chicken}[c.data.loot].call()
	c.arena.add_child(food)
	food.global_position = c.data.cube.global_position + Vector3.UP * 0.4
	c.data.food = food
	c.sound(c.data.loot, 3.0) # He says what it is.
	match c.data.loot:
		"coffee":
			c.f.buff("Coffee", FOOD_LASTS, {"speed": 1.4, "quick": 1.3, "haste": 1.35, "color": FOODS.Coffee})
			c.fx().word("COFFEE", over, FOODS.Coffee, 1.2, 1.0)
			c.sound("sip", -7.0)
		"cheetos":
			c.f.buff("Cheetos", FOOD_LASTS, {"damage": 1.35, "knock": 1.2, "color": FOODS.Cheetos})
			c.fx().word("CHEETOS", over, FOODS.Cheetos, 1.2, 1.0)
			c.sound("munch", -7.0)
		"chicken":
			c.f.buff("Chicken", FOOD_LASTS, {"taken": 0.7, "color": FOODS.Chicken})
			c.fx().word("CHICKEN", over, FOODS.Chicken, 1.2, 1.0)
			c.sound("munch", -7.0, 0.8)
			if c.arena.host():
				c.arena.set_health.rpc(c.f.seat, minf(c.f.health + 25.0, c.f.def.max_health()))
	c.fx().burst(c.data.cube.global_position + Vector3.UP * 0.5, {"count": 26, "speed": 7.0, "dir": Vector3.UP, "spread": 40.0, "color": Color("ffe9a0"), "size": 0.12, "life": 0.7, "gravity": 6.0})


## All over him, all over the floor, and all over whoever came to see what he got.
func _spill(c: Cast) -> void:
	var at: Vector3 = c.data.cube.global_position + Vector3.UP * 0.5
	c.blast({"at": at, "radius": SPILL, "dmg": 15.0, "knock": 16.0, "lift": 0.5, "melee": false, "key": "blood", "tint": Color("b00a18"), "sound": "sfx/jerma/splat"})
	if c.arena.host():
		c.arena.harm(c.f, 10.0)
	c.sound("gush", -3.0) # Under his voice.
	c.sound("blood", 3.0)
	if c.f.body is FilmBody:
		(c.f.body as FilmBody).stain(7.0)
	c.f.body.squash(-0.25)
	for w: Variant in c.arena.views:
		w.shake_at(at, 0.4)
	c.fx().burst(at, {"count": 90, "speed": 11.0, "dir": Vector3.UP, "spread": 75.0, "color": BLOOD, "add": false, "size": 0.2, "life": 1.0, "gravity": 20.0, "grow": 0.5})
	c.fx().burst(at, {"count": 40, "speed": 15.0, "dir": Vector3.UP, "spread": 50.0, "color": Color("b00a18"), "add": false, "size": 0.1, "stretch": 5.0, "life": 0.8, "gravity": 22.0})
	c.fx().ring(at, SPILL, Color("b00a18"), 0.35)
	var pools := Node3D.new()
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://src/fx/shaders/puddle.gdshader")
	c.thing({"at": at, "life": 7.0, "look": pools, "tick": func(t: Thing, _dt: float) -> void:
		pools.scale = Vector3(1, 1, 1) * maxf(minf(smoothstep(0.0, 0.5, t.age), t.life / 0.8), 0.01)})
	for i in 13:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (0.2 + 0.24 * i)
		var spot := Kit2.floor_at(c.arena, at + way + Vector3.UP * 0.3, 3.0)
		var pool := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2.ONE * c.rng.randf_range(0.9, 2.2) * (1.0 - i * 0.035)
		pool.mesh = sheet
		pool.material_override = wet
		pool.set_instance_shader_parameter("seed", i * 1.9)
		pools.add_child(pool)
		pool.position = spot - at + Vector3.UP * (0.012 + i * 0.0007)
		pool.scale.z = c.rng.randf_range(0.6, 1.0)
		pool.rotation.y = i * 1.3


static func _cube() -> Node3D:
	var foil := Kit.matte(Color("8e96a4"), 0.3)
	foil.metallic = 0.5
	foil.metallic_specular = 0.9
	foil.normal_enabled = true
	foil.normal_scale = 1.6
	foil.normal_texture = _creases()
	var seam := Kit.matte(Color("e4e9f2"), 0.25)
	var n := Kit2.group([Kit2.part(_block(Vector3(0.62, 0.56, 0.62)), foil, Vector3(0, 0.28, 0))])
	for i in 7: # Crinkles.
		n.add_child(Kit2.part(_block(Vector3(0.012, 0.5 - 0.05 * (i % 3), 0.008)), seam, Vector3(-0.26 + 0.085 * i, 0.28, 0.312 if i % 2 else -0.312), Vector3(0, 0, -16.0 + 27.0 * (i % 3))))
	n.add_child(Kit2.part(_block(Vector3(0.56, 0.02, 0.56)), Kit.matte(Color("15161a"), 1.0), Vector3(0, 0.556, 0))) # Dark inside.
	var lid := Kit2.group([Kit2.part(_block(Vector3(0.68, 0.1, 0.68)), foil), Kit2.part(_block(Vector3(0.7, 0.02, 0.09)), seam, Vector3(0, 0.05, 0))])
	lid.name = "Lid"
	lid.position.y = 0.6
	n.add_child(lid)
	return n


## Foil that somebody pressed on by hand: flat bits that all face a little differently.
static func _creases() -> Texture2D:
	if _foil == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.frequency = 0.035
		_foil = NoiseTexture2D.new()
		_foil.width = 256
		_foil.height = 256
		_foil.noise = n
		_foil.as_normal_map = true
		_foil.bump_strength = 6.0
	return _foil


static func _block(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _coffee() -> Node3D:
	return Kit2.group([Kit2.part(Kit2.tube(0.1, 0.135, 0.34), Kit.matte(Color("f3efe6"), 0.6)), Kit2.part(Kit2.tube(0.118, 0.132, 0.14), Kit.matte(Color("7a4a26"), 0.8), Vector3(0, 0.0, 0)),
		Kit2.part(Kit2.tube(0.143, 0.137, 0.035), Kit.matte(Color("2b2320"), 0.4), Vector3(0, 0.185, 0))])


## A handful of orange puffs.
static func _cheetos() -> Node3D:
	var n := Node3D.new()
	var dust := Kit.matte(Color("ff7a12"), 0.95)
	for i in 11:
		var puff := Kit2.part(Kit2.ball(0.05), dust, Vector3(sin(i * 2.4), cos(i * 1.7) * 0.7, cos(i * 2.4)) * (0.05 + 0.014 * i), Vector3(i * 47.0, i * 83.0, i * 29.0))
		puff.scale = Vector3(0.9, 0.9, 2.6 - 0.1 * (i % 5))
		n.add_child(puff)
	return n


static func _chicken() -> Node3D:
	var skin := Kit.matte(Color("b8661f"), 0.45)
	var bone := Kit.matte(Color("f4ead2"), 0.6)
	var meat := Kit2.part(Kit2.ball(0.15), skin, Vector3(0, 0.1, 0))
	meat.scale = Vector3(1, 1.25, 0.92)
	return Kit2.group([meat, Kit2.part(Kit2.tube(0.035, 0.1, 0.16), skin, Vector3(0, -0.08, 0)), Kit2.part(Kit2.tube(0.026, 0.026, 0.18), bone, Vector3(0, -0.2, 0)),
		Kit2.part(Kit2.ball(0.042), bone, Vector3(0.03, -0.3, 0)), Kit2.part(Kit2.ball(0.042), bone, Vector3(-0.03, -0.3, 0))])


# --- Peep the Horror ---------------------------------------------------------------------------------------------------

const SHOWN := 0.5 ## From here it can be seen...
const PICKS := 1.7 ## ...until here. Then it picks one of those who looked, or him.
const LAUGHS := 2.0
const HORROR_DMG := 40.0
static var _LAUGH := Clip.make(0.36, [[0.0, {"spine": 30, "chest": 22, "head": [-6, 0, 6], "arm_l": [46, -20], "arm_r": [46, -20], "fore_l": 96, "fore_r": 96, "leg_l": [30, 10], "leg_r": [16, 10], "shin_l": 44, "shin_r": 38, "hips_at": [0, -0.12, 0]}],
	[0.18, {"spine": 20, "chest": 8, "head": [-26, 0, -6], "arm_l": [50, -16], "arm_r": [50, -16], "fore_l": 104, "fore_r": 104, "leg_l": [26, 10], "leg_r": [14, 10], "shin_l": 36, "shin_r": 32, "hips_at": [0, -0.07, 0]}, "line"],
	[0.36, {"spine": 30, "chest": 22, "head": [-6, 0, 6], "arm_l": [46, -20], "arm_r": [46, -20], "fore_l": 96, "fore_r": 96, "leg_l": [30, 10], "leg_r": [16, 10], "shin_l": 44, "shin_r": 38, "hips_at": [0, -0.12, 0]}, "line"]], {"loop": true, "aims": false})


## Holds a lump of flesh over his head. Whoever looks at it laughs until they can't stand. Then it picks one of them all, him too: if nobody looks
## it can only be him.
func _peep() -> Move:
	var m: Move = Arts._move("Peep the Horror", "Holds up the horror. Whoever looks at it laughs for 2 seconds. Then one of them, or he himself, takes 40 damage. If nobody looks, he does.", "HORROR", 20.0, 2.1, 30.0,
			FilmClip.cut(2.1, [["summon", 0.0, 0.8]]), {"walk": 0.0, "tough": true}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.saw = []
			c.sound("peep", 4.0)) \
		.at(0.3, func(c: Cast) -> void:
			var ball := Kit2.ball(0.6)
			ball.radial_segments = 128
			ball.rings = 64
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://src/fx/shaders/meat.gdshader")
			c.data.meat = Kit2.part(ball, mat)
			c.data.meat.position = c.f.global_position + Vector3.UP * 2.0
			c.arena.add_child(c.data.meat)
			c.sound("squelch", -5.0) # Under his voice.
			c.thing({"at": c.f.global_position, "life": 2.1 + LAUGHS, "tick": func(t: Thing, _dt: float) -> void: _giggle(c, t), "end": func(t: Thing) -> void: _giggle(c, t, true), "gone": func(t: Thing) -> void: _giggle(c, t, true)})) \
		.during(0.3, 2.1, func(c: Cast, _dt: float) -> void:
			var meat: MeshInstance3D = c.data.meat
			var k := smoothstep(0.3, SHOWN, c.t) * smoothstep(2.1, 1.95, c.t)
			meat.global_position = c.f.global_position + Vector3.UP * (c.f.def.height * 1.38 * c.f.size() + sin(c.t * 7.0) * 0.04)
			meat.scale = Vector3(1.0 + 0.08 * sin(c.t * 9.0), 1.0 - 0.08 * sin(c.t * 9.0), 1.0) * maxf(k, 0.01)
			(meat.material_override as ShaderMaterial).set_shader_parameter("age", c.t + c.id)
			if int(c.t * 60.0) % 9 == 0: # It drips.
				c.fx().burst(meat.global_position + Vector3.DOWN * 0.4, {"count": 3, "speed": 1.2, "color": BLOOD, "add": false, "size": 0.09, "life": 0.7, "gravity": 14.0, "box": 0.35})) \
		.at(1.1, func(c: Cast) -> void: c.sound("squelch", -5.0, 0.85)) \
		.during(SHOWN, PICKS, func(c: Cast, _dt: float) -> void:
			if not c.arena.host(): # It decides about everybody, so that all machines agree.
				return
			for v in c.arena.fighters:
				if v != c.f and v.seat not in c.data.saw and v.alive() and _sees(c, v):
					c.data.saw.append(v.seat)
					c.arena.report_hit(c.f, v, {"dmg": 0.0, "knock": 0.0, "stun": LAUGHS, "melee": false, "sound": "", "flurry": true, "buff": ["Laughing", LAUGHS, {"root": true}]}, Vector3.UP, 5, c.id)) \
		.at(PICKS, func(c: Cast) -> void:
			var pool: Array = c.data.saw.filter(func(i: int) -> bool: return c.arena.by_seat(i).alive() and not c.arena.by_seat(i).untouchable() and c.arena.by_seat(i).shut_in() in [-1, c.f.seat])
			if not c.arena.host():
				return
			pool.append(c.f.seat)
			var v := c.arena.by_seat(pool[c.rng.randi_range(0, pool.size() - 1)] if not c.data.has("poor") else c.data.poor)
			if v == c.f:
				c.arena.harm(v, HORROR_DMG, {"t": "horror", "tn": Color("b00a18"), "snd": "sfx/jerma/gush"})
				return
			c.arena.report_hit(c.f, v, {"dmg": HORROR_DMG, "knock": 3.0, "stun": 0.4, "melee": false, "tint": Color("b00a18"), "sound": "sfx/jerma/gush", "tag": "horror", "drops": true}, v.global_position - c.f.global_position, 5, c.id)) \
		.after(func(c: Cast) -> void:
			if c.data.has("meat"):
				c.fx().burst(c.data.meat.global_position, {"count": 26, "speed": 5.0, "color": BLOOD, "add": false, "size": 0.15, "life": 0.7, "gravity": 16.0, "grow": 0.5})
				c.data.meat.queue_free()
				c.data.erase("meat"))
	m.cancel = m.duration
	return m


## Whoever it picked bleeds where everybody can see it, and for a moment it reaches for them.
func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super(f, v, tag)
	if tag == "horror":
		Bleeding.on(v)
		if f.alive():
			f.arena.fx.beam(f.global_position + Vector3.UP * f.def.height * 1.38 * f.size(), v.center(), Color("a00010"), 0.13, 0.45)


## It picked him.
func took(f: Fighter, h: Dictionary) -> void:
	super(f, h)
	if h.a < 0 and h.get("t", "") == "horror":
		Bleeding.on(f)


## Whether it is in front of somebody's eyes: within 45 degrees of where they look, with nothing in between.
static func _sees(c: Cast, v: Fighter) -> bool:
	var it := c.f.global_position + Vector3.UP * c.f.def.height * 1.38 * c.f.size()
	var eye := v.global_position + Vector3.UP * v.def.height * 0.9 * v.size()
	return v.aim().angle_to(it - eye) < deg_to_rad(45.0) and eye.distance_to(it) < 45.0 and not c.arena.wall_between(eye, it)


## Everybody else, for as long as it lasts.
static func _giggle(c: Cast, t: Thing, over := false) -> void:
	for v in c.arena.fighters:
		if v == c.f:
			continue
		if not over and v.alive() and v.has_buff("Laughing") and not v.has_node("Bleeding"):
			Laughing.on(v, "Laughing")
		var on := not over and v.alive() and v.has_buff("Laughing") and v.cast == null and v.state in [Fighter.S.FREE, Fighter.S.HURT]
		if on and v.body.clip != _LAUGH:
			if v.body is FilmBody:
				if not v.body.clip is FilmClip:
					v.body.play(FilmClip.cut(LAUGHS, [["laugh", 0.0, LAUGHS, -1.0, 13.0]]))
			else:
				v.body.play(_LAUGH)
		elif not on and v.body.clip == _LAUGH:
			v.body.stop()
		if on and not t.mem.has(v.seat):
			t.mem[v.seat] = true
			Sfx.at("sfx/jerma/laugh", v.center(), 0.0 if not t.mem.has("track") else -7.0) # The audience. Not as loud again for everybody else.
			t.mem.track = true


# --- 985 of him ------------------------------------------------------------------------------------------------------

const COMING := 0.45 ## Seconds until they are there.


## From the first moment they come and run on their own, whatever happens to him: he may walk, be thrown about or be knocked out.
func _stampede() -> Move:
	return Arts._move("985", "Screams until the rest of him turns up, all 985 of them. They run straight ahead, over everybody.", "985", 0.0, 0.6, 20.0, FilmClip.of("summon", 1.0), {"walk": 1.0}) \
		.at(0.05, func(c: Cast) -> void: c.sound("power", 2.0)) \
		.at(0.0, func(c: Cast) -> void:
			var crowd := Node3D.new()
			var film := FilmBody.open("jerma")
			var looks: Array[ShaderMaterial] = [] # They keep step in four groups, so four pictures at a time will do.
			for i in 4:
				var l := FilmBody.look(film)
				if c.f.body is FilmBody:
					l.set_shader_parameter("shirt", (c.f.body as FilmBody)._mat.get_shader_parameter("shirt"))
				looks.append(l)
			var men := []
			for r in RANKS:
				for k in FILES:
					var at := Vector3((k - (FILES - 1) * 0.5) * 1.5 + c.rng.randf_range(-0.45, 0.45), 0.0, 1.4 + r * 2.1 + c.rng.randf_range(-0.6, 0.6))
					var man := FilmBody.card(looks[(r * 3 + k) % 4], c.rng.randf_range(0.92, 1.06))
					man.rotation.y = PI # The film looks along +Z.
					man.position = at
					man.visible = false
					crowd.add_child(man)
					men.append({"n": man, "rank": r, "y": 0.0, "on": true})
			_tiny_ones(men, c.f)
			c.thing({"at": c.f.global_position, "life": COMING + RUSH, "look": crowd, "stays": true, "tick": func(t: Thing, dt: float) -> void:
				if t.age < 1.0 and c.f.alive() and c.f.body.clip == c.move.anim and Vector2(c.f.velocity.x, c.f.velocity.z).length() > 2.0:
					c.f.body.stop() # He runs instead of sliding along with his arms up.
				if t.age < COMING:
					if c.f.alive():
						t.global_position = c.f.global_position
					return
				if not t.mem.has("way"):
					t.mem.way = c.flat()
					crowd.rotation.y = atan2(-t.mem.way.x, -t.mem.way.z)
					Sfx.at("sfx/jerma/crowd", t.global_position + Vector3.UP, 0.0)
					c.fx().ring(t.global_position + Vector3.UP * 0.1, 6.0, GREEN, 0.5)
				_run(c, t, men, looks, t.mem.way, film, dt),
				"end": func(_t: Thing) -> void:
					for m: Dictionary in men:
						if m.on:
							_vanish(c, m.n)}))


## Everybody who is still missing from the 985, a fraction of his size, all round the big ones: one MultiMesh for each big one, who takes his
## lot along, up steps and out of sight when he hits a wall. The graphics card does their running, so they cost next to nothing.
static func _tiny_ones(men: Array, f: Fighter) -> void:
	if _small == null:
		_small = FilmBody.look(FilmBody.open("jerma"))
		_small.set_shader_parameter("crowd", 12)
	if f.body is FilmBody:
		_small.set_shader_parameter("shirt", (f.body as FilmBody)._mat.get_shader_parameter("shirt"))
	var missing := ALL - men.size()
	for i in men.size():
		var kind := i % 4 # Four crowds are enough, nobody sees that they come again.
		var many := missing / men.size() + (1 if i < missing % men.size() else 0)
		var lot := MultiMeshInstance3D.new()
		lot.multimesh = _lot(kind, many)
		lot.material_override = _small
		lot.custom_aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 2, 5))
		lot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lot.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		lot.layers = 2
		(men[i].n as Node3D).add_child(lot)


static func _lot(kind: int, many: int) -> MultiMesh:
	var id := kind * 100 + many
	if not _lots.has(id):
		var rng := RandomNumberGenerator.new()
		rng.seed = id
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = many
		for k in many:
			var turn := k * 2.4 + rng.randf_range(-0.3, 0.3)
			var out := 0.35 + 1.15 * sqrt((k + rng.randf()) / many)
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.2, 0.42)), Vector3(sin(turn) * out, 0.0, cos(turn) * out * 1.15)))
			mm.set_instance_custom_data(k, Color(rng.randi_range(0, 11), rng.randf(), rng.randf_range(0.0, 0.16), 0))
		_lots[id] = mm
	return _lots[id]


## One tick of all of them: forward, up and down with the floor, gone where a wall is.
static func _run(c: Cast, t: Thing, men: Array, looks: Array[ShaderMaterial], way: Vector3, film: Dictionary, dt: float) -> void:
	t.global_position += way * RUN * dt
	for i in 4:
		FilmBody.turn_to(looks[i], film, "run", int(t.age * 24.0 + i * 3) % 12)
	FilmBody.turn_to(_small, film, "run", int(t.age * 34.0) % 12) # Shorter legs.
	var tick := Engine.get_physics_frames()
	var folk := c.arena.targets(c.f) if c.mine() else []
	for i in men.size():
		var m: Dictionary = men[i]
		if not m.on:
			continue
		var n: MeshInstance3D = m.n
		var at := n.global_position
		if (t.age - COMING) * RUN < m.rank * 2.1: # They all turn up right behind him, one row after another, so a wall further back doesn't matter.
			continue
		if (tick + i) % 4 == 0 or not n.visible:
			if not c.arena.ray(at + Vector3.UP * 1.2, at + Vector3.UP * 1.2 + way * 1.3).is_empty():
				m.on = false
				_vanish(c, n)
				continue
			var floor_ := c.arena.ray(at + Vector3.UP * 1.5, at + Vector3.DOWN * 6.0)
			m.y = floor_.position.y if not floor_.is_empty() else at.y - 1.0
			if not n.visible: # The first look at where he is: now he can be seen.
				n.global_position.y = m.y
				n.visible = true
		n.global_position.y = move_toward(n.global_position.y, m.y, 9.0 * dt)
		for v: Fighter in folk:
			var d := v.global_position - n.global_position
			if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < 0.9 + v.radius():
				var last: bool = m.rank == RANKS - 1
				c.hit(v, {"dmg": 7.5, "knock": 20.0 if last else 2.0, "lift": 0.5 if last else 0.15, "stun": 0.3, "key": "rank%d" % m.rank, "dir": way, "flurry": not last, "sound": "sfx/jerma/smack"})
	if tick % 7 == 0: # Byeah. One of them after the other.
		var who: Dictionary = men[(tick / 7 * 11) % men.size()]
		if who.on and who.n.visible:
			Sfx.at("sfx/jerma/byeah", who.n.global_position + Vector3.UP * 1.6, 1.0, [1.0, 1.25, 0.82, 1.12, 0.72, 1.4, 0.92][tick / 7 % 7])
	if tick % 6 == 0:
		c.arena.fx.dust(t.global_position + way.cross(Vector3.UP) * c.rng.randf_range(-3.5, 3.5) - way * 5.0, 4, -way)
	if c.mine() and tick % 10 == 0:
		c.arena.whack(c.f, t.global_position - way * 3.0 + Vector3.UP, 4.0, {"dmg": 12.0, "knock": 14.0})


static func _vanish(c: Cast, n: MeshInstance3D) -> void:
	if n.visible:
		c.arena.fx.burst(n.global_position + Vector3.UP * 0.9, {"count": 10, "speed": 4.0, "color": GREEN, "size": 0.2, "life": 0.4, "gravity": 0.0, "box": 0.5})
	n.visible = false


# --- Computer players ------------------------------------------------------------------------------------------------

func habits(f: Fighter, b: Bot) -> void:
	var hurt := Bot.life(f) < 0.3
	var crowd := b.around(4.5) > 0
	b.want = {1: 1.5 if crowd and f.health > 45.0 else 0.0, 2: 1.3, 4: 0.3 if hurt and not crowd else (1.0 if crowd else 1.8), 5: 0.1 if f.health < 55.0 else 1.1}
	b.from[1] = Vector2(0.0, 4.5)
	b.from[2] = Vector2(0.0, 8.5)
	b.from[3] = Vector2(2.0, 18.0)
	b.from[4] = Vector2(0.0, 40.0)
	b.from[5] = Vector2(0.0, 28.0)
