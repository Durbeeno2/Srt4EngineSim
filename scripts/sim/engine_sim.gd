## Simulation core: owns one EngineState, advances rpm / crank / turbo and fills every state field
## from EngineSpecs. The per-frame logic lives in tick(dt) so tests can run it without a scene.
class_name EngineSim
extends Node

const EngineSpecs := preload("res://scripts/engine_specs.gd")
const EngineState := preload("res://scripts/engine_state.gd")
const Kinematics := preload("res://scripts/sim/kinematics.gd")
const Turbo := preload("res://scripts/sim/turbo_model.gd")

## Full-throttle torque curve (SPEC "Output"): rpm -> lb-ft at the crank.
const TORQUE_TABLE := {
	1000.0: 110.0, 1500.0: 140.0, 2000.0: 215.0, 2200.0: 250.0, 3000.0: 250.0,
	4400.0: 250.0, 5000.0: 240.0, 5300.0: 228.0, 6000.0: 190.0, 6240.0: 175.0,
}

const F = preload("res://scripts/sim/fluid_network.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")
const PCM = preload("res://scripts/sim/engine_controller.gd")
const Combustion = preload("res://scripts/sim/combustion.gd")
const Diagnostics = preload("res://scripts/sim/diagnostics.gd")
const Cases = preload("res://scripts/sim/fault_cases.gd")
const MAX_STEP := 1./240.
const RPM_KEYS := [1000.,1500.,2000.,2200.,3000.,4400.,5000.,5300.,6000.,6240.]

var state: EngineState = EngineState.new()
var turbo := Turbo.new()
var liquid := Liquid.new()
var pcm := PCM.new()
var burn := Combustion.new()
var obd := Diagnostics.new()
var recorder:=preload("res://scripts/sim/run_recorder.gd").new()
var dyno:=preload("res://scripts/sim/brake_dyno.gd").new()
var wiring:=preload("res://scripts/circuits/wiring.gd").new()
var actuators:=preload("res://scripts/sim/actuators.gd").new()
var time_rate:=1.0
var faults:Dictionary={}
var hoses:Dictionary={} # small hoses out of order, from the 3D model
const HoseLines = preload("res://scripts/sim/hose_lines.gd")
var throttle := 0.0
var slowmo := 1.0  ## Scales animation, not flow or OBD clocks.
var paused := false
var running := true
var loaded := false  ## Main app uses T850. Off-tree fixtures use the speed-controlled stand.
var trip_miles := 0.0
var elapsed := 0.0
var bench_rpm := 0.0
var bench_mph := 0.0
var reason := ""
var cranking := false
var _crank_secs := 0.0
var _start_delay:=.32
var _no_work := 0.0
var _crank := 0.0


func road_speed_mph() -> float:
	return absf(state.drive.speed)*2.23694 if loaded else 0.0


func air_speed_mph() -> float:
	return bench_mph if bench_rpm>0. else road_speed_mph()


func set_fault(id:String,enable:bool) -> bool:
	return Cases.select(faults,id,enable)


func repair_all() -> void:
	faults.clear()
	hoses.clear()
	if not wiring.hands.case_on: wiring.repair()


## Everything that is out of order: workshop cases, hoses and wiring.
func fault_count() -> int:
	return faults.size()+hoses.size()+wiring.faults.size()


## Pull a small hose off, pinch it shut or put it right. See hose_lines.gd.
func set_hose(id:String,how:String) -> void:
	if how: hoses[id]=how
	else:
		hoses.erase(id)
		for item in HoseLines.CASES:
			if HoseLines.CASES[item][0]==id: faults.erase(item)


func clear_codes() -> void:
	obd.clear(liquid.coolant_c)
	pcm.clear_trims()
	state.mil=false


func key_off() -> void:
	if pcm.key: obd.finish_trip()
	_stationary()
	reason=""
	pcm.key=false
	pcm.asd=false
	pcm.pump_relay=false
	pcm.closed_loop=false
	pcm.fuel_cut=true
	pcm.mode="Key off"
	pcm.stft=0.
	pcm.pulse_ms=0.
	pcm.duty=0.
	running=false
	cranking=false
	state.rpm=0.
	throttle=0.
	state.running=false
	state.torque_lbft=0.
	state.power_hp=0.
	_sync()


