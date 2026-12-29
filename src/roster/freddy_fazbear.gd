extends "res://src/roster/parts/guest.gd"
## Five Nights at Freddy's: the microphone, the pizza, the vents, the dark, and the bite.


func setup() -> void:
	guest("FREDDY FAZBEAR", "Works nights. Midnight to six.", "Heavy", Weight.HEAVY, Color("b9783f"), 2.0, 0.55)
	sounds = {"punch": OWN + "paw", "punch_heavy": OWN + "paw", "launch": "", "whoosh": OWN + "swing", "dash": OWN + "dash", "step": OWN + "step", "land": OWN + "land", "ult_start": ""}
	attack = [_mic_check(0), _mic_check(1)]
	special = Arts.boomerang("Pizza Party", "A whole pizza, thrown flat. It comes back.", "PIZZA", 5.0, {"made": Props.pizza, "color": Color("f2c14b"), "spin": 0.0, "dmg": 7.0, "knock": 8.0, "shot_sound": "toss", "sound": OWN + "splat"})
	special.anim = _serve()
	gadget = Arts.shout(Arts.hear(_jumpscare(), "jumpscare", GRAB), "AAAAAAA!", 0.2, 1.4)
	trick = Arts.hear(Arts.hear(Arts.behind("Vent Crawl", "Goes in a vent here and comes out behind somebody.", "VENT", 8.0, 14.0, OUT, {"dmg": 8.0, "knock": 11.0}), "duct_in"), "duct_out", OUT, -3.0)
	trick.anim = _climb_out()
	power = Arts.shout(Arts.boost("Power Outage", "The power is out. He can't be seen for three seconds.", "0%", 11.0, 3.0, {"unseen": true, "speed": 1.35, "damage": 1.2}), "POWER 0%", 0.1, 0.9)
	power.anim = _shut_off()
	ult = Arts.shout(Arts.tune(Arts.ult(_bite()), "ult_freddy_fazbear", 1.8), "THE BITE OF '87", 0.0, 1.3)
	for m: Move in attack + [special]: # Whoever these kill falls down on the spot.
		m.drops = true


const OWN := "sfx/freddy_fazbear/"
const OUT := 0.6 ## Out of the vent again.


## A tray arm: swings back in two jerks, then the forearm flicks the pizza off flat.
static func _serve() -> Clip:
	var back := {"chest": [2, 34], "arm_r": [70, -34], "fore_r": 96, "head": [-4, -26]}
	var out := {"chest": [8, 4], "arm_r": [88, 0], "fore_r": 4, "fist_r": 0.1, "head": [-4, 0]}
	return Clip.make(0.5, [[0.0, {}], [0.06, {"chest": [0, 18], "arm_r": [50, -10], "fore_r": 80, "head": [0, -8]}], [0.13, back], [0.18, out, "in"], [0.34, out, "line"], [0.4, {"chest": [2, -4], "arm_r": [50, 12], "fore_r": 40}], [0.5, {}]])


## Folds up small to fit, and comes out with both arms from below.
static func _climb_out() -> Clip:
	var small := {"spine": 20, "chest": [18, 0], "head": [-10, 0, 0], "arm_l": [50, 4], "arm_r": [50, 4], "fore_l": 120, "fore_r": 120}
	var hit := {"spine": 8, "chest": [6, 0], "head": [-12, 0, 0], "jaw": 22, "arm_l": [104, 12], "arm_r": [104, 12], "fore_l": 8, "fore_r": 8, "fist_l": 0.2}
	return Clip.make(OUT + 0.5, [[0.0, {}], [0.12, small], [OUT, small, "line"], [OUT + 0.12, hit, "in"], [OUT + 0.3, hit, "line"], [OUT + 0.5, {}]])


## No power: whatever he was holding up drops, the head last.
static func _shut_off() -> Clip:
	var off := {"spine": 14, "chest": [16, 0], "arm_l": [16, 8], "arm_r": [16, 8], "fore_l": 12, "fore_r": 12}
	var nod := off.merged({"head": [30, 0, 8], "jaw": 12}, true)
	return Clip.make(0.45, [[0.0, {}], [0.1, off, "in"], [0.18, nod, "in"], [0.34, nod, "line"], [0.45, {}]], {"aims": false})


const SNAPS := 0.38 ## When the arm comes loose.


