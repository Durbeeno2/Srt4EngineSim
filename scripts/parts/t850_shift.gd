## PL 21-129/130, Figs. 208-210. Modern Performance 1898_5539
## and 1902_5546. Owner photos 1000639462/64 show the raised
## gussets, cable bracket and weights. Three brass forks on two rails, needle cages,
## selector, crossover, detent and reverse blockout. Built at neutral for t850_motion.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const FACE := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const AX := Basis(Vector3.BACK,-PI/2)
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const C := Vector3(418,105,37)
# PL 21-130 Fig. 208, viewed from above the other side of the deck.
# Both the cover and the case drill from these same seven coordinates (underside, PL Fig. 201).
const BOLTS := [Vector2(-54,-37),Vector2(7,-47),Vector2(52,-37),Vector2(62,12),
	Vector2(25,50),Vector2(-26,50),Vector2(-63,12)]
const CROSSOVER := C+Vector3(33,0,-23)
const SELECTOR := C+Vector3(-12,0,10)
const CAST := Color("#979999")
const DARK := Color("#50575e")
const ZINC := Color("#b8baba")
const BRASS := Color("#bd914e")
const RAIL := Vector3(0,44,87)
const SHORT := Vector3(0,67,17)


static func _tube(a:Vector3,b:Vector3,r:float) -> Array:
	return F.piece(K.tube(PackedVector3Array([a,b]),r,20))


static func _fork(out:Dictionary,id:String,x:float,r:float,offset:float) -> void:
	var input := id=="34"
	var hub := Vector3(x,0,0) if input else Vector3(x,-44,74)
	var seat := (SHORT if input else RAIL)+Vector3.RIGHT*x
	var radial := hub.direction_to(seat)
	var tangent := Vector3.RIGHT.cross(radial)
	var pose := Basis(radial,tangent,Vector3.RIGHT)
	var arm := [F.turn([[9.8,-10],[12,-10],[13,-8],[13,8],[12,10],[9.8,10],[9.8,-10]],seat,AX)]
	var arc := K.circle(r+7,Vector2.ZERO,44,-1.79,1.79)
	var inside := K.circle(r+.65,Vector2.ZERO,44,-1.79,1.79)
	inside.reverse()
	arc.append_array(inside)
	arm.append(F.piece(K.extrude(arc,6),hub,pose))
	var pads := []
	for s in [-1,1]:
		var foot := K.circle(r+6,Vector2.ZERO,10,s*1.54-.25,s*1.54+.25)
		var land := K.circle(r-2.45,Vector2.ZERO,10,s*1.54-.25,s*1.54+.25)
		land.reverse()
		foot.append_array(land)
		pads.append(F.piece(K.extrude(foot,6.4),hub,pose))
	var l := seat.distance_to(hub)
	var bridge := PackedVector2Array([Vector2(r+3,-15),Vector2(l-6,-8),Vector2(l-4,8),Vector2(r+3,15)])
	arm.append(F.piece(K.extrude(bridge,6),hub,pose))
	# Both faces are webbed into the raised rail eye. Stay inside the
	# sleeve width at the tips, where the blocker rings pass the shoe.
	for face in [-1,1]:
		for side in [-1,1]:
			var toe:Vector3 = hub+radial*(r+5)+tangent*(side*12)+Vector3.RIGHT*(face*2.9)
			var root:Vector3 = seat-radial*7+tangent*(side*6)+Vector3.RIGHT*(face*4.2)
			arm.append(_tube(toe,root,1.35))
		arm.append(F.turn([[9.8,-.75],[11.6,-.75],[11.6,.75],[9.8,.75],[9.8,-.75]],
			seat+Vector3.RIGHT*face*10.2,AX))
	if id=="5R":
		# The broad Y shoulders of the 5/R fork peek out over reverse
		# from the open end. Keep the two guide rails independent.
		var wing := PackedVector2Array([Vector2(r+5,-12),Vector2(r+9,-29),
			Vector2(l-10,-14),Vector2(l-1,-11),Vector2(l-1,11),
			Vector2(l-10,14),Vector2(r+9,29),Vector2(r+5,12)])
		arm.append(F.piece(K.extrude(wing,5.7),hub,pose))
		for side in [-1,1]:
			var tip:Vector3=hub+radial*(r+10)+tangent*side*27
			var eye:Vector3=seat-radial*4+tangent*side*10
			arm.append(_tube(tip+Vector3.RIGHT*3,eye+Vector3.RIGHT*3,1.9))
	var rollers := [F.turn([[8.9,-9],[9.8,-9],[9.8,9],[8.9,9],[8.9,-9]],seat,AX)]
	for i in 20:
		var p := seat+Vector3.UP.rotated(Vector3.RIGHT,i*PI/10)*7.8
		rollers.append(_tube(p-Vector3.RIGHT*8,p+Vector3.RIGHT*8,1.09))
	var move := radial*.094+Vector3.RIGHT*offset
	out["Fork"+id]=[K.merge(arm),BRASS,.61,move]
	out["Shoes"+id]=[K.merge(pads),Color("#d3ac68"),.63,move]
	out["Needles"+id]=[K.merge(rollers),ZINC,.82,move+Vector3.RIGHT*.038]


