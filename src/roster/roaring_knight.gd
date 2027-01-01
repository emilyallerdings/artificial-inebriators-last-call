extends "res://src/roster/parts/guest.gd"
## The Roaring Knight from Deltarune, chapter 3. The model is the owner's (2026-12-29, tools/import/fit_roaring_knight.py). Black with a white
## line round it, always trailing echoes, never touches the floor, and dodges as an orb. He moves in the frames of his sprites, twelve a second. The moves follow the fight in the game.

const Ink := preload("res://src/roster/parts/knight_ink.gd")
const Marks := preload("res://src/roster/parts/knight_marks.gd")
const Frames := preload("res://src/roster/parts/knight_frames.gd")
const WHITE := Color("f4f4ff")
const RED := Color("ff1622")
const SFX := "sfx/roaring_knight/"

const UP := 0.34 ## Metres he hangs off the floor.
const FPS := 12.0 ## Pictures a second, like in the game.

## How he stands: the first one in a fight. Left alone he goes on to the others, one after the other. The names are those of knight_frames.gd.
const POSES: Array[String] = ["idle", "beckon", "arms", "hang", "cross"]
const HOLDS := 4.5 ## Seconds in each.

## The ultimate: when the stars stop and turn red, when they burst, when the line shows, when it is cut and when it is over. Its music fades by itself after the cut.
const STOP := 2.6
const BURST := 3.2
const LINE := 4.6
const CUT := 5.45
const END := 6.0
const WAVES := 8
const EACH := 28 ## Stars in a wave.
const EVERY := 0.24 ## Seconds between two waves.
const FAST := 8.0 ## Metres a second.
const BITS := 3 ## What each star bursts into.
const SKY := 20.0 ## Metres.
const LONG := 34.0 ## The last cut.
const HARD := 0.5 ## What he still takes of every blow during it.


func setup() -> void:
	guest("ROARING KNIGHT", "Black Knife.", "Brawler", Weight.MEDIUM, WHITE, 2.15, 0.44)
	ult_voice = false
	ult_ring = false
	stance = Frames.pose(POSES[0])
	gait = {"kind": "float", "high": UP, "poses": true, "fps": FPS}
	sounds = {"punch": SFX + "hit", "punch_heavy": SFX + "hit_big", "launch": "", "dash": SFX + "orb", "whoosh": "", "jump": SFX + "jump", "land": "", "step": "", "ult_start": SFX + "star"}
	attack = [_cut(0), _cut(1), _cleave()]
	special = _sword()
	trick = _bird()
	power = _ignore()
	gadget = _rifts()
	ult = Arts.ult(_roaring())
	for m: Move in attack + [trick]: # Whoever these kill falls down on the spot.
		m.drops = true


## A clip out of his frames, one after the other without anything in between, as in the game: [[when, which], ...], and then his stance.
static func _clip(secs: float, frames: Array, lift := UP) -> Clip:
	var keys := [[0.0, Frames.pose(frames[0][1], lift)]]
	for k: Array in frames.slice(1):
		keys.append([k[0], Frames.pose(k[1], lift + (k[2] if k.size() > 2 else 0.0)), "hold"])
	keys.append([secs, {}, "hold"])
	return Clip.make(secs, keys, {"aims": false, "jumps": true})


## Puts the sword away or takes it out. Whoever puts it away brings it back.
static func _armed(f: Fighter, yes: bool) -> void:
	f.mem.bare = false # He isn't just standing there any more.
	f.body.get_meta("sword").visible = yes


func dress(f: Fighter, body: Body) -> void:
	body.hang = {"leg_l": Vector3(10, 2, 0), "leg_r": Vector3(-6, 3, 0), "shin_l": Vector3(44, 0, 0), "shin_r": Vector3(20, 0, 0)}
	body.leaves_ghosts = false # The echoes are better.
	body.set_meta("sword", body.attach("knight_sword", "DEF-hand.L", "blade", Vector3(0.1, -0.06, 0.15)))
	for n in body.model.find_children("Wild*", "MeshInstance3D", true, false):
		body.set_meta("wild", n)
		n.visible = false
	for n in body.model.find_children("Face*", "MeshInstance3D", true, false):
		body.set_meta("face", n)
	if body.poser:
		body.posed.connect(_finger_gun.bind(body))
		body.posed.connect(_grip.bind(body))
		body.posed.connect(Frames.sizes.bind(body))
	Ink.put_on(body)
	if is_instance_valid(f) and f.arena:
		f.arena.announced.connect(func(words: String, _c: Color) -> void:
			if words == "3" and is_instance_valid(f):
				_enter(f))


static func _ink(f: Fighter) -> Node3D:
	return f.body.get_meta("ink")


## With "two_r" in a pose his right hand is a gun: the first finger goes straight on from the arm, the others are curled, the thumb is up.
static func _finger_gun(_dt: float, body: Body) -> void:
	var much: float = (body.now.get("two_r", Vector3.ZERO) as Vector3).x
	if much < 0.01:
		return
	var sk := body.poser.sk
	var bone := func(n: String) -> int: return body.poser._find("DEF-%s.R" % n)
	var arm := (sk.get_bone_global_rest(bone.call("hand")).origin - sk.get_bone_global_rest(bone.call("forearm")).origin).normalized()
	for n: String in ["f_index.01", "f_middle.01", "f_ring.01", "thumb.01"]:
		var b: int = bone.call(n)
		if b < 0:
			continue
		var g := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.orthonormalized()
		var rest := sk.get_bone_rest(b).basis.orthonormalized()
		var along := (g * rest).y.normalized()
		var turn := Quaternion.IDENTITY
		if n == "f_index.01":
			turn = Quaternion(along, arm)
		elif n == "thumb.01":
			turn = Quaternion(along, (arm * 0.25 + Vector3.BACK).normalized()) # Up, once the arm is raised: ahead in the pose with the arms out.
		else:
			turn = Quaternion(Vector3.BACK, deg_to_rad(-105.0))
		var to := (g.inverse() * Basis(turn) * g * rest).get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(to, much))


