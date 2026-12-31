extends RefCounted
## Steve's things: Minecraft's own shapes and textures (src_art/fighters_a/steve_props.py), one of its blocks being BLOCK metres here.
## Held things point along +Z, creatures look along -Z.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const BLOCK := 1.2 ## Metres along each edge.
const STUFF := ["steve_oak_planks", "steve_dirt", "steve_cobblestone", "steve_stone"]
const MORE := ["steve_diamond_sword", "steve_cooked_chicken", "steve_flint_and_steel", "steve_shield", "steve_fire", "steve_chicken_jockey"]


## From the disk before the fight, not in the middle of it.
static func ready() -> void:
	for id: String in STUFF + MORE:
		Keep.file("res://assets/weapons/%s.glb" % id)


## A flat thing, held at this pixel (from the picture's lower left corner), its upper right corner pointing ahead.
static func _held(id: String, grip: Vector2, size: float) -> Node3D:
	var s := sqrt(0.5)
	var flat := Basis(Vector3(0, -s, s), Vector3(0, s, s), Vector3.LEFT).scaled(Vector3.ONE * size)
	var m := Kit.model(id)
	m.transform = Transform3D(flat, flat * Vector3(8.0 - grip.x, 8.0 - grip.y, 0) / 16.0)
	return Kit2.group([m])


static func sword() -> Node3D:
	return _held("steve_diamond_sword", Vector2(3.5, 3.5), 0.9)


static func drumstick() -> Node3D:
	return _held("steve_cooked_chicken", Vector2(3.0, 3.0), 0.6)


static func striker() -> Node3D:
	return _held("steve_flint_and_steel", Vector2(6.0, 6.0), 0.55)


## Its middle is where the hand holds it, and it faces +X.
static func shield() -> Node3D:
	var m := Kit.model("steve_shield")
	m.rotation.y = PI * 0.5
	return Kit2.group([m])


static func block(kind: int) -> Node3D:
	var m := Kit.model(STUFF[kind % STUFF.size()])
	m.scale = Vector3.ONE * BLOCK
	return Kit2.group([m])


## This many by this many fires, together as wide as wide.
static func fire(wide: float, many := 3) -> Node3D:
	var n := Node3D.new()
	var each := wide / many
	for i in many * many:
		var m := Kit.model("steve_fire")
		m.scale = Vector3(each, minf(each, 1.0) * 0.8, each)
		m.position = Vector3((i % many + 0.5) * each - wide * 0.5, 0.02, (i / many + 0.5) * each - wide * 0.5)
		n.add_child(m)
	var mats := {}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			mats[m.mesh.surface_get_material(i)] = true
	n.set_meta("mats", mats.keys())
	return n


## 32 pictures below each other, 20 a second, as in the original.
static func flicker(n: Node3D, age: float) -> void:
	for m: BaseMaterial3D in n.get_meta("mats"):
		m.uv1_offset.y = (int(age * 20.0) % 32) / 32.0


## Puts parts of the jockey under joints of their own: at rest the joint isn't turned, whatever the part's pose is.
static func _creature(who: String, joints: Dictionary) -> Node3D:
	var all := Kit.model("steve_chicken_jockey")
	var half := all.find_child(who, true, false) as Node3D
	var n := Node3D.new()
	var turned := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * BLOCK), Vector3.ZERO)
	for part: Node3D in half.get_children():
		var at := turned * part.transform
		half.remove_child(part)
		part.owner = null
		if joints.has(str(part.name)):
			var joint := Node3D.new()
			joint.name = joints[str(part.name)]
			joint.position = at.origin
			at.origin = Vector3.ZERO
			joint.add_child(part)
			n.add_child(joint)
		else:
			n.add_child(part)
		part.transform = at
	n.set_meta("seat", turned * half.position)
	all.free()
	return n


static func chicken() -> Node3D:
	return _creature("Chicken", {"ChickenRightLeg": "leg_r", "ChickenLeftLeg": "leg_l"})


## The baby zombie, sitting or on its feet.
static func zombie(sits: bool) -> Node3D:
	var n := _creature("BabyZombie", {"ZombieRightLeg": "leg_r", "ZombieLeftLeg": "leg_l", "ZombieRightArm": "arm_r", "ZombieLeftArm": "arm_l"})
	if sits:
		n.position = n.get_meta("seat")
	else:
		for s in ["r", "l"]:
			var leg: Node3D = n.get_node("leg_" + s).get_child(0)
			leg.basis = Basis(Vector3.UP, PI).scaled(leg.basis.get_scale())
	return n
