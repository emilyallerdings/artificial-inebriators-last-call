extends GielinorMap
## The Wilderness of Old School RuneScape, 538 x 538 m: its real tiles, objects, colours and textures, from the ditch in the south to the sea
## in the north, taken out of the game's own files (tools/import/osrs/README.md says how). 1.2 m to a tile. A match begins anywhere, with everybody
## close together (`sections`). What is this game's own: the sky, open doors, and water round the edges where the world was cut.
## Round it lies the real land and sea, only to be seen: an invisible fence runs along the ditch, the shore, the western mountains and the back of
## Ice Mountain, which reaches past the ditch, and a lid 60 m up closes it. The fence shows itself to whoever comes near (gielinor_map.gd).
## Lava burns: a hit that throws people up, and then flames for some seconds. Gimmicks: the volcano in the north-east throws balls of fire (with
## map gimmick on), the obelisks take people to another obelisk and the levers in and out of the Mage
## Arena, as they do there.
## Bots' paths are in paths.res (memekit_paths.tscn -- --wild), which leave the lava out.

const Spots := preload("res://src/maps/parts/wilderness_spawns.gd")
const FOLDER := "res://assets/maps/wilderness/"
## The middles of the six obelisks, by the level of the Wilderness they stand in: 13, 19, 27, 35, 44, 50.
const OBELISKS: Array[Vector2] = [Vector2(5.4, 59.4), Vector2(90.6, 3.0), Vector2(-54.6, -149.4), Vector2(-139.8, -75.0), Vector2(-205.8, -235.8), Vector2(186.6, -295.8)]

## Ladders: x and z of the middle, the floors they join, from which side they are climbed, and where people step off.
const LADDERS := [
	[-155.4, 53.4, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-155.4, 53.4, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-155.4, 53.4, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-155.4, 37.8, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-155.4, 37.8, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-155.4, 37.8, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-138.6, 53.4, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-138.6, 53.4, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-138.6, 53.4, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-138.6, 37.8, 4.5, 6.75, Vector3.BACK, Vector3.FORWARD], [-138.6, 37.8, 6.75, 9.0, Vector3.FORWARD, Vector3.BACK], [-138.6, 37.8, 9.0, 11.25, Vector3.BACK, Vector3.FORWARD],
	[-31.8, 43.8, 3.07, 5.33, Vector3.RIGHT, Vector3.RIGHT], [-31.8, 36.6, 3.07, 5.33, Vector3.RIGHT, Vector3.RIGHT],
	[-30.6, 61.8, 5.33, 7.57, Vector3.RIGHT, Vector3.RIGHT], [-30.6, 53.4, 5.33, 7.57, Vector3.RIGHT, Vector3.RIGHT], [-25.8, 43.8, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT],
	[-25.8, 36.6, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT], [-10.2, 61.8, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT], [-10.2, 53.4, 5.33, 7.57, Vector3.LEFT, Vector3.LEFT],
	[39.0, 71.4, 5.85, 8.1, Vector3.RIGHT, Vector3.RIGHT], [39.0, 71.4, 8.1, 10.35, Vector3.RIGHT, Vector3.RIGHT], [39.0, 71.4, 10.35, 12.6, Vector3.RIGHT, Vector3.RIGHT],
	[3.0, -88.2, 2.25, 5.33, Vector3.RIGHT, Vector3.LEFT],
]

## Where the volcano throws up balls of fire: pools of lava in its crater and round it.
const VENTS: Array[Vector2] = [Vector2(259.3, -332.1), Vector2(256.2, -353.4), Vector2(258.2, -319.2), Vector2(246.6, -305.5), Vector2(268.5, -322.6)]
const BALL_FIRST := 3.0
const BALL_EVERY := 7.0
const BALL_FLIGHT := 2.6
const BALL_HIGH := 17.0
const BLAST_TIME := 1.4
const BLAST_FRAMES := 70.0 ## Of 150 in 20 ms steps; the rest is embers.
const BURN := "on_fire"
const BURNS := 3.0 ## Seconds.
const SCORCH := 1.5
const SCORCH_EVERY := 0.5

var _balls: Array[Dictionary] = []
var _flame_t := 0.0


