## Loom, meter and breakout box against the 2004 wiring diagrams and the
## limits printed in the diagnostic book.
extends SceneTree

const Bench = preload("res://scripts/circuits/bench.gd")
const Dvom = preload("res://scripts/circuits/dvom.gd")
const Loom = preload("res://scripts/circuits/loom.gd")
const Net = preload("res://scripts/circuits/network.gd")
const Wiring = preload("res://scripts/circuits/wiring.gd")
const Repairs = preload("res://scripts/circuits/repairs.gd")
const Guide = preload("res://scripts/circuits/guide.gd")
const Scope = preload("res://scripts/circuits/lab_scope.gd")
var fails:=0
var checks:=0
var meter:=Dvom.new()


func _check(ok:bool,what:String,detail:Variant="") -> void:
	checks+=1
	if ok: return
	fails+=1
	print("FAIL ",what," ",detail)


func _read(b,mode:int,red:String,black:="BAT.-") -> float:
	meter.mode=mode
	meter.red=red
	meter.black=black
	meter.held={}
	var out:=meter.read(b)
	return out.value if out.valid else NAN


func _volts(b,red:String,black:="BAT.-") -> float:
	return _read(b,Dvom.VOLTS,red,black)


func _ohms(b,red:String,black:="BAT.-") -> float:
	return _read(b,Dvom.OHMS,red,black)


func _initialize() -> void:
	_solver()
	_data()
	_healthy()
	_pinout()
	_shorts()
	_meter()
	_codes()
	_same_engine()
	_practice()
	_repairs()
	_drop_table()
	_guided()
	_scope()
	print("Circuits ",checks," checks, ",fails," failures")
	quit(0 if fails==0 else 1)


func _solver() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=85
	var m:=Net.new()
	for k in 220:
		var i:=rng.randi_range(0,39)
		var j:=rng.randi_range(0,39)
		if i!=j: m.branch("n%d"%i,"n%d"%j,exp(rng.randf_range(-7.,7.)))
	m.supply(m.branch("n0","0"),12.6,80.)
	m.branch("n9","0",.03)
	m.solve()
	# Kirchhoff's current law at every node is the reference.
	var sums:=PackedFloat64Array()
	sums.resize(m.names.size())
	for e in m.g.size():
		var i:=m.amps(e)
		var ends:=m.ends(e)
		if ends[0]>=0: sums[ends[0]]+=i
		if ends[1]>=0: sums[ends[1]]-=i
	var worst:=0.
	for s in sums: worst=maxf(worst,absf(s))
	_check(worst<1e-6,"current balance",worst)
	# Three resistors in series and parallel, by hand.
	var h:=Net.new()
	h.supply(h.branch("a","0"),10.,1e6)
	h.branch("a","b",1./100.)
	h.branch("b","0",1./100.)
	h.branch("b","0",1./50.)
	h.solve()
	_check(absf(h.at("b")-2.5)<.001,"divider",h.at("b"))
	var x:=h.transfer("b","0")
	_check(absf(x[h.index.b]-25.)<.001,"source resistance",x[h.index.b])


func _data() -> void:
	var ends:={}
	for row in Loom.WIRES:
		_check(Loom.OHM_M.has(row[1]) and row[5]>0.,"wire row",row)
		for c in str(row[2]).split("/"): _check(Loom.COLORS.has(c),"color",row)
		for n in [row[3],row[4]]: ends[n]=int(ends.get(n,0))+1
	for id in Loom.SPLICES: _check(int(ends.get(id,0))>=2,"splice has wires",id)
	for id in Loom.GROUNDS: _check(ends.has(id),"ground used",id)
	for id in Loom.PLUGS:
		var cavities:=[]
		for line in Loom.PLUGS[id][2]: cavities.append_array(line)
		for n:String in ends:
			if Loom.plug_of(n)==id and n!="GEN.B": _check(int(n.get_slice(".",1)) in cavities,"cavity on the face",n)
	for id in Loom.JOINTS:
		for line in Loom.JOINTS[id][2]:
			for pin in line:
				var n:="%s.%d"%[id,pin]
				_check(ends.has(n)==ends.has(n+"e"),"both halves wired",n)
	for n in Loom.PCM_NAMES: _check(ends.has(n),"named cavity wired",n)
	_check(Loom.color_text("WT/OR")=="white with orange tracer","color words",Loom.color_text("WT/OR"))


func _inputs(key:int) -> Bench.Inputs:
	var x:=Bench.Inputs.new()
	x.key=key
	x.heaters=false
	x.idle=0.
	return x


