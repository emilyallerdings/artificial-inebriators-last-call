extends Node3D
## PK'er's Vengeance against every attack of every fighter: whatever an attack that was under way does to him has to come back to whoever sent
## it, all of it, if the attack gets to him while the spell is up. If it gets there later, nothing does. Each attack is tried both ways.
##   godot --headless --path . --fixed-fps 60 res://tools/check/vengeance.tscn -- --nosteam [--only=zangief,frank] [--slot=3]
## In a window it is a show with captions: godot --path . res://tools/check/vengeance.tscn -- --nosteam --windowed

const BUTTONS := ["ATTACK", "SPECIAL", "TRICK", "ULTIMATE", "POWER", "GADGET"]
const WHEN := {"early": 1.3, "timed": 0.9, "late": 0.1} ## Seconds from the spell to the moment the attack gets to him. It is up for a second.
## These hurt nobody by themselves. The show leaves them out.
const HARMLESS := ["Stealth Watch", "Disguise", "Cigarette", "Jump Pad", "Transform", "ZA WARUDO", "Po Pi Po", "Filthy Frank", "Salamander Man", "Pink Guy", "NYYYESSSSS", "Bubble Shield", "Nitro", "Handbrake", "Oil Slick", "Overclock", "Jet Pack", "Family Size", "Speed Dash", "Power Outage",
	"The Enclosure", "Subconscious", "Mist", "Smonk", "Care Package", "Nicotine Rush", "Grappendix", "Drink", "Belly Shield", "Mushroom Juice", "Iron Muscle", "Ignore", "JoJo Pose", "Deflect", "Ketamine", "Maximum Pain I Must Endure", "Drink Monster Energy"]
const HOME := Vector3(0, 0.1, 5)

var arena: Arena
var him: Fighter ## The one who attacks.
var pk: Fighter
var cam := Camera3D.new()
var show := false
var bad := 0
var good := 0
var none: PackedStringArray = []
var sums := {} ## cast id -> what it did to him, at full strength
var paid := 0.0
var soft := 1.0 ## How much of a blow he took just before it: one that ends his move also ends what the move did for him.
var late := 0 ## Hits after the spell was over.
var took := 0.0
var free := 0.0 ## Damage of attacks the spell did not catch.
var known := {} ## Attacks that got to him while the spell was up.
var main := 0 ## The attack this is about.
var immune := false
var pushed := -1.0
var held := false ## Whether he was grabbed while the spell was up.
var lag := 0.0 ## Seconds from the last hit on him to what came back last.
var last_hurt := 0.0
var pays := 0
var hits: PackedStringArray = [] ## --log: every hit without the spell. f flurry, q quiet, L launched, H held, e after the move, * another move, 0 none
var bare := 0 ## Of them without a push.
var hardest := 0.0
var stopped := false
var touch := -1.0 ## Seconds from the start of the attack until it got to him.
var since := 0.0
var last_touch := 0.0
var times := {} ## Fighter, form and button -> [how far apart, touch]: kept in the folder --times, so the show needs no trying out.
var title := Label.new()
var under := Label.new()
var score := Label.new()
var bars: Array[ProgressBar] = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO


func on_hit(h: Dictionary) -> void:
	if h.has("held"):
		return
	if h.v == 1 and h.a == 0 and h.get("t", "") != "venged":
		if Game.args.has("log"):
			hits.append("%.2f:%.1f%s%s%s%s" % [arena.clock - since, h.d, "f" if h.get("fl", false) else "", "q" if h.get("q", false) else "", "L" if h.l else "", "" if h.get("c", 0) == main else ("*" if h.get("c", 0) else "0")] + ("H" if pk.state == Fighter.S.HELD else "") + ("" if him.cast and him.cast.id == h.get("c", 0) else "e"))
		for id: int in h.get("cs", {h.get("c", 0): [0, 1.0]}):
			_touched(id)
			var part: float = h.d * float(h.cs[id][1] if h.has("cs") else 1.0)
			took += part
			if known.has(id):
				last_hurt = arena.clock
			if known.has(id) and (arena.clock < last_touch + 7.9 or (him.cast and him.cast.id == id)):
				sums[id] = float(sums.get(id, 0.0)) + part * (4.0 if pk.flag("vengeance") else 1.0)
				late += int(not pk.flag("vengeance"))
			else:
				free += part
	elif h.v == 0 and h.get("t", "") == "venged":
		pays += 1
		if (h.k as Vector3).length() < 0.05:
			bare += 1
		lag = arena.clock - last_hurt
		if not immune:
			hardest = maxf(hardest, (h.k as Vector3).length())
		if paid == 0.0 and not immune:
			_push(him.global_position, him.cast)
		if him.stat("taken") <= 0.0:
			immune = true
		else:
			paid += h.d / soft
			if Game.args.has("out") and show:
				_picture()


