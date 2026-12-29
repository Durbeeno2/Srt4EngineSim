## DOHC 16-valve valvetrain: camshafts with real lobe timing, valves, springs, roller finger
## followers, hydraulic lash adjusters, cam sprockets, timing belt and tensioner. mm, crank axis X.
class_name Valvetrain

const S = preload("res://scripts/engine_specs.gd")
const Timing = preload("res://scripts/parts/timing_drive.gd")

# Valve, adjuster and cam axes fitted on a factory head. Lengths from
# 2005 PL/SRT-4 9-106/107, selected nominal dimensions in mm.
const SEAT_Y := S.DECK_HEIGHT + 7.76         # centre of the valve faces, mean of both rows
const INTAKE_SEAT := Vector2(245.4,-16.5)    # (y, z)
const EXHAUST_SEAT := Vector2(246.4,18.55)
const INTAKE_SEAT_Z := INTAKE_SEAT.y
const EXHAUST_SEAT_Z := EXHAUST_SEAT.y
const VALVE_X := 20.1                        # both valves of a pair, from the bore centre
const INTAKE_VALVE_X := VALVE_X
const EXHAUST_VALVE_X := VALVE_X
const INTAKE_VALVE_LENGTH := 113.04
const EXHAUST_VALVE_LENGTH := 111.29
const CAM_JOURNAL_R := S.CAM_JOURNAL * 0.5
const INTAKE_STEM := 5.943
const EXHAUST_STEM := 5.915
const BASE_CIRCLE_R := 15.25                 # 1.18 x the journal in refs/15-camshafts/05
const FOLLOWER_LEN := 31.2                   # ball of the adjuster to the stem centre
const FOLLOWER_RISE := .8                    # ball above the stem tip
const FOLLOWER_ROLLER_Z := 22.4              # swivel to the roller
const ROLLER_RISE := 1.95                    # roller centre above the ball
const ROLLER_R := 8.5                        # estimated
const BELT_X := Timing.X
const CRANK_TEETH := Timing.CRANK_TEETH
const PUMP_TEETH := Timing.PUMP_TEETH


## Unit vector from seat to stem tip.
static func valve_dir(intake: bool) -> Vector3:
	var a := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	return Vector3(0, cos(a), -sin(a) if intake else sin(a))


## Seat centre of valve k (0 or 1) of cylinder c (0..3), mm.
static func seat(c: int, intake: bool, k: int) -> Vector3:
	var x := RotatingParts.cyl_x(c) + (-1.0 if k == 0 else 1.0) * (INTAKE_VALVE_X if intake else EXHAUST_VALVE_X)
	var p := INTAKE_SEAT if intake else EXHAUST_SEAT
	return Vector3(x, p.x, p.y)


## Face to stem tip, mm.
static func valve_length(intake: bool) -> float:
	return INTAKE_VALVE_LENGTH if intake else EXHAUST_VALVE_LENGTH


## Unit vector perpendicular to the valve axis, in the cross-section plane, pointing from the
## valve tip toward the head centre line (where the lash adjusters sit).
static func inward(intake: bool) -> Vector3:
	var a := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	return Vector3(0, sin(a), cos(a) if intake else -cos(a))


## Roller finger follower layout (closed valve), mm: the pad sits on the stem tip, the socket on
## the ball of the lash adjuster FOLLOWER_LEN inboard, the roller FOLLOWER_ROLLER_Z from the socket, and the
## cam's base circle rests on the roller. The cam centre follows from that.
static func follower_pivot(c: int, intake: bool, k: int) -> Vector3:
	var tip := seat(c, intake, k) + valve_dir(intake) * valve_length(intake)
	return tip + inward(intake) * FOLLOWER_LEN + valve_dir(intake) * FOLLOWER_RISE


## The adjusters lean 16.5 degrees from the bores, less than the valves.
static func lash_dir(intake: bool) -> Vector3:
	var a := deg_to_rad(16.5)
	return Vector3(0,cos(a),-sin(a) if intake else sin(a))