func _running() -> Bench.Inputs:
	var x:=_inputs(2)
	x.rpm=800.
	x.asd=true
	x.pump=true
	x.regulated=13.9
	x.emf=13.83
	x.injector=.031
	x.dwell=.05
	x.idle=.45
	x.heaters=true
	x.o2_hot=true
	x.heater_c=600.
	x.front_v=.6
	x.oil_closed=false
	return x


func _healthy() -> void:
	var b:=Bench.new()
	b.step(_inputs(0))
	_check(not b.awake,"asleep with the key off")
	_check(_volts(b,"PCM1.29")>12. and _volts(b,"DLC.16")>12.,"battery feed with the key off")
	_check(absf(_volts(b,"PCM1.11"))<.05 and absf(_volts(b,"INJ1.2"))<.05,"switched feeds off")
	var on:=_inputs(2)
	b.step(on)
	_check(b.awake,"awake with the key on")
	for n in ["MAP.3","TPS.3","CKP.1","TIP.3","CMP.1"]:
		var v:=_volts(b,n)
		_check(v>4.5 and v<5.2,"5 V supply",[n,v])
	_check(absf(_volts(b,"CKP.3"))>4.5,"crank signal pull-up",_volts(b,"CKP.3"))
	_check(_volts(b,"OPS.1")<.1,"oil switch closed at rest")
	_check(absf(_volts(b,"INJ1.2"))<.1,"ASD off after the prime")
	# Unplugged sensors. P0118, P0108, P0123 and P0131 test steps.
	for id in ["ECT","MAP","TPS","O2F","OPS"]: b.unplugged[id]=true
	b.dirty()
	b.step(on)
	_check(b.adc("PCM2.20")>4.8 and b.adc("PCM2.20")<5.2,"ECT open reads 4.8–5.2 V",b.adc("PCM2.20"))
	_check(b.adc("PCM2.23")>4.5 and b.adc("PCM2.23")<5.2,"MAP open reads 4.5–5.2 V",b.adc("PCM2.23"))
	_check(b.adc("PCM2.21")>4.5,"TPS open above 4.5 V",b.adc("PCM2.21"))
	_check(b.adc("PCM2.31")>4.5,"O2 open above 4.5 V",b.adc("PCM2.31"))
	_check(absf(_volts(b,"O2F.3")-2.5)<.12,"O2 return bias 2.5 V",_volts(b,"O2F.3"))
	_check(_volts(b,"OPS.1")>11.,"oil signal above 11 V unplugged",_volts(b,"OPS.1"))
	# P0132: signal jumped to return reads 2.3–2.7 V.
	b.links.append(["O2F.4","O2F.3",.02])
	b.links.append(["ECT.2","ECT.1",.02])
	b.dirty()
	b.step(on)
	_check(b.adc("PCM2.31")>2.3 and b.adc("PCM2.31")<2.7,"O2 jumper",b.adc("PCM2.31"))
	_check(b.adc("PCM2.20")<1.,"ECT jumper below 1 V",b.adc("PCM2.20"))
	b.clear()
	var run:=_running()
	b.step(run)
	_check(absf(_volts(b,"BAT.+c","BAT.-c")-13.9)<.12,"charging voltage",_volts(b,"BAT.+c","BAT.-c"))
	_check(_volts(b,"GEN.B","BAT.+")<.4,"generator feed drop, P0562",_volts(b,"GEN.B","BAT.+"))
	_check(absf(_volts(b,"ENGINE","BAT.-"))<.1,"case ground drop, P0562",_volts(b,"ENGINE","BAT.-"))
	_check(b.field_duty>.05 and b.field_duty<1.,"field duty",b.field_duty)
	for n in ["PCM1.9","PCM1.18","O2F.1","GEN.1","WG.2","PUMP.1","FAN.1"]:
		_check(absf(_volts(b,n))<.35,"ground drop",[n,_volts(b,n)])
	_check(b.fuse_amps("F21")<20. and b.blown.is_empty(),"fuse 21 load",b.fuse_amps("F21"))
	run.fan=1
	b.step(run)
	var low:=b.net.amps(b._part.fan_a)
	_check(absf(low-b.net.amps(b._part.fan_b))<.01 and absf(b.net.drop(b._part.fan_a)-6.6)<.7,"low speed puts the motors in series",b.net.drop(b._part.fan_a))
	run.fan=2
	b.step(run)
	_check(b.net.drop(b._part.fan_a)>12. and b.net.drop(b._part.fan_b)>12. and b.pulled.FCR,"high speed puts them in parallel")
	_check(b.fuse_amps("F6")<30.,"fan fuse load",b.fuse_amps("F6"))
	var start:=_inputs(3)
	start.start=true
	start.cranking=true
	start.asd=true
	start.pump=true
	start.rpm=235.
	b.step(start)
	_check(b.pulled.starter and b.pulled.STR,"starter engages")
	_check(_volts(b,"BAT.+","BAT.-")>9.6,"cranking voltage",_volts(b,"BAT.+","BAT.-"))
	_check(_volts(b,"PCM1.30")>8.,"start feed at the PCM",_volts(b,"PCM1.30"))