## He was built to wave. The arm goes up in clicks, one servo at a time, his head follows in clicks of its own, and then all of it
## comes down at once.
func _mic_check(i: int) -> Move:
	var up := {"spine": [-6, -4], "chest": [-10, -24], "arm_r": [186, 24], "fore_r": 64, "head": [-6, 34, 22]} if i == 0 else {"spine": [0, 8], "chest": [-2, 34], "arm_r": [112, -52], "fore_r": 88, "head": [-4, -30, -20]}
	var hit := {"spine": [18, 6], "chest": [16, 20], "arm_r": [58, -10], "fore_r": 0, "head": [-24, -16, -6]} if i == 0 else {"spine": [8, -4], "chest": [8, -4], "arm_r": [84, 10], "fore_r": 0, "head": [-10, 8, 8]}
	var rest := {"spine": [0, 0], "chest": [0, 0], "arm_r": [20, 10], "fore_r": 30, "head": [0, 0, 0]}
	var keys := [[0.0, {}]]
	for k in 4: # Click, click, click, click.
		var x := (k + 1) / 4.0
		var p := {}
		for j: String in up:
			var a := _angles(rest[j])
			p[j] = a.lerp(_angles(up[j]), minf(x * 1.2, 1.0) if j == "head" else x)
		keys.append([0.03 + 0.075 * k, p, "hold"])
	var shiver := hit.merged({"chest": _angles(hit.chest) + Vector3(-5, 3, 0), "arm_r": _angles(hit.arm_r) + Vector3(9, 0, 0)}, true)
	keys.append_array([[SNAPS - 0.03, up, "line"], [SNAPS, hit, "in"], [SNAPS + 0.05, shiver], [SNAPS + 0.1, hit], [SNAPS + 0.14, shiver.merged({"head": hit.head}, true)], [SNAPS + 0.18, hit], [0.72, hit, "line"], [0.9, {}]])
	return blow("Mic Check", "The arm goes up one click at a time. It comes down all at once.", "MIC", 0.9, 0.62, 2.7, Clip.make(0.9, keys), {"lunge": 3.4}) \
		.at(0.02, func(c: Cast) -> void: c.sound("servo", -2.0, 1.0 if i == 0 else 0.94)) \
		.at(SNAPS - 0.02, func(c: Cast) -> void:
			c.melee({"dmg": 9.0, "knock": 13.0, "lift": 0.4, "reach": 2.9, "sound": OWN + "mic"})
			if i == 0:
				c.fx().slash(c.f, color, 2.7, -65.0, 65.0, 78.0)
			else:
				c.fx().slash(c.f, color, 2.7, 70.0, -65.0, -10.0)
			c.fx().sparks(c.f.muzzle(0.3, 0.3), Vector3.UP, Color("ffd27a"), 5, 5.0) # Something in the shoulder isn't earthed.
			c.sound("whoosh", -3.0)
			c.f.body.squash(-0.14))


static func _angles(v: Variant) -> Vector3:
	return v if v is Vector3 else (Vector3(v[0], v[1] if v.size() > 1 else 0, v[2] if v.size() > 2 else 0) if v is Array else Vector3(v, 0, 0))


const GRAB := 0.16 ## He has them.
const FLING := 0.98 ## And there they go.


