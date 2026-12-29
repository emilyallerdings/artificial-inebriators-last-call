extends Node3D
## The noscoper's care packages: who says "tactical nuke incoming" (only the nuke, and only when he pulls the trigger), and how the nuke sends everybody off: fast, and burning.
##   godot --headless --path . --fixed-fps 60 res://tools/check/nuke.tscn -- --nosteam    (--out=folder in a window: pictures, --seat=1 through the eyes of that one)

var arena: Arena
var heard: PackedStringArray = []
var bad := 0


func _listen(n: Node) -> void:
	if (n is AudioStreamPlayer3D or n is AudioStreamPlayer) and n.stream:
		heard.append((n.stream.resource_path as String).trim_prefix("res://assets/audio/"))


func say(what: String, ok: bool, more: Variant = "") -> void:
	bad += int(not ok)
	print("%s %s  %s" % ["ok  " if ok else "BAD ", what, more])


func _ready() -> void:
	get_tree().node_added.connect(_listen)
	var cam := Camera3D.new()
	cam.fov = 74
	cam.far = 260.0
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	for what: int in 6:
		if arena:
			arena.free()
		Game.rules.merge({"mode": Game.Mode.BRAWL, "map": str(Game.args.get("map", "square_one")), "minutes": 9999, "drinks": false, "hazards": false}, true)
		Game.seats.assign(["trickshot", "miku", "zangief", "rat_chef"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
		arena = Arena.new()
		add_child(arena)
		arena.setup()
		for f in arena.fighters:
			f.bot = null
		arena.phase = Arena.Phase.FIGHT
		cam.make_current()
		if what == 5 and Game.args.has("seat"): # Through the eyes of one of them.
			var view := View.new()
			view.setup(arena, arena.fighters[int(Game.args.seat)])
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(view)
		cam.look_at_from_position(Vector3(0, 5, 24), Vector3(0, 9, 0))
		for i in 40:
			await get_tree().physics_frame
		var me := arena.fighters[0]
		for f in arena.fighters:
			f.safe = 0.0
			f.last_hit_by = 3 # Whoever hit them last must not matter.
		me.mem.in_the_crate = what
		me.ult = 100.0
		heard.clear()
		arena.cast_move.rpc(0, 3, 0, me.global_position, 0.0, 0.0, 1, 5)
		var fast := {}
		for i in 60 * (7 if what == 5 else 3):
			if what == 5 and i == 60:
				say("not a word before the trigger", not Array(heard).any(func(s: String) -> bool: return s.begins_with("voice/trickshot/ult")))
			me.intent.held = Intent.ATTACK if what == 5 and i in range(60, 64) else 0
			await get_tree().physics_frame
			for f in arena.fighters:
				if f.state == Fighter.S.DEAD and not fast.has(f.seat):
					fast[f.seat] = f.velocity.length()
			if what == 5 and Game.args.has("out") and fast.size() == 4:
				arena.set_meta("n", int(arena.get_meta("n", 0)) + 1)
				if int(arena.get_meta("n")) in [6, 14, 22, 30, 40, 52, 66, 80, 110]:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/nuke_%02d.png" % [Game.args.out, arena.get_meta("n")])
		var says := Array(heard).filter(func(s: String) -> bool: return s.begins_with("voice/trickshot/ult"))
		say("crate %d says it %d times" % [what, says.size()], says.size() == (1 if what == 5 else 0))
		if what == 5:
			say("the nuke throws", fast.size() == 4 and fast.values().all(func(s: float) -> bool: return s > 150.0), fast)
	print("NUKE %d wrong" % bad)
	Engine.time_scale = 1.0
	get_tree().quit(bad)
