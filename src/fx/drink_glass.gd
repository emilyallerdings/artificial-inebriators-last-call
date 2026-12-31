class_name DrinkGlass
extends Node3D
## One of the drinks of the bar in the glass it is served in, about one metre high round its own middle; scale it. The same on the map and
## round whoever drank it (drink_swirl.gd).
##   DrinkGlass.make("beer")     .fill(0.5): half of it is left

## kind: [the liquid, how much foam is on it (0-1 of the glass), the foam]
const LOOKS := {
	"double": [Color("ff7300"), 0.0, Color.WHITE],
	"energy": [Color("d9e61a"), 0.0, Color.WHITE],
	"protein": [Color("ffae00"), 0.13, Color("fff6e0")],
	"fizzy": [Color("1c9dff"), 0.0, Color.WHITE],
	"coffee": [Color("4a200a"), 0.07, Color("d9ab78")],
	"milk": [Color("fffdf6"), 0.0, Color.WHITE],
}
## Half of each glass cut through its middle, from the foot up: [radius, height].
const SHAPES := {
	"double": [[0, -0.5], [0.19, -0.5], [0.19, -0.48], [0.22, 0.5]], # Highball.
	"energy": [[0, -0.5], [0.25, -0.5], [0.27, -0.46], [0.29, 0.12]], # Rocks glass.
	"protein": [[0, -0.5], [0.33, -0.5], [0.34, -0.46], [0.3, -0.4], [0.29, 0.0], [0.3, 0.42]], # Mug.
	"fizzy": [[0, -0.5], [0.2, -0.5], [0.2, -0.48], [0.04, -0.44], [0.04, -0.38], [0.13, -0.33], [0.2, -0.24], [0.225, -0.12], [0.205, 0.02], [0.17, 0.16], [0.165, 0.26], [0.19, 0.38], [0.24, 0.5]], # Hurricane.
	"coffee": [[0, -0.5], [0.24, -0.5], [0.24, -0.485], [0.025, -0.45], [0.02, 0.02], [0.05, 0.05], [0.44, 0.44]], # Martini.
	"milk": [[0, -0.5], [0.19, -0.5], [0.21, -0.47], [0.21, 0.08], [0.19, 0.17], [0.12, 0.3], [0.1, 0.38], [0.1, 0.46], [0.125, 0.47], [0.125, 0.5]], # Bottle.
}
## The same for what is inside, up to the brim it is poured to.
const INSIDES := {
	"double": [[0, -0.44], [0.17, -0.44], [0.198, 0.4]],
	"energy": [[0, -0.42], [0.235, -0.42], [0.262, 0.0]],
	"protein": [[0, -0.42], [0.26, -0.42], [0.255, 0.0], [0.27, 0.4]],
	"fizzy": [[0, -0.36], [0.11, -0.32], [0.18, -0.24], [0.203, -0.12], [0.185, 0.02], [0.15, 0.16], [0.145, 0.26], [0.165, 0.37], [0.185, 0.42]],
	"coffee": [[0, 0.05], [0.035, 0.06], [0.36, 0.385]],
	"milk": [[0, -0.46], [0.19, -0.45], [0.19, 0.08], [0.17, 0.16], [0.1, 0.29], [0.08, 0.36]],
}
## Everything above the level is cut away; what shows then is the far wall from inside, painted as the surface.
const LIQUID := "shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform vec3 foam : source_color = vec3(1.0);
uniform float level = 1.0;
uniform float head = 0.0;
varying float high;
void vertex() { high = VERTEX.y; }
void fragment() {
	if (high > level) discard;
	bool froth = high > level - head || (!FRONT_FACING && head > 0.0);
	vec3 c = froth ? foam : (FRONT_FACING ? tint : mix(tint, vec3(1.0), 0.18));
	ALBEDO = c * 0.35; // Partly its own light, or the sky turns beer pink in the shade.
	EMISSION = c * 0.6;
	ROUGHNESS = 0.6;
	SPECULAR = 0.0;
}"