static func _rails(out:Dictionary) -> void:
	var shafts := []
	var links := []
	var clips := []
	for row in [[RAIL,342,549],[SHORT,373,519]]:
		var p:Vector3 = row[0]
		var a:float = row[1]
		var b:float = row[2]
		shafts.append(F.turn([[0,a],[5.8,a],[6.65,a+1],[6.65,b-6],[5.8,b-6],
			[5.8,b-4.7],[6.65,b-4.7],[6.65,b-1],[5.6,b],[0,b]],p,AX))
		var ring := K.circle(8.8,Vector2.ZERO,28,.24,TAU-.24)
		var edge := K.circle(5.9,Vector2.ZERO,28,.24,TAU-.24)
		edge.reverse()
		ring.append_array(edge)
		clips.append(F.piece(K.extrude(ring,1.15),p+Vector3.RIGHT*(b-5.4),FACE))
	for row in [[381,78,56],[444,79,39],[505,78,73]]:
		links = []
		var end := Vector3(420,row[1],row[2])
		var start := Vector3(row[0],71 if row[0]==444 else 53,17 if row[0]==444 else 87)
		var bend := Vector3(start.x,end.y,end.z)
		links.append(_tube(start,bend,5))
		links.append(F.plate(absf(end.x-start.x)+7,7,1.5,9,(end+bend)*.5))
		for side in [-1,1]:
			links.append(F.plate(4,12,1,10,end+Vector3(8*side,6,0)))
		var code := "12" if row[0]==381 else ("34" if row[0]==444 else "5R")
		out["ShiftLinks"+code]=[K.merge(links),DARK,.64,Vector3(0,.162,.04)]
	# PL 21-68 Fig. 36. The shared 1/2 and 5/R rail is removed
	# before the 3/4 rail leaves with the lifted geartrain.
	for i in 2:
		var suffix := "15" if i==0 else "34"
		out["ShiftRail"+suffix]=[K.merge([shafts[i]]),ZINC,.81,Vector3(.104,0,0)]
		out["RailClip"+suffix]=[K.merge([clips[i]]),DARK,.69,Vector3(.143,0,0)]
	_fork(out,"12",381,41,-.06)
	_fork(out,"34",444,34,0)
	_fork(out,"5R",505,32,.075)