func build() -> void:
	title = "Wilderness"
	info = "The real one, from the ditch to level 56. Mind the lava, and don't bring anything you can't lose."
	size = 40.0
	kill_y = -12.0
	slim = true
	paths = FOLDER + "paths.res"
	heavens(Color("14141a"), Color("2c2a2e"), Color("4a423e"), {"stars": 0.15, "clouds": 0.9, "cloud_color": Color("4a4446"), "cloud_speed": 0.004, "moon_dir": Vector3(-0.5, 0.55, -0.4), "moon_color": Color("e8e0d4"), "moon_size": 0.03, "moon_glow": 0.8},
		{"volumetric_fog_enabled": false, "fog_enabled": true, "fog_mode": Environment.FOG_MODE_DEPTH, "fog_light_color": Color("4a423e"), "fog_density": 1.0, "fog_depth_begin": 50.0, "fog_depth_end": 430.0, "fog_depth_curve": 1.0, "fog_sky_affect": 0.0, "ssao_enabled": false, "adjustment_contrast": 1.0, "adjustment_saturation": 1.0})
	ambient(Color.WHITE, 1.0)
	var light := sun(-52, -128, Color("fffaf4"), 1.6, 0.0)
	light.shadow_bias = 0.6 # Its surfaces all claim to face up, see the shader.
	light.directional_shadow_max_distance = 55.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gielinor(FOLDER)
	orbit = _on(-13.0, 15.0, 6.5)
	roams = true
	pointers = true
	spawns = Spots.PLACES.duplicate()
	sections = Spots.SECTIONS
	ways = Spots.WAYS
	drink_spots = [_on(0, 1), _on(-24, 2), _on(24, 0)] # Until the match begins: then they are wherever people are.
	king_spots = [_on(0, 0), _on(-20, 3), _on(20, 1)]
	for l: Array in LADDERS:
		var c := Vector3(l[0], l[2], l[1])
		ladder(c + l[4] * 0.45, -l[4], l[3], Vector3(l[0], l[3], l[1]) + l[5] * 1.1)
	for i in OBELISKS.size():
		var goals: Array[Vector3] = []
		for k in range(1, OBELISKS.size()):
			var q := OBELISKS[(i + k) % OBELISKS.size()]
			goals.append(_on(q.x + 4.2, q.y, 0.2))
		warp(_on(OBELISKS[i].x, OBELISKS[i].y, 0.05), "OBELISK", goals)
	# The Mage Arena is closed all round. As there, one lever takes people in and another out.
	var inside: Array[Vector3] = [_on(-54.0, -337.5, 0.2)]
	var outside: Array[Vector3] = [_on(-59.0, -342.0, 0.2)]
	warp(_on(-57.0, -342.6, 0.05), "LEVER", inside)
	warp(_on(-55.8, -337.8, 0.05), "LEVER", outside)


func _burns(x: float, z: float) -> bool:
	var i := int(floorf((x - _corner.x) / _tile * 2.0))
	var k := int(floorf((_corner.y - z) / _tile * 2.0))
	return i >= 0 and k >= 0 and i < _tiles * 2 and k < _tiles * 2 and _hot[k * _tiles * 2 + i] == 1


# --- Lava and fire ---------------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	super(dt)
	if arena.host():
		_lava()
		_scorch()
	_flames(dt)
	if Game.rules.hazards:
		_erupt()


func _lava() -> void:
	for f in arena.fighters:
		var p := f.global_position
		if not f.alive() or not f.is_on_floor() or not _burns(p.x, p.z) or p.y > _h(p.x, p.z) + 0.5 or f.mem.get("lava_t", -9.0) > arena.clock - 0.6:
			continue
		f.mem.lava_t = arena.clock
		# Out toward the nearest solid ground.
		var out := Vector3.ZERO
		for r: float in [1.0, 2.0, 3.0, 4.0, 6.0, 8.0]:
			for k in 12:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 12.0)
				if not _burns(p.x + d.x * r, p.z + d.z * r) and not _shut(p.x + d.x * r, p.z + d.z * r) and (r > 5.0 or _h(p.x + d.x * r, p.z + d.z * r) > _h(p.x, p.z) + 0.15): # Up the shore, not under a bridge.
					out += d
			if out != Vector3.ZERO:
				break
		_ignite(f, 8.0, out.normalized() * 5.0 + Vector3.UP * 13.0, "HOT!")


## Host: hurts somebody and sets them on fire.
func _ignite(f: Fighter, dmg: float, knock: Vector3, word: String) -> void:
	if not f.has_buff(BURN):
		f.mem.scorch_t = arena.clock
	arena.map_hit(f, dmg, knock, word, {"f": true, "b": [BURN, BURNS, {"color": Color("ff7a20")}]})


## Host: whoever burns loses health, a little at a time.
func _scorch() -> void:
	for f in arena.fighters:
		if f.alive() and f.has_buff(BURN) and float(f.mem.get("scorch_t", 0.0)) <= arena.clock - SCORCH_EVERY:
			f.mem.scorch_t = arena.clock
			arena.map_hit(f, SCORCH, Vector3.ZERO, "", {"f": true, "q": true})


## Everywhere: flames on them.
func _flames(dt: float) -> void:
	_flame_t -= dt
	if _flame_t > 0.0:
		return
	_flame_t = 0.12
	for f in arena.fighters:
		if f.alive() and f.has_buff(BURN):
			arena.fx.burst(f.center(), {"count": 7, "dir": Vector3.UP, "spread": 40.0, "speed": 2.6, "color": Color("ff8a30"), "size": 0.32, "life": 0.5, "gravity": -5.0, "box": f.radius()})


# --- The volcano -----------------------------------------------------------------------------------------------------

