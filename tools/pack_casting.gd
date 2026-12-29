extends SceneTree
## Packs one measured casting with its distance levels.
## Godot --headless --script res://tools/pack_casting.gd -- block

func _initialize() -> void:
	for item in OS.get_cmdline_user_args():
		var f:=FileAccess.open("export/%s.raw"%item,FileAccess.READ)
		var count:=f.get_32()
		var length:=f.get_32()
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(count*12).to_vector3_array()
		var shade:=f.get_buffer(count*4).to_float32_array()
		var tint:=PackedColorArray()
		tint.resize(count)
		for i in count: tint[i]=Color(shade[i],shade[i],shade[i])
		arrays[Mesh.ARRAY_COLOR]=tint
		arrays[Mesh.ARRAY_INDEX]=f.get_buffer(length*4).to_int32_array()
		var source:=ImporterMesh.new()
		source.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
		source.generate_lods(25,60,[])
		var mesh:=source.get_mesh()
		print(item,": ",count," vertices, ",length/3," triangles, ",source.get_surface_lod_count(0)," distance levels, ",mesh.get_aabb())
		var err:=ResourceSaver.save(mesh,"res://assets/%s.res"%item,ResourceSaver.FLAG_COMPRESS)
		if err!=OK: quit(err); return
	quit()
