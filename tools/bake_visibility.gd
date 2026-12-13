## Run from the project root with --headless --script res://tools/bake_visibility.gd.
## After bake_visibility.ps1, use a graphical renderer with -- pack.
## Headless mode cannot read the volume back for serialization.
extends SceneTree

func _initialize():
	if "pack" in OS.get_cmdline_user_args():
		var file := FileAccess.open("export/visibility.raw", FileAccess.READ)
		var layers: Array[Image] = []
		for i in 256:
			layers.append(Image.create_from_data(192,192,false,Image.FORMAT_R8,file.get_buffer(192*192)))
		var grid := ImageTexture3D.new()
		var err := grid.create(Image.FORMAT_R8,192,192,256,false,layers)
		if err == OK and grid.get_data().size() != 256:
			push_error("Visibility pack requires GPU texture readback. Run without --headless.")
			err = ERR_UNAVAILABLE
		if err == OK:
			err = ResourceSaver.save(grid, "res://assets/visibility.res", ResourceSaver.FLAG_COMPRESS)
		quit(err)
		return
	var engine := EngineModel.new()
	root.add_child(engine)
	await process_frame
	var file := FileAccess.open("export/casters.bin", FileAccess.WRITE)
	for mi in engine.find_children("*","MeshInstance3D",true,false):
		# Only fixed, installed geometry. Never cast a frozen piston, belt or valve.
		if not mi.is_visible_in_tree() or not mi.has_meta("opaque_mat"): continue
		if not mi.get_meta("opaque_mat").get_shader_parameter("cuttable"): continue
		if not mi.mesh is ArrayMesh: continue
		var faces: PackedVector3Array = mi.global_transform * mi.mesh.get_faces()
		file.store_buffer(faces.to_byte_array())
	file.close()
	engine.queue_free()
	quit()

