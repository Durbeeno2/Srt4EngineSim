## Fit and motion of the parts of the finished engine. Everything is measured on the
## meshes that are drawn, in engine axes and millimetres, after the front of the car has
## been set in place. Run with --headless --path . --script res://tests/test_parts.gd
extends SceneTree

const Hoses = preload("res://scripts/parts/charge_hoses.gd")
const Rad = preload("res://scripts/parts/radiator_hoses.gd")
const Heat = preload("res://scripts/parts/heater_hoses.gd")

var model:EngineModel
var factory:Node3D
var failed := 0
var count := 0
var _trees := {}


func ok(title:String,good:bool,detail:="") -> void:
	count+=1
	if not good:
		failed+=1
		print("FAIL ",title,": ",detail)


## Triangles of a part, or of all parts below a node, where they are now.
func faces(part:String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var item := factory.find_child(part,true,false) as Node3D
	if item==null:
		ok("part "+part,false,"not in the model")
		return out
	var mm := Transform3D(Basis.from_scale(Vector3.ONE*1000),Vector3.ZERO)*factory.global_transform.affine_inverse()
	var meshes := item.find_children("*","MeshInstance3D",true,false)
	if item is MeshInstance3D: meshes.append(item)
	for mi:MeshInstance3D in meshes: out.append_array(mm*mi.global_transform*mi.mesh.get_faces())
	return out


func tree(part:String) -> TriangleMesh:
	if not _trees.has(part):
		var shape := TriangleMesh.new()
		shape.create_from_faces(faces(part))
		_trees[part]=shape
	return _trees[part]


## Distance from A at which the line to B first meets one of the parts, or -1.
func reach(parts:Array,a:Vector3,b:Vector3) -> float:
	var out := -1.0
	for part:String in parts:
		var hit := tree(part).intersect_segment(a,b)
		if not hit.is_empty() and (out<0 or a.distance_to(hit.position)<out): out=a.distance_to(hit.position)
	return out


func open(parts:Array,path:PackedVector3Array) -> bool:
	for i in range(1,path.size()):
		if reach(parts,path[i-1],path[i])>=0: return false
	return true


func _init() -> void: _run.call_deferred()


## Points every millimetre along the path, run on straight for a while at both ends.
func _stations(path:PackedVector3Array,extra:float) -> Array:
	var line := path.duplicate()
	line[0]+=line[1].direction_to(line[0])*extra
	line[-1]+=line[-2].direction_to(line[-1])*extra
	var out := []
	var left := 0.0
	for i in range(1,line.size()):
		var way := line[i-1].direction_to(line[i])
		var length := line[i-1].distance_to(line[i])
		while left<length:
			out.append([line[i-1]+way*left,way])
			left+=1.0
		left-=length
	return out


## A hose goes over its two pipes with nothing in the way, sits tight on them and has its
## clamp where it overlaps. ENDS: [pipe or pipes, clamp or ""] for every pipe it sits on.
func _joint(hose:String,path:PackedVector3Array,ends:Array,bore:=40.0) -> void:
	var line := _stations(path,45.0)
	for e in ends.size():
		var pipes:Array = ends[e][0] if ends[e][0] is Array else [ends[e][0]]
		var overlap := 0
		var gap := Vector2(INF,-INF)
		var held := 0
		var bare := []
		for k in line.size():
			var p:Vector3=line[k][0]
			var way:Vector3=line[k][1]
			var side := way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT).normalized()
			var round_pipe := 0
			var round_hose := 0
			var round_clamp := 0
			var near := Vector2(INF,-INF)
			for j in 12:
				var far := p+side.rotated(way,TAU*(j+.5)/12)*(bore+25)
				var inner := reach([hose],p,far)
				if inner<0: continue
				round_hose+=1
				# The skin of the pipe is met first from outside, under the hose.
				var skin := reach(pipes,p+p.direction_to(far)*(inner+1.6),p)
				if skin>=0:
					round_pipe+=1
					near=Vector2(minf(near.x,skin-1.6),maxf(near.y,skin-1.6))
				if ends[e][1]!="" and reach([ends[e][1]],p,far)>=inner: round_clamp+=1
			if OS.has_environment("TRACE") and OS.get_environment("TRACE")==hose and round_pipe>0: _trace(k,p,way,side,hose,pipes,ends[e][1])
			if round_hose>=11 and round_pipe>=11:
				overlap+=1
				if round_clamp>=9: held+=1
				if round_clamp>=9: gap=Vector2(minf(gap.x,near.x),maxf(gap.y,near.y))
				bare.append(near)
		# Without a clamp, the middle of the overlap.
		if ends[e][1]=="":
			for near:Vector2 in bare.slice(bare.size()/3,bare.size()*2/3+1): gap=Vector2(minf(gap.x,near.x),maxf(gap.y,near.y))
		var label := "%s on %s"%[hose,", ".join(PackedStringArray(pipes))]
		print("%-52s overlap %d mm, gap %.2f to %.2f, clamp %d mm"%[label,overlap,gap.x,gap.y,held])
		ok(label,overlap>=10,"%d mm"%overlap)
		ok(label+" gap",gap.x>-1.4 and gap.x<1.0,"%.2f to %.2f mm"%[gap.x,gap.y])
		if ends[e][1]!="": ok(label+" clamp",held>=4,"%d mm of %s"%[held,ends[e][1]])


