## DOHC 16-valve valvetrain: camshafts with real lobe timing, valves, springs, roller finger
## followers, hydraulic lash adjusters, cam sprockets, timing belt and tensioner. mm, crank axis X.
class_name Valvetrain

const S = preload("res://scripts/engine_specs.gd")

const SEAT_Y := S.DECK_HEIGHT + 9.0          # valve seat height in the pent-roof chamber
const INTAKE_SEAT_Z := -16.0
const EXHAUST_SEAT_Z := 16.0
const INTAKE_VALVE_X := 19.3                 # each of the two intake valves, from bore centre
const EXHAUST_VALVE_X := 18.6
# 2005 PL/SRT-4 9-106/107, selected nominal dimensions in mm.
const INTAKE_VALVE_LENGTH := 113.04
const EXHAUST_VALVE_LENGTH := 111.29
const CAM_JOURNAL_R := S.CAM_JOURNAL * 0.5
const INTAKE_STEM := 5.943
const EXHAUST_STEM := 5.915
const BASE_CIRCLE_R := 18.0
const FOLLOWER_ROLLER_Z := 21.7             # fitted distance from the swivel to the roller
const ROLLER_R := 8.5
## PL 2.4L timing-cover stack and refs/19-timing-belt/02. Offset estimated from the installed view.
const BELT_X := -246.0                       # timing belt plane (cylinder 1 end)
const CRANK_TEETH := 21
const PUMP_TEETH := 20
const CRANK_SPROCKET_R := 29.0
const CAM_SPROCKET_R := 58.0                 # 2:1 drive; the two cam sprockets nearly touch


## Unit vector from seat to stem tip.
static func valve_dir(intake: bool) -> Vector3:
	var a := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	return Vector3(0, cos(a), -sin(a) if intake else sin(a))


## Seat centre of valve k (0 or 1) of cylinder c (0..3), mm.
static func seat(c: int, intake: bool, k: int) -> Vector3:
	var x := RotatingParts.cyl_x(c) + (-1.0 if k == 0 else 1.0) * (INTAKE_VALVE_X if intake else EXHAUST_VALVE_X)
	return Vector3(x, SEAT_Y, INTAKE_SEAT_Z if intake else EXHAUST_SEAT_Z)


## Face to stem tip, mm.
static func valve_length(intake: bool) -> float:
	return INTAKE_VALVE_LENGTH if intake else EXHAUST_VALVE_LENGTH


## Unit vector perpendicular to the valve axis, in the cross-section plane, pointing from the
## valve tip toward the head centre line (where the lash adjusters sit).
static func inward(intake: bool) -> Vector3:
	var a := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	return Vector3(0, sin(a), cos(a) if intake else -cos(a))


## Roller finger follower layout (closed valve), mm: the pad sits on the stem tip, the socket on
## the lash adjuster FOLLOWER_LEN inboard, the roller FOLLOWER_ROLLER_Z from the socket, and the
## cam's base circle rests on the roller. The cam centre follows from that.
static func follower_pivot(c: int, intake: bool, k: int) -> Vector3:
	var tip := seat(c, intake, k) + valve_dir(intake) * valve_length(intake)
	return tip + inward(intake) * FOLLOWER_LEN + valve_dir(intake) * 6.0


static func cam_center(intake: bool) -> Vector2:
	var piv := follower_pivot(0, intake, 0)
	var roller := piv - inward(intake) * FOLLOWER_ROLLER_Z + valve_dir(intake) * 6.0
	var p := roller + valve_dir(intake) * (BASE_CIRCLE_R + ROLLER_R)
	return Vector2(p.y, p.z)


## A pad offset 6 mm below its pivot stays tangent at the stem centre.
static func follower_angle(lift: float) -> float:
	var reach := Vector2(FOLLOWER_LEN,6.0+lift)
	return reach.angle()-asin(6.0/reach.length())


## Group 9 supplies events and lift, not the grind. Derive a compatible lobe
## from the envelope of the swinging roller in the rotating cam frame.
static func roller_pitch(c: int, intake: bool, crank: float) -> Vector2:
	var local := Kinematics.local_angle(crank,c)
	var lift := Kinematics.intake_lift_mm(local) if intake else Kinematics.exhaust_lift_mm(local)
	var tilt := follower_angle(lift)
	var roller := Vector2(FOLLOWER_ROLLER_Z,6.0).rotated(-tilt)
	var cam := cam_center(intake)
	var p := follower_pivot(c,intake,0) - inward(intake)*roller.x + valve_dir(intake)*roller.y
	return Vector2(cam.y-p.z,p.y-cam.x).rotated(-deg_to_rad(crank*0.5))


