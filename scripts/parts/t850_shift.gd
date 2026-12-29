## Shift cover, forks and shafts. PL 21-126 Figs. 200–202 for the parts and
## their names, 21-71 Fig. 49 for the shafts. The seven screws and the edge of
## the opening come from four parts-book drawings solved together (about 1.5 mm
## in place, 2 mm in height), the outer face from Fig. 201, levers, weight and
## bosses from owner photos 1000639458, 59 and 64 on the same structure (4 mm). Three brass forks float on needle bearings on two
## shafts. The 3/4 shaft also carries the lug and link for fifth and reverse.
## Built at neutral for t850_motion. Depths inside the cover are estimates.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const FACE := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const AX := Basis(Vector3.BACK,-PI/2)
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const SECTION := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const X := Vector3.RIGHT
const C := Vector3(388,116.1,87.6)
# Both the cover and the case drill from these same seven coordinates,
# relative to C.
const BOLTS := [Vector2(-59.7,-39.2),Vector2(9.4,-68.6),Vector2(77.8,-38.5),Vector2(87.2,23.1),Vector2(31.4,66.2),Vector2(-36.5,67.1),Vector2(-86.3,24.4)]
const BOLT_SEAT := 14.8 # above the deck, the heads end 14.7 over the joint in the photos
# These two holes also take a dowel sleeve.
const DOWELS := [2,5]
# Edge of the cover and of the opening in the case, engine (x, z).
const OUTLINE := [Vector2(291.9,111.8),Vector2(292.3,114.7),Vector2(294.9,119.1),Vector2(299,121.4),Vector2(303.8,121.6),Vector2(304.7,122.2),
	Vector2(307.4,130.8),Vector2(314.3,144.5),Vector2(325.8,153.5),Vector2(334.3,155.7),Vector2(339.7,156.1),Vector2(341.4,160.3),
	Vector2(343.2,162.7),Vector2(345.5,164.6),Vector2(348.3,165.8),Vector2(351.3,166.3),Vector2(354.3,165.9),Vector2(357.5,164.6),
	Vector2(359.8,162.7),Vector2(361.6,160.3),Vector2(363,156.6),Vector2(364.5,155.7),Vector2(408.4,155.7),Vector2(409.7,156.2),
	Vector2(412.3,160.6),Vector2(414.7,162.4),Vector2(419.2,163.6),Vector2(422.1,163.2),Vector2(426.2,160.9),Vector2(429.6,155.9),
	Vector2(444.8,153),Vector2(450.1,150.2),Vector2(467.6,119.5),Vector2(469.9,119.1),Vector2(472.9,120.2),Vector2(477.5,120.2),
	Vector2(480.3,119.1),Vector2(483.1,116.7),Vector2(484.7,113),Vector2(485.4,105.7),Vector2(484,97.8),Vector2(483.9,59.8),
	Vector2(479.7,46.7),Vector2(471.1,38.6),Vector2(462.1,32.9),Vector2(458.7,25.1),Vector2(457.8,24.2),Vector2(449,20.6),
	Vector2(408.1,20.9),Vector2(407.3,19.9),Vector2(406.9,16.7),Vector2(406,14.3),Vector2(404.2,11.9),Vector2(399.7,9.5),
	Vector2(394.7,9.6),Vector2(390.6,11.9),Vector2(389,13.9),Vector2(387.9,16.7),Vector2(387.6,20.1),Vector2(386.7,21.1),
	Vector2(353.7,21.7),Vector2(346.7,24.9),Vector2(335.6,40.4),Vector2(334.4,40.6),Vector2(331,39),Vector2(328.1,38.6),
	Vector2(325.6,39),Vector2(321.5,41.3),Vector2(319.7,43.7),Vector2(318.4,49.1),Vector2(316.6,51.7),Vector2(308.5,58),
	Vector2(306.1,65.8),Vector2(305.8,101.6),Vector2(304.9,102.4),Vector2(299.4,102.5),Vector2(296.6,103.6),Vector2(293.3,106.9)]
# The outer face runs past the joint in both front corners, Fig. 201.
const PLATE := [Vector2(291.6,111.7),Vector2(292.1,114.9),Vector2(294.8,119.3),Vector2(299,121.7),Vector2(303.5,121.9),Vector2(304.5,122.6),
	Vector2(307.1,130.9),Vector2(313.5,144),Vector2(317.9,147.8),Vector2(319.2,150.6),Vector2(340.7,160.3),Vector2(343.3,163.3),
	Vector2(348.1,166.1),Vector2(351.4,166.6),Vector2(354.5,166.2),Vector2(357.3,165),Vector2(359.7,163.3),Vector2(361.4,163),
	Vector2(411.5,162.3),Vector2(414.1,162.4),Vector2(419.1,163.9),Vector2(422.3,163.4),Vector2(426.4,161),Vector2(430.1,156.1),
	Vector2(444.8,153.3),Vector2(450.3,150.4),Vector2(456.4,140),Vector2(470.5,124.6),Vector2(480.5,119.2),Vector2(482.8,117.5),
	Vector2(484.1,115.4),Vector2(485,113),Vector2(485.7,105.8),Vector2(484.3,97.7),Vector2(484.3,60.2),Vector2(482.7,54.6),
	Vector2(482.4,43.9),Vector2(479.6,35.8),Vector2(471.9,30),Vector2(460.6,28),Vector2(458.3,24.2),Vector2(449.5,20.4),
	Vector2(408.6,20.6),Vector2(407.6,19.7),Vector2(406.3,14.3),Vector2(404.6,12),Vector2(402.1,10.1),Vector2(397.5,8.9),
	Vector2(392.7,10.1),Vector2(390.2,12),Vector2(387.8,16.1),Vector2(387.1,20.1),Vector2(386.1,20.9),Vector2(354.3,21.3),
	Vector2(347.3,24),Vector2(344.8,26.4),Vector2(328.6,27.1),Vector2(327,27.9),Vector2(317.7,30),Vector2(314.4,32),
	Vector2(311.3,35.5),Vector2(310.8,55.3),Vector2(308,58.3),Vector2(305.8,65.8),Vector2(305.6,100.5),Vector2(303.4,102),
	Vector2(298.8,102.4),Vector2(294.8,104.7),Vector2(292.8,107.3)]
