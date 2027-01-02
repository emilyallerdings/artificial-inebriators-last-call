class_name BladeArc
extends MeshInstance3D
## What a sword leaves in the air, along the way the blade really takes: a white-hot edge that runs from one end to the other, and behind it
## torn streaks that hang there for a moment. The ways come from tools/import/vergil_moves.py: root, point, root, point ..., x left, y up, z ahead.

const CODE := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float t = 0.0; // Seconds since it began.
uniform float sweep = 0.055;
uniform float stays = 1.0;
uniform float seed = 0.0;
uniform vec3 tint = vec3(0.25, 0.5, 1.0);
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float x = UV.x;
	float ends = pow(max(sin(3.14159 * clamp(x, 0.0, 1.0)), 0.0), 0.55);
	float head = clamp(t / sweep, 0.0, 1.0) * 1.08;
	float there = smoothstep(0.0, 0.05, head - x);
	float since = max(t - sweep * x / 1.08, 0.0) / stays; // How long ago the blade came by here.
	float wide = 0.9 * ends * mix(0.45, 1.0, exp(-since * 9.0)) + 0.0001;
	float edge_at = 1.0 - 0.05 * (1.0 - ends);
	float d = (edge_at - UV.y) / wide; // 0 at the point of the blade, 1 where the trail is over.
	float inside = smoothstep(-0.015, 0.02, d) * (1.0 - smoothstep(0.55, 1.0, d));
	float core = smoothstep(-0.01, 0.015, d) * (1.0 - smoothstep(0.03, 0.15, d)) * exp(-since * 15.0);
	float rim = smoothstep(-0.015, 0.01, d) * (1.0 - smoothstep(0.015, 0.05, d)) * exp(-since * 6.0);
	float streak = noise(vec2(x * 2.5 - since * 2.0 + seed, UV.y * 24.0)) * 0.6 + noise(vec2(x * 6.0 - since * 4.0 + seed, UV.y * 70.0)) * 0.4;
	float torn = smoothstep(0.1 + 2.4 * since, 0.5 + 2.4 * since, streak + 0.4 * (1.0 - d));
	float trail = inside * torn * pow(1.0 - clamp(d, 0.0, 1.0), 1.4) * exp(-since * 5.0);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(texture(depth_tex, SCREEN_UV).r, 0.0000001), 1.0);
	float room = smoothstep(0.0, 0.25, VERTEX.z - behind.z / behind.w); // No hard line where it goes into the floor.
	ALBEDO = (tint * (trail * 1.5 + rim * 2.0) + vec3(2.2, 2.6, 3.2) * core) * there;
	ALPHA = room;
}"

static var _shader: Shader

var _t := 0.0
var _life := 0.3


## o: color, long (how much bigger than the blade's own arc), late (starts in so many seconds), secs (how long the blade takes), stays (slower to fade above 1), grow
static func cut(f: Fighter, way: Array, o := {}) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := way.size() / 6
	var long: float = o.get("long", 1.0)
	for i in n:
		var root := Vector3(way[i * 6], way[i * 6 + 1], way[i * 6 + 2])
		var blade := Vector3(way[i * 6 + 3], way[i * 6 + 4], way[i * 6 + 5]) - root
		for y: float in [0.0, 1.0]:
			st.set_uv(Vector2(i / (n - 1.0), y))
			st.add_vertex(root + blade * lerpf(0.0, long, y))
	var m := BladeArc.new()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	var c: Color = o.get("color", Color(0.25, 0.5, 1.0))
	mat.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("sweep", o.get("secs", 0.055))
	mat.set_shader_parameter("stays", o.get("stays", 1.0))
	mat.set_shader_parameter("seed", randf() * 40.0)
	m.material_override = mat
	m._t = -float(o.get("late", 0.0))
	m._life = float(o.get("secs", 0.055)) + 0.32 * float(o.get("stays", 1.0))
	m.visible = m._t >= 0.0
	f.add_child(m)
	var turn := Basis(Vector3.UP, f.intent.yaw) * Basis(Vector3.RIGHT, f.intent.pitch * float(o.get("leans", 0.5))) * Basis(Vector3.UP, PI)
	var mid := Vector3(0, 1.25, 0)
	m.transform = Transform3D(turn.scaled(Vector3.ONE * f.size()), (mid - turn * mid) * f.size())


func _process(dt: float) -> void:
	_t += dt
	visible = _t >= 0.0
	(material_override as ShaderMaterial).set_shader_parameter("t", _t)
	if _t > _life:
		queue_free()