## Tool 8815 in place of the PCM. Every circuit reads below 5 ohms to the
## part that it feeds and above 100 kilohms to ground with the part off.
func _pinout() -> void:
	var b:=Bench.new()
	b.box="pinout"
	for id in Loom.PLUGS:
		if not id.begins_with("PCM"): b.unplugged[id]=true
	for id in Loom.RELAYS: b.relays[id]="out"
	b.blown={"F21":true,"F9":true,"F4":true,"F14":true,"F22":true,"F23":true,"F6":true}
	b.dirty()
	b.step(_inputs(0))
	var paths:=0
	for n:String in Loom.PCM_NAMES:
		# Walk the loom outward from the cavity.
		var seen:={n:true}
		var edge:=[n]
		while not edge.is_empty():
			var at:String=edge.pop_back()
			for i in Loom.wires_at(at):
				var other:String=Loom.WIRES[i][4] if Loom.WIRES[i][3]==at else Loom.WIRES[i][3]
				for q in [other,other+"e" if Loom.JOINTS.has(Loom.plug_of(other)) and not other.ends_with("e") else other.trim_suffix("e")]:
					if not seen.has(q):
						seen[q]=true
						edge.append(q)
		for q:String in seen:
			if Loom.PLUGS.has(Loom.plug_of(q)) and not q.begins_with("PCM") and q!="GEN.B":
				paths+=1
				var r:=_ohms(b,n,q)
				_check(r<5.,"circuit below 5 ohms",[n,q,r])
		var grounded:=seen.has("G102") or seen.has("G103") or seen.has("G105") or seen.has("G302")
		var r:=_ohms(b,n,"BODY")
		if grounded: _check(r<.5,"ground circuit",[n,r])
		else: _check(r>1e5,"circuit isolated above 100 kilohms",[n,r])
	_check(paths>60,"paths traced",paths)
	b.clear()
	b.step(_inputs(0))
	for row in [["PDC.34","PDC.38",60.,85.,"P0685"],["PDC.59","PDC.63",70.,90.,"P0627"],["PDC.64","PDC.65",60.,85.,"P0480"],
			["PDC.33","PDC.29",60.,95.,"P0645"],["COIL.2","COIL.3",.45,.65,"8I-2"],["O2F.2","O2F.1",3.,4.,"P0032"],
			["O2R.2","O2R.1",4.,5.,"P0038"],["NVLD.3","NVLD.1",7.5,8.5,"P0499"],["IAC.1","IAC.2",8.7,10.7,"P0508"]]:
		var r:=_ohms(b,row[0],row[1])
		_check(r>=row[2] and r<=row[3],"part resistance "+row[4],r)
	_check(absf(Bench.thermistor(25.)-1e4)<1.,"thermistor at 25 °C")
	_check(Bench.thermistor(100.)>640. and Bench.thermistor(100.)<720.,"thermistor at 100 °C",Bench.thermistor(100.))


func _shorts() -> void:
	var b:=Bench.new()
	var on:=_running()
	# A shorted 5 V supply takes down its own sensors, not the other supply.
	b.links.append(["MAP.3","BODY",.05])
	b.dirty()
	b.step(on)
	_check(_volts(b,"TPS.3")<.5 and _volts(b,"TIP.3")>4.5,"shared 5 V supply",[_volts(b,"TPS.3"),_volts(b,"TIP.3")])
	_check(absf(b.net.amps(b._part.five_a))<.2,"supply limits its current",b.net.amps(b._part.five_a))
	b.clear()
	# A chafed feed opens its own fuse and nothing upstream of it.
	b.links.append(["COIL.2","ENGINE",.03])
	b.dirty()
	for i in 20: b.step(on,.05)
	_check(b.blown.keys()==["F21"],"fuse 21 opens",b.blown)
	_check(_volts(b,"PCM1.29")<1. and not b.awake,"PCM loses its battery feed")
	_check(_volts(b,"PCM1.11")>11.,"run-start feed survives")
	b.clear()
	# A corroded ground lifts everything that shares it.
	on.fan=2
	b.earths["G102"]=.05
	b.dirty()
	b.step(on)
	_check(_volts(b,"PCM1.9")>.9 and _volts(b,"FAN.1")>.9,"shared ground rises",_volts(b,"PCM1.9"))
	_check(absf(_volts(b,"WG.2"))<.3,"other ground stays down",_volts(b,"WG.2"))
	b.clear()
	# Voltage drop appears only across the bad section, only under load.
	on.fan=0
	var row:=Wiring.row_at("PUMP.4")
	b.wires[row]={"ohms":.8}
	b.dirty()
	b.step(on)
	var across:=_volts(b,"C105.2","PUMP.4")
	_check(across>2. and _volts(b,"PDC.61","C105.2")<.4,"drop in the bad section",across)
	on.pump=false
	b.step(on)
	_check(absf(_volts(b,"C105.2","PUMP.4"))<.01,"no drop without current")


