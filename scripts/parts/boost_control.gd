## PL 11 Figs 33–34 (bracket, lock tabs and vertical ports), 2004
## Powertrain Diagnostics pp 5, 372–373 (circuit and connectors).
## Installed order per K&N 57-1535 removal photo 3, refs/31-airbox/08
## and used harness 278005441035. Fig 33 transposes the end callouts.
## Modern Performance's factory harness drawing sets the destinations.
## Hose bends and exterior case dimensions are fitted, in engine mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const A = preload("res://scripts/parts/air_cleaner.gd")
const I = preload("res://scripts/parts/induction.gd")
const T = preload("res://scripts/parts/turbo.gd")
const FLAT := A.FLAT
const SIDE := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const PLUG := Basis(Vector3.BACK,Vector3.LEFT,Vector3.DOWN)
const BANK := I.AIRBOX+Vector3(-70,70,63)
const NUMBERS := [2,3,1]
const VALVES := ["WastegateSolenoid","SurgeSolenoid","TIPSolenoid"]
const TIP := Vector3(724,224,-222)
const TIP_PORT := TIP+Vector3(4,8,-4)
const VENT_T := Vector3(395,212,-192)
const INK := Color("#23262a")
const BOOT := Color("#303236")
const ZINC := Color("#939898")
const WIRE := Color("#15181d")
const SLEEVE := Color("#35393a")
const PAINT := [Color("#91bc3e"),Color("#468bc4"),Color("#cb4938")]
const PITCH := 28.0

# axis points out of the housing. Hoses overlap their barb before turning.
static func cap(i:int) -> Vector3:
	return BANK+Vector3.BACK*((1-i)*PITCH)


static func port(i:int, level:int) -> Vector3:
	return cap(i)+Vector3(-24,-29-level*11,0)


static func _add(out:Dictionary, key:String, pieces:Array, color:Color, metal:=0.03) -> void:
	out[key] = [K.merge(pieces),color,metal]


static func _pipe(points, r:float, sides:=12) -> Array:
	return F.piece(K.tube(PackedVector3Array(points),r,sides,false))


static func _barb(c:Vector3, axis:Basis) -> Array:
	return F.turn([[1.5,-2],[3.5,-2],[3.5,1],[2.65,2],[2.65,11],[3.05,12],
		[2.6,14],[1.5,14],[1.5,-2]],c,axis,18)


