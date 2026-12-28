extends Node
## Plays a match with bots and writes what happened, with pictures if asked.
##   --seats=a,b,c  --map=id  --views=1..4  --time=seconds  --shots=frame,frame  --out=folder  --speed=N  --kit=1 (second sets of moves)  --level=0..7 (Game.LEVELS; or one for each seat: 4,4,3)  --look (posed camera)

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
	var levels := str(a.get("level", Game.USUAL_LEVEL)).split(",")
	for id: String in str(a.get("seats", "jotaro,jotaro,jotaro,jotaro")).split(","):
		if id != "random" and Game.def(id) == null:
			printerr("ERROR: there is no fighter called ", id)
			get_tree().quit(1)
			return
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": int(levels[Game.seats.size() % levels.size()]), "kit": int(a.get("kit", 0))}))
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
		print("RESULT ", JSON.stringify({"map": Game.rules.map, "kos": kos, "order": r.map(func(x: Dictionary) -> Array: return ["%s L%d" % [Game.seats[x.seat].fighter, Game.seats[x.seat].level], x.score, x.falls, snappedf(x.damage, 1)])}))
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
			c.cull_mask = Body.eyes()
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
	if Game.args.has("drill"):
		_drill()


## Drill: seat 0 uses one move whenever it can, everybody else stands still in front of it.
func _drill() -> void:
	var what: PackedStringArray = str(Game.args.drill).split(":")
	var slot := ["attack", "special", "trick", "ult", "power", "gadget"].find(what[1] if what.size() > 1 else "attack")
	var me := arena.fighters[0]
	var at := arena.map.drink_spots[0]
	for i in range(1, arena.fighters.size()):
		var d := arena.fighters[i]
		d.bot = null
		d.intent.yaw = PI # Looking at seat 0.
		d.global_position = at + Vector3(i * 1.4 - 1.4, 0.1, -1.6)
	me.bot = null
	me.global_position = at + Vector3(0, 0.1, float(Game.args.get("far", "1.2")))
	me.intent.yaw = 0.0
	while is_inside_tree():
		await get_tree().physics_frame
		me.intent.yaw = 0.0
		me.intent.pitch = -0.05
		if slot == 3:
			me.ult = maxf(me.ult, 100.0) if me.cast == null else me.ult
		var bit: int = Intent.SLOTS[slot]
		me.intent.set_buttons(bit if frame % 50 < int(Game.args.get("hold", "4")) else 0)


func _process(_dt: float) -> void:
	frame += 1
	if frame in shots:
		await RenderingServer.frame_post_draw
		var path := "%s/%s_%d.png" % [Game.args.get("out", "user://"), Game.rules.map, frame]
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ", path, " fps ", Engine.get_frames_per_second())
		if frame == shots.max():
			get_tree().quit()
