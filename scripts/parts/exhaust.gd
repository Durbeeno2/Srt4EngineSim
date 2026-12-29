## Behind the turbine housing: the outlet elbow with its two joints, the converter with
## its flex joint, and the seats of both oxygen sensors. mm in the engine's own axes.
##
## The joint faces, stud positions and sensor boss are measured on the housing itself and
## in two factory views (8W-91 Fig. 16 and 11-8 Fig. 11). The converter follows 11-7 Fig. 9
## (flex joint, pipe) and 11-2 Fig. 1 (body, louvres, tail), its section 11-20 Fig. 2.
## Estimates: the elbow between its joints, the converter behind the flex joint (about
## 10 mm), the inside of both and the hidden half of the converter flange.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const ELBOW := preload("res://assets/elbow.res")

const UPPER := Vector3(10.97,261.68,178.16)
const UPPER_AXIS := Vector3(0,-.923508,.383577)
const LOWER := Vector3(14.9,118.4,256.7)
const LOWER_AXIS := Vector3(.189594,-.221393,.956578)
## Where each stud meets its joint face. Upper joint: four studs in the housing. Lower joint:
## gearbox side, top, timing side, bottom. The top one is a through-bolt with a flag nut.
const UPPER_STATIONS := [Vector3(67.59,266.27,189.2),Vector3(-1.1,283.43,230.52),Vector3(-45.66,257.07,167.05),Vector3(23.06,239.96,125.87)]
const LOWER_STATIONS := [Vector3(70.1,108.9,243.6),Vector3(26.9,173.7,267.1),Vector3(-40.3,127.9,269.8),Vector3(2.9,63.1,246.3)]
const FLAG_INDEX := 1
const FLANGE := 10.0
const GASKET := 1.4
const UPPER_PROUD := 24.3
const LOWER_PROUD := 23.7
const PIPE_SEAT := GASKET+FLANGE

const KEYS := ["ElbowStudA","ElbowStudB","ElbowStudC","ElbowStudD","ElbowNutA","ElbowNutB","ElbowNutC","ElbowNutD",
	"OutletStudA","OutletStudB","OutletStudC","OutletNutA","OutletNutB","OutletNutC","OutletBolt","OutletFlag"]

## Up in the car, seen from the leaning engine.
const PLUMB := Vector3(0,.98388,-.17880)
const REARWARD := Vector3(0,.17880,.98388)


static func frame(upper:bool) -> Transform3D:
	var c := UPPER if upper else LOWER
	var z := (UPPER_AXIS if upper else LOWER_AXIS).normalized()
	var x:Vector3 = ((UPPER_STATIONS if upper else LOWER_STATIONS)[0]-c).slide(z).normalized()
	return Transform3D(Basis(x,z.cross(x),z),c)


static func station(key:String) -> int:
	var i := KEYS.find(key)
	if i<0: return -1
	if i<8: return i%4
	if i>=14: return FLAG_INDEX
	var slot := (i-8)%3
	return slot if slot<FLAG_INDEX else slot+1


## Centre of a fastener on its joint face.
static func seat(key:String) -> Vector3:
	var upper := key.begins_with("Elbow")
	var f := frame(upper)
	var p:Vector3 = (UPPER_STATIONS if upper else LOWER_STATIONS)[station(key)]
	return f.origin+(p-f.origin).slide(f.basis.z)


# ------------------------------------------------------------------ elbow
static func elbow_path() -> PackedVector3Array:
	var path := PackedVector3Array([UPPER])
	K.append_bend(path,UPPER+UPPER_AXIS*64,LOWER-LOWER_AXIS*62,LOWER)
	return path


static func elbow() -> ArrayMesh:
	return ELBOW


# ------------------------------------------------------------------ converter
## Stations along the converter from the joint face.
const COVER := Vector3(PIPE_SEAT,65.0,44.5)              # flex joint cover: start, end, radius
const RING := Vector3(65.0,73.0,48.9)
const PIPE_R := 31.75
const TAIL_R := 28.6
const BODY := [136.9,151.0,194.6,516.9,557.6,570.7]       # collar, cone, body, cone, collar
const COLLAR_R := 34.0
const LOUVRES := [223.7,263.9,303.5,402.7,442.3,481.6]
const WINDOW := Vector2(332,371)
const PROBE_STATION := 351.0
const TAIL := 245.0
## Corners of the body from its axis as (degrees, radius), measured from the car's left
## through up. The rim lies in the plane of the first and fourth corner.
const CORNERS := [Vector2(33.8,60.2),Vector2(85.8,58.8),Vector2(161.6,60.4),Vector2(213.0,58.3),Vector2(265.2,58.9),Vector2(342.0,59.9)]
const RIM := 33.1
const RIM_R := 73.7


