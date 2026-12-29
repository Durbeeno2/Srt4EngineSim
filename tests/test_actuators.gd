## Scan tool controls: every output, what may refuse it, what a dead part or a
## cut wire looks like, and that the engine is left as it was found.
## godot --headless --path . --script res://tests/test_actuators.gd
extends SceneTree

const Motor := preload("res://scripts/sim/engine_sim.gd")
const Tool := preload("res://scripts/sim/actuators.gd")
const Liquid := preload("res://scripts/sim/liquid_circuits.gd")
const Specs := preload("res://scripts/engine_specs.gd")

var checks := 0
var failed := 0


func ok(what:String,good:bool,detail:="") -> void:
	checks+=1
	if good: return
	failed+=1
	print("FAIL ",what,": ",detail)


## Warm engine, stopped with the key on, or idling.
func car(running:bool) -> Motor:
	var m := Motor.new()
	m.loaded=true
	if running: wait(m,12.)
	else:
		m.key_off()
		wait(m,4.)
		m.key_on()
		wait(m,1.)
	return m


func wait(m:Motor,seconds:float) -> void:
	for i in roundi(seconds*60.): m.tick(1./60.)


func _init() -> void:
	_refusals()
	_fans()
	_solenoids()
	_injectors()
	_cutout()
	_idle_motor()
	_pump()
	_limits()
	print("Actuators %d checks, %d failures"%[checks,failed])
	quit(1 if failed else 0)


func _refusals() -> void:
	var m := car(false)
	var t = m.actuators
	ok("twelve outputs, each listed once",Tool.ORDER.size()==Tool.TESTS.size() and Tool.TESTS.keys().all(func(k:String) -> bool: return Tool.ORDER.count(k)==1))
	for id:String in Tool.ORDER:
		ok("runs with the key on: "+id,t.start(id,m) and t.active==id,t.said)
		wait(m,.3)
		ok("reports something: "+id,t.readings(m).size()>=2 and not t.advice(m).is_empty())
		t.stop(m)
		ok("lets go: "+id,m.pcm.forced.is_empty() and not m.wiring.testing and t.active=="")
	m.key_off()
	for id:String in Tool.ORDER: ok("needs the key: "+id,not t.start(id,m) and t.said=="Turn the key on first",t.said)
	m.free()
	m=car(true)
	t=m.actuators
	for id:String in Tool.ORDER:
		var stopped:bool = Tool.TESTS[id][1]==Tool.STOPPED
		ok("engine running: "+id,t.start(id,m)!=stopped,t.said)
		if stopped: ok("says why: "+id,t.said=="Key on, engine stopped",t.said)
		t.stop(m)
	m.throttle=.2
	ok("idle motor waits for a closed throttle",not t.start("iac",m) and t.said=="Close the throttle",t.said)
	m.free()


func _fans() -> void:
	var m := car(false)
	var t = m.actuators
	var speed := {}
	for id:String in ["fan_low","fan_high"]:
		t.start(id,m)
		wait(m,8.)
		speed[id]=m.liquid.fan
		ok("relay answers: "+id,t.feedback(m) and m.pcm.fan_stage==(1 if id=="fan_low" else 2),str(m.pcm.fan_stage))
		t.stop(m)
		wait(m,12.)
		ok("fans run down: "+id,m.liquid.fan<.05,"%.2f"%m.liquid.fan)
	ok("the resistor slows both fans",speed.fan_low>.3 and speed.fan_high>speed.fan_low+.2,str(speed))
	m.set_fault("fan_low",true)
	t.start("fan_low",m)
	wait(m,6.)
	ok("a dead relay coil shows",not t.feedback(m) and m.liquid.fan<.02,"%.2f"%m.liquid.fan)
	t.stop(m)
	m.set_fault("fan_low",false)
	# Both motors lose their feed when the high relay's output wire is cut.
	m.free()


func _solenoids() -> void:
	for row:Array in [["tip","TIPS",""],["wastegate","WG","wg_coil"],["surge","SURGE","bypass"],["purge","PURGE","purge_coil"]]:
		var m := car(false)
		var t = m.actuators
		t.start(row[0],m)
		var clicks := 0
		var was:bool = t.lit()
		for i in 240:
			m.tick(1./60.)
			if t.lit()!=was: clicks+=1
			was=t.lit()
		ok("clicks once a second: "+row[0],absi(clicks-8)<=1,"%d edges in four seconds"%clicks)
		var amps:float = t.peak_amps
		var ohms:float = m.pcm.battery_v/amps if amps>0. else INF
		ok("coil current: "+row[0],ohms>15. and ohms<60.,"%.2f A, %.1f ohms"%[amps,ohms])
		ok("driver sees its coil: "+row[0],t.feedback(m))
		t.stop(m)
		if row[2]:
			m.set_fault(row[2],true)
			t.start(row[0],m)
			wait(m,2.)
			ok("an open coil draws nothing: "+row[0],t.peak_amps<.01 and not t.feedback(m),"%.3f A"%t.peak_amps)
			t.stop(m)
			m.set_fault(row[2],false)
		m.wiring.fault("open",row[1]+".1")
		t.start(row[0],m)
		wait(m,2.)
		ok("a cut wire looks the same: "+row[0],t.peak_amps<.01 and not t.feedback(m),"%.3f A"%t.peak_amps)
		m.free()


