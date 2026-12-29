## PL 2004 VIN S Steering, 2.4L Turbo Figs. 20 and 22, assembly 5290977AF.
## The cameras of both drawings are solved from the bosses of the block and
## bedplate to about 1 mm. refs/30-charge-pipes/00 shows the lower ends from
## below, its camera is solved from the pan's rib grid and the crossmember.
## The top of the return hose follows 00-engine-bay/05.
## Figure and photo agree within 2 mm on the return hose. The front end of the pressure hose follows
## the photo, the drawing has it 20 to 30 mm further inboard and steeper.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const A = preload("res://scripts/parts/accessories.gd")
const Brace = preload("res://scripts/parts/bending_brace.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const PAD := BlockHead.BRACE_PADS[0]
const SHEET := 3.0
const HOSE_R := 8.0
const TUBE_R := 5.0
const CRIMP_LENGTH := 40.0
## Screw seat of the hose bracket. PL 19-46 Fig. 22 puts it on the first
## boss of the bending brace, through brace and bracket into the bedplate.
const BOLT := Vector3(PAD.x,PAD.y,PAD.z-Brace.LAND-SHEET)
## Steel tube from the pump down to the clip of the bracket and the upper crimp.
const TUBE := [Vector3(-269,107,-297),Vector3(-257,85,-300),Vector3(-235,75,-292),Vector3(-207,70,-272),
	Vector3(-181,68,-252),Vector3(-163,76,-240),Vector3(-147,89,-229),Vector3(-131,97,-220),Vector3(-113,98,-213),
	Vector3(-82,93,-202),Vector3(-55,87,-193),Vector3(-37,73,-186),Vector3(-28,53,-181),Vector3(-23,34,-178)]
const CLIP := [Vector3(-21,30,-178),Vector3(-9.5,12,-176.5)]
const CRIMP := [Vector3(15,-22,-172),Vector3(41.5,-52,-171)]
## Rubber from the upper crimp to the lower one, which lies in front of the hot pipe's elbow.
const PRESSURE_HOSE := [Vector3(65,-75,-170),Vector3(90,-99,-169),Vector3(111,-120,-166.5),Vector3(127,-140,-163.5),Vector3(141,-156.5,-160)]
const FRONT := Vector3(157.5,-165.9,-155.7)
const FRONT_END := Vector3(197.2,-170.0,-156.9)
## Return hose from the reservoir, in front of the pressure hose, down to the crimp at the front clamp.
const RETURN_HOSE := [Vector3(-200,184,-278.3),Vector3(-199,167,-276.4),Vector3(-194,149.5,-276),Vector3(-184.5,131.5,-275),
	Vector3(-174.5,118,-271),Vector3(-165,106,-261),Vector3(-154,98,-250),Vector3(-139,92,-240.5),Vector3(-120,88,-227),
	Vector3(-100,80.5,-216),Vector3(-77,70.5,-208),Vector3(-57.5,58,-203),Vector3(-41,43,-200),Vector3(-28,26,-197),
	Vector3(-16.5,6,-194.5),Vector3(-1,-17,-191),Vector3(18,-40,-188.5),Vector3(42,-63,-187.5),Vector3(63,-87,-187),
	Vector3(81,-111,-187),Vector3(105,-138.5,-185),Vector3(127.7,-160,-184),Vector3(152.4,-173,-187),Vector3(173.3,-179.2,-191.5),
	Vector3(196,-185,-192.8),Vector3(217.8,-189,-188),Vector3(238.5,-188.4,-174.5),Vector3(252.3,-184.4,-153),Vector3(258.3,-181.5,-132.5)]


static func frame(axis:Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP,axis.normalized()))


