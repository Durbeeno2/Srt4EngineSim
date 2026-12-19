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
			assert(model._crank.basis.is_equal_approx(Basis(Vector3.RIGHT,deg_to_rad(float(angle)))))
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
	var head := model.find_child("Head",true,false) as MeshInstance3D
	var deck := block.mesh.get_aabb().end.y*1000
	assert(absf(deck-EngineSpecs.DECK_HEIGHT)<.002)
	var land := model.find_child("HeadDeck",true,false) as MeshInstance3D
	assert(absf(land.mesh.get_aabb().position.y*1000-deck-BlockHead.GASKET_THICKNESS)<.002)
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
	for seat in BlockHead.CORE_SEATS:
		var axis := Vector3.BACK*signf(seat.z)
		for i in 24:
			var p: Vector3 = seat + Vector3.UP.rotated(axis,TAU*i/24)*18
			var hit := tree.intersect_segment((p+axis*2)*SCALE,(p-axis)*SCALE)
			assert(hit and absf(hit.position.z/SCALE-seat.z)<.01,str(p))
	print("PASS deck, bore rims and pressed cup seats")
	# At full travel the jets must clear the pistons inside the skirt.
	# From outside, each screw and nozzle should still be behind iron.
	model.set_exploded(1.0)
	for c in 4:
		var jet := model.find_child("PistonOilJet%d" % (c+1),true,false) as MeshInstance3D
		for point in jet.mesh.get_faces():
			var p := (jet.transform*point)*1000
			var outside := Vector3(p.x,p.y,-150)
			assert(tree.intersect_segment(outside*SCALE,p*SCALE),"exposed jet at "+str(p))
	model.set_exploded(0.0)
	print("PASS block wall over all four withdrawn oil jets")

	# Test the actual APK mesh at the two end webs and cover screw seats.
	var wall := _surface_tree(head.mesh,1.0)
	for side in [-1,1]:
		for y in range(241,288,2):
			for z in range(-44,45,2):
				var p := Vector3(227*side,y,z)
				assert(wall.intersect_segment(p,p-Vector3(25*side,0,0)),str(p))
	for seat in BlockHead.COVER_OUTER:
		var p := Vector3(seat.x,380,seat.y)
		var bottom := wall.intersect_segment(p,p-Vector3.UP*30)
		var rim := wall.intersect_segment(p+Vector3.RIGHT*6,p+Vector3.RIGHT*6-Vector3.UP*30)
		assert(bottom and rim and absf(rim.position.y-BlockHead.HEAD_TOP)<.01 and rim.position.y-bottom.position.y>17,str(p))
	print("PASS head end walls and cover bolt recesses")
	var seats := model.find_child("ValveSeats",true,false) as MeshInstance3D
	if not check_port_walls(wall,_surface_tree(seats.mesh,1.0)): return false
	return true

# Rays have to meet a wall or cross a designed valve opening. An open
# seat is correct with valves withdrawn, an opening to the cam box isn't.
func check_port_walls(wall: TriangleMesh, seats: TriangleMesh) -> bool:
	var rays := 0
	var missed := 0
	for intake in [true,false]:
		var axis := Valvetrain.valve_dir(intake)
		var side := -1 if intake else 1
		var height := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
		var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
		for c in 4:
			var centre := Vector3(RotatingParts.cyl_x(c),height,z)
			for dx in range(-16,17,4):
				for dy in range(-8,9,4):
					var p := centre + Vector3(dx,dy,0)
					for a in range(-2,3):
						for b in range(-4,3):
							var d := Vector3(.17*a,.18*b,-side)
							rays+=1
							if wall.intersect_segment(p,p+d*115) or seats.intersect_segment(p,p+d*115): continue
							var open := false
							for k in 2:
								var seat := Valvetrain.seat(c,intake,k)+4*axis
								var cut = Plane(axis,seat).intersects_segment(p,p+d*115)
								if cut!=null and seat.distance_to(cut)<BlockHead._seat_throat_radius(intake)+.05:
									open=true
							if not open:
								if missed<4: print("Unexpected port path ",p," ",d)
								missed+=1
	print("Port wall probes ",rays,", unintended exits ",missed)
	return missed==0


func check_journals(model: EngineModel) -> bool:
	var node := model.find_child("CrankJournals",true,false) as MeshInstance3D
	var tree := _surface_tree(node.mesh,1.)
	for i in range(-4,5):
		var pin := absi(i)%2==1
		var y := (50.5 if absi(i)==3 else -50.5) if pin else 0.
		var centre := Vector3(i*EngineSpecs.BORE_SPACING*.5,y,0)
		for j in 16:
			var axis := Vector3.UP.rotated(Vector3.RIGHT,j*TAU/16)
			var hit := tree.intersect_segment(centre,centre+axis*35)
			assert(hit and absf(centre.distance_to(hit.position)-(25 if pin else 30))<.002,str(centre))
	print("PASS five 60 mm mains, four 50 mm pins and 101 mm stroke")
	return true
