class_name ArenaMap
extends Node3D
## Base of every map. A map is one script that overrides build() and puts itself together with these helpers.
## Solid things are on physics layer 1. Sizes in metres, positions are the middle of the bottom unless it says otherwise.

const DIR := "res://assets/materials/"

var title := "Map"
var info := "" ## One sentence for the map list.
var music := "match"
var size := 24.0 ## Rough radius, for cameras and bots.
var indoors := false ## A room with a ceiling, or the idea of one: nothing can come in from the sky.
var kill_y := -14.0 ## Below this you are out.
var paths := "" ## A NavigationMesh made beforehand, for maps too large to work it out at the start.
var spawns: Array[Vector3] = []
var looks := PackedFloat32Array() ## Which way people face at each of them, in degrees. Without: towards the middle.
var middle := Vector3.ZERO ## Of the fight, or of the ground if it can be anywhere.
var fixed := false ## Everybody begins at the spawn with the number of their seat, and nobody minds how far apart the spawns are.
var roams := false ## So large that the fight can be anywhere: what comes from the sky looks for it.
var ways: Array = [] ## For each spawn of a very large map the numbers of those close by that can be walked to without a long way round.
var sections: Array = [] ## Parts of a very large map a match can begin in: the number of the spawn in the middle, and the rest are its ways. With these, people begin together in one of them and come back near each other (Arena._gather), and the drinks follow them.
var pointers := false ## Arrows on everybody's screen to people who are far away.
var drink_spots: Array[Vector3] = []
var king_spots: Array[Vector3] = []
var loot_spots: Array[Vector3] = [] ## Where chests and shops turn up (see Loot), on the floor. None: there are none.
var ladders: Array[Dictionary] = [] ## See ladder().
var _ladders_by := {} ## The same by where they are, see ladders_near().
var slim := false ## Doors and shafts are a metre wide and two high: nobody's body bumps into walls wider than that.
var orbit := Vector3(0, 9, 24) ## Where the menu camera looks from.
var jukebox := Vector3.INF ## Where one stands that people can choose the music at, if there is one.
var arena: Arena ## Set before start(). Null in previews.
var rng := RandomNumberGenerator.new() ## The same on every machine.
var time := 0.0

static var _mats := {}
static var _meshes := {}


func build() -> void:
	pass


## Called when the match begins, and every tick on every machine. Gimmicks run off `time`, which is the same everywhere.
func start() -> void:
	pass


func tick(_dt: float) -> void:
	pass


# --- Materials -------------------------------------------------------------------------------------------------------

