## Balance shafts, PL/SRT-4 9-163 to 9-167, Figs. 145–154. The end view of
## Fig. 153 was scaled on the crank sprocket and the carrier bolts, which
## were measured on a factory crank and bedplate. Lengths along the engine
## come from the exploded view in Fig. 145 and are good to about 5 mm. The
## manual gives no sizes for the shafts, bearings and castings themselves.
## Chain Mopar 4884452AA in the store, 4884454AA in the parts book. End profiles use (-Z, Y).
extends RefCounted

const MM := MeshKit.MM
const Timing = preload("res://scripts/parts/timing_drive.gd")
const Screw = preload("res://scripts/parts/flange_bolt.gd")
const DRIVE_X := -210.5            # sprocket on the crank nose
const GEAR_X := -188.4
const FACE := -195.6               # joint between carrier and gear cover
const EARS := -214.0
const BACK := 26.0                 # joint of the rear cover
const SHAFT_Y := -122.5
const HALF_SPACING := 28.3
const LOWER := Vector2(-HALF_SPACING, SHAFT_Y)
const OTHER := Vector2(HALF_SPACING, SHAFT_Y)
const PITCH := 7.774               # measured on the crank sprocket
const LINKS := 60
const UPPER_TEETH := 36
const LOWER_TEETH := 18
const SHAFT_GEAR_TEETH := 30
const UPPER_PHASE := .0138         # tooth angle at cylinder 1 top center
const PIVOT := Vector2(2.8,-145.8)
const ADJUSTER := Vector2(39.5,-79.6)
const STUD := Vector2(-27,-82.2)
const CORNERS := [Vector2(-63.4,-86),Vector2(-53.5,-152),Vector2(55,-151.5),Vector2(57,-106.5)]
const REAR_SCREWS := [Vector2(-46,-107),Vector2(46,-107),Vector2(46,-139.5),Vector2(-46,-139.5)]
const TOWER_BASE := [-90.7,-110.0]
## Contact face of the tensioner in Fig. 153. The arm is swung until the
## chain runs without slack over all three.
const SHOE := Vector2(102.021,-118.377)
const SHOE_R := 98.4
const SWING := .12734
const PLATE_HALF := 3.3

var pitch := PITCH
var upper_radius := PITCH*.5/sin(PI/UPPER_TEETH)
var lower_radius := PITCH*.5/sin(PI/LOWER_TEETH)
var links: MultiMesh
var _rows: Array


func _init() -> void:
	var c: Array[Vector2] = [Vector2.ZERO,LOWER,SHOE]
	var r: Array[float] = [upper_radius,lower_radius,-SHOE_R-PLATE_HALF]
	_rows = Timing.route(c,r)


## Distance along the chain, from a roller that sits between two teeth.
func _seat() -> float:
	return fposmod(UPPER_PHASE+PI/UPPER_TEETH-_rows[0][4],TAU/UPPER_TEETH)*upper_radius


func chain_point(distance: float) -> Vector2:
	return Timing.along(_rows,distance).origin


static func _box(size: Vector3, p: Vector2, x: float) -> Array:
	return [MeshKit.box(size),Transform3D(Basis(),Timing._place(p,x)*MM)]


static func _ears(points: Array, radii: Array) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in points.size(): list.append_array(MeshKit.circle(radii[i],points[i],20))
	var hull := Geometry2D.convex_hull(list)
	hull.resize(hull.size()-1)
	return hull


static func _join(base: PackedVector2Array, more: Array) -> PackedVector2Array:
	for shape in more:
		var best := PackedVector2Array()
		for part in Geometry2D.merge_polygons(base,shape):
			if part.size()>best.size(): best = part
		base = best
	return base


static func _pocket(r: float) -> PackedVector2Array:
	return Geometry2D.merge_polygons(MeshKit.circle(r,LOWER,64),MeshKit.circle(r,OTHER,64))[0]


