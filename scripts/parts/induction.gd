## Intake side (front of the car, -Z): air filter box, compressor inlet pipe, hot charge pipe down
## to the front-mount intercooler (tube-and-fin core, cast end tanks), cold charge pipe up to the 52 mm
## throttle body, plenum and four runners into the head. mm.
class_name InductionParts

const S = preload("res://scripts/engine_specs.gd")

const Fuel = preload("res://scripts/parts/fuel_system.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")
## Registered Cylinder_Head scan. The flat intake land peaks at -94.0
## to -94.1 mm. The oval centre excludes the raised injector notch.
const HEAD_FACE_Z := -94.05
const PORT_Y := 288.0
const PLENUM_Y := 154.0
const PLENUM_Z := -238.0
const PLENUM_X0 := -180.0
# Fit the front mount below the lower radiator tank and its isolators.
# The molded charge hoses use the neck datums at the new position.
const IC_CENTER := Vector3(0, -206.0, -506.0)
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
## 2004 PL owner's manual p.133, refs/00-engine-bay/05,09 and 31-airbox/08.
## Installed fit in engine mm. The stepped rear edge nests directly ahead
## of the battery and PDC. The clean-side elbow stays inboard of the tray.
const AIRBOX := Vector3(584,326,-278)
const AIRBOX_SEAM_Y := AIRBOX.y + 47.0
const INLET_CUFF_START := AIRBOX + Vector3(-209.0, 31.0, 47.0)
const INLET_CUFF_LENGTH := 24.0
const INLET_CUFF_R := 38.0
const BREATHER_NIPPLE := INLET_CUFF_START + Vector3(0.0, -12.0, 63.0)


