## Engine castings and the parts bolted to them. Block, bedplate and oil pan
## have their own modules. The names below keep one set of stations for all.
class_name BlockHead

const S = preload("res://scripts/engine_specs.gd")

const Case = preload("res://scripts/parts/crankcase.gd")
const Pan = preload("res://scripts/parts/oil_pan.gd")
const Head = preload("res://scripts/parts/cylinder_head.gd")
const GENERATOR_UPPER := [Vector2(-197.2,186),Vector2(-114.1,171.3)]
const GENERATOR_LOWER := [Vector2(-177,95.8),Vector2(-114.1,96)]
const GENERATOR_FACE := 95.0
const TIMING_X := Case.TIMING                           # machined front face of block and bedplate
const BELL_X := Case.BELL                               # machined rear face
const BLOCK_LEN := 4 * S.BORE_SPACING + 46.0          # 430
# Reserve the fitted rear plate between the end web and the T850 face.
# Face-to-face pack thickness inferred from the parts photos, in mm.
const REAR_PLATE_THICKNESS := 1.4
const REAR_PLATE_SEAT := REAR_PLATE_THICKNESS + .05
const SHIELD_SCREW := Vector2(-59.4,115.35) # (-Z,Y) on the upper end web
const BLOCK_W := 182.0                                  # Z width at the deck
## Water pump inlet tube. It plugs into the measured bore that opens the pump
## cavity toward the gearbox and is held by one M6 screw. Centre line from the
## catalog drawing of the front corner (view solved on ten block features, 1 mm
## across the drawing). Depth is what the block and the dipstick tube leave.
const INLET_BORE := Vector3(-186,113.9,-102)
const INLET_R := 17.35                                  # hose end, 34.8 mm in the drawing
const INLET_ELBOW_R := 20.4
const INLET_ROUTE := [Vector3(-118,113.9,-103.6),Vector3(-104,113.6,-104.4),Vector3(-91,109.5,-106.4),Vector3(-82,98.5,-110.4),Vector3(-76.5,82,-116.5),
	Vector3(-70.3,62,-126),Vector3(-63.8,44.5,-135.6),Vector3(-58.6,27.2,-146.6),Vector3(-53.5,10.1,-158)]
const INLET_ELBOW := Vector3(-82,98.5,-110.4)
# Coolant hose datums are the ends of the rigid necks in build-frame mm.
static var INLET_DOWN := Vector3(.2406,-.8066,-.5377).normalized()
const INLET_END := Vector3(-53.5,10.1,-158)
static var OUTLET_AXIS := Vector3(.7957,-.1074,-.596).normalized()
const OUTLET_END := Vector3(-167.7,340.8,-211.8)
# Small recovery tube in the filler, distinct from the large radiator outlet.
const RECOVERY_ROOT := Vector3(-246,385,-162.8)
const RECOVERY_LENGTH := 18.0
const INLET_STAY := Vector3(-106.3,149,-97.4)
const INLET_EAR := 4.0
const HEAD_TOP := S.DECK_HEIGHT + 0.71 + S.HEAD_HEIGHT                 # cam cover parting line
const BEDPLATE_BOTTOM := Pan.RAIL
const PAN_LEGS := Pan.LEGS
# Tapped for the three bellhousing screws, (−Z, Y): front, top rear, eye.
const BELL_TAPS := [Vector2(83.4,185.3),Vector2(-72.9,185.6),Vector2(-167.65,36.1)]
# Front pads for bending brace 4891550AA, outer pair and gearbox end.
const DAMPER_SEAT := 35.0 # bolt flange, outboard of the damper's inner face
const BRACE_PADS := [Vector3(40.05,-25.03,-139.93),Vector3(71.27,-44.14,-139.93),Vector3(144.74,-43.99,-139.93)]
## Screws of the oil pump, 28 N.m. Two more holes take the rear timing cover.
const OIL_PUMP_MOUNTS := [Vector2(-34.0,83.0),Vector2(35.67,70.04),Vector2(72.35,36.37),Vector2(112.79,-19.71),Vector2(-127.92,-38.2)]
const REAR_SHARED := Covers.SHARED
const REAR_SMALL := Covers.SMALL
const FRONT_UPPER := Covers.UPPER
const FRONT_LOWER := Covers.LOWER
const OIL_ADAPTER_MOUNT := Pan.FILTER
const OIL_SEAT := OIL_ADAPTER_MOUNT + Vector3(33,7.8,53.3)
## Top of the adapter's flange above the pan's pad.
const ADAPTER_TOP := 13.4
const ADAPTER_BOLTS := [Vector2(-10.5,35.3),Vector2(-10.5,-35),Vector2(24.5,-34.6)]
const ADAPTER_PORTS := [Vector2(-4,11.5),Vector2(-4,-14)]
const GASKET_THICKNESS := 0.71                           # 2004 FSM, compressed
const HEAD_DECK_Y := S.DECK_HEIGHT + GASKET_THICKNESS
const PORT_SECTIONS := 40


const FRONT_FACE := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const HEAD_BOLT_Z := Case.HEAD_BOLT_Z


static func _at(poly: PackedVector2Array, centre: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, centre) * poly


# PL 9-157 Fig. 128 and 9-163 Fig. 144. Registered bare block (-Z,Y),
# rounded to whole mm. The front arm of the carrier sits under one of
# the three pedestal feet. That alignment screw is removed during service.
const TENSIONER_INDEX := Vector2(48.86,142.7)
const TENSIONER_EAR := Vector2(-66.2,160)
const PEDESTAL_STATIONS := [Vector2(-66.2,224.35),Vector2(77.75,224.1),TENSIONER_INDEX]
const TIMING_STATIONS := PEDESTAL_STATIONS+[TENSIONER_EAR]


const CARRIER_SEATS := [Vector2(-193.7,-77),Vector2(-193.7,77),Vector2(0,-73),Vector2(0,73)]
const CARRIER_SEAT_Y := -47.0


