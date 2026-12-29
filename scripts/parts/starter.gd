## 4727314AB, Mitsubishi M000T90482 / Lester 17911, PL 8F-40/41 Figs. 24–27. Permanent
## magnet, planetary drive, 1.2 kW, ten teeth. The mounting face, its pockets and the three
## ears are traced from a face-on photo of a rebuilt factory unit, scaled and placed on the
## block's own screw holes (0.2 mm). That puts the pinion 159.7 mm from the crankshaft, where
## the 139 teeth of the ring gear want it, and shows that the register is not centred on
## the pinion but 5 mm further out. Lengths come from a side view, about 1.5 mm. Depth of the
## pockets, the ribs and everything inside are estimates. Engine axes, millimetres.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const R = preload("res://scripts/parts/rotating.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const PINION_TEETH := 10
const PINION_TIP := 14.0
# All in (−Z, Y): pinion and motor, register in the opening of the rear plate, solenoid.
const AXIS := Vector2(151.9,48.3)
const REGISTER := Vector2(156.9,48.9)
const SOLENOID := Vector2(186.4,101.7)
# Upper, middle and lower ear on the engine.
const HOLES := [Vector2(150.3,109.1),Vector2(213,67.9),Vector2(189,.6)]
# The same three in the frame of the T850 case, (−Z, Y).
const MOUNTS := [Vector2(160.7,86.2),Vector2(216.25,37.8),Vector2(184,-24.5)]
const MOUNT_LENGTH := 57.0 # M10 × 1.5, Mopar 6506499AA (3)
# Starter contacts the engine side of the upper plate, not the ring gear.
const FACE := BlockHead.BELL_X
# Back of the clutch housing under the heads of the upper and lower screw, case frame.
const REAR_SEAT := 238.0
# Depth of each ear, side photo. The middle one takes a plain hole and a dowel sleeve.
const EARS := [22.5,17.0,17.0]
const STAY := 3.0
const SLEEVE := 7.5
const PARK_X := R.FLYWHEEL_X-9.0
# Through bolts of the motor, measured from the pinion.
const TIES := [Vector2(29.5,-11.1),Vector2(-28.6,12.3)]
# Away from the motor through the solenoid, and square to that, forward and down.
const UP := Vector2(.543,.840)
const SIDE := Vector2(.840,-.543)
const POST_UP := 13.0
const POST_DOWN := 10.5
const BLADE := 12.5
const CAP_X := -115.5
# Outlines of the mounting face in (−Z, Y) from the pinion.
const FLANGE := [9.1,67.1,8,67.7,7.3,68.8,5.6,70,3,71.4,-0.4,72.2,-3.1,72.2,-6,71.6,-8,70.7,-9.9,69.1,-11.5,67,-14.7,60.8,
	-25.2,42,-35.2,23.3,-38,16.9,-39.6,11.9,-40.4,8.5,-41,4.5,-41.2,1.3,-41,-3,-40.6,-6.7,-39.9,-9.6,-39.2,-12,-37.5,-16.4,
	-35.1,-21.1,-33,-24.3,-30.4,-27.6,-27.7,-30.6,-25.5,-32.5,-22.6,-34.8,-19.3,-37.1,-17.3,-38.3,-12.9,-40.4,-1.5,-44.6,
	19.3,-52.9,34.4,-58.5,35.7,-58.7,37.5,-58.8,40.8,-58.3,43,-57.4,45,-55.8,46.9,-53.4,48.3,-50.5,69.3,8.8,71.4,14.2,71.9,16.1,
	72.2,18.1,72.3,20.8,71.9,23,70.9,25.4,69.6,27.3,67.6,28.9,58.5,35,56.2,36.3,54.6,37,54.3,36.8,52.7,37.1,51,37,49.2,36.9,
	47.2,37.3,45.9,38,44.4,39.1,43.1,40.6,42.4,42.2,42.1,43.6,42.2,45,41.3,46,36.9,49,32.3,52.2,29.2,54.3,25,57.2,23.4,58.3,
	22.3,57.7,20.9,56.9,19.2,56.5,17.1,56.8,15,57.6,12.7,59.3,11.6,60.9,10.8,62.9,10.5,64.7,10.4,65.9]
