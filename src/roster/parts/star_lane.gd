extends MeshInstance3D
## Where Ora Rush is about to go: arrows on the floor, or through the air if that is where he goes, filling up while he winds up, and a bar where he will stop. Everybody sees it.

const Self := preload("res://src/roster/parts/star_lane.gd")
const STEPS := 18
const HALF := 0.85

const SHADER_CODE := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float full = 0.0; uniform float fade = 1.0; uniform float metres = 10.0;
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float m = UV.y * metres; float a = fract((m + x * 0.75) / 1.1 - TIME * 2.2); float arrow = smoothstep(0.0, 0.08, a) * (1.0 - smoothstep(0.4, 0.48, a)) * (1.0 - smoothstep(0.7, 0.76, x));
	float edge = smoothstep(0.84, 0.9, x); float stop = smoothstep(metres - 0.3, metres - 0.22, m); float lit = step(UV.y, full);
	ALBEDO = mix(vec3(0.45, 0.2, 0.95), vec3(1.5, 0.85, 2.4), lit); ALPHA = clamp(edge * 0.9 + arrow * mix(0.35, 0.9, lit) + stop + 0.1 + lit * 0.12, 0.0, 1.0) * fade * smoothstep(0.0, 0.06, UV.y); }"
static var _shader: Shader
var _mat: ShaderMaterial


static func draw(arena: Arena) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var n: MeshInstance3D = Self.new()
	arena.fx.add_child(n)
	return n


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## feet: where he stands. full: 0-1, how much of the windup is over. free: through the air.
func lay(arena: Arena, feet: Vector3, way: Vector3, far: float, full: float, free := false) -> void:
	var side := way.cross(Vector3.UP)
	side = (side.normalized() if side.length() > 0.05 else Vector3.RIGHT) * HALF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var y := feet.y
	for i in STEPS + 1:
		var k := float(i) / STEPS
		var p := feet + way * far * k
		if free:
			p.y += 0.06
			var floor_ := arena.ray(p + Vector3.UP * 0.9, p) # Not into the ground.
			if not floor_.is_empty():
				p.y = floor_.position.y + 0.06
		else:
			var hit := arena.ray(Vector3(p.x, y + 1.0, p.z), Vector3(p.x, y - 4.0, p.z))
			y = hit.position.y if not hit.is_empty() else y
			p.y = y + 0.06
		st.set_uv(Vector2(0, k))
		st.add_vertex(p - side)
		st.set_uv(Vector2(1, k))
		st.add_vertex(p + side)
	mesh = st.commit()
	_mat.set_shader_parameter("full", full)
	_mat.set_shader_parameter("metres", far)


func go(secs := 0.35) -> void:
	var t := create_tween()
	t.tween_method(func(x: float) -> void: _mat.set_shader_parameter("fade", x), 1.0, 0.0, secs)
	t.tween_callback(queue_free)
