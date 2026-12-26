## PL 8-705, EDV/DDR bracket 05033079AE, three 6100048 nuts and
## three 6102141AA M6x25 screws. 05029415AH donor (YPS 9145), 2004
## diagnostics pp 368-370 and MotorTrend 15581969 / 15581966.
## Face coordinates are mm. Local Y is the long edge, Z faces the
## drivetrain. PL 8W-80-52 lists the 2.4L Turbo's C2 as gray. Orange is
## the 2.0L connector. CARDONE 79-9415V lists 228.85 x 152.91 x 50.04 mm for the module
## including the sockets. Bracket folds, yaw and individual feature positions
## are fitted to photographs. The support seat is a local context section.
extends RefCounted
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ENVELOPE := Vector3(152.91,228.85,50.04)
const CENTER := Vector3(459,6,-443)
static var frame := Basis(Y,-.215)
const PULL := Vector3(.47,-.26,-.27)
const BOLTS := [Vector2(0,108),Vector2(28.6,-108),Vector2(-29.1,-108)]
const FACE := Color("#29292c")
const STEEL := Color("#a8a8a4")
const MARKS := [Color("#17181a"),Color("#85898c"),Color("#e4e3d5"),Color("#428e65")]

static func _part(parent:Node3D, name:String, parts:Array, tint:Color, travel:=PULL, metal:=.04) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "PCM"+name
	mi.mesh = K.merge(parts)
	mi.transform = Transform3D(frame,CENTER*.001)
	mi.material_override = EngineMaterial.make(tint,metal,.48)
	mi.set_meta("opaque_mat",mi.material_override)
	mi.set_meta("explode",travel)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _rim(w:float,h:float,r:float,t:float,d:float,p:Vector3) -> Array:
	return F.piece(K.frame_plate(K.rounded_rect(w,h,r),K.rounded_rect(w-2*t,h-2*t,r-t),d),p)

static func _plate(w:float,h:float,r:float,d:float,p:Vector3,holes:Array) -> Array:
	return F.piece(BlockHead._drilled(K.rounded_rect(w,h,r),holes,d),p)

static func _stud(p:Vector3, profile:Array, sides:=24) -> Array:
	return F.turn(profile,p,Basis(X,PI*.5),sides)

