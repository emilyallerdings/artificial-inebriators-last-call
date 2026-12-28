extends Node3D
## The cyborg's reactor: the canister he plugs into his shoulder, and everything red on him turning nuclear blue while it burns.
## Some of that red is lamps and cables of their own, the rest is painted on his plates and is found by its colour.

const Self := preload("res://src/roster/parts/fent_reactor.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const BLUE := Color("1f8cff")
const DEEP := Color(0.0, 0.1, 0.75)
## Where it plugs in, seen from the T-pose, and which way it stands up from there. His arm is worked out to match (see cyborg.gd).
const SOCKET := Vector3(0.17, 1.69, 0.02)
const LEAN := Vector3(0.0908, 0.9079, 0.4086)
const GRIP := 0.17 ## From the nozzle to the middle of his hand.

const PAINT := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float strength = 0.0;
void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float red = smoothstep(0.3, 0.6, (c.r - c.b) / max(c.r, 0.001)) * smoothstep(0.015, 0.05, c.r);
	ALBEDO = vec3(0.03, 0.4, 1.0) * 4.2;
	ALPHA = red * clamp(strength, 0.0, 1.0);
}"

static var _shader: Shader

var f: Fighter
var level := 0.0 ## How blue he is.
var filling := 0.0 ## 0-1 while the canister empties into him.
var can: Node3D
var _fluid: Node3D
var _plates := [] ## [material, painted pass]
var _lamps := [] ## [material, albedo, emission, energy]
var _light := OmniLight3D.new()
var _sparks: GPUParticles3D
var _age := 0.0
var _painted := true
var _tween: Tween
var _empty: Node3D
var _fly := Vector3.ZERO
var _floor := 0.0


static func on(who: Fighter, body: Body) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	who.add_child(n)
	n._build(body)
	return n


func _build(body: Body) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PAINT
	for m in body.materials:
		if m.resource_name in ["cable_red", "glow", "sensor"]:
			if not m.emission_enabled:
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_energy_multiplier = 1.0
			_lamps.append([m, m.albedo_color, m.emission, m.emission_energy_multiplier])
		elif m.resource_name.begins_with("M_") and not m.resource_name in ["M_skin", "M_hands"]:
			var p := ShaderMaterial.new()
			p.shader = _shader
			p.set_shader_parameter("paint", m.albedo_texture)
			p.next_pass = m.next_pass
			m.next_pass = p # Worn for the first second, so that it is ready when he needs it.
			_plates.append([m, p])
	_light.light_color = BLUE
	_light.light_energy = 0.0
	_light.omni_range = 5.5
	_light.position.y = 1.3
	_light.visible = false
	add_child(_light)
	_sparks = GPUParticles3D.new()
	var q := ParticleProcessMaterial.new()
	q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	q.emission_box_extents = Vector3(0.4, 0.8, 0.3)
	q.direction = Vector3.UP
	q.spread = 25.0
	q.gravity = Vector3(0, 1.5, 0)
	q.initial_velocity_min = 0.6
	q.initial_velocity_max = 2.0
	q.scale_min = 0.4
	_sparks.process_material = q
	_sparks.draw_pass_1 = Fx._sprite(Vector2.ONE * 0.07, Color(0.4, 1.4, 3.2), true, Fx.dot())
	_sparks.amount = 30
	_sparks.lifetime = 0.7
	_sparks.local_coords = false
	_sparks.emitting = false
	_sparks.position.y = 1.0
	add_child(_sparks)
	can = canister()
	can.visible = false
	body.socket("DEF-hand.R").add_child(can)
	_fluid = can.get_node("fluid")


