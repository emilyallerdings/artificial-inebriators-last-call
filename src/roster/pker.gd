extends "res://src/roster/parts/guest.gd"
## Old School RuneScape's Wilderness: whip, crossbow, Ice Barrage, Vengeance, granite maul, and the godsword to finish.

const TwoHander := preload("res://src/roster/parts/two_hander.gd")
const Whip := preload("res://src/roster/parts/whip.gd")
const PkSkull := preload("res://src/roster/parts/pk_skull.gd")

## Off the shoulder, down behind him, low past his side and up through whoever stands there, back onto the shoulder; twice.
const MAUL_PATH := [[0.0, 125, Vector3(-0.2, 1.14, 0.32), -6], [0.07, 180, Vector3(-0.32, 1.02, 0.04), 10], [0.12, 232, Vector3(-0.32, 1.02, 0.24), 22], [0.16, 295, Vector3(-0.26, 1.02, 0.3), 24],
	[0.2, 354, Vector3(-0.08, 1.1, 0.24), 14], [0.25, 392, Vector3(-0.06, 1.18, 0.26), 6], [0.31, 485, Vector3(-0.2, 1.14, 0.32), -6], [0.35, 540, Vector3(-0.32, 1.02, 0.04), 10], [0.39, 592, Vector3(-0.32, 1.02, 0.24), 22],
	[0.43, 655, Vector3(-0.26, 1.02, 0.3), 24], [0.47, 714, Vector3(-0.08, 1.1, 0.26), 14], [0.55, 745, Vector3(-0.06, 1.2, 0.3), 6], [0.64, 845, Vector3(-0.2, 1.14, 0.32), -6], [0.78, 845, Vector3(-0.2, 1.14, 0.32), -6]]


func setup() -> void:
	guest("OSRS PK'ER", "Level 126. Bring nothing you'd miss.", "Trickster", Weight.MEDIUM, Color("c8a24a"), 1.8, 0.42)
	stance = {"arm_r": Vector3(8, 16, 0), "fore_r": Vector3(26, 0, 0)} # The whip hand hangs low.
	attack = [_abyssal_whip()]
	special = _no_whip(Arts.wield(_crossbow(), "bow"))
	power = Arts.hear(Arts.fall("Ice Barrage", "Ancient Magicks: freezes whoever it lands on to the floor.", "ICE", 8.0, {"made": Props.ice, "color": Color("8fdcff"), "radius": 2.8, "lead": 0.55, "far": 15.0, "noise": "sfx/pker/ice", "after": _freeze}, {"dmg": 9.0, "knock": 1.0, "stun": 0.3, "word": "FROZEN", "buff": ["ice", 1.5, {"root": true, "color": Color("8fdcff")}]}), "freeze", 0.1)
	power.anim = _cast_ice()
	power.time(0.95, 0.6)
	power.at(0.0, func(c: Cast) -> void:
		if not c.f.mem.get("mystic", false):
			c.sound("equip")
		c.f.mem.mystic = true
		_gear(c.f, true)).every(0.36, 0.07, 6, func(c: Cast, _i: int) -> void:
		var top := (c.f.get_meta("staff") as Node3D).get_node("Wheel") as Node3D
		c.fx().burst(top.global_position, {"count": 5, "speed": 2.2, "color": Color("8fdcff"), "size": 0.1, "life": 0.35, "gravity": -1.0}))
	trick = Arts.shout(Arts.hear(_vengeance(), "prayer"), "TASTE VENGEANCE!", 0.74, 1.0)
	trick.at(0.02, _skull)
	gadget = Arts.wield(_maul(), "maul")
	ult = Arts.shout(Arts.wield(Arts.ult(_ags()), "ags"), "ARMADYL GODSWORD SPEC", 0.0, 0.85)
	_no_whip(gadget)
	_no_whip(ult)
	for m: Move in [attack[0], trick, special, gadget, ult]:
		_own_gear(m, m == attack[0] or m == trick)
	for m: Move in attack + [special, power]: # Whoever these kill falls down on the spot.
		m.drops = true


