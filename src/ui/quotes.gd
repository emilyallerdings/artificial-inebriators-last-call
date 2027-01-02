class_name Quotes
extends RefCounted
## What fighters say when somebody picks them in the character select. Everything recorded for that ("voice/<who>/pick", made by
## tools/import/pick_quotes.py) and those of their other lines that make sense there. Not in here on purpose: "Oh baby, a triple" and
## "Tactical nuke incoming" (only heard when it is one), cries and what is only heard when somebody is knocked out.

## Whose recordings are filed under another name.
const FOLDER := {"foxtrot": "cruelty"}
## fighter: {event: which of its recordings; [] for all of them}
const LINES := {
	"jotaro": {"kill": [], "spawn": [1], "taunt": [], "trick": [], "ult": [0]},
	"miku": {"spawn": [], "kill": [], "hurt": [], "taunt": [1]},
	"master_chief": {"kill": [], "taunt": []},
	"ae86": {"spawn": [], "kill": [], "trick": []},
	"cyborg": {},
	"dedede": {"spawn": [], "kill": [], "taunt": [], "trick": [], "ult": []},
	"epic_gamer": {"spawn": [], "joke": [], "kill": [], "crumbs": [], "flop": []},
	"flandre": {"spawn": []},
	"flowery": {"spawn": [], "kill": [1, 4, 5, 7, 8], "ult": [], "kidding": [], "roots": [], "jarona": [0], "orange": [0], "heel": [3], "hit": [4, 5, 6]},
	"freddy_fazbear": {"taunt": []},
	"harambe": {"spawn": [], "taunt": [], "trick": [], "ult": []},
	"jerma": {"kill": [], "spawn": [], "taunt": []},
	"josuke": {},
	"kled": {"spawn": [], "kill": [], "taunt": [], "flee": [], "back": [], "trap": [1], "frenzy": [], "juice": [], "charge": []},
	"koishi": {"behind": [], "spawn": [], "taunt": [1]},
	"lowtiergod": {"spawn": [], "kill": [], "taunt": [], "sucks": [], "rage": [], "support": []},
	"ogreman": {"spawn": [], "onion": [], "swamp": [], "roar": []},
	"rat_chef": {"trick": [], "taunt": [1], "kill": []},
	"rewrite_sonic": {},
	"roaring_knight": {},
	"spy": {"spawn": [], "kill": [], "stab": [], "ult": [], "mother": [], "taunt": []},
	"suika": {"taunt": []},
	"trickshot": {"spawn": [], "taunt": [0]},
	"foxtrot": {"spawn": [], "kill": [], "ult": []},
	"frank": {"spawn": [], "nyes": [], "to_frank": []},
	"grand_dad": {"spawn": [], "kill": [], "taunt": [], "trick": [], "ult": []},
	"pker": {"kill": []},
	"tyler1": {"spawn": [], "taunt": [], "special": []},
	"yandere_dev": {"spawn": [], "kill": []},
	"steve": {"spawn": []},
	"vergil": {},
	"yoda": {"spawn": [], "kill": [], "taunt": [], "ketamine": [], "pain": []},
	"yani": {"spawn": [], "kill": [], "taunt": [], "ult": []},
	"zangief": {"spawn": [], "kill": [], "special": [], "taunt": [], "ult": []},
}


## All they can say: [event, which of its recordings], for Sfx.line.
static func of(id: String) -> Array:
	var out := []
	var events: Dictionary = LINES.get(id, {}).duplicate()
	events["pick"] = []
	for e: String in events:
		var event := "voice/%s/%s" % [FOLDER.get(id, id), e]
		var which: Array = events[e]
		for i in Sfx.count(event):
			if which.is_empty() or i in which:
				out.append([event, i])
	return out
