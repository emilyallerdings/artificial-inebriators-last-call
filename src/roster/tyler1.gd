extends "res://src/roster/parts/guest.gd"
## League of Legends, bottom lane, Draven every game: axes that bounce off people and want to be caught, a scoop of pre-workout,
## and two axes as big as he is. Then the keyboard goes.

const Roller := preload("res://src/roster/parts/roller.gd")
const Falling := preload("res://src/roster/parts/draven_axe.gd")
const Rush := preload("res://src/roster/parts/blood_rush.gd")
const Lasso := preload("res://src/roster/parts/headset_lasso.gd")
const Lane := preload("res://src/roster/parts/rat_lane.gd")

const RED := Color("e0563a")
const GOLD := Color("ffc93a")
const MOST := 2 ## Axes in the air at once, and catches saved up.
const THROW := 17.0 ## How far the headset goes, in metres.
const PULL := 0.36 ## Seconds to pull somebody in...
const DAZED := 0.6 ## ...and how long they stand there then.
const POWDER := Color(0.95, 0.2, 0.18, 0.95)
const LEANS := 45.0 ## Degrees a second an axe turns towards somebody...
const LEANS_IN := 11.0 ## ...who is no more than this beside its way.
const KEPT := 7.0 ## Seconds a caught axe keeps spinning.
const RUSH_FOR := 7.0
const ULT_OUT := 27.0
const ULT_BACK := ULT_OUT ## As fast as on the way out (the owner's wish).
const ULT_TURN := 75.0 ## At the far end they slow down, stop and speed up again, at so many m/s2: 0.7 s in all.
const ULT_FAR := 32.0 ## Metres, or to the border if that is nearer.
const ULT_SPIN := -2000.0 ## Degrees a second, always: also while they turn back (the owner's wish).
const STUNNED := [0.9, 3.0] ## The axes stun on the way out until they are due back, but never shorter or longer than this.


func setup() -> void:
	guest("TYLER1", "Alpha. Draven main. Extremely loud.", "Brawler", Weight.HEAVY, RED, 1.7, 0.5)
	sounds = {"punch": "sfx/tyler1/fist", "punch_heavy": "sfx/tyler1/body", "launch": "", "dash": "sfx/tyler1/sneaker", "ult_start": ""} # His own song and shout start the ultimate.
	attack = [_axe(0), _axe(1)]
	special = _keyboard()
	trick = _rush()
	power = _with(Arts.shout(Arts.steer("Run It Down Mid", "Naruto-runs straight down the lane. Aim to steer.", "MID", 7.0, 17.0, 0.95, {"dmg": 11.0, "knock": 17.0}, {"anim": _naruto(), "noise": ""}), "RUN IT DOWN", 0.05, 1.2)).at(0.0, _clip.bind("mid", -2.0))
	gadget = _grapple()
	ult = Arts.shout(Arts.tune(Arts.ult(_whirling_death()), "ult_tyler1", 3.0), "WELCOME TO THE LEAGUE OF DRAVEN", 0.0, 0.62).at(0.0, _clip.bind("ult", -6.0))


## Shows one thing in his hands while a move runs, and puts the axes away.
func _with(m: Move, what := "") -> Move:
	return m.at(0.0, func(c: Cast) -> void:
			if what != "":
				(c.f.get_meta(what) as Node3D).visible = true
			(c.f.get_meta("axe_l") as Node3D).visible = false
			(c.f.get_meta("axe_r") as Node3D).visible = false) \
		.after(func(c: Cast) -> void:
			if what != "":
				(c.f.get_meta(what) as Node3D).visible = false
			(c.f.get_meta("axe_l") as Node3D).visible = true
			(c.f.get_meta("axe_r") as Node3D).visible = true)


# --- Spinning axes ---------------------------------------------------------------------------------------------------

