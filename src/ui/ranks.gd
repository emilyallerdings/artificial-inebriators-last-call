extends RefCounted
## The rank in the corner of everybody's picture in the character select, F to S+: how they did in the last bot tournament
## (tools/check/tourney.gd; 2026-12-29, 18,650 matches of two and of four on Last Call Bar and Last Ride Pier). Whoever wasn't in it has none.
## After another tournament: new SCORES, and look whether STEPS still cut where there are gaps.

## Percent of their opponents they finished ahead of: the mean of duels and of matches with four. 50 is the middle.
const SCORES := {
	"trickshot": 91.5, "zangief": 72.3, "tyler1": 69.7, "pker": 67.2, "cyborg": 66.9, "koishi": 65.4, "freddy_fazbear": 63.1, "epic_gamer": 62.6, "master_chief": 61.4,
	"foxtrot": 60.4, "rat_chef": 58.3, "ae86": 53.1, "suika": 48.3, "yani": 44.0, "flowery": 38.2, "jotaro": 37.2, "kled": 36.3, "flandre": 36.3, "grand_dad": 36.2,
	"harambe": 34.9, "dedede": 31.2, "frank": 31.1, "yandere_dev": 29.4, "miku": 27.9, "jerma": 27.0,
}
## [from this score on, rank, color]
const STEPS := [
	[80.0, "S+", Color("ff5cf0")], [65.0, "S", Color("ff4d4d")], [60.0, "A", Color("ff9a3c")], [50.0, "B", Color("ffe04a")], [40.0, "C", Color("6fe36a")], [30.0, "D", Color("55b4ff")],
	[0.0, "F", Color("b3a9b8")],
]


## [rank, color], or nothing for somebody without one.
static func of(id: String) -> Array:
	if SCORES.has(id):
		for s: Array in STEPS:
			if SCORES[id] >= s[0]:
				return [s[1], s[2]]
	return []
