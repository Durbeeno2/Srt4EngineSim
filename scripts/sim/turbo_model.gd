## EDV air path, continuous-time control volumes upstream and downstream of
## the cable throttle, exhaust receiver and turbine shaft. The TD04LR-16GK
## scroll is nominally 6 cm². No manufacturer efficiency or flow map is
## implied by the speed line and fitted discharge factors.
class_name TurboModel
extends RefCounted

const S = preload("res://scripts/engine_specs.gd")
const F = preload("res://scripts/sim/fluid_network.gd")
const Hoses = preload("res://scripts/sim/hose_lines.gd")
const BORE_AREA := PI*S.THROTTLE_BODY_D*S.THROTTLE_BODY_D*.25
const BOOST_TARGET_PSI := S.BOOST_TARGET_PSI_2004
const IDLE_VACUUM_PSI := -10.05 # 32 kPa, two logs show 31 and 33
const ROTOR_ENERGY_J := 3100.0  # fitted 1/2 J omega_max², about 1.6e-5 kg m²
## Isentropic head over tip speed squared, fitted. With the 56 mm wheel it
## reaches MHI's 2.9 pressure ratio near 170,000 rpm. The smaller TD04
## wheels need their full 190,000 rpm for that.
const HEAD := .43
const TIP_MS := PI*S.COMPRESSOR_WHEEL_EXDUCER*.001*S.TURBO_MAX_RPM/60.
const IDLE_PORT_MM2 := 19.7
const PURGE_MM2 := 5.2 # estimated proportional purge orifice
var purge_cmd:=0.
var purge_air_gs:=0.
var purge_tee_gs:=0.
var purge_suction_gs:=0.
var ejector_gs:=0.
var idle_actual_mm2:=IDLE_PORT_MM2
const MAX_H := 1.0/480.0

var baro := F.SEA
var ambient_c := 25.0
var road_mps := 0.0
var iac_mm2 := IDLE_PORT_MM2
var gate_command := 0.0
var combustion_fraction := 1.0
var fuel_gs := 0.0
var charge := F.Volume.new(6.2,F.SEA,25.0)
var manifold := F.Volume.new(3.1,F.SEA+IDLE_VACUUM_PSI*F.KPA_PSI,32.0)
var crankcase:=F.Volume.new(4.9,F.SEA,78.)
var exhaust := F.Volume.new(1.8,F.SEA,350.0)
var turbo_rpm := 0.0
var rotor_j := 0.0
var turbine_kw := 0.0
var compressor_kw := 0.0
var boost_psi := IDLE_VACUUM_PSI
var wastegate_open := 0.0
var bypass_open := 0.0
var intake_air_temp_c := 25.0   # compressor outlet
var intercooler_out_temp_c := 25.0
var exhaust_gas_temp_c := 350.0
var compressor_gs := 0.0
var throttle_gs := 0.0
var cylinder_gs := 0.0
var exhaust_in_gs := 0.0
var turbine_gs := 0.0
var gate_gs := 0.0
var recirc_gs := 0.0
var charge_leak_gs := 0.0
var vacuum_leak_gs := 0.0
var pcv_gs:=0.   # cover to intake, negative if a stuck valve passes boost
var breather_gs:=0. # fresh duct to cover
var blowby_gs:=0.
## Small hoses out of order: id -> "off" or "pinched", see hose_lines.gd.
var hoses:Dictionary={}
var gate_duty:=0. # wastegate solenoid on time, 0 leaves the actuator on compressor pressure
var tip_vent:=false # TIP solenoid on, the sensor reads outside air
var booster_kpa:=F.SEA
var residual_g := 0.0
var _bypass_latch := 0.0