func _axe(i: int) -> Move:
	var keys: Array
	if i == 0: # Over the shoulder with the right, the other hand points at them; it ends down by the left hip.
		var far := {"spine": [6, 8], "chest": [22, 40], "head": [-18, -34], "arm_r": [62, -26], "fore_r": 12, "hand_r": [28, 0], "arm_l": [-34, 34], "fore_l": 70}
		keys = [[0.0, {}], [0.1, {"spine": [-8, -6], "chest": [-14, -36], "head": [10, 32], "arm_r": [158, 34], "fore_r": 112, "hand_r": [-24, 0], "arm_l": [84, 4], "fore_l": 12}],
			[0.15, {"spine": [4, 4], "chest": [10, 26], "head": [-6, -22], "arm_r": [106, -2], "fore_r": 4, "hand_r": [10, 0], "arm_l": [-6, 34], "fore_l": 84}, "in"], [0.22, far], [0.31, far], [0.42, {}]]
	else: # And the left comes round flat from the side, backhand first, like Draven's.
		var wide := {"spine": [4, 12], "chest": [4, 38], "head": [-4, -40], "arm_l": [58, 76], "fore_l": 6, "hand_l": [-26, 0], "arm_r": [-26, 40], "fore_r": 88}
		keys = [[0.0, {}], [0.1, {"spine": [12, -14], "chest": [10, -48], "head": [-12, 50], "arm_l": [74, -38], "fore_l": 96, "hand_l": [26, 0], "arm_r": [-14, 26], "fore_r": 60}],
			[0.15, {"spine": [6, 2], "chest": [4, 10], "head": [-6, -10], "arm_l": [88, 14], "fore_l": 8, "arm_r": [-10, 40], "fore_r": 88}, "in"], [0.22, wide], [0.31, wide], [0.42, {}]]
	var hand := "axe_r" if i == 0 else "axe_l"
	return Move.new("Spinning Axe", "Bounces off whoever it hits. Stand in the golden mark to catch it: the next one hits much harder.").time(0.42, 0.34).with({"reach": 12.0, "walk": 0.75, "icon": "AXE", "anim": Clip.make(0.42, keys)}) \
		.at(0.0, _faster) \
		.at(0.14, func(c: Cast) -> void:
			var hot: bool = int(c.f.mem.get("spin", 0)) > 0
			if hot:
				c.f.mem.spin -= 1
				c.f.mem.spin_left = KEPT
			c.shoot({"look": "throwing_axe", "color": GOLD if hot else RED, "scale": 2.3 if hot else 1.6, "dmg": 13.0 if hot else 4.0, "knock": 13.0 if hot else 3.0, "speed": 38.0, "life": 0.4, "radius": 0.42, "spin": -1700.0,
				"on_tick": _leans, "tag": "axe", "word": "DRAAAVEN" if hot else "", "sound": "sfx/tyler1/axe_deep" if hot else "sfx/tyler1/axe_hit"})
			(c.f.get_meta(hand) as Node3D).visible = false # It is in the air; the next one comes from his belt.
			c.sound("axe_throw", 0.0 if hot else -3.0, 0.85 if hot else 1.05)
			if hot:
				c.fx().ring(c.f.muzzle(0.7), 1.1, GOLD, 0.2, c.aim())) \
		.at(0.33, _show.bind(hand)) \
		.after(_show.bind(hand))


## Leans a little towards whoever is nearly in the way.
static func _leans(s: Shot, dt: float) -> void:
	var have := s.velocity.normalized()
	var best := deg_to_rad(LEANS_IN)
	var want := Vector3.ZERO
	for v in s.cast.arena.enemies(s.cast.f):
		var to := v.center() - s.global_position
		var off := have.angle_to(to)
		if off < best and to.length() < 16.0 and not v.flag("unseen") and not v.untouchable() and not s.cast.arena.wall_between(s.global_position, v.center()):
			best = off
			want = to.normalized()
	if want != Vector3.ZERO and best > 0.001:
		s.velocity = have.slerp(want, minf(1.0, deg_to_rad(LEANS) * dt / best)) * s.velocity.length()


static func _show(c: Cast, hand: String) -> void:
	(c.f.get_meta(hand) as Node3D).visible = true


## The pre-workout is in his arms too.
static func _faster(c: Cast) -> void:
	if c.f.has_buff("rush"):
		c.rate = 1.35
		c.f.body.clip_rate = 1.35


## Every machine, when an axe really hit: his own says where it comes down.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag == "lasso":
		_got(f, victim)
		return
	if tag == "giant_back":
		victim.unbuff("axed")
		return
	if tag != "axe" or not f.is_local or not f.alive() or Falling.of(f).size() >= MOST:
		return
	f.arena.tell.rpc(f.seat, "axe", victim.center() + Vector3.UP * 0.4, _landing(f))


