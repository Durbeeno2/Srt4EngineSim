## AMD FidelityFX Super Resolution 1.0, Quality preset. Mobile has no
## built-in FSR. Render the same camera into a smaller target, then run
## EASU and RCAS on the tonemapped image before drawing the original HUD.
extends RefCounted

const EASU := preload("res://scripts/graphics/fsr_easu.gdshader")
const RCAS := preload("res://scripts/graphics/fsr_rcas.gdshader")


static func is_supported() -> bool:
	return RenderingServer.get_rendering_device() != null and \
		RenderingServer.get_current_rendering_method() in ["mobile", "forward_plus"]


static func is_enabled(host: Viewport) -> bool:
	return host.get_node_or_null(^"FSRQuality") is Pipeline


## Returns the resulting state. Leave the host's scaling and AA settings
## intact so an earlier 75% setting resumes when the user disables FSR.
static func set_enabled(host: Viewport, enabled: bool) -> bool:
	var current := host.get_node_or_null(^"FSRQuality") as Pipeline
	if not enabled:
		if current:
			current.free()
		return false
	if current:
		return true
	if not is_supported() or host.disable_3d or host.use_hdr_2d:
		return false
	var camera := host.get_camera_3d()
	if not camera:
		return false
	var pipeline := Pipeline.new()
	pipeline.name = "FSRQuality"
	pipeline.layer = -1
	host.add_child(pipeline, false, Node.INTERNAL_MODE_BACK)
	pipeline.start(host, camera)
	return true


class Pipeline extends CanvasLayer:
	var host: Viewport
	var scene: SubViewport
	var scaled: SubViewport
	var reconstruction: TextureRect
	var output: TextureRect


	func start(target: Viewport, camera: Camera3D) -> void:
		host = target
		# Nest in reverse pass order. Godot draws children before parents,
		# including the first frame after a toggle, camera move or resize.
		scaled = _target(self, "EASU")
		scaled.disable_3d = true
		scene = _target(scaled, "Scene")
		scene.msaa_3d = host.msaa_3d
		scene.screen_space_aa = host.screen_space_aa
		scene.positional_shadow_atlas_size = host.positional_shadow_atlas_size
		# SubViewports inherit the world. Share the actual camera RID too,
		# preserving its projection, environment and Inspect layer mask.
		RenderingServer.viewport_attach_camera(scene.get_viewport_rid(), camera.get_camera_rid())
		reconstruction = _pass(scaled, scene, EASU)
		output = _pass(self, scaled, RCAS)
		_resize()
		host.size_changed.connect(_resize)
		camera.tree_exiting.connect(_camera_removed)
		host.disable_3d = true


	func _target(parent: Node, label: String) -> SubViewport:
		var view := SubViewport.new()
		view.name = label
		view.gui_disable_input = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		parent.add_child(view)
		return view


	func _pass(parent: Node, source: SubViewport, shader: Shader) -> TextureRect:
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		rect.texture = source.get_texture()
		var material := ShaderMaterial.new()
		material.shader = shader
		rect.material = material
		parent.add_child(rect)
		return rect


	func _resize() -> void:
		# Canvas dimensions are logical under canvas_items stretch. Only the
		# final rectangle uses them. Both shaders operate in physical pixels.
		var native := (host as Window).size if host is Window else (host as SubViewport).size
		native = native.maxi(2)
		scene.size = Vector2i((Vector2(native) / 1.5).round()).maxi(2)
		scaled.size = native
		reconstruction.size = Vector2(native)
		output.size = host.get_visible_rect().size


	func _camera_removed() -> void:
		# A scene change may remove the camera before the window is freed.
		if is_inside_tree():
			hide()
			host.disable_3d = false
			queue_free()


	func _exit_tree() -> void:
		if is_instance_valid(host):
			host.disable_3d = false