# Outer face above the joint. Joint and face are both seen in 1000639464.
const PLATE_TOP := 14.0
const CROSSOVER := Vector3(430,116.1,82.5)
const SELECTOR := Vector3(370,116.1,114)
# The two lever shafts reach down to the mechanism, whose heights follow the
# shift rails and not the cover.
const WORKS := 105.0
# Pins that take the cable ends, at the top of their collars. Levers, pins and
# counterweight are triangulated from 1000639458, 59 and 64. The views leave
# about 5 mm in height.
const CROSS_PIN := Vector3(402,175,53)
const SELECT_PIN := Vector3(332,173.4,67.3)
# The crank under the cover reaches over the middle of the shift shaft.
const CAM_THROW := SELECTOR.z-79.6
const LEVER_ANGLE := .2347 # 8 mm at that crank
# Main shaft under the cover. The selector turns on it to pick a gate and
# slides on it to engage. Seen from the bell, positive turns toward 5/R.
const SHAFT := Vector3(0,91,79.6)
const SHAFT_R := 7.7
const LANE_ANGLE := .303
const CROSS_ANGLE := .24
const CAST := Color("#979999")
const DARK := Color("#50575e")
const ZINC := Color("#b8baba")
const BRASS := Color("#bd914e")
const RAIL := Vector3(0,31.67,99.75)
const SHORT := Vector3(0,52.18,46.07)
const RAIL_R := 7.0
const RAIL_ENDS := Vector2(360,587.5)
# Open faces of the bushes 5080909AA in the case and the end cover.
const BUSH_FRONT := 370.0
const BUSH_END := 572.0
# Middle of the gates and of the slots in the three fork ends.
const GATE_X := 435.5
const GATES := {"12":85.8,"34":79.6,"5R":73.4}
# Tops of the gates run just under the ribbed half of the selector.
const GATE_TOP := 74.0
# Section of the link seen along the shafts: toward the 5/R fork, outward.
const ACROSS := Vector3(0,-0.3568,0.9342)
const OUTWARD := Vector3(0,0.9342,0.3568)


static func _tube(a:Vector3,b:Vector3,r:float) -> Array:
	return F.piece(K.tube(PackedVector3Array([a,b]),r,20))


static func _hull(discs:Array) -> PackedVector2Array:
	var cloud:=PackedVector2Array()
	for d in discs: cloud.append_array(K.circle(d[1],d[0],28))
	var edge:=Geometry2D.convex_hull(cloud)
	edge.resize(edge.size()-1)
	return edge


static func _round(points:Array,r:float) -> PackedVector2Array:
	var all:=[]
	for i in points.size(): all.append(i)
	return BlockHead._fillet(PackedVector2Array(points),all,r)


## Solid section with everything inside a bore taken away.
static func _bored(poly:PackedVector2Array,c:Vector2,r:float) -> PackedVector2Array:
	var left:=Geometry2D.clip_polygons(poly,K.circle(r,c,40))
	var best:=PackedVector2Array()
	var most:=0.0
	for piece in left:
		var area:=0.0
		for i in piece.size(): area+=piece[i-1].cross(piece[i])
		if absf(area)>most:
			most=absf(area)
			best=piece
			if area<0: best.reverse()
	return best


## Upright end plate with the slot for the selector finger.
static func _gate(parts:Array,z:float,x0:float,x1:float,low:float) -> void:
	var edge:=PackedVector2Array([Vector2(x0,low),Vector2(x1,low),Vector2(x1,GATE_TOP),Vector2(GATE_X+5.5,GATE_TOP),
		Vector2(GATE_X+5.5,66),Vector2(GATE_X-5.5,66),Vector2(GATE_X-5.5,GATE_TOP),Vector2(x0,GATE_TOP)])
	parts.append(F.piece(K.extrude(edge,5.1),Vector3.BACK*z))


