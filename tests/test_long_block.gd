## Measure the generated triangles in build-frame mm before mirroring.
## PL/SRT-4 9-104–107, 9-120, 9-130/131, 9-139–141 and 9-165.
extends SceneTree

const Balance = preload("res://scripts/parts/balance.gd")
const Sensors = preload("res://scripts/parts/position_sensors.gd")
var errors := 0
var checked := 0


func _check(ok: bool, reason: String) -> void:
	checked += 1
	if not ok:
		print("FAIL ",reason)
		errors += 1


func _tree(mesh: Mesh) -> TriangleMesh:
	var tree := TriangleMesh.new()
	var faces := PackedVector3Array()
	for surface in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		if data[Mesh.ARRAY_INDEX]==null:
			faces.append_array(points)
		else:
			for index in data[Mesh.ARRAY_INDEX]:
				faces.append(points[index])
	for i in faces.size(): faces[i] *= 1000
	tree.create_from_faces(faces)
	return tree


func _hit(tree: TriangleMesh, start: Vector3, stop: Vector3, expected: Vector3) -> void:
	var hit := tree.intersect_segment(start,stop)
	_check(not hit.is_empty() and hit.position.distance_to(expected)<.08,
		"Expected %s, measured %s"%[expected,hit.get("position","no hit")])


func _check_rings() -> void:
	var body := RotatingParts.piston()
	var data := body.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var bright := true
	for i in points.size():
		if points[i].y>.03 and colours[i].r<.99: bright=false
	_check(bright,"Crown retains aluminium colour above the coated thrust faces")
	var piston := _tree(body)
	var rings := _tree(RotatingParts.rings())
	# Fig. 86. Radial probes through each break and both neighbouring ends.
	for p in [Vector3(45,29.38,.30),Vector3(225,23.99,.30),
			Vector3(315,18.97,.40),Vector3(135,16.61,.40)]:
		var origin: Vector3 = Vector3.UP*p.y
		var ray := Vector3(cos(deg_to_rad(p.x)),0,sin(deg_to_rad(p.x)))
		for side in [-1,1]:
			var tangent: Vector3 = ray.cross(Vector3.UP)*side
			var tip := origin+ray*43.55
			_hit(rings,tip,tip+tangent,tip+tangent*p.z*.5)
		_check(not rings.intersect_segment(origin+ray*44,origin+ray*41),"Fig. 86 break "+str(p))
	for p in [Vector2(29.38,39.66),Vector2(23.99,39.25),Vector2(17.79,40.57)]:
		_hit(piston,Vector3(45,p.x,0),Vector3(38,p.x,0),Vector3(p.y,p.x,0))


func _check_journals() -> void:
	var journals := _tree(RotatingParts.crank_journals())
	var upper := _tree(RotatingParts.main_shells(true))
	var lower := _tree(RotatingParts.main_shells(false))
	var housing := _tree(BlockHead._main_bearings(true))
	var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(-55))
	var feed := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(32))
	for i in range(-2,3):
		var centre := Vector3.RIGHT*i*96
		_check(journals.intersect_segment(centre-axis*34,centre+axis*34).is_empty()==(i!=0),
			"Main cross-drilling "+str(i+3))
		_check(not upper.intersect_segment(centre,centre+feed*33),"Upper bearing hole")
		_check(not housing.intersect_segment(centre,centre+feed*39),"Block feed")
		_check(lower.intersect_segment(centre,centre-feed*33).is_empty()==(i!=0),"No. 3 lower plain")
		_hit(upper,centre,centre+Vector3.UP*32,centre+Vector3.UP*30.50)
		_hit(lower,centre,centre-Vector3.UP*32,centre-Vector3.UP*(30.02 if i==0 else 30.50))
		for offset in [-4,4]:
			var p: Vector3 = centre+Vector3.RIGHT*offset
			_hit(upper,p,p+Vector3.UP*32,p+Vector3.UP*30.02)
			_hit(lower,p,p-Vector3.UP*32,p-Vector3.UP*30.02)
	for sign_x in [-1,1]:
		for sign_y in [-1,1]:
			var origin := Vector3(13.95*sign_x,34*sign_y,0)
			var step: Vector3 = Vector3.RIGHT*sign_x
			_hit(journals,origin,origin+step,origin+step*.05)
			_hit(upper if sign_y>0 else lower,origin,origin-step,origin-step*.05)
	for i in 4:
		var up := 1 if i==0 or i==3 else -1
		var centre := Vector3((i-1.5)*96,up*50.5,0)
		var hole := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(-52 if up>0 else 124))
		_check(not journals.intersect_segment(centre,centre+hole*27),"Pin oil hole")
		_hit(journals,centre,centre-hole*27,centre-hole*25)
		for side in [-1,1]:
			var p := centre+Vector3.BACK*28
			_hit(journals,p,p+Vector3.RIGHT*side*12,p+Vector3.RIGHT*side*11.13)