## Local axes of the converter: the car's left, up, and along the gas.
static func converter_basis() -> Basis:
	var z := LOWER_AXIS.normalized()
	var y := PLUMB.slide(z).normalized()
	return Basis(y.cross(z),y,z)


static func _on(u:float,radius:float,angle:float) -> Vector3:
	return LOWER+converter_basis()*Vector3(cos(angle)*radius,sin(angle)*radius,u)


static func converter_path() -> PackedVector3Array:
	var turn:float = BODY[5]
	var a := LOWER+LOWER_AXIS*turn
	var b := a+(LOWER_AXIS+REARWARD).normalized()*TAIL*.62
	var path := PackedVector3Array([LOWER+LOWER_AXIS*GASKET,LOWER+LOWER_AXIS*BODY[0],a])
	K.append_bend(path,a+LOWER_AXIS*TAIL*.24,b-REARWARD*TAIL*.24,b)
	path.append(b+REARWARD*TAIL*.38)
	return path


## Radius of the rounded six-sided section at an angle.
static func _section(angle:float) -> float:
	var best := 1e9
	for i in 6:
		var a:Vector2 = CORNERS[i]
		var b:Vector2 = CORNERS[(i+1)%6]
		var p := Vector2.from_angle(deg_to_rad(a.x))*a.y
		var q := Vector2.from_angle(deg_to_rad(b.x))*b.y
		var n := (q-p).orthogonal().normalized()
		var d := n.dot(p)
		var c := n.dot(Vector2.from_angle(angle))
		if d*c>0: best = minf(best,d/c)
	return best


static func _shell() -> ArrayMesh:
	const N := 96
	var full := PackedFloat32Array()
	for i in N:
		# rounding of the pressed corners
		var r := 0.0
		for j in range(-2,3): r += _section(TAU*(i+j*.8)/N)*[.12,.24,.28,.24,.12][j+2]
		full.append(r)
	var rows := PackedFloat32Array([BODY[0],BODY[1]])
	for i in range(1,7): rows.append(lerpf(BODY[1],BODY[2],i/6.0))
	for c:float in LOUVRES:
		if c>LOUVRES[2]+1 and rows[-1]<=LOUVRES[2]+7:
			for u:float in [WINDOW.x-4,WINDOW.x+3,WINDOW.x+7,WINDOW.y-7,WINDOW.y-3,WINDOW.y+4]: rows.append(u)
		for u:float in [-6.5,-4.5,-1.5,1.5,3.0,4.0]: rows.append(c+u)
	for i in 7: rows.append(lerpf(BODY[3],BODY[4],i/6.0))
	rows.append(BODY[5])
	# Closer rows round the seat of the sensor, so that the shell can be opened under it.
	for i in 13: rows.append(PROBE_STATION-12.0+2.0*i)
	rows.sort()
	for i in range(rows.size()-1,0,-1):
		if rows[i]-rows[i-1]<.4: rows.remove_at(i)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for u in rows:
		var ring := PackedVector3Array()
		var swell := smoothstep(BODY[1],BODY[2],u)*(1-smoothstep(BODY[3],BODY[4],u))
		var dip := 6.0*smoothstep(WINDOW.x-5,WINDOW.x+7,u)*(1-smoothstep(WINDOW.y-7,WINDOW.y+5,u))
		var gill := 0.0
		for c:float in LOUVRES:
			if absf(u-c)<6.4: gill = 3.6*smoothstep(-6,2,u-c)*(1-smoothstep(3.2,4.0,u-c))
		for i in N:
			var a := TAU*i/N
			var deg := rad_to_deg(a)
			var r := lerpf(COLLAR_R,full[i],swell)
			# louvres cross the broad lower face and its twin on top
			for middle:float in [303.5,123.5]:
				var off := absf(wrapf(deg-middle,-180,180))
				r += gill*(1-smoothstep(26,37,off))
			var edge := minf(absf(wrapf(deg-RIM,-180,180)),absf(wrapf(deg-RIM-180,-180,180)))
			r -= dip*smoothstep(2,12,edge)
			ring.append(_on(u,r,a))
		if last.size(): BlockHead._strip(st,ring,last)
		last = ring
	return K._finish(st)