## Two open ferrule seats in a bent steel plate above the axle case.
## Slots, feet and spotface dimensions scaled from 1000639464.
static func _cable_support(out:Dictionary) -> void:
	var wall := PackedVector2Array([Vector2(277,94),Vector2(273,142),Vector2(276,146)])
	for cx in [293,335]:
		wall.append(Vector2(cx-11,146))
		wall.append_array(K.circle(11,Vector2(cx,133),18,PI,TAU))
		wall.append(Vector2(cx+11,146))
	wall.append_array(PackedVector2Array([Vector2(352,146),Vector2(355,142),Vector2(351,94)]))
	# Angle the ferrules toward the tower so the slots are visible
	# from the bell mouth above the diff cover.
	var turn := Basis(Vector3.UP,-.56)
	var origin := Vector3(314,0,191)
	var support := [F.piece(K.extrude(wall,4),origin-turn.x*314,turn)]
	var studs := []
	var holes := []
	for x in [304,346]:
		var spot := Vector3(x,93.1,218)
		holes.append(K.circle(5,Vector2(x,218),20))
		studs.append(F.turn([[0,2],[10,2],[10,4],[0,4]],spot))
		studs.append(F.turn([[0,4],[8,4],[8,10],[7,11],[0,11]],spot,Basis.IDENTITY,6))
		# Cast risers below the removable cable stay.
		var h := 49 if x==304 else 45
		studs.append(F.turn([[0,-h],[11,-h],[10,-h+7],[10,-3],[12,-2],[0,-2]],spot))
	var gusset := PackedVector2Array([Vector2(2,95),Vector2(2,121),Vector2(21,95)])
	for x in [-34,34]:
		support.append(F.piece(K.extrude(gusset,3),origin+turn.x*x,turn*Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)))
	var foot := BlockHead._at(K.rounded_rect(94,64,5),Vector2(311,201))
	support.append(F.piece(BlockHead._drilled(foot,holes,4),Vector3.UP*93.1,FLAT))
	out["ShiftCableBracket"]=[K.merge(support),Color("#373738"),.55,Vector3.UP*.23]
	out["ShiftCableSeats"]=[K.merge(studs),Color("#88847e"),.62,Vector3.UP*.09]


## Upper linkage from 1000639459, 1000639458 and the seven-screw
## exploded view 1000639456. The two arms point back toward the bell.
## The long lever steps up over the shorter crossover at the weight.
static func _lever(out:Dictionary,weighted:bool) -> void:
	var origin := SELECTOR if weighted else CROSSOVER
	var direction := (Vector3(-23,0,-59) if weighted else Vector3(-19,0,-29)).normalized()
	var across := direction.cross(Vector3.UP)
	var plane := Basis(direction,across,Vector3.DOWN)
	var pivot := origin+Vector3.UP*29
	var arm := []
	var length := 63.0 if weighted else 34.0
	var lift := 29.0 if weighted else 0.0
	var head := pivot+direction*length+Vector3.UP*lift
	var blank := K.circle(13)
	blank.append_array(K.circle(9,Vector2(17 if weighted else length,0)))
	blank=Geometry2D.convex_hull(blank)
	blank.resize(blank.size()-1)
	arm.append(F.piece(BlockHead._drilled(blank,[K.circle(6)],6),pivot,plane))
	if weighted:
		# Bent link has two parallel flats and one continuous angled web.
		var fold := PackedVector2Array([Vector2(15,-3),Vector2(25,-3),Vector2(41,lift-3),
			Vector2(64,lift-3),Vector2(64,lift+3),Vector2(38,lift+3),Vector2(22,3),Vector2(15,3)])
		arm.append(F.piece(K.extrude(fold,17),pivot,Basis(direction,Vector3.UP,across)))
		var mass := K.circle(44,Vector2.ZERO,52,-PI*.5,PI*.5)
		mass.append_array(PackedVector2Array([Vector2(-4,41),Vector2(-4,-41)]))
		arm.append(F.piece(K.extrude(mass,11),head-direction*6-Vector3.UP*2,plane))
		arm.append(F.piece(K.extrude(K.circle(42,Vector2.ZERO,48,-PI*.5,PI*.5),1.5),
			head-direction*6-Vector3.UP*8,plane))
	# Pin heads above the replaceable shaft seal. Each cable post has a
	# neck, a retention lip and a smaller peened end.
	arm.append(F.turn([[0,2.8],[8,2.8],[8,4],[6.8,4.6],[6.8,5.2],[0,5.2]],pivot))
	arm.append(F.turn([[0,2.8],[8.5,2.8],[8.5,5],[6,6],[4.1,6],[4.1,15],
		[3.4,15],[3.4,16.3],[4.1,16.3],[4.1,17.6],[3.6,18],[0,18]],head))
	arm.append(F.turn([[5.9,-4],[10,-4],[10,-2.8],[5.9,-2.8],[5.9,-4]],pivot))
	var colour := Color("#aea89a") if weighted else Color("#444345")
	out["SelectorArm" if weighted else "CrossoverArm"]=[K.merge(arm),colour,.64,Vector3.UP*.28]


