## Back-up lamp switch 5102868AA with its own two-wire tail. PL 21-77 Fig. 63. Seat and
## lean are solved from the owner's photos 1000639458, 59 and 60 and an installed photo
## taken from the wheel well: the switch leans 42 degrees up from level rearward, straight
## at the short shift rail, and the end of the 5/R link pushes its plunger. The tail runs
## forward below the arm of the left mount to a connector in front of the case, as in the
## installed photo and PL 8W-91 Fig. 4. Its depth along the shafts is an estimate.
extends RefCounted
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SEAT := Vector3(559.2,73.3,67.9)
const OUT := Vector3(0,.6691,.7431)
const FRAME := Basis(Vector3.RIGHT,OUT,Vector3(0,-OUT.z,OUT.y))
const PULL := Vector3(.318,.1,0)
const TAIL := [Vector3(559.2,88.4,84.6),Vector3(558.7,92.2,86.6),Vector3(558.3,96.2,85.4),Vector3(558,99.6,81.2),Vector3(558,102.6,74.6),Vector3(558,104.4,66),
	Vector3(558,104.8,55),Vector3(558,101.7,38),Vector3(558,96.4,19.6),Vector3(557,92,-1.8),Vector3(556,87.9,-24),Vector3(555,79,-45),Vector3(554,64,-66.5)]
const EXIT := Vector3(552.6,49.5,-84.5)
const SOCKET := Vector3(548,34,-93)
const PLUG := Basis(Vector3.LEFT,Vector3(0,.96,-.28),Vector3(0,-.28,-.96))


static func _body(steel:Array,rubber:Array) -> void:
	# Contact plunger below the threaded barrel, rolled sealing shoulder and
	# wrench flats 22 mm across. The plunger is drawn at the end of its travel.
	steel.append(F.turn([[0,-19],[1.4,-18.9],[2.3,-18.3],[2.5,-17.4],[2.5,-11.6],[3.45,-11.2],[3.45,-10.2],
		[6.2,-10.2],[7,-9.6],[7.6,-8.6],[7.6,.5],[10.6,.5],
		[11.05,.95],[11.05,2.25],[10.6,2.6],[0,2.6]],SEAT,FRAME,40))
	steel.append(F.piece(K.helix(7.77,6.65,4.6,.75,6),SEAT-OUT*7.66,FRAME))
	steel.append(F.turn([[0,2.55],[11.2,2.55],[12.7,3.4],[12.7,9.4],
		[11.2,10.3],[0,10.3]],SEAT,FRAME,6))
	rubber.append(F.turn([[7.6,.03],[10.45,.03],[10.45,.55],[7.6,.55],[7.6,.03]],SEAT,FRAME))
	# Moulded cap with the tail leaving through its end.
	rubber.append(F.turn([[0,10.2],[9.3,10.2],[9.6,10.7],[9.6,16.2],[9.1,17.1],[8.2,17.5],[0,17.5]],SEAT,FRAME,40))
	rubber.append(F.turn([[0,17.3],[3.9,17.3],[3.5,18.9],[2.9,19.3],[0,19.3]],SEAT,FRAME))


static func _lead(rubber:Array) -> void:
	var points := PackedVector3Array([SEAT+OUT*17.4])
	points.append_array(PackedVector3Array(TAIL))
	points.append(EXIT)
	var path := K.spline(points,6)
	rubber.append(F.piece(K.tube(path,2.86,14)))
	for j in [10,24,38,52,66,79]:
		var tangent := path[j-1].direction_to(path[j+1])
		rubber.append(F.turn([[2.7,-1.75],[3.03,-1.75],[3.14,-1.5],[3.07,1.68],
			[2.7,1.68],[2.7,-1.75]],path[j],Basis(Quaternion(Y,tangent)),18))
	# The two wires leave the sheath from above and turn into the back of the connector.
	var way := path[path.size()-2].direction_to(EXIT)
	for side:float in [-1,1]:
		var port := SOCKET+PLUG.x*3.3*side
		var wire := K.spline(PackedVector3Array([EXIT-way*1.5+PLUG.x*1.2*side,EXIT+way*3.5+PLUG.x*1.7*side,
			port-PLUG.z*6.2+PLUG.y*3.4,port-PLUG.z*2.6+PLUG.y*.3,port]),6)
		rubber.append(F.piece(K.tube(wire,1.17,10)))


## Light grey two-way connector, about 20 mm tall with its latch in the installed photo.
static func _connector(gray:Array,pins:Array,rubber:Array) -> void:
	var b := PLUG
	var axis := Basis(b.x,b.z,-b.y)
	for s:float in [-1,1]:
		var port := SOCKET+b.x*3.35*s
		gray.append(F.turn([[1.24,-1],[2.7,-1],[3.5,-.2],[3.5,10.5],[1.24,10.5],
			[1.24,-1]],port,axis,24))
		rubber.append(F.turn([[1.12,-1.16],[2.3,-1.16],[2.3,.4],[1.12,.4],
			[1.12,-1.16]],port,axis,20))
		pins.append(F.piece(K.box(Vector3(1.45,.75,9)),port+b.z*20,b))
	gray.append(F.plate(14,12.4,2.9,8,SOCKET+b.z*11.85,b))
	gray.append(F.piece(K.frame_plate(K.rounded_rect(15,15.8,2.9),
		K.rounded_rect(12,12.6,1.6),12.8),SOCKET+b.z*22.1,b))
	gray.append(F.piece(K.extrude(K.rounded_rect(4.7,2.4,.5,2),11),SOCKET+b.y*8.4+b.z*19,b))
	gray.append(F.piece(K.extrude(K.rounded_rect(6.6,2.4,.45,2),2.8),SOCKET+b.y*10.5+b.z*21.2,b))
	gray.append(F.piece(K.box(Vector3(2.2,1.1,8)),SOCKET-b.y*6.1+b.x*2.7+b.z*23,b))
	rubber.append(F.plate(11.7,12.2,1.5,.55,SOCKET+b.z*16,b))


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
		"T850ReversePlug":[K.merge(gray),Color("#a3a49f"),.04,PULL],
		"T850ReversePins":[K.merge(pins),Color("#c5a66b"),.72,PULL]
	}