## Extruded pierced face, all bores perpendicular to the machined surface.
## Triangulate distinct bores and a densely sampled perimeter.
static func _drilled(outline: PackedVector2Array, bores: Array, thickness: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var points := PackedVector2Array()
	for ring:PackedVector2Array in [outline] + bores:
		var front := PackedVector3Array()
		var rear := PackedVector3Array()
		for v in ring:
			front.append(Vector3(v.x, v.y, thickness * 0.5))
			rear.append(Vector3(v.x, v.y, -thickness * 0.5))
		# The rim faces out, every bore faces its own axis.
		if Geometry2D.is_polygon_clockwise(ring)==(points.is_empty()): _strip(st, rear, front)
		else: _strip(st, front, rear)
		points.append_array(ring)
	var tris := Geometry2D.triangulate_delaunay(points)
	for i in range(0, tris.size(), 3):
		var mid := (points[tris[i]] + points[tris[i+1]] + points[tris[i+2]]) / 3.0
		if not Geometry2D.is_point_in_polygon(mid,outline):
			continue
		var skip := false
		for bore in bores:
			if Geometry2D.is_point_in_polygon(mid, bore):
				skip = true
				break
		if skip:
			continue
		var turned := (points[tris[i+1]]-points[tris[i]]).cross(points[tris[i+2]]-points[tris[i]])>0.0
		for j in 6:
			var k := j if j<3 else 5-j
			var v := points[tris[i + (k if turned else 2-k)]]
			st.add_vertex(Vector3(v.x, v.y, thickness * (0.5 if j < 3 else -0.5)) * MeshKit.MM)
	return MeshKit._finish(st)


## Shared datums from 2003 Fig. 97, 2005 Figs. 100-101 and both pan photos.
## One offset upper lug, broad foot, twin gallery mouths. Dimensions scaled.
static func adapter_face(depth: float, offset: float, margin := 8.0, pocket := false) -> Array:
	var cloud := PackedVector2Array()
	var holes := []
	for p in ADAPTER_BOLTS:
		cloud.append_array(MeshKit.circle(margin, p, 32))
		holes.append(MeshKit.circle(3.4, p))
	for p in ADAPTER_PORTS:
		cloud.append_array(MeshKit.circle(margin + 4.0, p, 32))
		holes.append(MeshKit.circle(7.7, p, 32))
	if pocket:
		var relief := Geometry2D.convex_hull(MeshKit.circle(3.4, Vector2(-1,-34), 16)
			+ MeshKit.circle(3.4, Vector2(10,-34), 16) + MeshKit.circle(3,Vector2(10,-22),16))
		relief.resize(relief.size()-1)
		holes.append(relief)
	var contour := Geometry2D.convex_hull(cloud)
	contour.resize(contour.size() - 1)
	return [_drilled(contour, holes, depth), Transform3D(Basis(), (OIL_ADAPTER_MOUNT + Vector3.BACK * offset) * MeshKit.MM)]


## Same timing-end clearance in both sealing faces for the pump inlet.
static func _rail_edges(profile: PackedVector2Array) -> PackedVector2Array:
	# Limit chord lengths on both sides of the narrow sealing strips.
	# Sparse vertices on the long straight edges let Delaunay triangles
	# bridge the sump opening and omit material beside a fastener.
	var rim := PackedVector2Array()
	for i in profile.size():
		var a := profile[i-1]
		var b := profile[i]
		var n := maxi(1,ceili(a.distance_to(b)/5))
		for j in n: rim.append(a.lerp(b,float(j)/n))
	return rim


## Rounds the listed corners of a polyline/polygon with circular arcs of radius r (mm).
static func _fillet(poly: PackedVector2Array, corners: Array, r: float, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		if not corners.has(i) or i == 0 or i == poly.size() - 1:
			out.append(poly[i])
			continue
		var p := poly[i]
		var a := (poly[i - 1] - p).normalized()
		var b := (poly[i + 1] - p).normalized()
		var half := a.angle_to(b) * 0.5
		var d := minf(r / tan(absf(half)), minf(poly[i - 1].distance_to(p), poly[i + 1].distance_to(p)) * 0.45)
		var p0 := p + a * d
		var p1 := p + b * d
		for k in steps + 1:
			var t := float(k) / steps
			out.append(p0.lerp(p, t).lerp(p.lerp(p1, t), t))   # quadratic Bezier through the corner
	return out






static var PCV_DIR := Vector3(-.80,.02,-.60).normalized()
## Height of the side outlet above the cover. The stepped barrel below it
## and the smooth neck are sized from the engine bay photo.
const PCV_OUTLET := 26.4


## Intersect the elbow bore with each wall of the upright. The same rim
## points join the inside, outside and lateral port without a blind plug.
static func _pcv_elbow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_y in [-1,1]:
		var previous := PackedVector3Array()
		for r in [3.0,7.0]:
			var edge := PackedVector3Array()
			var rim := PackedVector3Array()
			var arc := asin(2.85/r)
			for i in 56:
				var a := -PI/2+i*PI/16.0
				var theta := asin(2.85*sin(a)/r) if i<=16 else arc+(TAU-2*arc)*(i-16)/40
				var v: Vector3 = (PCV_DIR*cos(theta)+PCV_DIR.cross(Vector3.UP)*sin(theta))*r
				var offset := 2.85*cos(a) if i<=16 else 0.0
				edge.append(v+Vector3.UP*(17.6 if sign_y<0 else 31.0))
				rim.append(v+Vector3.UP*(PCV_OUTLET+sign_y*offset))
			st.set_smooth_group(0)
			if sign_y<0: _strip(st,edge,rim)
			else: _strip(st,rim,edge)
			st.set_smooth_group(1)
			if not previous.is_empty(): _strip(st,previous,rim.slice(0,17),false)
			previous = rim.slice(0,17)
	return MeshKit._finish(st)


## MP 98/4626 and 4627, Mopar 4884479AB. Late aluminum turbo cover with
## a quarter-turn plastic elbow, stepped ears and violet O-ring. The early
## threaded valve described in the general cover procedure is a different part.
static func cover_pcv_valve() -> Dictionary:
	var root := Transform3D(Basis(),Head.PCV*MeshKit.MM)
	var stem := PackedVector2Array([Vector2(3,17.6),Vector2(3,-14),Vector2(5,-14),Vector2(5,-13.3),
		Vector2(6.8,-13.3),Vector2(7.35,-12.6),Vector2(7.35,-5.65),Vector2(6.3,-5.65),
		Vector2(6.3,-3.3),Vector2(7.4,-3.3),Vector2(7.4,1.9),Vector2(9.6,3.0),
		Vector2(9.8,11.0),Vector2(9.3,12.6),Vector2(7.7,15.6),Vector2(7,17.6)])
	var top := PackedVector2Array([Vector2(7,31),Vector2(6.8,32.4),
		Vector2(5.8,33.1),Vector2(0,33.1),Vector2(0,31),Vector2(3,31)])

	var body := [[MeshKit.lathe(stem,40),root],[MeshKit.lathe(top,40),root],[_pcv_elbow(),root]]
	body.append([MeshKit.frame_plate(MeshKit.circle(10.55,Vector2.ZERO,6),
		MeshKit.circle(5.9,Vector2.ZERO,6),2.4),root*Transform3D(FLAT,Vector3.UP*1.2*MeshKit.MM)])
	for side in [0,1]:
		var ear := MeshKit.circle(8.14,Vector2.ZERO,10,-.6,.6)
		ear.append_array(MeshKit.circle(7.05,Vector2.ZERO,10,.6,-.6))
		var turn := Basis(Vector3.UP,side*PI)
		body.append([MeshKit.extrude(ear,2.8),root*Transform3D(turn*FLAT,Vector3.DOWN*10.45*MeshKit.MM)])
		body.append([MeshKit.box(Vector3(1.1,3.8,1.8),Vector3(6.75,-9.25,-3.0)),root*Transform3D(turn,Vector3.ZERO)])
	# The short two-barb outlet points diagonally toward the timing cover.
	var barb := PackedVector2Array([Vector2(2.85,5),Vector2(4.45,5),Vector2(4.45,8),
		Vector2(4.05,9),Vector2(4.05,15),Vector2(4.6,15),Vector2(4,17.8),
		Vector2(4.5,18.1),Vector2(3.85,21.4),Vector2(2.85,21.4),Vector2(2.85,5)])
	var out := Basis(Quaternion(Vector3.UP,PCV_DIR))
	body.append([MeshKit.lathe(barb,32),root*Transform3D(out,Vector3.UP*PCV_OUTLET*MeshKit.MM)])
	var seal := MeshKit.circle(1.04,Vector2(7.35,-4.47),14)
	seal.append(seal[0])
	return {"body":MeshKit.merge(body),"seal":MeshKit.merge([[MeshKit.lathe(seal,40),root]])}


## Filler seat at the top of the raised lip on the cam cover.

## Adapter 4777998AD, gasket 4884000AA, three 6102041AA screws. The casting was measured on
## a photo of the real parts on their pan, with the camera solved on the pan's ribs, and
## seen again from below in a car. Good to about 3 mm. The side toward the block and the
## passages inside are estimates.
const ADAPTER := preload("res://assets/oil_adapter.res")


static func oil_filter() -> Dictionary:
	const AdapterBolt = preload("res://scripts/parts/flange_bolt.gd")
	var screw:=AdapterBolt.make(6,1,25,7.6,7) # EDV oiling plate 6102041AA
	var bolts := []
	for p in ADAPTER_BOLTS:
		bolts.append(AdapterBolt.place(screw,OIL_ADAPTER_MOUNT+Vector3(p.x,p.y,ADAPTER_TOP),Vector3.BACK))
	var gasket := [adapter_face(1.6, 0.8, 8.4)]
	for p in ADAPTER_PORTS:
		var ring := MeshKit.frame_plate(MeshKit.circle(10.6), MeshKit.circle(7.8), 1.6)
		gasket.append([ring, Transform3D(Basis(), (OIL_ADAPTER_MOUNT + Vector3(p.x,p.y,0.8)) * MeshKit.MM)])
	return {"adapter":ADAPTER,"gasket":MeshKit.merge(gasket),"bolts":MeshKit.merge(bolts)}


const Covers = preload("res://scripts/parts/timing_covers.gd")


## Upper and lower front covers of the belt.
static func timing_cover() -> ArrayMesh:
	return MeshKit.merge([[Covers.front(true)],[Covers.front(false)]])


static func timing_backplate() -> ArrayMesh:
	return Covers.rear()


static func cover_screws(front: bool) -> ArrayMesh:
	return Covers.screws(front)


## 2004 EDV plate 7-210 item 8: the single 6100274 screw of the inlet tube, M6 x 14.
static func _inlet_retainer() -> ArrayMesh:
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	return MeshKit.merge([Screw.place(Screw.make(6,1,14,5.2,6.5,true),INLET_STAY+Vector3.FORWARD*(INLET_EAR+.05),Vector3.FORWARD)])


## 2003-04 FSM Valve Seat: 34.37-34.63 mm intake, 27.06-27.32 mm exhaust,
## 44.5-45 degree seat angle and 0.9-1.3 mm seat width.
static func valve_seats() -> ArrayMesh:
	var parts := []
	for intake in [true, false]:
		var contact_r := _seat_contact_radius(intake)
		var head_r := _valve_head_radius(intake)
		var top_r := _seat_throat_radius(intake)
		# Meet the poppet on the actual 45 degree cone at zero lift.
		# Radial widths project to 1.10 and 0.92 mm along the face.
		var land := 0.78 if intake else 0.65
		var bevel_y := (1.45 if intake else 1.15) + head_r - contact_r
		var rim := _seat_outer_radius(intake)
		var profile := PackedVector2Array([Vector2(rim,0),Vector2(head_r+0.1,0),
			Vector2(head_r+0.1,bevel_y-0.5*(head_r+0.1-contact_r)),
			Vector2(contact_r,bevel_y),Vector2(contact_r-land,bevel_y+land),
			Vector2(top_r,4.0),Vector2(rim,4.0),Vector2(rim,0)])
		var dir := Valvetrain.valve_dir(intake)
		var basis := Basis(Vector3.RIGHT, dir, Vector3.RIGHT.cross(dir))
		var seat_mesh := MeshKit.lathe(profile, 48)
		for c in 4:
			for k in 2:
				parts.append([seat_mesh, Transform3D(basis, Valvetrain.seat(c, intake, k) * MeshKit.MM)])
		var h := Valvetrain.spring_base(intake)
		var nose := 21.0 if intake else 17.0
		var guide := MeshKit.lathe(PackedVector2Array([Vector2(4.05,nose),Vector2(4.7,nose),
			Vector2(5.5,nose+5),Vector2(5.5,h+12.7),Vector2(4.7,h+13.5),
			Vector2(3,h+13.5),Vector2(3,nose+3.4),Vector2(4.05,nose)]),64)
		for c in 4:
			for k in 2:
				var xf := Transform3D(basis,Valvetrain.seat(c,intake,k)*MeshKit.MM)
				parts.append([guide,xf])
	return MeshKit.merge(parts)


## Stem seal 4648619 with the spring seat pressed to its foot, one over each
## guide. The y axis runs along the valve from its seat.
static func stem_seal(intake: bool) -> ArrayMesh:
	var h := Valvetrain.spring_base(intake)
	return MeshKit.lathe(PackedVector2Array([Vector2(5.51,h-1.5), Vector2(14,h-1.5),
		Vector2(14,h),Vector2(7.5,h),Vector2(7.5,h+5),Vector2(6.4,h+6),Vector2(6.4,h+12),
		Vector2(6.9,h+13),Vector2(6.1,h+14),Vector2(3.1,h+14),Vector2(3.1,h+13.5),
		Vector2(5.51,h+13.5),Vector2(5.51,h-1.5)]),28,false)


static func _valve_head_radius(intake: bool) -> float:
	return (S.INTAKE_VALVE_D if intake else S.EXHAUST_VALVE_D) * 0.5


static func _seat_outer_radius(intake: bool) -> float:
	return _valve_head_radius(intake) + (0.16 if intake else 0.9)


static func _seat_contact_radius(intake: bool) -> float:
	return (34.50 if intake else 27.19) * 0.5


static func _seat_throat_radius(intake: bool) -> float:
	return _seat_contact_radius(intake) - 1.6


static func _strip(st: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, closed := true) -> void:
	var edges := a.size() if closed else a.size() - 1
	for i in edges:
		var j := (i + 1) % a.size()
		st.add_vertex(a[i] * MeshKit.MM)
		st.add_vertex(b[i] * MeshKit.MM)
		st.add_vertex(b[j] * MeshKit.MM)
		st.add_vertex(a[i] * MeshKit.MM)
		st.add_vertex(b[j] * MeshKit.MM)
		st.add_vertex(a[j] * MeshKit.MM)


## Screw threads of both manifold flanges on the measured head, from the
## middle of the ports. Radii of the two port openings every 9 degrees,
## from the top to the bottom.
const INTAKE_PORT := [22.2,21.6,19.9,18.6,19.5,20.6,21.6,22.5,23.1,23.4,23.5,23.3,22.8,22.1,21.2,20.1,18.9,17.6,16.6,16.0,15.8]
const EXHAUST_PORT := [10.9,11.1,11.5,12.3,13.6,15.6,18.8,22.5,23.4,23.1,23.0,23.1,23.4,22.5,18.8,15.6,13.6,12.4,11.6,11.3,11.0]


static func mount_pattern(intake: bool) -> Array:
	var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	return (Head.INTAKE_BOLTS if intake else Head.EXHAUST_BOLTS).map(func(p:Vector2) -> Vector2: return p-Vector2(0,y))


static func port_section(intake: bool, angle: float) -> Vector2:
	var v := Vector2.from_angle(angle)
	var t := absf(v.angle_to(Vector2.DOWN))/PI*20.0
	var i := mini(int(t),19)
	var table := INTAKE_PORT if intake else EXHAUST_PORT
	return v*lerpf(table[i],table[i+1],t-i)


# Supply short boundary constraints to _drilled. A single long edge
# across several ports can let the triangulation bridge a scallop.
static func _flange_boundary(edge: PackedVector2Array) -> PackedVector2Array:
	var sampled := PackedVector2Array()
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i+1)%edge.size()]
		var n := ceili(a.distance_to(b)/4.0)
		for j in n: sampled.append(a.lerp(b,float(j)/n))
	return sampled