## As in the original, five places in the volcano each throw up one ball of fire now and then, which comes down on ground where people can walk,
## at most eight tiles away, and hurts everybody in three by three tiles. When and where follows from the clock, so it is the same everywhere.
func _erupt() -> void:
	if _balls.is_empty():
		_ready_balls()
	for i in _balls.size():
		var b: Dictionary = _balls[i]
		var t := time - BALL_FIRST - i * BALL_EVERY / _balls.size()
		var n := int(floorf(t / BALL_EVERY))
		if n < 0:
			continue
		if n != b.n:
			b.n = n
			b.hit = {}
			b.landed = false
			b.up = false
			b.trail = 0.0
			_aim(b, i, n)
		var u: float = fposmod(t, BALL_EVERY) - float(b.wait)
		var flying: bool = b.goes and u >= 0.0 and u < BALL_FLIGHT
		var ball: MeshInstance3D = b.ball
		var blast: MeshInstance3D = b.blast
		ball.visible = flying
		warn(b.mark, clampf(u / BALL_FLIGHT, 0.01, 1.0) if flying else 0.0)
		blast.visible = b.goes and u >= BALL_FLIGHT and u < BALL_FLIGHT + BLAST_TIME
		if flying:
			if not b.up:
				b.up = true
				Sfx.at("launcher", b.from, 2.0, 0.7)
				arena.fx.burst(b.from, {"count": 16, "dir": Vector3.UP, "spread": 30.0, "speed": 9.0, "color": Color("ff8a30"), "size": 0.3, "life": 0.7, "gravity": 12.0})
			var k := u / BALL_FLIGHT
			var at := _along(b, k)
			ball.global_position = at
			var way := _along(b, k + 0.02) - at
			if way.length() > 0.01: # Its tail points to -z.
				ball.look_at(at - way, Vector3.RIGHT if absf(way.normalized().y) > 0.98 else Vector3.UP)
			if u > float(b.trail):
				b.trail = u + 0.06
				arena.fx.burst(at, {"count": 5, "spread": 180.0, "speed": 1.2, "color": Color("ff7a20"), "size": 0.7, "life": 0.6, "gravity": -1.0, "box": 0.4})
			_strike(b, at, 1.3)
		elif blast.visible:
			if not b.landed:
				b.landed = true
				Sfx.at("explosion", b.to, 2.0)
				arena.fx.explosion(b.to, 2.0, Color("ff7a20"))
				for w: Variant in arena.views:
					w.shake_at(b.to, 0.3)
			for m: ShaderMaterial in b.looks:
				m.set_shader_parameter("only", int((u - BALL_FLIGHT) / BLAST_TIME * BLAST_FRAMES))
			if u < BALL_FLIGHT + 0.15:
				_strike(b, b.to, 1.5 * _tile * 1.2)


## Host: hurts whoever is that close to a ball, once for each ball.
func _strike(b: Dictionary, at: Vector3, reach: float) -> void:
	if not arena.host():
		return
	for f in arena.fighters:
		if not f.alive() or b.hit.has(f.seat) or minf(f.center().distance_to(at), f.global_position.distance_to(at)) > reach + f.radius():
			continue
		b.hit[f.seat] = true
		var away := (f.global_position - at) * Vector3(1, 0, 1)
		_ignite(f, 14.0, (away.normalized() if away.length() > 0.1 else Vector3.ZERO) * 9.0 + Vector3.UP * 9.0, "ERUPTION!")


func _along(b: Dictionary, k: float) -> Vector3:
	return (b.from as Vector3).lerp(b.to, k) + Vector3.UP * 4.0 * BALL_HIGH * k * (1.0 - k)


## Where the next ball goes: chosen by numbers that are the same on every machine.
func _aim(b: Dictionary, i: int, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(i, n))
	b.wait = r.randf_range(0.0, BALL_EVERY - BALL_FLIGHT - BLAST_TIME)
	b.goes = false
	for tries in 12:
		var d := Vector2.from_angle(r.randf() * TAU) * r.randf_range(2.0, 8.0) * _tile
		var x: float = b.from.x + d.x
		var z: float = b.from.z + d.y
		if not _shut(x, z) and not _burns(x, z):
			b.to = _on(x, z, 0.05)
			b.goes = true
			(b.mark as Node3D).position = b.to + Vector3.UP * 0.25
			(b.blast as Node3D).position = b.to
			return


func _ready_balls() -> void:
	for v in VENTS:
		var b := {"n": -1, "from": _on(v.x, v.y, 0.3), "to": Vector3.ZERO, "goes": false, "wait": 0.0, "up": false, "landed": false, "trail": 0.0, "hit": {}, "looks": []}
		for part: Array in [["ball", "Moving_s660"], ["blast", "Moving_s659"]]:
			var n := (_world.get_node(part[1]) as MeshInstance3D).duplicate() as MeshInstance3D
			n.scale = Vector3.ONE * (2.6 if part[0] == "ball" else 1.6)
			add_child(n)
			b[part[0]] = n
			if part[0] == "ball":
				var glow := OmniLight3D.new()
				glow.light_color = Color("ff8a30")
				glow.light_energy = 3.0
				glow.omni_range = 9.0
				n.add_child(glow)
		var look := ((b.blast as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
		look.next_pass = look.next_pass.duplicate()
		(b.blast as MeshInstance3D).material_override = look
		b.looks = [look, look.next_pass]
		b.mark = danger(b.from, Vector2.ONE * 3.0 * _tile, Color("ff7a20"), true)
		_balls.append(b)