static func _rims() -> Array:
	var out := []
	var b := converter_basis()
	for side in 2:
		var a := deg_to_rad(RIM+180*side)
		var away := b*Vector3(cos(a),sin(a),0)
		var edge := PackedVector2Array([Vector2(BODY[0],COLLAR_R-3),Vector2(BODY[0],42.5),Vector2(BODY[0]+1.5,44),Vector2(BODY[2]-3,RIM_R-1),
			Vector2(BODY[2]+3,RIM_R),Vector2(BODY[3]-3,RIM_R),Vector2(BODY[3]+4,RIM_R-1.5),Vector2(BODY[5]-1.5,44),Vector2(BODY[5],42.5),Vector2(BODY[5],COLLAR_R-3)])
		out.append([K.extrude(edge,2.6),Transform3D(Basis(b.z,away,b.z.cross(away)),LOWER*K.MM)])
	return out


## Outline of the converter flange. The two broad edges step in beside the top and bottom
## bolt, seen from the rear in Fig. 9. The lower half repeats the visible one.
static func _converter_outline() -> PackedVector2Array:
	var half := PackedVector2Array([Vector2(63,-7),Vector2(67.6,-4.5),Vector2(70.6,0),Vector2(71,6),Vector2(69.5,13),Vector2(66,19.6),
		Vector2(29,56.6),Vector2(25.5,57.6),Vector2(23,56.5),Vector2(20.4,52.2),Vector2(17.6,51.6),Vector2(16.2,53.6),Vector2(15.6,57)])
	for i in 8: half.append(Vector2(0,57.5)+Vector2.from_angle(deg_to_rad(35+i*14.0))*10.6)
	var out := half.duplicate()
	for p in half: out.append(-p)
	return out


static func converter() -> ArrayMesh:
	var f := frame(false)
	var round := Transform3D(f.basis*Basis(Vector3.RIGHT,PI/2),LOWER*K.MM)
	var bores := [K.circle(27.4,Vector2.ZERO,48)]
	for i in 4: bores.append(K.circle(4.6,Vector2.from_angle(i*PI/2)*57.5,24))
	var parts := [[BlockHead._drilled(BlockHead._flange_boundary(_converter_outline()),bores,FLANGE),
		Transform3D(f.basis,(LOWER+LOWER_AXIS*(GASKET+FLANGE*.5))*K.MM)]]
	# Cover, rolled ring and the two steps down to the pipe, then the liner inside.
	parts.append([K.lathe(PackedVector2Array([Vector2(COVER.z,COVER.x),Vector2(COVER.z,COVER.y-1.5),Vector2(RING.z-1.2,RING.x),
		Vector2(RING.z,RING.x+1.5),Vector2(RING.z,RING.y-1.5),Vector2(RING.z-1.5,RING.y),Vector2(41.5,RING.y),Vector2(40.6,RING.y+.6),
		Vector2(40.2,RING.y+5.6),Vector2(39.4,RING.y+6.6),Vector2(34.6,RING.y+7),Vector2(34.2,RING.y+7.6),Vector2(34.2,RING.y+9.4),
		Vector2(33.6,RING.y+10),Vector2(PIPE_R,RING.y+10)]),72),round])
	parts.append([K.lathe(PackedVector2Array([Vector2(27.4,RING.y+16),Vector2(27.4,GASKET+.2)]),48),round])
	parts.append([K.tube(PackedVector3Array([LOWER+LOWER_AXIS*(RING.y+6),LOWER+LOWER_AXIS*(BODY[0]+8)]),PIPE_R,48,false),Transform3D.IDENTITY])
	# The shell is open under the threaded seat of the sensor.
	var probe := LOWER+LOWER_AXIS*PROBE_STATION
	var reach := oxygen_axis(false)
	parts.append([Case.trim(_shell(),func(p:Vector3) -> float:
		var from := p-probe
		var along := from.dot(reach)
		return maxf((from-reach*along).length()-8.6,-along))])
	parts.append_array(_rims())
	var tail := converter_path().slice(2)
	var outer := K.tube(tail,TAIL_R,40,false)
	var inner := K.tube(tail,TAIL_R-1.6,40,false)
	parts.append([outer])
	parts.append([_flip(inner)])
	var lip := K.lathe(PackedVector2Array([Vector2(TAIL_R-1.6,0),Vector2(TAIL_R,0)]),40)
	parts.append([lip,Transform3D(Basis(Quaternion(Vector3.UP,REARWARD.normalized())),tail[-1]*K.MM)])
	# Sensor seat welded into the pressed gap between the two halves of the catalyst.
	parts.append([K.lathe(PackedVector2Array([Vector2(9.22,-13),Vector2(12.4,-13),Vector2(12.4,-1),Vector2(11.6,0),Vector2(9.22,0),Vector2(9.22,-13)]),32),
		Transform3D(Basis(Quaternion(Vector3.UP,oxygen_axis(false))),oxygen_seat(false)*K.MM)])
	return K.merge(parts)


