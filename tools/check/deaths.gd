extends Node
## How everybody dies when a blow kills them where they stand (src/fighter/death_acts.gd), as strips, in a real arena:
##   godot --path . --fixed-fps 60 res://tools/check/deaths.tscn -- --windowed --shy --nosteam --out=folder [--only=miku,pink] [--count=12] [--from= --to=] [--yaw=35] [--far=1.0]
##   Without --out only the rules: the body is upright and whole again in the next life, with everything it carries, and nothing stays behind.

var arena: Arena
var cam := Camera3D.new()
var bad := 0


func _ready() -> void:
	add_child(cam)
	cam.fov = 40.0
	cam.cull_mask = Body.eyes()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var all: Array = []
	for id: String in Game.all_fighters():
		all += ["frank", "pink", "salamander"] if id == "frank" else [id]
	for who: String in all:
		if not Game.args.has("only") or who in str(Game.args.only).split(","):
			await _die(who)
	print("%d wrong" % bad)
	get_tree().quit(mini(bad, 1))


func _wrong(what: String) -> void:
	bad += 1
	print("BAD  ", what)


func on_hit(_h: Dictionary) -> void:
	pass


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shown(b: Body) -> Array:
	return b.find_children("*", "GeometryInstance3D", true, false).filter(func(n: GeometryInstance3D) -> bool: return n.is_visible_in_tree()).map(func(n: Node) -> String: return str(n.name) if not str(n.name).begins_with("@") else str(n.get_parent().name).left(8))


## Everything on the skeleton but empty places to hang something on.
func _hung(b: Body) -> int:
	return b.poser.sk.get_children().filter(func(n: Node) -> bool: return not n is BoneAttachment3D).size() if b.poser else 0


## How large every bone is: a head that came off has to be back.
func _sizes(b: Body) -> Array:
	return range(b.poser.sk.get_bone_count()).map(func(i: int) -> Vector3: return b.poser.sk.get_bone_pose_scale(i).snappedf(0.01)) if b.poser else []


func _die(who: String) -> void:
	if arena:
		arena.free()
	var id := "frank" if who in ["pink", "salamander"] else who
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, id)]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var v := arena.fighters[1]
	arena.fighters[0].spawn(Vector3(0, 0, -14), PI)
	v.spawn(Vector3(0, 0.05, 0), 0.0)
	if who != id:
		v.def.call("_become", v, ["frank", "pink", "salamander"].find(who)) if v.def.has_method("_become") else _wrong("no way to turn into " + who)
	if id == "kled": # Mounted he refuses to die; she runs off instead.
		v.mem.foot = true
		v.buff("foot", 9999.0, {"size": 0.62, "speed": 0.95})
	if id == "vergil": # Standing still he would parry it.
		v.buff("off", 99.0, {"helpless": true})
	v.safe = 0.0
	await _ticks(45)
	var before := _shown(v.body)
	var kids := _hung(v.body)
	var sizes := _sizes(v.body)
	var tall := v.def.height
	var yaw := deg_to_rad(float(Game.args.get("yaw", 35.0)))
	var far := float(Game.args.get("far", 1.0)) * tall * 2.5
	cam.position = v.global_position + Vector3(sin(yaw), float(Game.args.get("high", 0.42)), -cos(yaw)) * far
	cam.look_at(v.global_position + Vector3.UP * tall * 0.42)
	cam.current = true
	v.health = 1.0
	arena.report_hit(arena.fighters[0], v, {"dmg": 50.0, "knock": 20.0, "drops": true, "melee": false}, Vector3.BACK)
	if v.state != Fighter.S.DEAD or v._death == null:
		_wrong("%s has no death of their own (alive %s)" % [who, v.alive()])
		return
	var n := int(Game.args.get("count", 12))
	var sheet := Image.create(224 * n, 224, false, Image.FORMAT_RGB8)
	var from := float(Game.args.get("from", 0.0))
	var to := float(Game.args.get("to", 2.1))
	var k := 0
	var went := -1.0
	for i in 140:
		await get_tree().physics_frame
		if v.global_position.y < -0.3 or Vector2(v.global_position.x, v.global_position.z).length() > 0.3:
			_wrong(who + " doesn't stay where they died")
			break
		if went < 0.0 and not v.visible:
			went = (i + 1) / 60.0
		if Game.args.has("out") and k < n and i / 60.0 >= lerpf(from, to, float(k) / maxi(n - 1, 1)):
			await RenderingServer.frame_post_draw
			var p := get_viewport().get_texture().get_image()
			p.convert(Image.FORMAT_RGB8)
			var s := p.get_height()
			p = p.get_region(Rect2i((p.get_width() - s) / 2, 0, s, s))
			p.resize(224, 224, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(p, Rect2i(0, 0, 224, 224), Vector2i(224 * k, 0))
			k += 1
	if Game.args.has("out"):
		sheet.save_png("%s/%s%s.png" % [Game.args.out, who, Game.args.get("name", "")])
	if absf(went - 2.15) > 0.06:
		_wrong("%s is gone after %.2f s" % [who, went])
	arena._back.erase(1)
	arena.respawn.rpc(1, Vector3.ZERO, 0.0)
	v.global_position = Vector3(0, 0.05, 0)
	if who != id:
		v.def.call("_become", v, ["frank", "pink", "salamander"].find(who))
	await _ticks(60)
	if v._death or v.empty_handed or not v.visible or v.body._ghost > 0.0 or not v.body.turner.visible:
		_wrong("%s is not back" % who)
	if v.body.turner.basis.get_rotation_quaternion().get_angle() > 0.1 and id != "suika" or v.body.turner.position.length() > 0.1:
		_wrong("%s is not upright: %s" % [who, v.body.turner.transform])
	var after := _shown(v.body)
	if before != after and id != "kled": # He comes back with her.
		_wrong("%s looks different: %s" % [who, before.filter(func(x: String) -> bool: return x not in after) + ["|"] + after.filter(func(x: String) -> bool: return x not in before) + ["%d %d" % [before.size(), after.size()]]])
	if _sizes(v.body) != sizes:
		_wrong("%s has bones of another size" % who)
	if _hung(v.body) != kids:
		_wrong("%s keeps %d things on the skeleton" % [who, _hung(v.body) - kids])
	print("done ", who)
