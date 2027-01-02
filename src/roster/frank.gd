extends "res://src/roster/parts/guest.gd"
## Three people in one, each with nothing but a left and a right mouse button: Frank the ranger, Pink for close up (R) and Salamander
## the mage (F); E brings Frank back.
## Who he is right now stands in f.mem.who; each of the three has a body of its own, and f.body is the one that shows.
## Somebody new to turn into: a body in FORMS, a stance and gait in _LOOKS, an entry in `kits` and a button.

const Chin := preload("res://src/roster/parts/chin.gd")
const Breakdance := preload("res://src/roster/parts/breakdance.gd")
const Rub := preload("res://src/roster/parts/rub.gd")
const Serenade := preload("res://src/roster/parts/serenade.gd")
const TwoGuns := preload("res://src/roster/parts/two_guns.gd")
const PowerGlow := preload("res://src/roster/parts/power_glow.gd")
const Pelvis := preload("res://src/roster/parts/pelvis.gd")
const FORMS := ["frank", "frank_pink", "frank_salamander"]
const SHIRT := Color("9cc4ff")
const PINK := Color("ff5fa6")
const GREEN := Color("79e23c")
const COLORS: Array[Color] = [SHIRT, PINK, GREEN]

var kits: Array = [] ## For each of FORMS: [[the basic attack], the right button].


func setup() -> void:
	guest("FILTHY FRANK", "One man, three problems.", "Trickster", Weight.MEDIUM, SHIRT, 1.75, 0.42)
	changes = true
	sounds = {"punch": "sfx/frank/knee", "punch_heavy": "sfx/frank/kick", "launch": "sfx/frank/fling", "dash": "sfx/frank/dash", "whoosh": "sfx/frank/swish"}
	stance = {"hips": Vector3(0, 0, 0), "spine": Vector3(1, 0, 0), "chest": Vector3(1, 0, 0), "head": Vector3(-1, 0, 4), "arm_l": Vector3(4, 14, 0), "arm_r": Vector3(2, 15, 0), "fore_l": Vector3(22, 0, 0), "fore_r": Vector3(26, 0, 0), "fist_l": Vector3(0.5, 0, 0), "fist_r": Vector3(0.5, 0, 0),
		"leg_l": Vector3(8, 5, 8), "leg_r": Vector3(0, 6, 12), "shin_l": Vector3(12, 0, 0), "shin_r": Vector3(8, 0, 0), "foot_l": Vector3(-4, 0, 0), "foot_r": Vector3(-8, 0, 0), "hips_at": Vector3(0, -0.012, 0)}
	gait = {"kind": "run", "stride": 2.0, "lean": 9.0, "twist": 13.0, "sway": 5.0, "arm": 38.0, "elbow": 60.0, "spread": 24.0, "head": -4.0}
	kits = [
		[[_thrust()], _spread_shot()],
		[[_boing(1.0), _boing(-1.0), _dive()], _breakdance()],
		[[_serenade()], _nyes()],
	]
	attack.assign(kits[0][0])
	special = kits[0][1]
	trick = _turn_into(0, "Filthy Frank", "FRANK", "The ranger: left thrusts a laser out of his hips, right lies down and fires two pistols.")
	gadget = _turn_into(1, "Pink Guy", "PINK", "For close up: left hops from knee to knee and dives in, right breakdances on them.")
	power = _turn_into(2, "Salamander Man", "FROG", "The mage: hold left to play everybody in front of him to sleep, right powers him up, and he stays that way as the other two.")
	ult = _call_chin()
	for m: Move in kits[0][0] + [kits[0][1]] + kits[1][0]: # Whoever these kill falls down on the spot.
		m.drops = true