static func _case(parent:Node3D) -> void:
	var bore := []
	for hole in BOLTS: bore.append(K.circle(3.55,hole))
	var alloy := [_plate(151,228,5,16,-Z*14,bore)]
	var base := [_plate(ENVELOPE.x,ENVELOPE.y,5,4,-Z*4,bore)]
	# Drawn connector face with a shallow pocket across the outer side.
	var pocket := K.rounded_rect(32,198,7)
	for i in pocket.size(): pocket[i] += Vector2(48,0)
	var face := [_plate(ENVELOPE.x,ENVELOPE.y,5,2,-Z,bore+[pocket]),_rim(35,202,8,1.5,2.4,X*48+Z*.1)]
	var metal := []
	var sockets := []
	for i in 14:
		var y := -97.5+15.0*i
		var sections := [[-74,74]]
		if i==0: sections = [[-74,-38],[-16,17],[40,74]]
		if i==9: sections = [[-74,10],[22,74]]
		if i==13: sections = [[-74,-11],[12,74]]
		for span in sections:
			alloy.append(F.plate(span[1]-span[0],2,.7,ENVELOPE.z-39,Vector3((span[1]+span[0])*.5,y,-27.52)))
	for y in [46,-41]:
		alloy.append(_stud(Vector3(15,y,-22),[[2.5,0],[5.4,0],[5.4,-10.8],[2.5,-10.8],[2.5,0]]))
	for loc in [Vector2(50,-87),Vector2(40,-35),Vector2(59,15),Vector2(40,42),Vector2(50,77)]:
		face.append(_stud(Vector3(loc.x,loc.y,-2),[[0,0],[3.6,0],[3.1,.65],[0,.65]]))
	for hole in BOLTS:
		var p := Vector3(hole.x,hole.y,0)
		face.append(_stud(p,[[3.55,0],[6.25,0],[6,.85],[3.55,.85],[3.55,0]]))
		metal.append(_stud(p,[[3.1,1],[6.25,1],[6.25,2.4],[3.1,2.4],[3.1,1]]))
		metal.append(_stud(p,[[3,2.4],[5.77,2.4],[5.77,7],[5.35,7.6],[3,7.6],[3,2.4]],6))
	for xy in [Vector2(72,-110),Vector2(72,-20.4),Vector2(72,110),Vector2(15,-109.5),Vector2(15,109.5),Vector2(-72,-110),Vector2(-72,110)]:
		var p := Vector3(xy.x,xy.y,0)
		face.append(_stud(p,[[0,-1],[4.3,-1],[4.3,.65],[0,.65]]))
		metal.append(_stud(p,[[0,0],[3.8,0],[3.8,1.7],[3.15,2.2],[0,2.2]]))
		var star := PackedVector2Array()
		for j in 12:
			star.append(Vector2.from_angle(j*TAU/12.0)*(1.85 if j%2==0 else 1.04))
		sockets.append(F.piece(K.extrude(star,.14),p+Z*2.2))
	_part(parent,"",base,FACE)
	_part(parent,"Housing",face,Color("#202126"))
	_part(parent,"CoolingFins",alloy,Color("#a1a29f"),PULL,.65)
	_part(parent,"TorxRecess",sockets,Color("#151419"),PULL+frame.z*.046)
	_part(parent,"Fasteners",metal,STEEL,PULL+frame.z*.046,.7)
	# Identifying hardware family only. No fabricated VIN or serial number.
	var paper := [F.plate(46,74,1.4,.23,Vector3(-36,1,.16))]
	var ink := []
	var print_frame := Basis(Y,Z,X)
	for i in 2:
		ink.append(F.piece(K.arc_text(["DAIMLERCHRYSLER","P05034204AE"][i],55,[3.8,6][i],0),Vector3(-23-i*10,1,.31),print_frame))
	_part(parent,"Identification",paper,Color("#d8d6c9"))
	_part(parent,"HardwareNumber",ink,Color("#363633"))

static func _bracket(parent:Node3D) -> void:
	# Folded carrier against the side of the core support. Only the local
	# mounting interface is represented, no invented complete front clip.
	var body := []
	var steel := []
	var screws := []
	var axis := Basis(X,PI*.5)
	for side in [-1,1]:
		body.append(F.plate(15,214,3,2,Vector3(side*63,0,-34.2)))
		body.append(F.plate(2,204,.8,13,Vector3(side*71,0,-40)))
		body.append(F.plate(4,162,2,2,Vector3(side*63,0,-36)))
	for y in [108,-108]:
		var holes := []
		for q in BOLTS:
			if q.y!=y: continue
			holes.append(K.circle(3.25,Vector2(q.x,0)))
			var foot := Vector3(q.x,q.y,-33)
			body.append(F.turn([[3.2,0],[6,0],[6,11],[3.2,11],[3.2,0]],foot,axis))
			steel.append(F.turn([[0,-4],[5,-4],[5,-2],[3,-2],[3,42],[2.6,43],[0,43]],foot,axis))
		body.append(_plate(142,16,4,2,Vector3(0,y,-34),holes))
	# The inboard flange meets a short section of the vertical support.
	var ears := [Vector2(-86,85),Vector2(-86,-84),Vector2(84,35)]
	for q in ears:
		var p := Vector3(q.x,q.y,-46)
		body.append(_plate(32,25,6,2,p,[K.circle(3.45)]))
		screws.append(_stud(p,[[0,-20],[3,-20],[3,1],[7,1],[7,2.5],[0,2.5]]))
		screws.append(_stud(p,[[0,2.5],[5.77,2.5],[5.77,7.5],[0,7.5]],6))
	var support := []
	for side in [-1,1]:
		var h := 212 if side<0 else 53
		var c := Vector3(-86,0,-48) if side<0 else Vector3(84,35,-48)
		var holes := [K.circle(3.45,Vector2(0,85)),K.circle(3.45,Vector2(0,-84))] if side<0 else [K.circle(3.45)]
		support.append(_plate(28,h,4,2,c,holes))
		support.append(F.plate(2,h-4,1,16,c+X*side*13-Z*8))
	# Tie the side and outboard seat together with the formed backing rail.
	support.append(F.plate(171,18,2,2,Vector3(-1,35,-50)))
	support.append(F.plate(172,2,1,10,Vector3(-1,43,-55)))
	var pull := PULL-frame.z*.102
	_part(parent,"Mount",body,Color("#55585a"),pull,.53)
	_part(parent,"MountStuds",steel,STEEL,pull,.67)
	_part(parent,"SupportSeat",support,Color("#383b40"),pull-frame.z*.085,.4)
	_part(parent,"SupportBolts",screws,STEEL,pull+frame.z*.04,.66)

