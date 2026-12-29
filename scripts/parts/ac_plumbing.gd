## 2004 PL EDV pp. 299–300. VIN S procedures 24 Figs. 5, 21, 23, 28.
## The large line returns vapor through the mid-line block. The two
## liquid sections meet the receiver. No low-side accumulator on the 2.4.
## Fig. 28 shows the suction hose looping across the front of the engine and
## back to the compressor. The lines follow four engine bay photos of stock
## cars within 1-4 mm across the picture. The runs behind the engine mount and
## from the compressor to the front of the loop are hidden there and routed
## clear of the other parts.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const H = preload("res://scripts/parts/ac_fittings.gd")
const C = preload("res://scripts/parts/ac_cores.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const UP_LOCAL := Vector3(0,1,0)
static var UP := CarFit.LEVEL.y
static var REAR := CarFit.LEVEL.z
## Joint of the return line: middle of the tube in the plane of the joint, its
## axis and its stud (two photos of one car and one of another, 2 mm).
static var MID := H.car(-397,349.8,-107)
static var AXIS := H.car(.215,.045,-.9756).normalized()
static var MID_STUD := MID+(H.car(11.4,16,2.9)-AXIS*AXIS.dot(H.car(11.4,16,2.9))).normalized()*19.7
const JUMPER := Vector3(-145,-14,-318)
const TX_FACE := 36.15
const REAR_PAD := 11.0
const PAD := 13.5
## Level car coordinates of the tubes: corners between the straight runs and the
## bend at each. The runs beside the strut and along the front come from three
## photos seen from the front and from both sides (1-3 mm for the liquid and
## return line, 5 mm for the suction line, which differs that much between cars).
const SUCTION := [Vector3(-385.6,353.4,-159.7),Vector3(-325.3,317.9,-217.8),Vector3(-299.8,287.2,-292.7),Vector3(-266.7,264.4,-325.7)]
const SUCTION_BENDS := [26,70,34,37]
## Suction hose. The depth of its left end follows the crimp in 00-engine-out/07,
## its hidden return run is fitted between the fan and the engine.
const LOOP := [Vector3(-163,284,-313.5),Vector3(-119,287.5,-310.5),Vector3(-76.3,276.1,-299.7),Vector3(-38.6,264.5,-289.3),Vector3(-1.6,249.1,-281.2),
	Vector3(32.9,232.7,-277.6),Vector3(61.9,215.1,-274.4),Vector3(86.4,197.8,-272.7),Vector3(101.1,179.8,-272.3),Vector3(107.5,161,-275),Vector3(101,146.5,-279),Vector3(84,135,-282),
	Vector3(62,124,-284),Vector3(35,114,-285),Vector3(5,105,-285),Vector3(-26,96,-284),Vector3(-59,88,-282),Vector3(-92,80,-280)]
const LOOP_END := [Vector3(-113,75,-278.6),Vector3(-135,70,-275.5),Vector3(-163,66,-267),Vector3(-182,64.8,-255.5),Vector3(-192.5,63,-244.5)]
const LIQUID := [Vector3(-408.5,362,-175.8),Vector3(-401,332.1,-185.5)]
const LIQUID_BENDS := [18,22]
const LIQUID_CRIMP := Vector3(-395.2,304,-195.7)
const RETURN := [Vector3(-415.6,336.2,-14.5),Vector3(-402,349,38.3),Vector3(-375,338,41.8)]
const RETURN_BENDS := [120,22]
const RETURN_REAR := [Vector3(-300,287,166),Vector3(-258,283,193),Vector3(-222,269,228),Vector3(-190,245,262),Vector3(-166,209,292),Vector3(-151,180,315),Vector3(-146,161,330)]
const FEED := [Vector3(-429.6,360.8,-82.1),Vector3(-423.3,360.6,58.6),Vector3(-382,341.8,66)]
const FEED_BENDS := [16,20]
const FEED_REAR := [Vector3(-303,278,180),Vector3(-269,268,213),Vector3(-234,252,246),Vector3(-201,222,276),Vector3(-170,181,304),Vector3(-150,137,326)]


## Bends of the two hoses that end on the condenser.
const DISCHARGE := [[Vector3(-145,-90,-316),Vector3(-149,-104,-303),Vector3(-176,-107,-293)],[Vector3(-214,-107,-291),Vector3(-244,-88,-291),Vector3(-240,-58,-330)]]
static var LIQUID_HOSE := [[H.car(-378,245,-214),H.car(-370,216,-226),H.car(-357,187,-243)],
	[H.car(-349,169,-253),H.car(-338,150,-280),H.car(-318,142,-302)]]


static func _car(points:Array) -> PackedVector3Array:
	var out:=PackedVector3Array()
	for p:Vector3 in points: out.append(H.car(p.x,p.y,p.z))
	return out


## Straight runs joined by round bends, as a tube bender leaves them.
static func _bent(points:Array,radii:Array) -> PackedVector3Array:
	var path:=PackedVector3Array([points[0]])
	for i in range(1,points.size()-1):
		var v:Vector3=points[i]
		var a:=v.direction_to(points[i-1])
		var b:=v.direction_to(points[i+1])
		var turn:=PI-a.angle_to(b)
		if turn<.01: continue
		var reach:=minf(radii[i-1]*tan(turn*.5),.49*minf(v.distance_to(points[i-1]),v.distance_to(points[i+1])))
		var c:=v+(a+b).normalized()*(reach/sin(turn*.5))
		var p:=v+a*reach-c
		var q:=v+b*reach-c
		var steps:=maxi(4,int(ceil(turn*p.length()/3.0)))
		for k in steps+1:
			var s:=float(k)/steps
			path.append(c+(p*sin((1-s)*turn)+q*sin(s*turn))/sin(turn))
	path.append(points[-1])
	return path


## Hidden run from beside the strut down to the evaporator.
static func _sink(path:PackedVector3Array,rear:Array,last:Vector3) -> void:
	var v:=_car(rear)
	v.append(last)
	var on:=v[0].direction_to(v[1])
	K.append_bend(path,path[-1]+path[-2].direction_to(path[-1])*28,v[0]-on*48,v[0])
	var rest:=K.spline(v,6)
	for i in range(1,rest.size()): path.append(rest[i])


static func _tube(dst:Array,path:PackedVector3Array,r:float) -> void:
	dst.append(F.piece(K.tube(path,r,20,false)))


## Flexible spans terminate on the rigid-line tangents. Recess the reduced
## rubber under each crimp so the sleeve never floats off the tube.
static func _hose(parts:Array,metal:Array,p:Vector3,a:Vector3,q:Vector3,b:Vector3,
		r:float,jacket:float,middle:Array) -> void:
	var path:=PackedVector3Array([p,p+a*29])
	for bend in middle:
		K.append_bend(path,bend[0],bend[1],bend[2])
	K.append_bend(path,path[-1]+(path[-1]-path[-2]).normalized()*32,q+b*66,q+b*29)
	path.append(q)
	_tube(parts,path,jacket)
	H.crimp(metal,p,-a,r,jacket)
	H.crimp(metal,q,-b,r,jacket)


## 5290243AB. Mid-line block to the crossmember bracket, across the front of
## the engine and back to the suction pad on the compressor.
static func _suction(out:Dictionary) -> void:
	var tube:=[]
	var flex:=[]
	H.joint_plate(tube,MID,AXIS,MID_STUD)
	var loop:=K.spline(_car(LOOP),6)
	var corners:=[MID+AXIS*(H.JOINT_PLATE+.5)]
	corners.append_array(_car(SUCTION))
	corners.append(loop[0]+loop[1].direction_to(loop[0])*22)
	corners.append(loop[0])
	_tube(tube,_bent(corners,SUCTION_BENDS+[60]),7.95)
	_tube(flex,loop,14)
	H.crimp(tube,loop[0],loop[1].direction_to(loop[0]),7.95,14,44)
	H.crimp(tube,loop[-1],loop[-2].direction_to(loop[-1]),7.95,14,44)
	var p:=Accessories.ac_port(true)
	var n:=Accessories.ac_axis(true)
	H.pad(tube,p,n,Accessories.ac_stud(true),9,true)
	var v:=PackedVector3Array([loop[-1]])
	v.append_array(_car(LOOP_END))
	v.append(p+n*30)
	v.append(p+n*22)
	v.append(p+n*PAD)
	v.append(p+n*12)
	_tube(tube,K.spline(v,6),7.95)
	H.put(out,"ACSuctionTube",tube,H.AL,.73)
	H.put(out,"ACSuctionHose",flex,H.RUBBER,.04)
	_bracket(out)


## 5083131AA. Rubber-lined band around the tube. Its strap steps up onto the
## sloping cross brace beside the headlamp and takes one M6 screw.
const BRACKET := Vector3(-291.8,281.6,-300.8)
const BRACE_SCREW := Vector3(-299.6,317,-356)
const BRACE_NORMAL := Vector3(.387,.922,0)
static func _bracket(out:Dictionary) -> void:
	var support:=[]
	var c:=H.car(BRACKET.x,BRACKET.y,BRACKET.z)
	var turn:=H.frame(CarFit.LEVEL*Vector3(SUCTION[3]-SUCTION[2]).normalized())
	support.append(F.turn([[8.05,-8],[11.2,-8],[11.2,8],[8.05,8],[8.05,-8]],c,turn))
	support.append(F.turn([[11.2,-8.6],[12.6,-8.6],[12.6,8.6],[11.2,8.6],[11.2,-8.6]],c,turn))
	var up:=(CarFit.LEVEL*BRACE_NORMAL).normalized()
	var seat:=H.car(BRACE_SCREW.x,BRACE_SCREW.y,BRACE_SCREW.z)
	var way:=(c-seat)-up*up.dot(c-seat)
	way=way.normalized()
	# Flat end on the brace, then the leg down to the band.
	var flat:=BlockHead._drilled(K.rounded_rect(40,17,3),[K.circle(3.3,Vector2(-7,0),16)],1.6)
	support.append(F.piece(flat,seat+way*7+up*.8,Basis(way,up.cross(way),up)))
	var knee:=seat+way*26.4+up*.8
	var leg:=knee.direction_to(c)
	var reach:=knee.distance_to(c)-12.0
	var face:=(up-leg*up.dot(leg)).normalized()
	support.append(F.piece(K.extrude(K.rounded_rect(reach,17,1),1.6),knee+leg*reach*.5,Basis(leg,face.cross(leg),face)))
	H.screw(support,seat+up*1.6,up,12)
	H.put(out,"ACPipeBracket",support,H.STEEL,.64)


## 5058018AC short jumper and 5290214AB discharge hose to the
## lower condenser fitting. The joint uses a single captured stud.
static func _discharge(out:Dictionary) -> void:
	var jump:=[]
	var tube:=[]
	var flex:=[]
	var p:=Accessories.ac_port(false)
	var n:=Accessories.ac_axis(false)
	H.pad(jump,p,n,Accessories.ac_stud(false),7,true)
	var path:=PackedVector3Array([p+n*PAD])
	K.append_bend(path,path[-1]+n*24,Vector3(-185,17,-300),Vector3(-160,17,-310))
	K.append_bend(path,Vector3(-150,17,-312),JUMPER+Y*36,JUMPER+Y*10)
	_tube(jump,path,6.45)
	var socket:=BlockHead._drilled(K.rounded_rect(33,20,4),[K.circle(7,Vector2(-7.5,0))],9.9)
	jump.append(F.piece(socket,JUMPER+X*7.5+Y*5.05,Basis(X,-Z,Y)))
	jump.append(F.turn([[0,0],[3.7,0],[3.7,17],[3.05,18],[0,18]],JUMPER+X*17,H.frame(-Y)))
	H.pad(tube,JUMPER,-Y,JUMPER+X*17,7,true)
	var a:=JUMPER-Y*27
	_tube(tube,PackedVector3Array([JUMPER-Y*PAD,a]),6.45)
	var fit:=CarFit.FRONT*C.COND_IN
	var out_way:=CarFit.FRONT.basis.z
	var b:=fit+out_way*40
	_hose(flex,tube,a,-Y,b,out_way,6.45,10.3,DISCHARGE)
	_tube(tube,PackedVector3Array([b,fit+out_way*PAD]),6.45)
	H.pad(tube,fit,out_way,CarFit.FRONT*C.COND_IN_BOLT,7.5)
	H.put(out,"ACDischargeJumper",jump,H.AL,.73)
	H.put(out,"ACDischargeTube",tube,H.AL,.73)
	H.put(out,"ACDischargeHose",flex,H.RUBBER,.04)


## 5015342AB. Upper condenser outlet to the inlet block on the drier lid.
static func _liquid(out:Dictionary,caps:Array) -> void:
	var tube:=[]
	var flex:=[]
	var fit:=CarFit.FRONT*C.COND_OUT
	var way:=CarFit.FRONT.basis.z
	H.pad(tube,fit,way,CarFit.FRONT*C.COND_OUT_BOLT,5.7)
	var start:=H.INLET+UP*H.PIPE
	var crimp:=H.car(LIQUID_CRIMP.x,LIQUID_CRIMP.y,LIQUID_CRIMP.z)
	var corners:=[start]
	corners.append_array(_car(LIQUID))
	corners.append(crimp)
	var side:=start.direction_to(corners[1])
	corners[0]=start+side*6
	H.side_block(tube,H.INLET,UP,H.INLET_SCREW,side,5.6,5.05)
	_tube(tube,_bent(corners,LIQUID_BENDS),5.05)
	H.port(tube,caps,H.INLET+UP*(H.BLOCK-.2),true,CarFit.LEVEL)
	var down:=(CarFit.LEVEL*Vector3(.30,-.90,-.32)).normalized()
	var a:=fit+way*46
	_tube(tube,PackedVector3Array([a,fit+way*PAD]),5.05)
	_hose(flex,tube,crimp,down,a,way,5.05,8.15,LIQUID_HOSE)
	H.put(out,"ACLiquidTube",tube,H.AL,.73)
	H.put(out,"ACLiquidHose",flex,H.RUBBER,.04)


## 5015344AD. Common tapping plate at the TXV and parallel tubes
## retained together beside the strut tower. Liquid outboard, return inboard.
static func _rear(out:Dictionary,caps:Array) -> void:
	var metal:=[]
	var clip:=[]
	var away:=CarFit.EVAP.basis.z
	var liquid:=CarFit.EVAP*C.EVAP_IN-away*(TX_FACE+REAR_PAD)
	var gas:=CarFit.EVAP*C.EVAP_OUT-away*(TX_FACE+REAR_PAD)
	var start:=H.OUTLET+UP*H.PIPE
	var corners:=[start]
	corners.append_array(_car(FEED))
	var side:=start.direction_to(corners[1])
	corners[0]=start+side*6
	H.side_block(metal,H.OUTLET,UP,H.OUTLET_SCREW,side,5.6,5.05)
	var feed:=_bent(corners,FEED_BENDS)
	_sink(feed,FEED_REAR,liquid)
	_tube(metal,feed,5.05)
	H.joint_block(metal,MID,AXIS,MID_STUD)
	corners=[MID-AXIS*8.0]
	corners.append_array(_car(RETURN))
	var back:=_bent(corners,RETURN_BENDS)
	var bare:=back.size()
	_sink(back,RETURN_REAR,gas)
	_tube(metal,back,8.05)
	# Low side service port on the return tube, leaning back.
	var lean:=CarFit.LEVEL*Basis(Quaternion(Y,Vector3(-.02,.98,.19).normalized()))
	H.port(metal,caps,H.car(-411.3,340.6,1)+lean.y*7.4,false,lean,15.0)
	# Moulded clip that ties the pair together: a sleeve on the thin tube, a band round the thick one.
	var thin:=H.car(-425.9,360.7,-10)
	var thick:=H.car(-412,339.7,-11)
	var across:=thin.direction_to(thick)
	clip.append(F.turn([[5.1,-8],[8.4,-8],[8.4,8],[5.1,8],[5.1,-8]],thin,H.frame(REAR),28))
	clip.append(F.turn([[8.1,-3.2],[9.5,-3.2],[9.5,3.2],[8.1,3.2],[8.1,-3.2]],thick,H.frame((CarFit.LEVEL*Vector3(-.1,-.07,1)).normalized()),28))
	var gap:=thin.distance_to(thick)-8.4-9.5
	clip.append(F.piece(K.extrude(K.rounded_rect(gap+2.4,8,1.2),6),thin+across*(8.4+gap*.5),Basis(across,REAR.cross(across),REAR)))
	# Foam sleeve from the bend on, seen in 00-engine-out/07. Its rear end is out of sight there.
	var wrap:=PackedVector3Array()
	for i in range(bare-6,bare+10): wrap.append(back[i])
	var foam:=[F.piece(K.tube(wrap,9.4,20,false))]
	var first:=wrap[0].direction_to(wrap[1])
	foam.append(F.turn([[8.1,-1],[10.8,-1],[10.8,9],[8.1,9],[8.1,-1]],wrap[0],H.frame(first),24))
	H.put(out,"ACLineClip",clip,H.RUBBER,.03)
	H.put(out,"ACLineFoam",foam,H.RUBBER,.02)

	var c:=(liquid+gas)*.5
	var plate:=BlockHead._drilled(K.rounded_rect(22,48,5),[K.circle(8.3,Vector2(0,13)),
		K.circle(5.3,Vector2(0,-13)),K.circle(3.25)],REAR_PAD-.1)
	metal.append(F.piece(plate,c+away*5.45,CarFit.LEVEL))
	H.screw(metal,c,-away,21)
	for row in [[liquid,5.35],[gas,8.13]]:
		var r:float=row[1]
		metal.append(F.turn([[r-1,0],[r,0],[r,14],[r-.6,15],[r-1,15],[r-1,0]],row[0],H.frame(away)))
	H.put(out,"ACRearPair",metal,H.AL,.74)
	H.put(out,"ACServiceCaps",caps,H.RUBBER,.03)


## The HVAC case is shown only at the condensate outlet. Keep this open
## drain distinct from the two sealed refrigerant passages above it.
static func _drain(out:Dictionary) -> void:
	var base:=C.EVAP-Y*137
	var outlet:=base+X*95-Z*35
	var pan:=[F.plate(246,70,3,3,base-Y*9.5,F.FLAT)]
	var front:=BlockHead._drilled(K.rounded_rect(246,22,2),[K.circle(5,Vector2(95,0))],3)
	pan.append(F.piece(front,base-Z*33.5))
	pan.append(F.plate(246,22,2,3,base+Z*33.5))
	for side in [-1,1]: pan.append(F.plate(3,22,1,64,base+X*121.5*side))
	pan.append(F.turn([[5,0],[7,0],[7,26],[7.7,27],[7,29],[5,29],[5,0]],outlet,H.frame(-Z)))
	var spout:=PackedVector3Array([outlet-Z*30.15,outlet-Z*40])
	K.append_bend(spout,spout[-1]-Z*20,outlet-Z*63-Y*4,outlet-Z*63-Y*20)
	spout.append(outlet-Z*63-Y*38)
	var boot:=[F.turn([[8,0],[10,0],[11,2],[11,5],[9,6],[9,18],[5,18],[5,17],[8,17],[8,0]],
		outlet-Z*12.15,H.frame(-Z))]
	_tube(boot,spout,9)
	_tube(boot,spout,5)
	boot.append(F.turn([[5,0],[9,0],[9,1],[5,1],[5,0]],spout[-1],H.frame(-Y)))
	out["ACEvaporatorTray"]=[K.merge(pan),H.RUBBER,.09,C.REAR_PULL]
	out["ACDrainElbow"]=[K.merge(boot),H.RUBBER,.04,C.REAR_PULL]


static func group_for(id:String) -> StringName:
	if id.begins_with("ACCondenser") or id.begins_with("ACEvaporator") or id.begins_with("ACReceiver"):
		return &"ac_cores"
	if id in ["ACExpansionValve","ACLowSwitch","ACLowSocket","ACDrainElbow"]:
		return &"ac_cores"
	return &"ac_lines"


## Full-engine display offsets in metres. First unplug the two front
## necks and lift the suction pad along its stud. Then take the line
## bundle around the belt before the steering hoses and mount spread.
## In close-ups InspectionSpread separates the individual components.
static func travel(id:StringName,offset:Vector3,t:float) -> Vector3:
	if id.begins_with("ACDischarge"): return Vector3.ZERO
	if id.begins_with("ACCondenser"):
		# Clear the shared stack before the radiator pulls off both hoses.
		return offset*(.15*smoothstep(0,.003,t)+.85*smoothstep(0,.044,t))
	var first:=t
	# The line bundle leaves before the upper strut slides through its space.
	t=maxf(t,.041*smoothstep(0,.0005,t))
	if id in [&"ACRearPair",&"ACLineClip",&"ACLineFoam",&"ACServiceCaps"]:
		# The pair lies between the strut and its tower on the body. It passes
		# out under the tower, dips below the tower's rear arm and rises after that.
		var side:=maxf(.13*smoothstep(0,.0005,first)+.125*smoothstep(.0004,.0014,first),.29*smoothstep(.021,.077,first))
		return Accessories.ac_axis(true)*.0355*smoothstep(.0014,.004,first) \
			+Vector3(-side,-.030*smoothstep(.036,.046,first)*(1.0-smoothstep(.066,.12,first)),-.135*smoothstep(.021,.072,first))+offset*first
	var lift:=Accessories.ac_axis(true)*.0355*smoothstep(.003,.021,t)
	var clear:=Vector3(-.29*smoothstep(.021,.077,t),0,-.135*smoothstep(.021,.072,t))
	return lift+clear+offset*t


static func build() -> Dictionary:
	var out:=C.build()
	H.expansion(out,C)
	H.receiver(out)
	_suction(out)
	_discharge(out)
	var caps:=[]
	_liquid(out,caps)
	_rear(out,caps)
	_drain(out)
	return out