const _LOOKS := [
	[{}, {}],
	[{"hips": Vector3(-4, 0, 0), "spine": Vector3(-6, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(6, 0, -8), "arm_l": Vector3(20, 46, 0), "arm_r": Vector3(20, 46, 0), "fore_l": Vector3(96, 0, 0), "fore_r": Vector3(96, 0, 0), "fist_l": Vector3(0.05, 0, 0), "fist_r": Vector3(0.05, 0, 0), "leg_l": Vector3(26, 18, 18), "leg_r": Vector3(12, 18, 18), "shin_l": Vector3(40, 0, 0), "shin_r": Vector3(40, 0, 0), "hips_at": Vector3(0, -0.09, 0)},
		{"kind": "run", "stride": 1.9, "leg": 52.0, "knee": 104.0, "lift": 0.12, "lean": -6.0, "twist": 6.0, "sway": 6.0, "arm": 60.0, "elbow": 84.0, "spread": 44.0, "head": 0.0}],
	[{"hips": Vector3(16, 0, 0), "spine": Vector3(22, 0, 0), "chest": Vector3(10, 0, 0), "head": Vector3(-40, 0, 0), "arm_l": Vector3(40, 44, 0), "arm_r": Vector3(40, 40, 0), "fore_l": Vector3(70, 0, 0), "fore_r": Vector3(70, 0, 0), "fist_l": Vector3(0.0, 0, 0), "fist_r": Vector3(0.95, 0, 0), "leg_l": Vector3(66, 26, 26), "leg_r": Vector3(58, 26, 26), "shin_l": Vector3(84, 0, 0), "shin_r": Vector3(84, 0, 0), "foot_l": Vector3(-14, 0, 0), "foot_r": Vector3(-14, 0, 0), "hips_at": Vector3(0, -0.24, -0.06)},
		{"kind": "waddle", "stride": 2.1, "leg": 40.0, "knee": 70.0, "lift": 0.05, "lean": 26.0, "twist": 12.0, "sway": 5.0, "arm": 30.0, "elbow": 70.0, "spread": 40.0, "head": -10.0}],
]


# --- Being somebody else ---------------------------------------------------------------------------------------------

func dress(f: Fighter, body: Body) -> void:
	if f.arena == null: # In the menus he is only Frank.
		return
	var all: Array[Body] = [body]
	for i in range(1, FORMS.size()):
		var b := Body.new()
		f.add_child(b)
		b.setup(self, "res://assets/fighters/%s.glb" % FORMS[i])
		b.stance = Body.STANCE.merged(_LOOKS[i][0], true)
		b.gait = Body.GAIT.merged(_LOOKS[i][1], true)
		b.visible = false
		all.append(b)
	f.set_meta("forms", all)
	f.set_meta("dance", Breakdance.fit(f, all[1], func() -> float: return f.cast.t if f.cast and f.cast.slot == 1 and who(f) == 1 else -1.0))
	Rub.fit(f, all[2], func() -> bool: return f.cast != null and f.cast.slot == 1 and who(f) == 2)
	Pelvis.fit(f, body, func() -> float: return _hips(f.cast.t) if f.cast and f.cast.slot == 0 and who(f) == 0 else 0.0)
	f.set_meta("guns", TwoGuns.arm(f, body, "frank_pistol", Vector3(0, 0.0615, 0.14), {"fire": [1], "first": FIRST, "every": NEXT, "shots": ROUNDS, "size": 1.2, "knees": true, "only": func() -> bool: return who(f) == 0}))
	f.set_meta("recorder", all[2].attach("recorder", "DEF-hand.R", "blade", Vector3(0, 0, 0.06)))
	var played := all[2].attach("recorder", "DEF-head", "blade", Vector3(0, -0.094, 0.258), Vector3(228, 0, 0)) # The same one, up his nose.
	played.visible = false
	f.set_meta("played", played)
	PowerGlow.on(f, "nyes", GREEN)
	for i in range(1, all.size()):
		all[i].wear(Game.alt_of(Game.seats, f.seat))


func dies_as(f: Fighter) -> String:
	return ["frank", "pink", "salamander"][who(f)]


static func who(f: Fighter) -> int:
	return f.mem.get("who", 0)


func string(f: Fighter) -> Array:
	return kits[who(f)][0]


func pick(f: Fighter, slot: int, step: int) -> Move:
	match slot:
		0:
			var blows := string(f)
			return blows[step % blows.size()]
		1: return kits[who(f)][1]
	return super.pick(f, slot, step)


## Nobody turns into who they are already. Bots stay who they are for a while.
func ready(f: Fighter, slot: int) -> bool:
	if f.bot != null and slot in [2, 4, 5] and f.arena.clock < float(f.mem.get("stay", 0.0)):
		return false
	match slot:
		2: return who(f) != 0
		5: return who(f) != 1
		1: return f.bot == null or who(f) != 2 or not f.has_buff("nyes") or f.buffs.nyes.left < 1.5
		4: return who(f) != 2
	return true


## Computer players play a song for a while.
func bot_holds(f: Fighter) -> int:
	return Intent.ATTACK if f.cast and f.cast.slot == 0 and who(f) == 2 and float(f.cast.data.get("played", 0.0)) < 1.5 else 0


## The frog powers him up and plays them drowsy, and then somebody else does the hitting: Pink if they are anywhere near, Frank if they aren't.
func habits(f: Fighter, b: Bot) -> void:
	var now := f.arena.clock
	if b.memo.get("was", -1) != who(f):
		b.memo.was = who(f)
		b.memo.since = now
		b.memo.sung = false
	var here: float = now - float(b.memo.since)
	var strong: float = f.buffs.nyes.left if f.has_buff("nyes") else 0.0
	var next := who(f)
	b.want = {2: 0.0, 4: 0.0, 5: 0.0}
	# Whoever has to get close is shot from afar. Pink Guy comes for one dance, and then Frank is back: turning into Pink always brings a fresh one.
	var brute := b.kites and not Bot.shoots(b.goal)
	var easy := not brute or Bot.life(b.goal) < 0.2
	var level := absf(b.to.y) < 1.6 and b.sight and not b.goal.untouchable() and not (b.goal.cast and b.goal.cast.slot == 3) and b.goal.state != Fighter.S.LAUNCHED
	var chance := b.kites and level and (b.busy(b.goal) and b.far < 8.0 or b.far < 4.5 or not b.faces(b.goal) and b.far < 8.0 or not brute and b.far < 7.0)
	match who(f):
		0:
			b.keep = Vector2(8.0, 14.0)
			b.own_way = not brute and here > 4.0 and b.near > 6.0 # Off to where Pink Guy can start.
			b.want[1] = 1.5
			if chance and here > 0.6 and b.wait_for(5) <= 0.0:
				b.own_way = true
				b.stick()
				next = 1
			elif here > 2.5 and strong < 1.0 and b.near > (15.0 if brute else 4.0):
				next = 2
			elif easy and (here > 1.0 and b.far < 8.0 and b.sight or here > 5.0 and b.far < 11.0):
				next = 1
		1:
			b.want[1] = 3.0
			b.from[1] = Vector2(0.0, 3.6)
			if b.doing(1): # Stays with them to the last kick.
				b.sees_it_through = true
				b.stick()
			elif b.kites and level and b.wait_for(1) <= 0.0 and here < 5.0 and b.far < 11.0:
				b.stick()
				b.keep = Vector2(0.0, 0.9)
				# Not into a blow that is on its way: it takes him a moment to get going.
				var still := b.goal.stun > 0.15 or b.goal.flag("root") or (b.seen(b.goal)[2] as Vector3).length() < 4.0 or (b.seen(b.goal)[2] as Vector3).dot(b.to) < 0.0
				var stuck := b.goal.stun > 0.15 or b.goal.flag("root")
				var slips := Bot.shoots(b.goal) and b.goal.dodge_wait < 0.5 and not stuck and b.far > 1.2 # They would be gone before the first kick: after their dash.
				var ripe := not _swings(b.goal) and not slips and (b.far < 2.6 or still and b.far < 3.6)
				b.want[0] = 0.0
				b.want[1] = 60.0 if ripe else 0.0
				if ripe:
					b._react = minf(b._react, 0.0)
				if b.far > 3.8 and f.dodge_wait <= 0.0 and (f.cast == null or f.cast.slot == 5) and b.chance(20.0):
					b.go = (b.to * Vector3(1, 0, 1)).normalized()
					b.hold |= Intent.DODGE
			elif here > 1.5 and b.sight and (b.far > 9.5 or not easy and b.far > 3.5):
				next = 0
			elif strong < 0.3 and here > 5.0 and (b.near > 3.5 or here > 9.0):
				next = 2
		2:
			b.keep = Vector2(4.0, 9.0)
			b.from[0] = Vector2(0.0, 10.5)
			b.want[1] = 30.0 if strong < 1.5 else 0.0
			b.anywhere = [1]
			if b.doing(0):
				b.memo.sung = true
			if strong > 1.5 and (b.memo.sung or here > 3.5 or not b.sight) or here > 5.0:
				next = 1 if (easy or chance) and (b.far < 9.0 or not b.sight) else 0
	if next != who(f):
		var slot: int = [2, 5, 4][next]
		b.want[slot] = 30.0
		b.anywhere.append(slot)


## Whether a blow of theirs is still to come.
static func _swings(v: Fighter) -> bool:
	return v.cast != null and v.stun <= 0.15 and v.cast.t < v.cast.move.cancel * 0.7 and not Bot.shoots(v)


func tick(f: Fighter, dt: float) -> void:
	_show_who(f) # After a knockout he is Frank again.
	if f.has_meta("played"):
		var plays := f.cast != null and f.cast.slot == 0 and who(f) == 2
		f.get_meta("played").visible = plays
		f.get_meta("recorder").visible = not plays and not (f.cast != null and f.cast.slot == 1) # He needs both hands.
	_show_moods(f, dt)


func _show_who(f: Fighter) -> void:
	if not f.has_meta("forms"):
		return
	f.change_body(f.get_meta("forms")[who(f)])


## How each of them arrives: Frank has seen enough (hand up, stop), Pink pops out of a ball, Salamander lands on all fours like a frog.
static func _arrival(k: int) -> Clip:
	match k:
		0:
			const STOP := {"spine": 4, "chest": [4, 18], "head": [2, -16], "arm_r": [92, 2], "fore_r": 6, "hand_r": -72, "fist_r": 0, "arm_l": [-16, 44], "fore_l": 96, "fist_l": 0.6}
			return Clip.make(0.62, [[0.0, {"spine": 10, "chest": [10, -24], "arm_r": [30, 10], "fore_r": 118, "arm_l": [30, 6], "fore_l": 110, "head": [14, 10]}], [0.16, {"chest": [-6, -20], "arm_r": [54, 14], "fore_r": 112, "hand_r": -40, "fist_r": 0, "arm_l": [-10, 40], "fore_l": 96, "head": [0, 14]}], [0.26, STOP, "in"], [0.48, STOP], [0.62, {}]])
		1:
			const BALL := {"hips_at": [0, -0.52, 0], "spine": 34, "chest": 26, "head": 30, "arm_l": [70, -14], "arm_r": [70, -14], "fore_l": 112, "fore_r": 112, "fist_l": 1, "fist_r": 1, "leg_l": [104, 10], "leg_r": [104, 10], "shin_l": 134, "shin_r": 134}
			const STAR := {"hips_at": [0, 0.1, 0], "spine": -8, "chest": -14, "head": -18, "arm_l": [10, 142], "arm_r": [10, 142], "fore_l": 4, "fore_r": 4, "fist_l": 0, "fist_r": 0, "leg_l": [4, 38], "leg_r": [4, 38], "shin_l": 4, "shin_r": 4, "foot_l": 30, "foot_r": 30}
			return Clip.make(0.36, [[0.0, BALL], [0.05, BALL], [0.14, STAR, "in"], [0.23, STAR], [0.36, {}]], {"aims": false})
	const SQUAT := {"hips": [24, 0], "hips_at": [0, -0.5, -0.04], "spine": 26, "chest": 12, "head": -52, "arm_l": [46, 8], "arm_r": [46, 8], "fore_l": 10, "fore_r": 10, "hand_l": -50, "hand_r": -50, "fist_l": 0, "fist_r": 0.6, "leg_l": [96, 44, 30], "leg_r": [96, 44, 30], "shin_l": 136, "shin_r": 136}
	return Clip.make(0.38, [[0.0, {"hips_at": [0, 0.12, 0], "spine": 6, "chest": -6, "head": -10, "arm_l": [120, 60], "arm_r": [120, 60], "fore_l": 60, "fore_r": 60, "leg_l": [70, 40, 20], "leg_r": [70, 40, 20], "shin_l": 100, "shin_r": 100, "foot_l": 30, "foot_r": 30}], [0.13, SQUAT, "in"], [0.24, SQUAT], [0.38, {}]], {"aims": false})


func _turn_into(k: int, label: String, icon: String, info: String) -> Move:
	var m := Move.new(label, info).time(0.32, 0.14).with({"cooldown": 7.0, "reach": 24.0, "walk": 0.8, "icon": icon, "anim": _arrival(k)}) \
		.at(0.0, func(c: Cast) -> void: _become(c.f, k))
	if k < 2: # A frog doesn't do pirouettes.
		pirouette(m, 0.0, 0.2, 360.0 if k == 0 else -360.0)
	return m.after(func(c: Cast) -> void: _become(c.f, k)) # Also if the next move cut this one off before it began.


func _become(f: Fighter, k: int) -> void:
	var was := who(f)
	if was == k:
		return
	for slot in 2: # Both buttons are ready at once.
		f.cooldowns[slot] = 0.0
		f.cooldown_full[slot] = maxf(pick(f, slot, 0).cooldown, 0.01)
	f._step = 0
	f.mem.who = k
	f.mem.stay = f.arena.clock + 0.8
	_show_who(f)
	var fx := f.arena.fx
	fx.smoke(f.center(), 0.9, Color(COLORS[k].lerp(Color.WHITE, 0.45), 0.55), 16, 0.6)
	fx.burst(f.center(), {"count": 22, "speed": 6.0, "color": COLORS[k], "size": 0.09, "life": 0.45, "gravity": 4.0})
	fx.ring(f.global_position + Vector3.UP * 0.1, 1.9, COLORS[k], 0.3)
	Sfx.at("sfx/frank/turn_" + ["frank", "pink", "salamander"][k], f.center(), -4.0)
	Sfx.voice(f, id, ["to_frank", "to_pink", "to_salamander"][k])


## Only Pink has something to say about it.
func last_words(f: Fighter) -> String:
	return "pink_death" if who(f) == 1 else "death"


# --- Frank, the ranger -----------------------------------------------------------------------------------------------

const RED := Color("ff2a2a")
const FIRST := 0.36 ## The pistols: the first shot, the time to the next, and how many.
const NEXT := 0.11
const ROUNDS := 14


## Where the laser comes out, with his hips out.
static func _buckle(f: Fighter) -> Vector3:
	var ahead := Basis(Vector3.UP, f.intent.yaw) * Vector3.FORWARD
	var b := f.body.poser._find("DEF-hips") if f.body.poser else -1
	if b < 0:
		return f.center() + ahead * 0.2
	return (f.body.poser.sk.global_transform * f.body.poser.sk.get_bone_global_pose(b)).origin + (ahead * 0.3 + Vector3.DOWN * 0.13) * f.size()


## One moment of the laser, from wherever he is by now.
static func _lase(c: Cast, width: float) -> void:
	var from := _buckle(c.f)
	var end: Vector3 = c.data.line_end
	c.fx().beam(from, end, Color(1.0, 0.03, 0.05), width, 0.06)
	c.fx().beam(from, end, Color(1.0, 0.45, 0.4), width * 0.3, 0.06)
	c.fx().light(from, RED, 1.8, 4.0, 0.06)


const LOADED := 0.11 ## Hips drawn back, and fired.
const FIRED := 0.17


## Where his hips are during a thrust: -1 back, 1 out. The legs are left to the pelvis, so he can stand or run meanwhile.
static func _hips(t: float) -> float:
	if t < LOADED:
		return -smoothstep(0.0, LOADED, t)
	if t < FIRED:
		return lerpf(-1.0, 1.0, pow((t - LOADED) / (FIRED - LOADED), 1.6))
	return (1.0 - 0.12 * sin((t - FIRED) * 45.0) * exp(-(t - FIRED) * 14.0)) * (1.0 - smoothstep(0.36, 0.58, t))


const HIP_FAR := 21.0 ## How far the laser gets.


func _thrust() -> Move:
	const BACK := {"head": [-12, 0], "arm_l": [20, 26], "arm_r": [20, 26], "fore_l": 64, "fore_r": 64, "fist_l": 1, "fist_r": 1}
	const OUT := {"head": [14, 0], "arm_l": [-44, 20], "arm_r": [-44, 20], "fore_l": 92, "fore_r": 92, "fist_l": 1, "fist_r": 1}
	return Move.new("Hip Fire", "One thrust, one laser from the middle of him, straight to where he looks. One for every click.").time(0.6, 0.55) \
		.with({"reach": 19.0, "walk": 0.8, "semi": true, "icon": "HIP", "anim": Clip.make(0.6, [[0.0, {}], [LOADED, BACK], [FIRED, OUT, "in"], [0.36, OUT], [0.6, {}]])}) \
		.at(FIRED, func(c: Cast) -> void:
			var from := _buckle(c.f)
			c.line({"from": from, "dir_line": c.arena.aim_point(c.f, HIP_FAR) - from, "length": HIP_FAR + 1.0, "width": 0.2, "melee": false, "bullet": true, "sound": "sfx/frank/laser_hit", "dmg": 7.5, "knock": 4.0, "stun": 0.2})
			c.fx().sparks(c.data.line_end, from - c.data.line_end, RED, 9, 7.0)
			c.sound("hip_fire", -1.0)
			c.sound("dash", -8.0, 1.2)) \
		.every(FIRED, 0.035, 5, func(c: Cast, i: int) -> void: _lase(c, 0.1 - 0.016 * i))


## On his back with his feet in the air, his arms under his bent legs and a pistol in each hand.
func _spread_shot() -> Move:
	const LEG := Vector3(106, 50, 10) ## Up, apart, turned out.
	const KNEE := 50.0
	const DOWN := {"fist_l": 1, "fist_r": 1, "hips": [-60, 0], "hips_at": [0, -0.85, 0], "spine": [10, 0], "chest": [10, 0], "head": [28, 0], "leg_l": [LEG.x, LEG.y, LEG.z], "leg_r": [LEG.x, LEG.y, LEG.z], "shin_l": KNEE, "shin_r": KNEE, "foot_l": -8, "foot_r": -8}
	const GRIP := {"fist_l": 1, "fist_r": 1}
	var keys: Array = [[0.0, GRIP], [0.1, {"fist_l": 1, "fist_r": 1, "hips": [-14, 0], "hips_at": [0, -0.3, -0.05], "leg_l": [60, 16], "leg_r": [60, 16], "shin_l": 84, "shin_r": 84}], [0.24, DOWN, "in"]]
	for i in 7: # His legs jump with the shots.
		var up := float(i % 2) * 2.0 - 1.0
		keys.append([FIRST + 0.05 + i * NEXT * 2.0, DOWN.merged({"leg_l": [LEG.x + 3 * up, LEG.y + 2 * up, LEG.z], "leg_r": [LEG.x - 3 * up, LEG.y + 2 * up, LEG.z], "shin_l": KNEE - 6 * up, "shin_r": KNEE + 6 * up, "head": [28, 5 * up]}, true), "line"])
	keys.append_array([[2.02, DOWN], [2.16, {"fist_l": 1, "fist_r": 1, "hips": [10, 0], "hips_at": [0, -0.4, 0], "leg_l": [96, 14], "leg_r": [64, 14], "shin_l": 118, "shin_r": 116}], [2.35, GRIP]])
	return Move.new("Spread Shot", "Drops on his back, throws his legs apart and empties two pistols between them.").time(2.35, 2.05) \
		.with({"cooldown": 7.5, "reach": 19.0, "walk": 0.0, "tough": true, "icon": "GUNS", "anim": Clip.make(2.35, keys, {"aims": false})}) \
		.at(0.2, func(c: Cast) -> void:
			c.sound("flop", -2.0)
			c.fx().dust(c.f.global_position, 10)) \
		.every(FIRST, NEXT, ROUNDS, func(c: Cast, i: int) -> void:
			var from: Vector3 = c.f.get_meta("guns").muzzle("R" if i % 2 == 0 else "L")
			var last := i == ROUNDS - 1
			c.shoot({"from": from, "dmg": 3.0 if last else 1.6, "knock": 8.0 if last else 0.7, "more": not last, "stun": 0.1, "speed": 95.0, "life": 0.3, "spread": 0.7, "scale": 0.45, "color": Color("ffd257"), "sound": "sfx/frank/bullet_hit"})
			c.fx().burst(from, {"count": 6, "dir": c.aim(), "spread": 24.0, "speed": 9.0, "color": Color("ffb648"), "size": 0.04, "stretch": 3.0, "life": 0.09, "gravity": 0.0})
			c.fx().light(from, Color("ffc66a"), 1.3, 3.0, 0.05)
			var side := c.aim().cross(Vector3.UP).normalized() * (1.0 if i % 2 == 0 else -1.0) # Out of the right one to the right, out of the left one to the left.
			c.fx().burst(from - c.aim() * 0.15, {"count": 1, "dir": side + Vector3.UP * 1.4, "spread": 16.0, "speed": 3.4, "color": Color("d9a441"), "add": false, "size": 0.035, "life": 0.7, "gravity": 14.0})
			c.sound("pistol", -5.0, 1.06 if i % 2 == 0 else 0.98)) \
		.every(FIRST + 0.42, 0.42, 4, func(c: Cast, _i: int) -> void: c.sound("shells", -9.0)) \
		.every(FIRST + NEXT * ROUNDS, 0.08, 2, func(c: Cast, _i: int) -> void: c.sound("empty", -5.0)) # Click, click.


# --- Pink ------------------------------------------------------------------------------------------------------------

const HOPS := "Hop, hop, dive: a knee, the other knee, and then all of him, head first."

func _boing(side: float) -> Move:
	var clip := Clip.make(0.34, [[0.0, {"hips_at": [0, -0.2, 0], "leg_l": [50, 14], "leg_r": [50, 14], "shin_l": 90, "shin_r": 90}], [0.08, {"spine": -10, "chest": [-10, 20], "head": [4, -16], "arm_l": [40, 100], "arm_r": [160, 40], "fore_l": 40, "fore_r": 30, "fist_l": 0, "fist_r": 0, "leg_r": [118, 4], "shin_r": 122, "leg_l": [-16, 8], "shin_l": 10, "foot_l": 40}, "in"],
		[0.24, {"spine": -8, "chest": [-8, 16], "head": [4, -12], "arm_l": [36, 100], "arm_r": [150, 44], "fore_l": 40, "fore_r": 30, "fist_l": 0, "fist_r": 0, "leg_r": [104, 4], "shin_r": 120, "leg_l": [-10, 8], "shin_l": 16, "foot_l": 40}], [0.34, {}]], {"aims": false})
	return blow("Boing", HOPS, "HOP", 0.34, 0.27, 2.1, clip if side > 0.0 else clip.mirrored(), {"lunge": 3.4, "walk": 0.8}) \
		.at(0.02, func(c: Cast) -> void:
			if c.f.is_on_floor():
				c.hop(5.0)
			c.sound("boing", -7.0, 1.0 if side > 0.0 else 1.2)) \
		.at(0.09, func(c: Cast) -> void:
			c.melee({"dmg": 3.5, "knock": 2.5, "reach": 2.4, "arc": 110.0, "height": 2.6, "sound": "sfx/frank/knee"})
			c.fx().sparks(c.f.muzzle(0.8, 0.15 * side), c.flat(), PINK, 6, 7.0))


func _dive() -> Move:
	const FLAT := {"hips": [84, 0], "hips_at": [0, -0.25, 0], "spine": -6, "chest": -10, "head": -54, "arm_l": [172, 14], "arm_r": [172, 14], "fore_l": 6, "fore_r": 6, "fist_l": 0, "fist_r": 0, "leg_l": [-4, 8], "leg_r": [-10, 8], "shin_l": 20, "shin_r": 40, "foot_l": 40, "foot_r": 40}
	var slid := FLAT.merged({"hips_at": [0, -0.76, 0], "leg_l": [-8, 16], "leg_r": [-8, 16]}, true)
	var clip := Clip.make(0.9, [[0.0, {}], [0.09, {"hips_at": [0, -0.26, 0], "spine": 20, "arm_l": [-50, 20], "arm_r": [-50, 20], "leg_l": [60, 8], "leg_r": [50, 8], "shin_l": 96, "shin_r": 90}], [0.17, FLAT, "in"], [0.34, FLAT], [0.42, slid], [0.62, slid], [0.9, {}]], {"aims": false})
	return blow("Boing", HOPS, "DIVE", 0.9, 0.7, 4.4, clip, {"lunge": 0.0}) \
		.at(0.1, func(c: Cast) -> void:
			c.hop(3.6)
			c.lunge(5.6, 0.26)
			c.sound("boing_big", -5.0)
			c.sound("dash", -4.0, 1.3)) \
		.every(0.18, 0.05, 6, func(c: Cast, _i: int) -> void:
			c.melee({"dmg": 8.0, "knock": 13.0, "lift": 0.5, "stun": 0.3, "reach": 2.2, "arc": 120.0, "height": 1.8, "sound": "sfx/frank/headbutt"})) \
		.at(0.42, func(c: Cast) -> void: c.sound("skid", -6.0)) \
		.every(0.4, 0.06, 4, func(c: Cast, _i: int) -> void: c.fx().dust(c.f.global_position + c.flat() * 0.7, 4, -c.flat()))


## Made after a film of a man in a pink suit who dances in a shop: rocks from foot to foot, goes down on one hand and walks his legs round
## himself, kicks up into a handstand and pedals, rolls over onto his shoulders with his legs flying round, up on his hands once more for the
## last kick, and down into the worm. Every blow that lands holds them where they are until the next: whoever he starts on hears it to the end,
## if he stays near enough.
const DANCE := Breakdance.LENGTH
const KICKS: Array[float] = [0.6, 0.82, 1.04, 1.32, 1.47, 1.61, 1.9, 2.14, 2.38] ## Footwork, on his hands, on his back.
const LAST_KICK := 2.7


func _breakdance() -> Move:
	var clip := Clip.make(DANCE, [[0.0, {"fist_l": 0.2, "fist_r": 0.2}], [DANCE, {"fist_l": 0.2, "fist_r": 0.2}]], {"aims": false}) # The rest is parts/breakdance.gd.
	return Move.new("Breakdance", "Every kick that lands holds them for the next one, so stay close.").time(DANCE, 3.2) \
		.with({"cooldown": 9.0, "reach": 2.6, "lunge": 3.4, "walk": 0.18, "tough": true, "icon": "DANCE", "anim": clip}) \
		.at(0.02, func(c: Cast) -> void: c.sound("scratch", -3.0)) \
		.during(0.3, 2.64, func(c: Cast, _dt: float) -> void:
			if c.mine(): # Whoever is held isn't solid: don't walk through them and out on the other side.
				for v in Kit2.held(c):
					var off := (c.f.global_position - v.global_position) * Vector3(1, 0, 1)
					if off.length() < 1.1:
						var out := off.normalized() if off.length() > 0.05 else -c.flat()
						c.f.move_and_collide(out * (1.1 - off.length()))) \
		.at(LAST_KICK, func(c: Cast) -> void:
			c.melee({"dmg": 11.0, "knock": 20.0, "lift": 0.5, "reach": 3.0, "arc": 360.0, "dir": c.flat(), "key": "last", "word": "GET DOWN", "sound": "sfx/frank/last_kick"})
			c.sound("whoosh", 0.0, 0.8)
			c.fx().slash(c.f, PINK, 2.2, 70.0, -70.0, 70.0, 0.2, 0.62)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.center(), 0.35)) \
		.at(2.98, func(c: Cast) -> void:
			c.sound("flop", -2.0, 0.9)
			c.fx().dust(c.f.global_position, 14)) \
		.after(func(c: Cast) -> void:
			c.f.mem.erase("pins")) \
		.every(0.13, 0.14, 2, func(c: Cast, _i: int) -> void: c.sound("squeak", -7.0)) \
		.every(0.5, 0.216, 4, func(c: Cast, _i: int) -> void: c.sound("squeak", -9.0)) \
		.at(1.94, func(c: Cast) -> void: c.sound("skid", -9.0, 0.9)) \
		.every(KICKS[0], 0.22, 3, func(c: Cast, i: int) -> void: _kick(c, i, 0.16)) \
		.every(KICKS[3], 0.145, 3, func(c: Cast, i: int) -> void: _kick(c, 3 + i, 0.75)) \
		.every(KICKS[6], 0.24, 3, func(c: Cast, i: int) -> void: _kick(c, 6 + i, 0.45))


