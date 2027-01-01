extends Node3D
## The Spy, counted: the knife from the front and from behind, the revolver, the folder, the watch, the cigarettes, the disguise as everybody in turn, and the ultimate.
## Koishi's Subconscious goes the same way as his watch, so it is in here too.
##   godot --headless --path . --fixed-fps 60 res://tools/check/spy.tscn -- --nosteam
## Or filmed:  godot --path . --fixed-fps 60 res://tools/check/spy.tscn -- --nosteam --windowed --film=folder [--only=knife,ult]

var casts := 5
var arena: Arena
var bad := 0


func _ready() -> void:
	var film: String = Game.args.get("film", "")
	await _open("spy", "sandbag" if film == "" else "miku")
	if film != "":
		await _film(film)
		get_tree().quit()
		return
	match Game.args.get("part", "all"): # Apart from each other, to run side by side: moves, smokes, masks1, masks2, masks3.
		"all":
			await _moves()
			await _open("spy", "sandbag") # The moves end with Koishi.
			await _smokes()
			await _masks(0, 1)
		"moves": await _moves()
		"oily": await _oily()
		"outline": await _outline()
		"smokes": await _smokes()
		"masks1": await _masks(0, 3)
		"masks2": await _masks(1, 3)
		"masks3": await _masks(2, 3)
	print("SPY %d wrong" % bad)
	get_tree().quit(mini(bad, 99))


func _moves() -> void:
	await _knife()
	await _gun()
	await _folder()
	await _cloak(1, "Cloaked", 8.0)
	await _quiet()
	await _outline()
	await _ult()
	await _bots()
	await _oily()
	await _open("koishi", "sandbag")
	await _cloak(2, "Subconscious", 7.0)


