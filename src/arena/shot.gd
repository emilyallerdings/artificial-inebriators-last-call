class_name Shot
extends Node3D
## Something flying. Every machine flies its own copy; only the shooter's machine decides what it hits.
## Fields: dmg, knock, lift, stun, buff, tag, word, sound (as for hits, see Cast), plus
##   speed, gravity, radius (how near counts), life (s), pierce (goes through people), bounces, hop (m/s: off a floor it always jumps up this fast and keeps going forward), on_bounce (callable: shot), homing (degrees a second),
##   made (callable that returns a ready Node3D, instead of look), look ("bolt", "orb", "ball", or a model name in assets/weapons), color, scale, spin (degrees a second), trail (true),
##   up (m/s: thrown up by that much; without a dir as much as it takes to come down under the reticle), spread (degrees), from (Vector3), source (Vector3: who throws it, if that isn't the shooter), dir (Vector3; without it, to what is under the reticle), turn (degrees to the left of that), blast ({radius, dmg, knock...} when it ends), stick (stays where it lands
##   until its life ends), fuse (s: sticks to whatever it touches, people too, goes along with them, and ends that long afterwards;
##   on_stick: callable: shot, the fighter it sticks to or null), bores (with fuse: flies at people's heads and goes inside; walls
##   stop it), steady (does as much from afar), judge (callable: shot, fighter, from, to, hit; the last look at a hit before it counts, to change it), ghost (goes through walls), again (with pierce: s until it can hit the same person or thing once more), moved (callable: shot, position, velocity; what Arena.move_shot says), bat (can be hit back), on_end (callable: cast, position), on_tick.

var cast: Cast
var turned: Cast ## Deflected: its blast belongs to whoever did that, so that it can hurt whoever fired it.
var key := ""
var o := {}
var owner_f: Fighter
var velocity := Vector3.ZERO
var life := 2.0
var stuck := false
var host: Node3D ## What it sticks to, if that can move.
var _bounces := 0
var _hits := {} ## seat -> what was left of its life then.
var _rest := INF ## With "again": what was left of its life when it last hit a thing.
var _over := false
var _flown := 0.0
var _look: Node3D
var _spot := Vector3.ZERO ## Where it sits on the host.
var _noises: Array[AudioStreamPlayer3D] = []


func launch(c: Cast, key_: String, o_: Dictionary) -> void:
	cast = c
	key = key_
	o = o_
	owner_f = c.f
	life = o.get("life", 2.0)
	_bounces = o.get("bounces", 0)
	var from: Vector3 = o.get("from", owner_f.muzzle())
	var dir: Vector3 = o.get("dir", Vector3.ZERO)
	var speed: float = o.get("speed", 40.0)
	var up: float = o.get("up", 0.0)
	if dir == Vector3.ZERO:
		var way := c.arena.aim_point(owner_f, speed * life, speed) - from
		dir = way.normalized().rotated(Vector3.UP, deg_to_rad(o.get("turn", 0.0)))
		var falls: float = o.get("gravity", 0.0)
		if falls > 0.0 and owner_f.def.id not in Arena.HEAD_LINE: # Up by just so much that it comes down again under the reticle; as far as its own throw gets, or a bit further.
			up = minf(falls * way.length() / speed * 0.5, maxf(up, speed * 0.3))
	var spread: float = o.get("spread", 0.0) + (5.0 if owner_f.flag("coughing") else 0.0)
	if spread > 0.0:
		dir = dir.rotated(Vector3.UP, deg_to_rad(c.rng.randf_range(-spread, spread)))
		dir = dir.rotated(dir.cross(Vector3.UP).normalized(), deg_to_rad(c.rng.randf_range(-spread, spread) * 0.6))
	velocity = dir.normalized() * speed
	velocity.y += up
	position = from
	# Don't start on the far side of a wall.
	var w := c.arena.ray(o.get("source", owner_f.center()), from)
	if not w.is_empty():
		position = w.position + w.normal * 0.1
	_look = ShotLook.wrap(o.made.call(), o.get("color", owner_f.def.color), o.get("scale", 1.0), o.get("trail", true)) if o.has("made") else ShotLook.make(o.get("look", "bolt"), o.get("color", owner_f.def.color), o.get("scale", 1.0), o.get("trail", true))
	add_child(_look)
	_point()


