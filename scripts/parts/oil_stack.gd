## EDV oil cooler and spin-on, measured along +X from the cast adapter.
## 2005 PL FSM 9-146 through 9-154 Figs. 97, 99, 119–121, refs/32-oil-filter-housing/01,06,
## MP 1134 photos 9393/9394/5384/5385. Late 4884242AC with two 5/8" stubs.
## Body envelope, pressings, window arcs and plate count are photo estimates.
const MM := MeshKit.MM
const SEAT := BlockHead.OIL_SEAT
const LAND := 49.0
const PITCH := 25.4/16
const PORTS := [Vector2(-60,-25),Vector2(-60,25)]
const CAN_R := 38.0


static func _face(x: float) -> Transform3D:
	return Transform3D(RotatingParts.yz_plane(),(SEAT+Vector3.RIGHT*x)*MM)


static func _turn(profile: Array, x := 0.0, offset := Vector2.ZERO, sides := 64) -> Array:
	var axis := SEAT+Vector3(x,offset.y,-offset.x)
	return [MeshKit.lathe(PackedVector2Array(profile),sides),Transform3D(RotatingParts.y_to_x(),axis*MM)]


static func _outline() -> PackedVector2Array:
	var points := MeshKit.circle(45,Vector2.ZERO,36,-PI/2,PI/2)
	points.append_array(MeshKit.circle(13,Vector2(-59,27),9,PI/2,PI))
	points.append_array(MeshKit.circle(13,Vector2(-59,-27),9,PI,PI*1.5))
	return points