## Where he will be if he keeps walking like this, more or less. Never in a wall or over an edge.
static func _landing(f: Fighter) -> Vector3:
	var go := f.velocity * Vector3(1, 0, 1)
	go = go.normalized().rotated(Vector3.UP, randf_range(-0.4, 0.4)) * clampf(go.length() * 0.95, 3.0, 8.0) if go.length() > 1.5 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 1.0)
	for part: float in [1.0, 0.6, 0.3, 0.0]:
		var p := f.global_position + go * part
		var h := f.arena.ray(p + Vector3.UP * 1.4, p + Vector3.DOWN * 4.0)
		if not h.is_empty() and h.normal.y > 0.6 and not f.arena.wall_between(f.center(), h.position + Vector3.UP * 0.9):
			return h.position
	return Kit.floor_at(f.arena, f.global_position)


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	match what:
		"axe":
			Falling.drop(f, a, b)
			Sfx.at("sfx/tyler1/axe_fall", b, 0.0)
		"caught":
			for n: Node3D in Falling.of(f):
				if n.to.distance_to(a) < 0.1:
					n.end(true)
			f.mem.spin = mini(int(f.mem.get("spin", 0)) + 1, MOST)
			f.mem.spin_left = KEPT
			f.cooldowns[2] = maxf(f.cooldowns[2] - 2.0, 0.0) # As in League, catching brings Blood Rush back sooner.
			f.arena.fx.ring(a + Vector3.UP * 0.15, 2.0, GOLD, 0.3)
			f.arena.fx.burst(f.center(), {"count": 16, "speed": 5.0, "color": GOLD, "size": 0.09, "life": 0.45, "gravity": -2.0})
			f.arena.fx.word("CAUGHT", f.top() + Vector3.UP * 0.3, GOLD, 0.7, 0.5)
			Sfx.at("sfx/tyler1/axe_catch", f.center(), 1.0)
			if f.cast == null and f.state == Fighter.S.FREE: # Snatches it out of the air.
				f.body.play(_snatch())
		"lasso":
			_throw(f, a, b)
		"recall":
			f.mem.recall = true


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	if int(f.mem.get("spin", 0)) > 0:
		f.mem.spin_left = float(f.mem.get("spin_left", 0.0)) - dt
		if f.mem.spin_left <= 0.0 or not f.alive():
			f.mem.spin = 0
	# A caught axe keeps spinning in his hand.
	for k in 2:
		var axe: Node3D = f.get_meta("axe_r" if k == 0 else "axe_l")
		var hot: bool = int(f.mem.get("spin", 0)) > k
		(axe.get_node("Hoop") as Node3D).visible = hot
		axe.rotation.x = axe.rotation.x - 22.0 * dt if hot else 0.0
	if f.is_local:
		var next: Array = Falling.of(f)
		if next.is_empty():
			f.mem.erase("lure")
		else:
			f.mem.lure = next[0].to # Bots go and stand there.
		if f.intent.pressed & Intent.ULT and int(f.mem.get("giants", 0)) > 0 and not f.mem.get("recall", false) and (f.cast == null or f.cast.slot != 3 or f.cast.t > 0.7):
			f.arena.tell.rpc(f.seat, "recall", Vector3.ZERO, Vector3.ZERO)


## One hand up for the axe, and down with it to the chest.
static func _snatch() -> Clip:
	var got := {"spine": [8, 0], "chest": [10, 16], "head": [-12, -12], "arm_r": [46, 30], "fore_r": 104, "arm_l": [-16, 34], "fore_l": 76}
	return Clip.make(0.44, [[0.0, {}], [0.07, {"spine": [-6, 0], "chest": [-12, -18], "head": [-24, 12], "arm_r": [168, 12], "fore_r": 14, "arm_l": [-10, 40], "fore_l": 50}], [0.18, got, "in"], [0.28, got], [0.44, {}]])


# --- Blood Rush ------------------------------------------------------------------------------------------------------

