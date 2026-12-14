## VIN S Group 7 Figs. 24–25, EDV catalog 7-210, Mopar 4884159AA/AE,
## 09-timing-cover/05 and 19-timing-belt/01. Figure 25 is viewed from
## the block. The extension points toward the crank, not the inlet tube.
## Local flange coordinates are (-Z,Y). Sizes scaled from the photographs.
const MM := MeshKit.MM
const BOLTS := [Vector2(43,10),Vector2(39,-18),Vector2(-3,-43),Vector2(-57,-24)]
const LAND_HEIGHT := .10
const SEAL_X := -215.0-LAND_HEIGHT-1.36



static func axis() -> Vector3:
	var center: Vector2 = Valvetrain.belt_pulleys()[1].c
	return Vector3(Valvetrain.BELT_X,center.x,center.y)


static func _pose(x: float, p := Vector2.ZERO) -> Transform3D:
	var c := axis()
	return Transform3D(RotatingParts.yz_plane(),Vector3(x,c.y+p.y,c.z-p.x)*MM)


static func _lathe(profile: Array, x := 0.0, p := Vector2.ZERO, n := 64) -> Array:
	return [MeshKit.lathe(PackedVector2Array(profile),n),Transform3D(RotatingParts.y_to_x(),_pose(x,p).origin)]


static func _arc(path: PackedVector2Array, cp1: Vector2, cp2: Vector2, end: Vector2) -> void:
	var start := path[-1]
	for k in range(1,11): path.append(start.bezier_interpolate(cp1,cp2,end,k/10.0))


## Continuous formed groove with the return loop beside the impeller.
static func gasket_path() -> PackedVector2Array:
	var path := MeshKit.circle(35.4,Vector2.ZERO,76,PI+1.06,TAU+PI-.38)
	_arc(path,Vector2(-38,1.2),Vector2(-55,6.5),Vector2(-59,-4))
	_arc(path,Vector2(-62,-13),Vector2(-53,-16),Vector2(-46,-16))
	_arc(path,Vector2(-29,-16),Vector2(-30,-26),path[0])
	path.resize(path.size()-1)
	return path