static func lobe_polygon(intake: bool, c: int) -> PackedVector2Array:
	var pitch := PackedVector2Array()
	var profile := PackedVector2Array()
	for i in 240:
		pitch.append(roller_pitch(c,intake,i*3.0))
	for i in pitch.size():
		var tangent := (pitch[(i+1)%pitch.size()]-pitch[i-1]).normalized()
		profile.append(pitch[i]-Vector2(-tangent.y,tangent.x)*ROLLER_R)
	return profile


static func peak_crank_deg(c: int, intake: bool) -> float:
	var centre := 360.0 + (S.INTAKE_CENTERLINE_ATDC if intake else -S.EXHAUST_CENTERLINE_BTDC)
	return centre + S.FIRE_OFFSET_DEG[c]


## Two lobes per cylinder. The shaft turns once in 720 crank degrees.
static func camshaft(intake: bool) -> ArrayMesh:
	var parts := []
	var yz := RotatingParts.yz_plane()
	for c in 4:
		var poly := lobe_polygon(intake,c)
		for k in 2:
			var x := seat(c, intake, k).x
			parts.append([MeshKit.extrude(poly, 11.0), Transform3D(yz, Vector3(x, 0, 0) * MeshKit.MM)])

	for jx in cam_journal_xs():
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(CAM_JOURNAL_R, 17.0), 128), Transform3D(RotatingParts.y_to_x(), Vector3(jx, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Bearing journal positions along the camshaft (mm): two end stations, one between the two
## lobes of each cylinder.
static func cam_journal_xs() -> PackedFloat32Array:
	return PackedFloat32Array([-201.0, -144.0, -48.0, 48.0, 144.0, 201.0])


## CMP target locator bores at the back of the intake cam (PL CMP Fig. 6).
const CMP_KEYS := [Vector2(8,0),Vector2(-6,5)]


static func camshaft_core(intake := false) -> ArrayMesh:
	var parts := []
	var yz := RotatingParts.yz_plane()
	# shaft from the sprocket end to past cylinder 4, with a cast hex for a wrench
	var x0 := BELT_X + 10.0
	var x1 := 209.5 if intake else 215.0
	if intake:
		var bores := [MeshKit.circle(2.95)]
		for p in CMP_KEYS: bores.append(MeshKit.circle(1.6,p,16))
		parts.append([BlockHead._drilled(MeshKit.circle(12.5),bores,2.3),
			Transform3D(yz,Vector3.RIGHT*210.65*MeshKit.MM)])
	var shaft := PackedVector2Array([Vector2(6.15,0),Vector2(12.5,0),Vector2(12.5,x1-x0),Vector2(0,x1-x0),Vector2(0,27),Vector2(6.15,27),Vector2(6.15,0)])
	parts.append([MeshKit.lathe(shaft, 18), Transform3D(RotatingParts.y_to_x(), Vector3(x0, 0, 0) * MeshKit.MM)])
	parts.append([MeshKit.extrude(MeshKit.circle(17.0, Vector2.ZERO, 6), 14.0), Transform3D(yz, Vector3(RotatingParts.cyl_x(0) - 40.0, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)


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
	var plate := MeshKit.lathe(PackedVector2Array([Vector2(4.8,5.6),Vector2(3.8,0),
		Vector2(5,-1),Vector2(8,-1),Vector2(9,0),Vector2(13.4,0),Vector2(13.4,1.9),
		Vector2(11.8,3.2),Vector2(7.2,4.2),Vector2(5.9,4.2),Vector2(5.2,5.6),
		Vector2(4.8,5.6)]),48)
	var lock := RotatingParts.turned_arc(PackedVector2Array([Vector2(3.0,0),Vector2(3.8,0),
		Vector2(4.8,5.6),Vector2(4.8,6.9),Vector2(4.55,7.2),Vector2(3,7.2),
		Vector2(2.42,6.4),Vector2(2.42,5.15),Vector2(3.0,4.1)]),.045,PI-.045,24)
	return MeshKit.merge([[plate,Transform3D.IDENTITY],[lock,Transform3D.IDENTITY],
		[lock,Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)]])


const FOLLOWER_LEN := 38.0

static func finger_follower() -> ArrayMesh:
	var parts := []
	var side := PackedVector2Array([Vector2(-7, -5), Vector2(-7, 5), Vector2(6, 9), Vector2(30, 9), Vector2(43, 4), Vector2(43, -6), Vector2(34, -8), Vector2(26, -3), Vector2(12, -3), Vector2(3, -8)])
	var to_side := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))   # poly (z, y), extruded along X
	for sx in [-1.0, 1.0]:
		parts.append([MeshKit.extrude(side, 3.0), Transform3D(to_side, Vector3(sx * 6.5, 0, 0) * MeshKit.MM)])
	# cross-webs at the socket and the pad
	parts.append([MeshKit.box(Vector3(16.0, 12.0, 12.0), Vector3(0, 0, 0)), Transform3D.IDENTITY])
	parts.append([MeshKit.box(Vector3(16.0, 8.0, 12.0), Vector3(0, -2.0, FOLLOWER_LEN)), Transform3D.IDENTITY])
	# roller and axle
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(ROLLER_R, 9.0), 64), Transform3D(RotatingParts.y_to_x(), Vector3(0, 6.0, FOLLOWER_ROLLER_Z) * MeshKit.MM)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(3.0, 17.0), 10), Transform3D(RotatingParts.y_to_x(), Vector3(0, 6.0, FOLLOWER_ROLLER_Z) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Hydraulic lash adjuster: body, plunger and ball tip (origin at the body centre, +Y up).
static func lash_adjuster() -> ArrayMesh:
	var r := S.HLA_D * 0.5
	return MeshKit.lathe(PackedVector2Array([Vector2(0,-13), Vector2(r-1,-13),
		Vector2(r,-12), Vector2(r,-5), Vector2(r-0.8,-4), Vector2(r-0.8,-2),
		Vector2(r,-1), Vector2(r,6), Vector2(r-1,7), Vector2(5.2,7), Vector2(5.2,10),
		Vector2(4,11), Vector2(4.6,13), Vector2(4,15), Vector2(2,16), Vector2(0,16)]), 28)


static func _tooth_ring(r: float, teeth: int, depth := 3.2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for t in teeth:
		for k in 6:
			var a := TAU * (t + k / 6.0) / teeth
			var rr := r - depth if k in [0, 5] else (r - depth * 0.4 if k in [1, 4] else r)
			pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


## Toothed sprocket in the YZ plane (thickness along X), radius to the tooth tips. spokes > 0
## gives the factory cam sprocket: a toothed rim on straight spokes around a bolted hub.
## Point on a lightening hole of radius rh centred at angle t, radius r_c; f = 0 is its outer edge.
static func _hole_pt(t: float, r_c: float, rh: float, f: float) -> Vector2:
	var u := Vector2(cos(t), sin(t))
	var tg := Vector2(-sin(t), cos(t))
	return u * r_c + (u * cos(f)*1.16 + tg * sin(f)*0.96) * rh


## Five oval windows and raised lands, refs/19-timing-belt/02 and 08.
static func sprocket(radius: float, teeth: int, width := 26.0, spokes := 0) -> ArrayMesh:
	var outer := _tooth_ring(radius, teeth)
	var parts := []
	if spokes > 0:
		var inner := PackedVector2Array()
		for i in outer.size():
			var a := TAU * i / outer.size()
			inner.append(Vector2(cos(a), sin(a)) * (radius - 13.0))
		parts.append([MeshKit.frame_plate(outer, inner, width), Transform3D(RotatingParts.yz_plane(), Vector3.ZERO)])
		# sintered web with round lightening holes (factory cam sprockets), built sector by sector
		var r_out := radius - 11.0
		var r_in := 19.5
		var r_c := (r_out + r_in) * 0.5
		var rh := minf((r_out - r_in) * 0.5 - 3.0, PI * r_c / spokes - 6.0)
		for k in spokes:
			var t0 := TAU * k / spokes
			var t1 := TAU * (k + 1) / spokes
			var mid := (t0+t1)*0.5
			var land := Vector3(0,sin(mid)*39,-cos(mid)*39)
			station(parts,land,7.8,-11.8,-7)
			station(parts,land,4.3,-13,-10)
			var poly := PackedVector2Array()
			for i in 9:
				var a := lerpf(t0, t1, i / 8.0)
				poly.append(Vector2(cos(a), sin(a)) * r_out)
			for i in 9:
				var f := -PI * i / 8.0
				poly.append(_hole_pt(t1, r_c, rh, f))
			for i in 9:
				var a := lerpf(t1, t0, i / 8.0)
				poly.append(Vector2(cos(a), sin(a)) * r_in)
			for i in 9:
				var f := PI - PI * i / 8.0
				poly.append(_hole_pt(t0, r_c, rh, f))
			parts.append([MeshKit.extrude(poly, 9.0), Transform3D(RotatingParts.yz_plane(), Vector3(-3.0, 0, 0) * MeshKit.MM)])
		parts.append([MeshKit.lathe(PackedVector2Array([Vector2(6.45,-width*.5),Vector2(20,-width*.5),Vector2(20,4),Vector2(18,10),Vector2(6.45,10),Vector2(6.45,-width*.5)]), 28), Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3.ZERO)])
	else:
		var pump := teeth == PUMP_TEETH
		var bore := 9.0 if pump else 24.15
		parts.append([BlockHead._drilled(outer,[MeshKit.circle(bore)],width),Transform3D(RotatingParts.yz_plane(),Vector3.ZERO)])
		if not pump:
			# PL 9-149 Fig. 105–106. The keyed boss runs past the
			# outboard guide. Counterbore the back for the wider journal.
			var slot:=PackedVector2Array([Vector2(-2.46,13),Vector2(2.46,13),
				Vector2(2.46,17.35),Vector2(-2.46,17.35)])
			for land in [[-22.6,-14.3,19.7,15.1],[-14.3,-13.,radius+1.5,15.1],
					[-13.,-3.,24.15,15.1],[-3.,11.34,24.15,16.12]]:
				var hole:=Geometry2D.merge_polygons(MeshKit.circle(land[3],Vector2.ZERO,56),slot)[0]
				var hub:=BlockHead._drilled(MeshKit.circle(land[2],Vector2.ZERO,64),[hole],land[1]-land[0])
				parts.append([hub,Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*(land[0]+land[1])*.5*MeshKit.MM)])
			parts.append([_annulus(24.15,radius+1.5,1.3),Transform3D(RotatingParts.y_to_x(),Vector3.RIGHT*(width*.5+.65)*MeshKit.MM)])
		else:
			# SRT-4 belt kit refs/09-timing-cover/05, refs/19-timing-belt/01.
			# Only the timing engagement band is toothed. Smooth circular
			# outboard guide and recessed pressed hub on the shaft.
			var face := PackedVector2Array([Vector2(9,13),Vector2(radius+0.4,13),
				Vector2(radius+0.4,14.15),Vector2(radius-.14,14.75),Vector2(26.95,14.75),
				Vector2(26.4,14.5),Vector2(25.95,14.25),Vector2(22.45,14.25),
				Vector2(21.8,13.5),Vector2(15.3,13.5),Vector2(13.3,15.6),Vector2(12,16),
				Vector2(9.4,16),Vector2(9,15.55),Vector2(9,13)])
			parts.append([MeshKit.lathe(face,80),Transform3D(Basis(Vector3.BACK,PI/2),Vector3.ZERO)])
	return MeshKit.merge(parts)


