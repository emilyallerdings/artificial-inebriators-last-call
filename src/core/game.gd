extends Node
## Who is playing, on what, with which settings. Lives for the whole program.

enum Kind { EMPTY, HUMAN, BOT }
enum Mode { BRAWL, TEAMS, LAST_CALL, KING }

const FIGHTERS: Array[String] = [
	"jotaro", "miku", "master_chief", "ae86", "cruelty", "dedede", "flandre", "freddy_fazbear", "harambe", "kira", "koishi",
	"marisa_bot", "rat_chef", "suika", "surfer", "trickshot", "test_gunner", "test_mage_brawler",
	"bollard", "pearl", "proof", "holler", "kernel",
	"shellac", "brine", "rosa", "wick", "lucky_lou", "pidge", "tilda", "hush", "parallax", "mags",
]
const MAPS: Array[String] = [
	"last_call", "bazaar", "pier", "midnight_slice", "lantern_shrine", "glass_ceiling", "concrete_disco", "sublevel_nine",
	"bathtime", "broken_wing", "geyser_steps", "the_drop",
]
const MODE_NAMES := ["Brawl", "Teams", "Last Call", "King of the Bar"]
const MODE_INFO := [
	"Most knockouts when the time is up wins.",
	"Two teams. Most knockouts wins.",
	"Three lives each. Last one standing wins.",
	"Stand in the spotlight to score. It moves.",
]
const LEVELS := ["Tipsy", "Sober", "Designated Driver"]
const SEAT_COLORS: Array[Color] = [
	Color("ff4d5e"), Color("3fa7ff"), Color("5fe36a"), Color("ffc83d"), Color("c77dff"), Color("ff8f3f"), Color("3fe0d0"), Color("ff7ac8"),
]
const TEAM_COLORS: Array[Color] = [Color("ff4d5e"), Color("3fa7ff")]
const SETTINGS_FILE := "user://settings.cfg"

var settings := {
	"mouse_speed": 1.0, "pad_speed": 1.0, "invert_y": false, "shake": 1.0, "fullscreen": true, "vsync": true,
	"quality": 2, "volume_Master": 1.0, "volume_Music": 0.8, "volume_Sfx": 1.0, "volume_Voice": 1.0, "volume_Ui": 1.0,
	"name": "",
}
## Up to eight of {kind, peer, device, fighter, name, level, team}. "random" picks a fighter at the start.
var seats: Array[Dictionary] = []
var rules := {"mode": Mode.BRAWL, "map": "last_call", "minutes": 4, "lives": 3, "drinks": true, "hazards": true}
var args := {} ## Command line after "--": key=value or plain flags.

var _defs := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	load_settings()


func def(id: String) -> FighterDef:
	if not _defs.has(id):
		var path := "res://src/roster/%s.gd" % id
		if not ResourceLoader.exists(path):
			return null
		var d: FighterDef = load(path).new()
		d.id = id
		d.setup()
		_defs[id] = d
	return _defs[id]


func fighters() -> Array[String]:
	return FIGHTERS.filter(func(id: String) -> bool: return ResourceLoader.exists("res://src/roster/%s.gd" % id))


func maps() -> Array[String]:
	return MAPS.filter(func(id: String) -> bool: return ResourceLoader.exists("res://src/maps/%s.gd" % id))


static func seat(kind: Kind, fighter := "random", extra := {}) -> Dictionary:
	var s := {"kind": kind, "peer": 1, "device": Pad.KBM, "fighter": fighter, "name": "", "level": 1, "team": 0}
	s.merge(extra, true)
	return s


## Settles every random pick. The host does this once, so everybody gets the same result.
func resolve_random() -> void:
	var pool := fighters()
	pool.shuffle()
	for s in seats:
		if s.fighter == "random" or def(s.fighter) == null:
			s.fighter = pool.pop_back() if not pool.is_empty() else fighters().pick_random()
	if rules.map == "random":
		rules.map = maps().pick_random()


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
