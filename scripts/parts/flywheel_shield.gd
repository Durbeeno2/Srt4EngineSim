## 2004 PL, EDV/DDR T850-120 item 4 (04660925AA), and the oil pan
## structural collar (04792251AC, serviced by 04891641AA). PL 9-140
## Fig. 87, 21-63..65 Figs. 16–20 and 21-81 Figs. 78, 79. The two parts
## close the engine side of the clutch cavity and stay still as the drive
## rotates. The plate is traced from the MoparPartsGiant photo of 4660925AA
## and agrees with the holes of the bellhousing to half a millimetre. The
## collar follows the four photos of 4891641AA, solved together to 2 px
## (about 1 mm). Gauges and wall thickness are estimates.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const FACE := Fit.FACE
const THICK := BlockHead.REAR_PLATE_THICKNESS
const SCREW := BlockHead.SHIELD_SCREW
const REGISTER := 43.6
const FRONT := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const X := Vector3.RIGHT
const Y := Vector3.UP
const GRAY := Color("#8b8b83")
# Studs through the shelf of the collar into the two legs of the oil pan.
# The front leg is longer, so the shelf falls 9 mm toward the front.
const LEGS := BlockHead.PAN_LEGS
const STUD_X := LEGS[0].x
const STUD_Z := LEGS[0].z
const SHELF := 4.0
# The collar is drawn at the scale of its photos, which read 1.8 % small.
# _scaled() brings it to the engine. These are the legs in that drawing.
const RAW := Fit.RAW
const LEG_X := RAW-(FACE-STUD_X)/Fit.SCALE
const LEG_Z := STUD_Z/Fit.SCALE
const LEG_Y := [LEGS[0].y/Fit.SCALE,LEGS[1].y/Fit.SCALE]
const SLOPE := (LEGS[0].y-LEGS[1].y)/(LEGS[0].z-LEGS[1].z)
const CLAMP_THICKNESS := 2.0
const SIDE_TRAVEL := .22
# Engine side of the box around the pan legs, and the lip above it.
const RIM_X := 175.2
const LIP := 3.4
const BOX_TOP := -88.0


## Shared by the bridge, vertical studs and both steering-line clips.
## Drop clear of the oil pan and flywheel before sliding sideways.
static func collar_offset(t:float) -> Vector3:
	var drop := .098*smoothstep(0,.035,t)+.53*t+.135*smoothstep(0,.12,t)
	return Vector3(SIDE_TRAVEL*smoothstep(.32,.61,t),-drop,0)


## Lower face of the shelf. Side is 1 at the firewall and −1 at the radiator.
static func stud_seat(side:int) -> float:
	return LEGS[0 if side>0 else 1].y-SHELF*Fit.SCALE


static func stud_head(side:int) -> float:
	return stud_seat(side)-CLAMP_THICKNESS-.06


static func pipe_seat(side:int) -> float:
	return stud_head(side)-6.15


static func _hole(i:int) -> Vector2:
	return Fit.face(Case.EARS[i])


static func _scaled(piece:Array) -> Array:
	var xf:=Transform3D(Basis.from_scale(Vector3.ONE*Fit.SCALE),X*(FACE-RAW*Fit.SCALE)*K.MM)
	return [piece[0],xf*(piece[1] if piece.size()>1 else Transform3D.IDENTITY)]


## Stamped plate, viewed toward the engine in (−Z, Y). The legs run beside
## the crank opening down to the oil pan rail.
const PLATE_EDGE := [Vector2(-139.3,-61.6),Vector2(-151.5,-26),Vector2(-153,6.3),Vector2(-155,12.6),Vector2(-160.1,18.4),
	Vector2(-170.2,20.4),Vector2(-174.8,22.9),Vector2(-179.8,28.6),Vector2(-181.4,34.9),Vector2(-180.3,41.6),
	Vector2(-177.3,46),Vector2(-173.1,49.1),Vector2(-163.5,52.2),Vector2(-161.7,56.4),Vector2(-170.4,107),
	Vector2(-83,192.6),Vector2(-79.5,195),Vector2(-34.2,210.2),Vector2(-26.5,210.6),Vector2(-20,207.1),
	Vector2(-14.4,199.3),Vector2(-10,197),Vector2(75,197.7),Vector2(86.5,195.7),Vector2(90.5,192),
	Vector2(116.1,144.2),Vector2(217.4,81.6),Vector2(223.3,74.1),Vector2(224.4,67.9),Vector2(222.9,60.9),
	Vector2(199.9,-4.4),Vector2(194.1,-11.6),Vector2(176.5,-24.7),Vector2(173.5,-43.5),Vector2(165.4,-59.3),
	Vector2(160.6,-61.6),Vector2(93,-61.6),Vector2(88.3,-56.5)]
