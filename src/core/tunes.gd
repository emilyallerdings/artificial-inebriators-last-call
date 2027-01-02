class_name Tunes
extends RefCounted
## Every song in the game of half a minute or more, for the jukebox in the bar. The list comes from the sound index, so a new song is on it by itself, under
## the name of its file until it gets a title here.

## File in assets/audio/music without the ending: [title, where it is from]. The jukebox shows them in this order.
const TITLES := {
	"map_last_call_1": ["Last Call Bar", "Juhani Junkala"],
	"map_bazaar_1": ["Bazaar After Midnight", "Juhani Junkala"],
	"map_broken_wing_1": ["Broken Wing", "Juhani Junkala"],
	"map_concrete_disco_1": ["Concrete Disco", "Made for the map"],
	"map_geyser_steps_1": ["Battle Theme A", "cynicmusic"],
	"map_pier_1": ["Last Ride Pier", "Juhani Junkala"],
	"map_sublevel_nine_1": ["Sublevel Nine", "Juhani Junkala"],
	"map_the_drop_1": ["Epic Boss Battle", "Juhani Junkala"],
	"map_titanic_plains_1": ["Titanic Plains", "Risk of Rain 2"],
	"menu_1": ["Awesomeness (main menu)", "mrpoly"],
	"select_1": ["Character Select", "Juhani Junkala"],
	"results_1": ["Results", "Juhani Junkala"],
	"showcase_1": ["Warriors' Guild", "Old School RuneScape"],
	"full_sandstorm_1": ["Sandstorm", "Darude"],
	"full_world_is_mine_1": ["World is Mine", "Hatsune Miku"],
	"full_lava_chicken_1": ["Steve's Lava Chicken", "Jack Black, A Minecraft Movie"],
	"full_black_knife_1": ["Black Knife", "Deltarune"],
	"full_flower_man_1": ["Flower Man", "Deltarune"],
	"full_sans_1": ["sans.", "Undertale"],
	"full_halo_1": ["Halo Theme", "Halo"],
	"full_jotaro_1": ["Jotaro's Theme", "JoJo's Bizarre Adventure"],
	"full_dedede_1": ["King Dedede's Theme", "Super Smash Bros. Brawl"],
	"full_slider_1": ["Slider", "Super Mario 64, SiIvaGunner"],
	"full_sea_shanty_1": ["Sea Shanty 2", "Old School RuneScape"],
	"full_owen_1": ["U.N. Owen Was Her?", "Touhou"],
	"full_master_spark_1": ["Love-Colored Master Spark", "Touhou"],
	"full_koishi_1": ["Hartmann's Youkai Girl (Koishi's Theme)", "Touhou"],
	"full_toreador_1": ["Toreador March", "Five Nights at Freddy's"],
	"full_toxic_crisis_1": ["Toxic Crisis", "Cruelty Squad"],
	"full_zangief_1": ["Zangief's Theme", "Street Fighter II"],
	"full_subway_surfers_1": ["Subway Surfers", "Subway Surfers"],
	"ult_ae86_1": ["Driving in My Car", "AE86"],
	"ae86_gas_1": ["Gas Gas Gas", "Initial D"],
	"ult_cruelty_1": ["Toxic Crisis", "Cruelty Squad"],
	"ult_dedede_1": ["King Dedede's Theme", "Super Smash Bros. Brawl"],
	"ult_flandre_1": ["U.N. Owen Was Her?", "Touhou"],
	"ult_flowery_1": ["Flower Man", "Deltarune"],
	"ult_freddy_fazbear_1": ["Toreador March", "Five Nights at Freddy's"],
	"ult_grand_dad_1": ["GRAND DAD's Theme", "Grand Dad"],
	"grand_dad_car_1": ["Slider", "Super Mario 64, SiIvaGunner"],
	"ult_harambe_1": ["Dat Harambe", "Harambe"],
	"ult_jotaro_1": ["Jotaro's Theme", "JoJo's Bizarre Adventure"],
	"ult_koishi_1": ["Koishi's Theme", "Touhou"],
	"lowtiergod_meme_1": ["Kill Yourself Now (animation meme)", "LowTierGod"],
	"ult_marisa_bot_1": ["Love-Colored Master Spark", "Touhou"],
	"ult_steve_1": ["Steve's Lava Chicken", "Jack Black, A Minecraft Movie"],
	"ult_suika_1": ["Onigashima in the Fairyland", "Touhou"],
	"ult_master_chief_1": ["Halo Theme", "Halo"],
	"ult_miku_1": ["World is Mine", "Hatsune Miku"],
	"ult_roaring_knight_1": ["Black Knife", "Deltarune"],
	"ult_sans_1": ["sans.", "Undertale"],
	"ult_spy_1": ["Right Behind You", "Team Fortress 2"],
	"ult_surfer_1": ["Subway Surfers", "Subway Surfers"],
	"ult_trickshot_1": ["Sandstorm", "Darude"],
	"ult_tung_sahur_1": ["Tung Tung Tung Tung Sahur", "Tung Tung Tung Sahur"],
	"ult_vergil_1": ["Bury the Light", "Devil May Cry 5"],
	"ult_wise_old_man_1": ["Sea Shanty 2", "Old School RuneScape"],
	"ult_yandere_dev_1": ["Red Was Never Heard From Again", "Yandere Dev"],
	"ult_zangief_1": ["Zangief's Theme", "Street Fighter II"],
	"ult_shared_1": ["Epic Boss Battle (short cut)", "Juhani Junkala"],
	"ult_shared_2": ["Battle Theme A (short cut)", "cynicmusic"],
}
## The very same recordings as the bazaar's, the pier's and the Broken Wing's.
const TWINS := ["match_1", "match_2", "match_3"]
const LEAST := 30.0 ## Seconds. Anything shorter is a cut for an ultimate and would only go round and round.

static var _all: Array[Dictionary] = []


## Each: {"file": path below assets/audio, "title", "from", "secs"}
static func all() -> Array[Dictionary]:
	if not _all.is_empty():
		return _all
	var found := {}
	for event: String in Sfx.index:
		if not event.begins_with("music/"):
			continue
		var entry: Dictionary = Sfx.index[event]
		var files: Array = entry.files
		var secs: Array = entry.get("secs", [])
		for i in files.size():
			var file: String = files[i]
			var stem := file.get_file().get_basename()
			if i < secs.size() and float(secs[i]) < LEAST:
				continue
			if found.has(stem) or stem in TWINS or not ResourceLoader.exists("res://assets/audio/" + file):
				continue
			var names: Array = TITLES.get(stem, [stem.trim_suffix("_1").trim_prefix("ult_").trim_prefix("map_").capitalize(), ""])
			found[stem] = {"file": file, "title": names[0], "from": names[1], "secs": float(secs[i]) if i < secs.size() else 0.0}
	for stem: String in TITLES:
		if found.has(stem):
			_all.append(found[stem])
	for stem: String in found:
		if not TITLES.has(stem):
			_all.append(found[stem])
	return _all


## Where a song is on the list, or -1.
static func find(file: String) -> int:
	return all().find_custom(func(t: Dictionary) -> bool: return t.file == file)
