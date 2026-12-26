## 2004 VIN S engine removal step for recovery hose at coolant outlet connector.
## Factory bottle photos eBay 265829657194 (raised levels, snap lid, vent and
## shield window), CH3014108, Modern Performance 03-05 Coolant Overflow Tank,
## installed refs/00-engine-bay/03,05,08,10. Contours and line bends are
## photo fits in build mm. This line returns coolant as the system cools.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const M = preload("res://scripts/parts/engine_material.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Block = preload("res://scripts/parts/block_head.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CENTER := Vector3(-116,335,393)
const CAP := CENTER + Vector3(-32,120,0)
const PORT := CENTER + Vector3(-73,5,-16)
const START := Block.RECOVERY_ROOT-X*3
const PULL := Vector3(-.05,.19,.22)

static func route() -> PackedVector3Array:
	# PL 9-99 step 14 and 9-102 step 30. One reversible hose
	# slips over the rolled lip, leaving the bottle vent open.
	var tip := Block.RECOVERY_ROOT-X*Block.RECOVERY_LENGTH
	var path := PackedVector3Array([START,tip-X*4])
	K.append_bend(path,path[-1]-X*59,Vector3(-366,350,-135),Vector3(-366,350,-65))
	K.append_bend(path,Vector3(-366,350,105),Vector3(-355,355,314),Vector3(-276,362,364))
	K.append_bend(path,Vector3(-243,365,370),PORT+Y*56,PORT+Y*20)
	path.append(PORT+Y*10)
	path.append(PORT)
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
	var end_delta := PULL*t*follow+Y*.023*free
	var span := (PORT-START)*K.MM
	var swivel := Basis(X,Y,Z+(end_delta-start_delta)/span.z)
	var pivot := PORT*K.MM
	var shift := -X*.19*aside+Vector3(-.17,.40,-.06)*smoothstep(.055,.23,t)
	shift.x-=.031*smoothstep(.007,.014,t)
	shift.z-=.06*smoothstep(.014,.06,t)*(1-smoothstep(.09,.2,t))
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
	plastic.append(F.piece(K.sweep(p,[51,57,61,62,62,60,56,50],
		[29,35,38,39,39,38,34,29],7.0,48,true,null,Z)))
	plastic.append(F.plate(127,130,14,2,CENTER))
	plastic.append(F.turn([[0,-63],[16,-63],[14,-49],[14,-6],[16,-5],[16,0],[12,0],[12,-53],[0,-53]],CAP))
	# Atmospheric vent hooks downward. The separate low barb takes the hose.
	var vent:=PackedVector3Array([CAP+Vector3(-12,-39,0)])
	K.append_bend(vent,CAP+Vector3(-32,-39,0),CAP+Vector3(-20,-18,0),CAP+Vector3(-35,-18,0))
	K.append_bend(vent,vent[-1]-X*8,CAP+Vector3(-44,-24,0),CAP+Vector3(-44,-32,0))
	vent.append(CAP+Vector3(-44,-56,0))
	plastic.append(F.piece(K.tube(vent,6.4,24,false)))
	plastic.append(F.piece(K.tube(vent,4.6,24,false)))
	plastic.append(F.turn([[4.6,-.2],[6.4,-.2],[6.4,.5],[4.6,.5],[4.6,-.2]],vent[-1]))
	var foot:=PORT-Y*49
	plastic.append(F.plate(22,30,7,25,foot+X*9))
	plastic.append(F.turn([[0,-41],[7,-41],[6,-6],[4,-3],[4,10],[4.7,11],[4,14],[3,14],[3,-30],[0,-30]],PORT))
	# Embossed level window faces the engine on the unshielded side.
	var face:=Basis(X,-Z,Y)
	for level in [39,-22]:
		plastic.append(F.plate(38,1.25,.5,2,CENTER+Vector3(-31,level,-39)))
	for row in [["FULL",28,28],["HOT",15,23],["ADD",-33,23]]:
		plastic.append(F.piece(K.arc_text(row[0],row[2],9,0,0,0,0,true),CENTER+Vector3(-31,row[1],-39.36),face))
	for ear in [Vector3(22,76,32),Vector3(-71,-63,32)]:
		var base:Vector3=CENTER+ear
		plastic.append(F.piece(K.tube(PackedVector3Array([base,base-ear.normalized()*24]),9.8,24)))
		plastic.append(F.turn([[3.6,-8],[11,-8],[11,8],[3.6,8],[3.6,-8]],base,F.aim(Z)))
		metal.append(F.turn([[0,-15],[6,-15],[6,-9],[0,-9]],base,F.aim(Z),6))
		metal.append(F.turn([[0,-9],[8,-9],[8,-8],[3,-8],[3,13],[0,13]],base,F.aim(Z)))
	_add(parent,"RecoveryBottle",plastic,Color("#e6dfbd"),.01,PULL)
	_add(parent,"RecoveryScrews",metal,Color("#777676"),.78,PULL-Z*.065)
	# Folded heat shield wraps beneath tank and around the turbo side.
	var outline:=PackedVector2Array([Vector2(-63,-69),Vector2(60,-69),Vector2(63,-64),
		Vector2(63,52),Vector2(59,58),Vector2(-4,61),Vector2(-7,58),Vector2(-7,-41),
		Vector2(-10,-44),Vector2(-62,-44)])
	shield.append(K.plate(outline,1.6,Transform3D(Basis.IDENTITY,CENTER-Z*40)))
	shield.append(F.plate(80,125,5,1.7,CENTER+Vector3(63,-6,0),Basis(Y,PI*.5)))
	shield.append(F.plate(124,79,6,1.7,CENTER-Y*68.7,Basis(X,PI*.5)))
	shield.append(F.plate(79,25,4,1.7,CENTER+Vector3(-62,-56,0),Basis(Y,PI*.5)))
	shield.append(F.piece(K.frame_plate(K.rounded_rect(22,26,5),K.circle(6,Vector2(1,0),28),2.2),CENTER+Vector3(72,18,10)))
	for x in [-48,48]:
		shield.append(F.turn([[0,-2],[4,-2],[4,0],[0,0]],CENTER+Vector3(x,-69,0)))
	_add(parent,"RecoveryShield",shield,Color("#bdbebc"),.77,PULL+Vector3(.12,0,-.1))
	var cap:=[F.turn([[0,1],[17,1],[17,-5],[19,-5],[20,1],[18,4],[0,4]],CAP),
		F.turn([[14,-12],[21,-12],[21,-10],[14,-10],[14,-12]],CAP),
		F.plate(10,20,2,2,CAP+Vector3(0,-4,20))]
	cap.append(K.plate(PackedVector2Array([Vector2(-23,17),Vector2(23,17),Vector2(23,-4),
		Vector2(10,-16),Vector2(-10,-16),Vector2(-23,-4)]),2,Transform3D(Basis(X,PI*.5),CAP+Y*4)))
	var ink:=[]
	for row in [["CAUTION",12,20],["SPECIAL ENGINE",6,39],["COOLANT ONLY",0,36],["SEE OWNERS MANUAL",-6,34]]:
		ink.append(F.piece(K.arc_text(row[0],row[2],3.3,row[1]),CAP+Y*5.12))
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
	var liner:=[F.piece(K.tube(path,6.6,28,false)),F.piece(K.tube(path,bore,28,false))]
	var clips:=[]
	for i in [0,-1]:
		var axis:=-X if i==0 else Y
		var base:=path[i]
		var basis:=Basis(Quaternion(Y,axis))
		liner.append(F.turn([[bore[i],0],[6.6,0],[6.6,.4],[bore[i],.4],[bore[i],0]],base,basis,28))
		clips.append(F.turn([[6.7,2],[7.3,2],[7.3,7],[6.7,7],[6.7,2]],base,basis))
		for s in [-1,1]:
			clips.append(F.plate(1.2,5,.3,5,base+axis*4.5+basis.x*s*1.8-Z*9,basis))
	var pull:=Vector3(-.22,.05,0)
	_add(parent,"RecoveryHose",liner,Color("#242428"),0,pull)
	_add(parent,"RecoveryClips",clips,Color("#9f9d97"),.75,pull)
