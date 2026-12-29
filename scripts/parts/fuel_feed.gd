## 2004 VIN S, PL 14 Figs. 16 and 30, EDV rail plate items 8–9.
## Mopar 5278963AC (three product views), 4762643. The route follows the
## stock engine bay photo within 1 mm: up the front corner of the head
## cover, across the vent hose, round the oil cap and back to the cowl. The
## lower end at the firewall is hidden in it, so its height is an estimate.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Y := Vector3.UP
const STEM := F.FEED_STEM
const AX := F.FEED_AXIS
const ELBOW := 23.7                        # from the stem's bead to the corner of the quick connector
const FIREWALL := Vector3(-257.4,343.2,318)
static var BACK := Vector3(.10,.62,-.78).normalized()
static var EXIT := Vector3(-.434,.884,-.167).normalized()
const ROUTE := [Vector3(-181.9,419.2,-123),Vector3(-187.4,431.9,-123),Vector3(-199.4,447.1,-123.1),Vector3(-213.8,462.9,-118.2),
	Vector3(-226.6,476.1,-102),Vector3(-236.6,483.7,-75),Vector3(-244.3,485.9,-38.7),Vector3(-250,483.8,4.6),Vector3(-252,476.2,53),
	Vector3(-251,462.3,104.5),Vector3(-248.9,442.7,157.6),Vector3(-247.9,417.7,210.6),Vector3(-250.6,386.2,260.8)]
const TRAVEL := Vector3(-.41,.255,-.046)


static func offset(travel:Vector3,t:float,intake:Vector3) -> Vector3:
	# Follow the moving intake until the coupling clears the upset bead.
	var release:=minf(t/.084,1.)
	var pull:=intake*(1.-smoothstep(.084,.18,t))+AX*.0166*release
	return pull+Y*.022*smoothstep(.084,.16,t)+travel*smoothstep(.084,.28,t)


## Straight and elbow sockets have the same shoulder. Leave a bore
## through both seats and a recess for the pale two-tab retainer.
static func _socket(body:Array,locks:Array,p:Vector3,b:Basis) -> void:
	body.append(F.turn([[7.3,-9.2],[9.3,-9.2],[9.7,-8.8],[9.7,-7.5],
		[9.1,-7.1],[9.1,-3.8],[9.55,-3.45],[9.55,-2.4],[9.1,-2.1],
		[9.1,1.5],[8.9,2],[8.9,4.9],[8.5,5.6],[6.4,6.3],
		[3.3,6.3],[3.3,4.45],[5.0,4.45],[5.0,3.8],[5.5,3.55],
		[5.5,2.6],[5.0,2.35],[5.0,.85],[5.5,.65],[5.5,-.35],[5.0,-.7],[6.35,-.7],
		[6.35,-4],[7.3,-4],[7.3,-9.2]],p,b))
	locks.append(F.turn([[6.25,-10.85],[8.4,-10.85],[8.65,-10.4],
		[8.65,-9.35],[7.08,-9.35],[7.08,-4.2],[6.25,-4.2],[6.25,-10.85]],p,b))
	for side in [-1,1]:
		var start:Vector3=p+b.x*side*8.1-b.y*11.1
		locks.append(F.plate(3.6,1.65,.46,5.2,start,b))
		locks.append(F.plate(1.15,6.4,.48,5.2,p+b.x*side*10.6-b.y*8.7,b))
		locks.append(F.plate(2.6,1.7,.55,5.1,start+b.x*side*2.1,b))


## Raised lips on the two ends of the black protective jacket.
static func _ferrule(dst:Array,p:Vector3,axis:Vector3) -> void:
	dst.append(F.turn([[3.3,0],[6.2,0],[6.6,.5],[6.6,2.2],[6.25,2.5],
		[6.25,4],[6.9,4.25],[7.3,5],[7.3,7.4],[7,7.8],[5.45,7.8],
		[5.45,5.5],[3.3,5.5],[3.3,0]],p,Basis(Quaternion(Y,axis))))


## The service guide follows exactly the same path as the physical line.
## Geometry is authored from rail to firewall, opposite the fuel flow.
static func supply() -> PackedVector3Array:
	var p:=STEM+AX*ELBOW+EXIT*12.32
	var q:=FIREWALL+BACK*11.92
	var points:=PackedVector3Array([p])
	points.append_array(PackedVector3Array(ROUTE))
	points.append(q)
	return K.spline(points,5)


static func build() -> Dictionary:
	var elbow:=[]
	var straight:=[]
	var locks:=[]
	var rear_locks:=[]
	_socket(elbow,locks,STEM,F.aim(AX))
	# Socket on the body end faces the chassis line on the passenger
	# side of the firewall. The chassis and fuel tank are off-model.
	var back:=BACK
	_socket(straight,rear_locks,FIREWALL,Basis(Quaternion(Y,back)))
	var center:=STEM+AX*ELBOW
	var knee:=PackedVector3Array([STEM+AX*6.3,STEM+AX*(ELBOW-7)])
	K.append_bend(knee,knee[1]+AX*4,center+EXIT*3,center+EXIT*6.7)
	elbow.append(F.piece(K.tube(knee,6.2,24,false)))
	# Ribbed barrel between the latch and the elbow.
	elbow.append(F.turn([[3.3,5.6],[7.4,5.6],[7.8,6.2],[7.8,8.6],[7.2,9.2],[7.2,11.4],[7.8,12],[7.8,14.2],[7.2,14.8],[7.0,ELBOW-6.5],
		[6.0,ELBOW-5.4],[3.3,ELBOW-5.4],[3.3,5.6]],STEM,F.aim(AX)))
	elbow.append(F.piece(K.tube(knee,3.3,24,false)))
	_ferrule(elbow,knee[-1],EXIT)
	var rear:=FIREWALL+back*6.3
	_ferrule(straight,rear,back)
	var path:=supply()
	var p:=path[0]
	var q:=path[-1]
	var sizes:=PackedFloat32Array()
	for v in path:
		sizes.append(5.12+1.57*smoothstep(2.35,5.8,minf(v.distance_to(p),v.distance_to(q))))
	var sleeve:=[F.piece(K.tube(path,sizes,24,false)),F.piece(K.tube(path,3.3,24,false))]
	# Finish both annular faces of the nylon tube for the detached view.
	for end in [[p,EXIT],[q,back]]:
		sleeve.append(F.turn([[3.3,0],[5.12,0]],end[0],Basis(Quaternion(Y,end[1])),24))
	return {
		"FuelSupplyHose":[preload("res://scripts/parts/air_separation.gd").over_guard(K.merge(sleeve)),Color("#22242a"),.03,TRAVEL],
		"FuelSupplyFittings":[K.merge(straight),Color("#303135"),.08,TRAVEL],
		"FuelRailCoupler":[K.merge(elbow),Color("#303135"),.08,TRAVEL],
		"FuelSupplyRetainer":[K.merge(rear_locks),Color("#86baca"),.035,TRAVEL],
		"FuelRailRetainer":[K.merge(locks),Color("#86baca"),.035,TRAVEL],
	}