func _trace(k:int,p:Vector3,way:Vector3,side:Vector3,hose:String,pipes:Array,clamp_part:String) -> void:
	var sum := [0.0,0.0,0.0,0.0]
	var n := [0,0,0,0]
	for j in 12:
		var out := side.rotated(way,TAU*(j+.5)/12)
		var inner := reach([hose],p,p+out*70)
		var row := [reach(pipes,p+out*(inner+1.6 if inner>0 else 60.0),p),inner,reach([hose],p+out*70,p),reach([clamp_part],p,p+out*70) if clamp_part!="" else -1.0]
		if row[0]>=0: row[0]=(inner+1.6 if inner>0 else 60.0)-row[0]
		if row[2]>=0: row[2]=70-row[2]
		for i in 4:
			if row[i]>=0:
				sum[i]+=row[i]
				n[i]+=1
	print("  %3d pipe %.2f (%d) hose in %.2f (%d) out %.2f clamp %.2f (%d)"%[k,sum[0]/maxi(n[0],1),n[0],sum[1]/maxi(n[1],1),n[1],sum[2]/maxi(n[2],1),sum[3]/maxi(n[3],1),n[3]])


func _hoses() -> void:
	_joint("UpperHose",Rad.route(true),[["ThermostatNeck","UpperHoseClamp"],["RadiatorTanks","UpperHoseRadClamp"]])
	_joint("LowerHose",Rad.route(false),[["WaterPumpInletTube","LowerHoseClamp"],["RadiatorTankLower","LowerHoseRadClamp"]])
	for supply in [true,false]:
		var id := "HeaterInlet" if supply else "HeaterOutlet"
		_joint(id+"Hose",Heat.route(supply),[["HeaterSupplyTube" if supply else "HeaterReturnTube",id+"Band"],["HeaterCoreTanks",id+"CoreBand"]],16)
	_joint("ColdChargePipe",Hoses.cold_path(),[["IntercoolerTanks","ChargeClamps"],["ChargeInsert",""],["ThrottleBody","ChargeClamps"]])
	_joint("CompressorCuff",Hoses.hot_path(),[["CompressorHousing","CompressorCuffClamp"],["ChargePipes",""]])
	_joint("Couplers",Hoses.hot_path(),[["ChargePipes","HotElbowClamps"],["IntercoolerTanks","HotElbowClamps"]])


	_joint("InletHose",InductionParts.inlet_pipe_path(),[["AirboxElbow","InletClamp"]],45)


