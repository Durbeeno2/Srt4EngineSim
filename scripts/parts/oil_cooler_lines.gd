## EDV coolant-to-oil heat exchanger. PL 9-153 Figs.118–119, Mopar
## 4884303AC / 4884297AE and MPx cooler items 17–23. The two cooler
## nipples are 5/8". Hose bends and the upper/lower pairing are fitted
## to the installed view. Flare and clamp sizes are not service data.
extends RefCounted

const Heater = preload("res://scripts/parts/heater_tubes.gd")
const Stack = preload("res://scripts/parts/oil_stack.gd")
const Flex = preload("res://scripts/parts/hose_flex.gd")
const PORT := Vector3(-73.4,112,84)
const SUPPLY := Vector3(20,-8,151)
const RETURN := Vector3(51,-14,151)
const JUMP := Vector3(203,149,131)
const KEYS := ["OilCoolerUnion","OilCoolerFlare"]
const MM := MeshKit.MM


static func _cooler_tip(supply:bool) -> Vector3:
	var tap:Vector2=Stack.PORTS[1 if supply else 0]
	return Stack.SEAT+Vector3(70.8,tap.y,-tap.x)


static func _supply() -> PackedVector3Array:
	var a:=PackedVector3Array([PORT+Vector3.BACK*12,PORT+Vector3.BACK*32])
	MeshKit.append_bend(a,Vector3(-73.4,112,151),Vector3(-73.4,93,154),Vector3(-63,64,154))
	MeshKit.append_bend(a,Vector3(-44,11,154),Vector3(20,53,151),SUPPLY+Vector3.UP*31)
	a.append(SUPPLY+Vector3.UP*29)
	a.append(SUPPLY)
	return a


static func _return() -> PackedVector3Array:
	var a:=PackedVector3Array([RETURN,RETURN+Vector3.UP*29,RETURN+Vector3.UP*31])
	MeshKit.append_bend(a,Vector3(51,70,151),Vector3(55,118,130),Vector3(91,135,114))
	var leg:=Heater.OIL_AXIS
	MeshKit.append_bend(a,Vector3(114,146,103),Vector3(168,103,148),JUMP+leg*30)
	a.append(JUMP+leg*28)
	a.append(JUMP)
	return a


## Rubber elbows jog behind the filter flange then turn up on the
## block side of the intermediate shaft. Both follow Fig. 118.
static func _hose(supply:bool) -> PackedVector3Array:
	var base:=_cooler_tip(supply)
	var tip:=SUPPLY if supply else RETURN
	var a:=PackedVector3Array([base-Vector3.RIGHT*21,base-Vector3.RIGHT*12,
		base-Vector3.RIGHT*8,base-Vector3.RIGHT*6,base,base+Vector3.RIGHT*2])
	if supply:
		MeshKit.append_bend(a,Vector3(22,-113,223),Vector3(20,-104,214),Vector3(20,-91,187))
		MeshKit.append_bend(a,Vector3(20,-81,166),Vector3(20,-66,151),tip-Vector3.UP*30)
	else:
		MeshKit.append_bend(a,Vector3(48,-163,223),Vector3(60,-153,223),Vector3(60,-115,220))
		MeshKit.append_bend(a,Vector3(60,-88,218),Vector3(53,-87,151),tip-Vector3.UP*30)
	a.append(tip-Vector3.UP*28)
	a.append(tip)
	a.append(tip+Vector3.UP*21)
	return a


static func _jumper() -> PackedVector3Array:
	var d:=Heater.OIL_AXIS
	var tip:=Heater.OIL_ROOT+d*38
	var a:=PackedVector3Array([JUMP+d*21,JUMP,JUMP-d*2])
	MeshKit.append_bend(a,JUMP-d*25+Vector3.RIGHT*8,tip+d*10+Vector3.RIGHT*5,tip)
	a.append(tip-d*2)
	a.append(tip-d*19)
	return a


## Path centre lines, in working flow order including the ends hidden
## under the sleeves. Avoid doubling back at a clamped overlap.
static func supply_flow() -> PackedVector3Array:
	var route:=_supply()
	route.insert(0,PORT)
	var elbow:=_hose(true).slice(4,-2)
	elbow.reverse()
	route.append_array(elbow)
	return route


static func return_flow() -> PackedVector3Array:
	var route:=_hose(false).slice(4,-2)
	route.append_array(_return())
	route.append_array(_jumper().slice(2,-2))
	route.append(Heater.OIL_ROOT)
	return route


static func _pipe(path:PackedVector3Array,feed:bool) -> ArrayMesh:
	var parts:=[[Heater.sleeve(path,6.35,5.4,5.4)]]
	var bead:=PackedVector2Array([Vector2(6.35,3),Vector2(7.16,4),Vector2(7.16,6),Vector2(6.35,7.5)])
	for end in [0,-1]:
		if feed and end==0: continue
		var d:=(path[1 if end==0 else -2]-path[end]).normalized()
		parts.append([MeshKit.lathe(bead,32),Transform3D(Basis(Quaternion(Vector3.UP,d)),path[end]*MM)])
	return MeshKit.merge(parts)