static func _border(path: PackedVector2Array, offset: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in path.size():
		var tangent := (path[(i+1)%path.size()]-path[i-1]).normalized()
		points.append(path[i]+Vector2(tangent.y,-tangent.x)*offset)
	return points


## Sweep the seal on a closed path so the section and tangent match at
## the join. Small locating ribs sit in the outer clearance of the groove.
static func _seal(gasket: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := _border(gasket,1.0)
	var prev := PackedVector3Array()
	var section := MeshKit.circle(1.36,Vector2.ZERO,16)
	for i in gasket.size()+1:
		var idx := i%gasket.size()
		var p := gasket[idx]
		var normal := normals[idx]-p
		var row := PackedVector3Array()
		for v in section:
			var radius := v.x
			if idx in [9,32,56,86,94]: radius += .49*smoothstep(.4,1.3,radius)
			var pt := p+normal*radius
			row.append(Vector3(pt.x,pt.y,v.y))
		if i>0: BlockHead._strip(st,prev,row)
		prev = row
	return MeshKit.merge([[MeshKit._finish(st),_pose(SEAL_X)]])


## Both sides of the joint use the same sealing land and bolt pattern.
static func mounting_face(gasket: PackedVector2Array) -> PackedVector2Array:
	var flange := _border(gasket,3.9)
	for p in BOLTS:
		var outline := Geometry2D.merge_polygons(flange,MeshKit.circle(7.9,p,30))
		assert(outline.size()==1)
		flange = outline[0]
	return flange


## Machined face of the block, left just proud of the rough casting.
## Same bore and tapped holes as the timing web. Finish height estimated.
static func block_land() -> ArrayMesh:
	var path := gasket_path()
	var holes := [_border(path,-3.65)]
	for p in BOLTS:
		holes.append(MeshKit.circle(3.55,p,24))
	return MeshKit.merge([[BlockHead._drilled(mounting_face(path),holes,LAND_HEIGHT),
		_pose(-215.0-LAND_HEIGHT*.5)]])


static func build() -> Dictionary:
	var gasket := gasket_path()
	var flange := mounting_face(gasket)
	var bolts := []
	var holes := []
	for p in BOLTS:
		holes.append(MeshKit.circle(3.35,p,24))
		bolts.append(_lathe([Vector2(0,-227.5),Vector2(5.15,-227.5),Vector2(5.75,-226.85),
			Vector2(5.75,-223.4),Vector2(0,-223.4)],0,p,6))
		bolts.append(_lathe([Vector2(0,-223.4),Vector2(6.85,-223.4),Vector2(6.85,-222),
			Vector2(2.96,-222),Vector2(2.96,-200.7),Vector2(2.5,-200),Vector2(0,-200)],0,p,28))
	# Machine the groove in two steps. The gasket projects above the lip.
	var recess := _border(gasket,-3.65)
	var housing := [[BlockHead._drilled(flange,holes+[MeshKit.circle(16,Vector2.ZERO,64)],
		2.15),_pose(-220.925)]]
	housing.append([BlockHead._drilled(flange,holes+[recess],1.95),_pose(-218.875)])
	housing.append([BlockHead._drilled(flange,holes+[_border(gasket,2.0)],2.35),_pose(-216.725)])
	housing.append([MeshKit.frame_plate(_border(gasket,-1.6),recess,2.35),_pose(-216.725)])
	# Drafted bearing hub, rolled shoulder and machined shaft-seal seat.
	housing.append(_lathe([Vector2(13.3,-232.35),Vector2(15.85,-232.35),Vector2(16.6,-231.4),
		Vector2(16.6,-224.0),Vector2(18,-223.4),Vector2(24,-223.4),Vector2(25.3,-222.2),
		Vector2(31.7,-222.15),Vector2(32.5,-221.55),Vector2(32.5,-220.3),
		Vector2(15.5,-220.3),Vector2(15.5,-222.7),Vector2(13.3,-222.7),Vector2(13.3,-232.35)]))
	var bearing := _lathe([Vector2(9.08,-232.3),Vector2(12.85,-232.3),Vector2(13.26,-231.85),
		Vector2(13.26,-223.0),Vector2(9.08,-223.0),Vector2(9.08,-232.3)])
	var seat := _lathe([Vector2(8.08,-222.6),Vector2(15.38,-222.6),Vector2(15.38,-220.2),
		Vector2(13.9,-219.7),Vector2(13.9,-217.8),Vector2(12.35,-217.8),
		Vector2(11.75,-216.3),Vector2(8.08,-216.3),Vector2(8.08,-222.6)])
	var ring := _lathe([Vector2(8.06,-216.3),Vector2(12,-216.3),Vector2(12,-214.35),
		Vector2(8.06,-214.35),Vector2(8.06,-216.3)])
	return {"body":MeshKit.merge(housing),"seal":_seal(gasket),"bolts":MeshKit.merge(bolts),
		"bearing":MeshKit.merge([bearing]),"packing":MeshKit.merge([seat]),"ring":MeshKit.merge([ring])}


## Pieces on the same rotating axis as the belt sprocket. X is measured
## from the timing belt plane. Bearing internals and seal sections estimated.
static func shaft() -> ArrayMesh:
	var pin := PackedVector2Array([Vector2(0,-15.15),Vector2(1.05,-15.6),Vector2(1.52,-16.7),
		Vector2(7.85,-16.7),Vector2(8.91,-15.9),
		Vector2(8.91,22.95),Vector2(7.98,22.95),Vector2(7.98,39.8),
		Vector2(6.9,40.7),Vector2(0,40.7)])
	return MeshKit.merge([[MeshKit.lathe(pin,48),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)]])


## Fig. 25 shows six bent tabs on a pressed spider. Each root bends over a
## fillet into a vertical vane. The tips slope back towards the hub.
static func impeller() -> ArrayMesh:
	var hub := PackedVector2Array([Vector2(8,31.67),Vector2(12.6,31.67),
		Vector2(14,32.45),Vector2(14,33.85),Vector2(11.9,34.28),
		Vector2(10.95,35.5),Vector2(10.2,39.8),Vector2(8,39.8),Vector2(8,31.67)])
	var parts := [[MeshKit.lathe(hub,60),Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)]]
	var tab := PackedVector2Array([Vector2(11,-5.1),Vector2(26.7,-3.35),Vector2(27.1,-1.6),
		Vector2(24,2.1),Vector2(15.8,5),Vector2(12,5.1)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for k in 7:
		var t := k/6.0
		var x := 12.4+14.15*t
		var z := -5.08+1.75*t-.83*sin(t*PI)
		var h := 43.65-2.1*t-1.0*t*t
		var row := PackedVector3Array([Vector3(x,z+1.9,32.0),Vector3(x,z+.5,32.36),
			Vector3(x,z,33.35),Vector3(x,z-.14,h-.72),Vector3(x,z+.25,h),
			Vector3(x,z+.94,h),Vector3(x,z+1.13,h-.5),Vector3(x,z+1.18,34.42),
			Vector3(x,z+1.88,33.49)])
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		if k==0 or k==6:
			var section := PackedVector2Array()
			for v in row: section.append(Vector2(v.y,v.z))
			for idx in Geometry2D.triangulate_polygon(section): st.add_vertex(row[idx]*MM)
		prev = row
	var fold := MeshKit._finish(st)
	var blade := MeshKit.extrude(tab,1.48)
	for k in 6:
		var xf := Transform3D(RotatingParts.yz_plane()*Basis(Vector3.BACK,k*TAU/6+.27),Vector3.ZERO)
		parts.append([blade,xf*Transform3D(Basis(),Vector3.BACK*32.78*MM)])
		parts.append([fold,xf])
	return MeshKit.merge(parts)
