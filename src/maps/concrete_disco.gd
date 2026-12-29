extends MapKit
## An illegal party at the bottom of an abandoned cooling tower: a round floor of light, speaker stacks to climb, a ring
## of scaffolding. Gimmick: tiles glow brighter with the build-up, and on the drop the lit ones throw you, while the speakers
## send two sonic booms through the room (parts/sonic_booms.gd). The lights and the smoke are parts/rave_rig.gd.

const Booms := preload("res://src/maps/parts/sonic_booms.gd")
const Rig := preload("res://src/maps/parts/rave_rig.gd")

const LIME := Color("a8ff3a")
const VIOLET := Color("9a4dff")
const CYAN := Color("2fe6ff")
const HOT := Color("ff2f7a")
const UP := 4.6
const R := 19.0
const EVERY := 16.0
const DROP := 11.4
const BEATS := 2.5 ## A second, in its song (tools/import/concrete_disco_song.py), which drops every 16 s from its first moment.

var _tiles: Array = [] ## [middle, material, group]
var _beams: Array[Node3D] = []
var _heads: Array[SpotLight3D] = []
var _cones: Array[MeshInstance3D] = []
var _booms: Booms
var _rig: Rig
var _pulse: Array = [] ## What else goes with the beat: [light or material, how bright].
var _woofers: Array = [] ## [node, where it rests, which way it kicks]
var _thrown := {} ## Who the floor threw on this drop.


func build() -> void:
	title = "Concrete Disco"
	info = "A party in a dead cooling tower. Before the drop, get off the bright tiles and out of the speakers' way."
	indoors = true
	size = 20.0
	orbit = Vector3(9, 8.5, 15)
	middle = Vector3(0.2, 1.8, -0.5)
	spawns = [Vector3(3.3, 0.3, -3), Vector3(-5, 0.3, -0.4), Vector3(1.8, 0.3, 6), Vector3(-0.9, 1.1, -11.5), Vector3(-9.7, 0.1, 7.8), Vector3(12.2, 0.1, -7.5), Vector3(-8.8, 0.1, -8.6),
		Vector3(-1.2, 0.1, 14.3), Vector3(-15.1, 0.1, -2.3), Vector3(-14.8, 4.7, -2), Vector3(13, 4.7, 8)]
	looks = [135, -90, 15, -180, -45, 120, -135, 0, -105, -105, 60]
	drink_spots = [Vector3(0, 0.25, 0), Vector3(-15.6, UP, 0), Vector3(15.6, UP, 0)]
	king_spots = [Vector3(0, 0.25, 0), Vector3(-15.6, UP, 0), Vector3(15.6, UP, 0), Vector3(0, 0, 12)]
	_light()
	_shell()
	_dance_floor()
	_ring()
	_stage()
	_crowd_things()
	for i in _cones.size():
		Rig.hazy(_cones[i], [CYAN, HOT, LIME, VIOLET][i])
	_rig = Rig.new()
	add_child(_rig)
	_rig.setup(self)
	pack()


func start() -> void:
	_booms = Booms.new()
	add_child(_booms)
	_booms.setup(arena)


## A light of its own that goes with the beat.
func _lit(color: Color, energy: float) -> StandardMaterial3D:
	var m := glow(color, energy).duplicate() as StandardMaterial3D
	_pulse.append([m, energy])
	return m


func _light() -> void:
	heavens(Color("05060e"), Color("1a1838"), Color("2a2448"), {"moon_dir": Vector3(0.1, 0.95, -0.2), "moon_color": Color("cfe0ff"), "moon_size": 0.12, "clouds": 0.3, "cloud_color": Color("30305a")}, {"volumetric_fog_density": 0.02, "volumetric_fog_albedo": Color("c0b0ff")})
	ambient(Color("8a82d0"), 1.15)
	sun(-74, 20, Color("a8b8ff"), 0.6, 1.0)
	bounce(Vector3(0, 6, 0), Vector3(44, 20, 44))
	for i in 4:
		var c: Color = [CYAN, HOT, LIME, VIOLET][i]
		var a := i * TAU / 4.0 + 0.78
		var from := Vector3(cos(a) * 13.0, 11.0, sin(a) * 13.0)
		var l := spot(from, Vector3.ZERO, c, 9.0, 17.0, 26.0, i < 2, 3.0)
		_heads.append(l)
		_cones.append(shaft(from, Vector3.ZERO, 2.6, c, 0.1))
		box(from + Vector3.UP * 0.1, Vector3(0.5, 0.6, 0.5), paint(Color("15151c"), 0.4, 0.6), rad_to_deg(-a), Vector3.ZERO, false)


