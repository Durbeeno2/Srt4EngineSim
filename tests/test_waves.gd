## Pressure waves in the intake and exhaust, and the sound made from them.
## Reference pressures and air flow come from a separate cycle calculation
## with real-gas properties, wall heat transfer and a resolved intake runner.
extends SceneTree

const Waves = preload("res://scripts/sim/gas_waves.gd")
const Runner = preload("res://scripts/sim/wave_runner.gd")
const Audio = preload("res://scripts/audio/engine_audio.gd")
const State = preload("res://scripts/engine_state.gd")
## rpm, plenum kPa, plenum °C, exhaust °C, gate, spark, AFR,
## then bar at 20, 60 and 130 degrees after firing, air g/s, back pressure kPa
const FULL := [
	[2000.,197.,47.,996.,.16,15.7,12.,38.6,30.7,10.6,73.9,154.],
	[3000.,203.,50.,996.,.48,21.3,11.5,52.3,32.3,11.3,119.3,175.],
	[4400.,201.,51.,1035.,.80,24.9,11.4,60.2,33.6,11.8,182.1,211.],
	[5300.,200.,52.,1056.,.81,27.0,11.3,61.8,33.0,11.6,213.6,242.]]
var checks:=0
var fails:=0


func ok(name:String,good:bool,detail:="") -> void:
	checks+=1
	if not good: fails+=1
	print(("PASS " if good else "FAIL ")+name+("  "+detail if detail!="" else ""))


func near(name:String,value:float,want:float,share:float) -> void:
	ok(name,absf(value-want)<=share*absf(want),"%.3f, expected %.3f ±%.0f %%"%[value,want,share*100.])


func _at(w:Waves,deg:float) -> float:
	return w.cylinder[int(deg/720.*w.n)]*.01


func _run(row:Array,laps:=40) -> Waves:
	var w:=Waves.new()
	w.rpm=row[0]
	w.plenum_kpa=row[1]
	w.charge_kpa=row[1]+3.
	w.plenum_k=row[2]+273.15
	w.exhaust_k=row[3]+273.15
	w.gate=row[4]
	w.advance=row[5]
	w.afr=row[6]
	for i in laps: w.solve()
	return w


## Strength of one order of the four-stroke lap.
static func order(a:PackedFloat32Array,k:int) -> float:
	var re:=0.
	var im:=0.
	var n:=a.size()
	for i in n:
		re+=a[i]*cos(TAU*k*i/n)
		im+=a[i]*sin(TAU*k*i/n)
	return sqrt(re*re+im*im)*2./n


func _state(rpm:float,kpa:float,exhaust_c:float) -> State:
	var s:=State.new()
	s.rpm=rpm
	s.manifold_kpa=kpa
	s.charge_kpa=maxf(kpa+2.,101.3)
	s.boost_psi=(kpa-101.3)/6.895
	s.exhaust_gas_temp_c=exhaust_c
	s.intercooler_out_temp_c=40.
	s.ignition_advance_deg=14.
	s.afr=11.6 if kpa>120. else 14.7
	return s