static func runner_path(c: int) -> PackedVector3Array:
	var cx := RotatingParts.cyl_x(c)
	return MeshKit.spline(PackedVector3Array([
		Vector3(cx, PORT_Y, HEAD_FACE_Z),
		Vector3(cx, PORT_Y, HEAD_FACE_Z - 12.0),
		Vector3(cx, PORT_Y, -124),
		Vector3(cx, 287.8, -137),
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


## Closed sections of the cast foot. The top follows the elbow and the
## inboard cheek rolls under the overhang into the runner sidewall.
static func _rail_web(path: PackedVector3Array, width: PackedFloat32Array,
		height: PackedFloat32Array, shape: PackedFloat32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := Vector3.LEFT*signf(path[0].x)
	var offset := absf(path[0].x)-Fuel.EAR_X
	var prev := PackedVector3Array()
	for i in path.size()-1:
		var tangent := (path[i+1]-path[maxi(i-1,0)]).normalized()
		var up := Vector3.RIGHT.cross(tangent)
		var radius := height[i]*pow(1.0-pow((offset-10.5)/width[i],shape[i]),1.0/shape[i])
		var roof := path[i]+up*radius
		var d := -roof.z
		var crown := roof.y+4.6+12.2*smoothstep(107,149,d)*(1.0-smoothstep(160,188,d))
		var toe := smoothstep(192,210,d)
		var lip := offset+10.6-toe
		var root := width[i]-1.6
		var low := roof.y-11.0
		# Root lands inside the casting at both corners. Keep the
		# exposed toe square and soften the arrises along the crown.
		var section := PackedVector2Array([
			Vector2(offset-12,roof.y-1),Vector2(offset-10.6,crown-1.4),
			Vector2(offset-10.15,crown-.4),Vector2(offset-9.1,crown),
			Vector2(lip-1.4,crown),Vector2(lip-.4,crown-.4),
			Vector2(lip,crown-1.4),Vector2(lip,roof.y-1.8),
			Vector2(lip-.7,roof.y-3.2),Vector2(root+4,roof.y-5.3),
			Vector2(root+2,roof.y-7.4),Vector2(root,low)])
		var ring := PackedVector3Array()
		for pt in section:
			ring.append(Vector3(roof.x,pt.y,roof.z)+across*pt.x)
		if not prev.is_empty(): BlockHead._strip(st,prev,ring)
		if prev.is_empty() or d>=208:
			st.set_smooth_group(-1)
			var indices := Geometry2D.triangulate_polygon(section)
			if prev.is_empty(): indices.reverse()
			for j in indices: st.add_vertex(ring[j]*MeshKit.MM)
			st.set_smooth_group(0)
		if d>=208: break
		prev = ring
	return MeshKit._finish(st)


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
			parts.append(Fuel.piece(_rail_web(path,width,height,shape)))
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
		foot.append(Vector2(d,base.y-1.5-13.0*(1.0-smoothstep(12-HEAD_FACE_Z,198,d))))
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
	cuts.append([TB_FACE+frame*PCV_ROOT,pcv_axis(),3.1,-26.0,12.0])
	parts.append([Fuel.port_shell(shell,cuts), Transform3D.IDENTITY])
	parts.append_array(Fuel.mounts())
	# PL 9-155 Fig. 124. The cast lug stays with the plenum on removal.
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	parts.append([Supports.intake_lug()])
	parts.append_array(BlockHead.manifold_pads(true,false))
	return MeshKit.merge(parts)


## PL 9-155, bare intake photo and the five drilled lands in the registered
## head. Modern Performance 220249-KIT confirms the shared M8 thread.
## Shank reach follows the interchangeable 30 mm bolt, not a hole-depth spec.
static func intake_manifold_bolts() -> ArrayMesh:
	var bolt := FlangeBolt.make(8,1.25,30,6,8.4)
	var parts := []
	for pt:Vector2 in BlockHead.mount_pattern(true):
		var seat := Vector3(pt.x,PORT_Y+pt.y,HEAD_FACE_Z-12)
		parts.append(FlangeBolt.place(bolt,seat,Vector3.FORWARD))
	return MeshKit.merge(parts)


## Cover breather joins the filtered clean-air inlet hose. Neon cover reference
## refs/06-cam-cover/05.jpg and installed engine photos.
static func breather_path() -> PackedVector3Array:
	# Run inside the air duct on the head side, then turn below the elbow.
	# Both straight ends overlap their hose tails.
	var p := Vector3((BlockHead.BLOCK_LEN-24)*.5+26,BlockHead.HEAD_TOP+BlockHead.BREATHER_Y,-66)
	var hose := PackedVector3Array([p-Vector3.RIGHT*11,p])
	MeshKit.append_bend(hose,p+Vector3.RIGHT*42,Vector3(274,388,-96),Vector3(285,366,-118))
	MeshKit.append_bend(hose,Vector3(296,344,-140),Vector3(308,341,-136),Vector3(330,343,-136))
	MeshKit.append_bend(hose,Vector3(352,345,-136),BREATHER_NIPPLE+Vector3.BACK*34,BREATHER_NIPPLE)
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
const TB_TAP := Vector3(4,35,-17.5)
const PCV_ROOT := Vector3(3,-46,-46)
const TAKEOFF_LENGTH := 26.5
const TB_SOCKET_R := 33.6
const TB_RING_Z := -35.0
const TB_GASKET := 7.0
const TB_BOLT_SEAT := 32.0
const TB_BOLT_LENGTH := 90.0
const TB_PIVOT := 26.0
const TB_IDLE := Vector2(8.5,34)
const TB_TRAVEL := TB_DIR * 0.137
const COOLER_TRAVEL := Vector3(.225,-.16,-.22)


static func _throttle_piece(mesh: Mesh, pos: Vector3, rot := Basis.IDENTITY) -> Array:
	var frame := _basis_along(TB_DIR)
	return [mesh, Transform3D(frame * rot, (TB_FACE + frame * pos) * MeshKit.MM)]


static func pcv_axis() -> Vector3:
	return -_basis_along(TB_DIR).y


static func pcv_tap() -> Vector3:
	return TB_FACE+_basis_along(TB_DIR)*PCV_ROOT+pcv_axis()*TAKEOFF_LENGTH


## Owner s-l1200 and 21/07. The machined socket ends at an annular
## shoulder. Its two diagonal bosses continue back into the cast throat.
## Stock adapter 5045013AA, ring 5045020AA. Depths are photo fits.
static func throttle_socket() -> ArrayMesh:
	var parts := []
	var rim := MeshKit.circle(37.2,Vector2.ZERO,64)
	var holes := [MeshKit.circle(TB_SOCKET_R,Vector2.ZERO,80)]
	for ear in TB_BOLTS:
		rim.append_array(MeshKit.circle(9.4,ear,28))
		# Allow for faceting and the engine's triangle-query precision.
		holes.append(MeshKit.circle(4.24,ear,24))
		var lug := PackedVector2Array([Vector2(0,-61),Vector2(7.2,-61),Vector2(9.4,TB_STOP),
			Vector2(4.24,TB_STOP),Vector2(4.24,-60),Vector2(0,-60)])
		parts.append(_throttle_piece(MeshKit.lathe(lug,24),Vector3(ear.x,ear.y,0),Basis(Vector3.RIGHT,PI/2)))
	rim=Geometry2D.convex_hull(rim)
	rim.resize(rim.size()-1)
	parts.append(_throttle_piece(BlockHead._drilled(rim,holes,TB_SOCKET-TB_STOP),
		Vector3.BACK*((TB_SOCKET+TB_STOP)*.5)))
	var lip := PackedVector2Array([Vector2(34,TB_STOP-4),Vector2(35.45,TB_STOP),
		Vector2(28.7,TB_STOP),Vector2(28.2,TB_STOP-.55),Vector2(28.2,TB_STOP-3),
		Vector2(34,TB_STOP-4)])
	parts.append(_throttle_piece(MeshKit.lathe(lip,64),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)))
	# The rigid PCV tube meets this neck just behind the machined land.
	# Clocking and projection fitted to 20/04 and the lower hose clearance.
	var support := MeshKit.merge(parts)
	var root := TB_FACE+_basis_along(TB_DIR)*PCV_ROOT
	support = Fuel.port_shell(support,[[root,pcv_axis(),3.1,-26,12]])
	return MeshKit.merge([[support,Transform3D.IDENTITY],
		_throttle_piece(_vacuum_tail(true),PCV_ROOT,Basis(Vector3.RIGHT,PI))])


## PL 14 Fig. 27, 8107b412 and 21/07. Separate post-blade connections.
static func _vacuum_tail(lower := false) -> ArrayMesh:
	var depth := -17.0 if lower else -9.0
	var fitting := PackedVector2Array([Vector2(2.85,depth),Vector2(5,depth),Vector2(6.2,0),
		Vector2(7.5,0),Vector2(7.2,2.6),Vector2(6.6,4),Vector2(5,5),
		Vector2(4.1,5),Vector2(4.1,23),Vector2(4.9,24),Vector2(4.9,25.6),
		Vector2(4.1,TAKEOFF_LENGTH),Vector2(2.85,TAKEOFF_LENGTH),Vector2(2.85,depth)])
	return MeshKit.lathe(fitting,32)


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
	var neck := BlockHead._drilled(edge,bores,step-TB_SOCKET)
	# 8107b412 shows the purge feed entering the top of the adapter. Drill
	# through both its outside and inside walls before attaching the tube.
	var mid := (step+TB_SOCKET)*.5
	var port := TB_TAP-Vector3.BACK*mid
	pieces.append(_throttle_piece(Fuel.port_shell(neck,[[port,Vector3.UP,2.96,-14,4]]),
		Vector3.BACK*mid))
	pieces.append(_throttle_piece(_vacuum_tail(),TB_TAP))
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
	# with the spun charge-hose bead added here.
	var wall := PackedVector2Array([Vector2(r,33),Vector2(31.85,33),
		Vector2(31,35),Vector2(31,46),Vector2(TB_BEAD_R,49),
		Vector2(TB_BEAD_R,52),Vector2(33,TB_LENGTH),Vector2(27.5,TB_LENGTH),
		Vector2(27.4,53),Vector2(r,33)])
	cast.append(_throttle_piece(MeshKit.lathe(wall,80),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)))
	var body := preload("res://assets/throttle.res").duplicate() as ArrayMesh
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,MeshKit.merge(cast).surface_get_arrays(0))
	return body


## Initial cold-hose release, before the manifold starts lifting. The
## throttle branch uses this trajectory to keep both pigtails attached.
static func early_intake(t:float) -> Vector3:
	return (COOLER_TRAVEL-TB_DIR*.2882)*t


## PL Powertrain Diagnostics 361, 373. Shared sensor and harness datums,
## in build mm. +Z leaves the socket, +Y points at the latch. Looking into
## the harness with the latch up, cavity 1 is left on TPS and right on IAC.
static func throttle_port(idle:bool) -> Transform3D:
	var b := _basis_along(TB_DIR)
	var origin := Vector3(39.5,52,24) if idle else Vector3(45,-7,25)
	var turn := Basis(Vector3.UP,PI/2) if idle else Basis.IDENTITY
	return Transform3D(b*turn*RotatingParts.yz_plane(),TB_FACE+b*origin)


static func throttle_pins(idle:bool) -> Array:
	if idle: return [Vector2(2.4,1.3),Vector2(-2.4,1.3)]
	return [Vector2(-4,0),Vector2.ZERO,Vector2(4,0)]


static func throttle_fittings() -> Dictionary:
	var steel := []
	var plastic := []
	var across := RotatingParts.y_to_x()
	var along := Basis(Vector3.RIGHT,PI/2)
	# EDV throttle body plate, item 9. Both 6501690 flange bolts pass
	# through the spacer and engage the intake casting on 1.25 mm pitch.
	var mount := FlangeBolt.make(8,1.25,TB_BOLT_LENGTH,6.7,7.6)
	for p in TB_BOLTS:
		steel.append(_throttle_piece(mount,Vector3(p.x,p.y,TB_BOLT_SEAT),Basis(Vector3.RIGHT,-PI/2)))
	# TPS with fasteners, stepped connector shrouds and recessed pin sockets.
	var tps_pins := []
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
	for idle in [false,true]:
		var shroud := connector if idle else plastic
		var pins := motor if idle else tps_pins
		var port := throttle_port(idle)
		var shell := MeshKit.rounded_rect(15.5 if idle else 18,13,3)
		var socket := MeshKit.rounded_rect(11.5 if idle else 14,9,2)
		shroud.append(Fuel.piece(MeshKit.extrude(shell,12),port*Vector3(0,0,4),port.basis))
		shroud.append(Fuel.piece(MeshKit.frame_plate(shell,socket,11),port*Vector3(0,0,15.5),port.basis))
		shroud.append(Fuel.plate(7,3,1,6,port*Vector3(0,7,15),port.basis))
		for pin in throttle_pins(idle):
			pins.append(Fuel.piece(MeshKit.box(Vector3(1.4,.9,7)),
				port*Vector3(pin.x,pin.y,13),port.basis))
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
	var cable_boot := _throttle_piece(MeshKit.lathe(PackedVector2Array([Vector2(1.3,-19),
		Vector2(4,-19),Vector2(5,-8),Vector2(7,-7),Vector2(7,-2),Vector2(4,-1.5),
		Vector2(4,1.5),Vector2(5,4),Vector2(1.3,4),Vector2(1.3,-19)]),24),ferrule,along)
	var hub := PackedVector2Array([Vector2(3.82,-58),Vector2(7.55,-58),
		Vector2(7.55,-39),Vector2(7,-38),Vector2(3.82,-38),Vector2(3.82,-58)])
	var sleeve := _throttle_piece(MeshKit.lathe(hub,32),Vector3(0,0,TB_PIVOT),across)
	return {"motor":MeshKit.merge(motor),"connector":MeshKit.merge(connector),
		"cable_boot":MeshKit.merge([cable_boot]),"tps_pins":MeshKit.merge(tps_pins),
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


const IC_LEVELS := [49.0,-9.0]
const IC_SLOT := 72.0
const IC_WEB_Z := S.INTERCOOLER_CORE.z*.5-4


## PL 11-11 Fig. 18, 2004 EDV charge air cooler list. Four 6506217AA
## studs and four 6503102 M6 x 1 nuts with captive coned washers.
## The supporting body rail is outside this model. Stud reach is estimated.
static func _cooler_seats() -> PackedVector3Array:
	var seats := PackedVector3Array()
	for sx in [-1,1]:
		for level in IC_LEVELS:
			seats.append(IC_CENTER+Vector3(sx*(S.INTERCOOLER_CORE.x*.5+IC_SLOT),level,IC_WEB_Z-2.5))
	return seats


static func intercooler_nut_tips() -> PackedVector3Array:
	var tips := _cooler_seats()
	for i in tips.size(): tips[i]+=Vector3(4.2,0,-7.2)
	return tips


static func intercooler_stud_tips() -> PackedVector3Array:
	var tips := _cooler_seats()
	for i in tips.size(): tips[i]+=Vector3.FORWARD*11
	return tips


static func stud_m6() -> ArrayMesh:
	var stem := MeshKit.lathe(PackedVector2Array([Vector2(0,-16),Vector2(3,-16),
		Vector2(3,-2),Vector2(2.46,-1.5),Vector2(0,-1.5)]),16)
	var end := MeshKit.lathe(PackedVector2Array([Vector2(0,11),Vector2(2.46,11),
		Vector2(2.46,10.9),Vector2(0,10.9)]),16)
	return MeshKit.merge([[stem],[FlangeBolt.thread(3,1,-1.5,11,16)],[end]])


static func washer_nut_m6(coned:bool) -> ArrayMesh:
	var washer := MeshKit.lathe(PackedVector2Array([Vector2(3.1,0.8 if coned else 0),
		Vector2(7.8,0),Vector2(8.1,.25),Vector2(8.1,1.1),Vector2(5.6,1.85),
		Vector2(3.1,1.85),Vector2(3.1,.8 if coned else 0)]),24)
	var nut := BlockHead._drilled(BlockHead._flange_boundary(MeshKit.circle(5.78,Vector2.ZERO,6)),
		[MeshKit.circle(3.12)],5.35)
	return MeshKit.merge([[washer],Fuel.piece(nut,Vector3.UP*4.525,Fuel.FLAT)])


static func intercooler_studs() -> ArrayMesh:
	var parts := []
	var stud := stud_m6()
	for p in _cooler_seats():
		parts.append(Fuel.piece(stud,p,Fuel.aim(Vector3.FORWARD)))
	return MeshKit.merge(parts)


static func intercooler_nuts() -> ArrayMesh:
	var parts := []
	var nut := washer_nut_m6(true)
	for p in _cooler_seats():
		parts.append(Fuel.piece(nut,p,Fuel.aim(Vector3.FORWARD)))
	return MeshKit.merge(parts)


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
		var web_z := IC_WEB_Z
		for level in IC_LEVELS:
			var tab := PackedVector2Array([Vector2(40,-15),Vector2(81,-15),
				Vector2(83,-13),Vector2(83,-5),Vector2(IC_SLOT,-5)])
			for i in range(1,9):
				var a := -PI/2 - i*PI/8
				tab.append(Vector2(IC_SLOT + 5*cos(a),5*sin(a)))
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


## Installed underside ref 30/00 places the pipe on the sump side of
## both collar studs. Reuse the straight run for the welded tabs.
const HOT_RUN_X := 150.0
const HOT_RUN_Y := -181.0
const HOT_RADIUS := 28.0

## FSM Figs. 11, 15 and 16 and stock pipe 05290252AE (refs/30/02, 06).
## The drop stays behind the flywheel, with the fore-aft leg passing under
## the clutch envelope. The separate timing-side rubber hose meets the cooler.
static func _hot_pipe_sections() -> Array[PackedVector3Array]:
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var neck := ic_neck(-1.0)
	var cross_start := Vector3(77.0, -181.0, -229.0)
	var join := Vector3(-226.0, -165.0, -294.0)
	var cross_axis := (join - cross_start).normalized()
	var tube := PackedVector3Array([mouth + axis * 17.0, mouth + axis * 38.0])
	var drop := Vector3(180.0, -106.0, 332.0)
	var drop_axis := Vector3(-.36, -.72, -.59).normalized()
	MeshKit.append_bend(tube, tube[-1] + axis * 126.0, drop - drop_axis * 109.0, drop)
	var heel := Vector3(HOT_RUN_X, HOT_RUN_Y, 155.0)
	var under := Vector3(HOT_RUN_X, HOT_RUN_Y, -143.0)
	MeshKit.append_bend(tube, drop + drop_axis * 72.0, heel + Vector3.BACK * 71.0, heel)
	tube.append(under)
	MeshKit.append_bend(tube, under + Vector3.FORWARD * 66.0, cross_start - cross_axis * 66.0, cross_start)
	tube.append(join)
	# PL 11-10 Fig. 16, refs/30/00,02. Carry the rigid pipe axis
	# through the socket and the full band before starting the bend.
	var hose := PackedVector3Array([join,join+cross_axis*17,join+cross_axis*24])
	var cooler_straight := neck + Vector3.BACK * 25.0
	MeshKit.append_bend(hose, join + cross_axis * 59.0, cooler_straight + Vector3.BACK * 32.0, cooler_straight)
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
	return MeshKit.spline(PackedVector3Array([AIRBOX + Vector3(-82,-31,14),
		AIRBOX + Vector3(-86,-31,31), AIRBOX + Vector3(-106,-29,45),
		cuff + Vector3(65,-53,0), cuff + Vector3(20,-32,0),
		cuff - Vector3.UP * 12.0, cuff + Vector3.UP * 23.0]), 8)


## The hose fits over the upright spigot, rises past the lid, then turns rearward.
static func inlet_pipe_path() -> PackedVector3Array:
	var eye := TurboParts.compressor_inlet()
	var cuff_end := INLET_CUFF_START + Vector3.UP * INLET_CUFF_LENGTH
	var path := PackedVector3Array([INLET_CUFF_START])
	path.append_array(MeshKit.spline(PackedVector3Array([cuff_end,
		cuff_end + Vector3.UP * 20.0, cuff_end + Vector3(-4.0, 39.0, 35.0),
		cuff_end + Vector3(-9.0, 46.0, 109.0), Vector3(369,405,3),
		Vector3(eye.x + 110.0, eye.y + 10.0, 120.0), Vector3(eye.x + 90.0, eye.y, eye.z - 20.0),
		eye + Vector3(36.0, 0, 0)]), 8))
	path.append(eye - Vector3.RIGHT * CHARGE_CUFF_OVERLAP)
	return path


## Stock black hot pipe and moulded cold hose (refs/30-charge-pipes/02, 06, 08).
static func charge_pipes(hot: bool) -> ArrayMesh:
	if hot:
		var path := _hot_pipe_sections()[0]
		path.append(path[-1] + (path[-1] - path[-2]).normalized() * 14.0)
		return MeshKit.tube(path, HOT_RADIUS, 32, false)
	var side := _basis_along(COLD_INSERT_AXIS).x
	var hose := _charge_hose(cold_pipe_path(),31.0,IC_NECK_BEAD_R+3.0,TB_BEAD_R+3.0)
	return Fuel.port_shell(hose,[[cold_iat(),side,6.75,-7,6],[cold_tap(),side,1.65,-7,6]])


## Figs. 15 and 27, 30/08. The pressure port is below the temperature probe.
static func cold_tap() -> Vector3:
	return COLD_INSERT_START+COLD_INSERT_AXIS.normalized()*20+_basis_along(COLD_INSERT_AXIS).x*31


static func cold_iat() -> Vector3:
	return COLD_INSERT_START+COLD_INSERT_AXIS.normalized()*41+_basis_along(COLD_INSERT_AXIS).x*31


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
	var tap := vent_tap()
	var body := Fuel.port_shell(MeshKit.tube(path,radii,32,false),[[tap,Vector3.RIGHT,2,-7,6]])
	var lip := MeshKit.lathe(PackedVector2Array([Vector2(34.0, 0.0), Vector2(INLET_CUFF_R, 0.0)]), 32)
	var cuff_xf := Transform3D(Basis(), INLET_CUFF_START * MeshKit.MM)
	var nipple := Fuel.turn([[2,-5],[5,-5],[5,4],[3.4,6],[3.4,15],[4,16],[3.2,18],[2,18],[2,-5]],
		tap,Basis(Vector3.BACK,-PI/2),20)
	return MeshKit.merge([[body, Transform3D.IDENTITY], [lip, cuff_xf],nipple])


## Clean-air vent line on the outboard side of the turbo inlet, K&N 57-1535 step 11.
static func vent_tap() -> Vector3:
	var path := inlet_pipe_path()
	return path[25]+Vector3.RIGHT*36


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


## PL/SRT-4 11-10 Figs. 15 & 16, refs/30/02. The compressor end stays on
## the lower pipe as it drops off the two collar studs. Let the short rubber
## sleeve bend between the clamp and pipe lip without shearing either seat.
const CUFF_FLEX := .010
const CUFF_SIDE := Vector3(0,TurboParts.COMPRESSOR_OUTLET_AXIS.z,-TurboParts.COMPRESSOR_OUTLET_AXIS.y)
const ELBOW_FLEX := .022

static func outlet_cuff() -> ArrayMesh:
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var r := TurboParts.COMPRESSOR_OUTLET_BEAD_R+3.0
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for d:float in [-CHARGE_CUFF_OVERLAP,-3,2,7,12,17,25]:
		path.append(mouth+axis*d)
		radii.append(lerpf(r,28.5,maxf(0,(d-7)/18)))
	return _flex_end(MeshKit.tube(path,radii,32,false),axis,mouth-axis*3,20,CUFF_SIDE*CUFF_FLEX)


## Offset the free end as a unit up to the end of the band. Smooth the
## transition in rubber only. Apply the inverse transpose of that local
## deformation to each normal. Distances in mm, display shift in metres.
static func _flex_end(part:ArrayMesh,axis:Vector3,edge:Vector3,length_mm:float,shift:Vector3) -> ArrayMesh:
	var home := part.surface_get_arrays(0)
	var bent := home.duplicate()
	var verts:PackedVector3Array = home[Mesh.ARRAY_VERTEX].duplicate()
	var normals:PackedVector3Array = home[Mesh.ARRAY_NORMAL].duplicate()
	var length := length_mm*MeshKit.MM
	for i in verts.size():
		var u := clampf((verts[i]-edge*MeshKit.MM).dot(axis)/length,0,1)
		verts[i]+=shift*(1-smoothstep(0,1,u))
		var slope := -6*u*(1-u)/length
		normals[i]=(normals[i]-axis*slope*normals[i].dot(shift)/(1+slope*axis.dot(shift))).normalized()
	bent[Mesh.ARRAY_VERTEX]=verts
	bent[Mesh.ARRAY_NORMAL]=normals
	bent[Mesh.ARRAY_INDEX]=null
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape("Dislodge")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,home,[bent])
	return mesh


## Stock timing-end elbow (PL 11-10 Fig. 15, refs/30/02, 03 and 08).
## Both cuffs and bands stay concentric as the cooler socket lets go.
static func couplers(clamps := false) -> ArrayMesh:
	var elbow := _hot_pipe_sections()[1]
	var join_axis := (elbow[1] - elbow[0]).normalized()
	var neck := ic_neck(-1.0)
	var part := _bands([
		[elbow[0], join_axis, 31.0],
		[neck - Vector3.BACK * CHARGE_CUFF_OVERLAP, Vector3.BACK, IC_NECK_BEAD_R + 3.0],
	]) if clamps else _charge_hose(elbow,30.0,31.0,IC_NECK_BEAD_R+3.0)
	var edge := neck+Vector3.BACK*26
	return _flex_end(part,Vector3.BACK,edge,elbow[0].z-edge.z-38,Vector3.BACK*ELBOW_FLEX)


static func charge_clamps(discharge := false) -> ArrayMesh:
	if discharge:
		var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
		return _bands([[TurboParts.COMPRESSOR_OUTLET_LIP-axis*CHARGE_CUFF_OVERLAP,axis,TurboParts.COMPRESSOR_OUTLET_BEAD_R+3.0]])
	return _bands([
		[ic_neck(1.0) - Vector3.BACK * CHARGE_CUFF_OVERLAP, Vector3.BACK, IC_NECK_BEAD_R + 3.0],
		[TB_FACE + TB_DIR * (TB_LENGTH - CHARGE_CUFF_OVERLAP), TB_DIR, TB_BEAD_R + 3.0],
	])


static func _bands(joints:Array) -> ArrayMesh:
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
