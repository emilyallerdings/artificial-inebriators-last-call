extends RefCounted
## The rank in the corner of everybody's picture in the character select, F to S+: how they did in the last bot tournament
## (tools/check/tourney.gd; 2026-12-31, the second one that day, 5,709 matches of two and of four on Last Call Bar and Last Ride Pier). Whoever wasn't in it has none.
## After another tournament: new SCORES, and look whether STEPS still cut where there are gaps.

## Percent of their opponents they finished ahead of: the mean of duels and of matches with four. 50 is the middle.
const SCORES := {
	"dedede": 73.3, "tyler1": 71.7, "ogreman": 70.8, "jotaro": 68.5, "pker": 65.7, "trickshot": 64.4, "freddy_fazbear": 61.3, "zangief": 61.2,
	"cyborg": 60.4, "spy": 60.3, "foxtrot": 59.2, "epic_gamer": 59.1, "grand_dad": 57.4, "master_chief": 54.5, "rat_chef": 54.3, "suika": 49.6,
	"jerma": 47.3, "ae86": 46.7, "koishi": 46.2, "kled": 45.9, "yani": 45.4, "steve": 43.3, "lowtiergod": 42.4, "flowery": 41.2,
	"yoda": 38.5, "flandre": 36.5, "roaring_knight": 35.9, "miku": 35.5, "frank": 33.1, "vergil": 32.9, "rewrite_sonic": 32.2, "yandere_dev": 28.1,
	"harambe": 27.5,
}
## [from this score on, its letter in assets/ui/ranks (tools/import/rank_letters.py)]. The lower, the less it shines.
const STEPS := [[70.0, "s_plus"], [65.0, "s"], [60.0, "a"], [50.0, "b"], [43.0, "c"], [35.0, "d"], [0.0, "f"]]


## The picture of somebody's rank, or null for somebody without one.
static func letter(id: String) -> Texture2D:
	if SCORES.has(id):
		for s: Array in STEPS:
			if SCORES[id] >= s[0]:
				return Look.rank(s[1])
	return null
