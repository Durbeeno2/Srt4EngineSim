extends SceneTree
func _initialize():
	DisplayServer.window_set_size(Vector2i(1600, 900)); root.size = Vector2i(1600, 900)
	var m: Node = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 30: await process_frame
	m.get_node("EngineSim").throttle = 0.6
	for i in 90: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://export/main.png"); quit()
