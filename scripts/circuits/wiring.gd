## Couples the loom to the running engine. The workshop faults that already
## exist appear in the wiring too, so a meter finds them. A wire, plug, fuse
## or ground changed here acts through the voltages it leaves at the PCM and
## at each part. Trouble codes follow from those voltages alone.
extends RefCounted

const Bench = preload("res://scripts/circuits/bench.gd")
const Dvom = preload("res://scripts/circuits/dvom.gd")
const Loom = preload("res://scripts/circuits/loom.gd")
const Scope = preload("res://scripts/circuits/lab_scope.gd")
const Repairs = preload("res://scripts/circuits/repairs.gd")
const RATE := .05
const SIGNALS := {"tps":"PCM2.21","map":"PCM2.23","tip":"PCM1.23","ect":"PCM2.20",
	"iat":"PCM2.30","knock":"PCM2.25","front":"PCM2.31","rear":"PCM2.33","air":"PCM1.22","cell":"PCM3.32"}

## Existing faults and the wiring condition that each one describes.
## [kind, target, value]. Kinds follow fault().
const WORKSHOP := {
	"wg_coil":["winding","WG",INF],"bypass":["winding","SURGE",INF],"purge_coil":["winding","PURGE",INF],
	"injector1":["winding","INJ1",INF],"injector2":["winding","INJ2",INF],
	"injector3":["winding","INJ3",INF],"injector4":["winding","INJ4",INF],
	"fan_low":["relay","FLR","coil"],"fan_high":["relay","FHR","coil"],
	"map_hi":["power","MAP.1","S123"],"map_lo":["ground","MAP.1","BODY"],
	"tip_hi":["power","TIP.1","S122"],"tip_lo":["ground","TIP.1","BODY"],
	"tps_hi":["power","TPS.2","S123"],"tps_lo":["ground","TPS.2","BODY"],
	"iat_hi":["open","IAT.1",0],"iat_lo":["ground","IAT.1","BODY"],
	"ect_hi":["open","ECT.2",0],"ect_lo":["ground","ECT.2","BODY"],
	"knock_low":["ground","KS.1","BODY"],"knock":["power","KS.1","S123"],
	"oil_wire":["ground","OPS.1","BODY"],"ckp":["open","CKP.3",0],"cmp":["open","CMP.3",0],
	"fuel_relay":["open","PDC.63",0],"generator":["open","GEN.2",0],
	"front_low":["ground","O2F.4","BODY"],"front_high":["power","O2F.4","S123"],
	"rear_low":["ground","O2R.4","BODY"],"rear_high":["power","O2R.4","S123"],
}

var bench:=Bench.new()
var meter:=Dvom.new()
var scope:=Scope.new()
var hands:=Repairs.new(self)
var faults:=[] # [kind, target, value] placed from the circuit screens
var links:=[] # Jumper wires and test lamp
var unplugged:={}
var joints:={} # Wire row: {join, ohms} left by repairs
var gauges:={} # Wire row: gauge, where it differs from the diagram
var melted:={} # Wire row: true
var shake:=0. # Seconds for which a loose terminal stays open
var guide_out:={} # Unplugged by a guided test
var crank_hold:=false # A test holds the key at start with fuel and spark off
var box:=""
var open:=false # A meter or box is connected
var secret:=[]
var log:=PackedStringArray()
var _clock:=0.
var _workshop:={}
var _dirty:=true
var _relays:=-1 # Relay commands behind the last solution
var _crank:=false
var _dice:=RandomNumberGenerator.new() # Own dice, so practice cases repeat


static func row_at(node:String) -> int:
	for i in Loom.WIRES.size():
		if Loom.WIRES[i][3]==node or Loom.WIRES[i][4]==node: return i
	return -1


func altered() -> bool:
	if not (faults.is_empty() and links.is_empty() and unplugged.is_empty() and secret.is_empty() and bench.blown.is_empty()): return true
	if box=="pinout" or not (gauges.is_empty() and melted.is_empty() and bench.ratings.is_empty()): return true
	for row in joints:
		if joints[row].ohms>.02: return true
	return false


## The scan tool drives an output. Solve so its current can be read.
var testing := false
## The meter card is open over the 3D engine.
var probing := false


func touch() -> void:
	_dirty=true


