## Intake side (front of the car, -Z): compressor inlet pipe and its elbows, plenum and four runners
## into the head, and the way of the air through all of it. The charge cooler, its pipe and hoses and
## the throttle have files of their own. mm.
class_name InductionParts

const S = preload("res://scripts/engine_specs.gd")

const Fuel = preload("res://scripts/parts/fuel_system.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")
## Registered Cylinder_Head scan. The flat intake land peaks at -94.0
## to -94.1 mm. The oval centre excludes the raised injector notch.
const HEAD_FACE_Z := BlockHead.Head.INTAKE_FACE
const PORT_Y := 288.0
const PLENUM_Z := -245.0
## Manifold casting 5045002AA. The five screws are the head's own holes. The outline of the
## mating face is straightened from a bare casting on those holes (0.1 mm). Runners, plenum, pads,
## rail feet, vacuum port, support lug and throttle flange are solved together from four loose
## castings, one of them painted black, and engines with the cover off: 1-2 mm, 3 mm on the
## round lower front and beside the vent boss. The inside is an estimate.
const INTAKE := preload("res://assets/intake.res")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Throttle = preload("res://scripts/parts/throttle_unit.gd")
const TB_DIR := Throttle.DIR
const TB_FACE := Throttle.FACE
const TB_ROLL := Throttle.ROLL
const TB_LENGTH := Throttle.LIP
const TB_BEAD_R := Throttle.BEAD_R
## Clean-air side. A stiff black pipe, 67 mm across, rises from the air box elbow, crosses
## the end of the head cover and falls to a ribbed rubber elbow on the turbocharger. Its shape
## is solved from a loose intake photographed from two sides and four engine bay photos of
## stock cars (about 1.5 mm, 400 mm from the clamp to the collar). FSM 11 Fig. 5 shows the ribs.
const INLET_ROUTE := [Vector3(305.4,424.7,155.7),Vector3(308.9,436.3,128.9),Vector3(307.7,444.1,100.0),Vector3(306.4,443.7,69.3),Vector3(305.4,441,38.5),
	Vector3(305.2,438.9,7.6),Vector3(305.1,436.8,-23.3),Vector3(303.8,433.9,-54.2),Vector3(301.8,429,-85),Vector3(298.4,418.4,-113.8),
	Vector3(294.6,400.3,-138.9),Vector3(292.4,375.9,-157.7),Vector3(292,348.7,-171.2)]