static func _annulus(bore:float, r:float, width:float) -> ArrayMesh:
	var h := width*0.5
	return MeshKit.lathe(PackedVector2Array([Vector2(bore,-h),Vector2(r,-h),
		Vector2(r,h),Vector2(bore,h),Vector2(bore,-h)]),48)


## The rolling shells turn around fixed inner races and retaining screws.
static func smooth_pulley(radius: float, width := 28.0) -> ArrayMesh:
	var h := width*0.5
	var p := PackedVector2Array([Vector2(12,-9),Vector2(16,-9),Vector2(18,-3),
		Vector2(radius-5,-4),Vector2(radius-3,-h),Vector2(radius+1,-h),
		Vector2(radius+1,1-h),Vector2(radius,2-h),Vector2(radius,h-2),Vector2(radius+1,h-1),
		Vector2(radius+1,h),Vector2(radius-3,h),Vector2(radius-5,2),Vector2(18,1),
		Vector2(16,9),Vector2(12,9),Vector2(12,-9)])
	return MeshKit.merge([[MeshKit.lathe(p,48),Transform3D(Basis(Vector3.BACK,PI/2),Vector3.ZERO)]])


## Axial stations in mm from the belt centre, positive toward the casting.
static func station(parts:Array,c:Vector3,r:float,x0:float,x1:float,n:=36) -> void:
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(r,x1-x0),n,n>8),
		Transform3D(RotatingParts.y_to_x(),(c+Vector3.RIGHT*(x0+x1)*0.5)*MeshKit.MM)])