static func cam_center(intake: bool) -> Vector2:
	var piv := follower_pivot(0, intake, 0)
	var roller := piv - inward(intake) * FOLLOWER_ROLLER_Z + valve_dir(intake) * ROLLER_RISE
	var p := roller + valve_dir(intake) * (BASE_CIRCLE_R + ROLLER_R)
	return Vector2(p.y, p.z)


## A pad set below its pivot stays tangent at the stem centre.
static func follower_angle(lift: float) -> float:
	var reach := Vector2(FOLLOWER_LEN,FOLLOWER_RISE+lift)
	return reach.angle()-asin(FOLLOWER_RISE/reach.length())


## Group 9 supplies events and lift, not the grind. Derive a compatible lobe
## from the envelope of the swinging roller in the rotating cam frame.
static func roller_pitch(c: int, intake: bool, crank: float) -> Vector2:
	var local := Kinematics.local_angle(crank,c)
	var lift := Kinematics.intake_lift_mm(local) if intake else Kinematics.exhaust_lift_mm(local)
	var tilt := follower_angle(lift)
	var roller := Vector2(FOLLOWER_ROLLER_Z,ROLLER_RISE).rotated(-tilt)
	var cam := cam_center(intake)
	var p := follower_pivot(c,intake,0) - inward(intake)*roller.x + valve_dir(intake)*roller.y
	return Vector2(cam.y-p.z,p.y-cam.x).rotated(-S.TURN*deg_to_rad(crank*0.5))


static func lobe_polygon(intake: bool, c: int) -> PackedVector2Array:
	var pitch := PackedVector2Array()
	var profile := PackedVector2Array()
	for i in 240:
		pitch.append(roller_pitch(c,intake,fposmod(i*3.0*S.TURN,720.0)))
	for i in pitch.size():
		var tangent := (pitch[(i+1)%pitch.size()]-pitch[i-1]).normalized()
		profile.append(pitch[i]-Vector2(-tangent.y,tangent.x)*ROLLER_R)
	return profile


static func peak_crank_deg(c: int, intake: bool) -> float:
	var centre := 360.0 + (S.INTAKE_CENTERLINE_ATDC if intake else -S.EXHAUST_CENTERLINE_BTDC)
	return centre + S.FIRE_OFFSET_DEG[c]


static func _turned(profile: Array, n := 96) -> Array:
	return [MeshKit.lathe(PackedVector2Array(profile),n),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)]


