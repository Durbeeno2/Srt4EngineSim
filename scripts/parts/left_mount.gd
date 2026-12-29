## Left mount of the SRT-4: arm with bonded bushing 5037978AB on the gear case and
## bracket 4668526AE on the frame rail. PL 9-57 and 9-58 Figs. 92 and 93, 21-80 Fig. 76.
## Arm and bushing are measured in the parts catalog drawing. Both rims of the can fit
## circles there within .3 mm, and the core stands upright in the car. The bracket is
## solved from three product photos and the same drawing, good to about 2 mm. Bracket and
## core stand level, like everything the body holds. Drawn without the weight of the engine.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const AL := Color("#a5a69f")
const BLK := Color("#35383a")
const RUB := Color("#222225")
const ZINC := Color("#b6b5ae")
const STEEL := Color("#8d9092")
const LEAN := -.1798 # the engine leans back in the car, see t850_mounts.gd

# Arm, in the axes of the gearbox. The can lies along the shafts.
const AXIS := Vector2(181.75,41.1) # (up, rearward)
const CAN := [490.8,525.3,528.5,553.8] # rear rim, ring around the middle, front rim
const BORE := 39.3
const PLATE := 12.4
const OUTLINE := [Vector2(175.5,-4.2),Vector2(160.3,-9.8),Vector2(144.3,-17.2),Vector2(128.3,-24.7),Vector2(115.4,-31.1),Vector2(105.8,-35.3),
	Vector2(98.2,-36.0),Vector2(92.1,-33.8),Vector2(88.2,-28.4),Vector2(87.6,-21.5),Vector2(90.1,-9.3),Vector2(93.5,6.8),Vector2(98.4,26.7),Vector2(101.5,43),
	Vector2(103,59.7),Vector2(102.5,72.9),Vector2(100.6,82.2),Vector2(95.8,92.5),Vector2(90.2,103.1),Vector2(84.5,113.7),Vector2(80.4,123.8),
	Vector2(78.9,131.8),Vector2(81.3,138.6),Vector2(86.6,143.0),Vector2(93.3,144.0),Vector2(104.6,138.1),Vector2(121.2,128.1),Vector2(136.3,118.6),
	Vector2(146,110.6),Vector2(161,101.1),Vector2(176,91.6),Vector2(182,86.5),Vector2(186,60),Vector2(186,20)]
# Ribs from the outer feet to the can: foot, can, height at the can, half thickness.
const RIBS := [[Vector2(109.8,-13.1),Vector2(148.5,9.6),548.0,2.2],[Vector2(100.9,119.6),Vector2(149.5,74.6),552.0,3.2]]
# The front rim is cut back above the core, past the head of the upper rail screw.
const CUT := 547.6
const CUT_ANGLES := [40.0,55.5,99.5,104.5]

# Bushing, level in the car: (up, rearward) from the axis, gearbox scale.
const CORE := [484.4,562.6]
const CORE_SHAPE := [Vector2(30.6,0),Vector2(30.2,3.4),Vector2(28.5,6.4),Vector2(26,7.8),Vector2(23.6,7.0),Vector2(21.8,5.4),Vector2(20,4.6),
	Vector2(15.5,4.6),Vector2(13.6,5.4),Vector2(.8,19.3),Vector2(-1,20.2),Vector2(-4,20.2),Vector2(-6,19.0),Vector2(-12.8,11.3),Vector2(-15.6,8),Vector2(-17.5,4.4),Vector2(-18.3,0)]
const SHELL := 37.3 # inside of the steel shell
const WEB := [Vector2(14.6,4.4),Vector2(15.6,7.0),Vector2(17.2,10.4),Vector2(19.6,14.4),Vector2(22.6,18.4),Vector2(26.6,22.6),Vector2(30.6,25.4),
	Vector2(16.0,35.8),Vector2(12.4,31.2),Vector2(8.2,28.2),Vector2(4.4,25.0),Vector2(1.6,21.6),Vector2(-.4,19.4)]
const STOP := [Vector2(8.4,34.6),Vector2(4.6,32.8),Vector2(.8,31.4),Vector2(-4.4,30.1),Vector2(-13.8,29.7),Vector2(-22.6,29.4)]
const FLOOR := [Vector2(-29.6,0),Vector2(-29.5,8.4),Vector2(-28.6,13.4),Vector2(-27.2,17.6),Vector2(-24.4,22.6)]

