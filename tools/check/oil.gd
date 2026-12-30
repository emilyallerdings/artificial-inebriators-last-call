extends Node3D
## Rat Chef's oil and fire: how far and fast the blob goes, how big the splat is, whom the Flambé reaches, and how fire gets about.
##   godot --headless --path . --fixed-fps 60 res://tools/check/oil.tscn -- --nosteam
##   godot --path . res://tools/check/oil.tscn -- --windowed --shy --nosteam --out=folder     and pictures of it

const Oil := preload("res://src/roster/parts/oil.gd")
const Lane := preload("res://src/roster/parts/rat_lane.gd")

var arena: Arena
var me: Fighter
var a: Fighter
var home := Vector3.ZERO
var way := Vector3.FORWARD
var bad := 0
var good := 0
var cam: Camera3D
var _casts := 0


func say(what: String, ok: bool, more: Variant = "") -> void:
	good += int(ok)
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func place(at: Vector3) -> void:
	arena.call_off(me)
	for f in arena.fighters:
		f.stop_cast()
		f.state = Fighter.S.FREE
		f.velocity = Vector3.ZERO
		f.stun = 0.0
		f.safe = 0.0
		f.health = f.def.max_health()
		f.buffs.clear()
		f.cooldowns.fill(0.0)
	me.global_position = home
	me.intent.yaw = atan2(-way.x, -way.z)
	me.facing = me.intent.yaw
	a.global_position = at
	await ticks(20)


func use(slot: int, target := -1) -> void:
	me.intent.pitch = 0.0
	if target >= 0: # The reticle is on them, not over their heads.
		var to: Vector3 = arena.by_seat(target).center() - arena.sight(me)[0]
		me.intent.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	arena.cast_move.rpc(0, slot, 0, me.global_position, me.intent.yaw, me.intent.pitch, target, 5)


## A throw that is just these patches: [metres ahead, radius].
func pools(list: Array) -> Node3D:
	_casts += 1
	var c := Cast.new()
	c.f = me
	c.arena = arena
	c.move = me.def.gadget
	c.id = 900000 + _casts * 100
	var o: Node3D = Oil.spill(c)
	o.waiting = false
	for k: Array in list:
		o.puddle(home + way * k[0], Vector3.UP, k[1])
	return o


func lit(o: Node3D) -> int:
	return o.patches.filter(func(e: Dictionary) -> bool: return o.age >= e.lit).size()


