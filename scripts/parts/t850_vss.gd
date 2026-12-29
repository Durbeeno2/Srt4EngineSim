## T850, PL 2004 21P-110, DDR/EDV. OEM 04707839AA, 04567881AB,
## 06501714. The sensor stands upright in the extension housing and runs on
## a gear on the intermediate drive shaft: station from PL 21-53 Fig. 1,
## lean and screw position from 21-77 Fig. 66 and owner photo 1000639464.
## Pocket depth, pitch and clearances are reconstructed in millimetres.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
# 8,000 pulses per mile with eight per turn of the sensor puts the drive
# gear near 25 teeth. The count on the original ring is not confirmed.
const DRIVE_TEETH := 25
# Cut into the shaft. It has to pass through the bearing neck.
const DRIVE_R := 16.5
const DRIVE_X := 166.0
# Turbo Dodge A525/A555 rebuild list, same 4567881AB blue part.
const TEETH := 20
const PINION_R := 13.3
const RATIO := float(DRIVE_TEETH)/TEETH
const X := Vector3.RIGHT
const AXIS := Vector3.UP
const RADIAL := Vector3.BACK
const BASIS := Basis(X,AXIS,RADIAL)
const AXLE := Vector3(0,-6.3,195.2)
const CENTER := Vector3(DRIVE_X,-6.3,195.2+30.0)
const SEAT := CENTER+AXIS*32
const EAR := Vector2(18,10.8)
const SCREW := SEAT+X*EAR.x-RADIAL*EAR.y
# The socket leans away from the screw and stands turned on the plate,
# both read from the same photo.
const SOCKET := SEAT-X*7.8+RADIAL*10+AXIS*4
const FRAME := Basis(X,-RADIAL,AXIS)
const TWIST := -.48
const BORE := 14.7
const STROKE := AXIS*.145


static func _turn(profile:Array,origin:=SEAT,sides:=40) -> Array:
	return F.turn(profile,origin,BASIS,sides)


static func _shell() -> ArrayMesh:
	var cloud := K.circle(18.6,Vector2.ZERO,48)
	cloud.append_array(K.circle(8.3,EAR,28))
	var edge := Geometry2D.convex_hull(cloud)
	edge.resize(edge.size()-1)
	var ear := BlockHead._drilled(edge,[K.circle(3.45,EAR,24)],5.8)
	var parts := [F.piece(ear,SEAT+AXIS*2.95,FRAME)]
	# O-ring groove in the spigot and stepped shoulder behind the cap.
	parts.append(_turn([[0,-11],[13.5,-11],[14.3,-10.2],[14.3,-9],
		[12.2,-8.7],[12.2,-6.1],[14.3,-5.9],[14.3,-1.6],[14.6,-.6],
		[14.6,.1],[0,.1]]))
	# The offset socket has a molded floor, two outside locating rails
	# and a split latch toward the bolt. Leave its mouth open.
	var turned:=socket_frame()
	parts.append(F.piece(_neck(),Vector3.ZERO))
	parts.append(F.plate(17,14,3,6.1,SOCKET+AXIS*8.8,turned))
	var wall := K.frame_plate(K.rounded_rect(17,14,3),K.rounded_rect(14.2,11.2,2.2),16)
	parts.append(F.piece(wall,SOCKET+AXIS*19.8,turned))
	for i in [-1,1]:
		parts.append(F.plate(1.45,4,.5,19,SOCKET+AXIS*17.6+turned*Vector3(i*8.95,2.6,0),turned))
		parts.append(F.plate(1.7,2.6,.35,8,SOCKET+AXIS*11.6+turned*Vector3(i*3,8.2,0),turned))
	parts.append(F.plate(4.5,1.65,.35,2,SOCKET+AXIS*22+turned*Vector3(0,7.7,0),turned))
	# Black output journal at the tip of the cream molded insulator.
	parts.append(_turn([[1.75,-26.2],[4.1,-26.2],[4.55,-25.6],[4.55,-19.9],[1.75,-19.9],[1.75,-26.2]]))
	return K.merge(parts)


static func socket_frame() -> Basis:
	return Basis(AXIS,-TWIST)*FRAME


## Leaning body between the round plate and the socket.
static func _neck() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var turned:=socket_frame()
	var rows:=[]
	for spec in [[SEAT+AXIS*5.7-X*1.5+RADIAL*2,21.0,18.5,7.0],[SEAT+AXIS*8.5-X*2.2+RADIAL*3,20.0,17.5,6.0],[SOCKET+AXIS*6.2,17.0,14.0,3.0]]:
		var row:=PackedVector3Array()
		for v in K.rounded_rect(spec[1],spec[2],spec[3]): row.append(spec[0]+turned*Vector3(v.x,v.y,0))
		rows.append(row)
	for i in rows.size()-1: BlockHead._strip(st,rows[i],rows[i+1])
	return K._finish(st)


