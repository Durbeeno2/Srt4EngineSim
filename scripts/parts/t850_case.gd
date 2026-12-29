## T850 housings. Stations along the shafts are measured on the drawn-to-scale
## section PL 21-53 Fig. 1. Outlines, bolt holes and bosses come from owner
## photos 1000639458, 59, 60, 62, 63 and 64 and PL Figs. 49, 59 and 102. The
## cover joint, the mount wall, the shift deck and the front webs come from the
## four CAD drawings of the complete parts book. Their cameras are solved
## together, and the end-on photo 1000639462 agrees with their screw pattern
## within 1.6 mm. Bolt counts are from the manual and parts pages. Wall
## thickness, draft and the hidden lower side are estimates. See T850.md. All
## dimensions in mm.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Vss = preload("res://scripts/parts/t850_vss.gd")
const Service = preload("res://scripts/parts/t850_service.gd")
const Switch = preload("res://scripts/parts/t850_reverse_switch.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const Tower = preload("res://scripts/parts/t850_shift.gd")
const Bell = preload("res://scripts/parts/t850_bell.gd")
const Cover = preload("res://scripts/parts/t850_cover.gd")
const Final = preload("res://scripts/parts/t850_final.gd")
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const AX := Vector3.RIGHT
const AL := Color("#a6a59e")
const LAND := Color("#c1c1ba")
const STEEL := Color("#76787a")
const POLY := Color("#24262a")
# PL Fig. 1 puts the ring gear 133 from the intermediate shaft. The height
# is from the end-on view PL 21-94 Fig. 102 and the flange in 1000639463.
const DIFF := Vector3(0,-6.3,195.2)
# The drawing puts the bolt face 2 mm further forward than the rear of
# this block. The difference is within its scale error and sits in the bell.
const FACE_X := 215.0
const JOINT := 535.0
const END := Vector3(.318,0,0)
const PLATE := Vector3(.394,0,0)
const REAR := Vector3(0,0,.352)
# PL 21-67/68 and exploded view 1000639456. There is no joint
# between the clutch bell and gearbox. Keep both on the same datum.
const BELL := Vector3.ZERO
const CORE := Vector3.ZERO

# Bell face holes, (y, z), from the solved views 1000639463 and 64. Order:
# two upper case screws, small upper hole, rear stud, structural collar,
# bedplate, two collar holes, bedplate, three starter holes, front ear.
const EARS := [Vector2(198.5,0.7),Vector2(188.7,47.1),Vector2(-145.9,62.2),Vector2(58,159),
	Vector2(-86.8,142.5),Vector2(-61.2,152.1),Vector2(-152.7,-62.2),Vector2(-126,-105),
	Vector2(-61.8,-153.1),
	Vector2(Starter.MOUNTS[2].y,-Starter.MOUNTS[2].x),
	Vector2(Starter.MOUNTS[1].y,-Starter.MOUNTS[1].x),
	Vector2(Starter.MOUNTS[0].y,-Starter.MOUNTS[0].x),
	Vector2(170.2,-104.8)]


static func _add(out:Dictionary,key:String,parts:Array,col:Color,pull:Vector3,metal:=.65) -> void:
	out["T850"+key]=[K.merge(parts),col,metal,pull]


static func _ring(p:Vector3,d:Vector3,r:float,bore:float,len_mm:float,sides:=32) -> Array:
	return F.turn([[bore,0],[r,0],[r,len_mm],[bore,len_mm],[bore,0]],p,Basis(Quaternion(Vector3.UP,d)),sides)


static func _bolt(parts:Array,p:Vector3,d:Vector3,length:float,r:=4.0,thread:=0.0) -> void:
	var b := Basis(Quaternion(Vector3.UP,d))
	var shank := thread if thread>0 else r
	parts.append(F.turn([[0,-length],[shank*.8,-length],[shank,1-length],[shank,0],[r*2,0],
		[r*2,1.1],[r*1.85,1.65],[0,1.65]],p,b,14))
	parts.append(F.turn([[0,1.65],[r*1.72,1.65],[r*1.72,r*1.65],[r*1.53,r*1.88],[0,r*1.88]],p,b,6))


static func _rib(parts:Array,a:Vector3,b:Vector3,depth:float,w:=4.0) -> void:
	var d := a.direction_to(b)
	var normal := AX.cross(d)
	if normal.length_squared()<.001: normal=Vector3.UP
	normal=normal.normalized()
	var frame := Basis(normal,d.cross(normal),d)
	parts.append(F.plate(w,depth,minf(w*.38,1.6),a.distance_to(b),(a+b)*.5,frame))


## Swept cast rib with a broad root, draft and a radiused lip. Each station
## is (x, root y, root z, tip y, tip z). `along` is the direction of travel.
static func _web(parts:Array,stations:Array,thickness:=5.0,along:=Vector3.RIGHT) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for s in stations:
		var base:=Vector3(s[0],s[1],s[2])
		var apex:=Vector3(s[0],s[3],s[4])
		if s.size()>5: apex.x=s[5]
		var normal:=base.direction_to(apex)
		var side:=along.cross(normal).normalized()*(.5*thickness)
		var row:=PackedVector3Array([base-side*1.5,base+side*1.5,
			base.lerp(apex,.30)+side*1.08,apex+side-normal*1.2,
			apex+side*.65,apex-side*.65,apex-side-normal*1.2,
			base.lerp(apex,.30)-side*1.08])
		if not prev.is_empty():BlockHead._strip(st,prev,row)
		if prev.is_empty() or s==stations.back():
			var lip:=row.slice(4)
			lip.reverse()
			BlockHead._strip(st,row.slice(0,4),lip,false)
		prev=row
	parts.append(F.piece(K._finish(st)))


static func _fillet(poly:Array, radius:float) -> PackedVector2Array:
	var dst := PackedVector2Array()
	for i in poly.size():
		var p:Vector2=poly[i]
		var pre:Vector2=poly[i-1]
		var post:Vector2=poly[(i+1)%poly.size()]
		var a := p+p.direction_to(pre)*minf(radius,p.distance_to(pre)*.4)
		var b := p+p.direction_to(post)*minf(radius,p.distance_to(post)*.4)
		for j in 5:
			var t:=j*.25
			dst.append(a.lerp(p,t).lerp(p.lerp(b,t),t))
	return dst


static func _weld_outline(base:PackedVector2Array, piece:PackedVector2Array) -> PackedVector2Array:
	var result := Geometry2D.merge_polygons(base,piece)
	return result[0]


static func _dense(poly:PackedVector2Array,step:=3.5) -> PackedVector2Array:
	# Keep the triangulation at each concave pocket from cutting across
	# a thin flange. The longest chord is shorter than the local web.
	var result:=PackedVector2Array()
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var n:=ceili(a.distance_to(b)/step)
		for j in n: result.append(a.lerp(b,float(j)/n))
	return result


## Move every corner of a closed outline by `d` along its own normal and
## keep the numbering, so both skins of a wall stay in step.
static func _offset(poly:PackedVector2Array,d:float) -> PackedVector2Array:
	var turn:=0.0
	for i in poly.size(): turn+=poly[i-1].cross(poly[i])
	var s:=signf(turn)
	var result:=PackedVector2Array()
	for i in poly.size():
		var p:=poly[i]
		var a:=(p-poly[i-1]).normalized()
		var b:=(poly[(i+1)%poly.size()]-p).normalized()
		var n:=(a+b).orthogonal().normalized()*s
		var k:=maxf(.62,absf(n.dot(a.orthogonal())))
		result.append(p+n*d/k)
	return result


## Distance from a point to an outline, positive inside.
static func _within(poly:PackedVector2Array,p:Vector2) -> float:
	var best:=INF
	for i in poly.size():
		best=minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,poly[i-1],poly[i])))
	best=sqrt(best)
	return best if Geometry2D.is_point_in_polygon(p,poly) else -best


