## Engine controller 5029415AH on its bracket 5033079AE. PL 8E-12 Figs. 11 and 12
## draw both in the left front corner of the car. Their place and the outline of
## the bracket are solved from those figures and the holes of the crossmembers
## (about 8 mm), and 8W-91 Fig. 4 of the turbo car has the plugs there. Three M6x25 screws 6102141AA with nuts
## 6100048 hold the module. A nut on a stud of the body holds the ear and two screws the legs. Module face: donor photos (YPS 9145), 2004
## diagnostics pp 368-370, and CARDONE 79-9415V with 228.85 x 152.91 x 50.04 mm
## including the sockets. PL 8W-80-52 lists the 2.4L Turbo's C2 as gray. Orange
## is the 2.0L connector. Coordinates of the module: X to the driver's side, Y
## up, Z to the engine, origin in the middle of the connector face. The bracket's
## gauge, lips and ribs are estimates.
extends RefCounted
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ENVELOPE := Vector3(152.91,228.85,50.04)
const CENTER := Vector3.ZERO
static var frame := Basis.IDENTITY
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
	# Groove along the outer side, and the window over the heat sink with its five ribs.
	var groove := K.rounded_rect(16,204,6)
	for i in groove.size(): groove[i] += Vector2(60.5,0)
	var window := K.rounded_rect(45,129,6)
	for i in window.size(): window[i] += Vector2(-37.5,30)
	var face := [_plate(ENVELOPE.x,ENVELOPE.y,5,2,-Z,bore+[groove,window]),_rim(19,207,7,1.4,2.2,X*60.5+Z*.1)]
	for y:float in [72.2,50.6,29.1,7.1,-14.5]: alloy.append(F.plate(44.6,2.6,.8,3.4,Vector3(-37.5,y,-1.9)))
	var metal := []
	var torx := []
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
	for y:float in [-86,-34,18,70]:
		face.append(_stud(Vector3(60.5,y,-2),[[0,0],[3.6,0],[3.1,.65],[0,.65]]))
	for hole in BOLTS:
		var p := Vector3(hole.x,hole.y,0)
		face.append(_stud(p,[[3.55,0],[6.25,0],[6,.85],[3.55,.85],[3.55,0]]))
		metal.append(_stud(p,[[3.1,1],[6.25,1],[6.25,2.4],[3.1,2.4],[3.1,1]]))
		metal.append(_stud(p,[[3,2.4],[5.77,2.4],[5.77,7],[5.35,7.6],[3,7.6],[3,2.4]],6))
	for xy in [Vector2(72,-110),Vector2(72,-20.4),Vector2(72,110),Vector2(15,-109.5),Vector2(15,109.5),Vector2(-72,-110),Vector2(-72,110)]:
		var p := Vector3(xy.x,xy.y,0)
		face.append(_stud(p,[[0,-1],[4.3,-1],[4.3,.65],[0,.65]]))
		torx.append(_stud(p,[[0,0],[3.8,0],[3.8,1.7],[3.15,2.2],[0,2.2]]))
		var star := PackedVector2Array()
		for j in 12:
			star.append(Vector2.from_angle(j*TAU/12.0)*(1.85 if j%2==0 else 1.04))
		sockets.append(F.piece(K.extrude(star,.14),p+Z*2.2))
	_part(parent,"",base,FACE)
	_part(parent,"Housing",face,Color("#202126"))
	_part(parent,"CoolingFins",alloy,Color("#a1a29f"),PULL,.65)
	_part(parent,"TorxRecess",sockets,Color("#151419"),PULL+frame.z*.046)
	_part(parent,"CoverScrews",torx,STEEL,PULL+frame.z*.046,.7)
	_part(parent,"Fasteners",metal,STEEL,PULL+frame.z*.06,.7)
	# Identifying hardware family only. No fabricated VIN or serial number.
	var paper := [F.plate(38,52,1.4,.23,Vector3(-52,-72,.16))]
	var ink := []
	var print_frame := Basis(Y,Z,X)
	for i in 2:
		ink.append(F.piece(K.arc_text(["DAIMLERCHRYSLER","P05034204AE"][i],42,[3.2,5][i],0),Vector3(-43-i*9,-72,.31),print_frame))
	_part(parent,"Identification",paper,Color("#d8d6c9"))
	_part(parent,"HardwareNumber",ink,Color("#363633"))