## How far the tower's wall is from the middle at a height.
func _wall(y: float) -> float:
	return 20.4 - 5.4 * sin(clampf(y / 31.0, 0.0, 1.0) * PI * 0.62)


func _shell() -> void:
	# The tower: a waisted concrete funnel, open to the moon, stained and patched.
	var old := ground("Concrete048", Color("8a8894"), 5.0, {"dirt": 0.9, "stain": Color("4a4238"), "damp": 0.3})
	floor_at(Vector3(0, -0.02, 0), Vector3(44, 1, 44), ground("Concrete047A", Color("6a6874"), 4.0, {"wet": 0.45, "damp": 0.6, "dirt": 0.8}))
	var p: Array[Vector2] = []
	for i in 13:
		var y := i * 2.6
		p.append(Vector2(20.4 - 5.4 * sin(clampf(y / 31.0, 0.0, 1.0) * PI * 0.62), y))
	p.reverse()
	lathe(p, Vector3.ZERO, old, false, 72)
	for i in 28:
		var a := i * TAU / 28.0
		unseen(Vector3(cos(a) * (R + 0.75), 0, sin(a) * (R + 0.75)), Vector3(4.6, 22, 0.6), 90.0 - rad_to_deg(a))
		# The wall leans in: what stops people and cameras has to lean with it, or the booms blow them through it.
		for k in 6:
			var low := Vector3(cos(a), 0, sin(a)) * (_wall(k * 3.7) + 0.05) + Vector3.UP * k * 3.7
			var high := Vector3(cos(a), 0, sin(a)) * (_wall(k * 3.7 + 3.7) + 0.05) + Vector3.UP * (k * 3.7 + 3.7)
			var out := (high - low).cross(Vector3(-sin(a), 0, cos(a))).normalized()
			if out.dot(low) < 0.0:
				out = -out
			var w := unseen(Vector3.ZERO, Vector3(4.7, low.distance_to(high) + 0.1, 0.6))
			w.transform = Transform3D(Basis((high - low).normalized().cross(out), (high - low).normalized(), out), (low + high) * 0.5 + out * 0.3)
		# Ribs, from floor to rim, so the wall isn't a bare curve
		for k in 5:
			var y0 := k * 2.6
			var y1 := y0 + 2.6
			var r0 := 20.25 - 5.4 * sin(y0 / 31.0 * PI * 0.62)
			var r1 := 20.25 - 5.4 * sin(y1 / 31.0 * PI * 0.62)
			bar(Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), 0.2, mat("Concrete047A", Color("77747f"), 2.0))
	lathe([Vector2(R + 0.6, 0), Vector2(R + 0.1, 0.0), Vector2(R + 0.1, 0.5), Vector2(R + 0.6, 0.7)], Vector3.ZERO, mat("Concrete047A", Color("55525e"), 2.0), false, 72)
	# Painted walls: my own words, big
	for q: Array in [["LOUDER", 0.9, LIME], ["NO SLEEP", 2.45, HOT], ["BASS IS A HUMAN RIGHT", 4.2, CYAN]]:
		var a: float = q[1]
		var far := 15.6 if str(q[0]).length() > 10 else 17.0 # A flat sign on a round wall
		var n := sign_text(q[0], Vector3(cos(a) * far, 8.3, sin(a) * far), 0, q[2], 0.0095 if far < 16.0 else 0.016, 1.5)
		n.look_at_from_position(n.position, n.position + Vector3(cos(a), 0.12, sin(a)), Vector3.UP)
		_pulse.append([lamp(Vector3(cos(a) * 15.8, 7.6, sin(a) * 15.8), q[2], 3.5, 9.0), 3.5])


