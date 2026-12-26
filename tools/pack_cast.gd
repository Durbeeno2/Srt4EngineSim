extends SceneTree

func _initialize():
	var args := OS.get_cmdline_user_args()
	var item := args[0] if not args.is_empty() else "cast"
	assert(item in ["cast", "waterbox", "filler", "jackets", "throttle", "skirt", "beam", "compressor", "cartridge"])
	var target := "turbofold" if item == "cast" else item
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var inputs := ["intake_wall", "exhaust_wall"] if item == "jackets" else [item]
	for part in inputs:
		var f := FileAccess.open("export/"+part+".raw",FileAccess.READ)
		var count := f.get_32()
		var length := f.get_32()
		var vertices := f.get_buffer(count*12).to_vector3_array()
		var indices := f.get_buffer(length*4).to_int32_array()
		var cavity := f.get_buffer(count*4).to_float32_array()
		var pose := Transform3D.IDENTITY
		if item == "throttle":
			pose = Transform3D(InductionParts._basis_along(InductionParts.TB_DIR),InductionParts.TB_FACE*MeshKit.MM)
		if item == "cartridge":
			pose = Transform3D(Basis.IDENTITY,TurboParts.CENTER*MeshKit.MM)
		for v in indices:
			var shade := lerpf(1.0, 0.22, cavity[v])
			var p := vertices[v]
			if item == "jackets":
				# PL 21-65 Fig. 20. Reserve the backing-plate seat on the
				# transmission end before normals and LODs are generated.
				var face := BlockHead.BLOCK_LEN*.5
				var band := 5.0
				var blend := clampf((p.x*1000-face+band)/band,0,1)
				p.x -= BlockHead.REAR_PLATE_SEAT*blend*MeshKit.MM
			if part=="skirt":
				p *= 1000
				p.y = clampf(p.y,-25.43,26.1)
				var r := Vector2(p.x,p.z).length()
				if r>43.52:
					var panel_r := 43.7225 - 0.00016*(p.y+13)*(p.y+13)
					p.x *= panel_r/r
					p.z *= panel_r/r
					if absf(p.x)<23.65 and p.y<12.35: shade *= 0.145
				if absf(p.z)>43.71 and absf(p.x)<0.55: p.z = signf(p.z)*43.7225
				if absf(p.x)>11.2 and absf(p.x)<32.7:
					var bore := Vector2(p.y,p.z+1).length()
					if bore < 11.15:
						p.y *= 11.01/bore
						p.z = (p.z+1)*11.01/bore-1
				p *= MeshKit.MM
			if part=="beam":
				p *= 1000
				var axis_y := 151.0 if p.y>100 else 0.0
				var distance := Vector2(p.y-axis_y,p.z).length()
				var bore := 11.0055 if p.y>100 else 26.5
				if distance < bore+0.12:
					p.z *= bore/distance
					p.y = axis_y+(p.y-axis_y)*bore/distance
				p *= MeshKit.MM
			st.set_color(Color(shade,shade,shade))
			if part == "throttle":
				var r := Vector2(p.x,p.y).length()
				if absf(r-0.026) < 0.0002:
					p.x *= 0.026/r
					p.y *= 0.026/r
			st.add_vertex(pose*p)
	st.generate_normals()
	st.index()
	# Generate distance levels offline. Keep close inspection and all mesh
	# intersection tests on the full-resolution surface.
	var source := ImporterMesh.new()
	source.add_surface(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays())
	source.generate_lods(25,60,[])
	var mesh := source.get_mesh()
	print("Distance levels: ",source.get_surface_lod_count(0))
	print(mesh.get_aabb(), " vertices ",mesh.surface_get_array_len(0))
	quit(ResourceSaver.save(mesh,"res://assets/"+target+".res",ResourceSaver.FLAG_COMPRESS))