func busy() -> bool:
	return open or testing or probing or altered()


## Kinds: open, ohms, ground, power, pair, pin, loose, plug, fuse, relay, earth,
## post, winding.
func fault(kind:String,target:Variant,value:Variant=0.) -> void:
	remove(kind,target)
	faults.append([kind,target,value])
	_dirty=true


func remove(kind:String,target:Variant) -> void:
	for i in range(faults.size()-1,-1,-1):
		if faults[i][0]==kind and str(faults[i][1])==str(target): faults.remove_at(i)
	_dirty=true


func unplug(id:String,out:=true) -> void:
	if out: unplugged[id]=true
	else: unplugged.erase(id)
	_dirty=true


func connect_box(kind:String) -> void:
	box=kind
	_dirty=true


func link(a:String,b:String,ohms:=.02) -> void:
	links.append([a,b,ohms])
	_dirty=true


func unlink() -> void:
	links.clear()
	_dirty=true


func replace_fuses() -> void:
	bench.blown.clear()
	bench._heat.clear()
	bench.events.clear()
	_dirty=true


func repair() -> void:
	faults.clear()
	links.clear()
	unplugged.clear()
	secret.clear()
	joints.clear()
	gauges.clear()
	melted.clear()
	bench.ratings.clear()
	hands._warm.clear()
	shake=0.
	box=""
	replace_fuses()


## One hidden fault for practice. Seeded so that a class can share it.
func hide(seed_value:=-1) -> void:
	var rng:=RandomNumberGenerator.new()
	if seed_value>=0: rng.seed=seed_value
	else: rng.randomize()
	_dice.seed=rng.seed+1
	repair()
	var signal_ends:=["TPS.2","TPS.3","TPS.1","MAP.1","MAP.3","MAP.2","ECT.2","ECT.1","IAT.1","IAT.2","TIP.1","TIP.3","TIP.2",
		"CKP.3","CKP.1","CKP.2","CMP.3","CMP.1","CMP.2","OPS.1","KS.1","O2F.4","O2F.3","O2R.4","O2F.2","O2R.2","O2F.1","O2R.1"]
	var power_ends:=["INJ1.1","INJ2.1","INJ3.1","INJ4.1","INJ1.2","INJ2.2","INJ3.2","INJ4.2","COIL.1","COIL.3","COIL.2",
		"GEN.2","GEN.1","WG.1","WG.2","SURGE.1","SURGE.2","PURGE.1","PURGE.2","IAC.1","IAC.2","PUMP.4","PUMP.1","FAN.4","FAN.1","FAN.3",
		"PDC.38","PDC.36","PDC.63","PDC.65","PDC.69"]
	match rng.randi_range(0,8):
		0,1: secret=[["open",_pick(rng,signal_ends+power_ends),0.]]
		2: secret=[["ground",_pick(rng,signal_ends),"BODY"]]
		3: secret=[["ohms",_pick(rng,power_ends),[3.,8.,20.][rng.randi_range(0,2)]]]
		4: secret=[["earth",_pick(rng,["G102","G103","G302"]),[.4,1.2,3.][rng.randi_range(0,2)]]]
		5: secret=[["pin",_pick(rng,signal_ends+power_ends),INF]]
		6: secret=[["relay",_pick(rng,["ASD","FPR","FLR","FHR"]),_pick(rng,["coil","open"])]]
		7: secret=[["loose",_pick(rng,signal_ends+power_ends),.03]]
		8: secret=[["pin",_pick(rng,power_ends),[2.,6.,15.][rng.randi_range(0,2)]]]
	_dirty=true


static func _pick(rng:RandomNumberGenerator,from:Array) -> Variant:
	return from[rng.randi_range(0,from.size()-1)]