static func _tower(out:Dictionary) -> void:
	var rim := PackedVector2Array([Vector2(-60,-45),Vector2(-34,-45),Vector2(-26,-55),
		Vector2(36,-55),Vector2(42,-45),Vector2(58,-45),Vector2(65,-36),Vector2(65,1),
		Vector2(71,8),Vector2(71,16),Vector2(64,22),Vector2(54,22),Vector2(37,50),
		Vector2(31,58),Vector2(-31,58),Vector2(-38,52),Vector2(-56,22),
		Vector2(-65,21),Vector2(-72,16),Vector2(-72,8),Vector2(-66,0),Vector2(-66,-36)])
	var plate := []
	var bolts := []
	var bores := []
	var ends := []
	var internals := []
	# PL Fig. 201, seven installed flange bolts. 6100298.
	var screw:=Fastener.make(8,1.25,40,7.5,8)
	for v in BOLTS:
		bores.append(K.circle(4.4,v,20))
		var p := C+FLAT*Vector3(v.x,v.y,0)
		plate.append(F.turn([[4.4,7],[9,7],[8,9],[4.4,9],[4.4,7]],p))
		bolts.append(Fastener.place(screw,p+Vector3.UP*9,Vector3.UP))
	for p:Vector3 in [CROSSOVER,SELECTOR]:
		bores.append(K.circle(7,Vector2(p.x-C.x,p.z-C.z)))
		plate.append(F.turn([[7,7],[16,7],[14,12],[12,19],[12,22],[7,22],[7,7]],p))
		var wedge := PackedVector2Array([Vector2(11,8),Vector2(22,8),Vector2(11,19)])
		for j in 6:
			var b := Basis(Vector3.UP,j*PI/3)
			plate.append(F.piece(K.extrude(wedge,2.6),p,b))
		internals.append(F.turn([[0,-16],[6.9,-16],[6.9,24],[5.7,25],[5.7,32],[0,32]],p))
		ends.append(F.turn([[6.9,22],[11,22],[11,23],[10,24],[9,25],[6.9,25],[6.9,22]],p))
		_lever(out,p==SELECTOR)
	plate.append(F.piece(BlockHead._drilled(rim,bores,8),C+Vector3.UP*4,FLAT))
	for v in [Vector3(6,0,-15),Vector3(9,0,25)]:
		plate.append(F.turn([[0,7],[9,7],[8.4,10],[8,14],[7,15],[0,15]],C+v))
		for i in 6:
			var b:=Basis(Vector3.UP,TAU*i/6)
			plate.append(F.piece(K.extrude(PackedVector2Array([Vector2(7,8),Vector2(15,8),Vector2(7,13)]),2),C+v,b))
	# Vent in Fig. 208 behind the selector's raised section.
	plate.append(F.turn([[0,7],[7,7],[6,12],[5,14],[5,20],[6,21],[6,24],[4,24],[4,16],[0,16]],C+Vector3(-16,0,-32)))
	var shaft := C+Vector3(-49,-11,0)
	internals.append(_tube(shaft,shaft+Vector3.RIGHT*98,5))
	for x in [-25,2,23]:
		internals.append(F.turn([[5,-6],[10,-6],[11,-4],[11,4],[10,6],[5,6],[5,-6]],C+Vector3(x,-11,0),AX))
	out["SelectorFinger"]=[K.merge([F.plate(8,14,1.4,10,C+Vector3(2,-18,2)),
		F.plate(9,8,1,23,C+Vector3(2,-10,2))]),ZINC,.76,Vector3.UP*.17]
	internals.append(F.plate(14,10,2,22,C+Vector3(19,-13,14)))
	var springs := [F.piece(K.helix(7,17,5,1.4),C+Vector3(-45,-11,0),AX),
		F.piece(K.helix(7,15,5,1.4),C+Vector3(31,-11,0),AX)]
	out["ShiftPlate"]=[K.merge(plate),CAST,.58,Vector3.UP*.236]
	out["ShiftPlugs"]=[K.merge(ends),Color("#222631"),.06,Vector3.UP*.282]

	out["SelectorDetent"]=[K.merge(internals),DARK,.64,Vector3.UP*.19]
	out["SelectorSprings"]=[K.merge(springs),ZINC,.86,Vector3.UP*.19]
	out["ShiftPlateBolts"]=[K.merge(bolts),ZINC,.8,Vector3.UP*.34]


static func build() -> Dictionary:
	var out := {}
	_rails(out)
	_tower(out)
	_cable_support(out)
	return out