## A closed left hand holds the sword: there is a hole in his palm, so the hilt lies in front of it, and each claw closes round it from where it grows.
static func _grip(_dt: float, body: Body) -> void:
	if (body.now.get("fist_l", Vector3.ZERO) as Vector3).x < 0.75:
		return
	var sk := body.poser.sk
	for n: String in ["f_index", "f_middle", "f_ring"]:
		var b := body.poser._find("DEF-%s.01.L" % n)
		if b < 0:
			continue
		var g := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.orthonormalized()
		var rest := sk.get_bone_rest(b).basis.orthonormalized()
		var round_it := Basis((g * rest).y.cross(Vector3.DOWN).normalized(), deg_to_rad(112.0))
		sk.set_bone_pose_rotation(b, (g.inverse() * round_it * g * rest).get_rotation_quaternion())


# --- He comes in -------------------------------------------------------------------------------------------------------

## While it counts down: out of the orb, everything drawn in, and the roar. Only a show; with several Knights the first one roars for all.
func _enter(f: Fighter) -> void:
	var first: bool = f.arena.fighters.filter(func(v: Fighter) -> bool: return v.def.id == id)[0] == f
	f.mem.rolls = true
	f.body.play(_clip(2.9, [[0.0, "crouch"], [0.25, "land"], [0.42, "flourish"], [1.0, "burst"], [2.4, "low"], [2.6, "idle"]]))
	_armed(f, false)
	var tw := f.create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		f.mem.rolls = false
		if first:
			Sfx.at(SFX + "charge", f.center(), 0.0)
			Marks.draw_in(f, 0.72))
	tw.tween_method(func(x: float) -> void:
		if first and x < 0.9:
			Marks.gather(f, x)
		_ink(f).glare(smoothstep(0.55, 0.9, x)), 0.0, 1.0, 0.78)
	tw.tween_callback(func() -> void:
		_ink(f).glare(0.0)
		if first:
			Sfx.at(SFX + "roar_long", f.center(), 0.0)
			Marks.let_out(f, 8.0, 1.5))
	tw.tween_method(func(x: float) -> void: _ink(f).wild = 1.0 - x * x, 0.0, 1.0, 1.45)
	tw.tween_callback(func() -> void: _armed(f, true))


# --- The orb ------------------------------------------------------------------------------------------------------------

## Every dodge is one, and E begins with one.
func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	_strike_a_pose(f, dt)
	_note(f, dt)
	if f.state == Fighter.S.HURT or f.state == Fighter.S.LAUNCHED: # He stays static until he has himself in hand again.
		_ink(f).crackle(0.24)
	_roll(f, f.alive() and f.state == Fighter.S.FREE and (f.dodge_t > 0.0 or f.mem.get("rolls", false)), dt)
	_fly(f, f.alive() and f.state == Fighter.S.FREE and f.mem.get("flies", false), dt)


## Every blow turns him into static for a moment, as in the game. Small ones that come many at a time, for a shorter one.
func took(f: Fighter, h: Dictionary) -> void:
	super(f, h)
	_ink(f).crackle(0.2 if h.get("q", false) else 0.34)
	if f.state == Fighter.S.HURT:
		f.body.play(_clip(0.36, [[0.0, "hit"]]))


## Nothing to do, so he looks good instead: on to the next pose every few seconds. Any step takes him back to the first.
func _strike_a_pose(f: Fighter, dt: float) -> void:
	var idle := f.cast == null and f.state == Fighter.S.FREE and Vector2(f.velocity.x, f.velocity.z).length() < 0.6 and f.grounded()
	f.mem.idle = f.mem.get("idle", 0.0) + dt if idle else 0.0
	var n := int((f.mem.idle + 1.0) / HOLDS) # The stance only comes back once he moves.
	var which := POSES[0 if n == 0 else 1 + (n - 1) % (POSES.size() - 1)]
	var bare := which in Frames.BARE
	if bare != f.mem.get("bare", false):
		f.mem.bare = bare
		f.body.get_meta("sword").visible = not bare
	var pose := Frames.pose(which)
	var k := 1.0 - exp(-dt * (9.0 if idle else 20.0))
	for j: String in pose:
		f.body.stance[j] = (f.body.stance.get(j, pose[j]) as Vector3).lerp(pose[j], k)


## What F gives back: this much of the health he has lost in this many seconds.
const BACK := 0.75
const RECENT := 3.0


static func _note(f: Fighter, dt: float) -> void:
	var lost: Array = f.mem.get_or_add("lost", [])
	var had: float = f.mem.get("had", f.health)
	if f.health < had - 0.01:
		lost.append([0.0, had - f.health])
	f.mem.had = f.health
	for e: Array in lost:
		e[0] += dt
	while not lost.is_empty() and lost[0][0] > RECENT:
		lost.pop_front()


static func _owed(f: Fighter) -> float:
	var sum := 0.0
	for e: Array in f.mem.get("lost", []):
		sum += e[1]
	return minf(sum * BACK, f.whole() - f.health) if f.alive() else 0.0


## For the health bars, his own and the one others see over him: only while F is ready.
func gives_back(f: Fighter) -> float:
	return _owed(f) if f.cooldowns[4] <= 0.0 else 0.0


func wiped(f: Fighter) -> void:
	_roll(f, false, 0.0)
	_fly(f, false, 0.0)
	f.mem.lost = []
	f.mem.erase("had")
	_armed(f, true)
	var ink := _ink(f)
	ink.glare(0.0)
	ink.wild = 0.0


func _roll(f: Fighter, on: bool, dt: float) -> void:
	var orb: MeshInstance3D = f.get_meta("orb") if f.has_meta("orb") else null
	if not on:
		if orb:
			f.remove_meta("orb")
			orb.queue_free()
			f.body.visible = not f.has_meta("bird")
			_ink(f).crackle(0.2)
			f.body.squash(0.22)
		return
	if orb == null:
		orb = Marks.orb()
		f.add_child(orb)
		orb.position.y = f.def.height * 0.5 * f.size()
		orb.scale = Vector3.ONE * f.size()
		orb.set_meta("turn", 0.0)
		orb.set_meta("wait", 0.0)
		orb.set_meta("last", orb.global_position)
		f.set_meta("orb", orb)
		f.body.visible = false
	orb.visible = not f.flag("unseen")
	var turn: float = orb.get_meta("turn") - dt * 21.0
	orb.set_meta("turn", turn)
	(orb.material_override as ShaderMaterial).set_shader_parameter("turn", turn)
	var wait: float = orb.get_meta("wait") - dt
	var last: Vector3 = orb.get_meta("last", orb.global_position)
	if wait <= 0.0 and last.distance_to(orb.global_position) > 0.25: # Not while it stays where it is.
		wait = 0.04
		orb.set_meta("last", orb.global_position)
		if orb.visible and DisplayServer.get_name() != "headless":
			Marks.orb_echo(f.arena.fx, orb.global_position, turn, f.size())
	orb.set_meta("wait", wait)


