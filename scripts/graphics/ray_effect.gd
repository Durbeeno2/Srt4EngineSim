## Vulkan ray-tracing pipeline. Only rendering-thread callbacks use the
## device. A BLAS is shared by all instances of an immutable triangle mesh.
## Rebuild just the TLAS as the engine moves or the visible parts change.
extends CompositorEffect

signal failed(reason: String)

const Shaders := preload("res://scripts/graphics/ray_shaders.gd")
var _rd: RenderingDevice
var _owned: Array[RID] = []
var _blases: Array[RID] = []
var _instances: Array[RDAccelerationStructureInstance] = []
var _pipeline: RID
var _sbt: RID
var _range := 0
var _tlas: RID
var _capacity := 0
var _ray_shader: RID
var _table: RID
var _screen_shader: RID
var _draw_pipeline: RID
var _format := -1
var _framebuffer: RID
var _color: RID
var _mask: RID
var _sampler: RID
var _size := Vector2i.ZERO
var _key: Vector3
var _dirty := false
var _stopped := false


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true


func _own(rid: RID) -> RID:
	if rid.is_valid():
		_owned.append(rid)
	return rid


func _fail(reason: String) -> void:
	if not _stopped:
		_stopped = true
		failed.emit(reason)


func _compile(stages: Dictionary) -> RID:
	var src := RDShaderSource.new()
	for stage in stages:
		src.set_stage_source(stage, stages[stage])
	var spirv := _rd.shader_compile_spirv_from_source(src)
	if not spirv:
		return RID()
	for stage in stages:
		var error := spirv.get_stage_compile_error(stage)
		if not error.is_empty():
			push_warning(error)
			return RID()
	return _own(_rd.shader_create_from_spirv(spirv))


func _stage(stage: int, source: String) -> RDPipelineShader:
	var part := RDPipelineShader.new()
	part.shader = _compile({stage: Shaders.HEADER+source})
	return part


func _binding(kind: int, index: int, ids: Array[RID]) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.binding = index
	uniform.uniform_type = kind
	for id in ids:
		uniform.add_id(id)
	return uniform


func prepare(shapes: Array[PackedByteArray]) -> void:
	_rd = RenderingServer.get_rendering_device()
	var ray := _stage(RenderingDevice.SHADER_STAGE_RAYGEN, Shaders.RAYGEN)
	var hit := _stage(RenderingDevice.SHADER_STAGE_CLOSEST_HIT, Shaders.CLOSEST)
	var miss := _stage(RenderingDevice.SHADER_STAGE_MISS, Shaders.MISS)
	_screen_shader = _compile({RenderingDevice.SHADER_STAGE_VERTEX: Shaders.VERTEX, RenderingDevice.SHADER_STAGE_FRAGMENT: Shaders.FRAGMENT})
	if not (ray.shader.is_valid() and miss.shader.is_valid() and hit.shader.is_valid() and _screen_shader.is_valid()):
		_fail("The GPU could not compile the ray tracing shaders.")
		return
	var group := RDHitGroup.new()
	group.closest_hit_shader = hit
	_ray_shader = ray.shader
	_pipeline = _own(_rd.raytracing_pipeline_create([ray], [miss], [group], 1))
	if not _pipeline.is_valid():
		_fail("The rendering driver could not create the hardware tracing pipeline.")
		return
	_sbt = _own(_rd.hit_sbt_create(_pipeline, 1))
	if not _sbt.is_valid():
		_fail("The rendering driver could not create the hit table.")
		return
	_range = _rd.hit_sbt_range_alloc(_sbt, 1)
	if _rd.hit_sbt_range_update(_sbt, _range, 0, PackedInt32Array([0])) != OK:
		_fail("The rendering driver could not bind the closest-hit shader.")
		return
	var addresses := PackedInt64Array()
	addresses.resize(10)
	for shape in shapes:
		var geometry := RDAccelerationStructureGeometry.new()
		geometry.vertex_buffer = _own(_rd.vertex_buffer_create(shape.size(), shape,
			RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT | RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT))
		if not geometry.vertex_buffer.is_valid():
			_fail("Insufficient GPU memory for ray tracing.")
			return
		geometry.vertex_count = shape.size() / 12
		geometry.vertex_stride = 12
		geometry.vertex_format = RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
		geometry.flags = RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
		var blas := _own(_rd.blas_create([geometry], RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT))
		if not blas.is_valid() or _rd.blas_build(blas) != OK:
			_fail("The GPU could not build the engine geometry.")
			return
		_blases.append(blas)
		addresses.append(_rd.buffer_get_device_address(geometry.vertex_buffer))
	_table = _own(_rd.storage_buffer_create(addresses.size()*8, addresses.to_byte_array()))
	if not _table.is_valid() or 0 in addresses.slice(10):
		_fail("GPU vertex addresses are unavailable.")
		return
	_sampler = _own(_rd.sampler_create(RDSamplerState.new()))
	if not _sampler.is_valid():
		_fail("Unable to bind the ray tracing data.")


func pose(transforms: Array[Transform3D], indices: PackedInt32Array, key: Vector3) -> void:
	if _stopped:
		return
	_key = key
	if transforms.size() != _instances.size():
		_instances.resize(transforms.size())
		_dirty = true
	for i in transforms.size():
		var instance := _instances[i]
		if not instance:
			instance = RDAccelerationStructureInstance.new()
			instance.mask = 255
			instance.hit_sbt_range = _range
			_instances[i] = instance
		if instance.blas != _blases[indices[i]] or instance.transform != transforms[i]:
			instance.id = indices[i]
			instance.blas = _blases[indices[i]]
			instance.transform = transforms[i]
			_dirty = true


