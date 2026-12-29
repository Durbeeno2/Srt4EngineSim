## 2004 EDV T850 clutch. PL 6-14..17 figs.19..27, 6-24..26 figs.46,47,50
## and 21-79 figs.71..74 for the parts inside the bell.
## Modern Performance Sachs 379/10597,5077,5078, Mopar 607/5085,5086,
## hydraulic assembly 2690/9914. Assembly axes in unmirrored engine mm.
## Envelopes, internal damping and hose bends are estimates. The existing
## rotating flywheel carries the ring gear and serves as the driving face.
extends RefCounted

const G = preload("res://scripts/parts/t850_gears.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const X := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const AX := Basis(Vector3.FORWARD,X,Vector3.DOWN)
const FACE := Basis(UP,Z,X)
const BRIGHT := Color("#bec0be")
const PLATE := Color("#8c9095")
const STEEL := Color("#5a5c60")
const RUBBER := Color("#26272b")
const SLAVE := Vector3(404,-57,-114.5)
# Release fork from owner photo 1000639463 with its camera solved: pivot
# and slave end in one line through the input shaft, 63 and 124 from it.
const LEVER := Vector3(0,-.46175,-.88701)
const ARM := Vector2(63,124)
const PIVOT := Vector3(312,29.09,55.88)
const BALL := PIVOT-X*5
# Front of the release bearing against the spring fingers, its travel and
# the front rim of the fork behind it. The rest position is an estimate.
const FINGERS := 279.5
# Disc and cover are drawn for a wheel at 226. The measured crank flange
# puts it a little nearer to the engine.
const SEAT := RotatingParts.FLYWHEEL_X-226.0
const REST := Fit.RAW+(FINGERS+SEAT-Fit.FACE)/Fit.SCALE
const RIM_GAP := 296.5-REST
const TRAVEL := 4.94
const THROW := TRAVEL/ARM.x
const LIFT := 1.2
const FULCRUM := 265.0
# PL 6-17..20 Figs. 26, 27 and 36. The figure is solved on the bracket of the left mount
# that it shows in place. Its line and its cylinder are drawn off by one and the same
# step: the clip of the line then falls on its hole in the rail and the cylinder on its
# opening in the dash panel, both within 3 mm. Places are given from the through bolt of the
# mount at the rail: forward, outboard, up. The line follows the inner side of the rail
# there. From the clip on the bracket to the coupler it follows two installed photos of
# an SRT-4. Depth along the line of sight, about 15 mm and behind the rail more.
const RAIL := Vector3(565.6,162.98,97.2) # outboard, up, rearward in the car
const MASTER := Vector3(-366,-2,150)
const MASTER_TILT := .11
# PL 6-17/18: reservoir from Mopar 5037340AA, placed by its cap in three bay photos.
const RESERVOIR := Vector3(666,302,415)
const CLIPS := [Vector3(61,-12,-55),Vector3(-166,-33.5,-80)] # on the bracket, on the rail
const LINE := [Vector3(-314,-5,100),Vector3(-312.5,-5,95),Vector3(-307,-5.5,92.8),Vector3(-298,-7,94),Vector3(-264,-15,100),Vector3(-246,-21,103),Vector3(-227,-27,103),Vector3(-214,-33,100),Vector3(-206,-38,91),Vector3(-203,-42,77),Vector3(-206,-46,61),Vector3(-212,-49,50),
	Vector3(-236,-56,21),Vector3(-263,-69,-8),Vector3(-294,-85,-30),Vector3(-313,-95,-32),Vector3(-330,-103,-37),
	Vector3(-348,-113,-60),Vector3(-352,-114,-96),Vector3(-350,-113,-140),Vector3(-341,-108,-170),Vector3(-324,-100,-187),Vector3(-305,-91,-197),
	Vector3(-281,-79,-203),Vector3(-267,-72,-195),Vector3(-259,-67,-174),Vector3(-251,-63,-138),Vector3(-240,-58,-109),Vector3(-221,-48,-87),
	Vector3(-199,-38,-78),Vector3(-183,-35,-78.5),Vector3(-166,-33.5,-80),Vector3(-150,-31,-83),Vector3(-129,-28,-98),Vector3(-111,-26,-120),Vector3(-93,-24,-131.5),
	Vector3(-76,-24,-119),Vector3(-60,-24,-106.5),Vector3(-30,-23,-90.5),Vector3(0,-20,-80.5),Vector3(22,-16,-74.5),Vector3(40,-13,-65.5),Vector3(52,-12,-58),
	Vector3(61,-12,-55),Vector3(74,-12,-54.5),Vector3(92,-12,-55.5),Vector3(108,-11,-57),Vector3(121,-9,-58)]
const COUPLER := [Vector3(172,-8,-69),Vector3(134,-8,-60)] # end toward the slave, mouth
const SLAVE_LINE := [Vector3(180,-8,-70.9),Vector3(190,-9,-73),Vector3(205,-15,-76),Vector3(218,-27,-81),Vector3(228,-41,-94),Vector3(233,-54,-116),
	Vector3(234,-65,-144),Vector3(232.5,-74,-168)]
const FEED := [Vector3(-154,-38,166),Vector3(-159,-37,157),Vector3(-168,-34,155),Vector3(-200,-25,170),Vector3(-240,-14,188),Vector3(-262,-8,198.5),
	Vector3(-273,-5.5,198),Vector3(-277.5,-4,190)]
const MASTER_PULL := Vector3(265,56,0)
const CarFit = preload("res://scripts/parts/car_fit.gd")
const OUTLET := Vector3(0,-4,-2)

## Bore of the master cylinder: rearward along z, the flange on the dash panel at 0.
static var SEAT_MASTER := Transform3D(CarFit.LEVEL*Basis(X,-MASTER_TILT),car(MASTER))
## Axis of the coupler toward its mouth, in the axes of the gearbox.
static var MOUTH: Vector3 = Fit.turn().transposed()*(car(COUPLER[1])-car(COUPLER[0])).normalized()


## Place in the car, from the through bolt of the left mount, in engine axes.
static func car(p:Vector3) -> Vector3:
	return CarFit.LEVEL*(RAIL+Vector3(p.y,p.z,-p.x))


## The master cylinder hangs on the dash panel, so these stay in engine axes.
## Not carried by the gearbox. Disc and cover sit on the flywheel.
static func on_engine(id:String) -> bool:
	return on_dash(id) or id.begins_with("ClutchDisc") or id.begins_with("ClutchCover")


static func on_dash(id:String) -> bool:
	return id.begins_with("ClutchMaster") or id=="ClutchHydraulicHose"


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
		F.piece(G.clutch_spline(true),X*255,Fit.turn()*FACE),_annulus(26,19,248,8)]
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
	var fingers := [F.piece(BlockHead._drilled(K.circle(91,Vector2.ZERO,96),retainers,2),X*(FULCRUM+1),FACE)]
	var leaves:=BlockHead._drilled(K.rounded_rect(8,39,2),[
		K.circle(2.35,Vector2(0,15),16),K.circle(2.35,Vector2(0,-15),16)],.72)
	for j in 18:
		var a := j*TAU/18
		var b := Basis(X,a)*FACE
		var finger := PackedVector2Array([Vector2(23,-2.7),Vector2(57,-8.1),Vector2(60,-7.9),
			Vector2(66,-9.6),Vector2(66,9.6),Vector2(60,7.9),Vector2(57,8.1),Vector2(23,2.7)])
		var tilt := b*Basis(Vector3.UP,.2765)
		fingers.append(F.piece(K.extrude(finger,2.2),X*284.42,tilt))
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

