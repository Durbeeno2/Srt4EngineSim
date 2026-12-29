## Teaching model of the cable-throttle 2004 PL 2.4 turbo NGC.
## 2004 PL Powertrain Diagnostics §3.2 and service manual PL 14-20…23.
## Sensor transfer curves, fallback values, control gains and spark tables
## below are fitted approximations. This is not a PCM calibration or firmware.
extends RefCounted

const S = preload("res://scripts/engine_specs.gd")
const F = preload("res://scripts/sim/fluid_network.gd")
const Air = preload("res://scripts/sim/turbo_model.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")
# 2004–05 injector, 577 cc/min of n-heptane test fluid at 58 psi, or
# 395.3 g/min. Orifice mass flow follows the square root of density,
# so gasoline delivers about 553 cc/min through the same nozzle.
const INJECTOR_CC_MIN := 577.0
const HEPTANE_G_L := 685.0
const Hoses = preload("res://scripts/sim/hose_lines.gd")
const INJECTOR_GS := INJECTOR_CC_MIN*.001*HEPTANE_G_L/60.*sqrt(Liquid.FUEL_G_L/HEPTANE_G_L)
const STOICH := 14.7
const CRANK_ADVANCE := 9.0 # PL 14-21, held until the engine starts
## Degrees before top dead centre against speed and manifold pressure, read from two
## logs of one car. Its idle row is the same in every log. Whether the rest is the
## factory calibration is not confirmed. Speeds above the last row keep its values.
const SPARK_RPM := [850.,1500.,2000.,2500.,3000.,3500.]
const SPARK_KPA := [30.,40.,50.,60.,70.,80.,90.,100.]
const SPARK := [[8.,8.,8.,8.,8.,8.,8.,8.],[27.,27.,27.,26.5,25.5,25.,23.5,23.],[38.,36.5,31.,31.,30.5,30.5,30.5,30.5],
	[40.5,38.5,34.,33.,32.5,32.,31.5,31.5],[43.,41.,37.5,35.5,35.5,35.,34.,34.],[44.,43.,42.,40.,39.5,39.,39.,39.]]

var key := true
var seconds := 0.0
var run_s := 0.0
var sync_s := 0.0
var cam_events := 0.0
var crank_revs := 0.0
var cam_sync := true
var crank_sync := true
var asd := true
var pump_relay := true
var field_feedback := true
var battery_v := 13.9
var battery_soc := .85
var knock_v := 2.5
var oil_v := 4.5
var oil_closed := true
var throttle_v := .64
var map_v := 1.4
var tip_v := 2.35
var ect_v := .61
var iat_v := 2.5
var o2_front_v := 2.95
var o2_rear_v := 2.95
var sensor_c := 495.0
var ect_c := 93.333
var iat_c := 25.0
var reference_c := 93.333
var _thermal:=Liquid.new()
var _heat_s:=0.
var _heat_fuel:=0.
var purge_feedback:=true
var purge_duty:=0.
var purge_multiplier:=1.
var knock_valid:=true
var map_kpa := 37.2
var tip_kpa := F.SEA
var tps := 0.0
var fail_safe := false
var sensors_valid := true
var pressure_blind:=false
var combustion_enabled := true
var injector_feedback := 15
var coil_feedback := 3
var gate_feedback := true
var bypass_feedback := true
var pump_feedback := true
var fan_low_feedback := true
var fan_high_feedback := true
var mode := "Warm idle"
var closed_loop := true
var fuel_cut := false
var rev_cut := false
var boost_cut := false
var decel_cut := false
var fan_stage := 0
## Outputs a scan tool drives, see actuators.gd.
var forced := {}
var gate_duty := 0.0 # wastegate solenoid on time
var tip_coil := true
var idle_wanted := 0.0 # idle air opening the controller would choose itself
var fan_drive := 0.0
var desired_boost := 0.0
var gate_cmd := 0.0
var idle_target := S.IDLE_RPM
var idle_area := Air.IDLE_PORT_MM2
var air_estimate_gs := 0.0
var target_afr := STOICH
var stft := 0.0
var ltft := 0.0
var cell := 12
var trims := PackedFloat64Array()
var dead_ms := .75
var pulse_ms := 0.0
var duty := 0.0
var advance_deg := 8.0
var knock_retard := 0.0
var _boost_i := 0.0
var _last_map := Air.IDLE_VACUUM_PSI
var _pressure_rate := 0.0
var _front_signal := .45
var _rear_signal := .45
var _last_tps := 0.0
var _tip_in := 0.0
var _iac_i := 0.0
var _trim_direction := 1.0
var _transport := 1.0
var starter_active:=false
var charging:=false
## Circuits that differ from a sound harness, from circuits/wiring.gd.
var loom:={}
var asd_circuit:=true # Relay coil seen by the driver
var asd_output:=true # Voltage returned on C3 cavities 19 and 28
var front_heater:=true
var rear_heater:=true
var idle_a:=.55 # Amps through the idle solenoid
var air_v:=2.5
var cell_v:=2.5
var system_v:=13.9


