extends GPUParticles3D
## The mist somebody turns into: thick round them, and it hangs in the air for a moment where they went.

const SECS := 1.1

static var _wisp: ImageTexture


## Thick for everybody else, thin for the one who plays them: they have to see where they are.
static func wrap(f: Fighter, color: Color) -> Array[GPUParticles3D]:
	var thick := make(f.def.height, color)
	thick.layers = 1 << (Body.OTHERS + f.seat)
	var thin := make(f.def.height, Color(color, color.a * 0.3))
	thin.layers = 1 << (Body.PRIVATE + f.seat)
	thin.amount = 40
	f.add_child(thick)
	f.add_child(thin)
	return [thick, thin]


## A torn scrap of cloud.
static func _cloud() -> Texture2D:
	if _wisp == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.028
		n.fractal_octaves = 4
		var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var round_ := clampf(1.0 - Vector2(x - 63.5, y - 63.5).length() / 62.0, 0.0, 1.0)
				var a := smoothstep(-0.2, 0.45, n.get_noise_2d(x, y) + round_ * 0.75 - 0.35) * smoothstep(0.0, 0.45, round_)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		img.generate_mipmaps()
		_wisp = ImageTexture.create_from_image(img)
	return _wisp


static func make(tall: float, color: Color) -> GPUParticles3D:
	var p: GPUParticles3D = new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.34, tall * 0.42, 0.34)
	m.spread = 180.0
	m.initial_velocity_min = 0.15
	m.initial_velocity_max = 0.7
	m.gravity = Vector3(0, 0.35, 0)
	m.damping_min = 0.4
	m.damping_max = 0.8
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.65
	m.scale_max = 1.25
	var size := Curve.new()
	size.max_value = 2.0
	size.add_point(Vector2(0, 0.5))
	size.add_point(Vector2(1, 1.7))
	var grow := CurveTexture.new()
	grow.curve = size
	m.scale_curve = grow
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	m.color_ramp = ramp
	p.process_material = m
	p.draw_pass_1 = Fx._sprite(Vector2.ONE * 0.8, color, false, _cloud())
	p.amount = 90
	p.lifetime = SECS
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	p.position.y = tall * 0.5
	p.emitting = false
	return p