func _kick(c: Cast, i: int, high: float) -> void:
	c.melee({"dmg": 2.2, "knock": 1.0, "stun": 0.4, "hold": 0.45, "reach": 2.6, "arc": 360.0, "tag": "dance", "key": "k%d" % i, "sound": "sfx/frank/kick"})
	var way := 1.0 if i % 2 == 0 else -1.0
	c.fx().slash(c.f, PINK, 2.3, 150.0 * way, -150.0 * way, [6.0, -34.0, 14.0][i / 3], 0.2, high)
	c.sound("whoosh", -6.0, 1.0 + 0.04 * i)
	if i < 3 or i > 5:
		c.fx().dust(c.f.global_position, 5)


# --- Salamander, the mage --------------------------------------------------------------------------------------------

const PLAYING := {"spine": 10, "chest": 6, "head": [-20, 0], "arm_l": [39.25809, -0.242868, 54.42581], "arm_r": [39.18454, -0.136199, 40.1478], "fore_l": [123.3217, -2.969381, 20.0], "fore_r": [100.6503, 4.081586, 20.0], "fist_l": 0.6, "fist_r": 0.6} # The hands are worked out so that they are on it.


static func _note() -> Node3D:
	var m := Kit.glow(GREEN, 2.0)
	var head := Kit2.part(Kit2.ball(0.12), m, Vector3.ZERO, Vector3(0, 0, 20), false)
	head.scale = Vector3(1.25, 0.85, 0.7)
	return Kit2.group([head, Kit2.part(Kit2.tube(0.017, 0.017, 0.42, 6), m, Vector3(0.125, 0.22, 0), Vector3.ZERO, false), Kit2.part(Kit2.tube(0.05, 0.012, 0.2, 5), m, Vector3(0.18, 0.36, 0), Vector3(0, 0, 42), false),
		Kit2.part(Kit2.ball(0.21), Kit2.bubble(GREEN, 0.8), Vector3(0.03, 0.05, 0), Vector3.ZERO, false)])


