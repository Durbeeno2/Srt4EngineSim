## 2004 SRT-4 four-point mounting. PL 9-142..145 figs 90,91,92,96;
## Mopar 5085122AB, 5274904AD, MPx upper bolt photos 40/734 and
## Modern Performance in-car T850 mount 100/8503 (location only).
## Brackets and isolator profiles are photo fits in engine-frame mm.
## The 119 mm projected alignment datum is a service measurement.
extends RefCounted

const Bolt = preload("res://scripts/parts/flange_bolt.gd")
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
const SIDE_SEATS := [Vector3(-246,-91,-54),Vector3(-246,-91,16)]
const STUD_END := LOW+Vector3(-65,0,247)
const ISO := Vector3(-386,156,0)
const RAIL_HOLES := [Vector2(-51,-40),Vector2(-51,40),Vector2(50,-31),Vector2(50,31)]
const SOCKET_SEAT := ISO-X*34.5
const SOCKET_FLOOR := 4.5
const SUPPORT_X := -303.0
const SUPPORT_HEAD := 9.0
const REAR_BOLT := TOP+Vector3(45,-1.5,18)
const INDEX := Vector3(-333,259,REAR_BOLT.z+119)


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
static func _isolator(c:Vector3,r:float,w:float,parts:Array,rubber:Array,hardware:Array,keyed:=false) -> void:
	parts.append(_annulus(c,X,r,r-5,w))
	rubber.append(_annulus(c,X,r-5-.12,r-8,w-2))
	if keyed:
		# PL 21-80 Fig. 76 shows a rounded-square ferrule around the
		# cylindrical pivot bore. Keep its mating rubber cutout indexed.
		var orient:=Basis(X,PI/4)*ZY
		var core:=K.rounded_rect(22.8,22.8,4.5)
		var seat:=K.rounded_rect(23.1,23.1,4.65)
		hardware.append(F.piece(BlockHead._drilled(core,[K.circle(6.25)],w+4),c,orient))
		rubber.append(F.piece(BlockHead._drilled(K.circle(16.2),[seat],w-7),c,orient))
	else:
		rubber.append(F.piece(BlockHead._drilled(K.circle(16.2),
			[K.circle(12.14,Vector2.ZERO,8)],w-7),c,YZ))
		# The ferrule has flats on the outside and a round through-bore.
		hardware.append(F.piece(BlockHead._drilled(K.circle(12,Vector2.ZERO,8),
			[K.circle(6.25,Vector2.ZERO,32)],w+4),c,YZ))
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
		var outline:=[[29,25],[36,22],[98,14],[98,-14],[35,-23],[29,-25],[36,-11],[38,0],[36,11]]
		cast.append(_plate(outline,[],6,c,ZY))
		for side:float in [-1,1]:
			cast.append(_plate([[27,side*28],[39,side*23],[98,side*15],[98,side*9],[39,side*17],[32,side*20]],[],39,c,ZY))
		cast.append(_pad(c-Z*44.5,20,34,9,ZY,[Vector2(0,9),Vector2(0,-9)],2.6))
		for y:float in [-9,9]:
			_bolt(bolts,c+Y*y-Z*44.5-X*4.5,-X,10,2.3)
		var vertical:=[]
		_bolt(vertical,q+Y*21,Y,64,5.8)
		_pack(out,label+"TowerBolt",vertical,ZINC,d+Y*182)
		_pack(out,label+"TowerBushing",[_annulus(q,Y,14.9,9.12,34)],RUB,d+Y*44,.02)
		_pack(out,label+"TowerSleeve",[_annulus(q,Y,9,6.1,42)],ZINC,d+Y*96)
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
		# 6505658AA, PL 9-144 Fig. 94. The pencil strut slips over the
		# exposed M8 end. 120 mm overall, shoulder split fitted to the eye.
		var seat:=q-X*30
		bolts.append(Bolt.place(Bolt.make(12,1.75,85,11,12),seat,-X))
		bolts.append(Bolt.place(Bolt.thread(4,1.25,0,24,16),STUD_END,-X))
		bolts.append(F.turn([[0,0],[4,0],[3.7,.45],[0,.45]],STUD_END,Basis(Quaternion(Y,X)),16))
		steel.append(_annulus(q-X*25.5,X,11,6.25,9))
	cast.append(_annulus(q,axis,20,15,29))
	if upper:
		_bolt(bolts,c-X*24.5,-X,80,6)
	else:
		rubber.append(_annulus(q,axis,15,9,34))
		steel.append(_annulus(q,axis,9,6.1,42))
		bolts.append(Bolt.place(Bolt.make(12,1.75,90,11,12),c-X*24.5,-X))
	_pack(out,label+"Link",cast,AL,d)
	_pack(out,label+"Rubber",rubber,RUB,d-X*51,.02)
	_pack(out,label+"Sleeves",steel,ZINC,d-X*97)
	_pack(out,label+"Bolts",bolts,ZINC,d-X*188)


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