## Plate against the connector face, from its upper outer corner round to the ear. PL 8E-12
## draws the inner leg slanting across the place where the charge cooler's neck passes in the
## turbo car. Here it drops straight to the same hole beside the neck. That leg is an estimate.
const PLATE := [Vector2(60.5,117.5),Vector2(48.8,120.5),Vector2(19.6,120.6),Vector2(-7,119.2),Vector2(-20.9,115.5),Vector2(-29,107),Vector2(-31.6,96),
	Vector2(-31.8,26),Vector2(-32,-52),Vector2(-37,-66),Vector2(-50,-75),Vector2(-80,-80),Vector2(-94,-88),Vector2(-99.2,-102),Vector2(-99.2,-221.8),
	Vector2(-73,-223),Vector2(-73,-127),Vector2(-69,-118.5),Vector2(-61,-115.5),Vector2(-14,-115.5),Vector2(-2,-121),Vector2(20,-124),Vector2(34,-131),
	Vector2(42,-143),Vector2(43.6,-164),
	Vector2(39,-190),Vector2(38.4,-228.6),Vector2(72,-227.6),Vector2(72,-187),Vector2(78.6,-166.6),Vector2(77.6,-130),Vector2(69.8,-117.5),
	Vector2(68,-104),Vector2(68,-28),Vector2(72,-19),Vector2(90,-15),Vector2(90,100.9)]
const WINDOW := [Vector2(46.5,88),Vector2(40.6,95.6),Vector2(1,95.6),Vector2(-9.4,91.4),Vector2(-12,83.4),Vector2(-12.3,-87),Vector2(-6.5,-93.4),
	Vector2(38,-93.4),Vector2(45.6,-89),Vector2(46.5,4)]
## The ear turns back toward the engine at EAR. Its corners as distance behind the plate, height.
const EAR := 89.0
const TAB := [Vector2(0,100.8),Vector2(26.8,99.2),Vector2(40.4,71.4),Vector2(60.8,30.6),Vector2(60.9,8.7),Vector2(49.8,-3.2),Vector2(35.3,-12.6),Vector2(0,-14.1)]
const STUD := Vector2(46.3,24.9)
const LEGS := [Vector2(53.3,-217.5),Vector2(-85.8,-210.9)]
const CLIP := Vector3(17,-124.5,15)
const GAUGE := 2.0


static func _bracket(parent:Node3D) -> void:
	const Case = preload("res://scripts/parts/t850_case.gd")
	var body := []
	var steel := []
	var screws := []
	var outline := Case._fillet(PLATE,4)
	var window := Case._fillet(WINDOW,3)
	var holes := [window]
	for q in BOLTS: holes.append(K.circle(3.3,q))
	for q in [Vector2(14.9,108),Vector2(14.6,-108.8)]: holes.append(K.circle(3.1,q))
	for q in LEGS: holes.append(K.circle(3.4,q))
	body.append(F.piece(BlockHead._drilled(Case._dense(outline,5),holes,GAUGE),Z*GAUGE*.5))
	# Lips turned toward the engine stiffen both edges.
	for edge in [[outline,1.0,4.5],[window,-1.0,3.5]]:
		var ring:PackedVector2Array = Case._dense(edge[0],5)
		var beside := PackedVector2Array()
		var way := signf(_area(ring))*float(edge[1])*1.5
		for i in ring.size():
			var along := ring[posmod(i-1,ring.size())].direction_to(ring[(i+1)%ring.size()])
			beside.append(ring[i]+Vector2(-along.y,along.x)*way)
		var lip:float = edge[2]
		body.append(F.piece(K.frame_plate(ring,beside,lip) if edge[1]>0 else K.frame_plate(beside,ring,lip),Z*(GAUGE+lip*.5-.2)))
	var side := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
	body.append(F.piece(BlockHead._drilled(Case._dense(Case._fillet(TAB,5),4),[K.circle(3.3,STUD)],GAUGE),X*EAR,side))
	# Pressed gussets in the bend of the ear, ribs across it and down both legs.
	for y:float in [92.2,53.6,13.8]:
		body.append(F.piece(K.extrude(PackedVector2Array([Vector2(0,0),Vector2(-11,0),Vector2(0,11)]),8),Vector3(EAR-.8,y,GAUGE-.2),Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)))
	for y:float in [77,4]: body.append(F.plate(20,4,1.8,1.4,Vector3(74,y,GAUGE+.6)))
	for rib in [[Vector2(-86,-104),Vector2(-86,-196)],[Vector2(60,-128),Vector2(51,-199)]]:
		var from:Vector2 = rib[0]
		var to:Vector2 = rib[1]
		body.append(F.plate(6,from.distance_to(to),2.8,1.6,Vector3((from.x+to.x)*.5,(from.y+to.y)*.5,GAUGE+.7),Basis(Z,from.angle_to_point(to)-PI*.5)))
	# Tab between the legs for the harness clip.
	var clip := PackedVector2Array([Vector2(-17,-15)])
	clip.append_array(K.circle(17,Vector2(0,2),14,PI,0))
	clip.append(Vector2(17,-15))
	body.append(F.piece(BlockHead._drilled(clip,[K.circle(3.2)],GAUGE),CLIP,Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)))
	for q in BOLTS:
		var p := Vector3(q.x,q.y,GAUGE+.02)
		steel.append(_stud(p,[[0,-21],[2.9,-21],[2.9,0],[7.2,0],[7.2,1.3],[5.4,1.8],[0,1.8]]))
		steel.append(_stud(p,[[0,1.7],[5.77,1.7],[5.77,5.4],[5.2,5.9],[0,5.9]],6))
	for q in LEGS:
		var p := Vector3(q.x,q.y,GAUGE+.02)
		screws.append(_stud(p,[[0,-16],[1.4,-15],[2.9,-12],[2.9,0],[8,0],[8,1.3],[5.4,1.8],[0,1.8]]))
		screws.append(_stud(p,[[0,1.7],[5.77,1.7],[5.77,5.4],[5.2,5.9],[0,5.9]],6))
	# Stud of the body through the ear, with its nut on the engine side.
	var nut := Basis(Vector3.BACK,PI*.5)
	var at := Vector3(EAR-GAUGE*.5-.02,STUD.y,STUD.x)
	screws.append(F.turn([[0,-9],[6,-9],[6,-GAUGE-.1],[2.9,-GAUGE-.1],[2.9,10],[2.4,11],[0,11]],at,nut,24))
	var ear := [F.turn([[3,0],[7.2,0],[7.2,1.4],[5.6,1.9],[3,1.9],[3,0]],at,nut,24),
		F.turn([[3,1.8],[5.77,1.8],[5.77,6.4],[5.2,6.9],[3,6.9]],at,nut,6)]
	var pull := PULL+frame.z*.06
	_part(parent,"Mount",body,Color("#2f3133"),pull,.53)
	_part(parent,"MountScrews",steel,STEEL,pull+frame.z*.05,.67)
	_part(parent,"SupportBolts",screws,STEEL,pull+frame.z*.05,.66)
	_part(parent,"SupportNut",ear,STEEL,pull+frame.z*.05+frame*nut.y*.03,.66)


