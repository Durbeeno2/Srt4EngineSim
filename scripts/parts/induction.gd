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
		Vector3(cx, PORT_Y, HEAD_FACE_Z - 12.0),
		Vector3(cx, 286.7, -148),
		Vector3(cx, 278.2, -163),
		Vector3(cx, 268.2, -183),
		Vector3(cx, 247.5, -208),
		Vector3(cx, 221, -225),
		Vector3(cx, 202, -232),
		Vector3(cx, 186, -234),
		_plenum_center(cx) + Vector3.UP * 13.0]), 6)


static func _plenum_center(x: float) -> Vector3:
	return Vector3(x, PLENUM_Y - (x - PLENUM_X0) * 0.052, PLENUM_Z)


## Black bench casting, bare casting 20/07 and PL Figs. 122–125. The two rail
## ears grow out of the inboard edges of runners 1 and 4. Their offset, depth
## and drilling are scaled from photos, not dimensioned by the service manual.
static func _runner_webs(parts: Array, c: int, path: PackedVector3Array,
		width: PackedFloat32Array, height: PackedFloat32Array, shape: PackedFloat32Array) -> void:
	var cx := RotatingParts.cyl_x(c)
	var yz := RotatingParts.yz_plane()
	for side in [-1.0,1.0]:
		if (c==0 and side>0) or (c==3 and side<0):
			# Broad curved strap with a square toe, a flat seat above the
			# injector boss and a through-drilled, round-ended upright.
			var x := signf(cx)*Fuel.EAR_X
			var strap := PackedVector2Array([Vector2(137,316),Vector2(142,320),Vector2(159,320)])
			var arch := MeshKit.spline(PackedVector3Array([
				Vector3(163,318,0),Vector3(167,312,0),Vector3(175,305,0),
				Vector3(190,296,0),Vector3(202,286,0),Vector3(212,275,0)]),7)
			for p in arch: strap.append(Vector2(p.x,p.y))
			# Follow the roof just inside the inboard edge of the strap.
			# A straight chord here cuts the upper corner of the mouth.
			for i in range(path.size()-2,-1,-1):
				var tangent := (path[i+1]-path[maxi(i-1,0)]).normalized()
				var radius := height[i]*pow(1.0-pow(16.0/width[i],shape[i]),1.0/shape[i])
				var roof := path[i]+Vector3.RIGHT.cross(tangent)*(radius-.85)
				if -roof.z<211: strap.append(Vector2(-roof.z,roof.y))
			parts.append([MeshKit.extrude(strap,20.5),Transform3D(yz,Vector3(x,0,0)*MeshKit.MM)])
			var ear := MeshKit.circle(10.25,Vector2.ZERO,24,0,PI)
			ear.append_array(PackedVector2Array([Vector2(-10.25,-27.5),Vector2(10.25,-27.5)]))
			var bore := MeshKit.circle(4.05)
			var datum := Fuel.rail_seat(signf(cx))
			var centre := datum+Fuel.EAR_FRAME.z*Fuel.EAR_DEPTH*.5
			parts.append(Fuel.piece(BlockHead._drilled(ear,[bore],Fuel.EAR_DEPTH),centre,Fuel.EAR_FRAME))
			continue
		# Follow the actual superellipse at the edge. Both centre runners
		# have a pair of thin rails, the end runners only an outboard one.
		var ridge := PackedVector3Array()
		for i in path.size()-1:
			var tangent := (path[i+1]-path[maxi(i-1,0)]).normalized()
			var dx := width[i]-4.25
			var radius := height[i]*pow(1.0-pow(dx/width[i],shape[i]),1.0/shape[i])
			var p: Vector3 = path[i]+Vector3.RIGHT*side*dx+Vector3.RIGHT.cross(tangent)*(radius+2.25)
			if -p.z>212.0: break
			ridge.append(p)
		parts.append([MeshKit.sweep(ridge,2.15,5.25,5.0,16),Transform3D.IDENTITY])
	# Silver underside (s-l1200 and 20/04). One central gusset per throat.
	# Trace the swept floor on the outside of the bend. Only the root
	# of the rib enters the casting, leaving the intake passage clear.
	var gusset := PackedVector2Array()
	var foot := PackedVector2Array()
	for i in path.size()-1:
		var tangent := (path[i+1]-path[maxi(i-1,0)]).normalized()
		var base := path[i]-Vector3.RIGHT.cross(tangent)*(height[i]-.45)
		var d := -base.z
		if d>197: break
		if not gusset.is_empty() and d<=gusset[-1].x: continue
		gusset.append(Vector2(d,base.y))
		foot.append(Vector2(d,base.y-1.5-13.0*(1.0-smoothstep(137,198,d))))
	foot.reverse()
	gusset.append_array(foot)
	parts.append([MeshKit.extrude(gusset,3.6),Transform3D(yz,Vector3(cx,0,0)*MeshKit.MM)])