## The lower end of the recorder.
static func _bell(c: Cast) -> Vector3:
	return c.f.head_point() + c.flat() * 0.42 + Vector3.DOWN * 0.24


const NYES := 1.45
const RUBBED := 0.55 ## When it has worked. What it does stays with him for BETTER seconds, whoever of the three he is by then.
const BETTER := 8.0

## Bent forward, face up, elbows out, both hands going round on his chest (parts/rub.gd keeps them there). After the owner's film.
func _nyes() -> Move:
	const LOW := {"spine": [26, 0, 0], "chest": [20, 0, 0], "head": [-46, 0, 0], "fist_l": 0.3, "fist_r": 0.3}
	var keys: Array = [[0.0, {}], [0.14, LOW]]
	for i in 5:
		var side := float(i % 2) * 2.0 - 1.0
		keys.append([0.36 + 0.22 * i, LOW.merged({"spine": [26 + 3 * side, 0, 6 * side], "chest": [20, 7 * side, 0], "head": [-48, -6 * side, -9 * side]}, true), "line"])
	keys.append([NYES, {}])
	return Move.new("NYYYESSSSS", "Rubs his chest and likes it. For 8 seconds he burns green: stronger and faster, also as Filthy Frank or Pink Guy.").time(NYES, 1.3) \
		.with({"reach": 24.0, "cooldown": 10.0, "walk": 0.6, "icon": "NYES", "anim": Clip.make(NYES, keys, {"aims": false})}) \
		.at(0.03, func(c: Cast) -> void: c.voice("nyes")) \
		.at(RUBBED, func(c: Cast) -> void:
			c.f.buff("nyes", BETTER, {"damage": 1.3, "speed": 1.15, "quick": 1.15, "haste": 1.25})
			c.fx().word("NYYYESSSSS", c.f.top() + Vector3.UP * 0.2, GREEN, 1.3, 0.9)
			for i in 3:
				c.fx().ring(c.f.global_position + Vector3.UP * (0.1 + 0.7 * i), 2.6 - 0.4 * i, GREEN, 0.35 + 0.1 * i)
			c.fx().burst(c.f.center(), {"count": 44, "dir": Vector3.UP, "spread": 70.0, "speed": 8.0, "color": GREEN, "size": 0.12, "life": 0.7, "gravity": 3.0})
			c.fx().light(c.f.center(), GREEN, 8.0, 9.0, 0.5)
			c.f.body.squash(0.3)
			c.f.body.flash(GREEN, 1.0)
			c.sound("burn", 0.0))