## Openings: air, coolant and oil can pass where two parts meet, and the metal beside is solid.
func _passages() -> void:
	var seats := 0
	var guides := 0
	for c in 4:
		for intake:bool in [true,false]:
			var way := Valvetrain.valve_dir(intake)
			for k in 2:
				var seat := Valvetrain.seat(c,intake,k)
				var clear := true
				for dx:float in [-5,0,5]:
					clear=clear and open(["Head","ValveSeats","HeadGasket"],[seat+Vector3.RIGHT*dx-way*18,seat+Vector3.RIGHT*dx+way*5])
				if clear: seats+=1
				if open(["Head","ValveSeats"],[seat,seat+way*82]): guides+=1
	ok("combustion chambers open",seats==16,"%d of 16 seats"%seats)
	ok("valve guides open",guides==16,"%d of 16 guides"%guides)
	# Coolant outlet: head, gasket, housing, neck.
	var f := BlockHead.WATER_FACE
	var water := true
	for offset:Vector2 in [Vector2.ZERO,Vector2(5,12),Vector2(-5,-12),Vector2(5,-12),Vector2(-5,12)]:
		var p := f+Vector3(offset.x,offset.y,0)
		water=water and open(["Head","ThermostatGasket","ThermostatHousing"],[p+Vector3.BACK*24,p+Vector3.FORWARD*12])
	ok("coolant outlet of the head",water)
	var screws := 0
	for at:Vector2 in BlockHead.WATER_BOLTS:
		var p := f+Vector3(at.x,at.y,0)
		if open(["Head","ThermostatGasket","ThermostatHousing"],[p+Vector3.BACK*18,p+Vector3.FORWARD*12]) \
			and reach(["ThermostatHousing"],p+Vector3.UP*7+Vector3.BACK,p+Vector3.UP*7+Vector3.FORWARD*6)>=0: screws+=1
	ok("coolant housing screws",screws==3,"%d of 3"%screws)
	ok("coolant neck",open(["ThermostatNeck"],[BlockHead.OUTLET_END+BlockHead.OUTLET_AXIS*3,BlockHead.OUTLET_END-BlockHead.OUTLET_AXIS*40]))
	var inlet := PackedVector3Array([BlockHead.INLET_BORE+Vector3.LEFT*12,BlockHead.INLET_BORE+Vector3.RIGHT*50])
	inlet.append_array(MeshKit.spline(PackedVector3Array(BlockHead.INLET_ROUTE),6))
	inlet.append(BlockHead.INLET_END+BlockHead.INLET_DOWN*3)
	ok("coolant inlet tube",open(["WaterPumpInletTube","Block"],inlet))
	var housing := BlockHead.thermostat_housing()
	var branch:Vector3 = housing.return_tip
	ok("heater return opens into the inlet tube",open(["WaterPumpInletTube"],[branch+housing.return_axis*4,branch-housing.return_axis*46]))
	# Throttle: bore, both screws, vacuum takeoff.
	const T = preload("res://scripts/parts/throttle_unit.gd")
	var at := T.seat()
	var stack := ["ThrottleBody","ThrottleSpacer","ThrottleGaskets","IntakeManifold","ThrottleAdapterRing"]
	var bore := true
	for q:Vector2 in [Vector2(0,19),Vector2(0,-19),Vector2(19,6),Vector2(-19,-6),Vector2(12,-14)]:
		bore=bore and open(stack,[at*Vector3(q.x,q.y,-46),at*Vector3(q.x,q.y,T.LIP+3)])
	ok("throttle bore",bore)
	for q:Vector2 in T.BOLTS:
		ok("throttle screw hole "+str(q),open(["ThrottleBody","ThrottleSpacer","ThrottleGaskets"],[at*Vector3(q.x,q.y,-26),at*Vector3(q.x,q.y,T.SEAT-1)]))
	ok("throttle shaft",open(["ThrottleBody"],[at*Vector3(-30,T.SPINDLE.x,T.SPINDLE.y),at*Vector3(30,T.SPINDLE.x,T.SPINDLE.y)]))
	# Intake runners and exhaust ports from the flange into the head.
	for intake:bool in [true,false]:
		var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
		var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
		var side := -1.0 if intake else 1.0
		var ports := 0
		for c in 4:
			var clear := true
			for dx:float in [-9,0,9]:
				# The exhaust port divides 27 mm inside the head.
				var p := Vector3(RotatingParts.cyl_x(c)+dx,y,z)
				clear=clear and open(["Head","IntakeManifoldGasket" if intake else "ExhaustManifoldGasket","IntakeManifold" if intake else "ExhaustManifold"],
					[p-Vector3.BACK*side*(22 if dx==0 else 28),p+Vector3.BACK*side*16])
			if clear: ports+=1
		ok(("intake" if intake else "exhaust")+" ports",ports==4,"%d of 4"%ports)
	# Oil: pan drain, filter pad to the adapter, cooler sleeve and filter neck.
	const Pan = preload("res://scripts/parts/oil_pan.gd")
	const Stack = preload("res://scripts/parts/oil_stack.gd")
	for p:Vector2 in BlockHead.ADAPTER_PORTS:
		var q := BlockHead.OIL_ADAPTER_MOUNT+Vector3(p.x,p.y,0)
		ok("oil gallery "+str(p),open(["OilPan","OilAdapterGasket","OilFilterAdapter"],[q-Vector3.BACK*6,q+Vector3.BACK*9]))
	var seat := BlockHead.OIL_SEAT
	ok("oil return through the filter stud",open(["OilCooler","OilCoolerBolt","OilFilterBase","OilCoolerSeal","OilFilterGasket"],[seat-Vector3.RIGHT*8,seat+Vector3.RIGHT*(Stack.OUT+58)]))
	# Heater tubes, oil supply and drain of the turbo.
	const Pipes = preload("res://scripts/parts/heater_tubes.gd")
	ok("heater supply tube",open(["HeaterSupplyTube","HeaterBracket"],Pipes.supply_path()))
	ok("heater return tube",open(["HeaterReturnTube","HeaterBracket"],Pipes.return_path()))
	var falls := true
	for line:PackedVector3Array in [TurboParts.drain_path(),TurboParts.drain_hose()]:
		for i in range(1,line.size()): falls=falls and (line[i]-line[i-1]).dot(Vector3(0,.98388,-.1788))<.05
	ok("turbo oil drain falls all the way",falls)
	# Both ends of every A/C pipe sit open and square on their pads.
	const Climate := preload("res://scripts/parts/ac_plumbing.gd")
	for entry:Array in [["ACSuctionTube",Accessories.ac_port(true),Accessories.ac_axis(true)],
			["ACDischargeJumper",Accessories.ac_port(false),Accessories.ac_axis(false)],
			["ACDischargeTube",Climate.CarFit.FRONT*Climate.C.COND_IN,Climate.CarFit.FRONT.basis.z],["ACLiquidTube",Climate.CarFit.FRONT*Climate.C.COND_OUT,Climate.CarFit.FRONT.basis.z],
			["ACLiquidTube",Climate.H.INLET,Climate.UP],["ACRearPair",Climate.H.OUTLET,Climate.UP],
			["ACSuctionTube",Climate.MID,Climate.AXIS],["ACDischargeTube",Climate.JUMPER,Vector3.DOWN]]:
		var p:Vector3 = entry[1]
		var axis:Vector3 = entry[2]
		var wall := true
		var side := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
		for i in 4: wall=wall and reach([entry[0]],p-axis*3,p-axis*3+side.rotated(axis,i*PI*.5)*10)>=0
		ok("A/C pad %s at %s"%[entry[0],p.round()],wall and open([entry[0]],[p-axis*5,p+axis*6.5]))