## Factory Fig. 15 and the owner's bench photos. The oval mouths turn
## down into broad, nearly parallel runners with short flared feet.
static func intake_manifold() -> ArrayMesh:
	var parts := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Start behind the sealing land. The oval mouths transition to a
	# broad casting before the turn, without blocking the injector cut.
	for c in 4:
		var rp := runner_path(c)
		while rp[0].z > HEAD_FACE_Z-12: rp.remove_at(0)
		rp[1].y = PORT_Y  # First ring is flush with the back of the flange.
		var rw := PackedFloat32Array()
		var rh := PackedFloat32Array()
		var shapes := PackedFloat32Array()
		for i in rp.size():
			var drop := PORT_Y-rp[i].y
			var at_foot := smoothstep(215.0,178.0,rp[i].y)
			rw.append(26.3+2.2*smoothstep(0,76,drop)+8.0*at_foot*at_foot)
			rh.append(21.5-1.5*smoothstep(0,94,drop)+2.5*at_foot)
			shapes.append(lerpf(2.65,5.0,smoothstep(143,209,-rp[i].z)))
		MeshKit.sweep(rp,rw,rh,shapes,32,false,st,Vector3.UP)
		_runner_webs(parts,c,rp,rw,rh,shapes)
	# The blind end is a flat end face with a cast corner radius. Keep a
	# full-size section at the end so normals never converge at a tiny pole.
	var pp := PackedVector3Array()
	for j in 11:
		pp.append(_plenum_center(PLENUM_X0+15*(1-cos(j*PI/20))))
	for x in [-150,-138,-96,-48,16,96,144,165]: pp.append(_plenum_center(x))
	var neck_start := pp[-1]
	var throat := TB_FACE + TB_DIR * (TB_STOP-5.0)
	MeshKit.append_bend(pp, neck_start + Vector3.RIGHT * 31.0, throat - TB_DIR * 31.0, throat)
	pp.append(TB_FACE + TB_DIR * TB_STOP)
	var pw := PackedFloat32Array()
	var ph := PackedFloat32Array()
	var section_exponents := PackedFloat32Array()
	for i in pp.size():
		var x := pp[i].x
		var corner := 15*(1-sin(mini(i,10)*PI/20))
		var depth := lerpf(32.0, 51.0, clampf((x - PLENUM_X0) / (neck_start.x - PLENUM_X0), 0.0, 1.0))
		var taper := smoothstep(neck_start.x, throat.x, x)
		pw.append(lerpf(43.0 - corner, 34.0, taper))
		ph.append(lerpf(depth - corner, 34.0, taper))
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
	var cuts := [[Fuel.MAP_FACE,Vector3.UP,7.55,-Fuel.MAP_DEPTH,2.0]]
	for s in [-1,1]: cuts.append([Fuel.MAP_FACE+Vector3.RIGHT*s*Fuel.MAP_SCREW,Vector3.UP,2.45,-Fuel.MAP_TAP_DEPTH,0.0])
	for c in 4: cuts.append([Fuel.tip(c),Fuel.AXIS,7.55,0.5,29.0])
	for ear in TB_BOLTS:
		var p := TB_FACE + _basis_along(TB_DIR)*Vector3(ear.x,ear.y,0)
		cuts.append([p,TB_DIR,4.2,-60.0,TB_SOCKET])
	var frame := _basis_along(TB_DIR)
	cuts.append([TB_FACE+frame*TB_TAP,frame.y,3.1,-13.0,12.0])
	parts.append([Fuel.port_shell(shell,cuts), Transform3D.IDENTITY])
	parts.append_array(Fuel.mounts())
	parts.append_array(BlockHead.manifold_pads(true,false))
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
const TB_BOLTS := [Vector2(30.5,-25.5), Vector2(-30.5,25.5)]
# Axial stations relative to TB_FACE. The hose and spindle retain their datums.
const TB_SOCKET := -26.0
const TB_STOP := -42.0
const TB_TAP := Vector3(4,34,-49)
const TB_SOCKET_R := 33.6
const TB_RING_Z := -35.0
const TB_GASKET := 7.0
const TB_BOLT_SEAT := 32.0
const TB_BOLT_LENGTH := 90.0
const TB_PIVOT := 26.0
const TB_IDLE := Vector2(8.5,34)
const TB_TRAVEL := TB_DIR * 0.137


