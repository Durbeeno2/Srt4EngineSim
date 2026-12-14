## 2004 PL VIN S steering Figs. 13, 20–24, EDV 5290977AE and cooler
## 5272334AD product photo. See refs/30-charge-pipes/00 for the installed
## relationship to the pan and hot pipe. Port positions, tube bends, fin
## pitch and air dam profile are fitted in mm, not factory dimensions.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Pump = preload("res://scripts/parts/steering_pump_lines.gd")
const Mount = preload("res://scripts/parts/charge_mounts.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("#92918a")
const RUBBER := Color("#242629")
const RACK_IN := Vector3(323,-44,531)
const RACK_OUT := Vector3(282,-44,531)
const COOL_IN := Vector3(128,-96,420)
const COOL_OUT := Vector3(262,-166,412)
const CORE := Vector3(-44,-148,420)
const HALF := 82.0
const PITCH := 12.0
const COOL_R := 5.5
const PAD_Y := -176.0
const SCREW_Z := 461.0
const SCREW_SPAN := 54.0


static func _frame(axis:Vector3) -> Basis:
	return Basis(Quaternion(Y,axis))


static func _swage(out:Array,at:Vector3,axis:Vector3) -> void:
	# Axis points from rubber to steel. Three compression bands and
	# a reduced neck sit over the two dissimilar outside diameters.
	out.append(F.turn([[8.1,-16],[9.5,-16],[10,-15],[10,-13],[9.3,-12],[9.3,-10],
		[10,-9],[10,-7],[9.3,-6],[9.3,-4],[10,-3],[10,-1],[9.3,0],[9.3,2],
		[7.2,4],[6.4,4],[6.4,7],[5.1,7],[5.1,0],[8.1,0],[8.1,-16]],at,_frame(axis),24))


static func _clamp(out:Array,at:Vector3,axis:Vector3) -> void:
	var b := _frame(axis)
	out.append(F.turn([[8.1,-4],[8.92,-4],[8.92,4],[8.1,4],[8.1,-4]],at,b,24))
	out.append(F.plate(12,7.7,1.4,3.9,at+b.z*10.6,b))
	var p := at+b.z*10.85
	out.append(F.turn([[0,-8],[2.1,-8],[2.1,7],[0,7]],p,b*_frame(X),12))
	out.append(F.turn([[0,6],[3.4,6],[3.4,9.6],[0,9.6]],p,b*_frame(X),6))


static func _tube_nut(out:Array,at:Vector3) -> void:
	# Both steel fittings terminate at the rack valve face.
	out.append(F.turn([[5.12,-19],[6.8,-19],[6.8,-16],[7.6,-15],[7.6,0],
		[6.7,1],[6.7,9],[6,10],[5.12,10],[5.12,-19]],at,_frame(Z),24))
	out.append(F.turn([[7.7,-15],[9.8,-15],[11,-14],[11,-3],[9.8,-2],
		[7.7,-2],[7.7,-15]],at,_frame(Z),6))
	for i in 6:
		out.append(F.turn([[6.65,0],[7.3,.53],[6.65,1.12]],at+Z*(1.2+1.25*i),_frame(Z),20))


## The two paths start at the lower compression collars and run through
## both rubber saddles without a spline bowing between the fasteners.
static func hard_line(pressure:bool) -> PackedVector3Array:
	var start := Pump.PRESSURE_END if pressure else Pump.RETURN_END
	var cx := Mount.PRESSURE_X if pressure else Mount.RETURN_X
	var path := PackedVector3Array([start,start-Y*9])
	var front := Vector3(start.x+32,-145,start.z)
	K.append_bend(path,start-Y*20,front-X*19,front)
	var corner := Vector3(cx-62,front.y,front.z)
	path.append(corner)
	var leg := Vector3(cx,Mount.LINE_Y,-123)
	K.append_bend(path,corner+X*42,leg-Z*55,leg)
	path.append(Vector3(cx,Mount.LINE_Y,114))
	return path


static func _lines(out:Dictionary,fasteners:Array) -> void:
	var sleeves := []
	for pressure in [true,false]:
		var line := hard_line(pressure)
		out["PSPressureLine" if pressure else "PSReturnLine"] = [K.tube(line,Mount.LINE_R,20,false),STEEL,.72]
		_swage(sleeves,line[0],-Y)
		_swage(sleeves,line[-1],-Z)
		var hose := PackedVector3Array([line[-1],line[-1]+Z*32])
		if pressure:
			var end := Vector3(315,-105,438)
			# Drop below the outboard return before crossing toward
			# the driver side, then rise clear of the differential guard.
			K.append_bend(hose,hose[-1]+Z*66,Vector3(Mount.PRESSURE_X,-203,202),Vector3(279,-203,256))
			K.append_bend(hose,hose[-1]+Vector3(31,0,54),end-Z*91,end-Z*30)
			hose.append(end)
			_swage(sleeves,end,Z)
			var tube := PackedVector3Array([end,end+Z*12])
			K.append_bend(tube,end+Z*43,RACK_IN-Z*62,RACK_IN-Z*26)
			tube.append(RACK_IN+10*Z)
			out.PSRackInlet = [K.tube(tube,Mount.LINE_R,20,false),STEEL,.72]
			var inlet_nut := []
			_tube_nut(inlet_nut,RACK_IN)
			out.PSRackNut = [K.merge(inlet_nut),STEEL,.72]
		else:
			var end := COOL_OUT-Z*18
			K.append_bend(hose,hose[-1]+Z*142,end-Z*86,end)
			hose.append(COOL_OUT+Z*18)
			_clamp(fasteners,COOL_OUT+Z*9,Z)
		out["PSRackHose" if pressure else "PSReservoirHose"] = [K.tube(hose,Pump.HOSE_R,24,false),RUBBER,.06]
	out.PSSwages = [K.merge(sleeves),Color("#aaa598"),.75]


## One continuous two-pass core, a hairpin at one end and staggered
## formed leads at the other. The high lead has a reflective jacket.
static func cooler_path() -> PackedVector3Array:
	var a := CORE-X*(HALF+12)
	var b := CORE+X*(HALF+9)
	var top := Vector3(a.x,COOL_IN.y,COOL_IN.z)
	var path := PackedVector3Array([COOL_IN,top])
	var r := (top.y-a.y-PITCH)*.5
	K.append_bend(path,top-X*r*1.333,a+Y*PITCH-X*r*1.333,a+Y*PITCH)
	path.append(b+Y*PITCH)
	K.append_bend(path,path[-1]+X*PITCH*1.333,b-Y*PITCH+X*PITCH*1.333,b-Y*PITCH)
	path.append(a-Y*PITCH)
	var low := a-Y*PITCH+Z*43
	K.append_bend(path,path[-1]-X*28,low-X*28,low)
	path.append(low+X*320)
	K.append_bend(path,path[-1]+X*46,COOL_OUT+Z*52,COOL_OUT+Z*27)
	path.append(COOL_OUT)
	return path


static func _cooler(out:Dictionary,fasteners:Array) -> void:
	var metal := [[K.tube(cooler_path(),COOL_R,24,false)]]
	for point:Vector3 in [COOL_IN,COOL_OUT]:
		metal.append(F.turn([[5.49,-6],[6.2,-5],[6.2,-3],[5.49,-2]],point,_frame(X if point==COOL_IN else -Z),24))
	var tail := RACK_OUT-Z*75
	metal.append([K.tube(PackedVector3Array([RACK_OUT+10*Z,tail]),5,20,false)])
	_tube_nut(fasteners,RACK_OUT)
	var jumper := PackedVector3Array([COOL_IN-X*18,COOL_IN+X*17])
	K.append_bend(jumper,jumper[-1]+X*80,tail-Z*46,tail-Z*13)
	jumper.append(tail+Z*22)
	_clamp(fasteners,COOL_IN-X*9,X)
	_clamp(fasteners,tail+Z*12,Z)
	out.PSCoolerTubes = [K.merge(metal),Color("#b5b6b0"),.68]
	out.PSCoolerJumper = [K.tube(jumper,Pump.HOSE_R,24,false),RUBBER,.06]
	var jacket := []
	for i in 19:
		jacket.append(F.turn([[5.6,0],[8.6,0],[9,.5],[8.65,1.2],[8.9,8.6],
			[9,9.4],[8.6,9.95],[5.6,9.95],[5.6,0]],COOL_IN-X*(226-i*10),_frame(X),16))
	out.PSCoolerShield = [K.merge(jacket),Color("#bfc0ba"),.6]
	# Punch both tube holes through each fin. Reuse the same stamping.
	var holes := [K.circle(COOL_R+.25,Vector2(0,PITCH),12),K.circle(COOL_R+.25,Vector2(0,-PITCH),12)]
	var fin := BlockHead._drilled(K.rounded_rect(35,48,3,3),holes,.56)
	var fins := []
	for i in 73:
		fins.append(F.piece(fin,CORE+X*((HALF-.4)*(i/36.0-1)),Basis(Y,PI/2)))
	out.PSCoolerFins = [K.merge(fins),Color("#414346"),.56]


## PL 19-41 Fig. 13. Bracket feet seat on the crossmember's upper
## surface. Only its local mounting flange is in this engine model.
static func _support(out:Dictionary) -> void:
	var bracket := [F.plate(164,36,3,2,CORE-Y*25,F.FLAT)]
	var screws := []
	var seats := []
	for sign_x in [-1,1]:
		var x:float = CORE.x+SCREW_SPAN*sign_x
		var c := Vector3(x,PAD_Y,SCREW_Z)
		var hole := [K.circle(3.55,Vector2(0,12),20)]
		var tab := BlockHead._drilled(K.rounded_rect(22,50,5),hole,2)
		bracket.append(F.piece(tab,c+Y-Z*12,F.FLAT))
		var pad := BlockHead._drilled(K.rounded_rect(35,34,5),[K.circle(3.4)],5)
		seats.append(F.piece(pad,c-Y*2.54,F.FLAT))
		screws.append(F.turn([[0,-11],[2.55,-11],[3,-10],[3,2.04],[7.3,2.04],
			[7.3,3.5],[5.6,4],[0,4]],c))
		screws.append(F.turn([[0,4],[5.8,4],[5.8,7.65],[5.15,8.15],[0,8.15]],c,Basis.IDENTITY,6))
	var front := CORE+Vector3(0,-44,-16)
	var dam := [F.plate(153,36,3,2,front)]
	for side in [-1,1]:
		dam.append(F.plate(2,36,1,14,front+Vector3(side*75,0,7)))
	for i in [-1,0,1]:
		dam.append(F.plate(35,3,1.4,1.7,front+Vector3(i*44,-8,-1.6)))
	out.PSCoolerBracket = [K.merge(bracket),Color("#4b4c4e"),.47]
	out.PSCoolerBolts = [K.merge(screws),STEEL,.74]
	out.PSCoolerSeats = [K.merge(seats),Color("#33363a"),.38]
	out.PSCoolerDam = [K.merge(dam),RUBBER,.08]


## World takeoff in the unmirrored build frame, metres.
static func offset(id:String,t:float) -> Vector3:
	var shift := Mount.Collar.collar_offset(t)
	if id=="ChargePipes" or id.begins_with("HotPipe"):
		# Release the pipe from the spigots and the two vertical studs.
		var distance := .12 if id=="HotPipeNuts" else .06
		return Y*(shift.y-.06*smoothstep(0,.011,t)-distance*smoothstep(0,.09,t))
	if id in ["PSPressureTube","PSLineFittings","PSReturnHose","PSPressureHose","PSLineRetainer","PSRetainerBolt"]:
		return Vector3(0,-.018,-.061)*smoothstep(0,.01,t)-Z*.24*t
	# The saddle eyes stay with the stud heads. Separate the cooler along
	# the straight hose end before moving the cradle farther aft.
	if id.begins_with("PSCooler") or id in ["PSRackInlet","PSRackNut"]:
		shift += Z*(.05*smoothstep(0,.01,t)+.08*smoothstep(.01,.18,t))
	return shift


static func build() -> Dictionary:
	var out := {}
	var hardware := []
	_lines(out,hardware)
	_cooler(out,hardware)
	_support(out)
	out.PSCoolerFittings = [K.merge(hardware),Color("#a7a59b"),.72]
	return out
