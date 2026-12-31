extends Node
## Dedede as a computer player, in real fights: does he finish his Super Dedede Jump, and does he stay on whoever his ultimate has hit?
##   --headless --fixed-fps 60 res://tools/check/dedede_bot.tscn -- --nosteam --map=square_one --foes=zangief,trickshot --level=4 --seed=1 --time=150
## His jump and his ultimate come back much sooner than usual, so that there is something to count.

var arena: Arena
var me: Fighter
var opts := {"map": "square_one", "foes": "zangief,trickshot", "level": "4", "seed": "1", "time": "150", "ult": "0.25"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	seed(int(opts.seed))
	Game.rules.map = opts.map
	Game.rules.minutes = 9999
	Game.rules.mode = Game.Mode.BRAWL
	Game.rules.lives = 999
	Game.seats = [Game.seat(Game.Kind.BOT, "dedede")]
	for id: String in opts.foes.split(","):
		Game.seats.append(Game.seat(Game.Kind.BOT, id))
	for s in Game.seats:
		s.level = int(opts.level)
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	me = arena.fighters[0]
	arena.phase = Arena.Phase.FIGHT
	var jumps := {"landed": 0, "knocked out of it": 0, "cancelled": 0}
	var ults := {"to the end": 0, "knocked out of it": 0, "cancelled": 0}
	var on := 0 # Ticks with somebody hit by it in reach...
	var all := 0 # ...of all since it first hit somebody.
	var hits := 0
	var lost := {} # Why not, in ticks.
	var fell := 0
	var c: Cast
	var prey: Fighter
	var goals := 0
	var was := me.bot.goal
	for i in int(float(opts.time) * 60.0):
		await get_tree().physics_frame
		me.cooldowns[4] = minf(me.cooldowns[4], 2.0)
		if me.cast == null or me.cast.slot != 3:
			me.ult = minf(me.ult + float(opts.ult), 100.0)
		if me.cast != c:
			if c and c.slot in [3, 4]:
				var into: Dictionary = jumps if c.slot == 4 else ults
				var fine: bool = c.data.has("down") if c.slot == 4 else c.t >= c.move.cancel
				var how: String = into.keys()[0] if fine else "cancelled" if me.alive() and me.state == Fighter.S.FREE else "knocked out of it"
				into[how] += 1
				if how == "cancelled":
					print("  cancelled: slot %d at %.2f s, goal %s, floor below %s, %.1f m/s down, dashing %s, into %s" % [c.slot, c.t, me.bot.goal != null and me.bot.goal.alive(), me.bot.lands(), -me.velocity.y, me.dodge_t > 0.0, me.cast.slot if me.cast else -1])
				if c.slot == 3:
					hits += c.landed
			c = me.cast
			prey = null
			was = me.bot.goal
		if c and c.slot == 3:
			for v in arena.enemies(me):
				if v.last_hit_by == me.seat and v.state == Fighter.S.HURT and c.landed > 0 and (prey == null or not prey.alive()):
					prey = v
			if prey and prey.alive():
				all += 1
				var close := prey.global_position.distance_to(me.global_position) < 3.8 + prey.radius()
				on += int(close)
				if not close:
					var why := "after it, %s" % Fighter.S.keys()[prey.state] if me.bot.goal == prey else "after somebody else"
					if prey.safe > 0.0 or prey.flag("unseen"):
						why += ", untouchable or hidden"
					lost[why] = lost.get(why, 0) + 1
			if me.bot.goal != was:
				goals += 1
				was = me.bot.goal
	fell = arena.falls[0]
	print("%s, level %s: jumps %s   ults %s: on whoever it hit %d%% of the time, %.1f hits each, changed target %d times   died %d times" % [opts.map, opts.level, jumps, ults, 100.0 * on / maxi(all, 1), float(hits) / maxi(ults.values().reduce(func(a: int, b: int) -> int: return a + b), 1), goals, fell])
	print("  off them: %s of %d" % [lost, all])
	print("DONE")
	get_tree().quit()