## Cast aluminium carrier: gear pocket and front bearings, an open trough
## and the rear bearings. Four towers stand on the bedplate.
static func carrier() -> ArrayMesh:
	var parts := []
	var front := PackedVector2Array([Vector2(-61,-92),Vector2(-61,-152),Vector2(-46,-157),Vector2(0,-161),
		Vector2(47,-157),Vector2(64,-150),Vector2(64,-96),Vector2(52,-86),Vector2(-40,-88)])
	var core := front.duplicate()
	front = _join(front,[MeshKit.circle(9,STUD,24),MeshKit.circle(9,ADJUSTER,24),MeshKit.circle(8.5,CORNERS[1],24),MeshKit.circle(9,CORNERS[2],24)])
	var taps := []
	for p in [STUD,ADJUSTER,CORNERS[1],CORNERS[2],PIVOT]: taps.append(MeshKit.circle(3.05,p,16))
	parts.append(Timing._plate(front,[_pocket(30.3)]+taps.slice(0,4),FACE,-180))
	# Behind the gear pocket the casting stays below the first counterweight.
	parts.append(Timing._plate(core,[MeshKit.circle(10.75,LOWER,40),MeshKit.circle(10.75,OTHER,40)],-180,-159))
	# Open trough. Its section follows both weights.
	var outside := PackedVector2Array([Vector2(-60,-88),Vector2(-58,-112),Vector2(-54,-134),Vector2(-42,-148),
		Vector2(0,-150),Vector2(42,-148),Vector2(54,-134),Vector2(58,-112),Vector2(60,-88)])
	var section := outside.duplicate()
	for p in [Vector2(52,-88),Vector2(52.5,-94),Vector2(54,-112),Vector2(50.3,-132),Vector2(40,-144),Vector2(0,-146),
			Vector2(-40,-144),Vector2(-50.3,-132),Vector2(-54,-112),Vector2(-52.5,-94),Vector2(-52,-88)]: section.append(p)
	parts.append(Timing._plate(section,[],-159.5,-2.5))
	for x in [-104.0,-52.0]:
		for side in [-1,1]: parts.append(_box(Vector3(5,42,3.5),Vector2(side*59.5,-112),x))
	var back := _join(_ears(REAR_SCREWS,[8,8,8,8]),[MeshKit.circle(24,LOWER,40),MeshKit.circle(24,OTHER,40)])
	var holes := [MeshKit.circle(18.65,LOWER,56),MeshKit.circle(18.65,OTHER,56)]
	for p in REAR_SCREWS: holes.append(MeshKit.circle(3.05,p,16))
	parts.append(Timing._plate(back,holes,-3,BACK))
	for i in 4:
		var p: Vector2 = BlockHead.CARRIER_SEATS[i]
		var base: float = TOWER_BASE[0 if p.x<-100 else 1]
		var r := 10.6 if p.x<-100 else 11.6
		var side := signf(p.y)
		parts.append([MeshKit.lathe(PackedVector2Array([Vector2(5.5,base),Vector2(r,base),Vector2(r-.6,BlockHead.CARRIER_SEAT_Y),
			Vector2(5.5,BlockHead.CARRIER_SEAT_Y),Vector2(5.5,base)]),32),Transform3D(Basis(),Vector3(p.x,0,p.y)*MM)])
		if p.x<-100:
			# Solid foot between tower and gear housing, oil feed inside.
			parts.append(MeshKit.plate(PackedVector2Array([Vector2(-1.6,0),Vector2(11,0),Vector2(18,-22),Vector2(-1.6,-22)]),18,
				Transform3D(BlockHead.FLAT,Vector3(p.x,base+9,p.y))) if side>0 else
				MeshKit.plate(PackedVector2Array([Vector2(-1.6,22),Vector2(18,22),Vector2(11,0),Vector2(-1.6,0)]),18,
				Transform3D(BlockHead.FLAT,Vector3(p.x,base+9,p.y))))
		else:
			parts.append(_box(Vector3(17,30,20),Vector2(-side*57,-113),p.x+1))
	return MeshKit.merge(parts)


## Two long and two short screws, 54 N.m. Lengths follow from the towers.
static func mounts() -> ArrayMesh:
	var parts := []
	for p: Vector2 in BlockHead.CARRIER_SEATS:
		var base: float = TOWER_BASE[0 if p.x<-100 else 1]
		parts.append(Screw.place(Screw.make(10,1.5,-base+(21 if p.x<-100 else 2),9.6,10.6,true),Vector3(p.x,base,p.y),Vector3.DOWN))
	return MeshKit.merge(parts)