const HEARD := 13.0
const EARS := 80.0
const SLEEPY := 2.5 ## After the last note they heard.
const SOLO := 3.05
const HELD := 0.15 ## From here on it lasts for as long as the button is held.
const SWAY := 0.76 ## From side to side and back.
const STARTS: Array[float] = [0.02, 1.07, 1.42, 1.65, 2.25] ## Where the notes begin in the recording (voice/frank/solo).

## The owner's recorder solo, its first two phrases, through the nose, over and over for as long as he likes. Whoever stands in front of him
## while he plays gets slow and drowsy (see src/fx/drowsy.gd for what they see).
func _serenade() -> Move:
	var keys: Array = [[0.0, {}], [0.14, PLAYING]]
	for i in 5:
		var side := float(i % 2) * 2.0 - 1.0
		keys.append([0.5 + SWAY * 0.5 * i, PLAYING.merged({"spine": [10, 0, 8 * side], "chest": [6, 5 * side], "head": [-20, 0, 7 * side]}, true), "line"])
	return Move.new("Recorder Serenade", "Hold it: a solo through the nose. Whoever hears it can hardly walk, jump or keep their eyes open.").time(0.36, 0.28) \
		.with({"reach": 11.0, "walk": 0.6, "hold": HELD, "hold_max": 3600.0, "icon": "SONG", "anim": Clip.make(keys[-1][0] + 0.1, keys)}) \
		.during(0.05, 0.28, _play_on) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("song")):
				c.data.song.hush()
			if is_instance_valid(c.data.get("noise")):
				c.data.noise.stop()
			if c.f.body.clip == c.move.anim:
				c.f.body.stop())


