extends Node3D
## What gathers round Vergil while he holds the button: light is drawn into the scabbard from all round him, the scabbard begins to glow and to
## spit sparks, and the air turns on the floor under him. It goes on for as long as somebody calls keep(), and is over by itself after that.

const STREAKS := 64
const BLUE := Vector3(0.22, 0.48, 1.0)

const FLOOR := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float much = 0.0;
uniform float t = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p, float around) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, around); float b = mod(i.x + 1.0, around);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	float turn = a + 0.35 * log(r + 0.05) - t * 0.9;
	float arms = noise(vec2(fract(turn) * 7.0, r * 3.0 + t * 5.0), 7.0) * 0.6 + noise(vec2(fract(turn) * 19.0, r * 7.0 + t * 8.0), 19.0) * 0.4;
	float streaks = smoothstep(0.52, 0.85, arms) * smoothstep(1.0, 0.55, r) * smoothstep(0.08, 0.3, r);
	float ring_at = 1.0 - fract(t * 2.2); // Rings that close in on him.
	float ring = (1.0 - smoothstep(0.0, 0.05, abs(r - ring_at * 0.95))) * (1.0 - ring_at) * smoothstep(0.02, 0.2, ring_at);
	float pool = exp(-r * r * 7.0) * 0.55;
	float light = streaks * 1.1 + ring * 1.2;
	ALBEDO = mix(vec3(0.01, 0.05, 0.3), vec3(0.35, 0.75, 2.2), clamp(light, 0.0, 1.0)) + vec3(0.6, 0.7, 0.8) * smoothstep(0.8, 1.5, light + pool);
	ALPHA = clamp(light + exp(-r * r * 4.5) * 0.75, 0.0, 1.0) * smoothstep(1.0, 0.8, r) * much; // Dark where it isn't bright, so it shows on any floor.
}"
const GLOW := "shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never, fog_disabled;
uniform float much = 0.0;
uniform float t = 0.0;
void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float run = 0.5 + 0.5 * sin(UV.y * 26.0 - t * 34.0);
	float soft = pow(face, 2.2);
	ALBEDO = (vec3(0.16, 0.4, 1.0) * soft * (0.55 + 0.6 * run) + vec3(1.0, 1.2, 1.5) * pow(face, 14.0) * 0.8) * much;
}"
const STREAK := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
varying vec4 tone;
void vertex() { tone = COLOR; }
void fragment() { ALBEDO = tone.rgb * smoothstep(0.0, 0.5, UV.x) * smoothstep(0.0, 0.5, 1.0 - UV.x) * 2.0; }"

static var _shaders := {}

var f: Fighter
var held := 0.0
var _since := 0.0 ## Since anybody said that he still holds it.
var _t := 0.0
var _floor: MeshInstance3D
var _glow: MeshInstance3D
var _lines: MultiMeshInstance3D
var _lamp: OmniLight3D
var _seeds := PackedVector3Array()
var _spit := 0.0


static func keep(who: Fighter, held_for: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n: Variant = who.get_meta("gathers") if who.has_meta("gathers") else null
	if not is_instance_valid(n) or n.is_queued_for_deletion() or n._since > 0.1:
		n = new()
		n.f = who
		who.arena.fx.add_child(n)
		who.set_meta("gathers", n)
	n.held = held_for
	n._since = 0.0


static func _mat(code: String) -> ShaderMaterial:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	return m


func _part(mesh: Mesh, code: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat(code)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := PlaneMesh.new()
	q.size = Vector2(4.4, 4.4)
	_floor = _part(q, FLOOR)
	var c := CylinderMesh.new()
	c.top_radius = 0.075
	c.bottom_radius = 0.11
	c.height = 1.0
	c.cap_top = false
	c.cap_bottom = false
	_glow = _part(c, GLOW)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _cross()
	mm.instance_count = STREAKS
	_lines = MultiMeshInstance3D.new()
	_lines.multimesh = mm
	_lines.material_override = _mat(STREAK)
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	add_child(_lines)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.45, 0.68, 1.0)
	_lamp.omni_range = 5.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	for i in STREAKS:
		_seeds.append(Vector3(randf(), randf(), randf()))


## Two thin sheets through each other along z, so it is a line from every side.
static func _cross() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for k: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(k[1], k[0] * 0.5 + 0.5))
			st.add_vertex(side * k[0] * 0.5 + Vector3.BACK * k[1])
	return st.commit()


func _process(dt: float) -> void:
	_t += dt
	_since += dt
	var fades := 1.0 - clampf((_since - 0.05) / 0.12, 0.0, 1.0)
	if fades <= 0.0 or not is_instance_valid(f) or not f.is_inside_tree():
		queue_free()
		return
	var k := f.size()
	var much := smoothstep(0.1, 0.45, held) * fades
	var home: Node3D = f.get_meta("home")
	var way := -home.global_basis.z.normalized() # Back to the hilt.
	var hilt := home.global_position
	global_position = f.get_global_transform_interpolated().origin
	_floor.position = Vector3.UP * 0.05
	_floor.scale = Vector3.ONE * k * lerpf(0.7, 1.0, much)
	_floor.visible = f.grounded()
	for m: MeshInstance3D in [_floor, _glow]:
		(m.material_override as ShaderMaterial).set_shader_parameter("much", much * (1.0 if m == _floor else 1.3))
		(m.material_override as ShaderMaterial).set_shader_parameter("t", _t)
	_glow.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled(Vector3.ONE * k), hilt - way * 0.52 * k)
	_lamp.global_position = hilt + Vector3.UP * 0.2
	_lamp.light_energy = much * (2.4 + 0.8 * sin(_t * 60.0))
	var mm := _lines.multimesh
	for i in STREAKS:
		var s := _seeds[i]
		var at := fposmod(s.x + _t * (1.5 + s.y * 1.2), 1.0) # 0 far out, 1 in the scabbard.
		var round_ := int(floorf(s.x + _t * (1.5 + s.y * 1.2)))
		var a := (s.z + round_ * 0.381) * TAU + at * 1.5
		var up := lerpf(-0.35, 0.9, fposmod(s.y * 7.0 + round_ * 0.618, 1.0))
		var near := (1.0 - at) * (1.0 - at)
		var out := Vector3(cos(a), up, sin(a)) * (0.1 + near * 1.9) * k
		var b := a + 0.16
		var next := Vector3(cos(b), up, sin(b)) * (0.1 + maxf(near - 0.2, 0.0) * 1.9) * k
		var goal := hilt - way * 0.3 * s.z * k - global_position
		var line := next - out
		var basis_ := Basis.looking_at(-line, Vector3.UP if absf(line.normalized().y) < 0.95 else Vector3.RIGHT)
		mm.set_instance_transform(i, Transform3D(basis_ * Basis.from_scale(Vector3(0.012 + 0.02 * near, 0.012 + 0.02 * near, maxf(line.length(), 0.05)) * Vector3(k, k, 1)), goal + out))
		var tone := much * smoothstep(0.0, 0.25, at) * smoothstep(1.0, 0.85, at)
		mm.set_instance_color(i, Color(0.2 + 0.5 * at, 0.5 + 0.45 * at, 1.25) * tone * 1.5)
	_spit -= dt
	if _spit <= 0.0 and much > 0.35 and _since < 0.05:
		_spit = randf_range(0.03, 0.07)
		f.arena.fx.burst(hilt - way * randf() * 0.5 * k, {"count": 2, "speed": 3.0, "color": Color(1.0, 1.6, 3.0), "size": 0.022, "stretch": 6.0, "life": 0.18, "gravity": 0.0})