func reset(ambient:=25.0,pressure:=F.SEA,warm:=true) -> void:
	ambient_c=ambient
	baro=pressure
	boost_psi=IDLE_VACUUM_PSI*baro/F.SEA
	charge.fill(baro,ambient_c)
	manifold.fill(baro+boost_psi*F.KPA_PSI,ambient_c+(7.0 if warm else 0.0))
	exhaust_gas_temp_c=350.0 if warm else ambient_c
	exhaust.fill(baro,exhaust_gas_temp_c)
	crankcase.fill(baro,78. if warm else ambient)
	pcv_gs=0.
	breather_gs=0.
	blowby_gs=0.
	wastegate_open=0.0
	gate_command=0.0
	_bypass_latch=0.0
	bypass_open=0.0
	rotor_j=0.0
	turbo_rpm=0.0
	intake_air_temp_c=ambient_c
	intercooler_out_temp_c=ambient_c
	combustion_fraction=1.0
	fuel_gs=0.0
	compressor_gs=0.0
	throttle_gs=0.0
	cylinder_gs=0.0
	exhaust_in_gs=0.0
	turbine_gs=0.0
	gate_gs=0.0
	recirc_gs=0.0
	charge_leak_gs=0.0
	vacuum_leak_gs=0.0
	turbine_kw=0.0
	compressor_kw=0.0
	iac_mm2=IDLE_PORT_MM2
	purge_cmd=0.
	purge_air_gs=0.
	purge_tee_gs=0.
	purge_suction_gs=0.
	ejector_gs=0.
	idle_actual_mm2=iac_mm2
	residual_g=0.0
	gate_duty=0.
	tip_vent=false
	booster_kpa=baro


## Pressure over the wastegate diaphragm, gauge. The solenoid passes compressor
## pressure at rest and vents the actuator while its coil is on.
func actuator_kpa() -> float:
	if hoses.has("WastegateSupply") or hoses.has("WastegateSignal"): return 0.
	return maxf(0.,charge.kpa()-baro)*(1.-gate_duty)


## Pressure at the TIP sensor. At rest its solenoid connects the cold pipe.
func tip_port_kpa() -> float:
	if hoses.has("TIPSupply") or hoses.has("TIPSignal") or tip_vent: return baro
	return charge.kpa()


## The surge valve is held shut by compressor pressure and opened by manifold
## vacuum. Without a signal only its spring is left.
func _surge_lift(energized:bool) -> float:
	var signal_line:String=hoses.get("SurgeSignal","")
	if signal_line=="pinched": return 0.
	var fed:bool=not hoses.has("SurgeSupply") and not hoses.has("EjectorFeed")
	var drawn:bool=not hoses.has("SurgeReference") and not hoses.has("PurgeReference")
	if signal_line!="off":
		if energized and drawn: return 1.
		if not energized and fed: return 0.
	return smoothstep(Hoses.SPRING.x,Hoses.SPRING.y,(charge.kpa()-baro)/F.KPA_PSI)


## Open bores on the compressor side, mm². A solenoid at rest also connects
## the hose to its valve.
func _charge_loss() -> float:
	var area:=0.
	for id in hoses:
		if hoses[id]!="off": continue
		var line:Array=Hoses.LINES[id]
		if line[4]==Hoses.CHARGE: area+=line[3]
		elif id=="WastegateSignal" and not hoses.has("WastegateSupply"): area+=line[3]*(1.-gate_duty)
		elif id=="TIPSignal" and not hoses.has("TIPSupply") and not tip_vent: area+=line[3]
		elif id=="SurgeSignal" and not hoses.has("SurgeSupply") and _bypass_latch<=0.: area+=line[3]
	return area


func _manifold_loss() -> float:
	var area:=0.
	for id in hoses:
		if hoses[id]!="off": continue
		var line:Array=Hoses.LINES[id]
		if line[4]==Hoses.MANIFOLD:
			if id=="SurgeReference" and hoses.has("PurgeReference") or id=="BoosterB" and hoses.has("BoosterA"): continue
			area+=line[3]
		# Past the check valve air can only flow in.
		elif id=="PurgeTrunk" and not hoses.has("PurgeReference") and manifold.kpa()<baro: area+=line[3]
	return area