func _rush() -> Move:
	# The arm is worked out so that the open end of the tub is right above his open mouth.
	var lift := {"spine": -8, "chest": -16, "neck": -8, "head": -34, "jaw": 28, "arm_l": [132, 17, 46], "fore_l": [78, 56], "hand_l": [3, 5, 22], "fist_l": 0.6, "arm_r": [10, 26], "fore_r": 70}
	var dump := lift.duplicate()
	dump.merge({"arm_l": [158, 6, 50], "fore_l": [62, 80], "hand_l": [-30, 20, 23]}, true)
	var jolt := lift.duplicate()
	jolt.merge({"arm_l": [162, 2, 61], "fore_l": [53, 78], "hand_l": [-33, 20, 23], "head": -37}, true)
	var crouch := {"spine": 26, "chest": 20, "head": 14, "arm_l": [-10, 34], "arm_r": [-10, 34], "fore_l": 100, "fore_r": 100, "leg_l": [40, 16], "leg_r": [40, 16], "shin_l": 70, "shin_r": 70, "hips_at": [0, -0.2, 0], "fist_l": 1, "fist_r": 1}
	var scream := {"spine": -10, "chest": -22, "head": [-26, 0], "jaw": [30, 0], "arm_l": [14, 62], "arm_r": [14, 62], "fore_l": 96, "fore_r": 96, "leg_l": [18, 20], "leg_r": [18, 20], "shin_l": 34, "shin_r": 34, "hips_at": [0, -0.1, 0], "fist_l": 1, "fist_r": 1}
	var shake := scream.duplicate()
	shake.merge({"chest": [-18, 5], "head": [-30, 5]}, true)
	var anim := Clip.make(1.45, [[0.0, {}], [0.14, lift], [0.2, lift], [0.27, dump], [0.33, jolt], [0.38, dump], [0.44, jolt], [0.5, dump], [0.6, crouch], [0.72, scream, "in"], [0.84, shake], [0.94, scream], [1.04, shake], [1.14, scream], [1.45, {}]])
	return _with(Move.new("Blood Rush", "Dry-scoops the pre-workout and screams: faster feet, faster and harder axes.").time(1.45, 1.1).with({"cooldown": 14.0, "reach": 14.0, "icon": "RUSH", "walk": 0.45, "tough": true, "anim": anim}), "tub") \
		.at(0.05, func(c: Cast) -> void: c.sound("tub", -3.0)) \
		.at(0.24, func(c: Cast) -> void: c.sound("powder", 1.0)) \
		.every(0.24, 0.03, 10, func(c: Cast, i: int) -> void: # Out of the tub, into his mouth; some of it misses.
			var from: Vector3 = (c.f.get_meta("tub") as Node3D).global_transform * Vector3(0, 0.12, 0)
			var to := _mouth(c.f)
			c.fx().burst(from, {"count": 16, "dir": (to - from).normalized(), "spread": 13.0, "speed": 1.5, "color": POWDER, "add": false, "size": 0.07, "life": 0.13, "gravity": 5.0})
			if i % 2 == 0:
				c.fx().burst(to, {"count": 8, "dir": Vector3.UP, "spread": 70.0, "speed": 0.9, "color": Color(POWDER, 0.7), "add": false, "size": 0.07, "life": 0.35, "gravity": 4.0, "grow": 1.2})) \
		.at(0.58, func(c: Cast) -> void: # Away with it.
			(c.f.get_meta("tub") as Node3D).visible = false) \
		.at(0.66, func(c: Cast) -> void:
			c.voice("special")
			c.sound("blood_rush", -3.0)
			c.f.buff("rush", RUSH_FOR, {"speed": 1.45, "damage": 1.25, "jump": 1.1, "color": Rush.RED})
			c.fx().explosion(c.f.global_position + Vector3.UP * 0.4, 1.6, Rush.RED)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 4.5, Rush.RED, 0.5)
			c.fx().dust(c.f.global_position, 22)
			c.fx().light(c.f.center(), Rush.RED, 9.0, 9.0, 0.5)
			c.fx().word("AAAAAAAH", c.f.top() + Vector3.UP * 0.4, Rush.RED, 1.4, 1.0)
			c.blast({"at": c.f.center(), "radius": 2.6, "dmg": 3.0, "knock": 9.0, "melee": false, "key": "scream", "sound": ""}) # The scream is all there is to hear.
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.4)) \
		.every(0.76, 0.1, 4, func(c: Cast, _i: int) -> void:
			c.fx().ring(c.f.head_point(), 1.6, Rush.RED, 0.25, c.flat())
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.12))


## Between his lips, wherever his head is right now.
static func _mouth(f: Fighter) -> Vector3:
	var p := f.body.poser
	var b := p._find("DEF-head")
	return p.sk.global_transform * p.sk.get_bone_global_pose(b) * (p.sk.get_bone_global_rest(b).affine_inverse() * Vector3(0, 1.535, 0.15))


## A tub of it: white, red label, black lid off.
static func _tub() -> Node3D:
	var white := Kit.matte(Color("e9e6e0"), 0.45)
	var red := Kit.matte(Color("b3141a"), 0.5)
	var black := Kit.matte(Color("17161a"), 0.5)
	var n := Kit2.group([Kit2.part(Kit2.tube(0.1, 0.1, 0.22), white), Kit2.part(Kit2.tube(0.102, 0.102, 0.13), red, Vector3(0, -0.01, 0)),
		Kit2.part(Kit2.tube(0.104, 0.104, 0.03), black, Vector3(0, 0.105, 0)), Kit2.part(Kit2.tube(0.085, 0.085, 0.012), Kit.matte(Color("d8323a")), Vector3(0, 0.116, 0))])
	for i in 2:
		var words := Label3D.new()
		words.text = "BLOOD\nRUSH"
		words.font = Type.sign()
		words.font_size = 48
		words.outline_size = 0
		words.pixel_size = 0.0011
		words.modulate = Color("fff4e4")
		words.double_sided = false
		words.position = Vector3(0, -0.01, 0.106 if i == 0 else -0.106)
		words.rotation.y = 0.0 if i == 0 else PI
		n.add_child(words)
	return n


# --- Keyboard --------------------------------------------------------------------------------------------------------