## Crimped joint of rubber and steel, 40 mm long. The ringed half grips the hose, the
## smooth half carries the tube. The axis points from the hose to the tube.
static func crimp(at:Vector3,axis:Vector3) -> Array:
	var profile := [[8.05,0],[9.4,0]]
	for y:float in [0.0,4.6,9.2,13.8]:
		profile.append_array([[9.4,y+.3],[10.3,y+1.0],[10.3,y+3.4],[9.4,y+4.1]])
	profile.append_array([[9.6,18.6],[11.2,19.6],[11.2,34.5],[10.2,36.4],[6.6,37.6],[6.6,CRIMP_LENGTH],[TUBE_R+.06,CRIMP_LENGTH],[TUBE_R+.06,20],[8.05,20],[8.05,0]])
	return F.turn(profile,at,frame(axis),28)


static func pressure_path() -> PackedVector3Array:
	var seat := A.pressure_seat()
	var axis := A.PRESSURE_AXIS
	var path := PackedVector3Array([seat-axis*16,seat+axis*14])
	var points := PackedVector3Array([seat+axis*18,seat+axis*26])
	for p:Vector3 in TUBE: points.append(p)
	for p:Vector3 in CLIP: points.append(p)
	points.append(CRIMP[0])
	path.append_array(K.spline(points,6))
	path.append(CRIMP[0]+CRIMP[0].direction_to(CRIMP[1])*18)
	return path


static func pressure_hose_path() -> PackedVector3Array:
	var down:Vector3 = CRIMP[0].direction_to(CRIMP[1])
	var out := FRONT.direction_to(FRONT_END)
	var points := PackedVector3Array([CRIMP[1]-down*18,CRIMP[1]])
	for p:Vector3 in PRESSURE_HOSE: points.append(p)
	points.append_array([FRONT,FRONT+out*18])
	return K.spline(points,6)


static func return_path() -> PackedVector3Array:
	var port := A.return_root()
	var points := PackedVector3Array([port+A.RETURN_AXIS*23,port+A.RETURN_AXIS*36])
	for p:Vector3 in RETURN_HOSE: points.append(p)
	points.append(RETURN_HOSE[-1]+Vector3(.5,1,19))
	return K.spline(points,5)


static func _fittings() -> ArrayMesh:
	var parts := []
	var seat := A.pressure_seat()
	var nut := Basis(Quaternion(Vector3.UP,A.PRESSURE_AXIS))
	# Nose, sealing land, hollow hex tube nut and rolled outlet.
	parts.append(F.turn([[5.15,-15],[6.3,-15],[7,-14],[7,-11],[6.5,-10.5],[6.5,-9],
		[7.3,-8.5],[7.3,.05],[10,.05],[10,1.9],[5.15,1.9],[5.15,-15]],seat,nut))
	parts.append(F.turn([[5.95,1.9],[10,1.9],[11.1,2.7],[11.1,12],[10,13],[5.95,13],[5.95,1.9]],seat,nut,6))
	parts.append(F.turn([[5.15,13],[7.6,13],[7.6,14.5],[6.9,15],[5.15,15],[5.15,13]],seat,nut))
	parts.append(crimp(CRIMP[1],CRIMP[1].direction_to(CRIMP[0])))
	# Reservoir spring clamp seats above the molded bead on the barb.
	var clip := A.return_root()+A.RETURN_AXIS*29
	var band := Basis(Quaternion(Vector3.DOWN,A.RETURN_AXIS))
	parts.append(F.turn([[8.1,-4],[9,-4],[9,4],[8.1,4],[8.1,-4]],clip,band))
	for sign_x in [-1,1]:
		var ear := clip+band*Vector3(2*sign_x,1.6*sign_x,-11.4)
		parts.append(F.plate(1.5,4,.5,6.2,ear,band*Basis(Vector3.UP,-.19*sign_x)))
	return K.merge(parts)