## As in the first game: up from below with the teeth first, then his face fills everything, cocked to one side, and rocks
## between mouth wide open and mouth shut while one arm reaches over.
func _jumpscare() -> Move:
	var low := {"hips_at": [0, -0.3, -0.05], "hips": 10, "spine": 32, "chest": 22, "head": [16, 0, 0], "jaw": 0, "leg_l": [58, 14], "leg_r": [50, 14], "shin_l": 92, "shin_r": 88, "arm_l": [20, 20], "arm_r": [20, 20], "fore_l": 80, "fore_r": 80}
	var body := {"hips_at": [0, 0.02, 0.26], "spine": 18, "chest": [14, -8, 4], "leg_l": [30, 10], "shin_l": 28, "leg_r": [-20, 10], "shin_r": 18, "arm_l": [118, 34], "fore_l": 62, "fist_l": 0.25, "arm_r": [64, 26], "fore_r": 66, "fist_r": 0.3}
	var teeth := _face(body, [-20, 4, 12], [-52, 8, 24], 46, {"spine": 6, "chest": [2, -8, 4], "hips_at": [0, 0.04, 0.12]})
	var open := _face(body, [-18, 6, 12], [-34, 12, 24], 42)
	var shut := _face(body, [-14, 6, 2], [-20, 14, 4], 2, {"spine": 22, "chest": [14, -4, 0], "hips_at": [0, 0.0, 0.34]})
	var wide := _face(body, [-20, 6, 14], [-40, 12, 30], 48, {"chest": [12, -12, 8]})
	var fling := _face(body, [-14, 0, 4], [-32, 0, 6], 44, {"spine": 28, "chest": [22, 0, 0], "arm_l": [84, 40], "arm_r": [84, 40], "fore_l": 8, "fore_r": 8, "hips_at": [0, -0.06, 0.36]})
	var anim := Clip.make(1.3, [[0.0, {}], [0.09, low], [GRAB + 0.02, teeth, "in"], [0.26, open], [0.38, shut], [0.46, shut, "line"], [0.58, wide], [0.66, wide, "line"], [0.76, shut], [0.8, shut, "line"], [0.9, open], [FLING - 0.04, wide, "line"], [FLING, fling, "in"], [FLING + 0.12, fling, "line"], [1.3, {}]], {"aims": false})
	return Move.new("Jumpscare", "He's right in your face. Then you're across the room.").time(1.3, FLING + 0.14).with({"cooldown": 6.5, "reach": 2.4, "lunge": 3.0, "walk": 0.5, "tough": true, "icon": "SCARE", "anim": anim}) \
		.at(0.0, func(c: Cast) -> void: (c.f.get_meta("mic") as Node3D).visible = false) \
		.at(GRAB, func(c: Cast) -> void:
			c.melee({"dmg": 3.0, "knock": 0.0, "reach": 2.5, "arc": 110.0, "hold": FLING - GRAB + 0.3, "flurry": true, "key": "grab", "sound": OWN + "clamp"})
			c.sound("whoosh", -5.0)) \
		.during(GRAB, FLING, func(c: Cast, _dt: float) -> void:
			Kit2.twirl(c.f, sin(c.t * 80.0) * 2.2)
			for v in Kit2.held(c): # They get to see all of it.
				v.facing = c.f.facing + PI
				c.data.got = true
			if c.t > GRAB + 0.3 and not c.data.has("got"):
				c.finish()) \
		.at(FLING, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": 13.0, "knock": 21.0, "lift": 0.4, "dir": c.flat(), "key": "throw", "sound": OWN + "paw"})
			c.fx().slash(c.f, c.f.def.color, 2.6, 60.0, -60.0, 70.0)
			c.sound("whoosh", -1.0, 0.85)) \
		.after(func(c: Cast) -> void:
			(c.f.get_meta("mic") as Node3D).visible = true
			Kit2.twirl(c.f, 0.0)
			Kit2.let_go(c))


static func _face(body: Dictionary, neck: Array, head: Array, jaw: float, more := {}) -> Dictionary:
	var p := body.duplicate()
	p.merge({"neck": neck, "head": head, "jaw": jaw}, true)
	p.merge(more, true)
	return p


const SNAP := 0.46 ## The moment his jaws close.
const CRUNCH := 1.3 ## The moment they close for good.


