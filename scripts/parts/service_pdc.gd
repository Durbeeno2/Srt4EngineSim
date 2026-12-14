## 2004 PL/SRT-4 2.4 turbo, US manual with ABS. PDC 4793903AD,
## 4793904AC / 5174502AA upper lid and 4794076AB bottom cover.
## Powertrain Diagnostics 365–367 depicts the housing looking down.
## The sheet's right is +Z and down is +X, locating the cutout beside
## the air cleaner and the B+ stud inboard at the rear. Pitch, overall
## scale and height are photo fits, not Chrysler dimensioned drawings.
## See installed refs/00-engine-bay/01,05,08 and PL power distribution
## description and service for the two retaining screws and index pin.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
## PL owner's manual pp. 133,160 and installed refs/00-engine-bay/05,09.
## The inboard lid corner sits ahead of the battery face over the step in
## the air cleaner. Keep the feed, socket bank and lower outlet together.
const BASE := Vector3(755,289,-129)
const FEED := BASE + Vector3(-61,71,41)
const OUTLET := BASE + Vector3(0,14,-71)
const PULL := Vector3(.81,.29,.04)
const LIFT := PULL + Vector3.UP*.116
const AMPS := [0,0,0,40,40,30,30,0,40,30,40,0,0,20,20,15,0,0,15,0,0,20,10,15]
const COLORS := {10:"#a82920",15:"#2768ab",20:"#ebbf32",30:"#44985c",40:"#447faa"}

static func _add(parent:Node3D,id:String,parts:Array,tint:Color,pull:=PULL,metal:=.02) -> void:
	var mi := MeshInstance3D.new()
	mi.name="PowerDistributionCenter"+id
	mi.mesh=K.merge(parts)
	mi.material_override=EngineMaterial.make(tint,metal,.52)
	mi.set_meta("opaque_mat",mi.material_override)
	mi.set_meta("explode",pull)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Project the service drawing onto the horizontal mounting plane.