# --- E: the bird --------------------------------------------------------------------------------------------------------

const FLIES := 0.5 ## Seconds.
const SPEED := 25.0
const OPENS := 0.62 ## When he is himself again and cuts.


## The bird instead of him, for as long as this is on. Its wings beat at the same low rate as everything he does.
func _fly(f: Fighter, on: bool, dt: float) -> void:
	var bird: Node3D = f.get_meta("bird") if f.has_meta("bird") else null
	if not on:
		if bird:
			f.remove_meta("bird")
			bird.queue_free()
			f.body.visible = true
			_ink(f).crackle(0.2)
		return
	if bird == null:
		bird = Marks.bird(_ink(f).tint)
		f.add_child(bird)
		bird.position.y = f.def.height * 0.5 * f.size()
		bird.set_meta("age", 0.0)
		bird.set_meta("wait", 0.0)
		f.set_meta("bird", bird)
		f.body.visible = false
	var way: Vector3 = f.mem.get("way", Vector3.FORWARD)
	bird.global_basis = Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * f.size())
	bird.visible = not f.flag("unseen")
	var age: float = bird.get_meta("age") + dt
	bird.set_meta("age", age)
	Marks.beat(bird, int(age * FPS))
	var wait: float = bird.get_meta("wait") - dt
	if wait <= 0.0:
		wait = 0.05
		if bird.visible:
			Marks.bird_echo(f.arena.fx, bird)
	bird.set_meta("wait", wait)


## Whoever he has caught hangs at the beak.
func holds(f: Fighter, v: Fighter) -> Variant:
	if f.alive() and f.mem.get("flies", false):
		return f.global_position + (f.mem.way as Vector3) * 1.25 + Vector3.UP * 0.25
	return super(f, v)