const WELL_A := [56.6,32.5,55.7,33.3,54.3,33.7,52.6,33.3,50.7,33.1,48.3,33.7,45.8,34.8,43.8,36,42,37.5,40.9,39.3,40.3,41.2,
	39.8,43,38.9,44.2,36.2,46.1,34.2,47.3,32.7,47.3,31.5,46.4,28.5,41.4,28.1,40,28.7,38.8,30.9,37.1,33.9,34.7,37.3,31.4,40.4,27.5,
	43.2,23.2,44.7,20.2,45.4,18.7,46.6,18,48.1,18,49.3,18.8,50,20.6,50.6,23.5,51.4,25.1,52.8,27,54.2,28.3,56.1,29.9,57,31.3]
const WELL_B := [29.2,48.5,29.6,49.9,28.8,50.9,26.2,52.8,24.1,53.9,22.6,54,20.1,53.5,17.9,53.3,15.5,54,12.8,55.7,11.2,56.6,
	9.8,56.6,8.7,55.5,7.5,53.7,5.6,51.6,3.7,50,2.5,48.8,2.3,47.6,3.1,46.5,4.7,45.7,6.8,45.5,9.9,45.3,13,45,16.7,44.1,20.3,42.8,
	22.9,41.8,24.4,41.6,25.5,42.4]
const DISH_A := [62.6,5.6,61.9,6.4,60.4,7.4,56.5,9.2,53.4,11.1,51.2,13,49.9,13.4,48.6,13,47.9,11.6,48,9.3,48.3,6.2,48.4,2.7,
	48.1,-1.5,47.3,-6.4,45.9,-11.5,44.1,-15.9,41.8,-19.9,39.2,-23.8,35.8,-28.2,32.8,-31.8,32,-33.5,32.1,-34.9,33,-36.2,33.9,-36.5,
	36.2,-36.2,39.4,-36.3,42.2,-37.1,45.1,-38.5,46.1,-38.4,46.6,-37.8]
const DISH_B := [-2.9,45.9,-2.3,46.9,-2.5,48.1,-3.7,49.3,-6.5,50.5,-9.7,52.3,-11.7,54.5,-13,55.4,-14.2,55.2,-15.3,53.7,
	-17.9,48.8,-20.4,43.8,-21.9,40.9,-21.8,39.5,-20.8,39,-19.4,39.1,-17.3,40.3,-14.1,42.2,-10.6,43.4,-6.9,44.2,-4.5,44.7]
const DISH_C := [28.2,-38.8,27.5,-37.9,26.4,-37.3,25,-37.5,22.9,-38.7,18.5,-40.7,14.4,-42,10.8,-42.8,9.5,-43.4,9.2,-44.5,
	10.2,-45.6,12.8,-46.7,17.2,-48.3,22.4,-50.5,24.5,-51,25.5,-50.4,25.6,-49.4,25.5,-47.5,26,-45.1,27.3,-42.6,28.2,-40.5]
const CORE_A := [39.8,15,39.8,16.6,38.5,19.9,36.3,23.5,33.3,27.4,30,30.8,27.1,33.1,25.1,34.3,23.8,34.1,22.7,32.6,18.8,25.8,
	18.5,24.6,19.5,23,22,20.8,24.6,18.1,27,14.9,27.9,12.8,28.5,11.6,29.7,11.4,31.8,12.1,35.2,13.5,38.4,14.3]
const CORE_B := [20.7,34.8,20.8,36.2,19.9,37.1,16.5,38.6,12.7,39.5,8.8,40.1,4.5,39.9,0.5,39.5,-1.9,39.1,-3.1,38.5,-3.6,37.2,
	-3.7,34.8,-3.4,32.5,-2.7,31.4,-1.6,30.7,0.4,30.4,4,30.2,7.8,29.3,12.1,27.6,14.7,26.6,16.2,27.3]
const CORE_C := [40.2,11.5,38.9,11.6,36.5,11.1,32.7,10.1,30.5,9.3,29.9,8.1,29.9,5.4,30.1,2.1,30.1,-0.6,29.6,-3.3,30.1,-4.7,
	32.9,-6,36.4,-7.3,39.4,-8.4,40.9,-8.2,41.4,-7.2,41.8,-4.3,42,0.4,41.7,5.4,41.3,9.3,40.9,11]
const CORE_D := [35.2,-20.5,33.4,-19.4,29.3,-17.4,25.9,-16,24.9,-16.2,23.9,-18.3,21.7,-21.2,18.6,-24.7,16.2,-26.6,16.2,-27.8,
	18.1,-30.9,19.5,-33.1,20.8,-33.3,23,-31.6,27.8,-28.1,32,-24.2,34.5,-21.3]
