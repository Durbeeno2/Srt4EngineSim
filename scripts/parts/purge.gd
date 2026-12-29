## PL 2004 VIN S Fig. 27 (810a8645), mounting views 8107b412 and 8107b3a4.
## The #3 reference tee is downstream of the blade. Two checks isolate
## manifold vacuum from the compressor-driven ejector during boost.
## Green collars and quick coupling from the 2004 loose harness (hose0/7).
extends RefCounted

const I = preload("res://scripts/parts/induction.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
## The purge group hangs in its hoses at the rear mouth of the vacuum conduit, behind the
## intake pipe. The parts, their order and their joints follow the harness drawing and
## Fig. 27. No photo shows them in place, so these positions are estimates (level frame).
const EJECTOR := Vector3(297,254,260)
const TEE := Vector3(354,254,260)
const FEED_TEE := Vector3(297,254,296)
## Throttle side: the hose stands up from the tap and ends in a tee, one arm up behind the
## intake pipe, one toward the middle of the engine. Two bay photos, about 5 mm (engine frame).
const THROTTLE_TEE := Vector3(295.5,209,-200)
const UP_ARM := Vector3(-.15,.86,.5)
const SIDE_ARM := Vector3(-.93,.27,-.1)
const ARM := 13.0
const PPS := Vector3(427,-64,415)
const VAC := PPS+Vector3(0,-13,-22)
const CAN := PPS+Vector3(0,-27,-22)
const PLUG := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const INK := Color("#202327")
const HOSE := Color("#343639")
const WITHDRAW := Vector3.FORWARD*.032
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK


## Tip of the vacuum nipple on the throttle body and the way it points, level frame.
static func tap() -> Array:
	var frame := I.tb_frame()
	var level := CarFit.LEVEL.transposed()
	return [level*(I.TB_FACE+frame*(I.TB_TAP+Y*I.TAKEOFF_LENGTH)),level*frame.y]


static func tee() -> Vector3:
	return CarFit.LEVEL.transposed()*THROTTLE_TEE


## Individual runs in the direction of flow, except the two that breathe both ways: those
## start at the throttle side.
static func routes() -> Dictionary:
	return {"PurgeReference":Loom.path("PurgeReference"),"PurgeTrunk":Loom.path("PurgeTrunk"),
		"PurgeSuction":PackedVector3Array([CarFit.LEVEL*TEE,CarFit.LEVEL*(EJECTOR+X*30),CarFit.LEVEL*EJECTOR]),
		"EjectorFeed":Line.flip(Loom.path("EjectorFeed")),"EjectorReturn":Line.flip(Loom.path("EjectorReturn"))}


static func _axis(axis:Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP,axis))


static func _tube(points:PackedVector3Array,r:float) -> Array:
	return F.piece(K.tube(points,r,16,false))


static func _sleeve(p:Vector3,axis:Vector3,r:float,length:float) -> Array:
	return F.turn([[r*.61,0],[r*.92,0],[r,.65],[r,length-1.6],[r*1.08,length-1.3],
		[r*1.08,length-.42],[r,length],[r*.61,length],[r*.61,0]],p,_axis(axis),20)


static func _place(out:Dictionary,key:String,parts:Array,tint:Color,metal:float) -> void:
	out[key]=[K.merge([F.piece(K.merge(parts),Vector3.ZERO,CarFit.LEVEL)]),tint,metal]


static func _lines(out:Dictionary) -> void:
	for key in ["PurgeReference","PurgeTrunk","EjectorFeed","EjectorReturn"]:
		out[key]=[K.merge([_tube(Loom.path(key),Loom.radius(key))]),HOSE,.02]
	# Elbow at the air box nipple, moulded over the thinner line (drawn "to intake pipe").
	var vent := Loom.path("EjectorReturn")
	var mouth := PackedVector3Array([vent[0]+vent[1].direction_to(vent[0])*13])
	mouth.append_array(Line.cut(vent,0,20))
	out["EjectorReturn"][0]=K.merge([F.piece(out["EjectorReturn"][0]),Line.boot(mouth,8.7,5.4)])
	# Throttle end: moulded hose from the tap to the tee. The #3 line leaves on its side arm.
	var level := CarFit.LEVEL.transposed()
	var t := tap()
	var up := level*UP_ARM.normalized()
	var side := level*SIDE_ARM.normalized()
	var bend := K.spline(PackedVector3Array([t[0]-t[1]*12,t[0]-t[1]*4,t[0]+t[1]*5,tee()-up*17,tee()-up*8,tee()-up*4]),6)
	_place(out,"SurgeReferenceBoot",[Line.boot(bend,7.0,6.2)],INK,.02)
	var clip := []
	preload("res://scripts/parts/heater_hoses.gd").spring_band(clip,t[0]-t[1]*4,t[1],Vector3(-.5,0,-.86),7.35)
	_place(out,"PurgeClip",clip,Color("#8d9092"),.7)
	_place(out,"PurgeTee",[_sleeve(tee()-up*9,up,5.9,9.0+ARM),_sleeve(tee(),side,4.4,ARM)],INK,.05)
	var fittings := []
	var rings := []
	for run in [[TEE-Z*41,Z],[EJECTOR+X*18,X]]:
		var b := _axis(run[1])
		fittings.append(F.turn([[2.3,0],[5.6,0],[5.6,7],[8.2,9],[8.2,14],
			[6.3,16],[5.45,19],[5.45,26],[4.9,27],[2.3,27],[2.3,0]],run[0],b))
		rings.append(F.turn([[8,9.5],[8.85,9.5],[9.05,10.2],[9.05,13],[8.55,13.5],
			[8,13.5],[8,9.5]],run[0],b))
	fittings.append(_sleeve(TEE-Z*15,Z,6.2,18))
	fittings.append(_sleeve(TEE+X*6,-X,6.2,18.5))
	# Keyed service coupling. The chassis hose passes through the retaining ring.
	fittings.append(F.turn([[4,0],[6,0],[6,17],[7.7,18],[7.7,21],[8.7,22],
		[8.7,30],[7.8,32],[7.8,38],[4,38],[4,0]],TEE,_axis(-Y)))
	var retainer := []
	for s in [-1,1]:
		retainer.append(F.plate(4.7,1.8,.6,8,TEE+Vector3(0,-27,s*8.55),Basis(X,Z,-Y)))
	_place(out,"PurgeChecks",fittings,INK,.05)
	_place(out,"PurgeCheckBand",rings,Color("#3f9a52"),.03)
	_place(out,"PurgeRetainer",retainer,Color("#aaa99a"),.16)
	var jet := [F.turn([[2, -23],[4.2,-23],[5,-21],[5,-10],[6,-7],[6,5],
		[5,10],[4.4,19],[4.4,21],[2,21],[2,2],[1,-3],[2,-8],[2,-23]],EJECTOR,PLUG),
		_sleeve(EJECTOR,X,4.6,19),
		# Tee on the feed: hose from the lower turbo port in, blue line out to valve #3.
		_sleeve(FEED_TEE+Z*3,-Z,5.8,17),_sleeve(FEED_TEE,-X,5.6,13),_sleeve(FEED_TEE,X,4.4,14)]
	_place(out,"VacuumEjector",jet,INK,.03)