## Flank to flank distances of moving parts, over whole turns of the crankshaft.
func _motion() -> void:
	var state := EngineState.new()
	var pins:Array[Node3D] = []
	var off := 0.0
	for c in 4: pins.append(model.find_child("WristPin%d"%(c+1),true,false))
	for angle in range(0,721,3):
		state.crank_deg=angle
		model.apply_state(state)
		for c in 4:
			var rod := model._rods[c] as Node3D
			off=maxf(off,rod.to_global(Vector3.UP*EngineSpecs.ROD_LENGTH*.001).distance_to(pins[c].global_position)*1000)
	ok("rods follow their piston pins",off<.001,"%.5f mm"%off)
	# The oil jets stand still while piston, rod and crankshaft pass them.
	var touched := {}
	var mm := Transform3D(Basis.from_scale(Vector3.ONE*1000),Vector3.ZERO)
	for c in 4:
		var jet := faces("PistonOilJet%d"%(c+1))
		var movers := []
		for node:Node3D in [model._pistons[c],model._rods[c],model._crank]:
			var own := PackedVector3Array()
			for mi:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
				if not mi.name.begins_with("BalanceCrank"): own.append_array(mm*node.global_transform.affine_inverse()*mi.global_transform*mi.mesh.get_faces())
			var shape := TriangleMesh.new()
			shape.create_from_faces(own)
			movers.append([node,shape])
		for angle in range(0,360,3):
			state.crank_deg=angle
			model.apply_state(state)
			for m:Array in movers:
				var place:Transform3D = mm*(m[0] as Node3D).global_transform.affine_inverse()*factory.global_transform*Transform3D(Basis.from_scale(Vector3.ONE*.001),Vector3.ZERO)
				var moved := place*jet
				for i in range(0,moved.size(),3):
					if not m[1].intersect_segment(moved[i],moved[i+1]).is_empty(): touched["%s, jet %d"%[m[0].name,c+1]]=angle
	ok("pistons, rods and crankshaft clear the oil jets",touched.is_empty(),str(touched))
	# Rods against block, bedplate and carrier, swept in the crank's plane.
	var solid := [tree("Block"),tree("Bedplate"),tree("BalanceShaftCarrier"),tree("OilPan")]
	var hits := {}
	for c in 4:
		var rod := model._rods[c] as Node3D
		var points := PackedVector3Array()
		for mi:MeshInstance3D in rod.find_children("*","MeshInstance3D",true,false):
			if mi.name.begins_with("RodShell") or mi.name.begins_with("WristPin") or mi.name.begins_with("PinLocks"): continue
			var own := rod.global_transform.affine_inverse()*mi.global_transform
			var seen := {}
			for v in mi.mesh.get_faces():
				var key := (v*2000).round()
				if not seen.has(key):
					seen[key]=true
					points.append(own*v)
		for angle in range(0,360,10):
			state.crank_deg=angle
			model.apply_state(state)
			var place := Transform3D(Basis.from_scale(Vector3.ONE*1000),Vector3.ZERO)*factory.global_transform.affine_inverse()*rod.global_transform
			for v in points:
				var q := place*v
				# From the rod's middle line outwards, a wall in between means contact.
				var mid := place*Vector3(0,v.y,0)
				for i in solid.size():
					if not solid[i].intersect_segment(mid,q).is_empty(): hits["cylinder %d, %d deg, part %d"%[c+1,angle,i]]=q.round()
	ok("rods clear block, bedplate, carrier and pan",hits.is_empty(),str(hits).left(300))
	# Roller followers on the lobes.
	var residual := 0.0
	for intake:bool in [true,false]:
		for c in 4:
			var lobe := Valvetrain.lobe_polygon(intake,c)
			for angle in range(0,720,3):
				var roller := Valvetrain.roller_pitch(c,intake,angle)
				var near := INF
				for k in lobe.size(): near=minf(near,roller.distance_to(Geometry2D.get_closest_point_to_segment(roller,lobe[k-1],lobe[k])))
				residual=maxf(residual,absf(near-Valvetrain.ROLLER_R))
	ok("rollers ride on the cam lobes",residual<.01,"%.4f mm"%residual)
	# Belt driven parts keep their phase when the four strokes wrap round.
	var sim = load("res://scripts/sim/engine_sim.gd").new()
	var pump := model.find_child("water_pump",true,false) as Node3D
	var turned := 0.0
	var phase := true
	for step:float in [-1,1,719,1,1,-1,720,-1440]:
		sim.step_crank(step)
		model.apply_state(sim.state)
		turned+=step
		phase=phase and pump.basis.is_equal_approx(Basis(Vector3.RIGHT,EngineSpecs.TURN*deg_to_rad(turned*Valvetrain.CRANK_TEETH/Valvetrain.PUMP_TEETH)))
	sim.free()
	ok("water pump keeps its phase",phase)
	# Belt lengths: 122 teeth of 8 mm; both ribbed belts within 1 % of the catalog.
	const Drive = preload("res://scripts/parts/timing_drive.gd")
	ok("timing belt length",absf(Drive.length()-Drive.BELT_TEETH*Drive.PITCH)<1.5,"%.2f mm for %d teeth"%[Drive.length(),Drive.BELT_TEETH])
	for key:String in Accessories.BELT_LENGTHS:
		var length := Accessories.belt_length(Accessories.pulleys() if key=="acc" else Accessories.gen_pulleys())
		print("ribbed belt %s: %.0f mm, catalog %.0f"%[key,length,Accessories.BELT_LENGTHS[key]])
		ok("ribbed belt length "+key,absf(length/Accessories.BELT_LENGTHS[key]-1)<.01,"%.0f mm"%length)


