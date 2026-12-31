extends "res://src/roster/parts/guest.gd"
## LowTierGod, the streamer. The moves are the owner's (2026-12-30), lightning as the basic attack too; the numbers are not.
## The model is made in src_art/fighters_a/lowtiergod.py, his recordings come from tools/import/lowtiergod_sounds.py and are
## used raw (the owner's wish): no filter, no other loudness, no other pitch.

const Sight := preload("res://src/roster/trickshot.gd")
const Jagged := preload("res://src/roster/parts/jagged.gd")
const GamePad := preload("res://src/roster/parts/game_pad.gd")
const SadCloud := preload("res://src/roster/parts/sad_cloud.gd")
const Patched := preload("res://src/roster/parts/patched.gd")
const Dance := preload("res://src/roster/parts/meme_dance.gd")
const Dad := preload("res://src/roster/parts/absent_dad.gd")

const VIOLET := Color("8f7bff")
const BOLT := Color("7f8cff")
const RED := Color("ff3b2e")
const SFX := "sfx/lowtiergod/"

const FAR := 20.0 ## Of the lightning, in metres.
const ZAP := 5.0
const STRIKE := 9.0
const SPLASH := 1.5

const THROWS := 0.95 ## When the controller leaves his hand.
const PAD := 18.0

const NOW := 1.3 ## When he says it in the recording.
const LOUD := 9.0 ## How far it gets, and how wide.
const ARC := 110.0
const FEAR := 1.6
const SAD := "Sadness"
const SAD_FOR := 6.0
const SADDER := {"damage": 0.85, "speed": 0.85, "color": Color("4a7dff")}
const LOVED := 30.0
const LOVED_FOR := 6.0
const NEAR := 18.0 ## How far away somebody of his team can be for it.
const FRIEND := 1000 ## Step of the move when it is for a friend: this and their seat.
const FOE := 500

const FIX := "Patched"
const FIXES := 3
const STEP := [0.12, 0.06, 0.06] ## Damage, speed, and how much less he takes, each time.
const FIXED := 1.05
const WINDOW := Vector3(0.42, 1.45, -0.95) ## To the right, or whoever plays him only sees his back.

const CATCH := 0.3
const REACH := 14.0
const YEARS := 5.0 ## For each scene.
const RAVES := 2.3 ## When he starts on child support, over the baby. The lines take 2 to 6 seconds.
const VERDICT := 25.0
const WORSE := 1.5 ## Times as much for whoever is sad already.

const PANIC := {"arm_l": [150, 34], "arm_r": [165, 34], "fore_l": 30, "fore_r": 20, "fist_l": 0, "fist_r": 0, "head": [-16, 14], "chest": [-8, 0]}
const PANIC2 := {"arm_l": [165, 34], "arm_r": [150, 34], "fore_l": 20, "fore_r": 30, "fist_l": 0, "fist_r": 0, "head": [-16, -14], "chest": [-8, 0]}

var _love: Move


func setup() -> void:
	guest("LOWTIERGOD", "This game sucks.", "Shooter", Weight.MEDIUM, VIOLET, 1.9, 0.42)
	keeps_talking = true
	ult_voice = false
	sounds = {"ult_start": SFX + "thunder", "punch": SFX + "bolt", "punch_heavy": SFX + "strike"}
	stance = {"spine": Vector3(2, -6, 0), "chest": Vector3(-3, -4, 0), "head": Vector3(-2, 10, 0), "arm_l": Vector3(12, 16, 0), "arm_r": Vector3(12, 16, 0), "fore_l": Vector3(36, 0, 0), "fore_r": Vector3(36, 0, 0)}
	gait = {"stride": 2.4, "lean": 9.0, "twist": 9.0, "sway": 4.0, "arm": 38.0, "elbow": 70.0}
	attack = [_bolt(0), _bolt(1), _bolt(2)]
	special = _rage()
	trick = _should()
	_love = _loves()
	power = _sucks()
	gadget = _dance()
	ult = Arts.ult(_deny())


func dress(f: Fighter, body: Body) -> void:
	tuck_away(f, "pad", body.attach(GamePad.make(), "DEF-hand.R", "blade", Vector3(0.0, 0.02, 0.05), Vector3(-20, 0, 0), 1.35))
	var eyes := Node3D.new()
	for x: float in [-0.032, 0.032]:
		var eye := Kit.orb(0.016, Kit.glow(Color("dfe4ff"), 7.0))
		eye.scale = Vector3(1.5, 0.8, 0.8)
		eye.position.x = x
		eyes.add_child(eye)
	tuck_away(f, "eyes", body.attach(eyes, "DEF-head"))


