## 2004 PL VIN S, EDV/DDR cooling plate. Mopar 5103019AA shroud,
## 5019208AA right / 5019209AA left, 2 x 5103020AB and 5103021AA.
## SRT-4 takeoff 284849118613, front, rear and motor detail views.
## Index by the three upper screws, two lower tongues and bottom harness
## junction. Blade sections, motor depth and rib dimensions are photo fits.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const R = preload("res://scripts/parts/radiator.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const AX := Basis(X,Z,-Y)
const FACE := R.CENTER.z+16.
const RH := Vector3(-177,116,FACE)
const LH := Vector3(127,129,FACE)
const MOUTH := 147.5
const TIP := 143.8
const MOTOR_BOLT := 64.
const JUNCTION := Vector3(-25,-24,FACE+47)
const CLIPS := [Vector3(-329,85,-396),Vector3(-205,-43,-395),Vector3(-125,-34,-401)]
const STILL := Vector3.ZERO
## Where the wires of the front lamp harness enter the plug under the shroud.
const PLUG_END := Vector3(24.5,0,0)


static func build() -> Dictionary:
	var body:=[]
	var motors:=[]
	var bolts:=[]
	var pins:=[]
	var wire:=[]
	var plugs:=[]
	var paint:=[]
	_shroud(body,bolts)
	for c:Vector3 in [RH,LH]:
		_support(body,c)
		_motor(motors,bolts,pins,c)
	_wiring(wire,plugs,paint)
	return {
		"RadiatorFanShroud":[K.merge(body),Color("#292a2e"),.07,STILL],
		"RadiatorFanRight":[_rotor(RH,7),Color("#e4e2cd"),.03,STILL],
		"RadiatorFanLeft":[_rotor(LH,5),Color("#dfddc7"),.03,STILL],
		"RadiatorFanMotors":[K.merge(motors),Color("#8e8c82"),.73,STILL],
		"RadiatorFanFasteners":[K.merge(bolts+pins),Color("#aaa9a3"),.78,STILL],
		"RadiatorFanHarness":[K.merge(wire),Color("#313034"),.04,STILL],
		"RadiatorFanConnectors":[K.merge(plugs),Color("#191b1d"),.07,STILL],
		"RadiatorFanLocks":[K.merge(paint),Color("#af4329"),.03,STILL],
	}


