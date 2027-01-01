extends "res://src/roster/parts/guest.gd"
## Vergil from Devil May Cry 5. The model is the owner's (2026-12-31, tools/import/fit_vergil.py), and so is the list of what he can do;
## his things are made in src_art/fighters_c/vergil_props.py.

const Storm := preload("res://src/roster/parts/vergil_storm.gd")
const Hour := preload("res://src/roster/parts/vergil_hour.gd")
const Charge := preload("res://src/roster/parts/vergil_charge.gd")
const Moves := preload("res://src/roster/parts/vergil_moves.gd")
const Hair := preload("res://src/roster/parts/hair.gd")
const TAILS := ["front_R", "front_L", "side_R", "side_L", "hip_R", "hip_L", "back_R", "back_M", "back_L"]
const BLUE := Color("6fb4ff")
const DARK := Color(0.05, 0.035, 0.05, 0.8)
const SFX := "sfx/vergil/"

## The scabbard: how long he has to stand still for it, and what counts as standing still (m/s).
const STILL := 0.12
const RESTS := 0.6
const PARRIED := "PARRIED!"

const CHIP := 1.0 ## The most a parried blow or shot still takes.

const BLINK := 6.0 ## Metres of a dash.

## The string, one after another: damage, and how far a step carries him.
const CUTS := [3.0, 3.0, 3.0, 3.0, 3.0, 4.0, 8.0]
const STEP_FAR := 4.0
const FLOATS := 1.0
const LAUNCH := 1000 ## The step of the basic attack that is the upward cut.
const WAITS := 0.04 ## This far into a cut he waits to see whether the button is let go...
const GATHERS := 0.12 ## ...after that long it is plain that he charges...
const HELD_FOR := 0.5 ## ...and then it is the upward cut that comes.
const RISE := 8.0

const LINE := 16.0
const LINE_DMG := 14.0

const BUZZ := "Monster Energy"
const BUZZ_FOR := 10.0

## Judgement Cut End: when he vanishes, when he is back, and when the blade clicks home, which is when the cuts land.
const STOPS := 0.5
const HOUR_STUN := 1.0 ## From one to the other time stands still for everybody else, and nothing hurts him.
const BACK := 1.0
const SLIDES := 0.12 ## After that long the blade goes in.
const CLICK := STOPS + HOUR_STUN
const HOUR_WIDE := 10.0
const HOUR_DMG := 20.0

## The chair: when the storm comes, how long it lasts, how fast it pushes, and what it does a second.
const SAT := 1.0
const STORM_FOR := 13.0
const PUSH := 6.6
const STORM_DMG := 50.0 / STORM_FOR
const BEAT := 0.5

const _STANCE := {"hips": Vector3(0, -8, 0), "spine": Vector3(2, -3, 0), "chest": Vector3(0, -4, 0), "head": Vector3(0, 14, 0), "arm_r": Vector3(-6, 14, 0), "fore_r": Vector3(34, 0, 0), "arm_l": Vector3(14, 18, 0), "fore_l": Vector3(52, 0, 0),
	"leg_l": Vector3(10, 6, 8), "leg_r": Vector3(-6, 7, 14), "shin_l": Vector3(12, 0, 0), "shin_r": Vector3(10, 0, 0), "hips_at": Vector3(0, -0.015, 0), "fist_l": Vector3(1, 0, 0), "fist_r": Vector3(0.45, 0, 0)}


func setup() -> void:
	guest("VERGIL", "Never walks faster than he has to.", "Brawler", Weight.MEDIUM, BLUE, 1.75, 0.42)
	speed = 3.74
	stance = _STANCE
	gait = {"stride": 1.35, "lean": 1.0, "twist": 3.0, "sway": 1.0, "arm": 9.0, "elbow": 40.0, "spread": 12.0, "tread": 1.0}
	sounds = {"punch": SFX + "cut", "punch_heavy": SFX + "cut_deep", "launch": SFX + "cut_deep", "dash": SFX + "shadow", "whoosh": SFX + "swing"}
	for i in CUTS.size():
		attack.append(_cut(i))
	_up = _rising()
	special = Move.new("Auto-Parry", "While you stand still on the ground and don't attack, your scabbard parries every blow and every shot by itself: each does 1 damage at most. Grabs and whatever keeps burning get through. You only ever walk at a gentle pace, but your dash is a short teleport through the shadows.").with({"passive": true, "icon": "AUTO"})
	trick = _distant()
	power = _final_hour()
	gadget = _drink()
	ult = Arts.ult(_have_a_seat())


var _up: Move


## The sabre is there twice, once in the hand and once in the scabbard; only one of them shows.
func dress(f: Fighter, body: Body) -> void:
	f.set_meta("saber", body.attach("vergil_saber", "DEF-hand.R", "blade", Vector3(0, 0, 0.02)))
	var sheath := body.attach("vergil_scabbard", "DEF-hand.L", "blade", Vector3(0, 0.02, 0.1), Vector3(32, 180, 0))
	var home := body.attach("vergil_saber", "DEF-hand.L", "blade")
	home.reparent(sheath, false)
	home.position = Vector3(0, 0, -0.09)
	f.set_meta("home", home)
	var can := body.attach("vergil_can", "DEF-hand.R", "blade", Vector3(0, 0, 0.03))
	can.visible = false
	f.set_meta("can", can)
	_draw(f, false)
	var coat := Hair.grow(f, body, TAILS.map(func(n: String) -> String: return "coat_" + n), "DEF-hips", [["DEF-thigh.L", "DEF-shin.L", 0.1], ["DEF-thigh.R", "DEF-shin.R", 0.1]])
	coat.hold = [90.0, 16.0] # Heavy leather.
	coat.sag = 0.3
	coat.most = deg_to_rad(65.0)


