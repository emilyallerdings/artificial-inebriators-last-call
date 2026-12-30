extends RefCounted
## Dedede's Waddle Dee: a Thing (thing.gd) that waddles along at his side with a little spear and pokes whoever comes near the two of them.
## It has health of its own, shown over its head; every attack that breaks things hurts it. Up to MOST at a time (see ready() in dedede.gd),
## one every AGAIN seconds; if he had them all, the next one comes AGAIN seconds after one is gone. His own machine decides where it goes and whom it hits.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const HEALTH := 35.0
const AGAIN := 12.0
const MOST := 5
const ROOM := 0.85 ## They keep this far apart.
const AROUND: Array[float] = [0.0, 0.7, -0.7, 1.4, -1.4] ## And where it stands round whoever they go for, seen from him to Dedede.
## Where each of them walks: to his right and behind him, in metres.
const PLACES: Array[Vector3] = [Vector3(1.35, 0, 0.6), Vector3(-1.35, 0, 0.6), Vector3(0.8, 0, 1.75), Vector3(-0.8, 0, 1.75), Vector3(0, 0, 2.7)]
const DAMAGE := 5.0
const EVERY := 1.1 ## Seconds between two pokes.
const THRUST := 0.42 ## How long one takes...
const MEETS := 0.2 ## ...and when it hits.
const SEES := 9.0 ## Goes for people this close to Dedede.
const LOST := 13.0 ## Further away than this, it pops up next to him again.
const ORANGE := Color("f0803c")

const BAR := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float fill = 1.0;
void vertex() { // Always faces whoever looks.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 e = min(UV, 1.0 - UV) * vec2(9.0, 1.0);
	bool rim = min(e.x, e.y) < 0.17;
	ALBEDO = rim ? vec3(0.03) : UV.x < fill ? mix(vec3(0.75, 0.03, 0.02), vec3(0.06, 0.5, 0.05), smoothstep(0.2, 0.6, fill)) : vec3(0.05);
	ALPHA = rim ? 0.8 : 0.95;
}"

static var _shader: Shader


## All he has just now.
static func all(f: Fighter) -> Array:
	return [] if f.arena == null else f.arena.things.values().filter(func(th: Thing) -> bool: return th.mem.has("dee") and th.cast.f == f)


static func come(c: Cast) -> void:
	var taken := all(c.f).map(func(o: Thing) -> int: return o.mem.dee)
	var place := 0
	while place in taken and place < MOST - 1:
		place += 1
	var at := _side(c.f, place)
	var look := _build()
	var th := c.thing({"at": at, "look": look, "life": 9999.0, "health": HEALTH, "wide": 0.8, "sync": true, "tick": _tick, "end": _out})
	th.mem = {"dee": place, "hp": HEALTH, "hurt_at": -1.0, "wait": 0.6, "thrust": 0.0, "up": 5.5, "step": 0.0, "stuck": 0.0, "count": 0, "way": c.f.facing, "at": at, "hop": 0.0}
	look.rotation.y = c.f.facing
	_poof(c.arena, at)
	Sfx.at("sfx/dedede/dee_hi", at + Vector3.UP * 0.5, 0.0)


## Its place next to him or behind him.
static func _side(f: Fighter, place: int) -> Vector3:
	var p := f.global_position + Basis(Vector3.UP, f.facing) * PLACES[place]
	var wall := f.arena.ray(f.center(), Vector3(p.x, f.center().y, p.z))
	if not wall.is_empty():
		p = f.global_position
	var floor_ := f.arena.ray(p + Vector3.UP * 1.0, p + Vector3.DOWN * 6.0)
	return floor_.position if not floor_.is_empty() else f.global_position


static func _poof(arena: Arena, at: Vector3) -> void:
	arena.fx.burst(at + Vector3.UP * 0.4, {"count": 10, "speed": 4.0, "color": Color(1, 1, 1, 0.8), "add": false, "size": 0.45, "life": 0.45, "gravity": -0.5, "grow": 1.6, "drag": 5.0})
	arena.fx.burst(at + Vector3.UP * 0.4, {"count": 8, "speed": 5.0, "color": Color("ffd84a"), "size": 0.16, "life": 0.45, "gravity": 5.0})