# Bracket from the axis of the through bolt: x outboard, y up, z rearward, in mm.
# The middle of its outer wall lies on x 0, against the rail.
const WALL := 565.6
const SHEET := 3.2
const BEND := 4.8 # middle of the sheet
const CHEEK := -91.0
const RECESS := 7.9
const RAIL := WALL+SHEET*.5
const TOP := 71.3
const DECK := TOP-SHEET*.5
const EAR := DECK-SHEET
const RAIL_SCREWS := [Vector2(-41,36),Vector2(84,37),Vector2(-40.6,-51.8),Vector2(84.8,-24)] # (forward, up)
const STUD := Vector2(86.5,26.2) # (forward, outboard)
const TRAY_STUDS := [Vector2(-112.5,-22),Vector2(-112.5,-194)]
const TRAY_NUTS := [Vector2(140.4,-22.3),Vector2(143,-196)]
const TRAY_STUD_TOP := 94.0
const ARM_SKEW := .0205
const LIP := Vector3(57.3,4.2,7.0) # start of the front lip, its outer radius, its height
const SWAGE := [Vector2(-4,0),Vector2(-15,-2.0),Vector2(-32,-2.4),Vector2(-44,-.9),Vector2(-56,1.8),Vector2(-68,4.6),Vector2(-78,3.9),Vector2(-94,1.9),Vector2(-112,0),Vector2(-210,0)]

const SEAT_HEAD := 9.0
const RAIL_HEAD := 7.5
const THROUGH_HEAD := 10.5
const NUT_END := -100.3

static var EYE: Vector3 = Fit.at(Vector3(522.3,AXIS.x,AXIS.y))
static var SEATS: Array = [_foot(0),_foot(1),_foot(3)]
static var RAIL_SEATS: Array = RAIL_SCREWS.map(func(p: Vector2) -> Vector3: return level(Vector3(-SHEET*.5,p.y,-p.x)))
static var THROUGH: Vector3 = level(Vector3(SHEET*.5,0,0))
static var NUT_SEAT: Vector3 = level(Vector3(STUD.y,TOP,-STUD.x))


## Screw seat on the plate of the arm. PL 21-80 Fig. 76: the third of the four holes
## in the case stays empty.
static func _foot(i: int) -> Vector3:
	return Fit.at(Vector3(Case.MOUNT_WALL[1]+PLATE,Case.MOUNT_HOLES[i].x,Case.MOUNT_HOLES[i].y))


## Point of the bracket in the block's axes.
static func level(p: Vector3) -> Vector3:
	return Vector3(WALL,EYE.y,EYE.z)+Basis(X,LEAN)*p


static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	for i in p.size(): area += p[i].cross(p[(i+1)%p.size()])
	if area<0: p.reverse()
	return p


static func _mirrored(half: Array) -> PackedVector2Array:
	var p := PackedVector2Array(half)
	for i in range(half.size()-1,-1,-1):
		if half[i].y>0: p.append(Vector2(half[i].x,-half[i].y))
	return _smooth(_ccw(p),.16)


## One round of corner cutting.
static func _smooth(p: PackedVector2Array, cut := .22) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i+1)%p.size()]
		q.append(a.lerp(b,cut))
		q.append(b.lerp(a,cut))
	return q


static func _arc(r: float, a: float, b: float, n: int, c := Vector2.ZERO) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n+1: p.append(c+Vector2(sin(deg_to_rad(lerpf(a,b,float(i)/n))),cos(deg_to_rad(lerpf(a,b,float(i)/n))))*r)
	return p


static func _within(p: PackedVector2Array, v: Vector2) -> float:
	var d := INF
	for i in p.size(): d = minf(d,Geometry2D.get_closest_point_to_segment(v,p[i],p[(i+1)%p.size()]).distance_to(v))
	return d if Geometry2D.is_point_in_polygon(v,p) else -d