static func _right(out:Dictionary) -> void:
	var mount:=[]
	var rubber:=[]
	var hardware:=[]
	var rail:=[]
	var panel:=[]
	var holes:=[K.circle(47.25,Vector2.ZERO,64)]
	var rail_screw:=Bolt.make(8,1.25,35,7.5,8)
	for pos in RAIL_HOLES:
		# PL 9-142 Fig. 91. The four frame holes allow alignment.
		holes.append(K.circle(5.7,pos))
		rail.append(Bolt.place(rail_screw,ISO+YZ*Vector3(pos.x,pos.y,30),X))
	holes.append(K.circle(6,Vector2(-69,5)))
	panel.append(_plate([[-80,0],[-65,-26],[-62,-46],[-54,-52],[-20,-56],[55,-45],[62,-39],[62,39],[55,45],[-24,57],[-58,52],[-65,32],[-80,11]],
		holes,5,ISO+X*27.5,YZ))
	_isolator(ISO,47,65,mount,rubber,hardware)
	rubber.append(_annulus(ISO+X*33.25,X,28,13,2.42))
	var move:=Vector3(-224,0,0)
	_pack(out,"EngineMountFlange",panel,BLK,move)
	_pack(out,"EngineMountCan",mount,AL,move-X*12)
	_pack(out,"EngineMountSnubber",rubber,RUB,move-X*80,.01)
	_pack(out,"EngineMountSleeve",hardware,ZINC,move-X*145)
	_pack(out,"EngineMountRailBolts",rail,ZINC,move+X*47)
	_pack(out,"EngineMountBolts",[_right_socket()],ZINC,move-X*198)


static func _supports(out:Dictionary) -> void:
	var cast:=[]
	var lower:=[]
	var tower:=[]
	var bolts:=[]
	# PL 9-157 Fig. 128. The three 6503703 screws reach the casting
	# through hollow feet. The lowest foot bears on the tensioner ear.
	var c:=Vector3(-294,156,0)
	cast.append(_annulus(c-X*17.8,X,22,6.4,79.4))
	var pads:=[K.circle(19),K.circle(5.5,Vector2(46,-35))]
	var screw:=Bolt.make(10,1.5,100,SUPPORT_HEAD,10.5)
	for station in BlockHead.PEDESTAL_STATIONS:
		var seat:=Vector3(SUPPORT_X,station.y,-station.x)
		var foot_end:float=-224.55 if station==BlockHead.TENSIONER_INDEX else -218.55
		pads.append(K.circle(5.5,Vector2(seat.y-c.y,seat.z),32))
		cast.append(_annulus(seat+X*8.75,X,13.4,5.5,17.5))
		cast.append(_annulus(Vector3((-274.5+foot_end)*.5,seat.y,seat.z),
			X,9.65,5.5,foot_end+274.5))
		bolts.append(Bolt.place(screw,seat,-X))
	var profile:=_poly([[-28,-46],[-22,-65],[29,-78],[63,-92],[92,-91],
		[92,-21],[83,4],[82,70],[76,80],[63,81],[50,72],[46,51],[-21,16]])
	profile=BlockHead._fillet(profile,[0,1,2,3,4,5,6,7,8,9,10,11,12],5)
	cast.append(F.piece(BlockHead._drilled(profile,pads,11),c+X*14,YZ))
	for edge:float in [-1,1]:
		var a:=c+Z*edge*14
		cast.append(_plate([[-51,-10],[13,-20],[13,58],[-51,12]],[],6,a,Basis.IDENTITY))
	var cap:=TOP+Vector3(45,-21,0)
	# Keep the two vertical thread paths and horizontal strut eye open.
	cast.append(_pad(cap-Y*3,32,61,20,XZ,[Vector2(0,-18),Vector2(0,18)],5.5))
	for side:float in [-1,1]:
		cast.append(_plate([[-16,-13],[15,-13],[15,-21],[9,-21],[-16,-16]],[],5,
			cap+Z*side*24,Basis.IDENTITY))
		cast.append(_pad(cap+Y*13.25+Z*side*18,25,21,12.5,XZ,[Vector2.ZERO],5.5))
	# Flat sides give the two vertical flanges room to lift past this eye.
	cast.append(_annulus(TOP+X*29.2,X,11.7,6.25,9.4))
	cast.append(F.piece(BlockHead._drilled(BlockHead._at(K.rounded_rect(26,15,4),
		Vector2(-2,0)),[K.circle(6.25,Vector2.ZERO,32)],24.6),TOP+X*46.2,YZ))
	# Upper pair at the alignment datum, PL 9-144 Fig. 96 / 9-156 Fig. 126.
	var pad_bolts:=[]
	for side:float in [-1,1]:
		_bolt(pad_bolts,cap+Z*18*side+Y*19.5,Y,32,5)
	_pack(out,"EngineMountUpperPadBolts",pad_bolts,ZINC,-X*58+Y*64)
	# Index hole at B and rearmost bolt A follow PL Fig. 96.
	var a:=INDEX+Vector3(-7,0,0)
	tower.append(_plate([[-81,-12],[-81,-21],[-70,-31],[12,-31],[20,-17],[20,59],[12,79],[-1,79],[-3,50],[-7,27],[-15,9],[-34,-7]],
		[K.circle(3.6,Vector2(7,0)),K.circle(6.1,Vector2(0,-22)),K.circle(4,Vector2(-72,-17)),K.circle(4,Vector2(9,69)),K.circle(3,Vector2(7,20))],
		4,a,XZ))
	tower.append(F.plate(4,18,1,74,a+Vector3(18,-11,21)))
	var low:=LOW+X*43
	lower.append(_annulus(low,X,17,6.3,37))
	lower.append(_plate([[-18,-10],[49,-16],[88,-4],[88,96],[69,100],[37,75],[6,22],[-18,13]],
		[K.circle(6.3),K.circle(17,Vector2(57,39)),K.circle(11.25,Vector2(72,13)),K.circle(11.25,Vector2(72,83))],9,low,YZ))
	# PL 9-143 Fig.92 (7). Two recessed side seats and the paired front
	# lugs on the compressor support. Axial depths are reconstructed.
	var side_bolts:=[]
	for p in SIDE_SEATS:
		lower.append(_annulus(p-X*12.75,X,13,11.25,25.5))
		var boss:=_annulus(p+X*17.05,X,13,5.4,34.10)
		# The pan wall retreats 1 mm in 116 mm of depth.
		var seat:Transform3D=boss[1]
		seat.basis=Basis(X,Y-X/116.0,Z)*seat.basis
		boss[1]=seat
		lower.append(boss)
		side_bolts.append(Bolt.place(Bolt.make(10,1.5,35,9,10.5,true),p,-X))
	_pack(out,"EngineMountLowerSideBolts",side_bolts,ZINC,-X*127)
	_pack(out,"EngineMountPedestal",cast,AL,-X*102)
	_pack(out,"EngineMountUpperTower",tower,BLK,Vector3(-173,91,0))
	_pack(out,"EngineMountLowerBracket",lower,BLK,Vector3(-72,-42,0))
	_pack(out,"EngineMountSupportBolts",bolts,ZINC,-X*215)