## How far it throws him, and whether an ultimate goes on.
func _push(from: Vector3, c: Cast) -> void:
	await _ticks(36)
	pushed = (him.global_position - from).length()
	stopped = c != null and c.slot == 3 and c.done and c.t < c.move.duration - 0.66 and him.alive()


func _picture() -> void:
	await _ticks(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/venged_%d.png" % [Game.args.out, Engine.get_physics_frames()])


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func _ready() -> void:
	show = DisplayServer.get_name() != "headless"
	add_child(cam)
	cam.fov = 50.0
	cam.cull_mask = Body.eyes()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if show:
		_board()
	if Game.args.has("times"):
		for file in DirAccess.get_files_at(Game.args.times):
			times.merge(JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [Game.args.times, file])))
	for id in Game.all_fighters():
		if Game.args.has("only") and not id in str(Game.args.only).split(","):
			continue
		_enter(id)
		await _ticks(30)
		for who in 3 if him.def.changes else 1:
			for slot in 6:
				if Game.args.has("slot") and slot != int(Game.args.slot):
					continue
				if him.def.changes:
					him.mem.who = who
				var m := him.def.pick(him, slot, 0)
				if m and not (show and m.name in HARMLESS):
					await _attack(id, who, slot, m)
	if Game.args.has("times") and not show:
		FileAccess.open("%s/%s.json" % [Game.args.times, str(Game.args.get("only", "all")).left(20).replace(",", "_")], FileAccess.WRITE).store_string(JSON.stringify(times))
	print("VENGEANCE good %d, wrong %d" % [good, bad])
	print("NEVER HURT, BUT SHOULD: ", ", ".join(none))
	if show:
		title.text = "VENGEANCE: %d OF %d RIGHT" % [good, good + bad]
		under.text = "That was everybody. This window closes by itself."
		await _ticks(600)
	get_tree().quit(bad)


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _enter(id: String) -> void:
	if arena:
		remove_child(arena)
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "pker")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	him = arena.fighters[0]
	pk = arena.fighters[1]
	him.bot = null
	pk.bot = null
	arena.phase = Arena.Phase.FIGHT
	_eye = Vector3.ZERO


## Everything as it was, `far` metres apart.
func _reset(far: float, who: int) -> void:
	arena.forget_kept()
	for t: Variant in arena.things.values() + arena.shots.values():
		if is_instance_valid(t):
			t.queue_free()
	arena.things.clear()
	arena.shots.clear()
	for f: Fighter in [him, pk]:
		if f.cast:
			f.cast.finish()
		arena._back.erase(f.seat)
		f.spawn(HOME, 0.0)
		f.held_by = null
		f.buffs.clear()
		f.stun = 0.0
		f.safe = 0.0
		f.freeze = 0.0
		f.intent.move = Vector3.ZERO
		f.intent.pitch = 0.0
		f.intent.set_buttons(0)
		f._apply_size()
	if him.def.changes:
		him.mem.who = who
	him.global_position = HOME
	pk.global_position = HOME - Vector3(0, 0, far)
	him.intent.yaw = 0.0
	him.facing = 0.0
	pk.intent.yaw = PI
	pk.facing = PI
	him.target = pk
	pk.target = him
	for f: Fighter in [him, pk]:
		f.reset_physics_interpolation()
	sums = {}
	known = {}
	paid = 0.0
	took = 0.0
	free = 0.0
	pushed = -1.0
	held = false
	lag = 0.0
	pays = 0
	hits = []
	bare = 0
	hardest = 0.0
	stopped = false
	touch = -1.0
	immune = false
	main = 0
	late = 0


