## Intake side (front of the car, -Z): air filter box, compressor inlet pipe, hot charge pipe down
## to the front-mount intercooler (tube-and-fin core, cast end tanks), cold charge pipe up to the 52 mm
## throttle body, plenum and four runners into the head. mm.
class_name InductionParts

const S = preload("res://scripts/engine_specs.gd")

const Fuel = preload("res://scripts/parts/fuel_system.gd")
const HEAD_FACE_Z := -125.0
const PORT_Y := 290.0
const PLENUM_Y := 154.0
const PLENUM_Z := -238.0
const PLENUM_X0 := -180.0
const IC_CENTER := Vector3(0, -150.0, -430.0)
const IC_TUBE_ROWS := 7
const IC_TUBE_HALF_HEIGHT := 3.25
const IC_NECK_BEAD_R := 35.0
const TB_FACE := Vector3(274.0, 110.0, -250.0)
const TB_DIR := Vector3(0.779639309, -0.549752068, -0.299892)
const TB_LENGTH := 54.0
const TB_BEAD_R := 34.0
const CHARGE_CUFF_OVERLAP := 15.0
const COLD_INSERT_START := Vector3(347.0, -87.0, -309.0)
const COLD_INSERT_AXIS := Vector3(0.032, 0.99, 0.137)
const COLD_INSERT_LENGTH := 60.0
const AIRBOX := Vector3(530.0, 215.0, -318.0)     # transmission-end front corner, by the battery
const AIRBOX_SEAM_Y := AIRBOX.y + 47.0
const INLET_CUFF_START := AIRBOX + Vector3(-176.0, 31.0, 47.0)
const INLET_CUFF_LENGTH := 24.0
const INLET_CUFF_R := 38.0
const BREATHER_NIPPLE := INLET_CUFF_START + Vector3(0.0, -12.0, 63.0)


static func runner_path(c: int) -> PackedVector3Array:
	var cx := RotatingParts.cyl_x(c)
	return MeshKit.spline(PackedVector3Array([
		Vector3(cx, PORT_Y, HEAD_FACE_Z),
		Vector3(cx, PORT_Y - 2.0, HEAD_FACE_Z - 24.0),
		Vector3(cx, PORT_Y - 21.0, HEAD_FACE_Z - 59.0),
		Vector3(cx, PORT_Y - 57.0, PLENUM_Z + 22.0),
		Vector3(cx, PORT_Y - 88.0, PLENUM_Z + 6.0),
		_plenum_center(cx) + Vector3.UP * 13.0]), 8)


static func _plenum_center(x: float) -> Vector3:
	return Vector3(x, PLENUM_Y - (x - PLENUM_X0) * 0.052, PLENUM_Z)


## Factory Fig. 15 installed view, owner bench photos and refs/20-intake-manifold/07
## (ported stock casting). Broad, outward-leaning runners join a plenum that deepens
## toward the transmission, then turns down into the throttle flange.
static func intake_manifold() -> ArrayMesh:
	var parts := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Start behind the sealing land. The oval mouths transition to a
	# broad casting before the turn, without blocking the injector cut.
	for c in 4:
		var rp := runner_path(c)
		while rp[1].z > HEAD_FACE_Z-12: rp.remove_at(0)
		rp[0]=Vector3(RotatingParts.cyl_x(c),PORT_Y,HEAD_FACE_Z-12)
		var rw := PackedFloat32Array()
		var rh := PackedFloat32Array()
		var shapes := PackedFloat32Array()
		for i in rp.size():
			var t := float(i)/(rp.size()-1)
			rw.append(lerpf(26.3,32.5,t*t))
			rh.append(lerpf(21.5,20.0,t))
			shapes.append(lerpf(2.65,3.8,smoothstep(0,.47,t)))
		MeshKit.sweep(rp,rw,rh,shapes,32,false,st,Vector3.UP)
	# The blind end is a flat end face with a cast corner radius. Keep a
	# full-size section at the end so normals never converge at a tiny pole.
	var pp := PackedVector3Array()
	for j in 11:
		pp.append(_plenum_center(PLENUM_X0+15*(1-cos(j*PI/20))))
	for x in [-150,-138,-96,-48,16,96,144,165,188]: pp.append(_plenum_center(x))
	var neck_start := pp[-1]
	var throat := TB_FACE - TB_DIR * 14.0
	MeshKit.append_bend(pp, neck_start + Vector3.RIGHT * 24.0, throat - TB_DIR * 22.0, throat)
	pp.append(TB_FACE - TB_DIR * 4.0)
	var pw := PackedFloat32Array()
	var ph := PackedFloat32Array()
	var section_exponents := PackedFloat32Array()
	for i in pp.size():
		var x := pp[i].x
		var corner := 15*(1-sin(mini(i,10)*PI/20))
		var depth := lerpf(32.0, 51.0, clampf((x - PLENUM_X0) / (neck_start.x - PLENUM_X0), 0.0, 1.0))
		var taper := smoothstep(neck_start.x, throat.x, x)
		pw.append(lerpf(43.0 - corner, 31.0, taper))
		ph.append(lerpf(depth - corner, 31.0, taper))
		section_exponents.append(lerpf(4.2, 2.0, taper))
	MeshKit.sweep(pp,pw,ph,section_exponents,64,false,st,Vector3.UP)
	var tangent := (pp[1]-pp[0]).normalized()
	var lateral := tangent.cross(Vector3.UP).normalized()
	var vertical := tangent.cross(lateral)
	var rim := PackedVector3Array()
	for j in 64:
		var v := Vector2.from_angle(TAU*j/64)
		rim.append(pp[0]+lateral*signf(v.x)*pow(absf(v.x),2.0/section_exponents[0])*pw[0]
			+vertical*signf(v.y)*pow(absf(v.y),2.0/section_exponents[0])*ph[0])
	# Keep the planar face normals independent of the curved edge.
	st.set_smooth_group(-1)
	for j in 64:
		st.add_vertex(pp[0]*MeshKit.MM)
		st.add_vertex(rim[j]*MeshKit.MM)
		st.add_vertex(rim[(j+1)%64]*MeshKit.MM)
	st.generate_normals()
	st.index()
	# Machine the swept casting BEFORE adding the bosses. Both ends of
	# each passage remain open when the electrics and rail withdraw.
	var shell := st.commit()
	var cuts := [[Fuel.MAP_FACE,Vector3.UP,7.55,-27.0,2.0]]
	for s in [-1,1]: cuts.append([Fuel.MAP_FACE+Vector3.RIGHT*s*Fuel.MAP_SCREW,Vector3.UP,2.45,-16.0,0.0])
	for c in 4: cuts.append([Fuel.tip(c),Fuel.AXIS,7.55,0.5,29.0])
	parts.append([Fuel.port_shell(shell,cuts), Transform3D.IDENTITY])
	parts.append_array(Fuel.mounts())
	parts.append_array(BlockHead.manifold_pads(true,false))
	# Transmission-end plenum takeoff. The timing-end fitting was the
	# MAP sensor, whose own pressure passage is part of the casting.
	for nx in [150.0]:
		parts.append([MeshKit.tube(PackedVector3Array([_plenum_center(nx) + Vector3(0, 31.0, -8.0),
			_plenum_center(nx) + Vector3(0, 33.0, -52.0)]), 4.5, 10, true), Transform3D.IDENTITY])
	# Negative relief behind the spacer for the idle air transfer slot.
	# The shallow channel breaks into the bore ahead of the plenum shell.
	parts.append(_throttle_face(6,-7,35,false))
	parts.append(_throttle_face(4,-2,35))

	return MeshKit.merge(parts)