## Helical pair. Opposite angles and half a tooth of offset keep the teeth
## interleaved with both keys up at top center.
static func _teeth(radius: float, teeth: int, bore: float, width: float, phase: float, twist: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var front_bore := PackedVector3Array()
	var back_bore := PackedVector3Array()
	for i in teeth:
		for f in [0.0, 0.22, 0.36, 0.64, 0.78]:
			var a: float = phase + TAU * (i + f) / teeth
			var r := radius + (1.65 if f == 0.36 or f == 0.64 else -1.75)
			var p := Vector3(0,sin(a),-cos(a))
			var q := p.rotated(Vector3.RIGHT,twist)
			var half := Vector3.RIGHT * (width * 0.5)
			front.append(p * r - half)
			back.append(q * r + half)
			front_bore.append(p * bore - half)
			back_bore.append(q * bore + half)
	BlockHead._strip(st, front, back)
	BlockHead._strip(st, back, back_bore)
	BlockHead._strip(st, back_bore, front_bore)
	BlockHead._strip(st, front_bore, front)
	return MeshKit._finish(st)


## Short hub on the sprocket shaft, long hub on the other one, Fig. 148.
static func shaft_gear(driven: bool) -> ArrayMesh:
	var twist := 0.14 if driven else -0.14
	var phase := (0.0 if driven else PI / SHAFT_GEAR_TEETH) - twist * 0.5
	var hub := -200.4 if driven else -213.4
	return MeshKit.merge([[_teeth(HALF_SPACING, SHAFT_GEAR_TEETH, 8.6, 12, phase, twist), Transform3D.IDENTITY],
		Timing._turn([Vector2(8.6,-6-.05),Vector2(12.9,-6-.05),Vector2(12.9,hub-GEAR_X),Vector2(8.6,hub-GEAR_X),Vector2(8.6,-6-.05)])])


## Nodular iron shaft with two eccentric weights. The rear weight hangs in the
## rear cover. Origin at the gear. The weights point down with the keys up.
static func shaft(driven: bool) -> ArrayMesh:
	var g := GEAR_X
	var parts := [Timing._turn([Vector2(0,-215-g),Vector2(7.9,-215-g),Vector2(8.5,-214.4-g),Vector2(8.5,-180-g),
		Vector2(10.6,-179.6-g),Vector2(10.6,-159-g),Vector2(10.2,-158.6-g),Vector2(10.2,-3.4-g),Vector2(17.9,-3-g),
		Vector2(18.5,-2.4-g),Vector2(18.5,9-g),Vector2(17.7,9.4-g),Vector2(17.7,11.6-g),Vector2(18.5,12-g),
		Vector2(18.5,23.4-g),Vector2(17.9,24-g),Vector2(9.6,24.4-g),Vector2(9.6,72-g),Vector2(0,72-g)])]
	for row in [[-117.0,-78.0,18.3],[-78.0,-3.0,15.0],[24.2,72.0,17.8]]:
		var sector := MeshKit.circle(row[2],Vector2.ZERO,28,PI+.12,TAU-.12)
		sector.append_array(PackedVector2Array([Vector2(8,3),Vector2(-8,3)]))
		parts.append(Timing._plate(sector,[],row[0]-g,row[1]-g))
	# Keys of the gear and the sprocket.
	for x in ([-188.4,-207.0] if driven else [-190.0]):
		parts.append([MeshKit.box(Vector3(11,4.2,4.0),Vector3(x-g,8.5,0)),Transform3D.IDENTITY])
	var nose := -216.2-g if driven else -214.4-g
	parts.append(Timing._turn([Vector2(0,nose),Vector2(14.5,nose),Vector2(14.5,nose-2.6),Vector2(0,nose-2.6)]))
	parts.append(Screw.place(Screw.make(8,1.25,25,7.4,7.6),Vector3(nose-2.6,0,0),Vector3.LEFT))
	return MeshKit.merge(parts)


static func _chain_ring(teeth: int, radius: float, phase: float) -> PackedVector2Array:
	var edge := PackedVector2Array()
	for i in teeth:
		for p in [Vector2(-.5,-2.25),Vector2(-.36,-1.95),Vector2(-.24,-.7),Vector2(-.13,1.2),Vector2(-.05,1.95),
				Vector2(.05,1.95),Vector2(.13,1.2),Vector2(.24,-.7),Vector2(.36,-1.95)]:
			edge.append(Vector2.from_angle(phase+TAU*(i+p.x)/teeth)*(radius+p.y))
	return edge


## The crank sprocket was measured on the crank. Hub, web and teeth differ
## in width. Tooth edges are rounded off in one step.
func sprocket(driven: bool) -> ArrayMesh:
	if driven:
		var row: Array = _rows[2]
		var phase: float = row[4]+(_seat()-row[0])/lower_radius+PI/LOWER_TEETH
		return MeshKit.merge([Timing._plate(_chain_ring(LOWER_TEETH,lower_radius,phase),[MeshKit.circle(8.6,Vector2.ZERO,36)],-2.2,2.2),
			Timing._turn([Vector2(8.6,10),Vector2(12.9,10),Vector2(12.9,2.2),Vector2(8.6,2.2),Vector2(8.6,10)]),
			Timing._turn([Vector2(8.6,-2.2),Vector2(16.4,-2.2),Vector2(16.4,-5.5),Vector2(8.6,-5.5),Vector2(8.6,-2.2)])])
	return MeshKit.merge([Timing._plate(_chain_ring(UPPER_TEETH,upper_radius,UPPER_PHASE),[MeshKit.circle(26,Vector2.ZERO,72)],-2.2,2.2),
		Timing._turn([Vector2(26,-3.25),Vector2(38,-3.25),Vector2(39.5,-2.2),Vector2(39.5,3.25),Vector2(26,3.25),Vector2(26,-3.25)],Vector2.ZERO,96),
		Timing._turn([Vector2(18.55,-6.39),Vector2(25.6,-6.39),Vector2(26.4,-5.6),Vector2(26.4,5.2),Vector2(25.7,5.9),Vector2(18.55,5.9),Vector2(18.55,-6.39)],Vector2.ZERO,72)])


static func cover_outline() -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-71,-86),Vector2(-71,-103),Vector2(-64.5,-105),Vector2(-64.5,-127),Vector2(-62,-140),
		Vector2(-62,-152),Vector2(-46,-159),Vector2(-5,-166.5),Vector2(-2.5,-172.5),Vector2(6,-172.5),Vector2(9.5,-163.5),
		Vector2(49,-160),Vector2(64,-151),Vector2(65.5,-138),Vector2(65.5,-113),Vector2(71.5,-110),Vector2(71.5,-102),
		Vector2(62,-97),Vector2(49,-85),Vector2(28,-86),Vector2(-16,-85),Vector2(-38,-84),Vector2(-56,-83)])
	return _join(p,[MeshKit.circle(7.8,CORNERS[0],24),MeshKit.circle(8.6,CORNERS[1],24),MeshKit.circle(9.2,CORNERS[2],24),
		MeshKit.circle(9,STUD,24),MeshKit.circle(8.5,ADJUSTER,24)])