## Ground surfaces: two lobes per cylinder, six journals, the sprocket hub
## with its register and the thrust collar and flange of the last journal.
## Stations along the shaft follow the side view in refs/15-camshafts/05.
static func camshaft(intake: bool) -> ArrayMesh:
	var parts := []
	var yz := RotatingParts.yz_plane()
	for c in 4:
		var poly := lobe_polygon(intake,c)
		for k in 2:
			var x := RotatingParts.cyl_x(c)+(20.0 if k==1 else -20.0)
			parts.append([MeshKit.extrude(poly, 15.3), Transform3D(yz, Vector3(x, 0, 0) * MeshKit.MM)])
	var r := CAM_JOURNAL_R
	for x in cam_journal_xs().slice(1,5):
		parts.append(_turned([Vector2(11.5,x-8.65),Vector2(r-.5,x-8.65),Vector2(r,x-8.15),
			Vector2(r,x+8.15),Vector2(r-.5,x+8.65),Vector2(11.5,x+8.65)],128))
	parts.append(_turned([Vector2(6.15,-252),Vector2(7.9,-252),Vector2(8.6,-251.2),Vector2(8.6,-247),
		Vector2(15.8,-247),Vector2(16.4,-246.3),Vector2(16.4,-231.6),Vector2(15.8,-230.8),Vector2(12.4,-230),
		Vector2(12.4,-227.2),Vector2(r,-226.6),Vector2(r,-216.1),Vector2(r-.8,-215.8),Vector2(r-.8,-214.8),
		Vector2(r,-214.5),Vector2(r,-204.4),Vector2(r-.6,-203.7),Vector2(0,-203.7),Vector2(0,-224),
		Vector2(6.15,-224),Vector2(6.15,-252)],128))
	# Collar and flange run on both sides of the last bearing: 20.5 mm apart on
	# the intake shaft, 18.8 mm on the exhaust shaft (scan of the head and photo).
	var stop: Vector3 = REAR_INTAKE if intake else REAR_EXHAUST
	var collar := 202.3 if intake else 202.8
	var core := 2.95 if intake else 0.0                 # hole for the magnet's M6x40 screw
	var back := [Vector2(core,collar-.1),Vector2(15.7,collar-.1),Vector2(16.5,collar+.7),Vector2(16.5,stop.x-.8),Vector2(15.7,stop.x),
		Vector2(12.4,stop.x),Vector2(12.4,stop.x+.9),Vector2(r,stop.x+1.2),Vector2(r,stop.y-2.8),Vector2(12.3,stop.y-2.2),Vector2(12.3,stop.y+.1),Vector2(core,stop.y+.1)]
	if intake: back.append(back[0])
	parts.append(_turned(back,128))
	if intake:
		# 8.6 mm flange with the bore and two holes for the sensor magnet, 15-camshafts/10.
		var holes := [MeshKit.circle(MAGNET_BORE,Vector2.ZERO,48)]
		for key:Vector2 in CMP_KEYS: holes.append(MeshKit.circle(2.7,Vector2(key.x,key.y),20))
		var wide := stop.z-stop.y
		parts.append([BlockHead._drilled(MeshKit.circle(17.65,Vector2.ZERO,96),holes,wide),Transform3D(yz,Vector3((stop.y+stop.z)*.5,0,0)*MeshKit.MM)])
		parts.append(_turned([Vector2(17.6,stop.y),Vector2(18.0,stop.y+.4),Vector2(18.0,stop.z-.4),Vector2(17.6,stop.z)],128))
		parts.append(_turned([Vector2(MAGNET_BORE,stop.z-6.0),Vector2(2.95,stop.z-6.0),Vector2(2.95,stop.y)],48))
	else:
		parts.append(_turned([Vector2(0,stop.y),Vector2(16.1,stop.y),Vector2(16.7,stop.y+.6),Vector2(16.7,stop.z-.6),Vector2(16.1,stop.z),Vector2(0,stop.z)],128))
	# Locating pin of the sprocket. Its radius is scaled from the photograph.
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(2.0,9),16),
		Transform3D(RotatingParts.y_to_x(),Vector3(-247.5,14.0,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


## Bearing journals along the shaft, measured in the head: one between the
## lobes of each cylinder and a wider one at both ends.
static func cam_journal_xs() -> PackedFloat32Array:
	return PackedFloat32Array([-215.2, -144.0, -48.0, 48.0, 144.0, 215.5])


## CMP target locator bores at the back of the intake cam (PL CMP Fig. 6).
const CMP_KEYS := [Vector2(14.9,0),Vector2(-14.9,0)]
const MAGNET_BORE := 9.5
## Thrust face of the collar, thrust face and end of the flange.
const REAR_INTAKE := Vector3(206.0,226.6,235.2)
const REAR_EXHAUST := Vector3(206.0,224.95,229.5)


## Rough shaft between the ground surfaces, with the cast wrench flats.
static func camshaft_core(intake := false) -> ArrayMesh:
	var end := [Vector2(2.95,202.9),Vector2(2.95,194.4),Vector2(0,192.7)] if intake else [Vector2(0,202.9)]
	return MeshKit.merge([_turned([Vector2(0,-204),Vector2(12.0,-204),Vector2(12.0,202.9)]+end,64),
		[MeshKit.extrude(MeshKit.circle(17.2,Vector2.ZERO,6),18.6),
			Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*94*MeshKit.MM)]])


## Poppet valve built along +Y from the head face (y = 0) to the stem tip (y = VALVE_LENGTH).
static func valve(intake: bool) -> ArrayMesh:
	var VALVE_LENGTH := valve_length(intake)
	var r := (S.INTAKE_VALVE_D if intake else S.EXHAUST_VALVE_D) * 0.5
	var sr := (INTAKE_STEM if intake else EXHAUST_STEM) * 0.5
	var margin := 1.45 if intake else 1.15
	var p := PackedVector2Array([
		Vector2(0, 0), Vector2(r, 0), Vector2(r, margin), Vector2(r - 1.3, margin + 1.3),     # face and 45-degree seat
		Vector2(sr + 6.0, 7.0), Vector2(sr + 2.0, 13.0), Vector2(sr, 20.0),       # tulip
		Vector2(sr, VALVE_LENGTH - 6.0), Vector2(sr - 0.6, VALVE_LENGTH - 5.0),   # keeper groove
		Vector2(sr - 0.6, VALVE_LENGTH - 3.5), Vector2(sr, VALVE_LENGTH - 2.5),
		Vector2(sr, VALVE_LENGTH), Vector2(0, VALVE_LENGTH)])
	return MeshKit.lathe(p, 48)


## Valve spring (y from 0 at the spring seat): seat washer and stem seal at the bottom, the
## spring, a stamped retainer and the split keepers round the stem on top.
static func spring_base(intake: bool) -> float:
	return valve_length(intake) - (48.04 if intake else 47.99)


## PL/SRT-4 9-107 and Fig. 47. Same 3.61 mm section at both lifts. The
## end coils are ground to the seat and the moving retainer. Mean radius,
## end pitch and seating arc are fitted, not measured spring-maker data.
static func _spring_pose(height: float) -> Array:
	const STEPS := 192
	const SIDES := 12
	const MEAN_RADIUS := 11.5
	const END_RISE := 3.69
	const START := 0.16
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var pitch := (height - 2*(START + END_RISE))/(S.SPRING_TURNS-2)
	for i in STEPS+1:
		var turn := S.SPRING_TURNS*i/STEPS
		var angle := TAU*turn
		var radial := Vector3(cos(angle),0,sin(angle))
		var y := START + END_RISE*turn + (pitch-END_RISE)*clampf(turn-1,0,S.SPRING_TURNS-2)
		var rise := END_RISE if turn<1 or turn>S.SPRING_TURNS-1 else pitch
		var cross_axis := (Vector3.UP + Vector3.UP.cross(radial)*rise/(TAU*MEAN_RADIUS)).normalized()
		for j in SIDES:
			var angle_wire := TAU*j/SIDES
			var normal := radial*cos(angle_wire)+cross_axis*sin(angle_wire)
			var p := radial*MEAN_RADIUS+Vector3.UP*y+normal*S.SPRING_WIRE*0.5
			if p.y<0: normal=Vector3.DOWN
			if p.y>height: normal=Vector3.UP
			p.y=clampf(p.y,0,height)
			vertices.append(p*MeshKit.MM)
			normals.append(normal)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	if height==S.SPRING_INSTALLED:
		var indices := PackedInt32Array()
		for i in STEPS:
			for j in SIDES:
				var a := i*SIDES+j
				var b := i*SIDES+(j+1)%SIDES
				indices.append_array([a,a+SIDES,b+SIDES,a,b+SIDES,b])
		for j in range(1,SIDES-1):
			var last := STEPS*SIDES
			indices.append_array([0,j+1,j,last,last+j,last+j+1])
		data[Mesh.ARRAY_INDEX]=indices
	return data


static func spring_wire() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape("Lift")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_spring_pose(S.SPRING_INSTALLED),
		[_spring_pose(S.SPRING_INSTALLED-S.INTAKE_LIFT)])
	return mesh


