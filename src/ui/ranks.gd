extends RefCounted
## The rank in the corner of everybody's picture in the character select, F to S+: how they did in the last bot tournament
## (tools/check/tourney.gd; 2026-12-31, 10,968 matches of two and of four on Last Call Bar and Last Ride Pier). Whoever wasn't in it has none.
## After another tournament: new SCORES, and look whether STEPS still cut where there are gaps.

## Percent of their opponents they finished ahead of: the mean of duels and of matches with four. 50 is the middle.
const SCORES := {
	"dedede": 75.4, "ogreman": 72.8, "jotaro": 69.0, "pker": 67.4, "tyler1": 67.2, "zangief": 64.6, "epic_gamer": 63.8, "cyborg": 62.0,
	"freddy_fazbear": 61.6, "rat_chef": 57.0, "spy": 56.1, "trickshot": 55.5, "foxtrot": 55.4, "koishi": 52.9, "master_chief": 52.7, "suika": 49.2,
	"kled": 48.8, "steve": 46.5, "yani": 45.6, "grand_dad": 44.7, "rewrite_sonic": 41.7, "yoda": 41.4, "flowery": 40.8, "ae86": 40.0,
	"roaring_knight": 39.4, "flandre": 37.2, "miku": 36.9, "harambe": 36.4, "lowtiergod": 33.5, "jerma": 31.1, "yandere_dev": 27.6, "frank": 26.0,
}
## [from this score on, rank, color]
const STEPS := [
	[70.0, "S+", Color("ff5cf0")], [65.0, "S", Color("ff4d4d")], [60.0, "A", Color("ff9a3c")], [50.0, "B", Color("ffe04a")], [43.0, "C", Color("6fe36a")], [35.0, "D", Color("55b4ff")],
	[0.0, "F", Color("b3a9b8")],
]


## [rank, color], or nothing for somebody without one.
static func of(id: String) -> Array:
	if SCORES.has(id):
		for s: Array in STEPS:
			if SCORES[id] >= s[0]:
				return [s[1], s[2]]
	return []