func _stationary() -> void:
	dyno.cancel(self)
	bench_rpm=0.
	bench_mph=0.
	pcm.starter_active=false
	pcm.crank_sync=false
	pcm.cam_sync=false
	pcm.combustion_enabled=false
	pcm.fuel_cut=true
	pcm.closed_loop=false
	pcm.duty=0.
	pcm.pulse_ms=0.
	liquid.at_rest()
	pcm.purge_duty=0.
	pcm.purge_multiplier=1.
	turbo.purge_cmd=0.
	turbo.purge_air_gs=0.
	turbo.purge_suction_gs=0.
	turbo.purge_tee_gs=0.
	turbo.ejector_gs=0.
	turbo.blowby_gs=0.
	turbo.cylinder_gs=0.
	turbo.fuel_gs=0.
	turbo.combustion_fraction=0.
	burn.fuel_mg.fill(0.)
	burn.fuel_gs.fill(0.)
	burn.firing_cyl= -1
	burn.fuel_mask=0
	burn.spark_mask=0
	burn.burn_mask=0
	burn.work=0.
	burn.burn_fraction=0.
	burn.afr=0.


func key_on() -> void:
	if pcm.key: return
	pcm.begin(liquid.coolant_c>65.,liquid.coolant_c)
	pcm.mode="Key on"
	pcm.closed_loop=false
	obd.key_on(liquid.coolant_c)
	_no_work=0.
	reason=""
	_sync()


func request_start(starter:=false) -> bool:
	if loaded and state.drive.gear!=0 and (state.drive.pedal<.95 or state.drive.clutch<.9):
		state.drive.warn("Clutch in to start")
		return false
	key_on()
	if pcm.battery_soc<=.02:
		reason="Battery discharged"
		return false
	if not wiring.can_crank(self):
		reason="Starter does not engage"
		return false
	state.drive.stalled=false
	_no_work=0.
	_crank_secs=0.
	reason=""
	_start_delay=.32 if starter else .22
	cranking=true
	running=false
	pcm.starter_active=true
	state.rpm=235.
	_sync()
	return true


## Rigs operate only at rest in neutral. The road-speed signal and air
## stream in this mode are imposed dynamometer inputs, not axle motion.
func set_bench(rpm:float,pedal:float,mph:=0.) -> bool:
	if rpm>0. and loaded and (state.drive.gear!=0 or state.drive.target!=0 or absf(state.drive.speed)>.1):
		reason="Stop and select neutral first"
		return false
	bench_rpm=clampf(rpm,750.,6200.) if rpm>0. else 0.
	bench_mph=clampf(mph,0.,100.) if rpm>0. else 0.
	throttle=clampf(pedal,0.,1.)
	reason=""
	return true


## Start a controlled warm or cold soak without erasing learned trims,
## stored DTCs or installed faults. Fuel level stays at its actual value.
func soak(warm:bool) -> bool:
	if loaded and (state.drive.gear!=0 or state.drive.target!=0 or absf(state.drive.speed)>.1):
		reason="Stop and select neutral first"
		return false
	key_off()
	liquid.reset(warm)
	turbo.reset(liquid.ambient_c,F.ambient(liquid.altitude_m),warm)
	key_on()
	return request_start(true)


func _process(delta:float) -> void:
	if not paused:
		var dt:=delta*time_rate
		tick(dt)
		trip_miles+=road_speed_mph()*dt/3600.


func step_crank(deg:float) -> void:
	_crank+=deg
	if state.drive.clutch<.16:
		state.drive.input_angle+=deg_to_rad(deg)
		if state.drive.gear!=0:
			state.drive.carrier_angle+=deg_to_rad(deg)/(state.drive.FINAL*state.drive.ratio(state.drive.gear))
	_sync()


## Bound the gas and controller integration steps even on a slow phone.
## No elapsed time is silently discarded during a coarse frame.
func tick(dt:float) -> void:
	if dt<=0. or not is_finite(dt): return
	throttle=clampf(throttle,0.,1.)
	turbo.ambient_c=liquid.ambient_c
	turbo.baro=F.ambient(liquid.altitude_m)
	var n:=ceili(dt/MAX_STEP)
	var h:=dt/n
	for i in n:
		_advance(h)
		if dyno.active: dyno.advance(h,self)
		recorder.sample(h,self)
	_sync()


