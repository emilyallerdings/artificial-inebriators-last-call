class_name Backdrop
extends TextureRect
## The live 3D picture behind the menus: a map after closing time, a slow camera, and a few fighters standing in it.
## Behind busy screens it is blurred, darkened and stands still, which also costs nothing.

const SHADER := "shader_type canvas_item;
uniform float soft = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec3 c = vec3(0.0);
	if (soft > 0.01) {
		float n = 0.0;
		for (int i = 0; i < 72; i++) {
			float a = float(i) * 2.39996;
			vec2 o = vec2(cos(a), sin(a)) * sqrt(float(i) + 0.5) * 0.0026 * soft;
			o.x *= 0.5625;
			c += texture(TEXTURE, UV + o).rgb;
			n += 1.0;
		}
		c /= n;
	} else {
		c = texture(TEXTURE, UV).rgb;
	}
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.5, 0.2, 0.42), dark * 0.55) * (1.0 - dark * 0.45);
	float side = smoothstep(0.62, 0.0, UV.x) * (1.0 - dark);
	c *= 1.0 - side * 0.72;
	COLOR = vec4(c, 1.0);
}"

var port := SubViewport.new()
var cam := Camera3D.new()
var map: ArenaMap
var dolls: Array[Doll] = []
var _t := 0.0
var _mat := ShaderMaterial.new()
var _soft := 0.0
var _goal := 0.0
var _middle := Vector3.ZERO
var _from := Vector3.ZERO


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	port.own_world_3d = true
	port.size = Vector2i(1920, 1080)
	port.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	port.positional_shadow_atlas_size = 4096
	add_child(port)
	texture = port.get_texture()
	var s := Shader.new()
	s.code = SHADER
	_mat.shader = s
	material = _mat


func fill(map_id: String, ids: Array) -> void:
	map = load("res://src/maps/%s.gd" % map_id).new()
	map.rng.seed = 7
	port.add_child(map)
	map.build()
	port.add_child(cam)
	cam.fov = 42.0
	cam.current = true
	cam.attributes = CameraAttributesPractical.new()
	_middle = map.drink_spots[0] if not map.drink_spots.is_empty() else Vector3.ZERO
	_from = map.orbit
	# From the side the map likes to be seen from, but down among the people.
	_from = _middle + ((_from - _middle) * Vector3(1, 0, 1)).normalized() * 7.6 + Vector3.UP * 1.75
	var ahead := ((_from - _middle) * Vector3(1, 0, 1)).normalized()
	var right := Vector3.UP.cross(ahead)
	var spots := [Vector2(1.5, 1.7), Vector2(3.5, 0.3), Vector2(0.1, -0.9), Vector2(2.3, -2.4)]
	for i in mini(ids.size(), spots.size()):
		var d := Doll.new()
		port.add_child(d)
		d.position = _middle + right * spots[i].x + ahead * spots[i].y
		d.rotation.y = atan2(-ahead.x, -ahead.z) + [0.25, 0.5, -0.1, 0.2][i]
		if d.show_fighter(ids[i]):
			dolls.append(d)
	_aim()


func calm(on: bool) -> void:
	_goal = 1.0 if on else 0.0


func _process(dt: float) -> void:
	_t += dt
	_soft = move_toward(_soft, _goal, dt * 5.0)
	_mat.set_shader_parameter("soft", _soft)
	_mat.set_shader_parameter("dark", _soft)
	var still := _soft >= 1.0 or not is_visible_in_tree()
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED if still else SubViewport.UPDATE_ALWAYS
	if map and not still:
		_aim()
		if fmod(_t, 4.0) < dt and not dolls.is_empty():
			dolls.pick_random().pose()


func _aim() -> void:
	var turn := sin(_t * 0.09) * 0.16
	var at := _middle + (_from - _middle).rotated(Vector3.UP, turn)
	at.y += sin(_t * 0.13) * 0.3
	cam.look_at_from_position(at, _middle + Vector3(0, 1.3, 0))
