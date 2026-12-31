class_name Thing
extends Node3D
## Something a move leaves in the world: a trap, a pet, a puddle, a wall. Every machine runs its own copy of its script;
## hits only count on the owner's machine (Cast takes care of that).
## Fields: at (Vector3), life (s), look (model name, or a ready Node3D), scale, tick (callable: thing, dt),
##   end (callable: thing), gone (callable: thing; tidies up when it is called off), stays (true: goes on when its owner is knocked out),
##   health (attacks can break it), wild (true: those of its owner as well; mem.on: whoever it hangs on to can't), wide (how far from its middle they still hit it, 0.6), sky (true: flies up there and wants shooting down, see bot.gd), solid (Vector3 size of a wall it makes), sync (true: the owner's
##   position is sent to the others; for things that chase).

var cast: Cast
var key := ""
var o := {}
var life := 5.0
var age := 0.0
var health := 0.0
var mem := {}
var look: Node3D
var velocity := Vector3.ZERO
var _over := false
var _send := 0.0


func setup(c: Cast, key_: String, o_: Dictionary) -> void:
	cast = c
	key = key_
	o = o_
	life = o.get("life", 5.0)
	health = o.get("health", 0.0)
	position = o.get("at", c.f.global_position)
	var l: Variant = o.get("look", "")
	if l is Node3D:
		look = l
	elif l != "" and ResourceLoader.exists("res://assets/weapons/%s.glb" % l):
		look = (Keep.file("res://assets/weapons/%s.glb" % l) as PackedScene).instantiate()
	elif l != "" and ResourceLoader.exists("res://assets/npc/%s.glb" % l):
		look = (Keep.file("res://assets/npc/%s.glb" % l) as PackedScene).instantiate()
	else:
		look = Node3D.new()
	look.scale = Vector3.ONE * float(o.get("scale", 1.0))
	add_child(look)
	if o.has("solid"):
		var b := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = o.solid
		s.shape = x
		s.position.y = x.size.y * 0.5
		b.add_child(s)
		add_child(b)


func _physics_process(dt: float) -> void:
	if _over or (is_instance_valid(cast.f) and cast.f.flag("stopped")):
		return
	age += dt
	life -= dt
	if o.has("tick"):
		o.tick.call(self, dt)
	if o.get("sync", false) and cast.f.is_local:
		_send -= dt
		if _send <= 0.0:
			_send = 0.1
			cast.arena.move_thing.rpc(key, global_position, velocity)
	if life <= 0.0:
		finish()


## Gone without having done anything, because its owner was knocked out: `end` is left out, or a bomb would still go off.
func call_off() -> void:
	if _over:
		return
	_over = true
	cast.arena.things.erase(key)
	if o.has("gone"):
		o.gone.call(self)
	cast.arena.fx.smoke(global_position + Vector3.UP * 0.3, 0.6, Color(0.8, 0.8, 0.85, 0.35), 8, 0.5)
	queue_free()


func finish() -> void:
	if _over:
		return
	_over = true
	cast.arena.things.erase(key)
	if o.has("end"):
		o.end.call(self)
	queue_free()