## Flange of the measured intake casting, X and height over the port line.
const INTAKE_EDGE := [Vector2(199.1,32.9),Vector2(197.8,37.5),Vector2(196.1,40.2),Vector2(192.9,43.0),Vector2(188.6,44.7),Vector2(184.9,44.8),Vector2(180.9,43.8),
	Vector2(177.9,42.0),Vector2(175.3,39.7),Vector2(174.0,38.9),Vector2(173.4,39.3),Vector2(172.8,42.6),Vector2(171.9,43.1),Vector2(168.8,42.9),
	Vector2(168.1,41.8),Vector2(168.1,38.9),Vector2(167.7,37.4),Vector2(166.6,37.1),Vector2(143.7,39.9),Vector2(134.2,38.6),Vector2(132.7,39.1),
	Vector2(132.0,40.4),Vector2(131.7,45.6),Vector2(130.3,46.4),Vector2(112.5,46.3),Vector2(111.4,45.6),Vector2(111.0,44.4),Vector2(110.8,33.6),
	Vector2(110.3,32.7),Vector2(109.3,31.9),Vector2(107.7,31.5),Vector2(85.2,31.5),Vector2(79.7,32.5),Vector2(77.8,33.4),Vector2(77.4,34.2),
	Vector2(77.1,35.1),Vector2(77.1,41.7),Vector2(76.7,42.7),Vector2(75.6,43.1),Vector2(72.5,42.8),Vector2(72.1,41.8),Vector2(72.1,37.6),
	Vector2(71.5,36.4),Vector2(70.3,36.4),Vector2(65.6,37.6),Vector2(48.2,39.9),Vector2(44.9,39.7),Vector2(30.1,37.5),Vector2(24.4,36.3),
	Vector2(24.0,37.0),Vector2(23.9,41.8),Vector2(23.5,42.8),Vector2(20.8,43.1),Vector2(19.3,42.8),Vector2(18.9,41.8),Vector2(18.9,35.1),
	Vector2(18.4,33.5),Vector2(16.8,32.6),Vector2(11.3,31.6),Vector2(0.7,32.0),Vector2(-11.1,31.6),Vector2(-15.2,32.2),Vector2(-18.4,33.6),
	Vector2(-18.9,36.0),Vector2(-18.9,41.7),Vector2(-19.3,42.8),Vector2(-20.6,43.1),Vector2(-23.5,42.8),Vector2(-23.9,41.7),Vector2(-23.9,36.9),
	Vector2(-24.4,36.4),Vector2(-25.9,36.4),Vector2(-30.3,37.6),Vector2(-47.5,39.9),Vector2(-65.9,37.5),Vector2(-70.2,36.4),Vector2(-71.6,36.4),
	Vector2(-72.1,37.6),Vector2(-72.1,41.8),Vector2(-72.5,42.8),Vector2(-74.8,43.2),Vector2(-76.7,42.8),Vector2(-77.1,41.7),Vector2(-77.1,34.5),
	Vector2(-77.6,33.6),Vector2(-78.9,32.8),Vector2(-85.2,31.5),Vector2(-107.8,31.6),Vector2(-109.2,31.9),Vector2(-110.3,32.6),Vector2(-110.8,33.7),
	Vector2(-111.0,44.3),Vector2(-111.3,45.5),Vector2(-112.5,46.3),Vector2(-130.5,46.3),Vector2(-131.7,45.5),Vector2(-132.0,44.3),Vector2(-132.0,40.5),
	Vector2(-132.7,39.1),Vector2(-133.9,38.7),Vector2(-145.3,40.0),Vector2(-163.8,39.3),Vector2(-164.9,39.8),Vector2(-168.9,43.2),Vector2(-171.3,44.3),
	Vector2(-174.2,46.3),Vector2(-178.2,51.3),Vector2(-179.9,52.9),Vector2(-182.3,54.4),Vector2(-185.2,55.3),Vector2(-187.8,55.5),Vector2(-189.9,55.3),
	Vector2(-192.9,54.4),Vector2(-195.0,53.2),Vector2(-197.7,50.9),Vector2(-200.0,46.8),Vector2(-200.7,42.2),Vector2(-199.8,37.7),Vector2(-198.8,35.8),
	Vector2(-196.1,32.6),Vector2(-192.1,28.9),Vector2(-191.2,28.8),Vector2(-190.8,29.9),Vector2(-189.9,30.0),Vector2(-188.9,30.6),Vector2(-187.6,29.8),
	Vector2(-187.2,28.6),Vector2(-188.2,28.5),Vector2(-189.7,25.1),Vector2(-186.8,22.5),Vector2(-185.3,19.4),Vector2(-184.4,19.1),Vector2(-183.7,17.5),
	Vector2(-183.3,14.7),Vector2(-182.6,12.7),Vector2(-181.3,12.8),Vector2(-180.9,11.9),Vector2(-181.8,9.9),Vector2(-180.0,9.9),Vector2(-179.4,9.5),
	Vector2(-181.4,9.2),Vector2(-181.4,7.2),Vector2(-179.4,2.2),Vector2(-180.3,2.8),Vector2(-180.0,0.1),Vector2(-178.1,0.2),Vector2(-175.4,1.4),
	Vector2(-173.1,1.2),Vector2(-167.8,3.0),Vector2(-167.3,4.1),Vector2(-166.8,9.4),Vector2(-165.6,12.8),Vector2(-163.9,15.3),Vector2(-161.7,17.6),
	Vector2(-157.1,20.2),Vector2(-153.5,21.0),Vector2(-148.6,21.0),Vector2(-148.0,23.2),Vector2(-147.0,24.5),Vector2(-145.6,25.4),Vector2(-144.2,25.7),
	Vector2(-142.4,25.5),Vector2(-140.9,24.3),Vector2(-139.4,21.1),Vector2(-134.4,21.0),Vector2(-130.5,20.1),Vector2(-127.8,18.7),Vector2(-124.1,15.4),
	Vector2(-122.7,13.2),Vector2(-121.0,8.3),Vector2(-120.7,-1.4),Vector2(-121.4,-5.1),Vector2(-123.8,-9.9),Vector2(-125.8,-12.0),Vector2(-128.3,-13.8),
	Vector2(-131.0,-15.1),Vector2(-134.4,-15.9),Vector2(-152.4,-15.9),Vector2(-155.5,-15.6),Vector2(-159.8,-13.8),Vector2(-161.9,-12.2),Vector2(-164.2,-9.8),
	Vector2(-166.3,-5.9),Vector2(-166.9,-3.9),Vector2(-167.3,0.1),Vector2(-169.1,0.1),Vector2(-171.0,-0.5),Vector2(-173.2,-0.5),Vector2(-173.4,-1.3),
	Vector2(-175.0,-1.8),Vector2(-176.6,-1.7),Vector2(-177.4,-2.4),Vector2(-179.0,-2.4),Vector2(-179.0,-4.0),Vector2(-178.0,-6.7),Vector2(-177.0,-7.2),
	Vector2(-177.7,-7.2),Vector2(-177.6,-10.4),Vector2(-176.1,-13.0),Vector2(-176.4,-13.7),Vector2(-174.6,-17.5),Vector2(-174.1,-20.6),Vector2(-173.0,-21.7),
	Vector2(-171.6,-22.4),Vector2(-170.3,-22.1),Vector2(-167.7,-20.8),Vector2(-167.6,-21.6),Vector2(-168.3,-23.9),Vector2(-170.3,-22.1),Vector2(-170.1,-24.1),
	Vector2(-167.4,-26.0),Vector2(-164.1,-27.1),Vector2(-150.7,-29.8),Vector2(-147.4,-30.6),Vector2(-145.6,-31.4),Vector2(-143.6,-31.7),Vector2(-58.9,-31.0),
	Vector2(-52.0,-31.1),Vector2(-48.0,-31.5),Vector2(-44.1,-31.0),Vector2(-37.2,-30.9),Vector2(28.6,-30.5),Vector2(44.2,-30.5),Vector2(48.2,-31.3),
	Vector2(52.1,-30.4),Vector2(119.3,-30.0),Vector2(140.6,-28.1),Vector2(141.5,-28.6),Vector2(142.2,-30.3),Vector2(142.8,-31.0),Vector2(144.5,-31.1),
	Vector2(145.8,-30.3),Vector2(146.7,-27.1),Vector2(147.7,-26.6),Vector2(150.2,-25.7),Vector2(163.1,-23.2),Vector2(166.1,-22.1),Vector2(168.7,-20.4),
	Vector2(170.2,-18.9),Vector2(172.4,-14.7),Vector2(180.4,-3.3),Vector2(181.6,-0.9),Vector2(185.2,11.3),Vector2(187.2,15.8),Vector2(189.6,18.6),
	Vector2(194.9,22.4),Vector2(197.6,25.9),Vector2(198.5,28.1),Vector2(199.0,30.5)]