## One brass fork: floating eye with a needle bearing in both ends and a
## crescent running in the sleeve groove, joined by one broad web. `span`
## holds both ends of the crescent; each stops short of the other shaft.
## `flank` is where the web leaves the crescent on both sides.
static func _fork(out:Dictionary,id:String,hub:Vector3,eye:Vector2,r_eye:float,plate:Vector2,span:Vector2,flank:Vector2,offset:float,shapes:Array) -> void:
	const Gears = preload("res://scripts/parts/t850_gears.gd")
	var seat:=SHORT if id=="34" else RAIL
	var axis:=Vector3(0,hub.y,hub.z)
	var radial:=axis.direction_to(seat)
	var pose:=Basis(radial,X.cross(radial),X)
	var l:=axis.distance_to(seat)
	var arm:=[F.turn([[7.6,eye.x+15],[8.9,eye.x+15],[8.9,eye.x],[r_eye-1,eye.x],[r_eye,eye.x+1],[r_eye,eye.y-1],[r_eye-1,eye.y],
		[8.9,eye.y],[8.9,eye.y-15],[7.6,eye.y-15],[7.6,eye.x+15]],seat,RotatingParts.y_to_x(),36)]
	# Crescent outside the sleeve. The 3/4 fork ends beside the cluster
	# gear, the 5/R fork beside the nut on the input shaft.
	var inner:=Gears.SLEEVE_R+.9
	var outer:=inner+5.0
	var edge:=K.circle(outer,Vector2.ZERO,56,span.x,span.y)
	var back:=K.circle(inner,Vector2.ZERO,56,span.x,span.y)
	back.reverse()
	edge.append_array(back)
	var web:=PackedVector2Array()
	for i in 17: web.append(Vector2.from_angle(lerpf(flank.x,flank.y,i/16.0))*(inner+2.0))
	for side in [1,-1]: web.append(Vector2(l,(r_eye-.9)*side))
	edge=_bored(Geometry2D.merge_polygons(edge,web)[0],Vector2(l,0),10.7)
	arm.append(F.piece(K.extrude(edge,plate.y-plate.x),axis+X*(plate.x+plate.y)*.5,pose))
	# Tongue in the groove.
	var tongue:=K.circle(inner+1.5,Vector2.ZERO,56,span.x,span.y)
	back=K.circle(Gears.GROOVE_R+.8,Vector2.ZERO,56,span.x,span.y)
	back.reverse()
	tongue.append_array(back)
	arm.append(F.piece(K.extrude(tongue,Gears.GROOVE_W-.7),axis+X*hub.x,pose))
	arm.append_array(shapes)
	var rollers:=[]
	for end:float in [eye.x+7.5,eye.y-7.5]:
		rollers.append(F.turn([[8.1,-7],[8.82,-7],[8.82,7],[8.1,7],[8.1,-7]],seat+X*end,AX,36))
		for i in 18:
			var p:=seat+X*end+Vector3.UP.rotated(X,i*TAU/18)*8.0
			rollers.append(F.piece(K.tube(PackedVector3Array([p-X*6.2,p+X*6.2]),.8,8)))
	var move:=radial*.094+X*offset
	out["Fork"+id]=[K.merge(arm),BRASS,.61,move]
	out["Needles"+id]=[K.merge(rollers),ZINC,.82,move+X*.038]


## Inside of a drilled cross hole, normals toward its axis.
static func _hole(p:Vector3,turn:Basis,r:float,half:float) -> Array:
	return F.turn([[r,half],[r,-half]],p,turn,16)


