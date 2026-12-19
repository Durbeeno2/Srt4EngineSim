## 2004 SRT-4 four-point mounting. PL 9-142..145 figs 90,91,92,96;
## Mopar 5085122AB, 5274904AD, MPx upper bolt photos 40/734 and
## Modern Performance in-car T850 mount 100/8503 (location only).
## Brackets and isolator profiles are photo fits in engine-frame mm.
## Only the 119 mm projected alignment datum is a service measurement.
extends RefCounted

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
const TOP := Vector3(-340,282,-56)
const LOW := Vector3(-309,-163,-67)
const ISO := Vector3(-386,156,0)
const REAR_BOLT := TOP+Vector3(45,-1.5,18)
const INDEX := Vector3(-333,302,REAR_BOLT.z+119)


static func _pack(out:Dictionary,name:String,parts:Array,col:Color,d:Vector3,metal:=.61) -> void:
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


static func _pad(c:Vector3,w:float,h:float,d:float,b:Basis,offsets:Array,r:=6.25) -> Array:
	var holes:=[]
	for pos in offsets:
		holes.append(K.circle(r,pos))
	return F.piece(BlockHead._drilled(K.rounded_rect(w,h,4),holes,d),c,b)


## Four lobes, open voids and bonded inner and outer sleeves. The large
## eye of each link takes a horizontal bolt and a rectangular ferrule.
static func _isolator(c:Vector3,r:float,w:float,parts:Array,rubber:Array,hardware:Array) -> void:
	parts.append(_annulus(c,X,r,r-5,w))
	rubber.append(_annulus(c,X,r-5,r-8,w-2))
	rubber.append(_annulus(c,X,16.2,12,w-7))
	hardware.append(_annulus(c,X,12,6.25,w+4,8))
	for i in 4:
		var a:float=TAU*i/4+.21
		var v:=K.circle(r-7.4,Vector2.ZERO,6,a-.29,a+.29)
		var u:=K.circle(15.8,Vector2.ZERO,5,a-.44,a+.44)
		u.reverse()
		v.append_array(u)
		rubber.append(F.piece(K.extrude(v,w-6),c,YZ))


static func _links(out:Dictionary,upper:bool) -> void:
	var label:="EngineMountUpper" if upper else "EngineMountLower"
	var cast:=[]
	var rubber:=[]
	var steel:=[]
	var bolts:=[]
	var c:=TOP if upper else LOW
	var q:=c+Vector3(0,0,115 if upper else 247)
	var axis:=Y if upper else X
	var d:=Vector3(-173,102,0) if upper else Vector3(-151,-122,0)
	_isolator(c,39,45,cast,rubber,steel)
	if upper:
		# Recessed web, flared ribs, small vertical bushing at tower.
		var outline:=[[29,25],[36,22],[103,14],[109,13],[109,-13],[99,-14],[35,-23],[29,-25],[36,-11],[38,0],[36,11]]
		cast.append(_plate(outline,[],6,c,ZY))
		for side:float in [-1,1]:
			cast.append(_plate([[27,side*28],[39,side*23],[115,side*15],[115,side*9],[39,side*17],[32,side*20]],[],39,c,ZY))
		cast.append(_pad(c-Z*41,22,34,9,ZY,[Vector2(0,9),Vector2(0,-9)],2.6))
		for y:float in [-9,9]:
			_bolt(bolts,c+Y*y-Z*41-X*4.5,-X,10,2.3)
		_bolt(bolts,q+Y*21,Y,64,5.8)
	else:
		# Lower dogbone has two through windows separated by a cast rib.
		var windows:=[]
		for pair in [[53,126,18,14],[141,220,13,9]]:
			var a:float=pair[0]
			var b:float=pair[1]
			var f:float=pair[2]
			var g:float=pair[3]
			windows.append(_poly([[a,-f+6],[a+6,-f],[b-6,-g],[b,-g+6],[b,g-6],[b-6,g],[a+6,f],[a,f-6]]))
		cast.append(_plate([[19,33],[43,28],[235,19],[248,18],[248,17],[229,11],[227,0],[230,-14],[242,-18],[236,-19],[43,-28],[19,-33],[35,-15],[38,0],[35,15]],
			windows,9,c,ZY))
		for side:float in [-1,1]:
			cast.append(_plate([[18,side*34],[44,side*29],[247,side*20],[247,side*14],[44,side*23],[27,side*27]],[],30,c,ZY))
		cast.append(_plate([[-23,-30],[-53,-24],[-64,-13],[-64,12],[-54,24],[-23,30],[-36,12],[-38,0],[-36,-13]],[],15,c,ZY))
		_bolt(bolts,q-X*30,-X,76,5.8)
	cast.append(_annulus(q,axis,20,15,29))
	rubber.append(_annulus(q,axis,15,9,34))
	steel.append(_annulus(q,axis,9,6.1,42))
	_bolt(bolts,c-X*24.5,-X,80,6)
	_pack(out,label+"Link",cast,AL,d)
	_pack(out,label+"Rubber",rubber,RUB,d-X*51,.02)
	_pack(out,label+"Sleeves",steel,ZINC,d-X*97)
	_pack(out,label+"Bolts",bolts,ZINC,d-X*188)


