## Stock 52 mm throttle of the 2004 SRT-4, its aluminium spacer and everything bolted to them.
## One solution from refs/21-throttle-body 06, 07, 09, the traced photos of PL 14-34 and
## 14-46 Figs 61 and 62, the painted manifold 20/02 and four engine bays: about 1 mm across
## the part, 2 mm along the bore. The loose spacers in 21/07 give the spacer.
## Part frame: x to the idle motor and the position sensor, y up through the idle housing,
## z = 0 on the mounting face, growing to the hose lip. mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const BODY := preload("res://assets/throttle.res")
const SPACER := preload("res://assets/throttle_spacer.res")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ACROSS := Basis(Vector3(0,0,1),Vector3(1,0,0),Vector3(0,1,0))     # lathe axis along the spindle
const ALONG := Basis(Vector3(1,0,0),Vector3(0,0,1),Vector3(0,-1,0))      # lathe axis along the bore
const SIDE := Basis(Vector3(0,1,0),Vector3(0,0,1),Vector3(1,0,0))       # outline in (y, z), extruded along the spindle

## Middle of the flange on the manifold and its frame. One pose fits the mating face and the bore of
## a bare casting, a black casting (each within about 1 px) and the spacer on 20/02. About 1.5 mm and 1 degree.
const NECK := Vector3(264.8,121.6,-227.7)
const DIR := Vector3(.8299,-.3922,.3968)
const ROLL := -.1799
const GASKET := 1.0
const SPACER_LENGTH := 25.7
const FACE := NECK+DIR*(SPACER_LENGTH+GASKET)
const BOLTS := [Vector2(33.8,-28.6),Vector2(-33.8,28.6)]
const SEAT := 38.0
const BOLT_LENGTH := 90.0
const LIP := 69.6
const SNOUT_R := 31.0
const BEAD_R := 33.0
const BORE_R := 26.0
## The spindle sits 1 mm above the middle of the bore.
const SPINDLE := Vector2(1,23.6)
const PLATE_SCREW := 11.3
const IDLE := Vector2(49.6,29.3)          # axis of the idle motor
const IDLE_MOUTH := 34.9
const MOTOR_END := 69.0
## Mouth of the upright and the way it leans.
const UPRIGHT := Vector3(-20.9,69.9,32)
const LEAN := .188
const RING_Z := -36.0
## Purge connection on the round part of the spacer, beside its crown.
const TAP := Vector3(-18.6,43.4,-14.5)
## Way out of the idle motor's socket, up and towards the neck in three bays.
## PL 14-34 draws the same motor turned about 50 degrees further back.
const PLUG_UP := Vector3(0,.70711,-.70711)
const PLUG_X := 73.0
const TPS_FACE := 48.3
## Foot of the sensor's socket. Its mouth is 21 mm further out.
const TPS_SOCKET := Vector3(56,2.6,33)
const CAM := Vector2(-68.6,-79.8)
const GROOVE_X := -73.8
## Steel lever of the cable cam and its stop arm, (y, z) seen along the spindle, throttle closed.
const LEVER := [38.7,23.6,38.3,29.6,34.8,36.6,31.2,40.4,27.6,42.9,20,46.1,11.8,48.1,4,48.6,-.6,47.6,-1.2,39.8,-26,39.8,-26,31.1,-20,27.1,-11,19.6,-7,14.1,1,12.6,9,13,16.3,13.6,24.4,13,31.7,12.9,36.6,18]
## Rim of the cam: angle from the hose side towards the idle housing, radius.
const RIM := [-41,28.4,-30,27.2,-15,26,0,25.4,10,26.2,25,28.6,40,32.2,52,35.4,66,37.2,80,37.6,95,37.2,108,34.6]
const GROOVE_DEPTH := 7.0
const RETURN_STEPS := 6


static func frame() -> Basis:
	var z := DIR.normalized()
	var x := Y.cross(z).normalized()
	return Basis(x,z.cross(x),z)*Basis(Z,ROLL)


static func seat() -> Transform3D:
	return Transform3D(frame(),FACE)


static func _put(mesh:Mesh,at:=Vector3.ZERO,turn:=Basis.IDENTITY) -> Array:
	var b := frame()
	return [mesh,Transform3D(b*turn,(FACE+b*at)*K.MM)]