func _play_on(c: Cast, dt: float) -> void:
	var was: float = c.data.get("played", 0.0)
	var t := was + dt
	c.data.played = t
	if floorf(t / SOLO) > floorf(was / SOLO) or was == 0.0: # From the beginning.
		c.data.noise = c.voice("solo")
	if was == 0.0:
		c.data.song = Serenade.play(c.f, HEARD, EARS, _note)
	if is_instance_valid(c.data.get("song")):
		c.data.song.follow(c.f)
	var b := c.f.body
	if b.clip == c.move.anim and b.clip_t > 0.5 + SWAY * 1.5: # Goes on swaying.
		b.clip_t -= SWAY
	for x in STARTS:
		if fposmod(was, SOLO) < x and fposmod(was, SOLO) + dt >= x:
			c.fx().burst(_bell(c), {"count": 8, "dir": c.aim(), "spread": 50.0, "speed": 3.5, "color": GREEN, "size": 0.06, "life": 0.45, "gravity": -2.0})
	var beat := int((t + 0.2) / 0.45)
	if beat > int((was + 0.2) / 0.45):
		c.melee({"reach": HEARD, "arc": EARS, "height": 5.0, "dmg": 2.0, "knock": 0.0, "stun": 0.0, "melee": false, "flurry": true, "key": "s%d" % beat, "tag": "song",
			"buff": ["drowsy", SLEEPY, {"speed": 0.55, "jump": 0.72, "nimble": 0.6, "by": c.f.seat}]})


