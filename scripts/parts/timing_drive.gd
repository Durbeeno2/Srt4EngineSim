## Timing belt drive, PL/SRT-4 9-157 to 9-163, Figs. 127–144. The cam axes,
## the idler seat and every bolt hole are measured on the castings. Pulley
## sizes and the tensioner come from refs/19-timing-belt/01. The loop closes
## on the factory belt, 146 teeth of 9.525 mm (T265 listing), within 0.01 mm.
## Drive plane (u = -Z, v = Y) in millimetres, seen from the timing end.
extends RefCounted
const S = preload("res://scripts/engine_specs.gd")
const Screw = preload("res://scripts/parts/flange_bolt.gd")
const MM := MeshKit.MM
const X := -260.5                 # belt centre, on the crank key
const PITCH := 9.525
const BELT_TEETH := 146
const WIDTH := 28.0
const LAND := .686                # pitch line to the tooth land
const BACK := 1.4                 # pitch line to the smooth back, estimated
const TOOTH := 3.5
const CRANK_TEETH := 21
const PUMP_TEETH := 20
const CAM_TEETH := 42
const PUMP := Vector2(102,114)
const IDLER := Vector2(42.3,263.2)
const IDLER_R := 29.4
const IDLER_SEAT := -235.15       # machined boss on the head
const TENSIONER := Vector2(-11.915,152.7)
const TENSIONER_R := 33.0
const TENSIONER_PIVOT := Vector2(-1.5,3.5) # lock bolt from the pulley centre
## Lower bolt of the tensioner bracket, 61 N.m. The upper hole shares a long
## screw of the engine support bracket, Fig. 144.
const BRACKET_BOLT := Vector2(-66.2,160)
const BRACKET_UPPER := Vector2(77.75,224.1)
const BRACKET_COVER := Vector2(27,203) # M6 for the rear cover
const BRACKET_FACE := -217.5     # seat of the lower bolt
const FRONT := -276.0

static var _loop: Array = []


static func pitch_radius(teeth: int) -> float:
	return teeth*PITCH/TAU


## Centres (y, z) in belt order from the crank past the pump, idler, cams and
## tensioner. "r" is the radius of the belt's pitch line. "back" pulleys run
## on the smooth side.
static func pulleys() -> Array:
	var ci := Valvetrain.cam_center(true)
	var ce := Valvetrain.cam_center(false)
	return [
		{"name":"crank","c":Vector2.ZERO,"r":pitch_radius(CRANK_TEETH),"teeth":CRANK_TEETH},
		{"name":"water_pump","c":Vector2(PUMP.y,-PUMP.x),"r":pitch_radius(PUMP_TEETH),"teeth":PUMP_TEETH},
		{"name":"idler","c":Vector2(IDLER.y,-IDLER.x),"r":IDLER_R+BACK,"back":true},
		{"name":"intake_cam","c":ci,"r":pitch_radius(CAM_TEETH),"teeth":CAM_TEETH},
		{"name":"exhaust_cam","c":ce,"r":pitch_radius(CAM_TEETH),"teeth":CAM_TEETH},
		{"name":"tensioner","c":Vector2(TENSIONER.y,-TENSIONER.x),"r":TENSIONER_R+BACK,"back":true}]


## Arcs and straight spans of the pitch line, counter-clockwise. Rows hold
## start, length, centre, signed radius and first angle, or start, length and
## the two ends of a span.
static func loop() -> Array:
	if _loop.is_empty():
		var c: Array[Vector2] = []
		var r: Array[float] = []
		for p in pulleys():
			c.append(Vector2(-p.c.y,p.c.x))
			r.append(-p.r if p.get("back",false) else p.r)
		_loop = route(c,r)
	return _loop


static func route(c: Array[Vector2], r: Array[float]) -> Array:
	var n := c.size()
	var leave: Array[Vector2] = []
	var meet: Array[Vector2] = []
	meet.resize(n)
	for i in n:
		var j := (i+1)%n
		var d := c[j]-c[i]
		var h := (r[i]-r[j])/d.length()
		d = d.normalized()
		var normal := Vector2(d.y,-d.x)*sqrt(1-h*h)+d*h
		leave.append(c[i]+normal*r[i])
		meet[j] = c[j]+normal*r[j]
	var s := 0.0
	var rows := []
	for i in n:
		var a := (meet[i]-c[i]).angle()
		var sweep := fposmod((leave[i]-c[i]).angle()-a,TAU)
		if r[i]<0: sweep -= TAU
		rows.append([s,absf(sweep*r[i]),c[i],r[i],a])
		s += absf(sweep*r[i])
		var next := meet[(i+1)%n]
		rows.append([s,leave[i].distance_to(next),leave[i],next])
		s += leave[i].distance_to(next)
	return rows