static func _ring(points:Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0,points.size(),2): out.append(Vector2(points[i],points[i+1]))
	return out


static func _lathe(points:Array,at:Vector3,turn:=ACROSS,sides:=32,smooth:=true) -> Array:
	return _put(K.lathe(_ring(points),sides,smooth),at,turn)


static func body() -> ArrayMesh:
	return K.merge([_put(BODY)])


static func spacer() -> ArrayMesh:
	return K.merge([_put(SPACER),_nipple(TAP,Y)])


## Pressed steel nipple, the same drawing for the purge line and the PCV hose.
static func tail(depth := 9.0, reach := 26.5) -> ArrayMesh:
	return K.lathe(_ring([2.85,-depth,4.8,-depth,4.8,-.2,6.4,0,6.4,1.4,5,2.2,4.1,2.4,4.1,reach-3.5,4.9,reach-2.5,4.9,reach-.9,4.1,reach,2.85,reach,2.85,-depth]),28)


static func _nipple(at:Vector3,axis:Vector3) -> Array:
	return _put(tail(),at,Basis(Quaternion(Y,axis)))


static func ring() -> ArrayMesh:
	var section := K.circle(1.72,Vector2(34.05,RING_Z),18)
	section.append(section[0])
	return K.merge([_put(K.lathe(section,72),Vector3.ZERO,ALONG)])


## One keyhole gasket covers both lands. Outline scaled from the stock gasket photo 2125_7747.
static func gasket() -> ArrayMesh:
	var edge := K.circle(39.6,Vector2.ZERO,80)
	for p:Vector2 in BOLTS: edge.append_array(K.circle(9.7,p,28))
	edge=Geometry2D.convex_hull(edge)
	edge.resize(edge.size()-1)
	edge=Geometry2D.merge_polygons(edge,BlockHead._at(K.rounded_rect(38.4,40,2.4),Vector2(12.05,33.8)))[0]
	var hole := Geometry2D.merge_polygons(K.circle(28.5,Vector2.ZERO,80),BlockHead._at(K.rounded_rect(25.3,31.9,1.5),Vector2(10.7,31.4)))[0]
	var holes := [hole]
	for p:Vector2 in BOLTS: holes.append(K.circle(4.7,p,24))
	return K.merge([_put(BlockHead._drilled(edge,holes,GASKET),Z*-GASKET*.5)])


## Both body bolts, the sensor and motor screws, the cup that closes the drilling in the upright.
static func hardware() -> ArrayMesh:
	var parts := []
	var bolt := Bolt.make(8,1.25,BOLT_LENGTH,6.7,7.6)
	for p:Vector2 in BOLTS: parts.append(_put(bolt,Vector3(p.x,p.y,SEAT),Basis(X,-PI*.5)))
	for s in [-1,1]: parts.append(_lathe([0,-9,1.95,-9,1.95,0,3.9,0,3.9,1.1,3.3,2.4,0,2.7],Vector3(TPS_FACE+3.6,SPINDLE.x+s*17.2,SPINDLE.y),ACROSS,20))
	var ear := ear_at()
	parts.append(_lathe([0,-20,2.4,-20,2.4,0,4.6,0,4.6,1.2,3.6,1.2,3.6,4.2,0,4.2],Vector3(IDLE_MOUTH+10.2,ear.x,ear.y),ACROSS,20))
	var lean := Basis(Z,LEAN)
	parts.append(_put(K.lathe(_ring([0,-3.6,7.8,-3.6,9.4,-2.2,9.7,-.9,9.2,-.9,7.4,-2.7,0,-2.9]),32),UPRIGHT-lean.y*1.4,lean))
	return K.merge(parts)


## Screw of the idle motor, opposite its plug: (y, z).
static func ear_at() -> Vector2:
	return IDLE-Vector2(PLUG_UP.y,PLUG_UP.z)*28.0


## Ports in engine mm. +z leaves the socket. +y points at the latch of the idle motor, which
## faces away from the body. The sensor's row of pins runs along x and its latch sits at the +x end.
static func port(idle:bool) -> Transform3D:
	var b := frame()
	if idle:
		return Transform3D(b*Basis(X.cross(PLUG_UP),X,PLUG_UP),FACE+b*(Vector3(PLUG_X,IDLE.x,IDLE.y)+PLUG_UP*20))
	return Transform3D(b*Basis(Y,-X,Z),FACE+b*TPS_SOCKET)