func _physics_process(dt: float) -> void:
	if _over:
		return
	var still := is_instance_valid(owner_f) and owner_f.flag("stopped") # Hangs in the air while time stands still.
	for p in _noises:
		if is_instance_valid(p):
			p.stream_paused = still
	if is_instance_valid(host):
		global_position = host.global_transform * _spot
	if still:
		return
	life -= dt
	if life <= 0.0:
		end(global_position, Vector3.UP)
		return
	if o.has("on_tick"):
		o.on_tick.call(self, dt)
	if stuck:
		return
	velocity.y -= o.get("gravity", 0.0) * dt
	var home: float = o.get("homing", 0.0)
	if home > 0.0 and is_instance_valid(cast.target) and cast.target.alive():
		var want := ((cast.target.head_point() if o.get("bores", false) else cast.target.center()) - global_position).normalized()
		var have := velocity.normalized()
		var angle := have.angle_to(want)
		if angle > 0.001:
			velocity = have.slerp(want, minf(1.0, deg_to_rad(home) * dt / angle)) * velocity.length()
	var from := global_position
	var to := from + velocity * dt
	_flown += velocity.length() * dt
	var wall := {} if o.get("ghost", false) else cast.arena.ray(from, to)
	if not wall.is_empty():
		to = wall.position
	if owner_f.is_local:
		_touch(from, to)
		if _over or stuck:
			return
	global_position = to
	var spin: float = o.get("spin", 0.0)
	if spin != 0.0:
		get_child(0).rotate_object_local(Vector3.RIGHT, deg_to_rad(spin) * dt)
	if not wall.is_empty():
		if o.has("fuse") and not o.get("bores", false):
			stuck = true # Everybody else waits here for the owner's word.
			global_position = wall.position + wall.normal * 0.08
			life = float(o.fuse) + 1.0
			if owner_f.is_local:
				cast.arena.stick_shot.rpc(key, "", global_position, wall.normal)
		elif o.get("stick", false):
			stuck = true
			global_position = wall.position + wall.normal * 0.08
			cast.arena.fx.sparks(global_position, wall.normal, o.get("color", owner_f.def.color), 6)
		elif _bounces > 0:
			_bounces -= 1
			if o.has("hop") and wall.normal.y > 0.6:
				velocity.y = o.hop
			else:
				velocity = velocity.bounce(wall.normal) * float(o.get("bounce", 0.8))
			global_position = wall.position + wall.normal * 0.06
			_hits.clear()
			if o.has("on_bounce"):
				o.on_bounce.call(self)
		else:
			end(wall.position, wall.normal)
		return
	_point()


func _touch(from: Vector3, to: Vector3) -> void:
	var r: float = o.get("radius", 0.35)
	for v in cast.arena.targets(owner_f):
		if _hits.has(v.seat) and (not o.has("again") or _hits[v.seat] - life < float(o.again)):
			continue
		var tall := Vector3.UP * v.def.height * 0.38 * v.size()
		var near := Geometry3D.get_closest_points_between_segments(from, to, v.center() - tall, v.center() + tall)
		if near[0].distance_to(near[1]) > r + v.radius():
			continue
		_hits[v.seat] = life
		if v.untouchable():
			continue
		if v is Phantom: # Goes on as if nobody had been there, because nobody was.
			v.struck()
			continue
		if v == cast.arena.bystander: # Nothing sticks to him or goes on through him.
			cast.arena.report_hit(owner_f, v, o, velocity)
			cast.arena.end_shot.rpc(key, near[0], -velocity.normalized())
			return
		if v.flag("parry") and o.has("dmg") and not o.has("fuse"): # Back where it came from.
			cast.arena.bat_shot.rpc(key, v.seat, owner_f.center() - v.center())
			return
		if v.flag("deflects") and (o.has("dmg") or o.has("blast")) and not o.has("fuse"): # The same, but nothing else than shots.
			cast.arena.bat_shot.rpc(key, v.seat, owner_f.center() - v.center(), true)
			return
		if o.has("dmg"):
			var h := o.duplicate()
			h.dir = velocity
			h.melee = false
			if cast.move.drops:
				h.drops = true
			var far := clampf((_flown - 25.0) / 25.0, 0.0, 0.6) if not o.get("steady", false) else 0.0
			h.dmg = float(o.dmg) * (1.0 - far)
			if o.has("judge"):
				o.judge.call(self, v, from, to, h)
			cast.arena.report_hit(owner_f, v, h, velocity, cast.slot, cast.id)
			cast.landed += 1
		if o.has("fuse"):
			var out := near[0] - near[1]
			out = out.normalized() if out.length() > 0.05 else -velocity.normalized()
			var spot := near[1] + out * v.radius() * 0.8
			if o.get("bores", false):
				spot = v.head_point()
				out = -velocity.normalized()
			cast.arena.stick_shot.rpc(key, "f%d" % v.seat, v.body.turner.global_transform.affine_inverse() * spot, out)
			return
		if not o.get("pierce", false):
			cast.arena.end_shot.rpc(key, near[0], -velocity.normalized())
			return
	if o.has("fuse") and not o.get("bores", false):
		var what := cast.arena.touching(to, r, owner_f)
		if what != "":
			var node := cast.arena.named(what)
			var way := (to - node.global_position).normalized()
			cast.arena.stick_shot.rpc(key, what, node.global_transform.affine_inverse() * (node.global_position + way * minf(to.distance_to(node.global_position), 0.45)), way)
		return
	if o.has("again") and (r < 0.0 or _rest - life < float(o.again)):
		return
	if cast.arena.whack(owner_f, to, r + 0.3, {"dmg": o.get("dmg", 0.0), "dir": velocity, "from_shot": true}):
		_rest = life
		if not o.get("pierce", false):
			cast.arena.end_shot.rpc(key, to, -velocity.normalized())


