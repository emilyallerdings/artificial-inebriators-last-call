extends RefCounted
## What the Roaring Knight's attacks look like: rifts (double red lines that tear open), crescents, the orb, stars, the roar and the sky of the
## ultimate. Looks only: nothing here hits anybody.

const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Ink := preload("res://src/roster/parts/knight_ink.gd")
const RED := Color("ff1622")

## A band on a quad, x along it. cut 0: a black line between two red ones in a red glow. cut 1: torn open, white hot to red. ink: black inside instead.
const BAND := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float cut = 0.0;
uniform float open = 1.0;
uniform float heat = 1.0;
uniform float ink = 0.0;
uniform float strength = 1.0;
uniform float clear = 0.0; // 1: see-through right in front of the camera, or a big one would fill the screen.
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = abs(UV.y * 2.0 - 1.0);
	vec3 red = vec3(0.95, 0.0, 0.015);
	float ends = smoothstep(1.0, 0.93, abs(x));
	float line = smoothstep(0.10, 0.13, y) * smoothstep(0.26, 0.21, y);
	float hole = 1.0 - smoothstep(0.10, 0.13, y);
	float glow = pow(max(1.0 - y, 0.0), 2.2) * 0.42;
	vec3 c0 = mix(red * 0.9, mix(red, vec3(1.0), 0.45 * heat) * 1.5, line) * (1.0 - hole);
	float a0 = max(max(line, hole * 0.9), glow) * ends;
	float wide = max(open * (1.0 - pow(abs(x), 5.0)), 0.001);
	float q = y / wide;
	float in_it = 1.0 - smoothstep(0.92, 1.0, q);
	vec3 hot = mix(mix(vec3(1.0, 0.86, 0.86), red, smoothstep(0.1, 0.95, q + 1.0 - heat)), vec3(0.0), ink * (1.0 - smoothstep(0.62, 0.78, q)));
	vec3 c1 = hot * mix(1.0 + 0.7 * heat, 1.0, clamp(q, 0.0, 1.0));
	float a1 = max(in_it, 0.5 * open * exp(-max(q - 1.0, 0.0) * 3.0) * smoothstep(1.0, 0.7, y));
	ALBEDO = mix(c0, c1, cut);
	ALPHA = clamp(mix(a0, a1, cut) * strength, 0.0, 1.0) * mix(1.0, smoothstep(2.5, 8.0, length(VERTEX)), clear);
}"

## A sweep, like in the game: white and full at first, then black with a white rim, then only the rim.
const SWEEP := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float age = 0.0;
uniform vec3 tint = vec3(1.0);
void fragment() {
	float y = abs(UV.y * 2.0 - 1.0);
	float shape = sin(clamp(UV.x, 0.0, 1.0) * 3.14159);
	float wide = max(pow(shape, 0.8), 0.001);
	float q = y / wide;
	float px = fwidth(q) * 2.6 + 0.05;
	float inside = 1.0 - step(1.0, q);
	float rim = inside * step(1.0 - px, q);
	float swept = step(UV.x, clamp(age * 5.0, 0.0, 1.0));
	float full = inside * (1.0 - step(0.3, age));
	float black = inside * (1.0 - smoothstep(0.55, 0.8, age));
	float line = max(full, rim);
	ALBEDO = tint * line * mix(1.0, 1.5, full);
	ALPHA = max(max(full * 0.95, black * 0.92), rim * (1.0 - smoothstep(0.6, 1.0, age))) * swept;
}"

## The ball he curls up into: a ring with a swirl in it, in coarse pixels, always seen from the front.
const ORB := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float turn = 0.0;
uniform float strength = 1.0;
uniform float dark = 1.0;
uniform vec3 tint = vec3(1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	vec2 p = (floor(UV * 26.0) + 0.5) / 26.0 * 2.0 - 1.0;
	float r = length(p);
	if (r > 0.98) { discard; }
	float c = cos(turn); float s = sin(turn);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	bool w = q.x < 0.0;
	if (length(q - vec2(0.0, 0.42)) < 0.40) { w = true; }
	if (length(q + vec2(0.0, 0.42)) < 0.40) { w = false; }
	if (length(q - vec2(0.62, 0.0)) < 0.25 && r < 0.86) { w = false; }
	if (r > 0.84) { w = true; }
	ALBEDO = w ? tint : vec3(0.0);
	ALPHA = strength * (w ? 1.0 : dark);
}"