static func _intake_outline() -> PackedVector2Array:
	return PackedVector2Array(INTAKE_EDGE)


static func _manifold_port(c: int, intake: bool, scale := Vector2.ONE) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var cx := RotatingParts.cyl_x(c)
	for i in PORT_SECTIONS:
		ring.append(Vector2(cx,0)+port_section(intake,PI*.5-TAU*i/PORT_SECTIONS)*scale)
	return ring


## PL/SRT-4 service Figs. 122–125 and Modern Performance's Mopar intake
## and exhaust gasket photos. Each is a continuous four-port sheet.
## Thicknesses are visual estimates, including the raised sealing bands.
static func manifold_seal_thickness(intake: bool) -> float:
	return 1.25 if intake else 1.0


static func _exhaust_seal_outline() -> PackedVector2Array:
	var edge := _at(MeshKit.rounded_rect(380,58,10),Vector2(0,-3))
	for pt in mount_pattern(false):
		if pt.y>0:
			edge = Geometry2D.merge_polygons(edge,MeshKit.circle(10,pt))[0]
	var bridge := _at(MeshKit.rounded_rect(36,18,4),Vector2(0,29))
	return Geometry2D.merge_polygons(edge,bridge)[0]


# Slightly crowned embossing on both sides, with the crest tangent to
# the matching machined face. The skirts terminate inside the sheet.
static func _port_bead(c: int, intake: bool, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		var prev := PackedVector3Array()
		for section in [Vector2(0.65,.16),Vector2(1.15,0),Vector2(1.85,0),Vector2(2.4,.16)]:
			var size := Vector2(23.4,19) if intake else Vector2(23.2,11)
			var ring := PackedVector3Array()
			for p in _manifold_port(c,intake,Vector2.ONE+Vector2.ONE*section.x/size):
				ring.append(Vector3(p.x,p.y,side*(thick*.5-section.y)))
			if not prev.is_empty(): _strip(st,prev,ring)
			prev=ring
	return MeshKit._finish(st)


static func manifold_gasket(intake: bool) -> ArrayMesh:
	var side := -1.0 if intake else 1.0
	var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
	var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	var thick := manifold_seal_thickness(intake)
	var xf := Transform3D(Basis.IDENTITY,Vector3(0,y,z+side*thick*.5)*MeshKit.MM)
	var edge := _intake_outline() if intake else _exhaust_seal_outline()
	var holes := []
	var parts := []
	for pt in mount_pattern(intake):
		holes.append(MeshKit.circle(4.6 if intake else 5.2,pt))
	for c in 4:
		holes.append(_manifold_port(c,intake,Vector2(1.025,1.03)))
		parts.append([_port_bead(c,intake,thick),xf])
	parts.append([_drilled(_flange_boundary(edge),holes,thick-.26),xf])
	return MeshKit.merge(parts)


# Visual relief around the M8 major diameter while the screw translates.
# This smooth bore does not represent a tap drill or the thread root.
const EXHAUST_TAP_R := 4.25


static func manifold_pads(intake: bool, head: bool) -> Array:
	var side := -1.0 if intake else 1.0
	var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
	var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	# Keep the head and runner datums fixed. Seat the seal within the
	# former flange envelope so it contacts both machined faces.
	var seat := 0.0 if head else manifold_seal_thickness(intake)
	var thick := 10.0 if head else (12.0 if intake else 11.0)-seat
	var xf := Transform3D(Basis.IDENTITY,Vector3(0,y,z+side*(seat+(-thick if head else thick)*.5))*MeshKit.MM)
	var parts := []
	var holes := []
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		holes.append(_manifold_port(c,intake))
		if intake: continue
		var outline := _at(MeshKit.rounded_rect(68,40,9),Vector2(cx,0))
		for pt in mount_pattern(false):
			if absf(pt.x-cx)>42: continue
			# A short drafted neck under each ear preserves the scallops.
			var neck := Vector2(pt.x+signf(cx-pt.x)*4,signf(pt.y)*9)
			var ear := Geometry2D.convex_hull(MeshKit.circle(10.4,pt)+MeshKit.circle(12,neck))
			ear.resize(ear.size()-1)
			outline = Geometry2D.merge_polygons(outline,ear)[0]
			holes.append(MeshKit.circle(EXHAUST_TAP_R if head else 5.2,pt))
		parts.append([_drilled(outline,holes,thick),xf])
		holes=[]
	if intake:
		for pt in mount_pattern(true): holes.append(MeshKit.circle(3.8 if head else 4.6,pt))
		parts.append([_drilled(_flange_boundary(_intake_outline()),holes,thick),xf])
	return parts


## Accessory Drive Fig. 1, refs/14-crank-pulley/00, Mopar 4777618AI.
## Three swept windows pierced through one web. Both tracks share a
## single profiled rim, with a shallow recess ahead of the elastomer.
## Three curved windows in the damper web, PL 8F-26 Fig. 23 (front view).
static func damper_window(angle: float) -> PackedVector2Array:
	var half := deg_to_rad(27)
	var path := PackedVector2Array()
	for i in 2:
		var s := 1 if i==0 else -1
		var a := angle-half*s
		var b := angle+half*s
		path.append_array(MeshKit.circle(40.5+9*s,Vector2.ZERO,21,a,b))
		for k in range(1,10):
			path.append(Vector2.from_angle(b)*40.5+Vector2.from_angle(b+k*PI/10)*9*s)
	return path


## Vibration damper. Stations and radii come from the factory drawing (front
## track 78 mm over the lips at X -311.5..-327, generator track 92 mm at
## -285..-303, hub rim R 58 at -319.3), windows from PL 8F-26 Fig. 23. The
## hub presses on the 29.3 mm crank nose ahead of the belt sprocket.
## Local +Y is outboard, height 0 lies at Accessories.DAMPER_X.
static func crank_damper() -> ArrayMesh:
	var parts := []
	var out := Basis(Vector3.BACK, PI/2)
	var small: float = Accessories.DAMPER_R
	var large: float = Accessories.GEN_TRACK_R
	var rim := PackedVector2Array([Vector2(68,2),Vector2(70,0),Vector2(large+.9,0),Vector2(large+1.5,.6),Vector2(large+1.5,1.4)])
	rim.append_array(Accessories.groove_section(large,14.6,1.7))
	rim.append_array(PackedVector2Array([Vector2(large+1.5,16.6),Vector2(large+1.5,17.4),Vector2(large+.9,18),
		Vector2(74,18),Vector2(71.5,20),Vector2(71.5,24.5),Vector2(73,26.4),Vector2(small+.4,26.4),Vector2(small+1,27),Vector2(small+1,27.3)]))
	rim.append_array(Accessories.groove_section(small,12.6,27.6))
	rim.append_array(PackedVector2Array([Vector2(small+1,40.5),Vector2(small+1,41.4),Vector2(small+.2,42),
		Vector2(70,42),Vector2(68.5,40.6),Vector2(68.5,37),Vector2(66.5,35),Vector2(63.6,34.6),Vector2(63,34),Vector2(63,9),
		Vector2(64,8),Vector2(66,8),Vector2(68,6),Vector2(68,2)]))
	parts.append([MeshKit.lathe(rim,128),Transform3D(out,Vector3.ZERO)])
	# Hub: rim under the rubber, web with the windows, boss on the crank.
	var cup := PackedVector2Array([Vector2(53.4,9),Vector2(54.4,8),Vector2(59.4,8),Vector2(60,8.6),Vector2(60,33.7),Vector2(59.4,34.3),
		Vector2(56.4,34.3),Vector2(55.4,33.3),Vector2(53.4,28),Vector2(53.4,9)])
	parts.append([MeshKit.lathe(cup,112),Transform3D(out,Vector3.ZERO)])
	var holes := [MeshKit.circle(23.5,Vector2.ZERO,64)]
	for i in 3: holes.append(damper_window(PI/2+i*TAU/3))
	var web := _drilled(MeshKit.circle(53.6,Vector2.ZERO,112),holes,8.0)
	parts.append([web,Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*23*MeshKit.MM)])
	var nose := 14.66
	var hub := PackedVector2Array([Vector2(nose,-10),Vector2(19.4,-10),Vector2(20,-9.4),
		Vector2(20,15),Vector2(24,19),Vector2(24,27),Vector2(21.5,29),Vector2(20,31),
		Vector2(20,34.2),Vector2(19.2,35),Vector2(nose,35),Vector2(nose,-10)])
	parts.append([MeshKit.lathe(hub,80),Transform3D(out,Vector3.ZERO)])
	# EDV 2.4L-610 item 15. Seat beneath the flange, 87.5 mm to tip.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var stem:=MeshKit.lathe(PackedVector2Array([Vector2(0,0),Vector2(6,0),Vector2(6,60),
		Vector2(5.055,60.5),Vector2(0,60.5)]),24)
	var seat:=Vector3.LEFT*DAMPER_SEAT
	parts.append(Screw.place(stem,seat,Vector3.LEFT))
	parts.append(Screw.place(Screw.thread(6,1.75,60.5,87.5,20),seat,Vector3.LEFT))
	Valvetrain.station(parts,Vector3.LEFT*DAMPER_SEAT,5.055,87.4,87.5)
	Valvetrain.station(parts,Vector3.LEFT*DAMPER_SEAT,18,-3.5,0)
	Valvetrain.station(parts,Vector3.LEFT*DAMPER_SEAT,11,-12.5,-3.5,6)
	return MeshKit.merge(parts)