## Ancient Magicks as the game animates it: a deep bow over the staff, then up and back with it thrown at the sky.
func _cast_ice() -> Clip:
	var bow := {"hips": [6, 0], "spine": [34, 0], "chest": [30, 8], "head": [14, 0], "arm_r": [72, 4], "fore_r": 62, "hand_r": [0, 0, 20], "arm_l": [84, -4], "fore_l": 84, "fist_l": 0.2,
		"leg_l": [26, 6], "shin_l": 22, "leg_r": [-14, 8], "shin_r": 14, "foot_r": 10}
	var sky := {"hips": [-4, 0], "spine": [-10, 6], "chest": [-14, 14], "head": [-16, -10], "arm_r": [150, 0], "fore_r": 4, "hand_r": [0, 0, 62], "arm_l": [58, 4], "fore_l": 104, "fist_l": 0.2,
		"leg_l": [16, 6], "shin_l": 10, "leg_r": [-18, 8], "shin_r": 10, "foot_r": 14}
	return Clip.make(0.95, [[0.0, {}], [0.1, bow], [0.29, bow, "line"], [0.38, sky, "in"], [0.74, sky, "line"], [0.84, {"spine": [-2, 4], "chest": [-2, 6], "arm_r": [78, 6], "fore_r": 10, "hand_r": [0, 0, 30], "arm_l": [20, 14], "fore_l": 50}, "line"], [0.95, {}]], {"aims": false})


## Diamonds rain on the place, and whoever the spell caught stands in a block of ice that clouds over until it breaks.
static func _freeze(c: Cast, at: Vector3) -> void:
	c.thing({"at": at, "look": Props.ice(), "life": 1.7, "tick": func(th: Thing, dt: float) -> void:
		var held: Dictionary = th.mem.get_or_add("held", {})
		for v: Fighter in c.arena.fighters:
			if v.has_buff("ice") and not held.has(v) and th.age < 0.5 and v.global_position.distance_to(at) < 5.0:
				var block := Props.ice_block()
				th.add_child(block)
				held[v] = block
		for v: Variant in held.keys():
			var block: MeshInstance3D = held[v]
			if not is_instance_valid(v) or not v.alive() or not v.has_buff("ice"):
				c.arena.fx.burst(block.global_position + Vector3.UP, {"count": 22, "speed": 5.0, "color": Color("dcebf2"), "size": 0.16, "life": 0.45, "gravity": 9.0})
				block.queue_free()
				held.erase(v)
				continue
			var size: float = v.size()
			var wide: float = maxf(v.radius() * 2.7, 1.1)
			block.global_transform = Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3(wide, v.def.height * size * 1.18, wide)), v.global_position - Vector3.UP * 0.02)
			(block.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.2, 0.62, smoothstep(0.0, 1.1, th.age))
		th.look.visible = th.age < 0.45 or not held.is_empty()
		for p: Node3D in th.look.get_children():
			p.position.y = fposmod(p.position.y - dt * 2.6, 2.7)})

## Short, but an attack that gets to him while it is up comes back to whoever sent it, with everything it goes on to do: see Arena._avenge.
## In the end a small burst makes room.
static func _vengeance() -> Move:
	return Arts._move("Vengeance", "Whatever hits or grabs you now does the same damage to its owner, right to the end of that attack.", "VENG", 8.0, 1.0, 3.0, Arts._GUARD, {"walk": 0.1, "tough": true}) \
		.at(0.02, func(c: Cast) -> void:
			c.f.buff("guard", 1.0, {"taken": 0.25, "tough": true, "vengeance": true, "color": c.f.def.color})
			c.data.hp = c.f.health
			c.sound("metal_hit", -6.0, 0.7)) \
		.at(0.74, func(c: Cast) -> void:
			_make_room(c, false)
			c.fx().explosion(c.f.center(), 1.8, c.f.def.color)
			c.f.body.squash(0.3)
			c.sound("explosion", -5.0, 1.2)) \
		.at(0.98, func(c: Cast) -> void: _make_room(c, true))