static func _flip(mesh:ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var index:PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0,index.size(),3):
		var j := index[i+1]
		index[i+1] = index[i+2]
		index[i+2] = j
	var normal:PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in normal.size(): normal[i] = -normal[i]
	a[Mesh.ARRAY_INDEX] = index
	a[Mesh.ARRAY_NORMAL] = normal
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return out


# ------------------------------------------------------------------ oxygen sensors
## M18 x 1.5 seats (14-42). Upstream in the elbow, pointing to the timing end. Downstream in
## the side of the converter, toward the driver's side.
static func oxygen_axis(upstream:bool) -> Vector3:
	if upstream: return Vector3(-.977,.17,-.128).normalized()
	return (converter_basis()*Vector3(.982,.187,0)).normalized()


static func oxygen_seat(upstream:bool) -> Vector3:
	if upstream: return Vector3(-31.0,175.2,201.6)
	return LOWER+LOWER_AXIS*PROBE_STATION+oxygen_axis(false)*59.0


# ------------------------------------------------------------------ joints
## Gasket 4881012AC as drawn in Fig. 9: four round ears on a square with drawn-in edges.
static func gasket() -> ArrayMesh:
	var edge := PackedVector2Array()
	for q in 4:
		var turn := Transform2D(q*PI/2,Vector2.ZERO)
		for i in 13: edge.append(turn*(Vector2(58,0)+Vector2.from_angle(deg_to_rad(-102+17*i))*12))
		for p:Vector2 in [Vector2(52,13.2),Vector2(47.2,17.6),Vector2(32.4,32.4),Vector2(17.6,47.2),Vector2(13.2,52)]: edge.append(turn*p)
	var bores := [K.circle(32,Vector2.ZERO,48)]
	for i in 4: bores.append(K.circle(4.7,Vector2.from_angle(i*PI/2)*57.5,20))
	var f := frame(false)
	return K.merge([[BlockHead._drilled(BlockHead._flange_boundary(edge),bores,GASKET),Transform3D(f.basis,(LOWER+LOWER_AXIS*GASKET*.5)*K.MM)]])


static func _upright(axis:Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP,axis.normalized()))


## Plain below the joint face, thread above it.
static func _stud(p:Vector3,axis:Vector3,buried:float,proud:float) -> ArrayMesh:
	return K.merge([[K.merge([[K.lathe(PackedVector2Array([Vector2(0,-buried),Vector2(3.6,-buried),Vector2(4,-buried+.6),Vector2(4,.4),Vector2(3.4,.5)]),20)],
		[Bolt.thread(4,1.25,.5,proud-.5,20)],[K.lathe(PackedVector2Array([Vector2(3.32,proud-.5),Vector2(2.9,proud),Vector2(0,proud)]),20)]]),
		Transform3D(_upright(axis),p*K.MM)]])


static func joint() -> Dictionary:
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	var out := {"OutletGasket":gasket()}
	var nut := Supports._nut(8)
	for key:String in KEYS:
		var upper := key.begins_with("Elbow")
		var f := frame(upper)
		var axis := f.basis.z
		var p := seat(key)
		if key.begins_with("ElbowStud"): out[key] = _stud(p,axis,11,UPPER_PROUD)
		elif key.begins_with("ElbowNut"): out[key] = K.merge([[nut,Transform3D(_upright(axis),(p+axis*FLANGE)*K.MM)]])
		elif key.begins_with("OutletStud"): out[key] = _stud(p,axis,9.8,LOWER_PROUD)
		elif key.begins_with("OutletNut"): out[key] = K.merge([[nut,Transform3D(_upright(axis),(p+axis*PIPE_SEAT)*K.MM)]])
		elif key=="OutletBolt": out[key] = K.merge([Bolt.place(Bolt.make(8,1.25,40,6,8.3),p+axis*PIPE_SEAT,axis)])
		else:
			# A weld nut on a rounded plate. Its tail lies against the elbow and stops it turning.
			var plate := PackedVector2Array()
			for i in 13: plate.append(Vector2.from_angle(deg_to_rad(90-15*i))*11.5)
			plate.append_array([Vector2(-22,-11.5),Vector2(-23.5,-10),Vector2(-23.5,10),Vector2(-22,11.5)])
			out[key] = K.merge([[BlockHead._drilled(BlockHead._flange_boundary(plate),[K.circle(4.2,Vector2.ZERO,20)],3),Transform3D(f.basis,(p-axis*(FLANGE+1.5))*K.MM)],
				[nut,Transform3D(_upright(-axis),(p-axis*(FLANGE+3))*K.MM)]])
	return out


