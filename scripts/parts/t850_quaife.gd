## 2004 PL 21-91 to 21-96, Figs. 96–100. Quaife ATB.
## Counts follow the exploded plate. Pitch, helix, preload stack heights,
## spline and race profiles are fitted to the model, in millimetres.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
# The manual gives member counts, not tooth counts. Fit twelve pinions on
# a 33 mm circle. Each pair must touch along the central overlap without
# clipping the neighboring pair. 42 combined teeth repeat at six stations.
const G = preload("res://scripts/parts/t850_gears.gd")
const PINION_TEETH := 10
const SPEED_TEETH := 34  # model count, unverified on the original drive ring
const SPEED_X := 272.8
# PL 21-95/96. This is one selectable thickness (4659257).
# A real unit requires the bearing turning-torque check.
const SHIM_MM := .98
const SUN_TEETH := 32
# CARDONE 66-3421 inboard fitment. The broach and the external gear
# are distinct. The passenger CV's 32-way socket fits the extension.
const SIDE_SPLINES := 27
const INTERNAL_RATIO := float(SUN_TEETH)/PINION_TEETH
const PR := 33.0/(1+INTERNAL_RATIO)
const SPREAD := asin(PR/33.0)
const LEAD := .49
const MID_PHASE := PI/(2*PINION_TEETH)
const SUN_PHASE := (PI/PINION_TEETH+LEAD*21/PR-MID_PHASE)/INTERNAL_RATIO
const C := Vector3(326,-42,205)
const X := Vector3.RIGHT
const STEEL := Color("#929a9f")
const DARK := Color("#4b535d")
const LIGHT := Color("#c5c6c0")
const FACE := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const AX := Basis(Vector3.BACK,-PI/2)

## Shared broach for the two side gears and the two stubs entering them.
## The radial clearance and trapezoidal flank form are illustrative.
static func side_profile(male:bool) -> PackedVector2Array:
	var profile := PackedVector2Array()
	for j in SIDE_SPLINES*4:
		var radius := 14.1 if j%4 in [1,2] else 12.9
		profile.append(Vector2.from_angle(j*TAU/(4*SIDE_SPLINES))*(radius-(.2 if male else 0.0)))
	return profile

static func _turn(profile:Array,center:=C,n:=48) -> Array:
	return F.turn(profile,center,AX,n)


