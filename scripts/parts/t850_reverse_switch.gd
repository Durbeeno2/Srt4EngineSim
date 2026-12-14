## PL 2004 parts T850-230 item 5, 05102868AA. Owner photo 1000639459,
## case plate 1000639456 and Allstate Gear 46723 view 2. The short
## two-wire tail belongs to the switch. Its installed bend is estimated.
extends RefCounted
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SEAT := Vector3(523,110,31)
const PULL := Vector3(.263,.1,0)
const EXIT := Vector3(516,149,125)
const SOCKET := Vector3(516,141,140)


static func _body(steel:Array,rubber:Array) -> void:
	# Contact plunger below the threaded barrel, rolled sealing shoulder,
	# wrench flats, and the short swaged gland at the lead exit.
	steel.append(F.turn([[0,-11],[2,-10.6],[3.1,-9.6],[3.45,-8.6],[3.45,-7.8],
		[4.9,-7.8],[5.3,-8.6],[7,-8.6],[7.6,-8],[7.6,.5],[10.6,.5],
		[11.05,.95],[11.05,2.25],[10.6,2.6],[0,2.6]],SEAT,Basis.IDENTITY,40))
	steel.append(F.piece(K.helix(7.77,6.65,4.6,.75,6),SEAT-Y*7.66))
	steel.append(F.turn([[0,2.55],[10.25,2.55],[12,3.35],[12,9.7],
		[10.1,10.85],[0,10.85]],SEAT,Basis.IDENTITY,6))
	rubber.append(F.turn([[7.6,0],[10.45,0],[10.45,.55],[7.6,.55],[7.6,0]],SEAT))
	rubber.append(F.turn([[0,10.72],[9.2,10.72],[9.2,12.3],[8.5,13],
		[6.3,13.6],[5.55,14.5],[4.4,17.4],[3.2,18],[0,18]],SEAT))


static func _lead(rubber:Array) -> void:
	# The transmission bracket is immediately outboard of the switch.
	# Stay inboard of its cheek until the two cores leave the wrap.
	var path := K.spline(PackedVector3Array([SEAT+Y*17,SEAT+Y*24,
		Vector3(520,148,36),Vector3(515,156,49),Vector3(514,160,67),
		Vector3(515,158,94),Vector3(516,153,117),EXIT]),6)
	rubber.append(F.piece(K.tube(path,2.86,14)))
	for j in [3,6,11,22,29,37,40]:
		var tangent := path[j-1].direction_to(path[j+1])
		rubber.append(F.turn([[2.7,-1.75],[3.03,-1.75],[3.14,-1.5],[3.07,1.68],
			[2.7,1.68],[2.7,-1.75]],path[j],Basis(Quaternion(Y,tangent)),18))
	for side:float in [-1,1]:
		var wire := K.spline(PackedVector3Array([EXIT+X*1.1*side,
			EXIT+Vector3(2.4*side,-1.8,4.5),SOCKET+Vector3(3.2*side,3.4,-4.7),
			SOCKET+X*3.35*side]),5)
		rubber.append(F.piece(K.tube(wire,1.17,10)))


static func _connector(gray:Array,pins:Array,rubber:Array) -> void:
	var b := Basis(X,.56)
	var axis := Basis(b.x,b.z,-b.y)
	for s:float in [-1,1]:
		var port := SOCKET+b.x*3.35*s
		gray.append(F.turn([[1.24,-1],[2.7,-1],[3.5,-.2],[3.5,10.5],[1.24,10.5],
			[1.24,-1]],port,axis,24))
		rubber.append(F.turn([[1.12,-1.16],[2.3,-1.16],[2.3,.4],[1.12,.4],
			[1.12,-1.16]],port,axis,20))
		pins.append(F.piece(K.box(Vector3(1.45,.75,9)),port+b.z*20,b))
	gray.append(F.plate(14,9,2.9,8,SOCKET+b.z*11.85,b))
	gray.append(F.piece(K.frame_plate(K.rounded_rect(15,11.8,2.9),
		K.rounded_rect(12,8.8,1.6),12.8),SOCKET+b.z*22.1,b))
	gray.append(F.piece(K.extrude(K.rounded_rect(4.7,1.8,.5,2),11),SOCKET+b.y*5.94+b.z*19,b))
	gray.append(F.piece(K.extrude(K.rounded_rect(6.6,2,.45,2),2.8),SOCKET+b.y*7.35+b.z*21.2,b))
	gray.append(F.piece(K.box(Vector3(2.2,1.1,8)),SOCKET-b.y*4.2+b.x*2.7+b.z*23,b))
	rubber.append(F.plate(11.7,8.5,1.5,.55,SOCKET+b.z*16,b))


static func build() -> Dictionary:
	var steel := []
	var rubber := []
	var gray := []
	var pins := []
	_body(steel,rubber)
	_lead(rubber)
	_connector(gray,pins,rubber)
	return {
		"T850ReverseSwitch":[K.merge(steel),Color("#bdbab3"),.81,PULL],
		"T850ReverseLead":[K.merge(rubber),Color("#1c1d20"),.045,PULL],
		"T850ReversePlug":[K.merge(gray),Color("#727378"),.09,PULL],
		"T850ReversePins":[K.merge(pins),Color("#c5a66b"),.72,PULL]
	}