func _advance(h:float) -> void:
	elapsed+=h
	var d:=state.drive
	if bench_rpm>0 and (d.gear!=0 or d.target!=0):
		set_bench(0.,0.)
	var free:=d.gear==0 or d.clutch>.80
	var unloaded:=loaded and free and bench_rpm<=0.
	if not running and not cranking: state.rpm=0.
	var rpm:=state.rpm
	turbo.road_mps=air_speed_mph()*.44704
	wiring.advance(h,self)
	actuators.step(h,self)
	pcm.command(h,rpm,throttle,running,free,unloaded,turbo,liquid,faults)
	if wiring.stale(self): wiring.solve(self)
	turbo.hoses=HoseLines.state(hoses,faults)
	turbo.step(h,rpm,throttle,faults)
	burn.step(h,rpm,pcm,turbo,liquid,faults)
	liquid.heat(h,rpm,turbo.road_mps,burn.burn_fraction,pcm.fan_drive,faults,slowmo)
	obd.sample(h,rpm,air_speed_mph(),running,pcm,turbo,liquid,burn)
	_output(rpm)
	if cranking:
		_crank_secs+=h
		_crank+=rpm*6.*h*slowmo
		if _crank_secs>=_start_delay and burn.burn_mask and pcm.battery_v>9. and liquid.rail_kpa>145. and pcm.pump_feedback and liquid.tank_l>0.:
			pcm.starter_active=false
			state.rpm=pcm.idle_target
			running=true
			cranking=false
		elif _crank_secs>=3.:
			_stop("Cranks without starting")
		return
	if not running:
		if loaded: d.advance(h,0,0,0,false,slowmo)
		return
	# A test stand can supply load, never combustion. A failed supply,
	# missing reference signal or complete ignition failure still stops it.
	if burn.work<=.02 and not (pcm.rev_cut or pcm.decel_cut or pcm.boost_cut):
		_no_work+=h
	else: _no_work=0.
	if _no_work>.40 or liquid.metal_c>172. or liquid.coolant_c>132.:
		_stop("No combustion" if _no_work>.40 else "Thermal test limit")
		return
	if loaded and bench_rpm<=0:
		# T850 owns inertial speed, including clutch drag, stalls and
		# tire forces. Its neutral governor models unmeasured idle torque.
		var idle_correction:=0.
		if free and throttle<.02:
			var excess:=maxf(0.,turbo.vacuum_leak_gs+turbo.pcv_gs-3.47)
			var target:=_idle_speed(excess)
			var omega:=rpm*d.RAD
			# Correct the target of the governor, not just its input torque.
			# The stock controller closes its bypass at excess idle speed.
			var base:=clampf((EngineSpecs.IDLE_RPM*d.RAD-omega)*3.8+14.6,0.,80.)
			idle_correction=clampf((target*d.RAD-omega)*3.8+14.6,0.,80.)-base
		var torque:=state.torque_lbft*1.35582+idle_correction
		state.rpm=d.advance(h,rpm,throttle,torque,true,slowmo)
		_crank+=rad_to_deg(d.crank_delta)
		if d.stalled: _stop("Clutch stall")
	else:
		# Speed-controlled brake stand, including the original bench tests.
		var excess:=maxf(0.,turbo.vacuum_leak_gs+turbo.pcv_gs-3.47)
		var target:=bench_rpm if bench_rpm>0. else lerpf(_idle_speed(excess),6200.,throttle)
		var tau:=.13 if bench_rpm>0. else (.26 if target>rpm else .4)
		state.rpm+=(target-rpm)*(1.-exp(-h/tau))
		var delta:=state.rpm*6.*h*slowmo
		_crank+=delta
		d.input_w=state.rpm*d.RAD
		d.input_angle+=deg_to_rad(delta)


func _idle_speed(excess:float) -> float:
	# A commanded pintle position cannot restore speed if the passage
	# is obstructed or jammed wide open. Use actual bypass area.
	var error:=turbo.idle_actual_mm2-pcm.idle_wanted
	var offset:=clampf(error*10.5,-265.,610.)
	return pcm.idle_target+offset+excess*117.-burn.missed_fraction*105.


func _stop(message:String) -> void:
	_stationary()
	reason=message
	running=false
	cranking=false
	throttle=0.
	state.rpm=0.
	state.torque_lbft=0.
	state.power_hp=0.
	state.drive.stalled=true


