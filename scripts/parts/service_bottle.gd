## 2004 VIN S engine removal step for recovery hose at coolant outlet connector.
## Factory bottle photos eBay 265829657194 (raised levels, snap lid, vent and
## shield window), CH3014108, Modern Performance 03-05 Coolant Overflow Tank,
## installed refs/00-engine-bay/05,08,09 and the 2004 under-hood drawing (7 Fig. 1,
## engine compartment). Lid, vent hook, shoulders and upper lug are solved in the photos and
## the drawing, within about 10 mm. The depth comes from the drawing and leaves the
## turbocharger heat shields clear. The part below the head cover is hidden in every
## picture and keeps the shape of the loose bottle. It returns coolant as the system cools.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const M = preload("res://scripts/parts/engine_material.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Block = preload("res://scripts/parts/block_head.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CENTER := Vector3(-116,335,393)
const HALF := 76.0
## Yellow snap lid. It lies 28 degrees off level and faces the hood opening.
const CAP := CENTER + Vector3(-58,82,-13.5)
const PORT := CENTER + Vector3(-87,5,-16)
const START := Block.RECOVERY_ROOT-X*3
const PULL := Vector3(-.05,.19,.22)
static var TAG := Basis(X,deg_to_rad(62))

const ROUTE := [Vector3(-271,385.4,-163.8),Vector3(-282,392.5,-167),Vector3(-293.5,408,-163.5),Vector3(-302.5,428,-150),Vector3(-305.4,449,-128.6),
	Vector3(-300.2,475.7,-84.7),Vector3(-285.3,495.4,-32.7),Vector3(-267,501.4,25.6),Vector3(-248.7,483.3,95),Vector3(-242.6,450.8,175),
	Vector3(-233.4,416.1,240),Vector3(-224.5,392,285),Vector3(-213,370,318)]


## Barb of the bottle in the car, and the way it points.
static func seat() -> Vector3:
	return CarFit.BOTTLE*PORT


static func route() -> PackedVector3Array:
	# PL 9-99 step 14 and 9-102 step 30. One reversible hose
	# slips over the rolled lip, leaving the bottle vent open.
	var up:=CarFit.LEVEL.y
	var points:=PackedVector3Array([Block.RECOVERY_ROOT-X*Block.RECOVERY_LENGTH])
	points.append_array(PackedVector3Array(ROUTE))
	points.append(seat()+up*24)
	points.append(seat()+up*11)
	var path:=PackedVector3Array([START])
	path.append_array(K.spline(points,6))
	path.append(seat())
	return path


## The bottle and hose rise ahead of the rear A/C pair.
static func release(t:float) -> float:
	return maxf(t,.014*smoothstep(0,.00016,t))


## First withdraw along the two nonparallel nipples. Apply the small
## change in offset along the span. Both collars retain their own axes.
static func withdrawal(t:float, neck:Vector3) -> Transform3D:
	if t<=0: return Transform3D.IDENTITY
	var free := smoothstep(0,.007,t)
	var aside := smoothstep(.007,.073,t)
	var follow := 1.0-smoothstep(.007,.04,t)
	var start_delta := neck*follow-X*.016*free
	var end_delta := PULL*t*follow+CarFit.LEVEL.y*.023*free
	var span := (seat()-START)*K.MM
	var swivel := Basis(X,Y,Z+(end_delta-start_delta)/span.z)
	var pivot := seat()*K.MM
	var shift := -X*.19*aside+Vector3(-.17,.40,-.06)*smoothstep(.055,.23,t)
	shift.x-=.031*smoothstep(.007,.014,t)
	shift.z-=.06*smoothstep(.014,.06,t)*(1-smoothstep(.09,.2,t))
	# Over the body bracket of the upper torque strut.
	shift.y+=.042*smoothstep(.032,.045,t)*(1-smoothstep(.09,.2,t))
	return Transform3D(swivel,pivot-swivel*pivot+end_delta+shift)