## Curls up into the orb, opens up as a bird, takes everybody along whom he flies through, and cuts them loose at the end.
func _bird() -> Move:
	return Move.new("Black Wings", "Turns into a bird and shoots ahead. Whoever is in the way gets caught and comes along, until he cuts them loose at the end.").time(0.98, 0.76) \
		.with({"cooldown": 7.0, "reach": 11.0, "icon": "BIRD", "walk": 0.0, "light": true, "anim": _clip(0.98, [[0.0, "fly"], [OPENS - 0.08, "wind"], [OPENS + 0.02, "after"], [0.88, "raised"]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.way = c.flat()
			c.f.mem.rolls = true) \
		.at(0.07, func(c: Cast) -> void:
			c.f.mem.rolls = false
			c.f.mem.flies = true
			c.sound(SFX + "swing", -2.0, 0.7)
			c.dash(c.f.mem.way * SPEED, FLIES - 0.07, false)) \
		.during(0.07, FLIES, _catch) \
		.at(FLIES, func(c: Cast) -> void:
			c.f.mem.flies = false
			c.f.facing = atan2(-c.f.mem.way.x, -c.f.mem.way.z)) \
		.at(OPENS, func(c: Cast) -> void:
			var way: Vector3 = c.f.mem.way
			c.blast({"at": c.f.center() + way * 1.3, "radius": 2.2, "dmg": 7.0, "knock": 12.0, "lift": 0.35, "dir": way, "key": "out", "sound": SFX + "hit_big"})
			Marks.crescent(c.f, 3.4, -100.0, 100.0, 20.0)
			c.sound(SFX + "swing", 0.0, 0.9)) \
		.after(func(c: Cast) -> void:
			c.f.mem.rolls = false
			c.f.mem.flies = false)


static func _catch(c: Cast, _dt: float) -> void:
	if not c.mine():
		return
	var way: Vector3 = c.f.mem.way
	c.blast({"at": c.f.center() + way * 0.8, "radius": 1.5, "dmg": 4.0, "knock": 0.0, "hold": OPENS - c.t + 0.3, "flurry": true, "key": "grab", "sound": SFX + "hit"})
	if Kit2.held(c).is_empty():
		return
	var ahead := c.f.global_position + way * 1.8 + Vector3.UP
	if c.arena.ray(ahead, ahead + Vector3.DOWN * 14.0).is_empty(): # He doesn't carry anybody off the map.
		c.f.dash(Vector3.ZERO, 0.3, false)
		c.f.velocity = Vector3.ZERO


# --- Mouse 1: the black knife -------------------------------------------------------------------------------------------

const KNIFE := "Cut, cut, cleave. The echo of each cut strikes once more, a moment after it."


## Each one lands twice: he cuts, and what trails behind him cuts after him.
func _cut(i: int) -> Move:
	var way := 1.0 if i == 1 else -1.0
	var clip := _clip(0.44, [[0.0, "flurry"], [0.09, "low"], [0.36, "idle"]]) if i == 0 else _clip(0.44, [[0.0, "wind"], [0.09, "after"], [0.36, "raised"]])
	var from := 78.0 * way
	var tilt := -52.0 if i == 0 else 47.0 # Steep, so that his player sees the whole blade of it, too.
	return blow("Black Knife", KNIFE, "KNIFE", 0.44, 0.35, 2.8, clip, {"lunge": 3.6}) \
		.at(0.07, func(c: Cast) -> void: c.sound(SFX + "swing", -3.0, 1.0 + 0.1 * i)) \
		.at(0.12, func(c: Cast) -> void:
			c.melee({"dmg": 3.5, "knock": 2.0, "lift": 0.1, "reach": 3.1, "arc": 125.0, "key": "cut", "more": true, "sound": SFX + "hit"})
			Marks.crescent(c.f, 3.1, from, -from, tilt, 0.36, 0.5, 0.64, 15.0)) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": 1.8, "knock": 1.0, "lift": 0.0, "reach": 3.3, "arc": 125.0, "key": "echo", "flurry": true, "sound": SFX + "echo"})
			Marks.crescent(c.f, 3.45, from, -from, tilt + 7.0, 0.2, 0.52, 0.16, 15.0))


## The big one goes on as a rift in the floor, a little further than the blade.
func _cleave() -> Move:
	return blow("Black Knife", KNIFE, "KNIFE", 0.78, 0.55, 3.0, _clip(0.78, [[0.0, "low"], [0.08, "raised", 0.16], [0.27, "low", -0.1], [0.62, "idle"]]), {"lunge": 3.4, "walk": 0.35}) \
		.at(0.1, func(c: Cast) -> void:
			c.data.at = Kit.floor_at(c.arena, c.f.global_position)
			c.sound(SFX + "swing", 0.0, 0.72)) \
		.at(0.3, func(c: Cast) -> void:
			c.melee({"dmg": 9.5, "knock": 14.0, "lift": 0.45, "reach": 3.8, "arc": 70.0, "sound": SFX + "hit_big"})
			Marks.crescent(c.f, 3.0, 85.0, -85.0, 86.0, 0.4, 0.55, 0.5)
			Marks.tear(c.arena, Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.4), c.flat(), 4.6, 0.8, 1.9, 0.28)
			c.f.body.squash(-0.12))


# --- RMB: a sword of their own ------------------------------------------------------------------------------------------

const AIMS := 0.1 ## Held for longer than this, he picks somebody.
const BIG := 2.4 ## The sword, times its model.
const AWAY := 5.6 ## Metres from whoever it appears next to.
const FALLS: Array[float] = [0.4, 0.78, 0.95] ## When it turns red, when it stops turning along with them, when it goes...
const SENT: Array[float] = [0.0, 0.05, 0.1] ## ...and the same for one that comes from him: out it goes.


## A finger gun with the free hand. A click: the sword comes straight out of him and goes where he aims. Held down: whoever he aims at is marked, and he
## sees where it will appear next to them; let go, and it does. Aiming at nobody then is the same as a click. Only his own machine picks (see told).
func _sword() -> Move:
	return Move.new("Swordfall", "Click: a sword shoots straight out of him, where he aims. Hold: aim at somebody to mark them, which only he sees, and let go: the sword comes at them from another side. That one glows red, then white, before it goes.").time(AIMS + 0.56, AIMS + 0.32) \
		.with({"cooldown": 5.0, "reach": 20.0, "reach_min": 2.0, "icon": "SWORD", "walk": 0.7, "light": true, "hold": AIMS, "hold_max": 5.0,
			"anim": _clip(AIMS + 0.56, [[0.0, "point"], [AIMS + 0.05, "point", 0.05], [AIMS + 0.13, "point"]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.fall = -1
			c.f.mem.sly = c.rng.randf() < 0.6) \
		.during(AIMS, AIMS + 0.03, _choose) \
		.at(AIMS + 0.04, func(c: Cast) -> void:
			_forget(c)
			c.f.cooldowns[c.slot] = c.move.cooldown # Not while he is still choosing.
			var v := _picked(c.f)
			var spot := v.center() if v else _where(c.f)
			var from: Vector3 = spot + c.f.mem.fall_off if v else _beside(c.f)
			var s := c.shoot({"made": blade, "color": WHITE, "trail": false, "scale": BIG, "from": from, "source": spot if v else c.f.center(), "dir": spot - from, "speed": 0.01, "life": 2.4, "radius": -9.0, "steady": true,
				"dmg": 14.0, "knock": 12.0, "lift": 0.35, "tag": "sword", "sound": SFX + "hit_big", "on_tick": _hunt})
			s.set_meta("spot", spot)
			s.set_meta("when", FALLS if v else SENT)
			if v:
				s.set_meta("after", v)
			Sfx.at(SFX + "appear", from, -2.0)) \
		.after(_forget)


static func _picked(f: Fighter) -> Fighter:
	var v := f.arena.by_seat(f.mem.get("fall", -1))
	return v if is_instance_valid(v) and v.alive() else null


## Right in front of his chest.
static func _beside(f: Fighter) -> Vector3:
	var at := f.center() + (f.aim() * 1.0 + Vector3.UP * 0.25) * f.size()
	var wall := f.arena.ray(f.center(), at)
	return at if wall.is_empty() else (wall.position as Vector3).lerp(f.center(), 0.3)


## Who is close to the reticle. Nobody is an answer, too.
static func _under(f: Fighter) -> Fighter:
	var best: Fighter = null
	var least := 1.0
	var line := f.arena.sight(f)
	var eye: Vector3 = line[0]
	for v in f.arena.enemies(f):
		var to := v.center() - eye
		if v.flag("unseen") or to.length() > 34.0:
			continue
		var off := (line[1] as Vector3).angle_to(to) / deg_to_rad(lerpf(22.0, 7.0, clampf(to.length() / 20.0, 0.0, 1.0)))
		if off < least and not f.arena.wall_between(f.center(), v.center()):
			least = off
			best = v
	return best


## Where one from himself has to go to pass under the reticle: just as far away as whoever is near it, or it would go past them.
static func _where(f: Fighter) -> Vector3:
	var at := f.arena.aim_point(f)
	var v := _under(f)
	if v == null:
		return at
	var eye: Vector3 = f.arena.sight(f)[0]
	return eye + (at - eye).limit_length(eye.distance_to(v.center()))


## Every tick while the button is down.
static func _choose(c: Cast, _dt: float) -> void:
	var f := c.f
	if f.body.clip == c.move.anim: # The arm stays up.
		f.body.clip_t = minf(f.body.clip_t, AIMS)
	if not c.mine() or c.released or c.charge * c.move.hold_max < AIMS: # That was only a click.
		return
	var v := _under(f)
	var seat := v.seat if v else -1
	if seat != f.mem.get("fall", -1):
		var off := Vector3.ZERO
		if v: # From a side that isn't his own, without a wall in between.
			var to_him := f.global_position - v.global_position
			var own := atan2(to_him.x, to_him.z)
			for i in 8:
				var a := own + deg_to_rad(randf_range(55.0, 180.0)) * (1.0 if randf() < 0.5 else -1.0)
				off = Vector3(sin(a), randf_range(0.12, 0.42), cos(a)) * AWAY
				if c.arena.ray(v.center(), v.center() + off).is_empty():
					break
		c.arena.tell.rpc(f.seat, "fall", Vector3(seat, 0, 0), off)
		if v and f.pad:
			Sfx.ui("ui_move")
	if f.bot or DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(c.data.get("plan")):
		c.data.plan = Marks.plan(c.arena, f.seat, ShotLook.wrap(blade(), WHITE, BIG, false))
		_paint(c.data.plan.get_node("blade"), RED * 0.75, 0.0)
	c.data.plan.visible = v != null # From himself, the reticle says it all.
	if v:
		Marks.lay_plan(c.data.plan, v.center() + f.mem.fall_off, v.center(), v.def.height * v.size())


static func _forget(c: Cast) -> void:
	if is_instance_valid(c.data.get("plan")):
		c.data.plan.queue_free()
		c.data.erase("plan")


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super(f, what, a, b)
	if what == "fall":
		f.mem.fall = int(a.x)
		f.mem.fall_off = b.limit_length(AWAY * 1.2)


## The claymore, ready to be painted.
static func blade() -> Node3D:
	var n := Kit.model("knight_knife")
	if DisplayServer.get_name() == "headless":
		return n
	for m in Ink.line(n):
		m.set_shader_parameter("pixels", 2.5)
	return n


static func _paint(look: Node, c: Color, white: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for n in look.find_children("*", "MeshInstance3D", true, false):
		for i in n.mesh.get_surface_count():
			var m: Material = n.get_surface_override_material(i)
			if m is ShaderMaterial:
				m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
			elif m is BaseMaterial3D:
				m.emission_enabled = true
				m.emission = Color.WHITE if white > 0.0 else c * 0.35 # It glows a little, in the colour of its line.
				m.emission_energy_multiplier = 1.8 if white > 0.0 else 1.0


static func _hunt(s: Shot, dt: float) -> void:
	var was: float = s.get_meta("age", 0.0)
	var t := was + dt
	s.set_meta("age", t)
	var when: Array = s.get_meta("when")
	var locks: float = when[1]
	var goes: float = when[2]
	if was >= goes:
		return
	var spot: Vector3 = s.get_meta("spot")
	if t < locks:
		if s.has_meta("after"): # It goes along with them, and keeps pointing at them.
			if is_instance_valid(s.get_meta("after")) and (s.get_meta("after") as Fighter).alive():
				var now := (s.get_meta("after") as Fighter).center()
				s.global_position += now - spot
				spot = now
		elif is_instance_valid(s.owner_f) and s.owner_f.alive(): # In front of him, and it points where he aims.
			s.global_position = _beside(s.owner_f)
			spot = _where(s.owner_f)
		s.set_meta("spot", spot)
		s.velocity = (spot - s.global_position).normalized() * 0.01
		_paint(s._look, Color(0.55, 0.55, 0.6).lerp(Color(1.0, 0.0, 0.03), smoothstep(when[0], when[0] + 0.15, t)) * smoothstep(0.0, 0.25, t), 0.0)
		return
	var way := s.velocity.normalized()
	if was < locks:
		_paint(s._look, Color.WHITE, 1.0)
		s.cast.arena.fx.beam(s.global_position, s.global_position + way * 13.0, RED, 0.06, 0.3)
	s.global_position -= way * dt * 2.2 # Draws back first.
	s.velocity = way * 0.01
	if t >= goes:
		s.velocity = way * 64.0
		s.life = 0.42
		s.o.radius = 0.7
		s.o.speed = 64.0
		Sfx.at(SFX + "sword_go", s.global_position, 2.0)
		s.cast.arena.fx.beam(s.global_position, s.global_position + way * 20.0, WHITE, 0.09, 0.3)


# --- F: the damage he ignores -------------------------------------------------------------------------------------------

const NINES := 16 ## Numbers round him.
const SLICES: Array[float] = [0.42, 0.55, 0.68] ## When he cuts. Each cut takes a third of them.


## What he has just been dealt stands round him in numbers. He cuts them, and it was nothing.
func _ignore() -> Move:
	var m := Move.new("Ignore", "Damage numbers appear all round him, 999 each. He slices them, and they turn into 000: he gets back 75% of the health he lost in the last 3 seconds, the violet part of the health bar.").time(1.0, 0.84) \
		.with({"cooldown": 12.0, "reach": 30.0, "icon": "999", "walk": 0.5, "tough": true, "anim": _clip(1.0, [[0.0, "beckon"], [0.32, "flurry"], [0.4, "low"], [0.49, "wind"], [0.53, "after"], [0.62, "raised", 0.12], [0.66, "low"], [0.9, "idle"]])})
	m.at(0.0, func(c: Cast) -> void:
		var back := _owed(c.f)
		c.f.mem.lost = []
		if c.arena.multiplayer.is_server() and back > 0.0:
			c.arena.set_health.rpc(c.f.seat, minf(c.f.health + back, c.f.whole()))
		c.data.nines = Marks.nines(c.f, NINES, SLICES))
	for i in 3:
		m.at(0.04 + 0.1 * i, func(c: Cast) -> void: c.sound(SFX + "echo", -4.0, 1.5 + 0.12 * i))
		m.at(SLICES[i], func(c: Cast) -> void:
			Marks.crescent(c.f, 2.7, [-175.0, 175.0, -175.0][i], [175.0, -175.0, 175.0][i], [-24.0, 22.0, 4.0][i], 0.3)
			c.sound(SFX + "swing", 0.0, 1.0 + 0.1 * i)
			c.sound(SFX + "hit", -5.0, 1.3))
	m.after(func(c: Cast) -> void:
		if c.t < SLICES[-1] and is_instance_valid(c.data.get("nines")):
			c.data.nines.queue_free())
	return m


# --- R: the rifts -------------------------------------------------------------------------------------------------------

const RIFT := 20.0 ## Metres long.
const WIDE := 3.0 ## How wide they open...
const HIGH := 4.6 ## ...and how high.
const OPENS_UP := 0.95 ## When.
const SPIN := 1.25 ## Turns they make before.


## Three double lines spin round one point like a wheel, slow down and stop. Then he cuts, and they open.
func _rifts() -> Move:
	return Move.new("Red Lines", "Three long lines cross where you look and spin. Once they stand still he cuts, and they tear open.").time(1.25, 1.1) \
		.with({"cooldown": 9.0, "reach": 14.0, "reach_min": 2.0, "icon": "LINES", "walk": 0.5,
			"anim": _clip(1.25, [[0.0, "raised"], [0.4, "raised", 0.06], [0.76, "pull", 0.1], [OPENS_UP - 0.02, "after"], [1.15, "idle"]])}) \
		.at(0.04, func(c: Cast) -> void:
			c.data.spot = Kit.aim_floor(c, 15.0)
			c.data.ways = []
			var a := c.rng.randf() * PI
			var swing := (SPIN if c.rng.randf() > 0.5 else -SPIN) * TAU
			for i in 3:
				var way := Vector3.FORWARD.rotated(Vector3.UP, a + i * PI / 3.0 + c.rng.randf_range(-0.22, 0.22))
				c.data.ways.append(way)
				Marks.warn(c.arena, c.data.spot, way, RIFT, OPENS_UP - 0.04, swing, 2.0, 0.82)
			Sfx.at(SFX + "lines", c.data.spot, 0.0)) \
		.at(OPENS_UP - 0.08, func(c: Cast) -> void: c.sound(SFX + "swing", 2.0, 0.8)) \
		.at(OPENS_UP, func(c: Cast) -> void:
			if not c.data.has("spot"):
				return
			var at: Vector3 = c.data.spot
			Marks.crescent(c.f, 5.0, -95.0, 95.0, 34.0, 0.45)
			Sfx.at(SFX + "slash", at, 3.0)
			for way: Vector3 in c.data.ways:
				Marks.tear(c.arena, at, way, RIFT, WIDE, HIGH, 0.4, 0.0, 0.0, 1.7)
				for half: float in [-1.0, 1.0]:
					c.line({"from": at + Vector3.UP * 0.95, "dir_line": way * half, "length": RIFT * 0.5, "width": 1.0, "dmg": 13.0, "knock": 11.0, "lift": 0.6, "melee": false, "low": true, "key": "rift", "dir": Vector3.UP * 0.6 + way * half, "sound": SFX + "hit_big"})
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.4))


# --- Q: The Roaring -----------------------------------------------------------------------------------------------------

## Hangs in the air with his arms out. Waves of stars come out of him to all sides, up and down too; they stop, turn red and burst. Then one cut through it all.
func _roaring() -> Move:
	return Move.new("The Roaring", "Hangs in the air while stars come out of him in all directions, and takes half damage. They stop, turn red and burst. Then a black line shows where he looks, and he cuts along it.").time(END, END - 0.2) \
		.with({"reach": 14.0, "icon": "STARS", "walk": 0.0, "hover": true, "turn": true,
			"anim": _clip(END, [[0.0, "flourish"], [BURST - 0.3, "flourish", -0.12], [BURST, "burst"], [LINE - 0.25, "arms"], [LINE, "over"], [CUT - 0.02, "down"]])}) \
		.at(0.0, _open_sky) \
		.during(0.0, CUT + 0.1, _stars) \
		.at(LINE - 0.05, func(c: Cast) -> void: c.f.body.get_meta("sword").visible = true) \
		.at(LINE, func(c: Cast) -> void:
			c.data.way = c.level()
			c.data.foot = Kit.floor_at(c.arena, c.f.global_position)
			Marks.warn(c.arena, c.data.foot + c.data.way * LONG * 0.5, c.data.way, LONG, CUT - LINE, 0.0, 3.0)
			Sfx.at(SFX + "lines", c.f.center(), 2.0, 0.7)) \
		.during(LINE, END, func(c: Cast, _dt: float) -> void: # He can't change his mind now.
			if c.data.has("way"):
				c.f.facing = atan2(-c.data.way.x, -c.data.way.z)) \
		.at(CUT, func(c: Cast) -> void:
			if not c.data.has("way"):
				return
			var way: Vector3 = c.data.way
			var at: Vector3 = c.data.foot
			c.line({"from": at + Vector3.UP * 1.0, "dir_line": way, "length": LONG, "width": 1.7, "dmg": 20.0, "knock": 24.0, "lift": 0.45, "melee": false, "low": true, "key": "cut", "dir": way, "sound": SFX + "hit_big"})
			c.sound(SFX + "slash", 6.0, 0.8)
			Marks.crescent(c.f, 5.0, -95.0, 95.0, 62.0, 0.55, 0.5, 0.6)
			Marks.tear(c.arena, at + way * LONG * 0.5, way, LONG, 3.8, 6.0, 0.6, 1.0)
			for w: Variant in c.arena.views:
				w.shake_at(at + way * 6.0, 1.0)) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("The Roaring")
			c.f.body.get_meta("sword").visible = true
			_ink(c.f).wild = 0.0
			for k: String in ["sky", "stars", "bits"]:
				if c.data.has(k) and is_instance_valid(c.data[k]):
					c.data[k].queue_free()
					c.data.erase(k))


static func _open_sky(c: Cast) -> void:
	c.f.body.get_meta("sword").visible = false # He doesn't need it yet.
	c.f.mem.bare = false
	Kit2.jam(c, "music/ult_roaring_knight", 9.9, true) # It fades out by itself, long after the cut.
	c.data.at = Kit.floor_at(c.arena, c.f.global_position)
	c.data.high = c.f.global_position.y
	c.data.turn = c.rng.randf() * TAU
	c.data.spin = 1.0 if c.rng.randf() > 0.5 else -1.0
	c.data.hits = {}
	c.data.waves = []
	c.f.buff("The Roaring", END, {"taken": HARD})
	if DisplayServer.get_name() == "headless":
		return
	c.data.sky = Marks.sky(c.arena, c.data.at, SKY)
	c.data.stars = Marks.stars(WAVES * EACH)
	c.data.bits = Marks.stars(WAVES * EACH * BITS, true)
	for k: String in ["stars", "bits"]:
		c.arena.fx.add_child(c.data[k])
		c.data[k].global_transform = Transform3D(Basis.IDENTITY, c.data.at)


## Where the stars of a wave go, once it leaves him: out of the middle of his body to all sides, up and down too, more of them level than
## steep. [where from, [direction, metres until something is in the way, whether that is a floor] for each]
static func _wave(c: Cast, wave: int) -> Array:
	var from: Vector3 = c.f.center()
	var ways := []
	for i in EACH:
		var y := 1.0 - 2.0 * (i + 0.5) / EACH
		y = signf(y) * pow(absf(y), 1.6)
		var a: float = c.data.turn + i * 2.39996 + wave * 1.1 * c.data.spin
		var way := Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y))
		var hit := c.arena.ray(from, from + way * 24.0)
		ways.append([way, 99.0, false] if hit.is_empty() else [way, maxf(from.distance_to(hit.position) - 0.5, 0.3), hit.normal.y > 0.6])
	return [from, ways]


## Where a star is after so many metres. Off a floor it bounces, at a wall it stays. All of them turn round him a little as they go.
static func _star(c: Cast, wave: Array, i: int, far: float) -> Vector3:
	var one: Array = wave[1][i]
	var way: Vector3 = one[0]
	var at := way * far
	if far > one[1]:
		at = way * one[1]
		if one[2]:
			at += Vector3(way.x, -way.y, way.z) * (far - one[1])
	return wave[0] + at.rotated(Vector3.UP, minf(far, one[1] if not one[2] else far) * 0.04 * c.data.spin)


## How far around it a star hurts when it bursts, by how far it has come. The far ones are larger, as there is more room between them.
static func _wide(far: float) -> float:
	return 1.4 + 0.08 * far


static func _stars(c: Cast, _dt: float) -> void:
	if not c.data.has("at"):
		return
	if c.mine(): # He rises and stays there.
		c.f.velocity.y = clampf((c.data.high + 1.8 - c.f.global_position.y) * 4.0, -3.0, 4.0)
	var shown: bool = c.data.has("stars")
	if shown:
		Marks.sky_at(c.data.sky, c.t / END, smoothstep(0.1, 0.6, c.t) * (1.0 - smoothstep(CUT - 0.05, CUT + 0.1, c.t)), c.f.center())
	var red := smoothstep(STOP, STOP + 0.25, c.t)
	var gone := c.t - BURST
	if gone >= 0.0 and not c.data.has("burst"):
		c.data.burst = true
		Sfx.at(SFX + "burst", c.f.center(), 2.0)
		_ink(c.f).wild = 0.6
		for w: Variant in c.arena.views:
			w.shake_at(c.f.center(), 0.6)
	if gone > 1.35:
		return
	var hurts := c.mine() and gone < 0.12
	var whom: Array[Fighter] = []
	if hurts:
		whom = c.arena.targets(c.f)
	var base: Vector3 = c.data.at
	for w in WAVES:
		var age := minf(c.t, STOP) - 0.5 - w * EVERY
		if age <= 0.0:
			break
		if c.data.waves.size() <= w:
			c.data.waves.append(_wave(c, w))
		var wave: Array = c.data.waves[w]
		var far := FAST * age
		for i in EACH:
			var n := w * EACH + i
			var at := _star(c, wave, i, far)
			if shown:
				var size := clampf(0.12 + far * 0.07, 0.0, 0.62 + far * 0.02) * (1.0 + 0.25 * red * (1.0 + sin(c.t * 40.0)) * 0.5)
				var tint := Color(1, 1, 1, 0.92).lerp(Color(1.0, 0.0, 0.03, 1.0), red)
				if gone > 0.0:
					size = lerpf(size, _wide(far) * 0.6, minf(gone / 0.12, 1.0))
					tint = Color(1.0, 0.0, 0.03).lerp(Color(1.1, 1.1, 1.2), minf(gone / 0.08, 1.0))
					tint.a = 0.55 * maxf(1.0 - gone * 5.5, 0.0) # So many at once would be one white flash.
				(c.data.stars as MultiMeshInstance3D).multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.BACK, c.t * 0.8 + i).scaled(Vector3.ONE * size), at - base))
				(c.data.stars as MultiMeshInstance3D).multimesh.set_instance_color(n, tint)
				if gone > 0.0:
					for k in BITS:
						var y := 1.0 - 2.0 * (k + 0.5) / BITS
						var a: float = n * 1.7 + k * 2.39996
						var out := Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y)) * (4.6 * gone * (1.0 - 0.28 * gone))
						(c.data.bits as MultiMeshInstance3D).multimesh.set_instance_transform(n * BITS + k, Transform3D(Basis(Vector3.BACK, gone * 5.0 + k).scaled(Vector3.ONE * 0.15), at - base + out))
						(c.data.bits as MultiMeshInstance3D).multimesh.set_instance_color(n * BITS + k, Color(1.3, 1.3, 1.4, clampf(1.7 - gone * 1.35, 0.0, 1.0)))
			if not hurts:
				continue
			if gone < 0.0:
				_touch(c, whom, wave[0], at, 0.5 + 0.02 * far, {"dmg": 3.5, "knock": 3.0, "lift": 0.1, "key": "w%d" % w, "more": true, "flurry": true}, 4)
			else:
				_touch(c, whom, wave[0], at, _wide(far), {"dmg": 11.0, "knock": 9.0, "lift": 0.4, "key": "burst", "more": true}, 9)


