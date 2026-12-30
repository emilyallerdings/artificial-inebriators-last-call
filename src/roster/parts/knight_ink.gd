extends Node3D
## How the Roaring Knight is drawn: black, with a white line round everything that stays as wide on the screen from afar, and echoes: copies of
## the line alone, in the pose of a moment ago, which drift off behind, get darker and go out. They come while the Knight stands still, too.
##   Ink.put_on(body)   once everything is in the hands. Nothing in the game depends on it.

const COPIES := 9
const EVERY := 0.05 ## Seconds between two echoes.
const DRIFT := Vector3(0.35, 0.55, 1.5) ## Metres a second, seen from the Knight: right, up, back.
const FAR := 45.0 ## Metres: nobody can make them out from further away.

const LINE := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float pixels = 1.5;
uniform float swell = -1.0;
void vertex() {
	float away = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.1);
	float pixel = 2.0 * away / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += normalize(NORMAL) * swell * clamp(pixels * pixel - 0.004, 0.0, 0.03) / length(MODEL_MATRIX[1].xyz);
}
void fragment() { ALBEDO = tint; }"

## The same line, added to what is behind it and cut into fine rows.
const ECHO := "shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float strength = 0.0;
uniform float near = 1.0; // 1: they fade right in front of the camera.
uniform float swell = -1.0;
varying float high;
void vertex() {
	float away = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.1);
	float pixel = 2.0 * away / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += normalize(NORMAL) * swell * clamp(1.1 * pixel - 0.004, 0.0, 0.03) / length(MODEL_MATRIX[1].xyz);
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y * 34.0;
}
void fragment() {
	float rows = mix(step(0.42, fract(high)), 0.58, smoothstep(0.3, 0.6, fwidth(high)));
	float clear = mix(1.0, smoothstep(1.4, 3.6, length(VERTEX)), near);
	ALBEDO = tint;
	ALPHA = strength * rows * clear;
}"

## The black of an echo can't be seen, but it hides whatever line is behind it.
const HOLE := "shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_always, shadows_disabled, fog_disabled;
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.004; }"

## Static, as in the game when the Knight is hit: the whole figure is cut into fine columns that are pulled up and down into a jagged line.
## It takes SLICES copies on the same bones, each a little higher than the last; each of them only draws the columns that belong at its height.
const SLICES := 13
const JAG := 0.25 ## Metres a column is pulled up or down at most.
const JAGGED := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(0.0);
uniform float swell = 0.0;
uniform float slice = 0.0;
uniform float slices = 11.0;
uniform float jag = 0.0;
uniform float frame = 0.0;
varying float across;
float tooth(float i) {
	float h = fract(i * 0.7548777 + frame * 0.5698403);
	h = fract((h + 3.1) * (h * 17.3 + 5.7));
	return (mod(i, 2.0) < 0.5 ? -1.0 : 1.0) * mix(0.25, 1.0, h);
}
void vertex() {
	float away = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.1);
	float pixel = 2.0 * away / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += normalize(NORMAL) * swell * clamp(1.5 * pixel - 0.004, 0.0, 0.03) / length(MODEL_MATRIX[1].xyz);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	across = dot(at - NODE_POSITION_WORLD, INV_VIEW_MATRIX[0].xyz);
	at.y += (slice / (slices - 1.0) * 2.0 - 1.0) * jag;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment() {
	float x = across / 0.032 + 400.0;
	float pull = mix(tooth(floor(x)), tooth(floor(x) + 1.0), fract(x));
	if (abs((pull + 1.0) * 0.5 * (slices - 1.0) - slice) > 0.5) { discard; }
	ALBEDO = tint;
}"

static var _shaders := {}