## What a gauge shows at the end of a hose, kPa over the outside air.
func gauge_kpa(id:String) -> float:
	var off:bool=hoses.get(id,"")=="off"
	if off: return 0.
	match id:
		"WastegateSignal": return actuator_kpa()
		"TIPSignal": return tip_port_kpa()-baro
		"SurgeSignal":
			if _bypass_latch>0.: return manifold.kpa()-baro if not hoses.has("SurgeReference") and not hoses.has("PurgeReference") else 0.
			return charge.kpa()-baro if not hoses.has("SurgeSupply") and not hoses.has("EjectorFeed") else 0.
		"SurgeReference": return manifold.kpa()-baro if not hoses.has("PurgeReference") else 0.
		"PurgeTrunk":
			var jet:=-minf(25.,maxf(0.,charge.kpa()-baro)*.33) if not hoses.has("EjectorFeed") and not hoses.has("EjectorReturn") else 0.
			return minf(manifold.kpa()-baro if not hoses.has("PurgeReference") else 0.,jet)
		"EjectorReturn": return 0.
		"BoosterB": return booster_kpa-baro
		"Breather": return crankcase.kpa()-baro
		"SurgeSupply": return charge.kpa()-baro if not hoses.has("EjectorFeed") else 0.
	return (manifold.kpa() if Hoses.LINES[id][4]==Hoses.MANIFOLD else charge.kpa())-baro


## Euler's relation for a radial wheel. Head rises with tip speed squared,
## and the pressure ratio follows from the isentropic exponent.
static func ratio_at(energy:float,inlet_k:float) -> float:
	return pow(1.+HEAD*TIP_MS*TIP_MS*energy/(ROTOR_ENERGY_J*1005.*inlet_k),F.GAMMA/(F.GAMMA-1.))


## Four-stroke swept volume per second, with a fitted trapping efficiency.
## Convert cc to litres and revolutions/min to intake cycles/s.
static func swept_lps(rpm:float) -> float:
	var ve := .70 + .24*smoothstep(400,2900,rpm) - .12*smoothstep(4500,6500,rpm)
	return S.DISPLACEMENT_CC*.001*maxf(0.0,rpm)/120.0*ve


func _exchange(dt:float,rpm:float,throttle:float,faults:Dictionary) -> void:
	# First displace the charge in the manifold. Fuel is injected at the ports.
	cylinder_gs=manifold.take(swept_lps(rpm)*dt*manifold.g/manifold.litres)/dt
	# The bypass discharges to the compressor inlet, not straight to manifold.
	if throttle<.2 and boost_psi>1.0: _bypass_latch=.13
	_bypass_latch=maxf(0.0,_bypass_latch-dt)
	var bypass := _surge_lift(_bypass_latch>0.0 and not faults.has("bypass"))
	bypass_open=move_toward(bypass_open,bypass,dt*(27.0 if bypass>bypass_open else 3.2))
	var vent_area := 615.0*bypass_open
	if vent_area>0.0:
		var request:=maxf(0.0,F.port(charge.kpa(),baro,charge.c,ambient_c,vent_area))
		recirc_gs=charge.take(F.transfer(request*dt,charge.kpa()-baro,charge.compliance()))/dt
	else: recirc_gs=0.0
	var burst:=(385. if faults.has("boost_leak") else 0.)+_charge_loss()
	charge_leak_gs=-_leak(charge,dt,burst) if burst>0. else 0.
	var drawn:=(53. if faults.has("vacuum") else 0.)+_manifold_loss()
	vacuum_leak_gs=_leak(manifold,dt,drawn) if drawn>0. else 0.
	booster_kpa+=(baro-booster_kpa)*(1.-exp(-dt*(4. if hoses.has("BoosterB") and hoses.BoosterB=="off" else .0004)))
	if not hoses.has("BoosterA") and not hoses.has("BoosterB"): booster_kpa=minf(booster_kpa,manifold.kpa())
	_purge(dt,faults)
	# Finite flow area gives a drooping speed line. A stopped wheel can still
	# pass induction air.
	var loss:=(.54 if faults.has("filter") else .012)*pow(cylinder_gs/200.0,2)
	var inlet:=baro/(1.0+loss)
	_ventilation(dt,rpm,inlet,faults)
	var pr:=ratio_at(rotor_j,ambient_c+273.15)
	var discharge:=pr*inlet
	var heat_rise:=(ambient_c+273.15)*(pow(pr,(F.GAMMA-1)/F.GAMMA)-1.0)/.805
	intake_air_temp_c=ambient_c+heat_rise
	var effectiveness:=.70+.18*smoothstep(0,24,road_mps)
	if faults.has("intercooler"): effectiveness=.09
	var outlet:=ambient_c+heat_rise*(1.0-effectiveness)
	# Predictor for the next throttle draw. Evaluate both restrictions at
	# the same time level to avoid a timestep-sized pressure drop in series.
	var draw:=maxf(0.,throttle_gs)*dt*charge.compliance()
	var predicted:=maxf(.5,charge.kpa()-draw)
	var incoming:=maxf(0.0,F.port(discharge,predicted,outlet,charge.c,1820.0,.80))
	var admitted:=F.transfer(incoming*dt,discharge-predicted,charge.entry_slope(outlet))
	compressor_gs=admitted/dt
	charge.add(admitted,outlet)
	# Effective butterfly area, parallel idle bypass and a small edge clearance.
	var opening:=1.0-cos(throttle*PI*.5)
	idle_actual_mm2=8.0 if faults.has("iac_shut") else (68. if faults.has("iac_open") else iac_mm2)
	var area:=BORE_AREA*opening+idle_actual_mm2*(1.0-opening)+2.1
	var dm:=F.port(charge.kpa(),manifold.kpa(),charge.c,manifold.c,area,.72)*dt
	throttle_gs=F.exchange(charge,manifold,dm)/dt
	charge.c+=(ambient_c-charge.c)*(1.0-exp(-dt*(.12+road_mps*.015)))
	intercooler_out_temp_c=charge.c
	manifold.c+=(ambient_c+(8.0 if rpm>0 else 0.0)-manifold.c)*(1.0-exp(-dt*.28))
	compressor_kw=compressor_gs*1.005*heat_rise*.001
	boost_psi=(manifold.kpa()-baro)/F.KPA_PSI