## He has to be nose to nose with somebody. Then their head is in his mouth, and he shakes it like a dog.
func _bite() -> Move:
	var wide := {"spine": -6, "chest": [-10, 0], "head": -4, "jaw": 24, "arm_l": [70, 62], "arm_r": [70, 62], "fore_l": 38, "fore_r": 38, "fist_l": 0.0, "leg_l": [18, 8], "shin_l": 20, "leg_r": [-14, 8], "shin_r": 14, "hips_at": [0, -0.02, -0.06]}
	var shut := {"spine": 10, "chest": [10, 0], "head": -8, "jaw": 18, "arm_l": [84, 8], "arm_r": [84, 8], "fore_l": 62, "fore_r": 62, "fist_l": 0.8, "leg_l": [34, 8], "shin_l": 34, "leg_r": [-24, 8], "shin_r": 20, "hips_at": [0, -0.06, 0.1]}
	var keys := [[0.0, {}], [0.2, wide], [SNAP - 0.05, wide, "line"], [SNAP, shut, "in"]]
	for i in 5: # Left, right, left, right.
		var shake := shut.duplicate()
		var s := -1.0 if i % 2 else 1.0
		shake.chest = [10, 22 * s, 6 * s]
		shake.head = [-8, 26 * s, 12 * s]
		shake.jaw = 20 if i % 2 else 12
		keys.append([SNAP + 0.14 + i * 0.12, shake, "line"])
	var rear := shut.duplicate()
	rear.merge({"spine": -2, "chest": -4, "head": -16, "jaw": 26}, true)
	var done := shut.duplicate()
	done.merge({"spine": 16, "chest": 16, "head": 4, "jaw": 4}, true)
	keys.append_array([[CRUNCH - 0.1, rear], [CRUNCH, done, "in"], [CRUNCH + 0.22, done, "line"], [CRUNCH + 0.5, {}]])
	return Move.new("The Bite of '87", "Nose to nose or not at all: he bites their head and doesn't let go.").time(CRUNCH + 0.5, CRUNCH + 0.4) \
		.with({"reach": NEAR, "walk": 0.55, "icon": "'87", "anim": Clip.make(CRUNCH + 0.5, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: (c.f.get_meta("mic") as Node3D).visible = false) \
		.at(0.02, func(c: Cast) -> void: c.sound("jumpscare", -5.0)) \
		.at(SNAP, func(c: Cast) -> void:
			c.melee({"dmg": 10.0, "knock": 0.0, "reach": NEAR, "arc": 80.0, "height": 1.2, "hold": CRUNCH - SNAP + 0.5, "flurry": true, "key": "bite", "word": "CHOMP!", "sound": ""})
			c.sound("jaws", 2.0) # They snap shut on thin air too.
			c.f.body.squash(0.12)) \
		.during(SNAP, CRUNCH, func(c: Cast, _dt: float) -> void:
			var who := Kit2.held(c)
			if not who.is_empty():
				c.data.got = true
			elif c.t > SNAP + 0.3 and not c.data.has("got"):
				c.finish() # Thin air.
				return
			for v in who.slice(0, 1):
				_in_mouth(c, v, clampf((c.t - SNAP) / 0.07, 0.0, 1.0))) \
		.every(SNAP + 0.14, 0.12, 5, func(c: Cast, i: int) -> void:
			if c.data.has("got"):
				var at := _mouth(c.f)
				c.sound("gnaw", -1.0, 0.9 + 0.04 * i)
				c.fx().sparks(at, Vector3.UP, Color("ffe9c4"), 8, 7.0)
				c.fx().burst(at, {"count": 8, "speed": 6.0, "color": Color("d6283a"), "add": false, "size": 0.09, "life": 0.5, "gravity": 16.0})
				for w: Variant in c.arena.views:
					w.shake_at(at, 0.12)) \
		.at(CRUNCH, func(c: Cast) -> void:
			if not c.data.has("got"):
				return
			var at := _mouth(c.f)
			for v in Kit2.held(c):
				c.hit(v, {"dmg": 90.0, "knock": 20.0, "lift": 0.45, "dir": c.flat(), "key": "crunch", "word": "CRUNCH!", "sound": ""})
			c.sound("crunch", 4.0)
			c.fx().explosion(at, 2.0, Color("ff4a3a"))
			c.fx().ring(at, 3.0, Color.WHITE, 0.25)
			c.fx().burst(at, {"count": 26, "speed": 11.0, "color": Color("d6283a"), "add": false, "size": 0.12, "life": 0.7, "gravity": 18.0})
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.6)
			c.f.body.squash(-0.2)) \
		.after(func(c: Cast) -> void:
			(c.f.get_meta("mic") as Node3D).visible = true
			Kit2.let_go(c))


## How near they must be, in metres from him to their nearest side: a step closer than any other blow in the game.
const NEAR := 1.05


## The middle of his mouth, wherever his head is right now.
static func _mouth(f: Fighter) -> Vector3:
	var sk := f.body.poser.sk
	var b := f.body.poser._find("DEF-head")
	return sk.global_transform * sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse() * Vector3(0, 1.56, 0.25)


## Hangs somebody by the head from his teeth, leaning in toward him. x: 0 where they stood, 1 all the way in.
static func _in_mouth(c: Cast, v: Fighter, x: float) -> void:
	v.facing = c.f.facing + PI
	var lean := -54.0 * x
	var tall := v.def.height
	var head := Vector3.UP * tall * 0.9 # From the soles up, seen from their own body.
	if v.body.poser:
		var sk := v.body.poser.sk
		var b := sk.get_bone_global_pose(v.body.poser._find("DEF-head"))
		var in_model := v.body.model.global_transform.affine_inverse() * sk.global_transform * (b.origin + b.basis.y.normalized() * tall * 0.05)
		head = Basis(Vector3.UP, PI) * Basis.from_scale(v.body.model.scale) * in_model
	head = Vector3.UP * tall * 0.5 + Basis(Vector3.RIGHT, deg_to_rad(lean)) * (head - Vector3.UP * tall * 0.5)
	var goal := _mouth(c.f) - c.f.hold_point() - Basis(Vector3.UP, v.facing) * head * v.size()
	Kit2.carry(c, v, goal * x, Vector3(lean, 0, 0))


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("mic", body.attach(Props.microphone(), "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO, 1.5))


# --- As a computer player --------------------------------------------------------------------------------------------

## He isn't fast, so he isn't seen: out go the lights or into the vent he goes, and then he is right behind somebody.
func habits(f: Fighter, b: Bot) -> void:
	var dark := f.flag("unseen")
	b.want = {4: 2.0 if b.far > 4.0 and b.far < 16.0 else 0.0, 2: 1.5, 1: 1.2 if b.far > 7.0 and not dark else 0.0, 5: 2.5}
	b.from[4] = Vector2(4.0, 16.0)
	b.from[2] = Vector2(4.5, 14.0)
	if f.ult >= 100.0: # The bite only works nose to nose.
		b.keep = Vector2(0.0, 0.9)
		b.want[3] = 8.0
		b.from[3] = Vector2(0.0, 1.9)