## The burst comes before the spell is over: whoever is about to hit him isn't pushed out of it, or their blow would come too late to be caught.
## They get it at the end instead (all).
static func _make_room(c: Cast, all: bool) -> void:
	if not c.mine():
		return
	var hurt := c.f.health < float(c.data.hp) - 0.1
	for v in c.arena.enemies(c.f):
		if v.center().distance_to(c.f.center()) - v.radius() > 3.2 or c.arena.wall_between(c.f.center() + Vector3.UP * 0.3, v.center()):
			continue
		if v.cast and not hurt and not all:
			continue
		c.hit(v, {"dmg": 9.0, "knock": 16.0, "dir": v.center() - c.f.center()})
	if not all:
		c.arena.whack(c.f, c.f.center(), 3.2, {"dmg": 9.0})


const BLOOD := Color("e0302a")


## A hit comes back: red at his skull, and on whoever sent it. An attack that hits many times shows it now and then.
static func _bite(f: Fighter, victim: Fighter) -> void:
	var fx := f.arena.fx
	if f.arena.clock - float(f.get_meta("bit", -9.0)) < 0.25:
		return
	f.set_meta("bit", f.arena.clock)
	var from := f.top() + Vector3.UP * 0.4
	fx.burst(from, {"count": 10, "speed": 3.0, "color": BLOOD, "size": 0.12, "life": 0.4, "gravity": 0.0})
	fx.burst(victim.center(), {"count": 22, "speed": 6.0, "color": BLOOD, "size": 0.14, "life": 0.5, "gravity": 4.0})
	fx.ring(victim.center(), 1.4, BLOOD, 0.3)
	Sfx.at("explosion", victim.center(), -8.0, 1.5)


## The spell's skull: fades in over his head with its jaw hanging, rises and turns bright, bites and looks down as the hits come
## back out, then sinks into his head and is gone.
static func _skull(c: Cast) -> void:
	var f := c.f
	c.thing({"at": f.global_position, "look": Props.vengeance_skull(), "life": 1.6, "tick": func(th: Thing, _dt: float) -> void:
		if not is_instance_valid(f) or not f.alive():
			th.visible = false
			return
		var t := th.age
		var s := f.size() * f.def.height / 1.8
		var sink := smoothstep(1.05, 1.55, t)
		th.global_position = f.global_position + Vector3.UP * (2.08 + 0.22 * smoothstep(0.1, 0.75, t) - 0.75 * sink) * s
		th.rotation = Vector3(deg_to_rad(8.0 - 26.0 * smoothstep(0.45, 0.8, t) - 14.0 * sink), f.facing, 0)
		th.look.scale = Vector3.ONE * 0.85 * s
		f.mem.lift = maxf(th.global_position.y - f.global_position.y + 1.0 * s - f.def.height * f.size() - 0.35, 0.0) * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.3, 1.55, t))
		(th.look.get_node("Jaw") as Node3D).rotation.x = deg_to_rad(-26.0 * smoothstep(0.0, 0.25, t) + 26.0 * smoothstep(0.6, 0.72, t) - 16.0 * sink)
		var seen := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(1.2, 1.55, t))
		for m: StandardMaterial3D in th.look.get_meta("mats"):
			m.albedo_color.a = seen
		var red := th.look.get_meta("mats")[0] as StandardMaterial3D
		red.albedo_color = Color(Color("431412").lerp(Color("b02c2a"), smoothstep(0.15, 0.5, t)), seen)
		red.emission_energy_multiplier = 0.08 * seen})



