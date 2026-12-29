## 2004 PL VIN S steering Figs. 20 to 24, hose and cooler assembly 5290977AF.
## The camera of refs/30-charge-pipes/00 is solved from the rib grid of the pan,
## the two steel lines and three holes of the front suspension crossmember, whose
## places are in the frame drawing 80bceaab of PL 13. It gives both steel lines,
## all four crimps, the routing clamps, the hoses behind them and the cooler.
## Fig. 21 gives the cooler's proportions and lean, but draws it about 200 mm
## nearer to the middle of the car than the photographed one. The photo is used.
## Along the line of sight cooler and hoses are good to about 15 mm. The steering
## gear is not modelled, so the ends there are only good to about 50 mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Pump = preload("res://scripts/parts/steering_pump_lines.gd")
const Mount = preload("res://scripts/parts/charge_mounts.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("#92918a")
const RUBBER := Color("#242629")
## Straight run of the two steel lines through both clamps, and the crimps' ends on them.
const PRESSURE_BEND := -86.0
const RETURN_FRONT := -92.5
const PRESSURE_REAR := 133.0
const RETURN_REAR := 108.0
## Steering gear: ports of the pressure line and of the outlet, both open to the
## passenger side. They lie above the crossmember.
const RACK_IN := Vector3(307,137.1,357.2)
const RACK_IN_AXIS := Vector3(-.9677,.2479,-.0451)
const RACK_OUT := Vector3(311,116.7,356.9)
const RACK_OUT_AXIS := Vector3(-.9929,-.1172,.0213)
## Cooler: lower front corner on the passenger side, size, and its lean. The
## top lies further back than the bottom. Local X to the driver's side, Y up
## the fins, Z through the core to the crossmember.
const CORE := Vector3(-178.6,-66.4,313.3)
const SIZE := Vector3(167,56.8,26.8)
const LEAN := .349
## One tube of 14.3 mm goes through the core twice. Its ends stand out to the driver's side.
const PASSES := [9.0,39.0]
const TUBE_DEPTH := 15.4
const COOL_R := 7.15
const TAIL := 39.0
const STUB := 13.4
const BARB := 27.0
const BARB_R := 5.6
## Height of the crossmember's top face and its front edge in the car, from PL 13 and Fig. 21.
const BEAM_TOP := 323.0
const BEAM_EDGE := 351.0
const EARS := [24.0,143.0]
const EAR_SCREW := 366.0
const PLUMB := Vector3(0,.98388,-.1788)
const REARWARD := Vector3(0,.1788,.98388)
const RETURN_REAR_HOSE := [Vector3(258.3,-165,172),Vector3(257.5,-162,200.8),Vector3(251.8,-158.1,228.5),
	Vector3(240.2,-153.5,254.2),Vector3(223.4,-146.9,276.2),Vector3(202.1,-138.4,293.2),Vector3(178.3,-128.3,305.3),
	Vector3(153.4,-116.7,313),Vector3(128.3,-104.1,318),Vector3(103.5,-90.6,322.2),Vector3(79.8,-75.2,325.9),
	Vector3(60.7,-62.1,328)]
const RACK_HOSE := [Vector3(231.5,-166.6,195),Vector3(228,-163.3,216.2),Vector3(222.5,-155.8,236.3),
	Vector3(216.3,-145.5,254.8),Vector3(211.3,-132.3,271.7),Vector3(208.3,-116.7,287),Vector3(206.4,-99.2,300.3),
	Vector3(204.6,-80.2,311.4),Vector3(203.1,-60.1,320.5),Vector3(203.2,-39.5,328.7),Vector3(206.5,-19.3,336.9),
	Vector3(214,-0.4,345.5),Vector3(225.3,15.5,353.7),Vector3(237.6,32.2,361.1),Vector3(242.3,48.1,365.1)]
const RACK_CRIMP := [Vector3(240,69.8,367.4),Vector3(236,107.9,364.6)]
const RACK_TUBE := [Vector3(234.5,126,363.3),Vector3(236,142.7,360.3),Vector3(245,152.4,357.5),
	Vector3(260,152.2,356.5)]
const COOLER_HOSE := [Vector3(67.6,-37.1,335.3),Vector3(83.5,-57.6,339.6),Vector3(95.3,-81.3,341.1),
	Vector3(117.4,-101.4,337.1),Vector3(144.7,-112.3,334.9),Vector3(171.8,-111.2,337.6),Vector3(192.3,-98,341.1),
	Vector3(203.7,-78,342.2),Vector3(209.3,-54.8,342.7),Vector3(217.7,-32.4,343.6),Vector3(231.9,-18.2,344),
	Vector3(248.6,-11.8,343.8),Vector3(275.8,-10.1,344),Vector3(306.2,11,349.4),Vector3(311.7,34.7,353.6)]
const OUTLET := [Vector3(289.2,114.1,357.4),Vector3(284.2,110.5,357.5),Vector3(281,98.4,357.2),Vector3(287,80,356.4),
	Vector3(297,66.6,355.3),Vector3(305,55.5,355.8)]


static func _frame(axis:Vector3) -> Basis:
	return Basis(Quaternion(Y,axis))


static func _clamp(out:Array,at:Vector3,axis:Vector3) -> void:
	var b := _frame(axis)
	out.append(F.turn([[8.1,-4],[8.92,-4],[8.92,4],[8.1,4],[8.1,-4]],at,b,24))
	out.append(F.plate(12,7.7,1.4,3.9,at+b.z*12.7,b))
	var p := at+b.z*12.9
	out.append(F.turn([[0,-8],[2.1,-8],[2.1,7],[0,7]],p,b*_frame(X),12))
	out.append(F.turn([[0,6],[3.4,6],[3.4,9.6],[0,9.6]],p,b*_frame(X),6))


static func _tube_nut(out:Array,at:Vector3,axis:Vector3) -> void:
	# Both steel fittings end at the valve body of the gear.
	var b := _frame(axis)
	out.append(F.turn([[5.12,-19],[6.8,-19],[6.8,-16],[7.6,-15],[7.6,0],
		[6.7,1],[6.7,9],[6,10],[5.12,10],[5.12,-19]],at,b,24))
	out.append(F.turn([[7.7,-15],[9.8,-15],[11,-14],[11,-3],[9.8,-2],
		[7.7,-2],[7.7,-15]],at,b,6))
	for i in 6:
		out.append(F.turn([[6.65,0],[7.3,.53],[6.65,1.12]],at+axis*(1.2+1.25*i),b,20))


static func _on_line(pressure:bool,z:float) -> Vector3:
	return Vector3(Mount.PRESSURE_X if pressure else Mount.RETURN_X,Mount.line_y(z),z)


## Steel between the crimps. The pressure line turns across the front of the bell to meet
## its hose, the return line is straight and carries a crimp right in front of each clamp.
static func hard_line(pressure:bool) -> PackedVector3Array:
	var rear := _on_line(pressure,PRESSURE_REAR if pressure else RETURN_REAR)
	if not pressure: return PackedVector3Array([_on_line(false,RETURN_FRONT-22),_on_line(false,RETURN_FRONT),rear,_on_line(false,RETURN_REAR+22)])
	var out := Pump.FRONT_END.direction_to(Pump.FRONT)
	var path := PackedVector3Array([Pump.FRONT_END+out*22,Pump.FRONT_END])
	var corner := _on_line(true,PRESSURE_BEND)
	var run := corner.direction_to(rear)
	K.append_bend(path,Pump.FRONT_END-out*24.1,corner-run*66.0,corner)
	path.append(rear)
	path.append(rear+_rear_way()*22)
	return path


## The pressure line turns a little to the passenger side behind the rear clamp.
static func _rear_way() -> Vector3:
	return Vector3(-.06,0,1).normalized()


static func _lines(out:Dictionary) -> void:
	var sleeves := []
	out.PSPressureLine = [K.tube(hard_line(true),Mount.LINE_R,20,false),STEEL,.72]
	out.PSReturnLine = [K.tube(hard_line(false),Mount.LINE_R,20,false),STEEL,.72]
	sleeves.append(Pump.crimp(Pump.FRONT,Pump.FRONT.direction_to(Pump.FRONT_END)))
	var front := _on_line(false,RETURN_FRONT)
	var along := _on_line(false,0).direction_to(front)
	sleeves.append(Pump.crimp(front+along*Pump.CRIMP_LENGTH,-along))
	var way := _rear_way()
	var end := _on_line(true,PRESSURE_REAR)+way*Pump.CRIMP_LENGTH
	sleeves.append(Pump.crimp(end,-way))
	var back := _on_line(false,RETURN_REAR)-along*Pump.CRIMP_LENGTH
	sleeves.append(Pump.crimp(back,along))
	# Pressure hose: back under the front edge of the crossmember, up over it, then a crimp and a short tube to the gear.
	var pressure := PackedVector3Array([end-way*18,end])
	for p:Vector3 in RACK_HOSE: pressure.append(p)
	var rise:Vector3 = RACK_CRIMP[0].direction_to(RACK_CRIMP[1])
	pressure.append_array([RACK_CRIMP[0],RACK_CRIMP[0]+rise*18])
	out.PSRackHose = [K.tube(K.spline(pressure,6),Pump.HOSE_R,24,false),RUBBER,.06]
	sleeves.append(Pump.crimp(RACK_CRIMP[0],rise))
	var tube := PackedVector3Array([RACK_CRIMP[0]+rise*22,RACK_CRIMP[0]+rise*Pump.CRIMP_LENGTH])
	for p:Vector3 in RACK_TUBE: tube.append(p)
	var port := RACK_IN_AXIS
	tube.append_array([RACK_IN+port*24,RACK_IN+port*18,RACK_IN-port*8])
	out.PSRackInlet = [K.tube(K.spline(tube,6),Mount.LINE_R,20,false),STEEL,.72]
	var nut := []
	_tube_nut(nut,RACK_IN,-port)
	out.PSRackNut = [K.merge(nut),STEEL,.72]
	out.PSSwages = [K.merge(sleeves),Color("#aaa598"),.75]


static func core_basis() -> Basis:
	return Basis(X,PLUMB*cos(LEAN)+REARWARD*sin(LEAN),REARWARD*cos(LEAN)-PLUMB*sin(LEAN))


static func in_core(p:Vector3) -> Vector3:
	return CORE+core_basis()*p


## Point at a height and a station of the car.
static func in_car(x:float,height:float,station:float) -> Vector3:
	return X*x+PLUMB*(height-381.0)+REARWARD*station


## One tube with a hairpin on the passenger side. Both ends leave on the driver's
## side: the lower one to the reservoir, the upper one from the gear.
static func cooler_path() -> PackedVector3Array:
	var mid := TUBE_DEPTH
	var r:float = (PASSES[1]-PASSES[0])*.5
	var path := PackedVector3Array()
	path.append(tail(0))
	path.append(in_core(Vector3(-STUB,PASSES[0],mid)))
	for i in range(1,17):
		var a := PI*i/16.0
		path.append(in_core(Vector3(-STUB-sin(a)*r,(PASSES[0]+PASSES[1])*.5-cos(a)*r,mid)))
	path.append(tail(1))
	return path


## End of the tube on the driver's side, where the hose butts against it.
static func tail(i:int,out:=0.0) -> Vector3:
	return in_core(Vector3(SIZE.x+TAIL+out,PASSES[i],TUBE_DEPTH))


static func _cooler(out:Dictionary) -> void:
	var fasteners := []
	var metal := [[K.tube(cooler_path(),COOL_R,28,true)]]
	# The hoses sit on turned-down ends with a bead.
	for i in 2:
		metal.append(F.turn([[BARB_R-1.1,-.5],[BARB_R,-.5],[BARB_R,BARB-9],[BARB_R+.9,BARB-7.6],[BARB_R+.9,BARB-6.6],[BARB_R,BARB-5],[BARB_R,BARB],[BARB_R-1.1,BARB],[BARB_R-1.1,-.5]],tail(i),_frame(X),24))
	# The gear's outlet elbow and the hose from it to the upper pass.
	var elbow := PackedVector3Array([RACK_OUT-RACK_OUT_AXIS*8,RACK_OUT+RACK_OUT_AXIS*3,RACK_OUT+RACK_OUT_AXIS*11,RACK_OUT+RACK_OUT_AXIS*18])
	for p:Vector3 in OUTLET: elbow.append(p)
	metal.append([K.tube(K.spline(elbow,6),Mount.LINE_R,20,false)])
	_tube_nut(fasteners,RACK_OUT,-RACK_OUT_AXIS)
	var drop:Vector3 = OUTLET[-2].direction_to(OUTLET[-1])
	var jumper := PackedVector3Array([tail(1,.2),tail(1,7),tail(1,15),tail(1,23)])
	for p:Vector3 in COOLER_HOSE: jumper.append(p)
	jumper.append_array([OUTLET[-1]+drop*8,OUTLET[-1],OUTLET[-1]-drop*7,OUTLET[-1]-drop*14])
	out.PSCoolerJumper = [K.tube(K.spline(jumper,6),Pump.HOSE_R,24,false),RUBBER,.06]
	_clamp(fasteners,tail(1,12),X)
	_clamp(fasteners,OUTLET[-1]-drop*7,drop)
	var back := _on_line(false,RETURN_REAR)+_on_line(false,0).direction_to(_on_line(false,1))*Pump.CRIMP_LENGTH
	var hose := PackedVector3Array([back-Z*18,back])
	for p:Vector3 in RETURN_REAR_HOSE: hose.append(p)
	hose.append_array([tail(0,23),tail(0,15),tail(0,7),tail(0,.2)])
	out.PSReservoirHose = [K.tube(K.spline(hose,6),Pump.HOSE_R,24,false),RUBBER,.06]
	_clamp(fasteners,tail(0,12),X)
	out.PSCoolerTubes = [K.merge(metal),Color("#b5b6b0"),.68]
	out.PSCoolerFittings = [K.merge(fasteners),Color("#a7a59b"),.72]
	# Punch both tube holes through each fin. Reuse the same stamping.
	var half := Vector2(SIZE.z,SIZE.y)*.5
	var holes := []
	for h:float in PASSES: holes.append(K.circle(COOL_R+.2,Vector2(half.x-TUBE_DEPTH,h-half.y),16))
	var fin := BlockHead._drilled(K.rounded_rect(SIZE.z,SIZE.y,2,3),holes,.5)
	var fins := []
	var axes := core_basis()
	var stand := Basis(-axes.z,axes.y,axes.x)
	for i in 77: fins.append(F.piece(fin,in_core(Vector3(.4+(SIZE.x-.8)*i/76.0,half.y,half.x)),stand))
	out.PSCoolerFins = [K.merge(fins),Color("#a3a59f"),.56]


static func _fold(line:Array,gauge:float) -> PackedVector2Array:
	var one := PackedVector2Array()
	var two := PackedVector2Array()
	for i in line.size():
		var along:Vector2 = line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
		one.append(line[i]-along.orthogonal()*gauge*.5)
		two.append(line[i]+along.orthogonal()*gauge*.5)
	two.reverse()
	one.append_array(two)
	if Geometry2D.is_polygon_clockwise(one): one.reverse()
	return one


## End plates of Fig. 21 and a sheet behind the core. Two ears go from its top edge over the
## front edge of the crossmember. PL 13-12 and 19-41 have two screws there, behind the cooler and
## reached from above. Folds, gauge and the places of the ears are hidden, so estimates.
static func _support(out:Dictionary) -> void:
	var axes := core_basis()
	var back := SIZE.z+.9
	var bracket := [F.piece(BlockHead._drilled(K.rounded_rect(SIZE.x+5.4,SIZE.y+4,3,3),[],1.4),in_core(Vector3(SIZE.x*.5,SIZE.y*.5+1,back)),axes)]
	var holes := []
	for h:float in PASSES: holes.append(K.circle(COOL_R+.2,Vector2(SIZE.z*.5-TUBE_DEPTH,h-SIZE.y*.5-2),16))
	var plate := BlockHead._drilled(K.rounded_rect(SIZE.z,SIZE.y+5,3,3),holes,1.4)
	for x:float in [-1.3,SIZE.x+1.3]:
		bracket.append(F.piece(plate,in_core(Vector3(x,SIZE.y*.5+2,SIZE.z*.5)),Basis(-axes.z,axes.y,axes.x)))
	# The ear in the car's upright section: up behind the core, over the edge, back along the top face.
	var foot := in_core(Vector3(0,SIZE.y-8,back+1.45))
	var station := foot.dot(REARWARD)
	var height := foot.dot(PLUMB)+381.0
	var rise := Vector2(tan(LEAN),1)
	var bend := Vector2(station,height)+rise*(BEAM_TOP+.8-height)
	var line := [Vector2(station,height)]
	for i in 7:
		var t := i/6.0
		line.append((bend-rise*8).lerp(bend,t).lerp(bend.lerp(bend+Vector2(8,0),t),t))
	line.append(Vector2(EAR_SCREW+11,BEAM_TOP+.8))
	var upright := Basis(REARWARD,PLUMB,-X)
	var section := _fold(line,1.4)
	var pad := BlockHead._drilled(K.rounded_rect(20,24,4,4),[K.circle(3.4,Vector2.ZERO,20)],1.4)
	var bolts := []
	for x:float in EARS:
		var at := in_car(CORE.x+x,0,0) # the section carries its own heights
		var short := section.duplicate()
		for i in short.size(): short[i].x=minf(short[i].x,EAR_SCREW-9.5)
		bracket.append(F.piece(K.extrude(short,24),at,upright))
		var seat := in_car(CORE.x+x,BEAM_TOP+.8,EAR_SCREW)
		bracket.append(F.piece(pad,seat,Basis(REARWARD,X,PLUMB)*Basis.IDENTITY))
		bolts.append(F.piece(Bolt.make(6,1,16,5,6.6),seat+PLUMB*.72,Basis(Quaternion(Y,-PLUMB))))
	out.PSCoolerBracket = [K.merge(bracket),Color("#4b4c4e"),.47]
	out.PSCoolerBolts = [K.merge(bolts),STEEL,.74]


## World takeoff in the unmirrored build frame, metres.
static func offset(id:String,t:float) -> Vector3:
	var shift := Mount.Collar.collar_offset(t)
	if id=="ChargePipes" or id.begins_with("HotPipe"):
		# Release the pipe from the spigots and the two vertical studs.
		var distance := .12 if id=="HotPipeNuts" else .06
		return Y*(shift.y-.06*smoothstep(0,.011,t)-distance*smoothstep(0,.09,t))
	if id in ["PSPressureTube","PSLineFittings","PSReturnHose","PSPressureHose","PSLineRetainer","PSHoseTies","PSRetainerBolt"]:
		return Vector3(0,-.018,-.061)*smoothstep(0,.01,t)-Z*.24*t
	# The two screws come up out of the crossmember, then the cooler goes forward and down.
	# The ends at the steering gear stay behind.
	if id=="PSCoolerBolts": return PLUMB*.06*smoothstep(0,.02,t)
	if id.begins_with("PSCooler"): shift += Vector3(0,-.05,-.02)*smoothstep(.01,.18,t)
	if id in ["PSRackInlet","PSRackNut"]: shift += Z*(.05*smoothstep(0,.01,t)+.08*smoothstep(.01,.18,t))
	return shift


static func build() -> Dictionary:
	var out := {}
	_lines(out)
	_cooler(out)
	_support(out)
	return out