const CORE_E := [3.2,-32.7,3.2,-31.2,2.3,-28.8,0.8,-26.8,-0.9,-26.1,-3.4,-25.8,-7.3,-25.2,-11.7,-23.5,-15.6,-21.2,-19.2,-18.2,
	-22.3,-14.5,-24.3,-11.4,-25,-9.9,-26.1,-9.5,-28.4,-10.3,-30.3,-11.4,-30.9,-12.6,-30,-14.8,-27.7,-18.2,-24.7,-22.1,-21.4,-25.5,
	-16.9,-28.9,-12.1,-31.4,-6.5,-32.9,-1.5,-33.4,1.8,-33.2]
const CORE_F := [-16.1,28.2,-17.7,28.7,-19.3,28,-22.4,25.6,-25.1,22.9,-27.2,20.4,-27.4,18.9,-26.3,17.7,-23.5,16,-22.1,15.8,
	-20.6,17,-17.9,19.7,-15.7,21.6,-15.2,22.9,-15.2,25.6,-15.5,27.4]
const CORE_G := [-26.4,5.7,-27.6,6.4,-30.4,7.1,-32.8,7.1,-33.5,6.2,-34.1,2.6,-34.2,-2.1,-34.1,-5.4,-33.5,-7.1,-32.1,-7.9,
	-29.5,-7.6,-26.8,-6.7,-25.8,-5.8,-25.7,-3.9,-26.1,-0.5,-26.1,2.7,-25.9,4.7]
# Cuts of the nose for the ring gear: direction of the plane and its distance from the shaft.
const CUTS := [[180.5,11.3],[197.8,10.8],[223.7,15.5]]
const NOSE := [[0.,34.],[6.5,31.5],[14.,29.6],[20.,27.5],[26.,25.2],[32.,22.2],[38.,18.6],[43.,15.2],[46.6,12.9],[48.4,11.9],[49.2,10.8]]
const WINDOW := 4 # station of NOSE where the bearing boss closes the window


static func _yz(v:Vector2,c:=0.0) -> Vector3:
	return Vector3(FACE+c,v.y,-v.x)


static func axis() -> Vector3:
	return _yz(AXIS,-FACE)


## The register in the frame of the T850 case. The pocket of the bell follows it.
static func pocket() -> Vector3:
	var v := Fit.box(_yz(REGISTER))
	return Vector3(0,v.y,v.z)


static func beside() -> Vector3:
	return Vector3(0,UP.y,-UP.x)


static func across() -> Vector3:
	return Vector3(0,SIDE.y,-SIDE.x)


## Seats for the wiring: base of the battery post under its nut and washer (6101809), and the
## start connector, which PL 9-155 Fig. 124 shows in front of the upper edge of the end cover.
static func feed_post() -> Vector3:
	return _yz(SOLENOID+UP*POST_UP,CAP_X-1.2)


const START_PLUG := Vector3(33,75,-190)
static func start_blade() -> Vector3:
	return START_PLUG


static func ground_seat() -> Vector3:
	return Fit.at(screw_seat(0))


## Turned section about the X axis, given as (radius, station from the mounting face).
static func _turn(at:Vector2,section:Array,sides:=48) -> Array:
	var path := PackedVector2Array()
	for v in section: path.append(Vector2(v[0],v[1]))
	return [K.lathe(path,sides),Transform3D(R.y_to_x(),_yz(at)*K.MM)]


static func _cyl(at:Vector2,radius:float,start:float,end:float,sides:=28) -> Array:
	return _turn(at,[[0,start],[radius,start],[radius,end],[0,end]],sides)


static func _outline(flat:Array,grow:=0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0,flat.size(),2): out.append(AXIS+Vector2(flat[i],flat[i+1]))
	if grow!=0:
		var big := Geometry2D.offset_polygon(out,grow,Geometry2D.JOIN_ROUND)
		if big.size()>0: out=big[0]
	return out


## Plate between two stations with openings.
static func _slab(edge:PackedVector2Array,holes:Array,from:float,to:float) -> Array:
	return [BlockHead._drilled(edge,holes,to-from),Transform3D(R.yz_plane(),Vector3.RIGHT*(FACE+(from+to)*.5)*K.MM)]