## Sleep over the heads of those who heard it. What he looks like powered up is in parts/power_glow.gd.
func _show_moods(f: Fighter, dt: float) -> void:
	f.mem.mood = float(f.mem.get("mood", 0.0)) - dt
	if f.mem.mood > 0.0:
		return
	f.mem.mood = 0.3
	f.mem.moods = int(f.mem.get("moods", 0)) + 1
	if f.mem.moods % 3 == 0:
		for v in f.arena.fighters:
			if v.alive() and v.has_buff("drowsy") and int(v.buffs.drowsy.fields.get("by", -1)) == f.seat:
				f.arena.fx.word("Z", v.top() + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25)), Color("b9c8ff"), randf_range(0.8, 1.3), 1.0)


const PINNED := {"dance": 0.5}

## Whoever the dance has stays where it began.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	var pins: Dictionary = f.mem.get_or_add("pins", {})
	if tag not in PINNED:
		pins.erase(victim.seat)
		return
	var now := f.arena.clock
	if not pins.has(victim.seat) or pins[victim.seat].till < now:
		pins[victim.seat] = {"at": victim.global_position}
	pins[victim.seat].till = now + PINNED[tag]


func holds(f: Fighter, v: Fighter) -> Variant:
	var pin: Dictionary = f.mem.get("pins", {}).get(v.seat, {})
	if not pin.is_empty() and pin.till >= f.arena.clock:
		return pin.at
	var chin: Variant = f.get_meta("chin") if f.has_meta("chin") else null
	if is_instance_valid(chin):
		return chin.holds(v)
	return null


