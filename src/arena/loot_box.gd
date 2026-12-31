class_name LootBox
extends StaticBody3D
## A chest, or one of the three stands of a shop (see Loot). Walk up to a chest and it opens; stand at an item in a shop for a moment and it is yours.
## Forward is +z. People bump into it.

const LOOKS := { # model, how tall, how wide what people bump into is
	"chest": ["chest", 1.15, Vector3(1.3, 1.0, 0.95)],
	"chest_large": ["chest_large", 1.7, Vector3(1.8, 1.4, 1.4)],
	"shop": ["terminal", 2.0, Vector3(0.85, 1.9, 0.85)],
}

var kind := "chest"
var which := 0 ## Which of a shop's stands.
var shop := 0 ## The same for all three of them.
var item := "" ## Only in a shop: a chest doesn't say.
var used := false
var gone := false

var _age := 0.0
var _left := 5.0 ## Seconds it still stands there once it is used.
var _model: Node3D
var _anim: AnimationPlayer
var _offer := Node3D.new()
var _shape := CollisionShape3D.new()


func color() -> Color:
	return Loot.COLORS[Loot.ITEMS[item][2]] if item != "" else Color("7dff6e") if kind == "chest_large" else Color("ffd95a")


func tall() -> float:
	return LOOKS[kind][1]


func reach() -> float:
	return (LOOKS[kind][2] as Vector3).x * 0.5 + 0.45


func open_for_business() -> bool:
	return not used and _age > 0.6


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var how: Array = LOOKS[kind]
	var b := BoxShape3D.new()
	b.size = how[2]
	_shape.shape = b
	_shape.position.y = b.size.y * 0.5
	add_child(_shape)
	_model = sized(how[0], how[1])
	add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	if kind == "shop" and _anim and _anim.has_animation("open"):
		_anim.play("open")
	elif _anim and _anim.has_animation("open"): # Its bones rest with the lid up.
		_anim.play("open")
		_anim.seek(0.0, true)
		_anim.pause()
	add_child(_offer)
	_offer.position.y = how[1]
	if item != "":
		var s := Loot.sprite(item, 0.8)
		s.position.y = 0.55
		_offer.add_child(s)
		_offer.add_child(Loot.caption(Loot.ITEMS[item][0], color(), 1.1, 0.0034))
		(_offer.get_child(-1) as Label3D).visibility_range_end = 10.0 # From the camera, some way behind them. What it does is on the screen of whoever stands there (Hud._shopping).
	# A thin light over it, to be found from across the plain.
	var ray := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.03
	c.bottom_radius = 0.1
	c.height = 14.0
	c.radial_segments = 6
	c.cap_top = false
	c.cap_bottom = false
	ray.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color(), 0.45)
	ray.material_override = m
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ray.position.y = 7.0 + (1.0 if item != "" else 0.0)
	_offer.add_child(ray)
	_model.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_model, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A model of the map's as tall as this, standing on its middle.
static func sized(model: String, high: float) -> Node3D:
	var root := Node3D.new()
	var n := (Keep.file(Loot.DIR + model + ".glb") as PackedScene).instantiate() as Node3D
	root.add_child(n)
	var box := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != root:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		var one := t * mi.get_aabb()
		box = one if box.size == Vector3.ZERO else box.merge(one)
	var s := high / maxf(box.size.y, 0.001)
	n.scale *= s
	n.position = (n.position - Vector3(box.get_center().x, box.position.y, box.get_center().z)) * s
	return root


## mine: this is the chest that is opened, or the stand something was taken from.
func close(mine: bool) -> void:
	used = true
	if kind != "shop" or mine:
		_offer.visible = false
	else:
		create_tween().tween_property(_offer, "scale", Vector3.ONE * 0.01, 0.25)
	var act := "close" if kind == "shop" else "open"
	if _anim and _anim.has_animation(act):
		_anim.play(act)


func _physics_process(dt: float) -> void:
	_age += dt
	if not used:
		return
	_left -= dt
	if _left <= 0.6 and not _shape.disabled: # Sinks into the ground.
		_shape.disabled = true
		create_tween().tween_property(_model, "position:y", -tall() - 0.3, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	gone = _left <= 0.0