## Rubber between the hub rim and the inertia ring.
static func damper_bond() -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(60,8.8),Vector2(63,8.8),Vector2(63,33.4),Vector2(61.5,32.6),
		Vector2(60,33.4),Vector2(60,8.8)])
	return MeshKit.merge([[MeshKit.lathe(profile,112),Transform3D(Basis(Vector3.BACK,PI/2),Vector3.ZERO)]])


## Coolant housing and filler neck. Both castings, the three screws on the
## head, the pocket, all pipes and the bleeder follow measurements of a real
## housing set on the head's screw holes. Checked against FSM cooling
## Figs 16 and 23. Wall thickness and the inside are estimates.
const WATER_FACE := Vector3(-203.6,283.8,Head.INTAKE_FACE)
const WATER_BOLTS := [Vector2(-12.35,35.97),Vector2(-12.38,-36.11),Vector2(26.33,-34.1)]
const WATER_EDGE := [Vector2(-225.6,284.1),Vector2(-223.7,322.6),Vector2(-221.8,325.8),Vector2(-219.2,327.9),Vector2(-216,328.8),
	Vector2(-212.5,328.4),Vector2(-208.1,325.3),Vector2(-205.4,318.6),Vector2(-203,315.7),Vector2(-200,314),Vector2(-193.2,313.9),
	Vector2(-191.6,313.2),Vector2(-189,310.8),Vector2(-184.8,304.9),Vector2(-179.2,279.3),Vector2(-171.4,257.3),Vector2(-168.4,251.5),
	Vector2(-168.5,247.7),Vector2(-170.1,244.1),Vector2(-172.7,241.9),Vector2(-176.3,240.7),Vector2(-209.3,241),Vector2(-215.9,239.1),
	Vector2(-218.6,239.5),Vector2(-221.3,240.8),Vector2(-223.7,243.5),Vector2(-224.9,247.2)]
const WATER_WINDOW := [Vector2(-215.5,267),Vector2(-215.4,298.5),Vector2(-213.8,302),Vector2(-210,303.8),Vector2(-196.8,303.7),
	Vector2(-193,302),Vector2(-191.5,298),Vector2(-191.6,269),Vector2(-192.9,265.8),Vector2(-196.2,264),Vector2(-211.1,264),Vector2(-214.2,265.6)]
const WATER_CROWN := Vector3(-223.65,309,-165.65)
const CAP_CLOCK := 2.47
const CAP_TURN := PI/4
static var FILLER_AXIS := Vector3(.0087,.9834,-.1814).normalized()
static var FILLER_LIP := Vector3(-221.4,398.4,-181.7)
const CROWN_BOLTS := [Vector2(-35.05,-20.1),Vector2(35.05,20.1)]
const WATER_PULL := Vector3(-0.076,0,-0.126)
const NECK_LIFT := Vector3(0,0.108,0)
const HEATER_TIP := Vector3(-143.25,245.7,-155.5)
static var HEATER_AXIS := Vector3(.846,-.5332,.0015).normalized()
const BLEEDER := Vector3(-192.36,299.57,-197.9)
static var BLEEDER_AXIS := Vector3(.2118,.5217,-.8265).normalized()


static func _water_gasket() -> Array:
	var edge := PackedVector2Array(WATER_EDGE)
	edge.reverse()
	var hole := PackedVector2Array(WATER_WINDOW)
	hole.reverse()
	var holes := [hole]
	for p in WATER_BOLTS: holes.append(MeshKit.circle(4.45,p+Vector2(WATER_FACE.x,WATER_FACE.y),24))
	return [_drilled(edge,holes,1),Transform3D(Basis(),Vector3(0,0,WATER_FACE.z-.5)*MeshKit.MM)]


static func _trim_water_casting(base: ArrayMesh, parts: Array) -> ArrayMesh:
	var mesh := base.duplicate() as ArrayMesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,MeshKit.merge(parts).surface_get_arrays(0))
	return mesh


static func _water_bolt(parts: Array, p: Vector3, axis: Vector3, r: float, depth: float) -> void:
	var b := Basis(Quaternion(Vector3.UP,axis))
	for data in [[r*0.94,depth,-depth*0.5,18],[r*1.94,2,1,28],[r*1.58,5.6,4.7,6]]:
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(data[0],data[1]),data[3],false),
			Transform3D(b,(p+axis*data[2])*MeshKit.MM)])


## Group 7 Fig. 16. 5278144AA replacement envelope (Stant 14209),
## flange 1.805 in, 0.94 in below and 0.56 in above. Seat the cold
## poppet against the flange. Section and spring proportions estimated.
const THERMOSTAT_R := 1.805*25.4*.5