func _keyboard() -> Move:
	var up := {"spine": -14, "chest": [-22, -14], "head": [6, 8], "arm_r": [196, 6], "fore_r": 58, "arm_l": [186, 4], "fore_l": 62, "leg_l": [30, 8], "shin_l": 46, "leg_r": [-14, 10], "shin_r": 20, "jaw": [16, 0]}
	var back := up.duplicate()
	back.merge({"spine": -20, "chest": [-28, -18], "hips_at": [0, -0.1, 0]}, true)
	var down := {"spine": 28, "chest": [26, 0], "head": -30, "arm_r": [104, -8], "fore_r": 8, "arm_l": [104, -8], "fore_l": 8, "leg_l": [58, 8], "shin_l": 62, "leg_r": [-26, 8], "shin_r": 26, "hips_at": [0, -0.24, 0], "jaw": [26, 0], "hand_r": [0, 78]}
	var anim := Clip.make(1.15, [[0.0, {}], [0.22, up], [0.54, back], [0.62, down, "in"], [0.86, down], [1.15, {}]])
	return _with(Move.new("Keyboard Smash", "Winds up, and somebody pays for a missed skill shot. Slow, and sends them flying.").time(1.15, 0.95).with({"cooldown": 7.0, "reach": 3.2, "lunge": 0.0, "icon": "ALT F4", "walk": 0.45, "tough": true, "anim": anim}), "keyboard") \
		.at(0.05, func(c: Cast) -> void:
			c.fx().word("????", c.f.top() + Vector3.UP * 0.35, RED, 1.2, 0.6)
			Sfx.at("sfx/tyler1/question", c.f.top(), 0.0)) \
		.at(0.5, func(c: Cast) -> void:
			if c.mine():
				c.lunge(3.0, 0.1)) \
		.at(0.6, func(c: Cast) -> void:
			var at := c.f.global_position + c.flat() * 1.7
			c.melee({"dmg": 19.0, "knock": 34.0, "lift": 0.42, "reach": 3.4, "arc": 130.0, "word": "ALT F4"})
			c.fx().slash(c.f, RED, 3.4, -70.0, 70.0, 85.0)
			c.fx().ring(at + Vector3.UP * 0.1, 3.4, RED, 0.35)
			c.fx().dust(at, 20)
			c.fx().burst(at + Vector3.UP * 0.4, {"count": 46, "speed": 9.0, "color": Color(0.86, 0.86, 0.83), "add": false, "size": 0.1, "life": 1.0, "gravity": 18.0, "grow": 0.9, "dir": Vector3.UP, "spread": 62.0})
			c.f.body.squash(-0.3)
			c.sound("keyboard", 2.0)
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.45))


# --- Down mid --------------------------------------------------------------------------------------------------------

## Naruto's run: folded forward, face up, both arms straight out behind. The legs go on running by themselves.
static func _naruto() -> Clip:
	var a := {"spine": [40, 0], "chest": [26, 0], "neck": [-18, 0], "head": [-40, 0], "arm_l": [-30, 9], "arm_r": [-30, 9], "fore_l": 0, "fore_r": 0, "hand_l": [-12, 0], "hand_r": [-12, 0], "fist_l": 0.05, "fist_r": 0.05}
	var b := a.duplicate()
	b.merge({"spine": [42, 3], "arm_l": [-33, 11], "arm_r": [-33, 11]}, true)
	return Clip.make(1.15, [[0.0, {}], [0.1, a], [0.4, b, "line"], [0.7, a, "line"], [0.96, b, "line"], [1.15, {}]], {"aims": false})


## One of the owner's own clips, to the end and exactly as recorded. It goes along with him, and never plays twice at once.
static func _clip(c: Cast, event: String, db: float) -> void:
	var key := event + "_sound"
	var old: Variant = c.f.get_meta(key) if c.f.has_meta(key) else null
	if is_instance_valid(old):
		old.queue_free()
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/tyler1/" + event)
	p.bus = &"Sfx"
	p.volume_db = db
	p.unit_size = 16.0
	p.max_distance = 100.0
	p.attenuation_filter_cutoff_hz = 20500.0
	c.f.add_child(p)
	p.position.y = 1.4
	p.play()
	p.finished.connect(p.queue_free)
	c.f.set_meta(key, p)


# --- Headset grapple -------------------------------------------------------------------------------------------------

