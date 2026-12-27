extends Node3D
## What the plasma beam leaves on walls, floors and people: a burnt line that glows, cools a little, heats up again once the
## fuse is lit, and then goes up all at once. touch() draws it; cyborg.gd decides when it blows and who it hurts.

const Self := preload("res://src/roster/parts/burn_trail.gd")
const MOST := 900
const STEP := 0.18 ## Metres between two marks.

const EMBER := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform float now;
uniform float fuse = 0.0;
uniform float left = 1.0;
uniform vec3 glow;
uniform vec3 white;
varying vec2 born;
varying vec3 place;
float hash(vec3 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec3 q = uvec3(ivec3(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2246822519u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	born = INSTANCE_CUSTOM.xy;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = noise(place * 7.0) * 0.6 + noise(place * 17.0) * 0.4;
	float r = length(p) + (n - 0.5) * 0.55;
	float age = now - born.x;
	float fresh = exp(-age * 3.2);
	float beat = 0.75 + 0.25 * sin(now * 5.0 + place.x + place.z);
	float heat = max(fresh, mix(0.42 * beat, 1.15, fuse));
	float vein = smoothstep(0.62 + fuse * 0.1, 0.12, r) * mix(smoothstep(0.32, 0.62, n), 1.0, max(fresh, fuse));
	vec3 lit = mix(glow, white, clamp(max(fresh * 1.2 - 0.3, fuse * 1.3 - 0.45), 0.0, 1.0));
	ALBEDO = mix(vec3(0.012, 0.01, 0.01), lit * (0.6 + heat), clamp(vein * heat * 1.5, 0.0, 1.0));
	ALPHA = smoothstep(0.95, 0.5, r) * 0.93 * left;
}"

static var _shader: Shader

var spots := PackedVector3Array()
var normals := PackedVector3Array()
var _marks := MultiMesh.new()
var _paint := ShaderMaterial.new()
var _now := 0.0
var _last := Vector3.INF
var _out := Vector3.UP


static func make(where: Node3D, blue: bool) -> Node3D:
	var n: Node3D = Self.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = EMBER
	var p: ShaderMaterial = n._paint
	p.shader = _shader
	p.render_priority = -1
	p.set_shader_parameter("glow", Vector3(0.05, 0.6, 3.0) if blue else Vector3(3.0, 0.55, 0.05))
	p.set_shader_parameter("white", Vector3(0.6, 1.8, 3.2) if blue else Vector3(2.8, 1.25, 0.25))
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.74, 0.62)
	var m: MultiMesh = n._marks
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = plane
	m.instance_count = MOST
	m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.material_override = p
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	n.add_child(i)
	where.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	return n


## The beam is on something here. Closes the gap to the last place if that was on the same surface.
func touch(at: Vector3, out: Vector3) -> void:
	var gap := at.distance_to(_last) if _last != Vector3.INF else INF
	if gap < STEP:
		return
	var steps := 1
	if gap < 4.0 and out.dot(_out) > 0.98 and absf((at - _last).dot(out)) < 0.05:
		steps = ceili(gap / STEP)
	var from := _last
	for k in range(1, steps + 1):
		_mark(from.lerp(at, float(k) / steps) if steps > 1 else at, out, at - from if gap < 4.0 else Vector3.ZERO)
	_last = at
	_out = out


func _mark(at: Vector3, out: Vector3, along: Vector3) -> void:
	var i := _marks.visible_instance_count
	if i >= MOST:
		return
	var x := along - out * along.dot(out)
	if x.length() < 0.01:
		x = out.cross(Vector3.RIGHT if absf(out.x) < 0.8 else Vector3.UP)
	x = x.normalized()
	_marks.set_instance_transform(i, Transform3D(Basis(x, out, x.cross(out)), at + out * (0.02 + 0.00004 * i)))
	_marks.set_instance_custom_data(i, Color(_now, randf(), 0, 0))
	_marks.visible_instance_count = i + 1
	spots.append(at)
	normals.append(out)


## fuse 0-1: how close it is to going up.
func burn(dt: float, fuse: float) -> void:
	_now += dt
	_paint.set_shader_parameter("now", _now)
	_paint.set_shader_parameter("fuse", fuse)


## 1 all there, 0 gone.
func fade(left: float) -> void:
	_paint.set_shader_parameter("left", left)


## Places along it that are at least this far apart, with the way out of the surface: [[place, out], ...]
func apart(far: float) -> Array:
	var got := []
	for i in spots.size():
		var free := true
		for g: Array in got:
			if spots[i].distance_to(g[0]) < far:
				free = false
				break
		if free:
			got.append([spots[i], normals[i]])
	return got