## Continuous folded edge, with a darker recessed joint between stampings.
static func _plates(shape: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for k in 19:
		for step in [[0.0,1.2],[.44,.16],[1.07,0],[1.41,.26],[1.83,1.2],[2.0,1.2]]:
			if k and step[0]==0: continue
			var row := PackedVector3Array()
			for p in shape:
				var q := p-p.normalized()*float(step[1])
				row.append(Vector3(q.x,q.y,2.9+2*k+float(step[0])))
			if not last.is_empty(): BlockHead._strip(st,last,row)
			last = row
	return MeshKit._finish(st)


## Tangent, round-ended slots through each stamped plate. Fig. 120 shows
## six on the seal side. Only the filter face has the two broad crescents.
static func _kidney(angle: float, half: float, r: float, w: float) -> PackedVector2Array:
	var a := angle-half
	var b := angle+half
	var ring := MeshKit.circle(r+w,Vector2.ZERO,16,a,b)
	ring.append_array(MeshKit.circle(w,Vector2.from_angle(b)*r,10,b,b+PI).slice(1,10))
	ring.append_array(MeshKit.circle(r-w,Vector2.ZERO,16,b,a))
	ring.append_array(MeshKit.circle(w,Vector2.from_angle(a)*r,10,a+PI,a+TAU).slice(1,10))
	return ring


static func cooler() -> Dictionary:
	var outline := _outline()
	var core := [[_plates(outline),_face(0)]]
	var seals := []
	var steel := []
	var fins := []
	var main := MeshKit.circle(28.8,Vector2.ZERO,72)
	var pilot := MeshKit.circle(11.4,Vector2.ZERO,48)
	var rear := [pilot]
	for i in 6: rear.append(_kidney(i*TAU/6,.246,20.6,3.55))
	# The tab on the casting engages this cutout in the rear sheet.
	var tab := MeshKit.rounded_rect(8,6.6,1)
	for i in tab.size(): tab[i] += Vector2(-39,-2)
	var bleed := Vector2(-43,-19)
	core.append([BlockHead._drilled(outline,[MeshKit.circle(34.8,Vector2.ZERO,72),tab,
		MeshKit.circle(2.35,bleed,20)],1.6),_face(2.15)])
	core.append([BlockHead._drilled(main,rear,1.8),_face(1.58)])
	# Raised locating bead and rolled groove for the removable 4777425 ring.
	core.append(_turn([Vector2(27.8,1),Vector2(29.5,.65),Vector2(29.9,.8),
		Vector2(29.9,2.7),Vector2(33.9,2.7),Vector2(33.9,.8),Vector2(34.4,.55),
		Vector2(35.6,1.5),Vector2(36,3.25),Vector2(27.8,3.25),Vector2(27.8,1)]))
	var seal := MeshKit.circle(1,Vector2.ZERO,16)
	for i in seal.size(): seal[i] = Vector2(31.9,1.35)+seal[i]*Vector2(1.88,1.35)
	seal.append(seal[0])
	seals.append(_turn(Array(seal)))
	# The plates behind the ports remain visible through the openings.
	core.append(_turn([Vector2(11.4,2),Vector2(13,2),Vector2(13,44),
		Vector2(11.4,44),Vector2(11.4,2)]))
	fins.append([MeshKit.frame_plate(MeshKit.circle(36,Vector2.ZERO,64),
		MeshKit.circle(12.8,Vector2.ZERO,64),24),_face(22)])
	for i in 68:
		var angle := TAU*i/68
		var xf := Transform3D(Basis(Vector3.BACK,angle),Vector3.ZERO)
		fins.append([MeshKit.box(Vector3(13,.54,35),Vector3(21,0,22.1)),_face(0)*xf])
	# Feed and return emerge from the same sheet. Each has an open neck,
	# flared foot, rolled hose bead and chamfer at the mouth.
	var bores := [MeshKit.circle(36,Vector2.ZERO,72)]
	for p in PORTS:
		bores.append(MeshKit.circle(7.2,p,32))
		core.append(_turn([Vector2(6.35,22),Vector2(7.1,22),Vector2(7.1,42.2),
			Vector2(11,42.2),Vector2(10.2,43.6),Vector2(8,44.8),Vector2(7.94,64),
			Vector2(8.84,65),Vector2(8.84,67.4),Vector2(8.48,68.4),Vector2(7.94,69.4),
			Vector2(7.94,70.3),Vector2(7.5,70.8),Vector2(6.7,70.8),
			Vector2(6.35,70.3),Vector2(6.35,68.5)],0,p,40))
		fins.append(_turn([Vector2(6.35,68.5),Vector2(6.35,22)],0,p,40))
		fins.append([MeshKit.extrude(MeshKit.circle(7,p),1),_face(22)])
	core.append([BlockHead._drilled(outline,bores,1.9),_face(41.7)])
	var front := [pilot,_kidney(0,.79,22.1,4.1),_kidney(PI,.79,22.1,4.1),
		MeshKit.circle(1.6,Vector2(-16.3,0),18)]
	core.append([BlockHead._drilled(main,front,2.1),_face(43.7)])
	core.append(_turn([Vector2(27.6,42.4),Vector2(35,41.2),Vector2(39.8,42),
		Vector2(40.7,43.4),Vector2(40.7,44.2),Vector2(39.5,45.4),Vector2(37.9,45.9),
		Vector2(36.6,48),Vector2(30,48),Vector2(28.5,45),Vector2(27.6,44.7),Vector2(27.6,42.4)]))
	steel.append(_turn([Vector2(29.8,47.7),Vector2(36.6,47.7),Vector2(36.6,48.7),
		Vector2(36.3,LAND),Vector2(30.1,LAND),Vector2(29.8,48.6),Vector2(29.8,47.7)]))
	return {"cooler":MeshKit.merge(core),"land":MeshKit.merge(steel),"seal":MeshKit.merge(seals),
		"fins":MeshKit.merge(fins),"bolt":_connector()}


## Fig. 119. Through connector seats below the sealing land. The internal
## drive, adapter end and thread relief are illustrative, not tooling specs.
static func _connector() -> ArrayMesh:
	var bolt := [_turn([Vector2(6,-8),Vector2(8.45,-8),Vector2(9,-7.4),
		Vector2(9,.1),Vector2(10.95,.9),Vector2(10.95,44.75),Vector2(15.2,44.75),
		Vector2(15.2,46.2),Vector2(14.5,47.1),Vector2(10.1,47.1),Vector2(9,47.8),
		Vector2(8.98,65.8),Vector2(8.35,66.5),Vector2(7.42,66.5),Vector2(7.42,57),
		Vector2(6,57),Vector2(6,-8)])]
	bolt.append([MeshKit.frame_plate(MeshKit.circle(7.46,Vector2.ZERO,48),
		_hex(7.12),9.4),_face(61.7)])
	for ends in [[-7.2,6.5],[49,16.6]]:
		bolt.append([MeshKit.helix(9.02,ends[1],ends[1]/PITCH,1,6),
			Transform3D(RotatingParts.y_to_x(),(SEAT+Vector3.RIGHT*ends[0])*MM)])
	return MeshKit.merge(bolt)


static func _hex(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var a := Vector2.from_angle(TAU*i/6)*r
		var b := Vector2.from_angle(TAU*(i+1)/6)*r
		for k in 8: points.append(a.lerp(b,k/8.0))
	return points


## MO-452 service can. 2004 SRT-4 owner manual p.166 lists 4781452AA.
## MANN W 719/27 cross-reference provides the 76 × 123 mm envelope,
## 62/71 seal and 3/4-16 thread. Flutes and base stampings are estimated.
static func filter() -> Dictionary:
	var shell := [_turn([Vector2(35.95,2.45),Vector2(36.62,1.58),Vector2(37.7,1.72),
		Vector2(38.55,2.48),Vector2(38.55,4.9),Vector2(38.25,5.6),Vector2(37.42,6.1),
		Vector2(37.45,7.1),Vector2(CAN_R,8.1),Vector2(CAN_R,83)],LAND,Vector2.ZERO,84)]
	shell.append([_dome(),_face(LAND)])
	# A rolled seam holds the pressing. The gasket leads the edge of the
	# steel can. Neither the can nor the threaded boss plugs the cooler.
	var base := [_turn([Vector2(26.7,5.75),Vector2(28.1,3.6),Vector2(29,2.18),Vector2(30.6,2.18),
		Vector2(30.85,2.5),Vector2(30.85,4.16),Vector2(35.65,4.16),Vector2(35.65,2.26),
		Vector2(36.45,2.26),Vector2(37,3.3),Vector2(37,7),Vector2(26.7,7),Vector2(26.7,5.75)],LAND)]
	var ports := [MeshKit.circle(14,Vector2.ZERO,48)]
	for i in 8:
		ports.append(MeshKit.circle(3.74,Vector2.from_angle(i*PI/4)*20.5,24))
	base.append([BlockHead._drilled(MeshKit.circle(27,Vector2.ZERO,72),ports,2.15),_face(LAND+6.54)])
	base.append(_turn([Vector2(10.1,3.3),Vector2(12.6,3.3),Vector2(14.4,5.7),
		Vector2(14.4,10),Vector2(13.1,11.3),Vector2(13.1,16.6),Vector2(10.36,16.6),
		Vector2(10.36,4.3),Vector2(10.1,3.3)],LAND))
	base.append([MeshKit.helix(10.12,11.7,11.7/PITCH,.84,6),
		Transform3D(RotatingParts.y_to_x(),(SEAT+Vector3.RIGHT*(LAND+4.45))*MM)])
	var rubber := [_turn([Vector2(31,.38),Vector2(31.38,0),Vector2(35.12,0),
		Vector2(35.5,.38),Vector2(35.5,4.16),Vector2(31,4.16),Vector2(31,.38)],LAND)]
	# The check lip covers the inlet circle only. Leave the centre return
	# open past the end of the threaded sleeve.
	rubber.append(_turn([Vector2(14.42,8.1),Vector2(18,8.1),Vector2(24.6,7.615),
		Vector2(26.6,7.615),Vector2(27,8.42),Vector2(25.7,9.2),Vector2(18.5,10.45),
		Vector2(16.4,11.2),Vector2(15.5,13.5),Vector2(13.12,13.5),
		Vector2(13.12,11.32),Vector2(14.42,10.02),Vector2(14.42,8.1)],LAND))
	return {"can":MeshKit.merge(shell),"base":MeshKit.merge(base),
		"rubber":MeshKit.merge(rubber),"print":_markings()}


## Shallow wrench flats fade into the round wall and close into a pressed dome.
static func _dome() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for step in [[83,38,0],[87,38,.12],[93,38,1.45],[97,38,1.92],[111,37.96,1.92],
			[114,37.5,1.78],[117,36.6,1.22],[119.4,34.7,.65],[121,32,0],
			[122,28,0],[122.72,19,0],[123,7,0]]:
		var row := PackedVector3Array()
		for i in 84:
			var angle := TAU*i/84
			var r: float = step[1]-step[2]*pow(.5-.5*cos(14*angle),.72)
			row.append(Vector3(r*cos(angle),r*sin(angle),step[0]))
		if not last.is_empty(): BlockHead._strip(st,last,row)
		last = row
	for i in last.size():
		st.add_vertex(last[i]*MM)
		st.add_vertex(Vector3.BACK*123*MM)
		st.add_vertex(last[(i+1)%last.size()]*MM)
	return MeshKit._finish(st)


## Wrap the white service markings around the barrel. Split long edges so
## the artwork follows the wall instead of disappearing inside the can.
static func _print_triangle(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, side: int) -> void:
	if absf(a.x-b.x)>3:
		var mid := (a+b)*.5
		_print_triangle(st,a,mid,c,side)
		_print_triangle(st,mid,b,c,side)
	elif absf(b.x-c.x)>3 or absf(c.x-a.x)>3:
		_print_triangle(st,b,c,a,side)
	else:
		for p in [a,b,c]:
			var angle: float = p.x/CAN_R
			var pos := Vector3(LAND+45-p.y,-side*38.07*sin(angle),side*38.07*cos(angle))
			st.add_vertex((SEAT+pos)*MM)


static func _markings() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in [["MOPAR",32,5,-15,1],["MO-452",26,5,6,-1],["04781452BB",30,3.2,-1,-1]]:
		var text := MeshKit.arc_text(row[0],row[1],row[2],row[3]).get_faces()
		for i in range(0,text.size(),3):
			var v := PackedVector2Array()
			for j in 3:
				var p := text[i+j]/MM
				v.append(Vector2(p.x,p.z))
			_print_triangle(st,v[0],v[1],v[2],row[4])
	var emblem := MeshKit.circle(15,Vector2(0,4),48,-.99,PI+.99)
	emblem.append_array(PackedVector2Array([Vector2(-9.8,-1),Vector2(-9.8,7),
		Vector2(-7.6,8),Vector2(-6,7),Vector2(-5.6,-10),Vector2(-2,-11),
		Vector2(-2,6),Vector2(0,4),Vector2(2,6),Vector2(2,-11),
		Vector2(5.6,-10),Vector2(6,7),Vector2(7.6,8),Vector2(9.8,7),Vector2(9.8,-1)]))
	var indices := Geometry2D.triangulate_polygon(emblem)
	for i in range(0,indices.size(),3):
		_print_triangle(st,emblem[indices[i]],emblem[indices[i+1]],emblem[indices[i+2]],1)
	return MeshKit._finish(st)