func _init() -> void:
	trims.resize(16)


func begin(warm:bool,initial_c:float) -> void:
	key=true
	seconds=0
	run_s=0
	sync_s=0
	cam_events=0
	crank_revs=0
	asd=true
	pump_relay=true
	stft=0
	ltft=0
	fan_stage=0
	rev_cut=false
	boost_cut=false
	decel_cut=false
	fuel_cut=false
	sensor_c=480. if warm else initial_c
	reference_c=initial_c
	_thermal.reset(warm)
	_thermal.coolant_c=initial_c
	_thermal.metal_c=initial_c
	_thermal.oil_c=initial_c
	_thermal.radiator_c=initial_c
	_heat_s=0.
	_heat_fuel=0.
	purge_multiplier=1.
	purge_duty=0.
	_iac_reset()
	_boost_i=0
	_pressure_rate=0.
	_last_map=Air.IDLE_VACUUM_PSI
	_last_tps=0
	_tip_in=0
	_trim_direction=1.
	_transport=1.
	_front_signal=.45
	_rear_signal=.45
	knock_retard=0


func _iac_reset() -> void:
	_iac_i=0
	idle_area=Air.IDLE_PORT_MM2


func clear_trims() -> void:
	trims.fill(0.)
	ltft=0.
	stft=0.


static func _wire(normal:float,high:bool,low:bool) -> float:
	if high: return 4.99
	if low: return .01
	return normal


## A 10 kilohm sensor at 25 °C follows Chrysler's published resistance
## table, 0.64 to 0.72 kilohms at 100 °C. The 10 kilohm pull-up is estimated.
static func _thermistor(c:float) -> float:
	var ohms:=1e4*exp(3950.*(1./(c+273.15)-1./298.15))
	return clampf(5.*ohms/(ohms+1e4),.11,4.87)


static func _celsius(volts:float) -> float:
	var ohms:=1e4*volts/maxf(.01,5.-volts)
	return 1./(log(ohms/1e4)/3950.+1./298.15)-273.15


## PL 14-20. Delay after a start before the oxygen sensors take over.
## 38 s at 35 °F, 15 s at 50 °F and 3 s from 167 °F, interpolated.
static func loop_wait(c:float) -> float:
	var f:=c*1.8+32.
	if f<50.: return lerpf(38.,15.,clampf((f-35.)/15.,0.,1.))
	return lerpf(15.,3.,minf((f-50.)/117.,1.))


static func part_spark(rpm:float,kpa:float) -> float:
	var a:=0
	while a<SPARK_RPM.size()-2 and rpm>SPARK_RPM[a+1]: a+=1
	var b:=0
	while b<SPARK_KPA.size()-2 and kpa>SPARK_KPA[b+1]: b+=1
	var u:=clampf(inverse_lerp(SPARK_RPM[a],SPARK_RPM[a+1],rpm),0.,1.)
	var v:=clampf(inverse_lerp(SPARK_KPA[b],SPARK_KPA[b+1],kpa),0.,1.)
	return lerpf(lerpf(SPARK[a][b],SPARK[a][b+1],v),lerpf(SPARK[a+1][b],SPARK[a+1][b+1],v),u)