static func bearing(parts:Array,c:Vector3,back:float) -> void:
	station(parts,c,12,-9,back)
	station(parts,c,11,-11,-9)
	station(parts,c,8.5,-17,-11,6)


## Roller and eccentric plate from refs/09-timing-cover/05,07. PL 9-162
## steps 1–3 and Fig. 144 show the extra screw only for alignment.
const TENSIONER_BOLT_SEAT := Vector3(BELT_X+21.5,BlockHead.TENSIONER_EAR.y,-BlockHead.TENSIONER_EAR.x)
const TENSIONER_HEAD := 8.0


static func timing_mounts() -> Dictionary:
	var cast := []
	var fasteners := []
	var seals := []
	for p in belt_pulleys():
		var c := Vector3(BELT_X,p.c.x,p.c.y)
		match p.name:
			"intake_cam","exhaust_cam":
				cast.append([_annulus(12.6,22,9),Transform3D(RotatingParts.y_to_x(),(c+Vector3.RIGHT*26)*MeshKit.MM)])
				seals.append([_annulus(12.5,16,7),Transform3D(RotatingParts.y_to_x(),(c+Vector3.RIGHT*18)*MeshKit.MM)])
			"idler":
				station(cast,c,18,21.5,32)
				bearing(fasteners,c,21.5)
			"tensioner":
				# A bent web links the registered seats behind the eccentric.
				# The timing-end pedestal supplies the third long bolt.
				var plate := PackedVector2Array([Vector2(-73,151),Vector2(-25,105),
					Vector2(-10,100),Vector2(23,107),Vector2(55,134),Vector2(60,143),
					Vector2(56,151),Vector2(47,155),Vector2(20,134),Vector2(0,133),
					Vector2(-17,143),Vector2(-60,170),Vector2(-70,171),Vector2(-78,164)])
				plate=BlockHead._fillet(plate,[0,1,2,3,4,5,6,7,8,9,10,11,12,13],3.5)
				var holes:=[MeshKit.circle(5.45,BlockHead.TENSIONER_EAR,32),
					MeshKit.circle(5.45,BlockHead.TENSIONER_INDEX,32)]
				var frame:=RotatingParts.yz_plane()
				cast.append([BlockHead._drilled(plate,holes,6),Transform3D(frame,
					Vector3.RIGHT*(c.x+24.5)*MeshKit.MM)])
				const Screw=preload("res://scripts/parts/flange_bolt.gd")
				fasteners.append(Screw.place(Screw.make(10,0,21,TENSIONER_HEAD,10),
					TENSIONER_BOLT_SEAT,Vector3.LEFT))
				station(cast,c+Vector3(0,2,3),17,14.8,21.5)
				bearing(fasteners,c,15)
	return {"cast":MeshKit.merge(cast),"bolts":MeshKit.merge(fasteners),"seals":MeshKit.merge(seals)}


