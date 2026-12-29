## MAP sensor 05033224AB, its two screws and the harness plug, 2004 VIN S.
## Sizes: one joint fit of an OEM-style replacement photographed from four sides, a loose original
## seen from below and six engine bays, about 0.5 to 1 mm. Front face with the raised lid, the
## recess and the ledge from three stock cars. The body leans back on its own foot. The seat of the
## manifold leans 35 degrees, so the sensor stands about 55 degrees back in the car (PL 9-155 Fig. 124).
## Plug: PL 9-155 Fig. 125 and one stock car, about 1 mm. Hidden inner parts are estimates.
## Part frame: y out of the seat, z to the rear of the car, origin between the screws. mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
## Middle between the two screws on the machined seat, solved with the casting (2 mm, 3 degrees).
const SEAT := Vector3(-48.4,271.1,-280.75)
const LEAN := deg_to_rad(35.0)
static var UP := Vector3(0,cos(LEAN),sin(LEAN))
## Lean of the body on its foot, 20 degrees (2.5).
const TILT := deg_to_rad(20.0)
## Middle of the lower edge of the front face, and the frame of the body: x, y along the body
## to the plug, z into the sensor.
const FOOT := Vector3(0,2.7,-17.8)
static var BODY := Basis(X,Vector3(0,cos(TILT),sin(TILT)),Vector3(0,-sin(TILT),cos(TILT)))
const SCREW := 21.7
const HEIGHT := 8.25                      # brass sleeves
const PORT := 10.7
const PORT_R := 6.27
const HALF := 10.4
const LID := [14.9,27.2]
const PITCH := 4.7
## Oval socket: middle behind the lid, mouth along the body.
const OVAL := 9.8
const MOUTH := 47.8
## Skirt of the plug: lower end, and its front ahead of the lid.
const SKIRT := 29.2
const NOSE := -3.8
const CAP_END := 65.3
const ACROSS := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)       # outline in (x, z), extruded along y
const SIDE := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)            # outline in (z, y), extruded along x


static func frame() -> Transform3D:
	return Transform3D(F.aim(UP),SEAT*K.MM)


## Way out for the plug, engine frame.
static func plug_axis() -> Vector3:
	return F.aim(UP)*BODY.y


## Where the wires leave the plug, engine mm.
static func outlet() -> Vector3:
	return SEAT+F.aim(UP)*at(0,CAP_END,OVAL)


static func at(x:float,along:float,deep:float) -> Vector3:
	return FOOT+BODY*Vector3(x,along,deep)


static func _box(w:float,h:float,deep:float,r:float,x:float,along:float,z:float) -> Array:
	return F.plate(w,h,r,deep,at(x,along+h*.5,z+deep*.5),BODY)


## Section in (x, depth) between two stations along the body.
static func _run(outline:PackedVector2Array,holes:Array,lo:float,hi:float) -> Array:
	var mesh := K.extrude(outline,hi-lo) if holes.is_empty() else BlockHead._drilled(outline,holes,hi-lo)
	return F.piece(mesh,at(0,(lo+hi)*.5,0),BODY*ACROSS)


static func _oval(w:float,h:float) -> PackedVector2Array:
	return BlockHead._at(K.rounded_rect(w,h,h*.5,10),Vector2(0,OVAL))


## Outline of the foot in (x, z).
static func _foot() -> PackedVector2Array:
	var cloud := PackedVector2Array([Vector2(-12.4,10.2),Vector2(12.4,10.2),Vector2(12.4,-12.6),Vector2(-12.4,-12.6)])
	for s in [-1,1]: cloud.append_array(K.circle(4.9,Vector2(s*SCREW,0),28))
	var out := Geometry2D.convex_hull(cloud)
	out.resize(out.size()-1)
	return out


