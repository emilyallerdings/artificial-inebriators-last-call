extends RefCounted
## The Chicken Jockey: nobody's friend, not even Steve's. In the saddle it rams whoever is nearest and bounces off as they do. Out of the saddle
## the baby zombie jumps at people and hangs on until they dash twice in quick succession. The machine of whoever called it decides where it goes and whom it hits;
## the host takes Steve's own health (a hit can't come from him).

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Things := preload("res://src/roster/parts/builder_props.gd")
const HEALTH := 25.0 ## In the saddle, and then once more on foot.
const RAM := 8.0
const BITE := 3.0
const BITES := 0.6 ## Seconds between them.
const QUICK := 2.0 ## Two dashes within this many seconds shake it off. (There is one dash every 1.27.)
const SFX := "sfx/steve/"
const BABY := 1.5 ## Minecraft plays the zombie's sounds this much faster for its baby.
const ORANGE := Color("f07f35")


static func call_up(c: Cast, at: Vector3) -> Thing:
	var look := Things.chicken()
	look.add_child(Things.zombie(true))
	return c.thing({"at": at, "look": look, "life": 9999.0, "health": HEALTH, "wide": 0.9, "wild": true, "stays": true, "sync": true, "tick": _rides,
		"end": func(t: Thing) -> void:
			c.arena.fx.burst(t.global_position + Vector3.UP * 0.8, {"count": 26, "speed": 4.5, "spread": 180.0, "color": Color("f2f2f2"), "size": 0.14, "life": 0.9, "gravity": 3.0})
			if t.health <= 0.0:
				Sfx.at(SFX + "chicken_hurt", t.global_position)
				_on_foot(c, t.global_position)})


static func _on_foot(c: Cast, at: Vector3) -> void:
	c.arena.fx.word("NOW IT'S MAD!", at + Vector3.UP * 1.6, ORANGE, 1.0, 0.9)
	var t := c.thing({"at": at, "look": Things.zombie(false), "life": 9999.0, "health": HEALTH, "wide": 0.7, "wild": true, "stays": true, "sync": true, "tick": _runs,
		"end": func(x: Thing) -> void:
			c.arena.fx.smoke(x.global_position + Vector3.UP * 0.4, 0.7, Color(0.45, 0.6, 0.4, 0.5), 14, 0.7)
			if x.health <= 0.0:
				Sfx.at(SFX + "zombie_death", x.global_position, 0.0, BABY)})
	Sfx.at(SFX + "zombie_hurt", at + Vector3.UP, 0.0, BABY)
	t.velocity = Vector3.UP * 6.0
	t.mem.rest = 0.7
	c.f.set_meta("raider", t)


## Every machine by itself: now and then one of them says something, and a hit hurts. The chicken goes first, right after it is called.
static func _noises(t: Thing, dt: float, rides: bool) -> void:
	if t.health < float(t.mem.get("felt", t.health)):
		Sfx.at(SFX + ("chicken_hurt" if rides else "zombie_hurt"), t.global_position + Vector3.UP * 0.5, 0.0, 1.0 if rides else BABY)
	t.mem.felt = t.health
	t.mem.hush = float(t.mem.get("hush", 1.2)) - dt
	if t.mem.hush <= 0.0:
		var hen: bool = rides and not t.mem.get("hen", false)
		t.mem.hen = hen
		t.mem.hush = randf_range(1.6, 3.0)
		Sfx.at(SFX + ("chicken" if hen else "zombie"), t.global_position + Vector3.UP * 0.5, 6.0 if hen else 2.0, 1.0 if hen else BABY)


static func _prey(t: Thing) -> Fighter:
	var best: Fighter = null
	for v in t.cast.arena.fighters:
		if v.alive() and v.safe <= 0.0 and not v.flag("unseen") and v.shut_in() < 0 and (best == null or v.global_position.distance_squared_to(t.global_position) < best.global_position.distance_squared_to(t.global_position)):
			best = v
	return best