func _injectors() -> void:
	var drops := []
	var doses := []
	for i in 4:
		var m := car(false)
		var t = m.actuators
		t.start("fuel",m)
		wait(m,3.)
		t.stop(m)
		t.start("inj%d"%(i+1),m)
		var last:float = m.liquid.rail_kpa
		var steady := true
		for k in 240:
			m.tick(1./60.)
			steady=steady and m.liquid.rail_kpa<=last+.001
			last=m.liquid.rail_kpa
		ok("sixteen pulses in four seconds",absi(t.pulses-16)<=1,str(t.pulses))
		ok("the rail only falls",steady)
		ok("injector current",t.peak_amps>.7 and t.peak_amps<1.3,"%.2f A"%t.peak_amps)
		drops.append(t.rail_start-m.liquid.rail_kpa)
		doses.append(t.wet_mg[i])
		for k in 4: ok("fuel only in the cylinder under test",k==i or t.wet_mg[k]==0.)
		t.stop(m)
		ok("the warning is earned",t.wet_mg[i]>0.)
		m.request_start(true)
		wait(m,8.)
		ok("running clears the cylinder",m.running and t.wet_mg[i]==0.,"%.1f mg"%t.wet_mg[i])
		m.free()
	print("rail drop %s kPa, fuel %s mg"%[drops.map(func(v:float) -> String: return "%.0f"%v),doses.map(func(v:float) -> String: return "%.0f"%v)])
	ok("four matched injectors",drops.min()>5. and drops.max()-drops.min()<drops.max()*.03,str(drops))
	var m := car(false)
	var t = m.actuators
	t.start("fuel",m)
	wait(m,3.)
	t.stop(m)
	m.set_fault("injector3",true)
	t.start("inj3",m)
	wait(m,3.)
	ok("a dead injector leaves the pressure alone",t.rail_start-m.liquid.rail_kpa<2. and t.peak_amps<.01 and not t.feedback(m),"%.1f kPa"%(t.rail_start-m.liquid.rail_kpa))
	m.free()


func _cutout() -> void:
	var fall := []
	for i in 4:
		var m := car(true)
		var before:float = m.state.rpm
		m.actuators.start("inj%d"%(i+1),m)
		wait(m,6.)
		fall.append(before-m.state.rpm)
		ok("only that cylinder misses",m.pcm.injector_feedback==15 and m.burn.burn_mask&(1<<i)==0 or m.burn.fuel_mask&(1<<i)==0,"%d"%m.burn.burn_mask)
		m.actuators.stop(m)
		wait(m,6.)
		ok("speed comes back",absf(m.state.rpm-before)<8.,"%.0f"%m.state.rpm)
		m.free()
	ok("every healthy cylinder pulls the idle down alike",fall.min()>10. and fall.max()-fall.min()<4.,str(fall))
	# With coil 1 / 4 dead, taking its fuel away as well changes nothing.
	var m := car(true)
	m.set_fault("coil14",true)
	wait(m,10.)
	var before:float = m.state.rpm
	m.actuators.start("inj1",m)
	wait(m,6.)
	ok("a dead cylinder does not",absf(before-m.state.rpm)<6.,"%.0f to %.0f"%[before,m.state.rpm])
	m.free()


func _idle_motor() -> void:
	var m := car(true)
	var t = m.actuators
	var speeds := []
	t.start("iac",m)
	for opening:float in [.12,.3,.55,.9]:
		t.opening=opening
		wait(m,8.)
		speeds.append(m.state.rpm)
		ok("the valve follows",absf(m.turbo.idle_actual_mm2-lerpf(Tool.IAC_RANGE.x,Tool.IAC_RANGE.y,opening))<1.,"%.1f mm2"%m.turbo.idle_actual_mm2)
	ok("more air, more speed",speeds[0]<speeds[1] and speeds[1]<speeds[2] and speeds[2]<speeds[3],str(speeds))
	t.stop(m)
	wait(m,25.)
	ok("idle returns",absf(m.state.rpm-Specs.IDLE_RPM)<10.,"%.0f"%m.state.rpm)
	m.set_fault("iac_shut",true)
	t.start("iac",m)
	t.opening=.9
	wait(m,6.)
	ok("a jammed valve does not",m.turbo.idle_actual_mm2<10.,"%.1f mm2"%m.turbo.idle_actual_mm2)
	m.free()


func _pump() -> void:
	var m := car(false)
	var t = m.actuators
	m.liquid.rail_kpa=0.
	t.start("fuel",m)
	wait(m,5.)
	ok("full rail pressure with the engine stopped",absf(m.liquid.rail_kpa-Liquid.RAIL_KPA)<15. and m.pcm.pump_relay and t.feedback(m),"%.0f kPa"%m.liquid.rail_kpa)
	t.stop(m)
	wait(m,1.)
	ok("the relay drops out",not m.pcm.pump_relay)
	m.liquid.rail_kpa=0.
	m.wiring.fault("open","PUMP.4")
	t.start("fuel",m)
	wait(m,5.)
	ok("no pressure through a cut pump wire",m.liquid.rail_kpa<5.,"%.0f kPa"%m.liquid.rail_kpa)
	t.stop(m)
	m.key_off()
	wait(m,1.)
	m.liquid.rail_kpa=0.
	m.key_on()
	wait(m,2.)
	ok("nor by the priming at key on",m.liquid.rail_kpa<5.,"%.0f kPa"%m.liquid.rail_kpa)
	m.free()


func _limits() -> void:
	var m := car(false)
	var t = m.actuators
	t.start("fan_low",m)
	m.key_off()
	wait(m,.5)
	ok("the key stops a test",t.active=="" and m.pcm.forced.is_empty() and t.said=="Turn the key on first",t.said)
	m.key_on()
	t.start("tip",m)
	t.seconds=Tool.LIMIT_S-.5
	wait(m,1.)
	ok("five minutes are enough",t.active=="" and t.said=="Stopped after five minutes",t.said)
	t.start("surge",m)
	m.request_start(true)
	wait(m,3.)
	ok("starting the engine ends a key-on test",t.active=="",t.active)
	ok("and the engine runs",m.running,m.reason)
	m.free()
