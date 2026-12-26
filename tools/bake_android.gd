## Run after import, before --export-debug/--export-release, in a clean staging
## copy. Never reuse generated files across builds. No Android runtime writes.
extends SceneTree

const Compiled = preload("res://scripts/parts/compiled_geometry.gd")

func _initialize() -> void:
	if DirAccess.dir_exists_absolute(Compiled.DIR):
		push_error("Bake requires a clean staging project")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(Compiled.DIR) != OK:
		push_error("Cannot create geometry directory")
		quit(1)
		return
	Compiled.baking = true
	var reference := _snapshot()
	Compiled.baking = false
	Compiled.enabled = true
	var compiled := _snapshot()
	var ok := not Compiled.failed and Compiled.hits > 0 and Compiled.hits == Compiled.written
	for path in reference:
		if reference[path] != compiled.get(path):
			push_error("Compiled geometry mismatch at " + path)
			ok = false
	if compiled.size() != reference.size(): ok = false
	print("Compared %d meshes, %d of %d groups loaded, match=%s" % [
		reference.size(), Compiled.hits, Compiled.written, ok])
	quit(0 if ok else 1)

func _snapshot() -> Dictionary:
	var model := EngineModel.new()
	var start := Time.get_ticks_msec()
	for step in model.geometry_steps():
		var t := Time.get_ticks_msec()
		step.call()
		print(step.get_method(), " ", Time.get_ticks_msec()-t, " ms")
	print("Assembly ", Time.get_ticks_msec()-start, " ms")
	var result := {}
	for part in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = part.mesh
		if not mesh is ArrayMesh: continue
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
		# A translated parent, a missing circuit tag or an unregistered
		# material could leave identical faces but break in-app inspection.
		var tags:={}
		var keys:=part.get_meta_list()
		keys.sort()
		for tag in keys:
			if tag==&"opaque_mat": continue
			tags[tag]=part.get_meta(tag)
		var finish:=[]
		if part.material_override is ShaderMaterial:
			for param in Compiled.FINISH:
				finish.append(part.material_override.get_shader_parameter(param))
		var owner3d:Node3D=part.get_parent_node_3d()
		var poses:=[]
		while owner3d and owner3d!=model:
			poses.append([owner3d.transform,owner3d.visible,owner3d.get_meta("explode",false)])
			owner3d=owner3d.get_parent_node_3d()
		digest.update(var_to_bytes([part.transform,part.visible,tags,poses,part.layers,part.lod_bias,
				part.cast_shadow,part.custom_aabb,finish,part.has_meta("opaque_mat")]))
		# Matching the rest mesh is insufficient. Springs, hoses, clips
		# and wiring rely on the named deformation targets in the APK.
		var array:=mesh as ArrayMesh
		var shapes:=array.get_blend_shape_count()
		digest.update(var_to_bytes([shapes,array.blend_shape_mode,array.custom_aabb]))
		for i in shapes:
			digest.update(var_to_bytes(String(array.get_blend_shape_name(i))))
		for surface in mesh.get_surface_count():
			digest.update(var_to_bytes(mesh.surface_get_arrays(surface)))
			if shapes:
				digest.update(var_to_bytes(array.surface_get_blend_shape_arrays(surface)))
		# Anonymous nodes use a process-wide counter. Compare stable child order.
		var name_path := PackedStringArray()
		var node: Node = part
		while node != model:
			name_path.append(str(node.get_index()) if node.name.begins_with("@") else String(node.name))
			node = node.get_parent()
		result["/".join(name_path)] = digest.finish()
	model.free()
	return result