static func _shroud(body:Array,bolts:Array) -> void:
	# The right scroll projects past the flat sheet. The left scroll
	# stops short of a wider flange with two pierced mounting points.
	var edge:=PackedVector2Array([Vector2(-316,-57),Vector2(315,-57),Vector2(315,287),
		Vector2(-316,287),Vector2(-316,195),Vector2(-330,158),Vector2(-330,74),Vector2(-316,37)])
	var holes:=[K.circle(3.1,Vector2(291,14),12),K.circle(3.1,Vector2(291,224),12)]
	for c:Vector3 in [RH,LH]:
		holes.append(K.circle(MOUTH+.55,Vector2(c.x,c.y),72))
		body.append(F.turn([[MOUTH,6],[149,6],[151,9],[150.5,31],[151,32],
			[151,34],[148,34],[MOUTH,33],[MOUTH,6]],c,AX,72))
	body.append(F.piece(BlockHead._drilled(edge,holes,2.8),Z*(FACE+8.5)))
	for y in [-56,286]:
		body.append(F.plate(631,2.6,1,12,Vector3(0,y,FACE+6)))
	for x in [-25,314]:
		body.append(F.plate(2.3,342,.9,10,Vector3(x,115,FACE+5)))
	# Step the timing-side rim around the projecting scroll. A straight
	# rail here would clip the seven-blade impeller at other clockings.
	for i in range(3,edge.size()):
		var a:=edge[i]
		var b:=edge[(i+1)%edge.size()]
		_strut(body,Vector3(a.x+1,a.y,FACE+5),Vector3(b.x+1,b.y,FACE+5),2.3,10)
	# Bottom connector stand-off and reinforcing webs, integral to the moulding.
	body.append(F.plate(24,15,2,28,JUNCTION-Z*24.1))
	for side in [-1,1]:
		body.append(F.plate(2.2,22,1,18,JUNCTION-X*(side*9)-Y*5-Z*29))
	for p:Vector3 in CLIPS:
		var u:=Vector3(-.27,-.96,0) if p==CLIPS[0] else Vector3(1,.08,0)
		var depth:=p.z-5.45-(FACE+9.)
		body.append(F.plate(8,7,1,depth,p-Z*(depth*.5+5.45)))
		body.append(F.turn([[4.95,-3.7],[6.4,-3.7],[6.4,3.7],[4.95,3.7],[4.95,-3.7]],
			p,Basis(Quaternion(Y,u.normalized())),18))
	for side in [-1.,1.]:
		for v in [-1.,1.]:
			var start:=Vector3(side*313,115+v*169,FACE+12)
			var end:=start+Vector3(-side*42,-v*42,0)
			if side>0: end+=Vector3(-14,0,0)
			_strut(body,start,end,2.4,7)
	for p:Vector3 in R.FAN_BOLTS:
		var tab:=BlockHead._drilled(K.rounded_rect(24,37,10),[K.circle(5.6,Vector2(0,6.5),20)],4.5)
		body.append(F.piece(tab,p-Y*6.5+Z*2.3))
		body.append(F.plate(23,4,1.4,32,p-Y*22-Z*13))
		for s in [-1,1]:
			body.append(F.plate(2.6,12,.8,30,p+X*(s*9)-Y*20-Z*13))
		bolts.append(F.turn([[3.35,.05],[5.38,.05],[5.38,4.6],[3.35,4.6],[3.35,.05]],p,AX,20))
		bolts.append(F.turn([[0,-13],[2.7,-13],[3,-12],[3,4.65],[7,4.65],
			[7,6.15],[0,6.15]],p,AX,20))
		bolts.append(F.turn([[0,6.15],[5.65,6.15],[5.65,10],[4.9,10.55],[0,10.55]],p,AX,6))
	for p:Vector3 in R.FAN_SLOTS:
		body.append(F.plate(25.5,42,3,6.4,p))
		body.append(F.plate(32,5,1,24,p+Y*18-Z*9))
		for s in [-1,0,1]:
			body.append(F.plate(2.6,19,1,19,p+X*(s*10)+Y*10-Z*8))


static func _strut(dst:Array,a:Vector3,b:Vector3,w:float,h:float) -> void:
	var u:=a.direction_to(b)
	dst.append(F.plate(a.distance_to(b),w,w*.18,h,(a+b)*.5,Basis(u,Z.cross(u),Z)))


## Five open-web spokes per motor, with different clocking on each side.
## The motor bolts seat in three ears between the concentric seat ribs.
static func _support(body:Array,c:Vector3) -> void:
	var frame:=[]
	var holes:=[]
	for x in [87,104,121,138]:
		var slot:=K.rounded_rect(13.8,4.6,2,2)
		for i in slot.size():slot[i].x+=x
		holes.append(slot)
	var spoke:=BlockHead._drilled(PackedVector2Array([Vector2(60,-12),Vector2(68,-9),
		Vector2(78,-5),Vector2(152,-4.6),Vector2(152,4.6),Vector2(78,5),
		Vector2(68,9),Vector2(60,12)]),holes,10)
	var angles:=[-101,-31,44,93,162] if c==RH else [-122,-84,24,69,123]
	for a in angles:
		var b:=Basis(Z,deg_to_rad(a))
		frame.append(F.piece(spoke,c+Z*38.5,b))
		frame.append(F.plate(87,8,1.1,1.8,c+Z*34.1+b.x*107,b))
	for r in [54.,65.5]:
		frame.append(F.turn([[r,33],[r+2.6,33],[r+2.6,43.4],[r,43.4],[r,33]],c,AX,48))
	frame.append(F.turn([[54,33],[68,33],[68,34.7],[54,34.7],[54,33]],c,AX,48))
	for i in 24:
		var b:=Basis(Z,i*TAU/24)
		frame.append(F.plate(10,2.7,.8,9,c+b.x*61+Z*38.7,b))
	var drills:=[]
	for angle in [-150,-30,90]:
		var p:=c+X.rotated(Z,deg_to_rad(angle))*MOTOR_BOLT
		frame.append(F.turn([[0,33],[10.6,33],[10,43.8],[0,43.8]],p,AX,18))
		drills.append([p,Z,2.85,31,45])
	body.append(F.piece(F.port_shell(K.merge(frame),drills)))