## VIN S Fig. 27 and purge.gd. Two check valves select manifold
## vacuum or the jet fed from the compressor. Ejector drive gas returns
## upstream of the compressor, outside these control volumes. The given
## compressor intake already includes the carrier via that return.
func _purge(dt:float,faults:Dictionary) -> void:
	var aperture:=1. if faults.has("purge_open") else purge_cmd
	var jet:=maxf(0.,F.port(charge.kpa(),baro,charge.c,ambient_c,1.9))
	ejector_gs=charge.take(F.transfer(jet*dt,charge.kpa()-baro,charge.compliance()))/dt
	purge_tee_gs=0.
	purge_suction_gs=0.
	if hoses.has("PurgeTrunk"): aperture=0.
	if aperture>0.:
		# The jet's vacuum and entrainment limit are estimates. Never
		# force charge backwards through the manifold check.
		var suction:=baro-minf(25.,maxf(0.,charge.kpa()-baro)*.33)
		if hoses.has("EjectorFeed") or hoses.get("EjectorReturn","")=="pinched": suction=baro
		if manifold.kpa()<suction and not hoses.has("PurgeReference"):
			purge_tee_gs=_leak(manifold,dt,PURGE_MM2*aperture)
		elif suction<baro:
			purge_suction_gs=minf(.44*ejector_gs,F.port(baro,suction,ambient_c,ambient_c,PURGE_MM2*aperture))
	purge_air_gs=purge_tee_gs+purge_suction_gs


## PL 25-16 Figs. 7–9. High vacuum limits vapour flow, moderate
## vacuum opens the metering annulus, boost closes the plunger.
## The clean-air connection can carry blow-by out of the cover under
## load. Orifice areas and blow-by fraction are approximate.
func _ventilation(dt:float,rpm:float,inlet:float,faults:Dictionary) -> void:
	blowby_gs=cylinder_gs*.004*combustion_fraction
	crankcase.add(blowby_gs*dt,130.)
	var dp:=crankcase.kpa()-manifold.kpa()
	var area:=lerpf(3.8,1.45,smoothstep(18.,58.,dp))*smoothstep(0.,3.,dp)
	var fallen:bool=hoses.get("PCVHose","")=="off"
	if rpm<=0. or faults.has("pcv_blocked") or hoses.get("PCVHose","")=="pinched" or fallen: area=0.
	elif faults.has("pcv_open"): area=12.6
	var rate:=F.port(crankcase.kpa(),manifold.kpa(),crankcase.c,manifold.c,area)
	pcv_gs=F.exchange(crankcase,manifold,rate*dt)/dt
	# A loose PCV hose leaves the valve open to the engine bay.
	var vent:=51. if hoses.get("Breather","")!="pinched" else .4
	breather_gs=_boundary(crankcase,dt,vent+(3.8 if fallen else 0.),baro if hoses.get("Breather","")=="off" else inlet)


