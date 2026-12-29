extends MeshInstance3D
## A tortilla that rolls itself round somebody, stays for a while and falls off. Only looks: what holds them to the spot
## meanwhile is the buff that comes with the hit (see rat_chef.gd).

const Self := preload("res://src/roster/parts/tortilla_wrap.gd")
const STAYS := 2.0 ## Seconds, and how long they are rooted.
const ROLLS := 0.24

const DOUGH := "shader_type spatial;
render_mode cull_disabled;
uniform float curl = 0.05; // 0 flat, 1 all the way round
uniform float wide = 0.5; // the roll's radius
uniform float tall = 0.6; // half its height
varying vec2 at;
float spot(vec2 p) {
	vec2 c = floor(p);
	float d = 9.0;
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) {
		vec2 q = c + vec2(float(x), float(y));
		vec2 h = fract(sin(vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3)))) * 43758.5);
		d = min(d, length(q + h - p) / (0.35 + h.x * 0.75));
	} }
	return 1.0 - smoothstep(0.18, 0.42, d);
}
void vertex() {
	float u = VERTEX.x;
	float v = VERTEX.y;
	float c = max(curl, 0.02);
	float a = u * 3.77 * c; // A bit more than once round, so the ends overlap.
	float r = wide * (1.0 + 0.07 * u * c) * mix(1.0, 0.8 + 0.2 * smoothstep(-1.0, 0.1, v), c);
	float h = v * tall * pow(max(1.0 - pow(abs(u), 5.0), 0.0), 0.35);
	at = vec2(u * 3.77 * wide, h);
	VERTEX = vec3(sin(a) * r / c, h, wide - (1.0 - cos(a)) * r / c);
	NORMAL = normalize(vec3(sin(a), 0.0, cos(a)));
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float toast = spot(at * 6.0) * 0.75 + spot(at * 13.0 + 4.0) * 0.3;
	ALBEDO = mix(vec3(0.9, 0.77, 0.5), vec3(0.5, 0.28, 0.1), clamp(toast, 0.0, 1.0));
	EMISSION = ALBEDO * 0.1;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}"

static var _shader: Shader
static var _sheet: ArrayMesh


static func around(v: Fighter) -> void:
	if v.has_meta("wrap") and is_instance_valid(v.get_meta("wrap")):
		(v.get_meta("wrap") as Node).queue_free()
	if _sheet == null:
		_shader = Shader.new()
		_shader.code = DOUGH
		_sheet = _grid()
	var w: MeshInstance3D = Self.new()
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("wide", clampf(v.def.radius * 0.95, 0.4, 1.2))
	m.set_shader_parameter("tall", v.def.height * 0.29)
	w.mesh = _sheet
	w.material_override = m
	w.layers = 2
	w.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	v.body.turner.add_child(w)
	w.position = Vector3(0, v.def.height * 0.47, 0)
	v.set_meta("wrap", w)
	var curl := func(x: float) -> void: m.set_shader_parameter("curl", x)
	var t := w.create_tween()
	t.tween_method(curl, 0.12, 1.0, ROLLS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(STAYS - ROLLS)
	t.tween_method(curl, 1.0, 0.25, 0.3).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(w, "position:y", 0.0, 0.45).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(w, "position:z", 0.5, 0.45)
	t.parallel().tween_property(w, "scale", Vector3.ONE * 0.1, 0.2).set_delay(0.3)
	t.tween_callback(w.queue_free)


static func _grid() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 48
	var ny := 14
	for i in nx + 1:
		for j in ny + 1:
			st.add_vertex(Vector3(2.0 * i / nx - 1.0, 2.0 * j / ny - 1.0, 0))
	for i in nx:
		for j in ny:
			var k := i * (ny + 1) + j
			for q: int in [k, k + 1, k + ny + 1, k + 1, k + ny + 2, k + ny + 1]:
				st.add_index(q)
	return st.commit()
