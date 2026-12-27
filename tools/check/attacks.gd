extends Node
## Plays every attack in the attack showcase and takes a picture in the middle of each:
##   -- --attacks --windowed --nosteam --out=folder [--only=id,id]   --mash instead switches at random and in a hurry.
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
		for n in ShowcaseScreen.SLOTS.size():
			s.show_attack(n)
			while s.stage.me.cast == null:
				await get_tree().process_frame
			var m := s.stage.me.cast.move
			await get_tree().create_timer(clampf(m.duration * 0.55, 0.15, 1.4)).timeout
			await RenderingServer.frame_post_draw
			if a.has("out"):
				var p := get_viewport().get_texture().get_image()
				if not a.has("big"):
					p.resize(640, 360, Image.INTERPOLATE_BILINEAR)
				p.save_png("%s/%02d_%s_%d.png" % [a.out, i, s.ids[i], n])
			while s._busy:
				await get_tree().process_frame
			print("ATTACK %-16s %-28s %5.1f%s" % [s.ids[i], m.name, s.stage.dealt(), "" if s.stage.dealt() > 0.0 else "  NO DAMAGE"])
	s.back()
	await get_tree().create_timer(1.0).timeout
	print("BACK AT ", menus.top().get_script().get_global_name(), ", rules ", Game.rules, ", speed ", Engine.time_scale)
	get_tree().quit()