static func _right(out:Dictionary) -> void:
	var mount:=[]
	var rubber:=[]
	var hardware:=[]
	var bolts:=[]
	var panel:=[]
	var holes:=[K.circle(45)]
	for pos in [Vector2(-51,-40),Vector2(-51,40),Vector2(50,-31),Vector2(50,31)]:
		holes.append(K.circle(5.7,pos))
		_bolt(bolts,ISO+YZ*Vector3(pos.x,pos.y,30),X,25,4.8)
	holes.append(K.circle(6,Vector2(-69,5)))
	panel.append(_plate([[-80,0],[-65,-26],[-62,-46],[-54,-52],[-20,-56],[55,-45],[62,-39],[62,39],[55,45],[-24,57],[-58,52],[-65,32],[-80,11]],
		holes,5,ISO+X*27.5,YZ))
	_isolator(ISO,47,65,mount,rubber,hardware)
	rubber.append(_annulus(ISO+X*34,X,28,13,4))
	# Through-bolt ends inside the blind bore in the timing-end pedestal.
	_bolt(bolts,ISO-X*34.5,-X,144,6)
	var move:=Vector3(-174,0,0)
	_pack(out,"EngineMountFlange",panel,BLK,move)
	_pack(out,"EngineMountCan",mount,AL,move-X*12)
	_pack(out,"EngineMountSnubber",rubber,RUB,move-X*80,.01)
	_pack(out,"EngineMountSleeve",hardware,ZINC,move-X*145)
	_pack(out,"EngineMountBolts",bolts,ZINC,move-X*198)


static func _supports(out:Dictionary) -> void:
	var cast:=[]
	var lower:=[]
	var tower:=[]
	var bolts:=[]
	# On the timing-cover side the bracket clears the two accessory tracks.
	var c:=Vector3(-294,156,0)
	cast.append(_annulus(c-X*17.8,X,22,6.4,79.4))
	cast.append(_plate([[-72,-42],[-55,-59],[57,-58],[92,-90],[100,-86],[100,-5],[39,20],[-31,23],[-65,-21]],
		[K.circle(19),K.circle(15,Vector2(48,-27)),K.circle(11,Vector2(-40,-24))],11,c+X*14,YZ))
	for pos in [Vector2(-30,7),Vector2(-49,-45),Vector2(52,-46)]:
		var p:Vector3=c+YZ*Vector3(pos.x,pos.y,15)
		cast.append(_annulus(p-X*5.05,X,13,5.5,23.9))
		_bolt(bolts,p-X*17,-X,22,5)
	for edge:float in [-1,1]:
		var a:=c+Z*edge*14
		cast.append(_plate([[-51,-10],[13,-54],[13,58],[-51,12]],[],6,a,Basis.IDENTITY))
	var cap:=TOP+Vector3(45,-21,0)
	cast.append(_pad(cap,32,61,14,XZ,[Vector2(0,-18),Vector2(0,18)],5.5))
	for side:float in [-1,1]:
		cast.append(_plate([[-16,-7],[15,-7],[15,-44],[9,-45],[-16,-12]],[],5,
			cap+Z*side*25,Basis.IDENTITY))
	cast.append(_pad(cap+Y*15,25,60,9,XZ,[Vector2(0,-18),Vector2(0,18)],5.5))
	cast.append(_annulus(TOP+X*36,X,15,6.25,23))
	for side:float in [-1,1]:
		_bolt(bolts,cap+Z*18*side+Y*19.5,Y,32,5)
	# Index hole at B and rearmost bolt A follow PL Fig. 96.
	var a:=INDEX+Vector3(-7,0,0)
	tower.append(_plate([[-81,-12],[-81,-21],[-70,-31],[12,-31],[20,-17],[20,59],[12,79],[-1,79],[-3,50],[-7,27],[-15,9],[-34,-7]],
		[K.circle(3.6,Vector2(7,0)),K.circle(6.1,Vector2(0,-22)),K.circle(4,Vector2(-72,-17)),K.circle(4,Vector2(9,69)),K.circle(3,Vector2(7,20))],
		4,a,XZ))
	tower.append(F.plate(4,23,1,74,a+Vector3(18,-13,21)))
	var low:=LOW+X*43
	lower.append(_annulus(low,X,17,6.3,37))
	lower.append(_plate([[-18,-10],[49,-16],[85,10],[85,91],[69,99],[37,75],[6,22],[-18,13]],
		[K.circle(6.3),K.circle(17,Vector2(57,39))],9,low,YZ))
	# Cast sleeves abut the drafted outer wall. Neither bolt tip
	# projects through the pan skin into the pickup passage.
	for pos in [Vector2(72,13),Vector2(72,83)]:
		var p:=low+YZ*Vector3(pos.x,pos.y,0)
		var boss:=_annulus(p+X*24.30,X,12,5.4,59.60)
		# The pan wall retreats 1 mm in 116 mm of depth.
		var seat:Transform3D=boss[1]
		seat.basis=Basis(X,Y-X/116.0,Z)*seat.basis
		boss[1]=seat
		lower.append(boss)
		_bolt(bolts,p-X*5.5,-X,57,5)
	_pack(out,"EngineMountPedestal",cast,AL,-X*58)
	_pack(out,"EngineMountUpperTower",tower,BLK,Vector3(-173,162,0))
	_pack(out,"EngineMountLowerBracket",lower,BLK,Vector3(-72,-42,0))
	_pack(out,"EngineMountSupportBolts",bolts,ZINC,-X*127)