static func cover(rear: bool) -> ArrayMesh:
	var parts := []
	if rear:
		# Deep pot around both rear weights, Fig. 149.
		var pot := _ears([LOWER,OTHER],[24.5,24.5])
		var flange := _join(_ears(REAR_SCREWS,[8,8,8,8]),[pot])
		var holes := [_ears([LOWER,OTHER],[21,21])]
		for p in REAR_SCREWS: holes.append(MeshKit.circle(3.35,p,18))
		parts.append(Timing._plate(flange,holes,BACK,BACK+5.5))
		parts.append(BlockHead.Covers._wall(pot,3.5,BACK+5.5,BACK+50.5))
		parts.append(Timing._plate(pot,[],BACK+47,BACK+50.5))
		for p in REAR_SCREWS: parts.append(Screw.place(Screw.make(6,1,18,5,6.5),Timing._place(p,BACK+5.5),Vector3.RIGHT))
		return MeshKit.merge(parts)
	var outline := cover_outline()
	var bores := [MeshKit.circle(17.2,LOWER,56),MeshKit.circle(14.6,OTHER,56)]
	for p in CORNERS+[STUD]: bores.append(MeshKit.circle(3.35,p,18))
	for p in [ADJUSTER,PIVOT]: bores.append(MeshKit.circle(3.05,p,18))
	parts.append(Timing._plate(outline,bores,FACE-5,FACE))
	for p in CORNERS:
		parts.append(Timing._turn([Vector2(3.35,FACE-5),Vector2(7.8,FACE-5),Vector2(7.5,EARS),Vector2(3.35,EARS),Vector2(3.35,FACE-5)],p,28))
	for p in [ADJUSTER,PIVOT]:
		parts.append(Timing._turn([Vector2(3.05,FACE-5),Vector2(8,FACE-5),Vector2(7.6,-205),Vector2(3.05,-205),Vector2(3.05,FACE-5)],p,28))
	parts.append(Timing._turn([Vector2(17.2,FACE-5),Vector2(22,FACE-5),Vector2(21.5,FACE-6.6),Vector2(17.2,FACE-6.6),Vector2(17.2,FACE-5)],LOWER,56))
	# Side and bottom walls between the corner ears.
	for path in [[Vector2(-68.7,-93),Vector2(-68.7,-101),Vector2(-62,-104),Vector2(-62,-127),Vector2(-59.6,-140),Vector2(-59.6,-148)],
			[Vector2(-46,-156.3),Vector2(-4,-163.6),Vector2(9,-160.8),Vector2(48,-157.3)],
			[Vector2(61.8,-146),Vector2(63,-138),Vector2(63,-114)]]:
		for i in path.size()-1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i+1]
			var n := Vector2(a.y-b.y,b.x-a.x).normalized()*2.4
			parts.append(Timing._plate(PackedVector2Array([a-n,b-n,b+n,a+n]),[],EARS,FACE-5))
	# Arrow for the lower plated link, Fig. 153.
	parts.append(Timing._plate(PackedVector2Array([Vector2(-59.6,-125.6),Vector2(-56.6,-123),Vector2(-59.6,-120.4)]),[],EARS-.4,EARS+4))
	return MeshKit.merge(parts)


