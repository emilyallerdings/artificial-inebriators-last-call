extends RefCounted
## One stroke of lightning: a white-hot core in a glow, jagged, with a few arms, and gone again after two flickers. The whole of it is a single
## mesh that always turns its flat side to the camera, because somebody throws three of these a second.
##   Jagged.strike(arena, from, to, {"color": Color, "width": 0.1, "secs": 0.18, "arms": 3})

const LOOK := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float level = 1.0;
void vertex() {
	vec3 side = normalize(cross(NORMAL, CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz));
	VERTEX += side * UV.x * UV.y;
}
void fragment() {
	float x = 1.0 - abs(UV2.x);
	float core = smoothstep(0.72, 0.86, x);
	float glow = pow(x, 3.0) * 0.9;
	ALBEDO = (vec3(1.6, 1.7, 2.0) * core + tint * 2.2 * glow) * level * COLOR.r;
}"

static var _shader: Shader


static func strike(arena: Arena, from: Vector3, to: Vector3, o := {}) -> void:
	var way := to - from
	var long := way.length()
	if long < 0.2:
		return
	var color: Color = o.get("color", Color("7f8cff"))
	var width: float = o.get("width", 0.16)
	var secs: float = o.get("secs", 0.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := _path(from, to, clampi(int(long / 0.5), 4, 30), clampf(long * 0.035, 0.1, 0.45))
	_ribbon(st, path, width, 1.0, 1.0)
	for i in int(o.get("arms", 3)):
		var at: Vector3 = path[randi_range(1, path.size() - 2)]
		var off := (way.normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.9).normalized()
		_ribbon(st, _path(at, at + off * clampf(long * 0.16, 0.5, 2.6), 4, 0.14), width * 0.5, 0.7, 0.0)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = LOOK
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tint", color)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.extra_cull_margin = 1.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.fx.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	var t := n.create_tween()
	t.tween_method(func(x: float) -> void: m.set_shader_parameter("level", (1.0 - x) * (0.35 if fposmod(x * 3.0, 1.0) > 0.7 else 1.0)), 0.0, 1.0, secs)
	t.tween_callback(n.queue_free)
	arena.fx.light(to, color, 7.0, 7.0, secs)


static func _path(from: Vector3, to: Vector3, steps: int, wild: float) -> Array[Vector3]:
	var way := to - from
	var side := way.cross(Vector3.UP).normalized() if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var up := side.cross(way).normalized()
	var out: Array[Vector3] = [from]
	for i in range(1, steps):
		var x := float(i) / steps
		out.append(from + way * x + (side * randf_range(-1, 1) + up * randf_range(-1, 1)) * wild * (0.35 + sin(x * PI)))
	out.append(to)
	return out


static func _ribbon(st: SurfaceTool, path: Array[Vector3], width: float, first: float, last: float) -> void:
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var d := (b - a).normalized()
		a -= d * width * 0.25
		b += d * width * 0.25
		var wa := width * lerpf(first, last, float(i) / (path.size() - 1))
		var wb := width * lerpf(first, last, float(i + 1) / (path.size() - 1))
		for c: Array in [[a, -1.0, wa], [b, -1.0, wb], [b, 1.0, wb], [a, -1.0, wa], [b, 1.0, wb], [a, 1.0, wa]]:
			st.set_normal(d)
			st.set_uv(Vector2(c[1], c[2]))
			st.set_uv2(Vector2(c[1], 0))
			st.set_color(Color.WHITE)
			st.add_vertex(c[0])
