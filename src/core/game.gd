extends Node
## Who is playing, on what, with which settings. Lives for the whole program.

enum Kind { EMPTY, HUMAN, BOT }
enum Mode { BRAWL, TEAMS, LAST_CALL, KING }

const FIGHTERS: Array[String] = [
	"jotaro", "miku", "master_chief", "ae86", "cruelty", "cyborg", "dedede", "epic_gamer", "flandre", "flowery", "freddy_fazbear", "harambe", "jerma", "josuke", "kira", "kled", "koishi", "lowtiergod",
	"marisa_bot", "ogreman", "rat_chef", "rewrite_sonic", "roaring_knight", "spy", "steve", "suika", "surfer", "trickshot", "vergil", "yoda",
	"foxtrot", "frank", "grand_dad", "pker", "tyler1", "yandere_dev", "yani", "zangief",
]
## The big file somebody's looks are in, to load ahead of time.
func looks_file(id: String) -> String:
	var film := "res://assets/fighters/%s/film.webp" % id
	return film if ResourceLoader.exists(film) else "res://assets/fighters/%s.glb" % id

const MAPS: Array[String] = [
	"last_call", "bazaar", "pier", "midnight_slice", "hakurei_shrine", "glass_ceiling", "concrete_disco", "sublevel_nine",
	"bathtime", "broken_wing", "geyser_steps", "the_drop", "valhalla", "meme_kit", "meme2", "pharmacokinetics", "summoners_rift", "wilderness", "lumbridge", "rat_chefs_kitchen", "koyo_nishi_park", "gorilla_world", "yandere_high", "knockoff_quarry", "titanic_plains", "tsukuba", "scarlet_mansion", "square_one", "square_two",
]
## Still in the game with everything they have, but nobody can pick them and Random never does. To bring somebody back, take them out of here.
const HIDDEN: Array[String] = []
## Only played when somebody picks them, never by RANDOM.
const NOT_RANDOM: Array[String] = ["square_one", "square_two"]
## Fighters whose moves were made anew: the script they play with now, and the one with their old moves (kit 1), which is kept but not offered.
const REMADE := {"koishi": ["koishi_heart", "koishi"]}
## To let people switch between the two sets in the lobby: whose, and what the sets are called, like {"koishi": ["NEW", "OLD"]}. See the "kit" of a seat.
const KITS := {}
const MODE_NAMES := ["Brawl", "Teams", "Last Call", "King of the Bar"]
const MODE_INFO := [
	"Most knockouts when the time is up wins.",
	"Two teams. Most knockouts wins.",
	"Three lives each. Last one standing wins.",
	"Stand in the spotlight to score. It moves.",
]
## How good a computer player is, from nothing at all to unfair. What each of them can do is in Bot.BRAINS.
const LEVELS := ["Vegetable", "Straight Edge", "Sober", "Tipsy", "Drunk", "Slammed", "Blackout", "Liver Cirrhosis"]
const VEGETABLE := 0
const USUAL_LEVEL := 3 ## New bots, and bots that take over from somebody who left.
const SEAT_COLORS: Array[Color] = [
	Color("ff4d5e"), Color("3fa7ff"), Color("5fe36a"), Color("ffc83d"), Color("c77dff"), Color("ff8f3f"), Color("3fe0d0"), Color("ff7ac8"),
]
const TEAM_COLORS: Array[Color] = [Color("ff4d5e"), Color("3fa7ff")]
const SETTINGS_FILE := "user://settings.cfg"

var settings := {
	"mouse_speed": 1.0, "pad_speed": 1.0, "invert_y": false, "shake": 1.0, "fullscreen": true, "vsync": true,
	"quality": 2, "volume_Master": 1.0, "volume_Music": 0.8, "volume_Sfx": 1.0, "volume_Voice": 1.0, "volume_Ui": 1.0,
	"name": "", "steam": true,
}
## Up to eight of {kind, peer, device, fighter, kit, name, level, team}. "random" picks a fighter at the start.
var seats: Array[Dictionary] = []
var rules := {"mode": Mode.BRAWL, "map": "last_call", "minutes": 4, "lives": 3, "drinks": true, "hazards": true, "cutscene": false} ## cutscene: whether Gorilla World's child takes the camera (child_wrath.gd).
var args := {} ## Command line after "--": key=value or plain flags.

