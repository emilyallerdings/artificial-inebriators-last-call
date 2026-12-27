class_name AltColors
extends Node
## Other clothes for the second, third... of the same fighter, made while the game runs from the colours they have. Bright colours turn
## round the colour wheel, greys and blacks take on a tint, and skin, eyes and mouths stay as they are. Used through Body.wear().

## For each: how far the colours turn (degrees), the tint for greys, how strong that is, how much colour is left, how bright.
const SETS := [
	[150.0, Color(0.32, 0.52, 1.0), 0.75, 1.0, 1.0],
	[285.0, Color(1.0, 0.3, 0.26), 0.75, 1.0, 1.0],
	[215.0, Color(1.0, 0.74, 0.2), 0.75, 1.0, 1.0],
	[90.0, Color(0.32, 0.9, 0.38), 0.75, 1.0, 1.0],
	[40.0, Color(0.72, 0.36, 1.0), 0.75, 1.0, 1.0],
	[0.0, Color(0.86, 0.94, 1.0), 0.5, 0.14, 1.5], # All in white.
	[180.0, Color(0.25, 0.95, 0.95), 0.8, 0.45, 0.62], # Dark.
]
const KEEP := ["skin", "eye", "iris", "pupil", "face", "teeth", "tooth", "tongue", "mouth", "gums", "sclera", "vein", "lid_"]

## _turned() below does the same to a single colour.
const PAINT := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform float turn;
uniform vec3 tint;
uniform float strength;
uniform float left;
uniform float light;
uniform float skin;
vec3 to_hsv(vec3 c) {
	vec4 p = mix(vec4(c.bg, -1.0, 2.0 / 3.0), vec4(c.gb, 0.0, -1.0 / 3.0), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 0.00001)), d / (q.x + 0.00001), q.x);
}
vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 was = texture(TEXTURE, UV);
	vec3 h = to_hsv(was.rgb);
	float deg = h.x * 360.0;
	float flesh = skin * smoothstep(4.0, 10.0, deg) * smoothstep(42.0, 34.0, deg) * smoothstep(0.1, 0.18, h.y) * smoothstep(0.72, 0.6, h.y) * smoothstep(0.3, 0.45, h.z);
	flesh = max(flesh, skin * smoothstep(3.0, 8.0, deg) * smoothstep(40.0, 33.0, deg) * smoothstep(0.045, 0.075, h.y) * smoothstep(0.4, 0.3, h.y) * smoothstep(0.78, 0.88, h.z)); // Pale people.
	float bright = smoothstep(0.14, 0.34, h.y) * smoothstep(0.05, 0.16, h.z);
	vec3 a = to_rgb(vec3(fract(h.x + turn), h.y * left, min(h.z * light, 1.0)));
	vec3 b = h.z * mix(vec3(1.0), tint * 1.12, strength) + tint * strength * 0.13 * (1.0 - h.z);
	b = min(b * light, vec3(1.0));
	COLOR = vec4(mix(mix(b, a, bright), was.rgb, flesh), was.a);
}"

static var _shader: Shader
static var _made := {} ## [texture, set, skin] -> weakref of the new one: the next body that needs it has it at once.

var body: Body
var _view: SubViewport
var _rect: TextureRect


## The colours of this fighter for the number-th (1 and up) who picked them.
static func put_on(b: Body, number: int) -> void:
	var n := AltColors.new()
	n.body = b
	b.add_child(n)
	n._go((number - 1) % SETS.size())


func _go(which: int) -> void:
	var own: Array[BaseMaterial3D] = body.materials.duplicate()
	var jobs := {} ## [texture, tinted] -> [[material, property], ...]
	for m in own:
		var low := m.resource_name.to_lower()
		if KEEP.any(func(k: String) -> bool: return k in low):
			continue
		if m.albedo_texture:
			jobs.get_or_add([m.albedo_texture, true], []).append([m, "albedo_texture"])
		else:
			m.albedo_color = _turned(m.albedo_color, which, true)
		if m.emission_enabled:
			if m.emission_texture == null:
				m.emission = _turned(m.emission, which, false)
			elif m.emission_texture == m.albedo_texture:
				jobs[[m.albedo_texture, true]].append([m, "emission_texture"])
			else:
				jobs.get_or_add([m.emission_texture, false], []).append([m, "emission_texture"])
	if DisplayServer.get_name() != "headless": # Nothing to paint with there, and nobody to see it.
		for j: Array in jobs:
			var t := await _painted(j[0], which, j[1])
			for to: Array in jobs[j]:
				if t:
					to[0].set(to[1], t)
	queue_free()


## A picture in the new colours. Drawn by the graphics card, then read back for its smaller versions, or it would flicker from afar.
func _painted(was: Texture2D, which: int, tinted: bool) -> Texture2D:
	var key := [was, which, tinted]
	if _made.has(key):
		var got: Variant = _made[key].get_ref()
		if got:
			return got
	if not is_inside_tree():
		await tree_entered
	if _view == null:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = PAINT
		_view = SubViewport.new()
		_view.disable_3d = true
		_view.transparent_bg = true
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_rect = TextureRect.new()
		_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rect.material = ShaderMaterial.new()
		(_rect.material as ShaderMaterial).shader = _shader
		_view.add_child(_rect)
		add_child(_view)
	var size := Vector2i(was.get_size())
	_view.size = size
	_rect.size = size
	_rect.texture = was
	var p: ShaderMaterial = _rect.material
	var s: Array = SETS[which]
	p.set_shader_parameter("turn", s[0] / 360.0)
	p.set_shader_parameter("tint", Vector3(s[1].r, s[1].g, s[1].b))
	p.set_shader_parameter("strength", s[2] if tinted else 0.0)
	p.set_shader_parameter("left", s[3] if tinted else 1.0)
	p.set_shader_parameter("light", s[4] if tinted else 1.0)
	p.set_shader_parameter("skin", 1.0)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	img.generate_mipmaps()
	var made := ImageTexture.create_from_image(img)
	_made[key] = weakref(made)
	return made


static func _turned(c: Color, which: int, tinted: bool) -> Color:
	var s: Array = SETS[which]
	var deg := c.h * 360.0
	if deg > 7.0 and deg < 38.0 and c.s > 0.14 and c.s < 0.66 and c.v > 0.4: # Skin.
		return c
	if c.s > 0.24 and c.v > 0.1:
		return Color.from_hsv(fposmod(c.h + s[0] / 360.0, 1.0), c.s * (s[3] if tinted else 1.0), c.v * (s[4] if tinted else 1.0), c.a)
	if not tinted:
		return c
	var t: Color = s[1]
	var k: float = s[2]
	var out := Color(1, 1, 1).lerp(t * 1.12, k) * c.v + t * k * 0.13 * (1.0 - c.v)
	return Color(minf(out.r * s[4], 1.0), minf(out.g * s[4], 1.0), minf(out.b * s[4], 1.0), c.a)