func _dance_floor() -> void:
	# Three rings of wedge tiles, each lit by its own material.
	cyl(Vector3(0, 0, 0), 9.4, 0.16, paint(Color("101016"), 0.35, 0.4), 9.3, true, 72)
	for ring in 3:
		var r0 := 1.6 + ring * 2.55
		var r1 := r0 + 2.45
		var n := 6 + ring * 6
		for i in n:
			var a0 := TAU * i / n + 0.012 / r0 * 6.0
			var a1 := TAU * (i + 1) / n - 0.012 / r0 * 6.0
			var o := PackedVector2Array()
			for k in 5:
				var a := lerpf(a0, a1, k / 4.0)
				o.append(Vector2(cos(a), sin(a)) * r1)
			for k in 5:
				var a := lerpf(a1, a0, k / 4.0)
				o.append(Vector2(cos(a), sin(a)) * r0)
			var c: Color = [CYAN, HOT, VIOLET, LIME][(i + ring) % 4]
			var m := StandardMaterial3D.new()
			m.albedo_color = c.darkened(0.6)
			m.roughness = 0.12
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 0.1
			var t := _place(extrusion(o, 0.05), Vector3(0, 0.18, 0), Vector3(90, 0, 0), m, null)
			t.name = "Tile"
			var mid := (a0 + a1) * 0.5
			_tiles.append([ring, a0, a1, r0, r1, m, (i + ring) % 4, Vector3(cos(mid), 0, sin(mid)) * (r0 + r1) * 0.5])
	cyl(Vector3(0, 0.1, 0), 1.5, 0.13, paint(Color("d8dbe2"), 0.12, 1.0), 1.45, true, 40)
	lathe([Vector2(9.3, 0.16), Vector2(9.42, 0.18), Vector2(9.42, 0.06), Vector2(9.5, 0.04)], Vector3.ZERO, glow(Color("e8e0ff"), 1.4), false, 72)


func _ring() -> void:
	var strips: Array = [CYAN, HOT, VIOLET, LIME].map(func(c: Color) -> Material: return _lit(c, 2.2))
	# A scaffold gallery all the way round, broken in the south so nobody can circle for ever.
	var deck := ground("MetalPlates013", Color(1.2, 1.2, 1.35), 1.8, {"dirt": 0.4})
	var pipe := paint(Color("c8a83a"), 0.4, 0.6)
	var n := 22
	for i in n:
		var a := TAU * i / n + PI * 0.5
		var gap := i <= 3 or i >= n - 3
		if gap:
			continue
		var yaw := 90.0 - rad_to_deg(a)
		floor_at(Vector3(cos(a) * 15.9, UP, sin(a) * 15.9), Vector3(5.2, 0.22, 4.2), deck, yaw)
		var tang := Vector3(-sin(a), 0, cos(a))
		var inn := Vector3(cos(a), 0, sin(a)) * 13.85
		bar(inn - tang * 2.0 + Vector3.UP * (UP - 0.3), inn + tang * 2.0 + Vector3.UP * (UP - 0.3), 0.07, pipe)
		box(inn - tang * 0.0 + Vector3.UP * (UP - 0.16), Vector3(4.0, 0.06, 0.05), strips[i % 4], yaw, Vector3.ZERO, false, 0.01)
		if i % 2 == 1:
			cyl(inn + Vector3(cos(a), 0, sin(a)) * 0.15, 0.085, UP - 0.2, pipe, -1, true, 10)
			bar(inn + Vector3.UP * 0.3, inn + tang * 3.0 + Vector3.UP * (UP - 0.4), 0.045, pipe)
		if i % 4 == 2:
			rail(inn - tang * 1.9 + Vector3.UP * UP, inn + tang * 1.9 + Vector3.UP * UP, pipe, 0.95, 1.2)
	# Up: two plank ramps along the wall, two sprung plates by the speakers
	var plank := mat("Planks040", Color("9a7a5c"), 1.6)
	for s: float in [-1.0, 1.0]:
		ramp(Vector3(s * 3.4, 0, 14.6), Vector3(s * 13.4, UP, 8.0), 2.8, plank, 0.2)
		jump_pad(Vector3(s * 11.0, 0, -4.6), Vector3(s * 15.4, UP, -2.0), 2.2, LIME if s < 0 else HOT)


