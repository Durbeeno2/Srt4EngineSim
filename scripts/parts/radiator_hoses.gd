## 2004 EDV cooling plate 12/13, 5278954AA and 5290402AA. PL 9-99/102,
## Gates 22883/22884 and installed photos 00-engine-bay/01,06,08,10.
## The upper line has a protective sleeve across the plenum. The lower
## elbow seats on the turned-down 4884291AA pipe. Bends are fitted in mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Core = preload("res://scripts/parts/radiator.gd")
const Heat = preload("res://scripts/parts/heater_hoses.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const SEAT := 24.0
const BAND := 16.5


static func route(upper:bool) -> PackedVector3Array:
	var tip:=BlockHead.OUTLET_END if upper else BlockHead.INLET_END
	var axis:=BlockHead.OUTLET_AXIS if upper else BlockHead.INLET_DOWN
	var end:=Core.INLET if upper else Core.OUTLET
	var normal:=Core.INLET_DIR if upper else Core.OUTLET_DIR
	var p:=PackedVector3Array([tip-axis*(18.5 if upper else SEAT),tip-axis*12,tip,tip+axis*12])
	if upper:
		# Installed 00/01,03,05,08,10. The molded turns are mainly in
		# plan. Keep the No. 1 shoulder high and the sleeved run level.
		K.append_bend(p,p[-1]+axis*23,Vector3(-145,319,-265),Vector3(-134,308,-282))
		K.append_bend(p,Vector3(-123,297,-299),Vector3(-103,296,-314),Vector3(-76,296,-314))
		K.append_bend(p,Vector3(-10,296,-314),Vector3(68,296,-311),Vector3(130,301,-311))
		K.append_bend(p,Vector3(159,303.34,-311),end+normal*42,end+normal*13)
	else:
		K.append_bend(p,p[-1]+axis*53,Vector3(-88,-96,-164),Vector3(-109.75,-96,-220))
		K.append_bend(p,Vector3(-123.5,-96,-266),end+normal*77,end+normal*13)
	p.append_array(PackedVector3Array([end,end-normal*12,end-normal*SEAT]))
	return p


## Leave room for the rolled lips under the cuffs. Close just the annular
## ends so the bore is continuous when inspecting a separated hose.
static func _rubber(p:PackedVector3Array,upper:bool) -> ArrayMesh:
	var size:=16.0 if upper else 16.5
	var inner:=PackedFloat32Array()
	var outer:=PackedFloat32Array()
	for i in p.size():
		var s:=1.0-smoothstep(2,4,i)
		var t:=smoothstep(p.size()-5,p.size()-3,i)
		var r:=lerpf(size,19.85 if upper else 16.95,s)
		r=lerpf(r,(Core.INLET_R if upper else Core.OUTLET_R)+1.75,t)
		inner.append(r)
		outer.append(lerpf(size+3.85,21.5 if upper else 20.55,s)+t*1.6)
	var parts:=[[K.tube(p,outer,40,false)],[K.tube(p,inner,40,false)]]
	for i in [0,-1]:
		var axis:=p[i].direction_to(p[1 if i==0 else -2])
		parts.append(F.turn([[inner[i],0],[outer[i],0]],p[i],Basis(Quaternion(Y,axis)),40))
	return K.merge(parts)


## Knit abrasion guard. Parallel-transport the weave along the bend and
## alternate the high strand so highlights follow the fabric around it.
static func _guard(path:PackedVector3Array) -> ArrayMesh:
	var span:=Curve3D.new()
	for p in path.slice(16,55): span.add_point(p)
	span.bake_interval=1
	var length:=span.get_baked_length()
	var rows:=roundi(length/1.9)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=Vector3.RIGHT
	var side:=Vector3.UP
	const N:=64
	for i in rows+1:
		var s:=length*i/rows
		var c:=span.sample_baked(s)
		var axis:=span.sample_baked(maxf(0,s-.6)).direction_to(span.sample_baked(minf(length,s+.6)))
		side=Quaternion(prev,axis)*side
		prev=axis
		for j in N:
			var a:=TAU*(j+.5*i)/N
			var d:=side.rotated(axis,a)
			var high:bool=(j+(i>>1))%2==0
			st.set_color(Color.WHITE if high else Color(.58,.60,.62))
			st.set_normal((d+axis*(.12 if high else -.12)).normalized())
			st.add_vertex((c+d*(21.42 if high else 21.04))*K.MM)
			if i==0: continue
			var l:=(i-1)*N+j
			var r:=(i-1)*N+(j+1)%N
			for idx:int in [l,r,l+N,r,r+N,l+N]: st.add_index(idx)
	var parts:=[[st.commit()]]
	for i in [0,1]:
		var end:=span.sample_baked(length*i)
		var axis:=end.direction_to(span.sample_baked(3 if i==0 else length-3))
		parts.append(F.turn([[20.85,-1],[21.42,-1],[21.6,1],[21,1],[20.85,1],[20.85,-1]],end,Basis(Quaternion(Y,axis)),40))
	return K.merge(parts)


static func build() -> Dictionary:
	var out:={}
	for upper in [true,false]:
		var p:=route(upper)
		var id:="UpperHose" if upper else "LowerHose"
		out[id]=[_rubber(p,upper),Color("#202226"),.025,Vector3.ZERO]
		for motor in [true,false]:
			var tip:=p[2] if motor else p[-3]
			var axis:=p[0].direction_to(tip) if motor else p[-1].direction_to(tip)
			var radius:=21.5 if upper else 20.55
			if not motor: radius=21.45 if upper else 21.95
			var clips:=[]
			var clock:=Y if upper else Vector3.RIGHT
			Heat.spring_band(clips,tip-axis*(13.25 if upper and motor else BAND),axis,clock,radius)
			out[id+("Clamp" if motor else "RadClamp")]=[K.merge(clips),Color("#96958f"),.72,Vector3.ZERO]
		if upper:
			out["UpperHoseSleeve"]=[_guard(p),Color("#313337"),.025,Vector3.ZERO]
			var at:=p[40]
			var b:=Basis(Quaternion(Y,p[39].direction_to(p[41])))
			var strap:=F.turn([[21.7,-2.65],[22.8,-2.65],[22.8,2.65],[21.7,2.65],[21.7,-2.65]],at,b,48)
			var clasp:=F.plate(8,6,1,4,at+Y*24,Basis(Vector3.BACK,Vector3.RIGHT,Y))
			out["UpperHoseTie"]=[K.merge([strap,clasp]),Color("#1c1d1e"),.02,Vector3.ZERO]
	return out


static func travel(id:StringName,t:float,neck:Vector3) -> Vector3:
	# Slide both radiator necks out first. The nose of each hose can
	# then disengage axially before passing above or below the plenum.
	var release:=smoothstep(.003,.016,t)
	if id.begins_with("UpperHose"):
		return neck*(1-smoothstep(.016,.12,t))+BlockHead.OUTLET_AXIS*.031*release+Vector3(.01,.36,-.25)*smoothstep(.016,.32,t)
	if id.begins_with("LowerHose"):
		return BlockHead.INLET_DOWN*.030*release+Vector3.LEFT*.017*smoothstep(.046,.137,t)+Vector3.FORWARD*.16*smoothstep(.255,.85,t)
	return Vector3.FORWARD*(.036*smoothstep(0,.003,t)+.206*smoothstep(.003,.065,t))