# PL 21-80 Fig. 76. The three screws enter along the shaft axes.
# Positions fitted to the raised bridge in 1000639458. The assembly
# and the machined housing share these lands and hole axes.
const TRANS_SEATS := [Vector3(554,91,-21),Vector3(554,96,47),Vector3(554,82,112)]
const FOOT_MM := 12.1
const CASE_HEAD := 9.0
const EYE := Vector3(575,166,45)
const CROSS_HEAD := EYE+X*33.2
const FRAME_SEATS := [Vector3(643,213,-25),Vector3(643,213,115)]


## Full-engine display offsets. Clear the pivot pin before lifting the
## chassis cage. Keep the arm on the gear case until the clutch line
## has risen above it, then bring the cage clear of the PDC tray.
static func trans_offset(id:String,travel:Vector3,t:float) -> Vector3:
	var base:=X*.952*t
	var pivot:=base+X*.049*smoothstep(.4,.55,t)
	var arm:=pivot+Y*.17*smoothstep(.38,1,t)
	var frame:=base+Y*.328*maxf(0,(t-.20)/.80)+(Z*.142-X*.028)*smoothstep(.43,.89,t)
	match id:
		"TransMountBolts": return arm+X*.061*smoothstep(0,.062,t)
		"TransMountThroughBolt": return frame+X*.159*smoothstep(0,.12,t)
		"TransMountFrameBolts": return frame-X*.065*smoothstep(0,.09,t)
		"TransMountFrame": return frame
		"TransMountIsolator","TransMountCollar": return arm+travel*smoothstep(.6,1,t)
	return arm


## Mounted on the end cover in Case face. The screws clear before
## the bracket lifts off. Trans mount isolates the frame, pivot and
## sleeve, so keep the arm still and extract the pivot before lifting.
static func inspection_offset(view:String,id:String,t:float) -> Vector3:
	if view=="TBare":
		var arm:=X*.081*smoothstep(.065,.115,t)+Y*.205*smoothstep(.115,.20,t)
		return arm+X*.065*smoothstep(0,.065,t) if id=="TransMountBolts" else arm
	var frame:=Y*.158*smoothstep(.23,.58,t)
	match id:
		"TransMountBolts": return X*.09*smoothstep(0,.22,t)
		"TransMountThroughBolt": return frame+X*.185*smoothstep(0,.22,t)
		"TransMountFrameBolts": return frame-X*.068*smoothstep(0,.22,t)
		"TransMountFrame": return frame
		"TransMountIsolator": return X*.082*smoothstep(.75,1,t)
		"TransMountCollar": return X*(.085*smoothstep(.5,.75,t)+.082*smoothstep(.75,1,t))
	return Vector3.ZERO


