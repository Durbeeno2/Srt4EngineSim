## 2004 VIN S, PL 14 Figs. 16 and 30, EDV rail plate items 8–9.
## Mopar 5278963AC (three product views), 4762643 and installed
## refs/00-engine-bay/01,05,08. The S curve passes outside the timing
## guard. Shapes and tube sizes are photo estimates in engine mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Y := Vector3.UP
const STEM := F.FEED_STEM
const AX := F.FEED_AXIS
# 00/05 shows the black quick connector up by the cowl on the
# strut-tower side of the yellow filler. Estimated from the installed view.
const FIREWALL := Vector3(-258,442,406)
const EXIT := Vector3(-.9,.348711915,-.261533936)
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
	var back:=Vector3(.14,.17,-.97).normalized()
	var rear:=FIREWALL+back*6.3
	var p:=STEM+AX*13+EXIT*6.7+EXIT*5.62
	var q:=rear+back*5.62
	var path:=PackedVector3Array([p,p+EXIT*3])
	# Pass behind the filler neck. The smaller recovery line crosses
	# on the timing side, below the protected fuel supply.
	K.append_bend(path,path[-1]+EXIT*11,Vector3(-216,400,-146),Vector3(-283,398,-150))
	K.append_bend(path,Vector3(-329,397,-151),Vector3(-343,377,-91),Vector3(-343,376,-10))
	K.append_bend(path,Vector3(-343,426,107),Vector3(-256,465,172),Vector3(-250,462,247))
	K.append_bend(path,Vector3(-247,460.5,284.5),q+back*55,q+back*3)
	path.append(q)
	return path


static func build() -> Dictionary:
	var elbow:=[]
	var straight:=[]
	var locks:=[]
	var rear_locks:=[]
	_socket(elbow,locks,STEM,F.aim(AX))
	# Socket on the body end faces the chassis line on the passenger
	# side of the firewall. The chassis and fuel tank are off-model.
	var back:=Vector3(.14,.17,-.97).normalized()
	_socket(straight,rear_locks,FIREWALL,Basis(Quaternion(Y,back)))
	var center:=STEM+AX*13
	var knee:=PackedVector3Array([STEM+AX*6.3])
	K.append_bend(knee,knee[0]+AX*3.7,center+EXIT*3,center+EXIT*6.7)
	elbow.append(F.piece(K.tube(knee,6.2,24,false)))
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
