## T850, PL 2004 21P-110, DDR/EDV. OEM 04707839AA, 04567881AB,
## 06501714. Front and side views of the Mopar parts and owner photo
## 1000639464 set connector, screw and gear orientation. The pocket depth,
## skew, pitch and clearances are reconstructed in engine millimetres.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
const DRIVE_TEETH := Q.SPEED_TEETH
# Turbo Dodge A525/A555 rebuild list, same 4567881AB blue part.
const TEETH := 20
const RATIO := float(DRIVE_TEETH)/TEETH
const X := Vector3.RIGHT
const AXIS := Vector3(0,12.0/13,5.0/13)
const RADIAL := Vector3(0,-5.0/13,12.0/13)
const BASIS := Basis(X,AXIS,RADIAL)
const CENTER := Vector3(263.5,-42,205)+RADIAL*53.5
const SEAT := CENTER+AXIS*57
const SCREW := SEAT+X*19-RADIAL*13
const SOCKET := SEAT-X*3+RADIAL*6
const FRAME := Basis(X,-RADIAL,AXIS)
const BORE := 14.7
const STROKE := AXIS*.145


static func _turn(profile:Array,origin:=SEAT,sides:=40) -> Array:
	return F.turn(profile,origin,BASIS,sides)


static func _shell() -> ArrayMesh:
	var cloud := K.circle(17.8,Vector2.ZERO,48)
	cloud.append_array(K.circle(8.3,Vector2(19,13),28))
	var edge := Geometry2D.convex_hull(cloud)
	edge.resize(edge.size()-1)
	var ear := BlockHead._drilled(edge,[K.circle(3.45,Vector2(19,13),24)],5.8)
	var parts := [F.piece(ear,SEAT+AXIS*2.95,FRAME)]
	# O-ring groove in the spigot and stepped shoulder behind the cap.
	parts.append(_turn([[0,-11],[13.5,-11],[14.3,-10.2],[14.3,-9],
		[12.2,-8.7],[12.2,-6.1],[14.3,-5.9],[14.3,-1.6],[14.6,-.6],
		[14.6,.1],[0,.1]]))
	# The offset socket has a molded floor, two outside locating rails
	# and a split latch toward the bolt. Leave its mouth open.
	parts.append(F.plate(22,15,4,6.1,SOCKET+AXIS*8.8,FRAME))
	var wall := K.frame_plate(K.rounded_rect(22,15,4),K.rounded_rect(19.1,12.1,2.8),16)
	parts.append(F.piece(wall,SOCKET+AXIS*19.8,FRAME))
	for i in [-1,1]:
		parts.append(F.plate(1.45,4,.5,19,SOCKET+AXIS*17.6+X*(i*11.45)-RADIAL*2.6,FRAME))
		parts.append(F.plate(1.7,3.3,.35,8,SOCKET+AXIS*11.6+X*(i*3)-RADIAL*8.8,FRAME))
	parts.append(F.plate(4.5,1.65,.35,2,SOCKET+AXIS*22-RADIAL*8.2,FRAME))
	# Black output journal at the tip of the cream molded insulator.
	parts.append(_turn([[1.75,-38],[4.4,-38],[5,-37],[5,-20],[1.75,-20],[1.75,-38]]))
	return K.merge(parts)


static func _pinion() -> ArrayMesh:
	# Helical driven pinion, with the molded collar bored out to receive
	# the sensor shaft. Gear-center and tooth profile are model fits.
	var wheel := Q._wheel(TEETH,11,10,5.65,.53,.05)
	var parts := [F.piece(wheel,CENTER,Basis(AXIS,-X,RADIAL))]
	parts.append(_turn([[1.65,-14],[2.75,-14],[3.3,-13.1],[3.3,-7.5],
		[6.4,-7.5],[7.2,-6.9],[7.2,-5.1],[5.65,-5],[5.65,5],
		[6.9,5.2],[6.9,9.1],[7.35,9.5],[7.35,11],[6.8,11.5],
		[4.7,11.5],[4.7,5.6],[1.65,5.6],[1.65,-14]],CENTER))
	parts.append(_turn([[1.62,5.6],[3.6,5.6],[3.6,7.3],[2.4,8],[1.62,8],[1.62,5.6]],CENTER,20))
	return K.merge(parts)


