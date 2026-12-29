## PL turbo air cleaner, laid out level as it stands in the car: x along the crank, height,
## rearward. CarFit.LEVEL turns it into the frame of the engine, which leans back.
## Rim, roof, screws, front leg and duct are solved from four engine bay photos and two photos
## of the loose box together (1-3 mm). Tub walls, sump, elbow flange and fittings come from
## the two loose photos (about 5 mm). Wall gauge and the inside are estimates.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const LID := preload("res://assets/airbox_lid.res")
const TUB := preload("res://assets/airbox_tub.res")
const ELBOW := preload("res://assets/airbox_elbow.res")
const SPIGOT := preload("res://assets/airbox_spigot.res")
const DUCT := preload("res://assets/airbox_duct.res")
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
## Five 8 mm hex screws 5066221AB in the pockets of the rim, and the height they seat at.
const SCREWS := [Vector2(375,-259),Vector2(592.4,-253),Vector2(661,-186.5),Vector2(350,-45),Vector2(548,-27)]
const SEAT := 331.0
const LID_PULL := Vector3(0,.135,0)
const PULLS := {"AirboxLid":LID_PULL,"AirboxScrews":Vector3(0,.183,0),"AirboxDuct":Vector3(.055,-.004,0),"AirTempSensor":Vector3(.055,-.004,.02),
	"AirTempContacts":Vector3(.055,-.004,.02),"AirTempPlug":Vector3(.055,-.004,.045),"AirTempLock":Vector3(.055,-.004,.045),"AirTempBoots":Vector3(.055,-.004,.045)}
## Isolators 4573049 on the front leg and the outboard arm (PL 9-113/114 Fig. 17).
const FRONT := Vector3(426,280.8,-322)
const OUTBOARD := Vector3(697,274.3,-41)
## Panel in the left wall that carries the elbow. It leans in 22 degrees.
const PANEL := Vector3(420.6,223.8,-168)
static var OUT := Vector3(.922090,.374607,.096916).normalized()
static var ALONG := OUT.cross(Vector3.UP).normalized()
static var ACROSS := ALONG.cross(OUT).normalized()
const PANEL_SCREWS := Vector2(42,45.5)
const WALL_GAUGE := 2.7
## Round element 4891097AA: 143.5 mm across, 166.5 mm long, 62.5 mm neck, closed far end.
## The neck slides over the clean-air spigot (FRAM CA8805 and WIX WA9501 list the size).
static var ELEMENT := Vector3(.93,.335,.15).normalized()
const ELEMENT_R := 71.75
const ELEMENT_LENGTH := 166.5
const NECK_R := 31.3
const NECK_LIP := 7.0
const SEAT_DEPTH := 13.5
const CAP := 14.0
## Head cover breather on the left wall, purge and solenoid vent on the elbow.
const BREATHER_ROOT := Vector3(372,259,-12)
const BREATHER_TIP := Vector3(353,259,-12)
const VENT_ROOT := Vector3(281.2,288.5,-155.5)
static var VENT_AXIS := Vector3(-.813,-.541,.214).normalized() # three bay photos, depth about 5 mm
const VENT_LENGTH := 25.0
## Air temperature sensor 5149264AB, in the rear wall of the fresh-air duct near the top.
const AIR_TEMP := Vector3(692,363,-65.5)


## Same points in the frame of the engine, for the hoses and wires that end here.
static func breather_tip() -> Vector3:
	return CarFit.LEVEL*BREATHER_TIP


static func vent_tip() -> Vector3:
	return CarFit.LEVEL*(VENT_ROOT+VENT_AXIS*VENT_LENGTH)


static func vent_axis() -> Vector3:
	return CarFit.LEVEL*VENT_AXIS


static func outlet() -> Vector3:
	return PANEL-ACROSS*10-ALONG*3


## Face of the neck lip inside the tub. It stands clear of the half-round relief over the outlet.
static func element_seat() -> Vector3:
	return outlet()+OUT*SEAT_DEPTH


static func panel_screws() -> PackedVector3Array:
	var out := PackedVector3Array()
	for a:float in [-1,1]:
		for b:float in [-1,1]: out.append(PANEL+ALONG*a*PANEL_SCREWS.x+ACROSS*b*PANEL_SCREWS.y+OUT*WALL_GAUGE)
	return out