func _meter() -> void:
	var b:=Bench.new()
	var x:=_running()
	b.step(x)
	_check(absf(_read(b,Dvom.HERTZ,"INJ1.1")-800./120.)<.01,"injector frequency",_read(b,Dvom.HERTZ,"INJ1.1"))
	_check(absf(_read(b,Dvom.DUTY,"INJ1.1")-96.9)<.2,"injector duty",_read(b,Dvom.DUTY,"INJ1.1"))
	_check(absf(_read(b,Dvom.HERTZ,"CKP.3")-800./60.*32.)<.1,"crank frequency",_read(b,Dvom.HERTZ,"CKP.3"))
	_check(absf(_read(b,Dvom.HERTZ,"GEN.2")-250.)<.1,"field frequency",_read(b,Dvom.HERTZ,"GEN.2"))
	_check(is_nan(_read(b,Dvom.HERTZ,"BAT.+")),"no frequency on the battery")
	_check(is_nan(_ohms(b,"INJ1.2","INJ1.1")) or _ohms(b,"INJ1.2","INJ1.1")<20.,"ohms on a live circuit")
	_check(is_nan(_ohms(b,"BAT.+","BAT.-")),"ohms across a battery")
	# Two instants, on and off, must average to the DC reading.
	meter.mode=Dvom.VOLTS
	meter.red="INJ1.1"
	meter.black="BAT.-"
	var wave:=meter.levels(b)
	var mean:float=wave.high*wave.duty+wave.low*(1.-wave.duty)
	_check(absf(mean-_volts(b,"INJ1.1"))<.08,"average of the wave",[mean,_volts(b,"INJ1.1"),wave])
	_check(wave.low<.6 and wave.high>12.5,"injector levels",wave)
	# A 10 megohm input pulls down a one megohm source by a tenth.
	b.unplugged["O2F"]=true
	b.dirty()
	b.step(x)
	var real:=b.v("O2F.4")
	_check(absf(_volts(b,"O2F.4")/real-10./11.)<.005,"meter loading",[_volts(b,"O2F.4"),real])
	b.clear()
	b.step(x)
	meter.mode=Dvom.AMPS
	meter.clamp=Wiring.row_at("PUMP.4")
	meter.held={}
	_check(absf(meter.read(b).value-b.net.amps(b._part.pump))<.02,"clamp on the pump feed",meter.read(b).value)
	_check(Dvom._show(12.3456,"V").text=="12.35" and Dvom._show(.0123,"V").text=="12.3" and Dvom._show(5e7,"Ω").text=="OL" and Dvom._show(12345.,"Ω").text=="12.35","display counts")


func _sim() -> EngineSim:
	var s:=EngineSim.new()
	for i in 60: s.tick(1./60.)
	return s


func _run(s:EngineSim,seconds:float) -> void:
	for i in int(seconds*60.): s.tick(1./60.)