## Axes of the fork at rest: along it toward the slave, across, and
## toward the transaxle.
static func fork_frame() -> Transform3D:
	const RIM := 9.0
	var a:=atan((REST+RIM_GAP-(BALL.x-RIM))/ARM.x)
	var u:=LEVER*cos(a)+X*sin(a)
	var n:=X*cos(a)-LEVER*sin(a)
	return Transform3D(Basis(u,n.cross(u),n),BALL-n*RIM+u*ARM.x)


## Slave rod at clutch position C: its ball follows the cup in the fork and
## its other end stays on the cylinder axis. Turn about the inner end, and
## the way of that end, in gearbox millimetres.
static func rod(c:float) -> Array:
	var cup:=fork_frame()*Vector3(ARM.y,0,12.6)
	var seat:=SLAVE-X*6
	var length:=cup.distance_to(seat)
	var now:=BALL+Basis(X.cross(LEVER),THROW*c)*(cup-BALL)
	var side:=Vector2(now.y-seat.y,now.z-seat.z)
	var end:=Vector3(now.x+sqrt(length*length-side.length_squared()),seat.y,seat.z)
	return [Basis(Quaternion((cup-seat).normalized(),(now-end).normalized())),end-seat]


static func pose_mm(pose:Transform3D) -> Transform3D:
	return Transform3D(pose.basis,pose.origin*K.MM)