var _defs := {}


func _ready() -> void:
	_menu_buttons()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	load_settings()


## kit 1: with their old set of moves, if they have one. Everything else about them stays the same.
func def(id: String, kit := 0) -> FighterDef:
	var script: String = REMADE[id][clampi(kit, 0, 1)] if REMADE.has(id) else id
	if not _defs.has(script):
		var path := "res://src/roster/%s.gd" % script
		if not ResourceLoader.exists(path):
			return null
		var d: FighterDef = load(path).new()
		d.id = id
		d.setup()
		_defs[script] = d
	return _defs[script]


## Everybody who can be picked.
func fighters() -> Array[String]:
	return all_fighters().filter(func(id: String) -> bool: return id not in HIDDEN)


## With those in HIDDEN: for checks and tools.
func all_fighters() -> Array[String]:
	return FIGHTERS.filter(func(id: String) -> bool: return ResourceLoader.exists("res://src/roster/%s.gd" % id))


func maps() -> Array[String]:
	return MAPS.filter(func(id: String) -> bool: return ResourceLoader.exists("res://src/maps/%s.gd" % id))


static func seat(kind: Kind, fighter := "random", extra := {}) -> Dictionary:
	var s := {"kind": kind, "peer": 1, "device": Pad.KBM, "fighter": fighter, "kit": 0, "name": "", "level": USUAL_LEVEL, "team": 0,
		"picked": fighter != "random", "ready": false} # picked: somebody chose the fighter, be it a random one. ready: done choosing (people only).
	s.merge(extra, true)
	return s


## Settles every random pick. The host does this once, so everybody gets the same result.
func resolve_random() -> void:
	# Nobody gets somebody who is taken already, whether that one was picked or drawn.
	var pool := fighters().filter(func(id: String) -> bool: return not seats.any(func(s: Dictionary) -> bool: return s.fighter == id))
	pool.shuffle()
	for s in seats:
		if s.fighter == "random" or def(s.fighter) == null:
			s.fighter = pool.pop_back() if not pool.is_empty() else fighters().pick_random()
	if rules.map == "random":
		rules.map = maps().filter(func(id: String) -> bool: return id not in NOT_RANDOM).pick_random()


## How many before this one have the same fighter: 0 wears the usual colours, everybody after them others (see AltColors).
static func alt_of(list: Array, index: int) -> int:
	var n := 0
	for i in mini(index, list.size()):
		if index < list.size() and list[i].kind != Kind.EMPTY and list[i].fighter == list[index].fighter:
			n += 1
	return n


func color_of(index: int) -> Color:
	if rules.mode == Mode.TEAMS and index < seats.size():
		return TEAM_COLORS[seats[index].team]
	return SEAT_COLORS[index % SEAT_COLORS.size()]


func load_settings() -> void:
	var f := ConfigFile.new()
	if f.load(SETTINGS_FILE) == OK:
		for k: String in settings:
			settings[k] = f.get_value("settings", k, settings[k])
	apply_settings()


func save_settings() -> void:
	var f := ConfigFile.new()
	for k: String in settings:
		f.set_value("settings", k, settings[k])
	f.save(SETTINGS_FILE)
	apply_settings()


func apply_settings() -> void:
	for bus: String in ["Master", "Music", "Sfx", "Voice", "Ui"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			var base := {"Master": 0.0, "Music": -9.0, "Sfx": -2.0, "Voice": 0.0, "Ui": -4.0}
			AudioServer.set_bus_volume_db(i, base[bus] + linear_to_db(maxf(float(settings["volume_" + bus]), 0.0001)))
	if DisplayServer.get_name() == "headless" or args.has("windowed"):
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)


## A picks and B goes back in the menus, on every pad: the engine itself only knows Enter and Esc for that.
func _menu_buttons() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.device = -1
		e.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], e):
			InputMap.action_add_event(pair[0], e)