## A pitched, cambered airfoil with an independently swept leading and
## trailing edge. The blade root seats inside the hollow cup's side wall.
static func _rotor(c:Vector3,count:int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide:=count==5
	for k in count:
		var clock:=TAU*k/count+deg_to_rad(174 if wide else 9)
		var previous:=PackedVector3Array()
		for u:float in [0.,.055,.16,.32,.5,.68,.84,.94,.98,1.]:
			var r:=lerpf(52.4,TIP,u)
			var center:=clock+deg_to_rad((-10 if wide else 12)*(1-u))
			var half:=deg_to_rad((18.6 if wide else 13.2)+3.6*(1-u)-1.7*sin(PI*u)-.65*pow(u,22))
			var row:=PackedVector3Array()
			for side:float in [1.,-1.]:
				for j in 11:
					var v:float=side*(j*.2-1.)
					var a:=center+v*half
					var radius:=r-3.3*pow(u,18)*pow(absf(v),10)
					var depth:=18.5+v*(11.5-2.7*u)+2.6*(1-v*v)+side*(1.15-.5*pow(absf(v),8))
					row.append(c+Vector3(cos(a)*radius,sin(a)*radius,depth))
			if not previous.is_empty():BlockHead._strip(st,previous,row)
			if u==0. or u==1.:
				var tail:=row.slice(11)
				tail.reverse()
				BlockHead._strip(st,row.slice(0,11),tail,false)
			previous=row
	var rotor:=[F.piece(K._finish(st))]
	rotor.append(F.turn([[4.3,12],[12,12],[13,6],[15,5],[50,5],[53,6.5],
		[54,9],[54,31],[51,31],[51,9],[16,9],[15,16],[4.3,16],[4.3,12]],c,AX,48))
	for i in 20:
		var b:=Basis(Z,i*TAU/20)
		rotor.append(F.plate(36,1.7,.5,6,c+b.x*33+Z*11.8,b))
	# Direction indicator embossed on the hub's radiator face.
	var mark:=PackedVector3Array()
	for i in 8:mark.append(c+X.rotated(Z,.45+i*.052)*35+Z*4.85)
	rotor.append(F.piece(K.tube(mark,1.1,8)))
	rotor.append(F.piece(K.extrude(PackedVector2Array([Vector2(31,-1),Vector2(39,-1),Vector2(35,7)]),1.2),
		c+Z*4.55,Basis(Z,.81)))
	return K.merge(rotor)


static func _motor(motors:Array,bolts:Array,pins:Array,c:Vector3) -> void:
	var can:=[F.turn([[0,18.3],[22,18.3],[23,21],[48,21],[49.5,23],[49.5,38],[52,40],
		[52,61],[53,62],[53,64],[51,66],[19,66],[17,68],[9,68],[8,72],[0,72]],c,AX,48)]
	for a in [-150,-30,90]:
		var b:=Basis(Z,deg_to_rad(a))
		var p:=c+b.x*MOTOR_BOLT
		can.append(F.plate(23,15,5,3,c+b.x*60+Z*45.4,b))
		bolts.append(F.turn([[0,34],[2.45,34],[2.45,47.1],[5,47.1],[5,48.3],[0,48.3]],p,AX,16))
		bolts.append(F.turn([[0,48.3],[4.4,48.3],[4.4,51],[3.9,51.6],[0,51.6]],p,AX,6))
	for a in [-130,-50,49,131]:
		var b:=Basis(Z,deg_to_rad(a))
		can.append(F.plate(25,2.4,.9,1.9,c+b.x*31+Z*66,b))
	for s:int in [-1,1]:
		var p:=c+X*(s*29)-Y*28
		can.append(F.turn([[0,66.2],[2.6,66.2],[2.8,67.8],[3.4,68],[4.3,65.8]],p,AX,16))
	var tab:=BlockHead._drilled(K.rounded_rect(31,12,4),[K.circle(3.2,Vector2(-8,0),12)],2.3)
	can.append(F.piece(tab,c+Vector3(-76,-23,45)))
	var drills:=[]
	for a in [-150,-30,90]:drills.append([c+X.rotated(Z,deg_to_rad(a))*MOTOR_BOLT,Z,2.9,42,48])
	motors.append(F.piece(F.port_shell(K.merge(can),drills)))
	pins.append(F.turn([[0,2.5],[3.4,2.5],[4,3],[4,18.3],[0,18.3]],c,AX,20))
	bolts.append(F.turn([[4.1,10.2],[10,10.2],[10,11.8],[4.1,11.8],[4.1,10.2]],c,AX,24))
	bolts.append(F.turn([[4.8,4],[7.3,4],[8,5],[8,10.2],[4.8,10.2],[4.8,4]],c,AX,6))


static func _wiring(wire:Array,plugs:Array,paint:Array) -> void:
	var j:=JUNCTION
	for c:Vector3 in [RH,LH]:
		var p:=c+Vector3(-53,0,57)
		plugs.append(F.plate(28,18,3,15,p-X*14))
		plugs.append(F.plate(16,9,2,4,p-X*18+Z*8))
		for side in [-1.,1.]:plugs.append(F.plate(13,1.8,.7,3,p-X*20+Y*(side*7)+Z*8.4))
		paint.append(F.plate(8,5,1,5,p-X*6+Y*11.55+Z*4))
		var exit:=p+Vector3(-35,-7,-15) if c==RH else p+Vector3(-39,-2,0)
		for sign_y:float in [-1.,1.]:
			var a:=p-X*28.04+Y*(2*sign_y)
			var path:=PackedVector3Array([a,a-X*2,exit+X*2+Y*1.85*sign_y,exit+Y*1.85*sign_y])
			(paint if sign_y>0 else wire).append(F.piece(K.tube(path,1.55,8)))
		var line:=PackedVector3Array([exit-X*.05,exit-X*4,exit-X*8])
		if c==RH:
			line.append_array(PackedVector3Array([Vector3(-293,104,-395),Vector3(-316,103,-396),
				Vector3(-326.7,93,-396),CLIPS[0],Vector3(-331.3,77,-396),Vector3(-333,49,-396),
				Vector3(-323,4,-396),Vector3(-279,-40,-401),CLIPS[1],CLIPS[2],
				j-X*45,j-X*31,j-X*24.55]))
		else:
			line.append_array(PackedVector3Array([Vector3(19,123,-382),Vector3(8,105,-388),
				Vector3(-11,43,-390),Vector3(-29,15,-391),j-X*10+Y*27,
				j-X*10+Y*19,j-X*10+Y*12.05]))
		wire.append(F.piece(K.tube(K.spline(line,6),4.25,10)))
	plugs.append(F.plate(49,24,3,20,j))
	plugs.append(F.plate(20,17,2,4,j+X*4+Z*10))
	for side in [-1,1]:plugs.append(F.plate(28,2,.7,4,j+X*9+Y*8*side+Z*10))