static func pins(idle:bool) -> Array:
	if idle: return [Vector2(2.4,1.3),Vector2(-2.4,1.3)]
	return [Vector2(-7.2,0),Vector2.ZERO,Vector2(7.2,0)]


static func _socket(idle:bool,shell_parts:Array,pin_parts:Array) -> void:
	var at := port(idle)
	var shell := K.rounded_rect(15.5 if idle else 29.5,15 if idle else 17,3 if idle else 7)
	var mouth := K.rounded_rect(11.5 if idle else 25.0,9.0 if idle else 12.6,2 if idle else 5.6)
	shell_parts.append(F.piece(K.extrude(shell,12),at*Vector3(0,0,4),at.basis))
	shell_parts.append(F.piece(K.frame_plate(shell,mouth,11),at*Vector3(0,0,15.5),at.basis))
	if idle: shell_parts.append(F.plate(7,3,1,6,at*Vector3(0,8.7,15),at.basis))
	else: shell_parts.append(F.plate(3,7,1,6,at*Vector3(15.8,0,15),at.basis))
	for pin:Vector2 in pins(idle): pin_parts.append(F.piece(K.box(Vector3(.9 if not idle else 1.4,.9 if idle else 2.0,7)),at*Vector3(pin.x,pin.y,13),at.basis))


## 4606196 on the oval face of the spindle, socket to the hose side (refs/21/07, PL 14-34).
static func sensor() -> Dictionary:
	var shell := []
	var contacts := []
	var hull := K.circle(13.0,SPINDLE,32)
	for s in [-1,1]: hull.append_array(K.circle(5.4,SPINDLE+Vector2(s*17.2,0),20))
	hull=Geometry2D.convex_hull(hull)
	hull.resize(hull.size()-1)
	shell.append(_put(BlockHead._drilled(hull,[K.circle(2.3,SPINDLE+Vector2(17.2,0),16),K.circle(2.3,SPINDLE-Vector2(17.2,0),16)],3.6),X*(TPS_FACE+1.8),SIDE))
	# Round housing over the spindle, running out into the foot of the socket.
	var case := K.circle(15.5,SPINDLE,40)
	case.append_array(BlockHead._at(K.rounded_rect(30,14,6),Vector2(TPS_SOCKET.y,TPS_SOCKET.z+2)))
	case=Geometry2D.convex_hull(case)
	case.resize(case.size()-1)
	shell.append(_put(K.extrude(case,13.4),X*(TPS_FACE+3.5+6.7),SIDE))
	shell.append(_lathe([0,0,9.6,0,9.6,3.2,8.8,4.0,6.4,4.0,6.4,6.6,5.6,7.4,0,7.4],Vector3(TPS_FACE+16.9,SPINDLE.x,SPINDLE.y),ACROSS,36))
	_socket(false,shell,contacts)
	return {"plastic":K.merge(shell),"pins":K.merge(contacts)}


