extends Node
## Takes the small pictures the menus use: a portrait of every fighter and a view of every map. Run it again when somebody
## new arrives:  -- --windowed --faces            all of them
##               -- --windowed --faces=miku,sans  only these (fighters or maps)
##               add --out=folder to look first (faces only)
## then import once (--headless --import). Pictures go to assets/ui.


func _ready() -> void:
	var only: PackedStringArray = [] if Game.args.faces == "1" else str(Game.args.faces).split(",")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/faces")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/maps")
	for id in Game.all_fighters():
		# Without a body of their own they would get somebody else's picture.
		if (only.is_empty() or id in only) and (Game.def(id).placeholder or ResourceLoader.exists("res://assets/fighters/%s.glb" % id)): # Who was filmed gets a picture from tools/import/film_jerma.py.
			await _face(id)
	if Game.args.has("out"):
		get_tree().quit()
		return
	var file := "res://assets/ui/maps/names.json"
	var names: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
	for id: String in names.keys():
		if id not in Game.maps():
			names.erase(id)
	for id in Game.maps():
		if only.is_empty() or id in only:
			names[id] = await _map(id)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify(names, "\t", true) + "\n")
	f.close()
	get_tree().quit()


## How to frame a head when the usual way (straight at the head bone) doesn't do: "tall" how many metres the picture shows from top to
## bottom, "up" and "side" how far its middle is from the usual one (side: to the right in the picture), "at" where it is on somebody without a head, "yaw" how far they are turned (everybody looks to the right in the picture).
## "light": how bright, 1 is the usual. "held": with what they hold; otherwise their hands are empty, so nothing covers the face.
const FRAMES := {
	"ae86": {"yaw": 28.0, "tall": 1.95, "at": Vector3(0.04, 0.62, -1.7), "light": 1.5}, # A car's face is its front.
	"cyborg": {"light": 1.4},
	"dedede": {"tall": 1.5, "up": 0.1},
	"flandre": {"tall": 0.52, "up": 0.03, "light": 0.8},
	"flowery": {"tall": 0.72, "up": 0.07, "side": -0.03},
	"freddy_fazbear": {"tall": 0.95, "up": 0.08, "light": 1.2},
	"grand_dad": {"tall": 1.25, "up": 0.12},
	"harambe": {"tall": 0.82, "up": 0.04, "light": 1.4},
	"josuke": {"tall": 0.62, "up": 0.05, "side": 0.03, "yaw": 30.0},
	"kled": {"yaw": 34.0, "tall": 1.5, "at": Vector3(0.0, 1.72, 0.05), "light": 1.2}, # Skaarl has to be in it.
	"koishi": {"tall": 0.56, "up": 0.03, "light": 0.8},
	"lowtiergod": {"tall": 0.62, "up": 0.05, "light": 0.65},
	"master_chief": {"tall": 0.56, "light": 1.7},
	"spy": {"tall": 0.47, "up": 0.0, "side": 0.03, "yaw": 38.0},
	"roaring_knight": {"tall": 1.0, "up": 0.12, "side": 0.09, "yaw": 35.0},
	"ogreman": {"tall": 1.12, "up": 0.03, "side": 0.09},
	"pker": {"tall": 0.68, "up": 0.05},
	"rat_chef": {"tall": 0.85, "up": 0.09},
	"rewrite_sonic": {"tall": 0.95, "up": 0.02},
	"suika": {"tall": 0.6, "up": 0.03, "light": 0.8, "yaw": 28.0},
	"trickshot": {"tall": 0.56, "up": -0.1, "light": 1.7, "yaw": 26.0},
	"yoda": {"tall": 0.9, "up": 0.09, "side": -0.04, "light": 1.1},
	"yani": {"tall": 0.5, "up": 0.02, "light": 0.8},
}


## Head and shoulders: the head bone tells where, FRAMES what is different about somebody.
func _face(id: String) -> void:
	var s := DollStage.new()
	add_child(s)
	s.size = Vector2(384, 560)
	var how: Dictionary = FRAMES.get(id, {})
	for l in s.port.get_children().filter(func(n: Node) -> bool: return n is SpotLight3D):
		l.light_energy *= 0.5 * how.get("light", 1.0)
	var d := s.add_doll(Vector3.ZERO, how.get("yaw", 20.0))
	if d.show_fighter(id):
		if not how.get("held", false):
			for held: Node3D in d.body.sockets.values():
				held.visible = false
		for i in 12:
			await get_tree().process_frame
		var mid := Vector3(0, d.def.height * 0.9, 0)
		if d.body.poser:
			var sk := d.body.poser.sk
			var head := sk.find_bone("DEF-head")
			for b in sk.get_bone_count():
				if head < 0 and sk.get_bone_name(b).to_lower().contains("head"):
					head = b
			if head >= 0:
				mid = (sk.global_transform * sk.get_bone_global_pose(head)).origin + Vector3.UP * d.def.height * 0.045
		var h: float = how.get("tall", d.def.height * 0.27)
		if how.has("at"): # A place on them.
			mid = d.transform * (how.at as Vector3)
		mid += Vector3(-how.get("side", 0.0), how.get("up", 0.0), 0) + Vector3.DOWN * h * 0.07 # The card of a seat shows less at the bottom.
		s.cam.fov = 24.0
		s.cam.near = 0.02
		s.cam.look_at_from_position(mid + Vector3(0, h * 0.06, -h / (2.0 * tan(deg_to_rad(12.0)))), mid, Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic := s.port.get_texture().get_image()
		pic.resize(192, 280, Image.INTERPOLATE_LANCZOS)
		pic.save_png("%s/%s.png" % [Game.args.get("out", "res://assets/ui/faces"), id])
		print("FACE ", id, " head at ", mid, " tall ", h)
	s.queue_free()


func _map(id: String) -> Array:
	var port := SubViewport.new()
	port.own_world_3d = true
	port.size = Vector2i(1280, 720)
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port.positional_shadow_atlas_size = 4096
	add_child(port)
	var m: ArenaMap = load("res://src/maps/%s.gd" % id).new()
	port.add_child(m)
	m.build()
	var c := Camera3D.new()
	port.add_child(c)
	c.fov = 60.0
	c.look_at_from_position(m.orbit, Vector3(0, 1.0, 0))
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic := port.get_texture().get_image()
	pic.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	pic.convert(Image.FORMAT_RGB8)
	pic.save_jpg("res://assets/ui/maps/%s.jpg" % id, 0.9)
	print("MAP ", id)
	port.queue_free()
	return [m.title, m.info]