## Cover breather joins the filtered clean-air inlet hose. Neon cover reference
## refs/06-cam-cover/05.jpg and installed engine photos.
static func breather_path() -> PackedVector3Array:
	# Run inside the air duct on the head side, then turn below the elbow.
	# Both straight ends overlap their hose tails.
	var p := Vector3((BlockHead.BLOCK_LEN-24)*.5+26,BlockHead.HEAD_TOP+38,-66)
	var hose := PackedVector3Array([p-Vector3.RIGHT*11,p])
	MeshKit.append_bend(hose,p+Vector3.RIGHT*42,Vector3(279,388,-96),Vector3(280,349,-125))
	MeshKit.append_bend(hose,Vector3(281,310,-154),Vector3(278,235,-158),Vector3(310,235,-170))
	MeshKit.append_bend(hose,Vector3(342,235,-182),BREATHER_NIPPLE+Vector3.BACK*34,BREATHER_NIPPLE)
	hose.append(BREATHER_NIPPLE-Vector3.BACK*11)
	return hose


static func crankcase_hoses() -> ArrayMesh:
	var path := breather_path()
	var rad := PackedFloat32Array()
	for i in path.size():
		var dist := minf(path[i].distance_to(path[0]),path[i].distance_to(path[-1]))
		rad.append(8.5+1.4*(1-smoothstep(9,19,dist)))
	return MeshKit.tube(path,rad,24,false)


## Basis whose local +Z points along d (for flanges and discs extruded on Z).
static func _basis_along(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := Vector3.UP.cross(z).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	return Basis(x, z.cross(x), z)


## Stock throttle photographed in refs/21-throttle-body/06, 07 and 09.
## 2004 SRT-4 VIN S FSM, Throttle Body, removal/installation. Two diagonal
## mounting screws, a separate two-screw cable bracket, TPS, purge and IAC.
## Modern Performance stock vs MPx comparison confirms a separate aluminium
## spacer and a 52 mm throat. Other dimensions are scaled from those views.
## +Z toward the charge hose. The factory mirror puts -X on the cable side.
const TB_BOLTS := [Vector2(32,-29), Vector2(-32,24)]
const TB_PIVOT := 26.0
const TB_IDLE := Vector2(0,34)
const TB_TRAVEL := TB_DIR * 0.137


static func _throttle_piece(mesh: Mesh, pos: Vector3, rot := Basis.IDENTITY) -> Array:
	var frame := _basis_along(TB_DIR)
	return [mesh, Transform3D(frame * rot, (TB_FACE + frame * pos) * MeshKit.MM)]


static func _throttle_face(depth: float, z: float, rim: float, idle := true) -> Array:
	var edge := MeshKit.circle(rim,Vector2.ZERO,56)
	var holes := [MeshKit.circle(S.THROTTLE_BODY_D * 0.5,Vector2.ZERO,64)]
	for p in TB_BOLTS:
		edge.append_array(MeshKit.circle(9,p,24))
		holes.append(MeshKit.circle(4.4,p,20))
	edge.append_array(BlockHead._at(MeshKit.rounded_rect(46,17,5),Vector2(0,31)))
	if idle and z < 0.0:
		var cut := BlockHead._at(MeshKit.rounded_rect(22,16,3),Vector2(0,29.5))
		holes[0] = Geometry2D.merge_polygons(holes[0],cut)[0]
	elif idle:
		holes.append(BlockHead._at(MeshKit.rounded_rect(22,7,3),TB_IDLE))
	var shape := Geometry2D.convex_hull(edge)
	shape.resize(shape.size()-1)
	return _throttle_piece(BlockHead._drilled(shape,holes,depth), Vector3.BACK*z)


static func throttle_body() -> ArrayMesh:
	var r := S.THROTTLE_BODY_D * 0.5
	var cast := [_throttle_face(9,12.5,34)]
	# The prebuilt casting contains a transverse through-bore, an idle
	# passage from the upright nipple through the motor seat to the slot,
	# and the vacuum takeoff. Keep the spun bead analytic for the hose.
	var wall := PackedVector2Array([Vector2(r,33),Vector2(31.85,33),
		Vector2(31,35),Vector2(31,46),Vector2(TB_BEAD_R,49),
		Vector2(TB_BEAD_R,52),Vector2(33,TB_LENGTH),Vector2(30,TB_LENGTH),
		Vector2(29.4,53),Vector2(r,33)])
	cast.append(_throttle_piece(MeshKit.lathe(wall,64,false),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)))
	# Vacuum purge connection below the bore, stepped for its hose.
	cast.append(_throttle_piece(BlockHead._coolant_barb(Vector3.ZERO,Vector3.DOWN,24,4.1),
		Vector3(3,-34,22)))
	var body := preload("res://assets/throttle.res").duplicate() as ArrayMesh
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,MeshKit.merge(cast).surface_get_arrays(0))
	return body