const EYES := Vector3(0, 0.037, 0.137) ## From the middle of his head.


# --- The buttons -----------------------------------------------------------------------------------------------------

func version(f: Fighter, slot: int, step: int) -> int:
	if slot == 2:
		var who := _friend(f)
		return FRIEND + who.seat if who else FOE
	return step


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 2:
		if step >= FOE:
			return _love if step >= FRIEND else trick
		return _love if is_instance_valid(f) and f.arena and f.is_inside_tree() and _friend(f) else trick
	return super(f, slot, step)


func ready(f: Fighter, slot: int) -> bool:
	return slot != 3 or _prey(f) != null


func stage(f: Fighter, slot: int) -> Vector2i:
	return Vector2i(_fixes(f), FIXES) if slot == 4 else Vector2i.ZERO


static func _fixes(f: Fighter) -> int:
	return int(f.buffs[FIX].fields.n) if f.has_buff(FIX) else 0


## Somebody of his own team in the crosshair. null: nobody, or there are no teams.
static func _friend(f: Fighter) -> Fighter:
	if f.team < 0:
		return null
	var best: Fighter = null
	var off := deg_to_rad(9.0)
	var line := f.arena.sight(f)
	for v in f.arena.fighters:
		if v == f or v.team != f.team or not v.alive() or v.global_position.distance_to(f.global_position) > NEAR:
			continue
		var a := (line[1] as Vector3).angle_to(v.center() - line[0])
		if a < off and not f.arena.wall_between(f.center(), v.center()):
			off = a
			best = v
	return best


## Whom the ultimate gets: whoever he aims at, or the one nearest to the crosshair.
static func _prey(f: Fighter) -> Fighter:
	var best: Fighter = null
	var off := deg_to_rad(35.0)
	for v in f.arena.enemies(f):
		if v.global_position.distance_to(f.global_position) > REACH or v.flag("unseen") or v.untouchable() or v.shut_in() >= 0 or f.arena.wall_between(f.center(), v.center()):
			continue
		if v == f.target:
			return v
		var a := f.aim().angle_to(v.center() - f.center())
		if a < off:
			off = a
			best = v
	return best


# --- Left: lightning -------------------------------------------------------------------------------------------------

func _bolt(i: int) -> Move:
	var keys: Array
	var secs := 0.4
	if i == 0:
		keys = [[0.0, {}], [0.07, {"chest": [0, -26], "head": [-2, 22], "arm_r": [70, 34], "fore_r": 104, "arm_l": [36, 12], "fore_l": 66}],
			[0.11, {"spine": [5, 5], "chest": [6, 26], "head": [-6, -24], "arm_r": [90, -4], "fore_r": 0, "hand_r": [-46, 0], "fist_r": 0, "arm_l": [-18, 26], "fore_l": 80}, "in"], [0.25, {"chest": [5, 24], "head": [-5, -22], "arm_r": [88, -4], "fore_r": 4, "hand_r": [-40, 0], "fist_r": 0, "arm_l": [-16, 26], "fore_l": 78}, "line"], [0.4, {}]]
	elif i == 1:
		keys = [[0.0, {}], [0.07, {"chest": [0, 26], "head": [-2, -22], "arm_l": [70, 34], "fore_l": 104, "arm_r": [36, 12], "fore_r": 66}],
			[0.11, {"spine": [5, -5], "chest": [6, -26], "head": [-6, 24], "arm_l": [90, -4], "fore_l": 0, "hand_l": [-46, 0], "fist_l": 0, "arm_r": [-18, 26], "fore_r": 80}, "in"], [0.25, {"chest": [5, -24], "head": [-5, 22], "arm_l": [88, -4], "fore_l": 4, "hand_l": [-40, 0], "fist_l": 0, "arm_r": [-16, 26], "fore_r": 78}, "line"], [0.4, {}]]
	else:
		secs = 0.68
		var up := {"spine": [-6, 0], "chest": [-12, -8], "head": [-14, 6], "arm_r": [176, 8], "fore_r": 10, "fist_r": 0, "arm_l": [30, 34], "fore_l": 70, "fist_l": 1}
		var down := {"spine": [16, 4], "chest": [16, 20], "head": [-24, -18], "arm_r": [78, -6], "fore_r": 0, "fist_r": 0.9, "arm_l": [-34, 26], "fore_l": 50, "fist_l": 1}
		keys = [[0.0, {}], [0.13, up], [0.19, up], [0.25, down, "in"], [0.42, down, "line"], [0.68, {}]]
	var m := Move.new("Lightning Bolt", "Lightning from his hands, right where you aim, up to %d metres. The third one comes down from the sky and hits everybody close to it." % int(FAR)) \
		.time(secs, secs - 0.06).with({"reach": FAR - 1.0, "icon": "BOLT", "walk": 0.85, "anim": Clip.make(secs, keys)})
	return m.at(0.24 if i == 2 else 0.1, func(c: Cast) -> void:
		if c.mine():
			_zap(c, i))