static func _forks(out:Dictionary) -> void:
	const Gears = preload("res://scripts/parts/t850_gears.gd")
	var up:=Vector3.UP
	var rail:=Vector2(RAIL.y,RAIL.z)
	var short:=Vector2(SHORT.y,SHORT.z)
	# 1/2: bracket from the eye to its gate, Fig. 202 item 5.
	var first:=[]
	_gate(first,GATES["12"],424,447,57)
	first.append(F.piece(K.extrude(_bored(_round([Vector2(35,107.5),Vector2(44,106.5),Vector2(66,90.6),Vector2(66,83.6),Vector2(58,83.6),Vector2(36,90)],3),rail,10.6),23),
		X*GATE_X,SECTION))
	_fork(out,"12",Gears.OUT+X*Gears.HUBS[0],Vector2(394,462),12.4,Vector2(393.4,405),Vector2(-1.55,1.6),Vector2(-.7,.7),-.06,first)
	# 3/4: long bar from the eye forward to its gate, item 4.
	var third:=[]
	_gate(third,GATES["34"],423,480,60)
	third.append(F.piece(K.extrude(_bored(_round([Vector2(51,57),Vector2(61.5,51),Vector2(74,74.6),Vector2(74,82.1),Vector2(61,82.1),Vector2(54,67)],3),short,11.0),10),
		X*475,SECTION))
	_fork(out,"34",Gears.IN+X*Gears.HUBS[1],Vector2(469,516),13.0,Vector2(470.5,487),Vector2(-1.45,1.10),Vector2(-.17,.5),0,third)
	# 5/R: the flank beside the eye takes the end of the link in a slot.
	var at:=func(e:float,n:float) -> Vector3: return SHORT+ACROSS*e+OUTWARD*n
	var turn:=Basis(ACROSS,OUTWARD,ACROSS.cross(OUTWARD))
	var fifth:=[]
	for block in [[521.0,535.7,33.5,43.2,8.0],[545.7,556.0,33.5,43.2,8.0],[535.7,545.7,33.5,36.4,8.0],[521.0,556.0,42.9,48.6,13.6]]:
		var size:=Vector3(block[3]-block[2],block[4],block[1]-block[0])
		fifth.append(F.piece(K.box(size),at.call((block[2]+block[3])*.5,-17.2+block[4]*.5)+X*(block[0]+block[1])*.5,turn))
	_fork(out,"5R",Gears.OUT+X*Gears.HUBS[2],Vector2(509,555.5),12.1,Vector2(542,556),Vector2(-1.0,1.6),Vector2(-.3,.7),.075,fifth)
	# Lug on the 3/4 shaft with the fifth/reverse gate, then the link that
	# carries the movement across to the 5/R fork, items 2 and 3. The pin
	# holes sit where Fig. 202 shows them.
	var pose_lug:=Basis(X,.05)
	var pose_link:=Basis(X,-.15)
	var drill:=func(shape:Array,p:Vector3,turned:Basis,reach:float) -> Array:
		return F.piece(F.port_shell(K.merge([shape]),[[p,turned*up,2.62,-reach,reach]]))
	var lug_at:=SHORT+X*426
	var link_at:=SHORT+X*545.25
	var lug:=[drill.call(F.turn([[7.05,414],[8.6,414],[9.4,414.8],[9.4,446.2],[8.6,447],[7.05,447],[7.05,414]],SHORT,RotatingParts.y_to_x(),48),lug_at,pose_lug,14)]
	_gate(lug,GATES["5R"],425,446,58)
	lug.append(F.piece(K.extrude(_bored(_round([Vector2(47.4,53.5),Vector2(59.5,50),Vector2(65.9,60),Vector2(65.9,75.9),Vector2(58,75.9),Vector2(50.5,63)],2.0),short,8.4),21),X*GATE_X,SECTION))
	# The rounded outer face pushes the back-up lamp switch in reverse.
	var link:=[drill.call(F.turn([[7.05,535],[10.6,535],[11.2,535.6],[11.2,553.4],[9.6,555.5],[7.05,555.5],[7.05,535]],SHORT,RotatingParts.y_to_x(),56),link_at,pose_link,16)]
	var bar:=PackedVector2Array([Vector2(7.6,-1.6),Vector2(29,-1.6),Vector2(36,-3.0),Vector2(41,-6.2),Vector2(42.4,-8.9),
		Vector2(31,-8.9),Vector2(24,-8.4),Vector2(9.8,-8.4),Vector2(8.4,-6.2),Vector2(8.2,-4)])
	bar.reverse()
	link.append(F.piece(K.extrude(bar,20.5),link_at,Basis(ACROSS,OUTWARD,ACROSS.cross(OUTWARD))))
	link.append(F.piece(K.box(Vector3(5.6,8,9.4)),at.call(39.6,-12.4)+X*540.7,turn))
	var pins:=[]
	for row in [[lug,lug_at,pose_lug,9.4],[link,link_at,pose_link,11.2]]:
		var h:float=row[3]-.4
		pins.append(F.turn([[1.3,-h],[2.2,-h],[2.55,.5-h],[2.55,h-.5],[2.2,h],[1.3,h],[1.3,-h]],row[1],row[2],16))
		for side in [-1,1]: row[0].append(_hole(row[1]+row[2]*up*side*(row[3]+7.05)*.5,row[2],2.62,(row[3]-7.05)*.5))
	var follow:=Vector3(0,.10,.02)
	out["ShiftLug5R"]=[K.merge(lug),DARK,.66,follow]
	out["ShiftLink5R"]=[K.merge(link),DARK,.66,follow+X*.05]
	out["ShiftPins5R"]=[K.merge(pins),ZINC,.8,follow+up*.05]
	for row in [["ShiftRail15",RAIL],["ShiftRail34",SHORT]]:
		var bar_shape:=[[0,RAIL_ENDS.x],[RAIL_R-1.2,RAIL_ENDS.x],[RAIL_R,RAIL_ENDS.x+1.4],[RAIL_R,RAIL_ENDS.y-1.4],[RAIL_R-1.2,RAIL_ENDS.y],[0,RAIL_ENDS.y]]
		var stock:=[F.turn(bar_shape,row[1],RotatingParts.y_to_x(),32)]
		if row[1]==SHORT:
			for hole in [[lug_at,pose_lug],[link_at,pose_link]]:
				stock=[drill.call(stock[0],hole[0],hole[1],9.0)]
			for hole in [[lug_at,pose_lug],[link_at,pose_link]]: stock.append(_hole(hole[0],hole[1],2.62,6.9))
		out[row[0]]=[K.merge(stock),ZINC,.81,Vector3(.104,0,0)]


# EDV/DDR gearshift control, 5037358AA bracket and two 6100341 screws.
# The front foot is on the bell, the rear one on the differential cover. Both
# posts moved with the re-solved photos, the front one also lies on the view
# line of the case drawing. About 4 mm.
const CABLE_SEATS := [Vector3(235.9,125.5,177.8),Vector3(236,125.5,263)]
const CABLE_HEAD := 10.4
# Upright plate, solved from 1000639464: normal, run and distance. The two
# round seats line up with the pins on the levers.
const CABLE_OUT := Vector3(-.709,0,.705)
const CABLE_ALONG := Vector3(.705,0,.709)
const CABLE_PLANE := -24.1
const FERRULES := [Vector2(290.5,162.5),Vector2(337.5,162.5)]