## Fan chart columns, below 36 mph and from 44 mph.
static func road_blend(mps:float) -> float:
	return clampf((mps/.44704-36.)/8.,0.,1.)


## Electrical faults act at the sensor or driver. Transfer functions stay
## separate from the substituted data that the controller actually consumes.
func _read(dt:float,rpm:float,pedal:float,running:bool,air:Air,liquid:Liquid,f:Dictionary) -> void:
	var turning:=rpm>0
	var dead:=loom.has("dead")
	crank_sync=turning and not f.has("ckp") and not loom.has("ckp") and not dead
	cam_sync=turning and not f.has("cmp") and not loom.has("cmp") and not dead
	if key: seconds+=dt
	if key and running: run_s+=dt
	if not cam_sync and crank_sync: crank_revs+=dt*rpm/60.
	else: crank_revs=0.
	if not crank_sync and cam_sync: cam_events+=dt*rpm/120.*4.
	else: cam_events=0.
	if turning and not (crank_sync and cam_sync): sync_s+=dt
	else: sync_s=0.
	asd=key and not dead and (seconds<1.0 or (turning and sync_s<1.))
	pump_relay=asd or (key and not dead and forced.has("pump"))
	asd=asd or (key and not dead and forced.has("asd"))
	pump_feedback=not f.has("fuel_relay") and loom.get("pump_circuit",true)
	purge_feedback=not f.has("purge_coil") and loom.get("purge",true)
	gate_feedback=not f.has("wg_coil") and loom.get("gate",true)
	bypass_feedback=not f.has("bypass") and loom.get("surge",true)
	fan_low_feedback=not f.has("fan_low") and loom.get("fan_low",true)
	fan_high_feedback=not f.has("fan_high") and loom.get("fan_high",true)
	tip_coil=loom.get("tip_coil",true)
	field_feedback=not f.has("generator") and loom.get("field",true)
	asd_circuit=loom.get("asd_circuit",true)
	asd_output=loom.get("asd_output",true)
	front_heater=loom.get("heat_front",true)
	rear_heater=loom.get("heat_rear",true)
	idle_a=loom.get("idle_a",.55)
	coil_feedback=(0 if f.has("coil14") else 1) | (0 if f.has("coil23") else 2)
	injector_feedback=(0 if f.has("injector1") else 1) | (0 if f.has("injector2") else 2) | (0 if f.has("injector3") else 4) | (0 if f.has("injector4") else 8)
	coil_feedback&=~int(loom.get("coils",0))
	injector_feedback&=~int(loom.get("injectors",0))
	charging=running and field_feedback and rpm>500 and not loom.has("no_charge")
	var amps:=minf(18.,(1.-battery_soc)*80.) if charging else -(9.+fan_drive*25. if key else 0.)
	if starter_active: amps-=135.
	battery_soc=clampf(battery_soc+amps*dt/(48.*3600.),0.,1.)
	var supply:=13.9 if charging else 11.1+1.6*battery_soc+amps*.0135
	# Cranking sag is steeper at low charge. Capacity, resistance and
	# the starter cutout are teaching approximations for a lead-acid cell.
	if starter_active: supply-=4.5*(1.-smoothstep(0.,.25,battery_soc))
	system_v+=(supply-system_v)*(1.-exp(-7.*dt))
	battery_v=loom.get("supply",system_v)
	throttle_v=_wire(.64+3.58*pedal,f.has("tps_hi"),f.has("tps_lo"))
	map_v=_wire(clampf(.56+.01725*air.manifold.kpa(),.79,4.88),f.has("map_hi"),f.has("map_lo"))
	tip_v=_wire(clampf(.56+.01725*air.tip_port_kpa(),.13,4.88),f.has("tip_hi"),f.has("tip_lo"))
	ect_v=_wire(_thermistor(liquid.coolant_c),f.has("ect_hi"),f.has("ect_lo"))
	iat_v=_wire(_thermistor(air.intercooler_out_temp_c),f.has("iat_hi"),f.has("iat_lo"))
	knock_v=_wire(2.5,f.has("knock"),f.has("knock_low"))
	knock_valid=knock_v>.08 and knock_v<4.9
	# PL 9-148. Normally closed. Falling threshold modeled at the
	# midpoint of the 2–4 psig band. P0522 measures circuit voltage.
	if liquid.oil_kpa>=7.*F.KPA_PSI: oil_closed=false
	elif liquid.oil_kpa<=3.*F.KPA_PSI: oil_closed=true
	oil_v=.02 if f.has("oil_wire") else (.35 if oil_closed else 4.5)
	# PL 25-7. The NGC signal at the PCM includes a 2.5 V return offset.
	o2_front_v=_wire(2.5+_front_signal,f.has("front_high"),f.has("front_low"))
	o2_rear_v=_wire(2.5+_rear_signal,f.has("rear_high"),f.has("rear_low"))
	air_v=_thermistor(liquid.ambient_c)
	cell_v=air_v
	if not loom.is_empty():
		throttle_v=loom.get("tps",throttle_v)
		map_v=loom.get("map",map_v)
		tip_v=loom.get("tip",tip_v)
		ect_v=loom.get("ect",ect_v)
		iat_v=loom.get("iat",iat_v)
		knock_v=loom.get("knock",knock_v)
		knock_valid=knock_v>.08 and knock_v<4.9
		oil_v=loom.get("oil",oil_v)
		o2_front_v=loom.get("front",o2_front_v)
		o2_rear_v=loom.get("rear",o2_rear_v)
		air_v=loom.get("air",air_v)
		cell_v=loom.get("cell",cell_v)
	var map_ok:=map_v>=.782 and map_v<=4.92
	var tip_ok:=tip_v>=.0782 and tip_v<=4.92
	var tps_ok:=throttle_v>=.0978 and throttle_v<=4.4721
	var ect_ok:=ect_v>=.1 and ect_v<=4.9
	var iat_ok:=iat_v>=.1 and iat_v<=4.9
	sensors_valid=map_ok and tip_ok and tps_ok and ect_ok and iat_ok
	fail_safe=not sensors_valid or not (crank_sync and cam_sync) or not knock_valid
	tip_kpa=(tip_v-.56)/.01725 if tip_ok else air.baro
	tps=clampf((throttle_v-.64)/3.58,0.,1.) if tps_ok else clampf((map_v-1.28)/2.75,0.,.82)
	# At large openings the throttle restriction is small. A surviving
	# TIP sensor therefore tracks load far better than fixed sea level.
	pressure_blind=not map_ok and not tip_ok
	var backup:=lerpf(.37*air.baro,tip_kpa,smoothstep(.01,.27,tps))
	map_kpa=(map_v-.56)/.01725 if map_ok else backup
	iat_c=air.intercooler_out_temp_c if iat_ok else 35.
	ect_c=liquid.coolant_c if ect_ok else reference_c
	# Resistance in a sensor circuit gives a wrong but believable reading.
	if iat_ok and loom.has("iat"): iat_c=_celsius(iat_v)
	if ect_ok and loom.has("ect"): ect_c=_celsius(ect_v)