## Steel ends, a glass middle with the stuff in it, a yellow label. Grip at the origin, nozzle toward +Z.
static func canister() -> Node3D:
	var steel := Kit.matte(Color("9aa1aa"), 0.35)
	var dark := Kit.matte(Color("22252b"), 0.5)
	var lie := Vector3(90, 0, 0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 1.0, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	var n := Kit2.group([
		Kit2.part(Kit2.tube(0.05, 0.05, 0.17, 20), glass, Vector3(0, 0, 0.005), lie),
		Kit2.part(Kit2.tube(0.056, 0.056, 0.035, 20), steel, Vector3(0, 0, 0.1), lie), Kit2.part(Kit2.tube(0.05, 0.022, 0.03, 20), dark, Vector3(0, 0, 0.13), lie),
		Kit2.part(Kit2.tube(0.02, 0.016, 0.04, 12), steel, Vector3(0, 0, 0.16), lie),
		Kit2.part(Kit2.tube(0.056, 0.056, 0.04, 20), steel, Vector3(0, 0, -0.1), lie), Kit2.part(Kit2.hoop(0.026, 0.042), dark, Vector3(0, 0, -0.145), Vector3(0, 0, 90)),
		Kit2.part(Kit2.tube(0.0575, 0.0575, 0.012, 20), Kit.matte(Color("f2c21a"), 0.5), Vector3(0, 0, -0.1), lie)])
	var fluid := Node3D.new() # Its foot is at the nozzle end, so it sinks that way.
	fluid.name = "fluid"
	fluid.position.z = 0.085
	fluid.add_child(Kit2.part(Kit2.tube(0.042, 0.042, 0.165, 16), Kit.glow(BLUE, 3.5), Vector3(0, 0, -0.0825), lie, false))
	n.add_child(fluid)
	for i in 2:
		var l := Label3D.new()
		l.text = "FENT"
		l.font = Type.bold()
		l.font_size = 48
		l.pixel_size = 0.0011
		l.outline_size = 10
		l.outline_modulate = Color("14161c")
		l.modulate = Color("f2c21a")
		l.double_sided = false
		l.position = Vector3(0.059 * (1.0 if i == 0 else -1.0), 0, 0)
		l.rotation_degrees = Vector3(0, 90.0 if i == 0 else -90.0, 0)
		n.add_child(l)
	return n


func take() -> void:
	_put(f.body.socket("DEF-hand.R"), Transform3D.IDENTITY, 0.0)
	_fluid.scale = Vector3.ONE
	_fluid.visible = true
	can.visible = true


func plug() -> void:
	var at := f.body.socket("DEF-spine.003")
	var sk := f.body.poser.sk
	var z := -LEAN.normalized()
	var x := Vector3.UP.cross(z).normalized()
	_put(at, Transform3D(Basis(x, z.cross(x), z), SOCKET + LEAN.normalized() * GRIP - sk.get_bone_global_rest(f.body.poser._find("DEF-spine.003")).origin), 0.06)


func pull() -> void:
	_put(f.body.socket("DEF-hand.R"), Transform3D.IDENTITY, 0.06)


## Empty: over his shoulder with it.
func toss(way: Vector3) -> void:
	if not can.visible:
		return
	if is_instance_valid(_empty):
		_empty.queue_free()
	_empty = canister()
	_empty.get_node("fluid").visible = false
	f.arena.fx.add_child(_empty)
	_empty.global_transform = can.global_transform
	_fly = way
	_floor = Kit.floor_at(f.arena, f.global_position + way * 0.4).y + 0.06
	_empty.create_tween().tween_callback(_empty.queue_free).set_delay(3.0)
	can.visible = false


func away() -> void:
	can.visible = false
	filling = 0.0


func _put(where: Node3D, goal: Transform3D, secs: float) -> void:
	if _tween:
		_tween.kill()
	if can.get_parent() != where:
		can.reparent(where, true)
	if secs <= 0.0:
		can.transform = goal
		return
	_tween = can.create_tween()
	_tween.tween_property(can, "transform", goal, secs)


func _process(dt: float) -> void:
	_age += dt
	var on_ := f.has_buff("fent") and f.alive()
	var want := 1.0 if on_ else (filling if f.alive() else 0.0)
	level = move_toward(level, want, dt * (6.0 if want > level else 1.6))
	if can.visible:
		_fluid.scale.z = maxf(1.0 - filling, 0.001)
		_fluid.visible = filling < 0.98
	if is_instance_valid(_empty):
		_fly.y -= 20.0 * dt
		_empty.global_position += _fly * dt
		if _empty.global_position.y < _floor and _fly.y < 0.0:
			_empty.global_position.y = _floor
			if _fly.y < -2.0:
				Sfx.at("sfx/cyborg/clink", _empty.global_position, -5.0)
			_fly = Vector3(_fly.x * 0.5, -_fly.y * 0.35 if _fly.y < -2.0 else 0.0, _fly.z * 0.5)
		elif _fly.length() > 0.8:
			_empty.rotate(Vector3(0.7, 0.2, 0.68).normalized(), dt * 12.0)
	var beat := 0.9 + 0.1 * sin(_age * 13.0)
	if on_ and f.buffs.fent.left < 1.3: # Sputters before it goes out.
		beat *= 0.45 + 0.55 * float(sin(f.buffs.fent.left * 27.0) > -0.2)
	var k := level * beat
	var shine: float = f.get_meta("lamp_power", 1.0)
	for e: Array in _lamps:
		var m: BaseMaterial3D = e[0]
		m.albedo_color = (e[1] as Color).lerp(DEEP, level)
		m.emission = (e[2] as Color).lerp(BLUE, level)
		m.emission_energy_multiplier = float(e[3]) * shine * lerpf(1.0, 6.0 * beat, level)
	if _age > 1.0 or level > 0.0:
		if _painted != (level > 0.0):
			_painted = level > 0.0
			for e: Array in _plates:
				e[0].next_pass = e[1] if _painted else e[1].next_pass
	if _painted:
		for e: Array in _plates:
			e[1].set_shader_parameter("strength", k)
	_light.visible = level > 0.0
	_light.light_energy = 4.5 * k
	_sparks.emitting = on_
