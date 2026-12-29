## 2004 EDV cooling plate 12/13, 5278954AA and 5290402AA. PL 9-99/102.
## Catalog: upper hose 658 mm long and 1.25 in inside at both ends (Gates 22883), lower
## hose 1.31 in inside at both ends (22884, 345 mm before it is trimmed to the car).
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Core = preload("res://scripts/parts/radiator.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Heat = preload("res://scripts/parts/heater_hoses.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const SEAT := 25.0                         # how far a hose is pushed over its neck
const ENGINE_SEAT := 35.0                  # the same for the upper hose on the engine
const BAND := 13.3
const ENGINE_BAND := 22.4
const BORE := [15.9,16.65]                 # upper, lower
const WALL := [6.0,5.0]
## Outside of the necks from the lip inwards, radius over distance.
const ENGINE_NECK := [[0,16.0],[1,16.9],[3,17.35],[5,17.0],[7,16.5],[9,16.27],[60,16.27]]
const RAD_NECK := [[0,15.3],[1,15.9],[4,15.9],[5.3,17.0],[7.2,17.0],[8.5,15.9],[60,15.9]]
const TUBE_NECK := [[0,16.3],[.5,17.0],[2.4,17.4],[4.2,18.6],[7.4,18.6],[9,17.4],[60,17.4]]
const RAD_OUTLET := [[0,16.9],[1,17.5],[4,17.5],[5.3,18.6],[7.2,18.6],[8.5,17.5],[60,17.5]]

## Upper hose. A rod with the length of the catalog hose, clamped to both necks and laid
## through the edges of the hose in four engine bay photos: 2.5 mm across the view in the two
## sharpest ones, 4-5 mm in the others. Its depth follows from the length and the stiffness,
## +-12 mm. The lower hose is hidden and only fitted.
const UPPER := [Vector3(-157.4,339.4,-219.6),Vector3(-146.6,336.7,-228.9),Vector3(-138.1,332,-239.6),Vector3(-133.5,325.3,-251.5),Vector3(-131.8,318.2,-264),Vector3(-130.9,312,-277.1),
	Vector3(-129.4,307.9,-290.9),Vector3(-126.4,305.8,-305),Vector3(-121.9,304.3,-318.6),Vector3(-115.4,302.1,-331.4),Vector3(-104.8,296.5,-344),Vector3(-82.1,281.5,-356),
	Vector3(-55.6,267.8,-356.8),Vector3(-27.2,259.9,-351.5),Vector3(2.5,257,-349.9),Vector3(32.4,255.8,-351.2),Vector3(62,252,-348.6),Vector3(90.6,245.8,-342.1),
	Vector3(118.6,238.6,-333.9),Vector3(146.6,231.3,-326.1),Vector3(164.7,227.3,-322),Vector3(177.3,225.4,-319.5),Vector3(190.1,224.4,-317.1),Vector3(202.9,224.5,-315),
	Vector3(215.8,225.4,-313.9),Vector3(228.7,227,-314.8),Vector3(240.8,229.4,-318.7),Vector3(251.2,231.9,-326),Vector3(260.3,233.6,-335.1),Vector3(268.7,233.9,-345),
	Vector3(276.8,232,-355)]
## Lower hose: from the inlet tube round the front of the pan to the outlet. Hidden,
## so it follows the free space in front of the engine.
const LOWER := [Vector3(-45.1,-44.4,-194.8),Vector3(-38.8,-78.2,-213.9),Vector3(-27.8,-104.7,-225.1),Vector3(-14.7,-125.4,-231.9),
	Vector3(-1.4,-141.4,-237),Vector3(10.6,-154,-243.1),Vector3(19.6,-163.6,-253.1)]
const SLEEVED := Vector2(184,588)          # start and end of the woven guard along the hose
const STRAP := 360.0


## Lip and direction of the neck at one end, pointing out of it.
static func neck(upper:bool,engine:bool) -> Array:
	if engine: return [BlockHead.OUTLET_END,BlockHead.OUTLET_AXIS] if upper else [BlockHead.INLET_END,BlockHead.INLET_DOWN]
	return [CarFit.FRONT*(Core.INLET if upper else Core.OUTLET),(CarFit.FRONT.basis*(Core.INLET_DIR if upper else Core.OUTLET_DIR)).normalized()]


## Centre line from one end of the hose to the other.
static func route(upper:bool) -> PackedVector3Array:
	var a := neck(upper,true)
	var b := neck(upper,false)
	var seat := ENGINE_SEAT if upper else SEAT
	var points := PackedVector3Array([a[0]+a[1]*3])
	points.append_array(PackedVector3Array(UPPER if upper else LOWER))
	points.append(b[0]+b[1]*3)
	var p := PackedVector3Array([a[0]-a[1]*seat,a[0]-a[1]*(seat*.5),a[0]])
	p.append_array(K.spline(points,4 if upper else 6))
	p.append_array(PackedVector3Array([b[0],b[0]-b[1]*(SEAT*.5),b[0]-b[1]*SEAT]))
	return p


static func _at(rows:Array,s:float) -> float:
	for i in range(1,rows.size()):
		if s<=rows[i][0]: return lerpf(rows[i-1][1],rows[i][1],clampf(inverse_lerp(rows[i-1][0],rows[i][0],s),0,1))
	return rows[-1][1]


## Rubber drawn over the beads of both necks, with the stretch of its bore carried outwards.
static func _rubber(route_line:PackedVector3Array,upper:bool) -> ArrayMesh:
	var line := Curve3D.new()
	line.bake_interval=1.0
	for q in route_line: line.add_point(q)
	var length := line.get_baked_length()
	var first := ENGINE_SEAT if upper else SEAT
	var bore:float = BORE[0 if upper else 1]
	var wall:float = WALL[0 if upper else 1]
	var p := PackedVector3Array()
	var inner := PackedFloat32Array()
	var outer := PackedFloat32Array()
	var s := 0.0
	while true:
		s=minf(s,length)
		p.append(line.sample_baked(s,true))
		var rest := length-s
		var r := bore
		if s<=first: r=maxf(r,_at(ENGINE_NECK if upper else TUBE_NECK,first-s))
		elif s<first+7: r=maxf(r,lerpf((ENGINE_NECK if upper else TUBE_NECK)[0][1],bore,(s-first)/7.0))
		if rest<=SEAT: r=maxf(r,_at(RAD_NECK if upper else RAD_OUTLET,SEAT-rest))
		elif rest<SEAT+7: r=maxf(r,lerpf((RAD_NECK if upper else RAD_OUTLET)[0][1],bore,(rest-SEAT)/7.0))
		inner.append(r+.12)
		outer.append(bore+wall+(r-bore)*.85)
		if s>=length: break
		s+=1.0 if s<first+8 or rest<SEAT+9 else 5.0
	var parts := [[K.tube(p,outer,40,false)],[K.tube(p,inner,40,false)]]
	for i in [0,-1]:
		var axis := p[i].direction_to(p[1 if i==0 else -2])
		parts.append(F.turn([[inner[i],0],[outer[i],0]],p[i],Basis(Quaternion(Y,axis)),40))
	return K.merge(parts)


## Knit abrasion guard. Parallel-transport the weave along the bend and
## alternate the high strand so highlights follow the fabric around it.
const GUARD_R := 24.8

static func _guard(path:PackedVector3Array) -> ArrayMesh:
	var span:=Curve3D.new()
	var run:=0.0
	for i in path.size():
		if i>0: run+=path[i].distance_to(path[i-1])
		if run>=SLEEVED.x and run<=SLEEVED.y: span.add_point(path[i])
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
			st.add_vertex((c+d*(GUARD_R if high else GUARD_R-.4))*K.MM)
			if i==0: continue
			var l:=(i-1)*N+j
			var r:=(i-1)*N+(j+1)%N
			for idx:int in [l,r,l+N,r,r+N,l+N]: st.add_index(idx)
	var parts:=[[st.commit()]]
	for i in [0,1]:
		var end:=span.sample_baked(length*i)
		var axis:=end.direction_to(span.sample_baked(3 if i==0 else length-3))
		# Gathered onto the hose at both ends.
		parts.append(F.turn([[22.0,-2.5],[GUARD_R-1.4,-2.5],[GUARD_R,2],[GUARD_R-.6,2],[22.0,-1.8],[22.0,-2.5]],end,Basis(Quaternion(Y,axis)),40))
	return K.merge(parts)


## Strap round the guard with a second loop for the booster hose in front of it, 12.5 mm wide.
static func _strap(path:PackedVector3Array) -> ArrayMesh:
	var line := Curve3D.new()
	line.bake_interval=1.0
	for q in path: line.add_point(q)
	var at := line.sample_baked(STRAP)
	var axis := line.sample_baked(STRAP-3).direction_to(line.sample_baked(STRAP+3))
	var small := Vector3.INF
	for q in Loom.path("BoosterA"):
		if absf((q-at).dot(axis))<6 and q.distance_to(at)<small.distance_to(at): small=q
	var out := (small-at).slide(axis)
	var turned := Basis(Quaternion(Y,axis))
	var parts := []
	for row:Array in [[at,GUARD_R+.1],[at+out,5.4]]:
		var r:float = row[1]
		parts.append(F.turn([[r,-6.25],[r+1.7,-6.25],[r+1.7,6.25],[r,6.25],[r,-6.25]],row[0],turned,48))
	# Head on top with the end of the strap standing out of it.
	var up := -out.normalized()
	var b := Basis(axis,up,axis.cross(up))
	parts.append(F.piece(K.box(Vector3(14,5,10)),at+up*(GUARD_R+3.6),b))
	parts.append(F.piece(K.box(Vector3(6,11,1.4)),at+up*(GUARD_R+10.5),b))
	return K.merge(parts)


static func build() -> Dictionary:
	var out:={}
	for upper in [true,false]:
		var p:=route(upper)
		var id:="UpperHose" if upper else "LowerHose"
		out[id]=[_rubber(p,upper),Color("#202226"),.025,Vector3.ZERO]
		for motor in [true,false]:
			var end := neck(upper,motor)
			var row:Array = (ENGINE_NECK if upper else TUBE_NECK) if motor else (RAD_NECK if upper else RAD_OUTLET)
			var size:float = BORE[0 if upper else 1]
			var radius:float = size+WALL[0 if upper else 1]+(row[-1][1]-size)*.85
			var clips := []
			# Tangs of the bands: upwards on the engine, to the driver's side on the radiator.
			var clock := (Y if motor else Vector3(.86,.5,0)) if upper else (Vector3.FORWARD if motor else Vector3.RIGHT)
			Heat.spring_band(clips,end[0]-end[1]*(ENGINE_BAND if upper and motor else BAND),end[1],clock,radius)
			out[id+("Clamp" if motor else "RadClamp")]=[K.merge(clips),Color("#96958f"),.72,Vector3.ZERO]
		if upper:
			out["UpperHoseSleeve"]=[_guard(p),Color("#313337"),.025,Vector3.ZERO]
			out["UpperHoseTie"]=[_strap(p),Color("#1c1d1e"),.02,Vector3.ZERO]
	return out


static func travel(id:StringName,t:float,neck:Vector3) -> Vector3:
	# Slide both radiator necks out first. The nose of each hose can
	# then disengage axially before passing above or below the plenum.
	var release:=smoothstep(.003,.016,t)
	if id.begins_with("UpperHose"):
		return neck*(1-smoothstep(.016,.12,t))+BlockHead.OUTLET_AXIS*.038*release+Vector3(.01,.36,-.25)*smoothstep(.016,.32,t)
	if id.begins_with("LowerHose"):
		return BlockHead.INLET_DOWN*.030*release+Vector3.LEFT*.017*smoothstep(.046,.137,t)+Vector3.FORWARD*.16*smoothstep(.255,.85,t)
	return Vector3.FORWARD*(.036*smoothstep(0,.003,t)+.206*smoothstep(.003,.065,t))