static func _water_valve() -> ArrayMesh:
	var parts := []
	var xf := Transform3D(Basis(),WATER_CROWN*MeshKit.MM)
	var seat := PackedVector2Array([Vector2(13,-1),Vector2(15,-1),Vector2(16.8,.19),
		Vector2(THERMOSTAT_R,.19),Vector2(THERMOSTAT_R,.81),Vector2(16.5,.81),
		Vector2(14.8,-.34),Vector2(13.4,-.34),Vector2(13,-1)])
	parts.append([MeshKit.lathe(seat,64),xf])
	parts.append([MeshKit.helix(9,17,5.3,1.8),Transform3D(Basis(),(WATER_CROWN+Vector3.DOWN*21)*MeshKit.MM)])
	for side in [-1,1]:
		var path := PackedVector3Array([Vector3(0,-22,0),Vector3(11*side,-22,0),Vector3(14*side,-18,0),
			Vector3(16.5*side,-1,0),Vector3(16.5*side,0,0)])
		parts.append([MeshKit.sweep(path,1,3.2,4,10,true,null,Vector3.BACK),xf])
		var bridge := PackedVector3Array([Vector3(15.5*side,.1,0),Vector3(12*side,4,0),
			Vector3(7*side,12,0),Vector3(0,13.72,0)])
		parts.append([MeshKit.sweep(bridge,1,3.2,4,10,true,null,Vector3.BACK),xf])
	return MeshKit.merge(parts)


## Wax charge with the poppet on it. As the wax melts it pushes itself down
## off the fixed pin and draws the poppet from its seat. The travel is an
## estimate, the manual gives none.
const POPPET_TRAVEL := 8.0

static func _water_poppet() -> ArrayMesh:
	var disc := PackedVector2Array([Vector2(0,-23.38),Vector2(5,-23.38),Vector2(6,-20),
		Vector2(6,-6),Vector2(15,-3),Vector2(15,-1),Vector2(12,-1),
		Vector2(9,1),Vector2(4,2),Vector2(2,4),Vector2(2,13),Vector2(0,13)])
	return MeshKit.merge([[MeshKit.lathe(disc,64),Transform3D(Basis(),WATER_CROWN*MeshKit.MM)]])


## ST18 rolled rim. Two opposed entrances let the folded ears pass
## after a partial turn. Slot arcs and clocking are photo estimates.
static func _filler_rim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prior := PackedVector3Array()
	for v in [[19.7,-8,0],[22,-8,0],[22,-4,0],[24.89,-3.6,2.4],
			[24.89,-.5,2.4],[24.4,0,1.9],[19.7,0,0],[19.7,-8,0]]:
		var row := PackedVector3Array()
		for i in 128:
			var a := TAU*i/128
			var angle := a+CAP_CLOCK+CAP_TURN-PI/4
			var slot := 1.0-smoothstep(.25,.34,absf(wrapf(angle,-PI/2,PI/2)))
			var r: float = v[0]-v[2]*slot
			row.append(Vector3(r*cos(a),v[1],r*sin(a)))
		if not prior.is_empty(): _strip(st,prior,row)
		prior=row
	return MeshKit._finish(st)


static func thermostat_housing() -> Dictionary:
	var metal := []
	var upper := [[_coolant_barb(RECOVERY_ROOT,Vector3.LEFT,RECOVERY_LENGTH,4.4)]]
	var gasket := [_water_gasket()]
	# 2004 Neon catalog 3 x 6504171. EDV thermostat plate #10
	# (same 4884220AA and 4792637AA) places them at the lower joint.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var mounting := Screw.make(8,1.25,32,7.5,8.25)
	var bolts := []
	for p in WATER_BOLTS:
		bolts.append(Screw.place(mounting,WATER_FACE+Vector3(p.x,p.y,-12.4),Vector3.FORWARD))
	var neck_bolts := []
	# 2004 PL radiator plate #18, 6101939. The two screws seat on
	# the outlet. Boss and head profiles fitted to the assembled scan.
	var bolt := Screw.make(6,1,30,5.9,7.25)
	for p in CROWN_BOLTS:
		neck_bolts.append(Screw.place(bolt,WATER_CROWN+Vector3(p.x,11.3,p.y),Vector3.UP))
	var ring := PackedVector2Array([Vector2(18.6,0),Vector2(25,0),Vector2(25,1),Vector2(18.6,1),
		Vector2(18.6,.81),Vector2(THERMOSTAT_R,.81),Vector2(THERMOSTAT_R,.19),
		Vector2(18.6,.19),Vector2(18.6,0)])
	var seal := MeshKit.merge([[MeshKit.lathe(ring,64),Transform3D(Basis(),WATER_CROWN*MeshKit.MM)]])
	var cap_axis := FILLER_AXIS
	var cap_basis := Basis(Quaternion(Vector3.UP,cap_axis))
	var neck := FILLER_LIP
	upper.append([_filler_rim(),Transform3D(cap_basis,neck*MeshKit.MM)])
	upper.append([MeshKit.lathe(PackedVector2Array([Vector2(15,-18.54),Vector2(20.5,-18.54),
		Vector2(20.5,-20),Vector2(15,-20),Vector2(15,-18.54)]),64),Transform3D(cap_basis,neck*MeshKit.MM)])
	# ECT sender in the timing side boss.
	var probe := Vector3(-241,272.4,-133.8)
	var probe_basis := Basis(Vector3.BACK,PI/2)
	var brass := []
	for spec in [[6.1,21,-9,24],[9,8,4,6],[6.8,5,9,24]]:
		brass.append([MeshKit.lathe(RotatingParts._cyl_profile(spec[0],spec[1]),spec[3],false),
			Transform3D(probe_basis,(probe+Vector3.LEFT*spec[2])*MeshKit.MM)])
	var plug := MeshKit.merge([MeshKit.plate(MeshKit.rounded_rect(12,14,4),8,
		Transform3D(RotatingParts.yz_plane(),probe+Vector3.LEFT*14)),
		[MeshKit.frame_plate(MeshKit.rounded_rect(12,14,4),MeshKit.rounded_rect(9,11,3),10),
		Transform3D(RotatingParts.yz_plane(),(probe+Vector3.LEFT*23)*MeshKit.MM)]])
	# Screwed-in heater takeoff with a stop bead and a hose bead.
	var bypass_axis := HEATER_AXIS
	var bypass_tip := HEATER_TIP
	var takeoff := PackedVector2Array([Vector2(6.9,-56),Vector2(8.3,-56),Vector2(8.3,-35),Vector2(9.05,-34),Vector2(9.05,-32),
		Vector2(8.34,-30.8),Vector2(8.34,-6.2),Vector2(9.05,-4.8),Vector2(9.05,-3),Vector2(8.0,0),Vector2(6.9,0),Vector2(6.9,-56)])
	metal.append([MeshKit.lathe(takeoff,40),Transform3D(Basis(Quaternion(Vector3.UP,bypass_axis)),bypass_tip*MeshKit.MM)])
	# Bleeder screw on the boss facing the radiator.
	var vent := Basis(Quaternion(Vector3.UP,BLEEDER_AXIS))
	var bleeder := [[_drilled(MeshKit.circle(5.5,Vector2.ZERO,6),[MeshKit.circle(1.2)],4.4),Transform3D(vent*FLAT,(BLEEDER+BLEEDER_AXIS*2.6)*MeshKit.MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(1.2,-14),Vector2(3.4,-14),Vector2(3.4,.4),Vector2(4.7,.4),Vector2(4.7,5.6),Vector2(2.8,6.2),Vector2(2.8,10.4),
			Vector2(3.9,11.6),Vector2(3.9,13),Vector2(2.9,14.8),Vector2(1.2,14.8),Vector2(1.2,-14)]),28),Transform3D(vent,BLEEDER*MeshKit.MM)]]

	# One moulded tube: O-ring nose, elbow, ear for its screw and the smaller
	# branch for the heater return.
	var line := PackedVector3Array([INLET_BORE-Vector3.RIGHT*2,INLET_BORE+Vector3.RIGHT*30])
	var down := INLET_DOWN
	for at in MeshKit.spline(PackedVector3Array(INLET_ROUTE),6):
		if (INLET_END-at).dot(down)>11.0: line.append(at)
	line.append(INLET_END-down*10)
	var radii := PackedFloat32Array()
	for at in line: radii.append(lerpf(INLET_ELBOW_R,INLET_R,smoothstep(96.0,70.0,at.y)) if at.x>-95.0 else INLET_ELBOW_R)
	var bore := INLET_ELBOW_R-2.6
	var mouth := INLET_R-2.5
	var nose := PackedVector2Array([Vector2(bore,-17),Vector2(19.6,-17),Vector2(20.9,-15.4),Vector2(20.9,-11),Vector2(18.8,-11),Vector2(18.8,-6.6),
		Vector2(20.9,-6.6),Vector2(20.9,.5),Vector2(23.4,.5),Vector2(23.4,4),Vector2(INLET_ELBOW_R,5.5),Vector2(INLET_ELBOW_R,8),Vector2(bore,8),Vector2(bore,-17)])
	# Carry the wall around the rolled lip and back up inside the open lower end.
	var lip := PackedVector2Array([Vector2(INLET_R,-12),Vector2(INLET_R,-9),Vector2(INLET_R+1.2,-7.4),Vector2(INLET_R+1.2,-4.2),
		Vector2(INLET_R,-2.4),Vector2(INLET_R-.4,-.5),Vector2(INLET_R-1.1,0),Vector2(mouth+.4,0),Vector2(mouth,-.5),Vector2(mouth,-42)])
	var return_base := Vector3(-107,112,-103)
	var return_axis := Vector3(.897,.441,-.03).normalized()
	var return_tip := return_base+return_axis*50
	var ear := MeshKit.circle(8.8,Vector2.ZERO,14,0,PI)
	ear.append_array(PackedVector2Array([Vector2(-10.5,-19),Vector2(9.5,-19)]))
	# The branch opens into the elbow: no wall across either bore.
	var trim := load("res://scripts/parts/t850_case.gd")
	var opened:ArrayMesh = trim.trim(MeshKit.tube(line,radii,40,false),func(p:Vector3) -> float:
		var q := p-return_base
		return (q-return_axis*q.dot(return_axis)).length()-6.96 if q.dot(return_axis)>0 else 1.0)
	var branch:ArrayMesh = trim.trim(_coolant_barb(return_base,return_axis,50.0,8.7),func(p:Vector3) -> float:
		var near := INF
		for i in range(1,line.size()):
			var on := Geometry3D.get_closest_point_to_segment(p,line[i-1],line[i])
			near=minf(near,p.distance_to(on)-radii[i])
		return near)
	var tube := MeshKit.merge([[opened,Transform3D.IDENTITY],
		[MeshKit.lathe(nose,48),Transform3D(RotatingParts.y_to_x(),INLET_BORE*MeshKit.MM)],
		[branch,Transform3D.IDENTITY],
		[_drilled(ear,[MeshKit.circle(3.4,Vector2.ZERO,24)],INLET_EAR),Transform3D(Basis(),(INLET_STAY+Vector3.FORWARD*(INLET_EAR*.5+.02))*MeshKit.MM)],
		[MeshKit.lathe(lip,40),Transform3D(Basis(Quaternion(Vector3.UP,down)),INLET_END*MeshKit.MM)]])
	var o_ring := [[MeshKit.lathe(PackedVector2Array([Vector2(18.85,-10.7),Vector2(20.6,-10.9),Vector2(21.45,-9.6),Vector2(21.45,-8),Vector2(20.6,-6.7),
		Vector2(18.85,-6.9),Vector2(18.85,-10.7)]),40),Transform3D(RotatingParts.y_to_x(),INLET_BORE*MeshKit.MM)]]
	return {"metal":_trim_water_casting(preload("res://assets/waterbox.res"),metal),
		"neck":_trim_water_casting(preload("res://assets/filler.res"),upper),
		"gasket":MeshKit.merge(gasket),"bolts":MeshKit.merge(bolts),"studs":MeshKit.merge(neck_bolts),
		"sensor":MeshKit.merge(brass),"plug":plug,"bleeder":MeshKit.merge(bleeder),"valve":_water_valve(),"poppet":_water_poppet(),"seal":seal,
		"inlet":tube,"inlet_seal":MeshKit.merge(o_ring),"retainer":_inlet_retainer(),"supply_tip":bypass_tip,"supply_axis":bypass_axis,
		"return_tip":return_tip,"return_axis":return_axis}


