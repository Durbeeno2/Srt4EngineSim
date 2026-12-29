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
const Purge = preload("res://scripts/parts/purge.gd")
const ChargeInsert = preload("res://scripts/parts/charge_insert.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const FLAT := A.FLAT
const SIDE := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const PLUG := Basis(Vector3.BACK,Vector3.LEFT,Vector3.DOWN)
## Three solenoids on one bracket, screwed to two pads of the air box lid. Laid out level;
## CarFit.PACK seats them. Pitch and screw spacing are solved in three bay photos.
const BANK := Vector3(434.6,405,-58.1)
const NUMBERS := [2,3,1]
const VALVES := ["WastegateSolenoid","SurgeSolenoid","TIPSolenoid"]
## Left inner fender, outboard of the air box duct and in front of the fuse box. The natural
## three-way plug shows in all four bay photos (about 25 mm). The sensor behind it is hidden.
const TIP := Vector3(790,325,-38)
## The spigot leaves the back edge of the case. Its rubber elbow shows between the plug
## and the fuse box in the photo of the white car.
const TIP_PORT := TIP+Vector3(0,8,9)
static var TIP_AXIS := Vector3(0,.55,.835).normalized()
const INK := Color("#23262a")
const BOOT := Color("#303236")
const ZINC := Color("#939898")
const WIRE := Color("#15181d")
const SLEEVE := Color("#35393a")
const PAINT := [Color("#91bc3e"),Color("#468bc4"),Color("#cb4938")]
const PITCH := 29.0
const EARS := 29.6
const ROWS := [-28.0,-38.5,-49.0]
const LINE_R := 2.7


## Centre of a can's top, in the frame of the pack. 0, 1, 2 from the rear.
static func cap(i:int) -> Vector3:
	return BANK+Vector3.BACK*((1-i)*PITCH)


## Where a nylon line enters the rubber connector of a valve. Engine frame, points to -x.
static func port(i:int, level:int) -> Vector3:
	return CarFit.PACK*(cap(i)+Vector3(-50,ROWS[level],0))


static func tip_port() -> Vector3:
	return CarFit.LEVEL*(TIP_PORT+TIP_AXIS*14)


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
	var clips := []
	var boots := []
	var hoses := []
	var plate := BANK+Vector3(25.5,0,0)
	var holes := []
	for z:float in [-EARS,EARS]:
		holes.append(K.circle(3,Vector2(0,z)))
		screws.append_array(A._screw(plate+Vector3(0,1,z),4.62))
	bracket.append(F.piece(BlockHead._drilled(K.rounded_rect(17,EARS*2+19,6),holes,2),plate,FLAT))
	bracket.append(F.plate(EARS*2+18,51,6,2,BANK+Vector3(16.4,-25.5,0),SIDE))
	for i in 3:
		var c := cap(i)
		var body := []
		body.append(F.turn([[0,-56.5],[7.4,-56.5],[8.2,-55.7],[8.2,-29],[11.7,-28.4],[11.7,-19.6],
			[10.9,-19],[10.9,-1.6],[10.1,-.6],[0,-.6]],c))
		# Slide rail and spring latch on the back of each can.
		body.append(F.plate(17,30,2,4,c+Vector3(12.6,-24,0),SIDE))
		body.append(F.plate(21,3,1,5,c+Vector3(12,-5,0),SIDE))
		for y:float in ROWS: body.append(_barb(c+Vector3(-10,y,0),PLUG))
		# Flat neck with the printed number, over a round barrel for the plug.
		body.append(F.plate(21,16,1.6,6,c+Vector3(-19,-3.6,0),FLAT))
		var seat := c+Vector3(-14.4,-8.6,0)
		body.append(F.turn([[6.8,20],[6.8,15.2],[8.1,15.2],[8.1,-6],[7,-6]],seat,PLUG,32))
		var pins := []
		F.socket(body,pins,seat,PLUG,2)
		_plug(plugs,boots,clips,c)
		plugs.append_array(pins)
		# The printed dot on the latch and the band round the barrel carry the valve's colour.
		_add(out,VALVES[i]+"Dot",[F.turn([[0,-.3],[1.7,-.3],[1.7,.12],[0,.12]],c+Vector3(-33.5,.45,2.4)),
			F.turn([[7.0,-1.1],[7.95,-1.1],[7.95,1.1],[7.0,1.1],[7.0,-1.1]],c+Vector3(-41,-8.6,0),PLUG,32)],PAINT[i])
		_add(out,VALVES[i],body,INK)
		# One moulded rubber connector takes the three lines of a valve.
		for y:float in ROWS:
			hoses.append(F.turn([[3.0,0],[5.7,0],[6.2,.6],[6.2,18.5],[6.9,19],[6.9,21],[6.2,21.6],[5.2,22.6],[5.2,37.2],[4.6,38],[LINE_R,38],[LINE_R,24],[3.0,20],[3.0,0]],
				c+Vector3(-12,y,0),PLUG,28))
		for x:float in [-21.5,-41.5]:
			hoses.append(F.plate(ROWS[0]-ROWS[2],16 if x>-30 else 14,2,5.4 if x>-30 else 4.6,c+Vector3(x,ROWS[1],0),Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)))
	_add(out,"SolenoidBracket",bracket,Color("#515559"),.58)
	_add(out,"SolenoidScrews",screws,ZINC,.75)
	_add(out,"SolenoidPlugs",plugs+boots,WIRE)
	_add(out,"SolenoidLocks",clips,Color("#484b4d"))
	_add(out,"SolenoidHoses",hoses,BOOT)