## Two open ferrule seats in a bent steel plate behind the shift cover.
static func _cable_support(out:Dictionary) -> void:
	var wall:=PackedVector2Array([Vector2(253.5,100),Vector2(247.5,108),Vector2(247.5,165.5),Vector2(264.5,186.5),Vector2(281.1,187.5),Vector2(283.9,180.5)])
	for i in 2:
		var c:Vector2=FERRULES[i]
		wall.append_array(K.circle(13.2,c,22,deg_to_rad(118),deg_to_rad(422)))
		wall.append(c+Vector2(6.6,18))
		wall.append(c+Vector2(3.4 if i==0 else 1.8,25))
		if i==0:
			wall.append(Vector2(315.5,188))
			wall.append(Vector2(327.5,183.5))
			wall.append(Vector2(330.9,179.5))
	wall.append_array(PackedVector2Array([Vector2(363.5,187.5),Vector2(372.5,181.5),Vector2(374.5,175.5),Vector2(374.5,140.5),
		Vector2(382.5,123),Vector2(315.5,123),Vector2(311.5,100)]))
	var turn:=Basis(CABLE_ALONG.normalized(),Vector3.UP,CABLE_ALONG.normalized().cross(Vector3.UP))
	var origin:=CABLE_OUT.normalized()*CABLE_PLANE
	var support:=[F.piece(K.extrude(wall,4),origin,turn)]
	# Feet folded to both sides of the plate.
	var foot:=func(points:Array,holes:Array) -> Array:
		return F.piece(BlockHead._drilled(PackedVector2Array(points),holes,4),Vector3.UP*(CABLE_SEATS[0].y-2),FLAT)
	var line:=func(s:float) -> Vector2:
		var p:=origin+CABLE_ALONG.normalized()*s
		return Vector2(p.x,p.z)
	var a:=Vector2(CABLE_SEATS[0].x,CABLE_SEATS[0].z)
	var b:=Vector2(CABLE_SEATS[1].x,CABLE_SEATS[1].z)
	var front:=[line.call(258.5),line.call(312.5)]
	front.append_array(Array(K.circle(13,a,14,1.6,-1.2)))
	front.reverse()
	support.append(foot.call(front,[K.circle(6.55,a,24)]))
	var rear:=[line.call(315.5),line.call(381.5)]
	rear.append_array(Array(K.circle(13.5,b,16,.55,3.75)))
	support.append(foot.call(rear,[K.circle(6.55,b,24)]))
	var bolts:=[]
	var screw:=Fastener.make(12,1.75,25,CABLE_HEAD,12.4,true)
	for spot:Vector3 in CABLE_SEATS: bolts.append(Fastener.place(screw,spot+Vector3.UP*.03,Vector3.UP,Fit.TRUE))
	out["ShiftCableBracket"]=[K.merge(support),Color("#373738"),.55,Vector3.UP*.23]
	out["ShiftCableBolts"]=[K.merge(bolts),ZINC,.78,Vector3.UP*.30]


## Upper linkage from 1000639459, 1000639458 and 1000639464. The weighted
## arm steps up to its pin, the short black arm belongs to the crossover.
## Top of the counterweight, engine (x, z), traced in both photos.
const WEIGHT := [Vector2(288.8,109.6),Vector2(285,107.6),Vector2(282,96.4),Vector2(281,86.2),Vector2(281.6,76.4),
	Vector2(283.8,62.4),Vector2(288,51.8),Vector2(296.4,42.2),Vector2(307.6,33),Vector2(323.5,25.8),Vector2(334,21.8),
	Vector2(346,22),Vector2(356,20.8),Vector2(369,22.8),Vector2(376,26.8),Vector2(377.4,30.4),
	Vector2(370,38.2),Vector2(354.5,52.4),Vector2(343,63.4),Vector2(316,90),Vector2(304.5,100.8),Vector2(293,110)]
const WEIGHT_Y := Vector2(145,168.6)


## Flat piece of a lever between two heights, outline in (along, across).
static func _bar(edge:PackedVector2Array,low:float,high:float,at:Vector3,plane:Basis) -> Array:
	return F.piece(K.extrude(edge,high-low),Vector3(at.x,(low+high)*.5,at.z),plane)


static func _levers(out:Dictionary) -> void:
	var frame:=func(d:Vector3) -> Basis: return Basis(d,Vector3.UP,d.cross(Vector3.UP))
	# Selector arm. It climbs from the hub to the pin and carries a cast
	# counterweight, a segment square to the arm.
	var pin:=SELECT_PIN
	var d:=Vector3(pin.x-SELECTOR.x,0,pin.z-SELECTOR.z)
	var reach:=d.length()
	d/=reach
	var plane:=Basis(d,d.cross(Vector3.UP),Vector3.DOWN)
	var arm:=[_bar(_hull([[Vector2.ZERO,14.0],[Vector2(14.5,0),12.5],[Vector2(16,8),4.5],[Vector2(16,-8),4.5]]),141,154.5,SELECTOR,plane)]
	arm.append(F.piece(K.extrude(PackedVector2Array([Vector2(17,141),Vector2(28.5,141.6),Vector2(36,149),Vector2(44,158.4),
		Vector2(49,163.2),Vector2(reach,163.2),Vector2(reach,168.7),Vector2(57,169.6),Vector2(48,172.6),Vector2(42.6,172.2),
		Vector2(26,155),Vector2(17,154.5)]),25),Vector3(SELECTOR.x,0,SELECTOR.z),frame.call(d)))
	arm.append(F.turn([[0,0],[11.5,0],[11.5,.8],[9.4,1.1],[9.4,.5],[0,.5]],Vector3(SELECTOR.x,154.5,SELECTOR.z)))
	var mass:=PackedVector2Array(WEIGHT)
	if Geometry2D.is_polygon_clockwise(mass): mass.reverse()
	arm.append(F.piece(K.extrude(mass,WEIGHT_Y.y-WEIGHT_Y.x),Vector3.UP*(WEIGHT_Y.x+WEIGHT_Y.y)*.5,FLAT))
	# Low dish around the pin, cut off with the edge of the weight.
	var dish:=Geometry2D.intersect_polygons(K.circle(17.5,Vector2(pin.x,pin.z),48),mass)
	arm.append(F.piece(K.extrude(dish[0],1.6),Vector3.UP*(WEIGHT_Y.y+.7),FLAT))
	arm.append(F.turn([[0,168],[8.8,168],[8.8,173.4],[6.4,173.6],[4.9,174.4],[4.3,188],[3.3,189],[3.3,191],[4.2,192],[4.2,194.8],[3.4,195.7],[0,195.7]],
		Vector3(pin.x,0,pin.z),Basis.IDENTITY,28))
	out["SelectorArm"]=[K.merge(arm),Color("#aea89a"),.64,Vector3.UP*.28]
	# Crossover arm, a thin plate on its hub. The end with the pin stands
	# higher and swings over the counterweight.
	pin=CROSS_PIN
	d=Vector3(pin.x-CROSSOVER.x,0,pin.z-CROSSOVER.z)
	reach=d.length()
	d/=reach
	plane=Basis(d,d.cross(Vector3.UP),Vector3.DOWN)
	var short:=[_bar(_hull([[Vector2.ZERO,17.0],[Vector2(17,7.3),3.2],[Vector2(17,-7.3),3.2]]),163.4,167,CROSSOVER,plane),
		_bar(_hull([[Vector2(34,7.3),3.2],[Vector2(34,-7.3),3.2],[Vector2(reach,0),12.0]]),171.1,174.5,CROSSOVER,plane),
		F.piece(K.extrude(PackedVector2Array([Vector2(17,163.4),Vector2(23,163.4),Vector2(32.4,171.1),Vector2(35,171.1),
			Vector2(35,174.5),Vector2(31,174.5),Vector2(21.4,167),Vector2(17,167)]),21),Vector3(CROSSOVER.x,0,CROSSOVER.z),frame.call(d))]
	short.append(F.turn([[0,153],[14.5,153],[14.5,163.5],[0,163.5]],Vector3(CROSSOVER.x,0,CROSSOVER.z),Basis.IDENTITY,40))
	for ring in [[13.0,14.2],[7.6,8.8]]:
		short.append(F.turn([[ring[0],166.9],[ring[1],166.9],[ring[1]-.3,167.5],[ring[0]+.3,167.5],[ring[0],166.9]],Vector3(CROSSOVER.x,0,CROSSOVER.z),Basis.IDENTITY,40))
	short.append(F.turn([[0,173],[10.4,173],[10.4,174.9],[8.5,175],[8.5,176.2],[5.4,176.6],[4.6,178],[4.3,186],[3.3,187],[3.3,189],[4.2,190],[4.2,193],[3.4,193.8],[0,193.8]],
		Vector3(pin.x,0,pin.z),Basis.IDENTITY,28))
	out["CrossoverArm"]=[K.merge(short),Color("#2f3032"),.32,Vector3.UP*.28]