## Each row cuts, grounds or corrodes one circuit on a warm running engine.
func _codes() -> void:
	for row in [
			["open","MAP.1",0.,"P0108"],["ground","MAP.1","BODY","P0107"],["open","MAP.3",0.,"P0107"],
			["open","TPS.2",0.,"P0123"],["ground","TPS.2","BODY","P0122"],
			["open","ECT.2",0.,"P0118"],["ground","ECT.2","BODY","P0117"],["open","ECT.1",0.,"P0118"],
			["open","IAT.1",0.,"P0113"],["ground","IAT.1","BODY","P0112"],
			["open","TIP.1",0.,"P1190"],["ground","TIP.1","BODY","P1189"],
			["open","INJ2.1",0.,"P0202"],["open","COIL.1",0.,"P2305"],["open","COIL.3",0.,"P2302"],
			["open","GEN.2",0.,"P0622"],["open","PDC.63",0.,"P0627"],["open","PDC.65",0.,"P0480"],
			["open","PDC.69",0.,"P0481"],["open","OPS.1",0.,""],["ground","OPS.1","BODY","P0522"],
			["open","O2F.2",0.,"P0031"],["open","O2R.2",0.,"P0037"],["open","IAC.1",0.,"P0508"],
			["open","AAT.1",0.,"P0073"],["ground","AAT.1","BODY","P0072"],
			["open","BTS.1",0.,"P0517"],["ground","BTS.1","BODY","P0516"]]:
		var s:=_sim()
		s.wiring.fault(row[0],row[1],row[2])
		_run(s,4.)
		var found:=s.obd.records.has(row[3]) if row[3] else s.obd.records.is_empty()
		_check(found,"%s at %s sets %s"%[row[0],row[1],row[3] if row[3] else "nothing"],[s.obd.records.keys(),s.reason])
		s.free()
	# No code, only a stall: the pump wire behind a healthy relay.
	var s:=_sim()
	s.wiring.fault("open","PUMP.4")
	_run(s,12.)
	_check(not s.running and not s.obd.records.has("P0627"),"pump feed open stalls without a relay code",[s.running,s.obd.records.keys(),s.liquid.rail_kpa])
	s.free()
	s=_sim()
	s.wiring.unplug("CKP")
	_run(s,2.)
	_check(not s.running,"crank sensor unplugged stops the engine")
	s.wiring.unplug("CKP",false)
	_check(s.request_start(true),"starts again")
	_run(s,2.5)
	_check(s.running,"runs again after reconnecting",s.reason)
	s.wiring.fault("open","STA.S")
	s.key_off()
	_check(not s.request_start(true) and s.reason=="Starter does not engage","open solenoid wire",s.reason)
	s.wiring.repair()
	s.wiring.fault("fuse","F21")
	# The PCM grounds the starter relay coil, 8W-21-3, and has lost its feed.
	_check(not s.request_start(true),"no cranking without fuse 21",s.reason)
	s.free()
	# Charging lead open: the battery carries the load and the voltage falls.
	s=_sim()
	s.wiring.fault("open","GEN.B")
	_run(s,14.)
	_check(s.pcm.battery_v<12.6 and not s.pcm.charging,"battery discharges",s.pcm.battery_v)
	s.free()


## A meter on a sound harness must not change the engine at all.
func _same_engine() -> void:
	var a:=_sim()
	var b:=_sim()
	b.wiring.open=true
	for i in 600:
		var pedal:=.5*(1.+sin(i*.02))
		a.throttle=pedal
		b.throttle=pedal
		a.tick(1./60.)
		b.tick(1./60.)
	_check(a.state.rpm==b.state.rpm and a.pcm.stft==b.pcm.stft and a.liquid.coolant_c==b.liquid.coolant_c and b.obd.records.is_empty(),"meter leaves the engine alone",[a.state.rpm,b.state.rpm,a.pcm.stft,b.pcm.stft,b.obd.records.keys(),b.pcm.loom])
	_check(b.wiring.bench.awake,"meter sees a live loom",[b.running,b.reason,b.pcm.key,b.wiring.bench.v("PCM1.29"),a.running,a.reason])
	a.free()
	b.free()


## Every hidden fault leaves something that a meter or the codes can find.
func _practice() -> void:
	var kinds:={}
	for i in 60:
		var w:=Wiring.new()
		w.hide(i)
		_check(w.secret.size()==1 and not Wiring.describe(w.secret[0]).is_empty(),"hidden fault",w.secret)
		kinds[w.secret[0][0]]=true
		_check(w.altered(),"hidden fault acts")
		w.repair()
		_check(not w.altered(),"repair clears it")
	_check(kinds.size()>=6,"variety",kinds.keys())
	# The workshop faults are visible to the meter.
	var s:=_sim()
	s.wiring.open=true
	s.set_fault("injector1",true)
	_run(s,.3)
	var b=s.wiring.bench
	_check(absf(b.load_amps("INJ1"))<.001 and absf(b.load_amps("INJ2"))>.001,"open injector in the loom")
	s.repair_all()
	s.set_fault("ect_lo",true)
	_run(s,.3)
	_check(b.adc("PCM2.20")<.1,"grounded coolant signal in the loom",b.adc("PCM2.20"))
	s.free()


