## PL 21-126, Figs. 200–202. Modern Performance 1898_5539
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
# PL 21-126 Fig. 200, viewed from above the other side of the deck.
# Both the cover and the case drill from these same seven coordinates (underside, PL Fig. 201).
const BOLTS := [Vector2(-54,-37),Vector2(7,-47),Vector2(52,-37),Vector2(62,12),
	Vector2(25,50),Vector2(-26,50),Vector2(-63,12)]
const CROSSOVER := C+Vector3(33,0,-23)
const SELECTOR := C+Vector3(-12,0,10)
const LEVER_ANGLE := .29
const CAM_THROW := 6.5 / sin(LEVER_ANGLE)
const CAST := Color("#979999")
const DARK := Color("#50575e")
const ZINC := Color("#b8baba")
const BRASS := Color("#bd914e")
const RAIL := Vector3(0,44,87)
const SHORT := Vector3(0,67,17)
# The short rail reaches inside both 5080909AA sleeves. Leave its
# installed clip just inboard of the end-housing socket.
const SHORT_FRONT := 378.0
const SHORT_END := 515.0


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
	var bridge := PackedVector2Array([Vector2(r+3,-15),Vector2(l-10.05,-8),Vector2(l-10.05,8),Vector2(r+3,15)])
	arm.append(F.piece(K.extrude(bridge,6),hub,pose))
	# Both faces are webbed into the raised rail eye. Stay inside the
	# sleeve width at the tips, where the blocker rings pass the shoe.
	for face in [-1,1]:
		for side in [-1,1]:
			var toe:Vector3 = hub+radial*(r+5)+tangent*(side*12)+Vector3.RIGHT*(face*2.9)
			var root:Vector3 = seat-radial*10.2+tangent*(side*6)+Vector3.RIGHT*(face*4.2)
			arm.append(_tube(toe,root,1.35))
		arm.append(F.turn([[9.8,-.75],[11.6,-.75],[11.6,.75],[9.8,.75],[9.8,-.75]],
			seat+Vector3.RIGHT*face*10.2,AX))
	if id=="5R":
		# The broad Y shoulders of the 5/R fork peek out over reverse
		# from the open end. Keep the two guide rails independent.
		var wing := PackedVector2Array([Vector2(r+5,-12),Vector2(r+9,-29),
			Vector2(l-11,-14),Vector2(l-10.1,-11),Vector2(l-10.1,11),
			Vector2(l-11,14),Vector2(r+9,29),Vector2(r+5,12)])
		arm.append(F.piece(K.extrude(wing,5.7),hub,pose))
		for side in [-1,1]:
			var tip:Vector3=hub+radial*(r+10)+tangent*side*27
			var eye:Vector3=seat-radial*6+tangent*side*10.5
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
	for row in [[RAIL,342,549],[SHORT,SHORT_FRONT-13,SHORT_END+13]]:
		var p:Vector3 = row[0]
		var a:float = row[1]
		var b:float = row[2]
		var land:=b-6.0 if p==RAIL else SHORT_END-4.0
		shafts.append(F.turn([[0,a],[5.8,a],[6.65,a+1],[6.65,land],[5.8,land],
			[5.8,land+1.3],[6.65,land+1.3],[6.65,b-1],[5.6,b],[0,b]],p,AX))
		var ring := K.circle(8.8,Vector2.ZERO,28,.24,TAU-.24)
		var edge := K.circle(5.9,Vector2.ZERO,28,.24,TAU-.24)
		edge.reverse()
		ring.append_array(edge)
		clips.append(F.piece(K.extrude(ring,1.15),p+Vector3.RIGHT*(land+.64),FACE))
	for row in [[381,78,56],[444,79,39],[505,78,73]]:
		links = []
		var end := Vector3(420,row[1],row[2])
		var seat:Vector3=(SHORT if row[0]==444 else RAIL)+Vector3.RIGHT*row[0]
		var bend := Vector3(seat.x,end.y,end.z)
		# The link meets the fork boss, outside the rail and needle cage.
		var start:=seat+seat.direction_to(bend)*13.02
		links.append(_tube(start,bend,4.1))
		links.append(F.plate(absf(end.x-start.x)+7,7,1.5,9,(end+bend)*.5))
		for side in [-1,1]:
			links.append(F.plate(4,10,1,10,end+Vector3(6.2*side,5,0)))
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