## The maul's special: the same swing twice with no wait, and the pale green crescent behind it. Slow to reach anybody with, so it is worth it:
## the first stops them where they are, the second sends them off.
func _maul() -> Move:
	var back := {"hips": [0, -14], "spine": [2, -14], "chest": [2, -26], "head": [-2, 44], "leg_l": [22, 8], "shin_l": 18, "leg_r": [-20, 10], "shin_r": 16, "foot_r": 12, "fist_l": 1.0, "fist_r": 1.0}
	var front := {"hips": [0, 8], "spine": [4, 8], "chest": [6, 14], "head": [-8, -24], "leg_l": [28, 8], "shin_l": 26, "leg_r": [-24, 10], "shin_r": 8, "foot_r": 22, "fist_l": 1.0, "fist_r": 1.0}
	var rest := {"chest": [-2, -8], "head": [0, 8], "leg_l": [18, 8], "shin_l": 14, "leg_r": [-16, 10], "shin_r": 12, "foot_r": 10, "fist_l": 1.0, "fist_r": 1.0}
	var m := Move.new("Granite Maul", "Two smashes with a lump of granite. The first stops them dead, the second sends them flying.").time(0.78, 0.6) \
		.with({"cooldown": 6.5, "reach": 2.8, "lunge": 3.4, "walk": 0.3, "tough": true, "icon": "MAUL",
			"anim": Clip.make(0.78, [[0.0, {}], [0.09, back], [0.2, front, "in"], [0.27, front, "line"], [0.36, back], [0.47, front, "in"], [0.56, front, "line"], [0.66, rest], [0.78, {}]], {"aims": false})})
	for i in 2:
		m.at([0.2, 0.47][i], func(c: Cast) -> void:
			c.melee({"dmg": [7.0, 14.0][i], "knock": [4.0, 27.0][i], "stun": [0.5, 0.4][i], "lift": 0.45, "reach": 2.8, "arc": 120.0, "key": "p%d" % i, "more": i == 0, "sound": "punch_heavy"})
			c.f.body.squash(-0.15)
			c.sound("maul", [0.0, 4.0][i], [1.0, 0.85][i])
			var at := c.f.global_position + c.flat() * 1.7 * c.f.size()
			c.fx().dust(at, [8, 18][i], c.flat())
			for w: Variant in c.arena.views:
				w.shake_at(at, [0.25, 0.6][i])
			_crescent(c))
	return m


## Flat and faceted like the game's: a grey point low at his right side, growing into a broad green end out in front.
static func _crescent(c: Cast) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 6:
		var x := i / 5.0
		var a := deg_to_rad(lerpf(-108.0, 16.0, x))
		var out := Vector3(0, sin(a), -cos(a)).rotated(Vector3.FORWARD, deg_to_rad(-34.0)) # The low end leans out to his right.
		st.set_color(Color("8a918d").lerp(Color("7fe0a0"), smoothstep(0.1, 0.6, x)) * Color(1, 1, 1, lerpf(0.35, 0.9, x)))
		st.add_vertex(out * 1.5)
		st.add_vertex(out * (1.47 - 0.55 * x))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var m := Kit.shape(st.commit(), mat)
	c.f.add_child(m)
	m.position.y = 1.12 * c.f.size()
	m.rotation.y = c.f.intent.yaw
	m.scale = Vector3.ONE * c.f.size()
	var tw := m.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22).set_delay(0.06)
	tw.tween_callback(m.queue_free)


## The abyssal whip as the game animates it, one crack and then a wait: up behind his head with the other arm out in front, over the top, and
## down with his whole back behind it. The cord itself is in whip.gd; "crack" tells it when to be straight.
func _abyssal_whip() -> Move:
	var up := {"hips": [0, -8], "spine": [-6, -8], "chest": [-8, -22], "head": [0, 34], "arm_r": [168, 34], "fore_r": 74, "hand_r": [0, 0, 20], "arm_l": [92, 0], "fore_l": 4, "fist_l": 0.7,
		"leg_l": [18, 8], "shin_l": 12, "leg_r": [-18, 10], "shin_r": 14, "foot_r": 10}
	var over := {"spine": [2, 0], "chest": [2, 0], "head": [-4, 4], "arm_r": [104, 6], "fore_r": 56, "hand_r": [0, 0, 30], "arm_l": [40, 10], "fore_l": 30, "leg_l": [20, 8], "shin_l": 14, "leg_r": [-20, 10], "shin_r": 12, "foot_r": 14}
	var down := {"hips": [4, 8], "spine": [18, 8], "chest": [20, 18], "head": [-30, -24], "arm_r": [102, -4], "fore_r": 4, "hand_r": [0, 0, 72], "arm_l": [-14, 18], "fore_l": 24, "leg_l": [30, 8], "shin_l": 26, "leg_r": [-22, 10], "shin_r": 8, "foot_r": 22}
	const HIT := 0.22
	var clip := Clip.make(0.64, [[0.0, {}], [HIT * 0.42, up], [HIT * 0.72, over, "in"], [HIT, down, "line"], [HIT + 0.18, down, "line"], [0.64, {}]], {"aims": false})
	var m := Move.new("Abyssal Whip", "One hard crack of the abyssal whip, longer than any sword.").time(0.64, 0.46) \
		.with({"cooldown": 1.0, "reach": 3.5, "lunge": 3.2, "icon": "WHIP", "walk": 0.25, "anim": clip}) \
		.at(HIT * 0.5, func(c: Cast) -> void: c.sound("whip", 0.0, 0.92)) \
		.at(HIT, func(c: Cast) -> void:
			c.melee({"dmg": 13.0, "knock": 12.0, "lift": 0.45, "reach": 3.7, "sound": "sfx/pker/whip_crack"})
			c.f.body.squash(0.16))
	m.set_meta("crack", HIT)
	m.set_meta("lean", 6.0)
	return m



