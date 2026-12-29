## Measure the generated triangles in build-frame mm before mirroring.
## PL/SRT-4 9-104–107, 9-120, 9-130/131, 9-139–141 and 9-165.
extends SceneTree

const Balance = preload("res://scripts/parts/balance.gd")
const Sensors = preload("res://scripts/parts/position_sensors.gd")
const Case = preload("res://scripts/parts/crankcase.gd")
const Head = preload("res://scripts/parts/cylinder_head.gd")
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


func _hit(tree: TriangleMesh, start: Vector3, stop: Vector3, expected: Vector3, within := .08) -> void:
	var hit := tree.intersect_segment(start,stop)
	_check(not hit.is_empty() and hit.position.distance_to(expected)<within,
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
	var housing := _tree(Case.BLOCK)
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
	# End play 0.09 to 0.27 mm between the two thrust flanges and the shoulders.
	for sign_y in [-1,1]:
		var play := 0.0
		for sign_x in [-1,1]:
			var far := Vector3(24*sign_x,34*sign_y,0)
			var near := Vector3(12.5*sign_x,34*sign_y,0)
			var shoulder := journals.intersect_segment(near,far)
			var flange := (upper if sign_y>0 else lower).intersect_segment(far,near)
			_check(not shoulder.is_empty() and not flange.is_empty(),"thrust faces")
			if shoulder.is_empty() or flange.is_empty(): continue
			var gap: float = (shoulder.position.x-flange.position.x)*sign_x
			_check(gap>.02,"thrust flange clear of its shoulder, %.3f"%gap)
			play += gap
		_check(play>.09 and play<.27,"PL crankshaft end play, %.3f"%play)
	for i in 4:
		var up := 1 if i==0 or i==3 else -1
		var centre := Vector3((i-1.5)*96,up*50.5,0)
		var hole := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(-52 if up>0 else 124))
		_check(not journals.intersect_segment(centre,centre+hole*27),"Pin oil hole")
		_hit(journals,centre,centre-hole*27,centre-hole*25)
		for side in [-1,1]:
			var p := centre+Vector3.BACK*28
			_hit(journals,p,p+Vector3.RIGHT*side*14,p+Vector3.RIGHT*side*RotatingParts.PIN_HALF,.2)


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
		var face := BlockHead.WATER_FACE+Vector3(p.x,p.y,-12.4)
		_hit(mounting,face+Vector3.FORWARD*12,face,face+Vector3.FORWARD*7.5)
		_hit(mounting,face+Vector3.BACK*35,face,face+Vector3.BACK*32)
	for p in BlockHead.CROWN_BOLTS:
		var face := BlockHead.WATER_CROWN+Vector3(p.x,11.3,p.y)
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
	var bed := _tree(Case.BEDPLATE)
	var lower := _tree(Case.fasteners())
	var carrier := _tree(Balance.carrier())
	var bolts := _tree(Balance.mounts())
	# Bedplate: ten M11 screws beside the mains, ten M8 screws outside.
	for x in Case.MAIN_X:
		for side in [-1,1]:
			var axis := Vector3(x,0,Case.MAIN_Z*side)
			_hit(lower,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*56.2,.5)
			_land(bed,axis,Vector3.DOWN,8.0,Case.SEAT,"main screw land")
	_check(Case.OUTER.size()==10,"outer row count")
	for p: Vector2 in Case.OUTER:
		var axis := Vector3(p.x,0,p.y)
		_hit(lower,axis+Vector3.DOWN*80,axis,axis+Vector3.DOWN*54.1,.2)
		_land(bed,axis,Vector3.DOWN,6.6,Case.SEAT,"outer screw land")
	for p: Vector2 in BlockHead.CARRIER_SEATS:
		var axis := Vector3(p.x,0,p.y)
		var base: float = Balance.TOWER_BASE[0 if p.x<-100 else 1]
		_hit(bolts,axis+Vector3.DOWN*160,axis,axis+Vector3.UP*(base-9.6),.2)
		_check(lower.intersect_segment(axis+Vector3.DOWN*80,axis).is_empty(),"carrier independent of mains")
		var shank := axis+Vector3.RIGHT*4.9
		_check(bed.intersect_segment(shank+Vector3.DOWN*80,shank+Vector3.DOWN*49).is_empty(),"carrier bore")
		_land(carrier,axis,Vector3.DOWN,8.5,base,"carrier tower seat")
	var target := _tree(Sensors.crank_target())
	_check(Sensors.TARGET_SCREWS.size()==4,"four indexed T30 fasteners")
	for p in Sensors.TARGET_SCREWS:
		var axis := Vector3(180,p.y,-p.x)
		_hit(target,axis+Vector3.UP*4,axis+Vector3(-8,4,0),Vector3(177.4,p.y+4,-p.x),.1)
	# Head: ten 146 mm screws, 18 small and 6 large cap screws and the third
	# hole of the rear left cap.
	var head := _tree(Head.head_screws())
	for p: Vector2 in Head.HEAD_BOLTS:
		var seat := 306.0 if p.x>190 and p.y<0 else Head.HEAD_SEAT
		var axis := Vector3(p.x,seat,p.y)
		_hit(head,axis+Vector3.DOWN*150,axis+Vector3.DOWN*100,axis+Vector3.DOWN*146,.3)
	var screws := _tree(Head.cap_screws())
	var caps := _tree(Head.caps())
	var front := _tree(Head.FRONT_CAP)
	var back := _tree(Head.REAR_CAP)
	var small := []
	for z: float in Head.CAM_Z:
		for x: float in Head.CAP_X:
			for side in [-1,1]: small.append(Vector2(x,z+side*Head.CAP_SPAN))
	for side in [-1,1]: small.append(Vector2(Head.END_CAP_X,Head.CAM_Z[1]+.2+side*Head.CAP_SPAN))
	_check(small.size()==18,"18 screws 6100918 in the parts list")
	for p: Vector2 in small:
		var axis := Vector3(p.x,Head.RAIL+Head.CAP_SEAT,p.y)
		_hit(screws,axis+Vector3.DOWN*44,axis,axis+Vector3.DOWN*35,.2)
		_land(caps,axis,Vector3.UP,5.4,Head.CAP_SEAT,"small cap land")
	for p: Vector2 in Head.FRONT_BOLTS+Head.REAR_BOLTS:
		var axis := Vector3(p.x,Head.RAIL+Head.LARGE_SEAT,p.y)
		_hit(screws,axis+Vector3.DOWN*44,axis,axis+Vector3.DOWN*40,.2)
		_land(front if p.x<0 else back,axis,Vector3.UP,7.2,Head.LARGE_SEAT,"large cap land")
	print("Long block: ",checked," checks, ",errors," errors")
	quit(1 if errors else 0)


## Bearing face under a screw head, a ring of eight points around its axis.
## LEVEL is the height of the face, from the crank or from the head rail.
func _land(tree: TriangleMesh, axis: Vector3, out: Vector3, radius: float, level: float, what: String) -> void:
	var face := Vector3(axis.x,level if out==Vector3.DOWN else Head.RAIL+level,axis.z)
	var good := 0
	for i in 8:
		var p := face+Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+.5)/8.0)*radius
		var hit := tree.intersect_segment(p+out*4.0,p-out*4.0)
		if hit and absf(hit.position.y-face.y)<.35: good += 1
	_check(good>=7,"%s at %s, %d of 8 points"%[what,axis,good])