## Owner's machine: where it goes, and whom it hits.
static func _zap(c: Cast, i: int) -> void:
	var f := c.f
	var hit := Sight.under_sight(f, Vector2.ZERO, 1.0 if f.bot else 0.6)
	var from := f.center()
	var at: Vector3 = hit.at
	var way := at - from
	if way.length() > FAR + 1.0:
		at = from + way.normalized() * FAR
		hit.v = null
	if i < 2:
		if hit.v and not hit.v.untouchable():
			c.hit(hit.v, {"dmg": ZAP, "knock": 2.5, "lift": 0.25, "melee": false, "bullet": true, "dir": way, "tag": "zap"})
		f.arena.whack(f, at, 0.4, {"dmg": ZAP, "dir": way, "from_shot": true})
	else:
		if hit.v == null: # Not in the middle of the air.
			at = Kit2.floor_at(f.arena, at)
		c.blast({"at": at + Vector3.UP * 0.1, "radius": SPLASH, "dmg": STRIKE, "knock": 9.0, "lift": 0.5, "melee": false, "tag": "zap"})
	f.arena.tell.rpc(f.seat, "zap", at, Vector3(i, 0, 0))


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	var fx := f.arena.fx
	match what:
		"zap":
			if b.x < 1.5:
				var from := _hand(f, "L" if b.x > 0.5 else "R")
				Jagged.strike(f.arena, from, a, {"color": BOLT, "width": 0.15, "arms": 3})
				fx.light(from, BOLT, 4.0, 4.0, 0.1)
				fx.sparks(a, (from - a).normalized(), BOLT, 10, 8.0)
				Sfx.at(SFX + "bolt", from, -5.0)
			else:
				_from_above(f.arena, a, 0.3)
				fx.ring(a + Vector3.UP * 0.08, SPLASH + 0.4, BOLT, 0.3)
				fx.sparks(a + Vector3.UP * 0.1, Vector3.UP, Color("cfd6ff"), 22, 11.0)
				fx.dust(a, 8)
				Sfx.at(SFX + "strike", a, -4.0)
		"ward":
			f.mem.ward = a
		"enough":
			if f.cast and f.cast.slot == 5:
				f.stop_cast()


static func _hand(f: Fighter, side: String) -> Vector3:
	return f.body.socket("DEF-hand." + side).global_position


## Out of the sky, or out of whatever is over it.
static func _from_above(arena: Arena, at: Vector3, width: float, high := 16.0) -> void:
	var roof := arena.ray(at + Vector3.UP * 0.6, at + Vector3.UP * high)
	var from: Vector3 = roof.position if not roof.is_empty() else at + Vector3(randf_range(-1.5, 1.5), high, randf_range(-1.5, 1.5))
	Jagged.strike(arena, from, at, {"color": BOLT, "width": width, "secs": 0.3, "arms": 6})


# --- Right: Rage -----------------------------------------------------------------------------------------------------