func _feedback(dt:float,rpm:float,road_mps:float,air:Air,liquid:Liquid,free:bool) -> void:
	# Typical adaptive cells from PL 14-23. Use vacuum bands for the turbo
	# transducer rather than the naturally aspirated MAP voltage row.
	var vacuum:=(air.baro-map_kpa)*.2953
	cell=0
	for band in [17.,13.,9.,5.,0.]:
		if vacuum<band: cell+=2
	if rpm>=1984.: cell+=1
	if tps<.018: cell=(12 if free else 13) if rpm<1300 else (14 if rpm<1984 else 15)
	ltft=trims[cell]
	if closed_loop:
		# A narrow-band controller hunts gently around stoichiometry.
		# Use hysteresis, not a continuous wide-band lambda error.
		if o2_front_v>=3.055: _trim_direction= -1.
		elif o2_front_v<=2.945: _trim_direction=1.
		stft=clampf(stft+dt*.078*_trim_direction,-.25,.25)
		if ect_c>=82 and run_s>=120:
			var learned:=clampf(ltft+stft*dt*.062,-.25,.25)
			stft=clampf((1.+stft)*(1.+ltft)/(1.+learned)-1.,-.25,.25)
			trims[cell]=learned
			ltft=learned
	idle_target=S.IDLE_RPM+clampf((70.-ect_c)*4.4,0.,420.)
	if tps<.02 and rpm<idle_target+260. and not forced.has("iac"):
		_iac_i=clampf(_iac_i+(idle_target-rpm)*dt*.024,-15.,26.)
		# On target the integrator settles at the opening a warm engine needs.
		if absf(idle_target-rpm)<12.: _iac_i*=exp(-dt*.15)
	# The bypass cannot disappear at the instant the idle switch drops
	# out. Let the plate take over gradually and leave overrun airflow.
	var bypass:=clampf(Air.IDLE_PORT_MM2+_iac_i+.032*(idle_target-rpm),4.5,64.)
	# PL 14-34. The IAC also acts as an off-idle dashpot. At high
	# altitude fewer grams cross a given opening. Meter enough air to
	# support coast-down through fuel resumption, instead of closing
	# the bypass as soon as the pedal returns. The floor of 17 kPa is logged.
	if tps<.14 and rpm>idle_target:
		var coast_kpa:=maxf(15.,air.baro*.172)
		var unit:=F.port(tip_kpa,coast_kpa,iat_c,iat_c,1.,.72)
		if unit>.005:
			var dashpot:=Air.swept_lps(rpm)*F.density(coast_kpa,iat_c)/unit
			bypass=maxf(bypass,minf(dashpot,64.))
	var idle_port:=lerpf(bypass,Air.IDLE_PORT_MM2,smoothstep(.0,.14,tps))
	idle_wanted=lerpf(idle_port,2.,smoothstep(.14,.37,tps))
	idle_area=forced.get("iac",idle_wanted)
	# PL 7-30, Radiator Fan Operation Chart with the A/C off. On at 97 °C
	# and off at 94 °C below 36 mph, on at 104 °C and off at 97 °C from
	# 44 mph. Off at wide-open throttle below 113 °C. The chart prints one
	# fan speed. The 7 °C step up to the high relay is an estimate.
	var fast:=road_blend(road_mps)
	var on_c:=97.+7.*fast
	if ect_v<.1 or ect_v>4.9 or ect_c>=113.: fan_stage=2
	elif tps>.9: fan_stage=0
	elif ect_c>=on_c+7.: fan_stage=2
	elif fan_stage==2 and ect_c>=on_c+3.: pass
	elif ect_c>=on_c: fan_stage=1
	elif ect_c<94.+3.*fast: fan_stage=0
	elif fan_stage==2: fan_stage=1
	if forced.has("fan"): fan_stage=forced.fan
	if not key: fan_stage=0
	fan_drive=1.0 if fan_stage==2 and fan_high_feedback else (.56 if fan_stage>0 and fan_low_feedback else 0.)
	if fan_stage>0: fan_drive=minf(fan_drive,loom.get("fan_drive",1.))