static func _left(out:Dictionary) -> void:
	var plate:=[]
	var bracket:=[]
	var steel:=[]
	var rubber:=[]
	var bolts:=[]
	var c:=Vector3(616,167,9)
	var pads:=[Vector2(508,-37),Vector2(566,81),Vector2(559,43)]
	var bores:=[]
	for pos in pads:
		var p:=Vector3(pos.x,114,pos.y)
		bores.append(K.circle(6.3,pos))
		plate.append(_annulus(p+Y*6,Y,11.2,6.3,12))
		_bolt(bolts,p+Y*12,Y,39,5.9)
	plate.append(_plate([[494,-44],[503,-52],[576,-29],[582,-16],[582,77],[573,93],[559,94],[539,77],[542,40],[533,2],[498,-22]],
		bores,8,Y*118,XZ))
	# The left rail cage captures a horizontal through-bolt and an
	# elastomeric isolator above the three transaxle landing pads.
	plate.append(_plate([[565,119],[579,119],[625,139],[613,145],[586,138]],[],34,Z*9,Basis.IDENTITY))
	plate.append(_annulus(c,X,31,27,53))
	# Inboard triangular cheek behind the shift levers, owner 1000639464.
	var cheek := K.circle(33,Vector2.ZERO,48)
	cheek.append_array(PackedVector2Array([Vector2(-38,-44),Vector2(-38,44)]))
	cheek=Geometry2D.convex_hull(cheek)
	cheek.resize(cheek.size()-1)
	plate.append(F.piece(BlockHead._drilled(cheek,[K.circle(30.5,Vector2.ZERO,48)],5),c-X*18,YZ))
	steel.append(_annulus(c-X*26.6,X,15,10.9,2))
	rubber.append(_annulus(c,X,27,11,51))
	steel.append(_annulus(c,X,11,6.4,62))
	for side:float in [-1,1]:
		bracket.append(_plate([[-23,-47],[43,-47],[43,47],[-23,47],[-31,31],[-31,23],[-17,19],[-17,-19],[-31,-23],[-31,-31]],
			[K.circle(6.4),K.circle(4.5,Vector2(26,30)),K.circle(4.5,Vector2(26,-30))],5,c+X*33.5*side,YZ))
		for z:float in [-42,42]:
			bracket.append(F.plate(9,84,2,7,c+Vector3(side*27,2,z)))
	bracket.append(_pad(c+Y*46,71,97,5,XZ,[Vector2(0,-28),Vector2(0,28)],5.4))
	const Fastener = preload("res://scripts/parts/flange_bolt.gd")
	var frame_screw:=Fastener.make(8,1.25,35,7.5,8)
	for z:float in [-28,28]:
		bolts.append(Fastener.place(frame_screw,c+Vector3(0,48.5,z),Y))
	_bolt(bolts,c-X*36,-X,91,6)
	_pack(out,"TransMountArm",plate,BLK,Y*78)
	_pack(out,"TransMountFrame",bracket,BLK,Vector3(142,139,0))
	_pack(out,"TransMountIsolator",rubber,RUB,Vector3(102,78,0),.025)
	_pack(out,"TransMountCollar",steel,ZINC,Vector3(198,78,0))
	_pack(out,"TransMountBolts",bolts,ZINC,Vector3(-45,186,0))


static func build() -> Dictionary:
	var out:={}
	_right(out)
	_links(out,true)
	_links(out,false)
	_supports(out)
	_left(out)
	return out
