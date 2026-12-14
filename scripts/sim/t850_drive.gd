## PL 21-85/86, 91-96, 129-131 and 2004 Owner's Manual pp.90-91.
## Positive wheel speeds mean forward. SI internally, radians for all phases.
## Inertias, synchronizer effort, friction, dimensions and bias limit are
## estimates for interactive inspection. See T850.md for calibration limits.
extends RefCounted

const G = preload("res://scripts/parts/t850_gears.gd")
const Spec = preload("res://scripts/engine_specs.gd")
const FINAL := 60.0/17.0
const RAD := TAU/60.0
const RADIUS := .307
const MASS := 1350.0
const ENGINE_J := .205
const INPUT_J := .021
const WHEEL_J := 1.18
const AXLE_J := 2*WHEEL_J+.24
const BIAS := 2.5
const MAX_CLUTCH := 425.0
const STROKE := .0065
const GATES := [0, -1, -1, 0, 0, 1]
enum Stage { READY, UNLOAD, CROSS, MATCH, ENGAGE }
var gear := 0
var target := 0
var stage := Stage.READY
var selector := 0.0
var gate := 0.0
var pedal := 0.0
var clutch := 0.0
var brake := false
var condition := 0 # straight, left bend, right bend, left low grip, right low grip
var note := ""
var notice_time := 0.0
var stalled := false
var input_w := Spec.IDLE_RPM*RAD
var carrier_w := 0.0
var split_w := 0.0 # half difference, left minus right
var speed := 0.0
var crank_delta := 0.0
var input_angle := 0.0
var carrier_angle := 0.0
var split_angle := 0.0
var clutch_nm := 0.0
var left_nm := 0.0
var right_nm := 0.0
var sync_nm := 0.0
var _timer := 0.0
var _index := 0.0
var _previous := 0


static func ratio(g:int) -> float:
	if g == -1: return -52.0/15.0
	if g < 1 or g > 5: return 0.0
	return float(G.PAIRS[g-1][1])/G.PAIRS[g-1][0]


static func label(g:int) -> String:
	return "R" if g==-1 else ("N" if g==0 else str(g))


static func station(g:int) -> int:
	if g==-1 or g==5: return 2
	if g==3 or g==4: return 1
	return 0


func travel(index:int) -> float:
	return STROKE*selector if index==station(_previous if stage==Stage.UNLOAD else target) else 0.0


func warn(message:String) -> bool:
	note = message
	notice_time = 2.0
	return false


func request(g:int) -> bool:
	if g < -1 or g > 5 or stage!=Stage.READY or g==gear: return false
	if pedal < .95: return warn("Press clutch fully")
	if g==-1 and gear==5: return warn("Select N before R")
	if g==-1 and (absf(speed)>.025 or absf(carrier_w)>.25): return warn("Stop before reverse")
	if g>0 and (speed<-.025 or carrier_w<-.25): return warn("Stop before forward")
	if ratio(g)*FINAL*carrier_w>Spec.REDLINE_RPM*RAD: return warn("Downshift over rev limit")
	target = g
	_previous = gear
	_timer = 0.0
	stage = Stage.UNLOAD
	notice_time = 0
	return true


func _shift(dt:float) -> void:
	sync_nm = 0.0
	if stage==Stage.READY or clutch<.94: return
	var dest := 1.0 if target in [-1,2,4] else -1.0
	var lane := 1.0 if target==-1 else float(GATES[target])
	match stage:
		Stage.UNLOAD:
			selector = move_toward(selector,0.0,dt*13)
			if absf(selector)<.6: gear=0
			if selector==0: stage=Stage.CROSS
		Stage.CROSS:
			gate = move_toward(gate,lane,dt*12)
			if gate==lane:
				stage = Stage.READY if target==0 else Stage.MATCH
		Stage.MATCH:
			selector = move_toward(selector,.14*dest,dt*8)
			if selector!=.14*dest: return
			_timer += dt
			# Equal and opposite synchronizer impulses referred to the input.
			# 1/2 are double cone. 3/4 are on the input shaft.
			var total := FINAL*ratio(target)
			var error := input_w-carrier_w*total
			var effort := 43.0 if target in [1,2] else 26.0
			var limit := effort if target in [3,4] else effort/absf(ratio(target))
			var impulse := clampf(error/(1/INPUT_J+total*total/AXLE_J),-limit*dt,limit*dt)
			input_w -= impulse/INPUT_J
			carrier_w += impulse*total/AXLE_J
			sync_nm = impulse/dt
			if absf(input_w-carrier_w*total)<.01 and _timer>=.055:
				# Once the cone speeds match, the chamfers draw the loose
				# wheel into the nearest dog slot. Adjust the free input phase
				# through the gear ratio so constant-mesh teeth stay in step.
				var pitch := TAU/36* (1.0 if target in [3,4] else absf(ratio(target)))
				_index=wrapf(total*carrier_angle-input_angle,-pitch*.5,pitch*.5)
				gear = target
				stage = Stage.ENGAGE
		Stage.ENGAGE:
			var progress:=minf(1.0,dt*9/maxf(.00001,.60-absf(selector)))
			input_angle+=progress*_index
			_index*=1-progress
			selector = move_toward(selector,dest,dt*9)
			if selector==dest: stage=Stage.READY