## Cut the socket through the actual rear cover. Keep the gear side open
## toward the speedometer drive and leave the journal supported at its toe.
static func cover(original:ArrayMesh) -> ArrayMesh:
	var seat := [[SEAT,-AXIS,BORE,-1,73],[SCREW,-AXIS,3.35,-1,14.2]]
	# Mill the complete teardrop landing. Overlapping cutter positions
	# follow both tangents between the large seat and the screw ear.
	var faces := []
	for i in 6:
		var t := i*.2
		faces.append([SEAT.lerp(SCREW,t),AXIS,lerpf(18.45,8.95,t),-.08,60])
	var cover_mesh := F.port_shell(original,seat+faces)
	var support := [_turn([[BORE,0],[18,0],[18.75,-1.8],[18.75,-9],[17,-11],
		[17,-68],[14,-75],[6,-77],[0,-77],[0,-72],[4,-72],[4,-65],[BORE,-65],[BORE,0]]),
		_turn([[3.35,0],[8.2,0],[9,-1],[9,-21],[0,-21],[0,-15],[3.35,-15],[3.35,0]],SCREW,32)]
	# Cylindrical relief on the inside of the cast boss, concentric with
	# the carrier. Clip only the projection into the differential cavity.
	var relieved := F.port_shell(K.merge(support),[[Q.C,X,49,-90,-57],[Q.C,X,55.45,-57,-30]])
	return K.merge([[cover_mesh],[F.port_shell(relieved,[[SEAT,-AXIS,BORE,-1,22],seat[1]])]])


static func build() -> Dictionary:
	var contacts := [_turn([[0,1.5],[1.48,1.5],[1.48,23],[0,23]],CENTER,20)]
	for i in [-1,0,1]:
		var at: Vector3 = SOCKET+X*(5*i)+AXIS*18.6
		contacts.append(F.plate(1.8,.72,.2,9.8,at,FRAME))
	var screw := [_turn([[0,-12.1],[2.6,-12.1],[2.72,-11.5],[2.72,5.88],
		[6.6,5.88],[6.6,7],[6.1,7.35],[0,7.35]],SCREW,24),
		_turn([[0,7.35],[5.74,7.35],[5.74,11.1],[5.05,11.7],[0,11.7]],SCREW,6)]
	screw.append(F.piece(K.helix(2.78,12,12,.48,6),SCREW-AXIS*11.5,BASIS))
	var gasket := K.circle(1.13,Vector2(13.41,-7.42),16)
	gasket.append(gasket[0])
	var plug := _turn([[1.9,-19.98],[8.8,-19.98],[12.4,-17],[13.8,-12],
		[13.8,-11.03],[1.9,-11.03],[1.9,-19.98]])
	var floor_piece := F.plate(18.75,11.7,2.5,1.75,SOCKET+AXIS*12.82,FRAME)
	return {
		"T850VSS":[_shell(),Color("#24262a"),.08,STROKE],
		"T850VSSsocket":[K.merge([floor_piece]),Color("#111318"),.02,STROKE],
		"T850VSSpins":[K.merge(contacts),Color("#c9aa68"),.7,STROKE],
		"T850VSSbolt":[K.merge(screw),Color("#76787a"),.72,STROKE],
		"T850VSSseal":[K.merge([F.piece(K.lathe(gasket,40),SEAT,BASIS)]),Color("#463243"),.04,STROKE],
		"T850VSSinsulator":[K.merge([plug]),Color("#e2decd"),.05,STROKE],
		"T850VSSpinion":[_pinion(),Color("#3067b7"),.05,STROKE]}
