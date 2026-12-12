## Off-screen render of the engine from a few angles (development check, not a unit test).
## xvfb-run godot --rendering-method gl_compatibility --path . --script res://tests/render_preview.gd -- <out_dir> [crank] [mode]
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "/tmp"
	var crank := float(args[1]) if args.size() > 1 else 30.0
	var mode := args[2] if args.size() > 2 else "normal"
	root.size = Vector2i(1280, 720)
	root.add_child(StudioEnv.new())
	var model := EngineModel.new()
	root.add_child(model)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	await process_frame
	var st := EngineState.new()
	st.crank_deg = crank
	st.turbo_rpm = 60000
	st.combustion = PackedFloat32Array([0.9, 0, 0, 0])
	st.wastegate_open = 0.6
	st.throttle_plate_deg = 45
	model.apply_state(st)
	if mode == "xray":
		model.set_xray(true)
	elif mode == "cut":
		model.set_cutaway(true)
	elif mode == "covers":
		model.set_group_visible(&"covers", true)
	elif mode == "exploded":
		model.set_exploded(1.0)
	var views := {"front": Vector3(0.6, 1.0, -1.8), "rear": Vector3(0.9, 0.75, 1.8), "belt": Vector3(1.9, 0.8, -0.65), "top": Vector3(0.05, 2.2, 0.3)}
	for v in views:
		cam.position = views[v]
		cam.look_at(Vector3(0, 0.12, 0), Vector3.UP)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [out_dir, mode, v])
	print("rendered ", views.size(), " views")
	quit(0)