static func describe(item:Array) -> String:
	var kind:String=item[0]
	var name:=str(item[1])
	if item[1] is int:
		var w:Array=Loom.WIRES[item[1]]
		name="%s %d %s between %s and %s"%[w[0],w[1],w[2],w[3],w[4]]
	elif kind in ["open","ohms","ground","power","pair"]:
		var w:Array=Loom.WIRES[row_at(item[1])]
		name="%s %d %s at %s"%[w[0],w[1],w[2],Loom.label(item[1])]
	elif kind=="pin" or kind=="loose": name=Loom.label(item[1])
	elif kind=="relay": name=Loom.RELAYS[item[1]][0]
	elif kind=="fuse": name=Loom.FUSES[item[1]][0]
	elif kind=="earth": name="Ground "+str(item[1])
	match kind:
		"open": return name+" open"
		"ohms": return "%s, %.1f Ω added"%[name,float(item[2])]
		"ground": return name+" shorted to ground"
		"power": return "%s shorted to %s"%[name,item[2]]
		"pair": return "%s shorted to %s"%[name,Loom.label(str(item[2]))]
		"pin": return name+(" terminal backed out" if float(item[2])==INF else ", %.1f Ω in the terminal"%float(item[2]))
		"loose": return name+" terminal spread, opens when it moves"
		"relay": return name+{"coil":" coil open","open":" contacts do not close","closed":" contacts stuck closed","out":" removed"}[item[2]]
		"earth": return name+(" off" if float(item[2])==INF else ", %.1f Ω of corrosion"%float(item[2]))
		"winding": return "%s winding %s"%[name,"open" if float(item[2])==INF else "%.1f Ω"%float(item[2])]
		"post": return "%s, %.2f Ω at the clamp"%[Loom.label(name),float(item[2])]
	return name


func _apply(list:Array) -> void:
	for item in list:
		var target:Variant=item[1]
		var row:int=target if target is int else (row_at(target) if target is String and str(target).contains(".") else -1)
		var spot:String=Loom.WIRES[row][3] if target is int else str(target)
		match item[0]:
			"open": _wire(row)["open"]=true
			"ohms": _wire(row)["ohms"]=float(item[2])
			"ground","power","pair":
				# Short the end nearest the part, where a loom chafes.
				bench.links.append([spot,str(item[2]),.05 if item[0]!="pair" else .02])
			"pin": bench.pins[target]=item[2]
			"loose": bench.pins[target]=INF if shake>0. else maxf(bench.pins.get(target,0.),float(item[2]))
			"plug": bench.unplugged[target]=true
			"fuse": bench.blown[target]=true
			"relay": bench.relays[target]=item[2]
			"earth": bench.earths[target]=item[2]
			"post": bench.posts[target]=item[2]
			"winding": bench.windings[target]=item[2]


func _wire(row:int) -> Dictionary:
	if not bench.wires.has(row): bench.wires[row]={}
	return bench.wires[row]


func _rebuild(active:Dictionary) -> void:
	var blown:=bench.blown.duplicate()
	var heat:=bench._heat.duplicate()
	var notes:=bench.events.duplicate()
	bench.clear()
	bench.blown=blown
	bench._heat=heat
	bench.events=notes
	bench.box=box
	for id in unplugged: bench.unplugged[id]=true
	var shop:=[]
	for id:String in active:
		if WORKSHOP.has(id): shop.append(WORKSHOP[id])
	_apply(shop)
	_apply(faults)
	_apply(secret)
	for row in links: bench.links.append(row)
	for row in joints: _wire(row)["joint"]=joints[row].ohms
	for row in gauges: _wire(row)["gauge"]=gauges[row]
	for row in melted: _wire(row)["open"]=true
	bench.dirty()
	_workshop=active.duplicate()
	_dirty=false


