extends SceneTree


# Verify the normal EngineModel, without calling any inspector.
const PARTS := ["Block","Head","CrankForging","CrankJournals","Bedplate",
	"ExhaustManifold","ThermostatHousing","ThermostatNeck"]

func _initialize():
	call_deferred("run")

func run():
	var model := EngineModel.new()
	root.add_child(model)
	await process_frame
	var state := EngineState.new()
	model.apply_state(state)
	var fitted := {}
	for key in PARTS:
		var node := model.find_child(key,true,false) as MeshInstance3D
		assert(node and node.is_visible_in_tree() and node.mesh)
		assert(not node.mesh.resource_path.begins_with("res://assets/scans/"),key)
		assert(node.mesh.get_faces().size()>0,key)
		fitted[node] = node.global_transform
	if not check_deck(model) or not check_journals(model):
		quit(1)
		return
	var shaft := model.find_child("CrankForging",true,false) as MeshInstance3D
	var journals := model.find_child("CrankJournals",true,false) as MeshInstance3D
	assert(shaft.get_parent() == model._crank and journals.get_parent()==model._crank)
	for step in [0,.25,.5,.75,1,0]:
		model.set_exploded(step)
		for angle in range(0,721,15):
			state.crank_deg = angle
			model.apply_state(state)
			assert(model._crank.basis.is_equal_approx(Basis(Vector3.RIGHT,deg_to_rad(float(angle))*EngineSpecs.TURN)))
			assert(shaft.transform.is_equal_approx(Transform3D.IDENTITY) and journals.transform.is_equal_approx(shaft.transform))
		if step==1:
			for key in ["Bedplate","Head","ThermostatHousing","ThermostatNeck","CrankForging","ExhaustManifold"]:
				var node := model.find_child(key,true,false) as MeshInstance3D
				assert(node.global_position.distance_to(fitted[node].origin)>.01,key)
	for node in fitted:
		assert(node.global_transform.is_equal_approx(fitted[node]),node.name)
	print("ALL TESTS PASSED")
	quit()


func _surface_tree(mesh: Mesh, scale: float) -> TriangleMesh:
	# get_faces() snaps metre coordinates. Read the actual render arrays
	# before scaling the probe geometry to hundredths of a millimetre.
	var tree := TriangleMesh.new()
	var faces := PackedVector3Array()
	for surface in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		if data[Mesh.ARRAY_INDEX] == null:
			faces.append_array(points)
		else:
			for index in data[Mesh.ARRAY_INDEX]:
				faces.append(points[index])
	tree.create_from_faces(Transform3D(Basis().scaled(Vector3.ONE*1000*scale),Vector3.ZERO)*faces)
	return tree


# Direct probes on the installed meshes, in factory-frame mm.
func check_deck(model: EngineModel) -> bool:
	var block := model.find_child("Block",true,false) as MeshInstance3D
	var deck := block.mesh.get_aabb().end.y*1000
	assert(absf(deck-EngineSpecs.DECK_HEIGHT)<.002)
	const SCALE := 100.0
	var tree := _surface_tree(block.mesh,SCALE)
	for c in 4:
		var x := RotatingParts.cyl_x(c)
		for i in 32:
			var radial := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/32)
			var p := Vector3(x,deck,0)+radial*44.6
			var hit := tree.intersect_segment((p+Vector3.UP)*SCALE,(p-Vector3.UP)*SCALE)
			assert(hit and absf(hit.position.y/SCALE-deck)<.002,str(p))
			var bore := Vector3(x,deck,0)+radial*43.4
			assert(not tree.intersect_segment((bore+Vector3.UP)*SCALE,(bore-Vector3.UP*8)*SCALE))
	print("PASS deck and bore rims")
	return true


func check_journals(model: EngineModel) -> bool:
	var node := model.find_child("CrankJournals",true,false) as MeshInstance3D
	var tree := _surface_tree(node.mesh,1.)
	for i in range(-4,5):
		var pin := absi(i)%2==1
		var y := (50.5 if absi(i)==3 else -50.5) if pin else 0.
		var centre := Vector3(i*EngineSpecs.BORE_SPACING*.5,y,0)
		var bored := 0
		for j in 16:
			var axis := Vector3.UP.rotated(Vector3.RIGHT,j*TAU/16)
			var hit := tree.intersect_segment(centre,centre+axis*35)
			# One probe may go through the oil hole of the pin.
			if not hit and pin: bored += 1
			else: assert(hit and absf(centre.distance_to(hit.position)-(25 if pin else 30))<.002,str(centre))
		assert(bored<2,str(centre))
	print("PASS five 60 mm mains, four 50 mm pins and 101 mm stroke")
	return true
