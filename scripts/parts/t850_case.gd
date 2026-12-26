## 2004 VIN S T850 cross section and PL 21-68, 72 (Figs 29-32, 45-47).
## MP case components 1893/5541, 1894/5542, 1896/5545 and used housings
## 297897734853 / 1791934794. Bolt counts for both end closures are from
## the manual. EDV/DDR fastener references in T850.md. Other details are fits
## to this engine's shaft and flywheel datums. All dimensions in mm.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Vss = preload("res://scripts/parts/t850_vss.gd")
const Service = preload("res://scripts/parts/t850_service.gd")
const Switch = preload("res://scripts/parts/t850_reverse_switch.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const AL := Color("#a6a59e")
const LAND := Color("#c1c1ba")
const STEEL := Color("#76787a")
const POLY := Color("#24262a")
const DIFF := Vector3(0,-42,205)
const END := Vector3(.263,0,0)
const PLATE := Vector3(.338,0,0)
const REAR := Vector3(0,0,.352)
# PL 21-67/68 and exploded view 1000639456. There is no joint
# between the clutch bell and gearbox. Keep both on the same datum.
const BELL := Vector3.ZERO
const CORE := Vector3.ZERO
const AX := Vector3.RIGHT

static func _add(out:Dictionary,key:String,parts:Array,col:Color,pull:Vector3,metal:=.65) -> void:
	out["T850"+key]=[K.merge(parts),col,metal,pull]


static func _ring(p:Vector3,d:Vector3,r:float,bore:float,len_mm:float,sides:=32) -> Array:
	return F.turn([[bore,0],[r,0],[r,len_mm],[bore,len_mm],[bore,0]],p,Basis(Quaternion(Vector3.UP,d)),sides)


static func _bolt(parts:Array,p:Vector3,d:Vector3,length:float,r:=4.0) -> void:
	var b := Basis(Quaternion(Vector3.UP,d))
	parts.append(F.turn([[0,-length],[r*.8,-length],[r,1-length],[r,0],[r*2,0],
		[r*2,1.1],[r*1.85,1.65],[0,1.65]],p,b,14))
	parts.append(F.turn([[0,1.65],[r*1.72,1.65],[r*1.72,r*1.65],[r*1.53,r*1.88],[0,r*1.88]],p,b,6))


static func _rib(parts:Array,a:Vector3,b:Vector3,depth:float,w:=4.0) -> void:
	var d := a.direction_to(b)
	var normal := AX.cross(d)
	if normal.length_squared()<.001: normal=Vector3.UP
	normal=normal.normalized()
	var frame := Basis(normal,d.cross(normal),d)
	parts.append(F.plate(w,depth,minf(w*.38,1.6),a.distance_to(b),(a+b)*.5,frame))


## 1000639458 / 59. Swept cast rib with a broad root, draft and a
## radiused lip. Each station is (x, root y, root z, tip y, tip z).
static func _web(parts:Array,stations:Array,thickness:=5.0) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for s in stations:
		var base:=Vector3(s[0],s[1],s[2])
		var apex:=Vector3(s[0],s[3],s[4])
		var normal:=base.direction_to(apex)
		var side:=AX.cross(normal)*(.5*thickness)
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


## Face traced from the 1791934794 front view, scaled to the 282 mm
## flywheel envelope. The starter throat and hydraulic fork pocket have
## different depths. Sweep them into the shoulder separately. Angular
## stations on the three-dimensional mouth also define the drilled land.
const FACE_X := BlockHead.BLOCK_LEN*.5
const N_BELL := 120
const EARS := [Vector2(190,10),Vector2(173,68),Vector2(65,172),Vector2(17,168),
	Vector2(-96,130),Vector2(-118,116),Vector2(-136,-91),Vector2(-110,-124),
	Vector2(-42,-162),
	# T850 Fig. 15. Same three holes as the upper shield and starter.
	Vector2(Starter.MOUNTS[2].y,-Starter.MOUNTS[2].x),
	Vector2(Starter.MOUNTS[1].y,-Starter.MOUNTS[1].x),
	Vector2(Starter.MOUNTS[0].y,-Starter.MOUNTS[0].x),
	Vector2(169,-114)]


static func _bell_radius(angle:float, station:Array) -> float:
	var starter := 1.0-smoothstep(.07,.39,absf(angle+1.235))
	var fork := 1.0-smoothstep(.12,.42,absf(angle+1.95))
	return station[1]+starter*station[2]+fork*station[3]


static func _mouth(station:Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in N_BELL:
		var angle := i*TAU/N_BELL-PI
		ring.append(Vector2.from_angle(angle)*_bell_radius(angle,station))
	return ring


const ForkWindow = preload("res://scripts/parts/t850_fork_window.gd")


static func _dome() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	var outer := []
	var inner := []
	# Eight three-degree facets straddle the release-fork pocket.
	var center := roundi((Vector2(ForkWindow.axis().y,ForkWindow.axis().z).angle()+PI)*N_BELL/TAU)
	var first := center-4
	var last := center+4
	# x, nominal radius, pinion clearance, release-fork clearance.
	for v in [[232,153,56,0],[247,152,49,1],[262,151,33,3],[272,149,17,7],
			[280,146,7,13],[289,141,2,20],[299,134,0,27],[307,126,0,33],
			[312,119,0,38],[315,112,0,41],[310,110,0,40],[307,116,0,36],
			[302,123,0,31],[295,130,0,25],[286,136,1,19],[277,141,6,12],
			[269,144,14,6],[259,145,28,3],[247,146,43,1],[232,146,56,0]]:
		var row := PackedVector3Array()
		for p in _mouth(v): row.append(Vector3(v[0],p.x,p.y))
		if not prev.is_empty():
			var opening:bool = (v[0]>prev[0].x and prev[0].x>=247 and v[0]<=315) or \
				(v[0]<prev[0].x and prev[0].x<=310 and v[0]>=247)
			if opening:
				var patch := outer if v[0]>prev[0].x else inner
				if patch.is_empty(): patch.append(prev.slice(first,last+1))
				patch.append(row.slice(first,last+1))
				BlockHead._strip(st,prev.slice(last)+prev.slice(0,first+1),
					row.slice(last)+row.slice(0,first+1),false)
			else:
				BlockHead._strip(st,prev,row)
		prev=row
	ForkWindow.throat(st,outer,inner)
	return K._finish(st)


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


static func _dense(poly:PackedVector2Array) -> PackedVector2Array:
	# Keep the triangulation at each concave pocket from cutting across
	# a thin flange. The longest chord is shorter than the local web.
	var result:=PackedVector2Array()
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var n:=ceili(a.distance_to(b)/3.5)
		for j in n: result.append(a.lerp(b,float(j)/n))
	return result


static func _face(out:Dictionary,land:Array) -> void:
	# The lip is narrower than the dome immediately behind it. Include
	# the pinion window without cutting through any of the mounting ears.
	var throat := K.circle(26,Vector2(Starter.axis().y,Starter.axis().z),44)
	var holes := [_dense(_weld_outline(_mouth([0,146,0,0]),throat))]
	var orbit := _mouth([0,156,60,0])
	# Broad pentagonal crown and backswept ledge beside the axle extension.
	var crown := _fillet([Vector2(49,184),Vector2(84,181),Vector2(189,77),
		Vector2(205,5),Vector2(185,-11),Vector2(186,-119),
		Vector2(106,-155),Vector2(64,-229),Vector2(-12,-207),Vector2(-58,-146),
		Vector2(0,-70),Vector2(5,122),Vector2(17,175)],7)
	orbit=_weld_outline(orbit,crown)
	var base:=_fillet([Vector2(-115,119),Vector2(-137,87),Vector2(-158,43),
		Vector2(-159,-50),Vector2(-143,-99),Vector2(-117,-133),Vector2(-47,-173),
		Vector2(-5,-204),Vector2(-10,-122),Vector2(-45,98)],14)
	orbit=_weld_outline(orbit,base)
	var bell_bolts := []
	for p:Vector2 in EARS:
		var root := Vector2.from_angle(p.angle())*139
		var ear := K.circle(13,p,24)
		ear.append_array(K.circle(25,root,24))
		ear=Geometry2D.convex_hull(ear)
		ear.resize(ear.size()-1)
		orbit=_weld_outline(orbit,ear)
		var at := Vector3(233,p.x,p.y)
		var starter_eye := p in [EARS[9],EARS[10],EARS[11]]
		var bore := 5.25 if starter_eye else 6.4
		holes.append(K.circle(bore,p,24))
		land.append(_ring(at,AX,11.35,bore,16 if starter_eye else 11,24))
		var n:=Vector3(0,p.x,p.y).normalized()
		var a:float=p.angle()
		var tip:=_bell_radius(a,[0,151,33,3])
		# The top lug rolls back into the flange before the tag.
		var stop:=247 if p==EARS[12] else 262
		_rib(land,at+AX*10-n*7,AX*stop+n*(tip+1),8.2,5.5)
	# PL 2004 T850-120, three M12 x 50 screws and one stud.
	var mount:=Fastener.make(12,1.75,50,11.28,12) # 6501742
	for i in [0,1,12]:
		var p:Vector2=EARS[i]
		bell_bolts.append(Fastener.place(mount,Vector3(244,p.x,p.y),AX))
	var stud := Vector3(244,EARS[3].x,EARS[3].y)
	bell_bolts.append(_ring(stud-AX*46,AX,5.9,0,63,24))
	bell_bolts.append(_ring(stud,AX,11,6,1.6))
	bell_bolts.append(_ring(stud+AX*1.6,AX,10,6,10,6))
	# Owner photos 1000639463/64. Six blind cast pockets, varying draft,
	# including the small triangular recess above the extension. Tinted
	# side walls/floors stand in for occlusion inside the deep wells.
	var wells:=[]
	var floors:=[]
	var bolt_holes:=[]
	var bores:=holes.duplicate()
	for p in EARS:
		if p in [EARS[9],EARS[10],EARS[11]]: continue
		bolt_holes.append(F.turn([[6.3,215.55],[6.33,219],[6.32,243.8],[6.18,243.8],
			[6.18,218],[6.3,215.55]],Vector3(0,p.x,p.y),RotatingParts.y_to_x(),20))
	for polygon in [
			[Vector2(33,154),Vector2(55,147),Vector2(54,169),Vector2(45,174)],
			[Vector2(63,145),Vector2(98,120),Vector2(112,136),Vector2(81,163),Vector2(67,153)],
			[Vector2(105,113),Vector2(136,76),Vector2(158,95),Vector2(121,130)],
			[Vector2(141,65),Vector2(154,8),Vector2(174,6),Vector2(181,24),Vector2(179,47),Vector2(162,56),Vector2(160,75)],
			[Vector2(155,-2),Vector2(149,-45),Vector2(136,-72),Vector2(151,-91),Vector2(174,-88),Vector2(175,-11)],
			[Vector2(133,-82),Vector2(104,-119),Vector2(122,-136),Vector2(149,-119),Vector2(151,-98)]]:
		var profile:=_dense(_fillet(polygon,4))
		var centre:=Vector2.ZERO
		for point in profile: centre+=point
		centre/=profile.size()
		holes.append(profile)
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev:=PackedVector3Array()
		for section in [[215.35,.996],[216,.92],[226,.82],[229.5,.72]]:
			var row:=PackedVector3Array()
			for point in profile:
				var v:=centre.lerp(point,section[1])
				row.append(Vector3(section[0],v.x,v.y))
			if not prev.is_empty(): BlockHead._strip(st,prev,row)
			prev=row
		wells.append(F.piece(K._finish(st)))
		floors.append(F.piece(K.extrude(profile,.35),AX*229.70,YZ))
	_add(out,"BellHoles",bolt_holes,Color("#343331"),BELL,.29)
	_add(out,"BellPockets",wells,Color("#62615d"),BELL,.46)
	_add(out,"BellFloors",floors,Color("#373633"),BELL,.33)
	orbit=_dense(orbit)
	land.append(F.piece(BlockHead._drilled(orbit,holes,15),AX*(FACE_X+7.5),YZ))
	land.append(F.piece(BlockHead._drilled(orbit,bores,3),AX*231.5,YZ))
	_add(out,"BellFasteners",bell_bolts,STEEL,BELL+AX*.125)


## Asymmetric transition to the intermediate bearing cup visible just
## below and left of the release shaft, photo 1000639464. Drafted steps
## meet the raised crown leaving the moving fork's centre band free.
static func _cast_boss(out:Dictionary,land:Array) -> void:
	var rim:=_fillet([Vector2(20,83),Vector2(38,115),Vector2(-12,125),Vector2(-72,119),
		Vector2(-93,82),Vector2(-88,58),Vector2(-61,37),Vector2(-38,27),Vector2(-8,33)],15)
	var centre:=Vector2(-44,74)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for section in [[311,1.0],[306,.985],[300,.92],[294,.78],[291,.64],[290,.46],[290,.12]]:
		var row:=PackedVector3Array()
		for a in rim:
			var t:=centre.lerp(a,section[1])
			row.append(Vector3(section[0],t.x,t.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		prev=row
	land.append(F.piece(K._finish(st)))
	land.append(F.turn([[0,290],[14,290],[22,291],[27,294],[27,310],[0,310]],Vector3(0,-44,74),RotatingParts.y_to_x()))
	# The pivot area is recessed into an arched plateau around the input.
	var upper:=_fillet([Vector2(17,72),Vector2(31,70),Vector2(55,38),Vector2(61,-4),
		Vector2(54,-53),Vector2(29,-80),Vector2(20,-78),Vector2(41,-33),
		Vector2(42,17),Vector2(28,52),Vector2(16,52)],7)
	land.append(F.piece(K.extrude(upper,7.5),AX*306,YZ))
	for p in [Vector3(304,44,-42),Vector3(304,50,17)]:
		land.append(_ring(p,AX,12,5.3,6))
		_rib(land,p+Vector3.UP*6,p+Vector3.UP*29+AX*6,7,5)
	land.append(_ring(Vector3(302,81,-33),AX,15,10,8))
	var seats := [F.turn([[0,307],[9.8,307],[10,310],[0,310]],Vector3(0,81,-33),RotatingParts.y_to_x())]
	for p in [Vector3(304,44,-42),Vector3(304,50,17)]:
		seats.append(_ring(p,AX,5.26,0,6))
	var pocket:=_fillet([Vector2(34,54),Vector2(50,47),Vector2(50,28),
		Vector2(39,25)],3.5)
	seats.append(F.piece(K.extrude(pocket,.45),AX*302.08,YZ))
	_add(out,"BellSeats",seats,Color("#4c4944"),BELL,.30)


# PL 21-79 Figs. 71 and 73, front case items 12/13. The two sockets
# lie across the input shaft, not on the surrounding casting rib bosses.
# Recess, screw dimensions and angular setting are fitted to those views.
static func retainer_tip(i:int) -> Vector3:
	return Vector3(300,34,-19) if i==0 else Vector3(300,-34,19)


static func _input_retainer(out:Dictionary,land:Array,ring:Array) -> void:
	var screws:=[]
	var outline:=K.circle(29,Vector2.ZERO,64)
	var holes:=[K.circle(24.6,Vector2.ZERO,64)]
	for i in 2:
		var tip:=retainer_tip(i)
		var v:=Vector2(tip.y,tip.z)
		outline.append_array(K.circle(8.3,v,32))
		holes.append(K.circle(3.36,v,24))
		land.append(_ring(tip+AX*5,AX,8.5,3.35,5))
		var socket:=BlockHead._drilled(K.circle(5.3,Vector2.ZERO,32),[K.circle(2.65,Vector2.ZERO,6)],2)
		screws.append(F.piece(socket,tip+AX,YZ))
		screws.append(F.turn([[0,2],[5.3,2],[5.3,3],[3,3],[3,15],[2.4,15.5],[0,15.5]],tip,RotatingParts.y_to_x(),24))
	outline=Geometry2D.convex_hull(outline)
	outline.resize(outline.size()-1)
	ring.append(F.piece(BlockHead._drilled(outline,holes,1.94),AX*304,YZ))
	_add(out,"BellRetainerScrews",screws,STEEL,-AX*.122)


static func _bell(out:Dictionary) -> void:
	var slave := ForkWindow.Clutch.SLAVE
	_add(out,"ForkPlug",[F.piece(ForkWindow.insert())],POLY,ForkWindow.axis()*.105,.06)
	var pocket := [F.piece(F.port_shell(_dome(),[[slave,AX,18,-30,2]]))]
	var land := []
	_face(out,land)
	var plate := _mouth([0,116,0,37])
	plate.append_array(_outline(7))
	plate=Geometry2D.convex_hull(plate)
	plate.resize(plate.size()-1)
	var bores := [K.circle(26),K.circle(5,Vector2(22,56),16)]
	var web:=K.merge([F.piece(BlockHead._drilled(_dense(plate),bores,6),Vector3(313,0,0),YZ)])
	pocket.append(F.piece(F.port_shell(web,[[slave,AX,18,-42,2]])))
	_cast_boss(out,land)
	for a in [1.1,2.2,2.9,3.8,5.4]:
		var n:=Vector3(0,cos(a),sin(a))
		_rib(land,AX*308+n*26,AX*308+n*53,7)
		land.append(_ring(AX*302+n*53,AX,8,3.7,8,14))
	land.append(_ring(AX*305,AX,32,26,5))
	# Machined input seat and darker concentric seal at the base of
	# the exposed spline in the WERKS engine-side view (1000639464).
	var lip := [F.turn([[13.5,303],[16.5,303],[18,305],[22,305],[22.4,307],
		[24.5,307],[24.5,312],[13.5,312],[13.5,303]],Vector3.ZERO,RotatingParts.y_to_x(),64)]
	var ring := [F.turn([[24.5,303],[24.6,303],[24.6,305],[26,305],[26,313],
		[24.5,313],[24.5,303]],Vector3.ZERO,RotatingParts.y_to_x(),64)]
	_input_retainer(out,land,ring)
	_add(out,"BellInputSeal",lip,Color("#262626"),BELL,.12)
	_add(out,"BellInputRace",ring,LAND,BELL,.81)
	land.append(_ring(Vector3(301,22,56),AX,11,5,9))
	# PL 6-26 Fig 50. Recessed quarter-turn lock behind the lip.
	var shoulder := ForkWindow.CENTER_X+ForkWindow.HALF_X
	pocket.append(F.turn([[21.5,shoulder],[23,313],[23,326],[15.8,326],
		[15.8,325],[20.5,325],[20.5,320],[16.55,320],[16.55,shoulder],[21.5,shoulder]],
		Vector3(0,-50,-126),RotatingParts.y_to_x(),42))
	land.append(F.piece(ForkWindow.slotted_pad(pocket)))
	# The selector-side rib runs almost straight down the bell in plan.
	# The other outer ribs roll off into the shallow side of the bowl.
	_web(land,[[232,148,-25,180,-24],[249,147,-25,176,-24],
		[266,145,-26,169,-25],[285,138,-28,156,-27],[299,128,-30,143,-29],
		[310,116,-32,132,-31],[316,105,-33,127,-32]],5.8)
	_web(land,[[232,122,83,155,84],[252,121,84,140,85],
		[272,119,85,132,86],[294,105,87,122,88],[316,70,89,111,90]],5.3)
	_web(land,[[233,72,-194,76,-206],[249,70,-184,72,-197],
		[265,67,-167,70,-179],[279,62,-143,65,-156],
		[296,54,-125,54,-139],[310,45,-113,46,-125],[316,41,-96,40,-115]],6)
	var lug:=_fillet([Vector2(231,-173),Vector2(231,-213),Vector2(252,-222),
		Vector2(266,-219),Vector2(287,-143)],6)
	land.append(F.piece(BlockHead._drilled(_dense(lug),[K.circle(6.4,Vector2(253,-209),22)],9),
		Vector3.UP*78,XZ))
	for angle in [-2.68,-2.32,-1.57,-.88,.93,2.22,2.77,3.1]:
		var n := Vector3(0,cos(angle),sin(angle))
		var last := AX*233+n*_bell_radius(angle,[0,155,56,0])
		for v in [[247,154,49,1],[262,153,33,3],[280,148,7,13],[299,136,0,27],[311,122,0,38]]:
			var tip:Vector3=AX*v[0]+n*_bell_radius(angle,v)
			_rib(land,last,tip,8,4.6)
			last=tip
	# Housing side of the web at the axle extension. The outer ear and
	# blind tapped boss in the front-view photograph are off the bolt circle.
	var web_base:=Vector3(248,20,164)
	land.append(F.piece(K.extrude(_fillet([Vector2(-6,0),Vector2(57,0),Vector2(53,25),Vector2(13,91),Vector2(-8,91)],7),8),web_base,XZ))
	land.append(_ring(Vector3(237,20,252),AX,12,5.5,25))
	_rib(land,Vector3(252,24,249),Vector3(290,47,145),14,6)
	_rib(land,Vector3(241,58,159),Vector3(329,77,141),14,6)
	# Open the axle cavity along the case split and clear the body flange
	# and ring bolts behind the clutch wall.
	_bell_cap(out,land)
	# Continue the three M10 bores through the drafted bosses, reinforcing
	# webs and dome. Preserve the shell beyond the boss bottoms.
	var ports := [[DIFF,AX,86,280,345]]+diff_cuts()
	for angle in EXTENSION_ANGLES:
		ports.append([extension_seat(angle),AX,8.2,-35,1])
	for i in [0,1,12,3]:
		var eye:=Vector3(244,EARS[i].x,EARS[i].y)
		ports.append([eye,AX,6.15,-28,0])
		ports.append([eye,AX,12.2,-.02,20])
	for j in 2:
		ports.append([retainer_tip(j),AX,3.2,4.9,16.1])
		ports.append([retainer_tip(j),AX,8.38,-.2,4.99])
	for eye in Starter.MOUNTS:
		ports.append([Vector3(0,eye.y,-eye.x),AX,5.1,214,249])
	var shell := F.port_shell(K.merge(land),ports)
	_add(out,"Bellhousing",[F.piece(shell)],AL,BELL)


## Gear cavity with a genuine open control deck and a rear opening into
## the differential. The end housing surrounds the reverse idler as well.
# PL 3-3 Fig. 2 / 3-8 Fig. 17. Keep the return beside the left tripod
# clear of the rotating housing and its large boot band. Dimensions here
# are a clearance fit to the installed CV, not a casting blueprint.
const SECTION := [Vector2(98,-20),Vector2(98,94),Vector2(73,123),Vector2(18,151),
	Vector2(-47,141),Vector2(-87,148),Vector2(-113,125),Vector2(-127,90),
	Vector2(-127,-49),Vector2(-113,-75),Vector2(-82,-92),Vector2(-35,-92),
	Vector2(9,-84),Vector2(55,-68),Vector2(82,-44)]
const HUB := Vector2(-17,32)


static func _outline(offset:float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for p:Vector2 in SECTION:
		var lip := minf(offset,11.0) if p==SECTION[4] else offset
		ring.append(p+(p-HUB).normalized()*lip)
	return ring


# The tail case draws inward behind the split line in the top view
# (1000639458). Leave the deck full height at the selector and mounts.
static func _tail(p:Vector2,x:float) -> Vector2:
	# The last 36 mm steps down to the two rear bearing lands. Preserve
	# full clearance over the top fork rail until the end of the rail.
	var pull:=smoothstep(510,546,x)
	var top:=smoothstep(0.0,98.0,p.x)
	# The reverse wheel runs out to x534. Preserve the flank behind
	# its tip circle rather than carrying the full draft through the teeth.
	var shoulder:=smoothstep(120,140,p.y)*(1.0-smoothstep(5,50,p.x))
	return p-Vector2(11+24*top,lerpf(13,2.7,shoulder))*(p-HUB).normalized()*pull


# Twelve cover screws (PL 21-68, Fig 32). The three upper screw seats
# follow the raised cast lip, with the outer two below its crown.
# The rear lower pad lies over the change of slope at SECTION[5].
# Keep the passage outside the oil wall and inside the axle envelope.
const LUG_CENTRES := [Vector2(85,-64),Vector2(104,9),Vector2(104,77),
	Vector2(81,132),Vector2(22,164),Vector2(-83,159),Vector2(-119,136),
	Vector2(-142,82),Vector2(-141,-33),Vector2(-107,-95),
	Vector2(-20,-107),Vector2(31,-94)]
const END_LUGS := [0,1,2,3,4,5,6,7,8,9,10,11]

static func _end_lug(i:int) -> Vector3:
	var v:Vector2=LUG_CENTRES[i]
	return Vector3(501,v.x,v.y)


# Depth fitted to the ribbed housing. Preserve screw penetration at the
# case split while clearing the shift tower above the two top sockets.
static func cover_seat(i:int) -> Vector3:
	return _end_lug(i)+AX*(28 if i in [0,1,2] else 17)


# PL Fig. 66 and EDV front case plate item 5. Angles are photo fits.
const EXTENSION_ANGLES := [20,70,143,-145,-58]

static func extension_seat(angle:float) -> Vector3:
	return DIFF+AX*238+Vector3.UP.rotated(AX,deg_to_rad(angle))*50.5



# Chord interpolation rounds off the front flank without rounding over
# the flat tower seat or the split of the differential.
static func _curve(points:PackedVector2Array,index:int,t:float) -> Vector2:
	var j:=(index+1)%points.size()
	if index<9: return points[index].lerp(points[j],t)
	var before:=points[index-1]
	var after:=points[(j+1)%points.size()]
	if j==0:after=points[0]+(points[0]-points[index])
	return points[index].cubic_interpolate(points[j],before,after,t)


static func _shell(x0:float,x1:float,dr:float,deck:=false,rear:=false) -> Array:
	var a := _outline(0)
	var b := _outline(dr)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in a.size():
		if deck and i==0: continue
		if rear and i in [2,3,4,5,6]: continue
		var n:=5 if i>=9 else 1
		for k in n:
			var t0:=float(k)/n
			var t1:=float(k+1)/n
			var corners:=[_curve(a,i,t0),_curve(a,i,t1),_curve(b,i,t1),_curve(b,i,t0)]
			for side in [0,1,2,3]:
				if side==1 and k!=n-1: continue
				if side==3 and k!=0: continue
				st.set_smooth_group((side+1)*100 if i>=9 and side in [0,2] else -1)
				var rows:=[]
				for x in [x0,x1]:
					var path:=PackedVector3Array()
					for j in [side,(side+1)%4]:
						var p:=_tail(corners[j],x)
						path.append(Vector3(x,p.x,p.y))
					rows.append(path)
				BlockHead._strip(st,rows[0],rows[1],false)
	return F.piece(K._finish(st))


## The skirt rolls outward to the bell at the front of the gear case.
## A shallow transition reaches the spine on one side of the plug and
## the small casting pad on the other (owner 1000639459).
static func _skirt(parts:Array) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=PackedVector3Array()
	for v in [[311,1],[318,.81],[327,.42],[337,.15],[350,0]]:
		var row:=PackedVector3Array()
		for j in 21:
			var t:=j/20.
			var angle:=lerpf(-1.80,-.327,t)
			var unit:=Vector2.from_angle(angle)
			var r:=97.0-6*sin(t*PI)+7*smoothstep(.6,1,t)
			var edge:float=lerpf(r-4.,122.+7*cos(t*PI),v[1])
			row.append(Vector3(v[0],edge*unit.x,edge*unit.y))
		row.insert(0,Vector3(v[0],-26,-91))
		row.append(Vector3(v[0],94,-36))
		if not previous.is_empty():BlockHead._strip(st,previous,row,false)
		previous=row
	parts.append(F.piece(K._finish(st)))
	var pad:=Vector3(323,87,-82)
	var normal:=Vector3(.55,.52,-.65).normalized()
	parts.append(_ring(pad,-normal,8,3.5,16))


# Keep mobile startup costs proportional to the portion of the casting
# around each bore. Apply a cut only to pieces in its swept bounds.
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


## PL 21-72 Figs. 45–47, MP 1896/5545 and the end-on 4797323
## photo with the end housing off. The main casting rolls into the
## outboard bearing saddle on both sides of the axle. Only the
## *inside* of that transition is open to the final-drive pinion.
const RETURN_X := 400.0
const RETURN_R := 54.0
const SADDLE_R := 38.0


static func _axle_return(body:Array) -> void:
	# Follow the same five back facets as the gear chamber, then
	# return around the bearing cup on the case side of the split.
	var arc := Vector2(DIFF.y,DIFF.z)
	var cheek := _outline(0).slice(2,8)
	cheek.append(arc-Vector2.RIGHT*RETURN_R)
	for i in 33:
		cheek.append(arc+Vector2.from_angle(PI+i*PI/32)*SADDLE_R)
	cheek.append(arc+Vector2.RIGHT*RETURN_R)
	body.append(F.piece(K.extrude(cheek,8),AX*(RETURN_X-4),YZ))
	# Both webs terminate on the cheek. The inner lands must stay
	# clear of the large ring and the outboard bearing race.
	for s in [-1,1]:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var prev:=PackedVector3Array()
		var root:Vector2=SECTION[2 if s>0 else 7]
		for v in [[315,111],[337,111],[351,76],[373,65],[392,RETURN_R],[RETURN_X,RETURN_R]]:
			var edge:=Vector3(v[0],root.x,root.y)
			var seam:=DIFF+Vector3(v[0],s*v[1],0)
			var delta:=Vector3(0,s*6,0)
			var row:=PackedVector3Array([edge,seam,seam+delta,edge+delta])
			if not prev.is_empty(): BlockHead._strip(st,prev,row)
			if prev.is_empty() or v[0]==RETURN_X:
				BlockHead._strip(st,row.slice(0,2),PackedVector3Array([row[3],row[2]]),false)
			prev=row
		body.append(F.piece(K._finish(st)))
		for x in [324,352,378]:
			_rib(body,Vector3(x,77 if s>0 else -131,115 if s>0 else 90),
				DIFF+Vector3(x,s*(119 if x==324 else 77),5),13,6)


# PL 21-68 Fig. 35 and 21-73 Fig. 50. A transverse screw through
# the main case retains the fixed shaft below the end housing joint.
# Axis derived from the idler. Hex and boss dimensions are fitted.
static func idler_tip() -> Vector3:
	return Vector3(G.IDLER_LOCK_X,G.IDLER.y,-113.02)


static func _idler_seat(out:Dictionary,body:Array) -> Array:
	var seat:=idler_tip()+Vector3.BACK*9
	var axis:=Vector3.FORWARD
	var screw:=Fastener.make(10,0,G.IDLER.z-seat.z+6,9,10)
	_add(out,"IdlerBolt",[Fastener.place(screw,seat,axis)],STEEL,axis*.122)
	var seat_x:=Vector3.RIGHT*G.IDLER_LOCK_X+G.IDLER
	body.append(_ring(seat-axis*.02,-axis,11,5.35,seat_x.z-seat.z-10.02,24))
	# The fifth-speed wheel sweeps within 12.9 mm of this axis.
	body.append(_ring(seat_x-AX*9,AX,12.6,11.25,20.2,48))
	return [[seat_x,AX,11.2,-12,12],[seat,axis,5.28,-67,.2]]


# PL 21-68 Fig. 34, 21-70 Fig. 42 and 21-75/76 Figs. 57–59.
# The two shift rail bushes are pressed into the opposite castings.
# The open oil collector is retained by the end cover and enters a
# pocket beside the rail. Its section and clocking are photo fits.
const Tower = preload("res://scripts/parts/t850_shift.gd")
const TROUGH_CENTER := Vector3(0,67,-27)


static func _rail_seat(out:Dictionary,wall:Array,front:bool) -> Array:
	var x:=Tower.SHORT_FRONT if front else Tower.SHORT_END
	var dir:=-AX if front else AX
	var p:=Tower.SHORT+x*AX
	var fit:=Basis(Quaternion(Vector3.UP,dir))
	wall.append(F.turn([[9.25,0],[12,0],[13,17],[13,28],[0,28],[0,17],[9.25,17],[9.25,0]],p,fit,32))
	var sleeve:=F.turn([[7.2,-.72],[9.55,-.72],[9.7,-.26],[9.7,-.04],[9.05,-.04],
		[9.05,14.5],[8.75,15],[7.22,15],[6.79,14.57],[6.79,-.25],[7.2,-.72]],p,fit,36)
	_add(out,"RailBushFront" if front else "RailBushEnd",[sleeve],STEEL,CORE if front else END,.73)
	# The trough locates beside the rail bearing. Leave a full socket
	# in the end wall and a raised half pocket on the front side.
	var socket:=TROUGH_CENTER+AX*(x if front else x+13)
	var arc:=PackedVector2Array()
	for i in 21:
		arc.append(Vector2.from_angle(PI*.5+PI*i/20.0)*10.2)
	for i in 21:
		arc.append(Vector2.from_angle(PI*1.5-PI*i/20.0)*7.65)
	wall.append(F.piece(K.extrude(arc,17),socket+dir*8.5,YZ))
	wall.append(_ring(socket+dir*17,dir,10.2,7.65,7))
	wall.append(F.plate(13,4,1,69,p+dir*21+Vector3(0,-3,-16)))
	_rib(wall,p+dir*19+Vector3.UP*6,p+dir*23+Vector3.UP*26,7,7)
	return [[p,dir,9.19,0,16.1],[socket,dir,7.56,-1,24.1]]


static func _trough(out:Dictionary) -> void:
	# EDV/DDR rear cover, 5069185AA. Tapered U profile with an open
	# scoop, narrow collecting channel and the short locating spout.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for station in [[365,6.8],[377,6.8],[380,5.8],[506,5.8],[515,7.0],[536,7.0]]:
		var row:=PackedVector3Array()
		for i in 19:
			var a:=PI*.5+PI*i/18.0
			row.append(TROUGH_CENTER+AX*station[0]+Vector3(0,cos(a),sin(a))*station[1])
		for i in 19:
			var a:=PI*1.5-PI*i/18.0
			row.append(TROUGH_CENTER+AX*station[0]+Vector3(0,cos(a),sin(a))*(station[1]-1.4))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		if station[0] in [365,536]:
			var inner:=row.slice(19)
			inner.reverse()
			BlockHead._strip(st,row.slice(0,19),inner,false)
		prev=row
	_add(out,"OilTrough",[F.piece(K._finish(st))],Color("#716961"),END,.18)


static func _case(out:Dictionary) -> void:
	var body := [_shell(316,361,7,false,true),_shell(361,399,7,true,true),
		_shell(399,475,7,true),_shell(475,493,7)]
	# With the end housing removed the machined joint and threaded
	# sockets stay on the transaxle (owner photo 1000639462).
	var socket_cuts:=[]
	for i in END_LUGS: socket_cuts.append([_end_lug(i),AX,4.37,-28,1])
	var flange := [F.piece(F.port_shell(K.merge([F.piece(K.frame_plate(_outline(11),_outline(0),3.5),AX*491.25,YZ)]),socket_cuts))]
	for i in END_LUGS:
		var p := _end_lug(i)-AX*8
		flange.append(_ring(p,-AX,10.2,4.4,8 if i in [0,1,2] else 20,24))
		# Tie each fastener pad into the tapered edge of the split.
		var inward:=p.direction_to(Vector3(p.x,HUB.x,HUB.y))
		_rib(body,p+inward*7-AX*4,p+inward*15-AX*(8 if i in [0,1,2] else 29),9,8)
	_add(out,"SplitFace",flange,LAND,CORE)
	# The selector tower sits on the machined rim above the train.
	var deck := preload("res://scripts/parts/t850_shift.gd").C - Vector3.UP*5
	var tower_cuts:=[ [deck,Vector3.UP,91,5.1,31] ]
	for v in preload("res://scripts/parts/t850_shift.gd").BOLTS:
		var post:=deck+XZ*Vector3(v.x,v.y,0)
		tower_cuts.append([post,Vector3.UP,4.25,-28,8])
		body.append(_ring(post+Vector3.UP*5,Vector3.DOWN,7.5,4.38,32,18))
	body.append(F.piece(K.frame_plate(K.rounded_rect(136,132,14),K.rounded_rect(114,104,9),10),deck,XZ))
	for x in [356,480]:
		body.append(F.plate(8,129,3,15,Vector3(x,96,37),XZ))
	for z in [-22,96]:
		body.append(F.plate(122,10,2,16,Vector3(418,96,z),XZ))
	_axle_return(body)
	_skirt(body)
	# Continue the main ribs over the three-arc side panel and into the
	# split rim. A through-drilled triangular ear braces the leading edge.
	_web(body,[[316,88,-35,127,-32],[324,88,-35,120,-33],[336,88,-36,115,-34],
		[352,89,-36,113,-34],[485,89,-36,113,-34]],5.8)
	_web(body,[[316,91,88,111,90],[338,93,96,108,96],[350,94,97,105,97]],5.3)
	_web(body,[[316,41,-78,40,-115],[330,41,-78,40,-105],
		[350,41,-78,40,-98],[419,41,-78,40,-98],
		[437,41,-78,40,-102],[475,41,-78,40,-118]],6)
	var tab:=_fillet([Vector2(416,-75),Vector2(421,-92),Vector2(460,-138),
		Vector2(472,-144),Vector2(492,-144),Vector2(493,-75)],7)
	body.append(F.piece(BlockHead._drilled(_dense(tab),[K.circle(7,Vector2(480,-130),24)],13),Vector3.UP*38,XZ))
	body.append(F.piece(K.extrude(_fillet([Vector2(11,-84),Vector2(31,-134),
		Vector2(34,-134),Vector2(35,-80)],3),8),AX*489,YZ))
	for i in [7,8,10]:
		var corner:=_outline(7)[i]
		var edge:=Vector3(0,corner.x,corner.y)
		body.append(F.plate(5,6,1.5,168,edge+AX*403,YZ))
	# The slim raised ribs are grouped as a pair below the tower, not
	# distributed across the length of the case.
	for x in [405,429]:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var previous:=PackedVector3Array()
		for v in [Vector2(-18,-96),Vector2(10,-91),Vector2(39,-82),
				Vector2(60,-74),Vector2(78,-57),Vector2(91,-38),Vector2(100,-26)]:
			var n:Vector2=(v-HUB).normalized()
			var row:=PackedVector3Array()
			for side in [Vector2(-2.7,-3),Vector2(-2,4),Vector2(-1,5),Vector2(1,5),Vector2(2,4),Vector2(2.7,-3)]:
				var point:Vector2=v+n*side.y
				row.append(Vector3(x+side.x,point.x,point.y))
			if not previous.is_empty():BlockHead._strip(st,previous,row)
			previous=row
		body.append(F.piece(K._finish(st)))
	# Input and intermediate bearing lands and fork-shaft seats.
	body.append(F.turn([[27.2,315],[35,315],[32,319],[30,326],
		[30,337],[27.2,337],[27.2,315]],Vector3.ZERO,RotatingParts.y_to_x()))
	# The final pinion sits between the bell and the front bearing.
	body.append(_ring(Vector3(336,-44,74),AX,28.8,27.21,10,64))
	body.append(_ring(Vector3(316,44,87),AX,11,6.95,32))
	var fork_cuts:=_rail_seat(out,body,true)
	_trough(out)
	# The lower web overlaps the cradle. Bore both halves of the casting.
	var drain_cut := [Service.DRAIN,Vector3.DOWN,9.2,-34,3]
	var lock_bore:=_idler_seat(out,body)
	for i in 2: lock_bore.append([retainer_tip(i),AX,3.2,14.5,16.1])
	var pocket := _machine(body,fork_cuts+lock_bore+[[Vector3(326,-50,-126),AX,23,-3,12],drain_cut,MAGNET_POCKET]+tower_cuts+socket_cuts+diff_cuts())
	_add(out,"Case",[F.piece(pocket)],AL,CORE)



## Curved reinforcing flutes leading down to individual pressed cover
## screws. The inside of each trough is hollow, clearing reverse and the
## stepped input bearing. Heights fitted from owner photos 1000639458/56.
static func _flute(parts:Array,head:Vector2,tail:Vector2,r:float,start:float) -> void:
	var axis:=(tail-HUB).normalized()
	var tangent:=Vector2(-axis.y,axis.x)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for q in [[0,1.05],[.16,1],[.76,.85],[.93,.83],[1,1]]:
		var t:float=q[0]
		var c:=head.lerp(tail,t)
		var row:=PackedVector3Array()
		for i in 20:
			var angle:float=i*PI/19
			var u:=r*cos(angle)*(1+.55*pow(cos(angle),6))
			var h:float=q[1]*r*sin(angle)
			var p:=c+tangent*u+axis*h
			row.append(Vector3(lerpf(start,553.2,t),p.x,p.y))
		if not prev.is_empty():BlockHead._strip(st,prev,row)
		prev=row
	var opposite:=prev.slice(10)
	opposite.reverse()
	BlockHead._strip(st,prev.slice(0,10),opposite,false)
	parts.append(F.piece(K._finish(st)))


static func _cast_flutes(housing:Array) -> void:
	# Main flutes and rounded local pads, including webbed section
	# carrying the reverse switch and vertical mount drillings.
	for row in [[102,-14,69,-11,20],[102,78,72,81,14],[72,120,61,114,12],
			[-7,148,-2,134,13],[-85,149,-83,136,14],[-130,90,-119,85,11],
			[-130,-44,-118,-37,12],[-83,-96,-80,-84,9],[3,-89,1,-80,10],
			[50,-75,42,-62,11],[77,-55,59,-47,11]]:
		_flute(housing,Vector2(row[0],row[1]),Vector2(row[2],row[3]),row[4],506)
	# PL 21-100 Fig. 111. The annular seat grows out of the joint,
	# with a narrow web running back to the pressed-cover shoulder.
	var y:=Service.FILL.y
	var shoulder:=_fillet([Vector2(-21,-115),Vector2(-33,-111),Vector2(y,-110),
		Vector2(-84,-106),Vector2(-106,-102),Vector2(-107,-88),Vector2(-78,-94),
		Vector2(-34,-94),Vector2(-19,-90)],6)
	housing.append(F.piece(K.extrude(shoulder,7.6),AX*497,YZ))
	_web(housing,[[526,y,-92,y,-108],[533,y,-90,y,-101],
		[540,y,-84,y,-96],[546,y,-78,y,-90],[551,y,-75,y,-82]],4.4)
	var bridge:=_fillet([Vector2(501,-16),Vector2(518,-33),Vector2(530,-19),
		Vector2(535,19),Vector2(529,81),Vector2(501,107)],8)
	housing.append(F.piece(BlockHead._drilled(bridge,[K.circle(9.2,Vector2(Switch.SEAT.x,Switch.SEAT.z),24)],6),Vector3.UP*99,XZ))
	housing.append(F.turn([[9.1,0],[15,0],[16,4],[20,13],[19,18],[9.1,18],[9.1,0]],
		Switch.SEAT,Basis(Vector3.RIGHT,PI)))
	for z in [-9,39,86]:
		var v:=Vector3(504,104,z)
		_rib(housing,v,Vector3(530,92,z),8,4)
	# Straight rails beneath the peripheral screw bosses.
	for z in [-29,32,64]:
		_rib(housing,Vector3(500,108,z),Vector3(515,101,z),11,6)


const PLATE_HOLES := [Vector2(32,-22),Vector2(37,9),Vector2(16,37),Vector2(-4,67),Vector2(-25,106),
			Vector2(-66,106),Vector2(-83,75),Vector2(-85,25),Vector2(-82,-45),Vector2(-46,-60),Vector2(-13,-44)]

# Trace both edges on the shell's stations so the mating land has a
# continuous end face even with the geartrain removed (PL Fig. 34).
static func _lip_profile(dr:float) -> PackedVector2Array:
	var points:=_outline(dr)
	var result:=PackedVector2Array()
	for i in points.size():
		var n:=5 if i>=9 else 1
		for step in n:
			result.append(_curve(points,i,float(step)/n))
	return result


## Factory Figs. 30 and 32. Eleven plate bolts and twelve housing bolts
## are independent sets, with the snap-ring seats exposed at the first split.
static func _end(out:Dictionary) -> void:
	var land:=K.frame_plate(_lip_profile(17),_lip_profile(0),8)
	var housing := [_shell(501,510,7),_shell(510,525,7),_shell(525,546,7),F.piece(land,AX*497,YZ)]
	_cast_flutes(housing)
	var plate := []
	# Mopar 6100299. The final 17 is not a pitch specification.
	var cover_screw:=Fastener.make(8,0,45,7.52,8.5,true)
	var end_bolts := []
	var plate_bolts := []
	var rim := _outline(8)
	var holes := []
	for i in END_LUGS:
		var p := cover_seat(i)
		housing.append(_ring(p,-AX,10.8,4.4,p.x-493,20))
		end_bolts.append(Fastener.place(cover_screw,p,AX))
	# Raised seats and a three-lobed end stamping above the two shaft journals.
	var plate_edge := PackedVector2Array()
	for row in [[0,0,42],[-44,74,45],[G.IDLER.y,G.IDLER.z,34]]:
		var centre := Vector2(row[0],row[1])
		plate_edge.append_array(K.circle(row[2],centre,32))
		var at := Vector3(556.4,centre.x,centre.y)
		if row[2]>35:
			# Two pressed diagonal reliefs above the shaft ends. Stamp a
			# rounded crown using the same section on both raised forms.
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var last:=PackedVector3Array()
			for profile in [[0,14],[2,12],[5,9],[7,6],[7.6,3],[7.8,.5]]:
				var row_points:=PackedVector3Array()
				for i in 48:
					var a:=i*TAU/48
					var uv:Vector2=(Vector2.from_angle(a)*profile[1]+Vector2(15 if cos(a)>0 else -15,0)).rotated(.83)
					row_points.append(at+Vector3(profile[0],uv.x,uv.y))
				if not last.is_empty():BlockHead._strip(st,last,row_points)
				last=row_points
			plate.append(F.piece(K._finish(st)))
			plate.append(F.plate(31,1,.4,.25,at+AX*7.7,Basis(AX,.83)*YZ))
			# Pressed cups taper into the rolled bead. The expanded circular
			# foot and two little punch marks are visible in 1000639458.
			var foot:=at+Basis(AX,.83)*Vector3(0,-13,0)
			plate.append(F.turn([[0,0],[17,0],[16,2],[14,5],[11,7],[0,7]],foot,RotatingParts.y_to_x(),32))
			for side in [-1,1]:
				var center:=foot+Basis(AX,.83)*Vector3(0,-2,side*7)
				plate.append(_ring(center+AX*7,AX,1.6,.9,1.2,14))
		var bore:=30.5 if row[2]==42 else 27.5 if row[2]==45 else 16.5
		housing.append(_ring(at-AX*3,-AX,35 if row[2]>35 else 21,bore,9))
	var backing := [K.circle(30.5,Vector2.ZERO,72),K.circle(27.5,Vector2(-44,74),72),K.circle(16.5,Vector2(G.IDLER.y,G.IDLER.z))]
	for v in PLATE_HOLES:
		holes.append(K.circle(3.5,v,12))
		backing.append(K.circle(3.35,v,12))
		plate_edge.append_array(K.circle(8,v,12))
		_bolt(plate_bolts,Vector3(556.4,v.x,v.y),AX,15,3.05)
	for v in [Vector2(54,10),Vector2(38,68),Vector2(-18,110),
			Vector2(-81,106),Vector2(-95,62),Vector2(-96,-45),Vector2(-52,-70),Vector2(34,-38)]:
		plate_edge.append_array(K.circle(13,v,24))
	plate_edge=Geometry2D.convex_hull(plate_edge)
	plate_edge.resize(plate_edge.size()-1)
	plate.append(F.piece(BlockHead._drilled(plate_edge,holes,2.94),AX*554.9,YZ))
	var tail:=PackedVector2Array()
	for v in rim: tail.append(_tail(v,546))
	housing.append(F.piece(BlockHead._drilled(tail,backing,7.4),AX*549.7,YZ))
	# Raised annular bearing shoulders, stepped under the perimeter
	# stamping, then eight tapered webs running into the seam pads.
	for v in [Vector2(0,0),Vector2(-44,74),Vector2(G.IDLER.y,G.IDLER.z)]:
		var at:=Vector3(552,v.x,v.y)
		var shoulder:=39.5 if v.y>-30 else 25.0
		housing.append(_ring(at,-AX,shoulder,shoulder-3.5,6,40))
	for i in [0,1,3,4,6,7,8,9,10,11,12,13,14]:
		var v := rim[i]
		var foot := Vector3(500,v.x,v.y)
		var normal := Vector3(0,v.x-HUB.x,v.y-HUB.y).normalized()
		if i in [6,9,11,13]:_rib(housing,foot+normal*2,Vector3(547,tail[i].x,tail[i].y),8,4)
		var next:Vector2=Vector2(-44,74) if v.y>44 else Vector2(0,0)
		if v.x < -60 and v.y<24: next=Vector2(G.IDLER.y,G.IDLER.z)
		if v.x>40 or v.y>124 or v.x < -104 or v.y < -74:
			var head:=Vector3(551,tail[i].x,tail[i].y)
			var shaft:=Vector3(551,next.x,next.y)
			var stop:=minf(head.distance_to(shaft)*.8,50)
			_rib(housing,head,shaft+shaft.direction_to(head)*stop,4.,5.5)
	# PL 21-80 Fig. 76, owner photo 1000639458. Three horizontal
	# blind bosses across the high arch of the end housing. Leave
	# the back-up lamp switch and the cover screws accessible.
	const Mount = preload("res://scripts/parts/t850_mounts.gd")
	var pad_holes:=Mount.TRANS_SEATS
	for p:Vector3 in pad_holes:
		housing.append(F.turn([[5.35,0],[12.5,0],[13,-1.5],[13,-26],[0,-26],
				[0,-22],[5.35,-22],[5.35,0]],p,RotatingParts.y_to_x(),32))
		for side in [-1,1]:
			_rib(housing,p+Vector3(-3,-8,side*6),p+Vector3(-16,-27,side*11),7.5,4)
	for i in 2:
		var span:Vector3=pad_holes[i+1]-pad_holes[i]
		var normal:=AX.cross(span).normalized()
		var mid:Vector3=pad_holes[i]+span*.5
		for sign_y in [-1,1]:
			var center:Vector3=mid-AX*9-normal*9*sign_y
			housing.append(F.plate(15,5,1.6,span.length()-8,center,Basis(AX,-normal,span.normalized())))
	var toolpaths:=[[Switch.SEAT,Vector3.DOWN,9.1,-1,15]]
	Service.fill_seat(housing,toolpaths)
	toolpaths.append_array(_rail_seat(out,housing,false))
	# Figs. 34 and 76. The long rail ends inside the casting above
	# the end plate. Stop the counterbore before the exterior skin.
	housing.append(F.turn([[7.05,545.2],[9.5,545.2],[9.5,551],
		[0,551],[0,550.1],[7.05,550.1],[7.05,545.2]],
		Tower.RAIL,RotatingParts.y_to_x(),32))
	toolpaths.append([Tower.RAIL,AX,6.92,533,550])
	# The 28 tangent cutting planes must clear the 4 mm shanks but
	# stay inside the twenty-sided boss bores, including at corners.
	for i in END_LUGS:
		var seat:=cover_seat(i)
		toolpaths.append([seat,AX,4.3,492.9-seat.x,.1])
		# The lower fill-side screw passes a shallow scallop where
		# the skirt of the case turns back under the fill boss.
		toolpaths.append([seat,AX,8.68,-.02,58])
	for hole in holes:
		var c:=Vector3(556.4,hole[0].x-3.5,hole[0].y)
		toolpaths.append([c,AX,3.27,-16,0])
	for p in pad_holes:
		toolpaths.append([p,AX,5.31,-22,.2])
		toolpaths.append([p,AX,12.6,.01,18])
	# PL Figs. 31, 61. The two outer snap rings sit over stepped
	# shoulders under the end plate. Machine clearance up to the face.
	var seats:=[]
	for axis:Vector3 in [G.IN,G.OUT]:
		var r:=30.0 if axis==G.IN else 27.0
		var p:=axis+AX*(G.END_CLIP_X-.51)
		toolpaths.append([p,AX,r+2.1,-.48,3.1])
		seats.append(_ring(p,-AX,r+2.42,r+.16,.7,72))
	seats.append(F.piece(_machine(housing,toolpaths)))
	var cast:=K.merge(seats)
	_add(out,"EndHousing",[F.piece(cast)],AL,END)
	_add(out,"EndPlate",plate,Color("#434648"),PLATE,.64)
	_add(out,"CoverBolts",end_bolts,STEEL,END+AX*.142)
	_add(out,"EndBolts",plate_bolts,LAND,PLATE+AX*.104)


## The rear inspection cover exposes the ring and spider. Form each half
## from matching meridians rather than wrapping a solid drum around the gears.
static func _arch(profile:Array,rear:bool,start:=0.0,stop:=PI) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var old := PackedVector3Array()
	var section:=PackedVector2Array()
	var ends:=[PackedVector3Array(),PackedVector3Array()]
	for v in profile:
		var row := PackedVector3Array()
		for i in 33:
			var theta := lerpf(start,stop,i/32.0)
			row.append(DIFF+Vector3(v[0],cos(theta)*v[1],sin(theta)*v[1]*(1 if rear else -1)))
		if not old.is_empty(): BlockHead._strip(st,old,row,false)
		old=row
		section.append(Vector2(v[0],v[1]))
		ends[0].append(row[0])
		ends[1].append(row[-1])
	# Close the split lands and pinion window with the same thin section.
	# The last station repeats the first. Keep the axle bore hollow.
	section.resize(section.size()-1)
	var triangles:=Geometry2D.triangulate_polygon(section)
	st.set_smooth_group(-1)
	for side in ends:
		for index in triangles:
			st.add_vertex(side[index]*K.MM)
		triangles.reverse()
	return F.piece(K._finish(st))


# PL 21-77/78 Figs. 65/69 and installed rear view. X, Y from axle,
# and the spotface height above the joint. The catalog gives four
# M10x65 screws and two other part numbers but no reliable hole key.
# Model clearance and visible grip to suit each boss, without assigning
# a thread, exact under-head length or common SKU to the eight sites.
const DIFF_SEATS := {
	-1:[Vector3(259,61,40),Vector3(294,78,31),Vector3(325,120,49),Vector3(378,67,39)],
	1:[Vector3(259,61,40),Vector3(282,75,34),Vector3(325,120,49),Vector3(378,67,39)]}
const DIFF_SHANK := 4.48
const DIFF_HEAD := DIFF_SHANK*1.88


static func diff_seat(v:Vector3,side:int) -> Vector3:
	return DIFF+Vector3(v.x,side*v.y,v.z)


static func diff_cuts() -> Array:
	var cuts:=[]
	for side in [-1,1]:
		for v in DIFF_SEATS[side]:
			var at:=diff_seat(v,side)
			cuts.append([at,Vector3.BACK,5.22,-v.z-19,.1])
			cuts.append([at,Vector3.BACK,9.32,-.02,90])
	return cuts


## PL 21-69/78 Figs. 38, 69, rear three-quarter case photo. The SRT
## blocker straddles the lower lobe, with the short ear on the extension
## side. The height of each stud landing is fitted to the local shell.
const BLOCKER := [Vector3(278,-59,52),Vector3(341,-83,99)]
const MAGNET := DIFF+Vector3(355,-81,-.15)
const MAGNET_POCKET := [MAGNET,Vector3.BACK,11.98,-9.5,1]


static func blocker_tip(at:Vector3) -> Vector3:
	return DIFF+at+Vector3(5.25,0,13.6)


static func _blocker(out:Dictionary,shell:Array) -> void:
	var guard:=[]
	var nuts:=[]
	var z:=Vector3.BACK
	for at:Vector3 in BLOCKER:
		var p:=DIFF+at
		var depth:=36.0 if at.x<300 else 44.0
		shell.append(F.turn([[0,-depth],[11,-depth],[9.8,-2],[9,-.04],
			[3.9,-.04],[3.9,16],[3.3,16.6],[0,16.6]],p,Basis(Vector3.RIGHT,PI/2),28))
		guard.append(_ring(p,z,10.3,4.25,5))
		nuts.append(_ring(p+z*5.04,z,8.8,4.12,1.36))
		nuts.append(F.turn([[4.79,6.4],[7.5,6.4],[7.5,12.99],[6.76,13.6],
			[4.79,13.6],[4.79,6.4]],p,Basis(Vector3.RIGHT,PI/2),6))
	# Pressed diagonal return and reinforcing ribs below the ring.
	_web(guard,[[286.6,-94,259.5,-108,259.5],[291,-98,263,-114,263],
		[307,-118,313,-135,313],[315,-121,323,-142,323],
		[329,-113,323,-143,323],[332.4,-117,306.5,-134,306.5]],2.8)
	_web(guard,[[312,-121,319,-142,319],[315,-101,321,-142,321],
		[329,-101,321,-142,321],[332,-115,315,-139,315]],4.5)
	for x in [314,328]:
		_rib(guard,Vector3(x,-104,325),Vector3(x,-141,325),5,3.8)
	_add(out,"ImpactBlocker",guard,STEEL,REAR*1.19)
	_add(out,"ImpactNuts",nuts,LAND,REAR*1.36)


static func _magnet(out:Dictionary) -> Array:
	# PL 21-70/77 Figs. 40, 64. Collector retained in the stationary
	# case with RTV. Keep the ring opening and the floor of its pocket.
	var z:=Vector3.BACK
	var ring:=F.turn([[5.35,0],[11.1,0],[11.6,.5],[11.6,5.9],
		[11.1,6.4],[5.35,6.4],[5,6],[5,.4],[5.35,0]],MAGNET,Basis(Vector3.RIGHT,-PI/2),40)
	_add(out,"ChipMagnet",[ring],Color("#42464b"),z*.115,.41)
	return F.turn([[0,-9.8],[14,-9.8],[14,.12],[11.92,.12],[11.92,-6.47],[0,-6.47]],
		MAGNET,Basis(Vector3.RIGHT,PI/2),40)


static func _diff(out:Dictionary) -> void:
	var profile := [[247,38],[247,54],[258,60],[275,62],[293,72],[302,87],[312,109],
		[319,115],[335,115],[343,106],[352,77],[372,67],[396,54],[396,38],
		[390,38],[390,50],[370,61],[347,73],[338,105],[335,109],[316,109],
		[307,84],[295,66],[275,56],[259,54],[253,49],[253,38],[247,38]]
	var shell := [_arch(profile,true)]
	var nose := [_arch([[247,38],[247,54],[258,60],[275,62],[293,72],[302,87],
		[312,109],[316,109],[307,84],[295,66],[275,56],[259,54],[253,49],[253,38],[247,38]],false)]
	var bolts := []
	var extension := []
	var seals := []
	# Open pinion window on the front half at the ring. Inboard and
	# outboard axle lands share centres with the Quaife journals.
	var half := [[312,109],[319,115],[335,115],[343,106],[352,77],[372,67],[396,54],[396,38],
		[390,38],[390,50],[370,61],[347,73],[338,105],[335,109],[316,109],[312,109]]
	nose.append(_arch(half,false,0,.83))
	nose.append(_arch(half,false,PI-.83,PI))
	for x in [318,330,340]:
		var r := 114 if x<335 else 110
		shell.append(_arch([[x-2,r-4],[x-2,r+6],[x+2,r+6],[x+2,r-4],[x-2,r-4]],true))
	for sign_y in [-1,1]:
		var edge := [Vector2(248,51),Vector2(285,68),Vector2(303,79),Vector2(313,110),
			Vector2(339,110),Vector2(354,77),Vector2(391,54)]
		var rail := PackedVector2Array()
		for v in edge: rail.append(Vector2(v.x,sign_y*(v.y-4)))
		edge.reverse()
		for v in edge: rail.append(Vector2(v.x,sign_y*(v.y+13)))
		var holes := []
		for v in DIFF_SEATS[sign_y]:
			var c := Vector2(v.x,sign_y*v.y)
			holes.append(K.circle(5.25,c,20))
			var p:=diff_seat(v,sign_y)
			shell.append(_ring(p,-Vector3.BACK,10.45,5.23,v.z,24))
			nose.append(_ring(p-Vector3.BACK*v.z,-Vector3.BACK,10.3,5.23,19,24))
			_bolt(bolts,p,Vector3.BACK,v.z+16.5,DIFF_SHANK)
		var face := BlockHead._drilled(rail,holes,8)
		shell.append(F.piece(face,DIFF+Vector3.BACK*4))
		nose.append(F.piece(face,DIFF-Vector3.BACK*4))
	# Follow the cover meridian into the raised ring. Straight chords
	# leave floating ribs over the narrow shoulders (1000639458).
	for y in [-42,-20,0,20,42]:
		for span in [profile.slice(2,8),profile.slice(8,13)]:
			var stations:=[]
			for v in span:
				var z:=DIFF.z+sqrt(v[1]*v[1]-y*y)
				var depth:=clampf((v[1]-50)*.12,2.2,6.0)
				stations.append([v[0],DIFF.y+y,z-3.0,DIFF.y+y,z+depth])
			_web(shell,stations,3.5)
	_blocker(out,shell)
	# Split seat collars support the two bearing cups all the way to
	# their inner edges (PL 21-69 Fig. 39). Keep the VSS toe clear.
	for collar in [[[251.01,37.15],[251.01,52],[255,54.8],[269.9,46],[269.9,37.15],[251.01,37.15]],
			[[375.06,37.15],[375.06,45],[390,51],[395.98,49],[395.98,37.15],[375.06,37.15]]]:
		shell.append(_arch(collar,true))
		nose.append(_arch(collar,false))
	# Transmission extension and spring-backed radial oil seals.
	extension.append(F.turn([[31.1,193],[39,193],[42,196],[42,204],[37,206],[37,237],[49,239],
		[49,246.96],[37.85,246.96],[37.85,251],[27,251],[27,204],[31.1,204],[31.1,193]],DIFF,RotatingParts.y_to_x(),48))
	# The split cup ends at X396. Beyond it the continuous seal boss
	# wraps the shaft, with a cast root and a turned entry chamfer.
	# Match the seal's 48 sides to avoid an inscribed bore clipping it.
	nose.append(F.turn([[31.08,396],[RETURN_R,396],[50,399],[46,402],
		[44,405],[44,411],[43,412],[32,412],[31.08,411],[31.08,396]],
		DIFF,RotatingParts.y_to_x(),48))
	var extension_bolts := []
	for p in [DIFF+AX*193,DIFF+AX*401]:
		seals.append(F.turn([[20.9,0],[25,0],[25,1],[26,1],[26,0],[30,0],[31,1],[31,10],[25,10],[23,6],[21,9],
			[20,8],[21.6,4],[20.9,0]],p,RotatingParts.y_to_x(),48))
	var shaft_cuts:=[]
	var extension_screw:=Fastener.make(8,1.25,33,7.52,8.0) # 6500511
	for angle in EXTENSION_ANGLES:
		var at:=extension_seat(angle)
		var n:=(at-DIFF-AX*238).normalized()
		shaft_cuts.append([at,AX,4.25,-1,35])
		shaft_cuts.append([at,AX,8.2,-47,.01])
		var half_case:=shell if n.z>0 else nose
		half_case.append(_ring(at+AX*9,AX,9,4.4,25,20))
		extension.append(_ring(at,AX,10,4.4,8.96))
		# Draft the gusset below the spotface. A straight rib across
		# the recess leaves detached slivers after machining.
		var fin:=PackedVector2Array([Vector2(207,36.1),Vector2(238.5,36.1),Vector2(238.5,42.05),
			Vector2(233,41.7),Vector2(214,38.5)])
		extension.append(F.piece(K.extrude(fin,3.8),DIFF,Basis(AX,n,AX.cross(n))))
		extension_bolts.append(Fastener.place(extension_screw,at,-AX))
	_add(out,"DiffCover",[[F.port_shell(Vss.cover(_machine(shell,diff_cuts())),shaft_cuts)]],AL,REAR)
	var drain_cuts := []
	Service.drain_seat(nose,drain_cuts)
	var cradle:=_machine(nose,[MAGNET_POCKET]+drain_cuts+shaft_cuts+diff_cuts())
	_add(out,"DiffCradle",[F.piece(cradle),_magnet(out)],AL,CORE)
	_add(out,"DiffBolts",bolts,STEEL,REAR*1.38)
	_add(out,"Extension",[F.piece(_machine(extension,shaft_cuts))],AL,-AX*.205)
	_add(out,"ExtensionBolts",extension_bolts,STEEL,-AX*.27)
	_add(out,"ExtensionSeal",[seals[0]],POLY,-AX*.31,.04)
	_add(out,"CradleSeal",[seals[1]],POLY,AX*.075,.04)






## Photo 1000639459. Ribbed dark plug on the upper forward shoulder.
static func _bell_cap(out:Dictionary,land:Array) -> void:
	var normal:=Vector3(.67,.64,-.38).normalized()
	var base:=Vector3(287,119,-69)
	var b:=Basis(Quaternion(Vector3.UP,normal))
	land.append(F.turn([[0,-2],[22,-2],[23,0],[22,4],[18,10],[0,10]],base,b))
	var plug:=[F.turn([[0,9.6],[17,9.6],[17,13],[14,15],[0,15]],base,b)]
	for j in 16:
		var turn:=b*Basis(Vector3.UP,j*TAU/16)
		plug.append(F.plate(3,5,.9,2,base+normal*12+turn.z*17,turn))
	plug.append(F.plate(20,2,.8,4,base+normal*15,b))
	_add(out,"BellCap",plug,Color("#45474a"),BELL+normal*.077,.17)


## Bell ID tag in 1000639459 and tag callout 8 in 1000639456.
## A model-only Code 39 symbol (*T850*) avoids inventing a unit serial.
## The backing follows the same two ruled sections as the bell casting.
static func _tag_point(u:float,v:float,ink:bool) -> Vector3:
	var x:=256.5-v
	var radius:=152.0-(x-247)/15.0 if x<262 else 151.0-(x-262)*.2
	var a:=-.548+u/149
	radius+=.67 if ink else .37
	return Vector3(x,cos(a)*radius,sin(a)*radius)*K.MM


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
	for j in 72:
		_tag_strip(backing,j-36,1,-8,8,false)
	var u:=-29.45
	for symbol:int in [0x094,0x016,0x124,0x130,0x034,0x094]:
		for i in 9:
			var width:=1.86 if symbol & (1 << (8-i)) else .62
			if i%2==0: _tag_strip(ink,u,width,-6.5,-.35,true)
			u+=width
		u+=.62
	for p in K.arc_text("T850   DDR   2.4L   TURBO",57,4,3.55).get_faces():
		ink.add_vertex(_tag_point(p.x/K.MM,p.z/K.MM,true))
	_add(out,"BellID",[F.piece(K._finish(backing))],Color("#e1dfd4"),BELL,.02)
	_add(out,"BellIDInk",[F.piece(K._finish(ink))],Color("#373940"),BELL,.04)


static func _fittings(out:Dictionary) -> void:
	out.merge(Vss.build())
	out.merge(Switch.build())
	out["T850FillPlug"]=[Service.fill_plug(),POLY,.045,Service.OUT*.088]
	out["T850DrainPlug"]=[Service.drain_plug(),Color("#a2a7aa"),.78,Vector3.DOWN*.091]
	out["T850DrainSealant"]=[Service.thread_band(),Color("#ac4d35"),.14,Vector3.DOWN*.091]


static func build() -> Dictionary:
	var out := {}
	_bell(out)
	_case(out)
	_end(out)
	_diff(out)
	_fittings(out)
	_identity_tag(out)
	return out