## Raised lands met along the shaft at one radius: count, widest land, widest gap (quarter degrees).
func _teeth(part:String,centre:Vector3,radius:float,reach_mm:=8.0) -> Vector3i:
	var shape := tree(part)
	var land := []
	for i in 1440:
		var p := centre+Vector3.UP.rotated(Vector3.RIGHT,(i+.37)*TAU/1440)*radius
		land.append(not shape.intersect_segment(p-Vector3.RIGHT*reach_mm,p+Vector3.RIGHT*reach_mm).is_empty())
	var out := Vector3i.ZERO
	var run := 0
	for i in 2880:
		if land[i%1440]!=land[i%1440-1]:
			if i<1440 and land[i]: out.x+=1
			run=0
		run+=1
		if land[i%1440]: out.y=maxi(out.y,run)
		else: out.z=maxi(out.z,run)
	return out


func _sensors() -> void:
	const P = preload("res://scripts/parts/position_sensors.gd")
	var ring := _teeth("CrankTarget",Vector3((P.RING_X[0]+P.RING_X[1])*.5,0,0),P.RING_ROOT+3.0,3.0)
	print("crank target, lands, widest land, widest gap: ",ring)
	ok("crank target",ring.x==P.WINDOWS.size() or ring.x>=16,str(ring))
	var tip := INF
	for p in faces("CrankSensor"): tip=minf(tip,Vector2(p.y,p.z).length())
	var rim := 0.0
	for p in faces("CrankTarget"): rim=maxf(rim,Vector2(p.y,p.z).length())
	print("crank sensor to its ring %.2f mm"%(tip-rim))
	ok("crank sensor air gap",tip-rim>.3 and tip-rim<2.5,"%.2f mm"%(tip-rim))
	var face := INF
	for p in faces("CamSensor"): face=minf(face,p.x)
	var magnet := -INF
	for p in faces("CamTarget"): magnet=maxf(magnet,p.x)
	print("cam sensor to its magnet %.2f mm"%(face-magnet))
	ok("cam sensor air gap",face-magnet>.2 and face-magnet<2.5,"%.2f mm"%(face-magnet))
	# Both targets turn with their shafts, both housings stay where they are bolted.
	var state := EngineState.new()
	var fixed := {}
	for key in ["CrankSensor","CamSensor"]: fixed[key]=(factory.find_child(key,true,false) as Node3D).global_transform
	var good := true
	for deg in range(0,721,15):
		state.crank_deg=deg
		model.apply_state(state)
		good=good and (factory.find_child("CrankTarget",true,false) as Node3D).global_basis.is_equal_approx(model._crank.global_basis)
		for key in fixed: good=good and (factory.find_child(key,true,false) as Node3D).global_transform.is_equal_approx(fixed[key])
	ok("targets turn, sensors stay",good)


