extends RefCounted
## What fighters do in the menus while nobody needs them: the acts in idle_acts.gd, played on a body. Joints go smoothly through the keys, feet
## stay where they stand unless a key moves that leg, and hands go to a place on the body, not to an angle (idle_limbs.gd).
##   var idles := Idles.new(body)
##   idles.play(0)            and  idles.step()  every frame after the body has moved
##
## An act: {"secs": 3.0, "keys": [[when, pose], ...], "props": [...], "puffs": [...], "hide": [...]}
## A pose is written like in Clip. A joint stays where its last key left it, `null` lets it go back to the stance, and so does the end. Besides joints:
##   "reach_l", "reach_r": [bone, where, fingers, palm, elbow]  the palm at a place seen from a bone ("head", "spine.003", "hips"...), where the fingers
##      point and what the palm looks at. Metres for somebody 1.8 m tall, left +X, up +Y, ahead +Z, turning with that bone. The elbow may be left out.
##   "spin": [turn, pitch, roll] of all of them, "move": [left, up, ahead]    "up": true  both feet are off the floor
## props: {"make": Callable, "bone", "hold", "at", "turn", "size", "times": [[from, to], ...], "path": [[when, at, turn], ...]}    puffs: [when, bone, where, color, how many, how fast]
## For deaths (src/fighter/death.gd): "stays": true  keeps the last pose   "steps": true  jumps from key to key, nothing in between
##   "path": [[when, spin, move, ease], ...]  where all of them goes, apart from the keys; ease "in", "out", "line"    "clip": a ready Clip instead of keys
## hide: "R", "L" what that hand carries, "gun" a gun held by both hands; [what, from, to] only for a while.

const Acts := preload("res://src/ui/idle_acts.gd")
const Limbs := preload("res://src/ui/idle_limbs.gd")
const EXTRA := ["reach_l", "reach_r", "spin", "move", "up"]

static var _ready_made := {} ## fighter -> their acts, worked out.

var body: Body
var holder: Node3D ## What "spin" and "move" turn: the body.
var id := ""
var acts: Array = []
var limbs: SkeletonModifier3D
var now := -1
var _last := -1
var _props: Array = [] ## For each act: its nodes.
var _hidden: Array = []
var _puffed := 0
var slip: float:
	get: return limbs.slip if limbs else 0.0
var short: Dictionary:
	get: return limbs.short if limbs else {}


func _init(body_: Body, id_: String) -> void:
	body = body_
	holder = body_
	id = id_
	acts = _work_out(id)
	if body.poser and not acts.is_empty():
		limbs = Limbs.on(body)
	for a: Dictionary in acts:
		var nodes := []
		for p: Dictionary in a.props:
			var n: Node3D = body.attach(p.make.call(), "DEF-" + str(p.get("bone", "hand.R")), p.get("hold", "blade"), p.get("at", Vector3.ZERO), p.get("turn", Vector3.ZERO), p.get("size", 1.0))
			n.visible = false
			nodes.append(n)
		_props.append(nodes)


static func length(id_: String, i: int) -> float:
	return _work_out(id_)[i].clip.length


static func _raw(id_: String) -> Array:
	return load("res://src/fighter/death_acts.gd").of(id_.trim_prefix("death:")) if id_.begins_with("death:") else Acts.of(id_)


static func _work_out(id_: String) -> Array:
	if _ready_made.has(id_):
		return _ready_made[id_]
	var all := []
	for a: Dictionary in _raw(id_):
		var stays: bool = a.get("stays", false)
		var keys := [[0.0, {}]]
		var more := {}
		for e: String in EXTRA:
			more[e] = [[0.0, null]]
		more.free_l = [[0.0, 0.0]]
		more.free_r = [[0.0, 0.0]]
		var held := {}
		for k: Array in a.get("keys", []) + ([[a.secs, {}], [a.secs + 0.2, {}]] if stays else [[a.secs, null]]):
			if k[1] == null:
				held.clear()
			else:
				for j: String in k[1]:
					if k[1][j] == null:
						held.erase(j)
					else:
						held[j] = k[1][j]
			var pose := {}
			for j: String in held:
				if j not in EXTRA:
					pose[j] = held[j]
			keys.append([k[0], pose, "hold"] if a.get("steps", false) else [k[0], pose])
			for e: String in EXTRA:
				if not (a.has("path") and e in ["spin", "move"]):
					more[e].append([k[0], held.get(e)])
			for s: String in ["l", "r"]:
				var lifts: bool = held.get("up", false) or held.has("leg_" + s) or held.has("shin_" + s) or held.has("foot_" + s)
				more["free_" + s].append([k[0], 1.0 if lifts else 0.0])
		for p: Array in a.get("path", []):
			more.spin.append([p[0], p[1], p[3] if p.size() > 3 else ""])
			more.move.append([p[0], p[2], p[3] if p.size() > 3 else ""])
		if not stays:
			more.spin[-1][1] = more.spin[-2][1] if more.spin[-2][1] != null and fmod(absf(more.spin[-2][1][0]), 360.0) == 0.0 else null # Once round is where they began.
		all.append({"clip": a.clip if a.has("clip") else Clip.make(a.secs + (0.2 if stays else 0.0), keys, {"aims": false, "flow": not a.get("steps", false), "jumps": a.get("steps", false)}), "raw": a, "stays": stays, "more": more, "props": a.get("props", []), "puffs": a.get("puffs", []), "hide": a.get("hide", [])})
	if not id_.begins_with("death:"): # Functions kept until the game closes crash it then.
		_ready_made[id_] = all
	return all