static func _mirror(half:Array) -> PackedVector2Array:
	var poly:=PackedVector2Array()
	for v in half: poly.append(v)
	for i in range(half.size()-1,-1,-1):
		if absf(half[i].y)>.01: poly.append(Vector2(half[i].x,-half[i].y))
	return poly


## T850 fork 4725612AA. Outline, ribs and both windows from the solved view
## 1000639463: a deep ring around the bearing, a pocket for the ball at one
## end and a ribbed arm with a pressed cup for the slave rod at the other.
static func _fork(out:Dictionary) -> void:
	const Case = preload("res://scripts/parts/t850_case.gd")
	var pose:=fork_frame()
	var place:=func(mesh:Mesh,w:float) -> Array: return F.piece(mesh,pose*Vector3(0,0,w),pose.basis)
	var ring:=_mirror([Vector2(-19,33),Vector2(-4,39),Vector2(8,40.6),Vector2(24,39.6),Vector2(37,33),Vector2(48,18),Vector2(53.5,0)])
	var root:=_mirror([Vector2(-79,0),Vector2(-78,6.5),Vector2(-74,15),Vector2(-66,22.5),Vector2(-55,28),Vector2(-44,30.6),Vector2(-30,31),Vector2(-12,33)])
	var opening:=Case._fillet(Array(_mirror([Vector2(-27,0),Vector2(-25,13),Vector2(-14,24.5),Vector2(2,31.6),Vector2(18,33),Vector2(30,28.5),Vector2(39,13),Vector2(42.5,0)])),3)
	var pocket:=Case._fillet(Array(_mirror([Vector2(-73,0),Vector2(-71,8),Vector2(-64,16.5),Vector2(-54,22.5),Vector2(-43,24.6),Vector2(-33,24.6),Vector2(-32,14)])),3)
	var fork:=[place.call(BlockHead._drilled(Case._dense(Case._fillet(Array(Geometry2D.merge_polygons(ring,root)[0]),2)),[Case._dense(opening),Case._dense(pocket)],11.5),5.75)]
	fork.append(place.call(BlockHead._drilled(Case._dense(Case._offset(pocket,.4)),[K.circle(9.4,Vector2(-ARM.x,0),28),PackedVector2Array([Vector2(-46.4,-4),Vector2(-43.2,-4),Vector2(-43.2,4),Vector2(-46.4,4)])],3),9.9))
	var windows:=[K.circle(10.4,Vector2(ARM.y,0),32)]
	for side in [-1,1]:
		var w:=PackedVector2Array([Vector2(56,4.4),Vector2(90,4.4),Vector2(90,14),Vector2(86,20.4),Vector2(58,20.4),Vector2(56,17)])
		for i in w.size(): w[i].y*=side
		windows.append(Case._dense(Case._fillet(Array(w),2.5)))
	var web:=_mirror([Vector2(43,26.4),Vector2(108,26.4),Vector2(122,25),Vector2(131.5,19.5),Vector2(135.2,8)])
	fork.append(place.call(BlockHead._drilled(Case._dense(web),windows,3.4),11.7))
	# Edge ribs run round the end, the middle one stops at the cup.
	var trough:=_mirror([Vector2(50,21.5),Vector2(107,21.5),Vector2(120,20.4),Vector2(128.4,16.4),Vector2(132,7)])
	fork.append(place.call(BlockHead._drilled(Case._dense(web),[Case._dense(trough)],9.4),8.3))
	fork.append(place.call(K.extrude(PackedVector2Array([Vector2(50,-2.4),Vector2(112.5,-2.4),Vector2(112.5,2.4),Vector2(50,2.4)]),9.4),8.3))
	# Lands that carry the bearing on both sides, PL Fig. 74.
	for side in [-1,1]:
		fork.append(F.piece(K.box(Vector3(17,9.6,11.2)),pose*Vector3(0,28.2*side,5.7),pose.basis))
	# Pressed cups for the ball and for the slave rod.
	var up:=Basis(pose.basis.x,pose.basis.z,-pose.basis.y)
	for cup in [[-ARM.x,9.0,9.8,6.6,11.4],[ARM.y,12.6,11.2,7.6,13.4]]:
		var shape:=[]
		for i in 11: shape.append([cup[2]*sin(PI*i/20.0),cup[1]-cup[2]*cos(PI*i/20.0)])
		shape.append([cup[2],cup[4]])
		shape.append([cup[3],cup[4]])
		for i in 11: shape.append([cup[3]*cos(PI*i/20.0),cup[1]-cup[3]*sin(PI*i/20.0)])
		shape.reverse()
		fork.append(F.turn(shape,pose*Vector3(cup[0],0,0),up,28))
	_add(out,"ReleaseFork",fork,Color("#2f3033"),X*172,.42)
	# Rubber ring 5019841AA round the ball and the pressed clip 5019842AA that holds it to the
	# lever, both from the case drawing of the parts book. The clip's tabs are approximate.
	_add(out,"ReleasePivotBoot",[place.call(BlockHead._drilled(K.circle(16.7,Vector2(-ARM.x,0),48),[K.circle(7.1,Vector2(-ARM.x,0),32)],1.55),12.32)],RUBBER,X*180,.02)
	var rim:=PackedVector2Array()
	for k in 8: rim.append(Vector2(-ARM.x,0)+Vector2.from_angle((k+.5)*TAU/8)*19.6)
	var gap:=K.circle(13.4,Vector2(-ARM.x,0),40)
	var clip:=[place.call(BlockHead._drilled(Case._dense(Case._fillet(Array(rim),3)),[gap],.8),13.52)]
	# Three tabs close on the neck of the ball, a tongue hooks into the lever.
	for a:float in [PI,PI*.5,-PI*.5]:
		var tab:=Transform3D(Basis(Vector3.BACK,a),Vector3(-ARM.x,0,13.52))
		clip.append([K.box(Vector3(7.4,8.6,.8),Vector3(10.4,0,0)),pose_mm(pose)*Transform3D(tab.basis,tab.origin*K.MM)])
	for side in [-1,1]:
		clip.append([K.box(Vector3(.8,2.2,8.4),Vector3(-ARM.x+18.2,2.2*side,9.7)),pose_mm(pose)])
	_add(out,"ReleaseClip",clip,STEEL,X*188)