## Split long triangles so a later cut follows its line closely.
static func _refine(mesh:ArrayMesh,step:float) -> ArrayMesh:
	var src:=mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stack:=[]
	var order:PackedInt32Array=src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(verts.size()))
	for i in range(0,order.size(),3): stack.append([[verts[order[i]],norms[order[i]]],[verts[order[i+1]],norms[order[i+1]]],[verts[order[i+2]],norms[order[i+2]]]])
	while not stack.is_empty():
		var tri:Array=stack.pop_back()
		var worst:=0
		var far:=0.0
		for k in 3:
			var d:float=tri[k][0].distance_to(tri[(k+1)%3][0])
			if d>far:
				far=d
				worst=k
		if far<=step*K.MM:
			for v in tri:
				st.set_normal(v[1])
				st.add_vertex(v[0])
			continue
		var a:Array=tri[worst]
		var b:Array=tri[(worst+1)%3]
		var c:Array=tri[(worst+2)%3]
		var mid:=[a[0].lerp(b[0],.5),a[1].lerp(b[1],.5).normalized()]
		stack.append([a,mid,c])
		stack.append([mid,b,c])
	st.index()
	return st.commit()


## Drop the part of a mesh where `field` is negative. The casting walls run
## into each other here, so the cut edges lie inside the next wall.
static func trim(mesh:ArrayMesh,field:Callable) -> ArrayMesh:
	var src:=mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
	var indices:=PackedInt32Array()
	if src[Mesh.ARRAY_INDEX]!=null: indices=src[Mesh.ARRAY_INDEX]
	else:
		indices.resize(verts.size())
		for i in indices.size(): indices[i]=i
	var value:=PackedFloat32Array()
	for v in verts: value.append(field.call(v/K.MM))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(0,indices.size(),3):
		var points:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for k in 3:
			var a:=indices[j+k]
			var b:=indices[j+(k+1)%3]
			if value[a]>=0.0:
				points.append(verts[a])
				normals.append(norms[a])
			if (value[a]>=0.0)!=(value[b]>=0.0):
				var t:=value[a]/(value[a]-value[b])
				var mid:float=field.call(verts[a].lerp(verts[b],t)/K.MM)
				# One secant step settles the edge on curved walls.
				if absf(mid)>.05:
					if (mid>=0.0)==(value[a]>=0.0): t=lerpf(t,1.0,clampf(mid/(mid-value[b]),0,1))
					else: t*=clampf(value[a]/(value[a]-mid),0,1)
				points.append(verts[a].lerp(verts[b],t))
				normals.append(norms[a].lerp(norms[b],t).normalized())
		for k in range(2,points.size()):
			for i in [0,k-1,k]:
				st.set_normal(normals[i])
				st.add_vertex(points[i])
	st.index()
	return st.commit()


## Keep mobile startup costs proportional to the portion of the casting
## around each bore. Apply a cut only to pieces in its swept bounds.
static func _machine(parts:Array,cuts:Array) -> ArrayMesh:
	var bounds: Array[AABB]=[]
	for cut in cuts:
		var start:Vector3=(cut[0]+cut[1]*cut[3])*K.MM
		var finish:Vector3=(cut[0]+cut[1]*cut[4])*K.MM
		bounds.append(AABB(start,Vector3.ZERO).expand(finish).grow((cut[2]+.01)*K.MM))
	var result:=[]
	for piece in parts:
		var xf:Transform3D=piece[1] if piece.size()>1 else Transform3D.IDENTITY
		var box:AABB=xf*piece[0].get_aabb()
		var subset:=[]
		for i in bounds.size():
			if box.intersects(bounds[i]):subset.append(cuts[i])
		if subset.is_empty():
			result.append(piece)
		else:
			result.append(F.piece(F.port_shell(K.merge([piece]),subset)))
	return K.merge(result)


## Both skins of a lofted wall. `rows` holds one outline per station and the
## matching stations of every corner, `wall` the thickness at each. `relief`
## may move the inside where a part needs room.
static func _loft(rows:Array,wall:Array,shut:=[true,true],relief:=Callable()) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:=[]
	for i in rows.size():
		var poly:PackedVector2Array=rows[i][0]
		var pair:=[PackedVector3Array(),PackedVector3Array()]
		var inside:=_offset(poly,-wall[i])
		for j in poly.size():
			var x:float=rows[i][1] if rows[i][1] is float else rows[i][1][j]
			pair[0].append(Vector3(x,poly[j].x,poly[j].y))
			var skin:=inside[j] if relief.is_null() else relief.call(x,poly[j],inside[j]) as Vector2
			pair[1].append(Vector3(x,skin.x,skin.y))
		if i:
			st.set_smooth_group(1)
			BlockHead._strip(st,last[0],pair[0])
			st.set_smooth_group(2)
			BlockHead._strip(st,pair[1],last[1])
		if (i==0 and shut[0]) or (i==rows.size()-1 and shut[1]):
			st.set_smooth_group(-1)
			BlockHead._strip(st,pair[0],pair[1])
		last=pair
	return K._finish(st)


## Smooth curve through a closed list of corners. Straight machined edges
## keep their corners: list the first index of each in `flat`.
static func _flow(poly:Array,n:int,flat:=[]) -> PackedVector2Array:
	var result:=PackedVector2Array()
	var size:=poly.size()
	for i in size:
		var p:Vector2=poly[i]
		var q:Vector2=poly[(i+1)%size]
		var before:Vector2=p-(q-p) if (i-1+size)%size in flat else poly[i-1]
		var after:Vector2=q+(q-p) if (i+1)%size in flat else poly[(i+2)%size]
		for j in n:
			var t:=float(j)/n
			result.append(p.lerp(q,t) if i in flat else p.cubic_interpolate(q,before,after,t))
	return result


