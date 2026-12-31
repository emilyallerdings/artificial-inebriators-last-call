extends RefCounted
## What Judgement Cut End looks like: a dome within which time stands still, and his cuts hanging in the air until they fall shut.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const BLUE := Color("6fb4ff")


static func open(c: Cast, at: Vector3, wide: float, secs: float) -> Node3D:
	var n := Node3D.new()
	c.arena.fx.add_child(n)
	n.global_position = Kit.floor_at(c.arena, at) + Vector3.UP * 0.05
	var face := Node3D.new()
	n.add_child(face)
	face.add_child(Kit.shape(Kit2.hoop(wide - 0.08, wide), Kit2.light_mat(BLUE, 1.3, 0.7)))
	face.add_child(Kit.shape(Kit2.ball(wide), Kit2.bubble(BLUE, 0.55)))
	face.scale = Vector3.ONE * 0.05
	face.create_tween().tween_property(face, "scale", Vector3.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# The cuts, one after another, through everything within reach. The same on every machine.
	var cuts := Node3D.new()
	n.add_child(cuts)
	for i in 14:
		var a := c.rng.randf() * TAU
		var far := sqrt(c.rng.randf()) * wide * 0.6
		var long := c.rng.randf_range(4.0, 9.0)
		var lean := c.rng.randf_range(-0.7, 0.7)
		var way := c.rng.randf() * TAU
		var high := c.rng.randf_range(0.7, 2.4)
		var cut := Node3D.new()
		cuts.add_child(cut)
		cut.position = Vector3(sin(a) * far, high, cos(a) * far)
		cut.rotation = Vector3(lean, way, 0)
		var hand := CylinderMesh.new() # Tapers to both ends.
		hand.top_radius = 0.0
		hand.bottom_radius = 0.045
		hand.height = long * 0.5
		hand.radial_segments = 6
		for s: float in [1.0, -1.0]:
			var half := Kit.shape(hand, Kit2.light_mat(Color(0.85, 0.93, 1.0) if i % 3 else BLUE, 2.2, 0.95))
			half.position.z = s * long * 0.25
			half.rotation.x = s * PI * 0.5
			cut.add_child(half)
		cut.scale = Vector3(1, 1, 0.001)
		var t := cut.create_tween()
		t.tween_interval(0.05 + i * 0.065)
		t.tween_property(cut, "scale", Vector3.ONE, 0.05)
	n.set_meta("cuts", cuts)
	n.set_meta("face", face)
	c.fx().light(n.global_position + Vector3.UP * 2.0, BLUE, 3.0, wide * 1.6, secs)
	return n


## Time goes on: the cuts snap shut and the face is gone.
static func close(n: Variant) -> void:
	if not is_instance_valid(n) or n.has_meta("shut"):
		return
	n.set_meta("shut", true)
	for cut: Node3D in n.get_meta("cuts").get_children():
		cut.create_tween().tween_property(cut, "scale", Vector3(5.0, 5.0, 0.001), 0.14)
	var t: Tween = n.create_tween()
	t.tween_property(n.get_meta("face"), "scale", Vector3.ONE * 1.12, 0.2)
	t.tween_callback(n.queue_free)