## Stars: their colour and strength come with each of them.
const STAR := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
varying float high;
varying float near; // 0 right in front of the camera: nobody should have to look through a star.
void vertex() {
	vec3 up = MODEL_MATRIX[1].xyz;
	float size = length(MODEL_MATRIX[2].xyz);
	float a = atan(up.x, up.y);
	mat4 roll = mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	high = VERTEX.y;
	VERTEX = (roll * vec4(VERTEX * size, 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	near = smoothstep(1.6, 4.5, length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz));
}
void fragment() {
	float f = high * 11.0;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * near * mix(step(0.3, fract(f)), 0.7, smoothstep(0.25, 0.5, fwidth(f)));
}"

const CLOUDS := "
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { p += 200.0; vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y); }
float clouds(vec2 p) { return n2(p) * 0.55 + n2(p * 2.1 + 7.0) * 0.3 + n2(p * 4.3 + 3.0) * 0.15; }
"

## The sky of the ultimate, a ball round the Knight, and the same as a disc on the floor.
const SKY := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0, 0.0, 0.0);
uniform float strength = 1.0;
uniform float flat_one = 0.0;
varying vec3 way;" + CLOUDS + "
void vertex() { way = VERTEX; }
void fragment() {
	float side = atan(way.z, way.x);
	vec2 at = flat_one > 0.5 ? way.xz * 0.5 : vec2(abs(side) * 2.2, way.y * 0.42);
	float c = clouds(at + vec2(TIME * 0.35, -TIME * 0.6));
	float band = floor(smoothstep(0.4, 0.82, c) * 6.0) / 6.0;
	float edge = flat_one > 0.5 ? smoothstep(1.0, 0.8, length(UV * 2.0 - 1.0)) : 1.0;
	ALBEDO = tint * (0.03 + band * 0.5);
	ALPHA = strength * edge * (flat_one > 0.5 ? 0.86 : (FRONT_FACING ? 0.22 : 0.93));
}"

## The roar: a ball that everything turns red in, black close to where it comes from.
const ROAR := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform float strength = 1.0;
uniform float white = 1.0;" + CLOUDS + "
void fragment() {
	vec3 ray = normalize(VERTEX);
	vec3 to = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float inside = step(length(to), length(MODEL_MATRIX[0].xyz));
	float off = acos(clamp(dot(ray, normalize(to)), -1.0, 1.0));
	vec3 a = normalize(to); vec3 u = normalize(cross(a, vec3(0.0, 1.0, 0.01))); vec3 v = cross(a, u);
	float round_it = atan(dot(ray, v), dot(ray, u));
	float rays = n2(vec2(round_it * 7.0, TIME * 9.0)) * smoothstep(0.1, 0.8, off);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float out_there = smoothstep(0.08, 0.95, off);
	vec3 seen_in = mix(vec3(0.0), vec3(0.62, 0.0, 0.01), out_there) + vec3(0.5, 0.06, 0.06) * rays * 0.5;
	vec3 seen_out = mix(vec3(0.25, 0.0, 0.0), vec3(1.0, 0.7, 0.68), rim * mix(0.6, 1.0, white));
	if (inside > 0.5 && FRONT_FACING) { discard; }
	if (inside < 0.5 && !FRONT_FACING) { discard; }
	ALBEDO = mix(seen_out, mix(seen_in, vec3(0.9, 0.3, 0.28), white * 0.55), inside);
	ALPHA = strength * mix(0.2 + 0.75 * rim, 0.52 + 0.26 * (1.0 - out_there), inside);
}"