## Stamped chain cover on the four corner screws, 12 N.m.
static func access_plate() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(-71,-80),Vector2(-71,-103),Vector2(-64.5,-105),Vector2(-64.5,-127),Vector2(-62,-152),
		Vector2(-56,-160.5),Vector2(-46,-159.5),Vector2(0,-166),Vector2(49,-160.5),Vector2(58,-160),Vector2(64,-151),
		Vector2(65.5,-113),Vector2(66,-97),Vector2(50,-93),Vector2(-40,-88),Vector2(-55,-85),Vector2(-56,-80)])
	outline = BlockHead._fillet(outline,range(1,outline.size()-1),2.5)
	var inner := PackedVector2Array([Vector2(-51,-94),Vector2(-55,-108),Vector2(-55,-128),Vector2(-43,-143),Vector2(-40,-154),
		Vector2(0,-160),Vector2(42,-154),Vector2(46,-142),Vector2(56,-132),Vector2(54,-118),Vector2(45,-110),Vector2(44,-97)])
	var holes := [inner]
	for p in CORNERS: holes.append(MeshKit.circle(3.4,p,18))
	var parts := [Timing._plate(outline,holes,EARS-1.3,EARS),Timing._plate(inner,[],EARS-15,EARS-13.7),
		BlockHead.Covers._wall(inner,1.3,EARS-15,EARS)]
	for p in CORNERS: parts.append(Screw.place(Screw.make(6,1,45,5,6.5),Timing._place(p,EARS-1.3),Vector3.LEFT))
	return MeshKit.merge(parts)


static func _swung(p: Vector2) -> Vector2:
	return PIVOT+(p-PIVOT).rotated(SWING)


static func _slot() -> PackedVector2Array:
	var a := _swung(ADJUSTER)
	var b := _swung(Vector2(52,-89.5))
	# The screw stays in its boss while the arm swings around it.
	return _ears([a.lerp(ADJUSTER,.0),b],[4.3,4.3])