func _read(sim) -> Bench.Inputs:
	var x:=Bench.Inputs.new()
	var p=sim.pcm
	var air=sim.turbo
	var heat=sim.liquid
	var held:bool=crank_hold and p.key and not sim.running
	x.key=0 if not p.key else (3 if sim.cranking or _crank or held else 2)
	x.rpm=sim.state.rpm if not held else 235.
	x.mph=sim.road_speed_mph()
	x.cranking=p.starter_active or _crank or held
	x.start=sim.cranking or _crank or held
	x.asd=p.asd
	x.pump=p.pump_relay
	x.fan=p.fan_stage
	x.regulated=13.9 if sim.running else 0.
	# Surface charge holds a charging battery near the set point.
	x.emf=11.1+1.6*p.battery_soc
	if p.charging: x.emf=13.83
	x.injector=p.duty
	x.only=p.forced.get("only",-1)
	x.cut=p.forced.get("cut",-1)
	x.share=p.forced.get("share",0.)
	x.dwell=clampf(.0036*x.rpm/60.,0.,.6)
	x.gate=p.gate_duty if p.asd else 0.
	x.surge=p.forced.get("surge",1. if p.asd and air.bypass_open>.5 else 0.)
	x.tip_solenoid=p.forced.get("tip",0.)
	x.purge=p.purge_duty
	x.idle=clampf(.22+p.idle_area*.0085,.2,.78) if p.key and (sim.running or p.forced.has("iac")) else 0.
	x.heaters=p.asd and p.key
	x.throttle=(.64+3.58*sim.throttle)/5.
	x.map=clampf(.56+.01725*air.manifold.kpa(),.79,4.88)/5.
	x.tip=clampf(.56+.01725*air.tip_port_kpa(),.13,4.88)/5.
	x.ect_c=heat.coolant_c
	x.iat_c=air.intercooler_out_temp_c
	x.air_c=heat.ambient_c
	x.front_v=p._front_signal
	x.rear_v=p._rear_signal
	x.o2_hot=p.sensor_c>=315.
	x.heater_c=clampf(p.sensor_c,25.,900.)
	x.oil_closed=p.oil_closed
	var crank:float=sim.state.crank_deg
	x.tooth=fposmod(crank*32./360.,1.)<.5
	x.cam_tooth=fposmod(crank/180.,1.)<.5
	x.brake=sim.state.drive.brake
	x.clutch=sim.state.drive.pedal>.9
	return x


func advance(dt:float,sim) -> void:
	if not busy():
		if not sim.pcm.loom.is_empty(): sim.pcm.loom={}
		return
	_clock+=dt
	if _clock<RATE and not _dirty and _workshop==sim.faults: return
	_shake(_clock,sim)
	hands.warm(_clock,sim.state.rpm)
	solve(sim,_clock)
	_clock=0.


## A loose terminal opens for moments while the engine shakes the harness.
func _shake(dt:float,sim) -> void:
	var loose:=false
	for list in [faults,secret]:
		for item in list:
			if item[0]=="loose": loose=true
	if not loose: return
	if shake>0.:
		shake-=dt
		if shake<=0.: _dirty=true
	elif sim.state.rpm>0. and _dice.randf()<dt*(.12+sim.state.rpm*1e-4):
		shake=.06+.2*_dice.randf()
		_dirty=true


## A relay has switched since the last solution. Its load must not run on the
## voltages from before.
func stale(sim) -> bool:
	return busy() and _relays!=_commands(sim)


func _commands(sim) -> int:
	var p=sim.pcm
	return int(p.asd)|int(p.pump_relay)<<1|int(p.fan_stage)<<2|int(p.starter_active)<<4


func solve(sim,dt:=0.) -> void:
	_relays=_commands(sim)
	if _dirty or _workshop!=sim.faults: _rebuild(sim.faults)
	var before:=bench.events.size()
	bench.step(_read(sim),dt)
	if bench.events.size()>before:
		bench.step(_read(sim))
	sim.pcm.loom=_compare(sim) if altered() else {}


## The starter turns only if its relay and solenoid both pull in.
func can_crank(sim) -> bool:
	if not altered(): return true
	_crank=true
	solve(sim)
	var ok:bool=bench.pulled.get("starter",false) and bench.net.at("STA.B")-bench.net.at("ENGINE")>6.
	_crank=false
	return ok