## Release bearing 4641947AA, PL Fig. 74: thrust ring, steel race and a
## ribbed octagonal carrier with two snap tabs, sliding on the guide tube.
static func _release(out:Dictionary) -> void:
	_fork(out)
	# Half-inch ball on a ridged plug that is pressed into the case, drawing of the parts book.
	var ball:=[]
	for k in 12: ball.append([6.35*sin(PI*k/15.0),-5-6.35*cos(PI*k/15.0)])
	var plug:=[[4.5,.3],[4.5,6.0],[7.6,6.4]]
	for k in 4: plug.append_array([[8.2,6.9+k*2.1],[8.2,8.0+k*2.1],[7.7,8.3+k*2.1],[7.7,8.7+k*2.1]])
	var stud := [F.turn(ball+plug+[[7.4,15.3],[0,15.3]],PIVOT,AX,36)]
	var bearing := [_spin([[17.4,1.2],[18.2,.3],[23.6,0],[24.6,.2],[27,1.4],[27.6,2.6],[27.6,4.9],[17.4,4.9],[17.4,1.2]],REST)]
	var seal := [_spin([[18,4.9],[27.8,4.9],[28.3,5.3],[28.3,6.1],[27.8,6.5],[18,6.5],[18,4.9]],REST)]
	var race := [_spin([[18.6,6.5],[29.6,6.5],[30.8,7.4],[30.8,11.4],[30.2,11.9],[30.8,12.4],[30.8,15.4],[29.6,16.7],[18.6,16.7],[18.6,6.5]],REST)]
	bearing.append_array(race)
	var octagon:=PackedVector2Array([Vector2(-21.6,-12),Vector2(-12.5,-20.6),Vector2(12.5,-20.6),Vector2(21.6,-12),
		Vector2(21.6,12),Vector2(12.5,20.6),Vector2(-12.5,20.6),Vector2(-21.6,12)])
	var cells:=[K.circle(16.15,Vector2.ZERO,48)]
	for a in [.5,1.07,PI-1.07,PI-.5,PI+.5,PI+1.07,TAU-1.07,TAU-.5]:
		var c:=Vector2.from_angle(a)
		var t:=c.orthogonal()
		cells.append(PackedVector2Array([c*18.6-t*3.4,c*20.4-t*2.6,c*20.4+t*2.6,c*18.6+t*3.4]))
	var pose:=fork_frame()
	var across:=pose.basis.y
	var turn:=Basis(LEVER,X.cross(LEVER),X)
	var guide := [_spin([[16.1,2.2],[17.2,1.6],[17.2,38],[16.1,38],[16.1,2.2]],REST),
		F.piece(BlockHead._drilled(octagon,cells,6.4),X*(REST+21.55),turn),
		F.piece(BlockHead._drilled(octagon,[K.circle(16.15,Vector2.ZERO,48)],1.6),X*(REST+17.55),turn)]
	var locks := []
	for side in [-1,1]:
		var at:Vector3=across*side
		locks.append(F.piece(K.box(Vector3(5,2.0,9.5)),X*(REST+22.4)+at*22.0,turn))
		locks.append(F.piece(K.box(Vector3(5,3.4,1.6)),X*(REST+26.4)+at*23.6,turn))
	_add(out,"ReleasePivot",stud,BRIGHT,X*208)
	_add(out,"ReleaseBearing",bearing,Color("#d6d4ce"),X*132,.74)
	_add(out,"ReleaseSeal",seal,Color("#b55b39"),X*141,.13)
	_add(out,"ReleaseGuide",guide,RUBBER,X*148,.1)
	_add(out,"ReleaseTabs",locks,RUBBER,X*148,.1)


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
	var cuff := PackedVector2Array([Vector2(4.42,-26),Vector2(7,-26)])
	for j in 4:
		cuff.append(Vector2(13+j,-24+j*5))
		cuff.append(Vector2(9+j,-21+j*5))
	cuff.append_array(PackedVector2Array([Vector2(14,-4.1),Vector2(10.3,-4.1),
		Vector2(10.3,-6),Vector2(13.9,-9),Vector2(10.25,-11),Vector2(11.8,-14),
		Vector2(8,-16),Vector2(10.9,-19),Vector2(7,-21),Vector2(10.3,-24),
		Vector2(6.5,-25),Vector2(4.42,-25),Vector2(4.42,-26)]))
	# The rod leans from the cylinder to the cup in the end of the fork.
	var pose:=fork_frame()
	var cup:=pose*Vector3(ARM.y,0,12.6)
	var seat:=SLAVE-X*6
	var lean:=(seat-cup).normalized()
	var along:=Basis(Quaternion(X,lean))*AX
	var length:=cup.distance_to(seat)
	var piston := [F.turn([[0,-2],[8,-2],[9,-1],[9,12],[9.87,13],[9,14],[9,18],[0,18]],SLAVE,AX),
		F.turn([[0,-7.2],[3.6,-6.24],[6.2,-3.6],[7.2,0],[6.4,3.2],[4.2,5.6],[4,7],[4,length+6],[0,length+6]],cup,along,20)]
	_add(out,"SlaveSpring",[F.piece(K.helix(7,35.66,8,1.25,8),SLAVE+X*18.67,AX)],STEEL,X*244)
	# Moulded reinforcing beads and taper at the slave outlet.
	for station in [16,22,46,56]:
		shell.append(F.turn([[13.6,-1.6],[15.3,-1.6],[16,-.9],[16,.9],[15.3,1.6],[13.6,1.6],[13.6,-1.6]],
			SLAVE+X*station,AX))
	for a in [.35,PI-.35,PI+.45,TAU-.45]:
		shell.append(F.plate(3,3,1,37,SLAVE+X*34+_radial(a)*14,Basis(X,a)*FACE))
	# Outlet in the end of the cylinder, 1000639459.
	shell.append(F.turn([[3,58],[7.5,58],[7.5,63],[6,65],[6,71],[3,71],[3,58]],SLAVE+OUTLET,AX))
	var lock := [F.turn([[15.18,.06],[21,.06],[22,.6],[22,2],[15.18,2],[15.18,.06]],SLAVE,AX),
		F.plate(4,5,1,1.6,SLAVE+X*1.1-UP*22.4,FACE),
		F.plate(3.6,5,.9,12,SLAVE+X*6.3-UP*24.2,FACE),
		F.plate(12,3,1,2,SLAVE+X*11.3-UP*23.5,FACE)]
	_add(out,"SlaveCylinder",shell,Color("#343538"),X*265,.16)
	_add(out,"SlaveLock",lock,Color("#d1c9af"),X*265,.12)
	_add(out,"SlaveBoot",[F.piece(K.lathe(cuff,32),seat+lean*6,along)],RUBBER,X*226,.03)
	_add(out,"SlavePushrod",piston,BRIGHT,X*234)

