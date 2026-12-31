extends "res://src/ui/idles.gd"
## How somebody dies whom a blow kills without throwing them ("drops" in Cast): an act of their own out of death_acts.gd, played where they stand.
## Every machine plays it by itself. Whoever is still in the air comes down first. After SECS the body is gone (Fx.knockout).

const SECS := 2.15 ## The next life begins at 2.5 (Arena.RESPAWN).

var f: Fighter
var t := -1.0 ## On the clock of the act; below 0 it hasn't begun.
var gone := false
var _cue := 0
var _things: Array[Node] = [] ## Whatever the act put into the world.
var _shades := [] ## Shadows taken away: [mesh, how it was].
var _had := 0 ## How many materials the body had before.


static func of(f_: Fighter) -> Object:
	var who := f_.def.dies_as(f_)
	if _raw("death:" + who).is_empty():
		return null
	return new(f_, who)


func _init(f_: Fighter, who: String) -> void:
	_had = f_.body.materials.size()
	super(f_.body, "death:" + who)
	f = f_
	holder = body.turner
	body.rotation.y = f.facing # A blow has already turned them to whoever dealt it.


func tick(dt: float) -> void:
	if t < 0.0:
		if not f.grounded() and not acts[0].raw.get("now", false):
			body.animate(dt, f.velocity, "hurt", 0.0)
			return
		t = 0.0
		play(0)
	t += dt
	if body.clip and body.clip_t > body.clip.length - 0.1:
		body.clip_rate = 0.0 # Stays like that.
	body.animate(dt, Vector3.ZERO, "dying", 0.0)
	var squashed := body.turner.scale
	step()
	if holder.scale.is_equal_approx(Vector3.ONE):
		holder.scale = squashed
	var raw: Dictionary = acts[0].raw
	var cues: Array = raw.get("cues", [])
	while _cue < cues.size() and t >= cues[_cue][0] and not gone:
		cues[_cue][1].call(self)
		_cue += 1
	if raw.has("each") and not gone:
		raw.each.call(self, t)


## Time is up: nothing stays there.
func leave() -> void:
	gone = true
	if t >= 0.0 and acts[0].raw.get("leaves", true):
		f.arena.fx.smoke(middle(), 1.1, Color(0.85, 0.83, 0.86, 0.5), 16, 0.8)
		Sfx.at("sfx/yani/smoke", middle(), -8.0, 1.3)


## The body as it was, for the next life.
func end() -> void:
	gone = true
	_tidy()
	body.turner.transform = Transform3D.IDENTITY
	body.stop()
	var raw: Dictionary = acts[0].raw
	if raw.has("after"):
		raw.after.call(self)
	for s: Array in _shades:
		if is_instance_valid(s[0]):
			s[0].cast_shadow = s[1]
	for n in _things:
		if is_instance_valid(n):
			n.queue_free()
	if limbs:
		limbs.queue_free()
	for nodes: Array in _props:
		for n: Node3D in nodes:
			n.queue_free()
	body.materials.resize(_had)
	f.empty_handed = false


# --- What acts use ---------------------------------------------------------------------------------------------------

func fx() -> Fx:
	return f.arena.fx


## Where a bone is in the world, or a place seen from it (metres for somebody 1.8 m tall, turning with it).
func bone(name_: String, at := Vector3.ZERO) -> Vector3:
	if body.poser == null:
		return f.center()
	var sk := body.poser.sk
	var b := body.poser._find("DEF-" + name_)
	var g := sk.get_bone_global_pose(b)
	var turn := g.basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
	return sk.global_transform * (g.origin + turn * at * tall())


func middle() -> Vector3:
	return bone("spine.001") if body.poser else f.center()


## A place seen from where they stand: left, up, ahead, in metres for somebody 1.8 m tall.
func spot(at: Vector3) -> Vector3:
	return f.global_position + Basis(Vector3.UP, f.facing) * Vector3(-at.x, at.y, -at.z) * tall()


func tall() -> float:
	return body.height / 1.8 * f.size()


func sound(event: String, db := 0.0, pitch := 1.0) -> void:
	Sfx.at(event if event.contains("/") else f.def.noise(event), middle(), db, pitch)


## The body hits the floor.
func thud(much := 1.0, at := Vector3.ZERO) -> void:
	sound("land", 2.0 * much, 1.05 - 0.2 * much)
	fx().dust(spot(at), int(8 + 8 * much))
	body.squash(-0.08 * much)
	for w: Variant in f.arena.views:
		w.shake_at(f.global_position, 0.18 * much)


## Into the world with it, and out again with the next life.
func put(n: Node3D, at: Transform3D) -> Node3D:
	fx().add_child(n)
	n.global_transform = at
	n.reset_physics_interpolation()
	_things.append(n)
	return n


## Lets go of what they hold ("R", "L", "gun" as in idles.gd) or of these nodes: it falls on the floor.
func drop(what: Variant, out := Vector3(0, 0, 0.3)) -> void:
	var list: Array = _carried(what) if what is String else what
	f.empty_handed = true
	for n: Node3D in list:
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		var from := n.global_transform
		var copy := n.duplicate(0) as Node3D
		copy.set_script(null)
		n.visible = false
		_hidden.append([n, 0.0, INF])
		fall(put(copy, from), out)


## Takes their head off, or puts it back: everything on that bone shrinks to nothing.
func head(on: bool) -> void:
	if body.poser:
		body.poser.sk.set_bone_pose_scale(body.poser._find("DEF-head"), Vector3.ONE * (1.0 if on else 0.001))


## Fades the body, 0 solid to 1 gone, and its shadow with it.
func fade(much: float) -> void:
	body.fade(much)
	if much > 0.4 and _shades.is_empty():
		for m: GeometryInstance3D in body.turner.find_children("*", "GeometryInstance3D", true, false):
			_shades.append([m, m.cast_shadow])
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Falls from where it is, lies down flat, and bounces once.
func fall(n: Node3D, out := Vector3.ZERO) -> void:
	var from := n.global_transform
	var size := from.basis.get_scale()
	var way := from.basis.z * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.2 * size.z else Basis(Vector3.UP, f.facing) * Vector3.RIGHT
	var to := from.origin + Basis(Vector3.UP, f.facing) * Vector3(-out.x, 0, -out.z)
	to.y = f.global_position.y + 0.05
	var flat := Basis(Vector3.UP.cross(way), Vector3.UP, way) * Basis(Vector3.BACK, PI * 0.5)
	var a := from.basis.orthonormalized().get_rotation_quaternion()
	var b := flat.orthonormalized().get_rotation_quaternion()
	var secs := sqrt(maxf(from.origin.y - to.y, 0.05) * 2.0 / 22.0)
	var tw := n.create_tween()
	tw.tween_method(func(x: float) -> void:
		var q := a.slerp(b, x)
		var p := from.origin.lerp(to, x)
		p.y = lerpf(from.origin.y, to.y, x * x)
		n.global_transform = Transform3D(Basis(q).scaled(size), p), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void: Sfx.at("sfx/tyler1/axe_fall", to, -14.0, 1.2))
	tw.tween_method(func(x: float) -> void: n.global_position.y = to.y + 0.12 * 4.0 * x * (1.0 - x), 0.0, 1.0, 0.18)