var kind := ""
var _inside := ShaderMaterial.new()
var _top := Node3D.new() ## What swims on it.

static var _meshes := {}
static var _shader: Shader


static func make(kind_: String) -> DrinkGlass:
	var g := DrinkGlass.new()
	g.kind = kind_
	g._build()
	g.fill(1.0)
	return g


func fill(part: float) -> void:
	var line: Array = INSIDES[kind]
	var low: float = line[0][1]
	var brim: float = line[-1][1]
	var y := lerpf(low, brim, clampf(part, 0.0, 1.0)) - 0.004
	_inside.set_shader_parameter("level", y)
	_inside.set_shader_parameter("head", float(LOOKS[kind][1]) * sqrt(clampf(part, 0.0, 1.0)))
	_top.position.y = y
	_top.visible = part > 0.04
	var wide := 0.0
	for i in line.size() - 1:
		if y >= line[i][1] and y <= line[i + 1][1]:
			wide = remap(y, line[i][1], line[i + 1][1], line[i][0], line[i + 1][0])
	_top.scale = Vector3.ONE * clampf(wide / float(line[-1][0]), 0.15, 1.0)


func _build() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = LIQUID
	var look: Array = LOOKS[kind]
	_inside.shader = _shader
	_inside.set_shader_parameter("tint", look[0])
	_inside.set_shader_parameter("foam", look[2])
	_part(_lathe("in " + kind, INSIDES[kind]), _inside)
	add_child(_top)
	var glass := _clear(0.1)
	match kind:
		"double":
			_ice([[-0.07, 0.03, 0.05], [0.08, -0.01, -0.06]], 0.13)
			_slice(Vector3(0.21, 0.5, 0), Color("ff8a00"), Color("ffc46b"))
		"energy":
			_ice([[-0.1, 0.03, 0.06], [0.09, 0.0, 0.08], [0.02, 0.05, -0.1]], 0.16)
			_can(Vector3(-0.4, -0.06, -0.12))
		"protein":
			for i in 9: # The head stands over the rim.
				var a := TAU * i / 8.0
				var r := 0.0 if i == 8 else 0.17
				_part(_ball(0.13), ArenaMap.paint(look[2], 0.95), Vector3(cos(a) * r, 0.03 + 0.02 * sin(i * 2.4), sin(a) * r), Vector3(1, 0.75, 1), _top)
			var handle := TorusMesh.new()
			handle.inner_radius = 0.14
			handle.outer_radius = 0.21
			handle.rings = 20
			handle.ring_segments = 8
			var h := _part(handle, _clear(0.42), Vector3(0.33, 0.0, 0), Vector3(1, 1, 1.25))
			h.rotation.x = PI / 2
			glass = _clear(0.12)
		"fizzy":
			_slice(Vector3(0.23, 0.5, 0), Color("ffd91a"), Color("fff2a0"))
			_part(_ball(0.065), ArenaMap.paint(Color("d3122a"), 0.25), Vector3(-0.08, 0.02, 0.05), Vector3.ONE, _top)
			_straw(Vector3(-0.06, 0.32, -0.04), Color("ff4f9a"))
		"coffee":
			for i in 3: # Three beans, as it should be.
				var bean := _part(_ball(0.045), ArenaMap.paint(Color("2a1206"), 0.4), Vector3(cos(TAU * i / 3.0) * 0.07, 0.012, sin(TAU * i / 3.0) * 0.07), Vector3(0.65, 0.5, 1.0), _top)
				bean.rotation.y = -TAU * i / 3.0 + PI / 2
	_part(_lathe("out " + kind, SHAPES[kind]), glass)


func _part(mesh: Mesh, mat: Material, at := Vector3.ZERO, size := Vector3.ONE, on: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.scale = size
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)
	return m