func _rage() -> Move:
	const HUNCH := {"spine": [22, 0], "chest": [24, 0], "head": [10, 0], "arm_l": [58, -8], "fore_l": 96, "fist_l": 1, "arm_r": [58, -8], "fore_r": 96, "fist_r": 0.8, "hips_at": [0, -0.16, 0], "leg_l": [44, 14, 10], "shin_l": 60, "leg_r": [24, 14, 14], "shin_r": 48}
	const SCREAM := {"spine": [2, 0], "chest": [-6, 0], "head": [-10, 0], "arm_l": [70, 62], "fore_l": 104, "fist_l": 1, "arm_r": [70, 62], "fore_r": 104, "fist_r": 0.8, "hips_at": [0, -0.04, 0], "leg_l": [14, 20, 14], "shin_l": 18, "leg_r": [4, 20, 18], "shin_r": 14}
	const COCKED := {"spine": [-14, -8], "chest": [-20, -34], "head": [4, 34], "arm_r": [186, 26], "fore_r": 104, "fist_r": 0.8, "arm_l": [96, 6], "fore_l": 8, "fist_l": 0, "leg_l": [52, 8], "shin_l": 58, "leg_r": [-12, 12, 12], "shin_r": 26, "hips_at": [0, -0.05, -0.08]}
	const HURLED := {"spine": [32, 8], "chest": [30, 34], "head": [-34, -26], "arm_r": [62, -30], "fore_r": 10, "fist_r": 0, "arm_l": [-46, 30], "fore_l": 60, "fist_l": 1, "leg_l": [58, 8], "shin_l": 60, "leg_r": [-38, 10, 12], "shin_r": 30, "foot_r": 26, "hips_at": [0, -0.24, 0.2]}
	var keys := [[0.0, {}], [0.09, HUNCH]]
	for i in 6: # Beside himself: the whole man shakes, the head most of all, one foot after the other comes down.
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.17 + i * 0.085, SCREAM.merged({"spine": [2 + 9 * s, 0], "chest": [-4 + 9 * s, 14 * s], "head": [-10 + 8 * s, -26 * s, 14 * s], "arm_l": [78 + 26 * s, 58], "arm_r": [78 - 26 * s, 58], ("leg_l" if s > 0.0 else "leg_r"): [62, 14, 10], ("shin_l" if s > 0.0 else "shin_r"): 84}, true)])
	keys.append_array([[0.78, COCKED], [0.88, COCKED], [THROWS, HURLED, "in"], [1.18, HURLED], [1.42, {}]])
	var m := Move.new("Rage", "He loses it at the top of his lungs and throws his controller. It is hard to get out of the way of, and it sends them flying.").time(1.42, 1.15) \
		.with({"cooldown": 6.0, "reach": 18.0, "icon": "RAGE", "walk": 0.35, "tough": true, "anim": Clip.make(1.42, keys)}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("rage")
			c.f.buff("raging", THROWS, {"color": RED})) \
		.every(0.17, 0.17, 4, func(c: Cast, i: int) -> void: # Steam out of his ears, and the floor gets it too.
			var head := c.f.head_point()
			var side := Basis(Vector3.UP, c.f.facing) * Vector3.RIGHT
			for s: float in [-1.0, 1.0]:
				c.fx().burst(head + side * s * 0.12, {"count": 7, "dir": side * s + Vector3.UP * 0.35, "spread": 16.0, "speed": 3.6, "color": Color(0.95, 0.95, 0.98, 0.7), "add": false, "size": 0.13, "life": 0.4, "gravity": -1.0, "grow": 2.0, "drag": 4.0})
			c.fx().dust(c.f.global_position + side * (0.2 if i % 2 else -0.2), 6)
			c.f.body.flash(RED, 0.8)
			c.f.body.squash(-0.12)
			c.sound("step", 2.0, 0.7)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.14)) \
		.at(0.9, func(c: Cast) -> void: c.sound("whoosh", 1.0, 0.8)) \
		.at(THROWS, func(c: Cast) -> void:
			c.shoot({"made": GamePad.make, "scale": 5.0, "color": RED, "dmg": PAD, "knock": 16.0, "lift": 0.4, "speed": 34.0, "life": 0.85, "radius": 1.1, "spin": -1100.0, "trail": false, "tag": "pad", "sound": SFX + "smash",
				"on_end": func(c_: Cast, at: Vector3) -> void:
					GamePad.shatter(c_.arena, at)
					Sfx.at(SFX + "smash", at, 1.0)}))
	return Arts.wield(m, "pad").at(THROWS, func(c: Cast) -> void: c.f.get_meta("pad").visible = false) \
		.after(func(c: Cast) -> void: c.f.unbuff("raging"))


# --- E: You Should... NOW --------------------------------------------------------------------------------------------

## The picture everybody knows: arms out, lightning behind him, and his eyes light up.
const POSED := {"spine": [-4, 0], "chest": [-10, 0], "head": [-8, 0], "arm_l": [30, 58], "arm_r": [30, 58], "fore_l": 22, "fore_r": 22, "hand_l": [-34, 0], "hand_r": [-34, 0], "fist_l": 0.05, "fist_r": 0.05}
const POINTS := {"spine": [8, 6], "chest": [8, 24], "head": [-10, -22], "arm_r": [92, -4], "fore_r": 0, "fist_r": 1, "two_r": 0.6, "arm_l": [-12, 44], "fore_l": 40, "fist_l": 0.05}


