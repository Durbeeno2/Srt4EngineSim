## Timing belt covers, PL/SRT-4 9-156 to 9-163, Figs. 126–131, 138 and 143.
## Outlines were read from Figs. 127, 131 and 138 after fitting them to the
## measured shaft and bolt centres. The upper lip agrees with
## refs/19-timing-belt/01. Good to about 3 mm. The two depths of the upper
## cover are measured on refs/00-engine-bay/05. Drive plane (u = -Z, v = Y).
extends RefCounted
const MM := MeshKit.MM
const Timing = preload("res://scripts/parts/timing_drive.gd")
const PLATE := -229.0             # rear cover, seat side. The head pads are at -226.05
const LIP := -254.5               # joint between the rear and front covers
const UPPER_FACE := -284.5
const FACE := -284.5              # lower front cover. It steps back behind the damper
## Upper front cover, read off the straightened photo 00-engine-out/07: the
## face ends 6 mm below the joint along the top, the smooth band by the joint
## is 5 mm wide, ribs 24.1 mm and 22.3 mm apart run over face and rim. The
## middle screw sits in a dish and a rubber plug closes the hole below it.
const TOP_EDGE := 445.7
const BAND := -259.8
const GRID := Vector2(24.1,22.3)
const DISH_SEAT := -277.0
const PLUG := Vector2(0,378.4)
const DAMPER_FACE := -281.0
const STEP := 111.0
const RIM := 75.0                 # rear cover about each cam sprocket
const CAM := Vector2(65.2,376.5)
const UPPER := [Vector2(0,423),Vector2(153,350),Vector2(-97,281)]
const LOWER := [Vector2(-74,149),Vector2(123,162),Vector2(-135,5),Vector2(78.5,7)]
## M6 screws of the rear cover: two on the head, one on the tensioner bracket
## and one on the oil pump. M8 screws share two oil pump holes.
const SMALL := [Vector2(-65.2,331.7),Vector2(65.2,331.7),Timing.BRACKET_COVER,Vector2(57.5,58.5)]
const SHARED := [Vector2(-82.35,98.43),Vector2(-107.08,36.17)]


static func _arc(c: Vector2, r: float, a: float, b: float, n: int) -> PackedVector2Array:
	return MeshKit.circle(r,c,n,deg_to_rad(a),deg_to_rad(b))


static func rear_outline() -> PackedVector2Array:
	var p := _arc(CAM,RIM,3,90,22)
	p.append_array(_arc(Vector2(-CAM.x,CAM.y),RIM,90,221,30))
	p.append_array(PackedVector2Array([Vector2(-107.5,304),Vector2(-107.5,284)]))
	p.append_array(_arc(UPPER[2],10.5,190,262,6))
	p.append_array(PackedVector2Array([Vector2(-76,269),Vector2(-80,258)]))
	p.append_array(_arc(Vector2(-66,224.4),36,116,262,18))
	p.append_array(PackedVector2Array([Vector2(-69,186),Vector2(-69,170)]))
	p.append_array(_arc(LOWER[0],9.5,112,242,9))
	p.append_array(PackedVector2Array([Vector2(-83,125),Vector2(-95,114),Vector2(-102,103),Vector2(-143,9)]))
	p.append_array(_arc(LOWER[2],9,170,262,7))
	p.append_array(PackedVector2Array([Vector2(-128,-3),Vector2(-110,-4.8),Vector2(-103.5,-5.2),Vector2(-79.6,-11.7),
		Vector2(-66.5,-17.5),Vector2(-66.5,-29),Vector2(-60,-36),Vector2(-46.6,-41.4),Vector2(-37.4,-41.4),Vector2(-37.4,30),Vector2(-34,48),Vector2(-29,53.8),
		Vector2(0,56.8),Vector2(14,57.2),Vector2(30,55.4),Vector2(42.4,51.4),Vector2(61,20.5),Vector2(69.6,7.6)]))
	p.append_array(_arc(LOWER[3],9,235,325,7))
	p.append_array(PackedVector2Array([Vector2(90,21),Vector2(121,60)]))
	p.append_array(_arc(Timing.PUMP,47,-38,38,12))
	p.append_array(PackedVector2Array([Vector2(133,154)]))
	p.append_array(_arc(LOWER[1],9.5,-20,140,10))
	p.append_array(PackedVector2Array([Vector2(105,173),Vector2(93,186)]))
	p.append_array(_arc(Vector2(78,224.1),41,-64,24,12))
	p.append_array(PackedVector2Array([Vector2(111,250),Vector2(118,312),Vector2(128,328),Vector2(137,340)]))
	p.append_array(_arc(UPPER[1],8.4,258,392,10))
	return p