## A core in the casting: its wall and, unless it is open at the back, its floor.
static func _core(parts:Array,edge:PackedVector2Array,from:float,to:float,wall:=2.6) -> void:
	var rim := Geometry2D.offset_polygon(edge,wall,Geometry2D.JOIN_ROUND)[0]
	parts.append(_slab(rim,[edge],from,to))
	parts.append(_slab(rim,[],from-2.0,from))


## One ring of the nose: the turned arc from cut to cut, then the cuts themselves.
static func _nose_ring(r:float,skin:float) -> PackedVector2Array:
	const ARC := 72
	const FLAT := 24
	var first:float = CUTS[2][0]+rad_to_deg(acos(minf(1,CUTS[2][1]/r)))
	var last:float = CUTS[0][0]-rad_to_deg(acos(minf(1,CUTS[0][1]/r)))+360
	var out := PackedVector2Array()
	for i in ARC+1: out.append(Vector2.from_angle(deg_to_rad(lerpf(first,last,float(i)/ARC)))*(r-skin))
	for i in range(1,FLAT):
		var a := lerpf(last-360,first,float(i)/FLAT)
		var reach := r
		for cut in CUTS:
			var c := cos(deg_to_rad(a-cut[0]))
			if c>.02: reach=minf(reach,cut[1]/c)
		out.append(Vector2.from_angle(deg_to_rad(a))*reach)
	return out