static func _clutch_reservoir(out:Dictionary) -> void:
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
	# A band holds the pot. Its strap stands up behind the cap to one screw in
	# the lip of the cowl, as in the bay photos.
	var mount := [F.turn([[20.15,-3],[22,-3],[22,5],[20.15,5],[20.15,-3]],tank)]
	var fixings := []
	var rise := K.sweep(PackedVector3Array([tank+Vector3(0,-3,22),tank+Vector3(0,8,23.4),tank+Vector3(0,24,25.4),
		tank+Vector3(0,44,27.5),tank+Vector3(0,66,29)]),10,1.2,6,16,true,null,Vector3.BACK)
	mount.append(F.piece(rise))
	var at := tank+Vector3(0,58,29.6)
	var lean := Basis(Quaternion(UP,Vector3(0,.07,-1).normalized()))
	fixings.append(F.turn([[0,-13],[2.55,-13],[3,-12.5],[3,0],[0,0]],at,lean,16))
	fixings.append(F.turn([[0,0],[7,0],[7,1.4],[0,1.4]],at,lean,24))
	fixings.append(F.turn([[0,1.4],[5.8,1.4],[5.8,5.4],[5.35,5.8],[0,5.8]],at,lean,6))
	# The replenishing hose only joins the top port on the master. It hangs from the pot
	# and passes over a hump into the port. The pot takes its place in the car afterwards
	# (car_fit.gd), the hose is drawn between the two places.
	var low := func(d:float) -> Vector3: return CarFit.POT*(tank-UP*d)
	var supply := PackedVector3Array([low.call(31),low.call(44)])
	for p:Vector3 in FEED: supply.append(car(p))
	for d:float in [34.0,23.0]: supply.append(SEAT_MASTER*Vector3(0,d,-76))
	_add(out,"MasterReservoir",reservoir,Color("#d6cfac"),MASTER_PULL,.01)
	_add(out,"MasterCap",cap,RUBBER,MASTER_PULL+UP*38,.06)
	_add(out,"MasterBracket",mount,Color("#343538"),MASTER_PULL,.41)
	_add(out,"MasterScrews",fixings,BRIGHT,MASTER_PULL-Z*25)
	_add(out,"MasterFeed",[F.piece(K.tube(K.spline(supply,6),6.5,16,false))],RUBBER,MASTER_PULL,.02)


