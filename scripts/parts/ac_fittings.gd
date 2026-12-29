## EDV plumbing plate 24 (2004 PL pp. 299–300), PL 24-42..44 and the
## installed caps, clamps and crimp necks in refs/00-engine-bay/01,05,10.
## Receiver, blocks and ports are placed in the level car frame from three
## photos that look at them from three sides, 00-engine-out/02 and 07 and
## 00-engine-bay/05. The three agree within 1-3 mm.
## Dimensions in mm. These are fitted hose ends, not tooling dimensions.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const AL := Color("#b0b2b1")
const RUBBER := Color("#22252a")
const STEEL := Color("#86888b")


static func frame(axis:Vector3) -> Basis:
	return Basis(Quaternion(Y,axis))


## Level car coordinates: along the crank, height, rearward.
static func car(x:float,h:float,b:float) -> Vector3:
	return CarFit.LEVEL*Vector3(x,h,b)


static func put(out:Dictionary,id:String,batch:Array,color:Color,metal:float) -> void:
	out[id]=[K.merge(batch),color,metal,Vector3.ZERO]


static func screw(parts:Array,p:Vector3,n:Vector3,length:=10.0,r:=3.0,nut:=false) -> void:
	var b:=frame(n)
	var hole:=r/cos(PI/6)+.12 if nut else 0.0
	if not nut: parts.append(F.turn([[0,-length],[r-.45,-length],[r,1-length],[r,.1],[0,.1]],p,b,16))
	parts.append(F.turn([[hole,0],[r*2.22,0],[r*2.22,.9],[r*2,1.35],[hole,1.35],[hole,0]],p,b,24))
	parts.append(F.turn([[hole,1.35],[r*1.86,1.35],[r*1.86,5.15],[r*1.64,5.75],
		[hole,5.75],[hole,1.35]],p,b,6))


## Each pad is drilled on the actual stud axis and has a stepped,
## hollow spigot. The crimped line starts at the outside of this pad.
static func pad(parts:Array,p:Vector3,n:Vector3,stud:Vector3,bore:float,stud_nut:=false) -> void:
	var u:=p.direction_to(stud)
	var d:=p.distance_to(stud)
	var flange:=K.circle(bore+4,Vector2.ZERO,28)
	flange.append_array(K.circle(7.7,Vector2(d,0),20))
	flange=Geometry2D.convex_hull(flange)
	flange.resize(flange.size()-1)
	var r:=3.95 if stud_nut else 3.3
	var holes:=[K.circle(bore-2,Vector2.ZERO,24),K.circle(r,Vector2(d,0),16)]
	parts.append(F.piece(BlockHead._drilled(flange,holes,10),p+n*5.1,Basis(u,n.cross(u),n)))
	parts.append(F.turn([[bore-2,-6],[bore-.8,-6],[bore-.32,-5.25],[bore-.32,-4],
		[bore-.9,-3.68],[bore-.9,-2.2],[bore-.32,-1.9],[bore-.32,.1],[bore-2,.1],[bore-2,-6]],p,frame(n)))
	parts.append(F.turn([[bore-2,10.1],[bore+2.4,10.1],[bore+2.4,12],[bore+1.25,13.5],
		[bore-2,13.5],[bore-2,10.1]],p,frame(n)))
	screw(parts,stud+n*10.1,n,15,3.7 if stud_nut else 3.0,stud_nut)


## The axis always points from the crimp onto the rigid line.
static func crimp(parts:Array,p:Vector3,n:Vector3,pipe:float,hose:float,length:=26.0) -> void:
	var profile:=[[hose+.22,-length],[hose+1.2,-length],[hose+1.8,1-length]]
	for i in 4:
		var h:float=-24+i*5.8
		profile.append_array([[hose+1.8,h],[hose+.68,h+.8],[hose+.68,h+2.8],[hose+1.8,h+3.5]])
	profile.append_array([[hose+1.8,0],[hose+1.2,1.5],[pipe+1.35,3.75],[pipe+1.35,7],
		[pipe+.16,7],[pipe+.16,.05],[hose+.22,.05],[hose+.22,-length]])
	parts.append(F.turn(profile,p,frame(n),28))