static func throttle_fittings() -> Dictionary:
	var steel := []
	var plastic := []
	var across := RotatingParts.y_to_x()
	var along := Basis(Vector3.RIGHT,PI/2)
	for p in TB_BOLTS:
		var foot := Vector3(p.x,p.y,0)
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(3.85,26),20),foot+Vector3.BACK*4,along))
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(7.3,2.2),28),foot+Vector3.BACK*18,along))
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(6.4,5),6,false),foot+Vector3.BACK*21,along))
	# TPS with fasteners, stepped connector shrouds and recessed pin sockets.
	var yz := RotatingParts.yz_plane()
	plastic.append(_throttle_piece(MeshKit.extrude(MeshKit.rounded_rect(15,35,6),5),
		Vector3(40,0,21),yz))
	plastic.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(11.5,14),32),
		Vector3(45,0,TB_PIVOT),across))
	for y in [-12,12]:
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(3.9,3),8),
			Vector3(44,y,21),across))
	var motor := []
	var connector := []
	# Mopar 03-05 SRT-4 IAC, Modern Performance stock photo 631_4661.
	# A windowed sleeve and two seals enter stepped bores. Leave the
	# hollow inlet open to the metering annulus beside the inner spool.
	var centre := Vector3(0,52,23)
	var nose := PackedVector2Array([Vector2(5.85,-1.3),Vector2(7.25,-1.3),
		Vector2(7.65,-0.9),Vector2(7.65,0.55),Vector2(6.55,0.6),
		Vector2(6.55,2.3),Vector2(7.65,2.35),Vector2(7.65,5.15),
		Vector2(9.9,5.25),Vector2(9.9,6.3),Vector2(5.85,6.3),Vector2(5.85,-1.3)])
	motor.append(_throttle_piece(MeshKit.lathe(nose,36),centre,across))
	for z in [-8.95,8.95]:
		motor.append(_throttle_piece(MeshKit.box(Vector3(9.5,3.8,1.7)),centre+Vector3(10.8,0,z)))
	var spool := PackedVector2Array([Vector2(0,9),Vector2(5.5,9),Vector2(6.6,9.8),
		Vector2(6.6,14.7),Vector2(9.9,14.7),Vector2(9.9,15.5),Vector2(8.7,15.7),
		Vector2(8.7,17.6),Vector2(10.1,17.7),Vector2(10.1,19),
		Vector2(13.5,19),Vector2(13.5,23),Vector2(12.3,23.5),
		Vector2(12.3,37.5),Vector2(11.2,39.6),Vector2(0,39.6)])
	motor.append(_throttle_piece(MeshKit.lathe(spool,36),centre,across))
	for pair in [Vector2(7.35,1.42),Vector2(9.65,16.6),Vector2(6.52,11.7)]:
		var o_ring := MeshKit.circle(0.8 if pair.x < 9 else 0.97,pair,12)
		o_ring.append(o_ring[0])
		connector.append(_throttle_piece(MeshKit.lathe(o_ring,36),centre,across))
	var lug := Vector2(-11,-10)
	var perimeter := MeshKit.circle(13.55,Vector2.ZERO,36)
	perimeter.append_array(MeshKit.circle(5.3,lug,20))
	perimeter = Geometry2D.convex_hull(perimeter)
	perimeter.resize(perimeter.size()-1)
	var flange := BlockHead._drilled(perimeter,[MeshKit.circle(12.95,Vector2.ZERO,36),MeshKit.circle(2.6,lug,20)],3.8)
	motor.append(_throttle_piece(flange,centre+Vector3.RIGHT*21,yz))
	for row in [[2.05,13,16.5,16],[4.2,1.1,23.5,24],[3.5,3,25.4,6]]:
		motor.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(row[0],row[1]),row[3],false),
			Vector3(row[2],42,34),across))
	connector.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(7,5),28),
		centre+Vector3.RIGHT*41,across))
	# The two-terminal solenoid plug turns at right angles to the motor.
	for base in [Vector3(45,-7,25),Vector3(36,52,16)]:
		var shroud := connector if base.y > 0 else plastic
		var pins := motor if base.y > 0 else steel
		var orient := Basis(Vector3.UP,PI/2) if base.y > 0 else Basis.IDENTITY
		var shell := MeshKit.rounded_rect(18,13,3)
		shroud.append(_throttle_piece(MeshKit.extrude(shell,12),base+orient.x*4,orient*yz))
		shroud.append(_throttle_piece(MeshKit.frame_plate(shell,MeshKit.rounded_rect(14,9,2),11),
			base+orient.x*15.5,orient*yz))
		shroud.append(_throttle_piece(MeshKit.extrude(MeshKit.rounded_rect(7,3,1),6),
			base+orient*Vector3(15,7,0),orient*yz))
		for pin in ([-3,3] if base.y > 0 else [-4,0,4]):
			pins.append(_throttle_piece(MeshKit.box(Vector3(7,0.9,1.4)),base+orient*Vector3(13,0,pin),orient))
	# Folded cable stop, slotted ferrule, two screws and a tangent inner wire.
	var strap := PackedVector2Array([Vector2(-5,-18),Vector2(11,-18),Vector2(18,-7),
		Vector2(46,9),Vector2(46,22),Vector2(31,22),Vector2(17,16),
		Vector2(5,18),Vector2(-5,18),Vector2(-5,10),Vector2(3,7),Vector2(3,-7),Vector2(-5,-10)])
	steel.append(_throttle_piece(BlockHead._drilled(strap,[MeshKit.circle(3,Vector2(0,12),16),
		MeshKit.circle(3,Vector2(0,-12),16)],3),Vector3(-51,0,21),yz))
	for y in [-12,12]:
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(4.4,12.5),18),Vector3(-43.5,y,21),across))
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(4,4),6,false),
			Vector3(-54,y,21),across))
	steel.append(_throttle_piece(BlockHead._drilled(MeshKit.rounded_rect(23,17,3),
		[MeshKit.circle(4.6,Vector2(-4,0))],3),Vector3(-59,18,-24)))
	plastic.append(_throttle_piece(MeshKit.lathe(PackedVector2Array([Vector2(1.3,-19),
		Vector2(4,-19),Vector2(5,-8),Vector2(7,-7),Vector2(7,-2),Vector2(4,-1),
		Vector2(4,2),Vector2(5,4),Vector2(1.3,4),Vector2(1.3,-19)]),24),Vector3(-63,18,-24),along))
	steel.append(_throttle_piece(MeshKit.tube(PackedVector3Array([Vector3(-63,18,-42),Vector3(-63,18,26)]),0.85,10),Vector3.ZERO))
	# Coiled return spring and its red plastic sleeve around the shaft.
	steel.append(_throttle_piece(MeshKit.helix(9.2,18,6.5,1.85),Vector3(-58,0,TB_PIVOT),across))
	steel.append(_throttle_piece(MeshKit.tube(PackedVector3Array([Vector3(-40,0,16.8),
		Vector3(-40,-6,15),Vector3(-39,-12,15)]),0.95,8),Vector3.ZERO))
	var sleeve := _throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(7.6,21),24),Vector3(-48.5,0,TB_PIVOT),across)
	return {"motor":MeshKit.merge(motor),"connector":MeshKit.merge(connector),
		"spacer":MeshKit.merge([_throttle_face(6,4,33)]),
		"seals":MeshKit.merge([_throttle_face(1,0.5,32.3),_throttle_face(1,7.5,32.3)]),
		"steel":MeshKit.merge(steel),"plastic":MeshKit.merge(plastic),"sleeve":MeshKit.merge([sleeve])}


