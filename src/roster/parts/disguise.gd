extends RefCounted
## Somebody else's looks, worn by a fighter: a body of theirs with everything they carry, moving the way its wearer moves. Every machine makes its own.
## It is dressed by their own script like a doll in the menus, so that nothing of it gets mixed up with its wearer.

const WORN := "worn" ## f's meta: {body, own}
const KEPT := 15.0 ## Seconds a body stays, unseen, after it was taken off: oil, glows and the like may still hold on to it.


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
	f.set_meta(WORN, {"body": b, "own": f.body})
	f.change_body(b)
	b.tree_exiting.connect(func() -> void: # With its wearer or before.
		holder._shape.free()
		holder.free(), CONNECT_ONE_SHOT)


static func on(f: Fighter) -> bool:
	return f.has_meta(WORN)


static func take_off(f: Fighter) -> void:
	if not on(f):
		return
	var w: Dictionary = f.get_meta(WORN)
	f.remove_meta(WORN)
	f.change_body(w.own)
	var b: Body = w.body
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	f.create_tween().tween_callback(b.queue_free).set_delay(KEPT)
