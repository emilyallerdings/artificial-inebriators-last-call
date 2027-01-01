extends Node3D
## Which sounds every move really plays, and when: read off the players that appear, so shared helpers count too.
##   godot --headless --path . --fixed-fps 60 res://tools/check/hear.tscn -- --nosteam [--only=miku,suika] [--who=1 as whom, for Frank] [--power for a second round with the ultimate's changes on]
## A line for each move: seconds from its start, file, dB, pitch. SILENT where nothing but steps was heard. Each is played on somebody 2.1 m away.

var arena: Arena
var heard: Array = []
var began := 0.0
var clock := 0.0


func _physics_process(dt: float) -> void:
	clock += dt


func _node(n: Node) -> void:
	if n is AudioStreamPlayer3D or n is AudioStreamPlayer:
		var id := n.get_instance_id()
		(func() -> void:
			var p: Node = instance_from_id(id)
			if p and p.stream and p.bus != &"Ui" and p.bus != &"Music":
				var file: String = p.stream.resource_path.trim_prefix("res://assets/audio/").get_basename()
				if not file.begins_with("common/step"):
					heard.append("%.2f %s %+.0fdB x%.2f" % [clock - began, file, p.volume_db, p.pitch_scale])).call_deferred()


func _ready() -> void:
	get_tree().node_added.connect(_node)
	var ids: Array = Game.all_fighters() if not Game.args.has("only") else Array(str(Game.args.only).split(","))
	for id: String in ids:
		await _one(id)
	get_tree().quit()


func _one(id: String) -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	for i in 60:
		await get_tree().physics_frame
	if Game.args.has("who"):
		me.def._become(me, int(Game.args.who))
	print("== ", id)
	for slot in 6:
		var list: Array = me.def.attack if slot == 0 else [[null, me.def.special, me.def.trick, me.def.ult, me.def.power, me.def.gadget][slot]]
		if Game.args.has("who") and slot < 2:
			list = me.def.kits[int(Game.args.who)][0] if slot == 0 else [me.def.kits[int(Game.args.who)][1]]
		for step in list.size():
			var m: Move = list[step]
			if m == null:
				continue
			for f in arena.fighters:
				f.stop_cast()
				f.state = Fighter.S.FREE
				f.stun = 0.0
				f.safe = 0.0
				f.health = f.def.max_health()
				f.velocity = Vector3.ZERO
				f.cooldowns.fill(0.0)
			me.global_position = Vector3(0, 0.1, 6)
			arena.fighters[1].global_position = Vector3(0, 0.1, 3.9)
			me.intent.yaw = 0.0
			me.facing = 0.0
			for i in 6:
				await get_tree().physics_frame
			heard.clear()
			began = clock
			arena.cast_move.rpc(0, slot, step, me.global_position, 0.0, 0.0, 1, 70 + slot * 5 + step)
			var n := 0
			while me.cast and n < 900:
				n += 1
				await get_tree().physics_frame
			for i in 20 if slot == 0 else 100:
				await get_tree().physics_frame
			print("  %d.%d %s (%.2f s): %s" % [slot, step, m.name, m.duration, " | ".join(heard) if heard else "SILENT"])
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