func _solve(s:EngineSim) -> void:
	s.wiring.open=true
	s.wiring._dirty=true
	s.wiring.solve(s)


## One wire at a time. Only work on the damaged wire helps, a poor splice
## leaves resistance and the wrong gauge drops more voltage and heats up.
func _repairs() -> void:
	var s:=_sim()
	var w=s.wiring
	var hands=w.hands
	var fixed:=0
	for row in Loom.WIRES.size():
		var end:String=Loom.WIRES[row][4] if "." in str(Loom.WIRES[row][4]) else Loom.WIRES[row][3]
		if not "." in end or Repairs.wiring_row(end)!=row: continue
		w.fault("ohms",end,4.)
		_check(hands.splice(row,"solder",s).helped and w.faults.is_empty(),"splice mends the wire",Repairs.wire_name(row))
		_check(absf(w.joints[row].ohms-.0009)<1e-6,"solder joint",w.joints[row])
		hands.rewire(row,Loom.WIRES[row][1],s)
		_check(w.joints.is_empty() and w.gauges.is_empty() and not w.altered(),"new wire leaves no trace",Repairs.wire_name(row))
		fixed+=1
	_check(fixed>100,"wires that can be mended one by one",fixed)
	# Work in the wrong place counts and mends nothing.
	w.fault("open","TPS.2")
	hands.spare=0
	_check(not hands.splice(Repairs.wiring_row("TPS.3"),"solder",s).helped and w.faults.size()==1 and hands.spare==1,"wrong wire")
	_check(not hands.terminal("TPS.2",s).helped,"a terminal can't mend a broken wire")
	_check(hands.splice(Repairs.wiring_row("TPS.2"),"solder",s).helped and w.faults.is_empty(),"right wire")
	w.repair()
	# Each other kind of damage has its own repair.
	w.fault("pin","CKP.3",INF)
	_check("backed out" in hands.look("CKP.3",s) and hands.terminal("CKP.3",s).helped and w.faults.is_empty(),"terminal")
	w.fault("earth","G102",1.2)
	_check("corrosion" in hands.look("G102",s) and hands.clean("G102",s).helped and w.faults.is_empty(),"ground")
	w.fault("post","BAT.+",.2)
	_check(hands.clean("BAT.+",s).helped and w.faults.is_empty(),"battery post")
	w.fault("relay","ASD","coil")
	_check(hands.relay("ASD",s).helped and w.faults.is_empty(),"relay")
	w.fault("winding","INJ1",INF)
	_check(hands.part("INJ1",s).helped and w.faults.is_empty(),"injector")
	w.fault("open","ECT.2")
	_check("Nothing to see" in hands.look("ECT.2",s),"a break inside the insulation stays hidden")
	w.repair()
	# The workshop faults are mended through the same wire.
	s.set_fault("map_lo",true)
	_check("rubbed through" in hands.look("MAP.1",s),"chafed wire seen")
	_check(hands.splice(Repairs.wiring_row("MAP.1"),"solder",s).helped and not s.faults.has("map_lo"),"workshop fault mended in the loom")
	w.repair()
	# A loose terminal opens only while it moves.
	w.fault("loose","MAP.1",.03)
	_solve(s)
	var before:float=w.bench.adc("PCM2.23")
	_check(not hands.wiggle("TPS.2") and hands.wiggle("MAP.1"),"wiggle test finds the wire")
	_solve(s)
	_check(before<2.5 and w.bench.adc("PCM2.23")>4.5,"signal jumps while it moves",[before,w.bench.adc("PCM2.23")])
	w.repair()
	# Twisted strands: hardly any drop at first, more after miles.
	var feed:=Repairs.wiring_row("PUMP.4")
	_solve(s)
	var sound:=_volts(w.bench,"C105.2","PUMP.4")
	hands.splice(feed,"twist",s)
	_solve(s)
	var fresh:=_volts(w.bench,"C105.2","PUMP.4")-sound
	for i in 3000: hands.warm(.05,3000.)
	_solve(s)
	var aged:=_volts(w.bench,"C105.2","PUMP.4")-sound
	_check(fresh>.05 and fresh<.3 and aged>fresh+1.,"twisted joint gets worse",[fresh,aged])
	_check("taped joint" in hands.look("PUMP.4",s),"taped joint seen")
	hands.rewire(feed,22,s)
	_solve(s)
	var thin:=_volts(w.bench,"C105.2","PUMP.4")
	hands.rewire(feed,Loom.WIRES[feed][1],s)
	_solve(s)
	var right:=_volts(w.bench,"C105.2","PUMP.4")
	var share:float=Loom.OHM_M[22]/Loom.OHM_M[Loom.WIRES[feed][1]]
	_check(absf(thin/right-share)<.12*share,"thin wire drops more",[thin,right,share])
	w.repair()
	# An oversized fuse no longer protects the wire behind it.
	hands.fuse("F21",80,s)
	w.fault("ground","PCM1.29","BODY")
	var chafed:=Repairs.wiring_row("PCM1.29")
	for i in 900:
		s.tick(1./60.)
		if not w.melted.is_empty(): break
	_check(not w.melted.is_empty() and not w.bench.blown.has("F21"),"the wire burns before the wrong fuse",[w.melted,w.bench.blown,hands.warmth(chafed)])
	s.free()
	s=_sim()
	s.wiring.fault("ground","PCM1.29","BODY")
	_run(s,4.)
	_check(s.wiring.melted.is_empty() and s.wiring.bench.blown.has("F21"),"the right fuse saves the wire",[s.wiring.melted,s.wiring.bench.blown])
	s.free()