## LHD Fig.27. Pressure circuit and low pressure reservoir hose are
## distinct. The screw and pedal eye terminate at the dash interface.
static func _hydraulics(out:Dictionary) -> void:
	var mount := Basis(X,Z,-UP)
	# The studs stand on a slant: the upper one is the outer one.
	var slant := Basis(Z,-1.08)
	var flange := BlockHead._drilled(K.rounded_rect(73,42,14),[K.circle(15),
		K.circle(4.25,Vector2(27,0)),K.circle(4.25,Vector2(-27,0))],5)
	var body := [F.turn([[10,-81],[12,-85],[13.2,-84.4],[14,-82.4],[14,-13],[18,-9],[18,-5],[15,-3],
		[15,2.5],[16,3],[16,12],[14,15],[10,15],[10,-81]],Vector3.ZERO,mount),
		F.piece(flange,Vector3.ZERO,slant),
		F.turn([[0,8],[8.6,8],[8.6,14.6],[6,17.4],[6,27],[0,27]],Vector3(0,0,-76)),
		F.turn([[0,-31],[6.6,-31],[6.6,-24],[8.4,-22],[8.4,-12],[0,-12]],Vector3(0,0,-52))]
	var hardware := []
	for s in [-1,1]:
		var stud:Vector3 = slant*(X*27*s)
		hardware.append(F.turn([[0,-8],[6,-8],[6,-3],[4,-3],[4,18],[0,18]],stud,mount,12))
		hardware.append(F.turn([[4,3],[7,3],[7,10],[4,10],[4,3]],stud,mount,6))
	var rod := [F.turn([[0,-73],[9,-73],[9,-45],[6,-40],[4,-38],[4,54],[6,56],[6,79],[0,79]],Vector3.ZERO,mount),
		F.turn([[6,-6],[12,-6],[12,6],[6,6],[6,-6]],Z*89,AX),
		F.plate(12,12,2,27,Z*58),
		F.turn([[0,4],[3,4],[3,9],[6,9],[6,13],[0,13]],Z*54,Basis.IDENTITY,6)]
	var boot := [F.turn([[4,13],[14,13],[14,16],[10,18],[13,20],[9,23],[12,25],
		[8,28],[10,30],[6,34],[4,34],[4,13]],Vector3.ZERO,mount)]
	var place := Transform3D(SEAT_MASTER.basis,SEAT_MASTER.origin*K.MM)
	for group:Array in [body,hardware,rod,boot]:
		for part:Array in group:
			if part.size()>1: part[1] = place*part[1]
			else: part.append(place)
	_add(out,"MasterBody",body,Color("#30343a"),MASTER_PULL,.14)
	_add(out,"MasterStuds",hardware,BRIGHT,MASTER_PULL)
	_add(out,"MasterPushrod",rod,PLATE,MASTER_PULL+Z*90)
	_add(out,"MasterBoot",boot,RUBBER,MASTER_PULL+Z*38,.02)
	_clutch_reservoir(out)
	_line_clips(out)
	# PL 6-19 Fig. 33 and an installed photo. The line of the slave cylinder leaves its end,
	# climbs in front of the end cover and runs rearward into the barrel. Its lower part
	# is hidden in every photo.
	var bottom := SLAVE+OUTLET+X*71
	var q := Fit.box(car(COUPLER[0]))
	var along := F.aim(MOUTH)
	var feed := PackedVector3Array([bottom,bottom+X*7])
	for i in range(SLAVE_LINE.size()-1,-1,-1): feed.append(Fit.box(car(SLAVE_LINE[i])))
	feed.append(q)
	# Barrel with two shallow grooves, 20.7 mm thick in the photo.
	var join := [F.turn([[3,0],[6.4,0],[8.9,.9],[9.9,2.8],[10.15,5],[10.15,8.4],[9.85,8.8],[9.85,9.4],[10.15,9.8],[10.15,15.4],[9.85,15.8],[9.85,16.4],[10.15,16.8],
		[10.15,36.6],[9.5,37.6],[5.6,37.6],[5.6,31],[3,31],[3,0]],q,along,40),
		F.turn([[3,0],[6,0],[6,3],[5,3],[5,6],[3,6],[3,0]],bottom,AX)]
	var collar := [F.turn([[5.7,37.7],[9.3,37.7],[9.9,38.5],[9.9,43.4],[9.2,44.4],[5.7,44.4],[5.7,37.7]],q,along,40)]
	# Two halves belong to different assemblies. The barrel stays with
	# the slave line. The mating stem withdraws with the master line.
	var stem := [F.turn([[3,31],[5.4,31],[5.4,44.5],[8.3,44.5],[8.8,45.1],[8.8,47.7],[8.2,48.3],[5,48.3],[5,52],[3,52],[3,31]],q,along,40)]
	var hose := PackedVector3Array([SEAT_MASTER*Vector3(0,-27,-52)])
	for p:Vector3 in LINE: hose.append(car(p))
	for d:float in [56.0,49.0]: hose.append(Fit.at(q+MOUTH*d))
	var run := K.spline(hose,5)
	var line := [F.piece(K.tube(run,4.6,14,false))]
	line.append(F.piece(_conduit(run,car(Vector3(51,-12,-58.5)),car(Vector3(-140,-29.5,-89)))))
	# Crimped joint beside the clip on the rail.
	line.append(F.piece(K.tube(_stretch(run,car(Vector3(-181,-35,-78.5)),car(Vector3(-152,-31,-82.5))),5.8,18)))
	_add(out,"HydraulicCoupling",join,Color("#272930"),X*265,.22)
	_add(out,"HydraulicClip",collar,Color("#d6cda6"),X*265,.02)
	_add(out,"HydraulicStem",stem,PLATE,MASTER_PULL)
	_add(out,"HydraulicLine",[F.piece(K.tube(K.spline(feed,6),4.4,14,false))],RUBBER,X*265,.03)
	_add(out,"HydraulicHose",line,RUBBER,MASTER_PULL,.03)


