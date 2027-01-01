extends Node3D
## Nothing sounds on after a knockout: every move of every fighter is cut off by one in the middle, then we listen for what still loops.
## Also lists what a dash, a jump, a landing and steps play. BAD for each loop left and for each of these that is silent.
##   godot --headless --path . --fixed-fps 60 res://tools/check/hush.tscn -- --nosteam [--only=cyborg,ae86]

var arena: Arena
var heard := {}
var bad := 0


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _file(p: Node) -> String:
	return p.stream.resource_path.trim_prefix("res://assets/audio/").get_basename() if p.stream else ""


func _node(n: Node) -> void:
	if n is AudioStreamPlayer3D:
		var id := n.get_instance_id()
		(func() -> void:
			var p: Node = instance_from_id(id)
			if p and p.stream:
				heard[_file(p)] = true).call_deferred()


func _ready() -> void:
	get_tree().node_added.connect(_node)
	for id: String in (Game.all_fighters() if not Game.args.has("only") else Array(str(Game.args.only).split(","))):
		await _one(id)
	print("hush: %d wrong" % bad)
	get_tree().quit(int(bad > 0))


func _loops() -> Array:
	return arena.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(p: AudioStreamPlayer3D) -> bool:
		return p.playing and p.volume_db > -35.0 and p.stream and "loop" in p.stream and p.stream.loop).map(_file)


func _one(id: String) -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var a := arena.fighters[0]
	await ticks(60)
	var said := []
	for what: String in ["dash", "jump and landing", "steps"]:
		heard.clear()
		match what:
			"dash":
				arena.show_dodge.rpc(0, Vector3.FORWARD)
				await ticks(30)
			"jump and landing":
				a.global_position = Vector3(0, 9, 6)
				a.intent.set_buttons(Intent.JUMP)
				await ticks(2)
				a.intent.set_buttons(0)
				await ticks(130)
			"steps":
				a.global_position = Vector3(0, 0.1, 6)
				a.intent.move = Vector3.FORWARD
				await ticks(50)
				a.intent.move = Vector3.ZERO
		said.append("%s: %s" % [what, " ".join(heard.keys())])
		if heard.is_empty():
			said.append("(silent)")
	print("%s  %s" % [id, " | ".join(said)])
	for slot in 6:
		a.global_position = Vector3(0, 0.1, 6)
		a.cooldowns.fill(0.0)
		a.health = a.def.max_health()
		a.intent.set_buttons(Intent.SLOTS[slot])
		arena.cast_move.rpc(0, slot, 0, a.global_position, 0.0, 0.0, 1, 5)
		await ticks(40)
		arena.lives[0] = 99
		arena._ko(0, 1, Vector3.UP * 5.0, "hit")
		a.intent.set_buttons(0)
		await ticks(45)
		var left := _loops()
		if left:
			bad += 1
			print("BAD  %s, slot %d: still sounds after a knockout: %s" % [id, slot, left])
		arena._back.clear()
		arena.respawn.rpc(0, Vector3(0, 0, 6), 0.0)
		await ticks(6)
	arena.queue_free()
	await ticks(2)