func _stage() -> void:
	# Speaker stacks in the north with the mixing desk between them: steps for giants.
	var black := mat("Fabric085", Color("2a2a32"), 0.8)
	var cone := paint(Color("1a1a20"), 0.6)
	for s: float in [-1.0, 1.0]:
		var rim := _lit(LIME if s < 0 else HOT, 2.6)
		for q: Array in [[Vector3(s * 6.4, 0, -12.6), Vector3(3.0, 1.5, 2.2)], [Vector3(s * 7.0, 1.5, -13.2), Vector3(2.4, 1.6, 1.8)], [Vector3(s * 9.6, 0, -11.4), Vector3(2.4, 1.3, 2.0)]]:
			box(q[0], q[1], black, s * -12.0)
			var b := Basis(Vector3.UP, deg_to_rad(s * -12.0))
			for x: float in [-0.25, 0.25]:
				var at_: Vector3 = q[0] + b * Vector3(x * q[1].x, q[1].y * 0.5, q[1].z * 0.5 + 0.03)
				bar(at_, at_ + b * Vector3(0, 0, 0.05), q[1].y * 0.36, cone)
				# The cone in it, which kicks with the bass, in a ring of light
				var c := bar(at_ + b * Vector3(0, 0, 0.02), at_ + b * Vector3(0, 0, 0.1), q[1].y * 0.15, paint(LIME if s < 0 else HOT, 0.4))
				_woofers.append([c, c.position, b * Vector3(0, 0, 1)])
				var t := TorusMesh.new()
				t.inner_radius = q[1].y * 0.35
				t.outer_radius = q[1].y * 0.4
				t.rings = 40
				t.ring_segments = 8
				_place(t, at_ + b * Vector3(0, 0, 0.05), Vector3(90, s * -12.0, 0), rim, null)
	box(Vector3(0, 0, -13.2), Vector3(7.0, 1.0, 3.6), mat("MetalPlates013", Color("6a6c78"), 1.6))
	ramp(Vector3(0, 0, -9.0), Vector3(0, 1.0, -11.45), 4.0, mat("MetalPlates013", Color("8a8c98"), 1.6), 0.15)
	box(Vector3(0, 1.0, -14.2), Vector3(4.4, 1.0, 1.0), black)
	box(Vector3(0, 1.3, -13.67), Vector3(4.0, 0.12, 0.04), glow(VIOLET, 2.4), 0, Vector3.ZERO, false, 0.01)
	for x: float in [-1.3, 1.3]:
		cyl(Vector3(x, 2.0, -14.2), 0.4, 0.07, paint(Color("c8ccd4"), 0.2, 1.0), -1, false, 28)
		cyl(Vector3(x, 2.07, -14.2), 0.34, 0.02, paint(Color("0c0c10"), 0.25), -1, false, 28)
	for i in 7:
		var h := 1.2 + absf(3.0 - i) * -0.25 + 1.4
		box(Vector3(-4.2 + i * 1.4, 4.2, -15.6), Vector3(1.0, h, 0.12), _lit([CYAN, HOT, VIOLET, LIME][i % 4], 1.2), 0, Vector3.ZERO, false, 0.03)
	_pulse.append([lamp(Vector3(0, 4.0, -12.6), VIOLET, 5.0, 10.0), 5.0])
	# The hosts, dancing
	if ResourceLoader.exists("res://assets/npc/gopnik.glb"):
		for q: Array in [[Vector3(0, 1.0, -15.4), 0], [Vector3(-3.1, 1.0, -12.4), 1], [Vector3(3.1, 1.0, -12.4), 2]]:
			var d := Dancer.new()
			d.style = q[1]
			add_child(d)
			d.position = q[0]


func _crowd_things() -> void:
	# A ball of mirrors over the middle
	var ball_ := ball(Vector3(0, 9.4, 0), 1.0, paint(Color("e0e4f0"), 0.08, 1.0))
	bar(Vector3(0, 10.4, 0), Vector3(0, 20, 0), 0.03, paint(Color("15151c")))
	var facets := []
	for i in 260:
		var y := 1.0 - 2.0 * (i + 0.5) / 260.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		facets.append(Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT), d))
	var f := many(bevel_box(Vector3(0.17, 0.17, 0.04), 0.01), paint(Color("f0f4ff"), 0.05, 1.0), facets, [], false)
	f.reparent(ball_, false)
	_beams.append(ball_)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		lights_on_string(Vector3(0, 11, 0), Vector3(cos(a) * 14.2, 8.2, sin(a) * 14.2), 0.8, [CYAN, HOT, LIME, VIOLET], 0)
	for i in 5:
		var a := 1.0 + i * 0.32
		loose("keg", Vector3(cos(a) * 17.4, 0, sin(a) * 17.4))
	for i in 6:
		var a := i * TAU / 6.0 + 0.2
		loose("crate", Vector3(cos(a) * 11.4, 0, sin(a) * 11.4), rng.randf() * 60)
	for a: float in [0.15, 2.7, 3.9]:
		loose("keg", Vector3(cos(a) * 16.8, UP, sin(a) * 16.8))
	# Oil drums with fires in them, and cable drums
	for a: float in [0.35, 2.8]:
		var p := Vector3(cos(a) * 15.6, 0, sin(a) * 15.6)
		cyl(p, 0.42, 1.1, mat("Metal063", Color("7a4a3a"), 1.0), -1, true, 24)
		ball(p + Vector3.UP * 1.05, 0.3, glow(Color("ff7a2a"), 3.0))
		lamp(p + Vector3.UP * 1.9, Color("ff8a40"), 4.0, 8.0)
		weather("embers", p + Vector3.UP * 1.3, Vector3(0.5, 0.3, 0.5), 24, Color(1, 0.55, 0.2, 0.9))
	dust(Vector3(0, 4, 0), Vector3(30, 8, 30), Color(0.8, 0.8, 1.0, 0.4), 120)


