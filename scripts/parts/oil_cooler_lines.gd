## Coolant lines of the oil cooler. PL 9 - 153 Figs. 118 and 119, Mopar 4884303AC (supply) and
## 4884297AE (return) with supply hose 4884308AA, return hose 4884396AB and jumper 4884299AA. Hoses, clamps, tubes and brackets are
## traced in 8W - 91 Fig. 16 together with 11 - 8 Fig. 11, within about 3 mm. The supply takes the
## upper nipple and leaves the block beside stud R8. The return takes the lower nipple,
## passes between the block and the turbocharger support and joins the heater return tube.
## The depth of the return tube's top is hidden in both views: it runs above the turbocharger's
## coolant feed as drawn (about 10 mm).
extends RefCounted

const Heater = preload("res://scripts/parts/heater_tubes.gd")
const Stack = preload("res://scripts/parts/oil_stack.gd")
const Flex = preload("res://scripts/parts/hose_flex.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const S = preload("res://scripts/parts/manifold_supports.gd")
const PORT := Vector3(-74,112.1,78.2)
## Upper ends of the two moulded hoses, at the edge of the rubber.
const SUPPLY := Vector3(17,-1,148.6)
const RETURN := Vector3(53.5,-20,144.2)
## Block side end of the elbow hose at the heater return tube.
const JUMP := Vector3(144.8,202.8,144.5)
const KEYS := ["OilCoolerUnion","OilCoolerFlare"]
const MM := MeshKit.MM
const SUPPLY_TUBE := [Vector3(17.2,-23,147.8),Vector3(17,-10,148.4),SUPPLY,Vector3(18.6,12,144.2),Vector3(18.2,30,142.4),Vector3(18.2,48,141.4),Vector3(20,66,143.6),
	Vector3(23.3,81,149.6),Vector3(25.6,91,156.2),Vector3(23.2,99.5,161.2),Vector3(16,103.8,163.4),Vector3(4,107,164.4),Vector3(-12,109.2,161),Vector3(-31,110.8,147.5),
	Vector3(-50,111.8,129.5),Vector3(-65,112.1,114.5),Vector3(-72,112.1,104.5),Vector3(-74,112.1,95),Vector3(-74,112.1,PORT.z+12)]
const RETURN_TUBE := [Vector3(64.6,-39,146.9),Vector3(59.5,-30,146),RETURN,Vector3(46.5,-9.5,145.8),Vector3(40.4,2.5,146.6),Vector3(38.2,17,146.4),Vector3(37.6,35,145.6),
	Vector3(37.2,55,146),Vector3(37.4,80,147.6),Vector3(39.4,104,149.8),Vector3(45.6,130,152.6),Vector3(56.4,153.7,154.1),Vector3(73.1,173.7,154.7),Vector3(94.8,187.6,153.3),
	Vector3(120.5,196.9,149.7),JUMP,Vector3(162.3,206.3,139.5)]
## From the nipple to the tube. The first and last points lie inside the overlaps.
const SUPPLY_HOSE := [Vector3(-6,-91.2,212.9),Vector3(10,-89.2,215.4),Vector3(24,-87.4,215.8),Vector3(35,-84.8,211.4),Vector3(42.4,-81,204),
	Vector3(46.2,-76.8,193.6),Vector3(46.8,-71.6,180.5),Vector3(43.4,-65.2,168.2),Vector3(36.6,-58.8,157.4),Vector3(29,-48.5,149.6),Vector3(22,-35.5,147)]
const RETURN_HOSE := [Vector3(-6,-144.4,220.6),Vector3(12,-141.6,218.3),Vector3(31,-139.6,213.2),Vector3(49,-136.2,209.2),Vector3(63,-128.6,207.4),
	Vector3(72.6,-117.4,206.8),Vector3(77.6,-104.4,205.6),Vector3(80.6,-92.8,199.4),Vector3(81,-82.6,187.6),Vector3(80.2,-74,173.6),Vector3(77,-64.2,160.8),Vector3(71.4,-52.4,151.8)]


static func _cooler_tip(supply:bool) -> Vector3:
	return Stack.nipple(1 if supply else 0)


static func _run(points:Array,seg:=5) -> PackedVector3Array:
	return MeshKit.spline(PackedVector3Array(points),seg)


static func _supply() -> PackedVector3Array:
	var a:=_run(SUPPLY_TUBE)
	a.reverse()
	return a


static func _return() -> PackedVector3Array:
	return _run(RETURN_TUBE)


## Moulded hoses in the order nipple, bend, tube.
static func _hose(supply:bool) -> PackedVector3Array:
	var base:=_cooler_tip(supply)
	var a:=PackedVector3Array([base-Vector3.RIGHT*21,base-Vector3.RIGHT*12,
		base-Vector3.RIGHT*8,base-Vector3.RIGHT*6,base,base+Vector3.RIGHT*2])
	var row:=[a[-1]]
	row.append_array(SUPPLY_HOSE if supply else RETURN_HOSE)
	var tube:Array=SUPPLY_TUBE if supply else RETURN_TUBE
	row.append_array(tube.slice(0,3))
	a.append_array(_run(row,4).slice(1))
	return a


## Elbow hose between the stub on the heater return tube and the return line.
static func _jumper() -> PackedVector3Array:
	var d:=Heater.OIL_AXIS
	var tip:=Heater.OIL_ROOT+d*Heater.STUB
	return _run([Vector3(128,199.1,148.4),Vector3(137.4,201.1,146.8),JUMP,Vector3(162.3,206.3,139.5),Vector3(182.3,209.3,133),tip+d*10,tip,tip-d*8,tip-d*14],4)


## Path centre lines, in working flow order including the ends hidden
## under the sleeves. Avoid doubling back at a clamped overlap.
static func supply_flow() -> PackedVector3Array:
	var route:=PackedVector3Array([PORT])
	route.append_array(_supply().slice(0,-10))
	var elbow:=_hose(true).slice(4,-8)
	elbow.reverse()
	route.append_array(elbow)
	return route


static func return_flow() -> PackedVector3Array:
	var route:=_hose(false).slice(4,-8)
	route.append_array(_return().slice(10,-10))
	route.append_array(_jumper().slice(8,-8))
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


## Where the hose band sits: s mm in from an edge of the rubber.
static func _along(path:PackedVector3Array,end:int,s:float) -> Array:
	var step:=1 if end==0 else -1
	var i:=0 if end==0 else path.size()-1
	while true:
		var d:=path[i+step]-path[i]
		if s<=d.length() or i+step*2<0 or i+step*2>=path.size(): return [path[i]+d.normalized()*s,d.normalized()]
		s-=d.length()
		i+=step
	return []


## The supply bracket reaches the plain stud below the turbo oil feed. The return bracket
## with its round hole and slot lies against the turbocharger support.
static func _brackets() -> Array:
	var supply:=[[S.ribbon([Vector3(18.4,45,134.8),Vector3(6,45,134.4),Vector3(-4,45,127),Vector3(-9,45.5,S.STUD_SEAT+1.2),Vector3(-30,46.5,S.STUD_SEAT+1.2)],
		[Vector3(18.4,70,134.8),Vector3(6,70,134.4),Vector3(-4,69,127),Vector3(-9,68.5,S.STUD_SEAT+1.2),Vector3(-30,67,S.STUD_SEAT+1.2)],2.4)]]
	var n:=clip_axis()
	var at:=func(x:float,y:float) -> Vector3: return S.web(y)*Vector3(0,1,1)+Vector3.RIGHT*x+n*1.3
	var back:=[[S.ribbon([Vector3(38.5,96,155),Vector3(48,96,163),Vector3(58,96,182),at.call(65.0,96.0),at.call(74.0,96.0),at.call(86.0,97.0)],[Vector3(41,120,158),Vector3(49,124,170),Vector3(58,130,197),at.call(65.0,136.0),at.call(74.0,140.0),at.call(86.0,118.0)],2.4)]]
	return [MeshKit.merge(supply),MeshKit.merge(back)]


## Outward normal of the support's web beside the return tube.
static func clip_axis() -> Vector3:
	var n:=(S.web(90)-S.web(125)).normalized().cross(Vector3.RIGHT)
	return n if n.z>0 else -n


## Screw of the return bracket in the turbocharger support.
static func clip_seat() -> Vector3:
	return Vector3(80,106,S.web(106).z+2.8)


static func build() -> Dictionary:
	var fitting:=TurboParts.line_joint(PORT,Vector3.BACK,6.35,false,true)
	var brackets:=_brackets()
	var nodes:={
		"OilCoolerUnion":MeshKit.merge([fitting[0]]),
		"OilCoolerFlare":MeshKit.merge([fitting[1]]),
		"OilCoolerSupply":MeshKit.merge([[_pipe(_supply(),true)],fitting[2],[brackets[0]]]),
		"OilCoolerReturn":MeshKit.merge([[_pipe(_return(),false)],[brackets[1]]]),
	}
	nodes["CoolerTubeStud"]=S._stud(S.TUBE_STUD,Vector3.BACK,8,49.9,30,S.STUD_SEAT-S.TUBE_STUD.z)
	nodes["CoolerTubeNut"]=S._nut_at(Vector3(S.TUBE_STUD.x,S.TUBE_STUD.y,S.STUD_SEAT+2.4),Vector3.BACK,8)
	nodes["CoolerTubeScrew"]=MeshKit.merge([Bolt.place(Bolt.make(6,1,14,5.4,7),clip_seat(),clip_axis())])
	for prefix in ["OilCoolerSupply","OilCoolerReturn","OilCoolerJumper"]:
		var jumper:bool=prefix=="OilCoolerJumper"
		var a:=_jumper() if jumper else _hose(prefix=="OilCoolerSupply")
		nodes[prefix+("" if jumper else "Hose")]=_rubber(a,jumper)
		var clamps:=[]
		for end in [0,-1]:
			var spot:=_along(a,end,(5.5 if end==-1 else 7.0) if jumper else (7.0 if end==0 else 8.0))
			clamps.append(_clamp(spot[0],spot[1],10.35 if jumper else 11.8,Vector3.LEFT if jumper and end==-1 else Vector3.BACK))
		nodes[prefix+"Clamps"]=MeshKit.merge(clamps)
	for key in ["OilCoolerJumper","OilCoolerJumperClamps"]:
		var tip:=Heater.OIL_ROOT+Heater.OIL_AXIS*Heater.STUB
		nodes[key]=Flex.coupling(nodes[key],JUMP-(tip-JUMP).normalized()*2,(tip-JUMP).normalized(),70)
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
		# The stud stays in the block until the nut and the eye are off it.
		"CoolerTubeNut": return early+Vector3.BACK*(.034*smoothstep(0,.05,t)+.055*smoothstep(.25,.9,t))+feed
		"CoolerTubeScrew": return early+Vector3.BACK*(.030*smoothstep(0,.05,t)+.050*smoothstep(.25,.9,t))+feed
		"CoolerTubeStud": return Vector3.BACK*.021*smoothstep(.6,.9,t)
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