static func _add(parent:Node3D,id:String,parts:Array,color:Color,metal:float,pull:Vector3) -> void:
	var node:=MeshInstance3D.new()
	node.name=id
	node.mesh=K.merge(parts)
	if id=="RecoveryHose":
		# Keep the clip and rolled bead seated on a cylindrical cuff.
		node.mesh=preload("res://scripts/parts/air_separation.gd").over_guard(node.mesh,.268)
	node.material_override=M.make(color,metal,.46)
	node.set_meta("opaque_mat",node.material_override)
	node.set_meta("explode",pull)
	parent.add_child(node)

static func build(parent:Node3D) -> void:
	var plastic:=[]
	var metal:=[]
	var shield:=[]
	# Blow-molded body with radiused shoulders and a narrow flash seam.
	var p:=PackedVector3Array()
	for y in [-68,-66,-61,-52,52,60,65,67]:
		p.append(CENTER+Y*y)
	plastic.append(F.piece(K.sweep(p,[HALF-11,HALF-5,HALF-1,HALF,HALF,HALF-2,HALF-6,HALF-12],
		[29,35,38,39,39,38,34,29],7.0,48,true,null,Z)))
	plastic.append(F.plate(HALF*2+3,130,14,2,CENTER))
	# The upper lug is a tower that runs up to the dash panel.
	var tower:=PackedVector2Array([Vector2(-16,58),Vector2(74,58),Vector2(72,68),Vector2(62,75),Vector2(54,84),Vector2(48,97),
		Vector2(46,112),Vector2(45,124),Vector2(39,133),Vector2(30,137),Vector2(18,137),Vector2(8,133),Vector2(2,124),Vector2(1,111),
		Vector2(-1,96),Vector2(-5,84),Vector2(-10,74)])
	plastic.append(F.piece(K.extrude(tower,20),CENTER+Z*28))
	# Filler neck square to the lid.
	var out:=-TAG.z
	var neck:=Basis(X,out,X.cross(out))
	plastic.append(F.turn([[0,-46],[20,-46],[20,-4],[16,-4],[16,-42],[0,-42]],CAP,neck))
	# Atmospheric vent hooks downward. The separate low barb takes the hose.
	var vent:=PackedVector3Array([CENTER+Vector3(-64,58,20)])
	K.append_bend(vent,CENTER+Vector3(-64,82,20),CENTER+Vector3(-64,97,20),CENTER+Vector3(-79,97,20))
	K.append_bend(vent,CENTER+Vector3(-86,97,20),CENTER+Vector3(-99,97,20),CENTER+Vector3(-99,84,20))
	vent.append(CENTER+Vector3(-99,51,20))
	plastic.append(F.piece(K.tube(vent,6.4,24,false)))
	plastic.append(F.piece(K.tube(vent,4.6,24,false)))
	plastic.append(F.turn([[4.6,-.2],[6.4,-.2],[6.4,.5],[4.6,.5],[4.6,-.2]],vent[-1]))
	var foot:=PORT-Y*49
	plastic.append(F.plate(22,30,7,25,foot+X*9))
	plastic.append(F.turn([[0,-41],[7,-41],[6,-6],[4,-3],[4,10],[4.7,11],[4,14],[3,14],[3,-30],[0,-30]],PORT))
	# Embossed level window faces the engine on the unshielded side.
	var face:=Basis(X,-Z,Y)
	for level in [39,-22]:
		plastic.append(F.plate(38,1.25,.5,2,CENTER+Vector3(-41,level,-39)))
	for row in [["FULL",28,28],["HOT",15,23],["ADD",-33,23]]:
		plastic.append(F.piece(K.arc_text(row[0],row[2],9,0,0,0,0,true),CENTER+Vector3(-41,row[1],-39.36),face))
	for ear in [Vector3(24,121,30),Vector3(-85,-63,32)]:
		var base:Vector3=CENTER+ear
		if ear.y<0: plastic.append(F.piece(K.tube(PackedVector3Array([base,base-ear.normalized()*24]),9.8,24)))
		plastic.append(F.turn([[3.6,-8],[11,-8],[11,8],[3.6,8],[3.6,-8]],base,F.aim(Z)))
		metal.append(F.turn([[0,-15],[6,-15],[6,-9],[0,-9]],base,F.aim(Z),6))
		metal.append(F.turn([[0,-9],[8,-9],[8,-8],[3,-8],[3,13],[0,13]],base,F.aim(Z)))
	_add(parent,"RecoveryBottle",plastic,Color("#e6dfbd"),.01,PULL)
	_add(parent,"RecoveryScrews",metal,Color("#777676"),.78,PULL-Z*.065)
	# Folded heat shield wraps beneath tank and around the turbo side.
	var e:=HALF+1
	var outline:=PackedVector2Array([Vector2(-e,-69),Vector2(e-3,-69),Vector2(e,-64),
		Vector2(e,52),Vector2(e-4,58),Vector2(-4,61),Vector2(-7,58),Vector2(-7,-41),
		Vector2(-10,-44),Vector2(1-e,-44)])
	shield.append(K.plate(outline,1.6,Transform3D(Basis.IDENTITY,CENTER-Z*40)))
	shield.append(F.plate(80,125,5,1.7,CENTER+Vector3(e,-6,0),Basis(Y,PI*.5)))
	shield.append(F.plate(HALF*2,79,6,1.7,CENTER-Y*68.7,Basis(X,PI*.5)))
	shield.append(F.plate(79,25,4,1.7,CENTER+Vector3(1-e,-56,0),Basis(Y,PI*.5)))
	shield.append(F.piece(K.frame_plate(K.rounded_rect(22,26,5),K.circle(6,Vector2(1,0),28),2.2),CENTER+Vector3(e+9,18,10)))
	for x in [-48,48]:
		shield.append(F.turn([[0,-2],[4,-2],[4,0],[0,0]],CENTER+Vector3(x,-69,0)))
	_add(parent,"RecoveryShield",shield,Color("#bdbebc"),.77,PULL+Vector3(.12,0,-.1))
	# One yellow moulding: a square flap with two cut corners over a round snap rim.
	var cap:=[F.turn([[0,-1],[23,-1],[23,-9],[20.6,-9],[20.6,-3],[0,-3]],CAP,neck)]
	cap.append(K.plate(PackedVector2Array([Vector2(-30,32.5),Vector2(30,32.5),Vector2(32,30),Vector2(32,-17),
		Vector2(18,-32.5),Vector2(-18,-32.5),Vector2(-32,-17),Vector2(-32,30)]),2,Transform3D(TAG,CAP)))
	var ink:=[]
	var face_up:=TAG*Basis(X,-PI*.5)
	for row in [["CAUTION",19,28],["SPECIAL ENGINE",8,54],["COOLANT ONLY",-1,50],["SEE OWNERS MANUAL",-15,52]]:
		ink.append(F.piece(K.arc_text(row[0],row[2],3.9,row[1]),CAP-TAG.z*1.15,face_up))
	_add(parent,"RecoveryCap",cap,Color("#ffcc14"),.02,PULL+Y*.08)
	_add(parent,"RecoveryCapPrint",ink,Color("#272621"),0,PULL+Y*.08)
	var path:=route()
	var bore:=PackedFloat32Array()
	bore.resize(path.size())
	bore.fill(4.15)
	# Seat the rubber around both retaining beads.
	bore[0]=5.45
	bore[1]=5.45
	bore[-1]=5.85
	bore[-2]=5.85
	bore[-3]=5.55
	var liner:=[F.piece(K.tube(path,7.2,28,false)),F.piece(K.tube(path,bore,28,false))]
	var clips:=[]
	for i in [0,-1]:
		var axis:=-X if i==0 else CarFit.LEVEL.y
		var base:=path[i]
		var basis:=Basis(Quaternion(Y,axis))
		liner.append(F.turn([[bore[i],0],[7.2,0],[7.2,.4],[bore[i],.4],[bore[i],0]],base,basis,28))
		clips.append(F.turn([[7.3,2],[7.9,2],[7.9,7],[7.3,7],[7.3,2]],base,basis))
		for s in [-1,1]:
			clips.append(F.plate(1.2,5,.3,5,base+axis*4.5+basis.x*s*1.8-basis.z*9.6,basis))
	var pull:=Vector3(-.22,.05,0)
	_add(parent,"RecoveryHose",liner,Color("#242428"),0,pull)
	_add(parent,"RecoveryClips",clips,Color("#9f9d97"),.75,pull)