static func _throttle_piece(mesh: Mesh, pos: Vector3, rot := Basis.IDENTITY) -> Array:
	var frame := _basis_along(TB_DIR)
	return [mesh, Transform3D(frame * rot, (TB_FACE + frame * pos) * MeshKit.MM)]


## Owner s-l1200 and 21/07. The machined socket ends at an annular
## shoulder. Its two diagonal bosses continue back into the cast throat.
## Stock adapter 5045013AA, ring 5045020AA. Depths are photo fits.
static func throttle_socket() -> ArrayMesh:
	var parts := []
	var rim := MeshKit.circle(37.2,Vector2.ZERO,64)
	var holes := [MeshKit.circle(TB_SOCKET_R,Vector2.ZERO,80)]
	for ear in TB_BOLTS:
		rim.append_array(MeshKit.circle(9.4,ear,28))
		holes.append(MeshKit.circle(4.08,ear,24))
		var lug := PackedVector2Array([Vector2(0,-61),Vector2(7.2,-61),Vector2(9.4,TB_STOP),
			Vector2(4.08,TB_STOP),Vector2(4.08,-60),Vector2(0,-60)])
		parts.append(_throttle_piece(MeshKit.lathe(lug,24),Vector3(ear.x,ear.y,0),Basis(Vector3.RIGHT,PI/2)))
	rim=Geometry2D.convex_hull(rim)
	rim.resize(rim.size()-1)
	parts.append(_throttle_piece(BlockHead._drilled(rim,holes,TB_SOCKET-TB_STOP),
		Vector3.BACK*((TB_SOCKET+TB_STOP)*.5)))
	var lip := PackedVector2Array([Vector2(34,TB_STOP-4),Vector2(35.45,TB_STOP),
		Vector2(28.7,TB_STOP),Vector2(28.2,TB_STOP-.55),Vector2(28.2,TB_STOP-3),
		Vector2(34,TB_STOP-4)])
	parts.append(_throttle_piece(MeshKit.lathe(lip,64),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)))
	# The small hollow takeoff sits on the turn just behind the counterbore
	# (20/04, 20/07 and both loose manifold photographs).
	var fitting := PackedVector2Array([Vector2(2.85,-5),Vector2(6.2,-5),Vector2(6.2,0),
		Vector2(10.1,0),Vector2(9.45,2.6),Vector2(7.3,4),
		Vector2(6.6,5),Vector2(4.1,5),Vector2(4.1,23),Vector2(4.9,24),
		Vector2(4.9,25.6),Vector2(4.1,26.5),Vector2(2.85,26.5),Vector2(2.85,-5)])
	parts.append(_throttle_piece(MeshKit.lathe(fitting,32),TB_TAP))
	return MeshKit.merge(parts)


