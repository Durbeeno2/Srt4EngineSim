## 2004 EDV T850 clutch. PL 6-14..17 figs.19..27 and 6-24..26 figs.46,47,50.
## Modern Performance Sachs 379/10597,5077,5078, Mopar 607/5085,5086,
## hydraulic assembly 2690/9914. Assembly axes in unmirrored engine mm.
## Envelopes, internal damping and hose bends are estimates. The existing
## rotating flywheel carries the ring gear and serves as the driving face.
extends RefCounted

const G = preload("res://scripts/parts/t850_gears.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const AX := Basis(Vector3.FORWARD,X,Vector3.DOWN)
const FACE := Basis(UP,Z,X)
const BRIGHT := Color("#bec0be")
const PLATE := Color("#8c9095")
const STEEL := Color("#5a5c60")
const RUBBER := Color("#26272b")
const SLAVE := Vector3(326,-50,-126)
const PIVOT := Vector3(301,22,56)
const MASTER := Vector3(507,183,502)
# PL 6-17/18 Figs. 26, 27, 32. The LHD remote reservoir sits on the
# outboard side of the master, behind the battery. Fit from installed
# views 00-engine-bay/05,09 and 31-airbox/08. Body and stamped arm from
# Mopar 5037340AA. Locations and the arm section are photo estimates.
const RESERVOIR := MASTER+Vector3(159,119,-87)
# Front edge of the case joint. Fitted to 1000639459 with the free
# connector stood upright, not a measured vehicle coordinate.
const COUPLER := Vector3(495,-10,-156)
const MASTER_PULL := Vector3(265,56,0)


static func _add(out:Dictionary,key:String,p:Array,col:Color,offset:Vector3,metal:=.64) -> void:
	out["Clutch"+key] = [K.merge(p),col,metal,offset*K.MM]


static func _spin(profile:Array,x:=0.0,n:=72) -> Array:
	return F.turn(profile,X*x,AX,n)


static func _radial(a:float) -> Vector3:
	return UP*cos(a)+Z*sin(a)


static func _annulus(r:float,bore:float,x:float,d:float) -> Array:
	return _spin([[bore,0],[r,0],[r,d],[bore,d],[bore,0]],x)


# Sachs K70344-01 service disc for the 2.4 turbo. No published
# dimensions for the recesses or the internal damping windows.
const FACING_R:=241.3/2.0


## Two sprung organic facings riveted through a common web, PL 6-2 Fig. 3.
static func _disc(out:Dictionary) -> void:
	var windows := [K.circle(19,Vector2.ZERO,48)]
	var springs := []
	for j in 4:
		var a := j*TAU/4
		var radial := _radial(a)
		var tangent := X.cross(radial)
		var w := K.rounded_rect(16,34,2.4)
		for i in w.size():
			w[i]=(w[i]+Vector2(43,0)).rotated(a)
		windows.append(w)
		springs.append(F.piece(K.helix(5.75,31.5,6,2.3,8),X*252+radial*43-tangent*15.75,
			Basis(X,tangent,-radial)))
	var lining := []
	var pins := []
	for j in 24:
		var a := TAU*j/24
		var edge := K.circle(FACING_R,Vector2.ZERO,6,a+.007,a+TAU/24-.007)
		var inside := K.circle(77,Vector2.ZERO,6,a+.007,a+TAU/24-.007)
		inside.reverse()
		edge.append_array(inside)
		var r := 88 if j%2 else 104
		var v := Vector2.from_angle(a+PI/24)*r
		var pad := BlockHead._drilled(edge,[K.circle(3.3,v,16)],3.06)
		for x in [249.55,254.45]:
			lining.append(F.piece(pad,X*x,FACE))
		windows.append(K.circle(2.18,v,16))
		pins.append(F.turn([[1,0],[3,0],[3,1.56],[2,1.56],[2,3.44],
			[3,3.44],[3,5],[1,5],[1,0]],X*249.5+UP*v.x+Z*v.y,AX,16))
	var carrier := [F.piece(BlockHead._drilled(K.circle(115,Vector2.ZERO,96),windows,1.8),X*252,FACE),
		F.piece(G.clutch_spline(true),X*255,FACE),_annulus(26,19,248,8)]
	_add(out,"DiscCarrier",carrier,STEEL,X*32)
	_add(out,"DiscSprings",springs,Color("#866444"),X*32)
	_add(out,"DiscFacings",lining,Color("#53493f"),X*32,.13)
	_add(out,"DiscRivets",pins,Color("#b8955d"),X*32)


## Sachs 379 side view shows stacked drive straps in the skirt openings.
## The integral sweep of the coned fingers leaves a release-bearing seat.
static func _cover(out:Dictionary) -> void:
	var plate := [_spin([[69,256],[120.6,256],[120.6,260.8],[113,261],[99,262],[93,262],[91,264.94],[86,264.94],[84,262],[69,261],[69,256]])]
	var strap := []
	var pins := []
	# Re-use the rivet circles for the diaphragm and its pressed cover.
	var retainers:=[K.circle(64,Vector2.ZERO,72)]
	var crown:=[K.circle(76,Vector2.ZERO,96)]
	var skirt:=[K.circle(121.1,Vector2.ZERO,128)]
	for j in 9:
		var dir:=Vector2.from_angle(j*TAU/9)
		var eye:=K.circle(3.54,dir*80,20)
		retainers.append(eye)
		crown.append(eye)
		skirt.append(K.circle(3.38,dir*125,20))
	var shell := [F.piece(BlockHead._drilled(K.circle(129,Vector2.ZERO,128),skirt,2.94),X*249.5,FACE),
		_spin([[121.1,265.38],[123.8,265.38],[122,266],[112,270],[108,271],[104,270],[101,271],
			[89,272],[87,274],[85,274],[85,271],[88,269],[107,267],[111,267],[121.1,265.38]],0,96),
		F.piece(BlockHead._drilled(K.circle(85,Vector2.ZERO,96),crown,3),X*272.5,FACE),
		_spin([[76,274],[75,274],[73,272],[61,272],[60,269],[72,269],[76,271],[76,274]],0,96)]
	var fingers := [F.piece(BlockHead._drilled(K.circle(91,Vector2.ZERO,96),retainers,2),X*266,FACE)]
	var leaves:=BlockHead._drilled(K.rounded_rect(8,39,2),[
		K.circle(2.35,Vector2(0,15),16),K.circle(2.35,Vector2(0,-15),16)],.72)
	for j in 18:
		var a := j*TAU/18
		var b := Basis(X,a)*FACE
		var finger := PackedVector2Array([Vector2(23,-2.7),Vector2(57,-8.1),Vector2(60,-7.9),
			Vector2(66,-9.6),Vector2(66,9.6),Vector2(60,7.9),Vector2(57,8.1),Vector2(23,2.7)])
		var tilt := b*Basis(Vector3.UP,.20)
		fingers.append(F.piece(K.extrude(finger,2.2),X*279.48,tilt))
	for j in 9:
		var a := j*TAU/9
		var r := _radial(a)
		var b := Basis(X,a)*FACE
		pins.append(F.turn([[0,0],[3.3,0],[3.3,10.03],[5,10.03],[5,11],[4,12],[0,12]],X*264+r*80,AX,16))
		var bead := K.circle(92,Vector2.ZERO,9,a+.09,a+.58)
		var inner := K.circle(87,Vector2.ZERO,9,a+.09,a+.58)
		inner.reverse()
		bead.append_array(inner)
		shell.append(F.piece(K.extrude(bead,2.4),X*272,FACE))
		var web := K.circle(123.8,Vector2.ZERO,10,a+.175,a+.52)
		var back := K.circle(121.1,Vector2.ZERO,10,a+.175,a+.52)
		back.reverse()
		web.append_array(back)
		shell.append(F.piece(K.extrude(web,14.8),X*258,FACE))
		pins.append(F.turn([[0,0],[3.2,0],[3.2,3],[3.8,3],[3.8,4],[3.1,5],[0,5]],X*248+r*125,AX,14))
		if j%3==0:
			plate.append(F.plate(5.8,16,1,4,X*259+r*117.5,b))
			for h in 3:
				strap.append(F.piece(leaves,X*(261.4+.8*h)+r*122.4,b))
			for s in [-1,1]:
				pins.append(F.turn([[0,0],[2.1,0],[2.1,4.75],[3,4.75],[3,5.35],[0,5.35]],X*259.95+r*122.4+b.y*15*s,AX,14))
	_add(out,"CoverPlate",plate,STEEL,X*57)
	_add(out,"CoverStraps",strap,Color("#ac9a7e"),X*57)
	_add(out,"CoverSpring",fingers,Color("#62666d"),X*79)
	_add(out,"CoverStamping",shell,BRIGHT,X*103)
	_add(out,"CoverRivets",pins,PLATE,X*117)

## T850 fork, Fig. 25. Windowed double rib, spring tongues on the
## bearing lands and cupped slave end. Owner photo 1000639463 shows
## pressed channels and a stepped throw-out race with a red seal.
static func _release(out:Dictionary) -> void:
	var u := Vector3(0,-50,-126).normalized()
	var v := X.cross(u)
	var b := Basis(u,v,X)
	var body := PackedVector2Array([Vector2(-73,0),Vector2(-61,-17),Vector2(-36,-22),
		Vector2(-10,-31),Vector2(21,-31),Vector2(31,-23),Vector2(116,-22),Vector2(144,-11),
		Vector2(147,0),Vector2(144,11),Vector2(116,22),Vector2(31,23),Vector2(21,31),
		Vector2(-10,31),Vector2(-36,22),Vector2(-61,17)])
	var holes := [K.circle(7.3,Vector2(-60,0)),K.circle(7,Vector2(135.55,0))]
	var hole := K.rounded_rect(58,43,13)
	for i in hole.size():
		hole[i].x *= 1.12
		hole[i].y *= 1.0+.006*hole[i].x
	holes.append(hole)
	for s in [-1,1]:
		holes.append(BlockHead._at(K.rounded_rect(34,8,3.9),Vector2(66,9*s)))
	var fork := [F.piece(BlockHead._drilled(body,holes,5),X*294,b),
		F.plate(80,4,1.5,4,X*298+u*78,b)]
	for s in [-1,1]:
		# Turn the lips toward the clutch, following the flare around the carrier.
		var edge := PackedVector3Array()
		for a in [[-64,10],[-59,14],[-36,19],[-10,28],[20,28],[31,20],[112,19],[124,16],[137,10]]:
			edge.append(X*291+u*a[0]+v*a[1]*s)
		fork.append(F.piece(K.tube(edge,2.1,10)))
		fork.append(F.plate(83,3.8,1.7,3.6,X*291+u*78+v*s*15.7,b))
		fork.append(F.plate(94,4,1.7,5,X*299+u*76+v*s*17,b))
		fork.append(F.plate(24,7,2,4,X*289.5+v*s*26,b))
		fork.append(F.plate(31,4,1.8,6,X*299+v*s*27,b))
	fork.append(F.plate(89,4,1.8,4,X*291+u*79,b))
	# Concave thrust and pivot seats face the transaxle.
	for c in [SLAVE-X*32,PIVOT-X*7]:
		fork.append(F.turn([[0,-8],[5,-7],[10,-4],[11,2.5],[7.3,2.5],[6,0],[4,-2],[0,-3]],c,AX))
	var stud := [F.turn([[0,-10],[3,-9],[5,-7],[6,-4],[5,-2],[4,0],[5,0],[5,10],[4,11],[0,11]],PIVOT,AX)]
	var clip := [F.turn([[5.5,-4],[10,-4],[10,-3],[5.5,-3],[5.5,-4]],PIVOT,AX)]
	for j in 3:
		var a := TAU*j/3
		clip.append(F.piece(K.box(Vector3(1.3,5,6)),PIVOT-X*6+_radial(a)*10,Basis(X,a)*FACE))
	var bearing := [_spin([[17,276.7],[17.7,276],[23.6,276],[24.4,276.4],[26.6,278.3],
		[27,279.3],[27,281.7],[26,282.4],[18,282.4],[17,281.8],[17,276.7]])]
	var seal := [_spin([[18,282.4],[26.6,282.4],[27,282.8],[27,283.6],[26.7,284],[18,284],[18,282.4]])]
	var guide := [_spin([[14,271],[15.9,271],[16.6,272],[16.6,283.1],[17.6,284],[27.5,284],
		[29.5,285],[30,287],[28,287.5],[18,287.5],[18,303],[14,303],[14,271]])]
	var locks := []
	for s in [-1,1]:
		locks.append(F.piece(K.box(Vector3(10,1.6,12)),X*291+v*21*s,b))
		locks.append(F.plate(10,5,1,1.6,X*297.5+v*22.5*s,b))
	_add(out,"ReleaseFork",fork,Color("#38383b"),X*172,.49)
	_add(out,"ReleasePivot",stud,BRIGHT,X*208)
	_add(out,"ReleaseClip",clip,STEEL,X*188)
	_add(out,"ReleaseBearing",bearing,Color("#d6d4ce"),X*132,.74)
	_add(out,"ReleaseSeal",seal,Color("#b55b39"),X*141,.13)
	_add(out,"ReleaseGuide",guide,RUBBER,X*148,.1)
	_add(out,"ReleaseTabs",locks,STEEL,X*148)


## Fig.50, bayonet slave with locating tab and upward hydraulic feed.
static func _slave(out:Dictionary) -> void:
	# Three dogs sit behind the 325 mm lip. Leave the shoulder outside
	# the housing for the separate locking washer and retaining tongue.
	var shell := [F.turn([[10,-4],[15,-4],[15,2.2],[21,2.2],[22,3],[22,5],[17,6],
		[15,10],[14,58],[12,61],[0,61],[0,55],[10,55],[10,-4]],SLAVE,AX)]
	for j in 3:
		var a := TAU*j/3
		shell.append(F.plate(5.4,10,1.6,3.8,SLAVE+_radial(a)*16.8-X*3.5,Basis(X,a)*FACE))
	shell.append(F.plate(9,7,2,3,SLAVE+X*8-UP*16.8,FACE))
	# Hollow folds clear the piston when the rod is extended. The
	# cylinder end stays fixed and the small end follows the rod.
	var cuff := PackedVector2Array([Vector2(4.14,-26),Vector2(7,-26)])
	for j in 4:
		cuff.append(Vector2(13+j,-24+j*5))
		cuff.append(Vector2(9+j,-21+j*5))
	cuff.append_array(PackedVector2Array([Vector2(14,-4.1),Vector2(10.3,-4.1),
		Vector2(10.3,-6),Vector2(13.9,-9),Vector2(10.25,-11),Vector2(11.8,-14),
		Vector2(8,-16),Vector2(10.9,-19),Vector2(7,-21),Vector2(10.3,-24),
		Vector2(6.5,-25),Vector2(4.14,-25),Vector2(4.14,-26)]))
	var piston := [F.turn([[0,-34.64],[1,-34.28],[2,-33.8],[3.45,-32.3],[4,-31.1],
		[4,3],[9,4],[9,12],[9.87,13],[9,14],[9,18],[0,18]],SLAVE,AX)]
	_add(out,"SlaveSpring",[F.piece(K.helix(7,35.66,8,1.25,8),SLAVE+X*18.67,AX)],STEEL,X*244)
	# Moulded reinforcing beads and taper at the slave outlet.
	for station in [16,22,46,56]:
		shell.append(F.turn([[13.6,-1.6],[15.3,-1.6],[16,-.9],[16,.9],[15.3,1.6],[13.6,1.6],[13.6,-1.6]],
			SLAVE+X*station,AX))
	for a in [.35,PI-.35,PI+.45,TAU-.45]:
		shell.append(F.plate(3,3,1,37,SLAVE+X*34+_radial(a)*14,Basis(X,a)*FACE))
	var tap := SLAVE+X*51
	shell.append(F.turn([[3,12],[7,12],[7,18],[6,19],[6,24],[3,24],[3,12]],tap))
	var lock := [F.turn([[15.18,.06],[21,.06],[22,.6],[22,2],[15.18,2],[15.18,.06]],SLAVE,AX),
		F.plate(4,5,1,1.6,SLAVE+X*1.1-UP*22.4,FACE),
		F.plate(3.6,5,.9,12,SLAVE+X*6.3-UP*24.2,FACE),
		F.plate(12,3,1,2,SLAVE+X*11.3-UP*23.5,FACE)]
	_add(out,"SlaveCylinder",shell,Color("#343538"),X*265,.16)
	_add(out,"SlaveLock",lock,Color("#d1c9af"),X*265,.12)
	_add(out,"SlaveBoot",[F.piece(K.lathe(cuff,32),SLAVE,AX)],RUBBER,X*226,.03)
	_add(out,"SlavePushrod",piston,BRIGHT,X*234)

static func _clutch_reservoir(out:Dictionary,tip:Vector3) -> void:
	var tank := RESERVOIR
	var reservoir := [F.turn([[5.2,-28],[13,-28],[18,-26],[20,-23],[20,-7],
		[21,-6],[21,-4],[20,-3],[20,5],[21,6],[21,8],[18,10],
		[17,16],[15.5,16],[15.5,8],[18,5],[18,-23],[13,-26],[5.2,-26],[5.2,-28]],tank),
		F.turn([[3.8,-45],[5.3,-45],[5.8,-43],[5,-41],[5,-31],[6,-30],
		[6,-28],[5.2,-28],[5.2,-26],[3.8,-26],[3.8,-45]],tank)]
	# Ribbed black cap over the raised neck. The center is recessed.
	var cap := [F.turn([[18.15,11],[22.5,11],[23,12],[23,21],[22,22.5],[19,23],
		[17,22],[7,22],[6,22.7],[1.5,22.7],[1.5,19],[17.7,19],[17.7,15],[18.15,11]],tank,Basis(),48)]
	for j in 24:
		var b := Basis(UP,j*TAU/24)
		cap.append(F.plate(2.5,8,.85,1.55,tank+UP*16.5+b.z*23.35,b))
	# A flat strap cradles the pot. Its folded web rises toward the
	# two-screw attachment on the dash panel. No brake reservoir attached.
	var mount := [F.turn([[20.15,-3],[22,-3],[22,5],[20.15,5],[20.15,-3]],tank)]
	var fixings := []
	var seat := Vector3(tank.x,tank.y+23,MASTER.z-1.25)
	var holes := [K.circle(3.45,Vector2(-26,0)),K.circle(3.45,Vector2(26,0))]
	mount.append(F.piece(BlockHead._drilled(K.rounded_rect(70,19,5),holes,2.5),seat))
	var web := PackedVector2Array([Vector2(21,-3),Vector2(33,-3),
		Vector2(74,14),Vector2(84.5,14),Vector2(84.5,22),Vector2(72,22),
		Vector2(31,5),Vector2(21,5)])
	mount.append(F.piece(K.extrude(web,20),tank,Basis(Z,UP,-X)))
	for side in [-1,1]:
		var at:Vector3 = seat+X*(26*side)
		fixings.append(F.turn([[0,-1.25],[3,-1.25],[3,12.5],[2.55,13],[0,13]],at,Basis(X,PI*.5),16))
		fixings.append(F.turn([[0,-2.6],[7,-2.6],[7,-1.25],[0,-1.25]],at,Basis(X,PI*.5),24))
		fixings.append(F.turn([[0,-7.4],[5.35,-7.4],[5.8,-7],[5.8,-2.6],[0,-2.6]],at,Basis(X,PI*.5),6))
	# The replenishing hose only joins the top port on the master.
	# Keep both ends vertical and the hose clear of the pressure line.
	var supply := PackedVector3Array([tank-UP*31,tank-UP*48])
	K.append_bend(supply,tank-UP*72,tank+Vector3(-31,-75,2),tank+Vector3(-68,-75,7))
	K.append_bend(supply,tip+Vector3(45,51,-2),tip+Vector3(0,60,0),tip+UP*34)
	supply.append(tip+UP*23)
	_add(out,"MasterReservoir",reservoir,Color("#d6cfac"),MASTER_PULL,.01)
	_add(out,"MasterCap",cap,RUBBER,MASTER_PULL+UP*38,.06)
	_add(out,"MasterBracket",mount,Color("#343538"),MASTER_PULL,.41)
	_add(out,"MasterScrews",fixings,BRIGHT,MASTER_PULL-Z*25)
	_add(out,"MasterFeed",[F.piece(K.tube(supply,6.5,16,false))],RUBBER,MASTER_PULL,.02)


## LHD Fig.27. Pressure circuit and low pressure reservoir hose are
## distinct. The screw and pedal eye terminate at the dash interface.
static func _hydraulics(out:Dictionary) -> void:
	var mount := Basis(X,Z,-UP)
	var flange := BlockHead._drilled(K.rounded_rect(73,42,14),[K.circle(15),
		K.circle(4.25,Vector2(27,0)),K.circle(4.25,Vector2(-27,0))],5)
	var body := [F.turn([[10,-79],[12,-79],[14,-76],[14,-13],[18,-9],[18,-5],[15,-3],
		[15,2.5],[16,3],[16,12],[14,15],[10,15],[10,-79]],MASTER,mount),
		F.piece(flange,MASTER)]
	var hardware := []
	for s in [-1,1]:
		var stud:Vector3 = MASTER+X*27*s
		hardware.append(F.turn([[0,-8],[6,-8],[6,-3],[4,-3],[4,18],[0,18]],stud,mount,12))
		hardware.append(F.turn([[4,3],[7,3],[7,10],[4,10],[4,3]],stud,mount,6))
	var tip := MASTER-Z*71
	body.append(F.turn([[0,-29],[7,-29],[7,-17],[9,-14],[9,18],[6,22],[6,27],[0,27]],tip))
	var rod := [F.turn([[0,-73],[9,-73],[9,-45],[6,-40],[4,-38],[4,54],[6,56],[6,79],[0,79]],MASTER,mount),
		F.turn([[6,-6],[12,-6],[12,6],[6,6],[6,-6]],MASTER+Z*89,AX),
		F.plate(12,12,2,27,MASTER+Z*58),
		F.turn([[0,4],[3,4],[3,9],[6,9],[6,13],[0,13]],MASTER+Z*54,Basis.IDENTITY,6)]
	var boot := [F.turn([[4,13],[14,13],[14,16],[10,18],[13,20],[9,23],[12,25],
		[8,28],[10,30],[6,34],[4,34],[4,13]],MASTER,mount)]
	_add(out,"MasterBody",body,Color("#30343a"),MASTER_PULL,.14)
	_add(out,"MasterStuds",hardware,BRIGHT,MASTER_PULL)
	_add(out,"MasterPushrod",rod,PLATE,MASTER_PULL+Z*90)
	_add(out,"MasterBoot",boot,RUBBER,MASTER_PULL+Z*38,.02)
	_clutch_reservoir(out,tip)
	# PL 6-19 Fig. 33 and 6-26 Fig. 50. The slave feed comes out
	# vertically. It turns forward, runs along the bottom of the
	# transmission and rises into the barrel beside the split line.
	var bottom := SLAVE+X*51+UP*24
	var q := COUPLER
	var feed := K.spline(PackedVector3Array([bottom,bottom+UP*8,
		Vector3(379,-11,-132),Vector3(385,-11,-144),Vector3(398,-21,-155),
		Vector3(428,-34,-158),Vector3(461,-36,-158),Vector3(480,-34,-157),
		Vector3(492,-25,-156),q-UP*7,q]),6)
	var join := [F.turn([[3,0],[6,0],[6,3],[8,5],[9,8],[9.5,17],
		[9.5,33],[9,35],[10,36],[10,39],[8,40],[5.6,40],[5.6,31],[3,31],[3,0]],q),
		F.turn([[3,0],[6,0],[6,3],[5,3],[5,6],[3,6],[3,0]],bottom)]
	for h in [8,13,27,32]:
		join.append(F.turn([[8.8,-.55],[9.9,-.55],[10,.1],[9.7,.55],[8.8,.55],[8.8,-.55]],q+UP*h))
	var collar := [F.turn([[5.7,39.8],[8.8,39.8],[9.2,40.4],[9.2,42],[7.4,42.8],
		[5.7,42.8],[5.7,39.8]],q)]
	# Two halves belong to different assemblies. The socket stays with
	# the slave line. The mating stem withdraws with the master hose.
	var stem := [F.turn([[3,31],[5.4,31],[5.4,43],[7,44],[7,47],[5,49],[5,52],[3,52],[3,31]],q)]
	var hose := K.spline(PackedVector3Array([q+UP*51,q+UP*61,
		Vector3(511,65,-155),Vector3(558,78,-144),Vector3(609,87,-104),
		Vector3(627,96,-42),Vector3(629,103,85),Vector3(610,113,218),
		Vector3(593,120,339),Vector3(559,126,418),tip-UP*43,tip-UP*26]),7)
	_add(out,"HydraulicCoupling",join,Color("#272930"),X*265,.22)
	_add(out,"HydraulicClip",collar,Color("#a4a6a6"),X*265,.58)
	_add(out,"HydraulicStem",stem,PLATE,MASTER_PULL)
	_add(out,"HydraulicLine",[F.piece(K.tube(feed,3.65,16,false))],RUBBER,X*265,.03)
	_add(out,"HydraulicHose",[F.piece(K.tube(hose,4.8,16,false))],RUBBER,MASTER_PULL,.03)


static func build() -> Dictionary:
	var out := {}
	_disc(out)
	_cover(out)
	_release(out)
	_slave(out)
	_hydraulics(out)
	return out