func shot(what: String, from: Vector3, to: Vector3) -> void:
	if not Game.args.has("out"):
		return
	cam.look_at_from_position(from, to)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.args.out, what])


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "rat_chef"), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	cam = Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.make_current()
	arena.phase = Arena.Phase.FIGHT
	await ticks(60)
	me = arena.fighters[0]
	a = arena.fighters[1]
	home = me.global_position
	way = (-home * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)

	# The blob, as far as it goes.
	await place(home + way * 24.0)
	use(5, 1)
	var o: Node3D = null
	var n := 0
	var left := 0
	while n < 240 and (o == null or o.waiting):
		await ticks(1)
		n += 1
		if o == null and not Oil.of(me).is_empty():
			o = Oil.of(me)[0]
			left = n
		if n == left + 30:
			await shot("blob", home + way * 8.0 + side * 13.0 + Vector3.UP * 4.0, home + way * 11.0 + Vector3.UP)
	print("     flew %.2f s" % ((n - left) / 60.0))
	await ticks(70)
	var most := 0.0
	var far := 0.0
	for e in o.patches:
		most = maxf(most, e.r)
		far = maxf(far, (e.at - home).dot(way))
	say("oil lies all the way", o.patches.size() <= Oil.MOST, "%d patches, the biggest %.1f m, up to %.1f m away" % [o.patches.size(), most, far])
	say("whoever it hits is oiled up", a.has_buff("oiled up"))
	await shot("splat", home + way * 14.0 + side * 9.0 + Vector3.UP * 7.0, home + way * 21.0)
	arena.tell.rpc(0, "fire", home + way * 6.0, Vector3.ZERO)
	await ticks(110)
	say("all of it burns", lit(o) == o.patches.size(), "%d of %d" % [lit(o), o.patches.size()])
	await shot("fire", home + way * 14.0 + side * 9.0 + Vector3.UP * 7.0, home + way * 21.0)

	# Whom the Flambé reaches.
	for k: Array in [[6.8, 0.0, true], [9.0, 0.0, false], [4.0, 14.0, true], [4.0, 24.0, false]]:
		await place(home + way.rotated(Vector3.UP, deg_to_rad(k[1])) * k[0])
		use(1)
		await ticks(40)
		if k[0] == 6.8:
			await shot("flambe", home + way * 3.5 + side * 7.0 + Vector3.UP * 2.0, home + way * 3.5 + Vector3.UP)
		await ticks(50)
		say("Flambé at %.1f m, %d degrees off: %s" % [k[0], k[1], "hits" if k[2] else "misses"], (a.health < a.def.max_health()) == k[2], a.def.max_health() - a.health)

	# It lights everything he has lying about, also what it doesn't reach.
	await place(home - way * 6.0)
	var near := pools([[5.0, 1.0]])
	var away := pools([[20.0, 1.0]])
	await ticks(30)
	use(1)
	await ticks(100)
	say("Flambé lights all his oil", lit(near) == 1 and lit(away) == 1)

	# Wrapped up: stuck for as long as the tortilla is round them, and not a moment longer.
	await place(home + way * 5.0)
	a.intent.yaw = me.intent.yaw + PI
	use(4, 1)
	n = 0
	while n < 90 and not a.flag("root"):
		await ticks(1)
		n += 1
	say("tortilla: roots", a.flag("root") and is_instance_valid(a.get_meta("wrap")), "%.0f damage" % (a.def.max_health() - a.health))
	await ticks(30)
	var stood := a.global_position
	for i in 80:
		a.intent.move = side
		a.intent.set_buttons(Intent.JUMP if i % 10 < 5 else Intent.DODGE)
		await ticks(1)
	say("tortilla: no walking, jumping or dodging", a.global_position.distance_to(stood) < 0.1 and a.flag("root"), a.global_position.distance_to(stood))
	await shot("wrapped", a.global_position + side * 4.0 + Vector3.UP * 2.0, a.global_position + Vector3.UP)
	a.intent.set_buttons(0)
	await ticks(70)
	say("tortilla: off again, and they walk", not a.flag("root") and not is_instance_valid(a.get_meta("wrap")) and a.global_position.distance_to(stood) > 1.0, a.global_position.distance_to(stood))
	a.intent.move = Vector3.ZERO

	# The giant rat's lane: aiming and afterwards, for his eyes only.
	await place(home + way * 8.0)
	me.bot = null
	use(3, 1)
	await ticks(8)
	for when: String in ["aiming", "sent"]:
		var lanes := arena.fx.get_children().filter(func(q: Node) -> bool: return q is Lane)
		var mine := 0
		var others := 0
		for l: Node3D in lanes:
			mine += int((l.get_child(0) as VisualInstance3D).layers & Body.eyes(0) != 0)
			others += int((l.get_child(0) as VisualInstance3D).layers & (Body.eyes(1) | Body.eyes(-1)) != 0)
		say("the rat's arrows, %s: he sees them, nobody else does" % when, mine > 0 and others == 0, [lanes.size(), mine, others])
		for who: int in [0, 1]:
			cam.cull_mask = Body.eyes(who)
			await shot("rat_%s_%s" % [when, ["his", "theirs"][who]], home - way * 6.0 + Vector3.UP * 7.0, home + way * 8.0)
		cam.cull_mask = 0xFFFFF
		await ticks(24)
	await ticks(200)

	# From one patch to the next, over a gap, but not over a wide one.
	await place(home - way * 6.0)
	var first := pools([[4.0, 1.0]])
	await ticks(30)
	first.ignite(home + way * 4.0)
	var second := pools([[7.0, 1.0], [10.0, 1.0], [14.5, 1.0]]) # Gaps of 1, 1 and 2.5 metres.
	await ticks(90)
	say("fire jumps to oil nearby, and on from there", second.age >= second.patches[0].lit and second.age >= second.patches[1].lit)
	say("but not to oil further off", second.patches[2].lit == INF)

	# Carried by somebody oily: into other oil.
	for oily: bool in [true, false]:
		await place(home - way * 6.0)
		first = pools([[4.0, 1.0]])
		second = pools([[12.0, 1.0]])
		await ticks(30)
		first.ignite(home + way * 4.0)
		if oily:
			Oil.oil_up(arena, a)
		a.global_position = home + way * 4.0 + Vector3.UP * 0.05
		await ticks(12)
		a.unbuff("oiled up") if not oily else null
		say("oily: burns" if oily else "dry: doesn't carry it", a.has_buff("alight") == oily)
		a.velocity = Vector3.ZERO
		a.global_position = home + way * 8.0
		await ticks(40)
		var hp := a.health
		if oily:
			await shot("alight", a.global_position + side * 5.0 + Vector3.UP * 2.0, a.global_position + Vector3.UP)
		say("the other oil is still unlit", lit(second) == 0)
		a.global_position = home + way * 12.0
		await ticks(20)
		say("lights the other oil" if oily else "doesn't light the other oil", (lit(second) == 1) == oily, "%.1f damage in it" % (hp - a.health))
	# Oily and hit by the Flambé.
	await place(home + way * 5.0)
	Oil.oil_up(arena, a)
	pools([[-15.0, 0.5]])
	use(1)
	await ticks(40)
	say("oily and hit by the Flambé: burns", a.has_buff("alight"))
	await ticks(60 * 5)
	say("and it goes out", not a.has_buff("alight"))
	print("OIL %d right, %d wrong" % [good, bad])
	get_tree().quit(bad)