const PLATE_BACK := [Vector2(-89.5,-56.5),Vector2(-94,-61.6)]


## From the photo of the plate to the engine. The feet stay on the pan rail.
static func _plate(v:Vector2) -> Vector2:
	var turn:=Fit.ROLL-.141372
	var p:=Vector2(v.x-v.y*turn,v.y+v.x*turn)*Fit.SCALE
	return Vector2(p.x,v.y+.9 if v.y< -60 else p.y)


static func _shield() -> ArrayMesh:
	var outline:=[]
	for v in PLATE_EDGE: outline.append(_plate(v))
	for i in 49:
		var a:=PI*i/48.0
		outline.append(_plate(Vector2(-.6,4.6)+Vector2(cos(a),sin(a))*88.0))
	for v in PLATE_BACK: outline.append(_plate(v))
	var holes:Array=[K.circle(REGISTER,Starter.REGISTER,72),K.circle(3.35,SCREW,24)]
	# Close holes for the two upper case screws, open ones at the eye, the
	# starter ears and the bending brace.
	for spec in [[12,6.6],[1,6.5],[3,7.85],[11,7.9],[10,9.4],[9,7.85],[8,8.0]]:
		holes.append(K.circle(spec[1],_hole(spec[0]),28))
	# Inset both clamping faces by 0.02 mm to avoid coincident triangles.
	return BlockHead._drilled(Case._dense(Case._fillet(outline,2)),holes,THICK-.04)


# Bell side of the collar in (−Z, Y): edge with the two notched windows over
# the pan rail, then the cored pockets. The first belongs to the deep ear.
const COLLAR_EDGE := [Vector2(-133,-64.5),Vector2(-85,-64.5),Vector2(-82,-69.7),Vector2(-76,-69.7),Vector2(-74.5,-76.3),
	Vector2(-60.5,-76.3),Vector2(-60,-69.5),Vector2(-49,-69.5),Vector2(-41,-77.5),Vector2(41,-77.5),Vector2(47,-69),
	Vector2(58,-69),Vector2(59.5,-75.7),Vector2(73,-75.7),Vector2(75,-69),Vector2(79,-69),Vector2(82,-64.5),
	Vector2(159,-64.5),Vector2(138,-107),Vector2(132,-117),Vector2(99,-151),Vector2(60,-158),Vector2(20,-162.3),
	Vector2(-20,-157.5),Vector2(-60,-151),Vector2(-100,-142),Vector2(-134,-121),Vector2(-141,-107),Vector2(-146,-84),
	Vector2(-147,-78)]
const EAR_POCKET := [Vector2(-121,-92),Vector2(-101,-92),Vector2(-99.5,-130),Vector2(-121,-119.5),Vector2(-116.5,-113.5),
	Vector2(-114.6,-106),Vector2(-116.5,-98.5)]
const COLLAR_POCKETS := [
	[Vector2(-97,-90.5),Vector2(-61,-90.5),Vector2(-61,-123),Vector2(-96,-123)],
	[Vector2(-95,-127.5),Vector2(-62,-127.5),Vector2(-62,-138.5),Vector2(-94,-137.5)],
	[Vector2(-57,-91),Vector2(-11,-91),Vector2(-11,-95),Vector2(-57,-128.5)],
	[Vector2(-5.5,-104),Vector2(1.5,-104),Vector2(52,-142.5),Vector2(50,-145.5),Vector2(-50.5,-139.5),Vector2(-52,-136.5)],
	[Vector2(8,-91),Vector2(58,-91),Vector2(59.5,-137),Vector2(8,-95.5)],
	[Vector2(64.5,-90.5),Vector2(97,-90.5),Vector2(98,-131),Vector2(64.5,-131)],
	[Vector2(65,-136.5),Vector2(97,-136.5),Vector2(97.5,-147),Vector2(65,-145)]]
const TROUGH := 20.0
const WALL := 3.5


## Upper face of the sloping shelf at −Z.
static func _floor(s:float) -> float:
	return LEG_Y[0]-SLOPE*(s+LEG_Z)


## Pad between the two pan legs: engine side of the box at a height.
static func _pad(y:float) -> float:
	return lerpf(184.0,194.5,clampf((y+140.0)/48.0,0,1))+maxf(0,y+92.0)*1.1


## Bell side of the walls behind the pockets.
static func _back(s:float,y:float) -> float:
	for side in [-1,1]:
		var d:float=absf(s-side*LEG_Z)
		if d<TROUGH+WALL: return LEG_X+sqrt(maxf(0,pow(TROUGH+WALL,2)-d*d))
	return _pad(y)+WALL


