## T850 end cover and pressed end plate, PL 21-68 Figs. 30 and 32. The outline
## of the plate, its two teardrop oil passages, the ribs on the wall and all
## screws are straightened out of the assembled view in the parts book, the
## opening out of its view of the bare case. The crest over the input shaft and
## the two flutes beside it follow the photos 1000639458 and 59: there the
## crest is cut off on a slant above the plate, where that drawing and PL
## Fig. 33 carry the plate over it. Both are solved together with two
## more drawings of the set. Stations along the shafts come from the section
## PL 21-53 Fig. 1. The lower rear is not visible in any view and is an
## estimate. Millimetres in the unmirrored engine frame.
extends RefCounted

const C = preload("res://scripts/parts/t850_case.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const Service = preload("res://scripts/parts/t850_service.gd")
const Switch = preload("res://scripts/parts/t850_reverse_switch.gd")
const Tower = preload("res://scripts/parts/t850_shift.gd")
const AX := Vector3.RIGHT
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const FLANGE := 546.7
const WALL_IN := 586.5
const FACE := 606.1
const PLATE_T := 4.0
const WALL := 6.5
# End of the hollow under the raised block, where the oil trough stands.
const TROUGH_FLOOR := 551.0

# Wall behind the joint flange (x 549) and where it starts to turn in toward
# the plate, (y, z). It stands almost square to the joint. The front is
# measured from the feet of its ribs and the edges in five views.
const ROOT := [Vector2(-125.7,41.4),Vector2(-117.1,20.1),Vector2(-115.4,10),Vector2(-115.2,4.7),Vector2(-119.1,-27),
	Vector2(-118.6,-41.5),Vector2(-115.3,-55.7),Vector2(-109.3,-69.1),Vector2(-100.8,-82.5),Vector2(-92,-91),Vector2(-84,-95),
	Vector2(-76,-96.3),Vector2(-66,-96.2),Vector2(-54,-95.6),Vector2(-46,-94.4),Vector2(-40,-92.4),Vector2(-30,-87.8),Vector2(-20,-82.5),
	Vector2(-10,-76.8),Vector2(-5,-74.2),Vector2(-2.2,-72.6),Vector2(0.6,-61.9),Vector2(8,-61),Vector2(14.5,-59.4),Vector2(22,-57.2),
	Vector2(28.5,-54.4),Vector2(34.5,-51),Vector2(40,-47.6),Vector2(45,-44),Vector2(49,-40.6),Vector2(53,-35.4),Vector2(56.6,-29.4),
	Vector2(59.8,-21.3),Vector2(62.8,-13),Vector2(66.5,-6),
	Vector2(70.8,8),Vector2(70,22),Vector2(69.2,36),Vector2(66,46),Vector2(64,56),Vector2(62.5,64),Vector2(61.5,70),Vector2(60,76),
	Vector2(58.4,84),Vector2(57.4,92),Vector2(57,99),Vector2(58.2,105),Vector2(61.6,111.5),Vector2(64.8,117.5),Vector2(65.8,125),Vector2(63.8,133.6),Vector2(60,140.2),Vector2(55.3,145.9),Vector2(48.4,148.5),
	Vector2(33.4,149.8),Vector2(20.8,136.2),Vector2(-26.1,151.3),Vector2(-46.3,154.9),Vector2(-60.6,155.8),
	Vector2(-74.5,153.2),Vector2(-87.7,147.9),Vector2(-93.8,144.3),Vector2(-105,135.6),Vector2(-114,124.5),
	Vector2(-117.7,118.5),Vector2(-125.7,99),Vector2(-129.2,86.1),Vector2(-130.9,72.9),Vector2(-128.6,53.4)]
# Beyond the pad and the fill boss the wall falls back to a cylinder round the
# idler gear, by angle from HUB, the silhouette in 1000639458.
const DRAFT := [[-180.0,0.0],[-150,0.0],[-143.9,1.0],[-138.8,5.0],[-132,11.0],[-126,19.0],[-121,19.0],[-118.2,16.0],[-115.7,13.0],[-111.8,8.0],
	[-107.6,4.7],[-102.1,3.5],[-95,1.6],[-88,0.0],[180,0.0]]
# Outline of the end plate. Its upper edge follows 1000639458: on both real
# covers it runs below the one drawn in the parts book.
const PLATE := [Vector2(68.6,8.4),Vector2(68.8,17),Vector2(68.6,26),Vector2(68.1,35.5),Vector2(67.6,45),Vector2(66.9,50),
	Vector2(65.4,55),Vector2(63.8,59),Vector2(61.4,65),Vector2(57.8,76),Vector2(54.6,84),Vector2(51.2,91),Vector2(49.6,96),
	Vector2(48.7,101),Vector2(48.7,106),Vector2(49.7,111.5),Vector2(51.6,117),Vector2(54.4,122.5),Vector2(57,127.5),
	Vector2(58,132),Vector2(57.2,137),Vector2(54.6,142),Vector2(50.8,148.5),Vector2(47.4,153.6),Vector2(43,156.6),Vector2(38.5,156.8),
	Vector2(33.5,153),Vector2(30.3,147.5),Vector2(29.5,141),Vector2(27.5,135.5),
	Vector2(23.5,131),Vector2(17.5,128.6),Vector2(5,127.6),Vector2(-15,128),Vector2(-35,129.5),Vector2(-48,129.7),Vector2(-62,128),
	Vector2(-75,124.8),Vector2(-85,119.3),Vector2(-94,108.5),Vector2(-100,98),Vector2(-104,88),Vector2(-106,75),Vector2(-105.5,62),
	Vector2(-102.5,48),Vector2(-98.5,30),Vector2(-94,10),Vector2(-88.5,-15),Vector2(-86.5,-25),Vector2(-80.5,-38),
	Vector2(-74.5,-50),Vector2(-69,-53),Vector2(-50,-57),Vector2(-30,-60),Vector2(-10,-61),Vector2(3,-60.6),Vector2(16,-58),
	Vector2(28.5,-53.3),Vector2(39,-45.5),Vector2(47,-36.5),Vector2(53,-26.5),Vector2(56.7,-19),Vector2(60,-12),Vector2(64,-8),
	Vector2(67.3,-1.5)]
# The wall runs square into the end face, PL 21-53 Fig. 1 and 1000639458: only
# so much of it is lost there, by angle from HUB. Along the bottom the corner
# is round. Between the long rib and the lower web it turns in to LAND_EDGE.
const SQUARE := [[-180,12.5],[-140,12.5],[-126,60],[-82.6,60],[-79.4,1.2],[62,1.2],[80,7],[95,12.5],[180,12.5]]
const LAND_EDGE := [Vector2(-3,-40),Vector2(-3.5,-66),Vector2(-8,-64),Vector2(-14,-62.2),Vector2(-20,-61.7),Vector2(-28,-61.6),Vector2(-34,-65),
	Vector2(-39,-67.1),Vector2(-44,-68.1),Vector2(-50,-68),Vector2(-55,-66.5),Vector2(-61,-62.5),Vector2(-69.5,-55.2),Vector2(-60,-40)]
# Station where the wall turns in, by angle, and where it gets there.
const LEDGE := -103.25
const HOLD := [[-180,589],[-140,589],[-122.85,592],[LEDGE-.2,594],[LEDGE+.2,585],[-79,584],[62,584],[95,589],[180,589]]
const LAND := [[-180,606],[-140,606],[-122.85,604],[-79,603.5],[62,605],[95,606],[180,606]]
# Broad crest and two flutes: axis (y, z), radius, last station, rounding.
const FLUTES := [[Vector2(68.0,11.0),21.5,606.0,1.0],[Vector2(66,51),12.5,596.0,11.0],[Vector2(45.5,88.5),15.5,601.0,9.0]]
# The crest is cut off by a slanted plane: station and height of a point on
# it, and how far it falls per millimetre.
const CUT := Vector3(596.5,88.8,-1.92)
# Shallow groove along the rear housing, 1000639458: axis (y, z), radius and
# the station of its round end.
const GROOVE := [Vector2(66.3,115.2),4.7,594.3]
const PLATE_HOLES := [Vector2(53.3,-5.2),Vector2(17.6,-46.2),Vector2(-33.4,-47),Vector2(-75.8,-20.3),Vector2(-49,21.6),
	Vector2(-1.2,52),Vector2(51.5,71.3),Vector2(41.6,144),Vector2(-14,114.8),Vector2(-72.2,110.7),Vector2(-93,58.9)]
# Pressed oil passage over the end of the input shaft, a teardrop from the
# shaft to the oil gallery, (y, z) from the axis. The one over the
# intermediate shaft is the same shape, turned until its tip lies at TIPS[1].
const DROP := [Vector2(0,-28),Vector2(10,-26.5),Vector2(19,-21),Vector2(24.5,-12),Vector2(29,-2),Vector2(35,3),Vector2(44,8),
	Vector2(54,13),Vector2(60,20),Vector2(61.5,29),Vector2(58.5,37),Vector2(51,43),Vector2(43,45),Vector2(36,43),Vector2(28,38),
	Vector2(18,30),Vector2(12,27),Vector2(3,28.5),Vector2(-6,28),Vector2(-14,24),Vector2(-23,17),Vector2(-28,8),Vector2(-28.5,0),
	Vector2(-26,-10),Vector2(-20.5,-19),Vector2(-12,-25)]
const TIPS := [Vector2(45,28.5),Vector2(52,17.5)]
# Section of the passage: how far in from its outline, how high.
const RISE := [[0.0,0.0],[1.2,.3],[2.8,1.1],[4.6,3.4],[6.6,6.8],[8.0,8.4],[10.2,9.4],[13.2,9.8]]
const GAUGE := 2.4
const PLATE_SEAT := FACE+PLATE_T
const PLATE_HEAD := 5.6
static var _tables := []


static func _spoke(which:int,angle:float) -> float:
	if _tables.is_empty():
		for poly in [ROOT,PLATE,LAND_EDGE,mouth()]:
			var row:=PackedFloat32Array()
			for i in 361:
				var ray:=Vector2.from_angle(i*TAU/360-PI)*400
				var far:=0.0
				for j in poly.size():
					var hit=Geometry2D.segment_intersects_segment(Vector2.ZERO,ray,poly[j-1]-C.HUB,poly[j]-C.HUB)
					if hit!=null: far=maxf(far,hit.length())
				row.append(far)
			_tables.append(row)
	var at:=(wrapf(angle,-PI,PI)+PI)*360/TAU
	var t:PackedFloat32Array=_tables[which]
	return lerpf(t[floori(at)],t[mini(floori(at)+1,360)],at-floorf(at))


## Opening of the cover at the joint, the same as in the case.
static func mouth() -> PackedVector2Array:
	return C._offset(C.outline(C.JOINT),-8.0)


static func _union(a:float,b:float,k:float) -> float:
	var h:=maxf(k-absf(a-b),0.0)/k
	return maxf(a,b)+h*h*k*.25


## Outside of the cover: tapered wall, the crest over the input shaft and the
## two flutes. `wall` gives the inside instead; the flutes are thinner, they
## clear the shift shaft and its link.
static func reach(angle:float,x:float,wall:=0.0) -> float:
	var deg:=rad_to_deg(wrapf(angle,-PI,PI))
	var hold:=C.Bell._table(HOLD,deg)
	var turn:=clampf((x-hold)/(C.Bell._table(LAND,deg)-hold),0,1)
	turn=lerpf(turn,turn*turn*(3-2*turn),.5)
	var root:=_spoke(0,angle)-C.Bell._table(DRAFT,deg)*smoothstep(560.0,585.0,x)
	var land:=maxf(maxf(_spoke(1,angle)+1.0,_spoke(2,angle)),root-C.Bell._table(SQUARE,deg))
	var r:=lerpf(root,land,turn)-wall
	for f in FLUTES:
		if x>=f[2]: continue
		var v:Vector2=f[0]-C.HUB
		var d:=wrapf(angle-v.angle(),-PI,PI)
		if absf(d)>.5: continue
		var radius:float=(f[1]-minf(wall,4.0))*sqrt(maxf(0.0,1.0-pow(maxf(0.0,x-f[2]+f[3])/f[3],2)))
		var span:=radius*radius-pow(v.length()*sin(d),2)
		if span<=0.0: continue
		var out:=v.length()*cos(d)+sqrt(span)
		if f==FLUTES[0]:
			var low:=(CUT.y+CUT.z*(x-CUT.x)-C.HUB.x)/cos(angle)-minf(wall,4.0)
			out=minf(out,low)
			if absf(d)<.32: r=minf(r,low)
		r=_union(r,out,2.0)
	# The link on the 3/4 shaft and the eye of the 5/R fork slide in here.
	if wall>0.0 and x<565.5:
		for room in [[Tower.SHORT,C.LINK_ROOM],[Tower.RAIL,12.9]]:
			var v:=Vector2(room[0].y,room[0].z)-C.HUB
			var d:=wrapf(angle-v.angle(),-PI,PI)
			var span:float=room[1]*room[1]-pow(v.length()*sin(d),2)
			if absf(d)<.5 and span>0.0: r=maxf(r,v.length()*cos(d)+sqrt(span))
	if wall>0.0: r=lerpf(_spoke(3,angle),r,smoothstep(539.0,553.0,x))
	# Leave room for a socket on the cover screws that stand close to the wall.
	for i in C.END_LUGS:
		if x<C.COVER_SEATS[i]-1.0: continue
		var v:Vector2=C.LUG_CENTRES[i]-C.HUB
		var d:=wrapf(angle-v.angle(),-PI,PI)
		var span:=92.0-pow(v.length()*sin(d),2)
		if absf(d)<.3 and span>0.0: r=minf(r,v.length()*cos(d)-sqrt(span)-minf(wall,3.0))
	return r


## Station where the slanted cut through the crest starts at this angle.
static func cut_at(angle:float) -> float:
	var d:=absf(wrapf(angle-(FLUTES[0][0]-C.HUB).angle(),-PI,PI))
	if d>.36: return 596.0
	var y:=C.HUB.x+reach(angle,585.0)*cos(angle)
	return lerpf(clampf(CUT.x+(y-CUT.y)/CUT.z,592.0,605.0),596.0,smoothstep(.30,.36,d))


static func _angles() -> PackedFloat32Array:
	# Closer stations where the flutes turn.
	var list:=PackedFloat32Array()
	var a:=-PI
	while a<PI-.012:
		list.append(a)
		var deg:=rad_to_deg(a)
		var next:=a+(.007 if deg>42.0 and deg<49.5 else .022 if (deg>-35 and deg<63) or (deg>-128 and deg<-83) else .042)
		for side in [-.2,.2]:
			var edge:=deg_to_rad(LEDGE+side)
			if edge>a and edge<next: list.append(edge)
		a=next
	return list


## How far a point lies outside the groove.
static func _beside_groove(p:Vector3) -> float:
	if p.x<FLANGE-1.0: return 1.0
	return Vector3(maxf(0.0,p.x-GROOVE[2]),p.y-GROOVE[0].x,p.z-GROOVE[0].y).length()-GROOVE[1]


## The hollow itself, as far as it lies inside the wall.
static func _groove() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(1)
	var last:=PackedVector3Array()
	for k in 9:
		var x:float=FLANGE-1.0 if k==0 else GROOVE[2]+GROOVE[1]*sin((k-1)*PI*.5/7.3)
		var radius:=sqrt(maxf(0.0,pow(GROOVE[1],2)-pow(maxf(0.0,x-GROOVE[2]),2)))
		var span:=[]
		for i in 181:
			var v:Vector2=GROOVE[0]+Vector2.from_angle(PI-1.6+i*3.2/180)*radius
			if reach((v-C.HUB).angle(),x)>=(v-C.HUB).length(): span.append(i)
		if span.is_empty(): break
		var row:=PackedVector3Array()
		for i in 13:
			var v:Vector2=GROOVE[0]+Vector2.from_angle(PI-1.6+lerpf(span[0],span[-1],i/12.0)*3.2/180)*radius
			row.append(Vector3(x,v.x,v.y))
		if not last.is_empty(): BlockHead._strip(st,row,last,false)
		last=row
	return K._finish(st)


static func _shell() -> ArrayMesh:
	var angles:=_angles()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts:=PackedFloat32Array()
	for a in angles: cuts.append(cut_at(a))
	for inside in [false,true]:
		st.set_smooth_group(2 if inside else 1)
		var last:=PackedVector3Array()
		for x:float in ([541.0,549.0,556.0,563.0,570.0,576.0,580.0,584.0,586.5,589.0,-.5,0.0,.12,.24,.36,.48,.6,.7,.8,.9,1.0] if not inside else \
				[JOINT_IN,540.0,544.0,549.0,553.0,560.0,565.0,566.0,572.0,582.0,WALL_IN+1]):
			var row:=PackedVector3Array()
			for i in angles.size():
				var a:=angles[i]
				# The last rows follow the cut through the crest.
				var at:=x if x>1.0 else lerpf(cuts[i],589.0,-x) if x<0.0 else lerpf(cuts[i],FACE,x)
				var v:=C.HUB+Vector2.from_angle(a)*reach(a,at,WALL if inside else 0.0)
				row.append(Vector3(at,v.x,v.y))
			if not last.is_empty():
				if inside: BlockHead._strip(st,row,last)
				else: BlockHead._strip(st,last,row)
			last=row
	return K._finish(st)


const JOINT_IN := 535.0


static func _edge(offset:float,x:=FACE,wall:=0.0) -> PackedVector2Array:
	var result:=PackedVector2Array()
	for a in _angles(): result.append(C.HUB+Vector2.from_angle(a)*(reach(a,x,wall)+offset))
	return result


## Eleven plate bolts and twelve housing bolts are independent sets, with
## the snap-ring seats exposed once the plate is off.
static func build(out:Dictionary) -> void:
	var room:=C._dense(C.trough_room(2.0),4.0)
	var housing:=[F.piece(C.trim(C.trim(_shell(),func(p:Vector3) -> float:
		return maxf(p.x-TROUGH_FLOOR-.5,-C._within(room,Vector2(p.y,p.z)))),_beside_groove)),F.piece(_groove())]
	var toolpaths:=[]
	# Joint flange with the raised bosses for the twelve cover screws.
	var land:=C._dense(C.joint_outline(false))
	var hole:=C._dense(C._weld_outline(mouth(),room))
	housing.append(F.piece(BlockHead._drilled(land,[hole,K.circle(6.9,C.JOINT_HOLE,28)],FLANGE-C.JOINT),
		AX*((FLANGE+C.JOINT)*.5),YZ))
	var screw:=Fastener.make(8,0,45,7.52,8.5,true) # 6100299
	var bolts:=[]
	for i in C.END_LUGS:
		var p:=C.cover_seat(i)
		housing.append(F.turn([[4.4,p.x],[9.3,p.x],[9.9,p.x-.7],[10.5,FLANGE-2],[4.4,FLANGE-2],[4.4,p.x]],
			Vector3(0,p.y,p.z),RotatingParts.y_to_x(),24))
		bolts.append(Fastener.place(screw,p,AX,Fit.TRUE))
		toolpaths.append([p,AX,4.3,C.JOINT-1-p.x,.1])
		toolpaths.append([p,AX,8.9,.02,16])
	# Flat-topped block between the two upper front screws, 1000639458.
	housing.append(F.piece(K.extrude(C.block_section(),TROUGH_FLOOR-C.JOINT-.1),AX*((TROUGH_FLOOR+C.JOINT)*.5+.05),YZ))
	housing.append(F.piece(K.extrude(Tower._bored(C._dense(C._fillet(C.BLOCK,4)),Vector2(Tower.SHORT.y,Tower.SHORT.z),C.LINK_ROOM),5.4),AX*(TROUGH_FLOOR+2.7),YZ))
	# Thick end wall with the two bearing bores and the idler shaft end.
	var bores:=[K.circle(G.END_R[0]+.3,Vector2.ZERO,72),K.circle(G.END_R[1]+.3,Vector2(G.OUT.y,G.OUT.z),72)]
	# The snap rings of both bearings rest on a shoulder below the face.
	var seats:=[K.circle(G.END_R[0]+3.3,Vector2.ZERO,72),K.circle(G.END_R[1]+3.3,Vector2(G.OUT.y,G.OUT.z),72)]
	var wall:=C._dense(_edge(-1.0))
	var idler:=Vector3(0,G.IDLER.y,G.IDLER.z)
	var outer:=seats.duplicate()
	outer.append(K.circle(11.5,Vector2(idler.y,idler.z),32))
	for v:Vector2 in PLATE_HOLES: outer.append(K.circle(4.25,v,16))
	# Cored pockets in the face, PL Figs. 33 and 60.
	for poly in [[Vector2(16.5,40.1),Vector2(43.8,38.1),Vector2(45.3,54.3),Vector2(32.7,60.2),Vector2(17.3,52.8)],
			[Vector2(44,7.5),Vector2(54.6,6.9),Vector2(56.7,17.2),Vector2(53.4,30.9),Vector2(44.4,31.1),Vector2(41.6,17.8)],
			[Vector2(-88,29.2),Vector2(-81.5,34.8),Vector2(-52,-2.7),Vector2(-54.1,-11.9),Vector2(-63.3,-10.7)]]:
		outer.append(C._dense(C._fillet(poly,5)))
	housing.append(F.piece(BlockHead._drilled(wall,outer,7.0),AX*(FACE-3.52),YZ))
	var inside:=bores.duplicate()
	inside.append(K.circle(15.3,Vector2(idler.y,idler.z),32))
	housing.append(F.piece(BlockHead._drilled(C._dense(_edge(-4.0,WALL_IN+2)),inside,4.0),AX*(WALL_IN+2),YZ))
	for axis:Vector3 in [G.IN,G.OUT]:
		var r:float=G.END_R[0 if axis==G.IN else 1]+.3
		housing.append(F.turn([[r,WALL_IN],[r+6,WALL_IN],[r+6,G.END_CLIP_X-.75],[r,G.END_CLIP_X-.75],[r,WALL_IN]],
			axis,RotatingParts.y_to_x(),72))
	housing.append(F.turn([[15.3,585.4],[19.5,585.4],[20.5,FACE-7],[15.3,FACE-7],[15.3,585.4]],
		idler,RotatingParts.y_to_x(),40))
	# Ribs, pad and webs along the front.
	housing.append_array(_webs())
	for v:Vector2 in PLATE_HOLES: toolpaths.append([Vector3(FACE,v.x,v.y),AX,4.2,-20,-4.5])
	for i in C.DOWEL_LUGS: toolpaths.append([Vector3(C.JOINT,C.LUG_CENTRES[i].x,C.LUG_CENTRES[i].y),AX,C.DOWEL_R+.05,-1,C.DOWEL_L*.5+.5])
	_switch_seat(housing,toolpaths)
	Service.fill_seat(housing,toolpaths)
	toolpaths.append_array(C._rail_seat(out,housing,false))
	C._add(out,"EndHousing",[F.piece(C._machine(housing,toolpaths))],C.AL,C.END)
	C._add(out,"CoverBolts",bolts,C.STEEL,C.END+AX*.142)
	_plate(out)


## Closed solid through rings of equal length, each [ring, level]. The rings
## lie in the XY plane of the mesh, the levels climb along Z.
static func _loft(rows:Array,smooth:=-1) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(smooth)
	var flip:=Geometry2D.is_polygon_clockwise(rows[0][0])
	var last:=PackedVector3Array()
	for row:Array in rows:
		var ring:=PackedVector3Array()
		for p:Vector2 in row[0]: ring.append(Vector3(p.x,p.y,row[1]))
		if flip: ring.reverse()
		if not last.is_empty(): BlockHead._strip(st,last,ring)
		last=ring
	st.set_smooth_group(-1)
	for top in [false,true]:
		var poly:PackedVector2Array=rows[-1 if top else 0][0]
		var level:float=rows[-1 if top else 0][1]
		var tris:=Geometry2D.triangulate_polygon(poly)
		for k in range(0,tris.size(),3):
			var t:=[poly[tris[k]],poly[tris[k+1]],poly[tris[k+2]]]
			if ((t[1]-t[0]).cross(t[2]-t[0])>0)==top: t.reverse()
			for v:Vector2 in t: st.add_vertex(Vector3(v.x,v.y,level)*K.MM)
	return K._finish(st)


## Raised pad: `edge` is its outline at the face, each step [depth, growth].
## Nothing of it reaches past the joint.
static func _raised(edge:PackedVector2Array,steps:Array,start:float) -> ArrayMesh:
	var rows:=[]
	for step:Array in steps:
		var ring:=C._offset(edge,step[1])
		for i in ring.size(): ring[i].x=maxf(ring[i].x,start)
		rows.append([ring,step[0]])
	return _loft(rows)


## Rib along the wall. Each station: crest (x, y, z), direction it stands in,
## width and how deep it reaches down.
static func _ridge(stations:Array) -> ArrayMesh:
	var rows:=[]
	for s:Array in stations:
		var crest:=Vector2(s[0].y,s[0].z)
		var d:Vector2=s[1].normalized()
		var side:Vector2=Vector2(-d.y,d.x)*s[2]*.5
		var curl:=minf(1.3,s[2]*.3)
		var ring:=PackedVector2Array()
		for v in [[-1.12,-s[3]],[-1.0,-curl],[-.86,-curl*.35],[-.5,0.0],[.5,0.0],[.86,-curl*.35],[1.0,-curl],[1.12,-s[3]]]:
			ring.append(crest+side*v[0]+d*v[1])
		rows.append([ring,s[0].x])
	return _loft(rows)


# Blank pad between the front screws 10 and 11: middle, face 4.7 outside the
# line of the two screws, half width. PL Fig. 101, 1000639460.
const PAD := Vector3(557.8,-44.4,-101.3)
const PAD_ALONG := Vector3(0,.988,.157)
const PAD_R := 21.4
# Level web that leaves the pad, turns round the corner and ends at the end
# face. Front upper edge as (x, distance along the web) from its origin.
const WEB_AT := Vector3(0,-43.7,-96)
const WEB_ALONG := Vector3(0,-.2008,.9796)
const WEB := [Vector2(547,0),Vector2(566,-.2),Vector2(585,0),Vector2(590,.6),Vector2(594,1.84),Vector2(598,4.3),Vector2(601,7.8),
	Vector2(603,11.9),Vector2(604.4,18.3),Vector2(604.9,25),Vector2(605,29)]
const WEB_BAND := [Vector2(547,2.5),Vector2(566,2.3),Vector2(585,2.5),Vector2(589.4,3.1),Vector2(592.8,4.1),Vector2(596.2,6.3),
	Vector2(598.8,9.2),Vector2(600.7,12.9),Vector2(602,18.8),Vector2(602.4,25),Vector2(602.5,29)]
# The one that leaves the fill boss.
const LOWER_AT := Vector3(0,-98.3,-85.4)
const LOWER_ALONG := Vector3(0,.411,.912)
const LOWER := [Vector2(560,-.3),Vector2(577,0),Vector2(586,.2),Vector2(590,.9),Vector2(594,2.5),Vector2(598,4.8),Vector2(601,7.8),
	Vector2(602.9,12.5),Vector2(603.6,20),Vector2(603.6,27),Vector2(603.2,33.5)]
# The two ribs above, station by station: crest and width.
const RIB_LONG := [[Vector3(546,3.9,-77.0),6.2],[Vector3(560,3.4,-75.6),6.2],[Vector3(580,1.5,-72.8),6.2],[Vector3(604,-.4,-69.2),6.2]]
const RIB_SHORT := [[Vector3(546,60.4,-42.0),7.2],[Vector3(564,56.9,-39.5),6.0],[Vector3(580,53.6,-37.2),4.8],[Vector3(594,50.4,-35.0),3.6],[Vector3(600,48.4,-33.2),2.6]]
# The screw bosses run out to the wall in flat tails: boss, corners.
const TAILS := [[0,Vector2(9.5,-62.5),Vector2(31.5,-49.6)],[1,Vector2(57.4,-24.7),Vector2(66.6,-9.7),Vector2(78,-4.5)],
	[3,Vector2(57.5,84),Vector2(56.5,119.5)],[10,Vector2(-63.5,-94)],[11,Vector2(-29,-90.6)]]


static func _webs() -> Array:
	var parts:=[]
	for rib:Array in [RIB_LONG,RIB_SHORT]:
		var stations:=[]
		for s:Array in rib:
			var out:=Vector2(.30,-.95) if rib==RIB_LONG else Vector2(.49,-.87)
			stations.append([s[0],out,s[1],13.0])
		parts.append(F.piece(_ridge(stations),Vector3.ZERO,YZ))
	for tail:Array in TAILS:
		var ring:=K.circle(9.9,C.LUG_CENTRES[tail[0]],28)
		for v in tail.slice(1): ring.append(v)
		var seat:float=C.COVER_SEATS[tail[0]]
		parts.append(F.piece(K.extrude(C._fillet(Array(Geometry2D.convex_hull(ring).slice(1)),1.2),seat-FLANGE+1),AX*((seat+FLANGE)*.5-.7),YZ))
	# Blank pad.
	var edge:=PackedVector2Array([Vector2(C.JOINT+.05,PAD_R),Vector2(C.JOINT+.05,-PAD_R)])
	for i in 21: edge.append(Vector2(PAD.x,0)+Vector2.from_angle(-PI/2+PI*i/20)*PAD_R)
	parts.append(F.piece(_raised(edge,[[0,-1.0],[.3,-.4],[1.0,0],[13,1.2]],C.JOINT+.05),Vector3(0,PAD.y,PAD.z),
		Basis(AX,PAD_ALONG,AX.cross(PAD_ALONG))))
	# Upper web with its raised band, then the lower one.
	var frame:=Basis(AX,WEB_ALONG,AX.cross(WEB_ALONG))
	var sheet:=PackedVector2Array(WEB)
	sheet.append_array([Vector2(598,31),Vector2(590,22),Vector2(585,13),Vector2(547,9)])
	parts.append(F.piece(_raised(sheet,[[2.2,0],[4.1,0],[4.6,-.5]],0),WEB_AT,frame))
	var band:=Geometry2D.offset_polyline(PackedVector2Array(WEB_BAND),2.5,Geometry2D.JOIN_ROUND,Geometry2D.END_BUTT)[0]
	parts.append(F.piece(_raised(band,[[0,-.6],[.5,0],[2.9,0]],0),WEB_AT,frame))
	sheet=PackedVector2Array(LOWER)
	sheet.append_array([Vector2(597,33),Vector2(590,22),Vector2(584,12),Vector2(560,9)])
	parts.append(F.piece(_raised(sheet,[[0,-.5],[.5,0],[3.0,0],[3.5,-.5]],0),LOWER_AT,Basis(AX,LOWER_ALONG,AX.cross(LOWER_ALONG))))
	return parts


## Threaded boss for the back-up lamp switch. Inside, it is cored away
## beside the thread so the link can pass under it.
static func _switch_seat(housing:Array,cuts:Array) -> void:
	var boss:=F.turn([[9.1,0],[15.6,0],[16.4,-.8],[17.4,-16],[9.1,-16],[9.1,0]],Switch.SEAT,Switch.FRAME,56)
	housing.append(F.piece(C.trim(C._refine(K.merge([boss]),2.6),func(p:Vector3) -> float:
		return (p-Tower.SHORT).dot(Tower.OUTWARD)+.7)))
	cuts.append([Switch.SEAT,Switch.OUT,8.95,-30,26])
	cuts.append([Switch.SEAT,Switch.OUT,17.2,.02,14])


## Outline of one oil passage, moved in by `inset`.
static func passage(which:int,inset:=0.0) -> PackedVector2Array:
	var turn:float=TIPS[which].angle()-TIPS[0].angle()
	var axis:Vector3=[G.IN,G.OUT][which]
	var ring:=C._offset(C._flow(DROP,3),-inset)
	for i in ring.size(): ring[i]=ring[i].rotated(turn)+Vector2(axis.y,axis.z)
	return ring


## 5069183AA: flat head with a wide flange and a six-lobe recess.
static func _screw(v:Vector2) -> Array:
	var recess:=PackedVector2Array()
	for i in 36:
		var a:=i*TAU/36
		recess.append(Vector2.from_angle(a)*(2.72+.42*cos(a*6)))
	var at:=Vector3(PLATE_SEAT,v.x,v.y)
	var parts:=[F.turn([[0,-19],[3.1,-19],[3.9,-18],[3.9,0],[8.3,0],[8.3,1.0],[7.7,1.5],[6.5,1.6],[6.2,3.6],[5.5,5.0],[4.4,PLATE_HEAD],[3.0,PLATE_HEAD]],
		at,RotatingParts.y_to_x(),28)]
	parts.append(F.piece(BlockHead._drilled(K.circle(4.5,Vector2.ZERO,36),[recess],.5),at+AX*(PLATE_HEAD-.25),YZ))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows:=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for p in recess:
		rows[0].append(at+Vector3(PLATE_HEAD-.4,p.x,p.y))
		rows[1].append(at+Vector3(2.2,p.x,p.y))
		rows[2].append(at+Vector3(2.2,p.x*.02,p.y*.02))
	BlockHead._strip(st,rows[0],rows[1])
	BlockHead._strip(st,rows[1],rows[2])
	parts.append(F.piece(K._finish(st)))
	return parts


static func _plate(out:Dictionary) -> void:
	var holes:=[]
	var bolts:=[]
	for v:Vector2 in PLATE_HOLES:
		holes.append(K.circle(4.4,v,18))
		bolts.append_array(_screw(v))
	# Open the plate under each passage for the oil tube behind it.
	for i in 2: holes.append(passage(i,1.6))
	var edge:=C._fillet(PLATE,4)
	var parts:=[F.piece(BlockHead._drilled(C._dense(edge),holes,PLATE_T-.06),AX*(FACE+PLATE_T*.5),YZ)]
	for i in 2:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in 2:
			st.set_smooth_group(side+1)
			var last:=PackedVector3Array()
			for row:Array in RISE:
				var ring:=PackedVector3Array()
				var x:float=PLATE_SEAT-.05+row[1] if side==0 else maxf(PLATE_SEAT+row[1]-GAUGE,FACE+.1)
				for p in passage(i,row[0]+(0.0 if side==0 else GAUGE*(.75 if row[1]<9.0 else .3))): ring.append(Vector3(x,p.x,p.y))
				if not last.is_empty():
					if side==0: BlockHead._strip(st,last,ring)
					else: BlockHead._strip(st,ring,last)
				last=ring
		parts.append(F.piece(K._finish(st)))
		parts.append(F.piece(BlockHead._drilled(passage(i,RISE[-1][0]-.1),[],GAUGE),AX*(PLATE_SEAT+RISE[-1][1]-GAUGE*.5-.02),YZ))
		# Three staking marks round the end of the shaft, 1000639458.
		var axis:Vector3=[G.IN,G.OUT][i]
		var turn:float=TIPS[i].angle()-TIPS[0].angle()
		for t:float in [-1.02,-2.8,2.08]:
			var v:=Vector2(axis.y,axis.z)+Vector2.from_angle(t+turn)*12.6
			parts.append(C._ring(Vector3(PLATE_SEAT+RISE[-1][1]-.1,v.x,v.y),AX,1.7,.8,1.0,14))
	C._add(out,"EndPlate",parts,Color("#94968f"),C.PLATE,.64)
	C._add(out,"EndBolts",bolts,C.LAND,C.PLATE+AX*.104)