## Clean air from the middle of the element to the top of the elbow, in the engine frame.
static func clean_path() -> PackedVector3Array:
	var line := PackedVector3Array([element_seat()+ELEMENT*90,element_seat()+ELEMENT*20,outlet(),Vector3(407.7,219.6,-172.6),Vector3(377.1,237,-176),
		Vector3(351.7,252.6,-174.3),Vector3(330.1,268.3,-161.7),Vector3(314.1,282.9,-142),Vector3(302,308.1,-131.4),Vector3(295.4,335.1,-120.8),Vector3(292.4,362.9,-111.1)])
	for i in line.size(): line[i] = CarFit.LEVEL*line[i]
	return K.spline(line,5)


## Extra travel in the exploded view. The element slides off its spigot before it
## lifts out, the four screws back out into the tub, then the elbow leaves the wall.
static func travel(name:StringName,t:float) -> Vector3:
	match name:
		&"AirFilter",&"AirFilterSeal",&"AirFilterScreen":
			return CarFit.LEVEL*(ELEMENT*.034*smoothstep(0,.12,t)+Vector3.UP*.062*smoothstep(.12,.6,t))
		&"AirboxElbowScrews": return CarFit.LEVEL*(OUT*.026*smoothstep(.12,.4,t))
		&"AirboxElbow": return CarFit.LEVEL*(OUT*-.05*smoothstep(.3,.7,t))
	return Vector3.ZERO


static func _screw(c:Vector3, r:float, axis:=Basis.IDENTITY, reach:=8.0) -> Array:
	return [F.turn([[0,-reach],[2.5,-reach],[2.5,0],[r+2,0],[r+2,1.25],[0,1.25]],c,axis,24),
		F.turn([[0,1.24],[r,1.24],[r,4.7],[r-.55,5.2],[0,5.2]],c,axis,6)]


static func screw_tips() -> PackedVector3Array:
	var out := PackedVector3Array()
	for p:Vector2 in SCREWS: out.append(Vector3(p.x,SEAT+5.2,p.y))
	return out


static func mount_tips() -> PackedVector3Array:
	return PackedVector3Array([FRONT+Vector3.UP*13,OUTBOARD+Vector3(4.2,15.2,0)])


static func mount_hit(p:Vector3) -> Dictionary:
	var d := p-FRONT
	if d.y>=-22.1 and d.y<=13.1 and Vector2(d.x,d.z).length()<(6.9 if d.y>=7.98 else 3.2):
		return {"title":"Air cleaner front screw","detail":"M6.3 × 1.81 × 30 mm • 6102039AA • 7.3 N·m"}
	d=p-OUTBOARD
	if d.y>=7.98 and d.y<=15.25 and Vector2(d.x,d.z).length()<8.2:
		return {"title":"Air cleaner side nut","detail":"M6 × 1 • 34201358 • 7.3 N·m"}
	return {}