static func tips(key:String) -> PackedVector3Array:
	if station(key)<0: return PackedVector3Array()
	var f := frame(key.begins_with("Elbow"))
	var p := seat(key)
	var side := f.basis.x*5.28
	if key.begins_with("ElbowStud"): return PackedVector3Array([p+f.basis.z*UPPER_PROUD])
	if key.begins_with("ElbowNut"): return PackedVector3Array([p+f.basis.z*(FLANGE+7.36)+side])
	if key.begins_with("OutletStud"): return PackedVector3Array([p+f.basis.z*LOWER_PROUD])
	if key.begins_with("OutletNut"): return PackedVector3Array([p+f.basis.z*(PIPE_SEAT+7.36)+side])
	if key=="OutletBolt": return PackedVector3Array([p+f.basis.z*(PIPE_SEAT+6)])
	return PackedVector3Array([p-f.basis.z*(FLANGE+3+7.36)+side])


static func hit(p:Vector3,key:String) -> Dictionary:
	if station(key)<0: return {}
	var upper := key.begins_with("Elbow")
	var f := frame(upper)
	var local := p-seat(key)
	var z := local.dot(f.basis.z)
	var flat := local.slide(f.basis.z)
	var r := flat.length()
	if key.begins_with("ElbowStud"):
		if r<4.2 and z>-18.2 and z<UPPER_PROUD+.1: return {"title":"Elbow to turbine housing","detail":"Stud • M8 × 1.25 • four"}
	elif key.begins_with("ElbowNut"):
		if r<8.6 and z>FLANGE-.1 and z<FLANGE+7.5: return {"title":"Elbow to turbine housing","detail":"Flange nut • M8 × 1.25 • 28 N·m • PL 11-9"}
	else:
		var kind := ""
		if key=="OutletFlag":
			if r<25 and z>-FLANGE-10.5 and z<-FLANGE+.1: kind = "Flag nut • M8 × 1.25"
		elif key=="OutletBolt":
			if r<8.5 and z>-28.7 and z<PIPE_SEAT+6.1: kind = "Through-bolt • M8 × 1.25 × 40 mm"
		elif key.begins_with("OutletStud"):
			if r<4.2 and z>-10 and z<LOWER_PROUD+.1: kind = "Stud • M8 × 1.25"
		elif r<8.6 and z>PIPE_SEAT-.1 and z<PIPE_SEAT+7.5: kind = "Flange nut • M8 × 1.25"
		if kind: return {"title":"Converter to elbow","detail":kind+" • joint 28 N·m • PL 11-7 Fig. 9"}
	return {}


## Parent-relative separation in metres. Nuts and the flag come off first. The converter
## leaves its studs along the lower axis, the elbow its own along the upper one.
static func offset(key:String,t:float) -> Vector3:
	var lower := LOWER_AXIS.normalized()
	var upper := UPPER_AXIS.normalized()
	var elbow := upper*.066*smoothstep(.22,.64,t)
	if key.begins_with("ElbowStud"): return Vector3.ZERO
	if key.begins_with("ElbowNut"):
		var away := (seat(key)-UPPER).normalized()
		return upper*.0225*smoothstep(.02,.12,t)+(away*.03+upper*.012)*smoothstep(.12,.215,t)+upper*.066*smoothstep(.22,.64,t)
	var lift := smoothstep(0,.16,t)
	if key=="O2Housing": return elbow
	if key=="OutletFlag": return elbow-lower*.033*lift
	if key.begins_with("OutletStud"): return elbow+lower*.022*smoothstep(.438,.715,t)
	if key=="OutletGasket": return elbow+lower*.059*smoothstep(.272,.655,t)
	var pipe := elbow+lower*.122*smoothstep(.085,.49,t)
	if key=="Downpipe": return pipe
	if key=="OutletBolt": return pipe+lower*.061*lift
	if key.begins_with("OutletNut"): return pipe+lower*.04*lift
	return Vector3.ZERO
