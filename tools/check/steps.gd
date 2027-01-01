extends Node3D
## Small steps stop nobody: every fighter walks, slowly and at full speed, straight and slanted, dodges and dashes against edges of different heights,
## and what runs or rolls along the floor goes up them, too. Higher ones than Fighter.STEP are to be jumped on.
##   godot --headless --path . --fixed-fps 60 res://tools/check/steps.tscn -- --nosteam [--only=miku,sans]
##   add --attacks: every move against somebody on top of a step, and the same on level floor. Says which only get there without the step.

const HIGHS: Array[float] = [0.1, 0.2, 0.35, 0.5]
var arena: Arena
var bad := 0
var good := 0


func _ready() -> void:
	var all: Array = Game.all_fighters().filter(func(id: String) -> bool: return not Game.def(id).placeholder)
	if Game.args.has("only"):
		all = str(Game.args.only).split(",")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	if Game.args.has("attacks"):
		for id: String in all:
			await _attacks(id)
		get_tree().quit()
		return
	while not all.is_empty():
		var some := all.slice(0, 7)
		all = all.slice(7)
		await _lot(some)
	print("STEPS good %d, wrong %d" % [good, bad])
	get_tree().quit(bad)


## Each on a lane of their own, all heights one after another.
func _lot(ids: Array) -> void:
	Game.seats.assign(ids.map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var stairs := StaticBody3D.new()
	stairs.collision_layer = 1
	var box := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(80, 4, 30)
	box.shape = shape
	stairs.add_child(box)
	arena.add_child(stairs)
	for high in HIGHS:
		stairs.global_position = Vector3(0, high - 2.0, -15.0) # Its edge runs along z = 0.
		for how: String in ["walk", "slow", "slanted", "dodge", "dash"]:
			for i in arena.fighters.size():
				var f := arena.fighters[i]
				f.stop_cast()
				f.buffs.clear()
				f.state = Fighter.S.FREE
				f.global_position = Vector3(-21 + i * 7, 0.05, 2.0)
				f.velocity = Vector3.ZERO
				f.intent.move = Vector3.ZERO
				f.dodge_t = 0.0
				f._dash_left = 0.0
				f.intent.yaw = 0.0
				f.facing = 0.0
			for i in 12:
				await get_tree().physics_frame
			for f in arena.fighters:
				match how:
					"walk": f.intent.move = Vector3.FORWARD
					"slow": f.intent.move = Vector3.FORWARD * 0.25
					"slanted": f.intent.move = Vector3(0.8, 0, -0.6)
					"dodge": arena.show_dodge.rpc(f.seat, Vector3.FORWARD)
					"dash": f.dash(Vector3.FORWARD * 22.0, 0.2)
			for i in 125 if how == "slow" else 55:
				await get_tree().physics_frame
			for f in arena.fighters:
				if f.def.wheels and how == "dodge": # Cars don't.
					continue
				var over := f.global_position.z < -0.5 and f.global_position.y > high - 0.05
				if over == (high <= Fighter.STEP):
					good += 1
				else:
					bad += 1
					print("BAD %s, %s, %.2f m: at %.2f, %.2f high" % [f.def.id, how, high, f.global_position.z, f.global_position.y])
	arena.free()


func _attacks(id: String) -> void:
	for slot in 6:
		var got: Array[float] = []
		var far := 0.0
		for high: float in [0.0, Fighter.STEP]: # A new arena each time: some moves change what the next one does.
			Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "sandbag")]
			arena = Arena.new()
			add_child(arena)
			arena.setup()
			for f in arena.fighters:
				f.bot = null
			arena.phase = Arena.Phase.FIGHT
			var stairs := StaticBody3D.new()
			stairs.collision_layer = 1
			var box := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(80, 4, 30)
			box.shape = shape
			stairs.add_child(box)
			stairs.position = Vector3(0, high - 2.0 if high > 0.0 else -30.0, -15.0)
			arena.add_child(stairs)
			var me := arena.fighters[0]
			var v := arena.fighters[1]
			far = clampf(me.def.pick(me, slot, 0).reach * 0.8, 2.0, 9.0)
			me.global_position = Vector3(0, 0.05, 1.0)
			v.global_position = Vector3(0, high + 0.05, 1.0 - far)
			me.intent.yaw = 0.0
			for i in 10:
				await get_tree().physics_frame
			me.intent.pitch = atan2(v.center().y - me.global_position.y - me.def.height * 0.95 - 0.25, far) # Right at them.
			arena.cast_move.rpc(0, slot, 0, me.global_position, 0.0, me.intent.pitch, 1, 7)
			for i in 330 if slot == 3 else 150:
				await get_tree().physics_frame
			got.append(arena.dealt[0])
			arena.free()
		if got[0] > 0.0 and got[1] < got[0] * 0.6:
			print("LESS %s button %d from %.1f m: %.1f level, %.1f up a step" % [id, slot, far, got[0], got[1]])
	print("DONE ", id)