func _aim() -> void:
	him.intent.look_toward(pk.center() - (him.global_position + Vector3.UP * (him.def.height * 0.95 * him.size() + 0.25)), 1.0)


func _attack(id: String, who: int, slot: int, m: Move) -> void:
	var fars := [1.05, 1.8] if m.reach < 1.7 else [1.8, 3.5, 7.0, 12.0] if m.reach < 7.0 else [6.0, 2.5, 11.0, 16.0]
	var key := "%s/%d/%d" % [id, who, slot]
	if not times.has(key): # Without the spell: from how far it gets to him, and when.
		title.text = "GETTING READY..."
		under.text = ""
		for far: float in fars:
			await _try(far, who, slot, m, INF)
			if touch >= 0.0:
				times[key] = [far, touch]
				if Game.args.has("log"):
					print("LOG %-14s %d %-26s %s" % [id, slot, m.name.left(26), " ".join(hits)])
				break
	if not times.has(key):
		if not m.name in HARMLESS:
			bad += 1
			none.append("%s/%s" % [id, m.name])
		return
	if Game.args.has("log"):
		return
	var far: float = times[key][0]
	for when: String in WHEN:
		if show and when == "late":
			continue
		if show:
			title.text = ("%s: %s" % [him.def.name if who == 0 else "%s (form %d)" % [him.def.name, who], m.name]).to_upper()
			under.text = {"early": "VENGEANCE TOO EARLY", "timed": "VENGEANCE AS IT HITS"}[when]
			under.modulate = Color.WHITE
		await _try(far, who, slot, m, float(times[key][1]) - WHEN[when])
		var owed := 0.0
		for k: int in sums:
			owed += clampf(sums[k], Arena.VENGEANCE.x, Arena.VENGEANCE.y) if sums[k] > 0.0 else 0.0
		var ok := absf(owed - paid) < 0.6
		if not ok and (immune or not him.alive()): # Nothing hurts him, or he is out already.
			ok = immune or paid > 0.0
		var note := "" if pushed < 0.0 else ", pushed %.1f m, hardest %.0f, in %d blows%s" % [pushed, hardest, pays, ", HELD" if held else ""]
		if bare > 0:
			ok = false
			note += ", %d WITHOUT A PUSH" % bare
		if paid > 0.0:
			note += ", %.2f s after his last damage" % lag
		if stopped:
			ok = false
			note += ", ULTIMATE STOPPED"
		if when == "early" and owed > 0.0:
			note += ", got there while it was up"
		elif when != "early" and owed == 0.0:
			note += ", NOTHING CAUGHT" if took > 0.0 else ", never hurt him"
		print("%-4s %-13s %d %-34s %-5s from %4.1f m, gets there after %.2f s: took %5.1f, gave back %5.1f of %5.1f, late hits %d, not caught %.1f%s%s%s%s" % ["ok" if ok else "BAD", id, slot, m.name, when, far, times[key][1], took, paid, owed, late, free,
			note, ", NOTHING CAN HURT THE ATTACKER" if immune else "", "" if him.alive() else ", ATTACKER OUT", "" if pk.alive() else ", PKER OUT"])
		good += int(ok)
		bad += int(not ok)
		if show:
			under.text += "   -   TOOK %d, GAVE BACK %d%s" % [roundi(took), roundi(paid), "" if ok else "   (WRONG)"]
			under.modulate = Color("7dff8a") if ok else Color("ff5a4a")
			score.text = "%d right" % good + ("" if bad == 0 else ", %d wrong" % bad)
			await _ticks(80)


## An attack is caught by whatever it does to him while the spell is up. Told apart from what the arena thinks.
func _touched(id: int) -> void:
	if touch < 0.0:
		touch = arena.clock - since
	if pk.flag("vengeance"):
		known[id] = true
		last_touch = arena.clock


