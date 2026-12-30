extends Node3D
## The ゴ ゴ ゴ of something menacing: they come up round somebody, shake, and are gone. Drawn out of bars, so no font needs to have it.

const Self := preload("res://src/roster/parts/menace.gd")
## Each bar: from, to (metres, in a square of one), and the two ticks at the upper right.
const BARS := [[Vector2(-0.42, 0.26), Vector2(0.22, 0.26)], [Vector2(0.22, 0.3), Vector2(0.22, -0.4)], [Vector2(-0.46, -0.34), Vector2(0.27, -0.34)],
	[Vector2(0.24, 0.52), Vector2(0.32, 0.38)], [Vector2(0.4, 0.56), Vector2(0.48, 0.42)]]
## Where they come up (to the side, up), how big, and when.
const SPOTS := [[-1.15, 0.7, 0.5, 0.0], [1.2, 1.0, 0.58, 0.05], [-1.0, 1.65, 0.62, 0.1], [1.05, 2.0, 0.46, 0.15]]

var _t := 0.0
var _secs := 0.8
var _signs: Array[MeshInstance3D] = []


static func rise(f: Fighter, color: Color, secs: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n: Node3D = Self.new()
	n._secs = secs
	for spot: Array in SPOTS:
		var s := MeshInstance3D.new()
		s.mesh = _glyph(color)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.scale = Vector3.ONE * 0.001
		n.add_child(s)
		n._signs.append(s)
	f.arena.fx.add_child(n)
	n.global_position = f.global_position


## A dark one behind, a bright one in front.
static func _glyph(color: Color) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for layer in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := 0.13 if layer == 0 else 0.07
		for b: Array in BARS:
			var along: Vector2 = (b[1] - b[0]).normalized() * (half - 0.07 + 0.01)
			var side := (b[1] - b[0] as Vector2).normalized().orthogonal() * half
			var c := [b[0] - along + side, b[1] + along + side, b[1] + along - side, b[0] - along - side]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(Vector3(c[i].x, c[i].y, 0.0))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = layer
		m.albedo_color = Color("160824") if layer == 0 else color.lerp(Color.WHITE, 0.2)
		st.set_material(m)
		st.commit(mesh)
	return mesh


func _process(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d()
	if _t > _secs + 0.2 or cam == null:
		queue_free()
		return
	for i in _signs.size():
		var spot: Array = SPOTS[i]
		var t := _t - float(spot[3])
		var big := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(_secs - 0.25, _secs - 0.05, t))
		_signs[i].scale = Vector3.ONE * maxf(float(spot[2]) * big, 0.001)
		var shake := Vector3(sin(_t * 61.0 + i * 2.0), sin(_t * 53.0 + i), 0.0) * 0.025
		_signs[i].position = cam.global_basis.x * (float(spot[0]) + shake.x) + Vector3.UP * (float(spot[1]) + t * 0.35 + shake.y)