## Modern Performance stock 52 mm gasket, photo 2125_7747. One continuous
## keyhole with an offset square crown. Both sealing lands follow its outline.
enum Land { BODY, GASKET, TRANSFER, BACK }
static func _throttle_face(start:float, end:float, kind:Land) -> Array:
	var gasket := kind==Land.GASKET
	var r := S.THROTTLE_BODY_D * .5
	var edge := MeshKit.circle(31.0 if gasket else 32.4,Vector2.ZERO,80)
	var holes := [MeshKit.circle(r+(.2 if gasket else 0.0),Vector2.ZERO,80)]
	for ear in TB_BOLTS:
		edge.append_array(MeshKit.circle(8.8 if gasket else 9.5,ear,28))
		holes.append(MeshKit.circle(4.55 if gasket else 4.4,ear,24))
	edge=Geometry2D.convex_hull(edge)
	edge.resize(edge.size()-1)
	var crown := BlockHead._at(MeshKit.rounded_rect(34 if gasket else 36,36,1.8 if gasket else 3),
		Vector2(11,31.5))
	edge=Geometry2D.merge_polygons(edge,crown)[0]
	if gasket or kind==Land.TRANSFER:
		var key := BlockHead._at(MeshKit.rounded_rect(23.6 if gasket else 23,29,1.25),
			Vector2(9.7,28.5))
		holes[0]=Geometry2D.merge_polygons(holes[0],key)[0]
	elif kind==Land.BODY:
		holes.append(BlockHead._at(MeshKit.rounded_rect(20.4,7,3.35),TB_IDLE))
	return _throttle_piece(BlockHead._drilled(edge,holes,end-start),Vector3.BACK*((start+end)*.5))


## Separate stock aluminium spacer. The register enters the plenum, with
## the elastomer captured below its OD. The idle pocket opens at the opposite end.
static func throttle_adapter() -> ArrayMesh:
	var pieces := []
	var axis := Basis(Vector3.RIGHT,PI/2)
	var nose := PackedVector2Array([Vector2(28.2,TB_STOP+.5),Vector2(32.6,TB_STOP+.5),
		Vector2(33.35,TB_STOP+1.3),Vector2(33.35,TB_RING_Z-1.85),
		Vector2(30.8,TB_RING_Z-1.65),Vector2(30.8,TB_RING_Z+1.65),
		Vector2(33.35,TB_RING_Z+1.85),Vector2(33.35,TB_SOCKET),
		Vector2(26,TB_SOCKET),Vector2(28.2,TB_STOP+.5)])
	pieces.append(_throttle_piece(MeshKit.lathe(nose,80),Vector3.ZERO,axis))
	var edge := MeshKit.circle(35,Vector2.ZERO,80)
	var bores := [MeshKit.circle(26,Vector2.ZERO,80)]
	for ear in TB_BOLTS:
		edge.append_array(MeshKit.circle(9.1,ear,28))
		bores.append(MeshKit.circle(4.4,ear,24))
	edge=Geometry2D.convex_hull(edge)
	edge.resize(edge.size()-1)
	var step := -9.0
	pieces.append(_throttle_piece(BlockHead._drilled(edge,bores,step-TB_SOCKET),
		Vector3.BACK*((step+TB_SOCKET)*.5)))
	# Close the back of the pocket above the plenum-side circular port.
	pieces.append(_throttle_face(step,-5,Land.BACK))
	pieces.append(_throttle_face(-5,TB_GASKET,Land.TRANSFER))
	return MeshKit.merge(pieces)


static func throttle_ring() -> ArrayMesh:
	var section := MeshKit.circle(1.4,Vector2(TB_SOCKET_R-1.4,TB_RING_Z),20)
	section.append(section[0])
	return MeshKit.merge([_throttle_piece(MeshKit.lathe(section,80),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2))])