static func _out(th: Thing) -> void:
	var f := th.cast.f
	_poof(th.cast.arena, th.global_position)
	Sfx.at("sfx/dedede/dee_out", th.global_position + Vector3.UP * 0.5, 1.0)
	if is_instance_valid(f) and all(f).filter(func(o: Thing) -> bool: return o != th).size() >= MOST - 1:
		f.cooldowns[5] = AGAIN
		f.cooldown_full[5] = AGAIN


static func _tick(th: Thing, dt: float) -> void:
	var f := th.cast.f
	var a := th.cast.arena
	var m := th.mem
	if not is_instance_valid(f):
		return
	var at := th.global_position
	if at.distance_to(m.at) > 4.0: # Has just been fetched.
		_poof(a, at)
	if th.health < m.hp:
		if th.age - m.hurt_at < 0.12: # One blow counts once, however many ticks it goes on for.
			th.health = m.hp
		else:
			m.hurt_at = th.age
			m.hp = th.health
			m.up = maxf(m.up, 3.0)
			Sfx.at("sfx/dedede/dee_ouch", at + Vector3.UP * 0.5, -1.0, randf_range(0.95, 1.08))
	m.wait -= dt
	var foe := _foe(th)
	var goal := foe.global_position if foe else _side(f, m.dee)
	var near := 1.25 + foe.radius() if foe else 0.35
	var way := (goal - at) * Vector3(1, 0, 1)
	var gap := way.length()
	var ahead := way / gap if gap > 0.01 else Vector3.ZERO
	var walk := ahead
	var fast := 0.0
	if m.thrust <= 0.0 and gap > near:
		fast = 7.5 if foe else clampf((gap - near * 0.5) * 3.5, 0.0, 11.0)
	if foe and m.thrust <= 0.0 and all(f).size() > 1: # Several of them stand around him, not in a row.
		var home := (f.global_position - foe.global_position) * Vector3(1, 0, 1)
		home = home.normalized() if home.length() > 0.05 else Vector3.FORWARD
		var spot := (foe.global_position + home.rotated(Vector3.UP, AROUND[m.dee]) * (near - 0.1) - at) * Vector3(1, 0, 1)
		if gap < near + 2.5:
			walk = spot.normalized()
			fast = minf(spot.length() * 6.0, 7.5) if spot.length() > 0.2 else 0.0
	var v := Vector3(th.velocity.x, 0, th.velocity.z).move_toward(walk * fast, 45.0 * dt)
	for o: Thing in all(f): # Not into each other.
		var off := (at - o.global_position) * Vector3(1, 0, 1)
		if o != th and off.length() < ROOM and absf(at.y - o.global_position.y) < 1.0:
			var out := off.normalized() if off.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, m.dee * TAU / MOST)
			v += out * (ROOM - off.length()) * 90.0 * dt
	# One step: not into walls, not over an edge.
	var go := v * dt
	if go.length() > 0.0001:
		var wall := a.ray(at + Vector3.UP * 0.5, at + Vector3.UP * 0.5 + go.normalized() * (0.4 + go.length()))
		if not wall.is_empty() and Vector2(wall.normal.x, wall.normal.z).length() > 0.6: # Not a slope, and not something it stands in.
			v = v.slide(((wall.normal as Vector3) * Vector3(1, 0, 1)).normalized()) * 0.9
			go = v * dt
			m.stuck += dt
	var under := a.ray(at + go + Vector3.UP * 0.9, at + go + Vector3.DOWN * 5.0)
	if under.is_empty():
		v = Vector3.ZERO
		go = Vector3.ZERO
		m.stuck += dt
		under = a.ray(at + Vector3.UP * 0.9, at + Vector3.DOWN * 5.0)
	elif v.length() > 1.0:
		m.stuck = maxf(m.stuck - dt * 0.5, 0.0)
	m.up -= 24.0 * dt
	at += go + Vector3.UP * m.up * dt
	var stands := false
	if not under.is_empty() and at.y <= under.position.y + 0.02:
		at.y = under.position.y if under.position.y - at.y < 0.08 else lerpf(at.y, under.position.y, 1.0 - exp(-dt * 22.0))
		m.up = 0.0
		stands = true
	# Too far away, or no way through: back at his side.
	if f.is_local and f.grounded() and (at.distance_to(f.global_position) > LOST or m.stuck > 1.2 or at.y < f.global_position.y - 6.0) and gap > 1.5:
		at = _side(f, m.dee)
		v = Vector3.ZERO
		m.up = 4.0
		m.stuck = 0.0
	th.global_position = at
	th.velocity = v
	m.at = at
	# The spear.
	if m.thrust > 0.0:
		var was: float = m.thrust
		m.thrust = maxf(m.thrust - dt, 0.0)
		if was > THRUST - MEETS and m.thrust <= THRUST - MEETS:
			Sfx.at("sfx/dedede/dee_poke", at + Vector3.UP * 0.5, -3.0, randf_range(0.94, 1.08))
			if foe and gap < near + 0.7 and absf(foe.global_position.y - at.y) < 1.8:
				th.cast.hit(foe, {"dmg": DAMAGE, "knock": 5.0, "lift": 0.3, "stun": 0.15, "dir": ahead, "melee": false, "key": "%s/%d" % [th.key, m.count], "tint": ORANGE, "sound": "sfx/dedede/bop"})
	elif foe and gap < near + 0.25 and m.wait <= 0.0:
		m.thrust = THRUST
		m.wait = EVERY
		m.count += 1
	_show(th, dt, v.length(), stands, atan2(-ahead.x, -ahead.z) if foe or v.length() > 0.6 else f.facing)


