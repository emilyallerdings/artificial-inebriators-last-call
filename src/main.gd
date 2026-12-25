extends Node
## Starts the menus, or straight into a match for checks:  -- --match --map=last_call --seats=jotaro,miku --shots=60,200


func _ready() -> void:
	if Game.args.has("match"):
		add_child(load("res://tools/check/match_check.gd").new())
	elif Game.args.has("showcase"):
		add_child(load("res://tools/check/showcase.gd").new())
	elif ResourceLoader.exists("res://src/ui/menus.gd"):
		add_child(load("res://src/ui/menus.gd").new())