static func _nose(parts:Array) -> void:
	const ARC := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := []
	var inner := []
	for row in NOSE:
		var ring := PackedVector3Array()
		var bore := PackedVector3Array()
		for v in _nose_ring(row[1],0): ring.append(_yz(AXIS+v,row[0])*K.MM)
		for v in _nose_ring(row[1],3.6): bore.append(_yz(AXIS+v,row[0])*K.MM)
		outer.append(ring)
		inner.append(bore)
	var quad := func(a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
		for v:Vector3 in [a,b,c,a,c,d]: st.add_vertex(v)
	var n:int = outer[0].size()
	st.set_smooth_group(0)
	for k in outer.size()-1:
		for i in ARC:
			quad.call(outer[k][i],outer[k][i+1],outer[k+1][i+1],outer[k+1][i])
			if k<WINDOW: quad.call(inner[k][i],inner[k+1][i],inner[k+1][i+1],inner[k][i+1])
	st.set_smooth_group(-1)
	for k in outer.size()-1:
		if k<WINDOW:
			# Sides of the window.
			quad.call(outer[k][0],outer[k+1][0],inner[k+1][0],inner[k][0])
			quad.call(outer[k][ARC],inner[k][ARC],inner[k+1][ARC],outer[k+1][ARC])
			continue
		for i in range(ARC,n):
			var j := (i+1)%n
			quad.call(outer[k][i],outer[k][j],outer[k+1][j],outer[k+1][i])
	# Back of the bearing boss and the rough-cast tip.
	for end in [[WINDOW,-1],[outer.size()-1,1]]:
		var ring:PackedVector3Array = outer[end[0]]
		var middle := _yz(AXIS,NOSE[end[0]][0])*K.MM
		for i in n:
			var j := (i+1)%n
			for v:Vector3 in ([middle,ring[i],ring[j]] if end[1]>0 else [middle,ring[j],ring[i]]): st.add_vertex(v)
	parts.append([K._finish(st),Transform3D.IDENTITY])


static func pinion() -> ArrayMesh:
	var teeth := PackedVector2Array()
	var hole := PackedVector2Array()
	for t in PINION_TEETH:
		for k in 8:
			var d := Vector2.from_angle(TAU*(t+k/8.0)/PINION_TEETH)
			var radius:float = [9.35,9.7,12.0,PINION_TIP,PINION_TIP,PINION_TIP,12.0,9.7][k]
			teeth.append(d*radius)
			hole.append(d*5.86)
	return K.merge([[K.frame_plate(teeth,hole,12),
		Transform3D(R.yz_plane(),(axis()+Vector3.RIGHT*PARK_X)*K.MM)]])


## Distance from the mounting face to the washer face of a screw on the engine side. Only the
## middle one is turned from there. It clamps the foot of the intake stay, PL 8F-40/41
## Figs. 25 and 26 and PL 9-155 Fig. 124.
static func seat_depth(i:int) -> float:
	return EARS[1]+STAY if i==1 else 0.0


## Washer face and direction of the head of a mounting screw, in the frame of the case.
static func screw_seat(i:int) -> Vector3:
	var eye:Vector2=MOUNTS[i]
	if i==1: return Fit.box(_yz(HOLES[1],-seat_depth(1)))
	return Vector3(REAR_SEAT+(2.0 if i==0 else 0.0),eye.y,-eye.x)


static func screw_head(i:int) -> Vector3:
	return Vector3.LEFT if i==1 else Vector3.RIGHT


## Front face of the intake stay on the middle ear.
static func stay_seat() -> Vector3:
	return _yz(HOLES[1],-EARS[1])


## Mounting face with its five pockets, the raised register with the seven cores inside it,
## and the three ears. The upper and lower screw come through the clutch housing into
## threaded ears, the upper one with the ground eyelet under its head, Fig. 24. The plain
## ear carries a pressed sleeve that locates the starter in the 15 mm counterbore of the bell.
static func _flange(parts:Array,bolts:Array,metal:Array) -> void:
	var edge := _outline(FLANGE)
	var bores := []
	for i in 3: bores.append(K.circle(7.6 if i==1 else 5.2,HOLES[i],32))
	var wells := [_outline(WELL_A),_outline(WELL_B)]
	var dishes := [_outline(DISH_A),_outline(DISH_B),_outline(DISH_C)]
	var bore := K.circle(23.8,AXIS,64)
	var disc := K.circle(41.6,REGISTER,96)
	parts.append(_slab(edge,bores+wells+dishes+[disc],-2.4,0))
	parts.append(_slab(edge,bores+wells+[bore],-5.2,-2.4))
	for well in wells: _core(parts,well,-13,-5.2)
	var cores := []
	for shape in [CORE_A,CORE_B,CORE_C,CORE_D,CORE_E,CORE_F,CORE_G]: cores.append(_outline(shape))
	var tie := []
	for v:Vector2 in TIES: tie.append(K.circle(4.12,AXIS+v,28))
	parts.append(_slab(K.circle(42.2,REGISTER,96),cores+tie+[bore],-2.4,5.6))
	parts.append(_turn(REGISTER,[[39.4,5.6],[42.2,5.6],[41.5,6.6],[40.1,6.6],[39.4,5.6]],96))
	for i in cores.size():
		if i in [2,3]: parts.append(_slab(cores[i],[],-2.4,1.2))
		else: _core(parts,cores[i],-11 if i<2 else -14,-2.4,1.8)
	parts.append(_turn(AXIS,[[23.8,-14],[26.4,-14],[26.4,-5.2],[23.8,-5.2],[23.8,-14]],64))
	# Ears with the webs that run into the housing.
	for i in 3:
		var toward:Vector2 = (AXIS-HOLES[i]).normalized()
		var root:Vector2 = AXIS-toward*31
		var wide:float = [17.0,15.0,17.0][i]
		var hull := K.circle(11.8,HOLES[i],28)
		for s in [-1,1]: hull.append(root+toward.orthogonal()*wide*s)
		var shape := Geometry2D.convex_hull(hull)
		shape.resize(shape.size()-1)
		var cut := Geometry2D.intersect_polygons(shape,edge)
		if cut.size()>0: shape=cut[0]
		parts.append(_slab(shape,[bores[i] if i!=1 else K.circle(5.5,HOLES[i],28)],-EARS[i],-5.2))
	metal.append(_turn(HOLES[1],[[5.5,-12],[7.55,-12],[7.55,SLEEVE-1.1],[6.7,SLEEVE],[5.9,SLEEVE],[5.5,SLEEVE-.5],[5.5,-12]],40))
	var screw := Fastener.make(10,1.5,MOUNT_LENGTH,8.6,9.8)
	for i in 3: bolts.append(Fastener.place(screw,Fit.at(screw_seat(i)),Fit.dir(screw_head(i))))


## Cross-recess pan head, axis along X, head toward +X or −X.
static func _pan(at:Vector2,radius:float,from:float,way:float) -> Array:
	var s := []
	for v in [[0,0],[radius,0],[radius,.9],[radius*.86,2.1],[radius*.55,2.9],[radius*.4,2.95],[radius*.28,1.5],[0,1.5]]:
		s.append([v[0],from+v[1]*way])
	return _turn(at,s,24)


## Aluminium housing, black steel yoke and plated end cover in one line, with the solenoid
## 63.5 mm beside them.
static func build() -> Dictionary:
	var castings := []
	var metal := []
	var bolts := []
	var copper := []
	var insulators := []
	var case_parts := [_turn(AXIS,[[0,-134],[36.05,-134],[36.4,-133.3],[36.4,-82.4],[0,-82.4]],72)]
	metal.append(_turn(AXIS,[[0,-161],[6,-161],[6.5,-160.4],[11.5,-160],[12.4,-157.2],[14.2,-157.2],[16,-159.4],[33,-159.2],
		[35.6,-158],[36.9,-155],[36.9,-148.6],[36.3,-147.6],[36.3,-145.6],[36.9,-144.6],[36.9,-134.9],[36.2,-134.02],[0,-134.02]],72))
	castings.append(_turn(AXIS,[[0,-81.7],[37.9,-81.7],[38.6,-80.8],[38.8,-40],[39.4,-14],[40.4,-5.2],[0,-5.2]],72))
	for v:Vector2 in TIES:
		var d := v.normalized()
		# Swelling of the housing over a through bolt, its hex head and one brush holder screw.
		castings.append([K.tube(PackedVector3Array([_yz(AXIS+d*33.2,-80.6),_yz(AXIS+d*33.4,-24),_yz(AXIS+d*31.5,-6)]),7.0,24)])
		metal.append(_turn(AXIS+v,[[0,-159.3],[4.4,-159.3],[4.4,-160.2],[0,-160.2]],24))
		metal.append(_turn(AXIS+v,[[0,-160.2],[4.05,-160.2],[4.05,-164.4],[3.5,-165],[0,-165]],6))
		metal.append(_pan(AXIS+v.rotated(deg_to_rad(-24))*.9,3.6,-159.3,-1))
		metal.append(_cyl(AXIS+v,2.6,-40,4.0,14))
	# Solenoid: cast seat with two screws, and the hood over the shift lever.
	castings.append(_turn(SOLENOID,[[0,-45],[25.3,-45],[25.3,-38],[24.2,-36.4],[14,-34],[0,-34]],56))
	var hood := PackedVector2Array()
	for q in [Vector2(10.6,20),Vector2(-10.6,20),Vector2(-11.6,-15),Vector2(11.6,-15)]:
		hood.append_array(K.circle(3.6,SOLENOID+UP*(q.y-3.6*signf(q.y))+SIDE*(q.x-3.6*signf(q.x)),12))
	hood=Geometry2D.convex_hull(hood)
	hood.resize(hood.size()-1)
	castings.append(_slab(hood,[],-44,-11.5))
	castings.append(_slab(PackedVector2Array([SOLENOID+UP*-12+SIDE*-16,SOLENOID+UP*-12+SIDE*16,AXIS+UP*30+SIDE*19,AXIS+UP*30+SIDE*-19]),[],-44,-5.2))
	for s:float in [-1,1]:
		var at := SOLENOID+SIDE*18.9*s
		castings.append(_turn(at,[[0,-44.6],[6.6,-44.6],[6.1,-27.2],[0,-27.2]],24))
		metal.append(_pan(at,5.4,-27.2,1))
	metal.append(_turn(SOLENOID,[[0,-101],[23.9,-101],[24.9,-100.2],[25,-99],[25,-46.4],[24.6,-45.02],[0,-45.02]],64))
	insulators.append(_turn(SOLENOID,[[0,CAP_X],[21.6,CAP_X],[23,CAP_X+1.4],[23.6,-103.4],[24.3,-103],[24.3,-101.02],[0,-101.02]],56))
	# Battery post, bare: its nut comes with the cable. The motor post keeps its nut and lead.
	var feed := SOLENOID+UP*POST_UP
	var motor := SOLENOID-UP*POST_DOWN
	metal.append(_turn(feed,[[4.05,CAP_X-1.2],[7.6,CAP_X-1.2],[7.6,CAP_X],[4.05,CAP_X],[4.05,CAP_X-1.2]]))
	copper.append(_cyl(feed,3.75,-133.5,CAP_X+2))
	for k in 12: copper.append(_cyl(feed,4.0,-133.0+k*1.25,-132.5+k*1.25))
	copper.append(_cyl(motor,3.75,-130.5,CAP_X+2))
	for k in 3: copper.append(_cyl(motor,4.0,-130.0+k*1.25,-129.5+k*1.25))
	metal.append(_turn(motor,[[4.05,-119.4],[7.4,-119.4],[7.4,-118.2],[4.05,-118.2],[4.05,-119.4]]))
	metal.append(_turn(motor,[[4.05,-125.9],[7.0,-125.9],[7.5,-125.3],[7.5,-119.4],[4.05,-119.4],[4.05,-125.9]],6))
	copper.append(_turn(motor,[[4.1,-118.2],[7.6,-118.2],[7.6,-116.6],[4.1,-116.6],[4.1,-118.2]]))
	var clip := motor+SIDE*11.5
	copper.append(F.plate(9,1.6,.4,9,_yz(motor.lerp(clip,.6),-117.4),Basis(Vector3(0,UP.y,-UP.x),Vector3.RIGHT,Vector3(0,UP.y,-UP.x).cross(Vector3.RIGHT))))
	copper.append([K.tube(PackedVector3Array([_yz(clip+UP*3,-117.4),_yz(clip-UP*4,-117.6)]),3.7,14)])
	insulators.append([K.tube(K.spline(PackedVector3Array([_yz(clip-UP*3,-117.6),_yz(clip-UP*10,-118),_yz(clip-UP*18+SIDE*-1,-120),
		_yz(AXIS+UP*36+SIDE*7,-125),_yz(AXIS+UP*32+SIDE*6,-127)]),6),3.5,14)])
	insulators.append(F.plate(17,13,3,7,_yz(AXIS+UP*35+SIDE*6,-126.5),Basis(Vector3.RIGHT,Vector3(0,UP.y,-UP.x).cross(Vector3.RIGHT)*-1,Vector3(0,UP.y,-UP.x))))
	# Blade of the solenoid coil, and its short lead to the start connector on the end cover.
	var spade := SOLENOID+SIDE*BLADE
	insulators.append(F.plate(8,12,2,8,_yz(spade,CAP_X-3),Basis(Vector3(0,UP.y,-UP.x),Vector3(0,SIDE.y,-SIDE.x),Vector3.LEFT)))
	copper.append([K.box(Vector3(9,1,6),_yz(spade,CAP_X-5))])
	insulators.append([K.tube(K.spline(PackedVector3Array([_yz(spade,CAP_X-6),_yz(spade,CAP_X-14),START_PLUG+Vector3(34,6,-2),START_PLUG+Vector3(22,1,0)]),6),1.6,10)])
	insulators.append([K.frame_plate(K.rounded_rect(20,18,3),K.rounded_rect(16,14,2),20),Transform3D(R.yz_plane(),(START_PLUG+Vector3(4,0,0))*K.MM)])
	insulators.append(F.plate(20,18,3,8,START_PLUG+Vector3(18,0,0),R.yz_plane()))
	for s:float in [-1,1]: copper.append([K.box(Vector3(13,.8,2.8),START_PLUG+Vector3(9,3.2*s,0))])
	metal.append(F.plate(10,24,1,1.6,START_PLUG+Vector3(13,-11,5),R.yz_plane()))
	var cuts := [[_yz(AXIS,-FACE),Vector3.RIGHT,23.7,FACE-14,FACE+7]]
	for i in 3:
		cuts.append([_yz(HOLES[i],-FACE),Vector3.RIGHT,5.2 if i!=1 else 5.5,FACE-EARS[i]-1,FACE+1])
	cuts.append([_yz(HOLES[1],-FACE),Vector3.RIGHT,11.5,FACE-60,FACE-EARS[1]+.05])
	var housing := [[F.port_shell(K.merge(castings),cuts)]]
	_flange(housing,bolts,metal)
	_nose(housing)
	var drive := [_cyl(AXIS,5.7,-14,47),_turn(AXIS,[[0,-13.4],[21.4,-13.4],[21.4,-3.4],[20.6,-2.6],[16.6,-2.6],[16.2,-4.4],[12,-4.4],[12,1.2],[0,1.2]],56),
		_cyl(AXIS,6.6,30,33)]
	return {"StarterCase":K.merge(case_parts),"StarterHousing":K.merge(housing),
		"StarterBolts":K.merge(bolts),
		"StarterSteel":K.merge(metal),"StarterInsulators":K.merge(insulators),
		"StarterTerminals":K.merge(copper),"StarterDrive":K.merge(drive),"StarterPinion":pinion()}
