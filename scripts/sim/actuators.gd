## Actuator tests of a scan tool. The controller drives one output on request
## and reports what its own feedback says, so a dead part, a dead wire and a
## dead relay look the way they do in the shop. Tests, engine state and the
## cautions follow the 2004 powertrain diagnostic procedures: solenoids and
## relays are switched on and off with the key on and the engine stopped, an
## injector test drops the rail pressure and leaves fuel in the cylinder.
## The idle air motor sweep and the injector cutout with a running engine are
## common scan tool functions. Their rates here are chosen for the display.
extends RefCounted

const PCM = preload("res://scripts/sim/engine_controller.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")
enum { STOPPED, RUNNING, EITHER }
## id: name, engine, part to look at, load whose current is measured, note.
const TESTS := {
	"fan_low":["Radiator fan relay, low",EITHER,"RadFans","","Both fans turn slowly through the resistor in the shroud harness."],
	"fan_high":["Radiator fan relay, high",EITHER,"RadFans","","Both fans turn at full speed."],
	"tip":["Solenoid 1, TIP",STOPPED,"Solenoids","TIPS","Clicks about once a second. It switches the TIP sensor between charge pressure and outside air."],
	"wastegate":["Solenoid 2, wastegate",STOPPED,"Solenoids","WG","Clicks about once a second. It bleeds charge pressure off the wastegate actuator."],
	"surge":["Solenoid 3, surge",STOPPED,"Solenoids","SURGE","Clicks about once a second. It feeds the turbo bypass valve."],
	"inj1":["Fuel injector 1",EITHER,"FuelRail","INJ1",""],
	"inj2":["Fuel injector 2",EITHER,"FuelRail","INJ2",""],
	"inj3":["Fuel injector 3",EITHER,"FuelRail","INJ3",""],
	"inj4":["Fuel injector 4",EITHER,"FuelRail","INJ4",""],
	"iac":["Idle air motor",EITHER,"ThrottlePlugs","IAC","Set the opening. With the engine at idle the speed must follow."],
	"purge":["EVAP purge solenoid",STOPPED,"PurgeValve","PURGE","Clicks about once a second."],
	"fuel":["ASD and fuel pump",STOPPED,"FuelLine","","The pump builds rail pressure with the engine stopped."],
}
const ORDER := ["fan_low","fan_high","tip","wastegate","surge","inj1","inj2","inj3","inj4","iac","purge","fuel"]
const NEEDS_ASD := ["tip","wastegate","surge","inj1","inj2","inj3","inj4","purge","fuel","iac"]
const CYCLE_S := 1.0      # solenoid on and off
const PULSE_S := .25      # between injector pulses with the engine stopped
const PULSE_MS := 5.0
const IAC_RANGE := Vector2(2.,64.) # mm², same limits as the controller
const LIMIT_S := 300.0

var active := ""
var seconds := 0.0
## Idle air opening asked for, 0 to 1.
var opening := .35
## Fuel left behind in each cylinder by the injector test.
var wet_mg := PackedFloat64Array([0.,0.,0.,0.])
var peak_amps := 0.0
var rail_start := 0.0
var base_rpm := 0.0
var pulses := 0
var said := ""
var _sound := true # What the driver saw the last time it was on


## Why a test cannot run now, or an empty string.
func refusal(id: String, sim) -> String:
	var p = sim.pcm
	if not p.key: return "Turn the key on first"
	if p.loom.get("dead",false): return "No answer from the PCM"
	if sim.cranking: return "Wait until the starter is off"
	if TESTS[id][1]==STOPPED and sim.running: return "Key on, engine stopped"
	if id=="iac" and sim.running and sim.throttle>.02: return "Close the throttle"
	return ""


func start(id: String, sim) -> bool:
	said = refusal(id,sim)
	if said: return false
	stop(sim)
	active = id
	seconds = 0.
	pulses = 0
	peak_amps = 0.
	_sound = true
	rail_start = sim.liquid.rail_kpa
	base_rpm = sim.state.rpm
	return true


func stop(sim) -> void:
	active = ""
	sim.pcm.forced = {}
	sim.wiring.testing = false
	sim.wiring.touch()


## On half of the time, once a second. The valve can be heard.
func lit() -> bool:
	match active:
		"tip","wastegate","surge","purge": return fposmod(seconds,CYCLE_S)<CYCLE_S*.5
		"inj1","inj2","inj3","inj4": return fposmod(seconds,PULSE_S)<.06
	return active!=""