static func paint(code: String, order := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Ink.shader(code)
	m.render_priority = order
	return m


static func show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


# --- Rifts ------------------------------------------------------------------------------------------------------------

## Two bands along -Z round the middle of a node: one flat, one upright.
static func _bands(length: float, wide: float, high: float) -> Node3D:
	var n := Node3D.new()
	var lying := QuadMesh.new()
	lying.size = Vector2(length, wide)
	var a := show(lying, paint(BAND, 2))
	a.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)
	n.add_child(a)
	var standing := QuadMesh.new()
	standing.size = Vector2(length, high)
	var b := show(standing, paint(BAND, 3))
	b.rotation.y = PI * 0.5
	n.add_child(b)
	return n


## The double line on the floor. It turns into its place (swing: from how far off, turning: for how much of the time), and stays there until secs are over; tear() comes at the same moment.
static func warn(arena: Arena, at: Vector3, way: Vector3, length: float, secs: float, swing := 0.0, wide := 0.85, turning := 0.62) -> void:
	var n := _bands(length, wide, wide)
	n.set_meta("warns", true)
	arena.fx.add_child(n)
	n.global_position = at + Vector3.UP * 0.07
	var yaw := atan2(-way.x, -way.z)
	n.rotation.y = yaw + swing
	(n.get_child(1) as Node3D).position.y = 0.55
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "rotation:y", yaw, secs * turning).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in 2:
		var m: ShaderMaterial = (n.get_child(i) as MeshInstance3D).material_override
		var top := 1.0 if i == 0 else 0.5
		m.set_shader_parameter("strength", 0.0)
		tw.tween_method(func(x: float) -> void:
			m.set_shader_parameter("strength", smoothstep(0.0, 0.25, x) * top)
			m.set_shader_parameter("heat", 1.0 - x), 0.0, 1.0, secs)
	tw.chain().tween_callback(n.queue_free)


## And there it goes: open, white hot, red, shut. ink: black in the middle.
static func tear(arena: Arena, at: Vector3, way: Vector3, length: float, wide := 1.0, high := 1.9, secs := 0.34, ink := 0.0, tilt := 0.0, up_by := 1.0) -> void: # up_by: how high its middle is; the tall ones are clear near the camera.
	var n := _bands(length * 1.12, wide, high)
	arena.fx.add_child(n)
	n.global_position = at + Vector3.UP * 0.08
	n.rotation.y = atan2(-way.x, -way.z)
	var up := n.get_child(1) as Node3D
	up.position.y = up_by
	up.rotation.z = tilt
	var tw := n.create_tween().set_parallel()
	for i in 2:
		var m: ShaderMaterial = (n.get_child(i) as MeshInstance3D).material_override
		m.set_shader_parameter("cut", 1.0)
		m.set_shader_parameter("ink", ink)
		m.set_shader_parameter("clear", 1.0 if up_by > 1.0 else 0.0)
		tw.tween_method(func(x: float) -> void:
			m.set_shader_parameter("open", smoothstep(0.0, 0.14, x) * (1.0 - smoothstep(0.42, 1.0, x)))
			m.set_shader_parameter("heat", 1.0 - smoothstep(0.1, 0.5, x)), 0.0, 1.0, secs)
	tw.chain().tween_callback(n.queue_free)
	way = way.normalized()
	for k in 4:
		var spot := at + way * length * (k - 1.5) * 0.27 + Vector3.UP * 0.9
		arena.fx.burst(spot, {"count": 5, "dir": way * (1.0 if k > 1 else -1.0), "spread": 24.0, "speed": 15.0, "color": Color(1.6, 0.05, 0.08), "size": 0.06, "stretch": 8.0, "life": 0.4, "gravity": 0.0, "drag": 4.0, "box": 0.5})


# --- Who the sword will come for ----------------------------------------------------------------------------------------

## Four corners in coarse pixels round somebody, always seen from the front and through everything.
const CORNERS := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz) * (1.0 + 0.07 * step(0.5, fract(TIME * 3.0)));
}
void fragment() {
	vec2 p = abs(floor(UV * 28.0) + 0.5 - 14.0);
	float far = max(p.x, p.y);
	float near = min(p.x, p.y);
	if (near < 7.0 || far < 10.0) { discard; }
	ALBEDO = far > 11.0 && far < 13.0 && near > 8.0 ? vec3(1.0, 0.02, 0.05) : vec3(0.0);
}"