static func _pinion() -> ArrayMesh:
	# Helical driven pinion, with the molded collar bored out to receive
	# the sensor shaft. Gear-center and tooth profile are model fits.
	var wheel := Q._wheel(TEETH,PINION_R,11,5.65,1.0,-.234)
	var parts := [F.piece(wheel,CENTER,Basis(AXIS,-X,RADIAL))]
	parts.append(_turn([[1.65,-14],[2.75,-14],[3.3,-13.1],[3.3,-7.5],
		[6.4,-7.5],[7.2,-6.9],[7.2,-5.1],[5.65,-5],[5.65,5],
		[6.9,5.2],[6.9,9.1],[7.35,9.5],[7.35,11],[6.8,11.5],
		[4.7,11.5],[4.7,5.6],[1.65,5.6],[1.65,-14]],CENTER))
	parts.append(_turn([[1.62,5.6],[3.6,5.6],[3.6,7.3],[2.4,8],[1.62,8],[1.62,5.6]],CENTER,20))
	return K.merge(parts)


## Gear on the shaft inside the extension housing, turned by the axle.
static func drive() -> ArrayMesh:
	return K.merge([F.piece(Q._wheel(DRIVE_TEETH,DRIVE_R,17,14.7,1.0,0),AXLE+X*DRIVE_X)])


## Sensor boss on the extension housing. Keep the gear side open toward
## the drive gear and leave the journal supported at its toe.
static func boss(original:ArrayMesh) -> ArrayMesh:
	var support := [_turn([[BORE,0],[17.2,0],[17.7,-1.6],[18.4,-10],[18.9,-46],[15,-52],[0,-54],[0,-49.5],
		[4,-49.5],[4,-44],[BORE,-44],[BORE,0]])]
	var ear := [_turn([[3.35,0],[8.2,0],[9,-1],[9.6,-21],[0,-26],[0,-16],[3.35,-16],[3.35,0]],SCREW,32)]
	# Bore the tube for the pinion and clear the shaft inside the boss.
	var tube := F.port_shell(original,[[SEAT,-AXIS,BORE,-20,46],[SCREW,-AXIS,3.35,-1,14.2],
		[SEAT,AXIS,18.5,.02,40],[SCREW,AXIS,8.9,.02,40]])
	var relieved := F.port_shell(K.merge(support),[[AXLE,X,19.2,DRIVE_X-26,DRIVE_X+26]])
	var lug := F.port_shell(K.merge(ear),[[SEAT,-AXIS,BORE+.1,-.1,46]])
	return K.merge([[tube],[relieved],[lug]])


static func build() -> Dictionary:
	var contacts := [_turn([[0,1.5],[1.48,1.5],[1.48,23],[0,23]],CENTER,20)]
	for i in [-1,0,1]:
		var at: Vector3 = SOCKET+socket_frame()*Vector3(4.2*i,0,0)+AXIS*18.6
		contacts.append(F.plate(1.8,.72,.2,9.8,at,socket_frame()))
	const Fastener = preload("res://scripts/parts/flange_bolt.gd")
	var screw:=[Fastener.place(Fastener.make(6,1,18,5.82,6.6,true),SCREW+AXIS*5.88,AXIS,Fit.TRUE)]
	var gasket := K.circle(1.13,Vector2(13.41,-7.42),16)
	gasket.append(gasket[0])
	var plug := _turn([[1.9,-19.98],[8.8,-19.98],[12.4,-17],[13.8,-12],
		[13.8,-11.03],[1.9,-11.03],[1.9,-19.98]])
	var floor_piece := F.plate(13.8,10.8,2,1.75,SOCKET+AXIS*12.82,socket_frame())
	return {
		"T850VSS":[_shell(),Color("#24262a"),.08,STROKE],
		"T850VSSsocket":[K.merge([floor_piece]),Color("#111318"),.02,STROKE],
		"T850VSSpins":[K.merge(contacts),Color("#c9aa68"),.7,STROKE],
		"T850VSSbolt":[K.merge(screw),Color("#76787a"),.72,STROKE],
		"T850VSSseal":[K.merge([F.piece(K.lathe(gasket,40),SEAT,BASIS)]),Color("#463243"),.04,STROKE],
		"T850VSSinsulator":[K.merge([plug]),Color("#e2decd"),.05,STROKE],
		"T850VSSpinion":[_pinion(),Color("#3067b7"),.05,STROKE]}