## Idle motor 4861655AB, PL 14-34 and refs/21/07. The windowed nose and its seals enter the
## stepped bore, the flange carries one screw, the plug lies along the body.
static func idle_motor() -> Dictionary:
	var steel := []
	var plastic := []
	var at := Vector3(0,IDLE.x,IDLE.y)
	# PL 14-34, scaled by the can: tip, windowed cage with the metering spool, pilot, flange, can.
	steel.append(_lathe([9.6,-39.4,12.6,-39.4,13.9,-38,13.9,-36.6,12.3,-36.4,12.3,-33.6,13.9,-33.4,13.9,-28.6,19.1,-28.2,19.1,-26.2,9.6,-26.2,9.6,-39.4],at+X*IDLE_MOUTH,ACROSS,40))
	for i in 4:
		var a := i*PI*.5+PI*.25
		steel.append(_put(K.box(Vector3(17.4,6.2,2.2)),at+X*(IDLE_MOUTH-17.6)+Vector3(0,cos(a),sin(a))*17.9,Basis(X,a-PI*.5)))
	steel.append(_lathe([0,-33,7,-33,10.2,-31.4,10.2,-23,5.6,-22,5.6,-19,12.4,-18.4,12.4,-12,5.6,-11.5,5.6,-9,0,-9],at+X*IDLE_MOUTH,ACROSS,32))
	steel.append(_lathe([0,-9,19.1,-9,19.1,-8.6,17.6,-8.4,17.6,-5.6,19.1,-5.4,19.1,0,0,0],at+X*IDLE_MOUTH,ACROSS,44))
	for seal in [[13.1,-35,1.12],[18.4,-7,1.12]]:
		var section := K.circle(seal[2],Vector2(seal[0],seal[1]),12)
		section.append(section[0])
		plastic.append(_put(K.lathe(section,44),at+X*IDLE_MOUTH,ACROSS))
	var ear := ear_at()
	var flange := K.circle(21.6,IDLE,48)
	flange.append_array(K.circle(7.0,ear,24))
	flange=Geometry2D.convex_hull(flange)
	flange.resize(flange.size()-1)
	steel.append(_put(BlockHead._drilled(flange,[K.circle(2.7,ear,16)],10.2),X*(IDLE_MOUTH+5.1),SIDE))
	steel.append(_lathe([0,10,20,10,20,24.6,18.8,25.4,18.8,27.4,20,28.2,20,31.2,18.4,34.6,0,35.5],at+X*IDLE_MOUTH,ACROSS,48))
	plastic.append(_lathe([0,-.4,8.8,-.4,8.8,11,7.8,12,0,12],at+X*MOTOR_END,ACROSS,28))
	var up := PLUG_UP
	plastic.append(_put(K.box(Vector3(11.4,18,13)),at+X*(MOTOR_END+5.4)+up*10,Basis(X,up,X.cross(up))))
	_socket(true,plastic,steel)
	return {"motor":K.merge(steel),"connector":K.merge(plastic)}


## Radius of the cable track and of the rim at an angle, degrees.
static func rim(angle:float) -> float:
	for i in range(2,RIM.size(),2):
		if angle<=RIM[i]: return lerpf(RIM[i-1],RIM[i+1],inverse_lerp(RIM[i-2],RIM[i],angle))
	return RIM[-1]


static func _spin(angle:float,r:float) -> Vector2:
	var a := deg_to_rad(angle)
	return Vector2(sin(a),cos(a))*r            # (y, z) from the spindle


## Moulded cam of the cable on its steel lever, turning with the plate about the spindle.
## Seen edge-on in refs/21/06 and from the bore side in 09. The side away from the
## hose is an estimate.
static func linkage() -> Dictionary:
	var parts := []
	var o := SPINDLE
	var track := PackedVector2Array()
	var edge := PackedVector2Array()
	for i in 61:
		var a := lerpf(RIM[0],RIM[-2],i/60.)
		edge.append(_spin(a,rim(a)))
		track.append(_spin(a,rim(a)-GROOVE_DEPTH))
	var back := PackedVector2Array([Vector2(24,-11.5),Vector2(12,-11.5)])
	back.append_array(_arc(11.5,195,285))
	for list:PackedVector2Array in [edge,track]: list.append_array(back)
	# Two flared cheeks and the floor of the groove.
	var hole := K.circle(4.9,Vector2.ZERO,28)
	parts.append(_turned(BlockHead._drilled(track,[hole],CAM.x-CAM.y-.4),(CAM.x+CAM.y)*.5))
	for side in [-1.,1.]:
		var outer := (CAM.x if side>0 else CAM.y)
		parts.append(_turned(BlockHead._drilled(edge,[hole],2.0),outer-side*1.0))
		var flare := SurfaceTool.new()
		flare.begin(Mesh.PRIMITIVE_TRIANGLES)
		flare.set_smooth_group(0)
		for i in 60:
			var q := []
			for j in [i,i+1]:
				for deep in [false,true]:
					var p:Vector2 = track[j] if deep else edge[j]
					q.append(Vector3(GROOVE_X+side*1.4 if deep else outer-side*2.0,p.x,p.y)*K.MM)
			for id in ([0,2,1,1,2,3] if side>0 else [0,1,2,1,3,2]): flare.add_vertex(q[id])
		flare.generate_normals()
		parts.append([flare.commit(),Transform3D.IDENTITY])
	# Cable end in its seat near the lower end of the track.
	var barrel := _spin(-34,21.5)
	parts.append([K.lathe(_ring([0,-5.2,3.4,-5.2,3.4,5.2,0,5.2]),20),Transform3D(ACROSS,Vector3(GROOVE_X,barrel.x,barrel.y)*K.MM)])
	parts.append([K.lathe(_ring([4.9,0,10,0,10,14,8.6,15.6,4.9,15.6,4.9,0]),30),Transform3D(ACROSS,Vector3(CAM.x+3,0,0)*K.MM)])
	# Lever plate, rivet and the stop arm that meets the tab of the body.
	var steel := []
	var plate := _ring(LEVER)
	for i in plate.size(): plate[i]-=o
	steel.append(_turned(BlockHead._drilled(plate,[K.circle(4.9,Vector2.ZERO,28)],2.4),-67.0))
	var arm := _ring([-38.3,-8.8,-51,-8.8,-51,-8.1,-66,-8.1,-68.2,-8.1,-68.2,-27,-59.6,-27,-58.4,-23.6,-56.6,-21.4,-53.8,-20.6,-38.3,-20.6])
	steel.append([K.extrude(arm,2.4),Transform3D(Basis.IDENTITY,Vector3(0,0,38.6-o.y)*K.MM)])
	steel.append([K.lathe(_ring([0,-1.2,3.2,-1.2,3.2,1.4,2.4,2.2,0,2.4]),20),Transform3D(ACROSS,Vector3(-65.8,20.5,3)*K.MM)])
	return {"cam":K.merge(parts),"lever":K.merge(steel)}