## Whoever is closest to it, of those close to him.
static func _foe(th: Thing) -> Fighter:
	var f := th.cast.f
	var best: Fighter = null
	var least := 8.0
	for v in th.cast.arena.enemies(f):
		var d := v.global_position.distance_to(th.global_position) - (1.5 if v.seat == th.mem.get("foe", -1) else 0.0)
		if d < least and v.global_position.distance_to(f.global_position) < SEES and absf(v.global_position.y - th.global_position.y) < 2.5 \
				and not v.flag("unseen") and not v.untouchable() and not v.def.fools(v, f) \
				and not th.cast.arena.wall_between(th.global_position + Vector3.UP * 0.6, v.center()):
			best = v
			least = d
	th.mem.foe = best.seat if best else -1
	return best


## Rocks from foot to foot, hops when it is hurt, and leans into the poke.
static func _show(th: Thing, dt: float, speed: float, stands: bool, facing: float) -> void:
	var m := th.mem
	var n := th.look
	n.rotation.y = lerp_angle(n.rotation.y, facing, 1.0 - exp(-dt * 12.0))
	m.step += dt * (3.0 + speed * 2.6)
	var stride := clampf(speed / 4.0, 0.0, 1.0)
	var s := sin(m.step)
	var body: Node3D = n.get_node("Body")
	var hurt := clampf(1.0 - (th.age - m.hurt_at) / 0.3, 0.0, 1.0) if m.hurt_at >= 0.0 else 0.0
	var k: float = 0.0 if m.thrust <= 0.0 else 1.0 - m.thrust / THRUST
	var poke := 0.0
	if k > 0.0: # Back, forward, and home again.
		poke = -0.6 * smoothstep(0.0, 0.3, k) + 1.6 * smoothstep(0.3, 0.48, k) - smoothstep(0.62, 1.0, k)
	body.rotation = Vector3(-0.12 * stride - 0.32 * poke, 0.0, 0.2 * s * stride)
	body.position = Vector3(0, 0.05 * absf(s) * stride + 0.012 * sin(th.age * 3.0), -0.28 * poke)
	body.scale = Vector3(1.0 + 0.3 * hurt, 1.0 - 0.35 * hurt, 1.0 + 0.3 * hurt) if stands else Vector3(0.93, 1.1, 0.93)
	for side: float in [-1.0, 1.0]:
		var foot: Node3D = n.get_node("FootL" if side < 0.0 else "FootR")
		var lift := maxf(sin(m.step + (PI if side < 0.0 else 0.0)), 0.0) * stride
		foot.position = Vector3(0.16 * side, 0.09 + 0.12 * lift, -0.04 - 0.14 * cos(m.step + (PI if side < 0.0 else 0.0)) * stride)
		foot.rotation.x = 0.5 * lift
	var arm: Node3D = body.get_node("ArmR")
	arm.rotation.x = lerpf(1.15, 0.0, clampf(absf(poke) * 2.5, 0.0, 1.0)) # The spear stands beside it, and points ahead for a poke.
	arm.position = Vector3(0.35, 0.42, -0.02 - 0.3 * poke)
	(body.get_node("ArmL") as Node3D).rotation.z = -0.5 - 0.5 * s * stride - 1.2 * hurt
	var blink := fmod(th.age, 3.1) < 0.1
	for e: String in ["EyeL", "EyeR"]:
		(body.get_node(e) as Node3D).scale.y = 0.2 if blink else 1.0
	var bar: MeshInstance3D = n.get_node("Bar")
	(bar.material_override as ShaderMaterial).set_shader_parameter("fill", clampf(th.health / HEALTH, 0.0, 1.0))


