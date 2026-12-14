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
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CENTER := Vector3(0,Q.C.y,Q.C.z)
const STATION := -126.0
const COUPLING := -148.0
const STUB := -192.0
const TIP := 312.25
const PULL := -X*.14
const STEEL := Color("#9da4a8")
const HARD := Color("#606367")
const IDLER := Color("#bfc1bd")
const BALL_PCD := 48.5
const BALL_DIA := 8.0
# Pure rolling with a stationary outer race and zero contact angle.
const CAGE_RATE := .5*(1.0-BALL_DIA/BALL_PCD)
const EARS := [Vector2(-23,39),Vector2(23,39)]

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

static func _turn(profile:Array,station:=0.0) -> Array:
	return F.turn(profile,X*station,Q.AX,64)

static func _shaft(parent:Node3D) -> void:
	# The bearing shoulder holds the shaft axially. Only the outboard
	# coupling carries a service clip. The inboard stub enters Sun-1.
	var shaft := [_turn([[0,STUB],[13.5,STUB],[14.65,-190.5],[14.65,-189.0],
		[13.45,-188.8],[13.45,-186.25],[14.65,-186.05],[14.65,-185],[0,-185]]),
		_turn([[0,-151],[14.65,-151],[14.65,-149.6],[16.1,-149],[16.1,-146],
		[17.5,-144],[17.5,-119],[19.6,-119],[19.6,-115],[20.9,-112],
		[20.9,95],[20.3,98],[20.3,109],[19.7,110],[19.7,113],[18.1,116],
		[18.1,136],[16.1,138],[16.1,165],[19.9,168],[19.9,213],
		[16.1,218],[16.1,244],[15.9,246],[15.9,282],[12.7,285],[0,285]])]
	_part(parent,"IntermediateShaft",shaft,Color("#878987"),PULL,1)
	var profile := PackedVector2Array()
	for j in 128:
		# Retain flank clearance as well as radial clearance after Godot
		# quantizes the contact mesh, especially at the spline shoulders.
		var angle := (j+(.08 if j%4<2 else -.08))*TAU/128
		profile.append(Vector2.from_angle(angle)*(16.0 if j%4 in [1,2] else 14.65))
	var splines := [F.piece(K.extrude(profile,34),X*(-168),Q.FACE),
		F.piece(K.extrude(Q.side_profile(true),TIP-285),X*((TIP+285)*.5),Q.FACE)]
	_part(parent,"IntermediateSplines",splines,STEEL,PULL,1)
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
	_part(parent,"CarrierSeals",seals,Color("#202228"),PULL,0,.08)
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

static func _bolt(p:Vector3,b:Basis,r:float,length:float) -> Array:
	# Nominal length measured from the head's clamping face.
	return [F.turn([[0,-length],[r-.7,-length],[r,1-length],[r,0],[2.15*r,0],
		[2.15*r,1.2],[2*r,1.6],[0,1.6]],p,b,24),
		F.turn([[0,1.6],[1.85*r,1.6],[1.85*r,r+1.4],[1.64*r,r+2.1],[0,r+2.1]],p,b,6)]

static func _housing(parent:Node3D) -> void:
	# Dark carrier with two slotted steel sleeves above
	# the bearing. The shallow seats follow the OEM-style MP face photo.
	var rim := K.circle(39,Vector2.ZERO,36,PI,TAU)
	rim.append_array(K.circle(3,Vector2(40,53),5,0,PI*.5))
	rim.append_array(K.circle(3,Vector2(-40,53),5,PI*.5,PI))
	var bores := [K.circle(31.1,Vector2.ZERO,64)]
	var sleeves := []
	var bolts := []
	for center:Vector2 in EARS:
		bores.append(K.circle(10.6,center))
		var p := X*STATION+Y*center.y-Z*center.x
		sleeves.append(F.piece(BlockHead._drilled(K.circle(10.5),[K.rounded_rect(12.5,9,4.45)],9),p-X*.5,Q.FACE))
		bolts.append_array(_bolt(p-X*5,Basis(Z,PI*.5),4,20))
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

## Cast bridge in Fig 2. The pair of M10 axes is normal to the rear
## block face. The smaller pair points along the shaft into the lower foot.
static func _support(parent:Node3D) -> void:
	var body := []
	var bolts := []
	var rear := Basis(X,PI*.5)
	var mount := -86.0
	var foot := -122.0
	# Narrow annular feet meet the two different depths of the model's
	# rear casting. The back of the web clears the raised parting ribs.
	var mains := [Vector3(-98,67,-5.45),Vector3(-30,67,-7.0)]
	for p in mains:
		var seat := Vector3(p.x,p.y,mount)
		body.append(F.turn([[5.3,p.z],[7.9,p.z],[7.9,-2.5],[11.6,-2.5],[12.1,0],
			[12,13],[10.6,14],[5.3,14],[5.3,p.z]],seat,rear))
		bolts.append_array(_bolt(seat+Z*14,rear,5,25))
	var back := [K.circle(5.35,Vector2(-34,0)),K.circle(5.35,Vector2(34,0))]
	body.append(F.piece(BlockHead._drilled(K.rounded_rect(92,31,11),back,8),Vector3(-64,67,mount+4)))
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
	# Sections run from the block across the bolt recess to the foot.
	for row in [[-81,-113,-42,82.5,53],[-72,-114,-49,83,51],[-58,-115,-61,82,50],
		[-48,-114,-69,80,49],[-34,-116,-78,75,46],[-19,-119,-86,68,45],
		[0,-121,-94,62,45],[21,-121,-101,57,45],[30,-120,-106,54,46]]:
		var u:float=row[1]
		var v:float=row[2]
		var h:float=row[3]
		var d:float=row[4]
		var point := PackedVector3Array()
		for xy in [Vector2(u,d),Vector2(u,h-4),Vector2(u+1,h-1),Vector2(u+4,h),
			Vector2(v-3,h),Vector2(v,h-2),Vector2(v,d),Vector2(v-4,d),
			Vector2(v-4,h-4),Vector2(u+5,h-4),Vector2(u+5,d)]:
			point.append(Vector3(xy.x,xy.y,row[0]))
		if not previous.is_empty(): BlockHead._strip(shell,previous,point)
		if row[0]==-81 or row[0]==30:
			var ring := PackedVector2Array()
			for p in point: ring.append(Vector2(p.x,p.y))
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
