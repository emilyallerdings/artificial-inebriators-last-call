extends Node3D
## A show: somebody is knocked out by one move, seen through their own eyes, with everything on the screen a player has.
##   godot --path . res://tools/check/eyes.tscn -- --nosteam --windowed [--by=rat_chef --slot=3 --as=miku] [--maps=last_call,square_one] [--health=58] [--out=folder] [--every=15] [--from=2.5]
## They run at whoever it is, fight a little, and then it comes. Escape: enough.

## Where the two stand: whoever is knocked out, and the other one.
const PLACES := {"last_call": [Vector3(-13, 0.1, 2.5), Vector3(8, 0.1, 2.5)], "square_one": [Vector3(-9, 0.1, 6), Vector3(9, 0.1, 0)]}

var arena: Arena


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_tree().quit()


func _look(f: Fighter, at: Vector3, quick: float) -> void:
	f.intent.look_toward(at - (f.global_position + Vector3.UP * (f.def.height * 0.95 * f.size() + 0.25)), quick)


func _ready() -> void:
	if OS.has_feature("movie"): # --write-movie: a window that isn't as wide as the film loses its sides.
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1600, 900)
		for i in 10:
			await get_tree().process_frame
	var layer := CanvasLayer.new()
	add_child(layer)
	for map: String in str(Game.args.get("maps", "last_call,square_one,last_call")).split(","):
		await _take(map, layer)
	get_tree().quit()


func _take(map: String, layer: CanvasLayer) -> void:
	for n in layer.get_children():
		n.free()
	if arena:
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": map, "minutes": 5, "drinks": false, "hazards": false}, true)
	Game.seats.assign([Game.seat(Game.Kind.BOT, str(Game.args.get("by", "rat_chef"))), Game.seat(Game.Kind.BOT, str(Game.args.get("as", "miku")))])
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	var him := arena.fighters[0]
	var me := arena.fighters[1]
	for f in arena.fighters:
		f.bot = null
	var places: Array = PLACES.get(map, [arena.map.spawns[0], arena.map.spawns[1]])
	me.global_position = places[0]
	him.global_position = places[1]
	for pair: Array in [[me, him], [him, me]]:
		_look(pair[0], pair[1].center(), 1.0)
		pair[0].facing = pair[0].intent.yaw
		pair[0].reset_physics_interpolation()
		pair[0].target = pair[1]
	var view := View.new()
	view.setup(arena, me)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(view)
	for i in 50:
		await get_tree().physics_frame
	arena.begin()
	him.ult = 100.0
	var slot := int(Game.args.get("slot", 3))
	var t := 0.0
	var dead := 0.0
	var cast_it := false
	while t < 14.0 and dead < 4.6:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if me.alive() and dead == 0.0:
			var way := ((him.global_position - me.global_position) * Vector3(1, 0, 1))
			_look(me, him.center(), 0.12)
			var side := way.normalized().cross(Vector3.UP) * sin(t * 2.6) * 0.8 # Like somebody who doesn't want to be hit.
			me.intent.move = (way.normalized() + side).limit_length(1.0) if way.length() > 9.0 and t < 2.4 else side * (0.7 if not cast_it else 0.25)
			me.intent.held = Intent.ATTACK if way.length() < 12.0 and fmod(t, 1.6) < 0.5 and not cast_it else 0
			if t > 1.3 and t < 1.32 or t > 2.0 and t < 2.02:
				me.intent.set_buttons(Intent.JUMP)
		else:
			me.intent.move = Vector3.ZERO
			me.intent.held = 0
			dead += 1.0 / 60.0
		if him.alive():
			_look(him, me.center(), 0.4)
			if not cast_it:
				him.intent.move = ((me.global_position - him.global_position) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * sin(t * 1.7) * 0.6
			if not cast_it and t > 3.0:
				cast_it = true
				me.health = minf(me.health, float(Game.args.get("health", 58))) # So that it is enough.
				him.intent.move = Vector3.ZERO
				arena.cast_move.rpc(0, slot, 0, him.global_position, him.intent.yaw, him.intent.pitch, 1, 5)
			if cast_it and t > 3.9 and him.cast:
				him.cast.released = true
			him.intent.held = Intent.SLOTS[slot] if cast_it and t < 3.9 else 0
		if Game.args.has("out") and Engine.get_physics_frames() % int(Game.args.get("every", 15)) == 0 and t > float(Game.args.get("from", 2.5)):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [Game.args.out, map, int(t * 60)])
	print("EYES %s: %s" % [map, "knocked out" if dead > 0.0 else "STILL ALIVE"])
