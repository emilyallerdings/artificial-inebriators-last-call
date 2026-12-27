extends FighterDef
## A guest fighter: they fight with what they are known for. Their own script builds a basic attack (blow() or Arts.gun()) and five
## moves from arts.gd and guest_arts.gd, and puts their things in their hands in dress().

const Arts := preload("res://src/roster/parts/guest_arts.gd")
const Props := preload("res://src/roster/parts/props.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const GUN := {"spine": Vector3(6, 12, 0), "chest": Vector3(4, 10, 0), "head": Vector3(-4, -20, 0), "arm_r": Vector3(48, 10, 0), "fore_r": Vector3(52, 0, 0),
	"arm_l": Vector3(66, -8, 0), "fore_l": Vector3(58, 0, 0)}


## Both hands on a rifle (see long_gun.gd): left shoulder toward the enemy, eyes ahead.
const RIFLE := {"spine": Vector3(5, -14, 0), "chest": Vector3(3, -16, 0), "head": Vector3(-2, 28, 0)}
const LongGun := preload("res://src/roster/parts/long_gun.gd")


func guest(title: String, line: String, kind: String, heavy: Weight, accent: Color, tall := 1.8, wide := 0.42) -> void:
	name = title
	tagline = line
	role = kind
	weight = heavy
	color = accent
	height = tall
	radius = wide
	speed = [9.2, 8.5, 7.7][heavy]


## For each style: [wind-up, strike] of the quick swings, then of the last one.
static var _KEYS := {
	"fist": [[{"chest": [-4, -26], "arm_r": [-20, 30], "fore_r": 110, "head": [0, 18]}, {"chest": [10, 30], "arm_r": [88, 0], "fore_r": 6, "arm_l": [20, 24], "fore_l": 110, "head": [-6, -22]}],
		[{"spine": 16, "chest": [12, -34], "arm_r": [-46, 20], "fore_r": 80, "head": [-14, 26]}, {"spine": -8, "chest": [-12, 34], "arm_r": [150, 0], "fore_r": 40, "arm_l": [-20, 30], "head": [6, -20]}]],
	"blade": [[{"chest": [0, -44], "arm_r": [70, 86], "fore_r": 40, "head": [0, 34]}, {"chest": [8, 46], "arm_r": [84, -44], "fore_r": 14, "arm_l": [-10, 40], "head": [-4, -34]}],
		[{"spine": -8, "chest": [-14, -20], "arm_r": [182, 14], "fore_r": 60, "arm_l": [150, 10], "fore_l": 50}, {"spine": 18, "chest": [20, 26], "arm_r": [58, -10], "fore_r": 0, "arm_l": [40, 10], "head": [-16, -18]}]],
	"club": [[{"chest": [-6, -50], "spine": -4, "arm_r": [110, 70], "fore_r": 70, "arm_l": [90, -20], "fore_l": 60, "head": [0, 36]}, {"chest": [16, 50], "spine": 8, "arm_r": [70, -40], "fore_r": 10, "arm_l": [50, 40], "fore_l": 30, "head": [-8, -36]}],
		[{"spine": -14, "chest": [-18, 0], "arm_r": [196, 8], "fore_r": 50, "arm_l": [190, 8], "fore_l": 50, "head": 8}, {"spine": 26, "chest": [24, 0], "arm_r": [62, 0], "fore_r": 0, "arm_l": [62, 0], "fore_l": 0, "head": -26}]],
	"claw": [[{"chest": [4, -30], "arm_r": [120, 60], "fore_r": 70, "fist_r": 0.2, "head": [0, 24]}, {"chest": [18, 34], "spine": 10, "arm_r": [70, -30], "fore_r": 20, "fist_r": 0.5, "arm_l": [-10, 40], "head": [-14, -24]}],
		[{"spine": -8, "chest": -14, "arm_r": [130, 70], "arm_l": [130, 70], "fore_r": 60, "fore_l": 60, "fist_l": 0.2, "fist_r": 0.2}, {"spine": 18, "chest": 18, "arm_r": [74, -24], "arm_l": [74, -24], "fore_r": 16, "fore_l": 16, "head": -22}]],
	"lash": [[{"chest": [-6, -34], "arm_r": [160, 40], "fore_r": 90, "head": [0, 26]}, {"chest": [10, 30], "arm_r": [92, 0], "fore_r": 0, "arm_l": [0, 30], "head": [-4, -24]}],
		[{"spine": 12, "chest": [14, -46], "arm_r": [20, 70], "fore_r": 60, "head": [-10, 34]}, {"spine": -6, "chest": [-6, 40], "arm_r": [124, 10], "fore_r": 0, "arm_l": [-20, 40], "head": [0, -30]}]],
}


## One blow of a basic attack, for those with a pattern of their own. The rest of its timeline is up to them.
static func blow(label: String, info: String, icon: String, secs: float, cancel: float, reach: float, clip: Clip, more := {}) -> Move:
	var o := {"reach": reach, "lunge": 3.0, "icon": icon, "walk": 0.6, "anim": clip}
	o.merge(more, true)
	return Move.new(label, info).time(secs, cancel).with(o)


## Turns the whole body on the spot meanwhile: once round to the left for 360.
static func pirouette(m: Move, from: float, to: float, degrees := 360.0) -> Move:
	return m.during(from, to + 0.03, func(c: Cast, _dt: float) -> void: Kit2.twirl(c.f, degrees * smoothstep(from, to, c.t))) \
		.after(func(c: Cast) -> void: Kit2.twirl(c.f, 0.0))


## Something in a hand that only shows during some moves (see Arts.wield).
func tuck_away(f: Fighter, id_: String, what: Node3D) -> void:
	what.visible = false
	f.set_meta(id_, what)


## Turns a move into one shot from the shoulder: the arms are busy with the rifle, so only the body moves.
static func shouldered(m: Move, secs := 0.0) -> Move:
	var t := secs if secs > 0.0 else m.duration
	m.anim = Clip.make(t, [[0.0, {}], [0.06, {"chest": Vector3(7, -16, 0), "head": Vector3(4, 25, 6)}], [t * 0.8, {"chest": Vector3(5, -16, 0), "head": Vector3(3, 25, 6)}, "line"], [t, {}]])
	return m


## Throws with the left hand, because the right one has a gun in it.
static func left_handed(m: Move) -> Move:
	m.anim = m.anim.mirrored()
	return m


## Where they stood during the last three seconds, for moves that go back.
func tick(f: Fighter, dt: float) -> void:
	f.mem.trail_wait = f.mem.get("trail_wait", 0.0) - dt
	if f.mem.trail_wait <= 0.0 and f.grounded():
		f.mem.trail_wait = 0.25
		var trail: Array = f.mem.get_or_add("trail", [])
		trail.append(f.global_position)
		if trail.size() > 12:
			trail.pop_front()