## A photographed material by name (assets/materials), tinted. metres: how wide one repeat is.
## fields: anything on StandardMaterial3D.
static func mat(name: String, tint := Color.WHITE, metres := 2.0, fields := {}) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [name, tint.to_html(), metres, fields]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(DIR + name + "_color.jpg")
	m.normal_enabled = true
	m.normal_texture = load(DIR + name + "_normal.jpg")
	m.roughness_texture = load(DIR + name + "_rough.jpg")
	if ResourceLoader.exists(DIR + name + "_metal.jpg"):
		m.metallic = 1.0
		m.metallic_texture = load(DIR + name + "_metal.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3.ONE / metres
	for f: String in fields:
		m.set(f, fields[f])
	_mats[key] = m
	return m


static func paint(color: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var key := "paint|%s|%s|%s" % [color.to_html(), rough, metal]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		_mats[key] = m
	return _mats[key]


static func glow(color: Color, energy := 4.0) -> StandardMaterial3D:
	var key := "glow|%s|%s" % [color.to_html(), energy]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		_mats[key] = m
	return _mats[key]


# --- Shapes ----------------------------------------------------------------------------------------------------------

## A box with bevelled edges, so its corners catch the light.
static func bevel_box(s: Vector3, bevel := 0.04) -> Mesh:
	bevel = minf(bevel, minf(s.x, minf(s.y, s.z)) * 0.45)
	var key := "%s|%s" % [s, bevel]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := s * 0.5
	var i := h - Vector3.ONE * bevel
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var n := (c - a).cross(b - a).normalized()
		if n.dot(a + b + c + d) < 0.0:
			var x := b
			b = d
			d = x
			n = -n
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_normal(n)
			st.add_vertex(v)
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := Vector3.ZERO
				v[axis] = sg * h[axis]
				v[u] = q.x * i[u]
				v[w] = q.y * i[w]
				p.append(v)
			quad.call(p[0], p[1], p[2], p[3])
			for sg2: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[axis] = sg * h[axis]
				a[u] = sg2 * i[u]
				a[w] = -i[w]
				var b := a
				b[w] = i[w]
				var c := Vector3.ZERO
				c[axis] = sg * i[axis]
				c[u] = sg2 * h[u]
				c[w] = i[w]
				var d := c
				d[w] = -i[w]
				quad.call(a, b, c, d)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var sg := Vector3(x, y, z)
				var a := Vector3(h.x, i.y, i.z) * sg
				var b := Vector3(i.x, h.y, i.z) * sg
				var c := Vector3(i.x, i.y, h.z) * sg
				if x * y * z > 0.0:
					var t := b
					b = c
					c = t
				for v: Vector3 in [a, b, c]:
					st.set_normal(sg.normalized())
					st.add_vertex(v)
	var m := st.commit()
	_meshes[key] = m
	return m


## A solid box standing on `at`. yaw and tilt in degrees.
func box(at: Vector3, s: Vector3, m: Material, yaw := 0.0, tilt := Vector3.ZERO, solid := true, bevel := 0.05) -> Node3D:
	return _place(bevel_box(s, bevel), at + Vector3.UP * s.y * 0.5, Vector3(tilt.x, yaw, tilt.z), m, _box_shape(s) if solid else null)


## A flat piece whose TOP is at `at`.
func slab(at: Vector3, s: Vector3, m: Material, yaw := 0.0, solid := true) -> Node3D:
	return box(at - Vector3.UP * s.y, s, m, yaw, Vector3.ZERO, solid)


func cyl(at: Vector3, radius: float, tall: float, m: Material, top := -1.0, solid := true, sides := 32) -> Node3D:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = top if top >= 0.0 else radius
	c.height = tall
	c.radial_segments = sides
	var shape: Shape3D = null
	if solid:
		if is_equal_approx(c.top_radius, radius):
			var s := CylinderShape3D.new()
			s.radius = radius
			s.height = tall
			shape = s
		else:
			shape = c.create_convex_shape()
	return _place(c, at + Vector3.UP * tall * 0.5, Vector3.ZERO, m, shape)


func ball(at: Vector3, radius: float, m: Material, solid := false) -> Node3D:
	var b := SphereMesh.new()
	b.radius = radius
	b.height = radius * 2.0
	var s := SphereShape3D.new()
	s.radius = radius
	return _place(b, at, Vector3.ZERO, m, s if solid else null)


## A straight ramp from the middle of its low edge to the middle of its high edge.
func ramp(from: Vector3, to: Vector3, wide: float, m: Material, thick := 0.4) -> Node3D:
	var d := to - from
	var flat_len := Vector2(d.x, d.z).length()
	var long := d.length() + 0.06
	var b := Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, atan2(d.y, flat_len))
	var n := _place(bevel_box(Vector3(wide, thick, long), 0.04), (from + to) * 0.5 - b.y * thick * 0.5, Vector3.ZERO, m, _box_shape(Vector3(wide, thick, long)))
	n.basis = b
	return n


## Steps you see, over a ramp you walk on.
func stairs(from: Vector3, to: Vector3, wide: float, m: Material) -> void:
	var d := to - from
	var count := maxi(int(absf(d.y) / 0.22), 1)
	var level := Vector3(d.x, 0, d.z)
	var go := level / count
	var lens := camera_wall()
	for i in count:
		var tall := d.y * (i + 1) / count
		var b := MeshInstance3D.new()
		b.mesh = bevel_box(Vector3(wide, tall, go.length() + 0.04), 0.025)
		b.material_override = m
		add_child(b)
		b.position = from + go * (i + 0.5) + Vector3.UP * tall * 0.5
		b.rotation.y = atan2(d.x, d.z)
		var c := CollisionShape3D.new()
		c.shape = _box_shape(Vector3(wide, absf(tall), go.length() + 0.04))
		c.transform = b.transform
		lens.add_child(c)
	var r := ramp(from, to, wide, m)
	for c in r.get_children():
		if c is MeshInstance3D:
			c.queue_free()


## Something only the players' cameras bump into (View), for what looks solid but isn't, or not in the same shape. Give it CollisionShape3Ds.
func camera_wall() -> StaticBody3D:
	var w := StaticBody3D.new()
	w.collision_layer = 8
	w.collision_mask = 0
	add_child(w)
	return w


func _box_shape(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = s
	return b


func _place(mesh: Mesh, at: Vector3, turn: Vector3, m: Material, shape: Shape3D) -> Node3D:
	var body: Node3D = StaticBody3D.new() if shape else Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	body.add_child(mi)
	if shape:
		var c := CollisionShape3D.new()
		c.shape = shape
		c.set_meta("looks", m) # For whatever breaks it (parts/seismic.gd).
		body.add_child(c)
	add_child(body)
	body.position = at
	body.rotation_degrees = turn
	return body


## A model from assets/, no collision.
func prop(path: String, at: Vector3, yaw := 0.0, s := 1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return Node3D.new()
	var n: Node3D = (Keep.file(path) as PackedScene).instantiate()
	add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * s
	return n


func sign_text(text: String, at: Vector3, yaw: float, color: Color, px := 0.012, energy := 3.0, font := "Bangers-Regular") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/%s.ttf" % font)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.font_size = 128
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = color * energy
	l.modulate.a = 1.0
	l.shaded = false
	add_child(l)
	l.position = at
	l.rotation_degrees.y = yaw
	return l


# --- Light -----------------------------------------------------------------------------------------------------------

func lamp(at: Vector3, color: Color, energy := 4.0, reach := 9.0, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	add_child(l)
	l.position = at
	return l


func spot(at: Vector3, to: Vector3, color: Color, energy := 12.0, angle := 32.0, reach := 22.0, shadow := true, haze := 1.5) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_angle = angle
	l.spot_range = reach
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = haze
	add_child(l)
	l.look_at_from_position(at, to, Vector3.FORWARD if absf((to - at).normalized().y) > 0.98 else Vector3.UP)
	return l


func sun(pitch: float, yaw: float, color: Color, energy: float, soft := 0.6) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(pitch, yaw, 0)
	l.light_color = color
	l.light_energy = energy
	l.light_angular_distance = soft
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 80.0
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	l.shadow_blur = 1.2
	add_child(l)
	return l


## Sky, haze, colour. Returned so a map can change more.
func sky(top: Color, horizon: Color, ground: Color, fields := {}) -> Environment:
	var e := Environment.new()
	var s := ProceduralSkyMaterial.new()
	s.sky_top_color = top
	s.sky_horizon_color = horizon
	s.ground_horizon_color = horizon
	s.ground_bottom_color = ground
	s.sky_curve = 0.12
	s.sun_angle_max = 3.0
	e.sky = Sky.new()
	e.sky.sky_material = s
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.3
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.012
	e.volumetric_fog_albedo = horizon.lerp(Color.WHITE, 0.4)
	e.volumetric_fog_length = 70.0
	e.volumetric_fog_sky_affect = 0.2
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.12
	for f: String in fields:
		e.set(f, fields[f])
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	return e


## Baked-looking bounce light and reflections for a room-sized area, computed once when the map loads.
func bounce(center: Vector3, extents: Vector3) -> void:
	var r := ReflectionProbe.new()
	r.size = extents
	r.box_projection = true
	r.max_distance = 60.0
	r.intensity = 0.9
	r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	r.cull_mask = 1 # Fighters (layer 2) are neither in the reflection nor reflect it.
	r.reflection_mask = 1
	add_child(r)
	r.position = center


func dust(center: Vector3, extents: Vector3, color := Color(1, 0.9, 0.7, 0.5), count := 120) -> void:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = extents * 0.5
	m.gravity = Vector3(0, -0.02, 0)
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.25
	m.spread = 180.0
	p.process_material = m
	p.amount = count
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(-extents * 0.6, extents * 1.2)
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.albedo_color = color
	s.albedo_texture = Fx.dot()
	q.material = s
	p.draw_pass_1 = q
	add_child(p)
	p.position = center


## A blow of somebody who plays at this PC, for things that answer to one (see Arena.whack). reach: how far around `at` it goes.
func struck(_f: Fighter, _at: Vector3, _reach: float) -> void:
	pass


## Somebody chose a song at the jukebox.
func tune_changed() -> void:
	pass


# --- Things that take part --------------------------------------------------------------------------------------------

## A keg, stool or crate: any hit sends it flying. look: keg, crate, stool, or a path to a model.
func loose(look: String, at: Vector3, yaw := 0.0) -> void:
	var p := LooseProp.new()
	p.look = look
	add_child(p)
	p.position = at
	p.rotation_degrees.y = yaw
	p.home = p.transform


## Makes a ladder that is part of the model climbable. at: the middle of the metre in front of the wall, at the lowest point feet get to.
## into: toward the wall. top: how high feet get. out: where they step off up there. Who climbs isn't stopped by walls (Fighter._on_ladder).
## fields: "vine" if it is one (falling past it fast doesn't catch anyone), "hang" if it starts in the air or leads nowhere (not for bots).
func ladder(at: Vector3, into: Vector3, top: float, out: Vector3, fields := {}) -> void:
	var l := {"at": at, "into": into, "top": top, "out": out, "vine": false, "hang": false}.merged(fields, true)
	ladders.append(l)
	for x in range(floori((at.x - 3.0) / 4.0), floori((at.x + 3.0) / 4.0) + 1):
		for z in range(floori((at.z - 3.0) / 4.0), floori((at.z + 3.0) / 4.0) + 1):
			(_ladders_by.get_or_add(Vector2i(x, z), []) as Array).append(l)


## Those less than three metres away, and some more. A map can have hundreds.
func ladders_near(p: Vector3) -> Array:
	return _ladders_by.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), [])


## A pressure plate that puts people somewhere else (see WarpPlate).
func warp(at: Vector3, label: String, to: Array[Vector3]) -> void:
	var p := WarpPlate.new()
	p.label = label
	p.to = to
	add_child(p)
	p.position = at


## Throws whoever steps on it to a point, in an arc that peaks `high` above the higher end.
func jump_pad(at: Vector3, to: Vector3, high := 3.0, color := Color("ffb03a")) -> void:
	var p := JumpPad.new()
	p.to = to
	p.high = high
	p.color = color
	add_child(p)
	p.position = at
