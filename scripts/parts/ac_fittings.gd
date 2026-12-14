## EDV plumbing plate 24 (2004 PL pp. 299–300), PL 24-42..44 and the
## installed caps, clamps and crimp necks in refs/00-engine-bay/01,05,10.
## Dimensions in mm. These are fitted hose ends, not tooling dimensions.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const AL := Color("#b0b2b1")
const RUBBER := Color("#22252a")
const STEEL := Color("#86888b")


static func frame(axis:Vector3) -> Basis:
	return Basis(Quaternion(Y,axis))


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
static func crimp(parts:Array,p:Vector3,n:Vector3,pipe:float,hose:float) -> void:
	var profile:=[[hose+.22,-26],[hose+1.2,-26],[hose+1.8,-25]]
	for i in 4:
		var h:float=-24+i*5.8
		profile.append_array([[hose+1.8,h],[hose+.68,h+.8],[hose+.68,h+2.8],[hose+1.8,h+3.5]])
	profile.append_array([[hose+1.8,0],[hose+1.2,1.5],[pipe+1.35,3.75],[pipe+1.35,7],
		[pipe+.16,7],[pipe+.16,.05],[hose+.22,.05],[hose+.22,-26]])
	parts.append(F.turn(profile,p,frame(n),28))


## Pad-mount receiver/drier and paired ports on the timing-side line bundle.
## RD 10032C listing gives 70 × 165 mm. Grommet 5264643AD, PL 24 Fig. 23.
const TOP := Vector3(-515,251,-147)
const INLET := TOP+Vector3(-11,0,-15)
const OUTLET := TOP+Vector3(11,0,15)


static func receiver(out:Dictionary) -> void:
	var shell:=[F.turn([[0,-165],[27,-165],[31,-164],[34,-161],[35,-156],
		[35,-9],[34.7,-8],[34.7,-5],[35,-4.5],[35,-1.6],[33.7,0],[0,0]],TOP,Basis.IDENTITY,56)]
	var holes:=[]
	for v in [[INLET,5.6],[OUTLET,5.6],[INLET+X*18,3.38],[OUTLET-X*18,3.38]]:
		holes.append([v[0],Y,v[1],-13,1])
		shell.append(F.turn([[0,-13],[v[1],-13],[v[1],0]],v[0]))
	# Cut only the top of the can, preserving the cylindrical counterbores.
	shell[0]=F.piece(F.port_shell(K.merge([shell[0]]),holes))
	out["ACReceiver"]=[K.merge(shell),Color("#999b9e"),.66,Vector3.ZERO]
	var boot:=[F.turn([[35.3,-82],[40,-82],[42.2,-84],[42.2,-88],[39,-89],[39,-93],
		[41,-94],[41,-98],[37,-100],[37,-140],[36,-143],[35.3,-143],[35.3,-82]],
		TOP,Basis.IDENTITY,48)]
	put(out,"ACReceiverGrommet",boot,RUBBER,.03)


## Schrader neck with knurled protective cap. The two different bases let
## the larger high-side port and smaller suction port be identified.
static func port(parts:Array,caps:Array,p:Vector3,high:bool) -> void:
	var r:=8.4 if high else 7.45
	parts.append(F.turn([[0,0],[r+1,0],[r+1,8],[r,10],[r,14],[r-.9,15],[r-.9,22],[0,22]],p))
	parts.append(F.turn([[0,10],[r+1,10],[r+1,15],[0,15]],p,Basis.IDENTITY,6))
	caps.append(F.turn([[r-.68,16],[r+1.25,16],[r+1.25,18],[r+.65,19],
		[r+.65,31],[r-.5,32],[0,32],[0,23],[r-.68,23],[r-.68,16]],p))
	# Raised H and L molded into the cap faces.
	var center:=p+Y*32.27
	caps.append(F.plate(1.25,8,.3,.6,center-X*2.35,F.FLAT))
	caps.append(F.plate(5.6,1.25,.3,.6,center+Z*(0 if high else 3.36),F.FLAT))
	if high: caps.append(F.plate(1.25,8,.3,.6,center+X*2.35,F.FLAT))
	for i in 18:
		var b:=Basis(Y,TAU*i/18)
		caps.append(F.plate(.82,10,.35,.95,p+b.z*(r+.84)+Y*25,b))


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