## Cam bolts rotate with the sprockets. Each has a round washer and hex head.
static func cam_bolt() -> ArrayMesh:
	var parts := []
	# EDV 2.4L-610 items 1/2: M12 screw through a separate flared washer.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var profile:=PackedVector2Array([Vector2(6.5,-14.7),Vector2(12,-14.7),Vector2(17.5,-12),
		Vector2(17.5,-10),Vector2(15,-10),Vector2(10,-11.8),Vector2(6.5,-11.8),Vector2(6.5,-14.7)])
	parts.append([MeshKit.lathe(profile,40),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)])
	station(parts,Vector3.ZERO,10.9,-21.8,-14.7,6)
	station(parts,Vector3.ZERO,6,-14.7,13.3)
	parts.append(Screw.place(Screw.thread(6,1.5,0,24,20),Vector3.RIGHT*13.3,Vector3.LEFT))
	station(parts,Vector3.ZERO,5.19,37.2,37.3)
	return MeshKit.merge(parts)


## Pulley centres (y, z) of the belt drive, mm, in belt order, from the factory routing ("starting
## at the crankshaft, go around the water pump sprocket, idler pulley, camshaft sprockets and then
## around the tensioner") and the reference photos seen from the timing end. Toothed sprockets are
## wrapped by the belt's teeth; the smooth idler and tensioner ride on the belt's back ("back":
## true) and push it inward: the idler under the intake cam, the tensioner just above the crank
## on the exhaust side.
static func belt_pulleys() -> Array:
	var ci := cam_center(true)
	var ce := cam_center(false)
	return [
		{"name": "crank", "c": Vector2(0, 0), "r": CRANK_SPROCKET_R, "teeth": CRANK_TEETH},
		{"name": "water_pump", "c": Vector2(92, -90), "r": 28.0, "teeth": PUMP_TEETH},
		{"name": "idler", "c": Vector2(252, -42), "r": 27.0, "back": true},
		{"name": "intake_cam", "c": ci, "r": CAM_SPROCKET_R, "teeth": 42},
		{"name": "exhaust_cam", "c": ce, "r": CAM_SPROCKET_R, "teeth": 42},
		{"name": "tensioner", "c": Vector2(122, 10), "r": 30.0, "back": true},
	]


