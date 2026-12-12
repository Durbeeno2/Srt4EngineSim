## Generate the engine boot image without loading any 3D assets.
extends SceneTree

func _initialize():
	root.size = Vector2i(1920,1080)
	DisplayServer.window_set_size(root.size)
	var background := ColorRect.new()
	background.color = Color("#08111e")
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art = load("res://scripts/ui/ignition_face.gd").new()
	art.loading = true
	root.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 4: await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	quit(img.save_png("res://assets/boot.png"))

