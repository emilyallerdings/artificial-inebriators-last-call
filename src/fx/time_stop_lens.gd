class_name TimeStopLens
extends CompositorEffect
## The picture while time stands still (shaders/time_stop.glsl). TimeStop drives it.

## Written by the game, read by the renderer: ball (middle, radius), who (feet, height), look (inside, outside, seconds, how much).
var fields := {}
var _lock := Mutex.new()
var _rd: RenderingDevice
var _shaders: Array[RID] = []
var _pipes: Array[RID] = []
var _sampler: RID


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	RenderingServer.call_on_render_thread(_make)


func show(f: Dictionary) -> void:
	_lock.lock()
	fields = f
	_lock.unlock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r: RID in _shaders + [_sampler]:
			if r.is_valid():
				_rd.free_rid(r) # Pipelines go with their shaders.


func _make() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	for path: String in ["res://src/fx/shaders/time_stop.glsl", "res://src/fx/shaders/time_stop_copy.glsl"]:
		var s := _rd.shader_create_from_spirv((load(path) as RDShaderFile).get_spirv())
		_shaders.append(s)
		_pipes.append(_rd.compute_pipeline_create(s) if s.is_valid() else RID())
	var st := RDSamplerState.new()
	st.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	st.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	st.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_MIRRORED_REPEAT
	st.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_MIRRORED_REPEAT
	_sampler = _rd.sampler_create(st)


func _render_callback(_kind: int, data: RenderData) -> void:
	_lock.lock()
	var f := fields
	_lock.unlock()
	if _rd == null or f.is_empty() or _pipes.size() < 2 or not _pipes[0].is_valid() or not _pipes[1].is_valid():
		return
	var bufs := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data()
	if bufs == null or scene == null:
		return
	var size := bufs.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var cam := scene.get_cam_transform()
	var proj := scene.get_cam_projection()
	var b := cam.basis
	var push := PackedFloat32Array([
		b.x.x, b.x.y, b.x.z, 1.0 / proj.x.x, b.y.x, b.y.y, b.y.z, 1.0 / absf(proj.y.y), b.z.x, b.z.y, b.z.z, proj.z.z, # Distance = w.z / (depth + z.z), as the renderer writes it.
		cam.origin.x, cam.origin.y, cam.origin.z, proj.w.z])
	for v: Vector4 in [f.ball, f.who, f.look]:
		push.append_array([v.x, v.y, v.z, v.w])
	var bytes := push.to_byte_array()
	if not bufs.has_texture(&"time_stop", &"copy"):
		bufs.create_texture(&"time_stop", &"copy", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var copy := bufs.get_texture(&"time_stop", &"copy")
	var gx := (size.x + 7) / 8
	var gy := (size.y + 7) / 8
	for view in bufs.get_view_count():
		var color := bufs.get_color_layer(view)
		var a := UniformSetCacheRD.get_cache(_shaders[0], 0, [_uniform(0, color, true), _uniform(1, bufs.get_depth_layer(view), true), _uniform(2, copy, false)])
		var c := UniformSetCacheRD.get_cache(_shaders[1], 0, [_uniform(0, copy, false), _uniform(1, color, false)])
		var l := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(l, _pipes[0])
		_rd.compute_list_bind_uniform_set(l, a, 0)
		_rd.compute_list_set_push_constant(l, bytes, bytes.size())
		_rd.compute_list_dispatch(l, gx, gy, 1)
		_rd.compute_list_add_barrier(l)
		_rd.compute_list_bind_compute_pipeline(l, _pipes[1])
		_rd.compute_list_bind_uniform_set(l, c, 0)
		_rd.compute_list_dispatch(l, gx, gy, 1)
		_rd.compute_list_end()


func _uniform(at: int, tex: RID, read: bool) -> RDUniform:
	var u := RDUniform.new()
	u.binding = at
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE if read else RenderingDevice.UNIFORM_TYPE_IMAGE
	if read:
		u.add_id(_sampler)
	u.add_id(tex)
	return u