static func _bank(out:Dictionary) -> void:
	var bracket := []
	var screws := []
	var plugs := []
	var loom := []
	var clips := []
	var plate := BANK+Vector3(23,0,0)
	var holes := []
	for z in [-31,31]:
		holes.append(K.circle(3,Vector2(0,z)))
		screws.append_array(A._screw(plate+Vector3(0,1,z),4.62))
	bracket.append(F.piece(BlockHead._drilled(K.rounded_rect(18,87,6),holes,2),plate,FLAT))
	bracket.append(F.plate(86,56,4,2,BANK+Vector3(15,-27,0),SIDE))
	for i in 3:
		var c := cap(i)
		var body := []
		body.append(F.turn([[0,-56],[7.7,-56],[8.7,-55],[8.7,-34],[11,-33],[11,-24],
			[10.3,-23],[10.3,-2],[9.5,-1],[0,-1]],c))
		# Slide rail and spring latch on the back of each can.
		body.append(F.plate(17,35,2,6,c+Vector3(11,-20,0),SIDE))
		body.append(F.plate(21,3,1,6,c+Vector3(12,-5,0),SIDE))
		for j in 3:
			body.append(_barb(port(i,j)+Vector3.RIGHT*14,PLUG))
		# Two-pin socket and bail, with the harness plug seated in it.
		var seat := c+Vector3(-18,-11,0)
		body.append(F.plate(15,14,6,19,c+Vector3(-14,-11,0),SIDE))
		body.append(F.piece(K.frame_plate(K.rounded_rect(19,17,7),K.rounded_rect(15,13,5),9),
			seat+Vector3.LEFT*3,SIDE))
		var plug := F.plug(seat,PLUG,2)
		for k in ["plug","boots","contacts"]: plugs.append(F.piece(plug[k]))
		clips.append(F.piece(plug.lock))
		var dot := seat+Vector3(-3,8.6,4)
		_add(out,VALVES[i]+"Dot",[F.turn([[0,-.25],[1.7,-.25],[1.7,.12],[0,.12]],dot)],PAINT[i])
		_add(out,VALVES[i],body,INK)
		for s in [-1,1]:
			var boot := seat+Vector3(-34,0,s*2.35)
			loom.append(_pipe(K.spline(PackedVector3Array([boot,boot+Vector3.LEFT*6,
				Vector3(398,279,c.z-8+s*2),Vector3(398,279,c.z-18+s*2)]),4),1.15,8))
	# Short local branch. Its corrugations follow the bundle, not the air duct.
	var trunk := K.spline(PackedVector3Array([Vector3(398,279,-236),Vector3(396,279,-299),
		Vector3(387,263,-343),Vector3(377,259,-397),Vector3(385,255,-435),
		Vector3(421,252,-462),Vector3(475,248,-465)]),12)
	loom.append(_pipe(trunk,5.3))
	for j in range(1,trunk.size()):
		var v := trunk[j]-trunk[j-1]
		loom.append(_pipe([trunk[j-1],trunk[j-1]+v*.54],6.1))
	# Two plastic harness clips pull the corrugated conduit up to the rim.
	for j in [24,60]:
		var d := trunk[j-1].direction_to(trunk[j+1])
		var b := I._basis_along(d)*Basis(Vector3.RIGHT,PI/2)
		loom.append(F.turn([[6,-3],[7.4,-3],[7.4,3],[6,3],[6,-3]],trunk[j],b,20))
		var edge := Vector3(405,261,-343) if j==24 else Vector3(421,261,-442)
		loom.append(F.piece(K.sweep(PackedVector3Array([trunk[j],edge]),3,2.2,5,12,true)))
	_add(out,"SolenoidBracket",bracket,Color("#515559"),.58)
	_add(out,"SolenoidScrews",screws,ZINC,.75)
	_add(out,"SolenoidPlugs",plugs,WIRE)
	_add(out,"SolenoidLocks",clips,Color("#484b4d"))
	_add(out,"SolenoidLoom",loom,Color("#181b1e"))


## 8109ac6c: left inner fender beyond the fresh-air duct. 05033222AA
## bench views show the slide, offset top spigot and horizontal socket.
## The car's sheet metal and the rest of its wiring are outside the model.
static func _sensor(out:Dictionary) -> void:
	var shell := [F.plate(26,25,2,14,TIP,FLAT),F.plate(27,26,2,2,TIP+Vector3.UP*7,FLAT),
		F.plate(26.8,25.8,2,1,TIP-Vector3.UP*4,FLAT),_barb(TIP_PORT,Basis.IDENTITY)]
	var seat := TIP+Vector3.LEFT*20
	shell.append(F.piece(K.frame_plate(K.rounded_rect(25,17,7),K.rounded_rect(20,14,6),18),
		TIP+Vector3.LEFT*21,SIDE))
	shell.append(F.plate(15,3,1,18,TIP+Vector3(-22,-9,0),SIDE))
	for s in [-1,1]:
		shell.append(F.plate(4,5,1,35,TIP+Vector3(-7,-9,s*10),SIDE))
	var plug := F.plug(seat,PLUG,3)
	var blades := []
	for i in [-1,0,1]:
		blades.append(F.plate(1.2,2.3,.2,13,TIP+Vector3(-19,0,i*4.7),SIDE))
	var bracket := [F.plate(44,26,4,3,TIP+Vector3(-4,-12,0),FLAT)]
	var holes := []
	var clips := []
	for s in [-1,1]:
		holes.append(K.circle(3.4,Vector2(23*s,0)))
		clips.append(F.turn([[0,-2],[6,-2],[6,0],[3.2,0],[3.2,6],[2,8],[0,8]],
			TIP+Vector3(17,-3,s*23),Basis(Vector3.BACK,-PI/2)))
	bracket.append(F.piece(BlockHead._drilled(K.rounded_rect(63,21,5),holes,2),TIP+Vector3(17,-3,0),SIDE))
	_add(out,"TIPSensor",shell,INK)
	_add(out,"TIPBracket",bracket,Color("#505357"),.48)
	_add(out,"TIPPlug",[F.piece(plug.plug)],Color("#c9baa2"))
	_add(out,"TIPPlugLock",[F.piece(plug.lock)],Color("#af3327"))
	_add(out,"TIPContacts",blades,Color("#c6a86c"),.75)
	_add(out,"TIPClips",clips,WIRE)
	_add(out,"TIPBoots",[F.piece(plug.boots)],WIRE)

