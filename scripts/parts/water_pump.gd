## VIN S Group 7 Figs. 24–25, EDV catalog 7-210, Mopar 4884159AA/AE.
## The body is cast from the pump photo in refs/09-timing-cover/05, solved on
## its four screw holes and the spacer boss, and from the pump face of the
## measured block. Bearing, shaft seal, wall thickness and the impeller's
## place along the shaft are estimates between those two parts.
## Local flange coordinates are (-Z,Y).
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const MM := MeshKit.MM
const FACE := -208.86                      # block face, also of the two dowel-free joints
const EAR := 8.5
const BOLTS := [Vector2(44,33.4),Vector2(43.7,-39),Vector2(-11.3,-60),Vector2(-88.1,-27)]
const BODY := preload("res://assets/water_pump.res")
const SEAL_R := 1.1
## Formed seal round the opening of the block, 3.5 mm outside its edge.
const SEAL := [Vector2(-7.4,-49.0),Vector2(-11.0,-48.4),Vector2(-14.6,-47.7),Vector2(-18.0,-46.8),Vector2(-21.3,-45.5),Vector2(-24.6,-44.1),
	Vector2(-27.7,-42.5),Vector2(-30.8,-40.7),Vector2(-33.8,-38.6),Vector2(-36.7,-36.4),Vector2(-39.6,-34.2),Vector2(-42.5,-31.9),
	Vector2(-45.5,-29.8),Vector2(-48.5,-27.8),Vector2(-51.6,-26.1),Vector2(-55.0,-25.1),Vector2(-58.6,-24.4),Vector2(-62.2,-23.8),
	Vector2(-65.7,-23.0),Vector2(-69.1,-22.0),Vector2(-72.5,-21.0),Vector2(-75.9,-19.9),Vector2(-79.1,-18.5),Vector2(-82.0,-16.2),
	Vector2(-84.5,-13.5),Vector2(-86.7,-10.6),Vector2(-88.5,-7.5),Vector2(-89.5,-4.1),Vector2(-89.3,-0.5),Vector2(-88.3,2.9),
	Vector2(-87.0,6.2),Vector2(-85.2,9.3),Vector2(-82.8,12.1),Vector2(-80.0,14.4),Vector2(-76.9,16.2),Vector2(-73.6,17.5),
	Vector2(-70.1,18.3),Vector2(-66.4,18.6),Vector2(-62.6,18.4),Vector2(-59.1,17.8),Vector2(-55.6,17.0),Vector2(-52.2,16.0),
	Vector2(-48.9,14.7),Vector2(-45.6,13.3),Vector2(-42.3,12.1),Vector2(-39.3,12.3),Vector2(-37.6,15.1),Vector2(-36.1,18.3),
	Vector2(-34.3,21.3),Vector2(-32.2,24.3),Vector2(-29.8,27.1),Vector2(-27.2,29.8),Vector2(-24.3,32.2),Vector2(-21.3,34.2),
	Vector2(-18.2,35.8),Vector2(-15.0,37.4),Vector2(-11.6,38.5),Vector2(-8.1,39.2),Vector2(-4.5,39.8),Vector2(-0.8,40.1),
	Vector2(2.9,40.3),Vector2(6.4,40.9),Vector2(10.0,41.0),Vector2(13.6,40.3),Vector2(17.0,39.3),Vector2(20.2,37.8),
	Vector2(23.3,36.1),Vector2(26.4,34.1),Vector2(29.3,32.0),Vector2(32.1,29.6),Vector2(34.9,27.0),Vector2(37.2,24.1),
	Vector2(39.2,21.1),Vector2(40.7,17.9),Vector2(41.8,14.5),Vector2(42.6,11.0),Vector2(43.2,7.4),Vector2(43.7,3.8),
	Vector2(43.9,0.1),Vector2(44.0,-3.7),Vector2(43.7,-7.4),Vector2(43.0,-11.0),Vector2(42.3,-14.5),Vector2(41.2,-17.9),
	Vector2(39.8,-21.2),Vector2(38.2,-24.3),Vector2(36.3,-27.4),Vector2(34.1,-30.3),Vector2(31.8,-33.2),Vector2(29.2,-35.9),
	Vector2(26.3,-38.3),Vector2(23.4,-40.5),Vector2(20.4,-42.5),Vector2(17.3,-44.2),Vector2(14.0,-45.6),Vector2(10.7,-46.8),
	Vector2(7.2,-47.7),Vector2(3.7,-48.4),Vector2(0.1,-48.8),Vector2(-3.7,-49.1)]
## Locating tabs of the seal, as angles seen from the shaft.
const TABS := [143.0,65.0,-26.0,-69.0,-109.5,190.5]


static func axis() -> Vector3:
	var center: Vector2 = Valvetrain.belt_pulleys()[1].c
	return Vector3(Valvetrain.BELT_X,center.x,center.y)


static func _pose(x: float, p := Vector2.ZERO) -> Transform3D:
	var c := axis()
	return Transform3D(RotatingParts.yz_plane(),Vector3(x,c.y+p.y,c.z-p.x)*MM)


static func _lathe(profile: Array, x := 0.0, p := Vector2.ZERO, n := 64) -> Array:
	return [MeshKit.lathe(PackedVector2Array(profile),n),Transform3D(RotatingParts.y_to_x(),_pose(x,p).origin)]