## Separate nominal engine. Its heat input follows the speed-density
## estimate and commanded mixture. No measured temperatures after the
## starting ECT, actual vapor/fuel flows or installed faults enter it.
func _predict_heat(dt:float,rpm:float,air:Air,liquid:Liquid) -> void:
	if not key: return
	_heat_s+=dt
	if not fuel_cut: _heat_fuel+=dt*air_estimate_gs/target_afr
	if _heat_s<.02: return
	_thermal.ambient_c=liquid.ambient_c
	_thermal.altitude_m=liquid.altitude_m
	_thermal.heater=liquid.heater
	_thermal.thermal_rate=liquid.thermal_rate
	_thermal.fuel_gs=_heat_fuel/_heat_s
	var expected_fan:=.56 if reference_c>97.+7.*road_blend(air.road_mps) else 0.
	_thermal.heat(_heat_s,rpm,air.road_mps,1.,expected_fan,{},0.)
	reference_c=_thermal.coolant_c
	_heat_fuel=0.
	_heat_s=0.


## PL 25, EVAP/Purge Solenoid. Average the 200 Hz drive over the
## substep. The flow target, delay and vapor correction are estimates.
func _purge(air:Air) -> void:
	purge_duty=0.
	purge_multiplier=1.
	if closed_loop and run_s>12. and ect_c>65. and map_kpa<air.baro:
		purge_duty=.28*smoothstep(12.,22.,run_s)*smoothstep(0.,18.,air.baro-map_kpa)
		var carrier:=F.port(air.baro,map_kpa,air.ambient_c,iat_c,purge_duty*Air.PURGE_MM2)
		var estimate:=maxf(0.,carrier)*.025
		purge_multiplier=1.-clampf(estimate*target_afr/maxf(.1,air_estimate_gs),0.,.08)
	purge_duty=forced.get("purge",purge_duty)
	air.purge_cmd=purge_duty if purge_feedback else 0.