## What he has in mind for his sword, for the eyes of one seat alone: the sword, its way, and the corners round whoever it is for.
static func plan(arena: Arena, seat: int, sword: Node3D) -> Node3D:
	var n := Node3D.new()
	arena.fx.add_child(n)
	sword.name = "blade"
	n.add_child(sword)
	var way := _bands(1.0, 0.7, 0.7)
	way.name = "way"
	n.add_child(way)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var corners := show(quad, paint(CORNERS, 40))
	corners.name = "corners"
	corners.extra_cull_margin = 4.0
	n.add_child(corners)
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		g.layers = 1 << (Body.PRIVATE + mini(seat, 7))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


## tall: of whoever it is for, 0 for nobody.
static func lay_plan(n: Node3D, from: Vector3, to: Vector3, tall: float) -> void:
	var d := to - from
	if d.length() < 0.1:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	(n.get_node("blade") as Node3D).look_at_from_position(from, to, up)
	var way := n.get_node("way") as Node3D
	way.visible = tall > 0.0 # From himself, the reticle says it all.
	way.scale = Vector3.ONE
	way.look_at_from_position((from + to) * 0.5, to, up)
	way.scale = Vector3(1.0, 1.0, d.length())
	var corners := n.get_node("corners") as Node3D
	corners.visible = tall > 0.0
	corners.global_position = to
	var cam := n.get_viewport().get_camera_3d()
	corners.scale = Vector3.ONE * maxf(tall * 1.3, cam.global_position.distance_to(to) * 0.1 if cam else 0.0)


# --- Crescents ----------------------------------------------------------------------------------------------------------