func _check_springs(model: EngineModel) -> void:
	var state := EngineState.new()
	var seats := _tree(BlockHead.valve_seats())
	for intake in [true,false]:
		var poppet := _tree(Valvetrain.valve(intake))
		var v := Valvetrain.valve_dir(intake)
		var s := Valvetrain.seat(0,intake,0)
		for dr in [.1,.4,.6]:
			var r: float = (17.25 if intake else 13.595)-dr
			var station := Vector3.RIGHT*r
			var left := poppet.intersect_segment(station+Vector3.UP*3,station)
			var right := seats.intersect_segment(s+station,s+station+v*3)
			_check(not left.is_empty() and not right.is_empty()
				and absf((right.position-s).dot(v)-left.position.y)<.003,"Closed poppet contacts seat")
	var base: PackedVector3Array = Valvetrain._spring_pose(38.)[Mesh.ARRAY_VERTEX]
	var open: PackedVector3Array = Valvetrain._spring_pose(29.75)[Mesh.ARRAY_VERTEX]
	for t in [0.,.5,.8,1.]:
		var bottom := INF
		var top := -INF
		var diameter_ok := true
		for i in base.size():
			var v := base[i].lerp(open[i],t)*1000
			top=maxf(top,v.y)
			bottom=minf(bottom,v.y)
			if v.y>5 and v.y<24:
				var j := i+6 if i%12<6 else i-6
				var opposite := base[j].lerp(open[j],t)*1000
				diameter_ok = diameter_ok and absf(v.distance_to(opposite)-3.61)<.002
		_check(absf(bottom)<.001 and absf(top-38+8.25*t)<.001,"Seat and retainer contact")
		_check(diameter_ok,"Round spring wire at blend "+str(t))
	for crank in [0.,Valvetrain.peak_crank_deg(0,true),Valvetrain.peak_crank_deg(0,false),360.,550.]:
		state.crank_deg=crank
		model.apply_state(state)
		for key in model._springs:
			var mesh: MeshInstance3D=model._springs[key]
			var valve: Node3D=model._valves[key].node
			var lift := EngineModel.valve_lift(crank,key[0],key[1])
			_check(absf(mesh.get_blend_shape_value(0)*8.25-lift)<.001,"Spring lift "+str(key))
			var distance := mesh.global_position.distance_to(valve.get_child(1).global_position)*1000
			_check(absf(distance-(38-lift))<.001,"Installed height "+str(key))