func _boost_control(dt:float,rpm:float,air:Air,unloaded:bool) -> void:
	var tip_psi:=(tip_kpa-air.baro)/F.KPA_PSI
	var map_psi:=(map_kpa-air.baro)/F.KPA_PSI
	_pressure_rate+=((map_psi-_last_map)/dt-_pressure_rate)*(1.-exp(-dt*45.))
	_last_map=map_psi
	desired_boost=S.BOOST_TARGET_PSI_2004*smoothstep(.24,.93,tps)*smoothstep(1200,2200,rpm)
	if unloaded: desired_boost=0.
	if fail_safe: desired_boost=minf(4.,desired_boost)
	if desired_boost<.2:
		_boost_i=0.
		gate_cmd=1. if tip_psi>.5 or (unloaded and tps>.25) else 0.
	else:
		var error:=map_psi-desired_boost
		_boost_i=clampf(_boost_i+error*dt*.43,-.095,.65)
		var feed_forward:=.14+.48*(1.-exp(-maxf(0.,rpm-2200.)*.00058))
		var lead:=clampf(.035*_pressure_rate,-1.2,3.)
		gate_cmd=clampf(feed_forward+.16*(error+lead)+_boost_i,0,1)
	if pressure_blind:
		desired_boost=0.
		gate_cmd=1.
	var protection:=maxf(tip_psi,map_psi)
	# Powertrain diagnostics pp. 116-118: the solenoid rests with compressor
	# pressure on the actuator and vents it while the coil is on. The duty
	# leaves just the pressure that the wanted lift needs.
	gate_duty=0. if desired_boost<.2 else clampf(1.-Hoses.gate_need(gate_cmd)/maxf(.5,protection),0.,1.)
	gate_duty=forced.get("gate",gate_duty)
	air.gate_duty=gate_duty if gate_feedback else 0.
	air.tip_vent=forced.get("tip",0.)>.5 and tip_coil
	if protection>18.8: boost_cut=true
	elif protection<13.5: boost_cut=false
	air.gate_command=gate_cmd
	air.iac_mm2=idle_area