static func length() -> float:
	return span(loop())


static func span(rows: Array) -> float:
	return rows[-1][0]+rows[-1][1]


## Place on the pitch line and the direction of the loop there.
static func at(s: float) -> Transform2D:
	return along(loop(),s)


static func along(rows: Array, s: float) -> Transform2D:
	s = fposmod(s,span(rows))
	for row in rows:
		if s>row[0]+row[1]: continue
		var t: float = s-row[0]
		if row.size()==4:
			var a: Vector2 = row[2]
			var d := (Vector2(row[3])-a).normalized()
			return Transform2D(d.angle(),a+d*t)
		var turn: float = row[4]+t/float(row[3])
		var out := Vector2.from_angle(turn)
		return Transform2D(turn+(PI*.5 if row[3]>0 else -PI*.5),Vector2(row[2])+out*absf(row[3]))
	return Transform2D(0,Vector2(rows[0][2]))


## The mark at top dead center is the trailing edge of a crank tooth, 9-159.
## The groove behind that edge takes one belt tooth.
static func first_tooth() -> float:
	var row: Array = loop()[0]
	var step := TAU/CRANK_TEETH
	return fposmod(PI*.5+.32*step-row[4],TAU)*row[3]


## Angle of a tooth groove on a sprocket with cylinder 1 at top center.
static func groove(index: int) -> float:
	var row: Array = loop()[index*2]
	return row[4]+(first_tooth()-row[0])/float(row[3])


static func _place(p: Vector2, x := X) -> Vector3:
	return Vector3(x,p.y,-p.x)


## Extra points on long edges. The drilled plates are triangulated from
## their points alone, so sparse edges would let a triangle cut the corner.
static func dense(shape: PackedVector2Array, step := 4.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i+1)%shape.size()]
		var n := maxi(1,ceili(a.distance_to(b)/step))
		for k in n: out.append(a.lerp(b,float(k)/n))
	return out


static func _plate(shape: PackedVector2Array, holes: Array, x0: float, x1: float) -> Array:
	var bores := []
	for hole in holes: bores.append(dense(hole))
	return [BlockHead._drilled(dense(shape),bores,x1-x0),
		Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*(x0+x1)*.5*MM)]


## Turned section of (radius, x). Either running direction is accepted.
static func _turn(profile: Array, p := Vector2.ZERO, n := 48) -> Array:
	var section := PackedVector2Array(profile)
	if Geometry2D.is_polygon_clockwise(section): section.reverse()
	return [MeshKit.lathe(section,n),Transform3D(RotatingParts.y_to_x(),_place(p,0)*MM)]


## Smooth body of the belt. The teeth are separate so they can travel.
static func belt() -> ArrayMesh:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var steps := 420
	for i in steps:
		var t := at(length()*i/steps)
		var right := -t.y
		outer.append(t.origin+right*BACK)
		inner.append(t.origin-right*LAND)
	return MeshKit.merge([[MeshKit.frame_plate(outer,inner,WIDTH),
		Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*X*MM)]])


static func belt_teeth() -> MultiMesh:
	var shape := PackedVector2Array([Vector2(3.1,LAND-.3),Vector2(2.75,LAND+.5),Vector2(2.45,LAND+1.9),
		Vector2(1.8,LAND+3.05),Vector2(.8,LAND+TOOTH),Vector2(-.8,LAND+TOOTH),
		Vector2(-1.8,LAND+3.05),Vector2(-2.45,LAND+1.9),Vector2(-2.75,LAND+.5),Vector2(-3.1,LAND-.3)])
	var set := MultiMesh.new()
	set.transform_format = MultiMesh.TRANSFORM_3D
	set.mesh = MeshKit.extrude(shape,WIDTH-.1)
	set.instance_count = BELT_TEETH
	return set


## Place of one belt tooth. The crank angle is signed, in radians. One belt
## tooth passes for each crank tooth.
static func tooth_pose(i: int, turn: float) -> Transform3D:
	var t := at(first_tooth()+turn*pitch_radius(CRANK_TEETH)+i*length()/BELT_TEETH)
	return Transform3D(RotatingParts.yz_plane()*Basis(Vector3.BACK,t.get_rotation()),_place(t.origin)*MM)


