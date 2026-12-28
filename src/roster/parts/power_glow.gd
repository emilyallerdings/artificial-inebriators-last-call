extends Node3D
## Somebody who has powered up, so that nobody can miss it: flames up their whole body, a burning rim and bands of light running over it,
## and a ring on the floor that closes as the time runs out. Hangs on the fighter and not on a body, and goes on in the next one when they
## turn into somebody else.
##   PowerGlow.on(f, "nyes", GREEN)     burns while they have that buff

const Self := preload("res://src/roster/parts/power_glow.gd")
const Dev := preload("res://src/roster/parts/dev_props.gd")
const WIDE := 1.25 ## Of the ring, in metres.

const SHINE := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
uniform float strength = 0.0;
varying float high;
void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float band = pow(0.5 + 0.5 * sin(high * 9.0 - TIME * 11.0), 6.0);
	ALBEDO = (tint * (0.16 + 1.9 * rim + 0.4 * band) + vec3(0.5) * rim * rim) * strength;
}"
const RING := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform float strength = 0.0;
uniform float left = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.x, -p.y) / TAU + 0.5;
	float line = smoothstep(0.06, 0.02, abs(r - 0.86)) * step(a, left);
	float thin = smoothstep(0.025, 0.0, abs(r - 0.86)) * 0.35;
	float teeth = smoothstep(0.1, 0.03, abs(r - 0.68)) * step(0.55, fract(a * 16.0 + TIME * 0.5)) * 0.55;
	float glow = smoothstep(1.0, 0.0, r) * 0.22;
	ALBEDO = tint * (line * 1.7 + thin + teeth + glow) * strength;
}"

var f: Fighter
var buff := ""
var level := 0.0
var _body: Body ## The one that shines.
var _shine := ShaderMaterial.new()
var _after: Material ## What came after the skin before.
var _ring := MeshInstance3D.new()
var _floor := ShaderMaterial.new()
var _fire: Node3D
var _age := 0.0


static func on(who: Fighter, buff_: String, color: Color) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	n.buff = buff_
	var hot := Color(color.r * 1.5, color.g * 1.5, color.b * 1.5)
	for m: Array in [[n._shine, SHINE], [n._floor, RING]]:
		var s := Shader.new()
		s.code = m[1]
		m[0].shader = s
		m[0].set_shader_parameter("tint", color)
	n._fire = Dev.flames(Color(color.darkened(0.15), 0.15), Color(hot.lerp(Color.WHITE, 0.35), 0.16), color)
	n.add_child(n._fire)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * WIDE * 2.0
	n._ring.mesh = q
	n._ring.material_override = n._floor
	n._ring.position.y = 0.07
	n._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(n._ring)
	who.add_child(n)
	n._burn(false)
	n._wear(who.body) # For the first second, so that the graphics card has seen it before it is needed.
	return n


func _burn(yes: bool) -> void:
	for p in _fire.get_children():
		if p is GPUParticles3D:
			p.emitting = yes


## Puts the shine on a body and takes it off the one before. null: off.
func _wear(b: Body) -> void:
	if is_instance_valid(_body):
		for m in _body.materials:
			if m.next_pass == _shine:
				m.next_pass = _after
	_body = b
	if b == null or b.materials.is_empty():
		return
	_after = b.materials[0].next_pass
	_shine.next_pass = _after
	for m in b.materials:
		if m.next_pass == _after: # Not what has a look of its own there.
			m.next_pass = _shine


func _process(dt: float) -> void:
	_age += dt
	var on_ := f.alive() and f.has_buff(buff)
	var was := level
	level = move_toward(level, 1.0 if on_ else 0.0, dt * 5.0)
	var want: Body = f.body if level > 0.0 or _age < 1.0 else null
	if want != _body:
		_wear(want)
	if (level > 0.0) != (was > 0.0):
		_burn(level > 0.0)
	var k := level
	if on_:
		var left: float = f.buffs[buff].left
		_floor.set_shader_parameter("left", left / maxf(float(f.buffs[buff].full), 0.01))
		if left < 1.3: # Flickers before it goes out.
			k *= 0.35 + 0.65 * float(sin(left * 27.0) > -0.2)
	if f.flag("unseen") or f.shut_in() >= 0:
		k = 0.0
	visible = k > 0.0 or _age < 1.0
	_shine.set_shader_parameter("strength", k * (0.9 + 0.12 * sin(_age * 9.0)))
	_floor.set_shader_parameter("strength", k * float(f.grounded()))
	(_fire.get_child(2) as OmniLight3D).light_energy = k * (3.2 + 0.6 * sin(_age * 25.0))
	scale = Vector3.ONE * f.size() * f.def.height / 1.8
