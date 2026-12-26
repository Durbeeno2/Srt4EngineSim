## 2004 PL EDV pp. 299–300. VIN S procedures 24 Figs. 5, 21, 23.
## The large line returns vapor through the mid-line block. The two
## liquid sections meet the receiver. No low-side accumulator on the 2.4.
## See refs/00-engine-bay/01,05,10 for shoulder bends and the two caps.
## Curves in mm are reconstructions between the measured model interfaces.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const H = preload("res://scripts/parts/ac_fittings.gd")
const C = preload("res://scripts/parts/ac_cores.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const MID := Vector3(-451,251,-81)
const JUMPER := Vector3(-143,-14,-331)
const TX_FACE := 36.15
const REAR_PAD := 11.0
const PAD := 13.5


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


## 5290243AB. Compressor suction inlet pad to crossmember tab and
## mid-line coupling, following the forward loop round the steering pump.
static func _suction(out:Dictionary) -> void:
	var tube:=[]
	var flex:=[]
	var p:=Accessories.ac_port(true)
	var n:=Accessories.ac_axis(true)
	H.pad(tube,p,n,Accessories.ac_stud(true),9,true)
	var v:=PackedVector3Array([p+n*PAD])
	var a:=Vector3(-288,23,-283)
	K.append_bend(v,v[-1]+n*26,a+Z*29,a)
	_tube(tube,v,8.55)
	var b:=Vector3(-339,206,-367)
	_hose(flex,tube,a,-Z,b,X,8.55,13.2,[
		[Vector3(-288,23,-353),Vector3(-278,55,-375),Vector3(-278,110,-375)]])
	v=PackedVector3Array([b])
	v.append(b-X*46)
	K.append_bend(v,b-X*70,Vector3(-383,211,-347),Vector3(-407,227,-275))
	K.append_bend(v,Vector3(-440,243,-176),MID-Z*96,MID-Z*PAD)
	_tube(tube,v,8.55)
	H.pad(tube,MID,-Z,MID+X*18,9,true)
	# 5083131AA, M6 crossmember fixing. Rubber seat around the tube.
	var support:=[]
	var at:=b-X*29
	var axis:=H.frame(X)
	support.append(F.turn([[8.9,-7],[11.25,-7],[11.25,7],[8.9,7],[8.9,-7]],at,axis))
	var tab:=BlockHead._drilled(K.rounded_rect(15,24,3),[K.circle(3.3,Vector2(0,4),16)],2.5)
	support.append(F.piece(tab,at-Z*23-Y*6,Basis(X,-Z,Y)))
	H.screw(support,at-Z*27-Y*4.75,Y,11)
	H.put(out,"ACSuctionTube",tube,H.AL,.73)
	H.put(out,"ACSuctionHose",flex,H.RUBBER,.04)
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
	K.append_bend(path,Vector3(-150,17,-315),JUMPER+Y*36,JUMPER+Y*10)
	_tube(jump,path,6.45)
	var socket:=BlockHead._drilled(K.rounded_rect(33,20,4),[K.circle(7,Vector2(-7.5,0))],9.9)
	jump.append(F.piece(socket,JUMPER+X*7.5+Y*5.05,Basis(X,-Z,Y)))
	jump.append(F.turn([[0,0],[3.7,0],[3.7,17],[3.05,18],[0,18]],JUMPER+X*17,H.frame(-Y)))
	H.pad(tube,JUMPER,-Y,JUMPER+X*17,7,true)
	var a:=JUMPER-Y*27
	_tube(tube,PackedVector3Array([JUMPER-Y*PAD,a]),6.45)
	var b:=C.COND_IN+Z*40
	_hose(flex,tube,a,-Y,b,Z,6.45,10.3,[
		[a-Y*56,Vector3(-139,-100,-348),Vector3(-206,-85,-352)],
		[Vector3(-273,-70,-356),Vector3(-364,-8,-346),Vector3(-370,14,-375)]])
	_tube(tube,PackedVector3Array([b,C.COND_IN+Z*PAD]),6.45)
	H.pad(tube,C.COND_IN,Z,C.COND_IN_BOLT,7.5)
	H.put(out,"ACDischargeJumper",jump,H.AL,.73)
	H.put(out,"ACDischargeTube",tube,H.AL,.73)
	H.put(out,"ACDischargeHose",flex,H.RUBBER,.04)


## 5015342AB. Upper condenser outlet to the inlet on the drier lid.
static func _liquid(out:Dictionary,caps:Array) -> void:
	var tube:=[]
	var flex:=[]
	H.pad(tube,C.COND_OUT,Z,C.COND_OUT_BOLT,5.7)
	var a:=Vector3(-427,149,-383)
	var v:=PackedVector3Array([C.COND_OUT+Z*PAD])
	K.append_bend(v,v[-1]+Z*52,a-Z*38,a)
	_tube(tube,v,5.05)
	var b:=Vector3(-526,222,-226)
	_hose(flex,tube,a,Z,b,-Z,5.05,8.15,[
		[a+Z*69,Vector3(-519,220,-317),Vector3(-525,222,-289)]])
	H.pad(tube,H.INLET,Y,H.INLET+X*18,5.6)
	v=PackedVector3Array([b])
	var high_port:=Vector3(-526,276,-182)
	K.append_bend(v,b+Z*34,Vector3(-526,270,-212),high_port)
	K.append_bend(v,Vector3(-526,279,-167),H.INLET+Y*29,H.INLET+Y*PAD)
	_tube(tube,v,5.05)
	H.port(tube,caps,high_port,true)
	H.put(out,"ACLiquidTube",tube,H.AL,.73)
	H.put(out,"ACLiquidHose",flex,H.RUBBER,.04)


## 5015344AD. Common tapping plate at the TXV and parallel tubes
## retained together along the dash. Liquid below, return above.
static func _rear(out:Dictionary,caps:Array) -> void:
	var metal:=[]


	H.pad(metal,H.OUTLET,Y,H.OUTLET-X*18,5.6)
	var liquid:=C.EVAP_IN-Z*(TX_FACE+REAR_PAD)
	var gas:=C.EVAP_OUT-Z*(TX_FACE+REAR_PAD)
	var v:=PackedVector3Array([H.OUTLET+Y*PAD])
	K.append_bend(v,v[-1]+Y*32,Vector3(-490,262,-88),Vector3(-478,262,-57))
	K.append_bend(v,Vector3(-453,262,8),Vector3(-479,227,207),Vector3(-434,221,249))
	K.append_bend(v,Vector3(-389,215,291),Vector3(-214,217,297),Vector3(-181,217,349))
	K.append_bend(v,Vector3(-160,217,382),liquid-Z*52,liquid)
	_tube(metal,v,5.05)
	var block:=BlockHead._drilled(K.rounded_rect(39,27,5),[K.circle(9,Vector2(-8,0))],13)
	metal.append(F.piece(block,MID+Z*6.6+X*8))
	metal.append(F.turn([[0,0],[3.7,0],[3.7,17],[3,18],[0,18]],MID+X*18,H.frame(-Z)))
	v=PackedVector3Array([MID+Z*13.1])
	K.append_bend(v,v[-1]+Z*75,Vector3(-454,244,209),Vector3(-413,243,239))
	K.append_bend(v,Vector3(-372,242,269),Vector3(-200,243,280),Vector3(-165,243,342))
	K.append_bend(v,Vector3(-146,243,376),gas-Z*60,gas)
	_tube(metal,v,8.05)
	H.port(metal,caps,MID+Z*8.65+Y*12.95,false)


	var c:=(liquid+gas)*.5
	var plate:=BlockHead._drilled(K.rounded_rect(22,48,5),[K.circle(8.3,Vector2(0,13)),
		K.circle(5.3,Vector2(0,-13)),K.circle(3.25)],REAR_PAD-.1)
	metal.append(F.piece(plate,c+Z*5.45))
	H.screw(metal,c,-Z,21)
	for row in [[liquid,5.35],[gas,8.13]]:
		var r:float=row[1]
		metal.append(F.turn([[r-1,0],[r,0],[r,14],[r-.6,15],[r-1,15],[r-1,0]],row[0],H.frame(Z)))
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
	# The line bundle leaves before the upper strut slides through its space.
	t=maxf(t,.041*smoothstep(0,.0005,t))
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