static func _inset(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var best := PackedVector2Array()
	for part in Geometry2D.offset_polygon(shape,-by,Geometry2D.JOIN_MITER):
		if part.size()>best.size(): best = part
	return best


## Wall between an outline and the same outline moved inward. "ends" may give
## another far edge for each point. Where it meets the near edge there is no wall.
static func _wall(shape: PackedVector2Array, thick: float, x0: float, x1: float, ends := Callable()) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := shape.size()
	var rows := [[],[],[],[]]
	var open := []
	for i in n:
		var a := (shape[i]-shape[i-1]).normalized()
		var b := (shape[(i+1)%n]-shape[i]).normalized()
		var normal := Vector2(-a.y-b.y,a.x+b.x).normalized()
		var inner := shape[i]+normal*thick/maxf(.55,normal.dot(Vector2(-a.y,a.x)))
		var end: float = ends.call(shape[i]) if ends.is_valid() else x1
		open.append(absf(end-x0)<.3)
		# Same corner order as before: outside back, outside front, inside front, inside back.
		var lo := minf(x0,end)
		var hi := maxf(x0,end)
		rows[0].append(Vector3(lo,shape[i].y,-shape[i].x))
		rows[1].append(Vector3(hi,shape[i].y,-shape[i].x))
		rows[2].append(Vector3(hi,inner.y,-inner.x))
		rows[3].append(Vector3(lo,inner.y,-inner.x))
	for i in n:
		var k := (i+1)%n
		if open[i] and open[k]: continue
		for r in 4:
			var a: Vector3 = rows[r][i]
			var b: Vector3 = rows[r][k]
			var c: Vector3 = rows[(r+1)%4][k]
			var d: Vector3 = rows[(r+1)%4][i]
			for v: Vector3 in [a,b,c,a,c,d]: st.add_vertex(v*MM)
	return [MeshKit._finish(st),Transform3D.IDENTITY]


static func _plate(shape: PackedVector2Array, holes: Array, x0: float, x1: float) -> Array:
	return Timing._plate(shape,holes,minf(x0,x1),maxf(x0,x1))


## Raised boxes over the oil pump: the duct to the main gallery and the relief
## valve column, whose front stands 11 mm further out (Fig. 131, pump photo).
const DUCT := [Vector2(-96,-13),Vector2(-94.7,1.6),Vector2(-71.7,101),Vector2(-68,108),Vector2(-58.8,111.6),
	Vector2(-50.4,110),Vector2(-44.2,103.5),Vector2(-41.8,97),Vector2(-40.8,84),Vector2(-52,70),Vector2(-60,24),Vector2(-60,-33),Vector2(-72,-24)]
const COLUMN := [Vector2(-66.4,-29.6),Vector2(-66.6,39),Vector2(-61,57),Vector2(-52,80),Vector2(-42,87.5),Vector2(-34,87),
	Vector2(-27.7,81.5),Vector2(-26.2,53),Vector2(-31.2,46.8),Vector2(-35.7,30),Vector2(-35.7,-41.6),Vector2(-46.6,-41.6),Vector2(-59.8,-36.2)]
const DUCT_FACE := -259.5
const COLUMN_FACE := -271.5
## Domes over the ends of the cam caps and the cover.
const DOME := 47.2
const DOME_FACE := -242.7
## Opening for the tensioner pulley, its spring and the bracket lug.
const OPENING := [Vector2(-86,226),Vector2(-80,240),Vector2(-64,247),Vector2(-48,239),Vector2(-40,228),
	Vector2(-26,227),Vector2(-10,216),Vector2(7,193),Vector2(15,186.5),Vector2(24,176),Vector2(27.5,160),Vector2(24,138),
	Vector2(9,121),Vector2(-12,115),Vector2(-34,122),Vector2(-48,141),Vector2(-51,160),Vector2(-45,178),
	Vector2(-45,196),Vector2(-54,205),Vector2(-73,206),Vector2(-84,215)]


static func _ccw(points: Array) -> PackedVector2Array:
	var p := PackedVector2Array(points)
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	return p


static func _first(shapes: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	for q: PackedVector2Array in shapes:
		if absf(_area(q))>absf(_area(best)): best = q
	return best


static func _area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size(): sum += p[i-1].cross(p[i])
	return sum*.5


static func dome(side: float) -> PackedVector2Array:
	var disc := MeshKit.circle(DOME,Vector2(side*CAM.x,CAM.y),72)
	return _first(Geometry2D.clip_polygons(disc,MeshKit.circle(11.4,Vector2(side*CAM.x,331.7),32)))


## The pump's own web closes the lower edge below the two boxes.
static func _rear_rim(q: Vector2) -> float:
	if q.x>-111 and q.x< -28 and q.y<54: return PLATE-3
	# The belt runs over the edge above the crankshaft.
	return -245.0 if q.x>-40 and q.x<74 and q.y<64 else LIP


## Where the walls of the two boxes start. They share one hollow, so the duct
## has no wall towards the column, and both are open at the bottom.
static func _duct_foot(q: Vector2) -> float:
	# Below y -3 the web of the pump closes the duct.
	var open := q.y< -3.0 if q.x< -72 else q.y< -22.0
	return DUCT_FACE+3 if open or (q.x>-62 and q.y<76) else PLATE


## The wall beside the duct stands on its face, the one on the crank side on
## the body of the pump.
static func _column_foot(q: Vector2) -> float:
	if q.y< -36.0 and q.x< -38.5 or q.y< -28.0 and q.x< -56: return COLUMN_FACE+2.4
	if q.x< -50 and q.y<80 or q.x< -41.0: return DUCT_FACE+1.2
	return -248.0 if q.y<55 else PLATE


## The lower front cover steps over the relief valve box. Where the belt
## leaves a front cover its edge has no wall.
static func _front_rim(q: Vector2) -> float:
	if q.y>120 and q.x>-58 and q.x<98: return FACE+3
	return COLUMN_FACE-.4 if q.x>-72 and q.x< -24 and q.y<0 else LIP-.05


static func _upper_rim(q: Vector2) -> float:
	return UPPER_FACE+3 if q.y<343 and q.x>-80 and q.x<112 else LIP-.05


## Seat of a front cover screw along the shafts.
static func screw_seat(p: Vector2) -> float:
	return DISH_SEAT if p==UPPER[0] else LIP-3.5


## Rim of the upper cover from the joint to the face, both sides, with the
## step behind the band and the rounded edge of the face.
static func _upper_wall(outline: PackedVector2Array) -> Array:
	var ring := Timing.dense(outline,3.0)
	var n := ring.size()
	var inward := PackedVector2Array()
	for i in n:
		var a := (ring[i]-ring[i-1]).normalized()
		var b := (ring[(i+1)%n]-ring[i]).normalized()
		var normal := Vector2(-a.y-b.y,a.x+b.x).normalized()
		inward.append(normal/maxf(.62,normal.dot(Vector2(-a.y,a.x))))
	var at := func(i: int, x: float, slope: float, inset: float) -> Vector3:
		var q := ring[i]
		q.y = lerpf(q.y,minf(q.y,TOP_EDGE),slope)
		return Timing._place(q+inward[i]*inset,x)
	var f := UPPER_FACE
	var rows := [[f+3,1.0,4.0],[LIP-.05,0.0,3.0],[LIP-.05,0.0,0.0],[BAND,.18,0.0],[BAND-.5,.2,1.0],[f+3,1.0,1.0],[f+1.7,1.0,1.25],[f+.6,1.0,2.1],[f,1.0,4.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in n:
		var k := (i+1)%n
		var open: bool = _upper_rim(ring[i])>f+3.5 or _upper_rim(ring[k])>f+3.5
		for r in rows.size()-1:
			if not open and r<5: continue
			var u: Array = rows[r]
			var v: Array = rows[r+1]
			var a: Vector3 = at.call(i,u[0],u[1],u[2])
			var b: Vector3 = at.call(k,u[0],u[1],u[2])
			var c: Vector3 = at.call(k,v[0],v[1],v[2])
			var d: Vector3 = at.call(i,v[0],v[1],v[2])
			for w: Vector3 in [a,c,b,a,d,c]: st.add_vertex(w*MM)
	return [MeshKit._finish(st),Transform3D.IDENTITY]


## The part of the outline that the face fills.
static func _upper_face(outline: PackedVector2Array) -> PackedVector2Array:
	return _first(Geometry2D.intersect_polygons(outline,PackedVector2Array([Vector2(-200,200),Vector2(200,200),Vector2(200,TOP_EDGE),Vector2(-200,TOP_EDGE)])))


## Ribs over face and rim along one straight line.
static func _rib(parts: Array, line: PackedVector2Array, outline: PackedVector2Array, face: PackedVector2Array, clear: Array) -> void:
	var cuts := Geometry2D.intersect_polyline_with_polygon(line,_inset(face,2.4))
	for hole in clear:
		var rest := []
		for piece in cuts: rest.append_array(Geometry2D.clip_polyline_with_polygon(piece,hole))
		cuts.assign(rest)
	for cut in cuts:
		var a: Vector2 = cut[0]
		var b: Vector2 = cut[-1]
		if a.distance_to(b)<3: continue
		parts.append([MeshKit.box(Vector3(1.4,absf(b.y-a.y)+2.0,absf(b.x-a.x)+2.0)),Transform3D(Basis(),Timing._place((a+b)*.5,UPPER_FACE-.3)*MM)])
	var outer := Geometry2D.intersect_polyline_with_polygon(line,outline)
	var inner := Geometry2D.intersect_polyline_with_polygon(line,face)
	for k in mini(outer.size(),inner.size()):
		for end in [0,-1]:
			var a: Vector2 = outer[k][end]
			var b: Vector2 = inner[k][end]
			if _upper_rim(a)<UPPER_FACE+3.5 or a.distance_to(b)>14: continue
			var from := Timing._place(a.lerp(b,.18),BAND)
			var to := Timing._place(b,UPPER_FACE+1.2)
			var along := (to-from).normalized()
			var near := Vector2.RIGHT
			for i in outline.size():
				var u := outline[i]
				var v := outline[(i+1)%outline.size()]
				if Geometry2D.get_closest_point_to_segment(a,u,v).distance_to(a)<.05: near=(v-u).normalized()
			var across := Timing._place(near,0.0).normalized()
			var up := along.cross(across).normalized()
			parts.append([MeshKit.box(Vector3(from.distance_to(to),1.6,2.0)),Transform3D(Basis(along,up,along.cross(up)),((from+to)*.5)*MM)])


static func rear() -> ArrayMesh:
	var outline := rear_outline()
	var duct := _ccw(DUCT)
	duct = BlockHead._fillet(duct,range(duct.size()),2.4)
	var column := _ccw(COLUMN)
	column = BlockHead._fillet(column,range(column.size()),1.4)
	var both := _first(Geometry2D.merge_polygons(duct,column))
	# Both boxes are open at the bottom, where the duct and the column leave.
	for foot in [_ccw([Vector2(-93,0),Vector2(-93,-50),Vector2(-62,-50),Vector2(-62,0)]),
			_ccw([Vector2(-64,0),Vector2(-64,-60),Vector2(-36.6,-60),Vector2(-36.6,0)])]:
		both = _first(Geometry2D.merge_polygons(both,foot))
	var base := _first(Geometry2D.clip_polygons(_ccw(Array(outline)),both))
	var opening := PackedVector2Array(OPENING)
	opening.reverse()
	opening = BlockHead._fillet(opening,range(opening.size()),3)
	var holes := [opening,MeshKit.circle(16.4,Timing.IDLER,40),MeshKit.circle(37,Timing.PUMP,64),
		MeshKit.circle(17.5,Timing.BRACKET_UPPER,40),MeshKit.circle(14.4,BlockHead.TENSIONER_INDEX,36)]
	for side: float in [-1,1]: holes.append(dome(side))
	for p in SMALL: holes.append(MeshKit.circle(3.35,p,20))
	for p in SHARED: holes.append(MeshKit.circle(4.45,p,24))
	var parts := [_plate(base,holes,PLATE,PLATE-3),_wall(Timing.dense(outline),3,PLATE-3,LIP,_rear_rim),
		_plate(_first(Geometry2D.clip_polygons(duct,column)),[],DUCT_FACE+3,DUCT_FACE),
		_wall(Timing.dense(duct,2.0),2.4,DUCT_FACE+3,PLATE,_duct_foot),
		_plate(column,[],COLUMN_FACE+2.4,COLUMN_FACE),_wall(Timing.dense(column,2.0),1.8,COLUMN_FACE+2.4,PLATE,_column_foot),
		_wall(MeshKit.circle(37,Timing.PUMP,64),-2.5,PLATE-3,PLATE-16)]
	for side: float in [-1,1]:
		var cap := dome(side)
		parts.append(_plate(cap,[MeshKit.circle(17.3,Vector2(side*CAM.x,CAM.y),48)],DOME_FACE+2.6,DOME_FACE))
		parts.append(_wall(cap,2.4,PLATE,DOME_FACE+2.6))
	# Lower lip in front of the pump's slanted bar.
	parts.append(_wall(_ccw([Vector2(63,8),Vector2(29.6,-32),Vector2(32.8,-35),Vector2(68,0)]),1.9,-251.8,LIP))
	for p in SMALL.slice(0,2)+UPPER+LOWER:
		var ear: bool = p in UPPER or p in LOWER
		# The post of the middle screw reaches through between the two belt runs to the dish.
		var top := DISH_SEAT+2.6 if p==UPPER[0] else (LIP if ear else -226.1)
		parts.append(Timing._turn([Vector2(2.2 if ear else 3.35,PLATE),Vector2(6.2,PLATE),Vector2(6.2,top),
			Vector2(2.2 if ear else 3.35,top),Vector2(2.2 if ear else 3.35,PLATE)],p,28))
	return MeshKit.merge(parts)


static func upper_outline() -> PackedVector2Array:
	var p := _arc(CAM,RIM+.4,3,90,22)
	p.append_array(_arc(Vector2(-CAM.x,CAM.y),RIM+.4,90,221,30))
	p.append_array(PackedVector2Array([Vector2(-107.8,304),Vector2(-107.8,284)]))
	p.append_array(_arc(UPPER[2],10.8,190,290,8))
	p.append_array(PackedVector2Array([Vector2(-82,266),Vector2(-81,257),Vector2(-65,268.5),Vector2(-12,268.5),Vector2(32,341.5),
		Vector2(100,326.4),Vector2(108.4,323.8),Vector2(116.6,314.6),Vector2(137,340)]))
	p.append_array(_arc(UPPER[1],10.8,258,392,10))
	return p


static func lower_outline() -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-61,166)])
	p.append_array(_arc(LOWER[0],9.8,112,242,9))
	p.append_array(PackedVector2Array([Vector2(-83.3,125),Vector2(-95.3,114),Vector2(-102.3,103),Vector2(-143.3,9)]))
	p.append_array(_arc(LOWER[2],9.3,170,262,7))
	p.append_array(PackedVector2Array([Vector2(-108,-10.4)]))
	p.append_array(_arc(Vector2.ZERO,44,245,318,16))
	p.append_array(PackedVector2Array([Vector2(66,-1.4)]))
	p.append_array(_arc(LOWER[3],9.3,235,325,7))
	p.append_array(PackedVector2Array([Vector2(90.3,21),Vector2(121.3,60)]))
	p.append_array(_arc(Timing.PUMP,47.3,-38,38,12))
	p.append_array(PackedVector2Array([Vector2(133.3,154)]))
	p.append_array(_arc(LOWER[1],9.8,-20,120,10))
	p.append_array(PackedVector2Array([Vector2(97,187),Vector2(68.8,131.4),Vector2(60,122.4),Vector2(48.4,118.6),
		Vector2(4,126),Vector2(-38,133),Vector2(-47,143),Vector2(-49,160)]))
	return p


static func front(top: bool) -> ArrayMesh:
	var outline := upper_outline() if top else lower_outline()
	var screws := UPPER if top else LOWER
	var holes := []
	for p in screws: holes.append(MeshKit.circle(5.6,p,24))
	var face := UPPER_FACE if top else FACE
	var parts := [_upper_wall(outline) if top else _wall(Timing.dense(outline),3,face+3,LIP-.05,_front_rim)]
	if top:
		holes = [MeshKit.circle(15.6,UPPER[0],40),MeshKit.circle(11.4,PLUG,40),MeshKit.circle(5.6,UPPER[1],24),MeshKit.circle(5.6,UPPER[2],24)]
		parts.append(_plate(_inset(_upper_face(outline),4.0),holes,face,face+3))
	else:
		holes.append(MeshKit.circle(29.3,Timing.PUMP,64))
		var disc := MeshKit.circle(STEP,Vector2(0,-2),120)
		parts.append(_plate(_first(Geometry2D.clip_polygons(outline,disc)),holes,face,face+3))
		parts.append(_plate(_first(Geometry2D.intersect_polygons(outline,disc)),[MeshKit.circle(36,Vector2.ZERO,72)],DAMPER_FACE,DAMPER_FACE+3))
	for p in screws:
		if p==UPPER[0]:
			parts.append(Timing._turn([Vector2(15.6,face),Vector2(14.9,face+.5),Vector2(10.9,DISH_SEAT-1.2),Vector2(9.7,DISH_SEAT),Vector2(2.6,DISH_SEAT),
				Vector2(2.6,DISH_SEAT+2.5),Vector2(10.6,DISH_SEAT+2.5),Vector2(12.6,DISH_SEAT+.8),Vector2(15.6,face+3),Vector2(15.6,face)],p,40))
			continue
		# Sunk screw pocket down to the joint.
		parts.append(Timing._turn([Vector2(5.5,face+1),Vector2(7.4,face+1),Vector2(7.4,LIP-.05),Vector2(2.6,LIP-.05),
			Vector2(2.6,LIP-3.5),Vector2(5.5,LIP-3.5),Vector2(5.5,face+1)],p,28))
	if top:
		var edge := _upper_face(outline)
		var clear := [MeshKit.circle(15.2,UPPER[0],32),MeshKit.circle(11.0,PLUG,32),MeshKit.circle(7.2,UPPER[1],24),MeshKit.circle(7.2,UPPER[2],24)]
		for k in range(-6,6): _rib(parts,PackedVector2Array([Vector2((k+.5)*GRID.x,230),Vector2((k+.5)*GRID.x,480)]),outline,edge,clear)
		for k in 8: _rib(parts,PackedVector2Array([Vector2(-190,UPPER[0].y-k*GRID.y),Vector2(190,UPPER[0].y-k*GRID.y)]),outline,edge,clear)
	else:
		# Collar around the crank, the cap over the water pump and the step
		# that follows the damper.
		parts.append(_wall(MeshKit.circle(42,Vector2.ZERO,72),5,DAMPER_FACE,DAMPER_FACE-3))
		parts.append(Timing._turn([Vector2(0,-294.5),Vector2(14.6,-294.5),Vector2(15.4,-293.8),Vector2(15.8,-291.2),Vector2(27.6,-291),
			Vector2(29.2,-289.8),Vector2(29.8,FACE),Vector2(29.8,FACE+3),Vector2(27.2,FACE+3),Vector2(26.8,-288.5),
			Vector2(13.4,-288.7),Vector2(13,-292),Vector2(0,-292)],Timing.PUMP,64))
		for arc: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(MeshKit.circle(STEP,Vector2(0,-2),160,-.6,PI+.6),outline):
			if arc.size()<6: continue
			var band := arc.duplicate()
			for i in range(arc.size()-1,-1,-1): band.append(Vector2(0,-2)+(arc[i]-Vector2(0,-2))*((STEP-3)/STEP))
			parts.append(_plate(band,[],FACE,DAMPER_FACE+3))
	return MeshKit.merge(parts)


## Rubber plug 4667554 in the upper cover, between the two camshafts.
static func plug() -> ArrayMesh:
	var f := UPPER_FACE
	return MeshKit.merge([Timing._turn([Vector2(0,f+2.2),Vector2(8.0,f+2.2),Vector2(8.2,f-1.4),Vector2(9.4,f-3.0),Vector2(12.2,f-3.4),Vector2(14.6,f-2.8),
		Vector2(15.6,f-1.2),Vector2(15.4,f-.02),Vector2(11.2,f-.02),Vector2(11.2,f+3.05),Vector2(12.6,f+3.4),Vector2(12.2,f+4.8),Vector2(0,f+4.8)],PLUG,48)])


static func screws(front_side: bool) -> ArrayMesh:
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var parts := []
	if front_side:
		var tapping := Screw.make(4.8,1.59,25,4.6,5.2)
		for p in UPPER+LOWER: parts.append(Screw.place(tapping,Timing._place(p,screw_seat(p)),Vector3.LEFT))
		return MeshKit.merge(parts)
	for p in SMALL: parts.append(Screw.place(Screw.make(6,1,20,5,6.5),Timing._place(p,PLATE-3),Vector3.LEFT))
	for p in SHARED: parts.append(Screw.place(Screw.make(8,1.25,27,6.5,7.9),Timing._place(p,PLATE-3),Vector3.LEFT))
	return MeshKit.merge(parts)