## Block whose tube leaves through the side, 20 mm tall, with one screw.
const BLOCK := 20.5
const PIPE := 11.0      # height of the tube above the lid
static func side_block(parts:Array,p:Vector3,n:Vector3,stud:Vector3,way:Vector3,bore:float,tube:float) -> void:
	var u:=p.direction_to(stud)
	var d:=p.distance_to(stud)
	var flange:=K.circle(8,Vector2.ZERO,28)
	flange.append_array(K.circle(8,Vector2(d,0),28))
	flange=Geometry2D.convex_hull(flange)
	flange.resize(flange.size()-1)
	var turn:=Basis(u,n.cross(u),n)
	# The port runs up to the level of the pipe and turns into it there.
	const PORT := 13.0
	parts.append(F.piece(BlockHead._drilled(flange,[K.circle(3.3,Vector2(d,0),16),K.circle(bore-1.2,Vector2.ZERO,20)],PORT-.1),p+n*(PORT*.5+.05),turn))
	parts.append(F.piece(BlockHead._drilled(flange,[K.circle(3.3,Vector2(d,0),16)],BLOCK-.1-PORT),p+n*((PORT+BLOCK-.1)*.5),turn))
	parts.append(F.turn([[bore-2,-6],[bore-.8,-6],[bore-.32,-5.25],[bore-.32,-4],
		[bore-.9,-3.68],[bore-.9,-2.2],[bore-.32,-1.9],[bore-.32,.1],[bore-2,.1],[bore-2,-6]],p,frame(n)))
	# Brazed socket around the tube, half way up the block.
	parts.append(F.turn([[tube-.2,bore],[tube+1.9,bore],[tube+1.9,bore+6.8],[tube+1.2,bore+7.6],
		[tube-.2,bore+7.6],[tube-.2,bore]],p+n*PIPE,frame(way),20))
	screw(parts,stud+n*BLOCK,n,20,3.0)


## Pad-mount receiver/drier and paired ports on the timing-side line bundle.
## RD 10032C listing gives 70 × 165 mm. Grommet 5264643AD, PL 24 Fig. 23.
## The lid measures 71-72 mm across in the photos.
static var UP := CarFit.LEVEL.y
static var TOP := car(-460.5,349,-101)
static var INLET := car(-444.5,349,-114.5)
static var OUTLET := car(-457.5,349,-101)
static var INLET_SCREW := car(-457.3,349,-122.4)
static var OUTLET_SCREW := car(-468.8,349,-86.1)


static func receiver(out:Dictionary) -> void:
	var stand:=CarFit.LEVEL
	var shell:=[F.turn([[0,-165],[27,-165],[31,-164],[34,-161],[35,-156],
		[35,-9],[34.7,-8],[34.7,-5],[35,-4.5],[35,-1.6],[33.7,0],[0,0]],TOP,stand,56)]
	var holes:=[]
	for v in [[INLET,5.6],[OUTLET,5.6],[INLET_SCREW,3.38],[OUTLET_SCREW,3.38]]:
		holes.append([v[0],UP,v[1],-13,1])
		shell.append(F.turn([[0,-13],[v[1],-13],[v[1],0]],v[0],stand))
	# Cut only the top of the can, preserving the cylindrical counterbores.
	shell[0]=F.piece(F.port_shell(K.merge([shell[0]]),holes))
	out["ACReceiver"]=[K.merge(shell),Color("#999b9e"),.66,Vector3.ZERO]
	var boot:=[F.turn([[35.3,-82],[40,-82],[42.2,-84],[42.2,-88],[39,-89],[39,-93],
		[41,-94],[41,-98],[37,-100],[37,-140],[36,-143],[35.3,-143],[35.3,-82]],
		TOP,stand,48)]
	put(out,"ACReceiverGrommet",boot,RUBBER,.03)