const LIMBS: Array[String] = ["DEF-head", "DEF-spine.003", "DEF-spine.001", "DEF-upper_arm.L", "DEF-upper_arm.R", "DEF-thigh.L", "DEF-thigh.R", "DEF-shin.L", "DEF-shin.R"]


## Every machine, when the owner says what it sticks to. `at` is seen from `what`; from the world for a wall or a floor.
func cling(what: String, at: Vector3, out: Vector3) -> void:
	if _over:
		return
	stuck = true
	life = o.fuse
	velocity = Vector3.ZERO
	var v: Fighter = null
	if what == "":
		global_position = at
	else:
		host = cast.arena.named(what)
		if host == null:
			return
		if host is Fighter:
			v = host
			at = v.body.turner.global_transform * at
			host = _limb(v, at)
		else:
			at = host.global_transform * at
		global_position = at
		_spot = host.global_transform.affine_inverse() * at
		_look.reparent(host) # Moves along with every step, not just every tick.
		if o.get("bores", false):
			set_meta("way_in", out)
			var tw := _look.create_tween().set_parallel()
			tw.tween_property(_look, "position", _spot, 0.16)
			tw.tween_property(_look, "scale", _look.scale * 0.5, 0.22)
		else:
			_look.global_position = at
	cast.arena.fx.sparks(at, out, o.get("color", owner_f.def.color), 8)
	if o.has("on_stick"):
		o.on_stick.call(self, v)


## The part of somebody's body nearest to a point.
static func _limb(v: Fighter, at: Vector3) -> Node3D:
	if v.body.poser == null:
		return v.body.turner
	var sk := v.body.poser.sk
	var best := ""
	var near := INF
	for b in LIMBS:
		var i := v.body.poser._find(b)
		if i >= 0:
			var d := (sk.global_transform * sk.get_bone_global_pose(i).origin).distance_to(at)
			if d < near:
				near = d
				best = b
	return v.body.socket(best) if best != "" else v.body.turner


## A sound that goes along with it, exactly as it was recorded, and stops with it.
func sound(event: String, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.plain(Sfx.clip(event))
	p.bus = &"Sfx"
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.volume_db = db
	add_child(p)
	p.play()
	_noises.append(p)


func hush() -> void:
	for p in _noises:
		if is_instance_valid(p):
			p.queue_free()
	_noises.clear()


func _exit_tree() -> void:
	if is_instance_valid(_look) and _look.get_parent() != self:
		_look.queue_free()


func end(at: Vector3, normal: Vector3) -> void:
	if _over:
		return
	_over = true
	cast.arena.shots.erase(key)
	if o.has("blast"):
		var b: Dictionary = o.blast.duplicate()
		b.at = at + normal * 0.2
		b.key = "blast" + key
		b.melee = false
		cast.arena.fx.explosion(b.at, b.get("radius", 3.0), o.get("color", owner_f.def.color))
		Sfx.at(b.get("sound", "explosion"), at)
		(turned if turned else cast).blast(b)
	else:
		cast.arena.fx.sparks(at, normal, o.get("color", owner_f.def.color), 7)
	if o.has("on_end"):
		o.on_end.call(cast, at)
	queue_free()


## Gone without having done anything: whoever fired it, or whoever it sticks to, was knocked out.
func call_off() -> void:
	if _over:
		return
	_over = true
	cast.arena.shots.erase(key)
	cast.arena.fx.sparks(global_position, Vector3.UP, o.get("color", owner_f.def.color), 5, 3.0)
	queue_free()


## Sticks to something else from now on.
func move_to(place: Node3D) -> void:
	host = place
	if is_instance_valid(_look) and _look.get_parent() != self:
		_look.reparent(place, false)


## Hit back by somebody: now it is theirs. deflected: straight back to where it came from (see "deflects" in Fighter.buff).
func batted(by: Fighter, dir: Vector3, deflected := false) -> void:
	owner_f = by
	_hits.clear()
	velocity = dir.normalized() * maxf(velocity.length() * 1.3, 24.0)
	life = maxf(life, 1.5)
	o = o.duplicate()
	if cast.target == by: # Or it would turn round again.
		o.homing = 0.0
	if deflected:
		o.gravity = 0.0
		if o.has("blast"):
			turned = Cast.new()
			for field: String in ["arena", "move", "slot", "step", "id"]:
				turned.set(field, cast.get(field))
			turned.f = by
	if o.has("dmg") or not deflected:
		o.dmg = float(o.get("dmg", 8.0)) * 1.2


func _point() -> void:
	if o.get("spin", 0.0) == 0.0 and velocity.length_squared() > 0.1:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT)
