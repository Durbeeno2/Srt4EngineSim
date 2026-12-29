## Ghosted reference surfaces of the unibody around the engine: frame rails,
## strut towers, aprons, core support, dash panel and the faces the two
## mounts bolt to. Traced from the frame dimension drawings PL/SRT-4 13 - 8 to
## 13 - 10, Figs. 9 to 11, and scaled on their printed dimensions. The drawing
## and its dimensions hold to a few millimetres. Its place on the engine comes
## from four bay photos: the holes of the upper crossmember, the strut tower
## openings and the fender edges fall on the drawing within 5 mm. The cowl
## height and the depth of the dash panel are estimates. Sheet metal shapes
## between the traced edges are left plain on purpose. Reference only, not a
## casting.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Mount = preload("res://scripts/parts/t850_mounts.gd")
const LeftMount = preload("res://scripts/parts/left_mount.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const MM := .001

## Middle of the car in engine coordinates, and the datum line below it.
const MIDDLE := 120.4
const DATUM := 381.0
static var UP := Vector3(0,cos(CarFit.LEAN),-sin(CarFit.LEAN))
static var AFT := Vector3(0,sin(CarFit.LEAN),cos(CarFit.LEAN))

# Heights over the datum line, stations along the car from the crankshaft, in mm.
const STRUT := Vector2(240,550.5)       # station, distance from the middle
const STRUT_TOP := 831.0
const STRUT_R := 105.0
const STRUT_BORE := 52.0
const STRUT_FLAT := 463.8               # flat side towards the engine, where the bracket of the upper torque strut is bolted
## Rail seen from the side, front to rear: station, lower edge, upper edge.
const RAIL := [[-488,416,543.5],[-395,198,543.5],[-217,198,543.5],[-195,245,543.5],[-137,369,543.5],[-78,430,549],[-28,448,560],
	[11,450,580],[23,449,613],[59,445,613],[95,439,601],[154,428,583],[225,411,561],[315,398,533],[342,432,524]]
## Inner face, outer edge: station, distance from the middle. In front the inner edge follows
## the ear of the controller bracket (PL 8E-12 Fig. 11) and the measured air box. The top view
## draws a line 15 mm further in there.
const INNER := [[-508,485],[-150,484],[-58,464],[109,453],[296,429],[467,342]]
const OUTER := [[-508,534],[-37,534],[62,480],[109,475],[467,470]]
## Upper edge of the apron, where the fender bolts on.
const FENDER := [[-178,739],[109,795],[240,827],[354,833]]
const FENDER_X := 646.9
## Upper crossmember over the radiator: distance from the middle, height, stations of
## its front and rear edge. The edges are traced in 00-engine-bay/05 on both sides and
## in 00-engine-out/07, which agree within 5 mm. The heights come from the drawing.
const CROSS := [[587,735,-243,-163],[560,734.5,-256,-184],[530,731.5,-273,-216],[500,729,-304,-255],[470,720,-342,-285],[440,706.5,-378,-314],
	[415,696,-404,-337],[390,686,-424,-355],[360,670.5,-448,-391],[330,657,-466,-417],[290,653,-472,-418],[0,653,-498,-424]]
## Holes in it: distance, station, radius. Radiator brackets, push pins, lamp screws and the long slots.
const CROSS_HOLES := [[260.5,-431,4.5],[312,-434,5.5],[367.5,-396,4.5],[467,-312,9]]
## Diamond opening in the middle: half width, front and rear corner.
const DIAMOND := Vector3(49,-488,-431)
const LOWER_CROSS := Vector2(-355.5,225.5) # middle and top face
const BUMPER := [-512,417.1,543.5]
const DASH := 472.0
## Lip of the cowl, 13 - 8 Fig. 9: distance from the middle, station.
const COWL := [[0,382],[150,387],[300,412],[430,454],[540,512],[600,567]]
const COWL_TOP := 868.0
## Half width and top of the opening for the exhaust in the dash panel.
const TUNNEL := Vector2(150,480)


static func at(side: float, height: float, station: float) -> Vector3:
	return Vector3(MIDDLE+side,0,0)+UP*(height-DATUM)+AFT*station


static func _read(rows: Array, x: float, col := 1) -> float:
	if x<=rows[0][0]: return rows[0][col]
	for i in range(1,rows.size()):
		if x<=rows[i][0]: return lerpf(rows[i-1][col],rows[i][col],inverse_lerp(rows[i-1][0],rows[i][0],x))
	return rows[-1][col]


## Thin sheet between two edges of the same length, seen from both sides.
static func _sheet(a: PackedVector3Array, b: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in a.size()-1:
		for v in [a[i],b[i],b[i+1],a[i],b[i+1],a[i+1]]: st.add_vertex(v*MM)
	return K._finish(st)


static func _line(points: PackedVector3Array, r := 1.5) -> ArrayMesh:
	return K.tube(points,r,6)


static func _pack(sheets: Array, lines: Array) -> Array:
	var merged := []
	for s in sheets: merged.append([s,Transform3D.IDENTITY])
	var edges := []
	for l in lines: edges.append([_line(l),Transform3D.IDENTITY])
	return [K.merge(merged),K.merge(edges)]


static func _rail(s: float) -> Array:
	var stations := PackedFloat32Array()
	for row in RAIL: stations.append(row[0])
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var edge := PackedVector3Array()
	var foot := PackedVector3Array()
	for x in stations:
		var inner := _read(INNER,x)*s
		var outer := _read(OUTER,x)*s
		var bottom := _read(RAIL,x)
		var top := _read(RAIL,x,2)
		# In front the section is open towards the engine. Its tall side sits
		# outside. Further back the inner side carries the mounts.
		var wall := lerpf(outer,inner,smoothstep(-173,-58,x))
		low.append(at(wall,bottom,x))
		foot.append(at(wall,top,x))
		high.append(at(inner,top,x))
		edge.append(at(outer,top,x))
	return _pack([_sheet(low,foot),_sheet(high,edge)],[low,foot,high,edge,PackedVector3Array([low[0],foot[0]]),PackedVector3Array([low[-1],foot[-1]])])


static func _tower(s: float) -> Array:
	var rings := []
	# Only the dome. Below it the inner panel steps back, and the harness and the ground
	# cable lie in that step in the bay photos. Its shape is not drawn.
	for spec in [[STRUT_R-3,775],[STRUT_R-4,795],[STRUT_R-6,812],[STRUT_BORE,816]]:
		var ring := PackedVector3Array()
		for i in 49:
			var a := TAU*i/48
			ring.append(at(maxf(STRUT.y+s*cos(a)*spec[0],STRUT_FLAT)*s,spec[1],STRUT.x+sin(a)*spec[0]))
		rings.append(ring)
	var sheets := []
	for i in 3: sheets.append(_sheet(rings[i],rings[i+1]))
	var lines := [rings[1],rings[2],rings[3]]
	# Strut studs, 1101.1 mm across the car on the drawing.
	for d:float in [-62.6,62.6]:
		lines.append(PackedVector3Array([at(STRUT.y*s,812,STRUT.x+d),at(STRUT.y*s,STRUT_TOP,STRUT.x+d)]))
	return _pack(sheets,lines)


## Upper rail that carries the fender, and the outer edge of the frame rail below it. The
## lip overhangs: the TIP sensor sits below it, outside its edge, in four bay photos. How
## far the wall lies outside of the lip is an estimate. The sheet between the two rails is
## in neither source and is left open.
static func _apron(s: float) -> Array:
	var top := PackedVector3Array()
	var step := PackedVector3Array()
	var foot := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in 15:
		var x := lerpf(FENDER[0][0],FENDER[-1][0],i/14.)
		top.append(at(FENDER_X*s,_read(FENDER,x),x))
		step.append(at((FENDER_X+52)*s,_read(FENDER,x)-4,x))
		foot.append(at((FENDER_X+56)*s,_read(FENDER,x)-66,x))
		bottom.append(at(_read(OUTER,x)*s,_read(RAIL,x,2),x))
	return _pack([_sheet(step,top),_sheet(foot,step)],[top,step,foot,bottom,
		PackedVector3Array([top[0],step[0],foot[0]]),PackedVector3Array([top[-1],step[-1],foot[-1]])])


## Height of the upper crossmember at a distance from the middle.
static func _height(d: float) -> float:
	for i in range(1,CROSS.size()):
		if d>=CROSS[i][0]: return lerpf(CROSS[i][1],CROSS[i-1][1],clampf(inverse_lerp(CROSS[i][0],CROSS[i-1][0],d),0,1))
	return CROSS[-1][1]


static func _core() -> Array:
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	var rows := CROSS.duplicate()
	var other := []
	for row in CROSS.slice(0,-1): other.push_front([-row[0],row[1],row[2],row[3]])
	for row in rows+other:
		front.append(at(row[0],row[1],row[2]))
		rear.append(at(row[0],row[1],row[3]))
	var sheets := [_sheet(front,rear)]
	var lines := [front,rear,PackedVector3Array([front[0],rear[0]]),PackedVector3Array([front[-1],rear[-1]])]
	for s:float in [-1.0,1.0]:
		for hole in CROSS_HOLES:
			var ring := PackedVector3Array()
			for i in 17:
				var d:float = hole[0]+cos(TAU*i/16)*hole[2]
				ring.append(at(d*s,_height(d),hole[1]+sin(TAU*i/16)*hole[2]))
			lines.append(ring)
	lines.append(PackedVector3Array([at(-DIAMOND.x,653,(DIAMOND.y+DIAMOND.z)*.5),at(0,653,DIAMOND.y),at(DIAMOND.x,653,(DIAMOND.y+DIAMOND.z)*.5),
		at(0,653,DIAMOND.z),at(-DIAMOND.x,653,(DIAMOND.y+DIAMOND.z)*.5)]))
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var c := PackedVector3Array()
	for x:float in [-469.,0.,469.]:
		a.append(at(x,LOWER_CROSS.y,LOWER_CROSS.x-36))
		b.append(at(x,LOWER_CROSS.y,LOWER_CROSS.x+36))
		c.append(at(x,LOWER_CROSS.y-32,LOWER_CROSS.x-36))
	sheets.append_array([_sheet(a,b),_sheet(a,c)])
	lines.append_array([a,b,c])
	var d := PackedVector3Array([at(-534,BUMPER[1],BUMPER[0]),at(534,BUMPER[1],BUMPER[0])])
	var e := PackedVector3Array([at(-534,BUMPER[2],BUMPER[0]),at(534,BUMPER[2],BUMPER[0])])
	sheets.append(_sheet(d,e))
	lines.append_array([d,e])
	return _pack(sheets,lines)


static func _dash() -> Array:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var lip := PackedVector3Array()
	for i in 25:
		var x := lerpf(-600,600,i/24.)
		# The floor tunnel with the exhaust starts here. The opening is an estimate.
		var foot := [300.0]
		if is_equal_approx(absf(x),TUNNEL.x): foot = [300.0,TUNNEL.y] if x<0.0 else [TUNNEL.y,300.0]
		elif absf(x)<TUNNEL.x: foot = [TUNNEL.y]
		for y:float in foot:
			low.append(at(x,y,DASH))
			high.append(at(x,COWL_TOP,maxf(DASH,_read(COWL,absf(x)))))
			lip.append(at(x,COWL_TOP,_read(COWL,absf(x))))
	return _pack([_sheet(low,high),_sheet(high,lip)],[low,high,lip,PackedVector3Array([low[0],high[0]]),PackedVector3Array([low[-1],high[-1]])])


## Faces of the rails that carry the two mounts, with their screw holes and the large
## opening behind each mount. PL 9-58 Fig. 93, 9-142 Fig. 91.
static func _seats() -> Array:
	var sheets := []
	var lines := []
	var right := []
	for p in Mount.RAIL_HOLES: right.append(Mount.leaned(Mount.ISO,Mount.ISO+Mount.CAN+Vector3(-.3,p.x,p.y)))
	var left := []
	for p in LeftMount.RAIL_SEATS: left.append(p+Vector3(LeftMount.SHEET+.2,0,0))
	for set in [[right,Mount.leaned(Mount.ISO,Mount.ISO+Mount.CAN+Vector3(-.3,0,0)),46.0],[left,Vector3(LeftMount.RAIL+.2,LeftMount.EYE.y,LeftMount.EYE.z),44.0]]:
		for h: Vector3 in set[0]:
			var ring := PackedVector3Array()
			for i in 17: ring.append(h+Vector3(0,cos(TAU*i/16),sin(TAU*i/16))*7.0)
			lines.append(ring)
		var c: Vector3 = set[1]
		var box := PackedVector3Array()
		for q in [[-72,-112],[72,-112],[72,112],[-72,112],[-72,-112]]: box.append(c+UP*q[0]+AFT*q[1])
		lines.append(box)
		var bore := PackedVector3Array()
		for i in 49: bore.append(c+Vector3(0,cos(TAU*i/48),sin(TAU*i/48))*(set[2]+2.))
		lines.append(bore)
		if c.x>0.: sheets.append(_sheet(PackedVector3Array([box[0],box[1]]),PackedVector3Array([box[3],box[2]])))
	return _pack(sheets,lines)


## {name: [sheets, edges]}
static func build() -> Dictionary:
	return {"BodyRailRight":_rail(-1),"BodyRailLeft":_rail(1),"BodyTowerRight":_tower(-1),"BodyTowerLeft":_tower(1),
		"BodyApronRight":_apron(-1),"BodyApronLeft":_apron(1),"BodyCoreSupport":_core(),"BodyDashPanel":_dash(),"BodyMountSeats":_seats()}