var body: Body
var tint := Color.WHITE
var strong := 1.0 ## How bright they are; moves turn it up for a moment.
var wild := 0.0 ## 0-1: they tear loose in all directions, as when the Knight roars.
var _lines: Array[ShaderMaterial] = []
var _blacks: Array[BaseMaterial3D] = []
var _echoes: Array[Dictionary] = [] ## root, sk, line, hole, age
var _next := 0
var _wait := 0.0
var _alt := 0
var _crackle := 0.0 ## Seconds of static left.
var _real: Array[MeshInstance3D] = []
var _slices: Array[MeshInstance3D] = []
var _jagged: Array[ShaderMaterial] = []
var _frame := 0.0


static func shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


## Swaps the material called Outline for the line that keeps its width.
static func line(part: Node, next: Material = null) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for m: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(i)
			if was == null:
				continue
			if was.resource_name.begins_with("Outline"):
				var mat := ShaderMaterial.new()
				mat.shader = shader(LINE)
				mat.next_pass = next
				m.set_surface_override_material(i, mat)
				out.append(mat)
			elif was.resource_name.begins_with("Black"):
				var b := m.get_active_material(i) as BaseMaterial3D
				if m.get_surface_override_material(i) == null:
					b = b.duplicate()
					m.set_surface_override_material(i, b)
				b.metallic_specular = 0.0
				b.roughness = 1.0
	return out


static func put_on(b: Body) -> Node3D:
	var n: Node3D = load("res://src/roster/parts/knight_ink.gd").new()
	n.body = b
	n._lines = line(b.model, b._overlay)
	for m in b.materials:
		if m.resource_name.begins_with("Black"):
			n._blacks.append(m)
	b.set_meta("ink", n)
	b.add_child(n)
	return n


## All of the Knight turns white, 0-1.
func glare(much: float) -> void:
	for m in _blacks:
		m.emission_enabled = much > 0.0
		m.emission = tint
		m.emission_energy_multiplier = much * 1.6


## Turns him into static for so many seconds; it calms down at the end.
func crackle(secs: float) -> void:
	if is_processing():
		_crackle = maxf(_crackle, secs)


func is_static() -> bool:
	return _crackle > 0.0


func _static(dt: float) -> void:
	var was := _crackle > 0.0
	_crackle = maxf(_crackle - dt, 0.0)
	if _crackle <= 0.0:
		if was:
			for m in _slices:
				m.visible = false
			for m in _real:
				m.visible = not (m == body.get_meta("face", null) and (body.get_meta("wild") as Node3D).visible)
		return
	if _slices.is_empty():
		_slice()
	if not was:
		for m in _real:
			m.visible = false
	for i in _slices.size(): # Whoever may not see the real one doesn't see these.
		var real := _real[i / SLICES]
		_slices[i].visible = true
		_slices[i].layers = real.layers
		_slices[i].transparency = real.transparency
	_frame += dt * 16.0
	for m in _jagged:
		m.set_shader_parameter("jag", JAG * smoothstep(0.0, 0.22, _crackle))
		m.set_shader_parameter("frame", floorf(_frame))
		if m.get_meta("line"):
			m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))


func _slice() -> void:
	for k in SLICES:
		for lined: bool in [false, true]:
			var m := ShaderMaterial.new()
			m.shader = shader(JAGGED)
			m.set_shader_parameter("slice", float(k))
			m.set_shader_parameter("slices", float(SLICES))
			m.set_shader_parameter("swell", -1.0 if lined else 0.0)
			m.set_meta("line", lined)
			_jagged.append(m)
	for m: MeshInstance3D in body.model.find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("Wild") or not (m.visible or m == body.get_meta("face", null)):
			continue
		_real.append(m)
		for k in SLICES:
			var c := MeshInstance3D.new()
			c.mesh = m.mesh
			c.skin = m.skin
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			c.extra_cull_margin = JAG
			for i in m.mesh.get_surface_count():
				var of := m.mesh.surface_get_material(i)
				c.set_surface_override_material(i, _jagged[k * 2 + (0 if of and of.resource_name.begins_with("Black") else 1)])
			m.get_parent().add_child(c)
			c.transform = m.transform
			c.skeleton = m.skeleton
			_slices.append(c)


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or body.poser == null:
		set_process(false)
		return
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	for i in COPIES:
		_echoes.append(_copy())
	body.poser.sk.skeleton_updated.connect(_take)


