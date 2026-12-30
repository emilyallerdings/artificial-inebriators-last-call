extends RefCounted
## The owner's pictures and films over the whole screen of one player: whoever was hit or eaten. Nobody else sees them, and with several people on one
## screen only their part of it is covered.

const PICTURES: Array[String] = ["exe", "exe2", "exe3", "tails"]
const FILMS: Array[String] = ["death", "exe", "notsofast"]
const SHOWN := 0.333
const FADES := 0.15


static func _views(v: Fighter) -> Array:
	return v.arena.views.filter(func(w: Node) -> bool: return w is View and w.own == v) # The attack showcase is one too, but no View.


static func _sheet(w: View) -> ColorRect:
	for old in w.get_children():
		if old.has_meta("exe_screen"):
			old.queue_free()
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_meta("exe_screen", true)
	w.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


static func flash(v: Fighter) -> void:
	for w: View in _views(v):
		var r := _sheet(w)
		var p := TextureRect.new()
		p.texture = Keep.file("res://assets/ui/exe/%s.webp" % PICTURES.pick_random())
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var t := r.create_tween()
		t.tween_interval(SHOWN)
		t.tween_property(r, "modulate:a", 0.0, FADES)
		t.tween_callback(r.queue_free)
		Sfx.ui("sfx/rewrite_sonic/screen", 0.0, &"Sfx")


## The longest is just over by the time whoever comes back can be hurt again (Arena.RESPAWN, Fighter.spawn).
static func film(v: Fighter) -> void:
	for w: View in _views(v):
		var r := _sheet(w)
		var fit := AspectRatioContainer.new()
		fit.ratio = 16.0 / 9.0
		fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(fit)
		fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var p := VideoStreamPlayer.new()
		p.stream = load("res://assets/ui/exe/%s.ogv" % FILMS.pick_random())
		p.expand = true
		p.bus = &"Sfx"
		p.volume_db = 8.0 # They are quiet.
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fit.add_child(p)
		p.finished.connect(func() -> void:
			var t := r.create_tween()
			t.tween_property(r, "modulate:a", 0.0, FADES)
			t.tween_callback(r.queue_free))
		p.play()