## Twist the flanks over four axial intervals, closing each annular
## face against its own bore. The flank samples approximate a hob cut.
static func _wheel(n:int,r:float,width:float,bore:float,slope:float,phase:float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev := PackedVector3Array()
	var module := 2*r/n
	for section in 7:
		var x := clampf((section-3)*.25,-.5,.5)*width
		var row := PackedVector3Array()
		for tooth in n:
			for f in [Vector2(-.49,-1.1),Vector2(-.35,-1.1),Vector2(-.24,.05),Vector2(-.135,.88),
					Vector2(.135,.88),Vector2(.24,.05),Vector2(.35,-1.1)]:
				var a:float = TAU*(tooth+f.x)/n+phase
				var radius:float = bore
				if section>0 and section<6:
					a += x*slope/r
					radius = r+module*f.y
				else:
					a += x*slope/r
				row.append(Vector3(x,radius*cos(a),radius*sin(a)))
		if section: BlockHead._strip(st,prev,row)
		prev=row
	# Straight bore, independent of the helical tooth clocking.
	var tube := K.tube(PackedVector3Array([X*(width*.5),-X*(width*.5)]),bore,64,false)
	return K.merge([F.piece(K._finish(st)),F.piece(tube)])


static func _bolt_circle(r:float, bore:float) -> Array:
	var holes := []
	for j in 12: holes.append(K.circle(bore,Vector2.from_angle(j*TAU/12)*r,16))
	return holes


static func _plate(center:Vector3,r:float,inner:float,thick:float,holes:Array) -> Array:
	var cuts := [K.circle(inner,Vector2.ZERO,80)]
	cuts.append_array(holes)
	return F.piece(BlockHead._drilled(K.circle(r,Vector2.ZERO,96),cuts,thick),center,FACE)


static func _carrier(out:Dictionary) -> void:
	var bolts := []
	var screws := []
	var ring_screw:=Fastener.make(10,1,29,8.5,8.65) # EDV item 2, 6502034
	var r := Vector2(2,131).length()*60.0/77
	var ring := _wheel(60,r,18,84,-.32,atan2(-131,-2)+PI/60)
	out["FinalRing"]=[K.merge([F.piece(ring,C),_plate(C-X*5,84,57,8,_bolt_circle(66,5.35))]),STEEL,.81,-X*.238]
	for i in 12:
		var p := C+FACE*(Vector3(cos(i*PI/6),sin(i*PI/6),0)*66)
		bolts.append(Fastener.place(ring_screw,p+X*8.03,X))
		p = C+FACE*(Vector3(cos(i*PI/6),sin(i*PI/6),0)*49)
		if i==0:
			out["BodyDowel"]=[K.merge([_turn([[0,-21],[2.95,-21],[2.95,18],[0,18]],p)]),LIGHT,.7,-X*.04]
		else:
			# PL 21-92 Fig. 95. Round socket heads on the same side
			# as the twelve shouldered ring screws. The twelfth hole is a dowel.
			screws.append(_turn([[0,-30],[2.8,-30],[2.8,36.03],[5,36.03],[5,38],
				[0,38]],p,24))
			screws.append(F.piece(BlockHead._drilled(K.circle(5,Vector2.ZERO,24),
				[K.circle(2.9,Vector2.ZERO,6)],4),p+X*40,FACE))
	out["RingBolts"]=[K.merge(bolts),DARK,.7,X*.288]
	out["CarrierScrews"]=[K.merge(screws),DARK,.72,X*.18]
	for side in [-1,1]:
		var s := float(side)
		var flange: bool = side==1
		var shell := [_plate(C+X*(-5+17*s),55,43.3,34,_bolt_circle(49,3.1)),
			_plate(C+X*(-5+37.5*s),55,17,7,_bolt_circle(49,3.1))]
		var base := C-X*5
		shell.append(_turn([[17,41*s],[42,41*s],[40,44*s],[28,48*s],[25,50*s],
			[23,50*s],[23,73*s],[21,74*s],[17,74*s],[17,41*s]],base))
		if flange:
			shell.append(_plate(C+X*3.5,81,55,9,_bolt_circle(66,5.35)))
		out["CarrierFlange" if flange else "CarrierSmall"]=[K.merge(shell),STEEL,.71,X*s*.128]
		var seat := Vector3(261 if side<0 else 384,C.y,C.z)
		var rollers := []
		var cage := [_turn([[30.9,-7.9*s],[31.85,-7.9*s],[31.85,-7.48*s],[30.9,-7.48*s],[30.9,-7.9*s]],seat),
			_turn([[28.1,7.48*s],[29,7.48*s],[29,7.9*s],[28.1,7.9*s],[28.1,7.48*s]],seat)]
		for j in 20:
			var radial := Vector3.UP.rotated(X,j*TAU/20)
			var p := seat+radial*30
			var tilt := Basis(Quaternion(Vector3.UP,(X*s-radial*.19).normalized()))
			rollers.append(F.turn([[0,-7],[3.65,-7],[3.95,-6.6],[3.12,6.6],[2.9,7],[0,7]],p,tilt,16))
			var between:=radial.rotated(X,PI/20)
			var axis:=(X*s-between*.19).normalized()
			var tangent:=axis.cross(between).normalized()
			cage.append(F.plate(.68,.9,.15,15.8,seat+between*30,Basis(tangent,axis.cross(tangent),axis)))
		# The cones are pressed onto the two journals (PL Fig. 99).
		# Only the outer cups stay with the stationary bearing seats.
		var cone:=_turn([[23.07,-9*s],[27.16,-9*s],[25.08,9*s],[23.07,9*s],[23.07,-9*s]],seat)
		var cup:=_turn([[36.26,-9*s],[37,-9*s],[37,9*s],[31.86,9*s],[36.26,-9*s]],seat)
		out["TaperCone"+str(side)]=[K.merge([cone]),STEEL,.77,X*s*.35]
		out["TaperRace"+str(side)]=[K.merge([cup]),DARK,.75,X*s*.35]
		rollers.append_array(cage)
		out["TaperRollers"+str(side)]=[K.merge(rollers),LIGHT,.84,X*s*.35]
	# PL Figs. 39, 65, EDV items 15 (front) and 4 (cover).
	# Viewed from the cover, shim on extension side, slinger opposite.
	var axis_c:=Vector3(0,C.y,C.z)
	out["TaperShim"]=[K.merge([_turn([[31.6,252-SHIM_MM],[37,252-SHIM_MM],
		[37,252],[31.6,252],[31.6,252-SHIM_MM]],axis_c)]),LIGHT,.78,-X*.4]
	out["TaperSlinger"]=[K.merge([_turn([[25,393.06],[36.97,393.06],[36.97,395.98],
		[32,395.98],[31.1,394.06],[25,394.06],[25,393.06]],axis_c)]),STEEL,.72,X*.4]
	# Speedometer drive lies between the X270 race and X276 carrier shoulder.
	var drive := Vector3(SPEED_X,C.y,C.z)
	out["SpeedDrive"]=[K.merge([F.piece(_wheel(SPEED_TEETH,41,5.3,36,.54,0),drive),
		_turn([[23.2,-2.5],[36,-2.5],[36,2.5],[35.3,2.5],[28.25,.2],
			[25.22,-1.8],[23.2,-1.98],[23.2,-2.5]],drive)]),
		Color("#ded4ad"),.07,-X*.238]


static func build() -> Dictionary:
	var out := {}
	_carrier(out)
	var mid := C-X*5
	for side in [-1,1]:
		var s := float(side)
		var hub := mid+X*21*s
		var spline := side_profile(false)
		var sun := [G._rim(hub,SUN_TEETH,33-PR,19,25,LEAD*s,SUN_PHASE,.72,.017,12),
			F.piece(K.frame_plate(K.circle(19,Vector2.ZERO,spline.size()),spline,25),hub,FACE)]
		out["Sun"+str(side)]=[K.merge(sun),LIGHT,.8,X*s*.05]
		var planet:ArrayMesh = G._rim(Vector3.ZERO,PINION_TEETH,PR,2.4,41,-LEAD*s,0,.72,.017,30)[0]
		for j in 6:
			var a := TAU*j/6+s*SPREAD
			var dir := Vector3.UP.rotated(X,a)
			var p := mid+X*13*s+dir*33
			out[("LeftPlanet" if side>0 else "RightPlanet")+str(j)]=[
				K.merge([F.piece(planet,p,Basis(X,(1+INTERNAL_RATIO)*a+MID_PHASE-LEAD*13/PR))]),STEEL,.72,
				X*s*.048+dir*.057]
		var cup := _turn([[10,5.5*s],[17,5.5*s],[17,1.2*s],[19,1.2*s],[19,8.5*s],[10,8.5*s],[10,5.5*s]],mid)
		out["SpringCup"+str(side)]=[K.merge([cup]),STEEL,.75,X*s*.031]
	out["CenterBlock"]=[K.merge([_turn([[0,-7],[9,-7],[9.6,-6],[9.6,6],[9,7],[0,7]],mid)]),DARK,.75,Vector3.ZERO]
	for i in 6:
		var p := mid+X*((i-2.5)*1.8)
		var s := 1 if i%2==0 else -1
		out["Belleville"+str(i)]=[K.merge([_turn([[10,-.8*s],[16.8,.1*s],[16.8,.8*s],[10,-.1*s],[10,-.8*s]],p)]),
			Color("#566372"),.76,X*((i-2.5)*.007)]
	return out