func _grapple() -> Move:
	var grab := {"chest": [2, -14], "head": [10, 12], "arm_r": [128, 52], "fore_r": 118, "fist_r": 0.7, "arm_l": [30, 20], "fore_l": 70}
	var over := {"chest": [-6, -16], "head": [-4, 10], "arm_r": [172, 16], "fore_r": 22, "fist_r": 1, "arm_l": [62, 10], "fore_l": 40}
	var over2 := over.duplicate()
	over2.merge({"chest": [-4, -8], "arm_r": [164, 30], "fore_r": 34}, true)
	var throw := {"spine": 12, "chest": [12, 32], "head": [-14, -24], "arm_r": [92, -4], "fore_r": 0, "fist_r": 0.6, "arm_l": [-20, 24], "fore_l": 60}
	var anim := Clip.make(1.5, [[0.0, {}], [0.12, grab], [0.22, grab], [0.3, over], [0.37, over2], [0.44, over], [0.51, over2], [0.58, throw, "in"], [1.2, throw], [1.5, {}]])
	return _with(Move.new("Headset Grapple", "Swings the headset like a lasso and throws it. Whoever it catches is pulled in. It flies where you aim, and nowhere else.") \
		.time(1.5, 1.2).with({"cooldown": 8.0, "reach": 14.0, "reach_min": 3.0, "icon": "HEADSET", "walk": 0.5, "anim": anim})) \
		.at(0.18, func(c: Cast) -> void: _lasso(c)) \
		.at(0.24, func(c: Cast) -> void: c.sound("lasso", -2.0)) \
		.at(0.58, func(c: Cast) -> void:
			if c.mine():
				var from := c.f.muzzle(0.5)
				c.arena.tell.rpc(c.f.seat, "lasso", from, _straight(c.f) - from)) \
		.during(0.58, 1.5, _reel) \
		.after(func(c: Cast) -> void:
			Kit2.let_go(c)
			var l: Variant = c.data.get("lasso")
			if is_instance_valid(l) and l._back < 0.0 and not is_instance_valid(l.shot): # Knocked out of it before the throw.
				l.end())


## The point under the reticle, without the help other moves get.
static func _straight(f: Fighter) -> Vector3:
	var eye := f.global_position + Vector3.UP * (f.def.height * 0.95 * f.size() + 0.25)
	var hit := f.arena.ray(eye, eye + f.aim() * 80.0)
	return hit.position if not hit.is_empty() and eye.distance_to(hit.position) > 1.5 else eye + f.aim() * 80.0


## The grapple he is in the middle of, if he is.
func _grappling(f: Fighter) -> Cast:
	return f.cast if f.cast and not f.cast.done and f.cast.move.name == "Headset Grapple" else null


## The headset off his head for this grapple. On a bad line the throw can get here before he has even reached for it.
static func _lasso(c: Cast) -> Variant:
	if not c.data.has("lasso"):
		c.data.lasso = Lasso.take_off(c.f)
	return c.data.lasso


func _throw(f: Fighter, from: Vector3, way: Vector3) -> void:
	var c := _grappling(f)
	var l: Variant = _lasso(c) if c else null
	if c == null or not is_instance_valid(l) or l.done or way.length() < 0.1:
		return
	c.sound("lasso_throw", 1.0)
	l.shot = c.shoot({"made": func() -> Node3D: return Node3D.new(), "trail": false, "color": Color("3a8dff"), "from": from, "dir": way, "speed": 38.0, "life": THROW / 38.0, "radius": 0.5, "homing": 0.0,
		"dmg": 6.0, "knock": 1.0, "hold": PULL + DAZED, "last": true, "tag": "lasso", "word": "GET OVER HERE", "sound": "sfx/tyler1/headset",
		"on_end": func(c2: Cast, at: Vector3) -> void:
			var l2: Variant = c2.data.get("lasso")
			if is_instance_valid(l2) and l2._back < 0.0:
				l2.reel(at)})


## Every machine, when it really caught somebody.
func _got(f: Fighter, v: Fighter) -> void:
	var c := _grappling(f)
	if c == null:
		return
	var l: Variant = _lasso(c)
	c.data.caught = v
	c.data.at = v.global_position
	c.data.gone = 0.0
	if is_instance_valid(l) and not l.done:
		l.reel(v.center(), v)
	f.body.play(Clip.make(PULL + 0.4, [[0.0, {"chest": [12, 32], "arm_r": [92, -4], "fore_r": 0}], [0.1, {"spine": -12, "chest": [-14, -40], "head": [4, 34], "arm_r": [-24, 28], "fore_r": 118, "fist_r": 1, "arm_l": [70, 0], "fore_l": 30, "leg_l": [34, 8], "shin_l": 40, "leg_r": [-16, 10], "hips_at": [0, -0.1, -0.05]}],
		[PULL, {"spine": -12, "chest": [-14, -44], "head": [4, 36], "arm_r": [-30, 28], "fore_r": 122, "fist_r": 1, "arm_l": [20, 20], "fore_l": 80, "leg_l": [34, 8], "shin_l": 40, "leg_r": [-16, 10], "hips_at": [0, -0.1, -0.05]}, "line"], [PULL + 0.4, {}]]))
	f.body.clip_rate = 1.0
	Sfx.at("sfx/tyler1/yank", f.center(), 0.0)