## The steps between two points add up to one reading across both, and only
## the bad section goes over its limit.
func _drop_table() -> void:
	var s:=_sim()
	_run(s,1.)
	_solve(s)
	var b=s.wiring.bench
	var hands=s.wiring.hands
	for pair in [["BAT.+","PUMP.4c"],["PUMP.1c","BAT.-"],["BAT.+","INJ1.2c"],["GEN.B","BAT.+"],["COIL.2c","BAT.+"],["PCM1.9c","BAT.-"],["O2F.1c","BAT.-"],["WG.2c","BAT.-"]]:
		var rows:Array=hands.drops(pair[0],pair[1])
		_check(rows.size()>1,"path found",pair)
		if rows.is_empty(): continue
		var whole:float=b.net.at(pair[0])-b.net.at(pair[1])
		_check(absf(rows[-1].total-whole)<1e-4,"steps add up",[pair,rows[-1].total,whole])
		var bad:=rows.filter(func(r:Dictionary) -> bool: return r.bad)
		_check(bad.is_empty(),"sound circuit within its limits",[pair,bad])
	_check(hands.path("BAT.+","KS.1").is_empty(),"no path to a circuit that the feed can't reach")
	s.wiring.fault("ohms","PUMP.4",.8)
	_solve(s)
	var over:Array=hands.drops("BAT.+","PUMP.4c").filter(func(r:Dictionary) -> bool: return r.bad)
	_check(over.size()==1 and over[0].kind=="wire" and over[0].id==Repairs.wiring_row("PUMP.4"),"only the bad wire is flagged",over)
	s.wiring.repair()
	s.wiring.fault("earth","G102",.15)
	_solve(s)
	over=hands.drops("PCM1.9c","BAT.-").filter(func(r:Dictionary) -> bool: return r.bad)
	_check(over.size()==1 and over[0].kind=="ground","only the bad ground is flagged",over)
	s.free()


## Every guided test passes on a sound car and fails with the fault that it
## is meant to find.
func _guided() -> void:
	var s:=_sim()
	_run(s,3.)
	var read:=func(id:String) -> String:
		var t:=Guide.find(id)
		Guide.prepare(t,s)
		_run(s,2.5)
		s.wiring.solve(s)
		s.wiring.meter.held={}
		return Guide.judge(t,s.wiring.meter.read(s.wiring.bench)).state
	var ids:={}
	for t in Guide.TESTS:
		_check(not ids.has(t[0]) and t.size()==13,"guided test row",t[0])
		ids[t[0]]=true
		_check(read.call(t[0])=="ok","sound car passes "+t[0],[s.wiring.meter.held.get("text",""),Guide.range_text(t)])
	Guide.leave(s)
	_check(not s.wiring.altered(),"guided tests put everything back")
	for row in [["bat_pos","post","BAT.+",.01],["bat_neg","post","BAT.-",.01],["ground_engine","earth","G104",.01],["starter_feed","ohms","STA.B",.02],
			["starter_sol","open","STA.S",0.],["gen_drop","ohms","GEN.B",.2],["gen_case","earth","G104",.05],["pcm_batt","open","PCM1.29",0.],
			["pcm_ign","open","PCM1.11",0.],["pcm_gnd1","earth","G102",.05],["asd_out","relay","ASD","open"],["asd_drop","ohms","INJ1.2",20.],
			["asd_coil","relay","ASD","coil"],["five_tps","ground","TPS.3","BODY"],["five_tip","open","TIP.3",0.],["gnd_k4","open","TPS.1",0.],
			["tps_sig","ground","TPS.2","BODY"],["tps_open","open","TPS.2",0.],["map_sig","open","MAP.3",0.],["map_open","ground","MAP.1","BODY"],
			["ect_open","open","ECT.2",0.],["iat_open","ground","IAT.1","BODY"],["ckp_5","open","CKP.1",0.],["ckp_pull","open","CKP.3",0.],
			["ckp_hz","open","CKP.3",0.],["cmp_5","open","CMP.1",0.],["cmp_pull","ground","CMP.3","BODY"],["o2_heat","winding","O2F",INF],
			["o2_ret","open","O2F.3",0.],["inj_feed","open","INJ1.2",0.],["inj_ohm","winding","INJ1",INF],["iac_ohm","winding","IAC",INF],
			["wg_feed","open","WG.2",0.],["surge_feed","open","SURGE.2",0.],["pump_gnd","ohms","PUMP.1",.2],["pump_coil","relay","FPR","coil"],
			["fan_coil","relay","FLR","coil"],["fan_feed","fuse","F6",0.],["oil_pull","open","OPS.1",0.],["nvld_ohm","winding","NVLD",INF]]:
		s.wiring.repair()
		s.repair_all()
		s.wiring.fault(row[1],row[2],row[3])
		var state:String=read.call(row[0])
		_check(state in ["low","high"],"%s finds %s at %s"%[row[0],row[1],row[2]],[state,s.wiring.meter.held.get("text",""),s.reason])
		Guide.leave(s)
	s.free()


