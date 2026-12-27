extends FighterDef
## The dummy in the attack showcase. Not in Game.FIGHTERS, so nobody can pick it and bots never get it.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")


func setup() -> void:
	name = "Sandbag"
	tagline = "Has seen things."
	color = Color("c9793f")
	height = 1.9
	radius = 0.42
	placeholder = true
	# Only for showing counters: somebody has to hit them first.
	attack = [Move.new("Swings back", "It was a matter of time.").time(0.4).with({"reach": 3.0}) \
		.at(0.1, func(c: Cast) -> void:
			c.f.body.squash(-0.2)
			c.sound("whoosh")
			c.melee({"dmg": 5.0, "knock": 1.0, "reach": 3.4, "arc": 120.0}))]


func dress(_f: Fighter, body: Body) -> void:
	for n in body.model.get_children():
		n.free()
	body.materials.clear()
	var hide := Kit.matte(Color("6e3420"), 0.7)
	var dark := Kit.matte(Color("2a1d1a"), 0.8)
	var tape := Kit.matte(Color("d8d2c2"), 0.85)
	var bag := Kit2.group([
		Kit2.part(Kit2.tube(0.46, 0.4, 0.16), dark, Vector3(0, 0.08, 0)),
		Kit2.part(Kit2.tube(0.09, 0.09, 0.3), dark, Vector3(0, 0.3, 0)),
		Kit2.part(Kit2.tube(0.33, 0.36, 1.36), hide, Vector3(0, 1.1, 0)),
		Kit2.part(Kit2.tube(0.36, 0.24, 0.1), dark, Vector3(0, 1.83, 0)),
		Kit2.part(Kit2.tube(0.24, 0.33, 0.06), dark, Vector3(0, 0.4, 0)),
		Kit2.part(Kit2.tube(0.362, 0.364, 0.05), dark, Vector3(0, 0.72, 0)),
		Kit2.part(Kit2.tube(0.372, 0.373, 0.05), dark, Vector3(0, 1.72, 0)),
		Kit2.part(Kit2.tube(0.358, 0.36, 0.2), tape, Vector3(0, 1.02, 0)),
	])
	body.model.add_child(bag)
	body.dress(bag)
	var face := Label3D.new()
	face.text = "x _ x"
	face.font = Type.bold()
	face.font_size = 96
	face.pixel_size = 0.0034
	face.outline_size = 0
	face.modulate = Color("1c1210")
	face.double_sided = false
	face.position = Vector3(0, 1.48, 0.375)
	bag.add_child(face)