# --- Chin ------------------------------------------------------------------------------------------------------------

func _call_chin() -> Move:
	const DOWN := {"hips_at": [0, -0.42, 0], "spine": 30, "chest": 22, "head": 26, "arm_l": [40, 10], "arm_r": [40, 10], "fore_l": 40, "fore_r": 40, "leg_l": [88, 8], "shin_l": 96, "leg_r": [4, 8], "shin_r": 84, "foot_r": 30}
	const UP := {"hips_at": [0, -0.4, 0], "spine": -12, "chest": -18, "head": -30, "arm_l": [160, 34], "arm_r": [160, 34], "fore_l": 16, "fore_r": 16, "fist_l": 0, "fist_r": 0, "leg_l": [88, 8], "shin_l": 92, "leg_r": [4, 8], "shin_r": 84, "foot_r": 30}
	return Move.new("Chin Chin", "Puts out the lights and goes through three of them, the nearest first.").time(1.3, 1.1) \
		.with({"reach": 25.0, "walk": 0.0, "tough": true, "icon": "CHIN CHIN", "anim": Clip.make(1.3, [[0.0, {}], [0.25, DOWN], [0.42, DOWN], [0.6, UP], [1.05, UP], [1.3, {}]], {"aims": false})}) \
		.at(0.4, func(c: Cast) -> void: Chin.summon(c))


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	var chin: Variant = f.get_meta("chin") if f.has_meta("chin") else null
	if what.begins_with("chin_") and is_instance_valid(chin):
		chin.told(what, a, b)