func _should() -> Move:
	var m := Move.new("You Should... NOW", "Everybody in front of him within %d metres runs away for %.1f seconds and is sad for %d: 15%% less damage and speed. Aim at somebody on your team and he tells them to love themselves instead: a shield of %d." % [int(LOUD), FEAR, int(SAD_FOR), int(LOVED)]) \
		.time(NOW + 0.7, NOW + 0.4).with({"cooldown": 12.0, "reach": LOUD - 1.5, "icon": "NOW", "walk": 0.4, "tough": true, "anim": Clip.make(NOW + 0.7, [[0.0, {}], [0.14, POSED, "over"], [NOW - 0.08, POSED, "line"], [NOW, POINTS, "in"], [NOW + 0.45, POINTS, "line"], [NOW + 0.7, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("should")) \
		.at(0.2, func(c: Cast) -> void:
			var eyes: Node3D = c.f.get_meta("eyes")
			eyes.visible = true
			var sk: Skeleton3D = c.f.body.poser.sk
			var bone: int = c.f.body.poser._find("DEF-head")
			var way := (sk.global_basis * sk.get_bone_global_pose(bone).basis * sk.get_bone_global_rest(bone).basis.inverse()).orthonormalized() # The way his head is turned.
			eyes.global_transform = Transform3D(way.scaled(Vector3.ONE * c.f.size()), c.f.head_point() + way * EYES * c.f.size())) \
		.at(0.6, func(c: Cast) -> void: _behind(c, 1.0)) \
		.at(NOW - 0.12, func(c: Cast) -> void:
			c.sound("thunder", 1.0)
			_behind(c, -1.0)) \
		.at(NOW, func(c: Cast) -> void:
			_behind(c, 0.0)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, LOUD, VIOLET, 0.45)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.4)
			c.melee({"dmg": 4.0, "knock": 0.5, "stun": 0.2, "reach": LOUD, "arc": ARC, "height": 5.0, "melee": false, "tag": "now", "sound": "sfx/lowtiergod/bolt"})) \
		.after(func(c: Cast) -> void: c.f.get_meta("eyes").visible = false)
	return m


static func _behind(c: Cast, side: float) -> void:
	var b := Basis(Vector3.UP, c.f.facing)
	_from_above(c.arena, Kit2.floor_at(c.arena, c.f.global_position + b * Vector3(side * 1.7, 0, 1.6 + absf(side) * 0.3)), 0.34, 13.0)


func _loves() -> Move:
	var open := POSED.merged({"arm_l": [74, 30], "arm_r": [74, 30], "head": [-4, 0, 8]}, true)
	return Move.new("You Should Love Yourself NOW", "For somebody on your team: a shield of %d for %d seconds." % [int(LOVED), int(LOVED_FOR)]).time(1.3, 0.9) \
		.with({"cooldown": 12.0, "reach": NEAR, "icon": "LOVE", "walk": 0.5, "anim": Clip.make(1.3, [[0.0, {}], [0.16, POSED, "over"], [0.4, POSED, "line"], [0.52, open, "over"], [1.05, open, "line"], [1.3, {}]])}) \
		.at(0.0, func(c: Cast) -> void: c.voice("love")) \
		.at(0.5, func(c: Cast) -> void:
			var v := c.arena.by_seat(c.step - FRIEND)
			if v == null or not v.alive():
				return
			var pink := Color("ff8fc6")
			v.buff("shield", LOVED_FOR, {"shield": LOVED, "color": pink})
			c.fx().ring(v.center(), 1.9, pink, 0.35)
			for i in 6:
				var heart := Props.heart(pink, 0.5)
				v.add_child(heart)
				var a := i * TAU / 6.0
				heart.position = Vector3(sin(a) * 0.7, 0.4 + 0.2 * (i % 3), cos(a) * 0.7)
				var t := heart.create_tween().set_parallel()
				t.tween_property(heart, "position:y", heart.position.y + 1.5, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				t.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.6)
				t.chain().tween_callback(heart.queue_free)
			Sfx.at("common/star", v.center(), -3.0))


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super(f, v, tag)
	match tag:
		"now":
			v.buff("Scared", FEAR, {"afraid": true, "of": f.seat, "speed": 1.1})
			var run := []
			for i in 11:
				run.append([i * FEAR / 10.0, PANIC if i % 2 else PANIC2])
			v.body.play(Clip.make(FEAR, run, {"aims": false}))
			_sadden(v)
		"sad":
			_sadden(v)


static func _sadden(v: Fighter) -> void:
	v.buff(SAD, SAD_FOR, SADDER.duplicate())
	SadCloud.on(v, SAD)


# --- F: THIS GAME SUCKS ----------------------------------------------------------------------------------------------

func _sucks() -> Move:
	const FED_UP := {"spine": [-6, 0], "chest": [-14, 0], "head": [-20, 0, 8], "arm_l": [64, 70], "arm_r": [64, 70], "fore_l": 70, "fore_r": 70, "fist_l": 0.1, "fist_r": 0.1}
	const DRAWN := {"spine": [-8, -6], "chest": [-12, -36], "head": [2, 34], "arm_r": [110, 60], "fore_r": 110, "fist_r": 1, "arm_l": [78, 0], "fore_l": 40, "fist_l": 0.3}
	const PUNCHED := {"spine": [16, 8], "chest": [14, 32], "head": [-16, -28], "arm_r": [92, -8], "fore_r": 4, "fist_r": 1, "arm_l": [-26, 26], "fore_l": 90, "fist_l": 1}
	const SWIPE := {"chest": [4, 18], "head": [0, -14], "arm_r": [86, -30], "fore_r": 24, "fist_r": 0.4, "arm_l": [20, 20], "fore_l": 60}
	const SWIPE_OUT := {"chest": [4, -14], "head": [0, 8], "arm_r": [86, 30], "fore_r": 20, "fist_r": 0.4, "arm_l": [20, 20], "fore_l": 60}
	return Move.new("THIS GAME SUCKS", "So he changes it: %d%% more damage, %d%% faster and %d%% tougher until he dies. Up to %d times." % [roundi(STEP[0] * 100), roundi(STEP[1] * 100), roundi(STEP[2] * 100), FIXES]) \
		.time(1.5, 1.25).with({"cooldown": 40.0, "reach": 60.0, "icon": "PATCH", "walk": 0.5, "tough": true, "anim": Clip.make(1.5, [[0.0, {}], [0.12, FED_UP, "over"], [0.42, FED_UP, "line"], [0.52, SWIPE], [0.62, SWIPE_OUT, "in"], [0.7, SWIPE], [0.8, SWIPE_OUT, "in"], [0.95, DRAWN], [FIXED, PUNCHED, "in"], [1.26, PUNCHED], [1.5, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: c.voice("sucks")) \
		.at(0.34, func(c: Cast) -> void:
			var n := Patched.window(c.f, mini(_fixes(c.f) + 1, FIXES), STEP)
			n.rotation.y = c.f.facing
			n.position = Basis(Vector3.UP, c.f.facing) * WINDOW
			c.data.window = n
			c.sound("common/ui_confirm", -2.0)) \
		.during(0.34, FIXED, func(c: Cast, _dt: float) -> void:
			var n: Variant = c.data.get("window")
			if is_instance_valid(n):
				n.rotation.y = c.f.facing
				n.position = Basis(Vector3.UP, c.f.facing) * WINDOW
				Patched.slide(n, smoothstep(0.52, 0.86, c.t))) \
		.at(FIXED, func(c: Cast) -> void:
			var many := mini(_fixes(c.f) + 1, FIXES)
			c.f.buff(FIX, 99999.0, {"n": many, "damage": 1.0 + STEP[0] * many, "speed": 1.0 + STEP[1] * many, "taken": 1.0 - STEP[2] * many})
			Patched.on(c.f, FIX)
			Patched.wave(c.arena, c.f.center(), 7.0)
			var at := c.f.center() + c.flat() * 1.0 + Vector3.UP * 0.35
			c.fx().burst(at, {"count": 40, "speed": 8.0, "color": VIOLET, "size": 0.12, "life": 0.7, "gravity": 12.0, "box": 0.4})
			c.fx().light(at, VIOLET, 9.0, 8.0, 0.3)
			c.sound("sfx/grand_dad/glitch", 0.0, 0.8)
			c.sound("common/glass", -2.0)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.35)
			_shut_window(c)) \
		.after(_shut_window)


static func _shut_window(c: Cast) -> void:
	if is_instance_valid(c.data.get("window")):
		c.data.window.queue_free()
	c.data.erase("window")


# --- R: Animation Meme ------------------------------------------------------------------------------------------------
# The owner's own song (2026-12-30). THIS GAME SUCKS is ready again three times as fast meanwhile (the owner's wish, 2026-12-31). Whoever plays him can look at him from all sides, and whatever they do next ends it.

const SOOTHES := 3.0


func _dance() -> Move:
	var m := Move.new("Animation Meme", "He dances to his own meme, and THIS GAME SUCKS recharges %d times as fast for as long as he does. Walk, jump, dodge, attack or get hit, and he stops." % int(SOOTHES)).time(Dance.SECS, 0.3) \
		.with({"cooldown": 1.0, "reach": 0.0, "icon": "DANCE", "light": true, "turn": false, "air": false, "semi": true, "anim": Dance.clip()}) \
		.at(0.0, Dance.sing) \
		.during(0.0, Dance.SECS, func(c: Cast, dt: float) -> void: c.f.cooldowns[4] = maxf(c.f.cooldowns[4] - dt * c.f.stat("haste") * (SOOTHES - 1.0), 0.0)) \
		.during(0.1, Dance.SECS, func(c: Cast, _dt: float) -> void:
			var had: float = c.data.get_or_add("had", c.f.health)
			if c.mine() and not c.data.has("enough") and (c.f.intent.move.length() > 0.3 or not c.f.is_on_floor() or c.f.health < had):
				c.data.enough = true
				c.arena.tell.rpc(c.f.seat, "enough", Vector3.ZERO, Vector3.ZERO)) \
		.after(Dance.hush)
	for t: float in Dance.NOWS:
		m.at(t, Dance.stars)
	return m


# --- Q: Deny Child Support -------------------------------------------------------------------------------------------
# What the two of them see is parts/absent_dad.gd. For everybody else he has turned his back and doesn't want to hear about it.

func _deny() -> Move:
	const SERVES := {"spine": [6, 4], "chest": [8, 28], "head": [-6, -24], "arm_r": [92, -2], "fore_r": 0, "fist_r": 1, "two_r": 0.6, "arm_l": [-10, 26], "fore_l": 60}
	const FOLDED := {"spine": [-4, 0], "chest": [-8, 0], "head": [-10, 24, 6], "arm_l": [44, -26], "fore_l": 104, "arm_r": [50, -26], "fore_r": 98, "fist_l": 0.6, "fist_r": 0.6}
	var keys := [[0.0, {}], [0.16, SERVES, "in"], [CATCH + 0.1, SERVES], [0.7, FOLDED]]
	for i in 9:
		keys.append([1.2 + i * 0.5, FOLDED.merged({"head": [-10, -24 if i % 2 == 0 else 24, 6]}, true)])
	keys.append_array([[5.4, SERVES], [Dad.STAMP, SERVES], [Dad.OVER, SERVES], [Dad.OVER + 0.4, {}]])
	return Move.new("Deny Child Support", "Whoever he aims at within %d metres grows up without him, all of it. It ends in court, and leaves them sad. Whoever is sad already takes half as much damage again." % int(REACH)) \
		.time(Dad.OVER + 0.4, Dad.OVER + 0.3).with({"reach": REACH - 2.0, "icon": "DENIED", "walk": 0.0, "tough": true, "turn": false, "anim": Clip.make(Dad.OVER + 0.4, keys, {"aims": false})}) \
		.at(0.16, func(c: Cast) -> void:
			if not c.mine():
				return
			var v := _prey(c.f)
			if v == null:
				return
			c.data.much = WORSE if v.has_buff(SAD) else 1.0
			var under := c.arena.ray(v.global_position + Vector3.UP * 0.5, v.global_position + Vector3.DOWN * 6.0)
			c.arena.tell.rpc(c.f.seat, "ward", under.position if not under.is_empty() else c.f.hold_point(), Vector3.ZERO)
			c.hit(v, {"dmg": 1.0, "knock": 0.0, "hold": 4.9, "flurry": true, "melee": false, "key": "served", "sound": "common/paper"})) \
		.during(0.17, Dad.OVER, _perform) \
		.at(0.8, _heard.bind("leaves", 2.0)) \
		.at(1.8, _heard.bind("door", 2.0)) \
		.at(Dad.BORN, _heard.bind("baby", -16.0)) \
		.at(RAVES, _heard.bind("support", 0.0)) \
		.at(Dad.BORN + 0.1, _year) \
		.at(Dad.PARTY, _heard.bind("party", 0.0)) \
		.at(Dad.PARTY + 0.1, _year) \
		.at(Dad.GAME + 0.1, _year) \
		.at(Dad.SCHOOL + 0.1, _year) \
		.at(Dad.STAMP, func(c: Cast) -> void:
			if _stage(c) == null:
				return
			c.sound("gavel", 4.0)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.6)) \
		.at(Dad.OVER, func(c: Cast) -> void:
			var show := _stage(c)
			if show == null:
				return
			for v in Kit2.held(c):
				c.hit(v, {"dmg": (VERDICT + float(c.data.get("owes", 0.0))) * float(c.data.get("much", 1.0)), "knock": 15.0, "lift": 0.45, "dir": v.global_position - c.f.global_position, "melee": false, "key": "verdict", "last": true, "tag": "sad", "sound": SFX + "gavel"})
			show.close()) \
		.after(func(c: Cast) -> void:
			var show := _stage(c)
			if show:
				if is_instance_valid(show.v) and show.v.state == Fighter.S.HELD and show.v.held_by == c.f:
					show.v.stun = 0.0 # Cut short: they are free at once.
				show.close()
			c.f.mem.erase("ward"))


static func _stage(c: Cast) -> Node3D:
	return c.data.show if is_instance_valid(c.data.get("show")) else null


static func _heard(c: Cast, event: String, db: float) -> void:
	if _stage(c) == null:
		return
	if event in ["leaves", "support"]:
		c.voice(event)
	else:
		c.sound(event, db)


## Another year without him. It never ends them: that is for the court.
static func _year(c: Cast) -> void:
	if _stage(c) == null:
		return
	for v in Kit2.held(c):
		if not c.mine():
			return
		var much := float(c.data.get("much", 1.0))
		var most := maxf(v.health - 1.0, 0.0) / maxf(c.f.stat("damage") * v.stat("taken"), 0.1)
		var now := minf(YEARS * much, most)
		c.data.owes = float(c.data.get("owes", 0.0)) + YEARS - now / much
		c.hit(v, {"dmg": now, "knock": 0.0, "hold": 4.0, "flurry": true, "melee": false, "key": "year%.1f" % c.t, "sound": "common/power_down"})


## Every tick of it, on every machine.
static func _perform(c: Cast, _dt: float) -> void:
	var who := Kit2.held(c)
	if who.is_empty():
		if c.data.has("show") or c.t > CATCH + 0.25: # Nobody there, or somebody took them away.
			c.f.body.stop()
			c.finish()
		return
	var v := who[0]
	if c.data.has("show"):
		if c.mine():
			c.f.velocity = Vector3(0, minf(c.f.velocity.y, 0.0), 0)
		return
	c.t = maxf(c.t, CATCH) # The same for everybody from here on.
	c.f.body.clip_t = c.t
	for one: Fighter in [c.f, v]:
		one.buff("denied", Dad.OVER + 1.0, {"only": c.f.seat, "anchored": one == c.f})
	var way := (v.global_position - c.f.global_position) * Vector3(1, 0, 1)
	if way.length() > 0.1: # He turns away from them.
		c.f.facing = atan2(way.x, way.z)
	const WEEPS := {"spine": [26, 0], "chest": [22, 0], "head": [26, 0], "arm_l": [84, -20], "arm_r": [84, -20], "fore_l": 118, "fore_r": 118, "fist_l": 0.2, "fist_r": 0.2, "leg_l": [92, 8], "leg_r": [14, 8], "shin_l": 92, "shin_r": 104, "foot_r": 40, "hips_at": [0, -0.42, 0]}
	var sob := WEEPS.duplicate()
	sob.merge({"spine": [32, 0], "chest": [28, 0]}, true)
	var clip := Clip.make(0.7, [[0.0, WEEPS], [0.2, sob], [0.7, WEEPS]], {"aims": false})
	clip.loop = true
	v.body.play(clip)
	c.data.show = Dad.open(c, v)
	Kit2.jam(c, SFX + "violin", 4.6)
	c.f.arena.fx.smoke(v.center(), 0.5, Color(0.95, 0.94, 0.9, 0.4), 6, 0.5)


## Whoever the court is about stays where it found them.
func holds(f: Fighter, v: Fighter) -> Variant:
	if not f.alive() or f.cast == null or f.cast.slot != 3:
		return null
	return f.mem.get("ward", v.global_position)


# --- For computer players --------------------------------------------------------------------------------------------

func habits(f: Fighter, b: Bot) -> void:
	var sad := b.goal.has_buff(SAD)
	b.keep = Vector2(6.0, 14.0)
	b.want = {1: 1.5 if b.far < 16.0 else 0.4, 2: 2.0 if b.near < 7.0 else 0.0, 3: 0.0 if b.goal.untouchable() else 3.0 if sad else 1.0, 4: 3.0 if _fixes(f) < FIXES and b.near > 5.0 else 0.0, 5: 0.0}
	b.from = {0: Vector2(0.0, FAR - 1.0), 1: Vector2(2.0, 22.0), 2: Vector2(0.0, 7.0), 3: Vector2(0.0, REACH - 1.0), 4: Vector2(0.0, 99.0)}