## The special attack as the game animates it: sword down and back, a crouch, then one cut from the floor up over the head,
## spinning off the ground with two white ribbons behind the blade, and a low landing.
func _ags() -> Move:
	var low := {"hips_at": Vector3(0, -0.3, 0), "hips": [10, -20], "spine": [26, -8], "chest": [10, -26], "head": [-30, 48], "arm_r": [-58, 24], "fore_r": 6, "hand_r": [0, 0, 34],
		"arm_l": [46, 24], "fore_l": 70, "leg_l": [66, 12], "shin_l": 74, "foot_l": -6, "leg_r": [4, 14], "shin_r": 62, "foot_r": 24}
	var deep := low.duplicate()
	deep.merge({"hips_at": Vector3(0, -0.36, 0), "arm_r": [-64, 26], "hand_r": [0, 0, 28]}, true)
	var up := {"hips_at": Vector3.ZERO, "hips": 0, "spine": [-10, 4], "chest": [-12, 14], "head": [-14, 0], "arm_r": [184, 6], "fore_r": 0, "hand_r": [0, 0, 80],
		"arm_l": [-24, 56], "fore_l": 20, "leg_l": [6, 6], "shin_l": 14, "foot_l": 34, "leg_r": [74, 8], "shin_r": 96, "foot_r": 30}
	var land := {"hips_at": Vector3(0, -0.4, 0), "hips": 14, "spine": [28, 0], "chest": [12, -8], "head": [-34, 8], "arm_r": [38, 14], "fore_r": 34, "hand_r": [0, 0, 34],
		"arm_l": [60, 2], "fore_l": 40, "leg_l": [84, 14], "shin_l": 96, "foot_l": -8, "leg_r": [14, 16], "shin_r": 88, "foot_r": 30}
	var clip := Clip.make(1.7, [[0.0, {}], [0.12, {"spine": 14, "chest": [8, -14], "arm_r": [46, 6], "fore_r": 24, "hand_r": [0, 0, 40], "arm_l": [50, 0], "fore_l": 50}], [0.3, low], [0.5, deep, "line"],
		[0.6, {"spine": [4, 0], "chest": [2, 16], "head": [-8, -8], "arm_r": [70, 4], "fore_r": 0, "hand_r": [0, 0, 80], "arm_l": [-10, 50], "fore_l": 20, "leg_l": [10, 6], "shin_l": 16, "leg_r": [40, 8], "shin_r": 60}, "in"],
		[0.7, up, "line"], [1.12, up, "line"], [1.26, land], [1.45, land, "line"], [1.7, {}]], {"aims": false})
	return Move.new("Armadyl Godsword Spec", "The Armadyl godsword's special attack: one cut, from the floor to the sky. One swing, one stack.") \
		.time(1.7, 1.45).with({"reach": 3.0, "lunge": 3.6, "walk": 0.12, "tough": true, "turn": false, "icon": "AGS", "anim": clip}) \
		.during(0.0, 0.5, func(c: Cast, dt: float) -> void: c.f.facing = lerp_angle(c.f.facing, c.f.intent.yaw, 1.0 - exp(-dt * 22.0))) \
		.during(0.62, 1.12, func(c: Cast, dt: float) -> void: c.f.facing += TAU * dt / 0.5) \
		.at(0.25, func(c: Cast) -> void: c.sound("ags_spec", 4.0)) \
		.at(0.54, _ribbons) \
		.at(0.6, func(c: Cast) -> void:
			c.melee({"dmg": 44.0, "knock": 27.0, "lift": 0.75, "reach": 4.2, "arc": 150.0, "height": 3.4, "word": "73"})
			c.hop(9.0)
			c.fx().dust(c.f.global_position, 14)
			c.f.body.squash(0.2)) \
		.at(1.24, func(c: Cast) -> void: c.fx().dust(c.f.global_position, 10))