# Gear case. Both outlines carry the same corners in the same order: low
# roof in front of the shift opening, front barrel over the input shaft,
# sump and rear wall. BARREL holds from the bell floor to the mount wall.
const BARREL := [Vector2(71.2,17.9),Vector2(72.5,6),Vector2(74.4,-5.8),Vector2(73.3,-18.8),Vector2(62.2,-41.3),
	Vector2(45.6,-58.1),Vector2(27.7,-66.9),Vector2(8.3,-70.3),Vector2(-11.3,-67.8),Vector2(-36.7,-60.5),
	Vector2(-53.6,-51),Vector2(-71.8,-38.6),Vector2(-92.5,-20.4),Vector2(-108.5,0.3),Vector2(-119.4,21.4),
	Vector2(-126.2,40.8),Vector2(-130.1,62.6),Vector2(-130,83.7),Vector2(-123.8,103.3),Vector2(-110.4,121.6),
	Vector2(-92.6,136.2),Vector2(-63.5,147.9),Vector2(-28.7,151),Vector2(6.2,154.2),Vector2(35.9,158.9),
	Vector2(63.1,158.5),Vector2(68.1,154),Vector2(68.9,112.7),Vector2(70.1,63.4)]
# Outer wall at the joint: the opening of the case, 7.5 mm further out.
const RIM := [Vector2(92.4,31.9),Vector2(88.6,14.9),Vector2(83.9,-3.9),Vector2(72.4,-19.2),Vector2(66,-33.3),
	Vector2(52.7,-52.5),Vector2(32.9,-66),Vector2(13.8,-74.9),Vector2(-1.5,-80.8),Vector2(-17.4,-87.2),
	Vector2(-35.8,-94),Vector2(-53.6,-96.3),Vector2(-73.4,-93.7),Vector2(-96.1,-84.7),Vector2(-111.7,-66.4),
	Vector2(-119.6,-40.8),Vector2(-116.7,0.5),Vector2(-128.7,49.4),Vector2(-129.3,89.9),Vector2(-119.2,117.7),
	Vector2(-107.3,134.3),Vector2(-78.1,152.8),Vector2(-48.4,156.1),Vector2(-19.2,150.5),Vector2(11.9,140.2),
	Vector2(37.7,131.3),Vector2(59.5,119.1),Vector2(69.4,101.4),Vector2(85.6,68.9)]
const ROOF := [26,27,28]
const HUB := Vector2(-19.8,30.3)


# The front edge of the raised roof stands steep in front of the oil
# trough until it is behind the mount wall.
const LEDGE := Vector2(90.3,20)


static func outline(x:float,n:=3) -> PackedVector2Array:
	var step:=smoothstep(441.0,453.0,x)
	var late:=smoothstep(492.0,517.0,x)
	var t:=smoothstep(465.0,517.0,x)
	var poly:=[]
	for i in BARREL.size():
		# The roof steps up in front of the mount wall, the shoulder beside
		# the long rib only behind it.
		if i==0: poly.append(BARREL[0].lerp(LEDGE,step).lerp(RIM[0],late))
		else: poly.append(BARREL[i].lerp(RIM[i],step if i in ROOF else late if i<3 else t))
	return _flow(poly,n,[25,26,27,28,0])


# Twelve cover screws. Front dowel side first, then over the top and down the
# rear. Three drawings of the parts book solved together, within 1.6 mm of the
# photo that looks straight onto the joint.
const LUG_CENTRES := [Vector2(43.3,-68.3),Vector2(75.4,-16.3),Vector2(88.6,39.9),
	Vector2(66.4,104.7),Vector2(16.1,140.4),Vector2(-54.1,164.3),Vector2(-114.5,137.9),
	Vector2(-139.8,76.1),Vector2(-125.7,9.8),Vector2(-125,-61.9),
	Vector2(-76.3,-101.6),Vector2(-14,-91.7)]
# The first and the seventh hole are counterbored for a dowel sleeve.
const DOWEL_LUGS := [0,6]
# Sleeves around a screw in each of the three joints, two apiece. The drawing
# shows six, the list calls for four. Diameter from the drawn holes, length estimated.
const DOWEL_R := 7.2
const DOWEL_L := 13.0
const END_LUGS := [0,1,2,3,4,5,6,7,8,9,10,11]
# Height of the cover's screw bosses, from 1000639460 and the exploded view.
const COVER_SEATS := [556.8,556.8,556.8,556.8,556.8,556.8,556.8,556.8,556.8,556.8,556.8,556.8]
# Plain hole through the joint above the rear shift rail.
const JOINT_HOLE := Vector2(48.7,130)
# Edge of both joint faces between the bosses, (y, z), read off the case drawing
# after straightening it on the thirteen holes. About 1.5 mm.
const JOINT_EDGE := [Vector2(51.3,-60),Vector2(59.6,-49.6),Vector2(68,-38),Vector2(76,-27),Vector2(84.2,-21.5),Vector2(87.7,-10),
	Vector2(99.6,39),Vector2(94,84.8),Vector2(85.6,98.3),Vector2(77.3,110.8),Vector2(67.9,133.8),Vector2(66.9,143.1),
	Vector2(57.5,145.2),Vector2(42.9,149.4),Vector2(28.3,150.8),Vector2(13.8,150.4),Vector2(5.4,146.7),Vector2(-5,146.7),
	Vector2(-17.5,148.8),Vector2(-30,153.5),Vector2(-39.4,159.8),Vector2(-63.3,159.8),Vector2(-71.7,158.8),
	Vector2(-84.2,153.5),Vector2(-94.6,148.3),Vector2(-113.3,148.3),Vector2(-117.5,129.6),Vector2(-125.8,110.8),
	Vector2(-134.2,93.1),Vector2(-137.3,66),Vector2(-135.2,48.3),Vector2(-130,35.8),Vector2(-123.3,23.3),
	Vector2(-124.8,-2.7),Vector2(-121.7,-12.1),Vector2(-125.4,-30.8),Vector2(-124.2,-49.6),Vector2(-119.4,-73.1),
	Vector2(-104,-85.7),Vector2(-88.4,-98.4),Vector2(-64.2,-104.4),Vector2(-44.4,-101.3),
	Vector2(-24.6,-98.2)]
# From there to the first screw the case runs out into the web of its front
# ear, while the edge of the cover goes straight across, 1000639460.
const EAR_EDGE := [Vector2(-17.5,-101.7),Vector2(3.3,-103.8),Vector2(17.9,-104.2),Vector2(21.5,-102.7),Vector2(21.6,-79),
	Vector2(26,-74),Vector2(31,-72.5)]
const COVER_EDGE := [Vector2(-5,-93),Vector2(8.3,-87.7),Vector2(19.5,-82.9),Vector2(31.6,-77.6)]
const BOSS_R := 9.8


