extends Node
## What everybody says when they are picked: picks each fighter in the real character select many times. Prints OK or BAD.
##   godot --headless --path . res://tools/check/quotes.tscn -- --nosteam --menus

func _ready() -> void:
	var bad := 0
	var menus := Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	await get_tree().create_timer(1.0).timeout
	menus.versus_cpu()
	var l := menus.top() as LobbyScreen
	await get_tree().process_frame
	for id in Game.all_fighters():
		var all := Quotes.of(id)
		var heard := {}
		var twice := 0
		var last := ""
		var most := 0
		for i in 60:
			l._choose(id)
			var now: String = l._voice.stream.resource_path if is_instance_valid(l._voice) and l._voice.stream else "nothing"
			twice += int(now == last)
			last = now
			heard[now] = true
			var talking := 0
			for p in Sfx.get_children():
				talking += int(p is AudioStreamPlayer and p.bus == &"Voice" and not p.is_queued_for_deletion())
			most = maxi(most, talking)
		var missing := 0
		for e: String in Quotes.LINES.get(id, {}):
			missing += int(Sfx.count("voice/%s/%s" % [Quotes.FOLDER.get(id, id), e]) == 0)
		var good: bool = Quotes.LINES.has(id) and all.size() >= 5 and not heard.has("nothing") and twice == 0 and most == 1 and missing == 0
		bad += int(not good)
		print("%s  %-16s %2d quotes, %2d of them heard in 60 picks, twice in a row %d, at once %d, events without a recording %d" % ["OK " if good else "BAD", id, all.size(), heard.size(), twice, most, missing])
	l._choose("random")
	var quiet := not is_instance_valid(l._voice)
	print("%s  RANDOM says nothing" % ["OK " if quiet else "BAD"])
	bad += int(not quiet)
	l._choose("kled")
	menus.leave_table()
	await get_tree().create_timer(0.3).timeout
	bad += _silent("LEAVING")
	menus.versus_cpu()
	await get_tree().process_frame
	l = menus.top() as LobbyScreen
	l._choose("jotaro")
	Net.start_match()
	await get_tree().create_timer(0.3).timeout
	bad += _silent("STARTING")
	print("QUOTES %d wrong" % bad)
	get_tree().quit()


func _silent(when: String) -> int:
	var n := 0
	for p in Sfx.get_children():
		n += int(p is AudioStreamPlayer and p.bus == &"Voice" and p.playing and not "announcer" in p.stream.resource_path)
		if p is AudioStreamPlayer and p.bus == &"Voice" and p.playing and not "announcer" in p.stream.resource_path:
			print("     still talking: ", p.stream.resource_path)
	print("%s  %s cuts them off (%d still talking)" % ["OK " if n == 0 else "BAD", when, n])
	return int(n > 0)
