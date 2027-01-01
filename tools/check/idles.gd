extends Node
## The idle acts of the menus (src/ui/idles.gd) as strips, one row for each act:
##   godot --path . res://tools/check/idles.tscn -- --windowed --shy --nosteam --out=folder [--only=miku,sans] [--act=0] [--count=12] [--from= --to=] [--zoom=1.8 --part=0.78]
##   ... --measure   where everybody's head, chest and hips are, in metres for somebody 1.8 m tall (that is how acts are written)

const Idles := preload("res://src/ui/idles.gd")


func _ready() -> void:
	var a := Game.args
	var only: Array = Array(str(a.only).split(",")) if a.has("only") else Game.all_fighters()
	for id: String in only:
		if a.has("measure"):
			_measure(id)
		else:
			await _film(id)
	get_tree().quit()


func _film(id: String) -> void:
	var a := Game.args
	var s := DollStage.new()
	add_child(s)
	s.size = Vector2(384, 480)
	var d := s.add_doll(Vector3.ZERO, float(a.get("yaw", 18.0)))
	if not d.show_fighter(id):
		s.queue_free()
		return
	s.frame_up(d.def.height if d.body.poser else 2.3)
	if a.has("zoom"): # Closer, at this part of the height.
		s.cam.fov /= float(a.zoom)
		s.cam.look_at(Vector3(0, d.def.height * float(a.get("part", 0.78)), 0))
	d.rests = false
	var n := int(a.get("count", 12))
	var acts: Array = d.idles.acts
	var sheet := Image.create(192 * n, 240 * maxi(acts.size(), 1), false, Image.FORMAT_RGB8)
	sheet.fill(Color("3a3050"))
	for i in acts.size():
		if a.has("act") and int(a.act) != i:
			continue
		for w in 30:
			await get_tree().process_frame
		var first := float(a.get("from", 0.0))
		var last := float(a.get("to", Idles.length(id, i)))
		d.act(i)
		for k in n:
			var t := lerpf(first, last, (k + 0.5) / n)
			while d.body.clip and d.body.clip_t < t:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var p := s.port.get_texture().get_image()
			p.resize(192, 240, Image.INTERPOLATE_BILINEAR)
			p.convert(Image.FORMAT_RGBA8)
			sheet.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(p, Rect2i(0, 0, 192, 240), Vector2i(192 * k, 240 * i))
		while d.body.clip:
			await get_tree().process_frame
	sheet.convert(Image.FORMAT_RGB8)
	sheet.save_png("%s/%s%s.png" % [a.get("out", "user://"), id, a.get("name", "")])
	print("OK  ", id, "  slip ", snappedf(d.idles.slip, 0.001) if d.idles else 0.0, "  short ", d.idles.short if d.idles else {})
	s.queue_free()


func _measure(id: String) -> void:
	var d := Doll.new()
	add_child(d)
	d.show_fighter(id)
	if d.body.poser == null:
		d.queue_free()
		return
	var sk := d.body.poser.sk
	var s := d.body.height / 1.8
	var boxes := {}
	for m: MeshInstance3D in d.body.model.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null:
			continue
		for i in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / v.size()
			for k in range(0, v.size(), 3):
				var best := 0
				for j in per:
					if w[k * per + j] > w[k * per + best]:
						best = j
				var bind := bones[k * per + best]
				var n := m.skin.get_bind_name(bind)
				var b := sk.find_bone(n) if n != "" else m.skin.get_bind_bone(bind)
				if b < 0:
					continue
				var p := sk.get_bone_global_rest(b) * m.skin.get_bind_pose(bind) * v[k]
				var part := sk.get_bone_name(b)
				if part not in boxes:
					boxes[part] = AABB(p, Vector3.ZERO)
				boxes[part] = boxes[part].expand(p)
	var out := "%s tall %.2f" % [id, d.body.height]
	for n: String in ["DEF-head", "DEF-spine.003", "DEF-spine.002", "DEF-spine.001", "DEF-hips"]:
		var b := d.body.poser._find(n)
		if b < 0:
			continue
		var o := sk.get_bone_global_rest(b).origin / s
		out += "\n    %s at (%.2f %.2f %.2f)" % [n.trim_prefix("DEF-"), o.x, o.y, o.z]
		var x: Variant = boxes.get(sk.get_bone_name(b))
		if x:
			var lo: Vector3 = x.position / s - o
			var hi: Vector3 = x.end / s - o
			out += "  x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % [lo.x, hi.x, lo.y, hi.y, lo.z, hi.z]
	var arm := []
	for n: String in ["upper_arm", "forearm", "hand"]:
		arm.append(sk.get_bone_global_rest(d.body.poser._find("DEF-%s.L" % n)).origin / s)
	out += "\n    shoulder (%.2f %.2f %.2f) arm %.2f + %.2f  jaw %s fingers %d" % [arm[0].x, arm[0].y, arm[0].z, arm[0].distance_to(arm[1]), arm[1].distance_to(arm[2]), d.body.poser._find("DEF-jaw") >= 0, d.body.poser._fingers.fist_l.size()]
	print(out)
	d.queue_free()