static func _dense(p: PackedVector2Array, step: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in p.size():
		var n := maxi(1,ceili(p[i].distance_to(p[(i+1)%p.size()])/step))
		for k in n: q.append(p[i].lerp(p[(i+1)%p.size()],float(k)/n))
	return q


## Body between two height fields over an outline: FRONT and BACK give the height of
## the faces at a point.
static func _formed(outline: PackedVector2Array, holes: Array, front: Callable, back: Callable, step: float, extra := PackedVector2Array()) -> ArrayMesh:
	var edge := _ccw(_dense(outline,step))
	var points := edge.duplicate()
	for h: PackedVector2Array in holes: points.append_array(h)
	for v in extra:
		var free := _within(edge,v)>.5
		for h: PackedVector2Array in holes:
			if _within(h,v)>-.5: free = false
		if free: points.append(v)
	var box := Rect2(edge[0],Vector2.ZERO)
	for v in edge: box = box.expand(v)
	var y := box.position.y+step*.5
	while y<box.end.y:
		var x := box.position.x+step*.5
		while x<box.end.x:
			var v := Vector2(x,y)
			var free := _within(edge,v)>step*.4
			for h: PackedVector2Array in holes:
				if _within(h,v)>-step*.4: free = false
			for w in extra:
				if w.distance_squared_to(v)<2.2: free = false
			if free: points.append(v)
			x += step
		y += step
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for ring: PackedVector2Array in [edge]+holes:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for v in ring:
			a.append(Vector3(v.x,v.y,front.call(v)))
			b.append(Vector3(v.x,v.y,back.call(v)))
		BlockHead._strip(st,a,b)
	var tris := Geometry2D.triangulate_delaunay(points)
	st.set_smooth_group(1)
	for i in range(0,tris.size(),3):
		var q := [points[tris[i]],points[tris[i+1]],points[tris[i+2]]]
		var mid: Vector2 = (q[0]+q[1]+q[2])/3.0
		var keep := Geometry2D.is_point_in_polygon(mid,edge)
		for h: PackedVector2Array in holes:
			if Geometry2D.is_point_in_polygon(mid,h): keep = false
		if not keep: continue
		if (q[1]-q[0]).cross(q[2]-q[0])<0: q = [q[0],q[2],q[1]]
		for v: Vector2 in [q[0],q[2],q[1]]: st.add_vertex(Vector3(v.x,v.y,front.call(v))*K.MM)
		for v: Vector2 in q: st.add_vertex(Vector3(v.x,v.y,back.call(v))*K.MM)
	return K._finish(st)


# Flat sheets of the bracket. (forward, up) at x, (outboard, forward) at a height and
# (outboard, up) at a station.
static func _side(parts: Array, outline: PackedVector2Array, holes: Array, x: float, thick := SHEET) -> void:
	parts.append(F.piece(BlockHead._drilled(_ccw(outline),holes,thick),X*x,Basis(Vector3.FORWARD,Y,X)))


static func _deck(parts: Array, outline: PackedVector2Array, holes: Array, y: float, thick := SHEET) -> void:
	parts.append(F.piece(BlockHead._drilled(_ccw(outline),holes,thick),Y*y,Basis(X,Vector3.FORWARD,Y)))


static func _cross(parts: Array, outline: PackedVector2Array, holes: Array, origin: Vector3, skew := 0.0) -> void:
	var along := Vector3(1,0,skew).normalized()
	parts.append(F.piece(BlockHead._drilled(_ccw(outline),holes,SHEET),origin,Basis(along,Y,along.cross(Y))))


## Quarter bend of the sheet along the line A to B where the middles of two flat sheets
## would meet. U and V point from there into the two sheets.
static func _bend(parts: Array, a: Vector3, b: Vector3, u: Vector3, v: Vector3) -> void:
	var shape := PackedVector2Array()
	for i in 9:
		var f := PI*.5*i/8.0
		shape.append(Vector2(BEND,BEND)-Vector2(sin(f),cos(f))*(BEND+SHEET*.5))
	for i in 9:
		var f := PI*.5*(8-i)/8.0
		shape.append(Vector2(BEND,BEND)-Vector2(sin(f),cos(f))*(BEND-SHEET*.5))
	parts.append(F.piece(K.extrude(_ccw(shape),a.distance_to(b)),(a+b)*.5,Basis(u,v,u.cross(v))))


static func _hexagon(across: float) -> PackedVector2Array:
	return K.circle(across/sqrt(3.0),Vector2.ZERO,6)


## Aluminium arm: plate on the case, can around the bushing, two ribs.
static func arm() -> Array:
	var parts := []
	var rim := _smooth(PackedVector2Array(OUTLINE))
	var can := K.circle(47.2,AXIS,72)
	rim = _ccw(Geometry2D.merge_polygons(rim,can)[0])
	var holes := [K.circle(BORE+3.0,AXIS,72)]
	for i in [0,1,3]: holes.append(K.circle(5.4,Case.MOUNT_HOLES[i],32))
	# The plate stops inside the wall of the can.
	parts.append(F.piece(BlockHead._drilled(Case._dense(rim,5.0),holes,PLATE-.03),X*(CAN[1]-PLATE*.5+.015),YZ))
	var middle := Vector3(0,AXIS.x,AXIS.y)
	var turn := Basis(Quaternion(Y,X))
	parts.append(F.turn([[BORE,CAN[0]],[45.8,CAN[0]],[46.8,CAN[0]+1.0],[48.2,CAN[1]-.2],[48.8,CAN[1]+.6],[48.8,CAN[2]-.4],[47.3,CAN[2]+.8],[47.0,CUT],[BORE,CUT],[BORE,CAN[0]]],middle,turn,96))
	# Front rim. The floor of the cut runs out in two slopes.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings: Array[PackedVector3Array] = []
	for r in 6: rings.append(PackedVector3Array())
	for i in 180:
		var a := i*2.0
		var t := clampf((a-CUT_ANGLES[1])/(CUT_ANGLES[0]-CUT_ANGLES[1]),0,1) if a<78.0 else clampf((a-CUT_ANGLES[2])/(CUT_ANGLES[3]-CUT_ANGLES[2]),0,1)
		var top := lerpf(CUT-.5,CAN[3],t)
		var way := Vector3(0,sin(deg_to_rad(a)),cos(deg_to_rad(a)))
		var lip := minf(1.0,maxf(.05,top-CUT))
		var rows := [[BORE,CUT-.5],[47.0,CUT-.5],[lerpf(47.0,46.1,(top-CUT)/(CAN[3]-CUT)),maxf(CUT-.5,top-lip)],[45.4,top],[BORE+.6,top],[BORE,maxf(CUT-.5,top-.6)]]
		for k in 6: rings[k].append(middle+way*rows[k][0]+X*rows[k][1])
	for k in 6: BlockHead._strip(st,rings[k],rings[(k+1)%6])
	parts.append([K._finish(st),Transform3D.IDENTITY])
	for rib: Array in RIBS:
		var from: Vector2 = rib[0]
		var to: Vector2 = rib[1]
		var way := Vector3(0,to.x-from.x,to.y-from.y)
		var length := way.length()
		way = way.normalized()
		var height: float = rib[2]-CAN[1]
		var half: float = rib[3]
		# Tapered towards the foot, with a round nose.
		var outline := PackedVector2Array([Vector2(-1.5,0),Vector2(-.4,half*.55),Vector2(1.8,half*.8),Vector2(length,half),Vector2(length,-half),Vector2(1.8,-half*.8),Vector2(-.4,-half*.55)])
		var body := _formed(outline,[],func(p: Vector2) -> float: return maxf(.05,height*clampf(p.x/length,0,1)),func(_p: Vector2) -> float: return -2.0,2.6)
		parts.append(F.piece(body,Vector3(CAN[1],from.x,from.y),Basis(way,X.cross(way),X)))
	return parts


## Steel shell of the bushing, pressed into the can.
static func shell() -> Array:
	return [F.turn([[SHELL,CAN[0]+.8],[BORE-.02,CAN[0]+.8],[BORE-.02,CAN[3]-1.4],[SHELL,CAN[3]-1.4],[SHELL,CAN[0]+.8]],Vector3(0,AXIS.x,AXIS.y),Basis(Quaternion(Y,X)),96)]


## Rubber: two webs that carry the core, one stop on each side and one below. The space
## around the knob of the core stays open. Its negative is the insert set 665 for this mount.
static func rubber() -> Array:
	var parts := []
	var middle: float = (CORE[0]+CORE[1])*.5
	var frame := Basis(X,LEAN)*YZ
	var out := []
	var r := SHELL-.03
	out.append([_mirrored(CORE_SHAPE),0.0])
	for s: float in [-1.0,1.0]:
		var web := PackedVector2Array()
		for v: Vector2 in WEB: web.append(Vector2(v.x,v.y*s))
		var stop := PackedVector2Array()
		for v: Vector2 in STOP: stop.append(Vector2(v.x,v.y*s))
		for i in 13:
			var a := lerpf(-39.0,12.6,i/12.0)
			stop.append(Vector2(sin(deg_to_rad(a)),cos(deg_to_rad(a))*s)*(r+1.0))
		out.append([web,1.0])
		out.append([stop,2.0])
	var base := _mirrored(FLOOR)
	var low := PackedVector2Array()
	for v: Vector2 in FLOOR: low.append(v)
	for i in 15: low.append(Vector2(-cos(deg_to_rad(lerpf(-42.0,42.0,1.0-i/14.0))),sin(deg_to_rad(lerpf(-42.0,42.0,1.0-i/14.0))))*(r+1.0))
	for i in range(FLOOR.size()-1,0,-1): low.append(Vector2(FLOOR[i].x,-FLOOR[i].y))
	out.append([low,2.0])
	var bore := K.circle(r,Vector2.ZERO,96)
	var knob: PackedVector2Array = _mirrored(CORE_SHAPE)
	for item: Array in out.slice(1):
		for piece in Geometry2D.intersect_polygons(_ccw(item[0]),bore):
			for body: PackedVector2Array in Geometry2D.clip_polygons(piece,Geometry2D.offset_polygon(knob,.12)[0]):
				if body.size()<5 or Geometry2D.is_polygon_clockwise(body): continue
				# The free faces of the webs dip towards the core.
				var face := func(p: Vector2) -> float: return lerpf(24.8,30.0,smoothstep(15.0,34.0,p.length())) if item[1]==1.0 else 29.6
				var mesh := _formed(body,[],face,func(p: Vector2) -> float: return -face.call(p),3.0)
				parts.append([mesh,Transform3D(frame,Vector3(0,0,0))])
	# Thin skin on the shell between the webs and stops.
	parts.append([K.lathe(PackedVector2Array([Vector2(r-1.5,-30.2),Vector2(r,-30.2),Vector2(r,30.2),Vector2(r-1.5,30.2),Vector2(r-1.5,-30.2)]),96),Transform3D(Basis(Quaternion(Y,X)),Vector3.ZERO)])
	var at := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*Fit.SCALE),Vector3(Fit.at(Vector3(middle,0,0)).x,EYE.y,EYE.z)*K.MM)
	for part: Array in parts: part[1] = at*part[1]
	return parts