## Moves every vertex on the engine side of a prism onto a surface.
static func _onto(piece:Array,middle:float,surface:Callable) -> Array:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var place:Transform3D=piece[1] if piece.size()>1 else Transform3D.IDENTITY
	for v in piece[0].get_faces():
		var p:Vector3=(place*v)/K.MM
		if p.x<middle: p.x=surface.call(-p.z,p.y)
		st.add_vertex(p*K.MM)
	return [K._finish(st)]


static func _wall(parts:Array) -> void:
	var lugs:=[_hole(4)/Fit.SCALE,_hole(7)/Fit.SCALE]
	var ear:=Case._dense(Case._fillet(EAR_POCKET,2.5))
	var pockets:=[]
	for polygon in COLLAR_POCKETS: pockets.append(Case._dense(Case._fillet(polygon,2.5),5.0))
	var edge:=Case._dense(Case._fillet(COLLAR_EDGE,2.5))
	parts.append(F.piece(BlockHead._drilled(edge,[K.circle(7,lugs[0],32),K.circle(6.8,lugs[1],32),ear]+pockets,LIP),
		X*(RAW-LIP*.5),FRONT))
	# Ribs from the face to the engine side of the box.
	var box:=Case._dense(PackedVector2Array([Vector2(-98.5,BOX_TOP-.6),Vector2(100.5,BOX_TOP-.6),Vector2(97,-149),
		Vector2(62,-149.5),Vector2(-60,-142.5),Vector2(-97.5,-140.5)]),5.0)
	parts.append(_onto(F.piece(BlockHead._drilled(box,pockets,20),X*(RAW-LIP-9.9),FRONT),200,_back))
	# Deep rear ear with its cored back.
	var block:=Case._dense(Case._fillet([Vector2(-144.6,-97),Vector2(-141,-88),Vector2(-98,-88),Vector2(-97,-139.5),
		Vector2(-103,-137.5),Vector2(-137,-121.5),Vector2(-143.6,-106)],3))
	parts.append(F.piece(BlockHead._drilled(block,[K.circle(7,lugs[0],32),ear],RAW-LIP-182+.1),X*((RAW-LIP+182)*.5),FRONT))
	parts.append(F.piece(BlockHead._drilled(block,[K.circle(7,lugs[0],32)],6),X*179,FRONT))
	# Front ear stays thin. A bead marks the step below the lip.
	parts.append(F.plate(34,1.6,.5,1.2,Vector3(RAW-LIP-.3,BOX_TOP,-125),FRONT))


## Walls that face the oil pan: two half-round troughs around its legs, the
## raised pad between them and the front end wall.
static func _tray(parts:Array) -> void:
	for side in [-1,1]:
		var outer:=K.circle(TROUGH+WALL,Vector2.ZERO,24,-PI*.5,PI*.5)
		var inner:=K.circle(TROUGH,Vector2.ZERO,24,-PI*.5,PI*.5)
		inner.reverse()
		outer.append_array(inner)
		# Section in (X, −Z), lofted from the box top to the shelf. The pad
		# cuts the flank of the trough beside it.
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var previous:=PackedVector3Array()
		for level:float in [BOX_TOP,-92.0,-200.0]:
			var row:=PackedVector3Array()
			for v in outer:
				var s:float=side*LEG_Z+v.y
				var y:=maxf(level,_floor(s)-1)
				var x:float=LEG_X+v.x
				if s*side<LEG_Z: x=maxf(x,_pad(y)-.02)
				# The end wall leans out toward its top.
				elif side>0: s+=.12*(y+150.0)*v.y/TROUGH
				row.append(Vector3(minf(x,RAW-LIP+.5),y,-s))
			if not previous.is_empty(): BlockHead._strip(st,previous,row)
			previous=row
		parts.append([K._finish(st)])
	var profile:=PackedVector2Array([Vector2(184,-150),Vector2(184,-140),Vector2(194.5,-92),Vector2(198.9,BOX_TOP),
		Vector2(212,BOX_TOP),Vector2(212,BOX_TOP-WALL),Vector2(200,BOX_TOP-WALL),Vector2(198,-93.6),Vector2(187.5,-140),Vector2(187.5,-150)])
	var pad:=SurfaceTool.new()
	pad.begin(Mesh.PRIMITIVE_TRIANGLES)
	pad.set_smooth_group(-1)
	for v in K.extrude(profile,119).get_faces():
		var p:Vector3=v/K.MM
		if p.y<-145: p.y=_floor(-p.z)-1
		pad.add_vertex(p*K.MM)
	parts.append([K._finish(pad)])
	# Box top over the two troughs.
	for side in [-1,1]:
		var roof:=PackedVector2Array([Vector2(212,-28 if side>0 else -21),Vector2(212,21)])
		roof.append_array(K.circle(TROUGH,Vector2(LEG_X,0),14,PI*.42,-PI*.42))
		parts.append(F.piece(K.extrude(roof,WALL),Vector3(0,BOX_TOP-WALL*.5,-side*LEG_Z),F.FLAT))
	var end:=Case._fillet([Vector2(RIM_X,-150),Vector2(RIM_X,-87),Vector2(212,-87),Vector2(212,-150)],3)
	parts.append(F.piece(K.extrude(Case._dense(end),4),Vector3(0,0,-102.6-.12*118.5),Basis(X,Vector3(0,1,-.12),Vector3.BACK)))


