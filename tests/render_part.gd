## Off-screen render of selected parts on their own, framed on their bounds, for side-by-side
## comparison with reference photos (development check).
## xvfb-run godot --rendering-method gl_compatibility --path . --script res://tests/render_part.gd -- <out.png> <Name1,Name2,...> [view x,y,z] [crank]
## Names match node names in EngineModel (e.g. ExhaustManifold, CHRA, IntakeManifold). A name ending
## in * matches every node that starts with it. Output is a 2x2 sheet of four views when no view given.
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/part.png"
	var names := (args[1] if args.size() > 1 else "ExhaustManifold").split(",")
	var view_arg := args[2] if args.size() > 2 else ""
	var crank := float(args[3]) if args.size() > 3 else 30.0
	root.size = Vector2i(800, 600)
	DisplayServer.window_set_size(Vector2i(800, 600))
	root.add_child(StudioEnv.new())
	var model := EngineModel.new()
	root.add_child(model)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	await process_frame
	var st := EngineState.new()
	st.crank_deg = crank
	model.apply_state(st)
	for g in model.GROUPS:
		model.set_group_visible(g, true)
	var keep: Array[Node3D] = []
	_collect(model, names, keep)
	var box := AABB()
	var first := true
	for n in keep:
		for mi in _meshes(n):
			var b: AABB = mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
	_hide_others(model, keep)
	var views: Array = []
	if view_arg != "":
		var v := view_arg.split_floats(",")
		views.append(Vector3(v[0], v[1], v[2]))
	else:
		views = [Vector3(0.2, 0.35, 1.0), Vector3(1.0, 0.3, 0.25), Vector3(0.05, 1.0, 0.15), Vector3(-0.6, 0.4, -1.0)]
	var imgs: Array[Image] = []
	var c := box.get_center()
	var r := box.size.length() * 0.5
	for v in views:
		var d: Vector3 = Vector3(v).normalized()
		cam.position = c + d * (r / tan(deg_to_rad(cam.fov * 0.5)) * 0.85)
		cam.look_at(c, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(800, 600, Image.INTERPOLATE_BILINEAR)
		imgs.append(im)
	var sheet: Image
	if imgs.size() == 1:
		sheet = imgs[0]
	else:
		sheet = Image.create(1600, 1200, false, imgs[0].get_format())
		for i in imgs.size():
			sheet.blit_rect(imgs[i], Rect2i(0, 0, 800, 600), Vector2i((i % 2) * 800, (i / 2) * 600))
	sheet.save_png(out)
	print("parts=", keep.size(), " box=", box)
	quit(0)


func _match(n: String, names: PackedStringArray) -> bool:
	for want in names:
		if want.ends_with("*"):
			if n.begins_with(want.trim_suffix("*")):
				return true
		elif n == want:
			return true
	return false


func _collect(n: Node, names: PackedStringArray, out: Array[Node3D]) -> void:
	for ch in n.get_children():
		if ch is Node3D and _match(String(ch.name), names):
			out.append(ch)
		else:
			_collect(ch, names, out)


func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for ch in n.get_children():
		out.append_array(_meshes(ch))
	return out


func _hide_others(n: Node, keep: Array[Node3D]) -> void:
	for ch in n.get_children():
		if ch in keep:
			continue
		var holds := false
		for k in keep:
			if ch.is_ancestor_of(k):
				holds = true
				break
		if holds:
			_hide_others(ch, keep)
		elif ch is Node3D:
			ch.visible = false