## Belt centre line in the drive plane (u = -z, v = y), mm, closed, counter-clockwise: straight
## tangent spans between pulleys and arcs round each, on the outside of toothed sprockets and on
## the inside (belt back) of the idler and tensioner.
static func belt_centerline(thick := 6.0) -> PackedVector2Array:
	var pl := belt_pulleys()
	var n := pl.size()
	var cs: Array[Vector2] = []
	var ss: Array[float] = []
	for p in pl:
		var c: Vector2 = p["c"]
		cs.append(Vector2(-c.y, c.x))
		var r: float = p["r"] + thick * 0.5
		ss.append(-r if p.get("back", false) else r)
	# tangent points: out_pt[i] leaves pulley i, in_pt[i+1] arrives at pulley i+1
	var out_pt: Array[Vector2] = []
	var in_pt: Array[Vector2] = []
	in_pt.resize(n)
	for i in n:
		var j := (i + 1) % n
		var d := cs[j] - cs[i]
		var L := d.length()
		var dh := d / L
		var right := Vector2(dh.y, -dh.x)
		var sn := clampf((ss[i] - ss[j]) / L, -0.99, 0.99)
		var nn := right * sqrt(1.0 - sn * sn) + dh * sn
		out_pt.append(cs[i] + nn * ss[i])
		in_pt[j] = cs[j] + nn * ss[j]
	var path := PackedVector2Array()
	for i in n:
		var c := cs[i]
		var r := absf(ss[i])
		var a0 := (in_pt[i] - c).angle()
		var a1 := (out_pt[i] - c).angle()
		var sweep := a1 - a0
		if ss[i] > 0.0:          # outer wrap: the belt turns left (counter-clockwise) round it
			while sweep <= 0.0:
				sweep += TAU
		else:                    # belt back: turns right
			while sweep >= 0.0:
				sweep -= TAU
		var steps := maxi(2, int(absf(sweep) / 0.12))
		for k in steps + 1:
			var a := a0 + sweep * k / steps
			path.append(c + Vector2(cos(a), sin(a)) * r)
	return path


static func timing_belt(width := 24.0, thick := 6.0) -> ArrayMesh:
	var path := belt_centerline(thick)
	var n := path.size()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in n:
		var t := (path[(i + 1) % n] - path[(i - 1 + n) % n]).normalized()
		var right := Vector2(t.y, -t.x)      # outside of a counter-clockwise loop
		outer.append(path[i] + right * thick * 0.5)
		inner.append(path[i] - right * thick * 0.5)
	return MeshKit.merge([[MeshKit.frame_plate(outer, inner, width), Transform3D(RotatingParts.yz_plane(), Vector3(BELT_X, 0, 0) * MeshKit.MM)]])