const RIBBON := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float head = 0.0;
uniform float tail = 0.0;
void fragment() {
	ALBEDO = vec3(0.93, 0.92, 0.95);
	ALPHA = step(UV.x, head) * smoothstep(tail - 0.25, tail, UV.x) * 0.92;
}"


## Two flat bands along the cut: behind his heels, under and up in front, over the head, then winding on into the sky.
static func _ribbons(c: Cast) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 26
	for band: float in [1.95, 2.35]:
		var pts := []
		for i in steps + 1:
			var x := float(i) / steps
			var at: Vector3
			var wide: Vector3
			if x < 0.66: # Slanted, so it is as clear from behind him as from the side.
				var a := lerpf(-2.0, 1.75, x / 0.66)
				at = Vector3(sin(a) * 0.4, sin(a), -cos(a)) * band
				at.y = maxf(at.y * 1.08, -1.0 + (band - 1.95) * 0.2)
				wide = at.normalized() * 0.1 + Vector3(0.1, 0, 0)
			else:
				var k := (x - 0.66) / 0.34
				var a := 1.45 + k * 5.2
				at = Vector3(sin(a) * 0.4 * (1.0 - k) + (0.9 - band * 0.12) * sin(k * 7.0), 2.1 + (band - 1.95) + k * 1.7, 0.42 * cos(k * 7.0) * (0.3 + band * 0.4))
				wide = Vector3(0.05, 0.13, 0)
			pts.append([at - wide, at + wide, x])
		for i in steps:
			var p: Array = pts[i]
			var q: Array = pts[i + 1]
			for v: Array in [[p[0], p[2]], [p[1], p[2]], [q[0], q[2]], [p[1], p[2]], [q[1], q[2]], [q[0], q[2]]]:
				st.set_uv(Vector2(v[1], 0))
				st.add_vertex(v[0])
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = RIBBON
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.arena.fx.add_child(m)
	m.global_transform = Transform3D(Basis(Vector3.UP, c.f.intent.yaw).scaled(Vector3.ONE * c.f.size()), c.f.global_position + Vector3.UP * 1.1 * c.f.size())
	var t := m.create_tween()
	t.tween_method(func(x: float) -> void: mat.set_shader_parameter("head", x), 0.0, 1.0, 0.34)
	t.parallel().tween_method(func(x: float) -> void: mat.set_shader_parameter("tail", x), 0.0, 1.3, 0.75).set_delay(0.2)
	t.tween_callback(m.queue_free)