static func _arc(r:float,from:float,to:float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 13: out.append(_spin(lerpf(from,to,i/12.),r))
	return out


static func _turned(mesh:Mesh,at:float) -> Array:
	return [mesh,Transform3D(SIDE,X*at*K.MM)]


static func spindle() -> ArrayMesh:
	var parts := [[K.lathe(_ring([0,-81.4,4.4,-81.4,4.8,-81,4.8,42,3.6,42,3.6,48,0,48]),28),Transform3D(ACROSS,Vector3.ZERO)]]
	parts.append([K.box(Vector3(6.6,7.6,3)),Transform3D(Basis.IDENTITY,X*50*K.MM)])
	parts.append([K.lathe(_ring([4.8,-1.6,8.4,-1.6,8.4,0,4.8,0,4.8,-1.6]),24),Transform3D(ACROSS,X*CAM.y*K.MM)])
	return K.merge(parts)


## The plate closes 1 mm below the spindle's middle. Relief and marks as on refs/21/09.
static func plate() -> ArrayMesh:
	var disc := K.circle(BORE_R-.22,Vector2(0,-SPINDLE.x),64)
	return K.merge([[K.extrude(disc,1.6),Transform3D.IDENTITY]])


static func plate_screws() -> ArrayMesh:
	var parts := []
	for x in [-PLATE_SCREW,PLATE_SCREW]:
		parts.append([K.lathe(_ring([0,-4,1.9,-4,1.9,2.6,3.5,2.6,3.5,4.2,2.9,5,1.7,5,1.5,3.6,0,3.6]),20),Transform3D(ALONG,X*x*K.MM)])
	return K.merge(parts)


static func plate_xf() -> Transform3D:
	var b := frame()
	return Transform3D(b,(FACE+b*Vector3(0,SPINDLE.x,SPINDLE.y))*K.MM)


## Red bush on the bearing, inside the springs.
static func sleeve() -> ArrayMesh:
	return K.merge([_lathe([5,-49.9,8.2,-49.9,8.2,-42.4,5,-42.4,5,-49.9],Vector3(0,SPINDLE.x,SPINDLE.y))])


## Bracket of the throttle cable, a pressed shelf above the cam with its inner edge turned
## down. Outline from PL 14-34 and 14-46 Fig. 61, matched in both pictures (about 5 mm).
## It goes on before the throttle with two screws that no picture shows, so they are left out.
## The rear end and the tab that holds the cable are estimates.
const CABLE_Z := -18.0
## z, outer edge, bend, lip (x, y).
const SHELF := [[-20.,-86.,-61.,-58.,57.5],[0.,-88.,-55.,-52.,56.],[25.,-88.,-53.,-49.5,55.5],[42.,-85.,-52.5,-48.9,55.],[57.,-83.,-49.5,-45.,55.5],[70.,-76.5,-46.,-40.5,56.],[76.,-70.5,-44.5,-39.6,56.],[82.5,-60.,-43.,-38.8,56.5]]


static func cable_bracket() -> Dictionary:
	var pull := _spin(90,rim(90)-GROOVE_DEPTH+.8)+SPINDLE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var last := PackedVector3Array()
	var first := PackedVector3Array()
	for row:Array in SHELF:
		var out:float = row[1]
		var bend:float = row[2]
		var lip := Vector2(row[3],row[4])
		var down := (lip-Vector2(bend,66.2)).normalized()
		var side := Vector2(down.y,-down.x)*2.4
		if side.x>0: side=-side
		var ring := PackedVector3Array()
		for p:Vector2 in [Vector2(out,66.2),Vector2(bend,66.2),lip,lip+side,Vector2(bend+side.x*.5,63.8),Vector2(out,63.8)]: ring.append(Vector3(p.x,p.y,row[0]))
		if not last.is_empty(): BlockHead._strip(st,ring,last)
		else: first=ring
		last=ring
	for end in [first,last]:
		for tri in [[0,1,4],[0,4,5],[1,2,3],[1,3,4]]:
			for k in (tri if end==last else [tri[0],tri[2],tri[1]]): st.add_vertex(end[k]*K.MM)
	st.generate_normals()
	var steel := [_put(st.commit())]
	var tab := PackedVector2Array([Vector2(-84,64.5),Vector2(-84,24),Vector2(-81,21),Vector2(-66.6,21),Vector2(-63.6,24),Vector2(-63.6,64.5)])
	steel.append(_put(BlockHead._drilled(tab,[K.circle(5.6,Vector2(GROOVE_X,pull.x),24)],2.4),Z*CABLE_Z))
	var at := Vector3(GROOVE_X,pull.x,CABLE_Z)
	var boot := _put(K.lathe(_ring([1.3,-34,4.4,-34,4.8,-20,7,-19,7,-3,8.4,-2.6,8.4,-1.4,5.4,-1.2,5.4,1.4,7.4,1.6,7,5,3.4,12,1.3,12,1.3,-34]),24),at,ALONG)
	return {"steel":K.merge(steel),"boot":K.merge([boot])}


## Pull wire and the two return springs. At full travel the wire leaves the track through
## 82 degrees and the springs wind up by the same angle. Prebuilt poses keep both ends seated.
static func return_pose(angle:float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turned := rad_to_deg(angle)
	var lie := func(a:float,r:float) -> Vector3:
		var p := _spin(a,r)
		return Vector3(GROOVE_X,p.x,p.y)
	var leave := rim(90)-GROOVE_DEPTH+.8
	var wire := PackedVector3Array([Vector3(GROOVE_X,leave,CABLE_Z-SPINDLE.y)])
	for i in 33:
		var a := lerpf(90,minf(-34+turned,89.),i/32.)
		wire.append(lie.call(a,lerpf(leave,rim(a-turned)-GROOVE_DEPTH+.8,smoothstep(0,.25,i/32.))))
	K.tube(wire,.78,10,true,st)
	for spring in 2:
		var phase := spring*PI
		var coil := PackedVector3Array()
		for i in 121:
			var t := i/120.
			var a := phase-PI*.75-(TAU*5+angle)*t
			coil.append(Vector3(-38.6-spring*1.9-22.6*t,12.0*sin(a),12.0*cos(a)))
		K.tube(coil,1.0,10,true,st)
	# The outer spring hooks round the foot of the stop arm.
	var hook := PackedVector3Array()
	for i in 25:
		var a := i*TAU/12.
		hook.append(Vector3(-61.2-i*.16,-14.5+7*sin(a),13.6+3.4*cos(a)).rotated(X,-angle))
	K.tube(hook,1.0,8,true,st)
	st.generate_normals()
	return st.commit_to_arrays()


static func returns() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses := []
	for i in range(1,RETURN_STEPS+1):
		mesh.add_blend_shape("Pull%d"%i)
		poses.append(return_pose(PI*.5*i/RETURN_STEPS))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,return_pose(0),poses)
	return mesh