## spell: seconds after the start of the attack at which it is cast, below 0 is before it, INF never.
func _try(far: float, who: int, slot: int, m: Move, spell: float) -> void:
	_reset(far, who)
	await _ticks(24 if show else 8)
	_reset(far, who)
	him.ult = 100.0
	pk.ult = 0.0
	if m.passive and slot == 3: # Comes by itself, with the blow that should have been the end.
		him.health = 1.0
	var start := maxf(-spell, 0.0)
	var t := 0.0
	var quiet := 0.0
	var cast_it := false
	var hit_it := false
	var last := 0.0
	while t < 16.0 and (quiet < 1.3 or not hit_it or (not cast_it and spell < 12.0)):
		_aim()
		if not cast_it and t >= start + spell:
			cast_it = true
			arena.cast_move.rpc(1, 2, 0, pk.global_position, pk.intent.yaw, 0.0, 0, 7)
		if not hit_it and t >= start:
			hit_it = true
			since = arena.clock
			main = hash([0, 5])
			if m.passive and slot == 3:
				arena.report_hit(pk, him, {"dmg": 9.0, "knock": 0.0}, Vector3.FORWARD)
			elif m.passive:
				him.intent.set_buttons(Intent.JUMP)
			else:
				arena.cast_move.rpc(0, slot, 0, him.global_position, him.intent.yaw, him.intent.pitch, 1, 5)
		if hit_it and not m.passive:
			var press := maxf(m.hold_max if m.hold > 0.0 else 0.0, 1.2)
			him.intent.held = Intent.SLOTS[slot] if t - start < minf(press, 2.0) else 0
			if him.cast and him.intent.held == 0:
				him.cast.released = true
		soft = him.stat("taken")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if him.cast and ((pk.state == Fighter.S.HELD and pk.held_by == him) or pk.shut_in() == 0):
			held = held or pk.flag("vengeance")
			_touched(him.cast.id)
		for s: Shot in arena.shots.values():
			if s.owner_f == him and s.host == pk:
				_touched(s.cast.id)
		var busy := him.cast != null or pk.cast != null or not arena.things.is_empty() or not arena.shots.is_empty() or pk.state != Fighter.S.FREE or pk.flag("stopped")
		quiet = 0.0 if (busy and t < 11.0) or took + paid != last else quiet + 1.0 / 60.0
		last = took + paid
		for f: Fighter in [him, pk]: # Nobody comes back to life before the next attack.
			if not f.alive():
				arena._back[f.seat] = 99.0
	him.intent.set_buttons(0)


# --- The show ----------------------------------------------------------------------------------------------------------

func _board() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 24
	layer.add_child(box)
	for l: Label in [title, under, score]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 44 if l == title else (32 if l == under else 22))
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		box.add_child(l)
	for i in 2:
		var b := ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(420, 26)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT if i == 0 else Control.PRESET_BOTTOM_RIGHT)
		b.position += Vector2(40 if i == 0 else -460, -50)
		b.max_value = 1.0
		b.step = 0.001
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("ff4d5e") if i == 0 else Color("c8a24a")
		b.add_theme_stylebox_override("fill", fill)
		layer.add_child(b)
		var l := Label.new()
		l.name = "Who"
		l.position = Vector2(4, -36)
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		b.add_child(l)
		bars.append(b)


func _process(dt: float) -> void:
	if him == null or not is_instance_valid(him) or not show:
		return
	for i in 2:
		var f: Fighter = [him, pk][i]
		bars[i].value = f.health / f.def.max_health()
		(bars[i].get_node("Who") as Label).text = "%s  %d" % [f.def.name, ceili(f.health)]
	var a := him.get_global_transform_interpolated().origin + Vector3.UP
	var b := pk.get_global_transform_interpolated().origin + Vector3.UP
	var mid := a.lerp(b, 0.5) + Vector3.UP * 0.5
	var back := clampf(a.distance_to(b) * 0.85 + 5.0, 6.5, 22.0)
	var eye := mid + Vector3(0.95, 0.28, 0.2).normalized() * back
	eye.y = maxf(eye.y, 1.0)
	if _eye == Vector3.ZERO:
		_eye = eye
		_look = mid
	_eye = _eye.lerp(eye, 1.0 - exp(-4.0 * dt))
	_look = _look.lerp(mid, 1.0 - exp(-6.0 * dt))
	cam.look_at_from_position(_eye, _look)
	cam.make_current()
