## Deterministic bench and UI checks for the 2004 T850.
extends SceneTree
const S = preload("res://scripts/sim/engine_sim.gd")
const D = preload("res://scripts/sim/t850_drive.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const Motion = preload("res://scripts/parts/t850_motion.gd")
const Clutch = preload("res://scripts/parts/t850_clutch.gd")
const Tower = preload("res://scripts/parts/t850_shift.gd")
const Specs = preload("res://scripts/engine_specs.gd")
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
	if a==null or b==null:
		print("MISSING ",a," ",b)
		return false
	var scale_mm:=Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	var tri:=TriangleMesh.new()
	tri.create_from_faces(scale_mm*(a.global_transform if world else a.transform)*_surface_faces(a))
	var v:=scale_mm*(b.global_transform if world else b.transform)*_surface_faces(b)
	var hits:=0
	var box:=AABB()
	for i in range(0,v.size(),3):
		for j in 3:
			var p:Vector3=v[i+j]
			var q:Vector3=v[i+(j+1)%3]
			var hit:=tri.intersect_segment(p.lerp(q,.001),q.lerp(p,.001))
			if hit.is_empty(): continue
			var at:Vector3=hit.position if world else Fit.box(hit.position)
			box=box.expand(at) if hits else AABB(at,Vector3.ZERO)
			hits+=1
	if hits:
		print("  meets ",a.name," / ",b.name," ",hits," edges, ",box.position.snappedf(.1),"…",box.end.snappedf(.1))
		return false
	return true


# Probe the actual mesh surfaces in millimetres of the gearbox drawing. The
# finished box is turned and scaled onto the bell housing face, see t850_fit.gd.
func _tri(mi:MeshInstance3D,box:=true) -> TriangleMesh:
	var tri:=TriangleMesh.new()
	var mm:=Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	if box: mm*=Fit.frame().affine_inverse()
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
	# The oil stands up to the fill hole, PL 21-97: in the car that is the
	# height of the output shaft and of the differential.
	var level:=func(p:Vector3) -> float: return Fit.at(p).dot(Vector3(0,.98388,-.1788))
	check(absf(level.call(Ports.FILL)-level.call(G.OUT))<8,"filler near output shaft height")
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
	# The plug closes most of the underside. The bowl starts in front of it.
	for sample in [[Vector2(310,-112),true],[Vector2(350,-112),true],[Vector2(350,-131),true],[Vector2(300,-125),true],[Vector2(285,-132),true],
			[Vector2(366,-120),false],[Vector2(285,-110),false],[Vector2(340,-102),false]]:
		var below:=Vector3(sample[0].x,Window.FLOOR-9,sample[0].y)
		check(bell.intersect_segment(below,below+Vector3.UP*18).is_empty()==sample[1]
			and lid.intersect_segment(below,below+Vector3.UP*18).is_empty()!=sample[1],"inspection opening and plug "+str(sample[0]))
	var pose:=EngineState.new()
	for step in [0.0,.5,1.0]:
		pose.drive.clutch=step
		pose.drive.carrier_angle=-1.47+step*6.5
		model.apply_state(pose)
		var expected:=Basis(Fit.dir(Vss.AXIS),Specs.TURN*Vss.RATIO*pose.drive.carrier_angle)
		var center:=Fit.at(Vss.CENTER)*.001
		check(pinion.basis.is_equal_approx(expected) and (pinion.transform*center).is_equal_approx(center),"VSS spin and center "+str(step))
		var pushrod:=trans.get_node("ClutchSlavePushrod") as MeshInstance3D
		var spring:=trans.get_node("ClutchSlaveSpring") as MeshInstance3D
		check(clear_pair(pushrod,trans.get_node("ClutchSlaveBoot"))
			and clear_pair(pushrod,trans.get_node("ClutchReleaseFork"))
			and clear_pair(spring,trans.get_node("ClutchSlaveCylinder"))
			and clear_pair(spring,pushrod),"slave stroke clearance "+str(step))
		# Look up through the opening at the end of the fork and the rod.
		for row in ["ClutchSlavePushrod","ClutchReleaseFork"]:
			var sight:=_tri(trans.get_node(row))
			var seen:=false
			for i in 34:
				var from:=Vector3(289+i*2,Window.FLOOR-1,-113)
				seen=seen or (bell.intersect_segment(from,from+Vector3.UP*6).is_empty() and not sight.intersect_segment(from,from+Vector3.UP*48).is_empty())
			check(seen or (step>0 and row=="ClutchReleaseFork"),"seen through the inspection opening "+row+" "+str(step))
	model.apply_state(sim.state)
	for t in [0.0,.01,.07,.35,1.0,0.0]:
		model.set_exploded(t)
		var sensor:MeshInstance3D=trans.get_node("T850VSS")
		check((sensor.position-cover.position).cross(Fit.dir(Vss.AXIS)).length()<.00001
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
				not cradle.intersect_segment(eye,tooth).is_empty() or absi(angle)>36,"axle web shields ring %d/%d"%[pitch,angle])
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


func _check_gearbox_hardware(model:Node,trans:Node) -> void:
	const Case = preload("res://scripts/parts/t850_case.gd")
	const Inspect = preload("res://scripts/parts/t850_inspection.gd")
	var pose:=EngineState.new()
	model.apply_state(pose)
	# Both shaft galleries are open to each loose gear and hub. The
	# drill radius is fitted, so probe the axes and a wall at either side.
	for prefix:String in ["TInput","TIntermediate"]:
		var input:=prefix=="TInput"
		var shaft:=_tri(trans.get_node(prefix+"Shaft"))
		var center:=G.IN if input else G.OUT
		for way:Array in (G.OIL_IN if input else G.OIL_OUT):
			var p:Vector3=center+Vector3.RIGHT*way[0]
			var wall:Vector3=p+Vector3.UP*lerpf(G.GALLERY,way[1],.5)
			check(shaft.intersect_segment(p-Vector3.UP*(way[1]+2),p+Vector3.UP*(way[1]+2)).is_empty()
				and not shaft.intersect_segment(wall,wall+Vector3.RIGHT*(way[2]+1)).is_empty(),
				"lubrication drill "+prefix+str(way[0]))
		# Figs. 56, 61. Two independent retainers on each end bearing.
		for pair in [["EndBearing","EndCirclip"],["EndBearingInner","ShaftSnapRing"],
				["EndCirclip","ShaftSnapRing"],["Shaft","ShaftSnapRing"]]:
			check(clear_pair(trans.get_node(prefix+pair[0]),trans.get_node(prefix+pair[1])),prefix+" "+str(pair))
		for item in ["EndCirclip","ShaftSnapRing"]:
			check(clear_pair(trans.get_node("T850EndHousing"),trans.get_node(prefix+item)),prefix+" exposed "+item)
		var ring:=Inspect.offset("T850","gears",prefix+"EndCirclip",Vector3.ZERO,.4)
		var hub:=Inspect.offset("T850","gears",prefix+"ShaftSnapRing",Vector3.ZERO,.4)
		check(ring.x>.35 and hub.is_zero_approx(),prefix+" only housing clip comes off before end cover")
	check(not trans.has_node("TInputFrontCirclip"),"PL 21-103, no extra clip on the input needle cup")
	check(Inspect.offset("T850","gears","TInputFrontBearing",Vector3.ZERO,.8).is_zero_approx()
		and Inspect.offset("T850","gears","TIntermediateFrontBearing",Vector3.ZERO,.8).is_zero_approx(),
		"front bearing seats stay with case during shaft removal")
	# Figs. 34, 42, 57–59. The trough stays with the end casting.
	# The two rail bushes are extracted from opposite faces.
	var end_lip:=_tri(trans.get_node("T850EndHousing"))
	var main_lip:=_tri(trans.get_node("T850SplitFace"))
	var joint:PackedVector2Array=Case._offset(Case.joint_outline(false),-2.5)
	for i in 12:
		var on:Vector2=joint[i*joint.size()/12]
		var face:=Vector3(Case.JOINT,on.x,on.y)
		check(not end_lip.intersect_segment(face-Vector3.RIGHT*.2,face+Vector3.RIGHT*1.2).is_empty()
			and not main_lip.intersect_segment(face+Vector3.RIGHT*.2,face-Vector3.RIGHT*1.2).is_empty(),
			"sealing joint of the end housing "+str(i))
	var takeoff:=Inspect.offset("T850","case","T850EndHousing",Vector3.ZERO,.58)
	check(Inspect.offset("T850","case","T850OilTrough",Vector3.ZERO,.58)==takeoff
		and Inspect.offset("T850","case","T850RailBushEnd",Vector3.ZERO,.58).x<takeoff.x
		and Inspect.offset("T850","case","T850RailBushFront",Vector3.ZERO,.58).is_zero_approx(),
		"trough clears pocket before front bush")
	check(Inspect.offset("T850","case","T850ImpactNuts",Vector3.ZERO,.83).z>.05
		and Inspect.offset("T850","case","T850ImpactBlocker",Vector3.ZERO,.83).is_zero_approx(),
		"blocker nuts removed before lifting the guard")
	check(Inspect.offset("T850","shift","ShiftCableBolts",Vector3.ZERO,.16).y>.06
		and Inspect.offset("T850","shift","ShiftCableBracket",Vector3.ZERO,.16).is_zero_approx(),
		"bracket screws removed before lifting the stay")
	var chip:=_tri(trans.get_node("T850ChipMagnet"))
	var rim:Vector3=Case.Final.MAGNET+Vector3.RIGHT*8
	check(chip.intersect_segment(Case.Final.MAGNET+Vector3.BACK,Case.Final.MAGNET-Vector3.BACK*8).is_empty()
		and not chip.intersect_segment(rim+Vector3.BACK,rim-Vector3.BACK*8).is_empty(),"chip collector has open centre")
	var shim:AABB=trans.get_node("TaperShim").get_aabb()
	var slinger:AABB=trans.get_node("TaperSlinger").get_aabb()
	check(absf(shim.size.x*1000-Q.SHIM_MM)<.002 and absf(shim.end.x*1000-Fit.station(Q.RACES[0]-Q.RACE_HALF))<.1
		and absf(slinger.position.x*1000-Fit.station(Q.RACES[1]+Q.RACE_HALF))<.1,"PL Fig. 65, selective shim at extension and slinger opposite")
	# Verify the split joint independently of the hardware labels. In
	# particular, the upper and lower rows have different access paths.
	var cover:=_tri(trans.get_node("T850DiffCover"))
	var cradle:=_tri(trans.get_node("T850DiffCradle"))
	for row in [-1,1]:
		for v:Vector3 in Case.Final.DIFF_SEATS[row]:
			var end:Vector3=Case.Final.diff_seat(v,row)+Vector3.BACK
			var base:Vector3=end-Vector3.BACK*(v.z+17)
			var flank:=Vector3.RIGHT*7
			check(cover.intersect_segment(end,base).is_empty() and cradle.intersect_segment(end,base).is_empty()
				and not cover.intersect_segment(end+flank,base+flank).is_empty(),
				"differential mounting bore "+str(end))
	for pair in [["ShiftCableBolts","ShiftCableBracket"],["T850OilTrough","T850Case"],["T850OilTrough","T850EndHousing"],
			["T850RailBushEnd","ShiftRail34"],["T850RailBushFront","ShiftRail34"],
			["T850RailBushEnd","T850EndHousing"],
			["T850RailBushFront","T850Case"],["T850DiffBolts","T850DiffCover"],["T850DiffBolts","T850DiffCradle"],
			["T850DiffBolts","T850ImpactBlocker"],["T850DiffBolts","T850VSSbolt"],
			["T850ChipMagnet","T850Case"],["T850ChipMagnet","T850DiffCradle"],
			["T850ImpactNuts","T850ImpactBlocker"],["T850ImpactBlocker","T850DiffCover"],
			["T850Extension","T850DiffCover"],["T850Extension","T850ExtensionSeal"],
			["T850EndPlate","T850EndHousing"],["T850EndPlate","T850EndBolts"],
			["T850BellRetainerScrews","T850Case"],["ShiftRail15","T850EndHousing"],
			["ShiftRail15","Fork12"],["ShiftRail34","Fork34"],
			["TIntermediateReverseThrust","TIntermediateReverse"],["TInputFrontBearing","T850Bellhousing"],
			["TInputFrontBearingRollers","TInputShaft"],["ClutchDiscCarrier","ClutchDiscSprings"],
			["ClutchDiscCarrier","ClutchDiscRivets"],["ClutchCoverRivets","ClutchCoverStamping"]]:
		check(clear_pair(trans.get_node(pair[0]),trans.get_node(pair[1])),"installed clearance "+str(pair))
	# Probe a complete tooth pitch at each locally relieved case wall.
	for spec in [["T850Case","TInputGear5",45,G.IN],["T850EndHousing","TIntermediateReverse",52,G.OUT]]:
		var gear:=trans.get_node(spec[1]) as MeshInstance3D
		var original:=gear.transform
		for step in 3:
			var rot:=Basis(Vector3.RIGHT,TAU*step/(spec[2]*3.0))
			var center:Vector3=spec[3]*.001
			gear.transform=Transform3D(rot,center-rot*center)
			check(clear_pair(trans.get_node(spec[0]),gear),"housing clears "+spec[1]+" "+str(step))
		gear.transform=original
	var major:=0.0
	for v in _surface_faces(trans.get_node("TInputShaft")):
		if v.x<.275: major=maxf(major,Vector2(v.y,v.z).length()*2000)
	check(G.SPLINES==17 and absf(major-23.8)<.01 and is_equal_approx(Clutch.FACING_R,120.65),
		"Sachs service disc and input spline")
	for c in [0.0,.5,1.0]:
		pose.drive.input_angle=.83+c
		pose.drive.carrier_angle=1.17+c
		pose.drive.clutch=c
		model.apply_state(pose)
		for pair in [["ClutchDiscCarrier","TInputShaft"],["ClutchCoverSpring","ClutchCoverRivets"],
				["T850BellRetainerScrews","ClutchReleaseFork"],
				["ClutchCoverPlate","ClutchCoverRivets"],["ClutchCoverPlate","ClutchCoverStraps"],
				["ClutchCoverPlate","ClutchCoverStamping"],["ClutchDiscFacings","ClutchCoverStamping"]]:
			check(clear_pair(trans.get_node(pair[0]),trans.get_node(pair[1])),str(pair)+" pedal "+str(c))
		check(trans.get_node("TInputEndBearingInner").basis.is_equal_approx(Basis(Vector3.RIGHT,Specs.TURN*pose.drive.input_angle))
			and trans.get_node("TInputEndBearing").basis.is_equal_approx(Basis.IDENTITY),"rotating input race "+str(c))
		for side in ["1","-1"]:
			var rollers:MeshInstance3D=trans.get_node("TaperRollers"+side)
			var cup:MeshInstance3D=trans.get_node("TaperRace"+side)
			var cone:MeshInstance3D=trans.get_node("TaperCone"+side)
			check(cup.basis.is_equal_approx(Basis.IDENTITY) and cone.basis.is_equal_approx(Basis(Vector3.RIGHT,Specs.TURN*pose.drive.carrier_angle))
				and clear_pair(rollers,cone) and clear_pair(rollers,cup),"differential bearing "+side+" "+str(c))
	model.apply_state(sim.state)


func _check_left_mount(model:Node,trans:Node) -> void:
	const Mount = preload("res://scripts/parts/left_mount.gd")
	const Tray = preload("res://scripts/parts/battery_tray.gd")
	var group:=model.get_node("Factory/trans_mount")
	var case_end:MeshInstance3D=trans.get_node("T850Case")
	var screws:MeshInstance3D=group.get_node("TransMountBolts")
	var arm:MeshInstance3D=group.get_node("TransMountArm")
	var collar:MeshInstance3D=group.get_node("TransMountCollar")
	var cage:MeshInstance3D=group.get_node("TransMountFrame")
	var pin:MeshInstance3D=group.get_node("TransMountThroughBolt")
	var rubber:MeshInstance3D=group.get_node("TransMountIsolator")
	# Fig. 76. The three equal-length screws pass horizontally into
	# blind bosses. Check the bore and its floor in the rendered mesh.
	var cast:=_tri(case_end,false)
	var web:=_tri(arm,false)
	# Catalog bolt length starts under the hex. The captive washer
	# takes up part of those 30 mm before the bracket seating plane.
	var buried:=30.0-Mount.SEAT_HEAD*.24
	check(Mount.SEATS.size()==3 and absf(screws.get_aabb().size.x-(buried+Mount.SEAT_HEAD)*.001)<2e-5,
		"three horizontal M10 × 30 bracket screws with washers")
	# Both rails end in blind seats of the end housing. The 3/4 rail slides.
	var cap:=_tri(trans.get_node("T850EndHousing"))
	for rail in [[Tower.RAIL,18.0],[Tower.SHORT,25.0]]:
		var seat:Vector3=rail[0]+Vector3.RIGHT*(Tower.BUSH_END+1)
		var floor_at:Vector3=rail[0]+Vector3.RIGHT*(Tower.BUSH_END+rail[1])
		check(cap.intersect_segment(seat,floor_at-Vector3.RIGHT*.5).is_empty()
			and not cap.intersect_segment(floor_at-Vector3.RIGHT*.5,floor_at+Vector3.RIGHT*3).is_empty(),
			"blind rail seat in the end housing "+str(rail[0]))
	for p:Vector3 in Mount.SEATS:
		var axis:=Vector3.RIGHT
		var face:=p-axis*Mount.PLATE*Fit.SCALE
		check(cast.intersect_segment(face+axis,p-axis*buried).is_empty(),"bore for the mount screw "+str(p))
		check(web.intersect_segment(p+axis,face-axis).is_empty(),"clear mount web "+str(p))
		check(not web.intersect_segment(p+axis+Vector3(0,7,0),face-axis+Vector3(0,7,0)).is_empty(),"plate under the screw head "+str(p))
	for pair in [[cage,pin],[cage,group.get_node("TransMountFrameBolts")],[pin,collar],
			[arm,rubber],[rubber,collar],[arm,screws],[case_end,screws],[case_end,arm]]:
		check(clear_pair(pair[0],pair[1],true) and clear_pair(pair[1],pair[0],true),
			"installed "+str(pair[0].name)+" / "+str(pair[1].name))
	for t in [0.0,.06,.14,.25,.44,.5,.75,1.0]:
		model.set_exploded(t)
		check(clear_pair(collar,cage,true) and clear_pair(arm,cage,true),
			"frame lifts clear of isolator "+str(t))
		check(clear_pair(arm,trans.get_node("T850CoverBolts"),true)
			and clear_pair(arm,trans.get_node("ClutchHydraulicHose"),true)
			and clear_pair(cage,trans.get_node("ClutchHydraulicHose"),true),
			"mount clears clutch hose and seam screws "+str(t))
		check(clear_pair(cage,model.get_node("Factory/wiring/BatteryTray"),true)
			and clear_pair(cage,model.get_node("Factory/wiring/TransmissionHarness"),true),
			"mount clears battery tray and loom "+str(t))
	model.set_exploded(0.0)
	var mounted:Array[MeshInstance3D]=[arm,collar,rubber,screws,case_end,trans.get_node("T850CoverBolts")]
	model.inspect_parts(mounted,"TBare")
	model.set_exploded(.065)
	check(arm.global_position.is_zero_approx() and screws.global_position.x<-.06
		and case_end.global_position.is_zero_approx(),"left screws withdraw before the arm in Case face")
	model.set_exploded(.3)
	check(arm.global_position.y>.2 and collar.global_position.is_equal_approx(arm.global_position)
		and case_end.global_position.is_zero_approx(),"complete arm clears before the end housing")
	var isolated:Array[MeshInstance3D]=[arm,collar,rubber,screws,cage,pin,group.get_node("TransMountFrameBolts")]
	model.inspect_parts(isolated,"TransMounts")
	model.set_exploded(.22)
	check(cage.global_position.is_zero_approx() and pin.global_position.x<-.17,
		"isolator cross-bolt released before the frame lifts")
	model.set_exploded(.645)
	check(cage.global_position.y>.15 and collar.global_position.x<-.08 and rubber.global_position.is_zero_approx(),
		"frame and keyed sleeve clear before the rubber moves")
	model.clear_spread()
	model.set_exploded(0.0)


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
	# Heights as the car stands, the engine leans back in it.
	var height:=func(node:MeshInstance3D) -> float: return (preload("res://scripts/parts/car_fit.gd").LEVEL.inverse()*node.get_aabb().get_center()).y
	check(height.call(pot)>height.call(master)+.05 and pot.get_aabb().position.z>battery.get_aabb().end.z,
		"clutch reservoir above the master and behind the battery")
	check(dash.get_aabb().end.y>cap.get_aabb().end.y+.02,"strap of the reservoir reaches the cowl above its cap")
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
		check((stem-socket).is_equal_approx(Fit.dir(Clutch.MOUTH)*.056*t),"axial clutch connector separation "+str(t))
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
	for pair in [["ShiftCableBracket","PurgeTrunk"],["T850Case","PurgeTrunk"],["OilPan","EngineMountLowerBracket"],
			["OilPickupTube","EngineMountLowerBracket"],["Bedplate","EngineMountSupportBolts"],
			["TimingSpindles","EngineMountSupportBolts"],["TimingCover","EngineMountPedestal"]]:
		check(clear_pair(model.find_child(pair[0],true,false),model.find_child(pair[1],true,false)),str(pair))
	_check_casting(model,case)
	_check_left_mount(model,case)
	_check_gearbox_hardware(model,case)
	_check_service(model,case)
	var wheel=model._crank.get_node("Flywheel")
	var shaft:Node3D=model._crank
	for joint in [["ModuleBolts","Flywheel"],["DriveplateBolts","Flywheel"],["DriveplateBolts","CrankForging"]]:
		check(clear_pair(shaft.get_node(joint[0]),shaft.get_node(joint[1])),"clear shank "+str(joint))
	for joint in [["T850BellRetainerScrews","TInputFrontBearing"],["T850BellRetainer","TInputFrontBearing"],["T850BellRetainerScrews","T850Bellhousing"],
			["T850IdlerBolt","T850Case"],["T850IdlerBolt","T850EndHousing"],
			["T850IdlerBolt","T850FillPlug"],["T850IdlerBolt","TReverseIdlerShaft"],
			["TReverseIdlerShaft","TInputGear5"],["TReverseIdlerShaft","T850Case"]]:
		check(clear_pair(case.get_node(joint[0]),case.get_node(joint[1])),"clear shank "+str(joint))
	check(wheel.mesh==model._bare_wheel,"no duplicate clutch")
	d.brake=true
	for g in [1,2,3,4,5,0,-1,0]:
		shift(g)
		model.apply_state(sim.state)
		check(clear_pair(case.get_node("SelectorArm"),case.get_node("CrossoverArm")),"shift lever clearance "+D.label(g))
		check(case.get_node("TReverseIdlerRetainer").transform.is_equal_approx(Transform3D.IDENTITY),"fixed idler retainer "+D.label(g))
		var index:=D.station(g)
		# The finger slides on the shift shaft and works in the gate of one
		# fork. The other two gates are held by the blocker ring.
		check(clear_pair(case.get_node("SelectorCam"),case.get_node("SelectorCarrier"))
			and is_equal_approx(case.get_node("SelectorFinger").position.x,D.STROKE*d.selector*Fit.SCALE),
			"selector cam and follower "+D.label(g))
		for i in 3:
			var k:String=["12","34","5R"][i]
			var gate:MeshInstance3D=case.get_node("ShiftLug5R" if i==2 else "Fork"+k)
			var expected:=0.0 if g==0 or i!=index else D.STROKE*Fit.SCALE*(1 if g in [2,4,-1] else -1)
			check(clear_pair(case.get_node("SelectorFinger"),gate) and clear_pair(case.get_node("ShiftBlocker"),gate),
				"selector finger and blocker in gate "+k+" "+D.label(g))
			var members:=["Fork"+k,"Needles"+k,"TSync"+k+"Sleeve"]
			if i==2: members+=["ShiftLug5R","ShiftLink5R","ShiftPins5R","ShiftRail34"]
			for member:String in members:
				check(absf(case.get_node(member).position.x-expected)<1e-5,"fork linkage "+member+" "+D.label(g))
		if g==5: check(not d.request(-1),"5-R blockout")
		if g==1:
			var cup:Vector3=Fit.at(Clutch.fork_frame()*Vector3(Clutch.ARM.y,0,12.6))*.001
			check((case.get_node("ClutchSlavePushrod").transform*cup).distance_to(case.get_node("ClutchReleaseFork").transform*cup)<1e-5
				and Motion.PUSH>.013,"slave rod follows the cup in the fork")
			check(clear_pair(case.get_node("ClutchReleaseGuide"),case.get_node("ClutchDiscCarrier")),"guide clears clutch hub")
			check(case.get_node("ClutchReleaseSeal").position.is_equal_approx(case.get_node("ClutchReleaseGuide").position),"seal travels with release carrier")
			var pivot:Vector3=Fit.at(Clutch.BALL)*.001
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
		var center:=Fit.at(Q.C)*.001
		var offset:=Fit.dir(Vector3.UP.rotated(Vector3.RIGHT,Q.SPREAD))*.033*Fit.SCALE
		var a:=Basis(Vector3.RIGHT,fposmod(Specs.TURN*d.carrier_angle,TAU))
		check((pl.transform*(center+offset)).distance_to(center+a*offset)<.00001,"planet orbit")
		check(pl.basis.is_equal_approx(a*Basis(Vector3.RIGHT,fposmod(-Specs.TURN*Q.INTERNAL_RATIO*d.split_angle,TAU))),"planet spin")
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
	check(idler.basis.is_equal_approx(Basis(Vector3.RIGHT,fposmod(-Specs.TURN*d.input_angle*15/G.IDLER_TEETH,TAU))),"reverse idler motion")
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
	check(sim.running and not d.stalled and sim.state.rpm>700,"restart "+str(sim.state.rpm))
	print("T850 checks ",count," failures ",failures)
	scene.queue_free()
	await process_frame
	quit(1 if failures else 0)