static func _seal() -> ArrayMesh:
	var path := PackedVector3Array()
	for p: Vector2 in SEAL: path.append(Vector3(p.x,p.y,0))
	path.append(path[0])
	var parts := [[MeshKit.tube(path,SEAL_R,14,false),_pose(FACE-SEAL_R)]]
	for a: float in TABS:
		var ray := Vector2.from_angle(deg_to_rad(a))
		var root := Vector2.ZERO
		var best := -1.0
		for p: Vector2 in SEAL:
			var along := p.normalized().dot(ray)
			if along>best:
				best = along
				root = p
		var stub := PackedVector3Array([Vector3(root.x,root.y,0),Vector3(root.x+ray.x*3.0,root.y+ray.y*3.0,0)])
		parts.append([MeshKit.tube(stub,.85,10,true),_pose(FACE-SEAL_R)])
	return MeshKit.merge(parts)


static func build() -> Dictionary:
	var bolts := []
	var screw := Fastener.make(6,1,22,5.5,6.85) # EDV 6503255
	for p: Vector2 in BOLTS: bolts.append(Fastener.place(screw,_pose(FACE-EAR,p).origin/MM,Vector3.LEFT))
	var bearing := _lathe([Vector2(9.0,-238.0),Vector2(14.4,-238.0),Vector2(14.95,-237.4),
		Vector2(14.95,-224.6),Vector2(9.0,-224.6),Vector2(9.0,-238.0)])
	var seat := _lathe([Vector2(8.1,-224.2),Vector2(14.95,-224.2),Vector2(14.95,-220.4),
		Vector2(14.2,-219.8),Vector2(13.4,-219.8),Vector2(12.6,-219.4),
		Vector2(8.1,-219.4),Vector2(8.1,-224.2)])
	var ring := _lathe([Vector2(8.06,-219.35),Vector2(12.6,-219.35),Vector2(12.6,-217.3),
		Vector2(8.06,-217.3),Vector2(8.06,-219.35)])
	return {"body":BODY,"seal":_seal(),"bolts":MeshKit.merge(bolts),
		"bearing":MeshKit.merge([bearing]),"packing":MeshKit.merge([seat]),"ring":MeshKit.merge([ring])}


## Pieces on the same rotating axis as the belt sprocket. X is measured
## from the timing belt plane. The tip stands at -291 in the pump photo.
static func shaft() -> ArrayMesh:
	var pin := PackedVector2Array([Vector2(0,-29.0),Vector2(1.05,-29.4),Vector2(1.52,-30.5),
		Vector2(7.85,-30.5),Vector2(8.91,-29.7),
		Vector2(8.91,36.2),Vector2(7.98,36.2),Vector2(7.98,51.4),
		Vector2(6.9,52.3),Vector2(0,52.3)])
	return MeshKit.merge([[MeshKit.lathe(pin,48),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)]])


## Six arms on a pressed spider, each with a vane bent up along its leading
## edge, as in Fig. 25. That figure looks from the block and belongs to the
## smaller pump of the family. The vanes lean back against the rotation. They
## clear the step in the block, 36 mm in radius, by about a millimetre.
const PLATE := 44.4                         # spider, from the belt plane
const VANE := [Vector2(15.3,-12.9),Vector2(34.4,-1.2)]


static func impeller() -> ArrayMesh:
	var hub := PackedVector2Array([Vector2(8,43.3),Vector2(15,43.3),Vector2(16.5,44.1),Vector2(16.5,45.5),
		Vector2(13.4,46),Vector2(12.3,47.2),Vector2(11.4,51.4),Vector2(8,51.4),Vector2(8,43.3)])
	var parts := [[MeshKit.lathe(hub,60),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)]]
	var star := PackedVector2Array()
	var a: Vector2 = VANE[0]
	var b: Vector2 = VANE[1]
	for k in 6:
		star.append(a.rotated(k*TAU/6))
		star.append(b.rotated(k*TAU/6))
	parts.append([BlockHead._drilled(star,[MeshKit.circle(12,Vector2.ZERO,48)],1.6),
		Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*(PLATE+.4)*MM)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := (b-a).normalized().orthogonal()
	if normal.y<0: normal = -normal
	var prev := PackedVector3Array()
	for k in 9:
		var t := k/8.0
		# A slight bow gives the pressed vane its curve.
		var p := a.lerp(b,t)-normal*1.1*sin(t*PI)
		var h := PLATE+10.8-2.6*t-1.1*t*t
		var row := PackedVector3Array()
		for v: Vector2 in [Vector2(1.9,PLATE-.4),Vector2(.5,PLATE-.05),Vector2(0,PLATE+.95),Vector2(-.14,h-.72),Vector2(.25,h),
				Vector2(1.0,h),Vector2(1.3,h-.5),Vector2(1.4,PLATE+2.0),Vector2(1.95,PLATE+1.2)]:
			row.append(Vector3(p.x+normal.x*v.x,p.y+normal.y*v.x,v.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		if k==0 or k==8:
			var section := PackedVector2Array()
			for v in row: section.append(Vector2((Vector2(v.x,v.y)-p).dot(normal),v.z))
			for idx in Geometry2D.triangulate_polygon(section): st.add_vertex(row[idx]*MM)
		prev = row
	var fold := MeshKit._finish(st)
	for k in 6: parts.append([fold,Transform3D(RotatingParts.yz_plane()*Basis(Vector3.BACK,k*TAU/6),Vector3.ZERO)])
	return MeshKit.merge(parts)