## Part of a path between the points nearest to A and B.
static func _stretch(path:PackedVector3Array,a:Vector3,b:Vector3) -> PackedVector3Array:
	var i := 0
	var j := 0
	for k in path.size():
		if path[k].distance_to(a)<path[i].distance_to(a): i = k
		if path[k].distance_to(b)<path[j].distance_to(b): j = k
	return path.slice(mini(i,j),maxi(i,j)+1)


## Slit corrugated conduit over the line, 13 mm thick with a rib every 2.6 mm.
static func _conduit(path:PackedVector3Array,a:Vector3,b:Vector3) -> ArrayMesh:
	var way := _stretch(path,a,b)
	var fine := PackedVector3Array()
	var radii := PackedFloat32Array()
	var left := 0.0
	var n := 0
	for i in way.size()-1:
		var step := way[i].distance_to(way[i+1])
		while left<step:
			fine.append(way[i].lerp(way[i+1],left/step))
			radii.append(5.7 if n%3==2 else 6.5)
			left += 2.6/3
			n += 1
		left -= step
	return K.tube(fine,radii,14)


## The two retainers of the line, PL 6-17 Fig. 26 items 3 and 4. The front one folds round
## the line and snaps into the small hole in the wall of the mount bracket. The rear one
## is pushed into the rail. Outlines simplified.
static func _line_clips(out:Dictionary) -> void:
	var c:Vector3 = CLIPS[0]
	var strap := PackedVector3Array()
	for p:Vector2 in [Vector2(-4.3,-11),Vector2(-4.3,-30),Vector2(-4.8,-43),Vector2(-5.9,-51)]: strap.append(car(Vector3(c.x,p.x,p.y)))
	for i in 13:
		var a := PI*i/12
		strap.append(car(Vector3(c.x,c.y+cos(a)*5.9,c.z-sin(a)*5.9)))
	for p:Vector2 in [Vector2(-17.4,-50),Vector2(-14,-44),Vector2(-8,-38),Vector2(-6.3,-32),Vector2(-6.1,-11)]: strap.append(car(Vector3(c.x,p.x,p.y)))
	var level := CarFit.LEVEL
	var front := [F.piece(K.sweep(strap,.8,11.0,8,12,true,null,level*Z)),
		F.turn([[0,-2.6],[4.4,-2.6],[5,-2],[5,-.6],[3.1,0],[3.1,8.6],[3.7,9.4],[2.4,11.6],[0,11.6]],car(Vector3(61,-7.1,-23)),level*Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD),24)]
	var r:Vector3 = CLIPS[1]
	var from := car(r)
	var hole := car(Vector3(-166,-20.6,-73.3))
	var out_way := from.direction_to(hole)
	var way := (car(LINE[29])-car(LINE[27])).normalized()
	var side := way.cross(out_way).normalized()
	var ring := Basis(side,way,side.cross(way))
	var pin := Basis(way,out_way,way.cross(out_way))
	var rear := [F.turn([[5.9,-5],[8,-5],[8.3,-4.6],[8.3,4.6],[8,5],[5.9,5],[5.9,-5]],from,ring,28),
		F.turn([[0,7.6],[4.6,7.6],[4.6,9.4],[6.8,11],[6.8,12.2],[2.9,12.6],[2.9,17],[3.6,18.4],[1.6,21.4],[0,21.4]],from,pin,20)]
	_add(out,"MasterClipFront",front,Color("#cfcbbd"),MASTER_PULL,.02)
	_add(out,"MasterClipRear",rear,Color("#26272b"),MASTER_PULL,.02)


static func build() -> Dictionary:
	var out := {}
	_disc(out)
	_cover(out)
	for id in out: out[id][0]=K.merge([[out[id][0],Transform3D(Basis(),X*SEAT*.001)]])
	_release(out)
	_slave(out)
	_hydraulics(out)
	return out
