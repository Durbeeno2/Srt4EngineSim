## Front lateral bending brace 04891550AA, PL 21-63 Fig. 16 and 21-81
## Fig. 79. It ties the bedplate to the lower front of the bellhousing.
## Shape and holes come from the three MoparPartsGiant photos, solved
## together to 1 px and scaled by the two bellhousing holes it bolts to.
## Screws 6506019AA (3), 6502874 and 6101962. The length of the last one,
## the lug and the depth of the pockets are estimates.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const X := Vector3.RIGHT
# Contact plane of the upper boss on the flywheel cover plate, and the pads
# on the engine. Local axes: X toward the gearbox, Y up, Z to the radiator.
const SEAT_X := BlockHead.BELL_X
const PADS := BlockHead.BRACE_PADS
const PAD_Z := PADS[0].z
const LAND := 12.2
const TUBE := 14.0
const TUBE_START := -67.3
const TUBE_END := -2.3
const BOSS_START := -20.0
const AX := Basis(Vector3.UP,X,Vector3.FORWARD)
const EDGE := [Vector2(-178.5,103.5),Vector2(-137,103.5),Vector2(-123,90),Vector2(-3.5,87.5),Vector2(-5.5,58),Vector2(-3,45),
	Vector2(-3,8),Vector2(-65,8),Vector2(-71,-13),Vector2(-74,-6),Vector2(-180,85)]
const WINDOW := [Vector2(-97,62),Vector2(-66,62),Vector2(-61,54),Vector2(-67,34.5),Vector2(-74,34)]


## Lower screw axis of the brace on the engine: the lower front ear.
static func origin() -> Vector3:
	var p:=Fit.axis(Vector3(0,Case.EARS[7].x,Case.EARS[7].y))
	return Vector3(SEAT_X,p.y,PAD_Z)


static func upper() -> Vector3:
	var p:=Fit.axis(Vector3(0,Case.EARS[8].x,Case.EARS[8].y))
	return Vector3(SEAT_X,p.y,p.z)


static func lower() -> Vector3:
	var p:=Fit.axis(Vector3(0,Case.EARS[7].x,Case.EARS[7].y))
	return Vector3(SEAT_X,p.y,p.z)


static func _slab(poly:PackedVector2Array,holes:Array,a:float,b:float) -> Array:
	return F.piece(BlockHead._drilled(poly,holes,b-a),origin()+Vector3(0,0,-(a+b)*.5))


static func _outline(poly:Array,radius:float,step:=4.0) -> PackedVector2Array:
	return Case._dense(Case._fillet(poly,radius),step)