## Two tapered locks key into the single stem groove (refs/16-valves/11).
## The narrow split is left open. Taper and parting clearance estimated.
static func retainer() -> ArrayMesh:
	return MeshKit.lathe(PackedVector2Array([Vector2(4.8,5.6),Vector2(3.8,0),
		Vector2(5,-1),Vector2(8,-1),Vector2(9,0),Vector2(13.4,0),Vector2(13.4,1.9),
		Vector2(11.8,3.2),Vector2(7.2,4.2),Vector2(5.9,4.2),Vector2(5.2,5.6),
		Vector2(4.8,5.6)]),48)


static func locks() -> ArrayMesh:
	var lock := RotatingParts.turned_arc(PackedVector2Array([Vector2(3.0,0),Vector2(3.8,0),
		Vector2(4.8,5.6),Vector2(4.8,6.9),Vector2(4.55,7.2),Vector2(3,7.2),
		Vector2(2.42,6.4),Vector2(2.42,5.15),Vector2(3.0,4.1)]),.045,PI-.045,24)
	return MeshKit.merge([[lock,Transform3D.IDENTITY],
		[lock,Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)]])


## Stamped roller follower. +Z runs from the adjuster ball to the valve, +Y
## away from the head. Outline after the factory part view, refs/18-followers.
static func finger_follower() -> ArrayMesh:
	var parts := []
	var wall := PackedVector2Array([Vector2(-6,1.2),Vector2(-5.4,4.4),Vector2(5,5.4),Vector2(13,8.4),
		Vector2(20,10.2),Vector2(26,9.6),Vector2(31,6.4),Vector2(35.6,2.6),Vector2(36,-.7),
		Vector2(28,-.4),Vector2(25.6,-3.2),Vector2(19,-3.2),Vector2(15,-1.2),Vector2(7,.6)])
	wall = BlockHead._fillet(wall,[1,2,3,4,5,6,8,9,10,11],2.2)
	var to_side := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))   # poly (z, y), extruded along X
	for sx in [-1.0, 1.0]:
		parts.append([MeshKit.extrude(wall, 2.3), Transform3D(to_side, Vector3(sx * 6.0, 0, 0) * MeshKit.MM)])
	# Dished socket over the ball, and the pad on the stem.
	var cup := PackedVector2Array([Vector2(4.35,-1.0),Vector2(6.4,-.6),Vector2(6.9,1.4),Vector2(6.1,3.8),
		Vector2(3.6,5.7),Vector2(0,6.3),Vector2(0,4.35),Vector2(2.2,3.75),Vector2(3.77,2.17),Vector2(4.35,0),Vector2(4.35,-1.0)])
	parts.append([MeshKit.lathe(cup,40),Transform3D.IDENTITY])
	parts.append([MeshKit.box(Vector3(11.6,2.4,6.4),Vector3(0,4.4,7.4)),Transform3D.IDENTITY])
	parts.append([MeshKit.box(Vector3(11.6,2.8,8.2),Vector3(0,.62,31.4)),Transform3D.IDENTITY])
	var axis := Vector3(0, ROLLER_RISE, FOLLOWER_ROLLER_Z) * MeshKit.MM
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(ROLLER_R, 9.2), 72), Transform3D(RotatingParts.y_to_x(), axis)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(3.4, 14.8), 28), Transform3D(RotatingParts.y_to_x(), axis)])
	return MeshKit.merge(parts)


