class_name RedSlash
extends MeshInstance3D
## One enormous cut across the picture, seen flat from wherever it is looked at: a white-hot edge that tears through from one side to the
## other, and a trail of red streaks behind it that is slow to fade.

const CODE := "shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float t = 0.0; // Seconds since it began.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float lean = 0.42;
uniform vec3 tint = vec3(1.0, 0.03, 0.10);
const float SWEEP = 0.15;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 p = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * VERTEX.xy;
	VERTEX = mid + vec3(p, min(1.2, -mid.z * 0.4)); // A little on this side of whoever it goes through.
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float x = p.x;
	float ends = max(1.0 - x * x, 0.0);
	float arc = 0.62 * ends - 0.22; // The line it takes.
	float head = mix(-1.05, 1.1, clamp(t / SWEEP, 0.0, 1.0));
	float there = smoothstep(0.0, 0.05, head - x);
	float since = max(t - SWEEP * (x + 1.05) / 2.15, 0.0); // How long ago it came by here.
	float wide = 0.16 * pow(ends, 0.6) * exp(-since * 2.6) + 0.0001;
	float d = abs(p.y - arc) / wide;
	float edge = 1.0 - smoothstep(0.55, 1.0, d);
	float core = (1.0 - smoothstep(0.1, 0.55, d)) * exp(-since * 5.0);
	float depth = (arc - p.y) / (0.95 * pow(ends, 0.8) + 0.001); // The trail hangs on the inside of the curve.
	float streak = noise(vec2(x * 2.2 - since * 1.5, depth * 26.0)) * 0.65 + noise(vec2(x * 5.0 - since * 3.0, depth * 60.0)) * 0.35;
	float trail = step(0.0, depth) * (1.0 - smoothstep(0.1, 1.0, depth)) * smoothstep(0.18 + 0.8 * since, 0.62 + 0.8 * since, streak + 0.35 * (1.0 - depth));
	float a = max(edge * exp(-max(since - 0.2, 0.0) * 6.0), trail * 0.85 * exp(-since * 2.2));
	ALBEDO = mix(tint * mix(0.75, 2.2, edge), vec3(2.6, 2.1, 2.1), core);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(texture(depth_tex, SCREEN_UV).r, 0.0000001), 1.0);
	float room = VERTEX.z - behind.z / behind.w; // To the floor or wall behind it: no hard line where it goes in.
	ALPHA = clamp(a, 0.0, 1.0) * there * smoothstep(0.0, 1.8, room);
}"
const LIFE := 1.0

static var _shader: Shader

var _t := 0.0


## Add it to the effects; wide: metres from end to end.
static func across(fx: Node3D, at: Vector3, wide: float) -> RedSlash:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var n := RedSlash.new()
	var q := QuadMesh.new()
	q.size = Vector2(wide, wide * 0.5)
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = 60
	n.material_override = m
	n.custom_aabb = AABB(Vector3.ONE * -wide * 0.6, Vector3.ONE * wide * 1.2)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(n)
	n.global_position = at
	n.reset_physics_interpolation()
	return n


func _process(dt: float) -> void:
	_t += dt
	(material_override as ShaderMaterial).set_shader_parameter("t", _t)
	if _t > LIFE:
		queue_free()