## Pressed bracket of Fig. 22: a flange on the first boss of the brace, folded forward along
## its inboard side into an arm that rises beside the crimp to a saddle round the tube.
static func _retainer() -> ArrayMesh:
	var a:Vector3 = CLIP[0]
	var b:Vector3 = CLIP[1]
	var mid := (a+b)*.5
	var along := Vector3(a.x-b.x,a.y-b.y,0).normalized()
	var side := along.cross(Vector3.FORWARD)
	var edge := PackedVector2Array([Vector2(-24,13.5),Vector2(-20,16.5),Vector2(13,19),Vector2(16.5,16),Vector2(16.5,-13),
		Vector2(2,-21),Vector2(-4,-18),Vector2(-8.5,-11.5)])
	var flange := BlockHead._drilled(Case._dense(Case._fillet(edge,3),4.0),[K.circle(5.6)],SHEET)
	var parts := [F.piece(flange,BOLT+Vector3.BACK*SHEET*.5)]
	# Outline of the arm: along the tube, and forward from the flange.
	var arm := Case._fillet([Vector2(9,31),Vector2(-13,31),Vector2(-72,4),Vector2(-72,0),Vector2(-43,0),Vector2(-24,1.5),Vector2(-11,13),Vector2(9,17)],3)
	parts.append(F.piece(K.extrude(arm,SHEET),Vector3(mid.x,mid.y,BOLT.z+SHEET)-side*(8.4+SHEET*.5),Basis(along,Vector3.FORWARD,side)))
	parts.append(F.turn([[6.9,-10],[8.4,-10],[8.4,10],[6.9,10],[6.9,-10]],mid,frame(b.direction_to(a)),24))
	return K.merge(parts)


## Rubber sleeve in the bracket's clip and the two bands that hold the return hose to the
## pressure hose, Fig. 22: one below the bracket, one above the lower crimp.
static func _ties() -> ArrayMesh:
	var a:Vector3 = CLIP[0]
	var b:Vector3 = CLIP[1]
	var parts := [F.turn([[TUBE_R+.05,-13],[8.6,-13],[9.4,-12],[9.4,-10.6],[6.85,-10.1],[6.85,10.1],[9.4,10.6],[9.4,12],[8.6,13],
		[TUBE_R+.05,13],[TUBE_R+.05,-13]],(a+b)*.5,frame(b.direction_to(a)),24)]
	for pair in [[17,Vector3(47,-58,-170.6)],[21,Vector3(140,-146,-161.6)]]:
		var at:Vector3 = RETURN_HOSE[pair[0]]
		var aim:Vector3 = RETURN_HOSE[pair[0]-1].direction_to(RETURN_HOSE[pair[0]+1])
		parts.append(F.turn([[HOSE_R+.05,-2.6],[HOSE_R+1.1,-2.6],[HOSE_R+1.1,2.6],[HOSE_R+.05,2.6],[HOSE_R+.05,-2.6]],at,frame(aim),24))
		var to:Vector3 = pair[1]-at
		to -= aim*to.dot(aim)
		var gap := to.length()-2*HOSE_R
		if gap>.4: parts.append(F.plate(4.2,gap+1.2,.8,5.2,at+to.normalized()*(HOSE_R+gap*.5),Basis(aim.cross(to.normalized()),to.normalized(),-aim)))
	return K.merge(parts)


static func build() -> Dictionary:
	var pressure := K.tube(pressure_path(),TUBE_R,20,false)
	var path := return_path()
	var hose := K.tube(path,HOSE_R,24,false)
	var cuff := F.turn([[5.7,0],[HOSE_R,0],[HOSE_R,.8],[5.7,.8],[5.7,0]],
		A.return_root()+A.RETURN_AXIS*23,Basis(Quaternion(Vector3.UP,A.RETURN_AXIS)),24)
	var rubber := K.merge([[hose],cuff])
	var bolt := [Bolt.place(Bolt.make(10,1.5,30,9.0,10.5),BOLT,Vector3.FORWARD)]
	return {
		"PSPressureTube":[pressure,Color("#99978e"),.73],
		"PSLineFittings":[_fittings(),Color("#b1ad9e"),.75],
		"PSReturnHose":[rubber,Color("#25272a"),.08],
		"PSPressureHose":[K.tube(pressure_hose_path(),HOSE_R,24,false),Color("#25272a"),.08],
		"PSLineRetainer":[_retainer(),Color("#807f79"),.69],
		"PSHoseTies":[_ties(),Color("#1d1f22"),.1],
		"PSRetainerBolt":[K.merge(bolt),Color("#a4a5a0"),.78]}