const INLET_CLAMP := Vector3(293,329.8,-176.5)
static var INLET_FALL := Vector3(.07,-.956,-.29).normalized()
const INLET_R := 33.5
## Neck of the air box elbow in the same cuff.
const INLET_NECK_R := 32.5
## The rubber elbow: rolled collar round the pipe, eight ribs, then a cuff on the inlet.
const COLLAR_R := 43.4
const RIB_R := 47.0
const RIB_PITCH := 11.4
const INLET_CUFF := 10.5
const AirCleaner = preload("res://scripts/parts/air_cleaner.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Hoses = preload("res://scripts/parts/charge_hoses.gd")
const Cooler = preload("res://scripts/parts/charge_cooler.gd")


static func tb_frame() -> Basis:
	return Throttle.frame()


## Middle of the passage from the head to the plenum.
static func runner_path(c: int) -> PackedVector3Array:
	var cx := RotatingParts.cyl_x(c)
	return MeshKit.spline(PackedVector3Array([
		Vector3(cx,290,HEAD_FACE_Z),
		Vector3(cx,292.3,-109),
		Vector3(cx,297.4,-127),
		Vector3(cx,299.5,-149),
		Vector3(cx,296,-170),
		Vector3(cx,288.5,-187),
		Vector3(cx,277.5,-202),
		Vector3(cx,264,-214.5),
		Vector3(cx,248,-225),
		_plenum_center(cx)+Vector3(0,12,8)]),6)


static func _plenum_center(x: float) -> Vector3:
	return Vector3(x,224.0-(x+180.0)*.03,PLENUM_Z)


static func intake_manifold() -> ArrayMesh:
	return INTAKE


## PL 9-155, two end ears and three low screws on the measured head.
## Modern Performance 220249-KIT confirms the shared M8 thread.
## Shank reach follows the interchangeable 30 mm bolt, not a hole-depth spec.
static func intake_seat(pt: Vector2) -> float:
	return -104.4 if absf(pt.x)>180 else -106.2


static func intake_manifold_bolts() -> ArrayMesh:
	var bolt := FlangeBolt.make(8,1.25,30,6,8.4)
	var parts := []
	for pt:Vector2 in BlockHead.mount_pattern(true):
		var seat := Vector3(pt.x,PORT_Y+pt.y,intake_seat(pt))
		parts.append(FlangeBolt.place(bolt,seat,Vector3.FORWARD))
	return MeshKit.merge(parts)


## Fresh air for the crankcase, hose 4884289AF. It leaves the end of the head cover, runs
## down along the engine side of the inlet pipe, passes below it and ends on the left wall
## of the air box. 14 mm hose along the middle of four cars, which differ by up to 10 mm; the last bend is hidden.
static func breather_path() -> PackedVector3Array:
	var run := Loom.path("Breather")
	var path := PackedVector3Array([run[0]-Vector3.RIGHT*16])
	path.append_array(run)
	path.append(run[-1]+Vector3.RIGHT*15)
	return path


static func crankcase_hoses() -> ArrayMesh:
	var path := breather_path()
	var rad := PackedFloat32Array()
	for i in path.size():
		var dist := minf(path[i].distance_to(path[0]),path[i].distance_to(path[-1]))
		rad.append(7.1+.8*(1-smoothstep(13,24,dist)))
	return MeshKit.tube(path,rad,24,false)


## Basis whose local +Z points along d (for flanges and discs extruded on Z).
static func _basis_along(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := Vector3.UP.cross(z).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	return Basis(x, z.cross(x), z)


const TB_BOLTS := Throttle.BOLTS
const TB_TAP := Throttle.TAP
const TB_BOLT_SEAT := Throttle.SEAT
const TB_BOLT_LENGTH := Throttle.BOLT_LENGTH
const TB_TRAVEL := TB_DIR * 0.137
## Nipple in the D-shaped boss on top of the neck, from the black and the bare casting (about 1.5 mm, 4 degrees).
const PCV_ROOT := Vector3(261.0,173.2,-251.5)
const PCV_AXIS := Vector3(.24172,.80302,.54480)
## Reach of the purge nipple on the spacer and of the PCV nipple, both from their seats.
const TAKEOFF_LENGTH := 26.5
const PCV_LENGTH := 28.1
const COOLER_TRAVEL := Vector3(.225,-.16,-.22)


static func pcv_axis() -> Vector3:
	return PCV_AXIS


static func pcv_tap() -> Vector3:
	return PCV_ROOT+PCV_AXIS*PCV_LENGTH


## Plated steel tube pressed into the boss.
static func pcv_nipple() -> ArrayMesh:
	return MeshKit.merge([[Throttle.tail(17,PCV_LENGTH),Transform3D(Basis(Quaternion(Vector3.UP,PCV_AXIS.normalized())),PCV_ROOT*MeshKit.MM)]])


## Initial cold-hose release, before the manifold starts lifting. The
## throttle branch uses this trajectory to keep both pigtails attached.
static func early_intake(t:float) -> Vector3:
	return (COOLER_TRAVEL-TB_DIR*.2882)*t


static func throttle_port(idle:bool) -> Transform3D:
	return Throttle.port(idle)


static func throttle_pins(idle:bool) -> Array:
	return Throttle.pins(idle)


static func throttle_plate_xf() -> Transform3D:
	return Throttle.plate_xf()


static func stud_m6() -> ArrayMesh:
	var stem := MeshKit.lathe(PackedVector2Array([Vector2(0,-16),Vector2(3,-16),
		Vector2(3,-2),Vector2(2.46,-1.5),Vector2(0,-1.5)]),16)
	var end := MeshKit.lathe(PackedVector2Array([Vector2(0,11),Vector2(2.46,11),
		Vector2(2.46,10.9),Vector2(0,10.9)]),16)
	return MeshKit.merge([[stem],[FlangeBolt.thread(3,1,-1.5,11,16)],[end]])


static func washer_nut_m6(coned:bool) -> ArrayMesh:
	# The coned washer has to bridge the wide lower slot of the charge air cooler, 17.3 mm.
	var rim := 11.0 if coned else 8.1
	var washer := MeshKit.lathe(PackedVector2Array([Vector2(3.1,0.8 if coned else 0),
		Vector2(rim-.3,0),Vector2(rim,.25),Vector2(rim,1.1),Vector2(5.6,1.85),
		Vector2(3.1,1.85),Vector2(3.1,.8 if coned else 0)]),32)
	var nut := BlockHead._drilled(BlockHead._flange_boundary(MeshKit.circle(5.78,Vector2.ZERO,6)),
		[MeshKit.circle(3.12)],5.35)
	return MeshKit.merge([[washer],Fuel.piece(nut,Vector3.UP*4.525,Fuel.FLAT)])


## Rigid pipe, from inside the collar of the rubber elbow to the lower clamp.
static func inlet_pipe_path() -> PackedVector3Array:
	var points := PackedVector3Array(INLET_ROUTE)
	points.append(INLET_CLAMP-INLET_FALL*9.5)
	var line := MeshKit.spline(points,6)
	line.insert(0,line[0]+line[1].direction_to(line[0])*14.0)
	return line


## Middle line of the ribbed elbow, from the collar's edge on the pipe to the end of the cuff.
static func inlet_elbow_path() -> PackedVector3Array:
	var from:Vector3 = INLET_ROUTE[0]
	var ahead := inlet_pipe_path()[2].direction_to(inlet_pipe_path()[0])
	var eye := TurboParts.compressor_inlet()
	var line := PackedVector3Array([from])
	MeshKit.append_bend(line,from+ahead*46,eye+Vector3.RIGHT*52,eye+Vector3.RIGHT*8)
	line.append(eye-Vector3.RIGHT*INLET_CUFF)
	return line


## Short rubber cuff between the pipe and the elbow of the air box.
static func inlet_hose_path() -> PackedVector3Array:
	return PackedVector3Array([INLET_CLAMP-INLET_FALL*23.5,INLET_CLAMP-INLET_FALL*10,INLET_CLAMP,INLET_CLAMP+INLET_FALL*10.5])


## All the way from the element to the compressor inlet.
static func clean_air_path() -> PackedVector3Array:
	var line := AirCleaner.clean_path()
	var pipe := inlet_pipe_path()
	pipe.reverse()
	line.append_array(pipe.slice(0,-1))
	line.append_array(inlet_elbow_path().slice(1))
	return line


static func inlet_pipe() -> ArrayMesh:
	var path := inlet_pipe_path()
	var ends := []
	for i:int in [0,-1]:
		var axis := path[i].direction_to(path[1 if i==0 else -2])
		ends.append(Fuel.turn([[INLET_R-2.4,40],[INLET_R-2.4,.5],[INLET_R-1.9,0],[INLET_R-.5,0],[INLET_R,.5]],path[i],Basis(Quaternion(Vector3.UP,axis)),40))
	return MeshKit.merge([[MeshKit.tube(path,INLET_R,40,false),Transform3D.IDENTITY],ends[0],ends[1]])


## Radius of the rubber elbow s mm after the collar's edge, when it is `length` mm long.
static func _bellows(s:float,length:float) -> float:
	if s<15.0: return lerpf(37.0,COLLAR_R,smoothstep(0,2.2,s))-1.6*smoothstep(13.2,15.0,s)
	var last := 15.0+RIB_PITCH*8
	if s<last: return lerpf(40.5,RIB_R,pow(sin(PI*fposmod(s-15.0,RIB_PITCH)/RIB_PITCH),.7))
	# Plain neck with one small ring, then the thick cuff with its rolled edge.
	var left := length-s
	if left<1.0: return lerpf(41.5,43.0,smoothstep(0,1.0,left))
	if left<4.0: return 43.0-4.0*smoothstep(2.8,4.0,left)
	if left<19.0: return 39.0
	if left<23.0: return 39.0+1.4*sin(PI*(left-19.0)/4.0)
	return lerpf(37.5,39.0,smoothstep(28.0,23.0,left))+3.4*pow(maxf(0,1.0-absf(s-last-6.0)/2.6),.6)


static func inlet_elbow() -> ArrayMesh:
	var line := inlet_elbow_path()
	var run := PackedFloat32Array([0])
	for i in range(1,line.size()): run.append(run[-1]+line[i].distance_to(line[i-1]))
	var length := run[-1]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var j := 1
	for k in 145:
		var s := length*k/144.0
		while j<line.size()-1 and run[j]<s: j+=1
		path.append(line[j-1].lerp(line[j],clampf(inverse_lerp(run[j-1],run[j],s),0,1)))
		radii.append(_bellows(s,length))
	var parts := [[MeshKit.tube(path,radii,48,false),Transform3D.IDENTITY]]
	parts.append(Fuel.turn([[INLET_R+.1,0],[radii[0],0]],path[0],Basis(Quaternion(Vector3.UP,path[0].direction_to(path[1]))),48))
	parts.append(Fuel.turn([[TurboParts.COMPRESSOR_INLET_BEAD_R-.8,30],[TurboParts.COMPRESSOR_INLET_BEAD_R-.8,.6],[TurboParts.COMPRESSOR_INLET_BEAD_R-.2,0],[radii[144],0]],
		path[144],Basis(Quaternion(Vector3.UP,path[144].direction_to(path[143]))),48))
	return MeshKit.merge(parts)


## The lower lip opens in front and behind for the locating ribs of the elbow, with an
## ear on each side of the slot.
static func inlet_hose() -> ArrayMesh:
	var turn := Basis(Quaternion(Vector3.UP,INLET_FALL))
	var bore := INLET_NECK_R+.1
	var parts := [Fuel.turn([[INLET_R+.1,-23.5],[INLET_R+5.6,-23.5],[INLET_R+6.8,-22.6],[INLET_R+6.8,-20.6],[INLET_R+5.2,-19.4],[INLET_R+4.5,-18],
		[INLET_R+4.5,7.5],[bore,7.5],[bore,-7.6],[INLET_R+.1,-8.6],[INLET_R+.1,-23.5]],INLET_CLAMP,turn,56)]
	var front := Vector3.FORWARD.slide(INLET_FALL).normalized()
	for side:float in [-1,1]:
		var lip := PackedVector2Array()
		for step:Array in [[8.2,41.6],[8.8,44.6],[18.6,44.6],[20.2,41.4]]: lip.append(Vector2.from_angle(deg_to_rad(step[0]))*step[1])
		for i in range(1,28): lip.append(Vector2.from_angle(deg_to_rad(lerpf(20.2,159.8,i/28.0)))*41.4)
		for step:Array in [[20.2,41.4],[18.6,44.6],[8.8,44.6],[8.2,41.6]]: lip.append(Vector2.from_angle(PI-deg_to_rad(step[0]))*step[1])
		for i in 29: lip.append(Vector2.from_angle(PI-deg_to_rad(lerpf(10.0,170.0,i/28.0)))*bore)
		parts.append(MeshKit.plate(lip,5.1,Transform3D(Basis(front,INLET_FALL.cross(front)*side,INLET_FALL*side),INLET_CLAMP+INLET_FALL*9.9)))
	return MeshKit.merge(parts)


## Worm-drive bands. Four bay photos show the lower one's screw on the engine side of
## the cuff with its head forward, and its free end coming round to the front.
static func inlet_clamp() -> ArrayMesh:
	var side := Vector3(-.985,0,-.174).slide(INLET_FALL).normalized()
	var parts := Hoses.worm_clamp(INLET_CLAMP,INLET_FALL,side,INLET_R+4.6,7.0)
	parts.append(_free_end(INLET_CLAMP,INLET_FALL,side,INLET_R+5.6,6.6,15.0,-44.0,0.0))
	parts.append(_free_end(INLET_CLAMP,INLET_FALL,side,INLET_R+5.6,5.8,20.0,245.0,3.2))
	var eye := TurboParts.compressor_inlet()
	parts.append_array(Hoses.worm_clamp(eye-Vector3.RIGHT*(INLET_CUFF-7.6),Vector3.RIGHT,Vector3(0,.8,-.6),39.1,4.4))
	return MeshKit.merge(parts)


## End of a clamp band over its own first turn, standing off by `lift` at the tip.
static func _free_end(at:Vector3,axis:Vector3,side:Vector3,r:float,half:float,from:float,to:float,lift:float) -> Array:
	var along := axis.cross(side)
	var strip := PackedVector2Array()
	for layer in 2:
		for i in 41:
			var t := i/40.0 if layer==0 else 1.0-i/40.0
			var a := deg_to_rad(lerpf(from,to,t))
			strip.append(Vector2.from_angle(-a)*(r+lift*smoothstep(.88,1.0,t)+.8*(1-layer)))
	return MeshKit.plate(strip,half*2,Transform3D(Basis(side,along,axis),at))


## Airflow paths (metres): filter → compressor → intercooler → throttle → plenum → runner c.
static func intake_flow_paths() -> Dictionary:
	var out := {}
	for c in 4:
		var pts := PackedVector3Array()
		pts.append_array(clean_air_path())
		pts.append(TurboParts.compressor_center())
		pts.append_array(Hoses.hot_path())
		pts.append(Cooler.PLACE)
		pts.append_array(Hoses.cold_path())
		pts.append(TB_FACE)
		pts.append(TB_FACE-TB_DIR*42.7)
		pts.append(_plenum_center(180))
		pts.append(_plenum_center(RotatingParts.cyl_x(c)))
		var rp := runner_path(c)
		rp.reverse()
		pts.append_array(rp)
		out["intake_%d" % (c + 1)] = TurboParts._curve(pts)
	var bypass := PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP,
		TurboParts.SURGE_SEAT - TurboParts.SURGE_NORMAL * 10.0, TurboParts.compressor_inlet() - Vector3(20.0, 0, 0)])
	out["bypass"] = TurboParts._curve(bypass)
	return out