static func pose(teeth: MultiMesh, turn: float) -> void:
	for i in BELT_TEETH: teeth.set_instance_transform(i,tooth_pose(i,turn))


static func ring(teeth: int, phase: float) -> PackedVector2Array:
	var edge := PackedVector2Array()
	var tip := pitch_radius(teeth)-LAND
	for i in teeth:
		for p in [Vector2(-3.25,0),Vector2(-2.9,.55),Vector2(-2.6,2.0),Vector2(-1.9,3.2),Vector2(-.85,3.65),
				Vector2(.85,3.65),Vector2(1.9,3.2),Vector2(2.6,2.0),Vector2(2.9,.55),Vector2(3.25,0)]:
			edge.append(Vector2.from_angle(phase+TAU*i/teeth+p.x/(tip+LAND))*(tip-p.y))
	return edge


static func _window(mid: float) -> PackedVector2Array:
	var shape := MeshKit.circle(51.2,Vector2.ZERO,9,mid-.40,mid+.40)
	shape.append_array(MeshKit.circle(5.5,Vector2.from_angle(mid)*30,7,mid+PI*.5+.35,mid+PI*1.5-.35))
	return BlockHead._fillet(shape,[0,shape.size()-8],4.5)


## Sintered cam sprocket with six windows, refs/19-timing-belt/01.
static func cam_sprocket(exhaust: bool) -> ArrayMesh:
	var edge := ring(CAM_TEETH,groove(4 if exhaust else 3))
	var bore := PackedVector2Array()
	for p in edge: bore.append(p.normalized()*55.6)
	var yz := RotatingParts.yz_plane()
	var holes := [MeshKit.circle(17.0,Vector2.ZERO,48)]
	for i in 6: holes.append(_window(PI*.5+i*TAU/6))
	var parts := [[MeshKit.frame_plate(edge,bore,29),Transform3D(yz,Vector3.ZERO)],
		_plate(MeshKit.circle(55.8,Vector2.ZERO,126),holes,-3.5,5.5),
		_turn([Vector2(8.75,13.5),Vector2(20.5,13.5),Vector2(21,12.9),Vector2(21,-4.2),Vector2(20.2,-5),
			Vector2(6.5,-5),Vector2(6.5,8),Vector2(8.75,8),Vector2(8.75,13.5)]),
		_turn([Vector2(54,-13.2),Vector2(57.4,-14.5),Vector2(57.4,-15.1),Vector2(54.6,-15.1),Vector2(53.4,-13.9),
			Vector2(53.2,-3),Vector2(54,-3),Vector2(54,-13.2)],Vector2.ZERO,96)]
	return MeshKit.merge(parts)


## Marks that meet between the sprockets at top dead center, Fig. 140.
static func cam_mark(exhaust: bool) -> ArrayMesh:
	var side := -1.0 if exhaust else 1.0
	return MeshKit.box(Vector3(.3,1.1,5.2),Vector3(-14.6,0,side*58.7))


## M12 screw through a separate flared washer, EDV 2.4L-610 items 1 and 2.
static func cam_bolt() -> ArrayMesh:
	var parts := [_turn([Vector2(6.5,-5.1),Vector2(17.5,-5.1),Vector2(17.5,-6.9),Vector2(15,-8.4),
		Vector2(6.5,-8.9),Vector2(6.5,-5.1)],Vector2.ZERO,40)]
	Valvetrain.station(parts,Vector3.ZERO,10.9,-16.4,-8.9,6)
	Valvetrain.station(parts,Vector3.ZERO,6,-8.9,19)
	parts.append(Screw.place(Screw.thread(6,1.5,0,24,20),Vector3.RIGHT*19,Vector3.LEFT))
	return MeshKit.merge(parts)


## Keyed crank sprocket. A flange with twelve holes guides the belt in front,
## Figs. 105, 106 and 138.
static func crank_sprocket() -> ArrayMesh:
	var edge := ring(CRANK_TEETH,groove(0))
	var slot := PackedVector2Array([Vector2(-2.46,13),Vector2(2.46,13),Vector2(2.46,17.35),Vector2(-2.46,17.35)])
	var fit: PackedVector2Array = Geometry2D.merge_polygons(MeshKit.circle(15.02,Vector2.ZERO,56),slot)[0]
	var wide: PackedVector2Array = Geometry2D.merge_polygons(MeshKit.circle(16.3,Vector2.ZERO,56),slot)[0]
	var drilled := [fit]
	for i in 12: drilled.append(MeshKit.circle(2.65,Vector2.from_angle(PI/12+i*TAU/12)*22.6,20))
	return MeshKit.merge([_plate(edge,[wide],9.2,14),_plate(edge,[fit],-5,9.2),_plate(edge,drilled,-13,-5),
		_plate(MeshKit.circle(34.3,Vector2.ZERO,72),drilled,-15.2,-13)])