static func parts() -> Dictionary:
	var body := []
	var pins := []
	var screws := []
	var holes := [K.circle(3.49,Vector2(-SCREW,0),24),K.circle(3.49,Vector2(SCREW,0),24),K.circle(3.5,Vector2.ZERO,28)]
	body.append(F.piece(BlockHead._drilled(_foot(),holes,3),Vector3.UP*1.5,ACROSS))
	# Pressure port with the groove of its seal.
	body.append(F.turn([[3.5,-PORT],[PORT_R-.6,-PORT],[PORT_R,-PORT+.6],[PORT_R,-6.1],[4.9,-6.1],[4.9,-3.1],[PORT_R,-3.1],[PORT_R,.4],[3.5,.4],[3.5,-PORT]]))
	for s:float in [-1.0,1.0]:
		var c:Vector3 = X*s*SCREW
		body.append(F.turn([[3.49,2.6],[4.55,2.6],[4.55,7.7],[4.2,HEIGHT-.2],[3.49,HEIGHT-.2],[3.49,2.6]],c))
		pins.append(F.turn([[3.12,0],[3.48,0],[3.48,HEIGHT],[3.12,HEIGHT],[3.12,0]],c))
		screws.append(F.turn([[0,HEIGHT-14],[2.4,HEIGHT-14],[2.95,HEIGHT-13.4],[2.95,HEIGHT],[4.7,HEIGHT],[4.7,HEIGHT+.9],[4.2,HEIGHT+1.2],
			[3.45,HEIGHT+1.3],[3.45,12.3],[3.1,12.6],[2.2,12.6],[2.2,10.8],[0,10.8]],c,Basis.IDENTITY,28))
		# Web between the ear and the body.
		body.append(F.piece(K.extrude(PackedVector2Array([Vector2(s*10.2,2.8),Vector2(s*18.4,2.8),Vector2(s*17.6,4.6),Vector2(s*10.2,13.0)]),2.0),Vector3(0,0,-3.0)))
		body.append(F.plate(4.9,3.0,1.4,6.4,at(s*(HALF+2.35),25.1,4.8),BODY))
	# Foot of the body behind the front board, its outline in (z, y).
	body.append(F.piece(K.extrude(PackedVector2Array([Vector2(-12.9,.2),Vector2(10.2,.2),Vector2(10.2,3),Vector2(6.3,10.2),Vector2(-9.2,10.2)]),24.8),Vector3.ZERO,SIDE))
	# Front board: raised lid with three round recesses, a recess below it between two rails, a ledge.
	body.append(_box(HALF*2,LID[0]+.4,3.9,.6,0,0,1.6))
	body.append(_box(HALF*2,28.3-LID[0],2.7,.6,0,LID[0],2.8))
	var dots := []
	for i in 3: dots.append(K.circle(1.7,Vector2((i-1)*PITCH,0),18))
	body.append(F.piece(BlockHead._drilled(K.rounded_rect(HALF*2,LID[1]-LID[0],2.5,5),dots,2.9),at(0,(LID[0]+LID[1])*.5,1.45),BODY))
	for s:float in [-1.0,1.0]:
		body.append(_box(1.2,LID[0]-1.6,1.4,.3,s*(HALF-.6),1.8,.4))
		body.append(_box(1.5,24.0,7.7,.3,s*(HALF-.75),4.4,5.4))
	body.append(_box(21.2,2.6,1.8,.4,0,-.5,0))
	# Rear: a stepped block under the socket and one rib from the foot to the socket.
	body.append(_box(20.0,9.2,6.8,.5,0,17.6,5.4))
	body.append(_box(8.7,9.2,1.3,.3,0,17.6,12.1))
	body.append(F.piece(K.extrude(PackedVector2Array([Vector2(10.1,2.9),Vector2(10.9,5.2),Vector2(8.0,25.6),Vector2(2.6,25.6),Vector2(-1.0,14.8),Vector2(-1.4,10.1),Vector2(6.3,10.1)]),2.3),Vector3.ZERO,SIDE))
	# Oval socket with a cross web for the three blades, latch block and guides on its front.
	body.append(_run(_oval(25.3,13.4),[_oval(23.0,11.1)],31.0,MOUTH))
	body.append(_run(_oval(25.3,13.4),[],26.4,31.0))
	body.append(_run(BlockHead._at(K.rounded_rect(22.6,2.0,.3,2),Vector2(0,OVAL)),[],30.9,34.6))
	for i in 3: pins.append(F.plate(1.5,.8,.2,11.6,at((i-1)*PITCH,36.6,OVAL),BODY*ACROSS))
	for s:float in [-1.0,1.0]: body.append(_box(1.2,10.4,3.4,.3,s*6.4,29.8,-.2))
	body.append(_run(BlockHead._at(K.rounded_rect(7.4,2.4,.4,2),Vector2(0,2.3)),[],36.4,38.8))
	for s:float in [-1.0,1.0]: body.append(_run(BlockHead._at(K.rounded_rect(2.6,2.4,.4,2),Vector2(s*2.4,2.3)),[],38.8,47.2))
	var out := _plug()
	out.body = K.merge(body)
	out.pins = K.merge(pins)
	out.seal = K.merge([F.seal(5.57,1.21,-4.6)])
	out.screws = K.merge(screws)
	return out