## One-handed, the way the game does it: up to arm's length, a beat to aim, and the kick throws the arm over his head.
func _crossbow() -> Move:
	var aim := {"spine": [2, 8], "chest": [2, 14], "head": [-2, -20], "arm_r": [90, 0], "fore_r": 0, "arm_l": [-8, 14], "fore_l": 16}
	var kick := {"spine": [-12, 4], "chest": [-12, 6], "head": [4, -8], "arm_r": [172, 4], "fore_r": 4, "arm_l": [-20, 26], "fore_l": 22}
	var clip := Clip.make(0.85, [[0.0, {}], [0.11, aim], [0.22, aim, "line"], [0.32, kick], [0.46, kick, "line"], [0.62, {"spine": [2, 6], "chest": [2, 10], "head": [-2, -14], "arm_r": [74, 2], "fore_r": 2, "arm_l": [0, 14], "fore_l": 30}, "line"], [0.85, {}]])
	return Move.new("Rune Crossbow", "One enchanted diamond bolt. It goes through armour.").time(0.85, 0.52) \
		.with({"cooldown": 5.0, "reach": 24.0, "reach_min": 2.0, "walk": 0.6, "icon": "BOLT", "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: _bolt(c.f, true)) \
		.at(0.22, func(c: Cast) -> void:
			c.shoot({"from": c.f.muzzle(), "dmg": 12.0, "knock": 11.0, "speed": 85.0, "life": 0.8, "color": Color("bfefff"), "sound": "sfx/pker/godsword"})
			c.fx().light(c.f.muzzle(), Color("bfefff"), 4.0, 4.0, 0.1)
			_bolt(c.f, false)
			c.sound("crossbow", -2.0))


static func _bolt(f: Fighter, there: bool) -> void:
	(f.get_meta("bow") as Node3D).get_node("Bolt").visible = there


## Leaves the whip out of his hand while he holds something else.
static func _no_whip(m: Move) -> Move:
	return m.at(0.0, func(c: Cast) -> void: _whip(c.f, false)).after(func(c: Cast) -> void: _whip(c.f, true))


## Ice Barrage is cast in full mystic with the ancient staff, and he stays like that until he uses something else.
const OWN := ["DhideBody", "DhideLegs", "UnderVest", "OwnBoots", "BareArms"]
const MYSTIC := ["MysticTop", "MysticSkirt", "MysticGloves", "MysticBoots"]
const STAFF_STANCE := {"arm_r": Vector3(30, 20, 0), "fore_r": Vector3(62, 0, 0), "hand_r": Vector3(0, -25, 0)} # Upright at his side, clear of his face.


## Swaps back at the start of a move. whip: he has the whip in his hand during it.
static func _own_gear(m: Move, whip: bool) -> void:
	m.at(0.0, func(c: Cast) -> void:
		if c.f.mem.get("mystic", false):
			c.f.mem.mystic = false
			_gear(c.f, false, whip)
			c.sound("equip"))


static func _gear(f: Fighter, mystic: bool, whip := true) -> void:
	if f.get_meta("mystic", false) == mystic:
		return
	f.set_meta("mystic", mystic)
	for part: String in OWN + MYSTIC:
		(f.body.model.find_child(part, true, false) as Node3D).visible = (part in MYSTIC) == mystic
	(f.get_meta("staff") as Node3D).visible = mystic
	_whip(f, whip and not mystic)
	f.body.stance.merge(STAFF_STANCE if mystic else f.get_meta("own_stance"), true)


## mem is emptied when he comes back to life, so that also puts his own gear back on.
func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	if f.get_meta("mystic", false) and not f.mem.get("mystic", false):
		_gear(f, false)


static func _whip(f: Fighter, out: bool) -> void:
	f.get_meta("whip").show_it(out)


## Attacking somebody gets him skulled until he dies, as in the Wilderness. Only a hit that lands counts.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	super(f, victim, tag)
	if tag == "venged":
		_bite(f, victim)
	if victim != f and f.alive():
		f.mem.skulled = true


func dress(f: Fighter, body: Body) -> void:
	for part: String in ["WhipHandle", "WhipLash"]: # The stiff one that came with his model.
		var old := body.model.find_child(part, true, false) as Node3D
		if old:
			old.visible = false
	for part: String in MYSTIC:
		(body.model.find_child(part, true, false) as Node3D).visible = false
	var own := {}
	for joint: String in STAFF_STANCE:
		own[joint] = body.stance.get(joint, Vector3.ZERO)
	f.set_meta("own_stance", own)
	f.set_meta("whip", Whip.give(f, body))
	PkSkull.over(f)
	tuck_away(f, "bow", body.attach(Props.crossbow(), "DEF-hand.R", "gun", Vector3.ZERO, Vector3(0, 0, -90)))
	tuck_away(f, "staff", body.attach(Props.ancient_staff()))
	tuck_away(f, "maul", TwoHander.swing(f, body, Props.granite_maul(), 5, MAUL_PATH).piece)
	tuck_away(f, "ags", body.attach(Props.godsword(), "DEF-hand.R", "blade", Vector3.ZERO, Vector3(0, 0, 90)))