## Pleated paper between two moulded end caps, in an expanded metal sleeve.
static func element() -> Dictionary:
	var frame := Basis(Quaternion(Vector3.UP,ELEMENT))
	var base := element_seat()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := NECK_LIP+CAP-2
	var hi := ELEMENT_LENGTH-CAP+2
	const PLEATS := 88
	for i in PLEATS*2:
		var a := Vector2.from_angle(i*PI/PLEATS)*(ELEMENT_R-5.0 if i%2==0 else 44.0)
		var b := Vector2.from_angle((i+1)*PI/PLEATS)*(44.0 if i%2==0 else ELEMENT_R-5.0)
		var q := [Vector3(a.x,lo,a.y),Vector3(b.x,lo,b.y),Vector3(b.x,hi,b.y),Vector3(a.x,hi,a.y)]
		for k:int in [0,1,2,0,2,3]: st.add_vertex((base+frame*q[k])*K.MM)
	var paper := K._finish(st)
	var caps := []
	caps.append(F.turn([[NECK_R,0],[NECK_R+10,0],[NECK_R+11.2,1.2],[NECK_R+11.2,NECK_LIP],[ELEMENT_R-1.5,NECK_LIP],[ELEMENT_R,NECK_LIP+1.5],
		[ELEMENT_R,NECK_LIP+CAP-1.5],[ELEMENT_R-1.5,NECK_LIP+CAP],[NECK_R+2,NECK_LIP+CAP],[NECK_R,NECK_LIP+CAP-2],[NECK_R,0]],base,frame,72))
	var end := ELEMENT_LENGTH-CAP
	caps.append(F.turn([[0,end],[ELEMENT_R-1.5,end],[ELEMENT_R,end+1.5],[ELEMENT_R,end+CAP-2],[ELEMENT_R-2,end+CAP],[0,end+CAP]],base,frame,72))
	# Eight shallow lands round the closed cap.
	for i in 8:
		var turn := Basis(Vector3.UP,i*TAU/8)
		caps.append(F.piece(K.box(Vector3(2.4,CAP-3,17)),base+frame*(turn*Vector3(ELEMENT_R-.4,end+CAP*.5,0)),frame*turn))
	# Diamonds 16 mm along the element and 8 mm round it.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 56
	var rows := 17
	var step := (hi-lo-3.0)/rows
	var r := ELEMENT_R-3.6
	for j in rows:
		for i in ROUND:
			for side:int in [0,1]:
				var a0 := (i+(.5 if (j%2==1) else 0.0))*TAU/ROUND
				var a1 := a0+(.5 if side==0 else -.5)*TAU/ROUND
				var p := Vector3(cos(a0)*r,lo+1.5+j*step,sin(a0)*r)
				var q := Vector3(cos(a1)*r,lo+1.5+(j+1)*step,sin(a1)*r)
				var out := Vector3(cos((a0+a1)*.5),0,sin((a0+a1)*.5))
				var wide := (q-p).cross(out).normalized()*.55
				var ring := [p-wide,p+wide,q+wide,q-wide]
				for k:int in [0,1,2,0,2,3]:
					mesh.set_normal(frame*out)
					mesh.add_vertex((base+frame*ring[k])*K.MM)
	mesh.index()
	return {"AirFilter":paper,"AirFilterSeal":K.merge(caps),"AirFilterScreen":mesh.commit()}


## Push-in probe with a two-way socket that points to the rear (PL 8W-91 Fig. 4).
static func air_temp() -> Dictionary:
	var frame := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	var body := [F.turn([[0,-24],[2.6,-24],[4.2,-22],[4.2,-6],[6.4,-5],[6.4,-1.2],[11,-.6],[11,3],[8.6,4],[0,4]],AIR_TEMP,frame,28)]
	var pins := []
	var seat := AIR_TEMP+Vector3.BACK*6.5
	F.socket(body,pins,seat,frame,2)
	var plug := F.plug(seat,frame,2)
	return {"AirTempSensor":K.merge(body),"AirTempContacts":K.merge(pins),"AirTempPlug":plug.plug,"AirTempLock":plug.lock,"AirTempBoots":plug.boots}


static func build() -> Dictionary:
	const I = preload("res://scripts/parts/induction.gd")
	var hardware := []
	var feet := []
	var bolts := []
	var inner := []
	for p:Vector3 in [FRONT,OUTBOARD]:
		feet.append(F.turn([[5,-6],[12,-6],[12,-3],[9.6,-3],[9.6,3],[12,3],[12,7],[5,7],[5,-6]],p))
		hardware.append(F.turn([[3.8,-6],[5,-6],[5,7],[13,7],[13,8],[3.8,8],[3.8,-6]],p))
	hardware.append(Bolt.place(Bolt.make(6.3,1.81,30,5,6.8),FRONT+Vector3.UP*8,Vector3.UP))
	hardware.append(F.piece(I.stud_m6(),OUTBOARD+Vector3.UP*8))
	hardware.append(F.piece(I.washer_nut_m6(false),OUTBOARD+Vector3.UP*8))
	for p:Vector2 in SCREWS: bolts.append_array(_screw(Vector3(p.x,SEAT,p.y),4.62,Basis.IDENTITY,20))
	var screw := Bolt.make(6,1,20,5,6.8)
	for p in panel_screws(): inner.append(Bolt.place(screw,p,OUT))
	var out := element()
	out.merge(air_temp())
	out.merge({"Airbox":TUB,"AirboxLid":LID,"AirboxElbow":K.merge([[ELBOW,Transform3D.IDENTITY],[SPIGOT,Transform3D.IDENTITY]]),"AirboxDuct":DUCT,
		"AirboxMounts":K.merge(feet),"AirboxHardware":K.merge(hardware),"AirboxScrews":K.merge(bolts),"AirboxElbowScrews":K.merge(inner)})
	return out