# Hose ends share datums with their castings. A/B/C in the diagnostic
# circuit are functional labels. The middle valve's physical order is
# blue, pink, black from the electrical socket toward the foot.
static func _line(row:int, level:int, via:Array, tap:Vector3, axis:Vector3) -> PackedVector3Array:
	var start := port(row,level)
	var points := PackedVector3Array([start+Vector3.RIGHT*10,start,start+Vector3.LEFT*10])
	points.append_array(PackedVector3Array(via))
	points.append(tap+axis*16)
	points.append(tap)
	points.append(tap-axis*8)
	return K.spline(points,5)


static func routes() -> Dictionary:
	var paths := {}
	var p := T.compressor_center()
	var frame := I._basis_along(I.TB_DIR)
	var cold_side := I._basis_along(I.COLD_INSERT_AXIS).x
	var wg := T.WG_TAP_AXIS.normalized()
	paths["WastegateSupply"] = _line(0,0,[Vector3(411,256,-211),Vector3(412,252,-157),
		Vector3(419,253,-105),Vector3(419,253,-68),Vector3(419,253,75),Vector3(419,253,115),Vector3(416,250,195),
		Vector3(415,252,317),Vector3(390,276,360),Vector3(328,304,355)],
		p+T.PRESSURE_TAPS[0]+Vector3.RIGHT*15,Vector3.RIGHT)
	paths["WastegateSignal"] = _line(0,1,[Vector3(410,245,-215),Vector3(410,246,-161),
		Vector3(413,250,-105),Vector3(413,250,-68),Vector3(413,250,75),Vector3(413,250,115),Vector3(420,273,144),
		Vector3(439,319,181),Vector3(380,366,174),Vector3(306,380,169)],
		T.WG_TAP+wg*23,wg)
	paths["SurgeReference"] = _line(1,0,[Vector3(405,256,-247),Vector3(402,252,-204),
		Vector3(404,253,-156),Vector3(408,253,-105),Vector3(408,253,-68),Vector3(408,253,75),Vector3(408,253,115),
		Vector3(396,237,141),Vector3(341,204,138),Vector3(296,203,-21),
		Vector3(295,201,-148),Vector3(296,221,-213)],
		I.TB_FACE+frame*(I.TB_TAP+Vector3.UP*26.5),frame.y)
	paths["SurgeSignal"] = _line(1,1,[Vector3(404,245,-249),Vector3(400,245,-203),
		Vector3(403,245,-158),Vector3(407,246,-105),Vector3(407,246,-68),
		Vector3(407,246,75),Vector3(407,246,115),
		Vector3(397,215,156),Vector3(308,190,177),Vector3(232,189,205)],
		T.surge_tap()+T.surge_tap_axis()*15,T.surge_tap_axis())
	paths["SurgeSupply"] = _line(1,2,[Vector3(401,234,-250),Vector3(398,236,-190),
		Vector3(405,239,-155),Vector3(418,247,-105),Vector3(418,247,-68),Vector3(418,247,75),Vector3(418,247,115),
		Vector3(413,226,201),Vector3(390,217,306),Vector3(353,240,339)],
		p+T.PRESSURE_TAPS[1]+Vector3.RIGHT*15,Vector3.RIGHT)
	paths["TIPSupply"] = _line(2,0,[Vector3(402,255,-284),Vector3(396,223,-309),
		Vector3(390,181,-321),Vector3(397,122,-322),Vector3(407,31,-320),
		Vector3(413,-44,-319)],I.cold_tap()+cold_side*13,cold_side)
	paths["TIPSignal"] = _line(2,1,[Vector3(419,256,-273),Vector3(421,262,-253),Vector3(421,262,-229),
		Vector3(434,252,-193),Vector3(483,241,-182),Vector3(570,243,-202),
		Vector3(664,251,-201),Vector3(721,259,-207)],TIP_PORT+Vector3.UP*14,Vector3.UP)
	# Both vent outlets share the filtered inlet. Stop at the engine
	# interfaces, without inventing the chassis EVAP plumbing.
	paths["WastegateVent"] = _line(0,2,[Vector3(429,229,-214),Vector3(430,216,-199)],
		VENT_T+Vector3.RIGHT*8,Vector3.RIGHT)
	paths["TIPVent"] = _line(2,2,[Vector3(404,241,-276),Vector3(394,241,-255),Vector3(385,236,-231)],
		VENT_T+Vector3.FORWARD*8,Vector3.FORWARD)
	paths["FilteredVent"] = K.spline(PackedVector3Array([VENT_T,VENT_T+Vector3.BACK*18,
		Vector3(398,235,-145),Vector3(402,290,-145),I.vent_tap()+Vector3.RIGHT*34,
		I.vent_tap()+Vector3.RIGHT*18,I.vent_tap()+Vector3.RIGHT*9]),5)
	return paths