## In the game they are at his feet at once and can't do a thing; what people see is them being dragged there.
func _reel(c: Cast, dt: float) -> void:
	var v: Variant = c.data.get("caught")
	if not is_instance_valid(v):
		return
	c.data.gone += dt
	var k := clampf(c.data.gone / PULL, 0.0, 1.0)
	if v.state == Fighter.S.HELD and v.held_by == c.f and k < 1.0:
		var off: Vector3 = (c.data.at - c.f.hold_point()) * (1.0 - k * k)
		Kit2.carry(c, v, off + Vector3.UP * sin(k * PI) * 0.35, Vector3.ZERO)
		if int(c.data.gone * 60.0) % 3 == 0:
			c.fx().dust(c.f.hold_point() + off, 3, Vector3.UP)
	elif not c.data.get("here", false):
		c.data.here = true
		var l: Variant = c.data.get("lasso")
		if is_instance_valid(l):
			l.here = true
		Kit2.let_go(c)
		c.t = maxf(c.t, 1.2) # Free to hit them.


# --- Whirling Death --------------------------------------------------------------------------------------------------

func _whirling_death() -> Move:
	var back := {"spine": -10, "chest": [-16, 0], "head": [10, 0], "arm_l": [184, 26], "arm_r": [184, 26], "fore_l": 74, "fore_r": 74, "leg_r": [-20, 8], "leg_l": [24, 8], "shin_l": 30}
	var go := {"spine": 22, "chest": [22, 0], "head": -26, "arm_l": [96, 8], "arm_r": [96, 8], "fore_l": 4, "fore_r": 4, "leg_l": [48, 8], "shin_l": 50, "leg_r": [-26, 8], "hips_at": [0, -0.14, 0], "jaw": [24, 0]}
	return Move.new("Whirling Death", "Two huge axes roll far ahead, up and down whatever is in the way, and come back to him, through everybody: stunned on the way out, thrown on the way back. Press again to call them back early.") \
		.time(0.95, 0.75).with({"reach": 26.0, "icon": "R", "walk": 0.2, "anim": Clip.make(0.95, [[0.0, {}], [0.3, back], [0.4, go, "in"], [0.68, go], [0.95, {}]])}) \
		.at(0.38, func(c: Cast) -> void:
			c.f.mem.recall = false
			c.f.mem.giants = 2
			for hand: String in ["axe_r", "axe_l"]:
				(c.f.get_meta(hand) as Node3D).visible = false
			var way := c.flat()
			var far: float = minf(Lane.reach(c.arena, c.f.global_position, way)[2], ULT_FAR)
			var one := {} # One pass hits everybody once, whichever of the two it is.
			var two := {}
			for i in 2:
				var side := way.cross(Vector3.UP) * (1.25 if i == 0 else -1.25)
				var s := c.shoot({"look": "throwing_axe", "color": RED, "scale": 5.0, "trail": false, "dmg": 26.0, "knock": 0.1, "flurry": true, "lift": 0.45, "life": 12.0, "speed": ULT_OUT, "pierce": true, "ghost": true, "spin": ULT_SPIN, "radius": 1.35,
					"from": c.f.global_position + way * 1.2 + side + Vector3.UP * 1.3, "dir": way, "word": "STUNNED", "sound": "sfx/tyler1/giant_hit", "tag": "giant", "on_tick": _roll.bind(far, two),
					"on_end": func(c2: Cast, at: Vector3) -> void:
						c2.fx().ring(at, 1.8, RED, 0.3)
						if is_instance_valid(c2.f):
							c2.f.mem.giants = maxi(int(c2.f.mem.get("giants", 0)) - 1, 0)
							if c2.f.mem.giants == 0: # Both home.
								Sfx.at("sfx/tyler1/axe_catch", at, 0.0, 0.8)})
				s._hits = one
				var blur := Kit.shape(Kit2.hoop(0.235, 0.29), Kit.glow(RED, 2.4, 0.5))
				blur.rotation.z = PI * 0.5
				s._look.add_child(blur)
				if i == 0: # One recording of both, as long as they roll.
					s.sound("sfx/tyler1/giants", 0.0)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.35)) \
		.after(func(c: Cast) -> void:
			for hand: String in ["axe_r", "axe_l"]:
				_show(c, hand))