## Whoever a star meets. Nobody is hit by more than `most` of them.
static func _touch(c: Cast, whom: Array[Fighter], from: Vector3, at: Vector3, radius: float, o: Dictionary, most: int) -> void:
	for v in whom:
		var d := v.global_position + Vector3.UP * v.def.height * 0.5 * v.size() - at
		if absf(d.y) > v.def.height * 0.5 + radius or Vector2(d.x, d.z).length() > radius + v.radius() or c.data.hits.get(v.seat, 0) >= most:
			continue
		if c.arena.wall_between(from, at):
			continue
		var h := o.duplicate()
		h.merge({"dir": Vector3(at.x - from.x, 0, at.z - from.z), "melee": false, "sound": SFX + "hit"})
		if c.hit(v, h):
			c.data.hits[v.seat] = c.data.hits.get(v.seat, 0) + 1


# --- As a computer player --------------------------------------------------------------------------------------------

## The sword and the lines from afar, the bird to get close, F when it gives a lot back.
## Hit and run, as the owner wants him: he stalks from mid range and pokes with the sword, goes in as the bird when he sees an opening, cuts and tears
## for a while, wipes off what that cost him, and is gone again. Whoever shoots gets no rest: at them he goes whenever he can, and stays on them.
func habits(f: Fighter, b: Bot) -> void:
	if b.doing(1) and f.mem.get("sly", false) and f.cast.charge * f.cast.move.hold_max < 0.35: # More often than not he picks them for his sword, which takes him a moment.
		b.hold = Intent.SPECIAL
	if not b.kites: # Only to compare (tools/check/bots.tscn --still): as he used to be.
		b.want = {1: 1.6 if b.far > 3.0 else 0.8, 2: 2.0 if b.far > 4.5 else 0.3, 4: 3.0 if _owed(f) > 18.0 else 0.0, 5: 1.6 if b.far > 3.0 else 0.7, 3: 3.0 if b.near < 11.0 else 0.0}
		return
	var now := f.arena.clock
	var prey := Bot.shoots(b.goal)
	var owed := _owed(f)
	var open := _opening(b)
	var life := Bot.life(f)
	var mode: String = b.memo.get("mode", "stalk")
	var since: float = now - float(b.memo.get("since", now))
	# In danger: nearly done, or two on him, and nothing left to wipe it off with.
	var danger := not (b.can(4) and owed > 12.0) and (life < 0.3 and Bot.life(b.goal) > life or life < 0.6 and b.around(5.0) > 1)
	match mode:
		"stalk":
			if not danger and (prey or b.can(2) and b.far < 12.0 and b.sight and (open or since > 2.5 and b.chance(0.6)) or b.far < 6.0 and open):
				mode = "in"
		"in":
			var cost: float = float(b.memo.get("had", f.health)) - f.health # It has to be worth it.
			var dear := cost > 25.0 and not (b.can(4) and owed > 12.0)
			if danger or not prey and (since > 5.0 and not b.busy(b.goal) or since > 1.2 and dear):
				mode = "out"
				b.memo.dear = danger or dear
			elif not prey and since > 1.0 and b.far > 9.0: # They got away: from the start.
				mode = "stalk"
		"out":
			if b.near > 8.0 or since > 1.8 or not danger and (open or prey) and since > 1.0:
				mode = "stalk"
	if mode != b.memo.get("mode", ""):
		b.memo.mode = mode
		b.memo.since = now
		b.memo.had = f.health
	# Wipes it off once it is worth it, sooner when it could be his last chance.
	b.want = {1: 0.0, 2: 0.0, 3: 3.0 if b.near < 11.0 and mode != "out" else 0.0, 4: 12.0 if owed > (10.0 if life < 0.35 else 16.0) else 0.0, 5: 0.0}
	match mode:
		"stalk":
			b.keep = Vector2(8.0, 13.0)
			b.want[0] = 1.0 if b.far < 3.5 else 0.0
			b.want[1] = 8.0 if b.far > 4.0 else 0.0
			b.want[5] = 3.0 if open and b.far > 4.0 else 0.0
			if b.near < 5.5 and not open:
				b.go = b.away()
		"in":
			b.stick()
			b.keep = Vector2(0.0, 2.4) # Right up to them.
			b.from[2] = Vector2(3.0, 11.5)
			b.want[2] = 30.0 if b.far > 3.5 and b.sight else 0.0 # Through them, and they come along.
			b.want[5] = 6.0 if b.busy(b.goal) and b.far > 2.0 else 1.5 if b.far > 2.5 else 0.5
			b.want[1] = 3.0 if b.far > 4.0 else 0.5
			if b.far > 4.5 and b.far < 14.0 and b.sight and absf(b.to.y) < 2.0 and not b.can(2) and f.dodge_wait <= 0.0 and f.cast == null and b.chance(float(b.brain.dodge) * 12.0):
				b.go = (b.to * Vector3(1, 0, 1)).normalized() # After them.
				b.hold |= Intent.DODGE
		"out":
			b.go = b.away()
			b.want[1] = 3.0 if b.near > 5.0 else 0.0
			if b.memo.has("slip") or b.near < 5.0 and b.can(2) and b.go != Vector3.ZERO and (danger or b.memo.get("dear", false) or b.wait_for(5) > 0.0 and b.wait_for(4) > 0.0) and b.chance(3.0):
				_slip(f, b)
				return
			if b.near < 4.0 and f.dodge_wait <= 0.0 and f.cast == null and b.chance(float(b.brain.dodge) * 12.0):
				b.hold |= Intent.DODGE
	b.memo.erase("slip")


## Whether now is the time to go for them: they can't get out of the way, have just missed, look elsewhere, or have somebody else on their hands.
static func _opening(b: Bot) -> bool:
	var v := b.goal
	if v.untouchable():
		return false
	if b.busy(v) or Bot.life(v) < 0.25 or not b.faces(v):
		return true
	if v.cast and v.cast.t > v.cast.move.cancel * 0.6 + b._lag and b.far > v.cast.move.reach:
		return true
	return v.last_hit_by >= 0 and v.last_hit_by != b.f.seat and v.stun > 0.0


## Away as the bird: he has to look there first.
func _slip(f: Fighter, b: Bot) -> void:
	if not b.memo.has("slip"):
		b.memo.slip = b.go
		b.memo.slip_till = f.arena.clock + 0.6
	var way: Vector3 = b.memo.slip
	b.go = way
	b.look = f.global_position + Vector3.UP * f.def.height * 0.95 + way * 10.0
	b.want = {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
	if not b.can(2) or f.arena.clock > float(b.memo.slip_till):
		b.memo.erase("slip")
	elif (f.aim() * Vector3(1, 0, 1)).angle_to(way) < 0.35:
		b.hold |= Intent.TRICK