## The shaft, lever and screws turn with the blade about local X.
static func throttle_plate() -> ArrayMesh:
	var r := S.THROTTLE_BODY_D * 0.5 - 0.22
	var plate := PackedVector2Array([Vector2(0,-0.7),Vector2(r,-0.7),
		Vector2(r,0.7),Vector2(0,0.7)])
	return MeshKit.merge([[MeshKit.lathe(plate,56,false),Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3.ZERO)]])


static func throttle_linkage() -> ArrayMesh:
	var rot := RotatingParts.y_to_x()
	var parts := [[MeshKit.lathe(RotatingParts._cyl_profile(3.65,108),24),
		Transform3D(rot,Vector3.LEFT*13*MeshKit.MM)]]
	# Twin lips with an annular track, open triangular windows and a cable barrel.
	var rim := PackedVector2Array([Vector2(14,-5),Vector2(20,-5),Vector2(21,-4),
		Vector2(21,-2),Vector2(17.2,-1.2),Vector2(17.2,1.2),Vector2(21,2),
		Vector2(21,4),Vector2(20,5),Vector2(14,5),Vector2(14,-5)])
	var center := Vector3.LEFT*63*MeshKit.MM
	parts.append([MeshKit.lathe(rim,48),Transform3D(rot,center)])
	var relief := []
	for j in 3:
		var a := j*TAU/3
		relief.append(MeshKit.circle(4.2,Vector2.from_angle(a)*10.3,20))
	parts.append([BlockHead._drilled(MeshKit.circle(15,Vector2.ZERO,48),relief,4),
		Transform3D(RotatingParts.yz_plane(),center)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(6,12),24),Transform3D(rot,center)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(4,12),24),
		Transform3D(rot,center+Vector3(0,-10,12)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func throttle_screws() -> ArrayMesh:
	var parts := []
	for x in [-9,9]:
		var axis := Basis(Vector3.RIGHT,PI/2)
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(2.35,2.4),16),
			Transform3D(axis,Vector3(x,0,4.05)*MeshKit.MM)])
		parts.append([MeshKit.box(Vector3(0.9,3.4,0.35),Vector3(x,0,5.27)),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


static func throttle_plate_xf() -> Transform3D:
	var b := _basis_along(TB_DIR)
	return Transform3D(b, (TB_FACE + b.z * TB_PIVOT) * MeshKit.MM)


## Factory Valeo front-mount intercooler (refs/29-intercooler/00–05):
## seven charge tubes with eight fin bands, top and bottom side plates, and
## cast-aluminium end tanks with rear-facing necks and slotted mounting tabs.
static func ic_neck(sx: float) -> Vector3:
	var core: Vector3 = S.INTERCOOLER_CORE
	return IC_CENTER + Vector3(sx * (core.x * 0.5 + 28.0), 0, core.z * 0.5 + 40.0)


# Rounded cast shoulder. Keep the header edge fixed against the core.
static func _tank(shape: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	var previous := PackedVector3Array()
	for profile in [Vector2(-1,0.65),Vector2(-0.97,0.79),Vector2(-0.87,0.90),
			Vector2(-0.68,0.97),Vector2(-0.42,1),Vector2(0.83,1),Vector2(0.96,0.97),Vector2(1,0.91)]:
		var ring := PackedVector3Array()
		for p in shape:
			var height := lerpf(1.0,profile.y,absf(p.x)/110.0)
			ring.append(Vector3(p.x*profile.y,p.y*height,profile.x*depth/2))
		if previous.is_empty():
			_tank_cap(st,ring,false)
		else:
			BlockHead._strip(st,previous,ring)
		previous = ring
	_tank_cap(st,previous,true)
	return MeshKit._finish(st)


static func _tank_cap(st: SurfaceTool, ring: PackedVector3Array, rear: bool) -> void:
	for i in range(1,ring.size()-1):
		st.add_vertex(ring[0]*MeshKit.MM)
		st.add_vertex(ring[i+int(rear)]*MeshKit.MM)
		st.add_vertex(ring[i+int(not rear)]*MeshKit.MM)


static func intercooler() -> ArrayMesh:
	var parts := []
	var core: Vector3 = S.INTERCOOLER_CORE
	var pitch := core.y / (IC_TUBE_ROWS + 1)
	for i in IC_TUBE_ROWS:
		var y := IC_CENTER.y - core.y * 0.5 + pitch * (i + 1)
		parts.append([MeshKit.sweep(PackedVector3Array([Vector3(-core.x * 0.5, y, IC_CENTER.z), Vector3(core.x * 0.5, y, IC_CENTER.z)]), core.z * 0.5, IC_TUBE_HALF_HEIGHT, 6.0, 16, true, null, Vector3.UP), Transform3D.IDENTITY])
	for sy in [-1.0, 1.0]:
		parts.append([MeshKit.box(Vector3(core.x, 3.0, core.z + 2.0), IC_CENTER + Vector3(0, sy * (core.y * 0.5 + 1.5), 0)), Transform3D.IDENTITY])
	for sx in [-1.0, 1.0]:
		# Stock end tank (refs/29, 00-04). Broad top, radiused lower
		# shoulder and vertical outboard land under both mounting channels.
		var base: Vector3 = IC_CENTER + Vector3.RIGHT * sx * core.x * 0.5
		var half_h := core.y * 0.5 + 6
		var tank := PackedVector2Array([Vector2(0,-half_h), Vector2(0,half_h),
			Vector2(22,half_h),Vector2(36,half_h-3),Vector2(47,half_h-9),
			Vector2(54,half_h-18),Vector2(57,half_h-30),Vector2(57,-28),
			Vector2(55,-42),Vector2(49,-54),Vector2(40,-64),Vector2(28,-71),Vector2(14,-75)])
		for i in tank.size():
			tank[i].x *= sx
		parts.append([_tank(tank,core.z+10),Transform3D(Basis(),base*MeshKit.MM)])
		parts.append([MeshKit.box(Vector3(6,2*half_h+1,core.z+13),base + Vector3.RIGHT*sx*3), Transform3D.IDENTITY])
		var neck := ic_neck(sx)
		parts.append([MeshKit.lathe(PackedVector2Array([Vector2(26.0, -40.0), Vector2(32.0, -40.0), Vector2(32.0, -6.0), Vector2(IC_NECK_BEAD_R, -3.0), Vector2(IC_NECK_BEAD_R, 0.0), Vector2(26.0, 0.0)]), 28), Transform3D(Basis(Vector3.RIGHT, PI / 2), neck * MeshKit.MM)])
		# Fig 18 looks down the stud axes (+Z), not down Y. Each
		# slotted cheek has two returns, both rooted inside the casting.
		var web_z := core.z * 0.5 - 4
		for level in [49.0, -9.0]:
			var tab := PackedVector2Array([Vector2(40,-15),Vector2(81,-15),
				Vector2(83,-13),Vector2(83,-5),Vector2(72,-5)])
			for i in range(1,9):
				var a := -PI/2 - i*PI/8
				tab.append(Vector2(72 + 5*cos(a),5*sin(a)))
			tab.append_array(PackedVector2Array([Vector2(83,5),Vector2(83,13),Vector2(81,15),Vector2(40,15)]))
			for i in tab.size():
				tab[i].x *= sx
			parts.append(MeshKit.plate(tab,5,Transform3D(Basis(),base+Vector3(0,level,web_z))))
			for lip in [-13.0,13.0]:
				var edge := PackedVector2Array([Vector2(35,-22),Vector2(58,-11),Vector2(83,16),
					Vector2(83,web_z+2),Vector2(35,web_z+2)])
				for i in edge.size():
					edge[i].x *= sx
				parts.append(MeshKit.plate(edge,4,Transform3D(Basis(Vector3.RIGHT,PI/2),base+Vector3(0,level+lip,0))))
	return MeshKit.merge(parts)


## Corrugated fin strips between the tubes and side plates (refs/29-intercooler/04–05).
static func intercooler_fins() -> ArrayMesh:
	var core: Vector3 = S.INTERCOOLER_CORE
	var pitch := core.y / (IC_TUBE_ROWS + 1)
	var folds := 120
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in IC_TUBE_ROWS + 1:
		var lower := -core.y * 0.5 + pitch * row
		var upper := lower + pitch
		lower += 0.0 if row == 0 else IC_TUBE_HALF_HEIGHT - 0.4
		upper -= 0.0 if row == IC_TUBE_ROWS else IC_TUBE_HALF_HEIGHT - 0.4
		for fold in folds * 2:
			var x0 := core.x * (float(fold) / (folds * 2) - 0.5)
			var x1 := x0 + core.x / (folds * 2)
			var y0 := lower if fold % 2 == 0 else upper
			var y1 := upper if fold % 2 == 0 else lower
			var depth := core.z * 0.5 - 2.0
			var a := IC_CENTER + Vector3(x0, y0, -depth)
			var b := IC_CENTER + Vector3(x1, y1, -depth)
			var c := IC_CENTER + Vector3(x1, y1, depth)
			var d := IC_CENTER + Vector3(x0, y0, depth)
			for vertex in [a, b, c, a, c, d]:
				st.add_vertex(vertex * MeshKit.MM)
	st.generate_normals()
	st.index()
	return st.commit()


## FSM Figs. 11, 15 and 16 and stock pipe 05290252AE (refs/30/02, 06).
## The drop stays behind the flywheel, with the fore-aft leg passing under
## the clutch envelope. The separate timing-side rubber hose meets the cooler.
static func _hot_pipe_sections() -> Array[PackedVector3Array]:
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var neck := ic_neck(-1.0)
	var cross_start := Vector3(166.0, -217.0, -242.0)
	var join := Vector3(-226.0, -165.0, -294.0)
	var cross_axis := (join - cross_start).normalized()
	var tube := PackedVector3Array([mouth + axis * 17.0, mouth + axis * 38.0])
	var drop := Vector3(240.0, -118.0, 329.0)
	var drop_axis := Vector3(0.07, -0.86, -0.51).normalized()
	MeshKit.append_bend(tube, tube[-1] + axis * 126.0, drop - drop_axis * 109.0, drop)
	var heel := Vector3(249.0, -224.0, 181.0)
	var under := Vector3(249.0, -224.0, -137.0)
	MeshKit.append_bend(tube, drop + drop_axis * 72.0, heel + Vector3.BACK * 71.0, heel)
	tube.append(under)
	MeshKit.append_bend(tube, under + Vector3.FORWARD * 66.0, cross_start - cross_axis * 66.0, cross_start)
	tube.append(join)
	var hose := PackedVector3Array([join])
	var cooler_straight := neck + Vector3.BACK * 25.0
	MeshKit.append_bend(hose, join + cross_axis * 50.0, cooler_straight + Vector3.BACK * 24.0, cooler_straight)
	hose.append(neck - Vector3.BACK * CHARGE_CUFF_OVERLAP)
	return [tube, hose]


static func hot_pipe_path() -> PackedVector3Array:
	var sections := _hot_pipe_sections()
	var path := PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP])
	path.append_array(sections[0])
	path.append_array(sections[1].slice(1))
	return path


## FSM Fig. 15, charge-air cooler to throttle body (refs/30/03, 08).
## The lower elbow comes off the back of the tank; the upper boot bends onto
## the throttle body, ending with a straight sleeve over the inlet bead.
static func cold_pipe_path() -> PackedVector3Array:
	var neck := ic_neck(1.0)
	var lip := TB_FACE + TB_DIR * TB_LENGTH
	var top_straight := lip + TB_DIR * 20.0
	var rise_dir := COLD_INSERT_AXIS.normalized()
	var riser_top := COLD_INSERT_START + rise_dir * COLD_INSERT_LENGTH
	var path := PackedVector3Array([neck - Vector3.BACK * CHARGE_CUFF_OVERLAP, neck + Vector3.BACK * 22.0])
	MeshKit.append_bend(path, path[-1] + Vector3.BACK * 28.0, COLD_INSERT_START - rise_dir * 36.0, COLD_INSERT_START)
	path.append(riser_top)
	MeshKit.append_bend(path, riser_top + rise_dir * 40.0, top_straight + TB_DIR * 25.0, top_straight)
	path.append(lip - TB_DIR * CHARGE_CUFF_OVERLAP)
	return path


## Factory air cleaner and hose, refs/31-airbox/03, 04, 08 and 10. The lower
## clean-air elbow ends in an upright spigot beside the case, near the lid seam.
static func airbox_outlet_path() -> PackedVector3Array:
	var cuff := INLET_CUFF_START
	return MeshKit.spline(PackedVector3Array([AIRBOX + Vector3(-90.0, -21.0, 47.0),
		AIRBOX + Vector3(-133.0, -17.0, 47.0), AIRBOX + Vector3(-164.0, 2.0, 47.0),
		cuff - Vector3.UP * 12.0, cuff + Vector3.UP * 23.0]), 8)


## The hose fits over the upright spigot, rises past the lid, then turns rearward.
static func inlet_pipe_path() -> PackedVector3Array:
	var eye := TurboParts.compressor_inlet()
	var cuff_end := INLET_CUFF_START + Vector3.UP * INLET_CUFF_LENGTH
	var path := PackedVector3Array([INLET_CUFF_START])
	path.append_array(MeshKit.spline(PackedVector3Array([cuff_end,
		cuff_end + Vector3.UP * 20.0, cuff_end + Vector3(-4.0, 39.0, 35.0),
		cuff_end + Vector3(-11.0, 46.0, 109.0),
		Vector3(eye.x + 110.0, eye.y + 10.0, 120.0), Vector3(eye.x + 90.0, eye.y, eye.z - 20.0),
		eye + Vector3(36.0, 0, 0)]), 8))
	path.append(eye - Vector3.RIGHT * CHARGE_CUFF_OVERLAP)
	return path


## Stock black hot pipe and moulded cold hose (refs/30-charge-pipes/02, 06, 08).
static func charge_pipes(hot: bool) -> ArrayMesh:
	if hot:
		var path := _hot_pipe_sections()[0]
		path.append(path[-1] + (path[-1] - path[-2]).normalized() * 14.0)
		return MeshKit.tube(path, 28.0, 32, false)
	return MeshKit.merge([
		[_charge_hose(cold_pipe_path(), 31.0, IC_NECK_BEAD_R + 3.0, TB_BEAD_R + 3.0), Transform3D.IDENTITY],
		[_cold_sensor_insert(), Transform3D.IDENTITY],
	])


## The moulded IAT/TIP insert sits between the lower hose and upper boot
## (owner's stock hose reference set, refs/30-charge-pipes/08 and FSM Fig. 15).
static func _cold_sensor_insert() -> ArrayMesh:
	var axis := COLD_INSERT_AXIS.normalized()
	var bore := _basis_along(axis) * Basis(Vector3.RIGHT, PI / 2)
	var profile := PackedVector2Array([Vector2(31.0, 0), Vector2(34.0, 2),
		Vector2(34.0, 8), Vector2(31.8, 12), Vector2(31.8, COLD_INSERT_LENGTH - 12.0),
		Vector2(34.0, COLD_INSERT_LENGTH - 8.0), Vector2(34.0, COLD_INSERT_LENGTH - 2.0),
		Vector2(31.0, COLD_INSERT_LENGTH)])
	var side := bore.x
	var iat := COLD_INSERT_START + axis * 37.0 + side * 31.0
	var tip := COLD_INSERT_START + axis * 20.0 + side * 31.0
	return MeshKit.merge([
		[MeshKit.lathe(profile, 32), Transform3D(bore, COLD_INSERT_START * MeshKit.MM)],
		[MeshKit.tube(PackedVector3Array([iat - side * 2.0, iat + side * 9.0]), 7.0, 16, true), Transform3D.IDENTITY],
		[MeshKit.box(Vector3(13.0, 11.0, 11.0), iat + side * 13.0), Transform3D.IDENTITY],
		[MeshKit.tube(PackedVector3Array([tip - side * 2.0, tip + side * 13.0]), 3.0, 12, false), Transform3D.IDENTITY],
	])


static func _charge_hose(path: PackedVector3Array, radius: float, start_r: float, end_r: float) -> ArrayMesh:
	# Add samples on the straight ends so sleeve diameter is constant across each
	# bead and clamp. The larger radius tapers out only after the spigot ends.
	var start := path[0]
	var end := path[-1]
	var start_axis := (path[1] - start).normalized()
	var end_axis := (path[-2] - end).normalized()
	var full_path := PackedVector3Array([start])
	if start.distance_to(path[1]) > 24.0:
		full_path.append(start + start_axis * 24.0)
	full_path.append_array(path.slice(1, -1))
	full_path.append(end + end_axis * 24.0)
	full_path.append(end)
	var radii := PackedFloat32Array()
	for point in full_path:
		var from_start := 1.0 - smoothstep(24.0, 49.0, start.distance_to(point))
		var from_end := 1.0 - smoothstep(24.0, 49.0, end.distance_to(point))
		radii.append(maxf(lerpf(radius, start_r, from_start), lerpf(radius, end_r, from_end)))
	return MeshKit.tube(full_path, radii, 32, false)


## refs/31-airbox/10: smooth hose between the airbox cuff and the compressor-side bellows.
static func inlet_hose() -> ArrayMesh:
	var curve := Curve3D.new()
	curve.bake_interval = 2.0
	for p in inlet_pipe_path():
		curve.add_point(p)
	var length := curve.get_baked_length()
	var sections := ceili(length / 2.0)
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in sections + 1:
		var distance := length * i / sections
		path.append(curve.sample_baked(distance))
		var from_turbo := length - distance
		var cuff := 1.0 - smoothstep(INLET_CUFF_LENGTH - 4.0, INLET_CUFF_LENGTH + 4.0, distance)
		var bellows := smoothstep(25.0, 32.0, from_turbo) * (1.0 - smoothstep(91.0, 98.0, from_turbo))
		var rib := 2.5 * bellows * (0.5 + 0.5 * cos(TAU * from_turbo / 8.0))
		var turbo_cuff := 1.0 - smoothstep(17.0, 29.0, from_turbo)
		var turbo_r := TurboParts.COMPRESSOR_INLET_BEAD_R + 3.0
		radii.append(lerpf(lerpf(36.0, INLET_CUFF_R, cuff), turbo_r, turbo_cuff) + rib)
	var body := MeshKit.tube(path, radii, 32, false)
	var lip := MeshKit.lathe(PackedVector2Array([Vector2(34.0, 0.0), Vector2(INLET_CUFF_R, 0.0)]), 32)
	var cuff_xf := Transform3D(Basis(), INLET_CUFF_START * MeshKit.MM)
	return MeshKit.merge([[body, Transform3D.IDENTITY], [lip, cuff_xf]])


## Steel clamp band and adjuster on the seated airbox cuff, refs/31-airbox/10.
static func inlet_clamp() -> ArrayMesh:
	var start := INLET_CUFF_START + Vector3.UP * 7.0
	var end := start + Vector3.UP * 10.0
	var snout := TurboParts.compressor_inlet() - Vector3.RIGHT * 11.0
	return MeshKit.merge([
		[MeshKit.tube(PackedVector3Array([start, end]), INLET_CUFF_R + 0.8, 32, false), Transform3D.IDENTITY],
		[MeshKit.box(Vector3(7.0, 13.0, 10.0), start.lerp(end, 0.5) + Vector3.LEFT * INLET_CUFF_R), Transform3D.IDENTITY],
		[MeshKit.tube(PackedVector3Array([snout, snout + Vector3.RIGHT * 8.0]),
			TurboParts.COMPRESSOR_INLET_BEAD_R + 3.7, 36, false), Transform3D.IDENTITY],
	])


## Stock compressor cuff, timing-end rubber elbow, and narrow clamp bands (FSM
## Fig. 15, refs/30/02, 03 and 08). Clamp planes use the actual spigot axes.
static func couplers(clamps := false) -> ArrayMesh:
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var compressor_r := TurboParts.COMPRESSOR_OUTLET_BEAD_R + 3.0
	var sections := _hot_pipe_sections()
	var elbow := sections[1]
	if not clamps:
		var boot := MeshKit.tube(PackedVector3Array([mouth - axis * CHARGE_CUFF_OVERLAP,
			mouth + axis * 7.0, mouth + axis * 25.0]), PackedFloat32Array([compressor_r, compressor_r, 28.5]), 32, false)
		return MeshKit.merge([[boot, Transform3D.IDENTITY],
			[_charge_hose(elbow, 30.0, 31.0, IC_NECK_BEAD_R + 3.0), Transform3D.IDENTITY]])
	var join_axis := (elbow[1] - elbow[0]).normalized()
	var joints := [
		[mouth - axis * CHARGE_CUFF_OVERLAP, axis, compressor_r],
		[elbow[0], join_axis, 31.0],
		[ic_neck(-1.0) - Vector3.BACK * CHARGE_CUFF_OVERLAP, Vector3.BACK, IC_NECK_BEAD_R + 3.0],
		[ic_neck(1.0) - Vector3.BACK * CHARGE_CUFF_OVERLAP, Vector3.BACK, IC_NECK_BEAD_R + 3.0],
		[TB_FACE + TB_DIR * (TB_LENGTH - CHARGE_CUFF_OVERLAP), TB_DIR, TB_BEAD_R + 3.0],
	]
	var parts := []
	for joint in joints:
		var end: Vector3 = joint[0]
		var dir: Vector3 = joint[1]
		var radius: float = joint[2] + 0.7
		var profile := PackedVector2Array([Vector2(radius - 0.7, 4.0), Vector2(radius, 4.0),
			Vector2(radius, 12.0), Vector2(radius - 0.7, 12.0)])
		var basis := _basis_along(dir) * Basis(Vector3.RIGHT, PI / 2)
		parts.append([MeshKit.lathe(profile, 32), Transform3D(basis, end * MeshKit.MM)])
	return MeshKit.merge(parts)


## Mopar air cleaner body/cover and refs/31-airbox/03, 04, 08 and 10: shallow
## lid, inset rear edge, tapered lower case and two distinct ducts.
static func airbox() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(-125,-112), Vector2(-112,-122),
		Vector2(43,-122), Vector2(114,-72), Vector2(126,-49), Vector2(126,48),
		Vector2(110,64), Vector2(18,64), Vector2(-2,101), Vector2(-18,110),
		Vector2(-78,110), Vector2(-88,86), Vector2(-116,86), Vector2(-125,75)])
	var seam := AIRBOX_SEAM_Y - AIRBOX.y
	var parts := [[_airbox_shell(outline, [Vector2(-91.0, 0.53), Vector2(-80.0, 0.61),
		Vector2(-35.0, 0.79), Vector2(19.0, 0.95), Vector2(seam - 4.0, 1.0)]), Transform3D.IDENTITY],
		[_airbox_shell(outline, [Vector2(seam - 4.0, 1.025), Vector2(seam + 1.0, 1.025),
			Vector2(seam + 2.0, 0.99), Vector2(seam + 15.0, 0.98), Vector2(seam + 21.0, 0.94)]), Transform3D.IDENTITY]]
	var outlet := airbox_outlet_path()
	var neck := Fuel.port_shell(MeshKit.tube(outlet,34.5,40,false),
		[[BREATHER_NIPPLE,Vector3.BACK,5.5,-39,0]])
	parts.append([neck,Transform3D.IDENTITY])
	parts.append(Fuel.turn([[5.5,-34],[8,-34],[9,-27],[9,-15],[7,-14],[7,-4],
		[7.7,-3],[7,0],[5.5,0],[5.5,-34]],BREATHER_NIPPLE,Fuel.aim(Vector3.BACK)))
	# The outside intake snorkel turns down toward the fender, away from the clean-air hose.
	var snorkel := MeshKit.spline(PackedVector3Array([AIRBOX + Vector3(103.0, 25.0, 3.0),
		AIRBOX + Vector3(137.0, 22.0, 3.0), AIRBOX + Vector3(157.0, -1.0, 0.0),
		AIRBOX + Vector3(162.0, -48.0, -8.0)]), 8)
	parts.append([MeshKit.sweep(snorkel, 34.0, 27.0, 2.6, 28, false), Transform3D.IDENTITY])
	return MeshKit.merge(parts)


