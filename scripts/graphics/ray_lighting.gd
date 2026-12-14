## Scene-side owner for the optional hardware shadow pass. Camera, grouping
## and exploded-view transforms are sampled after the engine has been posed.
extends Node

signal failed(reason: String)

const Effect := preload("res://scripts/graphics/ray_effect.gd")
var _effect: Effect
var _world: WorldEnvironment
var _model: Node3D
var _key: DirectionalLight3D
var _created_compositor := false
var _items: Array[GeometryInstance3D] = []
var _indices := PackedInt32Array()


static func supported() -> bool:
	var device := RenderingServer.get_rendering_device()
	return device != null and device.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE) \
		and device.has_feature(RenderingDevice.SUPPORTS_BUFFER_DEVICE_ADDRESS)


func setup(model: Node3D, studio: Node3D) -> void:
	set_active(false)
	_model = model
	for child in studio.get_children():
		if child is WorldEnvironment:
			_world = child
		if child.name == &"Key" and child is DirectionalLight3D:
			_key = child
	process_priority = 100


func is_active() -> bool:
	return _effect != null


func set_active(on: bool) -> void:
	if not on:
		_detach()
		return
	if _effect:
		return
	if not supported() or not is_instance_valid(_model) or not is_instance_valid(_world):
		failed.emit("Hardware ray tracing is unavailable on this renderer.")
		return
	var shapes: Array[PackedByteArray] = []
	var cache := {}
	for item in _model.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh
		if item is MeshInstance3D and not item.name.begins_with("Flame"):
			mesh = item.mesh
		elif item is MultiMeshInstance3D and item.multimesh:
			mesh = item.multimesh.mesh
		if not mesh or (mesh is ArrayMesh and mesh.get_blend_shape_count() > 0):
			continue
		if not cache.has(mesh):
			var vertices := mesh.get_faces()
			if vertices.is_empty():
				continue
			cache[mesh] = shapes.size()
			shapes.append(vertices.to_byte_array())
		_items.append(item)
		_indices.append(cache[mesh])
	if shapes.is_empty():
		failed.emit("No opaque meshes are available for ray tracing.")
		return
	_effect = Effect.new()
	_effect.failed.connect(_failure.bind(_effect), CONNECT_DEFERRED)
	RenderingServer.call_on_render_thread(_effect.prepare.bind(shapes))
	_process(0.0)
	if not _effect:
		return
	if not _world.compositor:
		_world.compositor = Compositor.new()
		_created_compositor = true
	var effects := _world.compositor.compositor_effects
	effects.push_front(_effect)
	_world.compositor.compositor_effects = effects
	set_process(true)


func _process(_delta: float) -> void:
	if not _effect:
		return
	if not is_instance_valid(_model) or not is_instance_valid(_world):
		_detach()
		return
	var camera := _model.get_viewport().get_camera_3d()
	# The transparent and clipped study modes deliberately expose surfaces
	# which are behind the solid mesh. Keep their existing studio lighting.
	var suspend: bool = _model is EngineModel and (_model._xray or _model._cutaway or _model._strokes_on)
	_effect.enabled = camera != null and not suspend
	if not _effect.enabled:
		return
	var transforms: Array[Transform3D] = []
	var indices := PackedInt32Array()
	for i in _items.size():
		var item := _items[i]
		if not is_instance_valid(item) or not item.is_visible_in_tree() or (item.layers & camera.cull_mask) == 0:
			continue
		var world := item.global_transform
		if absf(world.basis.determinant()) < 1e-10:
			continue
		if item is MultiMeshInstance3D:
			var multi := (item as MultiMeshInstance3D).multimesh
			var count := multi.visible_instance_count
			for j in (multi.instance_count if count == -1 else count):
				indices.append(_indices[i])
				transforms.append(world * multi.get_instance_transform(j))
		else:
			indices.append(_indices[i])
			transforms.append(world)
	var key := _key.global_basis.z if is_instance_valid(_key) else Vector3(-.42,.78,.46)
	RenderingServer.call_on_render_thread(_effect.pose.bind(transforms, indices, key.normalized()))


func _failure(reason: String, source: Effect) -> void:
	if _effect == source:
		_detach()
		failed.emit(reason)


func _detach() -> void:
	set_process(false)
	if not _effect:
		return
	_effect.enabled = false
	if is_instance_valid(_world) and _world.compositor:
		var effects := _world.compositor.compositor_effects
		effects.erase(_effect)
		_world.compositor.compositor_effects = effects
		if _created_compositor and effects.is_empty():
			_world.compositor = null
	_created_compositor = false
	_items.clear()
	_indices.clear()
	RenderingServer.call_on_render_thread(_effect.dispose)
	_effect = null


func _exit_tree() -> void:
	_detach()
