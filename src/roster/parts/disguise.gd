extends RefCounted
## Somebody else's looks, worn by a fighter: a body of theirs with everything they carry, moving the way its wearer moves. Every machine makes its own.
## It is dressed by their own script like a doll in the menus, so that nothing of it gets mixed up with its wearer.

const WORN := "worn" ## f's meta: {body, holder, own}


static func put_on(f: Fighter, like: Fighter) -> void:
	take_off(f)
	var b := like.def.make_body()
	f.add_child(b)
	b.setup(like.def)
	var holder := Fighter.new()
	holder.def = like.def
	holder.body = b
	holder.intent = f.intent # Guns point where the wearer looks.
	like.def.dress(holder, b)
	b.wear(like.body.alt)
	f.set_meta(WORN, {"body": b, "holder": holder, "own": f.body})
	f.change_body(b)
	if not f.tree_exiting.is_connected(_let_go):
		f.tree_exiting.connect(_let_go.bind(f))


static func on(f: Fighter) -> bool:
	return f.has_meta(WORN)


static func take_off(f: Fighter) -> void:
	if not on(f):
		return
	var w: Dictionary = f.get_meta(WORN)
	f.change_body(w.own)
	f.remove_child(w.body)
	w.body.queue_free()
	_let_go(f)


static func _let_go(f: Fighter) -> void:
	if not on(f):
		return
	var holder: Fighter = f.get_meta(WORN).holder
	f.remove_meta(WORN)
	holder._shape.free()
	holder.free()