## Shelf with the two stud holes, and the three ribs below it.
static func _bridge(parts:Array,studs:Array) -> void:
	var shelf:=Case._dense(Case._fillet([Vector2(RIM_X,-101.5),Vector2(RIM_X,97.5),Vector2(212,97.5),Vector2(212,-101.5)],2))
	var bores:=[]
	for side in [-1,1]: bores.append(K.circle(5.6,Vector2(LEG_X,side*LEG_Z),32))
	var plate:=BlockHead._drilled(shelf,bores,SHELF)
	var sheared:=SurfaceTool.new()
	sheared.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheared.set_smooth_group(-1)
	for v in plate.get_faces():
		var q:Vector3=F.FLAT*v/K.MM
		sheared.add_vertex(Vector3(q.x,q.y+_floor(-q.z)-SHELF*.5,q.z)*K.MM)
	parts.append([K._finish(sheared)])
	for rib in [[-62.0,-150.6],[-1.5,-159.8],[60.5,-157.9]]:
		var under:float=_floor(rib[0])-SHELF+.5
		parts.append(F.piece(K.extrude(PackedVector2Array([Vector2(RIM_X+1,under),Vector2(212,under),
			Vector2(212,rib[1]+1.5),Vector2(208,rib[1]+1.5)]),4),Vector3(0,0,-rib[0])))
	for side in [-1,1]:
		# Spot faces square to the studs.
		var seat:=Vector3(LEG_X,LEG_Y[0 if side>0 else 1]-SHELF,side*LEG_Z)
		parts.append(F.turn([[5.6,0],[11.5,0],[11.5,2.4],[5.6,2.4],[5.6,0]],seat))
		# Two M10 / M8 stepped studs, 54 mm overall (6502564).
		# The steering strap sits above the head. The charge pipe and
		# its M8 nut stack on the smaller thread below it (PL 19-46).
		var h:=Vector3(STUD_X,stud_head(side),side*STUD_Z)
		# The lower threaded end carries the M8 x 1.25 washer nut.
		studs.append(F.piece(K.helix(3.52,8.75,7,.85,7),h-Y*16.1))
		studs.append(F.turn([[0,-17.15],[3.2,-17.15],[3.48,-16.4],[3.48,-6.15],
			[5,-6.15],[5,-1.5],[9.7,-1.5],[9.7,-.25],[9.45,0],
			[5,0],[5,36],[4.15,36.85],[0,36.85]],h))
		studs.append(F.turn([[5,-6.15],[8.6,-6.15],[9.15,-5.65],
			[9.15,-1.5],[5,-1.5],[5,-6.15]],h,Basis.IDENTITY,6))


## Horizontal screw in the deep rear ear, 6101962. The front ear is held by
## the long screw of the bending brace. The length is read from Fig. 16.
static func ear_screw() -> Vector3:
	var p:=_hole(4)
	return Vector3(FACE+(176-RAW)*Fit.SCALE,p.y,-p.x)


static func build() -> Dictionary:
	var plate:=F.piece(_shield(),X*(FACE-THICK*.5),FRONT)
	var seat:=Vector3(FACE+.02,SCREW.y,-SCREW.x)
	var retain:=[Fastener.place(Fastener.make(6,1,16,5.3,6.55),seat,X)]
	var casting: Array = []
	_wall(casting)
	_tray(casting)
	var studs: Array = []
	_bridge(casting,studs)
	var bolts:=[Fastener.place(Fastener.make(12,1.75,70,11.28,12),ear_screw(),-X)]
	var parts:Dictionary=preload("res://scripts/parts/bending_brace.gd").build()
	parts.merge({
		"T850FlywheelShield":[K.merge([plate]),Color("#4a4b4a"),.61,X*.182],
		"T850ShieldScrew":[K.merge(retain),Color("#858587"),.72,X*.182],
		"T850StructuralCollar":[K.merge([_scaled([K.merge(casting)])]),Color("#a3a29c"),.56,X*SIDE_TRAVEL],
		"T850CollarStuds":[K.merge(studs),GRAY,.74,X*SIDE_TRAVEL],
		"T850CollarBolts":[K.merge(bolts),GRAY,.74,-X*.048]
	})
	return parts
