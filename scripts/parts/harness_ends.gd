## Where every wire and cable ends, engine frame in mm: the point at the back of the
## connector or on the stud, and the way the wire leaves. Taken from the parts
## themselves, so a loom always follows its sensor.
extends RefCounted

const CarFit = preload("res://scripts/parts/car_fit.gd")
const Wiring = preload("res://scripts/parts/service_wiring.gd")
const Fans = preload("res://scripts/parts/radiator_fans.gd")
const PCM = preload("res://scripts/parts/service_pcm.gd")
const PDC = preload("res://scripts/parts/service_pdc.gd")
const Boost = preload("res://scripts/parts/boost_control.gd")
const Air = preload("res://scripts/parts/air_cleaner.gd")
const Purge = preload("res://scripts/parts/purge.gd")
const MapSensor = preload("res://scripts/parts/map_sensor.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Sensors = preload("res://scripts/parts/service_sensors.gd")
const Position = preload("res://scripts/parts/position_sensors.gd")
const Charge = preload("res://scripts/parts/charge_insert.gd")
const Temperature = preload("res://scripts/parts/temperature_leads.gd")
const START = preload("res://scripts/parts/starter.gd")
const VSS = preload("res://scripts/parts/t850_vss.gd")
const REV = preload("res://scripts/parts/t850_reverse_switch.gd")
const BoxFit = preload("res://scripts/parts/t850_fit.gd")
const C101 = preload("res://scripts/parts/c101.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
# Length of a harness plug from its seat to the wire, see Wiring._plug().
const REACH := 16.0
const CMP_OUT := Vector3(0,-.9,.436)
static var CKP_SEAT := Position.CKP+Vector3(-25.05,-9.5,-14)


static func _seat(xf:Transform3D,p:Vector3,way:Vector3) -> Array:
	return [xf*p,(xf.basis*way).normalized()]


static func cam_plug() -> Vector3:
	var cam := Valvetrain.cam_center(true)
	return Vector3(BlockHead.Head.SENSOR_FACE+7.4,cam.x,cam.y)+CMP_OUT.normalized()*40.05


static func all() -> Dictionary:
	var level := Transform3D(CarFit.LEVEL,Vector3.ZERO)
	var generator := Accessories.pulley_center("alternator")
	var ac := Accessories.pulley_center("ac")
	var reverse := BoxFit.turn()*REV.PLUG
	var out := {
		"FAN":_seat(CarFit.FRONT,Fans.JUNCTION+Fans.PLUG_END,X),
		"PCM1":_seat(CarFit.MODULE,PCM.cable(0),-PCM.frame.x),"PCM2":_seat(CarFit.MODULE,PCM.cable(1),-PCM.frame.x),"PCM3":_seat(CarFit.MODULE,PCM.cable(2),-PCM.frame.x),
		"POS":_seat(CarFit.TRAY,Wiring.POS,Y),"NEG":_seat(CarFit.TRAY,Wiring.NEG,Y),
		"PDC_FEED":_seat(CarFit.TRAY,PDC.FEED+Y,Z),"PDC":_seat(CarFit.TRAY,PDC.OUTLET-Y*6,-Y),"BODY_GROUND":_seat(CarFit.TRAY,Wiring.BODY_GROUND,Wiring.BODY_WAY),
		"TIP":_seat(level,Boost.TIP-X*55,-X),"AIR_TEMP":_seat(level,Air.AIR_TEMP+Z*41.5,Z),
		"C101E":_seat(C101.seat(),-Z*45,-Z),"C101B":_seat(C101.seat(),Z*45,Z),
		"PURGE":_seat(CarFit.WALL,Purge.PPS+Vector3(0,17,-19)+Purge.PLUG.y*35,Purge.PLUG.y),
		"IAT":[Charge.H.sensor_seat()+Charge.H.SIDE*Charge.WIRES,Charge.H.SIDE],
		"ECT":[Temperature.ECT-X*34.8+Y*1.65,-X],
		"TPS":[InductionParts.throttle_port(false)*Vector3(0,0,44),InductionParts.throttle_port(false).basis.z],
		"IAC":[InductionParts.throttle_port(true)*Vector3(0,0,44),InductionParts.throttle_port(true).basis.z],
		"MAP":[MapSensor.outlet(),MapSensor.plug_axis()],
		"CKP":[CKP_SEAT-X*REACH,-X],"CMP":[cam_plug()+CMP_OUT.normalized()*REACH,CMP_OUT.normalized()],
		"KNOCK":[Sensors.KNOCK-X*8,-X],"COIL":[BlockHead.Head.COIL+Vector3(65.5+REACH,21.4,0),X],
		"FIELD":[generator+Accessories.GEN_FIELD+X*(21.2+REACH),X],"GEN":[generator+Accessories.GEN_STUD+X*.03,X],
		"CLUTCH":[ac+Vector3(95,85.2+6.8,-47),Y],"AC_PRESSURE":[ac+Vector3(203.2+10,12,-24),X],
		"STARTER":[Wiring.starter_end(),Wiring.LUG_WAY],"LINK":[Wiring.link_end(),Wiring.LINK_WAY],"START":[START.start_blade()-X*REACH,-X],"G104":[Wiring.ground_end(),Wiring.GROUND_TAIL],
		"OIL":[Sensors.SWITCH+Z*11,Z],"VSS":[BoxFit.at(VSS.SOCKET)+BoxFit.dir(VSS.AXIS)*(28.85+REACH),BoxFit.dir(VSS.AXIS)],
		"REVERSE":[BoxFit.at(REV.SOCKET)+reverse.z*(29.55+REACH),reverse.z],
		"O2F":[Sensors.UPPER+Y*19,Y],"O2R":[Sensors.LOWER+Y*19,Y]}
	for i in 3: out["SOL%d"%i]=_seat(CarFit.PACK,Boost.cap(i)+Vector3(-49.4,-8.6,0),-X)
	for i in 4: out["INJ%d"%i]=[(F.injector_boot(i,0)+F.injector_boot(i,1))*.5,F.socket_axis()]
	return out


## The vacuum side: ports of the valves and the taps they serve.
static func hoses() -> Dictionary:
	const T = preload("res://scripts/parts/turbo.gd")
	const I = preload("res://scripts/parts/induction.gd")
	const Head = preload("res://scripts/parts/cylinder_head.gd")
	var hub := T.compressor_center()
	var frame := I.tb_frame()
	var out := {"TAP0":[hub+T.PRESSURE_TAPS[0]+X*8.5,X],"TAP1":[hub+T.PRESSURE_TAPS[1]+X*7.5,X],
		"GATE":[T.WG_TAP+T.WG_TAP_AXIS.normalized()*10,T.WG_TAP_AXIS.normalized()],
		"SURGE":[T.surge_tap()+T.surge_tap_axis()*10,T.surge_tap_axis()],
		"THROTTLE":[I.TB_FACE+frame*(I.TB_TAP+Y*I.TAKEOFF_LENGTH),frame.y],
		"COLD":[Charge.H.tap_seat()+Charge.H.SIDE*Charge.TAP_LENGTH,Charge.H.SIDE],"TIP_PORT":[Boost.tip_port(),CarFit.LEVEL*Boost.TIP_AXIS],
		"VENT":[Air.vent_tip(),Air.vent_axis()],"BREATHER":[Air.breather_tip(),-X],"COVER":[Vector3(Head.BREATHER_TIP,Head.BREATHER.y,Head.BREATHER.z),X],
		"PURGE_VAC":[CarFit.WALL*Purge.VAC,CarFit.WALL.basis*Vector3.FORWARD]}
	for i in 3:
		for j in 3: out["V%d%d"%[i,j]]=[Boost.port(i,j),-X]
	return out