## The one before and after `t` and how far between them: [value, value, 0-1]
static func between(line: Array, t: float) -> Array:
	var i := 0
	while i < line.size() - 2 and t > line[i + 1][0]:
		i += 1
	var x := clampf(inverse_lerp(line[i][0], line[i + 1][0], t), 0.0, 1.0)
	match line[i + 1][2] if line[i + 1].size() > 2 else "":
		"in": x = x * x
		"out": x = 1.0 - (1.0 - x) * (1.0 - x)
		"line": pass
		_: x = smoothstep(0.0, 1.0, x)
	return [line[i][1], line[i + 1][1], x]


## Another one than last time, or this one.
func play(i := -1) -> void:
	_tidy()
	if acts.is_empty():
		return
	if i < 0:
		i = randi() % acts.size()
		if i == _last:
			i = (i + 1) % acts.size()
	_last = i
	now = i
	_puffed = 0
	body.play(acts[i].clip)
	if limbs:
		limbs.begin(acts[i])
	for h: Variant in acts[i].hide:
		var what: String = h if h is String else h[0]
		for n: Node3D in _carried(what):
			_hidden.append([n, 0.0 if h is String else h[1], acts[i].clip.length if h is String else h[2]])


func busy() -> bool:
	return now >= 0


func step() -> void:
	if now < 0:
		return
	var a: Dictionary = acts[now]
	if body.clip != a.clip:
		_tidy()
		return
	var t := body.clip_t
	for i in a.props.size():
		var shows := false
		for w: Array in a.props[i].times:
			shows = shows or (t >= w[0] and t < w[1])
		_props[now][i].visible = shows
		var path: Array = a.props[i].get("path", [])
		if not path.is_empty():
			var k := 0
			while k < path.size() - 2 and t > path[k + 1][0]:
				k += 1
			var x := clampf(inverse_lerp(path[k][0], path[k + 1][0], t), 0.0, 1.0)
			_props[now][i].position = (path[k][1] as Vector3).lerp(path[k + 1][1], x)
			_props[now][i].rotation_degrees = (path[k][2] as Vector3).lerp(path[k + 1][2], x)
	for h: Array in _hidden:
		if is_instance_valid(h[0]):
			h[0].visible = t < h[1] or t >= h[2]
	var tall := Vector3.UP * (body.height * 0.5 if body.poser else 0.0)
	var turn := _mixed(a.more.spin, t)
	var move := _mixed(a.more.move, t) * body.height / 1.8
	var b := Basis(Vector3.UP, deg_to_rad(turn.x)) * Basis(Vector3.RIGHT, deg_to_rad(turn.y)) * Basis(Vector3.BACK, deg_to_rad(turn.z))
	holder.transform = Transform3D(b, tall - b * tall + Vector3(-move.x, move.y, -move.z))
	while _puffed < a.puffs.size() and t >= a.puffs[_puffed][0]:
		_puff(a.puffs[_puffed])
		_puffed += 1


static func _mixed(line: Array, t: float) -> Vector3:
	var m := between(line, t)
	var ends := []
	for v: Variant in [m[0], m[1]]:
		ends.append(Vector3.ZERO if v == null else Vector3(v[0], v[1], v[2]))
	return (ends[0] as Vector3).lerp(ends[1], m[2])


## Everything as it was, also when something else cut the act off.
func _tidy() -> void:
	if now < 0:
		return
	for n: Node3D in _props[now]:
		n.visible = false
	for h: Array in _hidden:
		if is_instance_valid(h[0]):
			h[0].visible = true
	_hidden.clear()
	holder.transform = Transform3D.IDENTITY
	now = -1
	if limbs:
		limbs.end()


func _carried(what: String) -> Array:
	var out := []
	if what == "gun":
		for n in body.poser.sk.get_children():
			if n is SkeletonModifier3D and "piece" in n and is_instance_valid(n.piece) and n.piece.visible:
				out.append(n.piece)
		return out
	for key: String in body.sockets:
		if key.begins_with("DEF-hand." + what):
			for n in body.sockets[key].get_children():
				if n is Node3D and n.visible:
					out.append(n)
	return out


static var _soft: Texture2D


## A little cloud that drifts off.
func _puff(p: Array) -> void:
	if _soft == null:
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color.WHITE)
		g.gradient.set_color(1, Color(1, 1, 1, 0))
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		_soft = g
	var s := body.height / 1.8
	var from := Vector3(p[2].x, p[2].y, p[2].z) * s
	var turn := Basis.IDENTITY
	if body.poser:
		var sk := body.poser.sk
		var b := body.poser._find("DEF-" + p[1])
		var g := sk.get_bone_global_pose(b)
		turn = g.basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
		from = sk.transform * (g.origin + turn * from)
	var ahead := turn * Vector3(0, 0, 1)
	for i in int(p[4]):
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE * 0.16 * s
		q.mesh = mesh
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = _soft
		m.albedo_color = Color(p[3], 0.0)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.model.add_child(q)
		q.position = from
		q.scale = Vector3.ONE * 0.4
		var late := i * 0.05
		var life := randf_range(0.9, 1.4)
		var to := from + (ahead * randf_range(0.6, 1.0) + Vector3(randf_range(-0.25, 0.25), randf_range(0.0, 0.45), 0)) * float(p[5]) * s
		var w := q.create_tween().set_parallel()
		w.tween_property(q, "position", to, life).set_delay(late).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		w.tween_property(q, "scale", Vector3.ONE * randf_range(1.3, 2.2), life).set_delay(late)
		w.tween_property(m, "albedo_color:a", p[3].a, 0.12).set_delay(late)
		w.tween_property(m, "albedo_color:a", 0.0, life - 0.15).set_delay(late + 0.15)
		w.chain().tween_callback(q.queue_free)