## The sweep of the blade, from one angle to another (0 ahead, + left, degrees), tipped over by tilt. pitch: its front lifted, which turns it towards whoever looks from behind him.
static func crescent(f: Fighter, reach: float, from: float, to: float, tilt: float, secs := 0.36, high := 0.58, fat := 0.42, pitch := 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 29:
		var x := i / 28.0
		var a := deg_to_rad(lerpf(from, to, x))
		var d := Vector3(-sin(a), 0, -cos(a))
		var mid := 1.0 - fat * 0.5 * sin(x * PI)
		for y: float in [0.0, 1.0]: # It is as wide as it can get everywhere; the shader narrows it.
			st.set_uv(Vector2(x, y))
			st.add_vertex(d * reach * (mid + (y - 0.5) * fat))
	var m := paint(SWEEP, 4)
	var n := show(st.commit(), m)
	f.add_child(n)
	n.position.y = f.def.height * high * f.size()
	n.rotation = Vector3(deg_to_rad(pitch), f.intent.yaw, deg_to_rad(tilt))
	n.scale = Vector3.ONE * f.size()
	if f.body.has_meta("ink"):
		var t: Color = f.body.get_meta("ink").tint
		m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	var tw := n.create_tween()
	tw.tween_method(func(x: float) -> void: m.set_shader_parameter("age", x), 0.0, 1.0, secs)
	tw.tween_callback(n.queue_free)


# --- The orb ------------------------------------------------------------------------------------------------------------

static func orb(size := 0.62, strength := 1.0, dark := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 2.0
	var m := paint(ORB, 5)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("dark", dark)
	var n := show(q, m)
	n.extra_cull_margin = 1.0
	return n


## One of the grey ones it leaves behind.
static func orb_echo(fx: Fx, at: Vector3, turn: float, size: float) -> void:
	var n := orb(0.62, 0.62, 0.0)
	var m: ShaderMaterial = n.material_override
	m.set_shader_parameter("turn", turn)
	m.render_priority = 1
	fx.add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * size
	var tw := n.create_tween()
	tw.tween_method(func(x: float) -> void:
		m.set_shader_parameter("strength", 0.6 * x)
		m.set_shader_parameter("turn", turn + (1.0 - x) * 2.0), 1.0, 0.0, 0.42)
	tw.tween_callback(n.queue_free)


# --- The bird -----------------------------------------------------------------------------------------------------------

static func bird(tint := Color.WHITE) -> Node3D:
	var n: Node3D = load("res://assets/weapons/knight_bird.glb").instantiate()
	if DisplayServer.get_name() != "headless":
		for m in Ink.line(n):
			m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	return n


## Four pictures, over and over: how high the wings are.
static func beat(n: Node3D, frame: int) -> void:
	var up: float = [10.0, -4.0, -18.0, -4.0][posmod(frame, 4)]
	(n.get_node("WingL") as Node3D).rotation_degrees.z = up
	(n.get_node("WingR") as Node3D).rotation_degrees.z = -up


## What it leaves behind: its line alone, grey, going out.
static func bird_echo(fx: Fx, of: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n := of.duplicate(0) as Node3D
	var line := ShaderMaterial.new()
	line.shader = Ink.shader(Ink.ECHO)
	line.set_shader_parameter("near", 0.0)
	var hole := ShaderMaterial.new()
	hole.shader = Ink.shader(Ink.HOLE)
	hole.render_priority = -10
	line.render_priority = -9
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, hole if m.mesh.surface_get_material(i).resource_name.begins_with("Black") else line)
	fx.add_child(n)
	n.global_transform = of.global_transform
	var tw := n.create_tween()
	tw.tween_method(func(x: float) -> void: line.set_shader_parameter("strength", 0.7 * x * x), 1.0, 0.0, 0.4)
	tw.tween_callback(n.queue_free)


# --- Stars --------------------------------------------------------------------------------------------------------------

## Six points, hollow, with a small diamond in the middle; and the same one full.
static func star_mesh(full := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var p := func(i: int, r: float) -> Vector3:
		var a := i * TAU / 12.0
		return Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.56)
	for i in 12:
		var a: Vector3 = p.call(i, 1.0)
		var b: Vector3 = p.call(i + 1, 1.0)
		if full:
			for v: Vector3 in [Vector3.ZERO, a, b]:
				st.add_vertex(v)
		else:
			var c: Vector3 = p.call(i, 0.68)
			var d: Vector3 = p.call(i + 1, 0.68)
			for v: Vector3 in [a, b, d, a, d, c]:
				st.add_vertex(v)
	if not full:
		for v: Vector3 in [Vector3(0, 0.2, 0), Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, -0.2, 0), Vector3(-0.12, 0, 0), Vector3(0.12, 0, 0)]:
			st.add_vertex(v)
	return st.commit()


static func stars(count: int, full := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = star_mesh(full)
	mm.instance_count = count
	mm.custom_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		mm.set_instance_color(i, Color(1, 1, 1, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = paint(STAR, 4)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


# --- 999 ----------------------------------------------------------------------------------------------------------------

const DIGITS := {"9": [" #### ", "##  ##", "##  ##", "##  ##", " #####", "    ##", "   ## ", " ###  "], "0": [" #### ", "##  ##", "##  ##", "##  ##", "##  ##", "##  ##", "##  ##", " #### "]}

## A number in coarse pixels, always seen from the front. cut: how far its halves are apart, in pixels. morph: how many of its pixels already
## belong to the other number. gone: how many have gone out.
const NUMBER := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D before : filter_nearest, repeat_disable;
uniform sampler2D after : filter_nearest, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float cut = 0.0;
uniform float slope = 0.5;
uniform float morph = 0.0;
uniform float gone = 0.0;
const vec2 SIZE = vec2(34.0, 22.0);
void vertex() {
	float s = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 437.58); }
void fragment() {
	vec2 p = floor(UV * SIZE);
	vec2 mid = p - SIZE * 0.5 + 0.5;
	float over = step(0.0, mid.x * slope - mid.y); // Above the cut.
	vec2 from = p + vec2(1.0, slope) * floor(cut + 0.5) * (over * 2.0 - 1.0) * vec2(-1.0, 1.0);
	from = floor(from);
	vec2 at = (from + 0.5) / SIZE;
	vec4 c = mix(texture(before, at), texture(after, at), step(hash(from), morph - 0.001));
	float slit = step(0.5, cut) * step(cut, 2.5) * step(abs(mid.x * slope - mid.y), 0.8);
	ALBEDO = max(c.rgb * tint, vec3(slit * 1.6));
	ALPHA = max(c.a * step(gone, hash(from + 7.0) + 0.001), slit);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}"

static var _numbers := {}


static func _number(text: String) -> ImageTexture:
	if _numbers.has(text):
		return _numbers[text]
	var img := Image.create(34, 22, false, Image.FORMAT_RGBA8)
	for pass_ in 2: # The black round it first.
		for i in text.length():
			var rows: Array = DIGITS[text[i]]
			for y in 8:
				for x in 6:
					if rows[y][x] != "#":
						continue
					var at := Vector2i(7 + i * 7 + x, 7 + y)
					if pass_ == 1:
						img.set_pixelv(at, Color.WHITE)
						continue
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							img.set_pixelv(at + Vector2i(dx, dy), Color.BLACK)
	_numbers[text] = ImageTexture.create_from_image(img)
	return _numbers[text]


## 999 all round somebody, popping up one after the other. At each of `cuts` a share of them is sliced and turns into 000, which drops and goes out.
static func nines(f: Fighter, count: int, cuts: Array[float]) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var root := Node3D.new()
	f.arena.fx.add_child(root)
	root.global_position = f.global_position
	var all := []
	for i in count:
		var q := QuadMesh.new()
		q.size = Vector2(34, 22) * 0.042
		var m := paint(NUMBER, 6)
		m.set_shader_parameter("before", _number("999"))
		m.set_shader_parameter("after", _number("000"))
		m.set_shader_parameter("tint", Vector3(1.0, 0.83, 0.0)) # Yellow, as the owner wants them.
		m.set_shader_parameter("slope", [0.5, -0.5, 0.25, -0.25][i % 4])
		var n := show(q, m)
		n.extra_cull_margin = 1.0
		n.visible = false
		root.add_child(n)
		var a := i * TAU * 0.381966 # Spread evenly, never in rows.
		var at := Vector3(sin(a) * (1.35 + 0.35 * (i % 3)), 0.35 + 2.35 * fposmod(i * 0.618, 1.0), cos(a) * (1.35 + 0.35 * (i % 3))) * f.size()
		n.scale = Vector3.ONE * f.size()
		all.append([n, m, at, 0.02 + 0.3 * i / count, cuts[i % cuts.size()] + 0.05 * (i % 2)])
	var tw := root.create_tween()
	var last: float = cuts[-1] + 0.95
	tw.tween_method(_count.bind(root, f, all), 0.0, last, last)
	tw.tween_callback(root.queue_free)
	return root


## Twelve pictures a second, like him.
static func _count(t: float, root: Node3D, f: Fighter, all: Array) -> void:
	if is_instance_valid(f):
		root.global_position = f.global_position
	t = floorf(t * 12.0) / 12.0
	for e: Array in all:
		var n: MeshInstance3D = e[0]
		var m: ShaderMaterial = e[1]
		var age: float = t - e[3]
		var since: float = t - e[4]
		n.visible = age >= 0.0
		var hop := 0.3 * sin(clampf(age / 0.25, 0.0, 1.0) * PI)
		var x := maxf(since, 0.0)
		n.position = e[2] + Vector3(0, hop - (2.2 * (x - 0.42) * (x - 0.42) * 2.0 if x > 0.42 else 0.0), 0)
		m.set_shader_parameter("cut", 0.0 if since < 0.0 else (2.0 if since < 0.16 else (1.0 if since < 0.24 else 0.0)))
		m.set_shader_parameter("morph", clampf((since - 0.08) / 0.25, 0.0, 1.0))
		m.set_shader_parameter("gone", clampf((since - 0.55) / 0.3, 0.0, 1.0))


# --- The roar -----------------------------------------------------------------------------------------------------------

## Sparks that are drawn in, 0-1 on the way to the roar.
static func gather(f: Fighter, x: float) -> void:
	for i in 2:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		f.arena.fx.burst(f.center() + d * lerpf(3.4, 1.6, x), {"count": 1, "dir": -d, "spread": 3.0, "speed": lerpf(7.0, 9.0, x), "color": Color(1.5, 1.5, 1.6), "size": 0.045, "stretch": 6.0, "life": 0.3, "gravity": 0.0, "box": 0.05})


## A pale ball that shrinks into the Knight.
static func draw_in(f: Fighter, secs: float) -> void:
	var m := Kit2.bubble(Color(0.75, 0.78, 1.0), 0.0, 0.18)
	var n := show(Kit2.ball(1.0), m)
	f.add_child(n)
	n.position.y = f.def.height * 0.55
	var tw := n.create_tween().set_parallel()
	n.scale = Vector3.ONE * 5.0
	tw.tween_property(n, "scale", Vector3.ONE * 0.7, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(x: float) -> void: m.set_shader_parameter("strength", x), 0.0, 0.9, secs)
	tw.chain().tween_callback(n.queue_free)


## A white line from top to bottom, and then the ball that turns everything red.
static func let_out(f: Fighter, radius: float, secs: float) -> void:
	var at := f.center()
	f.arena.fx.beam(at + Vector3.DOWN * 6.0, at + Vector3.UP * 14.0, Color.WHITE, 0.22, 0.16)
	f.arena.fx.light(at, RED, 10.0, radius * 1.6, secs)
	var ball := Kit2.ball(1.0)
	ball.radial_segments = 48
	ball.rings = 24
	var m := paint(ROAR, 20)
	var n := show(ball, m)
	f.add_child(n)
	n.position.y = f.def.height * 0.55
	n.scale = Vector3.ONE * 0.4
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3.ONE * radius, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x: float) -> void:
		m.set_shader_parameter("white", 1.0 - smoothstep(0.05, 0.3, x))
		m.set_shader_parameter("strength", 1.0 - smoothstep(0.78, 1.0, x)), 0.0, 1.0, secs)
	tw.chain().tween_callback(n.queue_free)


# --- The ultimate's sky -------------------------------------------------------------------------------------------------

const RAYS := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float strength = 1.0;" + CLOUDS + "
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = abs(atan(p.x, p.y));
	float ray = pow(n2(vec2(a * 3.2, TIME * 0.7)), 2.0) + 0.35;
	ALBEDO = mix(tint, vec3(1.0), 0.45 * smoothstep(0.5, 0.0, r));
	ALPHA = strength * clamp(pow(max(1.0 - r, 0.0), 1.7) * ray * 1.1, 0.0, 1.0);
}"