## The full-load table is an envelope. Cylinder charge relative to a
## warmed loaded engine, not the throttle angle, sets available torque.
func _output(rpm:float) -> void:
	var ref_map:=F.SEA+EngineSpecs.BOOST_TARGET_PSI_2004*F.KPA_PSI*smoothstep(1200.,2400.,rpm)
	# Reference density of the stand at nominal sea level with a hot
	# stationary charge cooler, approximately 51 °C at full flow.
	var charge:=turbo.manifold.kpa()*324.15/(turbo.manifold.c+273.15)
	var fraction:=clampf((charge-38.)/(ref_map-38.),0.,1.)
	# Closed-throttle work is absorbed by pumping losses and idle accessories.
	var load:=fraction*smoothstep(0.,.11,throttle)
	if faults.has("restriction"): load*=clampf(1.-turbo.exhaust.kpa()/1150.,.4,1.)
	state.torque_lbft=_torque_at(rpm)*load*burn.work if running else 0.
	state.power_hp=state.torque_lbft*rpm/5252.


func _sync() -> void:
	var s:=state
	s.running=running
	s.key_on=pcm.key
	s.cranking=cranking
	s.closed_loop=pcm.closed_loop
	s.mil=pcm.key and obd.illuminated
	s.fuel_cut=pcm.fuel_cut or not (running or cranking)
	s.throttle=throttle
	s.throttle_plate_deg=throttle*90.
	s.turbo_rpm=turbo.turbo_rpm
	s.boost_psi=turbo.boost_psi
	s.wastegate_open=turbo.wastegate_open
	s.bypass_open=turbo.bypass_open
	s.intake_air_temp_c=turbo.intake_air_temp_c
	s.intercooler_out_temp_c=turbo.intercooler_out_temp_c
	s.exhaust_gas_temp_c=turbo.exhaust_gas_temp_c
	s.mass_airflow_gs=turbo.cylinder_gs
	s.manifold_kpa=turbo.manifold.kpa()
	s.charge_kpa=turbo.charge.kpa()
	s.baro_kpa=turbo.baro
	s.throttle_gs=turbo.throttle_gs
	s.pcv_flow=turbo.pcv_gs
	s.coolant_c=liquid.coolant_c
	s.coolant_lpm=liquid.coolant_lpm
	s.oil_kpa=liquid.oil_kpa
	s.oil_lpm=liquid.oil_pump_lpm-liquid.relief_lpm
	s.fan_angle=liquid.fan_angle
	s.fan_fraction=liquid.fan
	s.thermostat=liquid.thermostat
	s.fuel_fraction=liquid.tank_l/Liquid.FUEL_L
	s.fuel_gs=liquid.fuel_gs
	s.afr=burn.afr
	s.ignition_advance_deg=pcm.advance_deg
	s.burn_mask=burn.burn_mask if running or cranking else 0
	s.spark_mask=burn.spark_mask if running or cranking else 0
	for c in 4: s.sealing[c]=burn.compression[c]
	s.fuel_mask=burn.fuel_mask if running or cranking else 0
	s.crank_cycles=floori(_crank/720.)
	s.crank_deg=fposmod(_crank,720.)
	for c in 4:
		var a:=Kinematics.local_angle(s.crank_deg,c)
		s.piston_mm[c]=Kinematics.piston_mm(a)
		s.rod_angle_deg[c]=Kinematics.rod_angle_deg(a)
		s.stroke_phase[c]=Kinematics.phase_name(a)
		s.intake_lift_mm[c]=Kinematics.intake_lift_mm(a)
		s.exhaust_lift_mm[c]=Kinematics.exhaust_lift_mm(a)
		s.combustion[c]=Kinematics.combustion(a) if s.burn_mask&(1<<c) else 0.
		s.spark[c]=Kinematics.spark(a,s.ignition_advance_deg) if s.spark_mask&(1<<c) else 0.
	s.intake_cam_deg=fposmod(s.crank_deg*.5,360.)
	s.exhaust_cam_deg=s.intake_cam_deg


static func _torque_at(rpm:float) -> float:
	var prev:float=RPM_KEYS[0]
	for k:float in RPM_KEYS:
		if rpm<=k:
			if k==prev: return TORQUE_TABLE[prev]
			return lerpf(TORQUE_TABLE[prev],TORQUE_TABLE[k],(rpm-prev)/(k-prev))
		prev=k
	return TORQUE_TABLE[prev]