static func _coolant_barb(root: Vector3, axis: Vector3, length: float, r: float) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(r * 0.80, 0), Vector2(r, 0), Vector2(r, length - 7),
		Vector2(r + 1.1, length - 5), Vector2(r + 1.1, length - 2), Vector2(r, length),
		Vector2(r * 0.80, length), Vector2(r * 0.80, 0)])
	var basis := Basis(Quaternion(Vector3.UP, axis))
	return MeshKit.merge([[MeshKit.lathe(profile, 36), Transform3D(basis, root * MeshKit.MM)]])


static func _hose_clamp(center: Vector3, axis: Vector3, radius: float, clock: Vector3) -> ArrayMesh:
	var radial := (clock - axis * clock.dot(axis)).normalized()
	var cross := axis.cross(radial).normalized()
	var clamp_profile := PackedVector2Array([Vector2(radius - 0.15, -3.7), Vector2(radius + 0.8, -3.7),
		Vector2(radius + 0.8, 3.7), Vector2(radius - 0.15, 3.7), Vector2(radius - 0.15, -3.7)])
	var band := MeshKit.lathe(clamp_profile, 40)
	var saddle := MeshKit.extrude(MeshKit.rounded_rect(8.2, 5.2, 1.3), 9.0)
	var screw := MeshKit.lathe(RotatingParts._cyl_profile(3.1, 8.8), 8, false)
	return MeshKit.merge([
		[band, Transform3D(Basis(Quaternion(Vector3.UP, axis)), center * MeshKit.MM)],
		[saddle, Transform3D(Basis(axis, radial, -cross), (center + radial * (radius + 2.6)) * MeshKit.MM)],
		[screw, Transform3D(Basis(Quaternion(Vector3.UP, cross)), (center + radial * (radius + 4.2) + cross * 2.5) * MeshKit.MM)]])


## Fuel rail trim cover. Its long edges are solved from six cars seen at 28 to 71
## degrees above the horizon: 00-engine-bay/01, 05, 08, 09 and 00-engine-out/02
## and 07 (2 mm). The curve of the front comes from its near end in 07, the
## recess over the dipstick from the same six. Gauge and rear return are estimates.
const TRIM_X := Vector2(-146.8,206.5)
const TRIM_LOW := 348.3
const TRIM_FRONT := 11                            # first point of the curved front
const TRIM_SECTION := [Vector2(-104.6,418.3),Vector2(-104.6,420.4),Vector2(-106,421.9),Vector2(-108.6,422.6),
	Vector2(-142.6,420.0),Vector2(-144.2,418.9),Vector2(-144.7,415.6),Vector2(-146,414.0),Vector2(-172.0,395.6),Vector2(-173.4,394.2),
	Vector2(-175.6,391.6),Vector2(-177.4,390.4),Vector2(-181,388.8),Vector2(-184.3,387),Vector2(-187.5,384.5),Vector2(-190.2,381.5),Vector2(-192.9,378.2),
	Vector2(-195.2,374.5),Vector2(-197.4,370.4),Vector2(-199,366),Vector2(-200.1,361.6),Vector2(-200.3,357),Vector2(-199.8,352.6),Vector2(-198.6,TRIM_LOW)]
## Half-round recess for the dipstick handle: middle x, deepest z at the rim,
## radius in plan. Its wall drops to the lower edge with 2 mm of draft.
const TRIM_RECESS := Vector3(5.8,-188.5,27)
const TRIM_RECESS_HALF := 22.4


## Evenly spaced points along a polyline, both ends included.
static func _even(line: PackedVector2Array, count: int) -> PackedVector2Array:
	var at := PackedFloat32Array([0.0])
	for i in range(1,line.size()): at.append(at[-1]+line[i].distance_to(line[i-1]))
	var out := PackedVector2Array([line[0]])
	var k := 1
	for i in range(1,count-1):
		var s := at[-1]*i/(count-1)
		while at[k]<s: k += 1
		out.append(line[k-1].lerp(line[k],(s-at[k-1])/(at[k]-at[k-1])))
	out.append(line[-1])
	return out


## Section of the outer skin at a station along the cover. The rim of the recess
## keeps the same place in the list, so neighbouring stations join along it.
static func _trim_outline(x: float) -> PackedVector2Array:
	var off := x-TRIM_RECESS.x
	var wall := TRIM_RECESS.y-TRIM_RECESS.z+sqrt(maxf(0,TRIM_RECESS.z**2-off*off))
	var turn := TRIM_SECTION.size()-3           # the foremost point of the skin
	var cut: Vector2 = TRIM_SECTION[turn]
	var open := false
	if absf(off)<TRIM_RECESS_HALF:
		for i in range(TRIM_FRONT,TRIM_SECTION.size()-1):
			var a: Vector2 = TRIM_SECTION[i]
			var b: Vector2 = TRIM_SECTION[i+1]
			if a.x>=wall and b.x<wall:
				cut = a.lerp(b,(a.x-wall)/(a.x-b.x))
				turn = i+1
				open = true
				break
	var front := PackedVector2Array(TRIM_SECTION.slice(TRIM_FRONT,turn))
	front.append(cut)
	var drop := PackedVector2Array([cut,Vector2(cut.x+2.0*(cut.y-TRIM_LOW)/34.0,TRIM_LOW)])
	if not open: drop = PackedVector2Array(TRIM_SECTION.slice(turn))
	var out := PackedVector2Array(TRIM_SECTION.slice(0,TRIM_FRONT))
	out.append_array(_even(front,11))
	out.append_array(_even(drop,5).slice(1))
	return out