## Extruded core with the bore of the through bolt.
static func core() -> Array:
	var shape := _mirrored(CORE_SHAPE)
	for i in shape.size(): shape[i] *= Fit.SCALE
	var length: float = (CORE[1]-CORE[0])*Fit.SCALE
	var middle := Fit.at(Vector3((CORE[0]+CORE[1])*.5,0,0)).x
	return [F.piece(BlockHead._drilled(shape,[K.circle(6.45,Vector2.ZERO,32)],length),Vector3(middle,EYE.y,EYE.z),Basis(X,LEAN)*YZ)]


## Outline with rounded corners, each point as (x, y, radius).
static func _rounded(points: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points.size():
		var c := Vector2(points[i].x,points[i].y)
		var a := Vector2(points[i-1].x,points[i-1].y)-c
		var b := Vector2(points[(i+1)%points.size()].x,points[(i+1)%points.size()].y)-c
		var half := absf(a.angle_to(b))*.5
		var r: float = points[i].z
		if r<=0.0 or half>PI*.5-.01:
			p.append(c)
			continue
		var reach := minf(r/tan(half),minf(a.length(),b.length())*.49)
		var turn := reach*tan(half)
		var hub := c+(a.normalized()+b.normalized()).normalized()*(turn/sin(half))
		var from := c+a.normalized()*reach-hub
		var sweep := from.angle_to(c+b.normalized()*reach-hub)
		var n := clampi(ceili(absf(sweep)*sqrt(turn)*2.2),2,14)
		for k in n+1: p.append(hub+from.rotated(sweep*k/n))
	return _ccw(p)


## Rail bracket: outer wall with the ear over the rail, rear wall with the tray strip and
## front arm in one sheet, the box with its inner cheek in a second one.
static func frame() -> Array:
	var parts := []
	var low := EAR-BEND
	var high := DECK-BEND
	# Wall against the rail.
	var holes := [K.circle(7.55,Vector2.ZERO,36),K.circle(6.8,RAIL_SCREWS[0],28),K.circle(5.3,RAIL_SCREWS[1],28),K.circle(5.3,RAIL_SCREWS[2],28),
		K.circle(6.8,RAIL_SCREWS[3],28),K.circle(3.2,Vector2(61,-23),20),K.circle(2.5,Vector2(18.5,9),16),K.circle(3.0,Vector2(-54,32),16)]
	_side(parts,_rounded([Vector3(-57.2,-74.4,0),Vector3(-23,-70,3),Vector3(-15.4,-69,1.5),Vector3(-14.2,-75.8,0),Vector3(16.1,-75.8,0),Vector3(16.5,-55.5,4),Vector3(26,-47.2,5),
		Vector3(44,-46,8),Vector3(84,-33.5,10),Vector3(106,-22,12),Vector3(123.6,-12.6,0),Vector3(123.6,57.4,0),Vector3(118,58.6,1.5),Vector3(117,low,0),Vector3(-30,low,0),
		Vector3(-30.4,58.8,1.5),Vector3(-57.2,62.4,0)]),holes,0)
	# Tab below the wall with a turned out tip.
	parts.append(F.piece(K.extrude(_rounded([Vector3(-14.2,-4.2,4),Vector3(16.1,-4.2,4),Vector3(16.1,5.2,0),Vector3(-14.2,5.2,0)]),SHEET),
		Vector3(1.5,-79.8,0),Basis(Z,.32)*Basis(Vector3.FORWARD,Y,X)))
	_bend(parts,Vector3(0,EAR,-117),Vector3(0,EAR,30),-Y,X)
	_deck(parts,_rounded([Vector3(BEND,-29.6,0),Vector3(18.4,-29.6,9),Vector3(25,47,20),Vector3(45.4,83,10),Vector3(42.6,94,8),Vector3(23.6,118.8,7),Vector3(BEND,118.8,0)]),
		[K.circle(6.0,Vector2(STUD.y,STUD.x),32)],EAR)
	# Rear wall with the strip under the battery tray.
	_bend(parts,Vector3(0,-74.4,62),Vector3(0,62.4,62),Vector3.FORWARD,-X)
	_cross(parts,_rounded([Vector3(-BEND,-74.4,0),Vector3(-13,-72,5),Vector3(-38,-46,10),Vector3(-87,-12,14),Vector3(-104,-1,12),Vector3(-134,17,12),Vector3(-172,35,14),Vector3(-190,41,10),
		Vector3(-207.4,49,6),Vector3(-207.4,high,0),Vector3(-6.4,high,0),Vector3(-BEND,62.4,0)]),
		[_rounded([Vector3(-35,-22,5),Vector3(-27.6,-19.4,4.5),Vector3(-21.4,44,7),Vector3(-46,44.4,8),Vector3(-75,40.6,6),Vector3(-73.4,6,8)])],Z*62.0)
	_bend(parts,Vector3(-6.4,DECK,62),Vector3(-207.4,DECK,62),-Y,Z)
	_deck(parts,_rounded([Vector3(-1,-66.8,0),Vector3(-5.6,-125.6,4),Vector3(-35.2,-125.6,4),Vector3(-38.8,-84.2,11),Vector3(-178.6,-85.4,11),Vector3(-179.8,-127.6,4),
		Vector3(-205.8,-127.6,4),Vector3(-207.4,-66.8,0)]),[],DECK)
	for p: Vector2 in TRAY_STUDS:
		var foot := Vector3(p.y,TOP-.6,-p.x)
		parts.append(F.turn([[0,-5.4],[8.4,-5.4],[9.3,-4.8],[9.3,-3.0],[8.9,-2.5],[0,-2.5]],foot,Basis.IDENTITY,32))
		parts.append(F.turn([[0,-1],[2.45,-1],[2.45,TRAY_STUD_TOP-TOP-5.0],[1.9,TRAY_STUD_TOP-TOP-4.0],[1.7,TRAY_STUD_TOP-TOP+.2],[1.3,TRAY_STUD_TOP-TOP+.6],[0,TRAY_STUD_TOP-TOP+.6]],foot,Basis.IDENTITY,16))
		parts.append([Bolt.thread(3,1.0,0,TRAY_STUD_TOP-TOP-4.8,16),Transform3D(Basis.IDENTITY,foot*K.MM)])
	_front_arm(parts,high)
	# Box over the mount. Its top carries on over the ear and is welded down around the stud.
	var window := _rounded([Vector3(-9.5,-33.4,10),Vector3(-79.2,-33.0,7),Vector3(-85.0,-12,24),Vector3(-85.0,14,24),Vector3(-80.4,38.6,8),Vector3(-8.4,36.4,7)])
	var top := _rounded([Vector3(CHEEK+BEND,-59.3,0),Vector3(-8.6,-59.3,4),Vector3(-6,-44.4,10),Vector3(11.6,-15,14),Vector3(14.6,41,24),Vector3(34,70,0),Vector3(14,96,0),
		Vector3(-1,82.6,3),Vector3(-17.5,LIP.x,3),Vector3(CHEEK+BEND,LIP.x,0)])
	top = Geometry2D.merge_polygons(top,K.circle(17,Vector2(STUD.y,STUD.x),44))[0]
	_deck(parts,top,[window,K.circle(6.0,Vector2(STUD.y,STUD.x),32)],DECK)
	_bend(parts,Vector3(CHEEK,DECK,59.3),Vector3(CHEEK,DECK,-LIP.x),-Y,X)
	# Turned down lip along the front of the top.
	for run: Array in [[Vector2(CHEEK+BEND,LIP.x),Vector2(-17.5,LIP.x)],[Vector2(-17.5,LIP.x),Vector2(-1,82.6)]]:
		var a := Vector3(run[0].x,TOP,-run[0].y)
		var b := Vector3(run[1].x,TOP,-run[1].y)
		var along := (b-a).normalized()
		var ahead := along.cross(Y) if along.cross(Y).z<0 else Y.cross(along)
		var shape := PackedVector2Array()
		for i in 7: shape.append(Vector2(sin(PI*i/12.0),cos(PI*i/12.0)-1.0)*LIP.y)
		shape.append(Vector2(LIP.y,-LIP.z))
		shape.append(Vector2(LIP.y-SHEET,-LIP.z))
		for i in 5: shape.append(Vector2(sin(PI*(4-i)/8.0),cos(PI*(4-i)/8.0))*(LIP.y-SHEET)-Vector2(0,LIP.y))
		parts.append(F.piece(K.extrude(_ccw(shape),a.distance_to(b)+(.0 if run[0].x<-20 else .8)),(a+b)*.5,Basis(ahead,Y,ahead.cross(Y))))
	parts.append(F.piece(_cheek(high),X*CHEEK,Basis(Vector3.FORWARD,Y,X)))
	# Weld seams of the two sheets: box to rear wall on both sides of the corner, top to ear.
	parts.append(F.piece(K.extrude(PackedVector2Array([Vector2(-66,TOP-1),Vector2(-61,TOP-4),Vector2(-57,TOP-2.6),Vector2(-53.9,TOP-.1),Vector2(-55.7,TOP+.5),Vector2(-58.6,TOP+.9),Vector2(-62.0,TOP+.7)]),66),
		X*-51.0,Basis(Vector3.FORWARD,Y,X)))
	var seam := PackedVector3Array()
	var size := PackedFloat32Array()
	for row: Array in [[-10.0,1.0],[-6.0,2.8],[0.0,4.0],[8.0,4.4],[30.0,4.4],[52.0,4.3],[60.0,3.6],[65.0,2.4]]:
		seam.append(Vector3(CHEEK-1.0,row[0],60.0))
		size.append(row[1])
	parts.append([K.tube(seam,size,20),Transform3D.IDENTITY])
	for i in 5:
		var a := Vector2.from_angle(lerpf(1.02,2.22,i/5.0))*16.6
		var b := Vector2.from_angle(lerpf(1.02,2.22,(i+1)/5.0))*16.6
		parts.append([K.tube(PackedVector3Array([Vector3(STUD.y+a.x,EAR+2.6,-STUD.x-a.y),Vector3(STUD.y+b.x,EAR+2.6,-STUD.x-b.y)]),2.1,10),Transform3D.IDENTITY])
	# Weld nut of the through bolt in the recess, inboard side.
	var floor_in := CHEEK+RECESS-SHEET*.5
	var plate := Geometry2D.convex_hull(K.circle(8,Vector2(19.2,9),20)+K.circle(8,Vector2(-19.2,9),20)+K.circle(12.4,Vector2.ZERO,28))
	plate.resize(plate.size()-1)
	_side(parts,plate,[K.circle(6.15,Vector2.ZERO,28),K.circle(3,Vector2(19.2,9.2),16),K.circle(3,Vector2(-18.4,9.2),16)],floor_in-1.45,3.0)
	var hex := PackedVector2Array()
	for v in _hexagon(18): hex.append(v.rotated(PI/6))
	_side(parts,hex,[K.circle(6.15,Vector2.ZERO,28)],(floor_in-2.9+NUT_END)*.5,floor_in-2.9-NUT_END)
	var out := Transform3D(Basis(X,LEAN),Vector3(WALL,EYE.y,EYE.z)*K.MM)
	for part: Array in parts: part[1] = out*part[1]
	return parts


## Front arm of the bracket. A swage sets its lower edge back between the wall and the
## hook, the upper edge stays straight and carries two flanges for the battery tray.
static func _front_arm(parts: Array, high: float) -> void:
	var turn := Vector3(1,0,ARM_SKEW).normalized()
	var aft := turn.cross(Y)
	var at := func(x: float, y: float) -> Vector3: return Vector3(0,0,-128.3)+turn*x+Y*y
	_bend(parts,Vector3(0,-9,-128.4),Vector3(0,57.4,-128.4),Z,-X)
	# Pressed gusset in the corner.
	var dart := PackedVector2Array()
	for i in 9: dart.append(Vector2(cos(PI*(i-4)/8.0)*5.4,sin(PI*(i-4)/8.0)*4.4))
	parts.append([K.lathe(dart,20),Transform3D(Basis.IDENTITY,Vector3(-4.6,27.6,-124.0)*K.MM)])
	var face := func(p: Vector2) -> float: return _swage(p)
	var body := _formed(_rounded([Vector3(-BEND,-8.6,0),Vector3(-22,2,16),Vector3(-34,8,16),Vector3(-66,16.2,16),Vector3(-81,24,14),Vector3(-110,29.4,24),Vector3(-152,40,24),Vector3(-190,50.5,14),
		Vector3(-205.6,58.6,4),Vector3(-205.8,high,0),Vector3(-149.4,high,0),Vector3(-148.4,56.6,4.4),Vector3(-137.2,56.6,4.4),Vector3(-136.5,91.6,0),Vector3(-107,91.6,0),
		Vector3(-105.8,57.8,4.4),Vector3(-95.6,57.8,4.4),Vector3(-94,high,0),Vector3(-9.4,high,0),Vector3(-8.8,55.4,3),Vector3(-BEND,57.4,0)]),
		[K.circle(6.0,Vector2(-122.7,62.5),28),K.circle(3.5,Vector2(-181,60),20)],
		func(p: Vector2) -> float: return face.call(p)+SHEET*.5,func(p: Vector2) -> float: return face.call(p)-SHEET*.5,4.0)
	parts.append(F.piece(body,Vector3(0,0,-128.3),Basis(turn,Y,aft)))
	for ends: Array in [[-9.4,-94.0],[-149.4,-205.8]]: _bend(parts,at.call(ends[0],DECK),at.call(ends[1],DECK),-Y,-aft)
	# Upper end of the hook, bent back a little.
	parts.append(F.piece(K.extrude(_rounded([Vector3(-136.5,-.5,0),Vector3(-107,-.5,0),Vector3(-109.6,15.7,4),Vector3(-134.6,15.7,4)]),SHEET),
		at.call(0.0,91.4),Basis(X,.17)*Basis(turn,Y,aft)))
	_deck(parts,_rounded([Vector3(-9.4,128.4+BEND,0),Vector3(-9,148.9,3),Vector3(-36.8,148.9,3),Vector3(-38.6,143.8,3),Vector3(-90,143.8,4),Vector3(-94,130.2+BEND,0)]),
		[K.circle(3.3,Vector2(TRAY_NUTS[0].y,TRAY_NUTS[0].x),20)],DECK)
	_deck(parts,_rounded([Vector3(-149.4,131.3+BEND,0),Vector3(-148.8,150.7,3),Vector3(-205.8,150.9,4),Vector3(-205.8,132.5+BEND,0)]),
		[K.circle(3.3,Vector2(TRAY_NUTS[1].y,TRAY_NUTS[1].x),20)],DECK)
	for p: Vector2 in TRAY_NUTS: _deck(parts,_shifted(_hexagon(11),Vector2(p.y,p.x)),[K.circle(3.1,Vector2(p.y,p.x),16)],TOP-SHEET-2.6,5.2)


## Rearward set of the front arm at (outboard, up), from the lower edge in two photos.
static func _swage(p: Vector2) -> float:
	var d: float = SWAGE[-1].y
	for i in range(1,SWAGE.size()):
		if p.x>=SWAGE[i].x:
			d = lerpf(SWAGE[i].y,SWAGE[i-1].y,smoothstep(0.0,1.0,inverse_lerp(SWAGE[i].x,SWAGE[i-1].x,minf(p.x,SWAGE[0].x))))
			break
	return d*(1.0-smoothstep(14.0,52.0,p.y))


static func _shifted(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p: q.append(v+by)
	return q


## Distance inside the edge of the recess for the core. (forward, up)
static func _inside(p: Vector2) -> float:
	return maxf(11.6-Vector2(absf(p.x+.4)-19.4,p.y-8.4).length(),minf(minf(20.8-p.x,p.x+24.4),19.8-p.y))


## How far the recess stands in from the plane of the cheek. The tab below it leans back
## out, a lead-in over the end of the core. (forward, up)
static func recess(p: Vector2) -> float:
	return smoothstep(0.0,4.6,_inside(p))*(RECESS if p.y>-12.0 else lerpf(RECESS,-1.0,clampf((-12.0-p.y)/18.0,0,1)))


static func _cheek(high: float) -> ArrayMesh:
	var edge := _rounded([Vector3(-59.3,high,0),Vector3(-59.3,-4.6,1.5),Vector3(-27,-12,8),Vector3(-20.6,-15.6,2),Vector3(-13.6,-17,3),Vector3(-8.6,-25.4,5),Vector3(-3.6,-30,5),Vector3(12.6,-30,5),
		Vector3(17.6,-25.4,5),Vector3(18.6,-16,2),Vector3(37,-15,7),Vector3(43.4,1,12),Vector3(55,30,14),Vector3(56.4,48,12),Vector3(LIP.x,high,0)])
	var hole := PackedVector2Array()
	for i in 32: hole.append(Vector2(-43+13.0*cos(TAU*i/32),34.5+10.8*sin(TAU*i/32)))
	return _formed(edge,[hole,K.circle(6.6,Vector2.ZERO,28)],
		func(p: Vector2) -> float: return recess(p)+SHEET*.5,func(p: Vector2) -> float: return recess(p)-SHEET*.5,3.0,_contours())


## Points on level lines of the recess wall. They keep its edges smooth.
static func _contours() -> PackedVector2Array:
	var points := PackedVector2Array()
	for level_line: float in [0.0,1.1,2.3,3.5,4.6]:
		for i in 150:
			var way := Vector2.from_angle(TAU*i/150)
			var from := Vector2(-1.8,2)
			var a := 0.0
			var b := 60.0
			for k in 24:
				var m := (a+b)*.5
				if _inside(from+way*m)>level_line: a = m
				else: b = m
			points.append(from+way*a)
	return points


static func _pack(out: Dictionary, name: String, parts: Array, col: Color, travel: Vector3, metal := .61, place := Transform3D.IDENTITY) -> void:
	if place!=Transform3D.IDENTITY:
		for part: Array in parts: part[1] = place*(part[1] if part.size()>1 else Transform3D.IDENTITY)
	out[name] = [K.merge(parts),col,metal,travel*K.MM]


## Screw 6102067AA of both mounts: washer, 13 mm hexagon and plain pilot from a photo of the part.
static func rail_screw() -> ArrayMesh:
	return K.merge([[Bolt.make(8,1.25,30.8,RAIL_HEAD,10.4,true)],
		[K.lathe(PackedVector2Array([Vector2(0,28.9),Vector2(2.95,28.9),Vector2(2.95,34.4),Vector2(2.3,35),Vector2(0,35)]),16)]])


static func add(out: Dictionary) -> void:
	var box := Fit.frame()
	_pack(out,"TransMountArm",arm(),AL,X*49,.61,box)
	_pack(out,"TransMountShell",shell(),STEEL,X*80,.61,box)
	_pack(out,"TransMountIsolator",rubber(),RUB,X*150,.025)
	_pack(out,"TransMountCollar",core(),ZINC,X*235)
	_pack(out,"TransMountFrame",frame(),BLK,Y*135)
	var screws := []
	for p: Vector3 in SEATS: screws.append(Bolt.place(Bolt.make(10,1.5,30,SEAT_HEAD,10.5,true),p+X*.03,X))
	_pack(out,"TransMountBolts",screws,ZINC,X*110)
	var rail := []
	for p: Vector3 in RAIL_SEATS: rail.append(Bolt.place(rail_screw(),p-X*.03,-X))
	_pack(out,"TransMountFrameBolts",rail,ZINC,-X*65)
	# Length and flange from the drawing, the size from its shank and the bore of the core.
	_pack(out,"TransMountThroughBolt",[Bolt.place(Bolt.make(12,1.75,110,THROUGH_HEAD,14),THROUGH+X*.03,X)],ZINC,X*159)
	var up := Basis(X,LEAN)*Y
	var nut := K.merge([[BlockHead._drilled(_hexagon(13),[K.circle(3.45,Vector2.ZERO,24)],7.0),Transform3D(Basis(X,-PI/2),Y*4.7*K.MM)],
		[K.lathe(PackedVector2Array([Vector2(3.45,0),Vector2(8.9,0),Vector2(8.9,1.2),Vector2(7.2,2.0),Vector2(3.45,2.0),Vector2(3.45,0)]),28)]])
	_pack(out,"TransMountFrameNut",[[nut,Transform3D(Basis(X,LEAN),NUT_SEAT*K.MM)]],ZINC,up*60)
