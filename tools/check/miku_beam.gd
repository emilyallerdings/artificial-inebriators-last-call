extends Node3D
## Miku's ultimate: when the beam comes, what it does to somebody who stays in it, and whether the song keeps up with it.
##   godot --headless --path . --fixed-fps 60 res://tools/check/miku_beam.tscn -- --nosteam

const Hands := preload("res://src/roster/parts/miku_hands.gd")

var bad := 0


func check(what: String, got: float, least: float, most: float) -> void:
	var ok := got >= least and got <= most
	bad += 0 if ok else 1
	print("%s %s: %.2f (%.2f to %.2f)" % ["ok " if ok else "BAD", what, got, least, most])


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	var foe := arena.fighters[1]
	for i in 30:
		await get_tree().physics_frame
	me.spawn(Vector3(0, 0.05, 8), 0.0)
	foe.spawn(Vector3(0, 0.05, 0), 0.0)
	me.intent.pitch = 0.0
	for i in 20:
		await get_tree().physics_frame
	foe.safe = 0.0
	me.ult = 100.0
	me.intent.set_buttons(Intent.SLOTS[3])
	var hurt := 0.0
	var first := -1.0
	var ends := -1.0
	var was := foe.health
	var off := 0.0
	var began := 0
	for i in 420:
		await get_tree().physics_frame
		if i == 1:
			me.intent.set_buttons(0)
		if me.cast and me.cast.data.has("noise") and began == 0:
			began = i
			var p: AudioStreamPlayer3D = me.cast.data.noise
			check("the song starts at", p.get_playback_position(), Hands.SONG - 0.05, Hands.SONG + 0.1)
		if foe.health < was:
			hurt += was - foe.health
			if first < 0.0:
				first = (i - began) / 60.0
		if foe.health < 40.0: # So that he lives to see the end of it.
			foe.health = foe.def.max_health()
		was = foe.health
		if ends < 0.0 and began > 0 and me.cast == null:
			ends = (i - began) / 60.0
	check("first damage after", first, 0.70, 0.85)
	check("damage of all of it", hurt, 60.0, 75.0)
	check("over after", ends, 4.8, 5.3)
	print("MIKU BEAM %d wrong" % bad)
	get_tree().quit(bad)