## Hydraulic lash adjuster. Origin at the ball centre, which was measured on
## the head with its 4.1 mm radius. The body below follows refs/18-followers/00.
static func lash_adjuster() -> ArrayMesh:
	var r := S.HLA_D * 0.5
	var p := PackedVector2Array([Vector2(0,-44), Vector2(r-1.6,-44), Vector2(r-.4,-42.4), Vector2(r,-41),
		Vector2(r,-31), Vector2(r-.55,-30.4), Vector2(r-.55,-21.6), Vector2(r,-21), Vector2(r,-11.6),
		Vector2(r-.9,-10.6), Vector2(4.6,-10.4), Vector2(4.6,-7.4), Vector2(4.0,-7), Vector2(4.0,-6), Vector2(4.6,-5.6),
		Vector2(4.6,-4.4), Vector2(3.0,-3.0)])
	for i in 9: p.append(Vector2.from_angle(lerpf(-.72,PI*.5,i/8.0))*4.1)
	return MeshKit.lathe(p, 36)


static func _annulus(bore:float, r:float, width:float) -> ArrayMesh:
	var h := width*0.5
	return MeshKit.lathe(PackedVector2Array([Vector2(bore,-h),Vector2(r,-h),
		Vector2(r,h),Vector2(bore,h),Vector2(bore,-h)]),48)


## Axial stations in mm from the belt centre, positive toward the casting.
static func station(parts:Array,c:Vector3,r:float,x0:float,x1:float,n:=36) -> void:
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(r,x1-x0),n,n>8),
		Transform3D(RotatingParts.y_to_x(),(c+Vector3.RIGHT*(x0+x1)*0.5)*MeshKit.MM)])


static func belt_pulleys() -> Array:
	return Timing.pulleys()
