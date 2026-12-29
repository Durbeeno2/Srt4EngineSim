## T850 clutch housing. Wall, cone and pocket depths from the section PL
## 21-53 Fig. 1. The bore, starter pocket, bolt face and lightening pockets
## are traced in the solved views 1000639463 and 1000639464. The long rib,
## the plug, the tag and the fork housing are fitted to 1000639458 and 59
## through the same cameras. Millimetres in the unmirrored engine frame;
## angles run from +Y toward +Z.
extends RefCounted

const C = preload("res://scripts/parts/t850_case.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const ForkWindow = preload("res://scripts/parts/t850_fork_window.gd")
const Clutch = preload("res://scripts/parts/t850_clutch.gd")
const Tower = preload("res://scripts/parts/t850_shift.gd")
const Throttle = preload("res://scripts/parts/throttle_unit.gd")
const AX := Vector3.RIGHT
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const N := 144
const WALL := 6.0
const RIM := 158.0
# Rear face of the bolt flange. The ears finish 1–2 mm higher.
const BACK := 237.0
const POCKET := 228.05

# Outside of the gear case where the bowl runs into it.
const CORE := [Vector2(71.8,11.9),Vector2(70.4,63.2),Vector2(66.3,112.2),Vector2(59.7,150.9),Vector2(6.3,153.2),
	Vector2(-28.6,150),Vector2(-63.4,146.9),Vector2(-92.5,135.2),Vector2(-111.3,120.5),Vector2(-123.7,102.3),
	Vector2(-129.9,82.7),Vector2(-130.1,62.6),Vector2(-126.2,40.8),Vector2(-119.4,21.4),Vector2(-108.5,0.3),
	Vector2(-92.5,-20.4),Vector2(-71.8,-38.6),Vector2(-53.6,-51),Vector2(-36.7,-60.5),Vector2(-15.9,-68.7),
	Vector2(8.7,-68.5),Vector2(30,-64.5),Vector2(51.2,-51.6),Vector2(66.3,-32),Vector2(76.3,-9.7)]
# Outer cone of the bowl: radius at a station and the fall per millimetre.
const CONE := [290.6,144.0,1.575]
# The starter pocket is a funnel round the pinion axis with a small round floor. Its flanks
# run straight into the bore. Opening and floor from 1000639463, the outside where it leaves
# the flange from 1000639458 and 1000639459, which agree within 3 mm, depth from PL Fig. 1.
const DRUM := [[228,46],[236.6,43.6],[237.3,41.8],[238.5,40.2],[241,38.6],[250,34.6],[260,30.6],[264,28.6],[266.5,26.2],[268.5,25.2],[277,24.6],[280.5,23.2],[282,20],[282,0]]
const DRUM_IN := [[217.4,46.2],[219,45.2],[228,39.6],[236,35.4],[250,29.2],[260,25.2],[265,22.6],[267.5,20],[269,19.2],[275,19],[276,18],[276,0]]
# Normals of the two flanks, degrees from straight forward.
const FLANKS := [-49.5,69.0]
# Middle of the opening beside the pinion axis and how much closer the flanks run than the
# arc between them, from a fit through 22 points of its edge in 1000639463 (within 1.2 mm).
const MOUTH_SHIFT := Vector2(1.9,-1.35)
const FLANK_IN := 2.2
# Outside of the cup over the final drive pinion.
const CUP := [[303,38],[305,41],[309,43.5],[322,46],[334,48],[340,48]]

const EDGE := [Vector2(131,152.5),Vector2(141,143),Vector2(176,90),Vector2(198.5,57),Vector2(205,40),Vector2(209.5,12),
	Vector2(210.5,0),Vector2(208,-7),Vector2(199,-13),Vector2(195.5,-20),Vector2(188.5,-70),Vector2(186.5,-95),
	Vector2(183.5,-105),Vector2(177,-114),Vector2(165,-120),Vector2(140,-128.5),Vector2(121,-141),Vector2(100,-168),
	Vector2(80,-191.5),Vector2(64,-207),Vector2(55.5,-218.5),Vector2(47.5,-228.5),Vector2(39,-231),Vector2(30,-229.5),
	Vector2(13,-220),Vector2(-12,-208),Vector2(-31,-198),Vector2(-41,-188),Vector2(-49,-177),Vector2(-58,-172.5),
	Vector2(-76,-163),Vector2(-98,-145.5),Vector2(-118,-128),Vector2(-147,-100),Vector2(-156,-91.5),Vector2(-170,-85),
	Vector2(-168.5,-30),Vector2(-164,25),Vector2(-158.5,60),Vector2(-150,71.5),Vector2(-115,130),Vector2(-102,146),
	Vector2(-94,153),Vector2(-84,156.5),Vector2(-78,164),Vector2(-73.5,186),Vector2(-70.3,197.2)]
const EDGE_END := [Vector2(57.7,197.2),Vector2(66,186),Vector2(70,170),Vector2(72.5,156),Vector2(80,152.5)]
const POCKETS := [
	[Vector2(121,121),Vector2(116,142),Vector2(95,142.5),Vector2(88,140.5),Vector2(88,136),Vector2(110,117.5)],
	[Vector2(152,102),Vector2(137,126),Vector2(131,124.5),Vector2(117,111.5),Vector2(135.5,91)],
	[Vector2(161.5,90.5),Vector2(183,60.5),Vector2(174.5,48),Vector2(157.5,44),Vector2(151,60),Vector2(143.5,79),Vector2(148.5,85)],
	[Vector2(184.5,-23.5),Vector2(187,-10),Vector2(184,2),Vector2(187,12),Vector2(195.5,15),Vector2(198.5,19),Vector2(197,29),Vector2(189,33.5),Vector2(170,37),Vector2(161,35),Vector2(161.5,5),Vector2(163,-19.5)],
	[Vector2(182,-37),Vector2(178,-34),Vector2(160,-32.5),Vector2(156,-46),Vector2(150,-61),Vector2(141.5,-78),Vector2(146,-84),Vector2(160.5,-94.5),Vector2(173,-92),Vector2(177,-86)],
	[Vector2(156,-110),Vector2(154,-98),Vector2(146,-92),Vector2(137,-92.5),Vector2(124,-108),Vector2(111,-119.5),Vector2(109,-123),Vector2(113,-127),Vector2(130,-123),Vector2(150,-115.5)]]
# Walls of the release fork housing below the front of the bowl.
const BOX := [Vector2(5.8,-83),Vector2(-19.6,-117),Vector2(-37.8,-137),Vector2(-66,-143),
	Vector2(-82.3,-144),Vector2(-82.3,-92),Vector2(-78.5,-70),Vector2(-31,-61)]
const BOX_END := 390.0
# Pocket in the bowl for the release fork and the input retainer, (y, z),
# traced in the solved view 1000639463. The stretch behind the fork from
# the pivot to the pinion bulge follows PL 21-79 Fig. 73.
const RECESS := [Vector2(70,1.1),Vector2(73.2,14.9),Vector2(73.6,24.1),Vector2(71.8,35.7),Vector2(66.6,52.8),
	Vector2(63.1,66.6),Vector2(55.5,88.9),Vector2(49.8,86.6),Vector2(42.8,75.9),Vector2(31.5,70.3),Vector2(19.2,66.3),
	Vector2(6.9,61.4),Vector2(-1.1,53),Vector2(-10.9,38.5),Vector2(-24,28.6),Vector2(-39.2,24.2),Vector2(-51.5,24.4),
	Vector2(-60.7,25.8),Vector2(-65.2,9),Vector2(-70.4,-2.2),Vector2(-72.2,-10.3),Vector2(-69.9,-17.8),Vector2(-67.6,-26.3),
	Vector2(-67.7,-40.2),Vector2(-68.9,-54.5),Vector2(-73.1,-71.6),Vector2(-77.2,-89.1),Vector2(-80.6,-100.7),Vector2(-80.4,-116.2),
	Vector2(-78.9,-128.8),Vector2(-71.2,-134.6),Vector2(-57.3,-134.5),Vector2(-45.4,-132.9),Vector2(-32.6,-128),Vector2(-24.3,-124.1),
	Vector2(-19,-119.1),Vector2(-13.7,-113.1),Vector2(-6.9,-101.5),Vector2(-1.7,-89.8),Vector2(3.2,-82),Vector2(12.9,-77.6),
	Vector2(29.9,-71.1),Vector2(40.2,-67.1),Vector2(48.5,-58.9),Vector2(60.2,-46.1),Vector2(67,-29.9),Vector2(69.8,-13.7)]
const FLOOR := 331.0
# Bulge over the final drive pinion with its tail toward the sump: both
# ends, radius at each and the rounded front by distance from that edge.
const BULGE := [Vector2(-50.5,69.8),40.0,Vector2(-84,51),15.0]
const BULGE_FRONT := [[-60,302.4],[-8,302.6],[-2,305.4],[4,312],[9,322],[14,336],[24,362],[60,420]]
# Front of the ring gear chamber by distance from the axle.
const CHAMBER_FRONT := [[0,228],[50,228],[54,244],[60,255],[70,267],[86,281],[103,293],[111.5,299],[118,308],[126,319],[136,333],[190,430]]
static var _radius := PackedFloat32Array()


static func _table(rows:Array,v:float,ease_in:=true) -> float:
	for i in range(1,rows.size()):
		if v<=rows[i][0]:
			var t:=clampf((v-rows[i-1][0])/(rows[i][0]-rows[i-1][0]),0.0,1.0)
			return lerpf(rows[i-1][1],rows[i][1],smoothstep(0,1,t) if ease_in else t)
	return rows[-1][1]


## Station where the bowl runs out at this angle.
static func crown(angle:float) -> float:
	return clampf(CONE[0]+(CONE[1]-_core(angle))/CONE[2],290.0,340.0)


static func _core(angle:float) -> float:
	if _radius.is_empty():
		for i in 361:
			var ray:=Vector2.from_angle(i*TAU/360-PI)*400
			var far:=0.0
			for j in CORE.size():
				var hit=Geometry2D.segment_intersects_segment(Vector2.ZERO,ray,CORE[j-1],CORE[j])
				if hit!=null: far=maxf(far,hit.length())
			_radius.append(far)
	var at:=(wrapf(angle,-PI,PI)+PI)*360/TAU
	return lerpf(_radius[floori(at)],_radius[mini(floori(at)+1,360)],at-floorf(at))


static func _soft(a:float,b:float,k:float) -> float:
	var h:=maxf(k-absf(a-b),0.0)/k
	return minf(a,b)-h*h*k*.25


## Cylinder and cone with a broad fillet, tighter toward the starter.
static func _bowl_radius(angle:float,x:float,wall:=0.0) -> float:
	var a:=wrapf(angle,-PI,PI)
	var k:=lerpf(60.0,34.0,smoothstep(10,45,absf(rad_to_deg(a)+10)))
	var edge:=RIM-wall
	# Measured beside the long rib, the top of the cone sits a little lower.
	var deg:=rad_to_deg(a)
	var sink:=9.0*smoothstep(-29,-15,deg)*(1.0-smoothstep(35,70,deg))
	return _soft(edge,CONE[1]-sink-wall*1.7-CONE[2]*(x-CONE[0]),k)


## Outside of the clutch housing at a station, gear case included.
static func skin(angle:float,x:float) -> float:
	var case_r:=_core(angle)
	var low:=minf(case_r,RIM)
	return maxf(lerpf(low,case_r,smoothstep(255,300,x)),_bowl_radius(angle,x))


## Height of the bowl under a point of the shift cover.
static func shoulder(x:float,z:float) -> float:
	var low:=30.0
	var high:=170.0
	for i in 18:
		var y:=(low+high)*.5
		if Vector2(y,z).length()<skin(Vector2(y,z).angle(),x): low=y
		else: high=y
	return low


## Station of the casting in front of the ring gear and its pinion.
static func _bulge(p:Vector2) -> float:
	var a:Vector2=BULGE[0]
	var b:Vector2=BULGE[2]
	var t:=clampf((p-a).dot(b-a)/a.distance_squared_to(b),0,1)
	var edge:float=p.distance_to(a.lerp(b,t))-lerpf(BULGE[1],BULGE[3],t)
	return _soft(_table(CHAMBER_FRONT,p.distance_to(Vector2(C.DIFF.y,C.DIFF.z)),false),_table(BULGE_FRONT,edge,false),24.0)


## Inside of the bowl under a point, bulges included.
static func _inner(p:Vector2) -> float:
	var a:=p.angle()
	var r:=p.length()
	var low:=234.0
	var high:=334.0
	for i in 16:
		var x:=(low+high)*.5
		if _bowl_radius(a,x,WALL)>r: low=x
		else: high=x
	return _soft(low,_bulge(p),24.0)


## Station where a line parallel to the shafts leaves the bowl.
static func _exit(p:Vector2,wall:=0.0) -> float:
	var r:=p.length()+wall
	var a:=p.angle()
	if r>=skin(a,239.0): return 233.0
	var low:=239.0
	var high:=crown(a)
	for i in 16:
		var x:=(low+high)*.5
		if skin(a,x)>r: low=x
		else: high=x
	return low


## Edge of the opening at the bolt face: bore and starter pocket in one.
static func _mouth(offset:float,pocket:float=DRUM_IN[0][1]) -> PackedVector2Array:
	var ring:=K.circle(RIM-WALL+offset,Vector2.ZERO,N)
	return C._weld_outline(ring,_pocket_edge(pocket+offset))


## Outline of the starter pocket: an arc round the register and the two
## straight flanks that run into the bore.
static func _pocket_edge(r:float) -> PackedVector2Array:
	var middle:=_middle()
	var edge:=PackedVector2Array()
	for side in 2:
		var a:=deg_to_rad(FLANKS[side])
		var normal:=Vector2(sin(a),-cos(a))
		var along:=Vector2(cos(a),sin(a))*(-1 if side==0 else 1)
		var reach:=80.0 if side==0 else 96.0
		if side==1:
			for i in range(1,24):
				var turn:=lerpf(FLANKS[0],FLANKS[1],i/24.0)
				var t:=deg_to_rad(turn)
				edge.append(middle+Vector2(sin(t),-cos(t))*maxf(r-_draw_in(turn),.01))
		for i in 17: edge.append(middle+normal*maxf(r-FLANK_IN,.01)+along*reach*((16-i) if side==0 else i)/16.0)
	return edge


static func _middle() -> Vector2:
	var axis:=C.Starter.pocket()
	return Vector2(axis.y,axis.z)+MOUTH_SHIFT


static func _draw_in(turn:float) -> float:
	return FLANK_IN*smoothstep(22.0,0.0,minf(turn-FLANKS[0],FLANKS[1]-turn))


## Radius of a turned form at a station, far negative outside its length.
static func _profile_radius(shape:Array,x:float) -> float:
	if x<shape[0][0] or x>shape[-1][0]: return -99.0
	for i in range(1,shape.size()):
		if x<=shape[i][0]:
			var t:float=(x-shape[i-1][0])/maxf(shape[i][0]-shape[i-1][0],.01)
			return lerpf(shape[i-1][1],shape[i][1],clampf(t,0,1))
	return -99.0


## Distance from the middle of the pocket, measured to the flanks where they run.
static func _from_pinion(p:Vector3) -> float:
	var axis:=C.Starter.pocket()
	# Both flanks end in the bore, about 140 out from the crankshaft on the side of the starter.
	if p.y*axis.y+p.z*axis.z<90.0*Vector2(axis.y,axis.z).length(): return 400.0
	var v:=Vector2(p.y,p.z)-_middle()
	var a:=rad_to_deg(atan2(v.x,-v.y))
	if a>=FLANKS[0] and a<=FLANKS[1]: return v.length()+_draw_in(a)
	var most:=0.0
	for f:float in FLANKS: most=maxf(most,v.dot(Vector2(sin(deg_to_rad(f)),-cos(deg_to_rad(f)))))
	return most+FLANK_IN


## One skin of the bowl.
static func _bowl(inside:bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	var steps:=[0.0,.1,.2,.3,.39,.47,.55,.63,.71,.79,.87,.94,1.0]
	var sides:=N
	if inside:
		# Finer grid, the bulges need it.
		sides=180
		steps=[]
		for i in 33: steps.append(i/32.0)
	# The outside leaves the flange with a fillet, 1000639458.
	var foot:=[] if inside else [[-.1,5.0],[.3,3.4],[1.2,1.9],[2.6,.8]]
	for k in foot.size()+steps.size():
		var row:=PackedVector3Array()
		for i in sides:
			var a:=i*TAU/sides-PI
			var x:=BACK+float(foot[k][0]) if k<foot.size() else lerpf(BACK+(-3.0 if inside else 4.8),331.6 if inside else crown(a),steps[k-foot.size()])
			var r:=_bowl_radius(a,x,WALL) if inside else skin(a,x)+(float(foot[k][1]) if k<foot.size() else 0.0)
			var p:=Vector2.from_angle(a)*r
			var at:=_soft(x,_bulge(p),24.0) if inside else x
			# Beside the final drive the wall stays behind the ring gear of the flywheel.
			if inside and r<C.Final.WHEEL_CLEAR.y: at=maxf(at,minf(x,246.0))
			row.append(Vector3(at,p.x,p.y))
		if not prev.is_empty():
			if inside: BlockHead._strip(st,row,prev)
			else: BlockHead._strip(st,prev,row)
		prev=row
	return K._finish(st)


## One skin of the pocket for the starter pinion, a separate bulge beside
## the bowl. PL Fig. 1 shows its floor 62 mm behind the bolt face.
static func _pocket(inside:bool) -> Array:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for v in (DRUM_IN if inside else DRUM):
		var row:=PackedVector3Array()
		for p in _pocket_edge(v[1]): row.append(Vector3(v[0],p.x,p.y))
		if not prev.is_empty():
			if inside: BlockHead._strip(st,row,prev,false)
			else: BlockHead._strip(st,prev,row,false)
		prev=row
	# Flat floor between the flanks.
	var last:PackedVector2Array=_pocket_edge(0.01)
	var order:=Geometry2D.triangulate_delaunay(last)
	st.set_smooth_group(-1)
	for i in range(0,order.size(),3):
		var tri:=[last[order[i]],last[order[i+1]],last[order[i+2]]]
		var mid:Vector2=(tri[0]+tri[1]+tri[2])/3.0
		if not Geometry2D.is_point_in_polygon(mid,last): continue
		var turn:float=(tri[1]-tri[0]).cross(tri[2]-tri[0])
		if (turn>0)!=inside: tri.reverse()
		for q:Vector2 in tri: st.add_vertex(Vector3(prev[0].x,q.x,q.y)*K.MM)
	return F.piece(C._refine(K._finish(st),6.0))


## Both skins, each cut back to the skins of the parts that run into it.
## The top of the starter pocket passes under the throttle's spacer. Its depth is an estimate,
## so it gives way there by up to 3 mm.
static func _beside_throttle(mesh:ArrayMesh) -> ArrayMesh:
	var from := Fit.box(Throttle.NECK)
	var axis := (Fit.box(Throttle.NECK+Throttle.DIR)-from).normalized()
	var arrays := mesh.surface_get_arrays(0)
	var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]/K.MM-from
		var along := p.dot(axis)*Fit.SCALE
		if along<3 or along>41: continue
		var out := p-p.dot(axis)*axis
		var clear := (43.6-3.0*smoothstep(33,41,along)-3.0*smoothstep(11,3,along))/Fit.SCALE
		if out.length()<clear: points[i] += out.normalized()*(clear-out.length())*K.MM
	arrays[Mesh.ARRAY_VERTEX] = points
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result


static func _shell(land:Array) -> void:
	var recess:=C._dense(C._fillet(RECESS,3),5.0)
	for inside in [false,true]:
		var wall:=WALL if inside else 0.0
		var box:PackedVector2Array=C._offset(PackedVector2Array(BOX),-1.0)
		var plug:=CAP_OUT.normalized()
		land.append(F.piece(C.trim(_bowl(inside),func(p:Vector3) -> float:
			if inside:
				var clear:=_from_pinion(p)-_profile_radius(DRUM_IN,p.x)+.6
				if p.x>300 and p.y>30: clear=minf(clear,(p-CAP).cross(plug).length()-20.0)
				return clear if p.x<246 else minf(clear,-C._within(recess,Vector2(p.y,p.z)))
			var chamber:=Vector2(p.y-C.DIFF.y,p.z-C.DIFF.z).length()-C.Final.reach(p.x)+1.5
			var cup:=Vector2(p.y-C.G.OUT.y,p.z-C.G.OUT.z).length()-_profile_radius(CUP,p.x)+1.0
			var drum:=_from_pinion(p)-_profile_radius(DRUM,p.x)+.6
			var rod:=246.0-p.x+.01 if p.x<246 else -C._within(box,Vector2(p.y,p.z))
			var hole:=(p-CAP).cross(plug).length()-20.0 if p.x>300 and p.y>30 else 9.0
			return minf(minf(minf(chamber,cup),minf(drum,rod)),hole))))
		land.append(F.piece(C.trim(K.merge([_pocket(inside)]),func(p:Vector3) -> float:
			return Vector2(p.y,p.z).length()-_bowl_radius(Vector2(p.y,p.z).angle(),p.x,wall)+.6)))
	_recess(land,recess)


## Sides of the pocket for the release fork. They drop from the bowl to the
## floor, and beside the fork housing they run over into its walls.
static func _recess(land:Array,edge:PackedVector2Array) -> void:
	var box:=C._offset(C._dense(C._fillet(BOX,9),6.0),-3.0)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for i in edge.size()+1:
		var p:=edge[i%edge.size()]
		var top:=minf(_inner(p),FLOOR-.2)
		var foot:=p
		var low:=FLOOR+.4
		if p.y<-62:
			var best:=INF
			for k in box.size():
				var q:=Geometry2D.get_closest_point_to_segment(p,box[k-1],box[k])
				if q.distance_to(p)<best:
					best=q.distance_to(p)
					foot=q
			low=top+12.0
			foot=p.lerp(foot,smoothstep(-62,-74,p.y))
			if p.y>-74: low=lerpf(FLOOR+.4,low,(-62-p.y)/12.0)
		rows[0].append(Vector3(top,p.x,p.y))
		var mid:=p.lerp(foot,.35)
		rows[1].append(Vector3(lerpf(top,low,.3),mid.x,mid.y))
		rows[2].append(Vector3(low,foot.x,foot.y))
	st.set_smooth_group(3)
	for k in 2:
		if _clockwise(edge): BlockHead._strip(st,rows[k],rows[k+1],false)
		else: BlockHead._strip(st,rows[k+1],rows[k],false)
	land.append(F.piece(K._finish(st)))


static func _clockwise(poly:PackedVector2Array) -> bool:
	var turn:=0.0
	for i in poly.size(): turn+=poly[i-1].cross(poly[i])
	return turn<0

## Bolt face with its six blind pockets and the rear of every ear.
static func _face(out:Dictionary,land:Array) -> void:
	var edge:=EDGE.duplicate()
	var axis:=Vector2(C.DIFF.y,C.DIFF.z)
	for i in 21: edge.append(axis+Vector2.from_angle(PI+PI*i/20.0)*38.0)
	edge.append_array(EDGE_END)
	var rim:=C._fillet(edge.slice(0,45),6)
	rim.append_array(PackedVector2Array(edge.slice(45)))
	rim=C._dense(rim)
	var bores:=[C._dense(_mouth(-.4,40.7))]
	var fronts:=[C._dense(_mouth(0))]
	var darker:=[]
	for i in C.EARS.size():
		var p:Vector2=C.EARS[i]
		var r:float=HOLES[i]
		bores.append(K.circle(r,p,24))
		fronts.append(bores[-1])
		if i in [2,10,11]: continue
		var top:=bolt_seat(i)
		land.append(C._ring(Vector3(BACK-3,p.x,p.y),AX,11.6,r,top-BACK+3,28))
		if not i in [9,10,11]:
			darker.append(F.turn([[r-.1,217.55],[r-.07,221],[r-.08,top-.4],[r-.22,top-.4],
				[r-.22,220],[r-.1,217.55]],Vector3(0,p.x,p.y),RotatingParts.y_to_x(),20))
	var wells:=[]
	var floors:=[]
	for polygon in POCKETS:
		var profile:=C._dense(C._fillet(polygon,4))
		fronts.append(profile)
		var centre:=Vector2.ZERO
		for point in profile: centre+=point/profile.size()
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev:=PackedVector3Array()
		for section in [[217.35,.996],[218.5,.95],[225.5,.88],[POCKET,.80]]:
			var row:=PackedVector3Array()
			for point in profile:
				var v:=centre.lerp(point,section[1])
				row.append(Vector3(section[0],v.x,v.y))
			if not prev.is_empty(): BlockHead._strip(st,prev,row)
			prev=row
		wells.append(F.piece(K._finish(st)))
		floors.append(F.piece(K.extrude(profile,.35),AX*(POCKET+.1),YZ))
	C._add(out,"BellHoles",darker,Color("#343331"),C.BELL,.29)
	C._add(out,"BellPockets",wells,Color("#77766f"),C.BELL,.46)
	C._add(out,"BellFloors",floors,Color("#5c5b56"),C.BELL,.33)
	var middle:=POCKET+.3
	land.append(F.piece(BlockHead._drilled(rim,fronts,middle-C.FACE_X),AX*((C.FACE_X+middle)*.5),YZ))
	land.append(F.piece(BlockHead._drilled(rim,bores,BACK-middle),AX*((BACK+middle)*.5),YZ))
	# PL 2004 T850-120: two screws over the crank and one at the rear eye.
	# The hole at the very top is behind the cover plate on this engine.
	var mount:=Fastener.make(12,1.75,50,11.28,12) # 6501742
	var hardware:=[]
	for i in SCREWED:
		hardware.append(Fastener.place(mount,Vector3(bolt_seat(i),C.EARS[i].x,C.EARS[i].y),AX,Fit.TRUE))
	C._add(out,"BellFasteners",hardware,C.STEEL,C.BELL+AX*.125)


# Radius of each hole at the face, in the order of C.EARS. The two for the
# collar, those for the bending brace and the lower rear one are tapped M12,
# the middle starter hole opens 22 deep before its M10 thread.
const HOLES := [6.3,6.7,3.5,6.8,5.1,5.1,6.1,5.1,5.1,5.5,7.5,5.3,6.3]
# Boss behind the middle starter hole, 1000639459 on the plane of its end.
const STARTER_BOSS := [Vector2(58.5,-190),Vector2(54,-185.7),Vector2(46.6,-185),Vector2(36,-199),Vector2(29,-213),
	Vector2(26.5,-225),Vector2(31,-230.5),Vector2(38,-231),Vector2(47,-227),Vector2(53,-214)]
const STARTER_BOSS_END := 245.0


# Ears with a screw into the block on this engine.
const SCREWED := [1,3,12]


## Seat of the case screws behind the bell flange.
static func bolt_seat(i:int) -> float:
	return 243.0 if i==12 else BACK if i==11 else BACK+1.0


## Release fork housing, 1000639459. A deep box under the front barrel
## carries the slave cylinder. Its walls start on the surface of the bowl.
static func _fork_box(land:Array) -> void:
	var outer:=C._dense(C._fillet(BOX,9),6.0)
	var inner:=C._offset(outer,-3)
	# The front wall rounds off toward the end with the slave cylinder.
	var rear:=PackedVector2Array()
	for v in outer: rear.append(Vector2(v.x,v.y if v.y>-131.0 else lerpf(-131.0,v.y,.35)))
	var last:=C._offset(rear,-3)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=outer.size()
	# Behind the arm of the fork the partition stays below the floor.
	var recess:=C._dense(C._fillet(RECESS,3),5.0)
	var front:=func(p:Vector2,wall:float) -> float: return FLOOR+5.5 if C._within(recess,p)>(.3 if p.x<-60.0 and p.y>-90.0 else 3.5) else _exit(p,wall)
	for i in n:
		var k:=(i+1)%n
		# The underside is a separate plate with the inspection window.
		if outer[i].x<ForkWindow.FLOOR+.6 and outer[k].x<ForkWindow.FLOOR+.6: continue
		var a:=Vector3(front.call(outer[i],1.5),outer[i].x,outer[i].y)
		var b:=Vector3(front.call(outer[k],1.5),outer[k].x,outer[k].y)
		var c:=Vector3(front.call(inner[i],3.5),inner[i].x,inner[i].y)
		var d:=Vector3(front.call(inner[k],3.5),inner[k].x,inner[k].y)
		st.set_smooth_group(1)
		BlockHead._strip(st,PackedVector3Array([a,b]),PackedVector3Array([Vector3(372,a.y,a.z),Vector3(372,b.y,b.z)]),false)
		BlockHead._strip(st,PackedVector3Array([Vector3(372,a.y,a.z),Vector3(372,b.y,b.z)]),PackedVector3Array([Vector3(BOX_END,rear[i].x,rear[i].y),Vector3(BOX_END,rear[k].x,rear[k].y)]),false)
		st.set_smooth_group(2)
		BlockHead._strip(st,PackedVector3Array([d,c]),PackedVector3Array([Vector3(368,d.y,d.z),Vector3(368,c.y,c.z)]),false)
		BlockHead._strip(st,PackedVector3Array([Vector3(368,d.y,d.z),Vector3(368,c.y,c.z)]),PackedVector3Array([Vector3(BOX_END-6,last[k].x,last[k].y),Vector3(BOX_END-6,last[i].x,last[i].y)]),false)
	land.append(F.piece(K._finish(st)))
	var slave:=Clutch.SLAVE
	var eye:=K.circle(18,Vector2(slave.y,slave.z),36)
	land.append(F.piece(BlockHead._drilled(rear,[eye],6),AX*(BOX_END-3),YZ))
	# Quarter-turn lock for the slave cylinder. PL 6-26 Fig. 50.
	var face:=slave.x
	land.append(F.turn([[18,BOX_END-6],[21,BOX_END-6],[23,BOX_END],[23,face],[15.8,face],
		[15.8,face-1],[20.5,face-1],[20.5,face-6],[18,face-6],[18,BOX_END-6]],
		Vector3(0,slave.y,slave.z),RotatingParts.y_to_x(),42))
	land.append(F.piece(ForkWindow.sill()))


## Round flange of the input shaft retainer with its two ears.
static func _retainer_edge() -> PackedVector2Array:
	var ears:=PackedVector2Array()
	ears.append_array(K.circle(29.8,Vector2.ZERO,64))
	for i in 2:
		var tip:Vector3=C.retainer_tip(i)
		var ear:=K.circle(9.2,Vector2(tip.y,tip.z),24)
		ear.append_array(K.circle(15,Vector2(tip.y,tip.z)*.45,24))
		ear=Geometry2D.convex_hull(ear)
		ear.resize(ear.size()-1)
		ears=C._weld_outline(ears,ear)
	# Round the inner corners where the ears leave the disc.
	return Geometry2D.offset_polygon(Geometry2D.offset_polygon(ears,5,Geometry2D.JOIN_ROUND)[0],-5,Geometry2D.JOIN_ROUND)[0]


## Bosses for the retainer, the intermediate bearing and the fork pivot.
static func _floor(out:Dictionary,land:Array) -> void:
	var plate:=K.circle(74.5,Vector2.ZERO,72)
	plate=C._weld_outline(plate,K.circle(47.0,Vector2(C.G.OUT.y,C.G.OUT.z),72))
	plate=C._weld_outline(plate,PackedVector2Array([Vector2(74.3,12.8),Vector2(74.8,37.4),Vector2(64.8,68.9),Vector2(56.4,91.4),
		Vector2(47.7,88.1),Vector2(29.4,72.2),Vector2(-3.4,62.2),Vector2(12.3,15.6)]))
	# The floor is cut back around the retainer and its two ears, 1000639463.
	var bores:=[Geometry2D.offset_polygon(_retainer_edge(),3.0,Geometry2D.JOIN_ROUND)[0],K.circle(43,Vector2(C.G.OUT.y,C.G.OUT.z),72)]
	# The arm of the fork lies in a deeper channel, 1000639463.
	var along:=Vector2(Clutch.LEVER.y,Clutch.LEVER.z)
	var over:=Vector2(-along.y,along.x)
	var channel:=PackedVector2Array([along*47+over*33,along*92+over*33,along*92-over*33,along*47-over*33])
	land.append(F.piece(K.extrude(Geometry2D.intersect_polygons(plate,channel)[0],3),AX*338.4,YZ))
	plate=Geometry2D.clip_polygons(plate,channel)[0]
	var chamber:=func(p:Vector3) -> float:
		return Vector2(p.y-C.DIFF.y,p.z-C.DIFF.z).length()-C.Final.reach(p.x)+1.5
	land.append(F.piece(C.trim(K.merge([F.piece(BlockHead._drilled(C._dense(plate),bores,6),AX*334,YZ)]),chamber)))
	# Closed cup over the final drive pinion, open toward the ring gear.
	land.append(F.piece(C.trim(K.merge([F.turn([[43,337.5],[48,334],[46,322],[43.5,309],[41,305],[38,303],
		[0,303],[0,306.5],[35,306.5],[37.5,309],[39,322],[41,337.5],[43,337.5]],
		C.G.OUT,RotatingParts.y_to_x(),72)]),chamber)))
	# Seat for the input shaft retainer.
	# Its counterbore takes the folded flange of the bearing.
	land.append(F.turn([[27.1,334.72],[41,334.72],[47,337.5],[47,341],[23.7,343],[23.7,337.3],[24.9,336.2],[27.1,336.2],[27.1,334.72]],
		Vector3.ZERO,RotatingParts.y_to_x(),64))
	for i in 2:
		var tip:Vector3=C.retainer_tip(i)
		land.append(C._ring(tip+AX*4.05,AX,9,3.35,9))
	# Two drilled bosses beside the retainer, 1000639463 and PL Fig. 73.
	for v:Vector2 in [Vector2(29,-54),Vector2(-54.7,-6.5)]:
		land.append(F.turn([[3.6,318],[10.0,318],[10.8,319],[12.4,334],[0,334],[0,326],[3.6,326],[3.6,318]],Vector3(0,v.x,v.y),RotatingParts.y_to_x(),32))
	# Seat of the pivot ball with its round counterbore.
	var pivot:=Clutch.PIVOT
	land.append(F.turn([[8.15,pivot.x+7.6],[9.9,pivot.x+5.8],[9.9,pivot.x],[13,pivot.x],[14,pivot.x+1],[16.5,334],[8.15,334],[8.15,pivot.x+7.6]],
		Vector3(0,pivot.y,pivot.z),RotatingParts.y_to_x(),36))
	# Raised land in front of the shaft and the slanting rib, 1000639463.
	land.append(F.piece(K.extrude(C._fillet([Vector2(70.8,-15.3),Vector2(67.1,-32.6),Vector2(59.3,-48.8),Vector2(48.3,-62.1),Vector2(39.3,-68.2),
		Vector2(37.7,-49.2),Vector2(42.6,-37.1),Vector2(47.4,-25.9),Vector2(47.2,-16.3)],3),9),AX*327,YZ))
	land.append(F.piece(K.extrude(C._fillet([Vector2(71,23.3),Vector2(69.9,28.3),Vector2(41.2,15.5),Vector2(41.4,9.9)],1.2),9),AX*327.5,YZ))
	# Retainer 5069050AA, a pressed plate with a raised middle and countersunk ears. It clamps
	# the flange of the bearing. Outline from the parts-book drawing, section from PL 21-53 Fig. 1.
	var ears:=_retainer_edge()
	var eyes:=[K.circle(28.2,Vector2.ZERO,72)]
	for i in 2: eyes.append(K.circle(5.3,Vector2(C.retainer_tip(i).y,C.retainer_tip(i).z),24))
	var pressed:=[F.piece(BlockHead._drilled(C._dense(ears),eyes,2.45),AX*333.33,YZ),
		F.turn([[17.2,330.7],[26.3,330.7],[27.2,331.1],[28.2,332.1],[28.2,334.55],[27.6,334.55],[26.9,332.9],[17.2,332.9],[17.2,330.7]],
			Vector3.ZERO,RotatingParts.y_to_x(),64)]
	for i in 2:
		var tip:Vector3=C.retainer_tip(i)
		pressed.append(F.turn([[5.25,332.105],[5.3,332.105],[5.3,334.55],[3.2,334.55],[3.2,334.2],[5.25,332.105]],Vector3(0,tip.y,tip.z),RotatingParts.y_to_x(),24))
	C._add(out,"BellRetainer",pressed,Color("#8d8f8d"),-AX*.09,.74)
	# Flat heads 5069048AA with a six-lobe recess, sizes from the same drawing.
	var screws:=[]
	var lobes:=PackedVector2Array()
	for k in 30: lobes.append(Vector2.from_angle(k*TAU/30)*(1.95+.3*cos(k*TAU/5)))
	for i in 2:
		var tip:Vector3=C.retainer_tip(i)+AX*1.4
		screws.append(F.piece(BlockHead._drilled(K.circle(6.0,Vector2.ZERO,32),[lobes],1.0),tip-AX*.8,YZ))
		screws.append(F.turn([[0,.9],[2.4,.9],[2.4,-.35],[5.95,-.35],[5.98,-1.29],[6.3,-1.0],[6.3,-.02],[5.1,-.02],[3,2.1],[3,11],[2.4,11.6],[0,11.6]],tip,RotatingParts.y_to_x(),24))
	C._add(out,"BellRetainerScrews",screws,C.STEEL,-AX*.122)


# Photo 1000639459. Black ribbed plug on the upper front shoulder. Its
# centre, tilt and size come from the solved view.
const CAP := Vector3(324.3,86.6,-46.2)
const CAP_OUT := Vector3(0.8400,0.4664,-0.2771)


static func _cap(out:Dictionary,land:Array) -> void:
	var normal:=CAP_OUT.normalized()
	var b:=Basis(Quaternion(Vector3.UP,normal))
	land.append(F.turn([[18,-9.5],[21.5,-9.5],[33,-5.5],[30,-2.6],[27,-.7],[25,0],[18,0],[18,-9.5]],CAP,b,48))
	# From inside the bell the plug shows a rim and a round boss.
	var plug:=[F.turn([[0,-10.5],[5.4,-10.5],[6.2,-9.8],[6.2,-6.5],[14.4,-6.5],[15.2,-9.6],[17.2,-9.6],[17.6,-9],[17.6,.05],[23.2,.05],[23.2,2.6],[21.0,2.6],[20.4,1.7],[0,1.7]],CAP,b,48)]
	for j in 20:
		var turn:=b*Basis(Vector3.UP,j*TAU/20)
		plug.append(F.plate(4.0,2.7,.7,2.4,CAP+normal*1.4+turn.z*23.5,turn))
	for z in [-9.0,-3.0,3.0,9.0]:
		plug.append(F.plate(24 if absf(z)<5 else 15,.7,.25,1.5,CAP+b*Vector3(0,1.9,z),b))
	C._add(out,"BellCap",plug,Color("#33353a"),C.BELL+normal*.077,.12)


## Bell ID tag in 1000639459 and tag callout 8 in 1000639456.
## A model-only Code 39 symbol (*T850*) avoids inventing a unit serial.
static func _tag_point(u:float,v:float,ink:bool) -> Vector3:
	var x:=258.5-v*1.32
	var a:=-.60+u*1.5/149.0
	var r:=skin(a,x)+(.95 if ink else .65)
	return Vector3(x,cos(a)*r,sin(a)*r)*K.MM


static func _tag_strip(st:SurfaceTool,u:float,w:float,low:float,high:float,ink:bool) -> void:
	var a:=_tag_point(u,low,ink)
	var b:=_tag_point(u+w,low,ink)
	var c:=_tag_point(u+w,high,ink)
	var d:=_tag_point(u,high,ink)
	for p in [a,b,c,a,c,d]: st.add_vertex(p)


static func _identity_tag(out:Dictionary) -> void:
	var backing:=SurfaceTool.new()
	var ink:=SurfaceTool.new()
	backing.begin(Mesh.PRIMITIVE_TRIANGLES)
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 36:
		_tag_strip(backing,2*j-36,2,-8,0,false)
		_tag_strip(backing,2*j-36,2,0,8,false)
	var u:=-29.45
	for symbol:int in [0x094,0x016,0x124,0x130,0x034,0x094]:
		for i in 9:
			var width:=1.86 if symbol & (1 << (8-i)) else .62
			if i%2==0: _tag_strip(ink,u,width,-6.5,-.35,true)
			u+=width
		u+=.62
	for p in K.arc_text("T850   DDR   2.4L   TURBO",57,4,3.55).get_faces():
		ink.add_vertex(_tag_point(p.x/K.MM,p.z/K.MM,true))
	C._add(out,"BellID",[F.piece(K._finish(backing))],Color("#e1dfd4"),C.BELL,.02)
	C._add(out,"BellIDInk",[F.piece(K._finish(ink))],Color("#373940"),C.BELL,.04)


## Long rib from the top of the flange along the front of the shift opening,
## a second one beside the shift cover, and the raised pads that run from
## the ears down to the bowl. 1000639458 and 59.
static func _ribs(land:Array) -> void:
	var rows:=[]
	for v in [[236,190.3],[244,185.3],[255,178.3],[265,175.3],[274,171.8],[281,161.8],[288,150.8],[295,139.3],[302,127.8],[308,118.3],[314,109.3],[320,100.8],[326,93.3],[332,87.3]]:
		var r:=_bowl_radius(-.07,v[0])-4.0
		rows.append([v[0],sqrt(r*r-106.0),-10.3,sqrt(v[1]*v[1]-108.0),-10.4])
	C._web(land,rows,5.2)
	rows=[]
	for v in [[236,172.6],[249.5,166.1],[260.5,158.6],[271.5,150.1],[281.5,141.6],[291.5,130.6],[301.5,118.6],[310.5,107.6]]:
		rows.append([v[0],shoulder(v[0],81.5)-4.0,81.5,v[1],81.5])
	C._web(land,rows,5.0)
	for spec in [[12,Vector2(127,-100),11.6,243.0],[4,Vector2(-62,126),10.5,BACK+1.0],[6,Vector2(-118,-52),10.5,BACK+1.0],[7,Vector2(-103,-86),10.5,BACK+1.0]]:
		var p:Vector2=C.EARS[spec[0]]
		var cloud:=K.circle(spec[2],p,28)
		cloud.append_array(K.circle(spec[2],spec[1],28))
		var hull:=Geometry2D.convex_hull(cloud)
		hull.resize(hull.size()-1)
		var depth:float=spec[3]-BACK+4.0
		land.append(F.piece(C.trim(K.merge([F.piece(BlockHead._drilled(C._dense(hull),[K.circle(6.4,p,24)],depth),AX*(spec[3]-depth*.5),YZ)]),
			func(q:Vector3) -> float: return Vector2(q.y,q.z).length()-RIM+4.0)))
	# Drilled pad where the bowl runs into the front barrel.
	var spot:=Vector3(349.6,50.0,-63.2)
	land.append(F.turn([[0,-16],[21,-16],[16,-9.5],[12,-4.5],[9.6,-1.2],[8.6,0],[4,0],[4,-9],[0,-9]],spot,Basis(Quaternion(Vector3.UP,Vector3(0,0.569,-0.822).normalized())),28))


static func build(out:Dictionary) -> void:
	var land:=[]
	_face(out,land)
	_shell(land)
	_floor(out,land)
	_fork_box(land)
	_cap(out,land)
	_ribs(land)
	# The web stops at the bowl and at the starter pocket.
	land.append(F.piece(C.trim(K.merge([C._ear(true)]),func(p:Vector3) -> float:
		var bowl:=Vector2(p.y,p.z).length()-_bowl_radius(Vector2(p.y,p.z).angle(),p.x)+2.5
		return minf(bowl,_from_pinion(p)-_profile_radius(DRUM,p.x)+2.5))))
	var seat:Vector2=C.EARS[10]
	land.append(F.piece(C.trim(K.merge([F.piece(BlockHead._drilled(C._dense(C._fillet(STARTER_BOSS,4)),[K.circle(4.3,seat,24)],STARTER_BOSS_END-BACK+.2),AX*((STARTER_BOSS_END+BACK-.2)*.5),YZ)]),
		func(p:Vector3) -> float: return _from_pinion(p)-_profile_radius(DRUM,p.x)+2.5)))
	# Drilled post for the cable bracket behind the upper rear screw.
	var post:Vector3=C.Tower.CABLE_SEATS[0]-Vector3.UP*4
	land.append(F.turn([[6.1,0],[11,0],[11.6,-4],[13,-28],[15,-50],[0,-50],[0,-26],[6.1,-26],[6.1,0]],post,Basis.IDENTITY,28))
	C._add(out,"ForkPlug",[F.piece(ForkWindow.insert())],C.POLY,ForkWindow.axis()*.105,.06)
	var ports:=[]
	for i in [0,1,3,12]:
		ports.append([Vector3(bolt_seat(i),C.EARS[i].x,C.EARS[i].y),AX,12.2,.02,16])
	for i in C.EARS.size():
		if i==10: continue
		var r:float=HOLES[i]-.05
		ports.append([Vector3(bolt_seat(i),C.EARS[i].x,C.EARS[i].y),AX,r,-3.5,3 if i==2 else 14])
	for j in 2: ports.append([C.retainer_tip(j),AX,3.2,4,16.1])
	var body:=C._machine(land,ports+C.Final.extension_cuts()+C.Final.diff_cuts())
	C._add(out,"Bellhousing",[F.piece(_beside_throttle(body))],C.AL,C.BELL)
	_identity_tag(out)