## Traces against the values that they come from.
func _scope() -> void:
	var tooth:=0
	var edges:=0
	var was:=Scope.crank_tooth(359.99)
	for i in 3600:
		var on:=Scope.crank_tooth(i*.1)
		if on: tooth+=1
		if on!=was: edges+=1
		was=on
	_check(edges==64,"32 teeth and 32 notches a turn, 14-29",edges)
	var poles:=0
	was=Scope.cam_south(719.99)
	for i in 7200:
		var on:=Scope.cam_south(i*.1)
		if on!=was: poles+=1
		was=on
	_check(poles==14,"fourteen poles, 8I-5",poles)
	var s:=_sim()
	_run(s,2.)
	_solve(s)
	var b=s.wiring.bench
	var scope=s.wiring.scope
	scope.spark=s.pcm.advance_deg
	scope.sweep=6
	scope.leads=[["CKP.3","CKP.2"],["CMP.3","CMP.2"],["INJ1.1","BAT.-"],["COIL.3","BAT.-"]]
	var began:=Time.get_ticks_usec()
	var out:Array=scope.capture(b,s.state.crank_deg)
	var took:=(Time.get_ticks_usec()-began)*.001
	_check(took<80.,"capture time in ms",took)
	_check(absf(scope.rate(0)-s.state.rpm/60.*32.)<.04*s.state.rpm/60.*32.,"crank rate on the screen",[scope.rate(0),s.state.rpm/60.*32.])
	_check(out[0].hi>4.4 and out[0].lo<.6,"crank levels",[out[0].lo,out[0].hi])
	_check(out[2].lo<.8 and out[2].hi>50.,"injector pulls down and kicks back",[out[2].lo,out[2].hi])
	_check(out[3].hi>150.,"coil firing line on a slow sweep",out[3].hi)
	scope.clear()
	scope.leads[0]=["INJ1.1","BAT.-"]
	scope.clamps[1]=Repairs.wiring_row("INJ1.1")
	scope.sweep=3
	scope.trigger=0
	scope.rising=false
	out=scope.capture(b,s.state.crank_deg)
	_check(out[1].hi>.8 and out[1].hi<1.3 and out[1].lo>-.05,"injector current",[out[1].lo,out[1].hi])
	# An open injector leaves a flat line at the driver and no current.
	s.wiring.fault("winding","INJ1",INF)
	_solve(s)
	out=scope.capture(b,s.state.crank_deg)
	_check(out[1].hi<.05 and out[0].hi<2.,"open injector",[out[0].hi,out[1].hi])
	s.wiring.repair()
	# Ripple on the MAP trace comes from the plenum wave.
	scope.clear()
	scope.leads[0]=["MAP.1","MAP.2"]
	scope.sweep=6
	for i in 180: scope.ripple.append(3.*sin(TAU*i/45.))
	_solve(s)
	out=scope.capture(b,s.state.crank_deg)
	_check(absf((out[0].hi-out[0].lo)-6.*.01725)<.03,"pressure pulses reach the sensor",out[0].hi-out[0].lo)
	s.free()