func _starter() -> void:
	const S = preload("res://scripts/parts/starter.gd")
	var pinion := _teeth("StarterPinion",S.axis()+Vector3.RIGHT*(_middle("StarterPinion").x),S.PINION_TIP-2.6,14.0)
	ok("starter pinion teeth",pinion.x==S.PINION_TEETH,str(pinion))
	var ring := RotatingParts.RING_TIP
	var gap:float = Vector2(S.axis().y,S.axis().z).length()-ring-S.PINION_TIP
	print("pinion and ring gear overlap by %.2f mm once engaged"%-gap)
	ok("starter pinion reaches the ring gear",gap<-3.5 and gap>-7.0,"%.2f mm"%gap)
	var parked := -INF
	for p in faces("StarterPinion"): parked=maxf(parked,p.x)
	var wheel := INF
	for p in faces("Flywheel"):
		if Vector2(p.y,p.z).length()>RotatingParts.RING_ROOT-1: wheel=minf(wheel,p.x)
	print("parked pinion %.2f mm in front of the ring gear"%(wheel-parked))
	ok("parked pinion clears the ring gear",wheel-parked>1.0,"%.2f mm"%(wheel-parked))


func _middle(part:String) -> Vector3:
	var lo := Vector3(INF,INF,INF)
	var hi := -lo
	for p in faces(part):
		lo=lo.min(p)
		hi=hi.max(p)
	return (lo+hi)*.5