# Matching arc samples keep the concave corner in each lip concentric.
static func _outline(inset:float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for a in [[79,61,0],[-79,61,1],[-79,-61,2],[16,-61,3],[26,-44,1],[79,-34,3]]:
		var concave:bool = a[0]==26
		var r := 5+inset if concave else 5-inset
		for k in 6:
			var angle:float = (a[2]+(1-k*.2 if concave else k*.2))*PI*.5
			p.append(Vector2(a[0],a[1])+Vector2.from_angle(angle)*r)
	return p

static func _rim(start:float,end:float,low:float,high:float) -> Array:
	return F.piece(K.frame_plate(_outline(start),_outline(end),high-low),BASE+Y*(high+low)*.5,F.FLAT)

static func _sheet(inset:float,y:float,h:float) -> Array:
	return F.piece(K.extrude(_outline(inset),h),BASE+Y*y,F.FLAT)

static func _body(parent:Node3D) -> void:
	var lower := [_sheet(3,1.5,3),_rim(2,4,3,38),_rim(.5,3,35,38)]
	var body := [_rim(1,3.5,38,62),_sheet(1,62.6,1.3),_rim(1.75,3.5,63.25,68.5)]
	body[2][0]=F.port_shell(body[2][0],[[Vector3(-61,66,-5.125),Y,8,-5,5]])
	var metal := []
	# Entry of the integral headlamp/dash harness, turned towards the air cleaner.
	lower[1][0]=F.port_shell(lower[1][0],[[Vector3(0,-63,6.5),Y,8.5,-5,5]])
	lower.append(F.turn([[8.6,-1],[11,-1],[11,2],[10,3],[10,10],[8.6,10],[8.6,-1]],OUTLET,Basis(X,PI*.5)))
	for x in [-73,-46,-20,14,36,65]:
		for side in [-1,1]:
			var z:float = side*(39 if x>20 and side<0 else 66)
			var pos := BASE+Vector3(x,0,z)
			lower.append(F.plate(3,5,.6,27,pos+Y*21,F.FLAT))
			body.append(F.plate(3,6,.8,23,pos+Y*50,F.FLAT))
	for x in [-83,83]:
		for z in [-24,13,50]:
			var p := BASE+Vector3(x,0,z)
			lower.append(F.plate(7,12,1.5,9,p+Y*32,F.FLAT))
			body.append(F.plate(8,6,1,13,p+Y*41,F.FLAT))
	# Both mounts on the vehicle-left side. The body panels are outside the model.
	for z in [-22,46]:
		var seat := BASE+Vector3(94,33,z)
		body.append(F.plate(17,17,2,5,seat-X*9,F.FLAT))
		body.append(F.turn([[4,-6],[10,-6],[10,3],[4,3],[4,-6]],seat))
		for side in [-1,1]:
			body.append(F.plate(11,2,.6,14,seat-X*8+Z*side*7+Y*6,F.FLAT))
		metal.append(F.turn([[0,-17],[3,-16],[3,3],[8,3],[8,4.6],[0,4.6]],seat))
		metal.append(F.turn([[0,4.6],[5.5,4.6],[5.5,9],[0,9]],seat,Basis(),6))
	lower.append(F.turn([[0,-17],[2,-17],[4,-13],[4,3],[0,3]],BASE+Vector3(73,0,25)))
	# B+ seats at the exact coupling plane shared with the battery eyelet.
	body.append(F.plate(36,25,2,6.25,FEED-Y*4.7+X*6,F.FLAT))
	metal.append(F.plate(33,22,1.7,1.6,FEED-Y*.8+X*6,F.FLAT))
	metal.append(F.turn([[0,-2],[3.95,-2],[3.95,12],[3.4,12.6],[0,12.6]],FEED))
	metal.append(F.turn([[4,2],[9,2],[9,3.6],[4,3.6],[4,2]],FEED))
	metal.append(F.turn([[4,3.6],[7.5,3.6],[7.5,10],[4,10],[4,3.6]],FEED,Basis(),6))
	metal.append(F.turn([[0,0],[4,0],[4,2],[0,2]],FEED+X*14))
	_add(parent,"",body,Color("#23262a"))
	_add(parent,"LowerCover",lower,Color("#1c2025"),PULL-Y*.068)
	_add(parent,"Feed",metal,Color("#9f9c95"),PULL,.72)

static func _lid(parent:Node3D) -> void:
	var top := [_rim(-1,1.5,65,106),_rim(-2.2,-.5,65,68),_sheet(-.8,107,2.5)]
	# Relieve the rear lip for the attached battery conductor.
	for i in 2:
		var center_y := 85.5 if i==0 else 66.5
		top[i][0]=F.port_shell(top[i][0],[[Vector3(-61,66,BASE.y+center_y-FEED.y),Y,8,-5,5]])
	# Raised rear legend band and a rounded mould transition to the forward field.
	top.append(F.plate(167,52,5,3.9,BASE+Vector3(0,110.15,38),F.FLAT))
	top.append(F.piece(K.extrude(PackedVector2Array([Vector2(8,108),Vector2(12.5,108),
		Vector2(12.5,112.1),Vector2(11.8,111.95),Vector2(8.8,108.6)]),157),
		BASE,Basis(Z,Y,-X)))
	for x in [-36,61]:
		top.append(F.plate(18,4,1,14,BASE+Vector3(x,71,67),F.FLAT))
	var latch := BASE+Vector3(42,65,-40)
	top.append(F.plate(19,7,1.3,26,latch+Y*11,F.FLAT))
	for side in [-1,1]:
		top.append(F.plate(3,10,1,18,latch+X*side*6-Z*4,F.FLAT))
	top.append(F.plate(15,9,1,4,latch-Z*5-Y*7,F.FLAT))
	for i in 4:
		top.append(F.plate(16,2,.5,1.4,latch-Z*4+Y*(10+i*3),F.FLAT))
	top.append(F.piece(K.arc_text("FUSE & RELAY CENTER",118,7.5,0,0,0,0,true),BASE+Vector3(-4,112.32,32)))
	# Abbreviated safety lettering, preserving the three raised lines in 00/05.
	for row in [["DISCONNECT BATTERY BEFORE SERVICING",88,3],
			["USE ONLY SPECIFIED FUSES AND RELAYS",87,-4],["ALWAYS REPLACE COVER",55,-11]]:
		top.append(F.piece(K.arc_text(row[0],row[1],3.6,0,0,0,0,true),BASE+Vector3(-12,108.54,row[2])))
	_add(parent,"Lid",top,Color("#2b2e32"),LIFT)

# Separate keyed wells, blade contacts and colored fuse inserts. Leave
# transmission, manifold tuning and export-only circuits empty on this trim.
const RELAYS := [[-64,-46,22,true],[-30,-46,28,true],[3,-46,22,true],
			[-69,-18,14,true],[-50,-18,14,true],[-31,-18,14,true],[-12,-18,14,true],
			[6,-18,14,false],[27,-18,14,false],[50,-18,14,false],[71,-18,14,true]]
const RELAY_NAMES := ["Radiator fan low","Radiator fan high","Radiator fan control",
	"Starter","A/C clutch","Automatic shutdown","Horn","Transmission control",
	"Unused","Manifold tuning","Fuel pump"]
const CIRCUITS := ["","","Spare","Headlamps","Ignition run","ABS","Radiator fan","Spare","ABS",
	"Starter","Rear defogger","Spare","Spare","Interior lamps","Power outlet","Hazard flashers",
	"Manifold tuning","Automatic transmission","Horn","Spare","Export fog lamps","Fuel pump / ASD","A/C","Stop lamps"]

static func fuse_position(number:int) -> Vector3:
	var x:float = 33+(int(number/2)-6)*8.1 if number>=12 else -26+(int(number/2)-1)*11.3
	return BASE+Vector3(x,63.25,28 if number%2 else 48)

# Identify a socket from the original mesh coordinates even when the PDC
# has been translated into an inspection slot.
static func identify(point:Vector3) -> Array:
	for n in range(2,24):
		var d := (point-fuse_position(n)).abs()
		if d.x <= (4.0 if n>=12 else 5.5) and d.z <= (7.1 if n>=12 else 8.6):
			var state := "%d A" % AMPS[n] if AMPS[n] else "Unpopulated"
			return ["Fuse %d · %s" % [n,state],CIRCUITS[n]]
	for i in RELAYS.size():
		var r:Array = RELAYS[i]
		var p := point-BASE
		if absf(p.x-r[0]) <= r[2]*.5 and absf(p.z-r[1]) <= 12:
			return [RELAY_NAMES[i]+(" relay" if r[3] else " socket"),"Installed" if r[3] else "Unpopulated on this configuration"]
	return ["Fuse and relay carrier","2004 turbo · manual transmission · ABS"]

static func _devices(parent:Node3D) -> void:
	var sockets := []
	var relays := []
	var contacts := []
	var numbers := []
	var inserts := {}
	for amp in COLORS: inserts[amp]=[]
	for number in range(2,24):
		var small := number>=12
		var p := fuse_position(number)
		var w := 7.7 if small else 10.8
		var d := 14.0 if small else 17.0
		var bed := K.frame_plate(K.rounded_rect(w,d,1.2),K.rounded_rect(w-1.65,d-1.65,.5),7)
		sockets.append(F.piece(bed,p+Y*3.5,F.FLAT))
		for side in [-1,1]:
			contacts.append(F.plate(2,3,.3,3,p+Z*side*(3.6 if small else 5.5)+Y*2,F.FLAT))
		var amp:int = AMPS[number]
		if amp==0: continue
		var h := 11.0 if small else 17.0
		inserts[amp].append(F.plate(w-2.1,d-2.5,.8,h,p+Y*h*.5,F.FLAT))
		inserts[amp].append(F.plate(w-.6,d-1.1,.7,2,p+Y*(h-1),F.FLAT))
		numbers.append(F.piece(K.arc_text(str(amp),4 if small else 6,3,0),p+Y*(h+.075)))
		for side in [-1,1]:
			contacts.append(F.plate(2,1.4,.25,.4,p+Y*h+Z*side*(4 if small else 5.6),F.FLAT))
	# Full ISO fan positions at the front. Starter, A/C, ASD, horn and
	# fuel pump occupy the second bank. Unused cavities stay socketed.
	for row in RELAYS:
		var p := BASE+Vector3(row[0],63.25,row[1])
		var w:float = row[2]
		var d := 24 if w>15 else 20
		sockets.append(F.plate(w+1,d+1,1.2,4,p+Y*2,F.FLAT))
		if row[3]:
			relays.append(F.plate(w,d,1.4,22,p+Y*15,F.FLAT))
			relays.append(F.plate(w+.6,d+.6,1.5,2,p+Y*6,F.FLAT))
		else:
			for slot in [Vector2(-4,0),Vector2(4,0),Vector2(0,6),Vector2(0,-6)]:
				contacts.append(F.plate(1,4,.2,.5,p+Y*4+Vector3(slot.x,0,slot.y),F.FLAT))
	_add(parent,"Sockets",sockets,Color("#191d23"))
	_add(parent,"Relays",relays,Color("#343539"))
	_add(parent,"Contacts",contacts,Color("#a8a49b"),PULL,.61)
	_add(parent,"Amps",numbers,Color("#fcf8e5"))
	for amp in COLORS:
		_add(parent,"Fuse"+str(amp),inserts[amp],Color(COLORS[amp]))

static func build(parent:Node3D) -> void:
	_body(parent)
	_devices(parent)
	_lid(parent)