func _open(a: String, b: String) -> void:
	if arena:
		arena.queue_free()
		await get_tree().physics_frame
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, a), Game.seat(Game.Kind.BOT, b)]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	await _wait(30)
	arena.phase = Arena.Phase.FIGHT


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _say(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("%s %s" % ["ok " if ok else "BAD", what])


## yaw: which way the other one looks. 0: away from him, PI: at him.
func _place(far: float, yaw := PI) -> void:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	me.stop_cast()
	me.cooldowns.fill(0.0)
	me.global_position = Vector3(0, 0.1, 14) if Game.rules.map == "square_one" else Vector3(0, -0.5, 4)
	v.global_position = me.global_position + Vector3(0, 0, -far)
	for f: Fighter in [me, v]:
		f.velocity = Vector3.ZERO
		f.buffs.clear()
		f.state = Fighter.S.FREE
		f.stun = 0.0
		f.safe = 0.0
		f.health = f.def.max_health()
	v.facing = yaw
	v.intent.yaw = yaw
	me.intent.yaw = 0.0
	me.intent.pitch = 0.0
	me.facing = 0.0


## As if the button had been pressed: the fighter picks the version himself.
func _cast(slot: int, step := 0) -> void:
	var me := arena.fighters[0]
	casts += 1
	if slot == 0: # At them, however small they are.
		var v := arena.fighters[1]
		me.intent.look_toward(v.center() - (me.global_position + Vector3.UP * (me.def.height * 0.95 + 0.25)), 1.0)
		me.intent.yaw = 0.0
	arena.cast_move.rpc(0, slot, me.def.version(me, slot, step), me.global_position, 0.0, me.intent.pitch, 1, casts)


func _sum(ticks: int) -> float:
	var before: float = arena.dealt[0]
	await _wait(ticks)
	return arena.dealt[0] - before


func _knife() -> void:
	var me := arena.fighters[0]
	for t: Array in [[0, PI, 7.0, "from the front"], [1, PI, 7.0, "from the front"], [2, PI, 10.0, "from the front"], [0, 0.0, 20.0, "from behind"], [1, 1.0, 20.0, "from behind, a bit aside"], [0, 1.6, 7.0, "from the side"]]:
		_place(1.6, t[1])
		await _wait(8)
		var up: bool = (me.body.stance.arm_r as Vector3).x > 100.0
		_cast(0, t[0])
		var d := await _sum(40)
		_say(absf(d - t[2]) < 0.01 and up == (t[2] > 15.0), "knife %d %s: %.1f, raised before it: %s" % [t[0], t[3], d, up])
	_place(1.6, 0.0)
	await _wait(3)
	_cast(0)
	await _wait(5)
	arena.fighters[1].global_position += Vector3(4, 0, 0)
	_say(await _sum(40) == 0.0, "the knife misses who gets away")


func _gun() -> void:
	var me := arena.fighters[0]
	for back in 2:
		_place(9.0, 0.0 if back else PI)
		await _wait(3)
		_cast(0)
		await _wait(2)
		var seen: bool = me.get_meta("gun").visible and not me.get_meta("knife").visible
		var d := await _sum(70)
		_say(absf(d - (12.0 if back else 6.0)) < 0.01 and seen and me.get_meta("knife").visible and not me.get_meta("gun").visible, "revolver %s: %.1f, gun out only for the shot" % ["from behind" if back else "from the front", d])


## The folder stuns who is near, and nobody else.
func _folder() -> void:
	var v := arena.fighters[1]
	for far: float in [3.0, 5.7, 8.0]:
		_place(far)
		var before := v.health
		_cast(4)
		var ticks := 0
		for i in 200:
			await get_tree().physics_frame
			ticks += 1 if v.state == Fighter.S.HURT else 0
		_say(absf(ticks / 60.0 - (0.0 if far > 7.0 else 1.5)) < 0.15 and v.health == before, "folder at %.1f m: stunned for %.2f s, %.1f damage" % [far, ticks / 60.0, before - v.health])


## One gives back 15 and takes 5 off the most. Many at once, as many as there is time for.
func _smokes() -> void:
	var me := arena.fighters[0]
	_place(9.0)
	me.mem.smoked = 0
	arena.set_health.rpc(0, 40.0)
	_cast(5)
	await _wait(700)
	_say(absf(me.health - 55.0) < 0.6 and me.def.most(me) == 95.0 and me.mem.smokes.is_empty(), "one cigarette: 40 to %.1f, at most %.0f" % [me.health, me.def.most(me)])
	_say(not me.mem.cloud.emitting, "and no more smoke")
	arena.set_health.rpc(0, 100.0)
	var clouds := []
	for i in 30:
		_cast(5)
		await _wait(25)
		if i in [0, 9, 29]:
			clouds.append(me.mem.cloud.amount_ratio * me.mem.cloud.process_material.scale_max)
	_say(clouds[0] < clouds[1] and clouds[1] < clouds[2], "the smoke of 1, 10 and 30: %s" % [clouds])
	var many: int = me.mem.smokes.size()
	_say(many > 20 and me.def.most(me) == 10.0 and me.health <= 10.0, "thirty: %d in his mouth at once, health %.1f of %.0f" % [many, me.health, me.def.most(me)])
	arena._ko(0, 1, Vector3.UP, "")
	await _wait(5)
	_say(me.def.most(me) == 100.0 or not me.alive(), "knocked out")
	await _wait(300)
	_say(me.alive() and me.def.most(me) == 100.0 and me.health == 100.0 and me.mem.get("smokes", []).is_empty(), "the next life begins with everything back")


## Hidden for so long, hidden until an attack, and still hidden after what may be done meanwhile.
func _cloak(slot: int, buff: String, secs: float) -> void:
	var me := arena.fighters[0]
	_place(9.0)
	_cast(slot)
	var ticks := 0
	for i in 900:
		await get_tree().physics_frame
		ticks += 1 if me.flag("unseen") and me.flag("vanish") else 0
		if ticks > 0 and not me.flag("unseen"):
			break
	_say(absf(ticks / 60.0 - secs) < 0.1, "%s: hidden for %.2f s, recharge %.0f s" % [buff, ticks / 60.0, me.def.pick(me, slot, 0).cooldown])
	for other: int in ([] if slot == 1 else [0, 1, 4]):
		_place(9.0)
		_cast(slot)
		await _wait(40)
		var was := me.has_buff(buff)
		_cast(other)
		if me.buffs.get(buff, {}).get("fields", {}).has("peek"): # Koishi: only shows her for a moment, and only the first blow is the harder one.
			var first: float = me.stat("damage")
			var secs_ := 0.0
			while not me.flag("unseen") and secs_ < 7.0:
				await get_tree().physics_frame
				secs_ += 1.0 / 60.0
			_say(was and secs_ > 0.3 and me.has_buff(buff) and me.flag("vanish") and absf(first - 1.25) < 0.01, "%s: button %d shows her for %.2f s, damage x%.2f, %.1f s left" % [buff, other, secs_, first, me.buffs.get(buff, {"left": 0.0}).left])
			continue
		_say(was and not me.flag("unseen"), "%s: button %d ends it" % [buff, other])
		await _wait(120)
	_place(9.0)
	_cast(slot)
	await _wait(40)
	arena.show_dodge.rpc(0, Vector3.RIGHT)
	await _wait(20)
	_say(me.flag("unseen"), "%s: a dodge doesn't" % buff)
	await _wait(30)


## The watch: no button that attacks does anything, the watch itself ends it.
func _quiet() -> void:
	var me := arena.fighters[0]
	_place(9.0)
	me.ult = 100.0
	_cast(1)
	await _wait(40)
	me.cooldowns.fill(0.0)
	_say(me.has_buff("Cloaked") and not me.can_use(0) and not me.can_use(4) and not me.can_use(3) and me.can_use(1) and me.can_use(2) and me.can_use(5), "hidden: no attack, no folder, no ultimate")
	_cast(1)
	await _wait(20)
	_say(not me.flag("unseen") and me.can_use(0) and me.cooldowns[1] > 11.0, "out of it by hand, the watch needs %.1f s" % me.cooldowns[1])


## Invisible and hurt, or in somebody's way: his outline for a second, and he is still invisible. Not from walking past.
func _outline() -> void:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	for how: String in ["nothing", "hit", "poison", "bump", "walks past", "hit in a disguise", "comes out"]:
		_place(9.0)
		if how == "hit in a disguise":
			_cast(2)
			await _wait(60)
		_cast(1)
		await _wait(30)
		var ticks := 0
		var hidden := true
		match how:
			"hit", "hit in a disguise", "comes out": arena.report_hit(v, me, {"dmg": 5.0, "knock": 0.0}, Vector3.BACK, 0)
			"poison": me.health -= 2.0
			"bump": me.global_position = v.global_position + Vector3(0.3, 0, 0)
			"walks past": me.global_position = v.global_position + Vector3(me.radius() + v.radius() + 0.3, 0, 0)
		for i in 100:
			await get_tree().physics_frame
			if how == "bump" and i == 1:
				me.global_position += Vector3(4, 0, 0)
			if how == "comes out" and i == 20:
				me.unbuff("Cloaked")
			var o: Dictionary = me.mem.get("outline", {})
			ticks += 0 if o.is_empty() else 1
			hidden = hidden and (me.flag("vanish") or how == "comes out") and (o.is_empty() or o.twins.size() > 0 and o.twins.all(func(t: Node) -> bool: return t.layers == 1))
		var want := 0.0 if how in ["nothing", "walks past"] else 0.33 if how == "comes out" else 1.0
		_say(hidden and absf(ticks / 60.0 - want) < 0.07 and me.body.find_children("*", "MeshInstance3D", true, false).all(func(m: MeshInstance3D) -> bool: return m.material_override == null or not m.material_override is ShaderMaterial or m.material_override.shader != load("res://src/fx/shaders/spy_outline.gdshader")), "outline, %s: %.2f s, still invisible %s" % [how, ticks / 60.0, hidden])
		me.unbuff("Cloaked")
		await _wait(100)


func _ult() -> void:
	for how in 3: # Stands there, runs once he steps out, and stabbed out of a disguise.
		_place(9.0)
		var me := arena.fighters[0]
		var v := arena.fighters[1]
		v.health = 200.0
		if how == 2:
			_cast(2)
			await _wait(40)
		var before: float = arena.dealt[0]
		var worst := 0.0
		_cast(3)
		for i in 130:
			await get_tree().physics_frame
			if me.mem.get("out", false) and me.cast and me.cast.t < 1.0:
				worst = maxf(worst, me.global_position.distance_to(v.global_position))
				if how == 1:
					v.global_position += Vector3(0.25, 0, 0)
		var d: float = arena.dealt[0] - before
		var want: float = [80.0, 0.0, 120.0][how]
		_say(absf(d - want) < 0.01 and not me.flag("unseen") and me.cast == null, "ult%s: %.1f, stepped out %.1f m from them" % [["", " on somebody who runs", " out of a disguise"][how], d, worst])
		await _wait(60)
	_place(28.0)
	arena.fighters[0].ult = 100.0
	_say(not arena.fighters[0].can_use(3), "ult: nobody within reach, nothing happens")


## Computer players leave him alone while he looks like somebody else, until he is next to them or stabs one.
func _bots() -> void:
	await _open("spy", "jotaro")
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	_place(12.0)
	_cast(2)
	await _wait(20)
	_say(me.def.fools(me, v) and me.def.poses_as(me) == v, "fools them from afar")
	me.global_position = v.global_position + Vector3(0, 0, 2)
	_say(not me.def.fools(me, v), "not from next to them")
	me.global_position = v.global_position + Vector3(0, 0, 12)
	arena.set_health.rpc(0, 0.0)
	arena._ko(0, 1, Vector3.UP, "")
	await _wait(5)
	_say(me.body == me.get_meta("own") and me.body.visible, "himself again when he is knocked out")


## As everybody: into it, walking about, hidden by the watch, the sapper, and out of it with a stab. Errors show in the log.
func _masks(offset: int, every: int) -> void:
	var all := Game.all_fighters()
	for n in range(offset, all.size(), every):
		var id := all[n]
		await _open("spy", id)
		var me := arena.fighters[0]
		var v := arena.fighters[1]
		_place(8.0)
		_cast(2)
		await _wait(13)
		var own: Body = me.get_meta("own")
		var inside: bool = me.body != own and me.body.visible and not own.visible and me.body.get_script() == v.body.get_script()
		me.velocity = Vector3(0, 0, -5)
		await _wait(25)
		_cast(5)
		await _wait(35)
		inside = inside and me.body != own
		_cast(1)
		await _wait(20)
		var both: bool = me.flag("vanish") and me.body != own
		_cast(1)
		await _wait(15)
		both = both and not me.flag("unseen") and me.body != own
		var before: float = arena.dealt[0]
		_place(8.0)
		me.buff("Disguise", 99.0, {"shy": true, "keeps": [1, 2, 5], "damage": 2.0})
		_cast(0)
		await _wait(3)
		var out: bool = me.body == own and own.visible and own.clip != null
		await _wait(20)
		var first: float = arena.dealt[0] - before
		_cast(0)
		await _wait(20)
		var second: float = arena.dealt[0] - before - first
		_say(inside and both and out and (id in ["kled", "zangief"] or absf(first - second * 2.0) < 0.1 and second > 0.0), "as %s: in %s, hidden with it %s, out %s, then %.1f and %.1f" % [id, inside, both, out, first, second])


## Covered in the Rat Chef's oil or milk while he is disguised, and then he attacks: the shine and the blobs were on a body he no longer has.
func _oily() -> void:
	for how: String in ["oiled up", "drenched"]:
		await _open("spy", "rat_chef" if how == "oiled up" else "yandere_dev")
		_place(1.6, 0.0)
		var me := arena.fighters[0]
		_cast(2, 1)
		await _wait(40)
		me.buff(how, 30.0, {})
		await _wait(5)
		var worn := me.body
		_cast.call_deferred(0) # After everybody's tick, as when the Chef has the seat before him.
		await _wait(40)
		_say(me.body != worn and me.body == me.get_meta("own") and me.get_meta("shine_of", me.body) == me.body, "%s, then out of the disguise: his own body has it" % how)
		await _wait(1100)
		_say(not is_instance_valid(worn), "and the one he wore is gone in the end")


func _film(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 55
	c.make_current()
	var only: String = Game.args.get("only", "")
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	# [name, button, step, how far, which way they look, seconds, pictures a second]
	for t: Array in [["stand", -1, 0, 4.0, PI, 0.3, 4.0], ["poised", -1, 0, 1.6, 0.0, 0.3, 4.0], ["run", -2, 0, 9.0, PI, 0.8, 8.0], ["knife", 0, 0, 1.8, PI, 0.36, 22.0], ["back", 0, 1, 1.8, PI, 0.36, 22.0], ["thrust", 0, 2, 1.9, PI, 0.5, 16.0], ["stab", 0, 0, 1.7, 0.0, 0.6, 14.0], ["gun", 0, 0, 5.0, PI, 0.6, 14.0],
			["watch", 1, 0, 5.0, PI, 0.6, 12.0], ["mask", 2, 0, 4.0, PI, 0.8, 10.0], ["outline", 1, 0, 4.0, PI, 1.7, 12.0], ["folder", 4, 0, 3.4, PI, 1.4, 8.0], ["smoke", 5, 0, 4.0, PI, 0.7, 12.0], ["mouthful", 15, 0, 4.0, PI, 0.6, 5.0], ["ult", 3, 0, 5.0, PI, 1.7, 9.0]]:
		if only != "" and t[0] not in only.split(","):
			continue
		_place(t[3], t[4])
		await _wait(20)
		_place(t[3], t[4])
		if t[1] == 15:
			c.look_at_from_position(me.global_position + Vector3(-1.5, 1.9, -2.2), me.global_position + Vector3(0, 1.7, 0)) # Smoke nobody looks at stands still.
			for i in int(Game.args.get("many", "9")):
				_cast(5)
				await _wait(26)
		elif t[1] >= 0:
			_cast(t[1], t[2])
		c.cull_mask = Body.eyes(-1) if t[0] == "outline" else 0xfffff # What everybody else sees of him.
		var shots := 0
		for i in int(t[5] * 60.0):
			await get_tree().physics_frame
			if t[0] == "outline" and i == 30:
				arena.report_hit(v, me, {"dmg": 5.0, "knock": 0.0}, Vector3.BACK, 0)
			if t[1] == -2:
				me.velocity = Vector3(0, 0, -9)
				me.global_position.z = 8.0
			var mid := (me.global_position + v.global_position) * 0.5 + Vector3.UP * 1.05 if t[3] < 6.0 else me.global_position + Vector3.UP
			c.global_position = mid + (Vector3(-3.4, 0.5, -2.2) if t[3] < 3.0 or t[1] < 0 else Vector3(-5.4, 0.9, 0.6)) * (0.8 if t[3] < 4.1 else 1.0)
			c.look_at(mid)
			if t[1] == 15:
				c.global_position = me.global_position + Vector3(-1.5, 1.9, -2.2)
				c.look_at(me.global_position + Vector3(0, 1.7, 0))
			if i >= shots * 60.0 / float(t[6]):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [folder, t[0], shots])
				shots += 1