## List only the circuits that differ from a sound loom. The controller
## keeps its own fast readings for everything else.
func _compare(sim) -> Dictionary:
	var out:={}
	var x:=bench.inputs
	var n:=bench.net
	if not bench.awake: out["dead"]=true
	var nominal:={"tps":x.throttle*5.02,"map":x.map*5.02,"tip":x.tip*5.02,"knock":2.5}
	for id in ["ect","iat"]:
		var r:=Bench.thermistor(x.ect_c if id=="ect" else x.iat_c)
		nominal[id]=5.02*r/(r+1e4)
	nominal["air"]=5.02*Bench.thermistor(x.air_c)/(Bench.thermistor(x.air_c)+1.25e4)
	nominal["cell"]=5.02*Bench.thermistor(x.air_c)/(Bench.thermistor(x.air_c)+1e4)
	for id in ["front","rear"]: nominal[id]=2.5+(x.front_v if id=="front" else x.rear_v)
	for id in SIGNALS:
		var volts:=bench.adc(SIGNALS[id])
		if id in ["front","rear"] and not x.o2_hot: continue
		if absf(volts-nominal[id])>.06: out[id]=volts
	var oil:=bench.adc("PCM1.20")
	if absf(oil-(0. if x.oil_closed else bench.adc("PCM1.29")))>1.2: out["oil"]=oil*.36
	# Hall outputs average 2.7 V while the shaft turns.
	if x.rpm>0.:
		if absf(bench.adc("PCM2.35")-2.68)>.6: out["ckp"]=true
		if absf(bench.adc("PCM2.34")-2.68)>.6: out["cmp"]=true
	var sensed:=bench.adc("PCM1.29")
	var posts:=n.at("BAT.+")-n.at("BAT.-")
	if posts-sensed>.35: out["supply"]=maxf(0.,sensed)
	for item in [["asd_circuit","PCM3.3"],["pump_circuit","PCM3.37"],["fan_low","PCM3.6"],["fan_high","PCM3.4"]]:
		if not _coil_sound(item[1]): out[item[0]]=false
	if x.asd and bench.adc("PCM3.19")<5. and bench.adc("PCM3.28")<5.: out["asd_output"]=false
	var feed:=n.at("S121")-n.at("PCM")
	if x.asd and feed<6.: out["no_power"]=true
	elif x.asd and sensed-feed>.6: out["injector_v"]=feed
	if x.only>=0 and x.asd:
		if absf(bench.load_amps("INJ%d"%(x.only+1)))/maxf(.001,x.share)<.55: out["injectors"]=1<<x.only
	elif x.injector>.002:
		var bad:=0
		for i in 4:
			if i==x.cut: continue
			if absf(bench.load_amps("INJ%d"%(i+1)))/x.injector<.55: bad|=1<<i
			elif absf(bench.load_amps("INJ%d"%(i+1)))/x.injector>3.: bad|=1<<i
		if bad: out["injectors"]=bad
	if x.dwell>.002 and x.asd:
		var bad:=0
		for i in 2:
			# Under about 6.5 A at the end of dwell the spark fails.
			if absf(bench.load_amps("COIL",i))/x.dwell<2.8: bad|=1<<i
		if bad: out["coils"]=bad
	if x.pump:
		var at_pump:=n.drop(bench._part.pump)
		if posts-at_pump>1.9: out["pump_v"]=maxf(0.,at_pump)
	if x.fan>0:
		var share:=.5*(absf(n.drop(bench._part.fan_a))+absf(n.drop(bench._part.fan_b)))/maxf(1.,posts)
		out["fan_drive"]=clampf(smoothstep(.02,1.,share)*1.08,0.,1.)
	if x.regulated>0. and x.rpm>600.:
		if bench.load_amps("GEN")<.12: out["field"]=false
		if n.source[bench._part.generator]<1. or n.at("GEN.B")-n.at("BAT.+")>1.5: out["no_charge"]=true
	if x.gate>.05 and absf(bench.load_amps("WG"))<.2*x.gate: out["gate"]=false
	if x.surge>.5 and absf(bench.load_amps("SURGE"))<.2: out["surge"]=false
	if x.key>1 and not _coil_sound("PCM1.15"): out["tip_coil"]=false
	if x.purge>.02 and absf(bench.load_amps("PURGE"))<.2*x.purge: out["purge"]=false
	if x.idle>.05: out["idle_a"]=absf(bench.load_amps("IAC"))
	if x.heaters and bench.adc("PCM3.19")>5.:
		if absf(bench.load_amps("O2F"))<.5: out["heat_front"]=false
		if absf(bench.load_amps("O2R"))<.4: out["heat_rear"]=false
	return out


## The controller watches its own driver pin. With the driver off the relay
## coil brings it to battery voltage. With the driver on it sits near zero.
func _coil_sound(pin:String) -> bool:
	if not bench.awake: return true
	var volts:=bench.adc(pin)
	var on:=false
	for id in bench._driver:
		if bench._driver[id][4]==pin: on=bench.net.g[bench._driver[id][0]]>0.
	if not on: return volts>6.
	return volts>.12 and volts<3.