## Tensioner on the slack side and fixed guide on the other, Figs. 146, 154.
func shoe(tensioner: bool, hardware: bool) -> ArrayMesh:
	var parts := []
	if hardware:
		if tensioner:
			parts.append(Timing._turn([Vector2(3.1,-216.6),Vector2(5.2,-216.6),Vector2(5.2,-205),Vector2(3.1,-205),Vector2(3.1,-216.6)],PIVOT,24))
			for p in [PIVOT,ADJUSTER]: parts.append(Screw.place(Screw.make(6,1,35,5.2,8.2),Timing._place(p,-216.6),Vector3.LEFT))
		else:
			# Double ended stud with its own hexagon, and a flanged nut.
			parts.append(Timing._turn([Vector2(0,-222),Vector2(3,-222),Vector2(3,-186),Vector2(0,-186)],STUD,20))
			Valvetrain.station(parts,Timing._place(STUD,0),7.6,FACE-10.4,FACE-5,6)
			Valvetrain.station(parts,Timing._place(STUD,0),8.4,-217.6,-216,28)
			Valvetrain.station(parts,Timing._place(STUD,0),6.0,-221.4,-217.6,6)
		return MeshKit.merge(parts)
	if tensioner:
		var a0 := (_swung(Vector2(6.5,-116))-SHOE).angle()
		var a1 := (_swung(Vector2(56.7,-46.5))-SHOE).angle()
		var strip := MeshKit.circle(SHOE_R,SHOE,26,a1,a0)
		var body := strip.duplicate()
		strip.append_array(MeshKit.circle(SHOE_R-2.6,SHOE,26,a0,a1))
		parts.append(Timing._plate(strip,[],DRIVE_X-5.6,DRIVE_X+5.6))
		body = MeshKit.circle(SHOE_R-2.4,SHOE,26,a1,a0)
		for p in [Vector2(-1.5,-137)]: body.append(_swung(p))
		body.append_array(MeshKit.circle(7.8,PIVOT,14,deg_to_rad(165),deg_to_rad(322)))
		for p in [Vector2(14,-149),Vector2(14.5,-116),Vector2(20,-97),Vector2(27,-87),Vector2(44.5,-96)]: body.append(_swung(p))
		body.append_array(MeshKit.circle(9,_swung(Vector2(52,-89.5)),12,deg_to_rad(-120),deg_to_rad(65)))
		for p in [Vector2(56,-73),Vector2(61.5,-51.5)]: body.append(_swung(p))
		var windows := [_slot(),MeshKit.circle(5.3,PIVOT,24),
			PackedVector2Array([_swung(Vector2(5.5,-133.5)),_swung(Vector2(11,-136)),_swung(Vector2(11,-125))])]
		parts.append(Timing._plate(body,windows,-208.4,-205))
		parts.append(BlockHead.Covers._wall(body,2.4,-216,-205))
		parts.append(BlockHead.Covers._wall(windows[0],-2.4,-215.6,-208.4))
	else:
		var face := [Vector2(-43.7,-49),Vector2(-45.9,-94.5)]
		parts.append(Timing._plate(PackedVector2Array([face[0],face[1],face[1]+Vector2(2.8,0),face[0]+Vector2(2.8,0)]),[],DRIVE_X-5.6,DRIVE_X+5.6))
		var plate := PackedVector2Array([Vector2(-41.2,-49),Vector2(-43.4,-94.5),Vector2(-14.5,-96.5),Vector2(-9,-97),Vector2(-9.5,-83),
			Vector2(-16.5,-72),Vector2(-28,-65),Vector2(-34,-52),Vector2(-34.5,-49)])
		parts.append(Timing._plate(plate,[MeshKit.circle(3.4,STUD,18)],-216,-212.6))
		parts.append(BlockHead.Covers._wall(plate,2.2,-212.6,-206))
		parts.append(Timing._turn([Vector2(3.4,-206),Vector2(7,-206),Vector2(7,-212.6),Vector2(3.4,-212.6),Vector2(3.4,-206)],STUD,24))
	return MeshKit.merge(parts)


## A single instanced draw call for the rollers and alternating side plates.
func chain_mesh() -> MultiMesh:
	var parts := [Timing._turn([Vector2(0,-4.6),Vector2(1.35,-4.6),Vector2(1.35,4.6),Vector2(0,4.6)],Vector2.ZERO,12),
		Timing._turn([Vector2(0,-2.5),Vector2(2.25,-2.5),Vector2(2.25,2.5),Vector2(0,2.5)],Vector2.ZERO,14)]
	var plate := MeshKit.extrude(MeshKit.rounded_rect(PITCH+6.4, PLATE_HALF*2, 3.2, 5), 1.05)
	for side in [-1,1]:
		parts.append([plate,Transform3D(RotatingParts.yz_plane(),Vector3(side*3.2,0,-PITCH*.5)*MM)])
	links = MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	links.mesh = MeshKit.merge(parts)
	links.instance_count = LINKS
	return links


func link_pose(i: int, turn: float) -> Transform3D:
	var step := Timing.span(_rows)/LINKS
	var s := _seat()+turn*upper_radius+i*step
	var a := chain_point(s)
	var b := chain_point(s+step)
	var basis := Basis(Vector3.RIGHT,(b-a).angle())
	basis.x *= 1.36 if i%2==0 else 1.0
	return Transform3D(basis,Timing._place(a,DRIVE_X)*MM)


## Signed crank angle in radians.
func update_chain(turn: float) -> void:
	for i in LINKS: links.set_instance_transform(i,link_pose(i,turn))
