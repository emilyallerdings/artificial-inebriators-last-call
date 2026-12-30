extends Node
## Plays every attack in the attack showcase and takes a picture in the middle of each:
##   -- --attacks --windowed --nosteam --out=folder [--only=id,id]   --mash instead switches at random and in a hurry.
## --play=4,0,1 (with --only) plays these buttons in this order, for fighters who turn into others.
## --slot=2 only one move, --late=1.2 takes its picture that many seconds in.
## Prints the damage of each and says which did none.


func _ready() -> void:
	var a: Dictionary = Game.args
	var menus := Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	await get_tree().create_timer(2.0).timeout
	menus.open(ShowcaseScreen.new())
	var s := menus.top() as ShowcaseScreen
	s.after = ShowcaseScreen.After.STOP
	if a.has("mash"):
		for k in 90:
			if k % 6 == 5:
				s.show_fighter(randi() % s.ids.size(), randi() % 6)
			else:
				s.show_attack(randi() % 6)
			await get_tree().create_timer(randf_range(0.02, 0.6)).timeout
		print("MASHED, music ", Sfx._music_event, " playing ", Sfx._music.playing)
		s.ids.clear()
	for i in s.ids.size():
		if a.has("only") and not s.ids[i] in str(a.only).split(","):
			continue
		s.show_fighter(i)
		var order: Array = Array(str(a.play).split(",")).map(func(k: String) -> int: return int(k)) if a.has("play") else range(ShowcaseScreen.SLOTS.size())
		for turn in order.size():
			var n: int = order[turn]
			if a.has("slot") and n != int(a.slot):
				continue
			s.show_attack(n)
			var m := s.stage.me.def.pick(s.stage.me, ShowcaseScreen.SLOTS[n], 0)
			while s.stage.me.cast == null and not (m and m.pedal):
				await get_tree().process_frame
			if not m or not m.pedal:
				m = s.stage.me.cast.move
			await get_tree().create_timer(float(a.late) if a.has("late") else clampf(m.duration * 0.55, 0.15, 1.4)).timeout
			await RenderingServer.frame_post_draw
			if a.has("out"):
				var p := get_viewport().get_texture().get_image()
				if not a.has("big"):
					p.resize(640, 360, Image.INTERPOLATE_BILINEAR)
				p.save_png("%s/%02d_%s_%s%d.png" % [a.out, i, s.ids[i], "%02d_" % turn if a.has("play") else "", n])
			while s._busy:
				await get_tree().process_frame
			print("ATTACK %-16s %-28s %5.1f%s" % [s.ids[i], m.name, s.stage.dealt(), "" if s.stage.dealt() > 0.0 else "  NO DAMAGE"])
	s.back()
	await get_tree().create_timer(1.0).timeout
	print("BACK AT ", menus.top().get_script().get_global_name(), ", rules ", Game.rules, ", speed ", Engine.time_scale)
	get_tree().quit()