## The pump sprocket reaches past the belt on both sides. Its front carries
## the pressed hub, refs/09-timing-cover/05.
## Pump photo in refs/09-timing-cover/05: rolled flange behind the teeth, a
## low dome in front of them up to the end of the shaft.
static func pump_sprocket() -> ArrayMesh:
	var edge := ring(PUMP_TEETH,groove(1))
	return MeshKit.merge([_plate(edge,[MeshKit.circle(9)],-19.5,17.5),
		_turn([Vector2(9,17.4),Vector2(32.6,17.4),Vector2(33.1,17.9),Vector2(33.1,19.7),Vector2(32.6,20.2),
			Vector2(9,20.2),Vector2(9,17.4)],Vector2.ZERO,80),
		_turn([Vector2(9,-19.4),Vector2(28.0,-19.4),Vector2(27.7,-20.6),Vector2(25.6,-22.3),Vector2(21.4,-24.5),
			Vector2(17,-26.2),Vector2(13.6,-27.1),Vector2(12.6,-27.9),Vector2(9.7,-27.9),Vector2(9,-27.3),
			Vector2(9,-19.4)],Vector2.ZERO,80)])


static func idler_shell() -> ArrayMesh:
	return MeshKit.merge([_turn([Vector2(18.4,-7),Vector2(20,-6),Vector2(26.6,-6),Vector2(27.4,-7.2),
		Vector2(27.4,-14.8),Vector2(28.2,-15.5),Vector2(28.8,-15.5),Vector2(IDLER_R,-14.7),
		Vector2(IDLER_R,14.4),Vector2(28.6,15.3),Vector2(27.4,14.5),Vector2(27.4,7),Vector2(18.4,6),
		Vector2(18.4,-7)],Vector2.ZERO,64)])


## Seal of the bearing between the shell and the fixed centre.
static func idler_seal() -> ArrayMesh:
	return MeshKit.merge([_turn([Vector2(18.5,-8.6),Vector2(27.3,-8.6),Vector2(27.3,-6.8),Vector2(18.5,-6.8),
		Vector2(18.5,-8.6)],Vector2.ZERO,64)])


static func tensioner_shell() -> ArrayMesh:
	return MeshKit.merge([_turn([Vector2(26.6,-6),Vector2(31.2,-5),Vector2(31.2,-15),Vector2(31.8,-15.6),
		Vector2(32.5,-15.6),Vector2(TENSIONER_R,-15),Vector2(TENSIONER_R,16),Vector2(32.2,16.8),
		Vector2(31.2,16.2),Vector2(31.2,7),Vector2(26.6,6),Vector2(26.6,-6)],Vector2.ZERO,72)])


static func tensioner_seal() -> ArrayMesh:
	return MeshKit.merge([_turn([Vector2(17.5,-7.6),Vector2(26.7,-7.6),Vector2(26.7,-5.6),Vector2(17.5,-5.6),
		Vector2(17.5,-7.6)],Vector2.ZERO,64)])


static func _arm(shape: Array, r: float, x0: float, x1: float, holes := []) -> Array:
	var poly := PackedVector2Array(shape)
	return _plate(BlockHead._fillet(poly,range(poly.size()),r),holes,x0,x1)