static func throttle_body() -> ArrayMesh:
	var r := S.THROTTLE_BODY_D * 0.5
	var cast := [_throttle_face(8,17,Land.BODY)]
	# The two deep mounting bosses carry the flange heads alongside the inlet.
	for p in TB_BOLTS:
		var boss := PackedVector2Array([Vector2(4.4,17),Vector2(9,17),Vector2(8.7,TB_BOLT_SEAT-1.2),
			Vector2(8.1,TB_BOLT_SEAT),Vector2(4.4,TB_BOLT_SEAT),Vector2(4.4,17)])
		cast.append(_throttle_piece(MeshKit.lathe(boss,32),Vector3(p.x,p.y,0),Basis(Vector3.RIGHT,PI/2)))
	# The prebuilt casting contains a transverse through-bore, an idle
	# passage from the upright nipple through the motor seat to the slot,
	# and the vacuum takeoff. Keep the spun bead analytic for the hose.
	var wall := PackedVector2Array([Vector2(r,33),Vector2(31.85,33),
		Vector2(31,35),Vector2(31,46),Vector2(TB_BEAD_R,49),
		Vector2(TB_BEAD_R,52),Vector2(33,TB_LENGTH),Vector2(27.5,TB_LENGTH),
		Vector2(27.4,53),Vector2(r,33)])
	cast.append(_throttle_piece(MeshKit.lathe(wall,80),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)))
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
		# Catalog 6501690. Two M8 x 90 flange bolts, through the body and spacer.
		var bolt := PackedVector2Array([Vector2(0,-TB_BOLT_LENGTH),Vector2(3.2,-TB_BOLT_LENGTH),
			Vector2(3.9,1-TB_BOLT_LENGTH),Vector2(3.9,0),Vector2(7.3,0),Vector2(7.3,1.4),
			Vector2(6.8,1.9),Vector2(0,1.9)])
		steel.append(_throttle_piece(MeshKit.lathe(bolt,24),foot+Vector3.BACK*TB_BOLT_SEAT,along))
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(6.4,5),6,false),
			foot+Vector3.BACK*(TB_BOLT_SEAT+4.2),along))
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
	var centre := Vector3(0,52,31)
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
	var lug := Vector2(-11,-8.5)
	var perimeter := MeshKit.circle(13.55,Vector2.ZERO,36)
	perimeter.append_array(MeshKit.circle(5.3,lug,20))
	perimeter = Geometry2D.convex_hull(perimeter)
	perimeter.resize(perimeter.size()-1)
	var flange := BlockHead._drilled(perimeter,[MeshKit.circle(12.95,Vector2.ZERO,36),MeshKit.circle(2.6,lug,20)],3.8)
	motor.append(_throttle_piece(flange,centre+Vector3.RIGHT*21,yz))
	for row in [[2.05,13,16.5,16],[4.2,1.1,23.5,24],[3.5,3,25.4,6]]:
		motor.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(row[0],row[1]),row[3],false),
			Vector3(row[2],43.5,42),across))
	connector.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(7,5),28),
		centre+Vector3.RIGHT*41,across))
	# The two-terminal solenoid plug turns at right angles to the motor.
	for base in [Vector3(45,-7,25),Vector3(39.5,52,24)]:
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
	# PL 14-49 Fig. 69. The cable runs tangent to the lower groove.
	var strap := PackedVector2Array([Vector2(-5,12),Vector2(-4,16),Vector2(4,17),
		Vector2(14,9),Vector2(46,-6),Vector2(46,-22),Vector2(30,-22),
		Vector2(13,-17),Vector2(-3,-17),Vector2(-5,-13),Vector2(-4,-9),
		Vector2(9,-6),Vector2(9,6),Vector2(-4,9)])
	var drills := [MeshKit.circle(3,Vector2(0,12),16),MeshKit.circle(3,Vector2(0,-12),16)]
	steel.append(_throttle_piece(BlockHead._drilled(strap,drills,3),Vector3(-39.2,0,21),yz))
	for y in [-12,12]:
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(2.6,5),18),Vector3(-39,y,21),across))
		steel.append(_throttle_piece(MeshKit.lathe(RotatingParts._cyl_profile(4,3.5),6,false),
			Vector3(-42.4,y,21),across))
	var ferrule := Vector3(CAM_X,-CABLE_R,-24)
	steel.append(_throttle_piece(BlockHead._drilled(MeshKit.rounded_rect(34,18,3),
		[MeshKit.circle(4.6,Vector2(-8,0))],3),ferrule+Vector3.RIGHT*8))
	plastic.append(_throttle_piece(MeshKit.lathe(PackedVector2Array([Vector2(1.3,-19),
		Vector2(4,-19),Vector2(5,-8),Vector2(7,-7),Vector2(7,-2),Vector2(4,-1.5),
		Vector2(4,1.5),Vector2(5,4),Vector2(1.3,4),Vector2(1.3,-19)]),24),ferrule,along))
	var hub := PackedVector2Array([Vector2(3.82,-58),Vector2(7.55,-58),
		Vector2(7.55,-39),Vector2(7,-38),Vector2(3.82,-38),Vector2(3.82,-58)])
	var sleeve := _throttle_piece(MeshKit.lathe(hub,32),Vector3(0,0,TB_PIVOT),across)
	return {"motor":MeshKit.merge(motor),"connector":MeshKit.merge(connector),
		"spacer":throttle_adapter(),"ring":throttle_ring(),
		"gasket":MeshKit.merge([_throttle_face(TB_GASKET,8,Land.GASKET)]),
		"steel":MeshKit.merge(steel),"plastic":MeshKit.merge(plastic),"sleeve":MeshKit.merge([sleeve])}