## The block with the pocket for the oil trough and room for the link that
## slides on the 3/4 shaft.
static func block_section(room:=LINK_ROOM) -> PackedVector2Array:
	var shape:=Tower._bored(_dense(_fillet(BLOCK,4)),Vector2(Tower.SHORT.y,Tower.SHORT.z),room)
	var left:=Geometry2D.clip_polygons(shape,_dense(trough_room(2.0)))
	return left[0]


const LINK_ROOM := 11.7


static func _end_lug(i:int) -> Vector3:
	var v:Vector2=LUG_CENTRES[i]
	return Vector3(JOINT,v.x,v.y)


static func cover_seat(i:int) -> Vector3:
	return Vector3(COVER_SEATS[i],LUG_CENTRES[i].x,LUG_CENTRES[i].y)


## Mating outline of the case and the end cover with every screw boss.
static func joint_outline(ear:=true) -> PackedVector2Array:
	var edge:=_fillet(JOINT_EDGE+(EAR_EDGE if ear else COVER_EDGE),3)
	for i in LUG_CENTRES.size():
		edge=_weld_outline(edge,K.circle(11.4 if i in DOWEL_LUGS else BOSS_R,LUG_CENTRES[i],28))
	edge=_weld_outline(edge,K.circle(11,JOINT_HOLE,28))
	# Beside the left inner joint the edge gives way to the strap round its boot,
	# which has to pass when the shaft is drawn out.
	var axle:=Vector2(-6.3,195.2)
	for i in edge.size():
		var d:=edge[i]-axle
		if d.length()<46.6*Fit.TRUE: edge[i]=axle+d.normalized()*46.6*Fit.TRUE
	return edge


# Flat-topped block across the joint between the two upper front screws. Its
# top climbs toward the rear, like the edge of the joint.
const BLOCK := [Vector2(66,-25.8),Vector2(79.5,-27.2),Vector2(85.4,-25),Vector2(88.5,-9.3),Vector2(91.9,6.8),Vector2(96.8,26.7),Vector2(99.3,38),Vector2(97.5,47.5),
	Vector2(86,51),Vector2(62.1,45.8),Vector2(58.9,15.3)]


# PL 21-79 Figs. 71 and 73, front case items 12/13. The two sockets lie
# across the input shaft. Radius and clocking from 1000639464.
## Screws of the input bearing retainer, from the case drawing of the parts book (scaled on
## twelve bolt holes) and PL 21-79 Fig. 73: 36 mm from the shaft, both within 1 mm.
static func retainer_tip(i:int) -> Vector3:
	return Vector3(330.7,32.6,-15.7) if i==0 else Vector3(330.7,-32.6,15.7)


# PL 21-68 Fig. 35 and 21-73 Fig. 50. A transverse screw through
# the main case retains the fixed shaft below the end housing joint.
# Axis derived from the idler. Hex and boss dimensions are fitted.
static func idler_tip() -> Vector3:
	return AX*G.IDLER_LOCK_X+G.IDLER+idler_axis()*89.16


static func idler_axis() -> Vector3:
	return Vector3.FORWARD.rotated(AX,G.LOCK_LEAN)


static func _idler_seat(out:Dictionary,body:Array) -> Array:
	var axis:=idler_axis()
	var seat:=idler_tip()-axis*9
	var screw:=Fastener.make(10,0,86.16,9,10)
	_add(out,"IdlerBolt",[Fastener.place(screw,seat,axis)],STEEL,axis*.122)
	var seat_x:=Vector3.RIGHT*G.IDLER_LOCK_X+G.IDLER
	body.append(_ring(seat-axis*.02,-axis,11,5.35,70.14,24))
	# The fifth-speed wheel sweeps close to this axis.
	body.append(F.piece(trim(K.merge([_ring(seat_x-AX*9,AX,13.6,11.25,20.2,72)]),
		func(p:Vector3) -> float: return Vector2(p.y,p.z).length()-52.6)))
	return [[seat_x,AX,11.2,-12,12],[seat,axis,5.28,-78,.2]]


# PL 21-68 Fig. 34, 21-70 Fig. 42 and 21-75/76 Figs. 57–59.
# The two shift rail bushes are pressed into the opposite castings.
static func _rail_seat(out:Dictionary,wall:Array,front:bool) -> Array:
	var cuts:=[]
	var sleeves:=[]
	for rail:Vector3 in [Tower.RAIL,Tower.SHORT]:
		var x:=Tower.BUSH_FRONT if front else Tower.BUSH_END
		var dir:=-AX if front else AX
		var p:=rail+x*AX
		var fit:=Basis(Quaternion(Vector3.UP,dir))
		# The 3/4 shaft moves 8 mm each way for fifth and reverse.
		var deep:=20.0 if front else 25.0 if rail==Tower.SHORT else 18.0
		wall.append(F.turn([[9.25,0],[12.6,0],[13.4,deep*.6],[10.6,deep+2.6],[0,deep+2.6],[0,deep],[9.25,deep],[9.25,0]],p,fit,32))
		sleeves.append(F.turn([[7.4,-.72],[9.55,-.72],[9.7,-.26],[9.7,-.04],[9.05,-.04],
			[9.05,14.5],[8.75,15],[7.4,15],[7.14,14.57],[7.14,-.25],[7.4,-.72]],p,fit,36))
		cuts.append([p,dir,9.19,0,deep-.2])
		# Spot face around the lip of the bush.
		cuts.append([p,dir,10.4,-8.0,.02])
	if front:
		# Open pocket for the neck of the oil trough beside the lower boss.
		var foot:=TROUGH_UP*66.8+TROUGH_SIDE*TROUGH_AT
		var arc:=PackedVector2Array()
		for i in 19: arc.append(Vector2.from_angle(PI*.5+PI*i/18.0)*8.6)
		for i in 19: arc.append(Vector2.from_angle(PI*1.5-PI*i/18.0)*6.1)
		wall.append(F.piece(K.extrude(arc,24),AX*360+foot,Basis(TROUGH_UP,TROUGH_SIDE,AX)))
	_add(out,"RailBushFront" if front else "RailBushEnd",sleeves,STEEL,CORE if front else END,.73)
	return cuts


## EDV/DDR rear cover, 5069185AA. Owner photo 1000639460 with its camera
## solved gives its lean and the step; PL 21-76 Fig. 59 shows it well to
## the front of the 3/4 shaft with the neck in a pocket on the front wall.
## It hugs the 3/4 sleeve, then steps toward fifth gear. Its foot stands in
## the end cover under the raised block. Width and wall are estimates.
const TROUGH_UP := Vector3(0,0.8268,0.5625)
const TROUGH_SIDE := Vector3(0,-0.5625,0.8268)
const TROUGH_AT := -12.2
const TROUGH_END := 549.0