const BLADE := 0.32


## How many metres of the blade are still out of the scabbard, while he slides it in.
static func _out(f: Fighter, much: float) -> void:
	f.get_meta("home").position.z = -0.09 - much


static func _draw(f: Fighter, out: bool) -> void:
	f.get_meta("saber").visible = out
	f.get_meta("home").visible = not out


# --- The scabbard ----------------------------------------------------------------------------------------------------

## Whether it would parry right now. Every machine can tell.
static func guards(f: Fighter) -> bool:
	return f.alive() and f.state == Fighter.S.FREE and f.cast == null and f.dodge_t <= 0.0 and float(f.mem.get("still", 0.0)) >= STILL and not (f.flag("frozen") or f.flag("stopped") or f.flag("helpless") or f.flag("limp") or f.flag("afraid"))


## The host. Blows and shots of any kind; not a grab, nor what only takes health bit by bit, nor what waited for time to go on.
func endures(f: Fighter, h: Dictionary, d: float) -> float:
	if int(h.a) < 0 or h.a == f.seat or float(h.get("h", 0.0)) > 0.0 or h.get("q", false) or h.has("kept") or h.get("how", "") == "map" or h.get("t", "") == "venged" or not guards(f):
		return d
	h.k = Vector3.ZERO
	h.st = 0.0
	h.n = 0 # Or an ultimate would still make him flinch, and the next blow would get through.
	h.snd = SFX + "parry"
	h.w = PARRIED
	for key in ["b", "o", "e", "t"]:
		h.erase(key)
	return minf(d, CHIP)


const _PARRY_A := {"arm_l": [92, -18], "fore_l": 62, "chest": [4, -22], "head": [0, 24, 0]}
const _PARRY_B := {"arm_l": [70, 38], "fore_l": 74, "chest": [2, 20], "head": [0, -14, 0]}
static var _PARRIES := [Clip.make(0.34, [[0.0, _PARRY_A], [0.16, _PARRY_A], [0.34, {}]]), Clip.make(0.34, [[0.0, _PARRY_B], [0.16, _PARRY_B], [0.34, {}]])]


func took(f: Fighter, h: Dictionary) -> void:
	if h.get("w", "") != PARRIED or not f.alive():
		return
	f.mem.side = 1 - int(f.mem.get("side", 0))
	f.body.play(_PARRIES[f.mem.side])
	f.body.flash(BLUE, 0.45) # In place of the white of somebody who is hurt.
	var by := f.arena.by_seat(h.a)
	var way := ((by.center() - f.center()) * Vector3(1, 0, 1)).normalized() if by else -f.global_basis.z
	var at := f.center() + way * 0.65 + Vector3.UP * 0.2
	f.arena.fx.sparks(at, way, Color(1.0, 0.8, 0.45), 12, 9.0)
	f.arena.fx.light(at, BLUE, 3.0, 4.0, 0.1)


# --- The dash --------------------------------------------------------------------------------------------------------

## Every machine: through the shadows instead of over the floor. Only his own moves him; the others are told where he is as always.
func dodges(f: Fighter, dir: Vector3) -> bool:
	var from := f.global_position
	if f.is_local:
		var way := dir * BLINK * f.stat("nimble")
		for i in 3: # Over what he could step on anyway, and along walls.
			f.global_position.y += Fighter.climb(f, way, Fighter.STEP)
			var hit := f.move_and_collide(way)
			if hit == null:
				break
			way = hit.get_remainder().slide(hit.get_normal())
		f.velocity = Vector3(0, maxf(f.velocity.y, 0.0), 0)
		_there(f)
	var to := f.global_position if f.is_local else from + dir * BLINK
	_shadow(f, from, to)
	return true


## Wherever he is now, he didn't glide there.
static func _there(f: Fighter) -> void:
	f._net_pos = f.global_position
	f._net_vel = Vector3.ZERO
	f._fall = 0.0
	f.reset_physics_interpolation()


static func _shadow(f: Fighter, from: Vector3, to: Vector3) -> void:
	var fx := f.arena.fx
	var up := Vector3.UP * f.def.height * 0.5
	fx.smoke(from + up, 0.8, DARK, 16, 0.55)
	fx.smoke(to + up, 0.7, DARK, 12, 0.45)
	var n := int(from.distance_to(to) / 0.8)
	for i in n: # Low over the floor, all the way.
		fx.burst(from.lerp(to, (i + 1.0) / (n + 1.0)) + Vector3.UP * 0.25, {"count": 5, "speed": 0.8, "color": DARK, "add": false, "size": 0.55, "life": 0.4, "gravity": -0.6, "box": 0.3, "grow": 1.4})
	fx.burst(to + up, {"count": 10, "speed": 3.0, "color": BLUE, "size": 0.05, "life": 0.35, "gravity": 0.0, "box": 0.4})
	Sfx.at(SFX + "shadow", to + up)


# --- The sabre -------------------------------------------------------------------------------------------------------

const LABEL := "Yamato"
const INFO := "Tap: seven fast cuts, each a step toward whoever you aim at. For a second after a hit neither of you falls. Hold: he puts his hand on the hilt and gathers himself, and after half a second he dashes in with a cut upward that takes both of you into the air: they are stunned for longer, and move at half speed until they land."

## Out of tools/import/vergil_moves.py.
static func _clip(key: String, fields := {}) -> Clip:
	var keys: Array = Moves.CLIPS[key]
	return Clip.make(keys[-1][0], keys, fields)


