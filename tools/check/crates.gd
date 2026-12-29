extends Node3D
## The care packages in the attack showcase: each one has to be used, and has to hurt.  crates.tscn -- --nosteam [--out=folder] [--menu: with the menu around it]

var stage := ShowcaseStage.new()
var out := ""
var shots := 0


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	if "--menu" in OS.get_cmdline_user_args():
		var menus := Menus.new()
		add_child(menus)
		await get_tree().create_timer(2.0).timeout
		var screen := ShowcaseScreen.new()
		screen.stage = stage
		menus.open(screen)
		screen.after = ShowcaseScreen.After.STOP
		screen.show_fighter(screen.ids.find("trickshot"))
	else:
		add_child(stage)
		stage.enter("trickshot")
	for i in 6:
		var over := [false]
		stage.done.connect(func() -> void: over[0] = true, CONNECT_ONE_SHOT)
		stage.play(3)
		var t := 0.0
		var next := 1.6
		var what := ""
		var saw := false
		while not over[0] and t < 45.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if stage.me.cast and stage.me.cast.data.has("streak"):
				what = stage.me.cast.move.name
			saw = saw or is_instance_valid(stage._screen)
			if out != "" and t > next:
				next += 1.7
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(out + "/crate%d_%02d.jpg" % [i, int(t * 10.0)])
		var hurt := stage.dealt()
		print("%s  %s: %.1f damage in %.1f s, own camera %s" % ["OK" if over[0] and (hurt > 10.0 or what == "Tactical Nuke") else "BAD", what, hurt, t, saw])
	print("DONE")
	get_tree().quit()