## Everything that stays still: idler centre, tensioner bracket with its
## spring, the top plate and the screws. Section heights are estimates.
static func fixed() -> Dictionary:
	var cast := []
	var steel := []
	var spring := []
	var screws := []
	cast.append(_turn([Vector2(5.4,IDLER_SEAT),Vector2(13,IDLER_SEAT),Vector2(13,-249),Vector2(18.3,-250),
		Vector2(18.3,X-9),Vector2(17.6,X-9.7),Vector2(5.4,X-9.7),Vector2(5.4,IDLER_SEAT)],IDLER,64))
	screws.append(Screw.place(Screw.make(10,1.5,60,9.6,8.9),_place(IDLER,X-9.7),Vector3.LEFT))
	# Cast bracket, Fig. 144. The short arm ends on its own screw, the long
	# arm climbs behind the belt to the engine bracket.
	var r := BlockHead.TIMING_X
	var web := [Vector2(-78,160),Vector2(-66,172),Vector2(-40,172),Vector2(-22,183),Vector2(2,184),Vector2(18,196),
		Vector2(19,210),Vector2(33,213),Vector2(42,206),Vector2(62,232),Vector2(78,239),Vector2(92,228),
		Vector2(88,211),Vector2(70,196),Vector2(48,176),Vector2(24,158),Vector2(10,132),Vector2(-14,124),
		Vector2(-34,134),Vector2(-44,149),Vector2(-66,148)]
	cast.append(_arm(web,6,-217.5,-211,[MeshKit.circle(5.45,BRACKET_BOLT,28),MeshKit.circle(5.5,BRACKET_UPPER,28),
		MeshKit.circle(2.6,BRACKET_COVER,16)]))
	for p in [[BRACKET_BOLT,11.5,5.45,BRACKET_FACE],[BRACKET_UPPER,13.5,5.5,-222.8]]:
		cast.append(_turn([Vector2(p[2],r-.05),Vector2(p[1],r-.05),Vector2(p[1],p[3]),Vector2(p[2],p[3]),
			Vector2(p[2],r-.05)],p[0],36))
	cast.append(_turn([Vector2(2.6,-214),Vector2(7.6,-214),Vector2(7.6,-229),Vector2(2.6,-229),Vector2(2.6,-214)],BRACKET_COVER,28))
	# Raised edges of the long arm.
	for path in [[Vector2(20,193),Vector2(40,201),Vector2(62,227)],[Vector2(26,166),Vector2(52,184),Vector2(82,212)]]:
		var line := PackedVector3Array()
		for p in path: line.append(_place(p,-220))
		cast.append([MeshKit.sweep(line,2.2,3.4,2.2,10,true,null,Vector3.RIGHT)])
	var pivot := TENSIONER+TENSIONER_PIVOT
	cast.append(_turn([Vector2(5.1,-211),Vector2(22,-211),Vector2(25,-219),Vector2(25,-236),Vector2(17,-240),
		Vector2(17,X+7),Vector2(5.1,X+7),Vector2(5.1,-211)],pivot,48))
	# Eccentric bearing centre and the teardrop top plate with its hex.
	steel.append(_turn([Vector2(5.2,X+8),Vector2(17.4,X+8),Vector2(17.4,X-7.4),Vector2(5.2,X-7.4),Vector2(5.2,X+8)],TENSIONER,48))
	var plate := MeshKit.circle(18.6,pivot,40)
	plate.append_array(MeshKit.circle(7,pivot+Vector2(19.8,1.2),20))
	plate = Geometry2D.convex_hull(plate)
	plate.resize(plate.size()-1)
	steel.append(_plate(plate,[MeshKit.circle(3.46,pivot+Vector2(20.6,1.0),6),MeshKit.circle(4.6,pivot,24)],X-10.4,X-7.5))
	screws.append(Screw.place(Screw.make(8,1.25,54,8.4,7.4),_place(pivot,X-10.4),Vector3.LEFT))
	screws.append(Screw.place(Screw.make(10,1.5,34,9.4,9.4),_place(BRACKET_BOLT,BRACKET_FACE),Vector3.LEFT))
	# Setting notch, spring tang and coil housing above the pulley, Fig. 141.
	spring.append(_arm([Vector2(-37,182),Vector2(-27,212),Vector2(-14,208),Vector2(-20,180)],2.5,-241,-227))
	spring.append(_arm([Vector2(-38,206),Vector2(-34,217),Vector2(-14,212),Vector2(-16,202)],2,-249,-243))
	spring.append(_arm([Vector2(-26,186),Vector2(-29,214),Vector2(-24,214),Vector2(-21,186)],1.2,-246.5,-243.5))
	return {"cast":MeshKit.merge(cast),"steel":MeshKit.merge(steel),"spring":MeshKit.merge(spring),
		"bolts":MeshKit.merge(screws),"seals":cam_seals()}


## Lip seals pressed into the front cam bores, on the hub of each cam.
static func cam_seals() -> ArrayMesh:
	var parts := []
	for intake in [true,false]:
		var c := Valvetrain.cam_center(intake)
		parts.append(_turn([Vector2(16.45,-230.2),Vector2(17.6,-231.5),Vector2(17.6,-236.6),Vector2(22.7,-237.3),
			Vector2(22.7,-230.2),Vector2(16.45,-230.2)],Vector2(-c.y,c.x),56))
	return MeshKit.merge(parts)