static var _charge := _clip("charge", {"aims": false})
static var _charge_walks := _walks(_charge)
static var _home := _clip("home", {"aims": false})


## The same for the upper body alone: his legs walk.
static func _walks(c: Clip) -> Clip:
	var keys := c.keys.map(func(k: Array) -> Array:
		var p := {}
		for j: String in k[1]:
			if not Poser.LOWER.has(j):
				p[j] = k[1][j]
		return [k[0], p, k[2]])
	return Clip.make(c.length, keys, {"aims": c.aims})


## A tap is a cut. As long as the button stays down he waits with it, and _count_hold makes the upward cut of it.
func _cut(i: int) -> Move:
	var last := i == CUTS.size() - 1
	var secs := 0.52 if last else 0.24
	var hits := 0.13 if last else 0.09
	return Move.new(LABEL, INFO).time(secs, 0.4 if last else 0.17).with({"reach": 2.7, "icon": "YAMATO", "walk": 0.6, "semi": true, "hold": WAITS, "hold_max": 1.0, "anim": _clip("cut%d" % i)}) \
		.during(0.0, secs, func(c: Cast, _dt: float) -> void:
			var body := c.f.body
			if not c.released and c.t >= WAITS:
				_gathers(c, c.t + c.charge * c.move.hold_max)
			elif c.released and c.t >= WAITS and not c.data.has("go"):
				c.data.go = true
				if body.clip == _charge or body.clip == _charge_walks:
					body.play(c.move.anim)
				_go(c, i)
			if body.clip == c.move.anim:
				body.clip_t = c.t) \
		.at(hits, func(c: Cast) -> void:
			c.melee({"dmg": CUTS[i], "reach": 2.8, "arc": 130.0, "height": 2.6, "knock": 10.5 if last else 1.2, "lift": 0.3 if last else 0.05, "stun": 0.4 if last else 0.15, "tag": "cut", "flurry": not last}))


## Every machine, every tick while the button is down.
static func _gathers(c: Cast, held: float) -> void:
	if held < GATHERS:
		return
	var f := c.f
	var body := f.body
	if not c.data.has("gathers"):
		c.data.gathers = true
		c.sound("gather")
	var want := _charge_walks if Vector2(f.velocity.x, f.velocity.z).length() > 0.6 else _charge
	if body.clip != want:
		var at := body.clip_t if body.clip == _charge or body.clip == _charge_walks else 0.0
		body.play(want)
		body.clip_t = at
	if held > GATHERS + 0.1 and f.get_meta("saber").visible: # His hand is at the scabbard by now.
		_draw(f, false)
		c.sound("click", -6.0, 1.2)
	Charge.keep(f, held)


## The cut is on its way: the step, the sound, and what the blade leaves in the air.
static func _go(c: Cast, i: int) -> void:
	var f := c.f
	var last := i == CUTS.size() - 1
	_draw(f, true)
	_step(c)
	c.sound("swing", 0.0 if last else -3.0, 0.8 if last else 1.0 + 0.04 * i)
	if i == 5:
		_pierce(c)
		return
	BladeArc.cut(f, Moves.WAYS["cut%d" % i], {"late": maxf((0.1 if last else 0.056) - c.t, 0.0), "long": 1.35 if last else 1.15, "secs": 0.06 if last else 0.05, "stays": 1.5 if last else 1.0})
	if last:
		f.body.ghost(c.fx(), BLUE, 0.3)
		c.fx().dust(f.global_position, 8)


## The thrust: one needle of light, and the air it pushes aside.
static func _pierce(c: Cast) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var from := c.f.muzzle(0.6, 0.0)
	var way := c.aim()
	for k: Array in [[0.05, 3.1, Color(2.2, 2.6, 3.2), 0.12], [0.14, 2.7, Color(0.25, 0.55, 1.3), 0.2]]:
		_needle(c.fx(), from + way * 1.3, way, k[1], k[0], k[2], k[3])
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.9
		t.outer_radius = 1.0
		var m := _bright(c.fx(), t, Color(0.3, 0.6, 1.3))
		m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), from + way * (0.8 + 0.65 * i))
		m.scale = Vector3(0.05, 0.2, 0.05)
		m.reset_physics_interpolation()
		var wide := 0.42 - 0.1 * i
		var tw := m.create_tween().set_parallel()
		tw.tween_property(m, "scale", Vector3(wide, 0.05, wide), 0.18).set_delay(0.02 * i).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m.material_override, "albedo_color", Color.BLACK, 0.2)
		tw.chain().tween_callback(m.queue_free)


static func _bright(fx: Node3D, mesh: Mesh, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(m)
	return m


static var _ball: SphereMesh


## A line of light that is thickest in the middle and runs out at both ends.
static func _needle(fx: Node3D, at: Vector3, way: Vector3, long: float, thick: float, color: Color, secs: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radial_segments = 8
		_ball.rings = 10
	var m := _bright(fx, _ball, color)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), at)
	m.scale = Vector3(thick, long * 0.6, thick)
	m.reset_physics_interpolation()
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(0.001, long * 1.15, 0.001), secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m.material_override, "albedo_color", color * 0.3, secs)
	tw.chain().tween_callback(m.queue_free)