func status() -> String:
	if notice_time>0: return note
	if stalled: return "Clutch in • tap START"
	if stage!=Stage.READY:
		return str(["","Disengaging","Selecting","Synchronizing","Engaging"][stage])+" "+label(target)
	if clutch>.94: return "Choose gear"
	if gear==0: return "Tap clutch to shift"
	if absf(clutch_nm)>1 and absf(clutch_nm)>=MAX_CLUTCH*(1-smoothstep(.16,.82,clutch))-.1:
		return "Clutch slipping"
	return "Ratio %.2f  ×  %.2f" % [absf(ratio(gear)), FINAL]


func _step(dt:float,omega:float,torque:float,run:bool) -> float:
	clutch=move_toward(clutch,1.0 if stage!=Stage.READY else pedal,dt*(9.0 if pedal>clutch or stage!=Stage.READY else 1.35))
	_shift(dt)
	var total := ratio(gear)*FINAL
	var inertia := AXLE_J+INPUT_J*total*total
	# Kinematic path lengths for a constant-radius bend (1.48 m track, 15 m radius).
	var curve := -.04933 if condition==1 else (.04933 if condition==2 else 0.0)
	var left_limit := 520.0 if condition==3 else 4150.0
	var right_limit := 520.0 if condition==4 else 4150.0
	var lf := clampf(((carrier_w+split_w)*RADIUS-speed*(1+curve))*3600,-left_limit,left_limit)
	var rf := clampf(((carrier_w-split_w)*RADIUS-speed*(1-curve))*3600,-right_limit,right_limit)
	speed += dt*(lf+rf)/MASS
	speed = move_toward(speed,0.0,dt*(155+.43*speed*speed+(3100 if brake else 0))/MASS)
	var old_carrier := carrier_w
	carrier_w -= dt*((lf+rf)*RADIUS+carrier_w*.038)/inertia
	if brake: carrier_w=move_toward(carrier_w,0.0,dt*2950/inertia)
	if gear!=0:
		input_w=carrier_w*total
	else:
		input_w=move_toward(input_w,0.0,dt*(.48+.004*absf(input_w))/INPUT_J)
	omega = maxf(0.0,omega+torque*dt/ENGINE_J) if run else 0.0
	var capacity := MAX_CLUTCH*(1-smoothstep(.16,.82,clutch))
	var compliance := total*total/inertia if gear!=0 else 1/INPUT_J
	var impulse := clampf((omega-input_w)/(compliance+(1/ENGINE_J if run else 0.0)),-capacity*dt,capacity*dt)
	clutch_nm=impulse/dt
	if run: omega-=impulse/ENGINE_J
	if gear!=0:
		carrier_w+=impulse*total/inertia
		input_w=carrier_w*total
	else:
		input_w+=impulse/INPUT_J
	# Equal carrier torque, plus bounded friction opposing relative motion.
	# Inside the static-friction limit the pinions do not spin relative to the case.
	var axle := clutch_nm*total-INPUT_J*total*total*(carrier_w-old_carrier)/dt
	var available := .5*absf(axle)*(BIAS-1)/(BIAS+1)
	var reaction := .5*(lf-rf)*RADIUS
	var transfer := clampf(reaction-split_w*WHEEL_J/dt,-available,available)
	left_nm = .5*axle+transfer
	right_nm = .5*axle-transfer
	split_w += dt*(transfer-reaction)/WHEEL_J
	if brake: split_w=move_toward(split_w,0,dt*640/WHEEL_J)
	return maxf(omega,0.0)


func advance(dt:float,rpm:float,throttle:float,available_nm:float,run:bool,scale:float) -> float:
	crank_delta=0.0
	notice_time=maxf(0,notice_time-dt)
	if dt<=0: return rpm
	var n := maxi(1,ceili(dt*480))
	var h := dt/n
	var omega := rpm*RAD
	for i in n:
		var friction := (14+.000077*omega*omega)*(1-throttle)
		var idle := clampf((Spec.IDLE_RPM*RAD-omega)*3.8+14.6,0,80)*(1-throttle)
		var torque := available_nm+idle-friction
		if omega>=Spec.REDLINE_RPM*RAD or (throttle>.98 and available_nm==0): torque=-55
		omega=_step(h,omega,torque,run and not stalled)
		if run and omega<380*RAD and gear!=0 and clutch<.72:
			stalled=true
			omega=0
		crank_delta+=omega*h*scale
		input_angle+=input_w*h*scale
		carrier_angle+=carrier_w*h*scale
		split_angle+=split_w*h*scale
	return omega/RAD