func step(dt: float, sim) -> void:
	for i in 4:
		if sim.state.rpm>0.: wet_mg[i] = maxf(0.,wet_mg[i]-dt*sim.state.rpm*.9)
	if active.is_empty(): return
	var why := refusal(active,sim)
	if why or seconds>LIMIT_S:
		said = why if why else "Stopped after five minutes"
		stop(sim)
		return
	# A cut wire carries no current, so the driver only notices while it is on.
	if lit() and fposmod(seconds,CYCLE_S)>.1: _sound = _answer(sim)
	var before := seconds
	seconds += dt
	var out := {}
	if active in NEEDS_ASD and not sim.running: out["asd"] = true
	match active:
		"fan_low": out["fan"] = 1
		"fan_high": out["fan"] = 2
		"tip","surge","purge": out[active] = 1. if lit() else 0.
		"wastegate": out["gate"] = 1. if lit() else 0.
		"iac": out["iac"] = lerpf(IAC_RANGE.x,IAC_RANGE.y,opening)
		"fuel": out["pump"] = true
		_:
			var i := active.right(1).to_int()-1
			if sim.running: out["cut"] = i
			else:
				out["only"] = i
				out["share"] = PULSE_MS/(PULSE_S*1000.)
				if floori(seconds/PULSE_S)>floori(before/PULSE_S): _squirt(i,sim)
	sim.pcm.forced = out
	sim.wiring.testing = true
	var load: String = TESTS[active][3]
	if load: peak_amps = maxf(peak_amps,absf(sim.wiring.bench.load_amps(load))/_share(out))


## Average current over the time that the driver is on.
func _share(out: Dictionary) -> float:
	if out.has("share"): return out.share
	return 1.


func _squirt(i: int, sim) -> void:
	pulses += 1
	if not sim.pcm.injector_feedback&(1<<i) or sim.pcm.loom.has("no_power"): return
	var l = sim.liquid
	var grams: float = PCM.INJECTOR_GS*sqrt(maxf(0.,l.rail_kpa)/Liquid.RAIL_KPA)*maxf(0.,PULSE_MS-sim.pcm.dead_ms)*.001
	grams = minf(grams,l.rail_kpa*Liquid.RAIL_G_KPA)
	l.rail_kpa -= grams/Liquid.RAIL_G_KPA
	l.fuel_used_g += grams
	wet_mg[i] += grams*1000.


## What the controller can tell about the circuit it drives.
func feedback(sim) -> bool:
	return _sound if active in ["tip","wastegate","surge","purge"] else _answer(sim)


func _answer(sim) -> bool:
	var p = sim.pcm
	match active:
		"fan_low": return p.fan_low_feedback
		"fan_high": return p.fan_high_feedback
		"wastegate": return p.gate_feedback
		"surge": return p.bypass_feedback
		"tip": return p.tip_coil
		"purge": return p.purge_feedback
		"iac": return p.idle_a>.2 or not sim.wiring.altered()
		"fuel": return p.asd_circuit and p.pump_feedback
	if active.begins_with("inj"): return p.injector_feedback&(1<<(active.right(1).to_int()-1))!=0
	return true


## [value, label] pairs for the panel.
func readings(sim) -> Array:
	var p = sim.pcm
	var l = sim.liquid
	var out := []
	match active:
		"fan_low","fan_high":
			out = [["Requested",["Off","Low","High"][p.fan_stage]],["Fan speed","%.0f %%"%(l.fan*100.)],["Coolant","%.0f °C"%p.ect_c]]
		"tip","wastegate","surge","purge":
			out = [["Driver","ON" if lit() else "OFF"],["Coil current","%.2f A"%peak_amps]]
		"iac":
			out = [["Opening asked","%.0f mm²"%lerpf(IAC_RANGE.x,IAC_RANGE.y,opening)],["Actual opening","%.0f mm²"%sim.turbo.idle_actual_mm2],
				["Engine speed","%.0f rpm"%sim.state.rpm],["Motor current","%.2f A"%p.idle_a]]
		"fuel":
			out = [["Rail pressure","%.0f kPa"%l.rail_kpa],["Pump relay","ON" if p.pump_relay else "OFF"],["Pump voltage","%.1f V"%p.loom.get("pump_v",p.battery_v)]]
		_:
			if active.begins_with("inj"):
				var i := active.right(1).to_int()-1
				if sim.running: out = [["Cylinder %d"%(i+1),"CUT OFF"],["Engine speed","%.0f rpm"%sim.state.rpm],["Before the test","%.0f rpm"%base_rpm]]
				else: out = [["Pulses",str(pulses)],["Rail pressure","%.0f kPa"%l.rail_kpa],["Pressure drop","%.0f kPa"%maxf(0.,rail_start-l.rail_kpa)],
					["Peak current","%.2f A"%peak_amps],["Fuel in cylinder %d"%(i+1),"%.0f mg"%wet_mg[i]]]
	return out


func advice(sim) -> String:
	if active.begins_with("inj"):
		if sim.running: return "This injector is shut off. A healthy cylinder pulls the idle down. No change points at that cylinder."
		return "Each pulse must lower the rail pressure. Start the engine after every test to clear the cylinder of fuel."
	return TESTS[active][4]