static func _cover(out:Dictionary) -> void:
	var rim:=PackedVector2Array()
	for v:Vector2 in _round(OUTLINE,2.6): rim.append(v-Vector2(C.x,C.z))
	var face:=PackedVector2Array()
	for v:Vector2 in _round(PLATE,3.0): face.append(v-Vector2(C.x,C.z))
	var plate:=[]
	var bolts:=[]
	var bores:=[]
	var ends:=[]
	# PL Fig. 201, seven installed flange bolts. 6100298.
	var screw:=Fastener.make(8,1.25,40,7.5,8)
	for v:Vector2 in BOLTS:
		bores.append(K.circle(4.4,v,20))
		var p:=C+FLAT*Vector3(v.x,v.y,0)
		plate.append(F.turn([[4.4,PLATE_TOP-.4],[8.8,PLATE_TOP-.4],[8.4,BOLT_SEAT-.03],[4.4,BOLT_SEAT-.03],[4.4,PLATE_TOP-.4]],p,Basis.IDENTITY,24))
		bolts.append(Fastener.place(screw,p+Vector3.UP*BOLT_SEAT,Vector3.UP,Fit.TRUE))
	# Recess for the mechanism on the inside, ribs left around the edge.
	var well:=PackedVector2Array()
	for v in [Vector2(-72,-28),Vector2(-52,-38),Vector2(-20,-50),Vector2(46,-50),Vector2(66,-34),Vector2(80,-14),
			Vector2(80,10),Vector2(48,50),Vector2(-34,60),Vector2(-60,48),Vector2(-74,10)]: well.append(v)
	well=_round(Array(well),9)
	var posts:=[[SELECTOR,16.5,13.0,22.0,24.0],[CROSSOVER,18.5,14.5,32.0,33.0]]
	var upper:=bores.duplicate()
	# The crank of the crossover shaft turns in the foot of its boss.
	for post in posts: upper.append(K.circle(7.1 if post[0]==SELECTOR else 22.4,Vector2(post[0].x-C.x,post[0].z-C.z),36))
	plate.append(F.piece(BlockHead._drilled(face,upper,4.5),C+Vector3.UP*(PLATE_TOP-2.25),FLAT))
	var lower:=bores.duplicate()
	for i in DOWELS: lower[i]=K.circle(7.25,BOLTS[i],28)
	lower.append(well)
	plate.append(F.piece(BlockHead._drilled(rim,lower,PLATE_TOP-4.5),C+Vector3.UP*(PLATE_TOP-4.5)*.5,FLAT))
	for post in posts:
		var p:Vector3=post[0]
		var h:float=post[3]
		var root:float=post[1]+2.5
		var foot:=3.6
		if p==CROSSOVER:
			root=24.0
			foot=6.4
		plate.append(F.turn([[7.1,foot],[root,foot],[root,PLATE_TOP+.1],[post[1],PLATE_TOP+1.6],[post[2],h-1],[post[2]-1,h],[7.1,h],[7.1,foot]],p,Basis.IDENTITY,40))
		var wedge:=PackedVector2Array([Vector2(post[2]-1,13),Vector2(post[4],13),Vector2(post[4]-1,14.8),Vector2(post[2]-1,lerpf(PLATE_TOP,h,.72))])
		for j in (7 if h>30 else 5):
			plate.append(F.piece(K.extrude(wedge,2.8),p,Basis(Vector3.UP,j*TAU/(7 if h>30 else 5)+(-.17 if h>30 else .35))))
		ends.append(F.turn([[6.94,h-.6],[11,h-.6],[11,h+1],[10,h+2],[9,h+2.6],[6.94,h+2.6],[6.94,h-.6]],p))
	# Dowel sleeves between the case and the cover, seen in the parts-book drawing.
	var sleeves:=[]
	for i in DOWELS: sleeves.append(F.turn([[5.3,-6.5],[7.2,-6.5],[7.2,6.5],[5.3,6.5],[5.3,-6.5]],C+Vector3(BOLTS[i].x,0,BOLTS[i].y),Basis.IDENTITY,28))
	out["ShiftDowels"]=[K.merge(sleeves),ZINC,.72,Vector3.UP*.12]
	# Two round pads with short gussets and the flat one beside them, Fig. 200.
	for spec in [[Vector3(391.8,C.y,128.6),13.0,20.5,18.5,6,.35],[Vector3(387.7,C.y,80.8),10.6,17.0,16.6,6,.2]]:
		var pad:Vector3=spec[0]
		var r:float=spec[1]
		var top:float=spec[2]
		plate.append(F.turn([[0,13],[r,13],[r-.6,top-2],[r-1.8,top],[0,top]],pad,Basis.IDENTITY,32))
		for j in spec[4]:
			plate.append(F.piece(K.extrude(PackedVector2Array([Vector2(r-2,13),Vector2(spec[3],13),Vector2(r-1,top-2)]),2.4),pad,Basis(Vector3.UP,j*TAU/6+spec[5])))
	plate.append(F.turn([[0,13],[11.4,13],[10.6,15.4],[9.4,15.4],[9.2,14.9],[0,14.9]],Vector3(366.5,C.y,50.2),Basis.IDENTITY,32))
	# Vent beside the front screw, Fig. 200 item 2.
	var vent:=[F.turn([[0,13.6],[9,13.6],[9,15.2],[7.6,15.6],[7.6,17],[5.9,17.6],[5.9,34],[4.7,36],[0,36]],Vector3(425.5,C.y,48.8),Basis.IDENTITY,24)]
	out["ShiftVent"]=[K.merge(vent),ZINC,.74,Vector3.UP*.262]
	out["ShiftPlate"]=[K.merge(plate),CAST,.58,Vector3.UP*.236]
	out["ShiftPlugs"]=[K.merge(ends),Color("#222631"),.06,Vector3.UP*.282]
	out["ShiftPlateBolts"]=[K.merge(bolts),ZINC,.8,Vector3.UP*.34]