static func _trough(out:Dictionary) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	# Station, floor, height of the walls and half width.
	var rows:=[[367.5,61.6,11.2,5.4],[387,61.6,11.2,5.4],[392,61.2,20,6.4],[497,61.2,20,6.4],
		[504.5,57.2,20,6.4],[512,53.2,20,6.4],[TROUGH_END,53.2,20,6.4]]
	for s in rows:
		var w:float=s[3]
		var h:float=s[2]
		var shape:=PackedVector2Array([Vector2(-w,h)])
		for i in 13: shape.append(Vector2(-w*cos(PI*i/12.0),w-w*sin(PI*i/12.0)))
		shape.append(Vector2(w,h))
		var inner:=shape.duplicate()
		inner.reverse()
		for i in inner.size():
			var v:=inner[i]
			inner[i]=Vector2(v.x*(w-1.5)/w,h if i in [0,inner.size()-1] else maxf(1.5+(v.y-w)*(w-1.5)/w+w-1.5,1.5))
		shape.append_array(inner)
		var row:=PackedVector3Array()
		for v in shape: row.append(AX*s[0]+TROUGH_UP*(s[1]+v.y)+TROUGH_SIDE*(v.x+TROUGH_AT))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		if s==rows[0] or s==rows[-1]:
			var half:=row.size()/2
			var other:=row.slice(half)
			other.reverse()
			BlockHead._strip(st,row.slice(0,half),other,false)
		prev=row
	_add(out,"OilTrough",[F.piece(K._finish(st))],Color("#2c2d30"),END,.08)


## Room for the trough in a wall, (y, z), with a margin around it.
static func trough_room(margin:float,low:=50.8,high:=75.0) -> PackedVector2Array:
	var poly:=PackedVector2Array()
	for v in [[low,-6.4],[high,-6.4],[high,6.4],[low,6.4]]:
		var p:Vector3=TROUGH_UP*(v[0]+margin*signf(v[0]-62.0))+TROUGH_SIDE*(v[1]+margin*signf(v[1])+TROUGH_AT)
		poly.append(Vector2(p.y,p.z))
	return _fillet(Array(poly),4)


# Four holes for the transmission mount, PL 21-80 Fig. 76, in the
# upright wall just ahead of the joint. The third stays empty. Place and
# outline from the parts-book drawings, seen there from both sides.
const MOUNT_WALL := [488.7,512.9]
const MOUNT_HOLES := [Vector2(100.7,-22.6),Vector2(110.8,27.2),Vector2(122.3,83.4),Vector2(91.7,128.2)]


const MOUNT_POCKETS := [
	[Vector2(92.5,-9.8),Vector2(107.6,-9),Vector2(110.5,-7.4),Vector2(113.8,10.6),Vector2(111.7,12.9),Vector2(97.1,19),Vector2(60,19),Vector2(60,-9.8)],
	[Vector2(100.5,36.9),Vector2(116.4,39.1),Vector2(120.2,41.4),Vector2(124.8,65.3),Vector2(123.6,68.4),Vector2(118.5,71.4),Vector2(112.4,75.7),Vector2(95,76.5),Vector2(60,76.5),Vector2(60,36.9)],
	[Vector2(108.1,84.3),Vector2(110.2,86.4),Vector2(116.7,94.2),Vector2(117.8,97.2),Vector2(116.3,101.8),Vector2(106.5,115.8),Vector2(100,119.2),Vector2(45,116.5),Vector2(45,84.3)],
	[Vector2(65.2,-59.7),Vector2(76.4,-51.5),Vector2(83.7,-47.5),Vector2(87.5,-42.6),Vector2(87,-38.4),Vector2(82.4,-33.9),Vector2(77.5,-31.1),Vector2(73.1,-28),Vector2(30,-28),Vector2(30,-59.7)],
	[Vector2(60.5,-63.4),Vector2(61,-67.5),Vector2(54,-74),Vector2(46,-77.5),Vector2(10,-77.5),Vector2(10,-63.4)]]
# Top of the flat pad between the cover screws two and three, a millimetre below the foot of
# the left mount.
const PAD_TOP := [Vector2(79,-27.8),Vector2(84.4,-27),Vector2(86.2,-25),Vector2(89.1,-9.3),Vector2(92.5,6.8),Vector2(97.4,26.7),Vector2(100,39.2),Vector2(99.6,40)]