## 9-153 Fig.118 shows spring bands at all four visible hose ends.
static func _clamp(p:Vector3,d:Vector3,r:float,clock:Vector3) -> Array:
	var normal:=(clock-d*d.dot(clock)).normalized()
	var side:=d.cross(normal).normalized()
	var parts:=[[Valvetrain._annulus(r,r+.83,7)]]
	for sign_z in [-1,1]:
		var a:=Vector3(r+.35,sign_z*1.25,sign_z*2.1)
		var b:=a+Vector3(5.2,0,sign_z*1.7)
		var leg:=MeshKit.sweep(PackedVector3Array([a,b,b+Vector3(1.1,0,sign_z*1.25)]),
			PackedFloat32Array([1.3,1.35,1.4]),PackedFloat32Array([.56,.56,.56]),3,10)
		parts.append([leg])
	return [MeshKit.merge(parts),Transform3D(Basis(normal,d,-side),p*MM)]


static func _rubber(path:PackedVector3Array,jumper:bool) -> ArrayMesh:
	var bore:=PackedFloat32Array()
	bore.resize(path.size())
	bore.fill(7.37)
	if not jumper:
		bore[0]=9.04
		bore[1]=9.04
		bore[2]=9.04
		bore[3]=9.04
		bore[4]=9.04
		bore[5]=8.3
		bore[-1]=8.42
		bore[-2]=8.42
	var radius:=10.25 if jumper else 11.7
	var parts:=[[MeshKit.tube(path,radius,28,false)],[MeshKit.tube(path,bore,28,false)]]
	for end in [0,-1]:
		var d:=(path[1 if end==0 else -2]-path[end]).normalized()
		var edge:=PackedVector2Array([Vector2(bore[end],0),Vector2(radius,0)])
		parts.append([MeshKit.lathe(edge,28),Transform3D(Basis(Quaternion(Vector3.UP,d)),path[end]*MM)])
	return MeshKit.merge(parts)


static func build() -> Dictionary:
	var fitting:=TurboParts.line_joint(PORT,Vector3.BACK,6.35,false,true)
	var nodes:={
		"OilCoolerUnion":MeshKit.merge([fitting[0]]),
		"OilCoolerFlare":MeshKit.merge([fitting[1]]),
		"OilCoolerSupply":MeshKit.merge([[_pipe(_supply(),true)],fitting[2]]),
		"OilCoolerReturn":_pipe(_return(),false),
	}
	for prefix in ["OilCoolerSupply","OilCoolerReturn","OilCoolerJumper"]:
		var jumper:bool=prefix=="OilCoolerJumper"
		var a:=_jumper() if jumper else _hose(prefix=="OilCoolerSupply")
		nodes[prefix+("" if jumper else "Hose")]=_rubber(a,jumper)
		var clamps:=[]
		for end in [0,-1]:
			var d:=(a[1 if end==0 else -2]-a[end]).normalized()
			clamps.append(_clamp(a[end]+d*6,d,10.35 if jumper else 11.8,Vector3.BACK))
		nodes[prefix+"Clamps"]=MeshKit.merge(clamps)
	for key in ["OilCoolerJumper","OilCoolerJumperClamps"]:
		nodes[key]=Flex.coupling(nodes[key],JUMP-Heater.OIL_AXIS*2,-Heater.OIL_AXIS,55)
	return nodes


static func tips(key:String) -> PackedVector3Array:
	var brass:=key=="OilCoolerUnion"
	return PackedVector3Array([PORT+Vector3(0,cos(PI/6)*12.8*(1.0 if brass else .87),5 if brass else 17)])


static func hint(key:String) -> Dictionary:
	# PL 11-13 Fig. 24, callouts 4–6 identify the cooler branch.
	if key=="OilCoolerUnion":
		return {"title":"Cooler supply fitting","detail":"Brass fitting at block • 41 N·m • PL 11-13"}
	return {"title":"Cooler tube flare nut","detail":"At block fitting • 31 N·m • PL 11-13"}


static func offset(key:String,t:float) -> Vector3:
	var early:=Vector3.BACK*.12*minf(t,.016)
	var feed:=Vector3.BACK*.039*smoothstep(.55,.88,t)+Vector3.UP*.024*smoothstep(.192,.263,t)
	var back:=early.lerp(Heater.withdrawal(t),smoothstep(.17,.33,t))
	back.x-=.018*(smoothstep(.53,.7,t)-smoothstep(.92,1,t))
	var clear:=smoothstep(.68,.866,t)
	var out:=Vector3(.012,.038,.028)*smoothstep(.82,.932,t)
	match key:
		"OilCoolerUnion": return Vector3.BACK*.021*smoothstep(.72,.94,t)
		"OilCoolerSupply","OilCoolerFlare":
			return early+feed+Vector3.BACK*(.007*smoothstep(.015,.105,t) if key=="OilCoolerFlare" else 0.0)
		"OilCoolerReturn": return back+Heater.OIL_AXIS*.029*clear+out+Vector3.BACK*.025*smoothstep(.86,1,t)
		"OilCoolerJumper","OilCoolerJumperClamps": return back+Heater.OIL_AXIS*.025*smoothstep(.897,1,t)
		_:
			# Leave the hard lines first, then draw off both cooler necks.
			var pull:=smoothstep(.035,.23,t)
			return Vector3(.075*t+.032*pull,-.68*t-.09*smoothstep(0,.035,t),.12*t)


static func flex(child:MeshInstance3D,t:float) -> void:
	if child.name.begins_with("OilCoolerJumper"):
		var early:=Vector3.BACK*.12*minf(t,.016)
		var delta:=(Heater.withdrawal(t)-early)*(1-smoothstep(.17,.33,t))
		delta.x+=.018*(smoothstep(.53,.7,t)-smoothstep(.92,1,t))
		Flex.pose(child,delta)