## The OE black tee takes a short rubber riser from the manifold-side
## nipple. Follow the ringed purge check to the service disconnect only.
## Hose7 bench view, Mopar Stage 3 vacuum harness connection list §27B.
static func _purge(out:Dictionary) -> void:
	var frame := I._basis_along(I.TB_DIR)
	var tee := I.TB_FACE+frame*(I.TB_TAP+Vector3.UP*42.5)
	var elbow := K.spline(PackedVector3Array([tee,tee+Vector3.FORWARD*16,Vector3(285,204,-294),
		Vector3(309,204,-316),Vector3(335,204,-331),Vector3(349,204,-354)]),6)
	var stem := elbow[-1]
	var axis := (stem-elbow[-2]).normalized()
	var rot := I._basis_along(axis)*Basis(Vector3.RIGHT,PI/2)
	var branch := [_pipe(elbow,4.8),_pipe([tee-frame.y*6,tee+frame.y*7],5.6),
		F.turn([[0,-3],[5,-3],[5,2],[8,4],[8,8],[6,10],[5,16],[5,24],[7.8,25],
			[8,30],[8.8,30],[8.8,37],[7,38],[5,38],[5,26],[0,26]],stem,rot)]
	_add(out,"PurgeTee",branch,BOOT)
	_add(out,"PurgeCheckBand",[F.turn([[7.9,5],[9,5],[9,8],[7.9,8],[7.9,5]],stem,rot)],PAINT[0])


# Taper the sleeve shoulders down to the colored nylon line. Leave the
# hose end open around each barb, with a small raised retaining bead.
static func _boot(path:PackedVector3Array,r:float) -> Array:
	var radii := PackedFloat32Array()
	for i in path.size():
		radii.append(r+.36 if i==2 else r)
	path.append(path[-1]+path[-2].direction_to(path[-1])*.65)
	radii.append(2.05)
	return F.piece(K.tube(path,radii,16,false))


static func _harness(out:Dictionary) -> void:
	var sleeves := []
	var colors := {"WastegateSupply":PAINT[0],"SurgeReference":PAINT[1],"SurgeSignal":Color("#da826d"),
		"TIPSupply":PAINT[2],"TIPSignal":Color("#e6d789")}
	var paths := routes()
	for key in paths:
		var points:PackedVector3Array = paths[key]
		var is_vent:bool = key=="FilteredVent"
		var start := 0 if is_vent else 9
		var end := points.size()-9
		_add(out,key,[_pipe(points.slice(start,end+1),2.3 if is_vent else 2.05)],colors.get(key,WIRE))
		if not is_vent:
			sleeves.append(_boot(points.slice(0,start+1),4.55))
		var boot := points.slice(end)
		boot.reverse()
		sleeves.append(_boot(boot,5.25 if key=="SurgeReference" else 4.45))
	# The vacuum pipes are taped as a bundle only between breakouts.
	var trunk := PackedVector3Array([Vector3(413,250,-105),Vector3(413,250,115)])
	sleeves.append(_pipe(trunk,9.45,22))
	for j in 19:
		var a := trunk[0]+Vector3.BACK*(j*11.8)
		sleeves.append(_pipe([a,a+Vector3.BACK*5.5],9.75,22))
	sleeves.append(_pipe([VENT_T-Vector3.BACK*9,VENT_T+Vector3.BACK*10],4.8))
	sleeves.append(_pipe([VENT_T,VENT_T+Vector3.RIGHT*10],4.5))
	_add(out,"VacuumSleeves",sleeves,BOOT)


static func build() -> Dictionary:
	var out := {}
	_bank(out)
	_sensor(out)
	_harness(out)
	_purge(out)
	return out