# --- What it looks like ----------------------------------------------------------------------------------------------

static func _lump(r: float, m: Material, at: Vector3, stretch := Vector3.ONE) -> MeshInstance3D:
	var p := Kit.orb(r, m)
	p.position = at
	p.scale = stretch
	return p


static func _build() -> Node3D:
	var n := Node3D.new()
	var skin := Kit.matte(ORANGE, 0.75)
	var face := Kit.matte(Color("ffe0b4"), 0.8)
	var shoe := Kit.matte(Color("f9c23c"), 0.65)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	body.add_child(_lump(0.4, skin, Vector3(0, 0.46, 0), Vector3(1.04, 0.98, 1.0)))
	body.add_child(_lump(0.335, face, Vector3(0, 0.42, -0.1), Vector3(1.02, 0.84, 0.95)))
	var eye := Kit.matte(Color("2c120a"), 0.25)
	var shine := Kit.glow(Color.WHITE, 0.9)
	var cheek := Kit.matte(Color("ff8f86"), 0.9)
	for side: float in [-1.0, 1.0]:
		var e := Node3D.new()
		e.name = "EyeL" if side < 0.0 else "EyeR"
		e.position = Vector3(0.105 * side, 0.46, -0.4)
		e.rotation.y = -0.24 * side
		e.add_child(_lump(0.05, eye, Vector3.ZERO, Vector3(0.85, 1.75, 0.45)))
		e.add_child(_lump(0.018, shine, Vector3(0, 0.045, -0.02), Vector3(1.0, 1.4, 0.5)))
		body.add_child(e)
		var c := _lump(0.05, cheek, Vector3(0.205 * side, 0.365, -0.352), Vector3(1.15, 0.7, 0.3))
		c.rotation.y = -0.55 * side
		body.add_child(c)
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0.0 else "ArmR"
		arm.position = Vector3(0.36 * side, 0.42, -0.02)
		arm.add_child(_lump(0.12, skin, Vector3(0.06 * side, -0.02, -0.02), Vector3(0.95, 0.85, 1.0)))
		body.add_child(arm)
		var foot := _lump(0.14, shoe, Vector3(0.16 * side, 0.09, -0.04), Vector3(0.95, 0.65, 1.35))
		foot.name = "FootL" if side < 0.0 else "FootR"
		n.add_child(foot)
	var spear := Node3D.new() # In its right hand, along -Z.
	spear.position = Vector3(0.12, -0.02, -0.12)
	spear.add_child(Kit2.part(Kit2.tube(0.022, 0.022, 1.0, 10), Kit.matte(Color("8a5a30"), 0.8), Vector3(0, 0, -0.1), Vector3(90, 0, 0)))
	spear.add_child(Kit2.part(Kit2.tube(0.0, 0.065, 0.2, 4), Kit.matte(Color("d9dee8"), 0.3), Vector3(0, 0, -0.69), Vector3(90, 0, 0)))
	body.get_node("ArmR").add_child(spear)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BAR
	var bar := MeshInstance3D.new()
	bar.name = "Bar"
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.09)
	bar.mesh = q
	var s := ShaderMaterial.new()
	s.shader = _shader
	bar.material_override = s
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position.y = 1.12
	n.add_child(bar)
	return n
