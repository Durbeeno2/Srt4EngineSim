## Run with --fixed-fps 60. Optional -- capture saves desktop previews.
extends SceneTree
var errors := 0


func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors += 1


func _initialize():
	var capture := "capture" in OS.get_cmdline_user_args()
	var touch := "touch" in OS.get_cmdline_user_args()
	if touch:
		root.size = Vector2i(1550,690)
		DisplayServer.window_set_size(root.size)
	elif capture:
		root.size = Vector2i(1600,800)
		DisplayServer.window_set_size(root.size)
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var launcher = load(path).instantiate()
	root.add_child(launcher)
	var deadline := Time.get_ticks_msec()+90000
	var frames := 0
	var low := 1.0
	var high := 0.0
	while not launcher.has_node("Main"):
		if Time.get_ticks_msec()>deadline:
			check(false,"startup timed out")
			quit(1)
			return
		await process_frame
		if launcher.has_node("Main"): break
		frames+=1
		low = minf(low,launcher._rpm((launcher.last_draw-launcher.started)*.001)/8000.0)
		high = maxf(high,launcher._rpm((launcher.last_draw-launcher.started)*.001)/8000.0)
		if capture and frames==10:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("export/loading.png")
		if DisplayServer.get_name()=="headless": OS.delay_msec(2)
	check(frames>=2 and high>low,"loading dial animated with %d draws during %d ms" % [launcher.dial_frames,Time.get_ticks_msec()-launcher.started])
	var app = launcher.get_node("Main")
	for i in 5: await process_frame
	var gate = app.get_node("Ignition")
	var cam = app.get_node("Camera3D")
	var sim = app.get_node("EngineSim")
	var audio = app.get_node("EngineAudio")
	var ui = app.get_node("UI")
	check(not ui.visible and not audio.playing and not sim.is_processing() and is_zero_approx(sim.state.crank_deg),"silent idle menu")
	check(not cam.is_processing_unhandled_input() and not ui.is_processing_input(),"controls held")
	var button = gate.get_node("StartEngine")
	var mid := root.get_visible_rect().get_center()
	check(button.get_global_rect().get_center().distance_to(mid)<1,"centred start")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("export/ignition.png")
	for pos in [Vector2(30,30),mid]:
		for down in [true,false]:
			if touch:
				var tap := InputEventScreenTouch.new()
				tap.position = Vector2(root.size)*0.5 if pos==mid else pos
				tap.pressed = down
				Input.parse_input_event(tap)
				await process_frame
				await process_frame
				continue
			var event := InputEventMouseButton.new()
			event.position = pos
			event.pressed = down
			event.button_index = MOUSE_BUTTON_LEFT
			root.push_input(event,true)
			await process_frame
		if pos!=mid: check(not gate.opening,"outside tap ignored")
	check(gate.opening and button.disabled,"single activation")
	for i in 60:
		await process_frame
		if i==20 and capture:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("export/transition.png")
	check(not app.has_node("Ignition") and cam.is_processing_unhandled_input() and ui.is_processing_input(),"blur removed and input enabled")
	check(ui.visible and is_equal_approx(ui.get_node("HudRoot").modulate.a,1.0),"HUD revealed")
	check(sim.state.crank_deg>0.0 and audio.is_processing() and is_equal_approx(audio.volume_db,-6.0),"simulation and audio running")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("export/ignited.png")
	# Stop the generator and let the audio thread drain before freeing the scene.
	audio.set_process(false)
	audio.stop()
	await process_frame
	OS.delay_msec(250)
	await process_frame
	launcher.queue_free()
	await process_frame
	OS.delay_msec(125)
	await process_frame
	quit(1 if errors else 0)