static func port(i:int) -> Vector3:
	return Vector3(15,-62.4+43.8*i,0)

static func cable(i:int) -> Vector3:
	return CENTER+frame*(port(i)+Vector3(-21,0,46))

static func _connectors(parent:Node3D) -> void:
	var plugs := []
	var seals := []
	var locks := []
	var pins := []
	var shrouds := []
	for i in 4:
		var p := port(i)
		shrouds.append(_rim(31,40,4,1.65,17,p+Z*8.5))
		shrouds.append(_rim(32,41,4.5,2.15,2,p+Z))
		var marks := []
		for side in [-1,1]:
			marks.append(F.plate(.34,10,.15,8,p+Vector3(15.54,side*5.9,7)))
		_part(parent,"ConnectorC"+str(i+1),marks,MARKS[i])
		if i==3:
			# 5-speed module. C4 is a blank shroud, not a fourth loom.
			for x in [-7,0,7]: shrouds.append(F.plate(1,35,.5,2,p+X*x+Z))
			continue
		for row in 4:
			var n := 10 if row in [0,3] else 9
			for j in n:
				pins.append(F.plate(.84,.65,.18,10,p+Vector3(row*5.5-8.25,(j-(n-1)*.5)*3.35,5)))
		plugs.append(F.plate(26,35,3,6,p+Z*13.6))
		seals.append(F.plate(31.5,40,4,2,p+Z*18))
		plugs.append(F.plate(31,40,4,15,p+Z*26.5))
		plugs.append(F.plate(32,41,4,2.5,p+Z*32))
		plugs.append(F.plate(27,35,5,21,p+Z*44))
		plugs.append(F.plate(8,23,3,17,p-X*14+Z*46))
		for j in [-1,1]:
			plugs.append(F.plate(5,3,1,22,p+Vector3(15,j*6,28)))
		locks.append(F.plate(4,10,1,15,p+Vector3(16,0,30)))
		locks.append(F.plate(3,16,1,4,p+Vector3(17,0,35)))
		for k in 3: plugs.append(F.plate(2,24,1,18,p-X*(16+k*2)+Z*46))
	_part(parent,"Receptacles",shrouds,Color("#191b1e"))
	_part(parent,"Contacts",pins,Color("#b59b63"),PULL,.72)
	var pull := PULL+frame.z*.112
	_part(parent,"Plugs",plugs,Color("#2b2d2f"),pull)
	_part(parent,"Seals",seals,Color("#101316"),pull)
	_part(parent,"Locks",locks,Color("#be3527"),pull)

static func build(parent:Node3D) -> void:
	_case(parent)
	_bracket(parent)
	_connectors(parent)