func _copy() -> Dictionary:
	var root := body.model.duplicate(0) as Node3D
	var ink := ShaderMaterial.new()
	ink.shader = shader(ECHO)
	var hole := ShaderMaterial.new()
	hole.shader = shader(HOLE)
	for n in root.find_children("*", "", true, false):
		if n is AnimationPlayer or n is SkeletonModifier3D or n is AudioStreamPlayer3D or n is Light3D or n is GPUParticles3D:
			n.queue_free()
		elif n is MeshInstance3D:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			n.layers = 2
			for i in n.mesh.get_surface_count():
				var was: Material = n.mesh.surface_get_material(i)
				n.set_surface_override_material(i, hole if was and was.resource_name.begins_with("Black") else ink)
	root.visible = false
	add_child(root)
	var same := func(what: String) -> Node3D: return root.get_node_or_null(body.model.get_path_to(body.get_meta(what))) if body.has_meta(what) else null
	var held: Node3D = same.call("sword")
	return {"root": root, "sk": Body._skeleton(root), "line": ink, "hole": hole, "age": 99.0, "held": held, "wild": same.call("wild"), "face": same.call("face")}


## The pose is ready, with everything that goes on top of it.
func _take() -> void:
	if _wait > 0.0 or not is_inside_tree() or not body.is_visible_in_tree():
		return
	_wait = EVERY
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(body.global_position) > FAR:
		return
	if body.alt != _alt:
		_alt = body.alt
		tint = (AltColors.SETS[(_alt - 1) % AltColors.SETS.size()][1] as Color).lerp(Color.WHITE, 0.12).srgb_to_linear()
		for m in _lines:
			m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	var e := _echoes[_next]
	_next = (_next + 1) % COPIES
	if e.held:
		e.held.visible = (body.get_meta("sword") as Node3D).visible
	if e.wild:
		var real: MeshInstance3D = body.get_meta("wild")
		e.wild.visible = real.visible
		if real.visible and real.get_blend_shape_count() > 0:
			e.wild.set_blend_shape_value(0, real.get_blend_shape_value(0))
		if e.face:
			e.face.visible = not real.visible
	var from := body.poser.sk
	var to: Skeleton3D = e.sk
	for b in from.get_bone_count():
		to.set_bone_pose_position(b, from.get_bone_pose_position(b))
		to.set_bone_pose_rotation(b, from.get_bone_pose_rotation(b))
		to.set_bone_pose_scale(b, from.get_bone_pose_scale(b))
	e.root.global_transform = body.model.get_global_transform_interpolated() if body.model.is_inside_tree() else body.model.global_transform
	e.way = body.global_basis.orthonormalized() * DRIFT * body.height / 2.15
	if wild > 0.0:
		e.way += Vector3(randfn(0.0, 1.0), randfn(0.0, 0.7), randfn(0.0, 1.0)) * 1.6 * wild
	e.grow = 1.0 + 0.55 * wild
	e.age = 0.0
	e.line.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	for i in COPIES: # The newest first: it covers those behind it.
		var k := posmod(_next - 1 - i, COPIES)
		_echoes[k].hole.render_priority = -60 + 2 * i
		_echoes[k].line.render_priority = -59 + 2 * i


func _process(dt: float) -> void:
	_wait -= dt
	_static(dt)
	strong = move_toward(strong, 1.0, dt * 2.0)
	var last := EVERY * COPIES
	for e in _echoes:
		e.age += dt
		var x: float = e.age / last
		e.root.visible = x < 1.0
		if x >= 1.0:
			continue
		e.root.global_position += e.way * dt
		if e.grow > 1.0:
			e.root.scale *= pow(e.grow, dt / last)
		e.line.set_shader_parameter("strength", clampf(pow(1.0 - x, 1.5) * 0.75 * strong, 0.0, 1.0) * smoothstep(0.0, 0.12, x) * (1.0 - body._ghost))