static func _airbox_shell(outline: PackedVector2Array, sections: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := Basis(Vector3.RIGHT, PI / 2)
	var previous := PackedVector3Array()
	for i in sections.size():
		var section: Vector2 = sections[i]
		var profile := PackedVector2Array()
		var ring := PackedVector3Array()
		for p in outline:
			var point := p * section.y
			profile.append(point)
			ring.append(AIRBOX + Vector3(point.x, section.x, point.y))
		if i == 0 or i == sections.size() - 1:
			MeshKit.extrude(profile, 0.8, st, Transform3D(flat, (AIRBOX + Vector3.UP * section.x) * MeshKit.MM))
		for j in previous.size():
			var next := (j + 1) % ring.size()
			for p in [previous[j], ring[j], ring[next], previous[j], ring[next], previous[next]]:
				st.add_vertex(p * MeshKit.MM)
		previous = ring
	return MeshKit._finish(st)


## Airflow paths (metres): filter → compressor → intercooler → throttle → plenum → runner c.
static func intake_flow_paths() -> Dictionary:
	var out := {}
	for c in 4:
		var pts := PackedVector3Array()
		for point in airbox_outlet_path():
			if point.y < INLET_CUFF_START.y:
				pts.append(point)
		pts.append_array(inlet_pipe_path())
		pts.append(TurboParts.compressor_center())
		pts.append_array(hot_pipe_path())
		pts.append(IC_CENTER)
		pts.append_array(cold_pipe_path())
		pts.append(TB_FACE)
		pts.append(_plenum_center(RotatingParts.cyl_x(c)))
		var rp := runner_path(c)
		rp.reverse()
		pts.append_array(rp)
		out["intake_%d" % (c + 1)] = TurboParts._curve(pts)
	var bypass := PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP,
		TurboParts.SURGE_SEAT - TurboParts.SURGE_NORMAL * 10.0, TurboParts.compressor_inlet() - Vector3(20.0, 0, 0)])
	out["bypass"] = TurboParts._curve(bypass)
	return out
