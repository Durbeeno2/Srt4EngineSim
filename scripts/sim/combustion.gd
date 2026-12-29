## Quasi-steady per-cylinder fuel delivery and indicated work. This keeps
## commanded pulse, solenoid current, fuel mass, spark and combustion
## independent. A plugged nozzle can pass the electrical monitor.
extends RefCounted

const S = preload("res://scripts/engine_specs.gd")
const PCM = preload("res://scripts/sim/engine_controller.gd")
const Air = preload("res://scripts/sim/turbo_model.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")

var firing_cyl:= -1 # crossed TDC this substep, zero based. -1 between firings
var fuel_gs:=PackedFloat64Array([0.,0.,0.,0.])
var fuel_mg := PackedFloat64Array([0.,0.,0.,0.])
var compression := PackedFloat64Array([1.,1.,1.,1.])
var spark_mask := 15
var fuel_mask := 15
var burn_mask := 15
var injector_dp := 400.0
var work := 1.0
var burn_fraction := 1.0
var afr := PCM.STOICH
var lambda := 1.0
var missed_fraction := 0.0
var _cycle:=0.
var _delivery := PackedFloat64Array([0.,0.,0.,0.])


func step(dt:float,rpm:float,pcm:PCM,air:Air,liquid:Liquid,f:Dictionary) -> void:
	var period:=120./maxf(1.,rpm)
	# Track the physical crank continuously, even before the PCM arms
	# its monitor. At the maximum integrator step there is at most one
	# firing crossing. Use this same phase for intermittent ignition.
	var previous:=floori(_cycle*4.)
	_cycle=fposmod(_cycle+dt*rpm/120.,10.)
	var current:=floori(_cycle*4.)
	firing_cyl=S.FIRING_ORDER[current%4]-1 if current!=previous else -1
	# The PCM allows for its own supply voltage. A drop between the relay
	# and the injectors delays them further and leans every cylinder.
	var late:=0.
	if pcm.loom.has("injector_v"): late=clampf(.135*(pcm.battery_v-float(pcm.loom.injector_v)),0.,2.5)
	var open_fraction:=maxf(0.,pcm.pulse_ms-pcm.dead_ms-late)*.001/period
	injector_dp=maxf(0.,liquid.rail_kpa+air.baro-air.manifold.kpa())
	var per_valve:=PCM.INJECTOR_GS*sqrt(injector_dp/Liquid.RAIL_KPA)*open_fraction
	var wanted:=0.0
	for i in 4:
		var enabled:bool=(pcm.injector_feedback&(1<<i))!=0 and pcm.forced.get("cut",-1)!=i
		_delivery[i]=per_valve if enabled else 0.0
		if i==1 and f.has("clog"): _delivery[i]*=.12
		compression[i]=.31 if i==2 and f.has("compression") else 1.0
		wanted+=_delivery[i]
	liquid.fuel(dt,wanted,pcm.pump_relay and pcm.pump_feedback,pcm.loom.get("pump_v",pcm.battery_v),f,air.purge_air_gs)
	var total:=liquid.fuel_gs+liquid.vapor_gs
	var available:=liquid.fuel_gs/wanted if wanted>0 else 0.
	var burned:=0.0
	var delivered_work:=0.0
	spark_mask=0
	burn_mask=0
	fuel_mask=0
	var misses:=0
	for i in 4:
		var grams:=_delivery[i]*available
		fuel_gs[i]=grams
		fuel_mg[i]=grams*period*1000.
		var bit:=1<<i
		var coil:=1 if i==0 or i==3 else 2
		if pcm.combustion_enabled and pcm.coil_feedback&coil and not (i==1 and _cycle<1. and f.has("plug2")):
			spark_mask|=bit
		if grams>0.0: fuel_mask|=bit
		grams+=liquid.vapor_gs*.25
		var local_afr:=air.cylinder_gs*.25/maxf(.00001,grams)
		if spark_mask&bit and grams>0.0 and compression[i]>.5 and local_afr>=7.2 and local_afr<22.5:
			burn_mask|=bit
			burned+=grams
			var mixture:=1.-.37*smoothstep(15.6,22.5,local_afr)-.34*(1.-smoothstep(7.2,10.5,local_afr))
			delivered_work+=compression[i]*mixture
		elif not pcm.fuel_cut: misses+=1
	burn_fraction=burned/total if total>0 else 0.
	missed_fraction=misses*.25
	work=delivered_work*.25*clampf(1.-pcm.knock_retard*.013,.65,1.)
	if total>.00001:
		afr=air.cylinder_gs/total
		lambda=afr/PCM.STOICH
	else:
		lambda=2.0 if rpm>0 else 1.
		afr=0.  # no ratio exists while no fuel flows, shown as a dash
	var oxygen_lambda:=lambda
	if missed_fraction>0. and liquid.fuel_gs>0:
		# Unburned fuel is not an oxygen sink like a successful firing.
		oxygen_lambda=maxf(lambda,1.0)
	pcm.oxygen(dt,oxygen_lambda,missed_fraction,air.exhaust_gas_temp_c,f)
	# Transport from the ports to the exhaust receiver lags by one substep.
	air.fuel_gs=total
	air.combustion_fraction=work