func _leak(cell:F.Volume,dt:float,area:float) -> float:
	return _boundary(cell,dt,area,baro)


func _boundary(cell:F.Volume,dt:float,area:float,pressure:float) -> float:
	var dm:=F.port(pressure,cell.kpa(),ambient_c,cell.c,area)*dt
	dm=F.transfer(dm,pressure-cell.kpa(),cell.entry_slope(ambient_c) if dm>0 else cell.compliance())
	if dm<0: return -cell.take(-dm)/dt
	cell.add(dm,ambient_c)
	return dm/dt


func _turbine(dt:float,rpm:float,faults:Dictionary) -> void:
	var target:=Hoses.gate_lift(actuator_kpa()/F.KPA_PSI)
	if faults.has("wastegate"): target=0.0
	elif faults.has("gate_open"): target=1.0
	wastegate_open+=(target-wastegate_open)*(1.0-exp(-dt*25.0))
	var load:=clampf((manifold.kpa()-35.)/165.,0.,1.)
	var target_c:=ambient_c
	if rpm>0:
		target_c+=95.+(230.+510.*load)*combustion_fraction
	exhaust_gas_temp_c+=(target_c-exhaust_gas_temp_c)*(1.0-exp(-dt*(1.6 if rpm>0 else .04)))
	exhaust_in_gs=cylinder_gs-blowby_gs+fuel_gs
	exhaust.add(exhaust_in_gs*dt,exhaust_gas_temp_c)
	var gate_area:=wastegate_open*855.
	var back:=baro+(.0002 if not faults.has("restriction") else .0035)*exhaust_in_gs*exhaust_in_gs
	var p:=exhaust.kpa()
	# Substep mean turbine inlet pressure. Outflow cannot drain the scroll
	# below exhaust back pressure, even immediately after fuel cut.
	var area:=600.+gate_area
	var mdot:=maxf(0.,F.port(p,back,exhaust.c,ambient_c,area,.73))
	var removed:=exhaust.take(F.transfer(mdot*dt,p-back,exhaust.compliance()))
	var ratio:=minf(1.,back/maxf(1.,exhaust.kpa()))
	turbine_gs=removed/dt*600./area
	gate_gs=removed/dt-turbine_gs
	turbine_kw=.001*turbine_gs*1.12*(exhaust.c+273.15)*(1.0-pow(ratio,.248))*.70
	var bearing_kw:=.58*rotor_j/ROTOR_ENERGY_J
	if faults.has("seized"): bearing_kw+=100.
	rotor_j=clampf(rotor_j+dt*1000.*(turbine_kw-compressor_kw-bearing_kw),0.,ROTOR_ENERGY_J)
	turbo_rpm=S.TURBO_MAX_RPM*sqrt(rotor_j/ROTOR_ENERGY_J)


## Both gas sides use the same cylinder mass and the same time step. The
## residual is net numerical mass error, not an imposed "leak compensation".
func step(dt:float,rpm:float,throttle:float,faults:Dictionary={}) -> void:
	if dt<=0: return
	var steps:=ceili(dt/MAX_H)
	var h:=dt/steps
	for i in steps:
		var before:=charge.g+manifold.g+exhaust.g+crankcase.g
		_exchange(h,rpm,clampf(throttle,0,1),faults)
		_turbine(h,rpm,faults)
		var net:=compressor_gs+vacuum_leak_gs+purge_tee_gs-ejector_gs+breather_gs+fuel_gs-charge_leak_gs-recirc_gs-turbine_gs-gate_gs
		residual_g+=charge.g+manifold.g+exhaust.g+crankcase.g-before-net*h
