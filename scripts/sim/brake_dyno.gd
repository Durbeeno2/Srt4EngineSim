## An imposed-speed brake stand, isolated from the transmission. All values
## are measured on the current simulation, never lookup points from the spec.
extends RefCounted

const START:=1500.
const END:=6200.
const STEP:=100.
const RAMP:=400.
const SETTLE:=2.
const AIR_MPH:=45.
var active:=false
var results:Array[Vector4]=[] # measured rpm, crank lb-ft, hp, manifold gauge psi
var reference:Array[Vector4]=[]
var summary:=""
var conditions:=""
var ref_conditions:=""
var _timer:=0.
var _next:=START
var _config:Dictionary={}


func start(sim:Node) -> bool:
	if active or not sim.running:
		summary="Start the engine first."
		return false
	if sim.liquid.tank_l<.25:
		summary="Refuel before running the sweep."
		return false
	if not sim.set_bench(START,1.,AIR_MPH):
		summary=sim.reason
		return false
	results.clear()
	sim.liquid.thermal_rate=1.
	sim.paused=false
	_timer=0.
	_next=START
	active=true
	summary="Settling at 1,500 rpm"
	_config=sim.faults.duplicate()
	var l=sim.liquid
	conditions="%d °C air   /   %d m   /   %d °C start   /   %d fault%s"%[l.ambient_c,l.altitude_m,l.coolant_c,_config.size(),"" if _config.size()==1 else "s"]
	return true


func cancel(sim:Node,why:="Sweep interrupted") -> void:
	if not active: return
	active=false
	summary=why
	sim.set_bench(0.,0.)


func save_reference() -> void:
	if active or results.is_empty(): return
	reference.assign(results)
	ref_conditions=conditions


func advance(dt:float,sim:Node) -> void:
	if not active: return
	if not sim.running or sim.state.drive.gear!=0 or sim.state.drive.target!=0 or sim.bench_rpm<=0. or sim.throttle<.999 or _config!=sim.faults:
		cancel(sim)
		return
	if sim.liquid.metal_c>152. or sim.liquid.coolant_c>119.:
		cancel(sim,"Stopped at the stand temperature limit")
		return
	_timer+=dt
	if _timer<SETTLE: return
	var target:=minf(END,START+RAMP*(_timer-SETTLE))
	sim.bench_rpm=target
	if _next==START: summary="Recording the loaded sweep"
	# Collect against measured speed, including the lag behind the ramp.
	var s=sim.state
	if s.rpm>=_next-1.:
		results.append(Vector4(s.rpm,s.torque_lbft,s.power_hp,sim.turbo.boost_psi))
		_next+=STEP
		if _next>END: cancel(sim,"Sweep complete")
	if _timer>SETTLE+(END-START)/RAMP+3.: cancel(sim,"Unable to reach speed")


static func peak(data:Array[Vector4],axis:int) -> Vector2:
	var best:=Vector2.ZERO
	for row in data:
		if row[axis]>best.y: best=Vector2(row.x,row[axis])
	return best
