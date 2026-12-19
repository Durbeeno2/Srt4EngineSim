## Deterministic bench and UI checks for the 2004 T850.
extends SceneTree
const S = preload("res://scripts/sim/engine_sim.gd")
const D = preload("res://scripts/sim/t850_drive.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
var failures:=0
var count:=0
var sim:S
var d:D

func check(test:bool,title:String):
	count+=1
	if not test:
		failures+=1
		print("FAIL ",title)

func _initialize():
	_run.call_deferred()

func tick(frames:int):
	for i in frames: sim.tick(1.0/120)

func shift(g:int):
	d.pedal=1
	sim.throttle=0
	check(d.request(g),"request "+D.label(g))
	var matching:=false
	var blocked:=true
	for frame in 240:
		tick(1)
		if d.stage==D.Stage.MATCH:
			matching=true
			blocked=blocked and d.gear==0 and absf(d.selector)<.2
		if d.stage==D.Stage.READY: break
	check(d.gear==g and d.stage==D.Stage.READY,"completion "+D.label(g))
	check(g==0 or (matching and blocked),"synchronization before locking "+D.label(g))

# Mesh.get_faces uses a collision cache with 0.1 mm quantization, larger
# than the gap between the sensor flange and its machined landing.
func _surface_faces(mi:MeshInstance3D) -> PackedVector3Array:
	var faces:=PackedVector3Array()
	for i in mi.mesh.get_surface_count():
		var arrays:=mi.mesh.surface_get_arrays(i)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices=arrays[Mesh.ARRAY_INDEX]
		if indices==null or indices.is_empty():
			faces.append_array(points)
		else:
			for index in indices: faces.append(points[index])
	return faces


# The common build-frame meshes are measured before the Factory mirror.
func clear_pair(a:MeshInstance3D,b:MeshInstance3D,world:=false) -> bool:
	var scale_mm:=Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	var tri:=TriangleMesh.new()
	tri.create_from_faces(scale_mm*(a.global_transform if world else a.transform)*_surface_faces(a))
	var v:=scale_mm*(b.global_transform if world else b.transform)*_surface_faces(b)
	for i in range(0,v.size(),3):
		for j in 3:
			var p:Vector3=v[i+j]
			var q:Vector3=v[i+(j+1)%3]
			if tri.intersect_segment(p.lerp(q,.001),q.lerp(p,.001)): return false
	return true


# Probe the actual mesh surfaces in unmirrored engine millimetres.
func _tri(mi:MeshInstance3D) -> TriangleMesh:
	var tri:=TriangleMesh.new()
	var mm:=Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	tri.create_from_faces(mm*mi.transform*_surface_faces(mi))
	return tri


func _check_service(model:Node,trans:Node) -> void:
	const Ports = preload("res://scripts/parts/t850_service.gd")
	const Vss = preload("res://scripts/parts/t850_vss.gd")
	const Window = preload("res://scripts/parts/t850_fork_window.gd")
	var fill:MeshInstance3D=trans.get_node("T850FillPlug")
	var drain:MeshInstance3D=trans.get_node("T850DrainPlug")
	var cover:MeshInstance3D=trans.get_node("T850DiffCover")
	var insert:MeshInstance3D=trans.get_node("T850ForkPlug")
	var pinion:MeshInstance3D=trans.get_node("T850VSSpinion")
	var slave:=trans.get_node("ClutchSlaveCylinder") as MeshInstance3D
	check(clear_pair(slave,trans.get_node("ClutchSlaveLock"))
		and clear_pair(slave,trans.get_node("T850Bellhousing")),"bayonet fitted behind lip")
	check(not trans.has_node("T850ServicePlugs") and not trans.has_node("T850PortBosses"),"old bolt heads removed")
	for name in ["T850Case","T850DiffCradle"]:
		var seat:=_tri(trans.get_node(name))
		check(seat.intersect_segment(Ports.DRAIN+Vector3.DOWN*5,Ports.DRAIN+Vector3.UP*32).is_empty(),name+" drain bore")
	var filler:=_tri(trans.get_node("T850EndHousing"))
	# Preserve the photo-fitted location and check the whole lip around it.
	check(Ports.FILL.y>-60 and Ports.FILL.y<-46,"filler near output shaft height")
	for i in 16:
		var radial:=Vector3.RIGHT.rotated(Ports.OUT,TAU*(i+.5)/16)
		var edge:=Ports.FILL+radial*10
		check(filler.intersect_segment(edge+Ports.OUT*4,edge-Ports.OUT*32).is_empty()
			and not filler.intersect_segment(edge-Ports.OUT*2,edge-Ports.OUT*2+radial*5).is_empty(),"fill seat "+str(i))
	check(filler.intersect_segment(Ports.FILL+Ports.OUT*4,Ports.FILL-Ports.OUT*32).is_empty(),"fill bore")
	var socket:=_tri(drain)
	var p:=Ports.DRAIN+Vector3.RIGHT*.5
	check(socket.intersect_segment(p+Vector3.DOWN*3,p+Vector3.UP*5).is_empty()
		and not socket.intersect_segment(p+Vector3.UP*5,p+Vector3.UP*8).is_empty()
		and not socket.intersect_segment(p+Vector3.RIGHT*6,p+Vector3.RIGHT*6+Vector3.UP*2).is_empty(),"recessed wrench socket and floor")
	var bell:=_tri(trans.get_node("T850Bellhousing"))
	var lid:=_tri(insert)
	for sample:Vector2 in [Vector2(-25,12),Vector2(25,12),Vector2(25,-12),Vector2(-25,-12),Vector2(34,0)]:
		var pos:=Vector3.RIGHT*(Window.CENTER_X+sample.x)+Window.axis().cross(Vector3.RIGHT)*sample.y
		var front:=pos+Window.axis()*176
		var back:=pos+Window.axis()*149
		check(bell.intersect_segment(front,back).is_empty() and
			lid.intersect_segment(front,back).is_empty()==(sample.x>27),"inspection opening and slot "+str(sample))
	var pose:=EngineState.new()
	for step in [0.0,.5,1.0]:
		pose.drive.clutch=step
		pose.drive.carrier_angle=-1.47+step*6.5
		model.apply_state(pose)
		var expected:=Basis(Vss.AXIS,Vss.RATIO*pose.drive.carrier_angle)
		var center:=Vss.CENTER*.001
		check(pinion.basis.is_equal_approx(expected) and (pinion.transform*center).is_equal_approx(center),"VSS spin and center "+str(step))
		var pushrod:=trans.get_node("ClutchSlavePushrod") as MeshInstance3D
		var spring:=trans.get_node("ClutchSlaveSpring") as MeshInstance3D
		check(clear_pair(pushrod,trans.get_node("ClutchSlaveBoot"))
			and clear_pair(pushrod,trans.get_node("ClutchReleaseFork"))
			and clear_pair(spring,trans.get_node("ClutchSlaveCylinder"))
			and clear_pair(spring,pushrod),"slave stroke clearance "+str(step))
		var eye:=Vector3(Window.CENTER_X,-50,-126)+Window.axis()*149
		for row in [["ClutchSlavePushrod",298.0],["ClutchReleaseFork",294.0],["ClutchSlaveBoot",300.8]]:
			var goal:=Vector3(float(row[1])-16*step,-50,-126)
			var sight:=_tri(trans.get_node(row[0]))
			check(bell.intersect_segment(eye,goal).is_empty() and not lid.intersect_segment(eye,goal).is_empty()
				and not sight.intersect_segment(eye,goal-Window.axis()*10).is_empty(),"inspection opening "+row[0]+" "+str(step))
	model.apply_state(sim.state)
	for t in [0.0,.01,.07,.35,1.0,0.0]:
		model.set_exploded(t)
		var sensor:MeshInstance3D=trans.get_node("T850VSS")
		check((sensor.position-cover.position).cross(Vss.AXIS).length()<.00001
			and clear_pair(cover,sensor) and clear_pair(cover,pinion),"VSS withdrawal "+str(t))
		check(clear_pair(insert,trans.get_node("T850Bellhousing")) and clear_pair(fill,trans.get_node("T850EndHousing"))
			and clear_pair(drain,trans.get_node("T850DiffCradle")) and clear_pair(drain,trans.get_node("T850Case")),"service plug fit "+str(t))
	check(fill.position.is_zero_approx() and drain.position.is_zero_approx() and insert.position.is_zero_approx(),"reseated service parts")


func _check_axle_return(trans:Node) -> void:
	var body:=_tri(trans.get_node("T850Case"))
	var cradle:=_tri(trans.get_node("T850DiffCradle"))
	# 1000639477 and two steeper views. Probe the forward sector of
	# the ring envelope, irrespective of the animated tooth phase.
	var yaw:=deg_to_rad(54)
	for pitch in [-18,-2,20]:
		var p:=deg_to_rad(pitch)
		var eye:=Vector3(395,-42,198)+Vector3(sin(yaw)*cos(p),sin(p),cos(yaw)*cos(p))*289
		for angle in range(-39,40,3):
			var tooth:=Q.C+Vector3.RIGHT*9+Vector3.FORWARD.rotated(Vector3.RIGHT,deg_to_rad(angle))*104.75
			check(not body.intersect_segment(eye,tooth).is_empty() or
				not cradle.intersect_segment(eye,tooth).is_empty(),"axle web shields ring %d/%d"%[pitch,angle])
	# Preserve the through-bore and the internal mesh path between shafts.
	for i in 24:
		var start:=Q.C+Vector3.RIGHT*94+Vector3.UP.rotated(Vector3.RIGHT,TAU*i/24)*30.6
		var stop:=start-Vector3.RIGHT*45
		check(body.intersect_segment(start,stop).is_empty() and cradle.intersect_segment(start,stop).is_empty(),
			"outboard shaft bore "+str(i))
	var pinion:=G.OUT+Vector3.RIGHT*Q.C.x
	check(body.intersect_segment(pinion,Q.C).is_empty() and cradle.intersect_segment(pinion,Q.C).is_empty(),
		"internal pinion window")
	for key in ["T850Case","T850DiffCradle"]:
		for moving in ["TaperRace1","FinalRing","TIntermediatePinion"]:
			check(clear_pair(trans.get_node(key),trans.get_node(moving)),key+" clears "+moving)


func _check_casting(model:Node,trans:Node) -> void:
	_check_axle_return(trans)
	var tower=preload("res://scripts/parts/t850_shift.gd")
	check(tower.BOLTS.size()==7,"PL 21-126 Fig. 201, seven shift cover screws")
	var lead:MeshInstance3D=trans.get_node("T850ReverseLead")
	var seat:MeshInstance3D=trans.get_node("T850ReverseSwitch")
	var boss:MeshInstance3D=trans.get_node("T850EndHousing")
	check(clear_pair(seat,boss),"switch shank clears its bored seat")
	var mount:MeshInstance3D=model.find_child("TransMountBolts",true,false)
	var pot:MeshInstance3D=trans.get_node("ClutchMasterReservoir")
	var cap:MeshInstance3D=trans.get_node("ClutchMasterCap")
	var dash:MeshInstance3D=trans.get_node("ClutchMasterBracket")
	var battery:MeshInstance3D=model.get_node("Factory/wiring/Battery")
	var master:MeshInstance3D=trans.get_node("ClutchMasterBody")
	check(pot.get_aabb().position.x>master.get_aabb().end.x and pot.get_aabb().position.z>battery.get_aabb().end.z,
		"LHD clutch reservoir outboard of master and behind battery")
	var clutch=preload("res://scripts/parts/t850_clutch.gd")
	check(is_equal_approx(dash.get_aabb().end.z,clutch.MASTER.z*.001),"reservoir arm reaches dash")
	check(clear_pair(pot,cap),"reservoir cap clears tapered neck")
	for t in [0.0,.01,.05,.15,.35,1.0]:
		model.set_exploded(t)
		check(trans.get_node("T850Case").position.is_equal_approx(trans.get_node("T850Bellhousing").position),
			"single case casting "+str(t))
		check(lead.position.is_equal_approx(seat.position) and trans.get_node("T850ReversePlug").position.is_equal_approx(lead.position),
			"switch travels with lead "+str(t))
		check(clear_pair(seat,trans.get_node("T850CoverBolts")),"switch clears fasteners "+str(t))
		check(clear_pair(lead,mount,true),"lead clears mount "+str(t))
		var stem:Vector3=trans.get_node("ClutchHydraulicStem").position
		var socket:Vector3=trans.get_node("ClutchHydraulicCoupling").position
		check((stem-socket).is_equal_approx(Vector3.UP*.056*t),"axial clutch connector separation "+str(t))
		check(stem.is_equal_approx(trans.get_node("ClutchMasterBody").position),"master and hose stay together "+str(t))
		check(stem.is_equal_approx(pot.position) and stem.is_equal_approx(dash.position) and
			stem.is_equal_approx(trans.get_node("ClutchMasterFeed").position),"reservoir stays on feed "+str(t))
	model.set_exploded(0.0)


func _run():
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	sim=scene.get_node("EngineSim")
	var model=scene.get_node("EngineModel")
	var panel=scene.get_node("UI")._drive
	var case:Node=model.get_node("Factory/transmission")
	d=sim.state.drive
	tick(45)
	check(d.gear==0 and is_zero_approx(d.speed) and d.input_w>80,"initial neutral")
	panel.get_node("GearN").pressed.emit()
	panel.find_child("Gear1",true,false).pressed.emit()
	check(d.gear==0 and d.stage==D.Stage.READY,"shift interlock")
	panel.clutch.button_pressed=true
	check(d.pedal==1 and panel.pedal.value==1,"clutch button and slider")
	panel.pedal.value=.45
	check(is_equal_approx(d.pedal,.45) and not panel.clutch.button_pressed,"partial pedal")
	for group in [&"engine_mount",&"trans_mount",&"transmission"]:
		var b:Button=scene.hud._group_buttons[group]
		check(not b.button_pressed and not model._groups[group].visible,"hidden by default "+group)
		b.button_pressed=true
		b.pressed.emit()
		check(model._groups[group].visible,"toggle "+group)
	for pair in [["ShiftCableBracket","PurgeTrunk"],["ShiftCableSeats","T850DiffBolts"],["T850Case","PurgeTrunk"],["OilPan","EngineMountLowerBracket"],
			["OilPickupTube","EngineMountLowerBracket"],["PumpPickupSeat","EngineMountSupportBolts"],
			["TimingSpindles","EngineMountSupportBolts"],["TimingCover","EngineMountPedestal"]]:
		check(clear_pair(model.find_child(pair[0],true,false),model.find_child(pair[1],true,false)),str(pair))
	_check_casting(model,case)
	_check_service(model,case)
	var wheel=model._crank.get_node("Flywheel")
	check(wheel.mesh==model._bare_wheel,"no duplicate clutch")
	d.brake=true
	for g in [1,2,3,4,5,0,-1,0]:
		shift(g)
		model.apply_state(sim.state)
		check(clear_pair(case.get_node("SelectorArm"),case.get_node("CrossoverArm")),"shift lever clearance "+D.label(g))
		check(case.get_node("TReverseIdlerRetainer").transform.is_equal_approx(Transform3D.IDENTITY),"fixed idler retainer "+D.label(g))
		var index:=D.station(g)
		for i in 3:
			var k:String=["12","34","5R"][i]
			var expected:=0.0 if g==0 or i!=index else (.0065 if g in [2,4,-1] else -.0065)
			for member in ["Fork"+k,"Shoes"+k,"ShiftLinks"+k,"TSync"+k+"Sleeve"]:
				check(is_equal_approx(case.get_node(member).position.x,expected),"fork linkage "+member+" "+D.label(g))
		if g==5: check(not d.request(-1),"5-R blockout")
		if g==1:
			check(case.get_node("ClutchSlavePushrod").position.x<-.015,"slave travel")
			check(clear_pair(case.get_node("ClutchReleaseGuide"),case.get_node("ClutchDiscCarrier")),"guide clears clutch hub")
			check(case.get_node("ClutchReleaseSeal").position.is_equal_approx(case.get_node("ClutchReleaseGuide").position),"seal travels with release carrier")
			var pivot:=Vector3(.301,.022,.056)
			check((case.get_node("ClutchReleaseFork").transform*pivot).is_equal_approx(pivot),"release pivot fixed")
			var initial:Transform3D=case.get_node("TSync12Sleeve").transform
			model.set_exploded(1)
			model.set_exploded(0)
			check(case.get_node("TSync12Sleeve").transform.is_equal_approx(initial),"exploded reseat in gear")
	d.brake=false
	for g in [1,2,3,4,5]:
		shift(g)
		d.pedal=0
		sim.throttle=.45
		tick(114)
		sim.throttle=1
		tick(232)
		var prescribed:float=[0,3.65,2.05,1.37,.97,.76][g]
		check(absf(D.ratio(g)-prescribed)<.005,"PL ratio "+str(g))
		check(sim.running and d.speed>0 and absf(d.input_w-d.carrier_w*D.FINAL*D.ratio(g))<.001,"locked transmission "+str(g))
		check(absf(sim.state.rpm*D.RAD-d.input_w)<.01,"locked clutch "+str(g))
		var phase:=d.input_angle-d.carrier_angle*D.FINAL*D.ratio(g)
		var step:=TAU/36*(1.0 if g in [3,4] else absf(D.ratio(g)))
		check(absf(wrapf(phase,-step/2,step/2))<.0001,"dog alignment "+str(g))
		if g==1:
			d.pedal=1
			check(not d.request(-1),"no reverse at speed")
			d.pedal=0
			d.condition=3
			tick(48)
			check(d.left_nm>0 and d.right_nm>d.left_nm and d.right_nm<=d.left_nm*D.BIAS+.001 and d.split_w>0,"ATB left low grip")
			d.condition=0
	shift(0)
	var mph:=sim.road_speed_mph()
	tick(120)
	check(mph>0 and sim.road_speed_mph()>0 and d.clutch_nm==0 and d.speed>0,"neutral coast")
	for side in [1,2]:
		d.condition=side
		tick(60)
		check(d.split_w*(-1 if side==1 else 1)>0,"corner differentiation "+str(side))
		model.apply_state(sim.state)
		var pl:=case.get_node("LeftPlanet0") as MeshInstance3D
		var center:=Q.C*.001
		var offset:=Vector3.UP.rotated(Vector3.RIGHT,Q.SPREAD)*.033
		var a:=Basis(Vector3.RIGHT,fposmod(d.carrier_angle,TAU))
		check((pl.transform*(center+offset)).distance_to(center+a*offset)<.00001,"planet orbit")
		check(pl.basis.is_equal_approx(a*Basis(Vector3.RIGHT,fposmod(-Q.INTERNAL_RATIO*d.split_angle,TAU))),"planet spin")
		for mate in ["Sun1","RightPlanet0","RightPlanet1"]:
			check(clear_pair(pl,case.get_node(mate)),"pinion clearance "+mate)
	d.condition=0
	d.brake=true
	tick(1440)
	check(is_zero_approx(d.speed),"stop")
	shift(-1)
	d.brake=false
	d.pedal=0
	sim.throttle=.6
	tick(255)
	check(d.speed<-.5 and d.input_w>0 and d.carrier_w<0 and absf(D.ratio(-1)+3.47)<.005,"reverse direction and ratio")
	model.apply_state(sim.state)
	var idler=case.get_node("TReverseIdler")
	check(idler.basis.is_equal_approx(Basis(Vector3.RIGHT,fposmod(-d.input_angle*15/G.IDLER_TEETH,TAU))),"reverse idler motion")
	d.pedal=1
	check(not d.request(1),"forward inhibited rolling backward")
	d.pedal=0
	d.brake=true
	sim.throttle=0
	tick(400)
	check(d.stalled and not sim.running,"stall")
	scene.hud._on_start_stop(true)
	check(not sim.running,"start interlock")
	d.pedal=1
	tick(40)
	scene.hud._on_start_stop(true)
	tick(30)
	check(sim.running and not d.stalled and sim.state.rpm>800,"restart")
	print("T850 checks ",count," failures ",failures)
	scene.queue_free()
	await process_frame
	quit(1 if failures else 0)
