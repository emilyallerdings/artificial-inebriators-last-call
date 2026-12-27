extends Node
## Starts the menus. The checks in tools/check take over when they are asked for on the command line, after "--":
##   --match --map=last_call --seats=jotaro,miku --shots=60,200     (more: docs/TECH.md)

const CHECKS := {"match": "match_check", "showcase": "showcase", "faces": "faces", "net": "net_check", "menus": "menu_check", "steam": "steam_check", "attacks": "attacks"}


func _ready() -> void:
	for c: String in CHECKS:
		var path := "res://tools/check/%s.gd" % CHECKS[c]
		if Game.args.has(c) and ResourceLoader.exists(path):
			add_child(load(path).new())
			return
	add_child(Menus.new())