static func _area(ring:PackedVector2Array) -> float:
	var sum := 0.0
	for i in ring.size(): sum+=ring[i].cross(ring[(i+1)%ring.size()])
	return sum


static func port(i:int) -> Vector3:
	return Vector3(15,-62.4+43.8*i,0)

## Connector C1 to C4 (0-3) nearest to a point in the frame of this file.
static func bank_at(p:Vector3) -> int:
	return clampi(roundi((frame.inverse()*(p-CENTER)).y/43.8+62.4/43.8),0,3)


## Loom side of the 38-way plugs, measured on PL 8E-12 Fig. 11 and checked on 8W-91
## Fig. 4. The cover ends in an S, beside it a channel leads the wires out toward the
## middle of the car. X and Y from the middle of the connector, front at Z 38.
const COVER := [Vector2(10.3,-15.7),Vector2(10.3,15.7),Vector2(9.3,17.9),Vector2(7.2,18.8),Vector2(-5.4,18.8),Vector2(-8.6,17.6),
	Vector2(-10.4,14.9),Vector2(-11.1,12),Vector2(-11.4,7.7),Vector2(-20,7.7),Vector2(-20,-8.3),Vector2(-9.5,-8.3),
	Vector2(-9.4,-17.2),Vector2(-7,-18.8),Vector2(7.2,-18.8),Vector2(9.3,-17.9)]
const FRONT := 38.0
const MOUTH := Vector3(-32.9,-.3,27.5)


static func _loom_plug(p:Vector3) -> Array:
	var along := Basis(Z,Y,-X)
	var out := [F.piece(K.extrude(PackedVector2Array(COVER),FRONT-18.6),p+Z*(FRONT+16.6)*.5)]
	# Rounded front edge.
	var small := PackedVector2Array()
	for q:Vector2 in COVER: small.append(Vector2(q.x-signf(q.x-.4)*.9 if q.x>-12 else q.x,q.y-signf(q.y)*.9))
	out.append(F.piece(K.extrude(small,2.2),p+Z*(FRONT-1.1)))
	var ring := func(w:float,h:float,t:float,length:float,x:float) -> void:
		out.append(F.piece(K.frame_plate(K.rounded_rect(w,h,2.5),K.rounded_rect(w-2*t,h-2*t,1.2),length),Vector3(p.x+x,p.y+MOUTH.y,p.z+MOUTH.z),along))
	ring.call(21,16,1.8,12.4,-25.2)
	ring.call(22.4,17.6,2.6,2.4,-31.7)
	return out


static func cable(i:int) -> Vector3:
	return CENTER+frame*(port(i)+MOUTH+X*1.5)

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
		seals.append(F.plate(31.5,40,4,1.4,p+Z*17.8))
		plugs.append_array(_loom_plug(p))
		for j in [-1,1]:
			plugs.append(F.plate(5,3,1,18,p+Vector3(12,j*6,28)))
		locks.append(F.plate(4,10,1,14,p+Vector3(12,0,29)))
		locks.append(F.plate(3,14,1,4,p+Vector3(13,0,34)))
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