## Schrader neck with its protective cap: a knurled skirt below, a hexagon on
## top, 19 mm tall (00-engine-out/07). The two bases differ in size.
static func port(parts:Array,caps:Array,p:Vector3,high:bool,b:=Basis.IDENTITY,neck:=10.0) -> void:
	var r:=8.4 if high else 7.45
	parts.append(F.turn([[0,0],[r+1,0],[r+1,neck-3.2],[r,neck-1.6],[r,neck+5],[r-.9,neck+6],[r-.9,neck+8.6],[0,neck+8.6]],p,b))
	parts.append(F.turn([[0,neck-3.2],[r+1.2,neck-3.2],[r+1.2,neck-.4],[0,neck-.4]],p,b,6))
	var o:=p+b.y*neck
	var skirt:=9.6 if high else 9.1
	caps.append(F.turn([[r+.1,0],[skirt,0],[skirt,7.6],[skirt-1.1,9.2],[r-1.2,9.2],[r+.1,7.6],[r+.1,0]],o,b))
	caps.append(F.turn([[0,9.0],[skirt-.7,9.0],[skirt-.7,17.4],[skirt-1.8,19],[1.3,19],[1.3,17.6],[0,17.6]],o,b,6))
	# Raised H and L molded into the cap faces.
	var center:=o+b.y*19.2
	var bar:=b*F.FLAT
	caps.append(F.plate(1.1,5,.3,.5,center-b.x*4.4,bar))
	if high:
		caps.append(F.plate(1.1,5,.3,.5,center-b.x*2.0,bar))
		caps.append(F.plate(2.6,1.1,.3,.5,center-b.x*3.2,bar))
	else: caps.append(F.plate(2.6,1.1,.3,.5,center-b.x*3.2+b.z*2.0,bar))
	for i in 28:
		var side:=b*Basis(Y,TAU*i/28)
		caps.append(F.plate(.8,7,.3,.8,o+side.z*(skirt+.1)+b.y*3.9,side))


## Outline of a block that joins a wide and a narrow end.
static func oblong(wide:float,narrow:float,d:float) -> PackedVector2Array:
	var hull:=Geometry2D.convex_hull(K.circle(wide,Vector2.ZERO,36)+K.circle(narrow,Vector2(d,0),28))
	hull.resize(hull.size()-1)
	return hull


## Joint of the return line beside the strut: a block with a captured round head
## stud and a slotted plate, held by one flange nut. Outline, both thicknesses,
## stud, nut and head are measured in 00-engine-out/07.
const JOINT_BLOCK := 19.4
const JOINT_PLATE := 9.6
static func joint_block(parts:Array,p:Vector3,n:Vector3,stud:Vector3) -> void:
	var u:=p.direction_to(stud)
	var d:=p.distance_to(stud)
	parts.append(F.piece(BlockHead._drilled(oblong(14.6,8.6,d),[K.circle(8.1,Vector2.ZERO,28),K.circle(2.95,Vector2(d,0),16)],JOINT_BLOCK-.1),p-n*(JOINT_BLOCK*.5+.05),Basis(u,n.cross(u),n)))
	parts.append(F.turn([[0,-JOINT_BLOCK],[2.9,-JOINT_BLOCK],[2.9,30],[2.5,30.8],[0,30.8]],stud,frame(n),16))
	parts.append(F.turn([[0,0],[6.8,0],[6.5,2.0],[5.2,3.8],[3.0,4.9],[0,5.2]],stud-n*JOINT_BLOCK,frame(-n),24))