func _targets(color: RID, size: Vector2i) -> bool:
	if not _mask.is_valid() or size != _size:
		if _mask.is_valid():
			_rd.free_rid(_mask)
		var fmt := RDTextureFormat.new()
		fmt.width = size.x
		fmt.height = size.y
		fmt.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
		fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		_mask = _rd.texture_create(fmt, RDTextureView.new())
		_size = size
	if not _mask.is_valid():
		return false
	if color != _color or not _rd.framebuffer_is_valid(_framebuffer):
		if _rd.framebuffer_is_valid(_framebuffer):
			_rd.free_rid(_framebuffer)
		_color = color
		_framebuffer = _rd.framebuffer_create([color])
		if not _framebuffer.is_valid():
			return false
		var fmt := _rd.framebuffer_get_format(_framebuffer)
		if fmt != _format:
			if _draw_pipeline.is_valid():
				_rd.free_rid(_draw_pipeline)
			_format = fmt
			var attachment := RDPipelineColorBlendStateAttachment.new()
			attachment.enable_blend = true
			attachment.src_color_blend_factor = RenderingDevice.BLEND_FACTOR_ZERO
			attachment.dst_color_blend_factor = RenderingDevice.BLEND_FACTOR_SRC_COLOR
			attachment.src_alpha_blend_factor = RenderingDevice.BLEND_FACTOR_ZERO
			attachment.dst_alpha_blend_factor = RenderingDevice.BLEND_FACTOR_ONE
			var blend := RDPipelineColorBlendState.new()
			blend.attachments = [attachment]
			_draw_pipeline = _rd.render_pipeline_create(_screen_shader, fmt, RenderingDevice.INVALID_ID, RenderingDevice.RENDER_PRIMITIVE_TRIANGLES,
				RDPipelineRasterizationState.new(), RDPipelineMultisampleState.new(), RDPipelineDepthStencilState.new(), blend)
	return _draw_pipeline.is_valid()


func _render_callback(_type: int, data: RenderData) -> void:
	if _stopped or not _rd or _instances.is_empty():
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data()
	if not buffers or not scene or buffers.get_view_count() != 1:
		return
	var size := buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	if _dirty:
		if _instances.size() > _capacity:
			if _tlas.is_valid():
				_rd.free_rid(_tlas)
			_capacity = maxi(512, _instances.size())
			_tlas = _rd.tlas_create(_capacity, RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_BUILD_BIT)
		if not _tlas.is_valid() or _rd.tlas_build(_tlas, _instances) != OK:
			_fail("Unable to update ray tracing for the visible parts.")
			return
		_dirty = false
	if not _targets(buffers.get_color_layer(0), size):
		_fail("Unable to create the ray tracing target.")
		return
	var ray_set := UniformSetCacheRD.get_cache(_ray_shader, 0, [
		_binding(RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE, 0, [_tlas]),
		_binding(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [_mask]),
		_binding(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 2, [_table])])
	var draw_set := UniformSetCacheRD.get_cache(_screen_shader, 0, [
		_binding(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 0, [_sampler, _mask])])
	if not ray_set.is_valid() or not draw_set.is_valid():
		_fail("Unable to bind the ray tracing output.")
		return
	var cam := scene.get_cam_transform()
	var proj := scene.get_cam_projection()
	var constants := PackedVector4Array([
		Vector4(cam.origin.x,cam.origin.y,cam.origin.z,proj.w.z/(1.+proj.z.z)),
		Vector4(cam.basis.x.x,cam.basis.x.y,cam.basis.x.z,1./proj.x.x),
		Vector4(cam.basis.y.x,cam.basis.y.y,cam.basis.y.z,1./proj.y.y),
		Vector4(cam.basis.z.x,cam.basis.z.y,cam.basis.z.z,proj.z.x),
		Vector4(_key.x,_key.y,_key.z,proj.z.y)]).to_byte_array()
	_rd.buffer_update(_table, 0, constants.size(), constants)
	var trace := _rd.raytracing_list_begin()
	_rd.raytracing_list_bind_raytracing_pipeline(trace, _pipeline)
	_rd.raytracing_list_bind_uniform_set(trace, ray_set, 0)
	_rd.raytracing_list_trace_rays(trace, 0, _sbt, size.x, size.y, 1)
	_rd.raytracing_list_end()
	var draw := _rd.draw_list_begin(_framebuffer)
	_rd.draw_list_bind_render_pipeline(draw, _draw_pipeline)
	_rd.draw_list_bind_uniform_set(draw, draw_set, 0)
	_rd.draw_list_draw(draw, false, 1, 3)
	_rd.draw_list_end()


func dispose() -> void:
	_stopped = true
	if not _rd:
		return
	if _rd.framebuffer_is_valid(_framebuffer):
		_rd.free_rid(_framebuffer)
	for rid in [_draw_pipeline, _mask, _tlas]:
		if rid.is_valid():
			_rd.free_rid(rid)
	for i in range(_owned.size()-1,-1,-1):
		_rd.free_rid(_owned[i])
	_owned.clear()
	_blases.clear()
	_instances.clear()
	_rd = null