## The shaft, lever and screws turn with the blade about local X.
static func throttle_plate() -> ArrayMesh:
	var r := S.THROTTLE_BODY_D * 0.5 - 0.22
	var plate := PackedVector2Array([Vector2(0,-0.7),Vector2(r,-0.7),
		Vector2(r,0.7),Vector2(0,0.7)])
	return MeshKit.merge([[MeshKit.lathe(plate,56,false),Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3.ZERO)]])


## PL Fig. 69, stock 21/06 and 09 and owner's 9564/9566. Moulded sector
## with two cheeks, a recessed track, stop ear and open barrel seat. Cam
## coordinates are (-Z,Y) about the spindle, before the factory mirror.
const CAM_X := -63.0
const CABLE_R := 18.15
const BARREL_ANGLE := 134.0
const RETURN_STEPS := 6


static func throttle_linkage() -> ArrayMesh:
	var yz := RotatingParts.yz_plane()
	var barrel := Vector2.from_angle(deg_to_rad(BARREL_ANGLE))*15.8
	var parts := []
	for layer in [-1,0,1]:
		var cheek:bool = layer!=0
		var radius := 20.5 if cheek else 17.04
		var edge := PackedVector2Array()
		for j in 53:
			edge.append(Vector2.from_angle(deg_to_rad(59.0+j*244.0/52))*radius)
		# Flattened, stepped side opposite the wrap. The lower ear
		# provides the stop and the inner spring leg's purchase.
		edge.append_array(MeshKit.circle(4.35 if cheek else 3.9,Vector2(11,-11.9),24))
		edge.append_array(MeshKit.circle(4.6,Vector2(11,12.4),24))
		edge=Geometry2D.convex_hull(edge)
		edge.resize(edge.size()-1)
		var slot := MeshKit.circle(3.05,barrel,32)
		var mouth := BlockHead._at(MeshKit.rounded_rect(4.1,12,1),barrel+Vector2(-1,5))
		slot=Geometry2D.merge_polygons(slot,mouth)[0]
		edge=Geometry2D.clip_polygons(edge,slot)[0]
		var scallop := BlockHead._at(MeshKit.rounded_rect(12,15,4),Vector2(18,0))
		edge=Geometry2D.clip_polygons(edge,scallop)[0]
		var holes := [MeshKit.circle(3.95),MeshKit.circle(4.8,Vector2(-.5,-10.3),28),
			MeshKit.circle(2.2,Vector2(11,-11.9),20),MeshKit.circle(2.05,Vector2(11,12.4),20)]
		var plate := BlockHead._drilled(edge,holes,3.1 if cheek else 3.0)
		parts.append([plate,Transform3D(yz,Vector3.RIGHT*(CAM_X+layer*3.05)*MeshKit.MM)])
	# Raised edge and moulded eyelets on the outer cheek (Fig. 69).
	var face := Transform3D(yz,Vector3.RIGHT*(CAM_X-5.0)*MeshKit.MM)
	var rib := MeshKit.circle(19.8,Vector2.ZERO,40,deg_to_rad(147),deg_to_rad(296))
	var inner := MeshKit.circle(18.35,Vector2.ZERO,40,deg_to_rad(147),deg_to_rad(296))
	inner.reverse()
	rib.append_array(inner)
	parts.append([MeshKit.extrude(rib,.8),face])
	for eye in [Vector2(11,12.4),Vector2(11,-11.9)]:
		var bead := MeshKit.frame_plate(MeshKit.circle(3.7),MeshKit.circle(2.3),.8)
		parts.append([bead,face.translated_local(Vector3(eye.x,eye.y,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func throttle_shaft() -> ArrayMesh:
	var across := RotatingParts.y_to_x()
	var parts := []
	var b := Vector2.from_angle(deg_to_rad(BARREL_ANGLE))*15.8
	for pin in [[3.65,110,-15,0,0],[5.4,1.2,-68.2,0,0],[2.78,10.2,CAM_X,b.y,-b.x],
			[1.95,10.4,CAM_X,-11.9,-11]]:
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(pin[0],pin[1]),28),
			Transform3D(across,Vector3(pin[2],pin[3],pin[4])*MeshKit.MM)])
	return MeshKit.merge(parts)


## At full travel the wire unwraps through 90 degrees and the return
## spring winds a quarter turn. Interpolate prebuilt 15-degree poses to
## keep both anchors fixed without regenerating tubes every frame.
static func _return_pose(angle:float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire := PackedVector3Array([Vector3(CAM_X,-CABLE_R,-68)])
	var stop := deg_to_rad(BARREL_ANGLE)+angle
	for i in 33:
		var a := lerpf(1.5*PI,stop,float(i)/32)
		wire.append(Vector3(CAM_X,CABLE_R*sin(a),-CABLE_R*cos(a)))
	wire.append(Vector3(CAM_X,15.8*sin(stop),-15.8*cos(stop)))
	MeshKit.tube(wire,.78,10,true,st)
	var coil := PackedVector3Array([Vector3(-40.5,-8,-13),Vector3(-45.5,-8,-12)])
	for i in 121:
		var t := float(i)/120
		var a := -PI*.5+(TAU*5+angle)*t
		coil.append(Vector3(-45.5-11.65*t,9.35*sin(a),-9.35*cos(a)))
	for p in [Vector3(-57.15,-10,-9),Vector3(-57.15,-10.35,-11)]:
		coil.append(p.rotated(Vector3.RIGHT,angle))
	MeshKit.tube(coil,1.0,10,true,st)
	st.generate_normals()
	return st.commit_to_arrays()


static func throttle_return() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses := []
	for i in range(1,RETURN_STEPS+1):
		mesh.add_blend_shape("Pull%d"%i)
		poses.append(_return_pose(PI*.5*i/RETURN_STEPS))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_return_pose(0),poses)
	return mesh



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
		pts.append(TB_FACE+TB_DIR*TB_STOP)
		pts.append(_plenum_center(180))
		pts.append(_plenum_center(RotatingParts.cyl_x(c)))
		var rp := runner_path(c)
		rp.reverse()
		pts.append_array(rp)
		out["intake_%d" % (c + 1)] = TurboParts._curve(pts)
	var bypass := PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP,
		TurboParts.SURGE_SEAT - TurboParts.SURGE_NORMAL * 10.0, TurboParts.compressor_inlet() - Vector3(20.0, 0, 0)])
	out["bypass"] = TurboParts._curve(bypass)
	return out