## Round two-way plug under a flat ribbed latch, as three bay photos show it. The wires
## leave the back end together.
static func _plug(plugs:Array,boots:Array,clips:Array,c:Vector3) -> void:
	var axis := c+Vector3(0,-8.6,0)
	plugs.append(F.turn([[5.2,22],[6.6,22],[6.6,29.2],[7.6,29.6],[7.6,49],[7.1,50],[7.1,54.4],[6.4,55.4],[0,55.4]],axis,PLUG,32))
	clips.append(F.plate(28,12.4,1.4,2.6,c+Vector3(-42.6,-1.1,0),FLAT))
	for z:float in [-4.4,-1.6,1.6,4.4]: clips.append(F.plate(25,1.1,.4,1.0,c+Vector3(-42.6,.5,z),FLAT))
	clips.append(F.plate(7,13.6,1.2,3.4,c+Vector3(-31,-1.4,0),FLAT))
	for z:float in [-2.35,2.35]: boots.append(F.turn([[.9,54],[2.1,54],[2.1,56.4],[1.6,57.4],[.9,57.4],[.9,54]],axis+Vector3(0,0,z),PLUG,14))


## PL 8W-91 Fig. 4: left inner fender beyond the fresh-air duct. 05033222AA
## bench views show the slide, offset top spigot and horizontal socket.
static func _sensor(out:Dictionary) -> void:
	var shell := [F.plate(26,25,2,14,TIP,FLAT),F.plate(27,26,2,2,TIP+Vector3.UP*7,FLAT),
		F.plate(26.8,25.8,2,1,TIP-Vector3.UP*4,FLAT),_barb(TIP_PORT,Basis(Quaternion(Vector3.UP,TIP_AXIS)))]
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

## Every line runs from its valve to the part it serves (PL 25 Fig. 27, 2004 diagnostics,
## the factory harness drawing, colours from four bay photos and two sets of removal photos).
## The third ports of #2 and #1 are open to the air, there is no hose on them. Six lines
## share the taped conduit under the intake pipe. Stretches that no photo shows are estimates.
static func routes() -> Dictionary:
	var out := {}
	for key in ["WastegateSupply","WastegateSignal","SurgeSupply","SurgeSignal","SurgeReference","TIPSupply","TIPSignal"]:
		out[key]=Loom.path(key)
	return out


# Black and white push-on connector of the harness: two halves with a ribbed mouth.
static func _connector(path:PackedVector3Array) -> Array:
	return [Line.boot(Line.cut(path,0,15),4.4,3.6),Line.boot(Line.cut(path,14,28),3.7,LINE_R)]


static func _harness(out:Dictionary) -> void:
	var rubber := []
	var colors := {"WastegateSupply":PAINT[0],"SurgeSupply":PAINT[1],"SurgeSignal":Color("#da826d"),
		"TIPSupply":PAINT[2],"TIPSignal":Color("#e6d789")}
	var paths := routes()
	for key in paths:
		var path:PackedVector3Array = paths[key]
		# Pushed 12 mm into the connector of the valve and over the barb at the far end.
		var first := path[1].direction_to(path[0])
		var line := PackedVector3Array([path[0]+first*12])
		line.append_array(Line.cut(path,0,-12))
		_add(out,key,[_pipe(line,LINE_R)],colors.get(key,WIRE))
		var end := Line.flip(path)
		var mouth := PackedVector3Array([end[0]+end[1].direction_to(end[0])*7])
		mouth.append_array(end)
		match key:
			"TIPSupply": out["TIPHoseElbow"]=[ChargeInsert.tip_boot(path),BOOT,.02]
			"SurgeReference": pass # enters the tee at the throttle, see purge.gd
			"SurgeSupply": rubber.append(Line.boot(Line.cut(end,0,18),4.0,LINE_R))
			"WastegateSupply","SurgeSignal": rubber.append_array(_connector(mouth))
			_: rubber.append(Line.boot(Line.cut(mouth,0,32),5.0,LINE_R))
	# Dark sleeve with the restrictor in the green line, plain in the factory drawing.
	var green:PackedVector3Array = paths["WastegateSupply"]
	rubber.append(F.piece(K.tube(Line.cut(green,-150,-114),3.5,14)))
	# The conduit: black sleeve, a turn of tape at each mouth.
	var sleeve := Loom.path("Conduit")
	rubber.append(F.piece(K.tube(sleeve,PackedFloat32Array(Array(range(sleeve.size())).map(func(_i): return 11.5)),24,false)))
	rubber.append(F.piece(K.tube(sleeve,PackedFloat32Array(Array(range(sleeve.size())).map(func(_i): return 10.9)),24,false)))
	for cut in [Line.cut(sleeve,0,16),Line.cut(sleeve,-16,0)]: rubber.append(F.piece(K.tube(cut,11.95,24,false)))
	_add(out,"VacuumSleeves",rubber,BOOT)


static func build() -> Dictionary:
	var out := {}
	_bank(out)
	_sensor(out)
	_harness(out)
	out.merge(Purge.build())
	return out