static func joint_plate(parts:Array,p:Vector3,n:Vector3,stud:Vector3) -> void:
	var u:=p.direction_to(stud)
	var d:=p.distance_to(stud)
	var slot:=K.circle(3.5,Vector2(d,0),24)
	slot.append_array(PackedVector2Array([Vector2(d+14,-3.5),Vector2(d+14,3.5)]))
	slot=Geometry2D.convex_hull(slot)
	slot.resize(slot.size()-1)
	var cut:=Geometry2D.clip_polygons(oblong(14.6,8.6,d),slot)
	parts.append(F.piece(BlockHead._drilled(cut[0],[K.circle(6.6,Vector2.ZERO,28)],JOINT_PLATE-.1),p+n*(JOINT_PLATE*.5),Basis(u,n.cross(u),n)))
	# Spigot with its O-ring groove, and the bead of the tube at the front.
	parts.append(F.turn([[5.6,-7],[7.2,-7],[7.7,-6.2],[7.7,-4.6],[7.1,-4.3],[7.1,-2.7],[7.7,-2.4],[7.7,.1],[5.6,.1],[5.6,-7]],p,frame(n)))
	parts.append(F.turn([[6.6,JOINT_PLATE],[9.9,JOINT_PLATE],[9.9,JOINT_PLATE+2.2],[9.1,JOINT_PLATE+3.2],[7.9,JOINT_PLATE+3.6],[6.6,JOINT_PLATE+3.6],[6.6,JOINT_PLATE]],p,frame(n)))
	screw(parts,stud+n*JOINT_PLATE,n,15,3.0,true)


## PL Fig. 23. H-block at the evaporator tapping plate. Keep the two
## refrigerant paths separate and recess the two valve fasteners.
static func expansion(out:Dictionary,core:Script) -> void:
	var c:Vector3=(core.EVAP_OUT+core.EVAP_IN)*.5
	var drill:=[K.circle(8.45,Vector2(0,13)),K.circle(5.65,Vector2(0,-13)),
		K.circle(3.3,Vector2.ZERO)]
	for b:Vector3 in core.EVAP_BOLTS: drill.append(K.circle(3.35,Vector2(b.x-c.x,0),20))
	var body:=[F.piece(BlockHead._drilled(K.rounded_rect(42,54,4),drill,36),c-Z*18.15)]
	var cuts:=[]
	for b:Vector3 in core.EVAP_BOLTS:
		cuts.append([b,-Z,7.05,29.8,37])
		body.append(F.turn([[3.35,0],[7.05,0],[7.05,6.35]],b-Z*29.8,frame(-Z)))
	body[0]=F.piece(F.port_shell(K.merge([body[0]]),cuts))
	for b:Vector3 in core.EVAP_BOLTS: screw(body,b-Z*29.8,-Z,40)
	var top:=c+Vector3(0,27,-18)
	body.append(F.turn([[0,0],[14,0],[14,3],[12,4],[12,6],[15,7],
		[16.4,8],[16.4,10],[13,12],[9,13],[0,13]],top))
	var lower:=c+Vector3(0,-27,-18)
	body.append(F.turn([[0,0],[9,0],[9,4],[7,5],[7,10],[0,10]],lower,frame(-Y)))
	put(out,"ACExpansionValve",body,Color("#a5a39d"),.71)
	var switch:=[F.turn([[0,0],[10,0],[10,2],[9,3],[9,10],[0,10]],lower-Y*10,frame(-Y),6)]
	var sw:=lower-Y*20
	switch.append(F.turn([[0,0],[8.9,0],[8.9,3],[9.9,3.5],[9.9,7],[0,7]],sw,frame(-Y)))
	for x in [-3.3,3.3]:
		switch.append(F.plate(1,2.6,.26,7.5,sw+X*x-Y*15.9,Basis(X,Z,-Y)))
	put(out,"ACLowSwitch",switch,STEEL,.77)
	var plug:=[F.plate(17,12,3,5,sw-Y*9.55,Basis(X,Z,-Y)),
		F.piece(K.frame_plate(K.rounded_rect(17,12,3),K.rounded_rect(14.5,9.5,2),13),sw-Y*18.55,Basis(X,Z,-Y)),
		F.plate(7,2,1,5,sw-Y*19-Z*6.7,Basis(X,Z,-Y))]
	put(out,"ACLowSocket",plug,RUBBER,.05)
