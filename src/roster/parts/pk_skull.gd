extends MeshInstance3D
## The white skull and crossbones over somebody who has attacked another player. Shows once f.mem.skulled is set, on every
## machine, and goes when they die (mem is emptied when they come back). It always faces whoever looks, sits above the name and
## health bar however far away they are, and never gets too small to read.

## The left half and the middle column; the right half is the same mirrored. # black, o white.
const HALF := [".........####", ".......###ooo", "......##ooooo", "......#oooooo", "......#oooooo", "......#oo###o", "......#o####o", ".....##o###oo",
	".....#oooooo#", ".....#ooooo##", ".#####ooooooo", "##oooo##oo#o#", "#oooooo##o#o#", "#ooooooo#oooo", "###ooooo###oo", "..###ooooo###",
	"....####ooooo", "....######ooo", "....####ooooo", ".####oooooooo", "##oooooooo###", "#ooooooo###..", "#ooooo###....", "##oo###......", ".####........"]

const LOOK := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D picture : source_color, filter_nearest;
void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float screen = max(-at.z, 0.1) / abs(PROJECTION_MATRIX[1][1]); // Metres in half a screen at that distance. The axis is upside down on some drivers.
	float size = max(0.5, screen * 0.075);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	at.xyz += up * screen * 0.085 + vec3(VERTEX.x, VERTEX.y + 0.5, 0.0) * size;
	POSITION = PROJECTION_MATRIX * at;
}
void fragment() {
	vec4 c = texture(picture, UV);
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb;
}"

static var _mat: ShaderMaterial

var f: Fighter


static func over(f_: Fighter) -> void:
	var s: MeshInstance3D = new()
	s.f = f_
	s.name = "PkSkull"
	s.visible = false
	s.mesh = QuadMesh.new()
	s.material_override = _material()
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.extra_cull_margin = 4.0
	f_.add_child(s)


static func _material() -> ShaderMaterial:
	if _mat == null:
		var im := Image.create(25, 25, false, Image.FORMAT_RGBA8)
		for y in 25:
			for x in 25:
				var c: String = HALF[y][mini(x, 24 - x)]
				im.set_pixel(x, y, Color(0, 0, 0, 0) if c == "." else (Color("0a0a0a") if c == "#" else Color("f0f0f0")))
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = LOOK
		_mat.set_shader_parameter("picture", ImageTexture.create_from_image(im))
	return _mat


func _process(_dt: float) -> void:
	visible = f.alive() and f.mem.get("skulled", false) and not f.flag("unseen")
	# mem.lift: something else is over the head just now, and this goes on top of it.
	position.y = f.def.height * f.size() + 0.35 + float(f.mem.get("lift", 0.0))