class Dancer extends Node3D:
	var style := 0
	var _poser: Poser
	var _t := 0.0

	func _ready() -> void:
		var m: Node3D = (load("res://assets/npc/gopnik.glb") as PackedScene).instantiate()
		add_child(m)
		var sk := Body._skeleton(m)
		if sk:
			_poser = Poser.new(sk)

	func _process(dt: float) -> void:
		if _poser == null:
			return
		_t += dt
		var b := _t * TAU * 1.1 + style
		var s := sin(b)
		var c := cos(b)
		var p := Body.STANCE.duplicate()
		match style:
			0: # One hand on the headphones, one in the air
				p.merge({"arm_r": Vector3(165 + s * 12, 12, 0), "fore_r": Vector3(20 + s * 14, 0, 0), "arm_l": Vector3(60, 60, 0), "fore_l": Vector3(130, 0, 0), "head": Vector3(8 + absf(s) * 14, 12, 0),
					"spine": Vector3(8 + s * 4, 0, 0), "hips_at": Vector3(0, -0.04 - absf(s) * 0.05, 0), "leg_l": Vector3(12, 8, 0), "leg_r": Vector3(12, 8, 0), "shin_l": Vector3(20 + absf(s) * 10, 0, 0), "shin_r": Vector3(20 + absf(s) * 10, 0, 0)}, true)
			1: # Low squat, arms on knees, bouncing
				var k := absf(s) * 0.07
				p.merge({"hips_at": Vector3(0, -0.5 - k, 0), "leg_l": Vector3(104, 26, 0), "leg_r": Vector3(104, 26, 0), "shin_l": Vector3(128, 0, 0), "shin_r": Vector3(128, 0, 0), "foot_l": Vector3(-24, 0, 0), "foot_r": Vector3(-24, 0, 0),
					"spine": Vector3(24, 0, 0), "arm_l": Vector3(66, 22, 0), "arm_r": Vector3(66, 22, 0), "fore_l": Vector3(30, 0, 0), "fore_r": Vector3(30 + s * 20, 0, 0), "head": Vector3(-16 + s * 8, 0, 0)}, true)
			2: # Kicks, arms folded
				p.merge({"hips_at": Vector3(0, -0.34 + absf(c) * 0.05, 0), "leg_l": Vector3(70 + s * 26, 14, 0), "leg_r": Vector3(70 - s * 26, 14, 0), "shin_l": Vector3(76 - s * 62, 0, 0), "shin_r": Vector3(76 + s * 62, 0, 0),
					"spine": Vector3(-4, s * 8, 0), "arm_l": Vector3(72, 14, 0), "arm_r": Vector3(72, 14, 0), "fore_l": Vector3(112, 0, 0), "fore_r": Vector3(112, 0, 0), "head": Vector3(0, -s * 10, 0)}, true)
		_poser.apply(p)


func _tile_at(p: Vector3) -> int:
	var r := Vector2(p.x, p.z).length()
	var a := fposmod(atan2(p.z, p.x), TAU)
	for i in _tiles.size():
		var t: Array = _tiles[i]
		if r >= t[3] and r <= t[4] + 0.1 and a >= t[1] and a <= t[2]:
			return i
	return -1