## The cut itself, across whoever it went through.
static func _opens(f: Fighter, v: Fighter, key: String) -> void:
	var way := Vector3(0.0, 0.0, 1.0)
	if Moves.WAYS.has(key): # The way the point went in the middle of it.
		var w: Array = Moves.WAYS[key]
		var n := w.size() / 6 / 2
		way = Vector3(w[n * 6 + 9] - w[n * 6 - 3], w[n * 6 + 10] - w[n * 6 - 2], 0.0)
	way = Basis(Vector3.UP, f.intent.yaw + PI) * way.normalized()
	var at := v.center() + (f.center() - v.center()).normalized() * v.radius() * 0.8
	var big := key == "rise" or key == "cut6"
	_needle(f.arena.fx, at, way, 1.5 if big else 1.05, 0.045 if big else 0.03, Color(2.2, 2.6, 3.2), 0.2)
	_needle(f.arena.fx, at, way, 1.3 if big else 0.9, 0.13 if big else 0.08, Color(0.2, 0.5, 1.3), 0.26)
	f.arena.fx.burst(at, {"count": 14 if big else 7, "dir": way, "spread": 22.0, "speed": 11.0 if big else 8.0, "color": Color(1.0, 1.7, 3.2), "size": 0.03, "stretch": 7.0, "life": 0.25, "gravity": 4.0})


## A step toward whoever he aims at, up or down as well.
static func _step(c: Cast) -> void:
	if not c.mine():
		return
	var v := c.target
	if not is_instance_valid(v) or not v.alive():
		c.dash(c.flat() * 1.2 / 0.1, 0.1, false)
		return
	var to := v.global_position - c.f.global_position
	if to.length() > STEP_FAR + 3.2:
		c.dash(c.flat() * 1.6 / 0.1, 0.1, false)
		return
	var flat := to * Vector3(1, 0, 1)
	var go := flat.normalized() * clampf(flat.length() - c.f.radius() - v.radius() - 0.45, 0.0, STEP_FAR)
	if absf(to.y) > 0.5 and (not c.f.grounded() or not v.grounded()):
		go.y = clampf(to.y, -STEP_FAR, STEP_FAR)
	if go.length() > 0.05:
		c.dash(go / 0.1, 0.1, false)


