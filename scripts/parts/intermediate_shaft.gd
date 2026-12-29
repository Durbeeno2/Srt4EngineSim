## EDV/DDR right intermediate drive, PL/SRT-4 3-8 Fig 17 and 3-21 Figs 1–2.
## Mopar 5037341AA shaft, catalog front-drive plate items 9–12, bracket
## photo eBay 314170752342, Modern Performance OEM-style support views 5/6
## and MP's SRT-4 intermediate shaft bolt guide. Profile stations, casting
## dimensions and bearing internals are scaled fits, not production drawings.
## Coordinates are mm from the T850 axle line. X increases into the box.
extends RefCounted

const Q = preload("res://scripts/parts/t850_quaife.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Vss = preload("res://scripts/parts/t850_vss.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const Fit = preload("res://scripts/parts/t850_fit.gd")
static var CENTER := Fit.axis(Vector3(0,Q.C.y,Q.C.z))
const STATION := -126.0
const COUPLING := -148.0
const STUB := -192.0
const TIP := 296.3
# Inside the extension housing the stations follow PL 21-53 Fig. 1.
const SPLINE := 269.0
const PULL := -X*.14
const STEEL := Color("#9da4a8")
const HARD := Color("#606367")
const IDLER := Color("#bfc1bd")
const BALL_PCD := 48.5
const BALL_DIA := 8.0
# Pure rolling with a stationary outer race and zero contact angle.
const CAGE_RATE := .5*(1.0-BALL_DIA/BALL_PCD)
const EARS := [Vector2(-23,39),Vector2(23,39)]
# Registered rear spotfaces in the block frame. PL 3-8 Fig. 17 and
# 3-21 Figs. 1–2 show the timing-end screw higher than the inner one.
const BLOCK_PADS := [Vector3(-112.7,56.7,103.05),Vector3(-8.6,15.0,125.7)]
const PAD_GRIP := 11.0
const PAD_HEAD := 7.1
# Height of the bearing land over the lowest station of the roof.
const RISE := 8.3

static func _part(parent:Node3D,id:String,parts:Array,tint:Color,travel:=PULL,rate:=0.0,metal:=.7) -> void:
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = K.merge(parts)
	mi.position = CENTER*K.MM
	mi.material_override = EngineMaterial.make(tint,metal,.43)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("opaque_mat",mi.material_override)
	mi.set_meta("explode",travel)
	if rate>0:
		mi.set_meta("axle_side","right")
		mi.set_meta("axle_rate",rate)
	parent.add_child(mi)

# Station read from the gearbox drawing, along the crankshaft.
static func _in(x:float) -> float:
	return Fit.station(x)

static func _turn(profile:Array,station:=0.0) -> Array:
	return F.turn(profile,X*station,Q.AX,64)

static func _shaft(parent:Node3D) -> void:
	# The bearing shoulder holds the shaft axially. Only the outboard
	# coupling carries a service clip. The inboard stub enters Sun-1.
	var shaft := [_turn([[0,STUB],[13.5,STUB],[14.65,-190.5],[14.65,-189.0],
		[13.45,-188.8],[13.45,-186.25],[14.65,-186.05],[14.65,-185],[0,-185]]),
		_turn([[0,-151],[14.65,-151],[14.65,-149.6],[16.1,-149],[16.1,-146],
		[17.5,-144],[17.5,-119],[19.6,-119],[19.6,-115],[20.9,-112],
		[20.9,_in(95)],[20.3,_in(98)],[20.3,_in(109)],[19.9,_in(112)],[19.9,_in(130.2)],[17.95,_in(131.6)],
		[17.95,_in(156.6)],[14.8,_in(157.6)],[14.8,_in(174.6)],[14.5,_in(176.5)],[14.5,SPLINE-1],[12.7,SPLINE],[0,SPLINE]])]
	_part(parent,"IntermediateShaft",shaft,Color("#878987"),PULL,1)
	var profile := PackedVector2Array()
	for j in 128:
		# Retain flank clearance as well as radial clearance after Godot
		# quantizes the contact mesh, especially at the spline shoulders.
		var angle := (j+(.08 if j%4<2 else -.08))*TAU/128
		profile.append(Vector2.from_angle(angle)*(16.0 if j%4 in [1,2] else 14.65))
	var splines := [F.piece(K.extrude(profile,34),X*(-168),Q.FACE),
		F.piece(K.extrude(Q.side_profile(true),TIP-SPLINE),X*((TIP+SPLINE)*.5),Q.FACE)]
	_part(parent,"IntermediateSplines",splines,STEEL,PULL,1)
	# Speed sensor gear beside the bearing neck of the extension housing.
	_part(parent,"SpeedDrive",[[Vss.drive(),Transform3D(Basis(),-CENTER*K.MM)*Fit.frame()]],STEEL,PULL,1)
	var arc := PackedVector3Array()
	for j in 50:
		arc.append(X*(-187.5)+Y.rotated(X,.13+j*(TAU-.26)/49)*14.69)
	_part(parent,"IntermediateClip",[F.piece(K.tube(arc,1.19,10))],Color("#a07365"),PULL-X*.019,1)
	var shield := [_turn([[17.52,-143],[19,-143],[20,-141],[28,-138],[31,-138],
		[33,-137],[33,-134.5],[32,-134.5],[32,-136.3],[28,-136.3],[19,-139.4],
		[19,-133],[17.52,-133],[17.52,-143]])]
	_part(parent,"IntermediateSlinger",shield,HARD,PULL-X*.013,1)

## Sealed radial bearing represented with concentric grooves and a stamped
## cage. This cutaway is for inspection. The FSM services shaft and bearing
## as a single assembly. The race diameters and ball count are illustrative.
static func _bearing(parent:Node3D) -> void:
	var inner := [[17.51,-6.5],[18,-7],[21.5,-7],[21.8,-6.7],[21.8,-3.3]]
	var outer := [[31,-6.5],[30.5,-7],[27.1,-7],[26.7,-6.7],[26.7,-3.3]]
	for i in 17:
		var theta := (i-8)*.11
		var x := 4.12*sin(theta)
		inner.append([BALL_PCD*.5-4.12*cos(theta),x])
		outer.append([BALL_PCD*.5+4.12*cos(theta),x])
	inner.append_array([[21.8,3.3],[21.8,6.7],[21.5,7],[18,7],[17.51,6.5],[17.51,-6.5]])
	outer.append_array([[26.7,3.3],[26.7,6.7],[27.1,7],[30.5,7],[31,6.5],[31,-6.5]])
	_part(parent,"CarrierBearingInner",[_turn(inner,STATION)],STEEL,PULL,1)
	_part(parent,"CarrierBearingOuter",[_turn(outer,STATION)],IDLER)
	var seals := []
	var cage := []
	for side in [-1,1]:
		seals.append(_turn([[21.86,5.4*side],[26.65,5.4*side],[26.65,6.55*side],
			[26,6.55*side],[25.8,6.35*side],[22.5,6.35*side],[21.86,6.55*side],[21.86,5.4*side]],STATION))
		cage.append(_turn([[23,4.18*side],[25.5,4.18*side],[25.5,4.7*side],[23,4.7*side],[23,4.18*side]],STATION))
	_part(parent,"CarrierSeals",[seals[0]],Color("#202228"),PULL,0,.08)
	_part(parent,"CarrierSealInboard",[seals[1]],Color("#202228"),PULL,0,.08)
	var balls := []
	var sphere := []
	for i in 11: sphere.append([BALL_DIA*.5*sin(PI*i/10),-BALL_DIA*.5*cos(PI*i/10)])
	for j in 12:
		var spoke := Y.rotated(X,j*TAU/12)
		balls.append(F.turn(sphere,X*STATION+spoke*BALL_PCD*.5,Q.AX,16))
		var web := X*STATION+spoke.rotated(X,PI/12)*BALL_PCD*.5
		cage.append(F.turn([[0,-4.5],[1.62,-4.5],[1.62,4.5],[0,4.5]],web,Q.AX,12))
	_part(parent,"CarrierBalls",balls,IDLER,PULL,CAGE_RATE,.84)
	_part(parent,"CarrierCage",cage,Color("#958464"),PULL,CAGE_RATE)

static func _housing(parent:Node3D) -> void:
	# Dark carrier with two slotted steel sleeves above
	# the bearing. The shallow seats follow the OEM-style MP face photo.
	var rim := K.circle(39,Vector2.ZERO,36,PI,TAU)
	rim.append_array(K.circle(3,Vector2(40,53),5,0,PI*.5))
	rim.append_array(K.circle(3,Vector2(-40,53),5,PI*.5,PI))
	var bores := [K.circle(31.1,Vector2.ZERO,64)]
	var sleeves := []
	var bolts := []
	var screw := Bolt.make(8,1.25,20,6.1,8.6)
	for center:Vector2 in EARS:
		bores.append(K.circle(10.6,center))
		var p := X*STATION+Y*center.y-Z*center.x
		sleeves.append(F.piece(BlockHead._drilled(K.circle(10.5),[K.rounded_rect(12.5,9,4.45)],9),p-X*.5,Q.FACE))
		bolts.append(Bolt.place(screw,p-X*5,-X))
	var frame := [F.piece(BlockHead._drilled(rim,bores,6),X*STATION,Q.FACE),
		_turn([[31.06,-7],[33,-7],[33.8,-6],[34,-4],[34.5,-3],[34.5,3],
			[34.2,4],[34.5,7],[34.5,10],[34,11],[33,11],[31.06,8],[31.06,-7]],STATION)]
	# Pressed lip around the lower perimeter returns into the sides.
	for side in [-1,1]:
		var edge := K.circle(37,Vector2.ZERO,38,PI,TAU)
		edge.insert(0,Vector2(-40,53))
		edge.append(Vector2(40,53))
		var path := PackedVector3Array()
		for q in edge: path.append(X*(STATION+side*2.9)+Y*q.y-Z*q.x)
		frame.append(F.piece(K.tube(path,.93,8)))
	_part(parent,"CarrierHousing",frame,Color("#363738"),PULL,0,.18)
	_part(parent,"CarrierSleeves",sleeves,Color("#7d7569"))
	_part(parent,"CarrierBolts",bolts,STEEL,PULL-X*.031)

## The roof twists between the inclined mounting flange and horizontal
## bearing land. Split both skins across their span to follow the twist
## while retaining distinct normals at the cast edge breaks.
static func _roof_span(st:SurfaceTool,a:PackedVector3Array,b:PackedVector3Array,solid:bool) -> void:
	var count := 8 if solid else a.size()
	for i in count:
		var next := (i+1)%count
		var skin := i==3 or i==9
		st.set_smooth_group(i if skin else -1)
		var n := 16 if skin else 1
		var prev_a := a[i]
		var prev_b := b[i]
		for j in range(1,n+1):
			var t := float(j)/n
			var end_a := a[i].lerp(a[next],t)
			var end_b := b[i].lerp(b[next],t)
			for p in [prev_a,prev_b,end_b,prev_a,end_b,end_a]:
				st.add_vertex(p*K.MM)
			prev_a = end_a
			prev_b = end_b

## Cast bridge in Fig 2. The pair of M10 axes is normal to the rear
## block face. The smaller pair points along the shaft into the lower foot.
static func _support(parent:Node3D) -> void:
	var body := []
	var bolts := []
	var rear := Basis(X,PI*.5)
	var foot := -122.0
	var screw := Bolt.make(10,1.5,25,PAD_HEAD,10.6)
	for p in BLOCK_PADS:
		var seat:Vector3 = p-CENTER
		body.append(F.turn([[5.3,0],[10.7,0],[11.4,1],[12.6,3],[12.6,8.5],
			[11.6,10],[11.4,PAD_GRIP],[5.3,PAD_GRIP],[5.3,0]],seat,rear,40))
		bolts.append(Bolt.place(screw,seat+Z*PAD_GRIP,Z))
	var holes := []
	for q in EARS:
		var at := Vector3(foot,q.y,-q.x)
		body.append(F.turn([[4.15,0],[9,0],[10.2,2],[10.2,16],[9.5,18],[4.15,18],[4.15,0]],at,Q.AX))
		holes.append(K.circle(4.1,Vector2(q.x,-4)))
	var land := K.rounded_rect(67,24,7)
	for i in land.size():
		if land[i].y<0: land[i].y+=3.7
	# Bridge above the bearing. The two ears descend beside the outer race.
	body.append(F.piece(BlockHead._drilled(land,holes,8),Vector3(foot+5,43,0),Q.FACE))
	# Swept roof of the casting, rising at the block. Two deep ribs
	# return to the block from the through-bored foot, open underneath.
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	shell.set_smooth_group(-1)
	var previous := PackedVector3Array()
	# Paired edge stations in block mm. The two legs start at different
	# heights and depths, then return behind the two machined M8 lands.
	# Keep the M10 heads and their straight withdrawal paths unobstructed.
	# The rear end rises to the land above the bearing.
	for row in [
		[-104,65,106,45, -17,27,129,6],
		[-104,65,112,45, -17,27,135,6],
		[-100,64,114,43, -22,27,137,5],
		[-99,59,122,34, -33,26,145,4],
		[-99,47,135,22, -51,25,157,3],
		[-101,37,145,14, -65,24,166,3],
		[-109,27,155,8, -76,22,178,3],
		[-117,19,167,5, -86,19,193,3],
		[-121,15,178,4, -93,16,211,3],
		[-121,13,210,4, -101,13,226,3],
		[-120,12,235,4, -106,12,235,4]]:
		row=row.duplicate()
		for i in [1,3]: row[i]+=RISE*smoothstep(118.0,198.0,row[2])
		for i in [5,7]: row[i]+=RISE*smoothstep(134.0,205.0,row[6])
		var last:bool=row[2]==235
		# The outer end follows the axle line, the feet stay on the block.
		for i in [2,6]: row[i]+=(CENTER.z-205.0)*smoothstep(130.0,200.0,row[i])
		var u := Vector3(row[0],row[1],row[2])
		var v := Vector3(row[4],row[5],row[6])
		var along := (v-u).normalized()
		var left := Vector3(u.x,row[3],u.z)
		var right := Vector3(v.x,row[7],v.z)
		var wall := (right-left).normalized()*4
		var point := PackedVector3Array()
		for p in [left,u-Y*3,u+along-Y,u+along*3,
			v-along*3,v-along-Y,v-Y*3,right,right-wall,
			v-along*4-Y*4,u+along*4-Y*4,left+wall]:
			point.append(p-CENTER)
		if not previous.is_empty(): _roof_span(shell,previous,point,row[2]==112)
		if row[2]==112:
			# Solid back rib between the two machined lands. The roof is
			# open underneath from this rib to the horizontal carrier foot.
			shell.set_smooth_group(-1)
			for j in [11,10,9,11,9,8]: shell.add_vertex(point[j]*K.MM)
		if row[2]==106 or last:
			var ring := PackedVector2Array()
			for j in (8 if row[2]==106 else point.size()):
				ring.append(Vector2(point[j].x,point[j].y))
			if last:
				point.reverse()
				ring.reverse()
			for k in Geometry2D.triangulate_polygon(ring): shell.add_vertex(K.MM*point[k])
		previous=point
	body.append(F.piece(K._finish(shell)))
	_part(parent,"CarrierSupport",body,Color("#a1a09b"),Z*.11,0,.56)
	_part(parent,"CarrierSupportBolts",bolts,STEEL,Z*.157)

static func build(parent:Node3D) -> void:
	_shaft(parent)
	_bearing(parent)
	_housing(parent)
	_support(parent)
