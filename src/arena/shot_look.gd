class_name ShotLook
extends Node3D
## The visible part of a shot. Faces -Z.


static func make(look: String, color: Color, size: float, trail: bool) -> Node3D:
	var n := Node3D.new()
	var path := "res://assets/weapons/%s.glb" % look
	if ResourceLoader.exists(path):
		var m: Node3D = (Keep.file(path) as PackedScene).instantiate()
		m.rotation.y = PI
		n.add_child(m)
	else:
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 5.0
		if look == "ball":
			mat.emission_energy_multiplier = 0.4
			mat.roughness = 0.35
		if look == "bolt":
			var c := CapsuleMesh.new()
			c.radius = 0.045
			c.height = 0.95
			mi.mesh = c
			mi.rotation.x = PI * 0.5
		else:
			var s := SphereMesh.new()
			s.radius = 0.2
			s.height = 0.4
			mi.mesh = s
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		if look != "ball":
			var l := OmniLight3D.new()
			l.light_color = color
			l.light_energy = 1.6
			l.omni_range = 3.5
			n.add_child(l)
	n.scale = Vector3.ONE * size
	if trail:
		n.add_child(Fx.trail(color, 0.12 * size))
	return n


## The same for a ready node.
static func wrap(what: Node3D, color: Color, size: float, trail: bool) -> Node3D:
	var n := Node3D.new()
	n.add_child(what)
	n.scale = Vector3.ONE * size
	if trail:
		n.add_child(Fx.trail(color, 0.12 * size))
	return n