## Out of the crouch he has gathered himself in: forward with the hand on the hilt, and then everything goes up after the blade.
func _rising() -> Move:
	return Move.new(LABEL, INFO).time(0.8, 0.5).with({"reach": 4.0, "icon": "YAMATO", "walk": 0.6, "semi": true, "anim": _clip("rise", {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			_draw(c.f, false)
			c.sound("draw", -5.0, 1.5)
			c.fx().dust(c.f.global_position, 8)
			c.fx().light(c.f.center(), BLUE, 4.0, 5.0, 0.15)
			c.lunge(3.6, 0.14)) \
		.every(0.02, 0.045, 3, func(c: Cast, _i: int) -> void: c.f.body.ghost(c.fx(), BLUE, 0.28)) \
		.during(0.0, 0.8, func(c: Cast, _dt: float) -> void:
			if c.f.body.clip == c.move.anim:
				c.f.body.clip_t = c.t) \
		.at(0.12, func(c: Cast) -> void:
			_draw(c.f, true)
			c.sound("swing", 1.0, 0.72)
			BladeArc.cut(c.f, Moves.WAYS.rise, {"late": 0.01, "long": 1.35, "secs": 0.085, "stays": 1.9, "leans": 0.0})
			BladeArc.cut(c.f, Moves.WAYS.rise, {"late": 0.05, "long": 1.75, "secs": 0.1, "stays": 1.5, "leans": 0.0, "color": Color(0.1, 0.22, 0.6)})) \
		.at(0.17, func(c: Cast) -> void:
			var at := c.f.global_position
			c.fx().dust(at, 12)
			c.fx().burst(at + c.flat() * 0.8 + Vector3.UP * 0.3, {"count": 26, "dir": Vector3.UP, "spread": 9.0, "speed": 15.0, "color": Color(0.8, 1.5, 3.2), "size": 0.035, "stretch": 12.0, "life": 0.42, "gravity": 6.0, "box": 0.6}) # What the blade tears up with it.
			c.fx().light(at + Vector3.UP * 1.4, BLUE, 5.0, 6.0, 0.18)
			for v in c.melee({"dmg": RISE, "reach": 3.0, "arc": 110.0, "height": 2.6, "knock": 16.5, "lift": 1.0, "dir": c.flat() * 0.1, "slot": 1, "tag": "rise", "sound": SFX + "cut_deep"}):
				if v != c.arena.bystander and not c.data.has("v"):
					c.data.v = v) \
		.every(0.24, 0.07, 3, func(c: Cast, _i: int) -> void: c.f.body.ghost(c.fx(), BLUE, 0.22)) \
		.during(0.2, 0.62, func(c: Cast, dt: float) -> void: # Up along with them.
			if not c.mine() or not c.data.has("v") or not is_instance_valid(c.data.v) or c.data.v.state != Fighter.S.LAUNCHED:
				return
			var to: Vector3 = c.data.v.global_position - c.f.global_position
			var flat := to * Vector3(1, 0, 1)
			var go := flat.normalized() * clampf((flat.length() - 1.3) * 8.0, -4.0, 9.0) + Vector3.UP * clampf(to.y * 14.0, -6.0, 22.0)
			c.dash(go if absf(go.y) > 0.02 else go + Vector3.UP * 0.02, dt * 1.5, false))


func pick(f: Fighter, slot: int, step: int) -> Move:
	return _up if slot == 0 and step >= LAUNCH else super(f, slot, step)


## Every machine: whoever was cut and he himself hang in the air.
func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super(f, v, tag)
	if tag != "cut" and tag != "rise":
		return
	_opens(f, v, "rise" if tag == "rise" else "cut%d" % (f.cast.step % CUTS.size() if f.cast and f.cast.slot == 0 else 0))
	var secs := FLOATS + (0.5 if tag == "rise" else 0.0) # The way up is not part of the second.
	for one: Fighter in [f, v]:
		if one.alive() and not one.flag("anchored"):
			one.buff("afloat", secs, {"fall": 0.0, "hung": one == v}) # They only move at half speed up there, and can jump or dash out of it.
	if tag == "rise" and v.alive() and not v.flag("anchored"):
		v.buff("uplifted", 5.0, {}) # Half speed until they land (see Fighter).
	if tag == "cut" and v.is_local and v.state == Fighter.S.LAUNCHED:
		v.velocity = v.velocity * 0.2 + Vector3.UP * maxf(-v.velocity.y, 0.0) * 0.2


## His own machine: how long the button has been down, by the match clock, because his own stands still for a moment with every hit.
## Every half second of holding brings the cut, once. If he can't do it just then (stunned, in another move), it comes as soon as he can.
func _count_hold(f: Fighter) -> void:
	if not f.intent.held & Intent.ATTACK or not f.alive():
		f.mem.erase("since")
		return
	var since: float = f.mem.get_or_add("since", f.arena.clock)
	if f.arena.clock - since < HELD_FOR or f.state != Fighter.S.FREE or f.flag("frozen") or f.flag("stopped") or (f.cast and f.cast.slot != 0) or f.dodge_t > 0.0:
		return
	f.mem.since = INF # Once for each time it is held down.
	f.arena.cast_move.rpc(f.seat, 0, LAUNCH, f.global_position, f.intent.yaw, f.intent.pitch, f.target.seat if is_instance_valid(f.target) else -1, randi())


# --- Distant Slash ---------------------------------------------------------------------------------------------------

func _distant() -> Move:
	var set_ := {"hips_at": [0, -0.14, 0], "spine": [10, -14], "chest": [8, -40], "head": [-14, 52], "arm_r": [30, -46], "fore_r": 96, "arm_l": [6, 14], "fore_l": 70, "leg_l": [36, 8], "shin_l": 48, "leg_r": [-22, 10], "shin_r": 26, "foot_r": 16}
	var out := {"hips_at": [0, -0.16, 0.06], "spine": [12, 10], "chest": [6, 40], "head": [-12, -44], "arm_r": [94, 74], "fore_r": 2, "arm_l": [-10, 24], "fore_l": 60, "leg_l": [44, 8], "shin_l": 52, "leg_r": [-28, 10], "shin_r": 20, "foot_r": 24}
	return Move.new("Distant Slash", "One cut along a line of %d metres. You appear next to the last one it hits." % int(LINE)) \
		.time(0.55, 0.38).with({"cooldown": 7.0, "reach": LINE - 1.0, "icon": "SLASH", "walk": 0.5, "anim": Clip.make(0.55, [[0.0, set_], [0.15, set_], [0.2, out, "in"], [0.38, out], [0.55, {}]])}) \
		.at(0.0, func(c: Cast) -> void: c.sound("draw", -4.0, 1.3)) \
		.at(0.17, func(c: Cast) -> void:
			_draw(c.f, true)
			var from := c.f.muzzle(0.4, 0.0)
			var way := (c.arena.aim_point(c.f, LINE) - from).normalized()
			var hit := c.line({"from": from, "dir_line": way, "length": LINE, "width": 0.9, "dmg": LINE_DMG, "knock": 5.0, "lift": 0.2, "stun": 0.4, "melee": false, "tag": "line", "sound": SFX + "cut_deep"})
			c.sound("distant")
			_rift(c, from, c.data.line_end)
			if not c.mine():
				return
			var last: Fighter = null
			for v in hit:
				if v != c.arena.bystander and (last == null or (v.center() - from).dot(way) > (last.center() - from).dot(way)):
					last = v
			if last:
				c.data.last = last) \
		.at(0.23, func(c: Cast) -> void:
			var v: Fighter = c.data.get("last")
			if not c.mine() or not is_instance_valid(v):
				return
			var back := ((c.f.global_position - v.global_position) * Vector3(1, 0, 1)).normalized()
			var to := v.global_position + back * (v.radius() + c.f.radius() + 0.4)
			if c.arena.wall_between(v.center(), to + Vector3.UP * 1.0) or (v.grounded() and c.arena.ray(to + Vector3.UP * 0.6, to + Vector3.DOWN * 1.2).is_empty()):
				to = v.global_position # Too narrow there, or no floor.
			c.arena.tell.rpc(c.f.seat, "follow", to + Vector3.UP * 0.03, c.f.global_position))


## The cut itself: a thin bright line that opens and closes.
static func _rift(c: Cast, from: Vector3, to: Vector3) -> void:
	var b := c.fx().beam(from, to, BLUE, 0.07, 0.3)
	b.scale.x = 0.02
	c.fx().beam(from, to, Color.WHITE, 0.025, 0.4)
	var n := int(from.distance_to(to) / 1.6)
	for i in n:
		c.fx().burst(from.lerp(to, (i + 0.5) / n), {"count": 3, "speed": 2.4, "color": BLUE, "size": 0.05, "life": 0.4, "gravity": 0.0})


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	if what == "follow" and f.alive():
		f.global_position = a
		f.velocity = Vector3.ZERO
		f._dash_left = 0.0
		f.stand_up()
		_there(f)
		_shadow(f, b, a)


# --- The drink -------------------------------------------------------------------------------------------------------

func _drink() -> Move:
	var up := {"arm_r": [31, -58], "fore_r": [86, 3, 0], "fist_r": 0.8, "chest": [0, 6], "head": [14, -10, 0]}
	var sip := {"arm_r": [67, -4], "fore_r": [108, 35, 0], "fist_r": 0.8, "chest": [-6, 0], "spine": [-3, 0], "head": [-14, -4, 0]}
	return Move.new("Drink Monster Energy", "Opens a can of white Monster and takes a sip. For %d seconds your dash recharges twice as fast." % int(BUZZ_FOR)) \
		.time(1.3, 1.1).with({"cooldown": 18.0, "reach": 40.0, "icon": "MNSTR", "walk": 0.6, "light": true, "anim": Clip.make(1.3, [[0.0, {}], [0.2, up], [0.45, up], [0.62, sip], [1.0, sip], [1.3, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			_draw(c.f, false)
			c.f.get_meta("can").visible = true) \
		.at(0.3, func(c: Cast) -> void:
			c.sound("can_open")
			c.fx().burst(c.f.get_meta("can").global_position + Vector3.UP * 0.07, {"count": 10, "dir": Vector3.UP, "spread": 40.0, "speed": 2.0, "color": Color(1, 1, 1, 0.7), "add": false, "size": 0.05, "life": 0.4, "gravity": 4.0})) \
		.at(0.72, func(c: Cast) -> void:
			c.sound("sip")
			c.voice("power")
			c.f.buff(BUZZ, BUZZ_FOR, {})
			c.fx().burst(c.f.center(), {"count": 18, "speed": 2.4, "color": BLUE, "size": 0.07, "life": 0.6, "gravity": -2.0, "box": 0.5})) \
		.during(0.0, 1.3, func(c: Cast, _dt: float) -> void: # Upright whatever the arm does, and tipped for the sip.
			var can: Node3D = c.f.get_meta("can")
			var tip := smoothstep(0.45, 0.62, c.t) - smoothstep(1.0, 1.2, c.t)
			can.global_basis = Basis(Vector3.UP, c.f.facing) * Basis(Vector3.RIGHT, tip * 1.15) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * c.f.size())) \
		.after(func(c: Cast) -> void: c.f.get_meta("can").visible = false)


# --- Final Hour ------------------------------------------------------------------------------------------------------

const HELD := "judged" ## The buff of whoever time stands still for.


static func _time_goes_on(c: Cast) -> void:
	c.f.mem.erase("stop")
	for v in c.arena.fighters:
		v.unbuff(HELD)
		v.unbuff("hour%d" % c.f.seat)


## Who stands in the dome. Every machine can tell.
static func _inside(c: Cast, v: Fighter) -> bool:
	return is_instance_valid(c.data.get("look")) and v.center().distance_to(c.data.look.global_position) <= HOUR_WIDE


## A dome of HOUR_WIDE. Time stands still for everybody in the match until the blade is home, with the clock and whoever is on their way back. It ends nothing: whatever they were doing goes on from there. Only then the cuts land, on whoever is in it by then.
func _final_hour() -> Move:
	var low := {"hips_at": [0, -0.2, 0], "hips": [8, -10, 0], "spine": [16, -12], "chest": [10, -38], "head": [-20, 50], "arm_r": [30, -50], "fore_r": 100, "arm_l": [10, 10], "fore_l": 76, "leg_l": [50, 8], "shin_l": 64, "leg_r": [-26, 10], "shin_r": 32, "foot_r": 18}
	var rush := low.merged({"spine": [26, 0], "chest": [14, -20]}, true)
	var knee := {"hips_at": [0, -0.44, 0], "leg_l": [84, 8], "shin_l": 88, "foot_l": 0, "leg_r": [-8, 10], "shin_r": 92, "foot_r": 40} # Down on the right one.
	var waits := low.merged(knee, true).merged({"hips": [0, -10, 0], "spine": [10, -10], "chest": [8, -30], "head": [-10, 36]}, true)
	# The angles of the right arm are worked out so that the hand is at the hilt.
	var bare := {"hips_at": [0, -0.04, 0], "spine": [8, 12], "chest": [6, 26], "head": [8, -20, 0], "arm_l": [0, -8], "fore_l": 70, "arm_r": [95, -50], "fore_r": 0, "fist_r": 0.9}.merged(knee, true)
	var home := bare.merged({"arm_r": [64, -41], "fore_r": 1, "head": [18, -14, 0]}, true)
	var end := CLICK + 0.35
	return Move.new("Judgement Cut End", "\"You shall die.\" You dash in and go down on one knee. Half a second after you began, you vanish and leave a dome %d metres wide each way with your cuts hanging in it. Time stops for everybody else for %d second, the match clock too; whatever they were doing goes on afterwards. Then your blade is back in its scabbard, and all of the cuts land at once on whoever is inside the dome: %d damage. Nothing can hurt you during that second." % [int(HOUR_WIDE), int(HOUR_STUN), int(HOUR_DMG)]) \
		.time(end, CLICK + 0.1).with({"cooldown": 26.0, "reach": 7.0, "icon": "JCE", "walk": 0.0, "turn": false, "tough": true, "no_dodge": true, "hover": true,
			"anim": Clip.make(end, [[0.0, low], [0.04, rush, "in"], [0.18, rush], [0.28, waits], [STOPS, waits], [BACK - 0.1, bare], [BACK + SLIDES, bare], [CLICK - 0.08, home, "line"], [CLICK, home], [end, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("die")
			c.dash(c.flat() * 4.0 / 0.16, 0.16, false)) \
		.at(0.2, func(c: Cast) -> void: # Down on his knee, and everybody can see how far it will go.
			c.fx().dust(c.f.global_position, 8)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.08, HOUR_WIDE, BLUE, STOPS - 0.2)) \
		.at(0.34, func(c: Cast) -> void:
			c.sound("draw")) \
		.at(STOPS, func(c: Cast) -> void:
			c.sound("time_stop")
			_shadow(c.f, c.f.global_position, c.f.global_position)
			c.f.body.visible = false
			c.data.at = c.f.global_position
			c.data.look = Hour.open(c, c.f.global_position, HOUR_WIDE, CLICK - STOPS)
			c.f.mem.stop = c.arena.clock + HOUR_STUN
			TimeStop.begin(c.f, HOUR_STUN)
			for v in c.arena.fighters:
				if v == c.f or not v.alive():
					continue
				v.buff(HELD, HOUR_STUN, {"stopped": true, "frozen": true})
			if c.mine():
				c.f.safe = HOUR_STUN
				c.arena.whack(c.f, c.f.center(), HOUR_WIDE, {"dmg": HOUR_DMG})) \
		.during(STOPS + 0.02, CLICK, func(c: Cast, _dt: float) -> void: # Blue for as long as they are in there.
			var mark := "hour%d" % c.f.seat
			for v in c.arena.enemies(c.f):
				if not _inside(c, v):
					v.unbuff(mark)
				elif not v.has_buff(mark):
					v.buff(mark, CLICK - c.t + 0.1, {"color": BLUE})) \
		.every(STOPS + 0.05, 0.08, 6, func(c: Cast, i: int) -> void: c.sound("swing", -5.0, 0.8 + 0.05 * i)) \
		.at(BACK, func(c: Cast) -> void:
			c.f.body.visible = true
			_draw(c.f, false)
			_out(c.f, BLADE)
			_shadow(c.f, c.f.global_position, c.f.global_position)) \
		.at(BACK + SLIDES, func(c: Cast) -> void: c.sound("sheathe", 0.0, 1.5)) \
		.during(BACK, CLICK, func(c: Cast, _dt: float) -> void: _out(c.f, BLADE * clampf(inverse_lerp(CLICK - 0.08, BACK + SLIDES, c.t), 0.0, 1.0))) \
		.at(CLICK, func(c: Cast) -> void:
			_time_goes_on(c) # First, or the host would put the cuts by.
			if not c.mine():
				return
			for v in c.arena.enemies(c.f):
				if _inside(c, v):
					c.hit(v, {"key": "cuts", "dmg": HOUR_DMG, "knock": 0.0, "stun": 0.0, "melee": false, "tag": "final", "sound": "", "dir": v.global_position - c.f.global_position})) \
		.at(CLICK, func(c: Cast) -> void:
			_out(c.f, 0.0)
			c.sound("click", 2.0)
			c.fx().light(c.f.center(), BLUE, 5.0, 8.0, 0.2)
			Hour.close(c.data.get("look"))) \
		.after(func(c: Cast) -> void:
			c.f.body.visible = true
			_out(c.f, 0.0)
			_time_goes_on(c)
			if c.t < CLICK:
				Hour.close(c.data.get("look")))


# --- Have a Seat -----------------------------------------------------------------------------------------------------

func _have_a_seat() -> Move:
	var sit := {"hips_at": [0, -0.5, -0.09], "hips": [-6, 0, 0], "spine": [-4, 0], "chest": [-4, 0], "head": [2, 0, 0], "leg_l": [84, 10], "leg_r": [84, 14], "shin_l": 82, "shin_r": 82, "foot_l": 0, "foot_r": 0, "arm_l": [24, 14], "fore_l": 68, "arm_r": [24, 14], "fore_r": 72, "fist_r": 0.5}
	var glance := sit.merged({"head": [16, -16, 0], "arm_r": [44, -18], "fore_r": 92}, true) # At his watch.
	var end := SAT + STORM_FOR
	var keys := [[0.0, {}], [0.35, sit], [2.8, sit, "line"], [3.2, glance], [4.6, glance, "line"], [5.0, sit], [7.6, sit, "line"], [8.0, glance], [9.0, glance, "line"], [9.4, sit], [end - 0.3, sit, "line"], [end, {}]]
	return Move.new("Plastic Chair", "Sits down in a plastic chair. Nothing can move you while you sit, but blows still hurt. After a second a storm takes the whole arena for %d seconds: it pushes everybody else the way your back is turned, and wears them down." % int(STORM_FOR)) \
		.time(end, end).with({"reach": 30.0, "icon": "CHAIR", "walk": 0.0, "turn": false, "tough": true, "no_dodge": true, "air": false, "anim": Clip.make(end, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			_draw(c.f, false)
			c.f.buff("seated", end, {"anchored": true, "tough": true, "root": true})
			c.f.velocity = Vector3.ZERO
			c.data.spot = c.f.global_position
			c.data.way = -c.flat() # Where his back is, and it stays that way.
			var chair := Kit.model("vergil_chair")
			c.arena.fx.add_child(chair)
			chair.global_position = c.f.global_position
			chair.rotation.y = atan2(-c.data.way.x, -c.data.way.z)
			chair.scale = Vector3.ONE * c.f.size()
			chair.reset_physics_interpolation()
			c.data.chair = chair
			c.sound("chair")
			c.data.song = Kit2.jam(c, "music/ult_vergil", end - 0.7, true)) \
		.at(SAT, func(c: Cast) -> void: c.data.storm = Storm.begin(c, c.data.way, STORM_FOR)) \
		.during(0.0, end, func(c: Cast, _dt: float) -> void:
			if c.mine(): # Whatever drags at him, there he sits.
				c.f.global_position = c.data.spot
				c.f.velocity = Vector3.ZERO) \
		.during(SAT, end, func(c: Cast, dt: float) -> void: Storm.push(c, c.data.way * PUSH, dt)) \
		.every(SAT + BEAT, BEAT, int(STORM_FOR / BEAT), func(c: Cast, i: int) -> void:
			if c.mine():
				for v in c.arena.enemies(c.f):
					c.hit(v, {"key": "storm%d" % i, "dmg": STORM_DMG * BEAT, "knock": 0.0, "stun": 0.0, "melee": false, "quiet": true, "flurry": true, "sound": "", "tag": "storm", "dir": c.data.way})) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("seated")
			Storm.end(c.data.get("storm"))
			if is_instance_valid(c.data.get("song")) and c.t < end - 0.1: # Knocked out of his chair: no song without him.
				c.data.song.queue_free()
			if is_instance_valid(c.data.get("chair")):
				c.data.chair.queue_free())


# --- Always ----------------------------------------------------------------------------------------------------------

func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var flat := Vector2(f.velocity.x, f.velocity.z).length()
	f.mem.still = float(f.mem.get("still", 0.0)) + dt if f.grounded() and flat < RESTS and f.cast == null and f.state == Fighter.S.FREE else 0.0
	if f.has_buff(BUZZ): # Twice as fast.
		f.dodge_wait = maxf(f.dodge_wait - dt, 0.0)
	if f.is_local:
		_count_hold(f)
	_puts_away(f, dt)


const FINDS := 0.24 ## Into the sheathing: the point is in the mouth of the scabbard...
const SNAPS := 0.5 ## ...and the guard is home.


## Back into the scabbard, a moment after the last cut.
static func _puts_away(f: Fighter, dt: float) -> void:
	var body := f.body
	if f.cast:
		if f.mem.has("away"): # Something else to do.
			f.mem.erase("away")
			_out(f, 0.0)
		f.mem.bare = 0.4 if f.cast.slot in [0, 2] else 0.0
		return
	if f.grounded() and Vector2(f.velocity.x, f.velocity.z).length() > 0.8 and body.clip and body.clip.legs and f.def.attack.any(func(m: Move) -> bool: return m.anim == body.clip):
		body.stop() # He walks on: no more standing in the last cut.
	f.mem.bare = float(f.mem.get("bare", 0.0)) - dt
	if f.mem.bare <= 0.0 and f.get_meta("saber").visible and not f.mem.has("away"):
		f.mem.away = 0.0
		if f.state == Fighter.S.FREE:
			body.play(_home)
		else:
			f.mem.away = SNAPS # No time for that.
	if not f.mem.has("away"):
		return
	f.mem.away += dt
	var at: float = f.mem.away
	if at >= SNAPS:
		f.mem.erase("away")
		_draw(f, false)
		_out(f, 0.0)
		Sfx.at(SFX + "click", f.center(), -8.0)
	elif at >= FINDS:
		if f.get_meta("saber").visible:
			_draw(f, false)
			Sfx.at(SFX + "sheathe", f.center(), -12.0, 1.7)
		_out(f, BLADE * (1.0 - smoothstep(FINDS, SNAPS - 0.02, at)))


func wiped(f: Fighter) -> void:
	super(f)
	f.body.visible = true
	f.get_meta("can").visible = false
	f.mem.erase("away")
	_out(f, 0.0)
	_draw(f, false)


func pool(f: Fighter) -> Array:
	return [BUZZ, f.buffs[BUZZ].left / BUZZ_FOR, BLUE, "%d s" % ceili(f.buffs[BUZZ].left)] if f.has_buff(BUZZ) else []


# --- Computer players ------------------------------------------------------------------------------------------------

func habits(f: Fighter, b: Bot) -> void:
	b.from[2] = Vector2(3.0, LINE - 1.0)
	b.from[4] = Vector2(0.0, 8.0)
	b.from[3] = Vector2(0.0, 40.0)
	b.want[4] = 1.0 if b.near < 8.0 else 0.0
	b.want[5] = 1.0 if b.near > 7.0 and not f.has_buff(BUZZ) else 0.0
	b.want[3] = 1.0 if f.grounded() else 0.0
	b.anywhere.assign([3, 5])
	if b.memo.get("wait", 0.0) > 0.0: # Lets the scabbard do it.
		b.memo.wait -= b.dt
		b.go = Vector3(0.001, 0, 0)
	if b.far > 4.5 and b.sight and f.dodge_wait <= 0.0 and f.cast == null and not b.memo.get("wait", 0.0) > 0.0: # Walking takes him nowhere.
		b.hold |= Intent.DODGE
	b.memo.lift = float(b.memo.get("lift", 0.0)) - b.dt
	if b.memo.lift < 0.0 and b.far < 2.8:
		b.memo.lift = randf_range(4.0, 9.0)
	elif b.memo.lift > 0.0 and b.memo.lift < 0.7 and b.far < 3.5:
		b.hold |= Intent.ATTACK


const NO_BUTTON := 1 << 30 ## Not 0, or the bot would dodge.


## Something is coming: he stands still for it, if the scabbard is any use against it.
func answer(f: Fighter, b: Bot, _v: Fighter, _slot: int) -> int:
	if not f.grounded() or f.cast != null:
		return 0
	b.memo.wait = 0.6
	return NO_BUTTON