func _initialize() -> void:
	for row in FULL:
		var w:=_run(row)
		var tag:="%d rpm "%row[0]
		near(tag+"bar at 20°",_at(w,20.),row[7],.20)
		near(tag+"bar at 60°",_at(w,60.),row[8],.08)
		near(tag+"bar at 130°",_at(w,130.),row[9],.08)
		near(tag+"air flow",w.air_gs,row[10],.08)
		near(tag+"back pressure",w.back_kpa+w.baro_kpa,row[11],.18)
		near(tag+"gas out equals gas in",w.exhaust_gs,w.air_gs,.01)
	# Idle of a warm engine. A logged car holds 31–33 kPa near 780 rpm.
	var idle:=_run([784.,32.,30.,290.,0.,8.,14.65],60)
	ok("idle air flow",idle.air_gs>2.5 and idle.air_gs<6.,"%.2f g/s"%idle.air_gs)
	near("idle gas out equals gas in",idle.exhaust_gs,idle.air_gs,.02)
	ok("idle back pressure",idle.back_kpa>0. and idle.back_kpa<2.,"%.2f kPa"%idle.back_kpa)
	# A wave reaches the end of the tailpipe after its travel time.
	var full:=_run(FULL[2])
	var pipe:=Waves.COLD-2
	var best:=-INF
	var lag:=0
	var mean:=0.
	for v in full.tail: mean+=v/full.n
	for k in range(1,full.n/2):
		var sum:=0.
		for i in full.n: sum+=full._f[pipe*full.n+i]*(full.tail[(i+k)%full.n]-mean)
		if sum>best:
			best=sum
			lag=k
	var took:=lag*120./full.rpm/full.n
	var metres:float=Waves.PIPES[pipe][1]+.15
	var pipe_k:=lerpf(300.,full.exhaust_k,Waves.PIPES[pipe][3])
	var sound:=sqrt(1.33*287.*pipe_k)
	var wind:=full.exhaust_gs*.001*287.*pipe_k/(101300.*2290e-6)
	near("wave crosses the tailpipe, ms",took*1000.,metres/(sound+wind)*1000.,.12)
	# Four even pulses, with a little order 1 from the unequal branches.
	var firing:=order(full.tail,4)
	ok("firing order leads",firing>3.*order(full.tail,1) and firing>3.*order(full.tail,3),"order 4 %.4f, 1 %.4f"%[firing,order(full.tail,1)])
	ok("branch lengths leave a trace",order(full.tail,1)>1e-5)
	# One dead cylinder
	var dead:=_run(FULL[1],2)
	dead.burning=14
	for i in 40: dead.solve()
	var good:=_run(FULL[1])
	ok("dead cylinder is uneven",order(dead.tail,1)>4.*order(good.tail,1),"order 1 %.4f against %.4f"%[order(dead.tail,1),order(good.tail,1)])
	ok("dead cylinder does not fire",_at(dead,30.)<.6*_at(good,30.),"%.1f against %.1f bar"%[_at(dead,30.),_at(good,30.)])
	var leaky:=_run(FULL[1],2)
	leaky.sealing[2]=.31
	for i in 40: leaky.solve()
	var third:=2*leaky.n+int(fposmod(355.+720.-0.+EngineSpecs.FIRE_OFFSET_DEG[2]-360.,720.)/720.*leaky.n)
	ok("low compression shows",leaky.cylinder[third]<.55*good.cylinder[third],"%.0f against %.0f kPa"%[leaky.cylinder[third],good.cylinder[third]])
	# Runner tuning: the port sees more than the plenum near intake closing.
	var ram:=0.
	for i in range(int(560./720.*full.n),int(590./720.*full.n)): ram=maxf(ram,full.runner[i])
	ok("intake wave lifts the port",ram>full.plenum_kpa+2.,"%.1f against %.1f kPa"%[ram,full.plenum_kpa])
	# --- worker
	var run:=Runner.new()
	run.now(Runner.point(_state(5300.,200.,880.)),25)
	var loud:=run.level*5300.
	run.now(Runner.point(_state(800.,34.,350.)),25)
	var soft:=run.level*800.
	ok("full load is louder than idle",loud>10.*soft,"%.2f against %.3f Pa at 1 m"%[loud,soft])
	ok("levels are plausible",loud>1.5 and loud<20. and soft>.03 and soft<1.,"%.0f and %.0f dB"%[20.*log(loud/2e-5)/log(10.),20.*log(soft/2e-5)/log(10.)])
	ok("closed tables",run.note[0]==run.note[-1] and run.gust[0]==run.gust[-1])
	var from:=run.version
	var point:=Runner.point(_state(3000.,150.,700.))
	for i in 400:
		run.follow(point)
		OS.delay_msec(2)
		if run.laps_left==0 and run.version>=from+Runner.SETTLE: break
	var laps:=run.version-from
	ok("worker follows",laps==Runner.SETTLE,"%d laps"%laps)
	for i in 20:
		run.follow(point)
		OS.delay_msec(1)
	ok("worker rests when settled",run.version==from+laps)
	run.close()
	# --- sound
	for row in [["idle",_state(800.,34.,350.)],["full load",_state(5300.,200.,880.)]]:
		var a:=Audio.new()
		a.set_state(row[1])
		var top:=0.
		var sum:=0.
		var bad:=false
		var last:=0.
		var step:=0.
		for k in 10:
			a._render(2205)
			for v in a._buf:
				if not is_finite(v.x): bad=true
				if k<2: continue
				top=maxf(top,absf(v.x))
				step=maxf(step,absf(v.x-last))
				last=v.x
				sum+=v.x*v.x
		var rms:=sqrt(sum/(8*2205))
		ok(row[0]+" sound",not bad and top<.98 and rms>.015 and step<.45,"peak %.2f, rms %.3f, largest step %.2f"%[top,rms,step])
		row[1].running=false
		for k in 10: a._render(2205)
		var rest:=0.
		for v in a._buf: rest=maxf(rest,absf(v.x))
		ok(row[0]+" falls silent",rest<.002,"%.4f"%rest)
		a.free()
	print("%d checks, %d failed"%[checks,fails])
	quit(1 if fails else 0)