func _check_thermostat() -> void:
	var parts := BlockHead.thermostat_housing()
	var screws := _tree(parts.studs)
	var mounting := _tree(parts.bolts)
	var metal := _tree(parts.metal)
	var neck := _tree(parts.neck)
	var valve := _tree(parts.valve)
	var seal := _tree(parts.seal)
	for p in BlockHead.WATER_BOLTS:
		var face := BlockHead.WATER_FACE+Vector3(p.x,p.y,-13)
		_hit(mounting,face+Vector3.FORWARD*12,face,face+Vector3.FORWARD*7.5)
		_hit(mounting,face+Vector3.BACK*35,face,face+Vector3.BACK*32)
	for p in BlockHead.CROWN_BOLTS:
		var face := BlockHead.WATER_CROWN+Vector3(p.x,11,p.y)
		_hit(screws,face+Vector3.UP*12,face,face+Vector3.UP*5.9)
		_hit(screws,face+Vector3.DOWN*33,face,face+Vector3.DOWN*30)
		var near := face+Vector3.RIGHT*5
		_hit(neck,near+Vector3.UP*3,near+Vector3.DOWN*2,near)
		for part in [neck,metal]:
			_check(not part.intersect_segment(face+Vector3.UP,face+Vector3.DOWN*30),"Outlet screw bore")
	var c := BlockHead.WATER_CROWN+Vector3.UP*.5
	for side in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
		_hit(valve,c+side*26,c,c+side*22.9235)
		_hit(seal,c,c+side*26,c+side*22.9235)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_rings()
	_check_journals()
	_check_thermostat()
	var model := EngineModel.new()
	root.add_child(model)
	await process_frame
	_check_springs(model)
	var bed := _tree(BlockHead.bedplate())
	var lower := _tree(BlockHead.bedplate_fasteners())
	var carrier := _tree(Balance.carrier())
	var bolts := _tree(Balance.mounts())
	for i in range(-2,3):
		for side in [-1,1]:
			var axis := Vector3(i*96,0,42*side)
			_hit(lower,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*56.3)
			_hit(bed,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*47.5)
	_check(BlockHead.OUTER_SEATS.size()==10,"outer row count")
	for p in BlockHead.OUTER_SEATS:
		var axis := Vector3(p.x,0,p.y)
		_hit(lower,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*54.2)
		_hit(bed,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*47.5)
		for angle in 12:
			var probe := axis+Vector3.RIGHT.rotated(Vector3.UP,TAU*angle/12.0)*7.7
			_check(bed.intersect_segment(probe+Vector3.DOWN*70,probe+Vector3.DOWN*47.6).is_empty(),
				"obstructed socket at "+str(probe))
	for p in [Vector2(-194,-77),Vector2(-194,77),Vector2(0,-73),Vector2(0,73)]:
		var axis := Vector3(p.x,0,p.y)
		_hit(bolts,axis+Vector3.DOWN*160,axis,axis+Vector3.DOWN*(141 if p.x<0 else 119))
		_check(bed.intersect_segment(axis+Vector3.DOWN*80,axis+Vector3.DOWN*10).is_empty(),"carrier bore")
		_check(lower.intersect_segment(axis+Vector3.DOWN*80,axis).is_empty(),"carrier independent of mains")
		var offset := axis+Vector3.RIGHT*6
		_hit(bed,offset+Vector3.DOWN*80,offset,offset+Vector3.DOWN*47.5)
		_hit(carrier,offset,offset+Vector3.DOWN*90,offset+Vector3.DOWN*47.5)
	var target := _tree(Sensors.crank_target())
	_check(Sensors.TARGET_SCREWS.size()==4,"four indexed T30 fasteners")
	for p in Sensors.TARGET_SCREWS:
		var axis := Vector3(180,p.y,-p.x)
		_hit(target,axis,axis+Vector3.LEFT*8,axis+Vector3.LEFT*3.9)
		axis.y+=4
		_hit(target,axis,axis+Vector3.LEFT*8,axis+Vector3.LEFT*1.5)
	var head := _tree(BlockHead.head_hardware())
	for i in range(-2,3):
		for side in [-1,1]:
			var axis := Vector3(96*i,BlockHead.ROCKER_WELL_Y+11,51*side)
			_hit(head,axis+Vector3.DOWN*150,axis,axis+Vector3.DOWN*146)
	var caps := _tree(BlockHead.cam_carriers())
	var c1 := Valvetrain.cam_center(true)
	var c2 := Valvetrain.cam_center(false)
	var bridge := Vector3(-201,(c1.x+c2.x)*.5+4.75,(c1.y+c2.y)*.5)
	_hit(caps,bridge+Vector3.UP*20,bridge+Vector3.DOWN,bridge)
	for intake in [true,false]:
		var cc := Valvetrain.cam_center(intake)
		for x in Valvetrain.cam_journal_xs():
			for side in [-1,1]:
				var axis := Vector3(x,cc.x+5,cc.y+22*side)
				var length := 40 if x==-201 or (intake and x==201) else 35
				_hit(head,axis+Vector3.DOWN*44,axis,axis+Vector3.DOWN*length)
				var lip: Vector3 = axis-Vector3.BACK*(7.9 if length==40 else 6.3)*side
				_hit(caps,lip+Vector3.UP*20,lip+Vector3.DOWN,lip)
				_hit(caps,axis+Vector3.UP*20,axis+Vector3.DOWN*6,axis+Vector3.DOWN*5)
	print("Long block: ",checked," checks, ",errors," errors")
	quit(1 if errors else 0)