func _ball(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 12
	b.rings = 6
	return b


func _ice(at: Array, size: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * size
	for i in at.size():
		var m := _part(box, _clear(0.55), Vector3(at[i][0], at[i][1], at[i][2]), Vector3.ONE, _top)
		m.rotation = Vector3(0.4 + i, 0.7 * i, 0.3 - 0.5 * i)


## A slice of fruit on the rim: peel, and the flesh a little thicker.
func _slice(at: Vector3, peel: Color, flesh: Color) -> void:
	for p: Array in [[0.13, 0.03, peel], [0.108, 0.036, flesh], [0.02, 0.04, Color("fff7e0")]]:
		var c := CylinderMesh.new()
		c.top_radius = p[0]
		c.bottom_radius = p[0]
		c.height = p[1]
		c.radial_segments = 20
		_part(c, ArenaMap.glow(p[2], 0.35), at).rotation.x = PI / 2


func _straw(at: Vector3, color: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.016
	c.bottom_radius = 0.016
	c.height = 0.8
	c.radial_segments = 8
	_part(c, ArenaMap.paint(color, 0.5), at).rotation.z = 0.2


## Slim, blue and silver: where the other half of it came from.
func _can(at: Vector3) -> void:
	for p: Array in [[0.125, 0.125, 0.4, 0.2, Color("1d3fae")], [0.125, 0.125, 0.36, -0.18, Color("c9d2de")], [0.095, 0.125, 0.05, 0.425, Color("c9d2de")], [0.125, 0.1, 0.04, -0.38, Color("c9d2de")], [0.127, 0.127, 0.07, 0.02, Color("d8232f")]]:
		var c := CylinderMesh.new()
		c.top_radius = p[0]
		c.bottom_radius = p[1]
		c.height = p[2]
		c.radial_segments = 20
		_part(c, ArenaMap.paint(p[4], 0.3, 0.35), at + Vector3.UP * p[3])


static func _clear(alpha: float) -> StandardMaterial3D:
	var key := "clear%.2f" % alpha
	if not _meshes.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.96, 1.0, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.15
		m.metallic_specular = 0.25
		m.rim_enabled = true
		m.rim = 0.5
		_meshes[key] = m
	return _meshes[key]


## Turns half an outline round the upright axis.
static func _lathe(key: String, line: Array) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	const ROUND := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat: Array[Vector2] = [] # Which way each piece of the outline faces.
	for i in line.size() - 1:
		flat.append(Vector2(line[i + 1][1] - line[i][1], line[i][0] - line[i + 1][0]).normalized())
	for i in flat.size():
		var ends: Array[Vector2] = [flat[i], flat[i]]
		if i > 0 and flat[i - 1].dot(flat[i]) > 0.75: # Round there, not an edge.
			ends[0] = (flat[i - 1] + flat[i]).normalized()
		if i < flat.size() - 1 and flat[i + 1].dot(flat[i]) > 0.75:
			ends[1] = (flat[i + 1] + flat[i]).normalized()
		for j in ROUND:
			var v := []
			for c: Array in [[0, j], [1, j], [1, j + 1], [0, j + 1]]:
				var a: float = TAU * c[1] / ROUND
				var way := Vector3(cos(a), 0, sin(a))
				v.append([way * float(line[i + c[0]][0]) + Vector3.UP * float(line[i + c[0]][1]), way * ends[c[0]].x + Vector3.UP * ends[c[0]].y])
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var side: Vector3 = (v[t[1]][0] - v[t[0]][0]).cross(v[t[2]][0] - v[t[0]][0])
				if side.length_squared() < 1e-12:
					continue
				if side.dot(v[t[0]][1]) > 0.0: # Godot sees the side from which the corners go clockwise.
					t = [t[0], t[2], t[1]]
				for k: int in t:
					st.set_normal(v[k][1])
					st.add_vertex(v[k][0])
	_meshes[key] = st.commit()
	return _meshes[key]