const HUES: Array[Color] = [Color("d00000"), Color("e00010"), Color("c800a0"), Color("6a10e0"), Color("1010e8"), Color("1408c0"), Color("7a10d0"), Color("c000a0")]


## Red, purple, blue, and back: how the air goes from one to the next. x: 0-1 of the whole ultimate.
static func hue(x: float) -> Color:
	var at := clampf(x, 0.0, 1.0) * (HUES.size() - 1)
	var i := mini(int(at), HUES.size() - 2)
	return HUES[i].lerp(HUES[i + 1], at - i)


## Ball, floor and the light behind him. Give it the time with sky_at().
static func sky(arena: Arena, at: Vector3, radius: float) -> Node3D:
	var n := Node3D.new()
	var ball := Kit2.ball(radius)
	ball.radial_segments = 48
	ball.rings = 24
	n.add_child(show(ball, paint(SKY, -80)))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 2.0
	q.orientation = PlaneMesh.FACE_Y
	var disc := show(q, paint(SKY, -79))
	(disc.material_override as ShaderMaterial).set_shader_parameter("flat_one", 1.0)
	disc.position.y = 0.05
	n.add_child(disc)
	var glow := QuadMesh.new()
	glow.size = Vector2.ONE * 9.0
	n.add_child(show(glow, paint(RAYS, -78)))
	arena.fx.add_child(n)
	n.global_position = at
	return n


static func sky_at(n: Node3D, x: float, strength: float, middle: Vector3) -> void:
	var c := hue(x)
	for i in 3:
		var m: ShaderMaterial = (n.get_child(i) as MeshInstance3D).material_override
		m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("strength", strength * (0.8 if i == 2 else 1.0))
	(n.get_child(2) as Node3D).global_position = middle