## Everything that shines or shakes with the song.
func _show(song: float) -> void:
	var on := Rig.level(song)
	_rig.run(song)
	for p: Array in _pulse:
		if p[0] is Light3D:
			p[0].light_energy = p[1] * on * 1.25
		else:
			p[0].emission_energy_multiplier = p[1] * on * 1.25
	for i in _heads.size():
		_heads[i].light_energy = 9.0 * on
		(_cones[i].material_override as ShaderMaterial).set_shader_parameter("power", 0.2 * on)
	var kick := pow(1.0 - fmod(song * BEATS, 1.0), 3.0) if fmod(song, EVERY) < 15.6 else 0.0
	if fmod(song, EVERY) < 0.5:
		kick = 2.5 * (1.0 - fmod(song, EVERY) * 2.0)
	for w: Array in _woofers:
		w[0].position = w[1] + w[2] * 0.09 * kick


## Every 16 s: two groups of tiles are lit from 9 (build-up) and the way of the booms is shown, the drop comes at 11.4.
func tick(dt: float) -> void:
	var song := time + EVERY - DROP
	Sfx.keep_time("map_concrete_disco", song)
	_show(song)
	_beams[0].rotation.y = time * 0.5
	for i in _heads.size():
		var a := time * (0.5 + i * 0.07) + i * 1.7
		var to := Vector3(cos(a) * 7.0, 0, sin(a * 1.3) * 7.0)
		_heads[i].look_at(to, Vector3.UP)
		aim_shaft(_cones[i], _heads[i].position, to)
	var t := fmod(time, EVERY)
	var turn := int(floorf(time / EVERY))
	var beat := pow(1.0 - fmod(song * BEATS, 1.0), 2.0)
	var on: bool = Game.rules.hazards
	for i in _tiles.size():
		var g: int = _tiles[i][6]
		var m: StandardMaterial3D = _tiles[i][5]
		var chosen := (g + turn) % 4 < 2
		if on and t > 9.0 and t < 11.4:
			var k := (t - 9.0) / 2.4
			var fast := 0.6 + 0.4 * sin(t * lerpf(10.0, 46.0, k))
			m.emission_energy_multiplier = (0.35 + k * 1.7) * fast if chosen else 0.01
		elif on and t >= 11.4 and t < 11.9:
			m.emission_energy_multiplier = 3.0 if chosen else 0.01
		else:
			m.emission_energy_multiplier = 0.05 + (0.42 * beat if g == int(song * BEATS) % 4 else 0.04)
	if on:
		_gimmick(t, turn, dt)


func _gimmick(t: float, turn: int, dt: float) -> void:
	if now_is("warn", EVERY, 9.0):
		arena.announced.emit("WAIT FOR IT...", LIME)
		Sfx.at("charge", Vector3(0, 2, 0), 2.0)
	if now_is("drop", EVERY, DROP):
		arena.announced.emit("DROP!", HOT)
		_thrown.clear()
		for i in 2:
			var mouth: Vector3 = Booms.FROM[i] + Booms.aim(turn, i) * 3.4
			Sfx.at("sonic_boom", mouth, 3.0, 1.0 - 0.06 * i)
			arena.fx.dust(mouth, 16, Booms.aim(turn, i))
			arena.fx.light(mouth, _booms.colors[i], 12.0, 16.0, 0.5)
		arena.fx.ring(Vector3(0, 0.4, 0), 9.5, LIME)
		for v: Variant in arena.views:
			v.shake_at(Vector3.ZERO, 0.8)
		for tile: Array in _tiles:
			if (int(tile[6]) + turn) % 4 < 2:
				arena.fx.sparks(tile[7] + Vector3.UP * 0.3, Vector3.UP, (tile[5] as StandardMaterial3D).emission, 5)
		for f in arena.fighters:
			if not arena.host() or not f.alive() or f.global_position.y > 1.0:
				continue
			var i := _tile_at(f.global_position)
			if i >= 0 and (int(_tiles[i][6]) + turn) % 4 < 2:
				var out := (f.global_position * Vector3(1, 0, 1)).normalized()
				arena.map_hit(f, 10.0, out * 9.0 + Vector3.UP * 15.0, "DROPPED")
				_thrown[f.seat] = true
	_booms.run(turn, t - DROP, clampf((t - 9.0) / 2.4, 0.01, 1.0) if t > 9.0 and t < DROP else 0.0, _thrown, dt)
