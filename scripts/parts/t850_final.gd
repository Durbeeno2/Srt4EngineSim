## T850 final drive housing. Section from PL 21-53 Fig. 1, split face and
## ten cover bolts from 21-77 Fig. 65, height from 21-94 Fig. 102. Screw
## pattern of the extension from owner photo 1000639463, cable bracket
## bosses and fins from 1000639458 and 64. Lower outside is estimated.
extends RefCounted

const C = preload("res://scripts/parts/t850_case.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const Service = preload("res://scripts/parts/t850_service.gd")
const Vss = preload("res://scripts/parts/t850_vss.gd")
const AX := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const DIFF := Vector3(0,-6.3,195.2)

# Outside and inside of the ring gear chamber: station, radius.
const CHAMBER := [[231,50],[247,54],[258,60],[270,70],[284,86],[296,103],[302,111.5],[307,114.5],
	[343,114.5],[348,110.5],[354,90],[359,64],[363,52],[384,49],[396,47],[403,44.5],[405,42.5],[410,42],[411.5,41]]
const CAVITY := [[411.5,31.1],[386.8,31.1],[386.0,36.95],[362.0,36.95],[360,46],[355,60],[350,88],[345,108.5],
	[342,110],[308,110],[302,106],[292,90],[280,74],[266,60],[254,50],[250.8,36.95],[231,36.95]]
# Station, distance above or below the axle, height of the screw seat.
const DIFF_SEATS := {
	-1:[Vector3(230,46,24),Vector3(263,84.5,22),Vector3(292,125.6,22),Vector3(360,120.6,23),Vector3(383,47.5,33)],
	1:[Vector3(232,45.5,24),Vector3(268,85,22),Vector3(326,118,25),Vector3(362,93,25),Vector3(381,43,33)]}
# Holes of the axle joint that take a dowel sleeve.
const DOWELS := [[1,3],[-1,1]]
const DIFF_SHANK := 4.48
const DIFF_HEAD := DIFF_SHANK*1.88
const FLANGES := {
	-1:[Vector2(217.3,62),Vector2(235,75),Vector2(286,140),Vector2(357,140),Vector2(367,132),Vector2(373.5,122),Vector2(371,110),Vector2(381,75),Vector2(396,62),Vector2(402,50)],
	1:[Vector2(217.3,60),Vector2(231,80),Vector2(297,131),Vector2(356,129),Vector2(394,60),Vector2(402,50)]}
const FLANGE_T := 9.5
# Extension screws from the axle axis, (up, rear). PL 21-77 Fig. 66.
const EXTENSION_SCREWS := [Vector2(56.8,33.4),Vector2(25.5,-36.5),Vector2(2,59.8),Vector2(-34.8,-38.9),Vector2(-63.1,29.7)]
const EXTENSION_SEAT := 200.0

const WHEEL_CLEAR := Vector2(253.0,148.8)     # station and radius, gearbox frame

static func reach(x:float) -> float:
	if x<CHAMBER[0][0] or x>CHAMBER[-1][0]: return 0.0
	for i in range(1,CHAMBER.size()):
		if x<=CHAMBER[i][0]:
			var t:float=(x-CHAMBER[i-1][0])/(CHAMBER[i][0]-CHAMBER[i-1][0])
			return lerpf(CHAMBER[i-1][1],CHAMBER[i][1],t)
	return 0.0


## Station of the outboard face of the chamber at a radius.
static func outboard(radius:float) -> float:
	for i in range(CHAMBER.size()-1,0,-1):
		if radius<=CHAMBER[i-1][1] and radius>=CHAMBER[i][1]:
			var t:float=(radius-CHAMBER[i][1])/maxf(CHAMBER[i-1][1]-CHAMBER[i][1],.01)
			return lerpf(CHAMBER[i][0],CHAMBER[i-1][0],t)
	return 343.0


static func extension_seat(i:int) -> Vector3:
	var v:Vector2=EXTENSION_SCREWS[i]
	return DIFF+Vector3(EXTENSION_SEAT,v.x,v.y)


static func extension_cuts() -> Array:
	var cuts:=[]
	for i in EXTENSION_SCREWS.size(): cuts.append([extension_seat(i),AX,4.25,14.5,42])
	# Register for the spigot of the extension housing.
	cuts.append([DIFF,AX,37.45,214,230.2])
	return cuts


static func diff_seat(v:Vector3,side:int) -> Vector3:
	return DIFF+Vector3(v.x,side*v.y,v.z)


static func diff_cuts() -> Array:
	var cuts:=[]
	for side in [-1,1]:
		for v in DIFF_SEATS[side]:
			var at:=diff_seat(v,side)
			cuts.append([at,Z,5.22,-v.z-19,.1])
			cuts.append([at,Z,9.6,.02,60])
			if [side,DIFF_SEATS[side].find(v)] in DOWELS: cuts.append([at-Z*v.z,Z,C.DOWEL_R+.05,-C.DOWEL_L*.5-.5,C.DOWEL_L*.5+.5])
	return cuts


## The rear inspection cover exposes the ring and spider. Form each half
## from matching meridians rather than wrapping a solid drum around the gears.
static func _arch(profile:Array,rear:bool,start:=0.0,stop:=PI,sides:=40) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var old := PackedVector3Array()
	var section:=PackedVector2Array()
	var ends:=[PackedVector3Array(),PackedVector3Array()]
	for v in profile:
		var row := PackedVector3Array()
		for i in sides+1:
			var theta := lerpf(start,stop,float(i)/sides)
			row.append(DIFF+Vector3(v[0],cos(theta)*v[1],sin(theta)*v[1]*(1 if rear else -1)))
		if not old.is_empty(): BlockHead._strip(st,old,row,false)
		old=row
		section.append(Vector2(v[0],v[1]))
		ends[0].append(row[0])
		ends[1].append(row[-1])
	# Close the split lands with the same thin section. The last station
	# repeats the first. Keep the axle bore hollow.
	section.resize(section.size()-1)
	var triangles:=Geometry2D.triangulate_polygon(section)
	st.set_smooth_group(-1)
	for side in ends:
		for index in triangles:
			st.add_vertex(side[index]*K.MM)
		triangles.reverse()
	return F.piece(K._finish(st))


static func _profile() -> Array:
	var shape:=CHAMBER.duplicate()
	shape.append_array(CAVITY)
	shape.append(CHAMBER[0])
	return shape


## Take away whatever part of a boss would stand inside the chamber or in
## one of the two bearing bores.
static func _outside(parts:Array,skin:=5.0) -> Array:
	return F.piece(C.trim(C._refine(K.merge([parts]),4.0),func(p:Vector3) -> float:
		var r:=Vector2(p.y-DIFF.y,p.z-DIFF.z).length()
		return minf(r-maxf(reach(p.x)-skin,0.0),r-38.0)))


## Flange of either half with its five screw seats.
static func _split(parts:Array,rear:bool,bolts:Array) -> void:
	for side in [-1,1]:
		var poly:=PackedVector2Array()
		for v:Vector2 in FLANGES[side]: poly.append(v)
		poly=C._fillet(Array(poly),7)
		var back:=CHAMBER.duplicate()
		back.reverse()
		for v in back: poly.append(Vector2(v[0],v[1]-2.5))
		poly.append(Vector2(217.3,39))
		var rail:=PackedVector2Array()
		for v in poly: rail.append(Vector2(v.x,v.y*side))
		var holes:=[]
		for v in DIFF_SEATS[side]:
			var sleeve:=[side,DIFF_SEATS[side].find(v)] in DOWELS
			holes.append(K.circle(C.DOWEL_R+.05 if sleeve else 5.25,Vector2(v.x,side*v.y),20))
			var p:=diff_seat(v,side)
			if rear:
				parts.append(_outside(F.turn([[5.23,0],[9.7,0],[10.6,-1.4],[11.6,-v.z+4],[11.6,-v.z+2],[5.23,-v.z+2],[5.23,0]],
					p,Basis(AX,PI/2),24)))
				if not is_stud(side,DIFF_SEATS[side].find(v)): C._bolt(bolts,p+Z*.03,Z,v.z+16.5,DIFF_SHANK,5.0*Fit.TRUE)
			else:
				# Blind boss behind each screw.
				parts.append(_outside(F.turn([[C.DOWEL_R+.05,0],[12.6,0],[12.9,24],[0,24],[0,21],[5.23,21],[5.23,7],[C.DOWEL_R+.05,7],[C.DOWEL_R+.05,0]] if sleeve else \
					[[5.23,0],[10.8,0],[11.6,24],[0,24],[0,21],[5.23,21],[5.23,0]],p-Z*v.z,Basis(AX,-PI/2),24)))
		parts.append(F.piece(BlockHead._drilled(C._dense(rail),holes,FLANGE_T),
			DIFF+Z*(FLANGE_T*(.5 if rear else -.5))))


## Rear half of the mounting face for the extension housing.
static func _nose(parts:Array) -> void:
	var cloud:=PackedVector2Array([Vector2(57.7,197.3),Vector2(-70.3,197.3)])
	for i in [0,2,4]:
		var p:=extension_seat(i)
		cloud.append_array(K.circle(13.5,Vector2(p.y,p.z),28))
	var hull:=Geometry2D.convex_hull(cloud)
	hull.resize(hull.size()-1)
	var edge:=PackedVector2Array()
	# Open the outline along the split and follow the bore back.
	var from:=0
	for i in hull.size():
		if hull[i].is_equal_approx(Vector2(57.7,197.3)): from=i
	for i in hull.size(): edge.append(hull[(from+i)%hull.size()])
	var axis:=Vector2(DIFF.y,DIFF.z)
	var forward:bool=not edge[1].is_equal_approx(Vector2(-70.3,197.3))
	if not forward:
		edge.reverse()
		edge.insert(0,edge[edge.size()-1])
		edge.resize(edge.size()-1)
	for i in 21: edge.append(axis+Vector2.from_angle(PI-PI*i/20.0)*38.0+Vector2(0,.1))
	parts.append(F.piece(K.extrude(edge,16),AX*(C.FACE_X+8.02),YZ))
	for i in [0,2,4]:
		parts.append(F.turn([[4.4,231],[11,231],[9.6,243],[0,246],[0,242],[4.4,242],[4.4,231]],
			Vector3(0,extension_seat(i).y,extension_seat(i).z),RotatingParts.y_to_x(),24))


# Tall bosses for the shift cable bracket and the spare lug behind them,
# triangulated between 1000639458 and 1000639464.
const CABLE_BOSS := Vector3(236,121.5,263)
const SPARE_LUG := Vector3(298.9,121.5,275.9)


static func _posts(cover:Array) -> void:
	var shell:=[]
	shell.append(F.turn([[6.1,0],[10.6,0],[11.2,-4],[14.5,-62],[14.5,-80],[0,-80],[0,-26],[6.1,-26],[6.1,0]],CABLE_BOSS,Basis.IDENTITY,28))
	shell.append(F.turn([[5.2,0],[11.6,0],[11.6,-9],[14,-40],[0,-40],[0,-30],[5.2,-30],[5.2,0]],SPARE_LUG,Basis.IDENTITY,28))
	# Bridge between the two and the webs down to the flange and bulge.
	var a:=Vector2(CABLE_BOSS.x,CABLE_BOSS.z)
	var b:=Vector2(SPARE_LUG.x,SPARE_LUG.z)
	var d:=Vector3(b.x-a.x,0,b.y-a.y).normalized()
	var turn:=Basis(d,UP,d.cross(UP))
	shell.append(F.piece(K.extrude(C._fillet([Vector2(6,-22),Vector2(12,-15),Vector2(52,-9),Vector2(58,-16),
		Vector2(58,-42),Vector2(40,-52),Vector2(20,-72),Vector2(6,-78)],4),7),CABLE_BOSS,turn))
	shell.append(F.piece(K.extrude(C._fillet([Vector2(208.7,30.7),Vector2(205,55),Vector2(236,92),Vector2(253,98),
		Vector2(264,80),Vector2(262,44),Vector2(241,25)],4),9),AX*CABLE_BOSS.x,Basis(Z,UP,-AX)))
	shell.append(F.piece(K.extrude(C._fillet([Vector2(217,67),Vector2(219,105),Vector2(264,113),
		Vector2(278,105),Vector2(278,84),Vector2(263,69)],4),7),AX*SPARE_LUG.x,Basis(Z,UP,-AX)))
	# Lug with a cross hole beside the extension flange.
	var ear:=K.circle(12,Vector2(60,258),28)
	ear.append_array(PackedVector2Array([Vector2(65,222),Vector2(38,222),Vector2(38,247)]))
	ear=Geometry2D.convex_hull(ear)
	ear.resize(ear.size()-1)
	for part in shell: cover.append(_outside(part))
	cover.append(F.piece(BlockHead._drilled(C._dense(ear),[K.circle(6.2,Vector2(60,258),24)],11),AX*224.2,YZ))


## Pressed guard behind the ring gear, PL 21-69/78 Figs. 38 and 69. The
## figure is laid over the screws of the cover, 1 to 3 mm. It hangs on two
## studs that take the place of cover screws. 1000639458 shows one of them
## with the guard off: a hex on the boss and 27 mm of thread behind it.
const STUDS := [[-1,1],[-1,3]]
const STUD_HEX := 7.8
const STUD_END := 27.5
const GUARD_T := 2.6
const MAGNET := DIFF+Vector3(355,-81,-.15)
const MAGNET_POCKET := [MAGNET,Vector3.BACK,11.98,-9.5,1]


static func is_stud(side:int,i:int) -> bool:
	return [side,i] in STUDS


## Face of the hex that carries the guard.
static func stud_top(i:int) -> Vector3:
	var row:Array=STUDS[i]
	return diff_seat(DIFF_SEATS[row[0]][row[1]],row[0])+Z*STUD_HEX


static func blocker_tip(i:int) -> Vector3:
	return stud_top(i)+Vector3(5.25,0,GUARD_T+8.2)


## Bent sheet from its outer corners. All faces look away from the axle.
static func _sheet(corner:Array,faces:Array,thick:float) -> Array:
	var normals:=[]
	for v in corner: normals.append(Vector3.ZERO)
	var tris:=[]
	for f:Array in faces:
		for k in range(1,f.size()-1):
			var t:=[f[0],f[k],f[k+1]]
			var n:Vector3=(corner[t[1]]-corner[t[0]]).cross(corner[t[2]]-corner[t[0]])
			var mid:Vector3=(corner[t[0]]+corner[t[1]]+corner[t[2]])/3.0
			if n.dot(Vector3(0,mid.y,mid.z))<0.0:
				t.reverse()
				n=-n
			tris.append(t)
			for id in t: normals[id]+=n.normalized()
	var inner:=[]
	for k in corner.size(): inner.append(corner[k]-normals[k].normalized()*thick)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var edges:={}
	# Front faces are clockwise.
	for t in tris:
		for id in [t[0],t[2],t[1]]: st.add_vertex((DIFF+corner[id])*K.MM)
		for id in t: st.add_vertex((DIFF+inner[id])*K.MM)
		for k in 3:
			var a:int=t[k]
			var b:int=t[(k+1)%3]
			if edges.has([b,a]): edges.erase([b,a])
			else: edges[[a,b]]=true
	for e in edges:
		var q:=[corner[e[0]],inner[e[0]],inner[e[1]],corner[e[1]]]
		for id in [0,3,2,0,2,1]: st.add_vertex((DIFF+q[id])*K.MM)
	return F.piece(K._finish(st))


static func _blocker(out:Dictionary) -> void:
	var guard:=[]
	var nuts:=[]
	var studs:=[]
	for i in 2:
		var p:=stud_top(i)
		var turn:=Basis(Vector3.RIGHT,PI/2)
		studs.append(F.turn([[0,-STUD_HEX-22],[4.1,-STUD_HEX-22],[5.0*Fit.TRUE,-STUD_HEX-21],[5.0*Fit.TRUE,-STUD_HEX+.04],[0,-STUD_HEX+.04]],p,turn,20))
		studs.append(F.turn([[0,-STUD_HEX+.03],[7.0,-STUD_HEX+.03],[7.5,-STUD_HEX+.5],[7.5,-.5],[7.0,0],[0,0]],p,turn,6))
		studs.append(F.turn([[4.0*Fit.TRUE,-.1],[4.0*Fit.TRUE,STUD_END-1],[3.2,STUD_END],[0,STUD_END]],p,turn,20))
		# Ears, then the nuts.
		guard.append(C._ring(p+Z*.04,Z,14.0 if i==0 else 10.6,4.4,GUARD_T))
		nuts.append(C._ring(p+Z*(GUARD_T+.08),Z,8.6,4.12,1.2))
		nuts.append(F.turn([[4.1,GUARD_T+1.2],[7.5,GUARD_T+1.2],[7.5,GUARD_T+7.6],[6.8,GUARD_T+8.2],[4.1,GUARD_T+8.2],[4.1,GUARD_T+1.2]],p,turn,6))
	# Corners, Y and Z from the axle. Heights come from the view from behind in Figs. 38
	# and 69, stations and depth from below in refs/30-charge-pipes/00, 5 mm. The box in
	# the middle clears the ring gear chamber, a wing on either side falls to its ear.
	var ear:=stud_top(0).z+GUARD_T+.04
	var v:=[]
	for p:Vector3 in [Vector3(331,-141,ear),Vector3(309,-141,ear),Vector3(334.6,-124.9,310.5),Vector3(311.4,-124.9,310.5),
		Vector3(333.2,-102.6,325.6),Vector3(309.2,-102.6,325.6),Vector3(332.5,-70.8,328),Vector3(308.5,-70.8,328),
		Vector3(307.5,-111,288),Vector3(287.4,-108,284),Vector3(274,-102.5,268),Vector3(276.5,-96,ear),Vector3(254,-101.2,ear),
		Vector3(333.6,-115,287),Vector3(347.5,-115,280),Vector3(366,-113.5,259),Vector3(365,-116,ear+1),Vector3(349.5,-130.5,ear+1),Vector3(355,-74,287),
		Vector3(266.5,-104.8,ear),Vector3(351,-118.5,ear+1)]:
		v.append(p-DIFF)
	guard.append(_sheet(v,[[0,1,3,2],[2,3,5,4],[4,5,7,6],[1,8,3],[3,8,5],[5,8,7],[7,8,9],[8,1,9],[9,1,19],[9,19,10],[10,19,11],[1,12,19],
		[0,2,13],[2,4,13],[4,6,13],[6,18,13],[13,18,14],[13,14,0],[0,14,17],[14,20,17],[14,15,20],[15,16,20],[14,18,15]],GUARD_T))
	C._add(out,"ImpactBlocker",guard,Color("#a3a29b"),C.REAR*1.19)
	C._add(out,"ImpactNuts",nuts,C.LAND,C.REAR*1.36)
	C._add(out,"ImpactStuds",studs,C.STEEL,C.REAR*1.38)


## Flat foot under the cover with a threaded hole, seen from below in
## refs/30-charge-pipes/00. Its thickness and the hole's thread are estimates.
static func _foot(parts:Array) -> void:
	var low:=DIFF.y-140.2
	var plate:=C._fillet([Vector2(282.5,195.4),Vector2(361.5,195.4),Vector2(361.5,215),Vector2(354,223),Vector2(288,223),Vector2(282.5,218)],3)
	parts.append(F.piece(BlockHead._drilled(C._dense(plate),[K.circle(6.0,Vector2(325.5,205.8),24)],4.6),UP*(low+2.3),XZ))
	parts.append(F.turn([[6.0,0],[10.5,0],[10.5,17],[0,17],[0,14],[6.0,14],[6.0,0]],Vector3(325.5,low+.1,205.8),Basis.IDENTITY,24))
	# Web between the two lower screw bosses, up to the ring gear chamber.
	parts.append(_outside(F.piece(K.extrude(PackedVector2Array([Vector2(low+1,195.6),Vector2(low+1,212),Vector2(DIFF.y-108,212),Vector2(DIFF.y-108,195.6)]),44),AX*326,YZ)))


static func _magnet(out:Dictionary) -> Array:
	# PL 21-70/77 Figs. 40, 64. Collector retained in the stationary
	# case with RTV. Keep the ring opening and the floor of its pocket.
	var ring:=F.turn([[5.35,0],[11.1,0],[11.6,.5],[11.6,5.9],
		[11.1,6.4],[5.35,6.4],[5,6],[5,.4],[5.35,0]],MAGNET,Basis(Vector3.RIGHT,-PI/2),40)
	C._add(out,"ChipMagnet",[ring],Color("#42464b"),Z*.115,.41)
	return F.turn([[0,-9.8],[14,-9.8],[14,.12],[11.92,.12],[11.92,-6.47],[0,-6.47]],
		MAGNET,Basis(Vector3.RIGHT,PI/2),40)


static func build(out:Dictionary) -> void:
	var bolts:=[]
	# Rear cover.
	var shell:=[_arch(_profile(),true)]
	_split(shell,true,bolts)
	_nose(shell)
	_posts(shell)
	_foot(shell)
	var cuts:=diff_cuts()+extension_cuts()
	_blocker(out)
	# Three fins on the outboard face, 1000639458.
	for spec in [[13.5,20.0,57.0,99.0],[-19.5,-10.5,57.0,99.0],[-54.0,-47.0,76.0,102.0]]:
		var stations:=[]
		for i in 6:
			var t:=i/5.0
			var y:=lerpf(spec[0],spec[1],t)
			var rad:=lerpf(spec[2],spec[3],t)
			var h:=y-DIFF.y
			var z:=DIFF.z+sqrt(rad*rad-h*h)
			var x:=outboard(rad)
			stations.append([x-2.5,y,z-1.0,y,z+1.5,x+lerpf(6.0,3.0,t)])
		C._web(shell,stations,4.2,Vector3(-.35,.18,1))
	# Three more toward the extension, PL Fig. 38. Their height is an estimate.
	for spec:Array in [[33.9,25.7],[2.7,-2.7],[-41.3,-40.5]]:
		var stations:=[]
		for i in 7:
			var t:=i/6.0
			var x:=lerpf(304.0,244.0,t)
			var h:=lerpf(spec[0],spec[1],t)
			var low:=reach(x)-3.0
			var top:=maxf(lerpf(111.0,62.0,t),low+3.5)
			stations.append([x,DIFF.y+h,DIFF.z+sqrt(low*low-h*h),DIFF.y+h,DIFF.z+sqrt(top*top-h*h)])
		C._web(shell,stations,5.0)
	C._add(out,"DiffCover",[F.piece(C._machine(shell,cuts))],C.AL,C.REAR)
	# Front half, part of the gear case. The chamber opens into the case
	# at the final drive pinion.
	var case_wall:PackedVector2Array=C._offset(C.outline(347,1),-3.5)
	var open:=func(p:Vector3) -> float:
		if p.x<333.0: return Vector2(p.y-C.G.OUT.y,p.z-C.G.OUT.z).length()-(37.0 if p.x>306 else 0.0)
		return -C._within(case_wall,Vector2(p.y,p.z))
	var nose:=[F.piece(C.trim(K.merge([_arch(_profile(),false,0,PI,56)]),open))]
	_split(nose,false,[])
	# Solid land between the shift opening and the cover flange.
	nose.append(_outside(F.piece(K.extrude(C._fillet([Vector2(232,150.6),Vector2(318,150.6),Vector2(322,187),Vector2(296,187),
		Vector2(262,190),Vector2(236,190)],5),9),UP*91,XZ),3.0))
	# Ledge from the outboard bearing along the rear of the gear case.
	nose.append(F.piece(K.extrude(C._fillet([Vector2(376,158),Vector2(384,188),Vector2(400,187),Vector2(502,149),
		Vector2(502,137),Vector2(470,141)],6),9),UP*46.5,XZ))
	# The same ledge below the bearing. PL 21-64 Fig. 18 and refs/30-charge-pipes/00
	# solved together put its edge within 3 mm.
	var ledge:=K.merge([F.piece(K.extrude(C._fillet([Vector2(372,150),Vector2(384,188),Vector2(400,187),Vector2(512,138),
		Vector2(512,120),Vector2(440,118),Vector2(392,122)],6),9),UP*-54.5,XZ)])
	nose.append(F.piece(C.trim(C._refine(ledge,6.0),func(p:Vector3) -> float: return 3.0-C._within(C.outline(maxf(p.x,334.0),1),Vector2(p.y,p.z)))))
	# Under the ring gear the case runs on into the chamber without a step.
	var web:=PackedVector2Array([Vector2(-130.1,72),Vector2(-129.8,86),Vector2(-121.0,190),Vector2(-116.1,170.6),Vector2(-112.9,159.3),
		Vector2(-108.6,148.5),Vector2(-103.2,138.1),Vector2(-99.5,132.5),Vector2(-108,120.5),Vector2(-121.5,102),Vector2(-127.5,84)])
	nose.append(F.piece(K.extrude(web,45.5),AX*325.2,YZ))
	for x in [264.0,290.0]:
		nose.append(F.piece(K.extrude(C._fillet([Vector2(152,57),Vector2(152,88),Vector2(189,87),Vector2(189,71),Vector2(170,53)],4),6),
			AX*x,Basis(Z,UP,-AX)))
	var drain_cuts:=[]
	Service.drain_seat(nose,drain_cuts)
	# Two rear screws of the shift cover reach into this wall.
	cuts=diff_cuts()+extension_cuts()
	for v:Vector2 in C.Tower.BOLTS: cuts.append([C.Tower.C+Vector3(v.x,0,v.y),UP,4.25,-32,2])
	# Clearance round the ring gear, 151.5 mm from the crankshaft in the engine.
	var wheel:=func(p:Vector3) -> float:
		return 1.0 if p.x>WHEEL_CLEAR.x else Vector2(p.y-C.G.IN.y,p.z-C.G.IN.z).length()-WHEEL_CLEAR.y
	nose=[F.piece(C.trim(K.merge(nose),wheel))]
	var cradle:=C._machine(nose,[MAGNET_POCKET]+drain_cuts+cuts)
	C._add(out,"DiffCradle",[F.piece(cradle),_magnet(out)],C.AL,C.CORE)
	C._add(out,"DiffBolts",bolts,C.STEEL,C.REAR*1.38)
	var sleeves:=[]
	for row:Array in DOWELS:
		var v:Vector3=DIFF_SEATS[row[0]][row[1]]
		sleeves.append(C._ring(diff_seat(v,row[0])-Z*(v.z+C.DOWEL_L*.5),Z,C.DOWEL_R,5.3,C.DOWEL_L,28))
	C._add(out,"DiffDowels",sleeves,C.STEEL,C.REAR*.5,.72)
	_extension(out)
	C._add(out,"CradleSeal",[_seal(DIFF+AX*401)],C.POLY,AX*.075,.04)


static func _seal(p:Vector3) -> Array:
	return F.turn([[20.9,0],[25,0],[25,1],[26,1],[26,0],[30,0],[31,1],[31,10],[25,10],[23,6],[21,9],
		[20,8],[21.6,4],[20.9,0]],p,RotatingParts.y_to_x(),48)


## Extension housing 5069051AA beside the engine, PL Fig. 1 and 21-77
## Fig. 66: five-screw flange, necked tube with side fins, sensor boss,
## two drilled posts joined by a web and the seal cup at the free end.
static func _extension(out:Dictionary) -> void:
	var parts:=[]
	var cloud:=PackedVector2Array()
	var holes:=[K.circle(31.2,Vector2(DIFF.y,DIFF.z),56)]
	for i in EXTENSION_SCREWS.size():
		var p:=extension_seat(i)
		# The second ear is narrower beside the rear wall of the block.
		cloud.append_array(K.circle(9.9 if i==1 else 12.5,Vector2(p.y,p.z),28))
		holes.append(K.circle(4.4,Vector2(p.y,p.z),20))
		parts.append(C._ring(p,AX,9.6,4.4,3,24))
	var hull:=Geometry2D.convex_hull(cloud)
	hull.resize(hull.size()-1)
	parts.append(F.piece(BlockHead._drilled(C._dense(hull),holes,12.5),AX*(C.FACE_X-6.3),YZ))
	# Tube, bearing neck and seal cup in one section, PL Fig. 1. The shaft
	# runs in the neck, the seal sits in the free end.
	parts.append(F.turn([[31.2,217],[37.1,217],[37.1,229.6],[31.2,229.6],[31.2,229.2],[26.9,229.2],[26.4,170],[25,167.4],[17.95,167],[17.95,131.4],
		[31.2,130.8],[31.2,118],[31.8,116],[34.6,116],[35.2,118],[35.2,130],[33,135],[27,142],[24,146],[24,158],[27.5,165],
		[29.6,171],[30.4,196],[36.8,202.4],[37.1,203],[37.1,217],[31.2,217]],DIFF,RotatingParts.y_to_x(),56))
	# Side fins at mid height, front and rear.
	for side in [-1,1]:
		var fin:=C._fillet([Vector2(134,26*side),Vector2(134,33*side),Vector2(150,31*side),Vector2(178,31.5*side),
			Vector2(204,36*side),Vector2(204,22*side)],3)
		if side>0:
			# The rear one runs on past the seal cup as a small tab.
			fin=C._fillet([Vector2(118,32.4),Vector2(118,43.5),Vector2(150,43),Vector2(204,50),Vector2(204,24)],3.5)
		parts.append(F.piece(K.extrude(fin,6),DIFF,XZ))
	# Two small posts on top with the web between them.
	for p:Vector3 in [Vector3(143,33,-5),Vector3(188,39,-3)]:
		parts.append(F.turn([[2.6,0],[6,0],[6.6,-4],[7.1,-13],[0,-13],[0,-10],[2.6,-10],[2.6,0]],
			DIFF+p,Basis.IDENTITY,22))
	parts.append(F.piece(K.extrude(C._fillet([Vector2(143,20),Vector2(143,31),Vector2(188,37),Vector2(199,43),Vector2(204,43),Vector2(204,22)],1.5),5),
		DIFF-Z*4))
	var shell:=Vss.boss(K.merge(parts))
	var cuts:=[]
	var screws:=[]
	var screw:=Fastener.make(8,1.25,33,7.52,8.0) # 6500511
	for i in EXTENSION_SCREWS.size():
		var at:=extension_seat(i)
		cuts.append([at,AX,4.25,-1,17])
		# The sensor boss stands in line with the rear screw.
		cuts.append([at,AX,8.6,-14,.01])
		screws.append(Fastener.place(screw,at,-AX,Fit.TRUE))
	C._add(out,"Extension",[F.piece(C._machine([F.piece(shell)],cuts))],C.AL,-AX*.205)
	C._add(out,"ExtensionBolts",screws,C.STEEL,-AX*.27)
	C._add(out,"ExtensionSeal",[_seal(DIFF+AX*118.5)],C.POLY,-AX*.31,.04)