## PL 9-141 Fig. 90, 21-80 Fig. 76, EDV+DDR 5037978AB and
## 4668526AE. The two frame sides straddle the isolator. The top
## opening and flared ears follow the installed 100/8503 photo.
static func _left(out:Dictionary) -> void:
	var arm:=[]
	var bracket:=[]
	var steel:=[]
	var rubber:=[]
	var screws:=[]
	var frame_screws:=[]
	var pin:=[]
	var openings:=[]
	var screw:=Bolt.make(10,1.5,30,CASE_HEAD,10.5,true)
	for p in TRANS_SEATS:
		openings.append(K.circle(5.42,Vector2(p.z,p.y),28))
		arm.append(_annulus(p+X*6.06,X,12.4,5.48,12.02))
		screws.append(Bolt.place(screw,p+X*FOOT_MM,X))
	# Three cast feet support the annulus above a shallow arched web.
	var contour:=_poly([[-33,91],[-30,82],[-20,79],[14,84],[47,84],[74,78],
		[110,70],[120,73],[124,84],[119,92],[79,153],[76,166]])
	contour.append_array(K.circle(32,Vector2(EYE.z,EYE.y),24,-.02,-PI+.02))
	contour.append_array(_poly([[11,161],[-4,135],[-31,99]]))
	contour=BlockHead._fillet(contour,[1,2,3,4,5,6,7,8,9],3)
	arm.append(F.piece(BlockHead._drilled(contour,openings,8.4),X*558.25,ZY))
	for rib in [[[-21,103],[-14,104],[14,156],[11,166]],[[103,92],[111,94],[78,161],[74,153]],
			[[45,108],[50,108],[50,134],[45,134]]]:
		arm.append(_plate(rib,[],9,X*565.5,ZY))
	_isolator(EYE,35,52,arm,rubber,steel,true)
	for side in [-1,1]:
		var cheek:Vector3=EYE+X*30.6*side
		bracket.append(_plate([[-27,-33],[27,-33],[42,-18],[42,46],[-42,46],[-42,-18]],
			[K.circle(6.45),K.circle(4.5,Vector2(-28,23)),K.circle(4.5,Vector2(28,23))],
			5,cheek,ZY))
	# Open top under the battery tray. The two frame screws enter
	# horizontally through the outboard returns into the vehicle rail.
	var window:=BlockHead._at(K.rounded_rect(54,66,9),Vector2(EYE.x,EYE.z))
	var cap:=_poly([[536,2],[605,2],[629,-13],[646,-13],[646,103],
		[629,103],[605,88],[536,88]])
	cap=BlockHead._fillet(cap,[1,2,3,4,5,6],4)
	bracket.append(F.piece(BlockHead._drilled(cap,[window],4),Y*212,XZ))
	var rail_screw:=Bolt.make(8,1.25,35,7.5,8)
	for p in FRAME_SEATS:
		var side:=signf(p.z-EYE.z)
		var ear:=BlockHead._at(K.rounded_rect(24,35,3.5),Vector2(0,-6.5))
		bracket.append(F.piece(BlockHead._drilled(ear,[K.circle(4.5)],4),p+X*2.04,ZY))
		var z:=EYE.z+side*41
		bracket.append(_plate([[570,213],[645,213],[646,194],[620,197],[605,183],[598,184]],
			[],4,Vector3.BACK*z,Basis.IDENTITY))
		bracket.append(F.plate(4,21,1.6,22,Vector3(645,201,z+side*10)))
		frame_screws.append(Bolt.place(rail_screw,p,-X))
	_bolt(pin,CROSS_HEAD,X,81,6)
	_pack(out,"TransMountArm",arm,AL,X*49)
	_pack(out,"TransMountFrame",bracket,BLK,Y*135)
	_pack(out,"TransMountIsolator",rubber,RUB,X*88,.025)
	_pack(out,"TransMountCollar",steel,ZINC,X*166)
	_pack(out,"TransMountBolts",screws,ZINC,X*110)
	_pack(out,"TransMountFrameBolts",frame_screws,ZINC,-X*65)
	_pack(out,"TransMountThroughBolt",pin,ZINC,X*159)


static func build() -> Dictionary:
	var out:={}
	_right(out)
	_links(out,true)
	_links(out,false)
	_supports(out)
	_left(out)
	return out
