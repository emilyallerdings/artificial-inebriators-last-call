extends Node
## Plays a match with bots and writes what happened, with pictures if asked.
##   --seats=a,b,c  --map=id  --views=1..4  --time=seconds  --shots=frame,frame  --out=folder  --speed=N  --look (posed camera)

var arena: Arena
var frame := 0
var shots: Array = []
var kos: Array = []
var first := {}


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.map = a.get("map", "last_call")
	Game.rules.minutes = float(a.get("time", "60")) / 60.0
	Game.seats.clear()
	for id: String in str(a.get("seats", "jotaro,jotaro,jotaro,jotaro")).split(","):
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": 1}))
	for s in str(a.get("shots", "")).split(",", false):
		shots.append(int(s))
	Engine.time_scale = float(a.get("speed", "1"))
	Engine.max_physics_steps_per_frame = 32
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.knocked_out.connect(func(v: Fighter, by: Fighter, how: String) -> void:
		kos.append([snappedf(arena.clock, 0.1), by.def.id if by else "-", v.def.id, how]))
	arena.finished.connect(func(r: Array) -> void:
		print("RESULT ", JSON.stringify({"map": Game.rules.map, "kos": kos, "order": r.map(func(x: Dictionary) -> Array: return [Game.seats[x.seat].fighter, x.score, x.falls, snappedf(x.damage, 1)])}))
		get_tree().quit())
	var n := int(a.get("views", "1"))
	if DisplayServer.get_name() != "headless":
		var grid := GridContainer.new()
		grid.columns = 1 if n == 1 else 2
		grid.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(grid)
		if a.has("cam"):
			n = 0
			var p: PackedFloat64Array = str(a.cam).split_floats(",")
			var c := Camera3D.new()
			add_child(c)
			c.fov = p[6] if p.size() > 6 else 55.0
			c.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
		for i in n:
			var v := View.new()
			grid.add_child(v)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.setup(arena, arena.fighters[i])
	await get_tree().create_timer(0.3).timeout
	arena.begin.rpc()


func _process(_dt: float) -> void:
	frame += 1
	if frame in shots:
		await RenderingServer.frame_post_draw
		var path := "%s/%s_%d.png" % [Game.args.get("out", "user://"), Game.rules.map, frame]
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ", path, " fps ", Engine.get_frames_per_second())
		if frame == shots.max():
			get_tree().quit()