## Along the floor, ULT_FAR or to the edge of the map: up and down slopes, down ledges and up walls, straight on over nothing at all, and through
## what is too high or too thin to roll over. Then home the same way, wherever he is by then.
static func _roll(s: Shot, dt: float, far: float, back_hits: Dictionary) -> void:
	var f := s.cast.f
	var gone: float = s.get_meta("gone", 0.0) + Vector2(s.velocity.x, s.velocity.z).length() * dt
	s.set_meta("gone", gone)
	s._flown = 0.0 # As strong at the far end as here.
	var v: Vector3 = s.get_meta("flat", s.velocity * Vector3(1, 0, 1)) # Where it is going, also while it climbs a wall.
	if not s.has_meta("back"):
		var left := maxf(far - gone, 0.0) # On the way out they stay where they are until it comes back.
		var secs := clampf(left / ULT_OUT + left / ULT_BACK + 0.7, STUNNED[0], STUNNED[1])
		s.o.stun = secs
		s.o.buff = ["axed", secs, {"root": true, "color": RED}]
		if gone >= far - ULT_OUT * ULT_OUT / (2.0 * ULT_TURN) or f.mem.get("recall", false) or not f.alive():
			s.set_meta("turning", true)
		var home := (f.global_position - s.global_position) * Vector3(1, 0, 1)
		if s.has_meta("turning"):
			v = v.move_toward(home.normalized() * ULT_BACK, ULT_TURN * dt)
		if s.has_meta("turning") and (v.dot(home) >= 0.0 or not f.alive()): # From here on it comes back.
			s.set_meta("back", true)
			s._hits = back_hits
			s.o.merge({"knock": 24.0, "flurry": false, "stun": 0.24, "word": "WHIRLING DEATH", "tag": "giant_back"}, true)
			s.o.erase("buff")
			s.cast.arena.fx.sparks(s.global_position, -v.normalized(), RED, 16)
	else:
		var home := (f.global_position - s.global_position) * Vector3(1, 0, 1)
		v = v.move_toward(home.normalized() * ULT_BACK, ULT_TURN * dt)
		if home.length() < 2.0 or not f.alive():
			s.end(s.global_position, Vector3.UP)
			return
	s.set_meta("flat", v)
	var blocked := Roller.follow(s, dt, v, 1.3, {"step": 0.9, "climb": 9.0, "fall": 80.0, "bridge": true, "steady": true})
	if s.has_meta("back"):
		var up := f.global_position.y + 1.3 - s.global_position.y
		if blocked or (s.get_meta("falling", 0.0) == 0.0 and absf(up) > 1.5 and Vector2(f.global_position.x - s.global_position.x, f.global_position.z - s.global_position.z).length() < 5.0):
			s.velocity.y = clampf(up * 8.0, -ULT_BACK, ULT_BACK) # The last bit to where he stands or jumps.
	var beat := int(gone * 1.2)
	if beat != int(s.get_meta("beat", -1)) and s.get_meta("falling", 0.0) == 0.0:
		s.set_meta("beat", beat)
		var at := s.global_position + Vector3.DOWN * 1.25
		s.cast.arena.fx.burst(at, {"count": 6, "dir": (-v.normalized() + Vector3.UP).normalized(), "spread": 26.0, "speed": 8.0, "color": Color(1.0, 0.62, 0.25), "size": 0.07, "stretch": 3.0, "life": 0.3, "gravity": 14.0})
		s.cast.arena.fx.dust(at, 3, -v.normalized())


func dress(f: Fighter, body: Body) -> void:
	for side: String in ["r", "l"]:
		var axe := body.attach("throwing_axe", "DEF-hand." + side.to_upper(), "blade", Vector3.ZERO, Vector3.ZERO, 1.4)
		var hoop := Kit.shape(Kit2.hoop(0.25, 0.285), Kit.glow(GOLD, 3.0))
		hoop.name = "Hoop"
		hoop.rotation.z = PI * 0.5
		hoop.visible = false
		axe.add_child(hoop)
		f.set_meta("axe_" + side, axe)
	tuck_away(f, "keyboard", body.attach("keyboard", "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO, 2.3))
	tuck_away(f, "tub", body.attach(_tub(), "DEF-hand.L", "blade", Vector3(0, 0.02, 0.04), Vector3(0, 0, 25), 1.0))
	Rush.on(f)


# --- As a computer player --------------------------------------------------------------------------------------------

## Axes from a little way off, and always under the next one (see mem.lure). Whoever the headset brings gets the keyboard.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(4.5, 9.0)
	b.want = {1: 6.0 if b.busy(b.goal) and b.far < 3.6 else 0.8, 2: 2.0 if b.sight and not f.has_buff("rush") else 0.0, 4: 0.8 if b.far > 7.0 else 0.0, 5: 1.6}
	b.from[5] = Vector2(4.0, 12.0)
	if f.has_buff("rush") or (b.busy(b.goal) and b.can(1)):
		b.keep = Vector2(2.0, 6.0)
	b.want[3] = 2.0 if b.around(20.0) > 1 or b.busy(b.goal) else 0.5