static func rail_cover() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	var a := TRIM_X.x
	var b := TRIM_X.y
	var stations := PackedFloat32Array([a,a+.8,a+2.4,a+5,a+20,-48])
	for off in [-22.4,-22.3,-22,-21.5,-20.8,-20,-19,-17.5,-15.5,-13,-10,-6.5,-3,0,3,6.5,10,13,15.5,17.5,19,20,20.8,21.5,22,22.3,22.4]: stations.append(TRIM_RECESS.x+off)
	stations.append_array(PackedFloat32Array([52,b-20,b-5,b-2.4,b-.8,b]))
	for x in stations:
		var roll := 2.4*maxf(smoothstep(a+5,a,x),smoothstep(b-5,b,x))
		# Outer skin from the rear lip to the lower edge, then back inside.
		var yz := _trim_outline(x)
		var last := yz.size()-1
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for i in yz.size():
			var d := (yz[mini(i+1,last)]-yz[maxi(i-1,0)]).normalized()
			var n := Vector2(-d.y,d.x)
			outer.append(yz[i]+n*roll)
			inner.append(yz[i]+n*(2.4+roll))
		inner.reverse()
		outer.append_array(inner)
		var sec := PackedVector3Array()
		for q in outer:
			# The passenger side end leans outward at the rear edge.
			sec.append(Vector3(x-4.0*smoothstep(-144,-106,q.x)*smoothstep(-60,a,x),q.y,q.x))
		st.set_smooth_group(0)
		if not prev.is_empty(): _strip(st,prev,sec)
		if x==a or x==b:
			st.set_smooth_group(-1)
			var ids := Geometry2D.triangulate_polygon(outer)
			if x==a: ids.reverse()
			for id in ids: st.add_vertex(sec[id]*MeshKit.MM)
		prev=sec
	# Two sockets inside snap over the ball studs of the fuel rail (PL 9-154
	# Fig. 122). Where they stand on the cover is an estimate.
	var fuel:GDScript = load("res://scripts/parts/fuel_system.gd")
	var axis:Vector3 = fuel.AXIS
	var across := Vector3.RIGHT.cross(axis).normalized()
	var parts := [[MeshKit._finish(st)]]
	for side in [-1.,1.]:
		var ball:Vector3 = fuel.stud_ball(side)
		var post := SurfaceTool.new()
		post.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Distance from the ball along the axis, radius. The first ring ends in
		# the skin of the cover, whatever its slope.
		var rows := [Vector2(INF,8.3),Vector2(9.5,7.6),Vector2(5.5,7.6),Vector2(4.8,8.4),Vector2(-4.8,8.4),Vector2(-5.5,7.7),Vector2(-5.5,4.9)]
		for i in range(8,-1,-1):
			var t := lerpf(0,PI-1.15,i/8.)
			rows.append(Vector2(cos(t)*4.1,sin(t)*4.1))
		prev = PackedVector3Array()
		for row: Vector2 in rows:
			var ring := PackedVector3Array()
			for k in 24:
				var out := (Vector3.RIGHT*cos(TAU*k/24)+across*sin(TAU*k/24))*row.y
				ring.append(ball+out+axis*(trim_reach(ball+out,axis) if row.x==INF else row.x))
			if not prev.is_empty(): _strip(post,prev,ring)
			prev = ring
		parts.append([MeshKit._finish(post)])
	return MeshKit.merge(parts)


## Distance from a point under the cover, along the axis of the injectors, into its skin.
static func trim_reach(ball: Vector3, axis: Vector3) -> float:
	var from := Vector2(ball.z,ball.y)
	var to := from+Vector2(axis.z,axis.y)*200
	for i in TRIM_SECTION.size()-1:
		var hit: Variant = Geometry2D.segment_intersects_segment(from,to,TRIM_SECTION[i],TRIM_SECTION[i+1])
		if hit!=null: return (hit as Vector2).distance_to(from)/Vector2(axis.z,axis.y).length()-1.4
	return 40.0


static func rail_cover_text_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT,Vector3(0,.577,.816).normalized(),Vector3(0,.816,-.577).normalized()),Vector3(24.4,405.2,-159.0))


## Guide mouth and handle, solved together with the size of the handle from
## 00-engine-out/00, 02, 07, 08 and 00-engine-bay/01, 08 (2 mm). In bay 01 and
## bay 05 the handle stands 12-15 mm out of its tube.
const DIPSTICK_TOP := Vector3(13.6,331.4,-200.0)
const DIPSTICK_AXIS := Vector3(0,.91566,-.40195)


## Mopar PL EDV engine oiling, items 5-7 (guide 5045005AA), 2005 FSM 9-146
## and owner handle photo. The bore in the bedplate and the tapped boss of
## the stay are measured, the tube between the runners is solved from the
## same two views. Insertion and witness marks are estimates.
const GUIDE_SEAT := Vector3(-29.3,-32.1,-116)
const GUIDE_AXIS := Vector3(0,.883,-.4695)
const GUIDE_STAY := Vector3(0,79,-85.8)
const BLADE_TIP := Vector3(-29.3,-166,-44.8)


static func guide_path() -> PackedVector3Array:
	var axis := GUIDE_AXIS.normalized()
	var path := PackedVector3Array([GUIDE_SEAT-axis*18,GUIDE_SEAT,GUIDE_SEAT+axis*22])
	MeshKit.append_bend(path,GUIDE_SEAT+axis*46,Vector3(-26,42,-143),Vector3(-17,92,-147))
	MeshKit.append_bend(path,Vector3(-9,136,-150.5),Vector3(3,182,-158),Vector3(6.8,222,-166))
	MeshKit.append_bend(path,Vector3(9.8,254,-172.4),DIPSTICK_TOP-DIPSTICK_AXIS*50,DIPSTICK_TOP-DIPSTICK_AXIS*26)
	path.append(DIPSTICK_TOP)
	return path


static func blade_path() -> PackedVector3Array:
	var axis := GUIDE_AXIS.normalized()
	var path := PackedVector3Array([BLADE_TIP,GUIDE_SEAT-axis*60,GUIDE_SEAT-axis*18])
	path.append_array(guide_path().slice(1))
	return path


static func dipstick() -> Dictionary:
	var axis := GUIDE_AXIS.normalized()
	var base := Transform3D(Basis(Quaternion(Vector3.UP,axis)),GUIDE_SEAT*MeshKit.MM)
	var path := guide_path()
	var wall := [[MeshKit.tube(path,4.85,28,false)],[MeshKit.tube(path,3.72,28,false)]]
	# Swaged stop, lower seal and formed mouth. The rolled bell accepts
	# the yellow plug while the long blade clears the smaller steel bore.
	var bead := PackedVector2Array([Vector2(4.8,2.55),Vector2(6,2.55),Vector2(7,3.1),
		Vector2(7.1,4.2),Vector2(6.8,5),Vector2(4.8,6.3),Vector2(4.8,2.55)])
	wall.append([MeshKit.lathe(bead,32),base])
	var ring := MeshKit.circle(1.19,Vector2(6.06,1.25),16)
	ring.append(ring[0])
	var seal := MeshKit.merge([[MeshKit.lathe(ring,32),base]])
	var flare := PackedVector2Array([Vector2(4.85,-19),Vector2(5.4,-16),Vector2(5.65,-6),
		Vector2(6.2,-4.1),Vector2(6.65,-3.7),Vector2(6.75,-1.4),Vector2(6.45,-.5),
		Vector2(5.9,0),Vector2(3.72,0),Vector2(3.72,-.7),Vector2(4.85,-.7),Vector2(4.85,-19)])
	wall.append([MeshKit.lathe(flare,36),Transform3D(Basis(Quaternion(Vector3.UP,DIPSTICK_AXIS)),DIPSTICK_TOP*MeshKit.MM)])
	var rim := PackedVector2Array([Vector2(3.72,0),Vector2(4.85,0),Vector2(4.6,.65),Vector2(3.72,.65),Vector2(3.72,0)])
	wall.append([MeshKit.lathe(rim,28),Transform3D(Basis(Quaternion(Vector3.UP,-axis)),path[0]*MeshKit.MM)])
	var mount := GUIDE_STAY
	# Locate the wrap on the bent centreline. A stay taken to the tube
	# centre would go through the blade on the inside of this bend.
	var wrap := PackedVector2Array([Vector2(4.8,-5.8),Vector2(6.1,-5.8),
		Vector2(6.1,5.8),Vector2(4.8,5.8),Vector2(4.8,-5.8)])
	var anchor := Vector3.ZERO
	for i in range(1,path.size()):
		if path[i-1].y <= mount.y and path[i].y > mount.y:
			var tangent := (path[i]-path[i-1]).normalized()
			anchor = path[i-1]+tangent*((mount.y-path[i-1].y)/tangent.y)
			var xf := Transform3D(Basis(Quaternion(Vector3.UP,tangent)),anchor*MeshKit.MM)
			wall.append([MeshKit.lathe(wrap,32),xf])
			break
	var y := mount.y
	var stay := PackedVector3Array([anchor+Vector3.RIGHT*5.7,anchor+Vector3(9,0,1),Vector3(1,y,-143),
		Vector3(11,y,-137),Vector3(13,y,-126),Vector3(13,y,-96),Vector3(11.5,y,-90),Vector3(7,y,-87.6)])
	wall.append([MeshKit.sweep(stay,1.25,7,4,12,true,null,Vector3.UP),Transform3D.IDENTITY])
	wall.append([_drilled(MeshKit.rounded_rect(25,18,6),[MeshKit.circle(5.5)],2.5),
		Transform3D(Basis(),(mount+Vector3.FORWARD*1.25)*MeshKit.MM)])
	# M10x20 6500399
	const Bolt = preload("res://scripts/parts/flange_bolt.gd")
	wall.append(Bolt.place(Bolt.make(10,1.5,20,7.5,9.8),mount+Vector3.FORWARD*2.5,Vector3.FORWARD))
	return {"tube":MeshKit.merge(wall),"seal":seal}