## Mechanism under the cover, Fig. 201: fixed shaft in two cast bearings,
## sliding selector with the finger, blocker around it, detent and the
## fifth/reverse blockout pin. Both bearings are relieved on the inside,
## which leaves the selector its travel.
static func _inside(out:Dictionary) -> void:
	var down:=Vector3.UP
	var shaft:=[F.turn([[0,312.8],[6.8,312.8],[SHAFT_R,313.8],[SHAFT_R,473.5],[6.8,474.5],[0,474.5]],SHAFT,RotatingParts.y_to_x(),36)]
	var mounts:=[]
	# The stems hang from the floor of the recess in the cover.
	var roof:=C.y+PLATE_TOP-4.5-SHAFT.y
	for span in [[319.5,338.5,348.0,17.0],[453.0,471.0,444.6,15.4]]:
		var r:float=span[3]
		mounts.append(F.turn([[SHAFT_R+.12,span[0]],[r-2.6,span[0]],[r,span[0]+3],[r,span[1]-1],[r-1,span[1]],[SHAFT_R+.12,span[1]],[SHAFT_R+.12,span[0]]],SHAFT,RotatingParts.y_to_x(),40))
		mounts.append(F.plate(r*1.9,roof-8.1,2,span[1]-span[0]-2,SHAFT+Vector3((span[0]+span[1])*.5,(roof+8.2)*.5,0),FACE))
		var near:=minf(span[1],span[2])
		mounts.append(F.plate(r*1.9,1.6,.5,absf(span[2]-span[1]),SHAFT+Vector3(near+absf(span[2]-span[1])*.5,13.9,0),FACE))
	out["ShiftShaft"]=[K.merge(shaft),ZINC,.8,down*.19]
	out["ShiftBearings"]=[K.merge(mounts),CAST,.58,Vector3.UP*.236]
	# Smooth roller with the groove for the lever and the ribbed half with
	# grooves for the crossover pin. The finger works in the blocker gap.
	var bore:=SHAFT_R+.15
	var roller:=F.turn([[bore,348.4],[12.2,348.4],[12.7,349.4],[12.7,365.8],[9.4,365.8],[9.4,374.2],[12.7,374.2],[12.7,386],[12.2,387],[bore,387],[bore,348.4]],SHAFT,RotatingParts.y_to_x(),40)
	var ribbed:=PackedVector2Array()
	for i in 12:
		for k in [[-.10,16.0],[.10,16.0],[.135,12.2],[TAU/12-.135,12.2]]:
			ribbed.append(Vector2.from_angle(i*TAU/12+PI/12+.245+k[0])*k[1])
	var selector:=[roller,F.piece(BlockHead._drilled(ribbed,[K.circle(bore,Vector2.ZERO,28)],35.4),SHAFT+X*408.1,SECTION)]
	selector.append(F.turn([[bore,386.5],[8.8,386.5],[8.8,443.4],[bore,443.4],[bore,386.5]],SHAFT,RotatingParts.y_to_x(),32))
	var finger:=[F.piece(K.extrude(PackedVector2Array([Vector2(GATE_X-5,-21.9),Vector2(GATE_X-4,-23.5),Vector2(GATE_X+4,-23.5),Vector2(GATE_X+5,-21.9),Vector2(GATE_X+5,-8.2),Vector2(GATE_X-5,-8.2)]),4.6),SHAFT)]
	out["SelectorCarrier"]=[K.merge(selector),ZINC,.76,down*.19]
	out["SelectorFinger"]=[K.merge(finger),ZINC,.76,down*.17]
	# Ring segments beside the finger hold the other gates in neutral. The
	# ribbed half slides inside them. The end plate is slotted as well.
	var lobes:=[]
	for side in [-1,1]:
		for part in [[16.6,19.5,430.4,440.6],[9.2,16.8,440.5,443.7]]:
			var lobe:=PackedVector2Array()
			for i in 15: lobe.append(Vector2.from_angle(PI+side*lerpf(.19,1.9,i/14.0))*part[1])
			for i in 15: lobe.append(Vector2.from_angle(PI+side*lerpf(1.9,.19 if part[0]>12 else .32,i/14.0))*part[0])
			if side<0: lobe.reverse()
			lobes.append(F.piece(K.extrude(lobe,part[3]-part[2]),SHAFT+X*(part[2]+part[3])*.5,SECTION))
	out["ShiftBlocker"]=[K.merge(lobes),DARK,.72,down*.18]
	# Selector lever with the fan-shaped detent and the crank for the roller.
	var foot:=Vector3(SELECTOR.x,WORKS,SELECTOR.z)
	var rise:=C.y-WORKS
	var cam:=[F.turn([[0,-14.5],[6.9,-14.5],[6.9,27.5+rise],[5.7,28.5+rise],[5.7,33.5+rise],[0,33.5+rise]],foot,Basis.IDENTITY,28),
		F.turn([[6.9,-13],[13,-13],[13,-3.4],[6.9,-3.4],[6.9,-13]],foot,Basis.IDENTITY,30)]
	cam.append(F.piece(K.extrude(PackedVector2Array([Vector2(4,-10),Vector2(33,-15),Vector2(42,-9),Vector2(44,1),Vector2(40,12),Vector2(4,10)]),7),
		foot-Vector3.UP*8.6,Basis(X,.0)*FLAT*Basis(Vector3.BACK,.42)))
	for a:float in [-.2,-.06,.08]:
		var v:=Vector3(cos(a+.42),0,sin(a+.42))
		cam.append(_tube(foot-Vector3.UP*4.9+v*24,foot-Vector3.UP*4.9+v*41,1.3))
	cam.append(F.piece(K.extrude(_hull([[Vector2.ZERO,8.0],[Vector2(0,-CAM_THROW),5.2]]),3.2),foot+Vector3.UP*.8,FLAT))
	cam.append(F.turn([[0,-4.4],[3.4,-4.4],[3.8,-4.0],[3.8,-.6],[0,-.6]],foot-Vector3.BACK*CAM_THROW,Basis.IDENTITY,20))
	out["SelectorCam"]=[K.merge(cam),DARK,.7,down*.22]
	# Crossover shaft with the eccentric pin in the ribbed selector.
	foot=Vector3(CROSSOVER.x,WORKS,CROSSOVER.z)
	var crank:=[F.turn([[0,2.9],[6.9,2.9],[6.9,37.5+rise],[5.7,38.5+rise],[5.7,43.5+rise],[0,43.5+rise]],foot,Basis.IDENTITY,28),
		F.piece(K.extrude(_hull([[Vector2.ZERO,9.0],[Vector2(-17,0),4.6]]),3),foot+Vector3.UP*4.5,FLAT),
		F.turn([[0,-.7],[1.2,-.7],[1.5,-.3],[2.2,3.1],[0,3.1]],foot-X*17,Basis.IDENTITY,18)]
	out["CrossoverCam"]=[K.merge(crank),DARK,.7,down*.22]
	# Spring plunger against the fan, and the blockout pin with its cam.
	var plunger:=Vector3(418.1,96.4,136.2)
	var detent:=[F.turn([[0,-9],[2.6,-7],[4.4,-3],[4.4,9],[0,9]],plunger,Basis(Quaternion(Vector3.UP,Vector3(.93,0,.37).normalized())),20)]
	detent.append(F.turn([[0,31],[5,31],[5.6,32],[5.6,60],[5,61],[0,61]],Vector3(376,97,4.6),Basis(X,PI/2),24))
	detent.append(F.plate(6,8,1,12,Vector3(391.6,98,44.6),FACE))
	detent.append(F.plate(17,9,1.4,8,Vector3(396,99,50.6),FLAT))
	out["SelectorDetent"]=[K.merge(detent),DARK,.64,down*.19]
	out["SelectorSprings"]=[K.merge([F.piece(K.helix(5.5,8,4,.9),plunger+Vector3(8.4,0,3.3),Basis(Quaternion(Vector3.UP,Vector3(.93,0,.37).normalized()))),
		F.piece(K.helix(7.4,14,5,1.1),Vector3(376,97,38.6),Basis(X,PI/2))]),ZINC,.86,down*.19]


static func build() -> Dictionary:
	var out := {}
	_forks(out)
	_cover(out)
	_inside(out)
	_levers(out)
	_cable_support(out)
	return out
