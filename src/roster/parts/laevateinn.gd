extends Node3D
## Laevateinn, the owner's model (assets/weapons/laevateinn.glb), with a blade of fire that grows out of its head when it is lit.
## Grip at the origin, +Z forward.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const MODEL := preload("res://assets/weapons/laevateinn.glb")
## In the model's own measures: where on the shaft she holds it, and the point of its head.
const GRIP := Vector3(0.275, -0.42, 0.0)
const HEAD := Vector3(0.1, 0.76, 0.0)
const SIZE := 1.2
const FIRE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable;
uniform float heat = 0.0;
uniform float seed = 0.0;
void vertex() {
	float k = UV.y;
	VERTEX.x += sin(TIME * 13.0 + k * 9.0 + seed) * 0.09 * k * k;
}
void fragment() {
	float k = UV.y;
	float side = abs(UV.x * 2.0 - 1.0);
	float n = texture(noise, vec2(UV.x * 0.5 + seed, k * 0.9 - TIME * 1.6)).r;
	float leaf = pow(sin(3.1416 * pow(clamp(k * 0.93 + 0.07, 0.0, 1.0), 0.62)), 0.75);
	float body = smoothstep(0.0, 0.3, leaf * (0.65 + 0.6 * n) - side);
	float core = smoothstep(0.1, 0.7, leaf * 0.75 - side);
	vec3 col = mix(vec3(0.9, 0.05, 0.0), vec3(1.0, 0.24, 0.02), body * n * 1.6);
	ALBEDO = mix(col, vec3(1.0, 0.62, 0.16), core * (0.35 + 0.5 * n));
	ALPHA = body * clamp(heat * 1.4, 0.0, 1.0) * (0.35 + 0.5 * n);
}"

static var _shader: Shader
static var _noise: NoiseTexture2D

var _flame := Node3D.new()
var _mats: Array[ShaderMaterial] = []
var _staff := MODEL.instantiate() as Node3D


func _init() -> void:
	var along := (HEAD - GRIP).normalized()
	var turn := Basis(Vector3.BACK.cross(along), Vector3.BACK, along).transposed() # Its shaft along +Z, flat side up.
	_staff.transform = Transform3D(turn * SIZE, -(turn * GRIP) * SIZE)
	for part in _parts():
		var paint := part.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
		paint.vertex_color_use_as_albedo = true # Its black and red are painted onto the points of the model.
		part.set_surface_override_material(0, paint)
	add_child(_staff)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FIRE
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		_noise = NoiseTexture2D.new()
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		_noise.noise = n
	for i in 3: # Three crossed leaves, so it looks full from every side.
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("noise", _noise)
		m.set_shader_parameter("seed", i * 0.37)
		_mats.append(m)
		var leaf := Kit.shape(_leaf(), m)
		leaf.rotation.z = i * PI / 3.0
		leaf.extra_cull_margin = 12.0
		_flame.add_child(leaf)
	_flame.position.z = HEAD.distance_to(GRIP) * SIZE - 0.1
	add_child(_flame)
	light(0.0, 1.0)


## heat 0-1, how long the fire is in metres, and how many times as thick as usual.
func light(heat: float, long: float, thick := 1.0) -> void:
	_flame.visible = heat > 0.01
	_flame.scale = Vector3((0.45 + 0.55 * heat) * thick, (0.45 + 0.55 * heat) * thick, maxf(long, 0.05))
	for part in _parts():
		var m := part.get_surface_override_material(0) as BaseMaterial3D # Its own once Body.dress has been over it.
		if m:
			m.emission_enabled = heat > 0.01
			m.emission = Color("ff2a08")
			m.emission_energy_multiplier = 0.02 * heat # Glows through the black a little.
	for m in _mats:
		m.set_shader_parameter("heat", heat)


func _parts() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if _staff is MeshInstance3D:
		out.append(_staff)
	out.append_array(_staff.find_children("*", "MeshInstance3D", true, false))
	return out


## A strip one metre long (+Z), in enough pieces to wave.
static func _leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var k := i / 16.0
		for x: float in [0.0, 1.0]:
			st.set_uv(Vector2(x, k))
			st.add_vertex(Vector3((x - 0.5) * 1.3, 0, k))
	return st.commit()
