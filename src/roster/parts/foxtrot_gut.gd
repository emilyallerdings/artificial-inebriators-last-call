extends "res://src/roster/parts/rope.gd"
## The Grappendix's gut: always tight between his belly and the hook, and it squirms. The rope it is built on sags and kinks over such lengths.


static func grow(link: Mesh, count: int, gap: float) -> MultiMeshInstance3D:
	var r := new()
	r.spacing = gap
	r.taut = true
	r.multimesh = MultiMesh.new()
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.mesh = link
	r.multimesh.instance_count = count
	r.top_level = true
	r.layers = 2
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	return r


func _step(a: Vector3, z: Variant, _gap: float, _size: float) -> void:
	var way: Vector3 = z - a
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way).normalized()
	var n := _p.size() - 1
	var now := Time.get_ticks_msec() * 0.001
	var wide := minf(way.length() * 0.02, 0.09)
	for i in n + 1:
		var k := float(i) / n
		var swing := sin(k * PI) * wide
		_p[i] = a + way * k + (side * sin(k * 19.0 - now * 17.0) + up * cos(k * 14.0 - now * 13.0)) * swing
