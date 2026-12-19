extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	var hud = game.hud
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	for i in 65: await process_frame
	for page in ["Run","Parts","Inspect","Tools","Inspect"]:
		hud._tabs[page].pressed.emit()
		if page=="Parts":
			for title in ["Vehicle","Engine"]:
				hud.find_child("Parts"+title,true,false).pressed.emit()
				await process_frame
				assert(hud._group_buttons[&"block"].is_visible_in_tree() == (title=="Engine"))
				assert(hud._group_buttons[&"axles"].is_visible_in_tree() == (title=="Vehicle"))
		if page=="Inspect" and hud._detail_grids["Engine"].visible:
			hud._back_button.pressed.emit()
		for i in 3: await process_frame
		var panel:Rect2 = hud._right_panel.get_global_rect()
		print(page,panel," scroll height ",hud._controls_scroll.size.y," full ",hud._controls_scroll.get_v_scroll_bar().max_value)
		assert(hud._pages[page].is_visible_in_tree())
		assert(hud._view_controls.is_visible_in_tree() == (page in ["Parts","Inspect"]))
		assert(panel.end.x <= hud._root.size.x)
		for b in hud._right_panel.find_children("*","Button",true,false):
			if b.is_visible_in_tree() and not panel.encloses(Rect2(b.global_position.x,panel.position.y,b.size.x,1)):
				push_error("Control overflows panel: "+b.name)
				quit(1)
				return
		if "capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.get_region(Rect2i(im.get_width()-380,60,380,810)).save_png("export/scanqa/Nav"+page+".png")
		if page=="Inspect":
			hud._systems.get_child(0).pressed.emit()
			await process_frame
			assert(hud._detail_grids["Engine"].is_visible_in_tree())
	for i in hud._systems.get_child_count():
		hud._systems.get_child(i).pressed.emit()
		await process_frame
		assert(hud._back_button.visible)
		for b in hud._detail_grids[hud._systems.get_child(i).text].get_children():
			assert(b.is_visible_in_tree())
		hud._back_button.pressed.emit()
		await process_frame
		assert(hud._systems.visible)
	hud._camera_buttons["PistonSet"].pressed.emit()
	assert(game.get_node("Camera3D").inspection=="PistonSet")
	hud.find_child("ResetView",true,false).pressed.emit()
	assert(game.get_node("Camera3D").inspection=="")
	game.audio.set_process(false)
	game.audio.stop()
	await process_frame
	OS.delay_msec(250)
	game.queue_free()
	await process_frame
	print("ALL TESTS PASSED")
	quit()