## Mopar 4669569. The canister line continues under the car, outside the
## engine assembly. Show its service port and the chassis-side coupling.
static func _valve(out:Dictionary) -> void:
	var body := [F.turn([[0,-33],[4.8,-33],[6,-31],[6,-25],[11,-24],[12,-21],
		[12,-14],[17,-13],[18,-12],[18,23],[19.6,24],[19.6,27],[17,28],
		[8,29],[6,31],[5,33],[0,33]],PPS)]
	for j in 6:
		var rot := Basis(Vector3.UP,TAU*j/6)
		body.append(F.plate(1.5,4,.5,12,PPS+Vector3.UP*29+rot.z*10,rot))
	for p in [VAC,CAN]:
		body.append(F.turn([[2.7,-21],[4.6,-21],[4.6,4],[5.2,6],[4.45,8],
			[2.7,8],[2.7,-21]],p,PLUG,24))
		body.append(_sleeve(p-Vector3.FORWARD*3,Vector3.FORWARD,6.2,17))
	var bracket := [F.plate(25,39,2,3,PPS+Vector3.BACK*18),
		F.plate(37,44,4,2,PPS+Vector3(5,0,24))]
	for s in [-1,1]:
		body.append(F.plate(3,33,1,10,PPS+Vector3(s*9,0,17)))
		bracket.append(F.turn([[0,-2],[3.5,-2],[3.5,3],[6.1,3],[6.1,6],[0,6]],
			PPS+Vector3(16,s*14,23),_axis(Vector3.BACK),6))
	var seat := PPS+Vector3(0,17,-19)
	var pins := []
	F.socket(body,pins,seat,PLUG,2)
	var plug := F.plug(seat,PLUG,2)
	out["PurgeValve"]=[K.merge(body),INK,.05]
	out["PurgeBracket"]=[K.merge(bracket),Color("#676a6c"),.64]
	out["PurgeContacts"]=[K.merge(pins),Color("#c4ad81"),.72]
	out["PurgePlug"]=[plug.plug,Color("#37393a"),.03]
	out["PurgeLock"]=[plug.lock,Color("#a64431"),.02]
	out["PurgeBoots"]=[plug.boots,INK,.02]
	var port := CAN+Vector3(41,-2,-34)
	out["PurgeCanisterHose"]=[K.merge([_tube(K.spline(PackedVector3Array([CAN,CAN+Vector3.FORWARD*18,CAN+Vector3(12,-2,-33),
		port,port+Vector3.RIGHT*12]),6),4.6)]),HOSE,.03]
	var canister := [_sleeve(port,Vector3.UP,5.1,13),
		F.turn([[3.2,-4],[6,-4],[6,10],[7,12],[7,15],[8,16],[8,23],[7.5,24],
			[5.1,24],[5.1,12],[3.2,12],[3.2,-4]],port,_axis(Vector3.RIGHT),24)]
	for s in [-1,1]:
		canister.append(F.plate(5.6,4.5,1,1.5,port+Vector3(19,0,s*7.9)))
	out["PurgeServicePort"]=[K.merge(canister),HOSE,.03]
	var cap := [F.turn([[0,10],[7,10],[7,11],[6.3,11.5],[6.3,19],
		[5.6,20],[0,20]],port,Basis.IDENTITY,24)]
	for i in 16:
		var b := Basis(Vector3.UP,TAU*i/16)
		cap.append(F.plate(.8,7,.3,1,port+Vector3.UP*15+b.z*6.35,b))
	out["PurgeServiceCap"]=[K.merge(cap),Color("#438960"),.01]


## The under-box run unplugs at the tee, ejector feed and inlet branch.
## Keep it below the filter housing while the numbered bank lifts clear.
static func travel(key:String, bank_lift:Vector3) -> Vector3:
	if key in ["PurgeTee","SurgeReferenceBoot"]: return Vector3.ZERO
	var shift := -bank_lift
	if key in ["PurgePlug","PurgeLock","PurgeBoots"]: shift += WITHDRAW
	return shift


static func build() -> Dictionary:
	var out := {}
	_lines(out)
	_valve(out)
	return out