# EDV/DDR gearshift control, 5037358AA bracket and two 6100341 screws.
const CABLE_SEATS := [Vector3(305,95.12,241),Vector3(349,95.12,236)]
const CABLE_HEAD := 10.4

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
	var feet := []
	var bolts := []
	var holes := []
	var screw:=Fastener.make(12,1.75,25,CABLE_HEAD,12.4,true)
	for spot:Vector3 in CABLE_SEATS:
		holes.append(K.circle(6.55,Vector2(spot.x,spot.z),24))
		bolts.append(Fastener.place(screw,spot,Vector3.UP))
		# Keep the cast risers on the differential cover, below the
		# removable foot. Leave a blind seat for each threaded shank.
		var h := 57 if spot.x==305 else 66
		feet.append(F.turn([[0,-h],[11,-h],[10.8,-h+7],[10.8,-6],
			[12.25,-4.03],[6.25,-4.03],[6.25,-28],[0,-28]],spot))
	var gusset := PackedVector2Array([Vector2(2,95),Vector2(2,121),Vector2(21,95)])
	for x in [-34,34]:
		support.append(F.piece(K.extrude(gusset,3),origin+turn.x*x,turn*Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)))
	var foot := BlockHead._at(K.rounded_rect(100,88,5),Vector2(313,211))
	support.append(F.piece(BlockHead._drilled(foot,holes,4),Vector3.UP*93.1,FLAT))
	out["ShiftCableBracket"]=[K.merge(support),Color("#373738"),.55,Vector3.UP*.23]
	out["ShiftCableSeats"]=[K.merge(feet),CAST,.62,Vector3.ZERO]
	out["ShiftCableBolts"]=[K.merge(bolts),ZINC,.78,Vector3.UP*.30]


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
		plate.append(F.turn([[4.4,7],[9,7],[8,8.97],[4.4,8.97],[4.4,7]],p))
		bolts.append(Fastener.place(screw,p+Vector3.UP*9,Vector3.UP))
	for p:Vector3 in [CROSSOVER,SELECTOR]:
		bores.append(K.circle(7,Vector2(p.x-C.x,p.z-C.z)))
		plate.append(F.turn([[7,7],[16,7],[14,12],[12,19],[12,22],[7,22],[7,7]],p))
		var wedge := PackedVector2Array([Vector2(11,8),Vector2(22,8),Vector2(11,19)])
		for j in 6:
			var b := Basis(Vector3.UP,j*PI/3)
			plate.append(F.piece(K.extrude(wedge,2.6),p,b))
		internals.append(F.turn([[0,-.25],[6.86,-.25],[6.86,24],[5.7,25],[5.7,31.75],[0,31.75]],p))
		ends.append(F.turn([[6.94,22.03],[11,22.03],[11,23],[10,24],[9,24.96],[6.94,24.96],[6.94,22.03]],p))
		_lever(out,p==SELECTOR)
	plate.append(F.piece(BlockHead._drilled(rim,bores,7.95),C+Vector3.UP*4,FLAT))
	for v in [Vector3(6,0,-15),Vector3(9,0,25)]:
		plate.append(F.turn([[0,7],[9,7],[8.4,10],[8,14],[7,15],[0,15]],C+v))
		for i in 6:
			var b:=Basis(Vector3.UP,TAU*i/6)
			plate.append(F.piece(K.extrude(PackedVector2Array([Vector2(7,8),Vector2(15,8),Vector2(7,13)]),2),C+v,b))
	# Vent in Fig. 200 behind the selector's raised section.
	plate.append(F.turn([[0,7],[7,7],[6,12],[5,14],[5,20],[6,21],[6,24],[4,24],[4,16],[0,16]],C+Vector3(-16,0,-32)))
	# Fig. 201, underside. The selector sleeve travels on the rod.
	# The finger traverses the three open slots only after returning
	# to neutral. Keep the finger clear of the bottom of each slot.
	var shaft := C+Vector3(-49,-8,-10)
	internals.append(_tube(shaft,shaft+Vector3.RIGHT*98,4.25))
	for x in [-25,22,42]:
		internals.append(F.turn([[4.25,-4],[7.4,-4],[7.4,4],[4.25,4],[4.25,-4]],C+Vector3(x,-8,-10),AX))
	var carriage:=[F.turn([[4.4,-5],[7.15,-5],[7.15,5],[4.4,5],[4.4,-5]],C+Vector3(2,-8,-10),AX),
		F.plate(9.8,5.5,1,46,C+Vector3(2,-8,18.5))]
	# The selector cam pin swings in an elongated window on the
	# carriage. The crank throw follows the modeled sleeve stroke.
	var coupler:=BlockHead._drilled(K.rounded_rect(20,12,2),
		[BlockHead._at(K.rounded_rect(4.9,7.2,2.2),Vector2(-4,0))],5.5)
	carriage.append(F.piece(coupler,Vector3(410,97,69.25),FLAT))
	var cam:=[F.turn([[0,-3.3],[4,-3.3],[4,-.25],[0,-.25]],SELECTOR),
		F.plate(7,2.7,1.2,CAM_THROW,SELECTOR+Vector3(0,-2.8,CAM_THROW*.5)),
		F.turn([[0,-10.3],[1.85,-10.3],[2.2,-9.9],[2.2,-4],[0,-4]],SELECTOR+Vector3.BACK*CAM_THROW)]
	out["SelectorCam"]=[K.merge(cam),DARK,.7,Vector3.UP*.22]
	out["SelectorCarrier"]=[K.merge(carriage),ZINC,.76,Vector3.UP*.19]
	out["SelectorFinger"]=[K.merge([F.plate(8,9.7,1.4,8.8,C+Vector3(2,-17,2)),
		F.plate(8.6,1.3,.55,8.8,C+Vector3(2,-11.45,2))]),ZINC,.76,Vector3.UP*.17]
	var springs := [F.piece(K.helix(5.6,14,5,1.15),C+Vector3(-44,-8,-10),AX),
		F.piece(K.helix(5.6,10,5,1.15),C+Vector3(27,-8,-10),AX)]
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