## Runs after somebody: walls stop it, low ones it hops, and drops it falls down.
static func _walk(t: Thing, dt: float, prey: Fighter, fast: float) -> void:
	var a := t.cast.arena
	t.mem.rest = maxf(float(t.mem.get("rest", 0.0)) - dt, 0.0)
	var p := t.global_position
	if t.cast.f.is_local:
		var level := Vector3(t.velocity.x, 0, t.velocity.z)
		var way := Vector3.ZERO
		if prey and t.mem.rest <= 0.0:
			way = ((prey.global_position - p) * Vector3(1, 0, 1)).normalized() * fast
		level = level.move_toward(way, dt * (26.0 if t.mem.rest <= 0.0 else 9.0))
		var under := a.ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.12)
		var stands := not under.is_empty() and t.velocity.y <= 0.0
		var up := 0.0 if stands else t.velocity.y - 24.0 * dt
		if stands:
			p.y = under.position.y
		if level.length() > 0.2:
			var wall := a.ray(p + Vector3.UP * 0.5, p + Vector3.UP * 0.5 + level.normalized() * (0.55 + level.length() * dt))
			if not wall.is_empty():
				if stands and way != Vector3.ZERO:
					up = 9.0
				level = level.slide((wall.normal * Vector3(1, 0, 1)).normalized())
		t.velocity = Vector3(level.x, up, level.z)
	p += t.velocity * dt
	t.global_position = p
	if t.cast.f.is_local and p.y < a.map.kill_y:
		a.hurt_thing.rpc(t.key, 200.0)
	if prey and (prey.global_position - p).length() > 0.3:
		var to := prey.global_position - p
		t.rotation.y = lerp_angle(t.rotation.y, atan2(-to.x, -to.z), minf(dt * 9.0, 1.0))
	var step := sin(t.age * 17.0) * clampf(Vector2(t.velocity.x, t.velocity.z).length() / 5.0, 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		(t.look.get_node("leg_%s" % ("r" if s > 0.0 else "l")) as Node3D).rotation.x = step * 0.8 * s
	t.look.position.y = absf(step) * 0.07


static func _hurts(t: Thing, v: Fighter, dmg: float, knock: float, dir: Vector3) -> void:
	var f := t.cast.f
	if v == f:
		f.arena.tell.rpc(f.seat, "raided", dir.normalized() * knock, Vector3(dmg, 0, 0))
	else:
		f.arena.report_hit(f, v, {"dmg": dmg / maxf(f.stat("damage"), 0.1), "knock": knock / maxf(f.stat("knock"), 0.1), "lift": 0.35, "stun": 0.2 if knock > 4.0 else 0.0, "melee": false, "quiet": knock < 1.0, "tag": "raider"}, dir, -1, -1)


static func _rides(t: Thing, dt: float) -> void:
	_noises(t, dt, true)
	var prey := _prey(t)
	_walk(t, dt, prey, 6.8)
	if not t.cast.f.is_local or prey == null or t.mem.rest > 0.0:
		return
	var to := prey.global_position - t.global_position
	if Vector2(to.x, to.z).length() < 0.75 + prey.radius() and absf(to.y) < 1.5:
		_hurts(t, prey, RAM, 11.0, to)
		t.velocity = -(to * Vector3(1, 0, 1)).normalized() * 9.0 + Vector3.UP * 5.0
		t.mem.rest = 0.9
		t._send = 0.0


static func _runs(t: Thing, dt: float) -> void:
	_noises(t, dt, false)
	var on: Variant = t.mem.get("on")
	var f := t.cast.f
	if on != null:
		if not is_instance_valid(on) or not (on as Fighter).alive():
			let_go(t)
			return
		_hangs(t, on, dt)
		return
	var prey := _prey(t)
	_walk(t, dt, prey, 6.0)
	if not f.is_local or prey == null or t.mem.rest > 0.0:
		return
	var to := prey.global_position - t.global_position
	if Vector2(to.x, to.z).length() < 0.6 + prey.radius() and absf(to.y) < 1.4:
		t.mem.rest = 0.4 # Until the message is back.
		f.arena.tell.rpc(f.seat, "grabbed", Vector3(prey.seat, 0, 0), Vector3.ZERO)


static func grab(t: Thing, v: Fighter) -> void:
	t.mem.on = v
	t.mem.bite = BITES
	t.mem.dashes = []
	t.mem.dodging = v.dodge_t > 0.0
	t.mem.wait = 1.2
	v.arena.fx.word("DASH TWICE!", v.top() + Vector3.UP * 0.5, ORANGE, 1.1, 1.3)
	Sfx.at(SFX + "zombie", t.global_position, 2.0, BABY)


## Every machine moves it along with them. Every one sees their dashes too, but only the one that decides counts them.
static func _hangs(t: Thing, v: Fighter, dt: float) -> void:
	var back := Basis(Vector3.UP, v.facing)
	t.velocity = Vector3.ZERO
	t.global_position = v.global_position + Vector3.UP * v.def.height * 0.42 * v.size() + back * Vector3(0, 0, v.radius() + 0.08)
	t.rotation.y = v.facing
	for s in ["l", "r"]:
		(t.look.get_node("arm_" + s) as Node3D).rotation.x = 0.5 + 0.35 * sin(t.age * 22.0 + (PI if s == "l" else 0.0))
	if v.is_local and v.bot: # They know what helps, sooner or later.
		t.mem.wait -= dt
		if t.mem.wait <= 0.0 and v.dodge_wait <= 0.0:
			v._buffer[Intent.DODGE] = 0.16
	var f := t.cast.f
	if not f.is_local:
		return
	var dodging := v.dodge_t > 0.0
	if dodging and not t.mem.dodging:
		t.mem.dashes.append(t.age)
	t.mem.dodging = dodging
	var many: Array = t.mem.dashes
	if many.size() >= 2 and many[-1] - many[-2] <= QUICK:
		many.clear()
		f.arena.tell.rpc(f.seat, "shaken", Vector3.ZERO, Vector3.ZERO)
		return
	t.mem.bite -= dt
	if t.mem.bite <= 0.0:
		t.mem.bite += BITES
		_hurts(t, v, BITE, 0.0, Vector3.UP)


static func let_go(t: Thing) -> void:
	var on: Variant = t.mem.get("on")
	t.mem.on = null
	t.mem.rest = 1.8
	var way := Vector3.BACK
	if is_instance_valid(on):
		var v: Fighter = on
		way = Basis(Vector3.UP, v.facing) * Vector3.BACK
		t.global_position = v.global_position + way * (v.radius() + 0.3) + Vector3.UP * 0.5
		v.arena.fx.burst(v.center(), {"count": 14, "speed": 6.0, "spread": 180.0, "color": Color.WHITE, "size": 0.08, "life": 0.35})
	t.velocity = way * 7.0 + Vector3.UP * 5.0
