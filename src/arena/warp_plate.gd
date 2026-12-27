class_name WarpPlate
extends Node3D
## A pressure plate that puts whoever steps on it somewhere else at once.

var to: Array[Vector3] = [] ## Where to. With several it is another one every two seconds.
var label := ""
var color := Color("b46bff")
var _plate: MeshInstance3D
var _down := 0.0


func _ready() -> void:
	_plate = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.875, 0.07, 0.875)
	_plate.mesh = b
	_plate.material_override = ArenaMap.glow(color, 1.1)
	_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plate)
	_plate.position.y = 0.035
	var t := Label3D.new()
	t.text = label
	t.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	t.font_size = 64
	t.outline_size = 18
	t.pixel_size = 0.0045
	t.modulate = color.lightened(0.55)
	t.visibility_range_end = 22.0
	add_child(t)
	t.position.y = 0.55


func _physics_process(dt: float) -> void:
	_down = maxf(_down - dt, 0.0)
	_plate.position.y = 0.005 if _down > 0.0 else 0.035
	var a := Arena.current
	if a == null or not a.running():
		return
	for f in a.fighters: # Each machine looks after its own.
		if not f.is_local or f.noclip or f.state != Fighter.S.FREE or f.cast or f.dodge_t > 0.0 or f.flag("frozen") or f.flag("stopped") or f.mem.get("warp_t", -9.0) > a.clock - 1.2:
			continue
		var d := f.global_position - global_position
		if absf(d.y) < 0.5 and absf(d.x) < 0.5 and absf(d.z) < 0.5:
			_down = 0.3
			f.mem.warp_t = a.clock
			a.warp.rpc(f.seat, f.global_position, to[int(a.clock / 2.0) % to.size()])