## Three-way plug (PL 8W-80-44). A skirt with a narrow nose reaches over the socket, a grooved
## upper block carries the lock bar at its foot, a black cap with two slotted legs closes it.
static func _plug() -> Dictionary:
	var rear := NOSE+20.9
	var shell := []
	var pins := []
	var boots := []
	var outer := PackedVector2Array([Vector2(-8.4,NOSE+.5),Vector2(-7.9,NOSE),Vector2(7.9,NOSE),Vector2(8.4,NOSE+.5),Vector2(8.4,NOSE+4.7),Vector2(13.1,NOSE+6.0),Vector2(13.6,NOSE+6.6),
		Vector2(13.6,rear-4),Vector2(12.4,rear-1.2),Vector2(9.6,rear),Vector2(-9.6,rear),Vector2(-12.4,rear-1.2),Vector2(-13.6,rear-4),Vector2(-13.6,NOSE+6.6),Vector2(-13.1,NOSE+6.0),Vector2(-8.4,NOSE+4.7)])
	var inner:PackedVector2Array = Geometry2D.merge_polygons(_oval(25.5,13.6),BlockHead._at(K.rounded_rect(14.6,8.6,.8,3),Vector2(0,NOSE+1.0+4.3)))[0]
	shell.append(_run(outer,[inner],SKIRT,SKIRT+18.8))
	shell.append(_run(outer,[],SKIRT+18.8,SKIRT+20.0))
	# Tongue with the terminals inside the socket.
	var cavities := []
	for i in 3:
		var x := (i-1)*PITCH
		cavities.append(BlockHead._at(K.rounded_rect(2.5,1.8,.4,2),Vector2(x,OVAL)))
		pins.append(F.plate(2.2,1.5,.3,2.2,at(x,43.6,OVAL),BODY*ACROSS))
		boots.append(F.turn([[.85,-.6],[1.75,-.6],[1.75,.7],[1.35,1.5],[.85,1.5],[.85,-.6]],at((i-1)*2.7,CAP_END,OVAL),BODY,14))
	shell.append(_run(_oval(22.6,10.7),cavities,35.2,SKIRT+19.0))
	# Upper block: three ribs in front, the middle one slotted at its foot.
	var top := SKIRT+20.0
	var f := NOSE+6.2
	var side := [Vector2(9.5,rear-.6),Vector2(-9.5,rear-.6),Vector2(-9.5,f),Vector2(-6.5,f),Vector2(-6.5,f+3),Vector2(-3.7,f+3),Vector2(-3.7,f)]
	var other := [Vector2(3.7,f),Vector2(3.7,f+3),Vector2(6.5,f+3),Vector2(6.5,f),Vector2(9.5,f)]
	shell.append(_run(PackedVector2Array(side+[Vector2(-1.2,f),Vector2(-1.2,f+2),Vector2(1.2,f+2),Vector2(1.2,f)]+other),[],top,top+6.4))
	shell.append(_run(PackedVector2Array(side+other),[],top+6.4,top+11.1))
	var lock := [_run(BlockHead._at(K.rounded_rect(16.5,5.6,.6,2),Vector2(0,NOSE+3.2)),[],top,top+1.3)]
	var cap := [_run(BlockHead._at(K.rounded_rect(20.6,rear-f+1.2,2.2,4),Vector2(0,(rear+f)*.5)),[],top+11.1,top+14.6)]
	var ports := []
	for i in 3: ports.append(K.circle(1.5,Vector2((i-1)*2.7,OVAL),12))
	cap.append(_run(BlockHead._at(K.rounded_rect(18.5,11.0,2.0,4),Vector2(0,OVAL)),[],top+14.6,top+15.2))
	cap.append(_run(BlockHead._at(K.rounded_rect(13.0,7.0,2.0,4),Vector2(0,OVAL)),ports,top+15.2,CAP_END-.4))
	for s:float in [-1.0,1.0]:
		var x:float = s*10.55
		for z:float in [rear-8.4,rear-.7]: cap.append(_box(1.7,13.0,1.4,.3,x,top+1.7,z-.7))
		cap.append(_box(1.7,2.6,9.1,.3,x,top+1.7,rear-9.1))
		cap.append(_box(1.7,3.4,9.1,.3,x,top+11.2,rear-9.1))
	return {"plug":K.merge(shell),"lock":K.merge(lock),"cap":K.merge(cap),"contacts":K.merge(pins),"boots":K.merge(boots)}