## Dipstick: its blade ends in the oil and nothing in the crankcase touches it.
func _dipstick() -> void:
	var blade := BlockHead.blade_path()
	var parts := ["Block","Bedplate","BalanceShaftCarrier","OilPan","DipstickTube","OilPickupTube"]
	for part:String in parts: ok("blade clears "+part,open([part],blade))
	var tip := blade[0]
	ok("blade ends above the pan floor",reach(["OilPan"],tip,tip+Vector3.DOWN*70)>3 and tip.y<BlockHead.BEDPLATE_BOTTOM,str(tip))
	var swept := true
	var crank := tree("Crankshaft")
	for angle in 360:
		var turned := Transform3D(Basis(Vector3.RIGHT,deg_to_rad(angle)),Vector3.ZERO)
		for i in range(1,blade.size()):
			if not crank.intersect_segment(turned*blade[i-1],turned*blade[i]).is_empty(): swept=false
	ok("blade clears the turning crankshaft",swept)


## Tip clearance of the oil pump rotors over one mesh period.
func _rotors() -> void:
	const Gear = preload("res://scripts/parts/gerotor.gd")
	var inside := Gear.inner_outline()
	var outside := Gear.outer_outline()
	var first := outside[0].angle()
	var angles := PackedFloat64Array()
	for p in outside: angles.append(fposmod(p.angle()-first,TAU))
	outside.append(outside[0])
	var gap := Vector2(INF,-INF)
	for step in 91:
		var a := deg_to_rad(step*.5)
		var near := INF
		for v in inside:
			var p:Vector2 = (v.rotated(a)-Gear.CENTER).rotated(-a*8/9)
			var i := angles.bsearch(fposmod(p.angle()-first,TAU),false)
			var edge := outside[i]-outside[i-1]
			near=minf(near,edge.cross(p-outside[i-1])/edge.length())
		gap=Vector2(minf(gap.x,near),maxf(gap.y,near))
	print("oil pump rotors, tightest gap %.3f to %.3f mm"%[gap.x,gap.y])
	ok("oil pump rotors mesh",gap.x>0 and gap.y<.2,str(gap))


## Two finger caps with their print, the pressure cap in its filler.
func _caps() -> void:
	for key in ["OilCap","PowerSteeringCap"]:
		var cap := factory.find_child(key,true,false) as MeshInstance3D
		var badge := factory.find_child(key+"Badge",true,false) as MeshInstance3D
		var home := cap.global_position
		var together := true
		for t:float in [0,.25,1,0]:
			model.set_exploded(t)
			together=together and cap.global_transform.is_equal_approx(badge.global_transform)
			if t==1: together=together and cap.global_position.distance_to(home)>.01
		ok(key+" lifts with its print and goes back",together and cap.global_position.is_equal_approx(home))
	var cap := factory.find_child("RadiatorCap",true,false) as Node3D
	var good := true
	for t:float in [0,.4,1,0]:
		model.set_exploded(t)
		for item in factory.find_children("RadiatorCap*","MeshInstance3D",true,false): good=good and (item as Node3D).global_transform.is_equal_approx(cap.global_transform)
	ok("pressure cap stays whole",good)


## Every joint of the exploded view closes again.
func _reseat() -> void:
	var home := {}
	model.set_exploded(0)
	for mi:MeshInstance3D in factory.find_children("*","MeshInstance3D",true,false): home[mi]=mi.global_transform
	for t:float in [.01,.14,.4,1.0,.3,0.0]: model.set_exploded(t)
	var late := []
	for mi:MeshInstance3D in home:
		if not (home[mi] as Transform3D).is_equal_approx(mi.global_transform): late.append(str(mi.name))
	ok("all parts return to their seats",late.is_empty(),", ".join(PackedStringArray(late)).left(300))


func _run() -> void:
	root.size=Vector2i(1280,720)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sim.paused=true
	game.audio.set_process(false)
	await process_frame
	model=game.model
	factory=model.get_node("Factory")
	model.set_exploded(0)
	_hoses()
	_passages()
	_sensors()
	_starter()
	_dipstick()
	_rotors()
	_motion()
	_caps()
	_reseat()
	print("%d checks, %d failures"%[count,failed])
	quit(1 if failed else 0)