static func build() -> Dictionary:
	var o:=origin()
	var top:=upper()
	var tube:=lower()
	var cast:=[]
	var edge:=_outline(EDGE,3)
	var window:=_outline(WINDOW,3)
	var bores:=[]
	for p in PADS: bores.append(K.circle(5.5,Vector2(p.x-o.x,p.y-o.y),28))
	# Web with the machined lands, then its cored front and the raised rim
	# down the outer edge.
	cast.append(_slab(edge,bores+[window],0,6))
	var pockets:=[window]
	for polygon in [[Vector2(-111,85.5),Vector2(-58,84),Vector2(-55,80),Vector2(-61,75),Vector2(-111,75)],
			[Vector2(-111,66),Vector2(-102,66),Vector2(-70,29),Vector2(-73,24),Vector2(-114,58)],
			[Vector2(-34,83),Vector2(-22,83),Vector2(-22,75),Vector2(-34,75)],
			[Vector2(-35,67),Vector2(-22,67),Vector2(-22,59.5),Vector2(-36,59.5)],
			[Vector2(-101,22),Vector2(-93,29),Vector2(-77,14),Vector2(-79,-1)]]:
		pockets.append(_outline(polygon,2.2,3.0))
	cast.append(_slab(edge,bores+pockets,5.98,LAND))
	var rim:=_outline([Vector2(-178.5,103.5),Vector2(-175.5,103.5),Vector2(-175.5,88),Vector2(-74,1.5),Vector2(-74,-6),Vector2(-180,85)],1.2)
	# Spot face of the first screw. Without it no screw head fits there, so
	# its size is an estimate.
	var spot:=K.circle(11.4,Vector2(PADS[0].x-o.x,PADS[0].y-o.y),32)
	for piece:PackedVector2Array in Geometry2D.clip_polygons(BlockHead.Covers._ccw(Array(rim)),spot):
		if absf(BlockHead.Covers._area(piece))>12.0: cast.append(_slab(piece,[],LAND-.02,19))
	# Deep block at the gearbox end with four cored triangles.
	var block:=_outline([Vector2(-72,-15),Vector2(-62,34),Vector2(-55,46),Vector2(-20,58),Vector2(-20,60),Vector2(-5,60),
		Vector2(-6,48),Vector2(-6,2),Vector2(-10,-8),Vector2(-20,-15)],3)
	var cores:=[]
	for polygon in [[Vector2(-61,-8),Vector2(-23,-8),Vector2(-23,-4),Vector2(-32,16),Vector2(-38,16)],
			[Vector2(-61,6),Vector2(-56,6),Vector2(-38,27),Vector2(-41,45),Vector2(-48,45)],
			[Vector2(-27,25),Vector2(-20,6),Vector2(-15,8),Vector2(-14,33),Vector2(-19,33)],
			[Vector2(-34,45),Vector2(-31,31),Vector2(-24,41),Vector2(-24,49)]]:
		cores.append(_outline(polygon,2.4,3.0))
	cast.append(_slab(block,cores,10,36))
	cast.append(_slab(block,[],-3,10.02))
	# Boss for the upper screw and its bridge onto the block.
	var half:=F.turn([[6.7,BOSS_START],[13.5,BOSS_START],[14.2,BOSS_START+.8],[14.2,-.8],[13.5,0],[6.7,0],[6.7,BOSS_START]],top,AX,40)
	cast.append(half)
	cast.append(_slab(_outline([Vector2(BOSS_START,57),Vector2(BOSS_START,86),Vector2(-5,86),Vector2(-5,57)],2),[],9,14))
	# Tube for the long screw, with the gussets to the plate at both ends.
	cast.append(F.turn([[6.7,TUBE_START],[TUBE-.6,TUBE_START],[TUBE,TUBE_START+.6],[TUBE,TUBE_END-.6],[TUBE-.6,TUBE_END],[6.7,TUBE_END],[6.7,TUBE_START]],tube,AX,44))
	cast.append(_slab(_outline([Vector2(TUBE_START,TUBE-3.5),Vector2(TUBE_END,TUBE-3.5),Vector2(TUBE_END,TUBE-.5),Vector2(TUBE_START,TUBE-.5)],.8),[],-14,.5))
	cast.append(_slab(_outline([Vector2(TUBE_START,-TUBE+.2),Vector2(TUBE_END-8,-TUBE+.2),Vector2(TUBE_END-8,-TUBE+3.6),Vector2(TUBE_START,-TUBE+3.6)],.8),[],-14,12))
	for spec in [[TUBE_START,27.0],[TUBE_END-4,26.0]]:
		cast.append(F.piece(K.extrude(PackedVector2Array([Vector2(-16.7,TUBE-1),Vector2(-16.7,0),Vector2(1,0),Vector2(1,spec[1]),Vector2(-2,spec[1])]),4),
			o+X*(spec[0]+2),Basis(Vector3.FORWARD,Vector3.UP,X)))
	# Cylindrical lug under the tube. Its purpose is not shown.
	cast.append(F.turn([[0,-34],[17.3,-34],[18.5,-32.8],[18.5,-8],[0,-8]],o+Vector3(-39.5,0,-1),Basis.IDENTITY,44))
	var long:=[Fastener.place(Fastener.make(12,1.75,120,11.28,12),tube+X*TUBE_START,-X)]
	var short:=[Fastener.place(Fastener.make(12,1.75,70,11.28,12),top+X*BOSS_START,-X)]
	var screws:=[]
	var small:=Fastener.make(10,1.5,30,9.0,10.5)
	# The first pad also holds the steering hose bracket and its screw
	# (PL 19-46 Fig. 22), see steering_pump_lines.gd.
	for p in PADS.slice(1): screws.append(Fastener.place(small,p-Vector3(0,0,LAND),Vector3.FORWARD))
	return {
		"T850BendingBrace":[K.merge(cast),Color("#a5a49e"),.56,Vector3.FORWARD*.12],
		"T850BraceLongBolt":[K.merge(long),Color("#8b8b83"),.74,-X*.12],
		"T850BraceBolt":[K.merge(short),Color("#8b8b83"),.74,-X*.12],
		"T850BraceEngineBolts":[K.merge(screws),Color("#8b8b83"),.74,Vector3.FORWARD*.2]
	}
