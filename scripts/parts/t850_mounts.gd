## 2004 SRT-4 four-point mounting. PL 9-142..145 figs 90,91,92,96.
## The two torque struts are castings of their own, solved from straight product
## photos of 5085122AB and 4668968AD and placed with 00-engine-out/07. The body
## bracket of the upper one follows the same photo and the parts catalog drawing.
## The right mount and the lower bracket are photo fits. The 119 mm alignment
## distance of the upper strut is a service measurement.
extends RefCounted

const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Left = preload("res://scripts/parts/left_mount.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const ZY := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const AL := Color("#a5a69f")
const BLK := Color("#35383a")
const RUB := Color("#222225")
const ZINC := Color("#b6b5ae")
const PAINT := Color("#7f8489")               # body colour, left neutral
## The two pads of the engine bracket slope 10.3 degrees in the block's axes
## (factory drawing of the steering pump, solved on the block holes): the
## engine leans back in the car. Everything held by the body stands level.
const LEAN := -.1798
## Middle of the large bore of the upper strut and the axis of its bolt. The iron
## bracket on that bolt lies level on the pads. The strut climbs 3.2 degrees towards
## the tower, and in the car the core stands 7 mm in front of the middle of the bore.
const TOP := Vector3(-343.8,361.4,-83.2)
const CORE := Vector3(-343.8,361.01,-90.41)
const RISE := -.0559
const LOW := Vector3(-321.5,-163,-138.5)
const BLOCK_SEATS := [Vector3(-131.4,79,-152),Vector3(-196.7,12.3,-152),
	Vector3(-197.97,-44.09,-152),Vector3(-118.73,-48.86,-152)]
const ISO := Vector3(-350.5,165.3,18.5)
## Middle of the right mount's can on the rail, level, from the axis of the through
## bolt. With the engine hanging in it the core sits 5 mm above that, unloaded 11 mm.
const CAN := Vector3(13.5,-4.9,-.8)
const RAIL_HOLES := [Vector2(37,-57.6),Vector2(40,60.2),Vector2(-32.9,-64.6),Vector2(-55.4,49.5)]      # (up, rearward) from CAN
const RAIL_PLATE := 4.0
const CORE_SHAPE := [[11.5,-13.5],[12.9,-12.3],[12.9,12.7],[11.3,13.9],[-4.0,13.3],[-11.5,11.3],[-16.0,7.7],[-17.2,2.4],[-16.0,-6.5],[-11.5,-10.5],[-4.0,-12.9]]
const SOCKET_SEAT := ISO-X*34.5
const SOCKET_FLOOR := 4.5
const SUPPORT_X := -293.0
const SUPPORT_HEAD := 9.0
const PAD_HEAD := 9.0
const LOW_HEAD := 12.0
## Iron bracket: ears 6 mm above the core bolt, holes 66.2 mm apart, the bolt 1.8 mm
## in front of their middle. Damper plate on the block at the front of the casting.
const PAD_HOLE := Vector3(43.8,5.95,1.8)
const PAD_HALF := 33.1
const CORE_SEAT := -23.7
const TOWER := 124.4
const BUSH := 1.0372                          # photo units of the bushing to mm
const DAMPER_X := 6.85                        # face of the block that carries the plate
const DAMPER_SEAT := 12.05
const DAMPER_SCREWS := [Vector2(13.8,-59.8),Vector2(-11.0,-59.3)]          # (up, along the engine)
const TOWER_SEAT := 23.3                      # flange of the bolt over its washer on the body bracket
const GROUND_SCREW := Vector2(-35.1,3.4)      # (x, along the engine) on the body bracket
const GROUND_END := Vector3(-300.5,248.5,54)      # on the engine mount bracket, place not confirmed
const ALIGN := 119.0                          # PL Fig. 96: rear ear screw to hole B of the body bracket
const LOWER_LENGTH := 274.8                   # lower strut, bolt to stud


## Turns a point of a body-side part about its anchor into the block's axes.
static func turned(anchor:Vector3) -> Basis:
	return Basis(Vector3.RIGHT,LEAN+RISE if anchor==TOP else LEAN)


static func leaned(anchor:Vector3,p:Vector3) -> Vector3:
	return anchor+turned(anchor)*(p-anchor)


static func _lean(anchor:Vector3) -> Transform3D:
	var turn:=turned(anchor)
	return Transform3D(turn,(anchor-turn*anchor)*K.MM)


static func pad_seat(rear:bool) -> Vector3:
	return leaned(CORE,CORE+PAD_HOLE+Vector3(0,0,PAD_HALF if rear else -PAD_HALF))


## Hole B of the body bracket, level distance from the rear ear screw. (x, along) from the tower bolt.
static func index_hole() -> Vector2:
	var level:=Basis(Vector3.RIGHT,LEAN)
	var gap:=ALIGN-(leaned(TOP,TOP+Vector3(0,0,TOWER))-pad_seat(true)).dot(level*Vector3.BACK)
	return Vector2(21,gap/cos(RISE))


static func _pack(out:Dictionary,name:String,parts:Array,col:Color,d:Vector3,metal:=.61,frame:=Transform3D.IDENTITY) -> void:
	if frame!=Transform3D.IDENTITY:
		for part:Array in parts: part[1]=frame*(part[1] if part.size()>1 else Transform3D.IDENTITY)
	out[name]=[K.merge(parts),col,metal,d*K.MM]


static func _annulus(c:Vector3,axis:Vector3,r:float,b:float,d:float,n:=40) -> Array:
	var t:=d*.5
	var k:=minf((r-b)*.3,minf(d*.18,1.2))
	return F.turn([[b,-t],[r-k,-t],[r,k-t],[r,t-k],[r-k,t],[b,t],[b,-t]],
		c,Basis(Quaternion(Y,axis)),n)


static func _bolt(parts:Array,c:Vector3,axis:Vector3,l:float,r:=5.2) -> void:
	var frame:=Basis(Quaternion(Y,axis))
	parts.append(F.turn([[0,-l],[r-1,-l],[r,1-l],[r,0],[2*r,0],[2*r,1.3],[1.75*r,2],[0,2]],c,frame,24))
	parts.append(F.turn([[0,2],[1.65*r,2],[1.65*r,r*1.8],[1.5*r,r*1.98],[0,r*1.98]],c,frame,6))


static func _poly(coords:Array) -> PackedVector2Array:
	var ret:=PackedVector2Array()
	for v in coords:
		ret.append(Vector2(v[0],v[1]))
	return ret


static func _plate(coords:Array,holes:Array,d:float,c:Vector3,b:Basis) -> Array:
	return F.piece(BlockHead._drilled(_poly(coords),holes,d),c,b)


## Sheet metal standing on edge along a line, (x, along the engine).
static func _strip_wall(line:PackedVector2Array,half:float,height:float,c:Vector3) -> Array:
	var shape:=PackedVector2Array()
	var back:=PackedVector2Array()
	for i in line.size():
		var a:=(line[i]-line[maxi(i-1,0)]).normalized()
		var b:=(line[mini(i+1,line.size()-1)]-line[i]).normalized()
		var d:=(a+b).normalized()
		var n:=Vector2(-d.y,d.x)*half
		shape.append(line[i]+n)
		back.append(line[i]-n)
	back.reverse()
	shape.append_array(back)
	return F.piece(BlockHead._drilled(shape,[],height),c,XZ)


## Flat end of an upright web with a bolt hole, from A to B (x, along the engine).
static func _web(a:Vector2,b:Vector2,bolt:Vector2,up:float,height:float,c:Vector3) -> Array:
	var way:=(b-a).normalized()
	var half:=(b-a).length()*.5
	var outline:=_poly([[-half,-height*.5],[half,-height*.5],[half,height*.5],[-half,height*.5]])
	var along:=Vector3(way.x,0,way.y)
	return F.piece(BlockHead._drilled(outline,[K.circle(6.5,Vector2((bolt-(a+b)*.5).dot(way),up),32)],3),c+Vector3(a.x+b.x,0,a.y+b.y)*.5,Basis(along,Y,along.cross(Y)))


## Bushing of both torque struts, read off the product photos: a steel shell, two
## webs that carry the core and two stops beside it. Points are (up, along) about the
## middle of the bore; the third number says how far a point follows the core, -1 puts
## it on the shell. The lower strut takes the same bushing turned half way round.
const WEBS := [
	[[23.2,20.2,-1],[27.0,16.5,-1],[29.4,11.7,-1],[31.6,5.0,-1],[32.8,-2.4,-1],[25.9,-6.7,.45],[19.5,-10.6,.8],[14.6,-13.6,1],[14.2,-8.2,1],[14.2,.4,1],[13.2,5.4,1],[10.4,6.4,1],[13.4,9.9,.8],[17.8,14.4,.4]],
	[[-24.0,22.4,-1],[-28.9,17.2,-1],[-33.1,8.5,-1],[-34.2,0,-1],[-28.9,-1.8,.25],[-22.7,-5.5,.6],[-17.4,-9.8,1],[-16.4,-3.9,1],[-15.6,2.9,1],[-10.7,6.6,1],[-14.2,11.2,.75],[-19.0,16.8,.35]]]
const STOPS := [
	[[13.0,28.6,-1],[10.5,22.1,0],[7.8,15.4,0],[5.2,9.9,0],[1.6,8.8,0],[-2.2,9.7,0],[-8.2,16.9,0],[-13.3,29.1,-1],[-9.6,30.2,-1],[-5.6,31.1,-1],[-1,31.5,-1],[3.9,30.9,-1],[8.6,30,-1]],
	[[9.8,-26.2,0],[8.4,-24.6,0],[6.0,-23.0,0],[2.8,-21.3,0],[-.6,-20.4,0],[-4.7,-20.5,0],[-9.3,-21.9,0],[-13.4,-25.4,0],[-15.5,-29.7,-1],[-12.2,-31,-1],[-8.7,-32.4,-1],[-4.6,-33.6,-1],[-.4,-34.5,-1],[4.4,-34.4,-1],[8.9,-34,-1],[11.6,-32.4,-1]]]
const CORE_REST := Vector2(-1.9,-4.8)


static func _core_outline(at:Vector2,turn:float) -> PackedVector2Array:
	var shape:=PackedVector2Array()
	var a:=asin(12.1/17.5)
	for side in 2:
		for i in 9: shape.append(Vector2.from_angle(PI*side+lerpf(-a,a,i/8.0))*17.5)
		for i in [1,2,3]:
			var f:float=i/4.0
			var u:=lerpf(17.5*cos(a),-17.5*cos(a),f)
			shape.append(Vector2(u,12.1-3.2*f*(1-f))*(-1 if side else 1))
	for i in shape.size(): shape[i]=(at+shape[i].rotated(turn))*BUSH
	return shape


static func _bush(c:Vector3,now:Vector2,turn:float,flip:bool,rubber:Array,shell:Array) -> void:
	shell.append(_annulus(c,X,37.42*BUSH,35.0*BUSH,44.6,64))
	rubber.append(_annulus(c,X,34.95*BUSH,33.9*BUSH,42.0,64))
	for group in [WEBS,STOPS]:
		for row:Array in group:
			var shape:=PackedVector2Array()
			for q:Array in row:
				var p:=Vector2(q[0],q[1])
				var pull:float=q[2]
				if pull<0: p=p.normalized()*34.6
				elif pull>0: p=p.lerp(now+(p-CORE_REST).rotated(turn),pull)
				shape.append(p*BUSH*(-1.0 if flip else 1.0))
			var area:=0.0
			for i in shape.size(): area+=shape[i].cross(shape[(i+1)%shape.size()])
			if area<0: shape.reverse()
			# The webs are bonded to the core, they end on its outline.
			for part in Geometry2D.clip_polygons(shape,_core_outline(now*(-1.0 if flip else 1.0),turn)):
				if part.size()>5: rubber.append(F.piece(K.extrude(part,39.0),c,YZ))


## Rubber of a small eye: a sleeve with a lip over each face of the casting.
static func _eye_rubber(c:Vector3,axis:Vector3,bore:float,sleeve:float,lip:float,half:float,rise:float) -> Array:
	return F.turn([[sleeve,-half-rise],[sleeve+1.2,-half-rise],[sleeve+2.4,-half-1.5],[lip-.8,-half-1.3],[lip,-half-.7],[lip,-half],[bore,-half],
		[bore,half],[lip,half],[lip,half+.7],[lip-.8,half+1.3],[sleeve+2.4,half+1.5],[sleeve+1.2,half+rise],[sleeve,half+rise],[sleeve,-half-rise]],c,Basis(Quaternion(Y,axis)),48)


static func _slot(half:float,r:float,along_x:bool) -> PackedVector2Array:
	var shape:=PackedVector2Array()
	for i in 24:
		var p:=Vector2.from_angle(TAU*(i+.5)/24)*r
		if along_x: p.x+=half*signf(p.x)
		else: p.y+=half*signf(p.y)
		shape.append(p)
	return shape


## Pan head screw with a six-lobe recess, as on the damper plate.
static func _lobed(seat:Vector3,out:Vector3,r:float,length:float) -> Array:
	var recess:=PackedVector2Array()
	for i in 36: recess.append(Vector2.from_angle(TAU*i/36.0)*(r*.86+r*.14*cos(6*TAU*i/36.0)))
	var mesh:=K.merge([
		[K.lathe(PackedVector2Array([Vector2(0,-1.2),Vector2(2*r-.3,-1.2),Vector2(2*r,-.9),Vector2(2*r,-.2),Vector2(2*r-.2,0),Vector2(0,0)]),32)],
		[BlockHead._drilled(K.circle(1.52*r,Vector2.ZERO,32),[recess],2.6),Transform3D(Basis(X,PI/2),-Y*2.5*K.MM)],
		[K.lathe(PackedVector2Array([Vector2(0,0),Vector2(r-.6,0),Vector2(r-.6,length-.6),Vector2(r-1,length),Vector2(0,length)]),20)],
		[Bolt.thread(r,1.0,.6,length,16)]])
	return Bolt.place(mesh,seat,out)


static func _upper(out:Dictionary) -> void:
	var c:=TOP
	var d:=Vector3(-173,102,0)
	var strut:=_lean(c)
	var level:=_lean(CORE)
	var q:=c+Vector3(0,0,TOWER)
	out["EngineMountUpperLink"]=[load("res://assets/torque_strut.res"),AL,.61,d*K.MM]
	out["EngineMountUpperIron"]=[load("res://assets/strut_iron.res"),BLK,.4,(d+X*62)*K.MM]
	var rubber:=[]
	var shell:=[]
	# In the car the core has moved against the webs and turned with the level bracket.
	_bush(c,Vector2(1.3,-7.1)/BUSH,-RISE+deg_to_rad(1.9),false,rubber,shell)
	_pack(out,"EngineMountUpperRubber",rubber,RUB,d-X*118,.02,strut)
	for part:Array in shell: part[1]=strut*part[1]
	var core:=F.piece(BlockHead._drilled(_core_outline(Vector2.ZERO,0),[K.circle(6.5,Vector2.ZERO,32)],55.2),CORE+X*4.0,YZ)
	core[1]=level*core[1]
	shell.append(core)
	_pack(out,"EngineMountUpperSleeves",shell,ZINC,d-X*62)
	_pack(out,"EngineMountUpperCoreBolt",[Bolt.place(Bolt.make(12,1.75,80,9,13),CORE+X*CORE_SEAT,-X)],ZINC,d-X*188,.61,level)
	# Damper plate on the inboard side of the block, two six-lobe screws from the engine side.
	var plate:=_plate([[-19.6,-51.4],[-18.6,-50.3],[25.1,-50.0],[26.9,-51.2],[27.0,-53.9],[25.5,-64.8],[23.1,-80.5],[21.4,-83.7],[18.9,-84.6],[10.0,-85.7],[-.6,-85.8],[-9.0,-84.7],[-13.5,-83.1],[-14.6,-80.9],[-15.2,-78.0],[-17.7,-65.7],[-19.7,-53.9]],
		[K.circle(3.2,DAMPER_SCREWS[0]),K.circle(3.2,DAMPER_SCREWS[1])],DAMPER_SEAT-DAMPER_X-.05,c+X*(DAMPER_X+DAMPER_SEAT+.05)*.5,YZ)
	_pack(out,"EngineMountUpperDamper",[plate],Color("#a9adb0"),d+X*38,.5,strut)
	var screws:=[]
	for p:Vector2 in DAMPER_SCREWS: screws.append(_lobed(c+Vector3(DAMPER_SEAT,p.x,p.y),X,3,23.6))
	_pack(out,"EngineMountUpperBolts",screws,ZINC,d+X*76,.61,strut)
	# Tower eye. The hole in the sleeve is long across the strut.
	_pack(out,"EngineMountUpperTowerBolt",[Bolt.place(Bolt.make(12,1.75,55,9,12.8),q+Y*TOWER_SEAT,Y)],ZINC,d+Y*182,.61,strut)      # 6507491AA, length not listed
	_pack(out,"EngineMountUpperTowerBushing",[_eye_rubber(q-Y*.26,Y,17.58,13.1,20.8,14.7,2.95)],RUB,d+Y*44,.02,strut)
	_pack(out,"EngineMountUpperTowerSleeve",[F.piece(BlockHead._drilled(K.circle(13.05,Vector2.ZERO,48),[_slot(2.6,6.45,true)],35.5),q,XZ)],ZINC,d+Y*96,.61,strut)


## Lower strut 4668968AD, from one straight product photo. Its core sits 6 mm behind
## the middle of the bore, the bolt of the engine bracket passes through it.
static func _lower(out:Dictionary) -> void:
	var d:=Vector3(-151,-122,0)
	var frame:=_lean(LOW)
	var c:=LOW-Vector3(0,.3,6.0)
	var q:=LOW+Vector3(0,-.3,LOWER_LENGTH)
	out["EngineMountLowerLink"]=[load("res://assets/torque_strut_low.res"),AL,.61,d*K.MM]
	var rubber:=[]
	var steel:=[]
	_bush(c,Vector2(-.3,-6.0)/BUSH,0,true,rubber,steel)
	rubber.append(_eye_rubber(q,X,19.4,14.6,23.0,15.6,4.6))
	steel.append(F.piece(BlockHead._drilled(_core_outline(Vector2.ZERO,0),[K.circle(7.4,Vector2.ZERO,32)],49),LOW,YZ))
	steel.append(F.piece(BlockHead._drilled(K.circle(14.55,Vector2.ZERO,48),[_slot(2.8,6.35,false)],41),q,YZ))
	steel.append(_annulus(q-X*25.5,X,13,6.25,9))
	# 6504989AA, M14 x 2 x 95 into the lower bracket. 6505658AA, PL 9-144 Fig. 94:
	# the pencil strut slips over the exposed M8 end, 120 mm overall, shoulder split
	# fitted to the eye.
	var tip:=q-X*65
	var bolts:=[Bolt.place(Bolt.make(12,1.75,85,11,12),q-X*30,-X),Bolt.place(Bolt.thread(4,1.25,0,24,16),tip,-X),
		F.turn([[0,0],[4,0],[3.7,.45],[0,.45]],tip,Basis(Quaternion(Y,X)),16),Bolt.place(Bolt.make(14,2.0,95,LOW_HEAD,14),LOW-X*24.5,-X)]
	_pack(out,"EngineMountLowerRubber",rubber,RUB,d-X*51,.02,frame)
	_pack(out,"EngineMountLowerSleeves",steel,ZINC,d-X*97,.61,frame)
	_pack(out,"EngineMountLowerBolts",bolts,ZINC,d-X*188,.61,frame)


## 6506379AA, EDV/DDR original M12 x 1.75 x 85. The replacement
## 6508086AA lists two lengths. Recess and runout profiles are fitted.
static func _right_socket() -> Array:
	var socket:=PackedVector2Array()
	for i in 48:
		var angle:=i*TAU/48.0
		socket.append(Vector2.from_angle(angle)*(5.1+.65*cos(6*angle)))
	var face:=BlockHead._drilled(K.circle(9.4,Vector2.ZERO,48),[socket],7)
	var mesh:=K.merge([
		[face,Transform3D(Basis(X,PI/2),-Y*(SOCKET_FLOOR+3.5)*K.MM)],
		[K.lathe(PackedVector2Array([Vector2(0,-4.5),Vector2(9.4,-4.5),
			Vector2(9.4,-2.6),Vector2(11.5,-2),Vector2(11.5,-.3),Vector2(11.2,0),
			Vector2(6,0),Vector2(6,56),Vector2(5.055,57),Vector2(0,57)]),48)],
		[Bolt.thread(6,1.75,57,85,20)],
		[K.lathe(PackedVector2Array([Vector2(0,85),Vector2(5.055,85),Vector2(5,84.9),Vector2(0,84.9)]),20)]])
	return Bolt.place(mesh,SOCKET_SEAT,-X)


## Right mount 4668902AD: pressed plate with a round bead, can, rubber with two slits
## and a crescent below the core, snubber on top. Shapes from the product photo of the
## part, the way it stands on the rail from PL 9-142 Fig. 91.
static func _right(out:Dictionary) -> void:
	var rail:=[]
	var rail_screw:=Left.rail_screw()
	for pos in RAIL_HOLES: rail.append(Bolt.place(rail_screw,ISO+CAN+YZ*Vector3(pos.x,pos.y,RAIL_PLATE),X))
	var move:=Vector3(-224,0,0)
	var frame:=_lean(ISO)
	_pack(out,"EngineMountFlange",[[preload("res://assets/mount_flange.res"),Transform3D.IDENTITY]],BLK,move,.61)
	_pack(out,"EngineMountCan",[F.turn([[36.9,-46],[39.3,-46],[39.3,3.2],[36.9,3.2],[36.9,-46]],ISO+CAN,Basis(Quaternion(Y,X)),56)],BLK,move-X*12,.61,frame)
	_pack(out,"EngineMountSnubber",[[preload("res://assets/mount_rubber.res"),Transform3D.IDENTITY],[preload("res://assets/mount_snubber.res"),Transform3D.IDENTITY]],RUB,move-X*80,.01)
	_pack(out,"EngineMountSleeve",[F.piece(BlockHead._drilled(_poly(CORE_SHAPE),[K.circle(6.45,Vector2.ZERO,32)],69),ISO,YZ)],ZINC,move-X*145,.61,frame)
	_pack(out,"EngineMountRailBolts",rail,ZINC,move+X*47,.61,frame)
	_pack(out,"EngineMountBolts",[_right_socket()],ZINC,move-X*198)


## Bracket 5274500AB and the lower strut bracket are castings traced from the
## factory drawings, the depths behind the visible faces are estimates.
## Ground lead between the body bracket on the right strut tower and the engine
## (2.4 L engine removal, step 11). The end at the bracket shows in photo
## 00-engine-out/07, the end at the engine is hidden there and only assumed.
static func ground_path() -> PackedVector3Array:
	var points:=PackedVector3Array()
	for p in [Vector3(-20.2,23.7,17.0),Vector3(-13.1,24.3,23.5),Vector3(-.7,24.7,35.1),Vector3(13.7,24.9,48.9),Vector3(29.9,25.1,65.3),Vector3(40.9,24.1,76.7),Vector3(48.5,10.7,87.1)]:
		points.append(leaned(TOP,TOP+Z*TOWER+p))
	points.append_array(PackedVector3Array([Vector3(-291,356,100),Vector3(-296,322,92),Vector3(-300.5,290,84),Vector3(-302.5,266,75),Vector3(-301,254.6,66)]))
	return K.spline(points,6)


static func _ground(out:Dictionary) -> void:
	var turn:=turned(TOP)
	var seat:=TOP+Z*TOWER+Vector3(GROUND_SCREW.x,20.8,GROUND_SCREW.y)
	var way:=Vector3(.733,0,.68)
	var path:=ground_path()
	var metal:=[]
	var hold:=[]
	for lug in [[leaned(TOP,seat),turn*way,turn*Y],[GROUND_END,Vector3(-.02,.18,.98).normalized(),Y]]:
		var o:Vector3=lug[0]
		var a:Vector3=lug[1]
		var up:Vector3=lug[2]
		var side:=up.cross(a).normalized()
		metal.append(_annulus(o+up*.6,up,6.6,3.3,1.2,28))
		metal.append([K.box(Vector3(7,1.2,9)),Transform3D(Basis(side,up,a),(o+a*8.6+up*.6)*K.MM)])
		metal.append([K.tube(PackedVector3Array([o+a*11.5+up*2.6,o+a*21.5+up*2.9]),3.3,16),Transform3D.IDENTITY])
		hold.append(Bolt.place(Bolt.make(6,1,16,5,6.4),o+up*1.2,up))
	_pack(out,"StrutGroundEyes",metal,Color("#c3bca4"),Vector3(-150,150,0),.7)
	_pack(out,"StrutGroundScrews",hold,ZINC,Vector3(-150,176,0))
	_pack(out,"StrutGround",[[K.tube(path,3.4,14),Transform3D.IDENTITY]],BLK,Vector3(-150,150,0),.02)


static func _supports(out:Dictionary) -> void:
	var tower:=[]
	var bolts:=[]
	var screw:=Bolt.make(10,1.5,100,SUPPORT_HEAD,10.5)
	for station in BlockHead.PEDESTAL_STATIONS:
		bolts.append(Bolt.place(screw,Vector3(SUPPORT_X,station.y,-station.x),-X))
	# 6505699AA, M10 x 1.5 x 60, down through the iron bracket of the upper strut.
	var pad_bolts:=[]
	var up:=Basis(X,LEAN)*Y
	for rear in [false,true]: pad_bolts.append(Bolt.place(Bolt.make(10,1.5,60,PAD_HEAD,10.5),pad_seat(rear),up))
	_pack(out,"EngineMountUpperPadBolts",pad_bolts,ZINC,-X*111+Y*182)
	# Body bracket 4668263AE: a channel in body colour that takes the bushing between
	# its two plates. Outline and holes from the parts drawing, PL Fig. 96 and four photos.
	var middle:=TOP+Z*TOWER
	var edge:=PackedVector2Array([Vector2(3.1,131.2),Vector2(4.1,102.3),Vector2(3.4,78.8),Vector2(-1.3,56.2),Vector2(-7.8,43.9),Vector2(-18.2,31.6),Vector2(-30.7,23.0),
		Vector2(-47.2,13.4),Vector2(-68.8,7.7),Vector2(-91.4,4.3),Vector2(-116.0,1.9),Vector2(-133.7,-.9)])
	var front:=[[-141.5,-6.7],[-141.4,-13.4],[-136.5,-16.3],[-123.7,-12.0],[-107.9,-10.0],[-76.3,-10.0],[-46.6,-12.0],[-16.8,-14.9],[3.0,-16.3],[14.8,-14.4],[25.4,-7.6],[32.9,3.9],[36.4,16.3],[37.4,31.6],[34.4,125.6],[33.1,133.9],[5.9,135.8]]
	var sheet:=[]
	for q in edge: sheet.append([q.x,q.y])
	var top_holes:=[K.circle(6.5,Vector2.ZERO,32),K.circle(3.3,GROUND_SCREW,20),K.circle(4,Vector2(-48.4,3.4)),K.circle(4.3,Vector2(20.8,48.6)),K.circle(2.5,Vector2(20.4,75.6)),
		K.circle(3.5,Vector2(22.6,101.4)),K.circle(3.85,index_hole(),24),K.circle(3,Vector2(-129.7,-8.6))]
	tower.append(_plate(front+sheet,top_holes,3,middle+Y*19.3,XZ))
	# Rolled lip along the free edge of the top plate.
	var lip:=PackedVector2Array()
	for q in front.slice(1,16): lip.append(Vector2(q[0],q[1]))
	tower.append(_strip_wall(lip,1.3,4.4,middle+Y*18.6))
	var low:=[[-133.4,-3.7],[-126.0,-22.7],[-58.1,-18.9],[8.8,-14.7],[17.5,-9.9],[22.0,2.9],[22.4,21.8],[20.3,59.7],[14.2,97.5],[9.2,129.7],[3.3,131.5]]
	tower.append(_plate(low+sheet.slice(1),[K.circle(6.5,Vector2.ZERO,32),K.circle(3.5,Vector2(-86.0,-8.5))],3,middle+Y*(-19.4),XZ))
	var hem:=PackedVector2Array()
	for q in low.slice(1,6): hem.append(Vector2(q[0],q[1]))
	tower.append(_strip_wall(hem,1.4,14.0,middle+Y*(-26.4)))
	# Upright web against the tower. Its two flat ends take the bolt and the stud.
	var bend:=PackedVector2Array([Vector2(3.6,94)])
	bend.append_array(edge.slice(2,10))
	bend.append(Vector2(-103,3.2))
	tower.append(_strip_wall(bend,1.5,41.7,middle-Y*.05))
	tower.append(_web(Vector2(3.6,131.2),Vector2(3.6,94),Vector2(-5.1,116.4),1.25,41.7,middle-Y*.05))
	tower.append(_web(Vector2(-103,3.2),Vector2(-133.7,-.9),Vector2(-119.7,-2.0),.25,41.7,middle-Y*.05))
	# Weld nut below the lower plate and the washer under the bolt's flange.
	tower.append(F.piece(BlockHead._drilled(K.circle(10.4,Vector2.ZERO,6),[K.circle(6.05,Vector2.ZERO,24)],10),middle+Y*(-26.0),XZ))
	var body:=[_annulus(middle+Y*(TOWER_SEAT-1.25),Y,13.6,6.4,2.5,32)]
	body.append(Bolt.place(Bolt.make(12,1.75,30,9,12.8),middle+Vector3(-119.5,.2,-.51),Vector3(.1324,0,-.9912)))
	body.append(Bolt.place(Bolt.thread(6,1.75,0,26,16),middle+Vector3(-5.1,1.2,116.4),X))
	body.append(F.piece(BlockHead._drilled(K.circle(10.6,Vector2.ZERO,6),[K.circle(6.05,Vector2.ZERO,24)],10.4),middle+Vector3(10.0,1.2,116.4),YZ))
	body.append(_annulus(middle+Vector3(5.1,1.2,116.4),X,13,6.1,1.2,32))
	_pack(out,"EngineMountUpperBodyBolts",body,ZINC,Vector3(-173,118,0),.61,_lean(TOP))
	# 6101864, four M10 x 1.5 x 35 from the radiator side.
	var side_bolts:=[]
	for seat in BLOCK_SEATS: side_bolts.append(Bolt.place(Bolt.make(10,1.5,35,9,10.5,true),seat,-Z))
	_pack(out,"EngineMountLowerSideBolts",side_bolts,ZINC,-Z*96)
	out["EngineMountPedestal"]=[load("res://assets/mount_bracket.res"),AL,.61,-X*102*K.MM]
	_pack(out,"EngineMountUpperTower",tower,PAINT,Vector3(-173,91,0),.25,_lean(TOP))
	out["EngineMountLowerBracket"]=[load("res://assets/strut_bracket.res"),AL,.61,Vector3(-14,-42,-46)*K.MM]
	_pack(out,"EngineMountSupportBolts",bolts,ZINC,-X*215)


## Left mount in the full-engine exploded view. The rail bracket rises off the mount once
## the through bolt is out, with its screws and nut. The rail screws then draw back inside
## the box and drop out below. The arm stays on the case until the clutch line has risen
## above it.
static func trans_offset(id:String,travel:Vector3,t:float) -> Vector3:
	var base:=X*.952*t
	var arm:=base+X*.049*smoothstep(.4,.55,t)+Y*.17*smoothstep(.38,1,t)
	var frame:=base+Y*(.062*smoothstep(.004,.03,t)+.068*smoothstep(.05,.2,t)+.198*maxf(0,(t-.26)/.74))+(Z*.142-X*.028)*smoothstep(.43,.89,t)
	match id:
		"TransMountBolts": return arm+X*.061*smoothstep(0,.062,t)
		"TransMountThroughBolt": return frame+X*.159*smoothstep(0,.004,t)
		"TransMountFrameNut": return frame+Basis(X,LEAN)*Y*.06*smoothstep(0,.09,t)
		"TransMountFrameBolts": return frame-X*.047*smoothstep(.03,.12,t)-Basis(X,LEAN)*Y*.12*smoothstep(.12,.3,t)
		"TransMountFrame": return frame
		"TransMountShell","TransMountIsolator","TransMountCollar": return arm+travel*smoothstep(.6,1,t)
	return arm


## On the gear case the three screws clear before the arm lifts off. Alone, the bracket
## leaves first, then core, rubber and shell are pressed out of the arm one after the
## other. In the real part they are bonded together.
static func inspection_offset(view:String,id:String,t:float) -> Vector3:
	if view=="TBare":
		var arm:=X*.081*smoothstep(.065,.115,t)+Y*.205*smoothstep(.115,.20,t)
		return arm+X*.065*smoothstep(0,.065,t) if id=="TransMountBolts" else arm
	var up:=Basis(X,LEAN)*Y
	var frame:=up*.158*smoothstep(.23,.55,t)
	match id:
		"TransMountBolts": return X*.09*smoothstep(0,.22,t)
		"TransMountThroughBolt": return frame+X*.185*smoothstep(0,.22,t)
		"TransMountFrameNut": return frame+up*.05*smoothstep(0,.22,t)
		"TransMountFrameBolts": return frame-X*.047*smoothstep(.5,.6,t)-up*.075*smoothstep(.6,.75,t)
		"TransMountFrame": return frame
		"TransMountShell": return X*.076*smoothstep(.75,1,t)
		"TransMountIsolator": return X*(.076*smoothstep(.65,.8,t)+.076*smoothstep(.75,1,t))
		"TransMountCollar": return X*(.085*smoothstep(.5,.65,t)+.076*smoothstep(.65,.8,t)+.076*smoothstep(.75,1,t))
	return Vector3.ZERO


static func build() -> Dictionary:
	var out:={}
	_right(out)
	_upper(out)
	_lower(out)
	_supports(out)
	_ground(out)
	Left.add(out)
	return out