func command(dt:float,rpm:float,pedal:float,running:bool,free:bool,unloaded:bool,
		air:Air,liquid:Liquid,f:Dictionary) -> void:
	_read(dt,rpm,pedal,running,air,liquid,f)
	if rpm>=S.REDLINE_RPM: rev_cut=true
	elif rpm<=6100.: rev_cut=false
	if tps<.012 and rpm>2100 and ect_c>56. and map_kpa<air.baro*.29: decel_cut=true
	elif tps>.025 or rpm<1350. or map_kpa>air.baro*.50: decel_cut=false
	combustion_enabled=(running or starter_active) and asd and cam_sync and crank_sync and battery_v>8.5 and not loom.has("no_power")
	air_estimate_gs=Air.swept_lps(rpm)*F.density(map_kpa,iat_c)
	var rich:=tps>.79 or map_kpa>air.baro*1.05
	# PL 14-20 and 25-2. Coolant over 35 °F, the printed wait, and a sensor
	# at its 300 to 350 °C working temperature.
	var warmed:=ect_c>1.67 and run_s>=loop_wait(ect_c) and sensor_c>=325.
	closed_loop=running and combustion_enabled and not rich and not decel_cut and not rev_cut and warmed and o2_front_v>=2.402 and o2_front_v<=3.9902
	_feedback(dt,rpm,air.road_mps,air,liquid,free)
	_boost_control(dt,rpm,air,unloaded)
	fuel_cut=not combustion_enabled or rev_cut or boost_cut or decel_cut
	if fuel_cut: closed_loop=false
	var load:=clampf((map_kpa-air.baro)/(S.BOOST_TARGET_PSI_2004*F.KPA_PSI),0.,1.)
	_tip_in=maxf(_tip_in*exp(-dt*6.),clampf((tps-_last_tps)*3.,0.,.085))
	_last_tps=tps
	target_afr=lerpf(STOICH,11.25,load)
	if rich: target_afr=minf(target_afr,12.65)
	# Warm-up enrichment belongs to open loop. Feedback holds 14.7 to 1.
	if not closed_loop: target_afr*=1.-clampf((55.-ect_c)*.0027,0.,.18)
	dead_ms=clampf(.75+.135*(13.9-battery_v),.45,1.95)
	_purge(air)
	_predict_heat(dt,rpm,air,liquid)
	var trim:=purge_multiplier*(1.+ltft)*(1.+stft if closed_loop else 1.)*(1.+_tip_in)
	var expected_injector:=INJECTOR_GS*sqrt(maxf(.12,(Liquid.RAIL_KPA+air.baro-map_kpa)/Liquid.RAIL_KPA))
	var request:=air_estimate_gs*trim/target_afr/(4.*expected_injector)
	var period_ms:=120000./maxf(rpm,1.)
	pulse_ms=0. if fuel_cut else minf(period_ms,request*period_ms+dead_ms)
	duty=pulse_ms/period_ms
	var retard:=minf(14.,maxf(0.,iat_c-58.)*.14+maxf(0.,ect_c-105.)*.12)*load
	if f.has("octane"): retard+=9.*load
	if not knock_valid: retard=8.
	knock_retard=move_toward(knock_retard,retard,dt*(38. if retard>knock_retard else 2.2))
	advance_deg=lerpf(part_spark(rpm,map_kpa),12.,load)-knock_retard
	if starter_active: advance_deg=CRANK_ADVANCE
	if not key: mode="Key off"
	elif not running: mode="Cranking" if rpm>0 else "Key on"
	elif not combustion_enabled: mode="No sync"
	elif boost_cut: mode="Boost cut"
	elif rev_cut: mode="Rev limit"
	elif decel_cut: mode="Decel cut"
	elif fail_safe: mode="Fallback"
	elif rich: mode="Power enrich"
	elif closed_loop: mode="Closed loop"
	else: mode="Open loop"


## NGC uses a pair of narrow-band oxygen sensors. The two transport lags
## represent gas transit and catalyst oxygen storage. Lambda is hidden from
## the trim controller, which sees only the biased upstream switch voltage.
func oxygen(dt:float,lambda:float,miss_fraction:float,egt:float,f:Dictionary) -> void:
	var target:=clampf(egt*.85+215.,420.,870.) if asd else 25.
	sensor_c+=(target-sensor_c)*(1.-exp(-dt*(.08 if asd else .022)))
	_transport+=(clampf(lambda,.45,2.)-_transport)*(1.-exp(-dt*10.))
	var oxygen_excess:=_transport-1.+.22*miss_fraction
	var front:=.49-.408*tanh(oxygen_excess*210.) if sensor_c>=315. else .45
	_front_signal+=(front-_front_signal)*(1.-exp(-dt*8.5))
	var rear:=_front_signal if f.has("cat") else .58+.43*(_front_signal-.49)
	_rear_signal+=(rear-_rear_signal)*(1.-exp(-dt*(11. if f.has("cat") else .6)))
