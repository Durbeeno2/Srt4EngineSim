## PL 2004 VIN S Fig. 27 (810a8645), mounting views 8107b412 and 8107b3a4.
## The #3 reference tee is downstream of the blade. Two checks isolate
## manifold vacuum from the compressor-driven ejector during boost.
## Green collars and quick coupling from the 2004 loose harness (hose0/7).
## Line bends and bracket coordinates are packaging estimates in engine mm.
extends RefCounted

const I = preload("res://scripts/parts/induction.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const FEED := Vector3(413,226,201)
const RETURN := Vector3(398,235,-145)
const CHECK := Vector3(316,198,-331)
const EJECTOR := Vector3(449,194,-113)
const PPS := Vector3(427,-64,377)
const VAC := PPS+Vector3(0,-13,-22)
const CAN := PPS+Vector3(0,-27,-22)
const PLUG := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const INK := Color("#202327")
const HOSE := Color("#343639")
const WITHDRAW := Vector3.FORWARD*.032


static func tee() -> Vector3:
	return I.TB_FACE+I._basis_along(I.TB_DIR)*(I.TB_TAP+Vector3.UP*(I.TAKEOFF_LENGTH+16))


static func _path(points:Array) -> PackedVector3Array:
	return K.spline(PackedVector3Array(points),6)


## Expose individual runs for connection, clearance and service-view checks.
## The two legs meet on the valve side of their one-way checks.
static func routes() -> Dictionary:
	var t := tee()
	return {
		"PurgeReference":_path([t,t+Vector3.FORWARD*16,Vector3(307,196,-299),
			CHECK+Vector3.BACK*17,CHECK]),
		"PurgeSuction":_path([CHECK,CHECK+Vector3.RIGHT*22,Vector3(358,192,-328),
			Vector3(358,170,-308),Vector3(355,158,-247),Vector3(383,161,-190),
			Vector3(444,165,-158),EJECTOR+Vector3.DOWN*22,EJECTOR]),
		"PurgeTrunk":_path([CHECK,CHECK+Vector3.FORWARD*27,Vector3(317,194,-378),
			Vector3(328,155,-390),Vector3(361,89,-384),Vector3(431,56,-335),
			Vector3(441,54,-227),Vector3(393,99,-139),Vector3(344,135,-65),
			Vector3(335,139,45),Vector3(349,121,144),Vector3(406,69,235),
			Vector3(427,-68,261),VAC+Vector3.FORWARD*36,VAC]),
		"EjectorFeed":_path([FEED,FEED+Vector3.RIGHT*18,Vector3(450,211,146),
			Vector3(452,197,22),EJECTOR+Vector3.BACK*39,EJECTOR]),
		"EjectorReturn":_path([EJECTOR,EJECTOR+Vector3.FORWARD*27,Vector3(443,207,-155),
			Vector3(421,229,-149),RETURN])}


static func _axis(axis:Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP,axis))


static func _tube(points:PackedVector3Array,r:float) -> Array:
	return F.piece(K.tube(points,r,16,false))


static func _sleeve(p:Vector3,axis:Vector3,r:float,length:float) -> Array:
	return F.turn([[r*.61,0],[r*.92,0],[r,.65],[r,length-1.6],[r*1.08,length-1.3],
		[r*1.08,length-.42],[r,length],[r*.61,length],[r*.61,0]],p,_axis(axis),20)


static func _lines(out:Dictionary) -> void:
	var paths := routes()
	for key in paths:
		var r := 4.65 if key=="PurgeReference" else (4.2 if key=="PurgeTrunk" else 2.45)
		out[key]=[K.merge([_tube(paths[key],r)]),HOSE if r>4 else INK,.02]
	var up := I._basis_along(I.TB_DIR).y
	var junction := [_sleeve(tee()-up*7,up,5.85,14),_sleeve(tee(),Vector3.FORWARD,5.45,11)]
	out["PurgeTee"]=[K.merge(junction),INK,.05]
	var fittings := []
	var rings := []
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var b := _axis(axis)
		fittings.append(F.turn([[2.3,0],[5.6,0],[5.6,7],[8.2,9],[8.2,14],
			[6.3,16],[5.45,19],[5.45,26],[4.9,27],[2.3,27],[2.3,0]],CHECK,b))
		rings.append(F.turn([[8,9.5],[8.85,9.5],[9.05,10.2],[9.05,13],[8.55,13.5],
			[8,13.5],[8,9.5]],CHECK,b))
	# Keyed service coupling. The chassis hose passes through the retaining ring.
	var q := CHECK+Vector3.FORWARD*32
	fittings.append(F.turn([[4,0],[6,0],[6,17],[7.7,18],[7.7,21],[8.7,22],
		[8.7,30],[7.8,32],[4,32],[4,0]],CHECK,PLUG))
	var retainer := []
	for s in [-1,1]:
		retainer.append(F.plate(4.7,1.8,.6,8,q+Vector3(0,s*8.55,5)))
	out["PurgeChecks"]=[K.merge(fittings),INK,.05]
	out["PurgeCheckBand"]=[K.merge(rings),Color("#92b84c"),.03]
	out["PurgeRetainer"]=[K.merge(retainer),Color("#aaa99a"),.16]
	var jet := [F.turn([[2, -23],[4.2,-23],[5,-21],[5,-10],[6,-7],[6,5],
		[5,10],[4.4,19],[4.4,21],[2,21],[2,2],[1,-3],[2,-8],[2,-23]],EJECTOR,PLUG),
		_sleeve(EJECTOR,Vector3.DOWN,4.6,15),_sleeve(FEED,Vector3.RIGHT,4.5,12),
		_sleeve(RETURN,Vector3.RIGHT,4.5,12)]
	out["VacuumEjector"]=[K.merge(jet),INK,.03]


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
	var canister := [_tube(_path([CAN,CAN+Vector3.FORWARD*18,CAN+Vector3(12,-2,-33),
		port,port+Vector3.RIGHT*12]),4.6),_sleeve(port,Vector3.UP,5.1,13),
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
	if key=="PurgeTee": return Vector3.ZERO
	var shift := -bank_lift
	if key in ["PurgePlug","PurgeLock","PurgeBoots"]: shift += WITHDRAW
	return shift


static func build() -> Dictionary:
	var out := {}
	_lines(out)
	_valve(out)
	return out