## Highest point of an outline at Z.
static func _top(poly:PackedVector2Array,z:float) -> float:
	var best:=-INF
	for i in poly.size():
		var a:=poly[i-1]
		var b:=poly[i]
		if (a.y-z)*(b.y-z)<=0.0 and absf(a.y-b.y)>1e-6: best=maxf(best,lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
	return best


## The roof runs level from the pockets of the mount wall to the joint, as in 1000639458.
static func _roof_pad(body:Array) -> void:
	var edge:=joint_outline()
	var roof:=outline(517.0)
	var top:=[]
	for i in 13: top.append(Vector2(0,lerpf(-74,-28.4,i/12.0)))
	top.append_array(PAD_TOP)
	for i in 16: top.append(Vector2(0,lerpf(40.8,84,i/15.0)))
	for i in 12: top.append(Vector2(0,lerpf(86,118,i/11.0)))
	var rows:=[PackedVector3Array(),PackedVector3Array()]
	for k in 2:
		var x:=MOUNT_WALL[0]+10.7 if k==0 else JOINT-.1
		for v:Vector2 in top:
			var y:=v.x-.65*k if v.x>0.0 else _top(edge,v.y)+(.5 if k==0 and v.y>40.0 and v.y<85.0 else .1)
			rows[k].append(Vector3(x,y,v.y))
		for i in range(top.size()-1,-1,-1): rows[k].append(Vector3(x,_top(roof,top[i].y)-4.0,top[i].y))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	BlockHead._strip(st,rows[0],rows[1])
	body.append(F.piece(K._finish(st)))


static func _mount_wall(body:Array,cuts:Array) -> void:
	var crown:=[Vector2(20,-101),Vector2(46.2,-98.5),Vector2(112.5,-36.5),Vector2(115.4,-29),
		Vector2(136.4,76),Vector2(137.3,84),Vector2(132.7,91.5),Vector2(102,134.5),Vector2(97,138.3),Vector2(70,139.5),Vector2(52,138)]
	var sole:=[Vector2(50,131),Vector2(62,115.4),Vector2(72,96),Vector2(82.5,62.8),Vector2(85,24.9),
		Vector2(80,6.6),Vector2(72,-11.8),Vector2(63,-26.2),Vector2(52,-42.9),Vector2(40.3,-55.6),Vector2(26,-64.2),Vector2(14,-72.8)]
	var rim:=_dense(_fillet(crown+sole,5))
	var holes:=[]
	for p in MOUNT_HOLES: holes.append(K.circle(5.4,p,24))
	var x0:float=MOUNT_WALL[0]
	var x1:float=MOUNT_WALL[1]
	body.append(F.piece(BlockHead._drilled(rim,holes,11),AX*(x0+5.5),YZ))
	# Pockets cored from the cover side. They open onto the roof below, so the front of the
	# wall stands on a leg under each hole. Traced in 1000639458, solved on 28 points.
	var front:=[rim]
	for poly:Array in MOUNT_POCKETS:
		var cut:=_dense(_fillet(poly,2.5))
		var left:=[]
		for q:PackedVector2Array in front: left.append_array(Geometry2D.clip_polygons(q,cut))
		front=left
	for q:PackedVector2Array in front:
		var own:=[]
		for h:PackedVector2Array in holes:
			if Geometry2D.is_point_in_polygon(h[0],q): own.append(h)
		body.append(F.piece(BlockHead._drilled(q,own,x1-x0-11),AX*((x0+11+x1)*.5),YZ))
	_roof_pad(body)
	# The front of the wall leans back into the roof, 1000639459.
	for p:Vector2 in MOUNT_HOLES.slice(0,3):
		body.append(F.turn([[5.4,x0+1],[9.5,x0+1],[8.5,x0-1.4],[0,x0-1.6],[0,x0-1],[5.4,x0-1],[5.4,x0+1]],
			Vector3(0,p.x,p.y),RotatingParts.y_to_x(),28))


## Drilled plate on a regular grid, for webs that are cut to a curved wall.
static func _slab(edge:PackedVector2Array,holes:Array,thick:float,at:Vector3,turn:Basis,step:=7.0) -> Array:
	var points:=edge.duplicate()
	for h in holes: points.append_array(h)
	var box:=Rect2(edge[0],Vector2.ZERO)
	for v in edge: box=box.expand(v)
	var y:=box.position.y+step*.5
	while y<box.end.y:
		var x:=box.position.x+step*.5
		while x<box.end.x:
			var v:=Vector2(x,y)
			var free:=_within(edge,v)>step*.45
			for h in holes:
				if _within(h,v)>-step*.45: free=false
			if free: points.append(v)
			x+=step
		y+=step
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for ring in [edge]+holes:
		var front:=PackedVector3Array()
		var rear:=PackedVector3Array()
		for v in ring:
			front.append(Vector3(v.x,v.y,thick*.5))
			rear.append(Vector3(v.x,v.y,-thick*.5))
		BlockHead._strip(st,front,rear)
	var tris:=Geometry2D.triangulate_delaunay(points)
	for i in range(0,tris.size(),3):
		var mid:=(points[tris[i]]+points[tris[i+1]]+points[tris[i+2]])/3.0
		var keep:=Geometry2D.is_point_in_polygon(mid,edge)
		for h in holes:
			if Geometry2D.is_point_in_polygon(mid,h): keep=false
		if not keep: continue
		for j in 6:
			var v:=points[tris[i+(j if j<3 else 5-j)]]
			st.add_vertex(Vector3(v.x,v.y,thick*(.5 if j<3 else -.5))*K.MM)
	return F.piece(K._finish(st),at,turn)


## Horizontal web along the bottom of the front barrel with the two
## vertical holes. The front half grows out of the bell, the rear one runs into
## the cover joint.
const EAR_HOLES := [Vector2(287.1,-182.9),Vector2(496.2,-114.1)] # 1000639459, height from 1000639458


static func _ear(front:bool) -> Array:
	var edge:=[Vector2(236.8,-201.5),Vector2(247,-202.5),Vector2(306.5,-199.4),Vector2(308,-189),
		Vector2(307,-173),Vector2(307.8,-148.4),Vector2(315,-137),Vector2(322.4,-125.3),Vector2(343.9,-91.8),Vector2(344.5,-60.1),Vector2(238.6,-59.6)] if front else \
		[Vector2(343.7,-91.8),Vector2(379.8,-76.5),Vector2(419.5,-78),Vector2(439,-91),Vector2(453.8,-104.5),
		Vector2(466.5,-117),Vector2(481,-130.8),Vector2(497,-131.3),Vector2(512.3,-129.6),Vector2(512.4,-104.5),Vector2(533,-103),Vector2(533,-72),Vector2(489.6,-64.7),Vector2(344.3,-64)]
	var hole:=[K.circle(6.4,EAR_HOLES[0] if front else EAR_HOLES[1],24)]
	return _slab(_dense(_fillet(edge,7)),hole,12,Vector3.UP*8.8,Basis(AX,.059)*XZ)


## Outside of the roof around the shift opening. Low beside the long rib,
## it steps up over the 3/4 fork and the oil trough next to the mount wall
## and falls away again toward the rear.
static func roof(x:float,z:float) -> float:
	var high:=lerpf(71.0,90.5,smoothstep(3,19,z))
	if z>65: high=maxf(71.0,lerpf(90.5,75.5,(z-65)/57.0))
	return lerpf(71.0,high,smoothstep(447,457,x))


## Front line of the wall in front of the oil trough at a given height. The
## opening has to lean forward there, 1000639459 and PL 21-76 Fig. 59.
static func _lean(y:float) -> float:
	return 17.76+(y-61.15)*0.6803


# Station where the roof has reached its full height.
const RAMP := 457.2


static func _flare(p:Vector2) -> float:
	return smoothstep(352,366,p.x)*(1.0-smoothstep(466,478,p.x))*(1.0-smoothstep(41,53,p.y))


## Top of the ring gear chamber under a point of the shift cover.
static func _crest(x:float,z:float) -> float:
	var span:=pow(Final.reach(x),2)-pow(z-DIFF.z,2)
	return DIFF.y+sqrt(span) if span>0.0 else -99.0


## Rise of the shift opening from the roof to the cover seat. The front
## corner stands on the shoulder of the bell, so follow that surface.
static func _tower_wall(body:Array) -> void:
	var rim:=_dense(_fillet(Tower.OUTLINE,3),4.0)
	var inner:=_offset(rim,-6)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top:float=Tower.C.y
	var rows:=[[],[]]
	for side in 2:
		for k in 5: rows[side].append(PackedVector3Array())
	for i in rim.size():
		var p:=rim[i]
		var q:=inner[i]
		var foot:=maxf(Bell.shoulder(p.x,p.y) if p.x<336 else roof(p.x,p.y),_crest(p.x,p.y))-3.0
		foot=minf(foot,top-2)
		var knee:=clampf(86.0,foot,top-1)
		var flare:=_flare(p)
		for k in 5:
			var t:float=[0.0,0.0,.33,.67,1.0][k]
			var y:=top if k==0 else lerpf(knee,foot,t)
			# Beside the step in the roof the foot keeps its line.
			var room:=lerpf(q.y,minf(q.y,_lean(y if p.x>RAMP else lerpf(knee,64.0,t))),flare)
			var front:=lerpf(p.y,minf(p.y,room-4.4),flare)
			rows[0][k].append(Vector3(p.x,y,front))
			rows[1][k].append(Vector3(q.x,y,room))
	for side in 2:
		st.set_smooth_group(side+1)
		for k in 4:
			if side==0: BlockHead._strip(st,rows[0][k],rows[0][k+1])
			else: BlockHead._strip(st,rows[1][k+1],rows[1][k])
	st.set_smooth_group(-1)
	BlockHead._strip(st,rows[1][0],rows[0][0])
	# The foot ends inside the wall of the ring gear chamber.
	body.append(F.piece(trim(K._finish(st),func(p:Vector3) -> float:
		return Vector2(p.y-DIFF.y,p.z-DIFF.z).length()-Final.reach(p.x)+2.5)))


## Roof plate with the opening. A regular grid follows the step in height.
static func _deck(chamber:Callable) -> Array:
	var hole:=PackedVector2Array()
	var rim:=_dense(_fillet(Tower.OUTLINE,3),4.0)
	var inner:=_offset(rim,-6)
	for i in rim.size():
		var q:=inner[i]
		hole.append(Vector2(q.x,lerpf(q.y,minf(q.y,_lean(roof(q.x,q.y)-3.0 if rim[i].x>RAMP else 64.0)),_flare(rim[i]))))
	var plate:=_slab(_dense(PackedVector2Array([Vector2(312,11),Vector2(494,11),Vector2(494,158),Vector2(312,158)]),6.0),[hole],6.0,Vector3.UP*-3.0,XZ,5.0)
	var mesh:=K.merge([plate])
	var src:=mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in src[Mesh.ARRAY_INDEX]:
		var v:=verts[i]/K.MM
		st.add_vertex((v+Vector3.UP*roof(v.x,v.z))*K.MM)
	return F.piece(trim(K._finish(st),func(p:Vector3) -> float:
		return minf(chamber.call(p),p.y+4.0-Bell.shoulder(p.x,p.z) if p.x<340 else 9.0)))


## Ribs of the lower case. PL 21-64 Fig. 18 and refs/30-charge-pipes/00 are solved
## together and place all crossings within 2 mm. 1000639459 shows the upper ends of the
## two that run round the barrel. Rib heights and roots are read off the figure's edges.
const RINGS := [421.0,450.4]
# Station and Z of either end of the three long ribs.
const KEELS := [[326.0,3.9,506.0,9.9],[304.0,26.9,506.0,45.5],[291.5,69.4,506.0,79.6]]
const KEEL_BOSS := 374.3


## Skin under the case or the bell at a station, as (Y, Z).
static func under(x:float,z:float) -> Vector2:
	var poly:=outline(x) if x>=334 else PackedVector2Array()
	var low:=-178.0
	var high:=-60.0
	for i in 16:
		var y:=(low+high)*.5
		var p:=Vector2(y,z)
		var inside:=Geometry2D.is_point_in_polygon(p,poly) if x>=334 else p.length()<Bell.skin(p.angle(),x)
		if inside: high=y
		else: low=y
	return Vector2(high,z)


static func _underside(body:Array) -> void:
	for x:float in RINGS:
		# Down the front of the barrel, then rearward under it.
		var front:=[]
		var rear:=[]
		for p in outline(x):
			if not ((p.y<-22 and p.x>-62) or (p.x<=-50 and p.y<134)): continue
			var high:=lerpf(5.2,8.0,smoothstep(40,95,p.y))*(1.0-.75*smoothstep(112,134,p.y))
			var out:=(p-HUB).normalized()*high
			var row:=[x,p.x,p.y,p.x+out.x,p.y+out.y]
			if p.y<-12 or rear.is_empty(): front.append(row)
			if p.y>=-22: rear.append(row)
		while front.size()>1 and front[-1][2]>rear[0][2]: front.pop_back()
		front.append(rear[0])
		_web(body,front,5.0,Vector3(0,-1,-.6))
		_web(body,rear,5.0,Vector3(0,-.4,1))
	for keel:Array in KEELS:
		var line:=[]
		for i in 15:
			var t:=i/14.0
			var x:=lerpf(keel[0],keel[2],t)
			var p:=under(x,lerpf(keel[1],keel[3],t))
			var out:=(p-HUB).normalized()*(5.4 if i>0 else 1.5)
			line.append([x,p.x,p.y,p.x+out.x,p.y+out.y])
		_web(body,line,5.0)
	# Round boss on the middle one.
	var mid:Array=KEELS[1]
	var at:=under(KEEL_BOSS,lerpf(mid[1],mid[3],(KEEL_BOSS-mid[0])/(mid[2]-mid[0])))
	var axis:=(at-HUB).normalized()
	body.append(F.turn([[0,-5],[13.2,-5],[12.4,0],[9.4,6.2],[8.4,6.8],[0,6.8]],Vector3(KEEL_BOSS,at.x,at.y),
		Basis(Quaternion(Vector3.UP,Vector3(0,axis.x,axis.y))),28))


static func _case(out:Dictionary) -> void:
	var body:=[]
	var cuts:=[]
	# Outer wall from the bell shoulder to the end cover joint.
	var rows:=[]
	var wall:=[]
	var stations:=PackedFloat32Array()
	for p in outline(334): stations.append(Bell.crown(p.angle())-1.5)
	for x:float in [0.0,.25,.5,.75,350.0,392.0,436.0,441.0,444.0,447.0,450.0,453.0,460.0,468.0,474.0,482.0,490.0,498.0,506.0,517.0,JOINT]:
		if x<1.0:
			var line:=stations.duplicate()
			for i in line.size(): line[i]=lerpf(line[i],350.0,x)
			rows.append([outline(x),line])
		else: rows.append([outline(x),x])
		wall.append(6.5 if x<470 else 7.5)
	var chamber:=func(p:Vector3) -> float:
		# Leave the final drive clear.
		return Vector2(p.y-DIFF.y,p.z-DIFF.z).length()-Final.reach(p.x)+1.5
	# The 3/4 fork sweeps close under the roof.
	var relief:=func(x:float,skin:Vector2,inside:Vector2) -> Vector2:
		if x<459 or x>500 or skin.x<20 or inside.length()>63.4: return inside
		return inside.normalized()*minf(63.4,skin.length()-3.6)
	body.append(F.piece(trim(_loft(rows,wall,[true,false],relief),func(p:Vector3) -> float:
		# The flat roof is a plate of its own around the shift opening.
		return minf(chamber.call(p),59.0-p.y if p.x<490.5 and p.z>14 and p.z<153 else 9.0))))
	body.append(_deck(chamber))
	# Long rib from the bell to the mount wall.
	var crest:=[]
	for x in [329.0,350.0,400.0,450.0,MOUNT_WALL[0]]: crest.append([x,66.5,-10.8,84.8,-11.8])
	_web(body,crest,5.2)
	# Two short ribs between the tower and the long one, 1000639459.
	for x in [424.0,454.0]:
		body.append(F.piece(K.extrude(PackedVector2Array([Vector2(-10.5,66),Vector2(-10.5,78.3),Vector2(20.6,78.3),Vector2(14,66)]),5),AX*x,Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)))
	_tower_wall(body)
	for v:Vector2 in Tower.BOLTS:
		var post:Vector3=Tower.C+Vector3(v.x,0,v.y)
		cuts.append([post,Vector3.UP,4.25,-32,8])
		var wide:=2.6 if Tower.BOLTS.find(v) in Tower.DOWELS else 0.0
		if wide>0.0: cuts.append([post,Vector3.UP,DOWEL_R+.05,-DOWEL_L*.5-.5,1])
		var foot:=maxf(Bell.shoulder(post.x,post.z)-4.0 if post.x<332 else roof(post.x,post.z)-3.0,_crest(post.x,post.z)-1.0)
		var drop:=clampf(Tower.C.y-foot,20,42)
		var shape:=[[4.38,0]]
		for k in 9: shape.append([lerpf(8.8,10.2,k/8.0)+wide,-drop*k/8.0])
		for k in 9: shape.append([4.38,-drop*(1.0-k/8.0)])
		var piece:=F.turn(shape,post,Basis.IDENTITY,24)
		if v.y<-60:
			# The front boss is cut away for the oil trough.
			var room:=trough_room(1.2,61.6,81.2)
			piece=F.piece(trim(_refine(K.merge([piece]),3.0),func(p:Vector3) -> float: return -_within(room,Vector2(p.y,p.z))))
		# Keep the foot of the post out of the ring gear chamber.
		piece=F.piece(trim(_refine(K.merge([piece]),4.0),func(p:Vector3) -> float:
			return Vector2(p.y-DIFF.y,p.z-DIFF.z).length()-Final.reach(p.x)+2.5))
		if post.x<356:
			piece=F.piece(trim(K.merge([piece]),func(p:Vector3) -> float:
				return Vector2(p.y,p.z).length()-Bell.skin(Vector2(p.y,p.z).angle(),p.x)+3.5))
		body.append(piece)
	_mount_wall(body,cuts)
	body.append(_ear(false))
	# Bearing plate between the clutch housing and the gears. PL Fig. 1.
	var plate:=_offset(outline(347),-3.0)
	var bores:=[K.circle(27.5,Vector2.ZERO,64),K.circle(43.5,Vector2(G.OUT.y,G.OUT.z),72)]
	body.append(F.piece(trim(K.merge([F.piece(BlockHead._drilled(_dense(plate),bores,7),AX*347.5,YZ)]),chamber)))
	body.append(F.turn([[23.65,342.6],[30,342.6],[30,356],[28.5,359.8],[23.65,359.8],[23.65,342.6]],
		Vector3.ZERO,RotatingParts.y_to_x(),64))
	body.append(F.piece(trim(K.merge([F.turn([[42.75,343.9],[48,343.9],[48,360],[46.5,363],[42.75,363],[42.75,343.9]],
		G.OUT,RotatingParts.y_to_x(),64)]),chamber)))
	_underside(body)
	cuts.append_array(_rail_seat(out,body,true))
	# Web between the two bush bosses, background of 1000639460.
	var span:=Tower.SHORT-Tower.RAIL
	body.append(F.plate(9,14,2,span.length()-18,(Tower.SHORT+Tower.RAIL)*.5+AX*357,Basis(span.normalized().cross(AX),AX,span.normalized())))
	cuts.append_array(_idler_seat(out,body))
	# With the end housing removed the machined joint and threaded
	# sockets stay on the transaxle (owner photo 1000639462).
	var sockets:=[]
	for i in END_LUGS: sockets.append([_end_lug(i),AX,4.37,-28,1])
	var lugs:=[]
	for i in END_LUGS:
		var p:=_end_lug(i)-AX*11.9
		# Rounded rear ends, PL 21-97 Fig. 101 and the assembled drawing.
		var back:=9.2 if i==0 else 12.6
		lugs.append(F.turn([[4.4,0],[10.6,0],[10.3,2.6-back],[9.4,1.2-back],[7.6,.2-back],[5.6,-back],[4.4,-back],[4.4,0]],p,RotatingParts.y_to_x(),24))
		var inward:=p.direction_to(Vector3(p.x,HUB.x,HUB.y))
		# The bosses on the roof side stand inside the wall.
		if _within(outline(JOINT),LUG_CENTRES[i])<0: _rib(lugs,p+inward*8-AX*2,p+inward*20-AX*24,9,8)
	body.append_array(lugs)
	# In fourth gear the eye of the 3/4 fork reaches under it.
	body.append(F.piece(K.extrude(block_section(13.6),18),AX*(MOUNT_WALL[1]+8.8),YZ))
	for i in DOWEL_LUGS: sockets.append([_end_lug(i),AX,DOWEL_R+.05,-DOWEL_L*.5-.5,1])
	# Flange of the case. Only its face is machined.
	var idler:=idler_tip()-idler_axis()*9
	var drills:=sockets+[[idler,idler_axis(),5.28,-40,.2],[idler,idler_axis(),11.2,-2,14]]
	var mouths:=[_dense(_offset(outline(JOINT),-8.0)),K.circle(6.9,JOINT_HOLE,28)]
	_add(out,"SplitFace",[F.piece(F.port_shell(K.merge([F.piece(BlockHead._drilled(_dense(joint_outline()),mouths,.8),AX*(JOINT-.4),YZ)]),drills))],LAND,CORE)
	body.append(F.piece(F.port_shell(K.merge([F.piece(BlockHead._drilled(_dense(joint_outline()),mouths,11.2),AX*(JOINT-6.4),YZ)]),drills)))
	_trough(out)
	var sleeves:=[]
	for i in DOWEL_LUGS: sleeves.append(_ring(_end_lug(i)-AX*DOWEL_L*.5,AX,DOWEL_R,5.3,DOWEL_L,28))
	_add(out,"CoverDowels",sleeves,STEEL,END*.5,.72)
	for i in 2: cuts.append([retainer_tip(i),AX,3.2,4,17])
	# Room for the boot of the inner joint, R 47.5 on the engine.
	var boot:=func(p:Vector3) -> float:
		return 1.0 if p.x<440 else Vector2(p.y+6.3,p.z-195.2).length()-46.7
	_add(out,"Case",[F.piece(trim(_machine(body,cuts+sockets),boot))],AL,CORE)


static func _fittings(out:Dictionary) -> void:
	out.merge(Vss.build())
	out.merge(Switch.build())
	out["T850FillPlug"]=[Service.fill_plug(),POLY,.045,Service.OUT*.088]
	out["T850DrainPlug"]=[Service.drain_plug(),Color("#a2a7aa"),.78,Vector3.DOWN*.091]
	out["T850DrainSealant"]=[Service.thread_band(),Color("#ac4d35"),.14,Vector3.DOWN*.091]


static func build() -> Dictionary:
	var out := {}
	Bell.build(out)
	_case(out)
	Cover.build(out)
	Final.build(out)
	_fittings(out)
	return out
