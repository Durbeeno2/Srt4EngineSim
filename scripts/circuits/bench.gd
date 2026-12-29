## Live circuits for the 2.4L turbo loom. The controller's commands and the
## physical condition of each sensor go in. Every terminal voltage and wire
## current comes out of one nodal solution, so a corroded ground, an open
## or a short acts on everything that shares the circuit. Driver and pull-up
## resistances inside the PCM are estimates checked against the readings
## that the 2004 diagnostic book expects with each part unplugged.
extends RefCounted

const Loom = preload("res://scripts/circuits/loom.gd")
const Net = preload("res://scripts/circuits/network.gd")
const OPEN := INF
const PICK_UP := 7.2 # Relay coil volts, estimated.
const DROP_OUT := 2.4
const FUSE_OHMS := .004
const EARTH_OHMS := .0002 # A clean eyelet, a clean battery post
const POST_OHMS := .0001

## What the rest of the simulation tells the wiring.
class Inputs:
	var key := 2 # 0 off, 1 accessory, 2 run, 3 start
	var rpm := 0.
	var mph := 0.
	var emf := 12.65 # Battery at rest for its state of charge
	var regulated := 0. # Generator set point, zero when the PCM asks for no charge
	var asd := false
	var pump := false
	var start := false
	var fan := 0
	var compressor := false
	var injector := 0. # Duty of one injector
	var dwell := 0. # Duty of one coil
	var surge := 0.
	var gate := 0.
	var tip_solenoid := 0.
	## Scan tool: the only injector pulsed, the one shut off, and its share of time on.
	var only := -1
	var cut := -1
	var share := 0.
	func injector_duty(i:int) -> float:
		if only>=0: return share if i==only else 0.
		return 0. if i==cut else injector
	var purge := 0.
	var idle := .45
	var heaters := true
	var throttle := .64/5. # Sensor outputs as a fraction of their supply
	var map := .46
	var tip := .46
	var ect_c := 90.
	var iat_c := 25.
	var air_c := 25.
	var front_v := .45
	var rear_v := .45
	var o2_hot := false
	var heater_c := 25. # Heater element
	var oil_closed := true
	var tooth := false # Hall outputs pulled low
	var cam_tooth := false
	var speed_tooth := false
	var brake := false
	var clutch := false
	var cranking := false


var net:=Net.new()
var inputs:=Inputs.new()
## Injected faults. Wires by row, everything else by its id.
var wires:={} # row: {open,ohms,short,short_ohms,gauge,joint}
var pins:={} # terminal: extra ohms, INF when backed out
var unplugged:={} # Plug id, or "@ASD" for a relay out of its socket
var blown:={}
var relays:={} # id: "out", "coil", "open" or "closed"
var earths:={} # ground id: extra ohms
var posts:={} # "BAT.+" or "BAT.-": extra ohms
var ratings:={} # Fuse id: amps, where someone fitted another size
var windings:={} # "INJ1", "COIL.0": ohms, INF when open
var links:=[] # Jumpers and tool leads: [a,b,ohms]
var box:="" # "", "pinout" for tool 8815 without a PCM, "inline" with it
var awake:=false
var pulled:={} # Relay state after settling
var events:=PackedStringArray()
var revision:=0
var _seen:=-1
var _fixed:=0
var _wire:=PackedInt32Array()
var _pin:={}
var _fuse:={}
var _relay:={}
var _earth:={}
var _post:={}
var _load:={}
var _pull:=[] # [branch, volts, ohms, kind]
var _driver:={} # id: [branch, on ohms, load ohms, high side]
var _part:={}
var _heat:={}
var _limit:={}
var field_duty:=0. # Set by the regulator inside the PCM, 250 times a second


func _init() -> void:
	_build()


func _add(a:String,b:String,ohms:=OPEN) -> int:
	return net.branch(a,b,0. if ohms==OPEN else 1./ohms)


func _build() -> void:
	for row in Loom.WIRES: _wire.append(_add(row[3],row[4],Loom.ohms(row)))
	# Every plug terminal gets a second node on the part it plugs into.
	var plugs:={}
	for row in Loom.WIRES:
		for n:String in [row[3],row[4]]:
			var id:=Loom.plug_of(n)
			if (Loom.PLUGS.has(id) and n!="GEN.B") or (id=="PDC" and n!="PDC.B"): plugs[n]=true
			elif Loom.JOINTS.has(id): plugs[n.trim_suffix("e")]=true
	for id in Loom.RELAYS:
		for cavity:int in Loom.RELAYS[id].slice(1): plugs["PDC.%d"%cavity]=true
	for n:String in plugs:
		_pin[n]=_add(n,n+("e" if Loom.JOINTS.has(Loom.plug_of(n)) else "c"),Loom.CONTACT)
	for id in Loom.FUSES:
		if id!="FB10": _add("PDC.B",id+".a",.0002)
		_fuse[id]=_add(id+".a",id+".b",FUSE_OHMS)
	for id in Loom.GROUNDS: _earth[id]=_add(id,Loom.GROUNDS[id][0],EARTH_OHMS)
	for p in ["BAT.+","BAT.-"]: _post[p]=_add(p,p+"c",POST_OHMS)
	# Battery, starter and generator. The negative post is the reference.
	_part.battery=_add("BAT.+","0")
	_add("BAT.-","0",1e-5)
	_part.generator=_add("GEN.B","ENGINE")
	_part.motor=_add("STA.B","ENGINE")
	_part.solenoid=_add("STA.S","ENGINE",1.05)
	for id in Loom.LOADS:
		var items:=[]
		for row in Loom.LOADS[id]: items.append(_add(row[0]+"c",row[1]+"c",row[2]))
		_load[id]=items
	for id in Loom.RELAYS:
		var r:Array=Loom.RELAYS[id]
		var c:=func(k:int) -> String: return "PDC.%dc"%r[k]
		_relay[id]=[_add(c.call(1),c.call(2),Loom.RELAY_OHMS),_add(c.call(3),c.call(4)),_add(c.call(3),c.call(5))]
	_build_parts()
	_build_pcm()
	_fixed=net.g.size()


func _build_parts() -> void:
	# Throttle track 4 kilohms with a series wiper. Hall chips draw 10 mA.
	_part.track_high=_add("TPS.3c","TPS.wiper")
	_part.track_low=_add("TPS.wiper","TPS.1c")
	_add("TPS.wiper","TPS.2c",800.)
	for id in ["MAP","TIP"]:
		_add(id+".3c",id+".2c",700.)
		_part[id]=_add(id+".1c",id+".2c")
	_part.ect=_add("ECT.2c","ECT.1c")
	_part.iat=_add("IAT.1c","IAT.2c")
	_part.aat=_add("AAT.1c","AAT.2c")
	_part.bts=_add("BTS.1c","BTS.2c")
	for id in ["CKP","CMP","VSS"]:
		_add(id+".1c",id+".2c",500.)
		_part[id]=_add(id+".3c",id+".2c")
	_add("KS.1c","KS.2c",4.8e6)
	for id in ["O2F","O2R"]: _part[id]=_add(id+".4c",id+".3c")
	_part.oil=_add("OPS.1c","ENGINE")
	_add("PSP.1c","PSP.2c",.05)
	_add("ACH.1c","ACH.2c",.05)
	_add("ACL.1c","ACL.2c",.05)
	_part.request=_add("HVAC","BODY")
	_part.brake_rest=_add("BRK.6c","BRK.5c")
	_part.brake_lamp=_add("BRK.1c","BRK.2c")
	_add("LAMPS","BODY",2.2)
	_part.clutch_up=_add("CLU.1c","CLU.2c")
	_part.clutch_down=_add("CLU.3c","CLU.2c")
	_part.leak=_add("NVLD.2c","NVLD.1c",.2)
	_part.pump=_add("PUMP.4c","PUMP.1c")
	_add("PUMP.3c","PUMP.2c",110.)
	_part.fan_a=_add("FAN.4c","FAN.3c")
	_part.fan_b=_add("FAN.2c","FAN.1c")
	# Ignition switch, 8W-10-11. Contacts by key position.
	_part.key=[_add("IGN.1c","IGN.2c"),_add("IGN.1c","IGN.6c"),_add("IGN.1c","IGN.7c"),
		_add("IGN.9c","IGN.8c"),_add("IGN.4c","IGN.3c")]


func _build_pcm() -> void:
	for pin in [9,18]: _add("PCM1.%dc"%pin,"PCM",.003)
	_part.sense_a=_add("PCM2.27c","PCM",.012)
	_part.sense_b=_add("PCM3.17c","PCM",.012)
	_part.feed=_add("PCM1.29c","PCM")
	_add("PCM1.11c","PCM",120.)
	_add("PCM1.30c","PCM",1e4)
	for pin in [19,28]: _add("PCM3.%dc"%pin,"HIGH",.01)
	_add("HIGH","PCM",5e3)
	_part.five_a=_add("PCM2.29c","PCM")
	_part.five_b=_add("PCM1.27c","PCM")
	# Signal pull-ups. The diagnostic book reads 4.5–5.2 V at an unplugged
	# sensor, 2.5 V on the O₂ return and above 11 V at the oil switch.
	for row in [["PCM2.20",5.,1e4],["PCM2.30",5.,1e4],["PCM1.22",5.,1e4],["PCM3.32",5.,1e4],
			["PCM2.21",5.,1e6],["PCM2.23",5.,2.2e5],["PCM1.23",5.,2.2e5],
			["PCM2.35",5.,2200.],["PCM2.34",5.,2200.],["PCM1.13",5.,2200.],
			["PCM2.31",5.,1e6],["PCM2.33",5.,1e6],["PCM2.32",2.5,47.],
			["PCM2.25",2.5,1e5],["PCM2.24",0.,10.],["PCM1.20",12.,1000.],["PCM3.30",12.,1000.],
			["PCM3.24",12.,1000.],["PCM3.23",12.,1000.],["PCM3.26",12.,1000.],["PCM3.21",12.,1000.],
			["PCM3.35",12.,1000.]]:
		_pull.append([_add(row[0]+"c","PCM"),row[1],row[2]])
	# [pin, on ohms, load ohms]. The high side feeds from the ASD output.
	# A coil ramps to about 7.5 A within its dwell. 2.9 ohms gives the
	# average of that ramp, not the resistance of the transistor.
	for row in [["INJ1","PCM2.14",.25,12.],["INJ2","PCM2.13",.25,12.],["INJ3","PCM2.12",.25,12.],["INJ4","PCM2.11",.25,12.],
			["COIL1","PCM2.10",2.9,.55],["COIL2","PCM2.9",2.9,.55],["ASD","PCM3.3",2.5,75.],["FPR","PCM3.37",2.5,75.],
			["STR","PCM3.38",2.5,75.],["FLR","PCM3.6",2.5,75.],["FHR","PCM3.4",2.5,37.5],["ACR","PCM3.11",2.5,75.],
			["SURGE","PCM1.17",.6,27.],["TIPS","PCM1.15",.6,27.]]:
		_driver[row[0]]=[_add(row[1]+"c","PCM"),row[2],row[3],false,row[1]]
	for row in [["O2F","PCM2.18",.15,3.5],["O2R","PCM2.17",.15,4.5],["FIELD","PCM2.19",.1,2.9],["GATE","PCM1.28",.4,27.],
			["IDLE","PCM2.38",.5,10.2],["PURGE","PCM3.20",.5,25.5],["LEAK","PCM3.8",.5,8.]]:
		_driver[row[0]]=[_add("HIGH",row[1]+"c"),row[2],row[3],true,row[1]]
	_add("PCM2.28c","PCM",.5)
	_add("PCM3.29c","PCM",.5)


## Chrysler's thermistor table: 10 kilohms at 25 °C and 0.64–0.72 at 100 °C.
static func thermistor(c:float) -> float:
	return 1e4*exp(3950.*(1./(c+273.15)-1./298.15))


func dirty() -> void:
	revision+=1


func clear() -> void:
	for d in [wires,pins,unplugged,blown,relays,earths,posts,windings]: d.clear()
	links.clear()
	events.clear()
	_heat.clear()
	box=""
	dirty()


func healthy() -> bool:
	for d in [wires,pins,unplugged,blown,relays,earths,posts,windings]:
		if not d.is_empty(): return false
	return links.is_empty() and box!="pinout"


## Resistances which only move when a fault, lead or plug changes.
func _set_fixed() -> void:
	net.truncate(_fixed)
	for i in _wire.size():
		var f:Dictionary=wires.get(i,{})
		var r:float=Loom.ohms(Loom.WIRES[i])+float(f.get("ohms",0.))+float(f.get("joint",0.))
		if f.has("gauge"): r+=(Loom.OHM_M[int(f.gauge)]-Loom.OHM_M[Loom.WIRES[i][1]])*float(Loom.WIRES[i][5])
		net.g[_wire[i]]=0. if f.get("open",false) else 1./r
		if f.has("short"): _add(Loom.WIRES[i][3],f.short,float(f.get("short_ohms",.05)))
	for n:String in _pin:
		var extra:float=pins.get(n,0.)
		var id:=Loom.plug_of(n)
		var out:bool=unplugged.has(id) or extra==INF or (box=="pinout" and id.begins_with("PCM"))
		if id=="PDC":
			for r in Loom.RELAYS:
				if (relays.get(r,"")=="out" or unplugged.has("@"+r)) and int(n.get_slice(".",1)) in Loom.RELAYS[r].slice(1): out=true
		net.g[_pin[n]]=0. if out else 1./(Loom.CONTACT+extra)
	for id in _fuse: net.g[_fuse[id]]=0. if blown.has(id) else 1./FUSE_OHMS
	for id in _earth:
		var extra:float=earths.get(id,0.)
		net.g[_earth[id]]=0. if extra==INF else 1./(EARTH_OHMS+extra)
	for p in _post:
		var extra:float=posts.get(p,0.)
		net.g[_post[p]]=0. if extra==INF else 1./(POST_OHMS+extra)
	for id in _load:
		for k in _load[id].size():
			var key:String=id if _load[id].size()==1 else "%s.%d"%[id,k]
			var r:float=windings.get(key,Loom.LOADS[id][k][2])
			net.g[_load[id][k]]=0. if r==INF else 1./maxf(r,.02)
	for id in _relay: net.g[_relay[id][0]]=0. if relays.get(id,"")=="coil" else 1./Loom.RELAY_OHMS
	for row in links: _add(row[0],row[1],maxf(.0005,float(row[2])))
	_seen=revision


func _switch(e:int,on:bool,ohms:=.01) -> void:
	net.g[e]=1./ohms if on else 0.


## Average conductance of a driver chopping an inductive load. The node
## then carries the same average volts and amps as the real waveform.
func _chop(id:String,duty:float) -> void:
	var d:Array=_driver[id]
	var on:=clampf(duty,0.,1.) if awake else 0.
	var load_ohms:float=d[2]
	var name:String={"IDLE":"IAC","GATE":"WG","FIELD":"GEN","COIL1":"COIL.0","COIL2":"COIL.1"}.get(id,id)
	var actual:float=windings.get(name,INF)
	if actual<load_ohms: load_ohms=actual
	net.g[d[0]]=0. if on<.002 else 1./((load_ohms+d[1])/on-load_ohms)


func _set_live(x:Inputs) -> void:
	var feed:=net.at("PCM1.29c")-net.at("PCM")
	awake=feed>6. and net.at("PCM1.11c")-net.at("PCM")>5.
	var bat:int=_part.battery
	net.supply(bat,x.emf,1./.0115)
	for k in 5:
		var on:bool=[x.key>=2,x.key==3,x.key==1 or x.key==2,x.key==2,x.key==1 or x.key==2][k]
		_switch(_part.key[k],on,.006)
	net.g[_part.feed]=1./42. if awake else 1e-4
	var five:=5.02 if awake else 0.
	for key in ["five_a","five_b"]:
		var e:int=_part[key]
		if awake and _limit.get(key,false):
			# A shorted supply folds back to a constant 150 mA.
			net.g[e]=1e-5
			net.source[e]=.15
		else: net.supply(e,five,2. if awake else 1e-4)
	for row in _pull:
		var v:float=row[1]
		if v==12.: v=maxf(0.,feed)
		net.supply(row[0],v if awake else 0.,1./row[2])
	# Parts
	var ratio:=clampf(x.throttle,.005,.995)
	net.g[_part.track_high]=1./(4000.*(1.-ratio))
	net.g[_part.track_low]=1./(4000.*ratio)
	for id in ["MAP","TIP"]:
		var span:=net.at(id+".3c")-net.at(id+".2c")
		var out:=clampf(x.map if id=="MAP" else x.tip,.02,.98)*span
		# Without its supply the chip holds the signal line low, P0107.
		net.supply(_part[id],out if span>3.5 else 0.,1./120. if span>3.5 else 1./2500.)
	net.g[_part.ect]=1./thermistor(x.ect_c)
	net.g[_part.iat]=1./thermistor(x.iat_c)
	# PL 24, ambient sensor. 9–11 kilohms at 20 °C.
	net.g[_part.aat]=1./(thermistor(x.air_c)*.8)
	net.g[_part.bts]=1./thermistor(x.air_c)
	for row in [["CKP",x.tooth,.5],["CMP",x.cam_tooth,.5],["VSS",x.speed_tooth,.5]]:
		var id:String=row[0]
		var alive:=net.at(id+".1c")-net.at(id+".2c")>3.5
		var turning:=x.rpm>0. if id!="VSS" else x.mph>.5
		var part:float=row[2] if turning else float(row[1])
		net.g[_part[id]]=0. if not alive or part<=0. else 1./((2200.+140.)/part-2200.)
	# The printed heater resistance is cold. A hot element draws far less.
	for id in ["O2F","O2R"]:
		var cold:float=windings.get(id,Loom.LOADS[id][0][2])
		net.g[_load[id][0]]=0. if cold==INF else 1./maxf(.02,cold*(1.+.0022*(x.heater_c-25.)))
	for id in ["O2F","O2R"]:
		net.supply(_part[id],x.front_v if id=="O2F" else x.rear_v,1./5000. if x.o2_hot else 5e-8)
	_switch(_part.oil,x.oil_closed,.4)
	_switch(_part.request,x.compressor,.1)
	_switch(_part.brake_rest,not x.brake,.03)
	_switch(_part.brake_lamp,x.brake,.03)
	_switch(_part.clutch_up,not x.clutch,.03)
	_switch(_part.clutch_down,x.clutch,.03)
	# Motors. Back EMF follows a square-law load.
	_motor(_part.fan_a,.42,12.)
	_motor(_part.fan_b,.42,12.)
	_motor(_part.pump,.75,6.6)
	var engaged:=net.at("STA.S")-net.at("ENGINE")>7.
	pulled.starter=engaged
	_switch(_part.motor,engaged and x.cranking,.066)
	# 8F-27. The PCM feeds battery voltage to the field and compares system
	# voltage with its target. Output needs both field current and speed.
	# The output curve is an estimate for a 90 amp machine.
	var field:=maxf(0.,net.amps(_load.GEN[0]))
	var ceiling:=lerpf(38.,90.,smoothstep(600.,2600.,x.rpm))
	var output:=0.
	if x.regulated>0. and x.rpm>450.:
		var short:=x.regulated-(net.at("BAT.+c")-net.at("BAT.-c"))
		var need:=maxf(0.,net.source[_part.generator]+short*55.)
		field_duty=clampf(lerpf(field_duty,need/ceiling*4.3/4.1,.7),.06,1.)
		output=clampf(need,0.,ceiling*clampf((field-.05)/4.1,0.,1.))
	else: field_duty=.2 if awake and x.rpm>0. else 0.
	net.g[_part.generator]=1e-6
	net.source[_part.generator]=output
	# Relays
	for id in _relay:
		var e:Array=_relay[id]
		var v:=absf(net.drop(e[0]))
		var on:bool=v>PICK_UP or (pulled.get(id,false) and v>DROP_OUT)
		var state:String=relays.get(id,"")
		if state=="open": on=false
		elif state=="closed": on=true
		pulled[id]=on
		_switch(e[1],on)
		_switch(e[2],not on and state!="open")
	_chop("ASD",1. if x.asd else 0.)
	_chop("FPR",1. if x.pump else 0.)
	_chop("STR",1. if x.start else 0.)
	_chop("FLR",1. if x.fan>0 else 0.)
	_chop("FHR",1. if x.fan>1 else 0.)
	_chop("ACR",1. if x.compressor else 0.)
	for i in 4: _chop("INJ%d"%(i+1),x.injector_duty(i))
	_chop("COIL1",x.dwell)
	_chop("COIL2",x.dwell)
	_chop("SURGE",x.surge)
	_chop("TIPS",x.tip_solenoid)
	_chop("GATE",x.gate)
	_chop("PURGE",x.purge)
	_chop("IDLE",x.idle)
	# The leak-detection solenoid holds at about 150 mA once it has pulled in.
	_chop("LEAK",.1 if x.rpm>450. else 0.)
	_chop("FIELD",field_duty)
	_chop("O2F",.9 if x.heaters else 0.)
	_chop("O2R",.9 if x.heaters else 0.)


func _motor(e:int,armature:float,rated:float) -> void:
	var v:=absf(net.drop(e))
	if v<.4:
		net.g[e]=1./armature
		return
	# Solve V = E + R·I with I proportional to the square of E.
	var top:=13.5-armature*rated
	var k:=rated/(top*top)
	var back:=(-1.+sqrt(1.+4.*armature*k*v))/(2.*armature*k)
	net.g[e]=maxf(.05,k*back*back)/v


func step(x:Inputs,dt:=0.) -> void:
	inputs=x
	if _seen!=revision: _set_fixed()
	if net.volts.size()!=net.names.size():
		net.volts.resize(net.names.size())
	for tries in 24:
		var before:=net.volts.duplicate()
		var old:=[pulled.duplicate(),awake,_limit.duplicate()]
		_set_live(x)
		net.solve()
		for key in ["five_a","five_b"]:
			var e:int=_part[key]
			if not awake: _limit[key]=false
			elif _limit.get(key,false): _limit[key]=net.drop(e)<4.6
			else: _limit[key]=-net.amps(e)>.15
		var change:=0.
		for i in before.size(): change=maxf(change,absf(before[i]-net.volts[i]))
		if change<.003 and old[0]==pulled and old[1]==awake and old[2]==_limit: break
	_protect(dt)


## A fuse opens on heat, not at its rating. 1.35 times its rating takes
## many seconds and a dead short is immediate.
func _protect(dt:float) -> void:
	for id in _fuse:
		var rating:=float(ratings.get(id,Loom.FUSES[id][1]))
		var over:=absf(net.amps(_fuse[id]))/rating
		var heat:float=_heat.get(id,0.)
		if over>1.35: heat+=dt*over*over*.35
		else: heat=maxf(0.,heat-dt*.2)
		_heat[id]=heat
		if (over>6. or heat>1.) and not blown.has(id):
			blown[id]=true
			events.append("%s opened at %.0f A" % [Loom.FUSES[id][0],over*rating])
			dirty()


## Switched branches as [branch, on ohms, duty, hertz, id]. A rate of zero
## means that neither manual prints it. 250 Hz field, 8F-27. 200 Hz purge,
## 25-17. The crank ring has 32 teeth and notches, 14-29. The cam magnet has
## fourteen poles, 8I-4, so seven pulses for each turn of the cam.
func signals() -> Array:
	var out:=[]
	var x:=inputs
	for i in 4: out.append([_driver["INJ%d"%(i+1)][0],.25,x.injector_duty(i) if awake else 0.,x.rpm/120. if x.only<0 else 4.,"INJ%d"%(i+1)])
	for i in 2: out.append([_driver["COIL%d"%(i+1)][0],.12,x.dwell if awake else 0.,x.rpm/60.,"COIL%d"%(i+1)])
	for row in [["SURGE",x.surge,0.],["TIPS",x.tip_solenoid,0.],["GATE",x.gate,0.],["PURGE",x.purge,200.],
			["IDLE",x.idle,0.],["FIELD",field_duty,250.],["O2F",.9 if x.heaters else 0.,0.],["O2R",.9 if x.heaters else 0.,0.]]:
		var d:Array=_driver[row[0]]
		out.append([d[0],d[1],row[1] if awake else 0.,row[2],row[0]])
	if x.rpm>0.:
		out.append([_part.CKP,140.,.5 if net.g[_part.CKP]>0. else 0.,x.rpm/60.*32.,"CKP"])
		out.append([_part.CMP,140.,.5 if net.g[_part.CMP]>0. else 0.,x.rpm/120.*7.,"CMP"])
	if x.mph>.5: out.append([_part.VSS,140.,.5 if net.g[_part.VSS]>0. else 0.,0.,"VSS"])
	return out


## Lead voltage with one switched branch fully open and fully on, everything
## else at its average. A rank-one update saves another solve. [param x] is
## transfer() for the lead pair, or empty.
func two_levels(row:Array,a:int,b:int) -> PackedFloat64Array:
	var e:int=row[0]
	var ends:=net.ends(e)
	var y:=net.transfer(net.names[ends[0]] if ends[0]>=0 else "0",net.names[ends[1]] if ends[1]>=0 else "0")
	var va:=(net.volts[ends[0]] if ends[0]>=0 else 0.)-(net.volts[ends[1]] if ends[1]>=0 else 0.)
	var z:=(y[ends[0]] if ends[0]>=0 else 0.)-(y[ends[1]] if ends[1]>=0 else 0.)
	var out:=PackedFloat64Array()
	for target:float in [0.,1./float(row[1])]:
		var d:float=target-net.g[e]
		var i:float=-d*(va-(net.source[e]/net.g[e] if net.g[e]>0. else 0.))/(1.+d*z)
		out.append(net.volts[a]-net.volts[b]+(y[a]-y[b])*i)
	# The branch itself, for the size of a switching spike
	for target:float in [0.,1./float(row[1])]:
		var d:float=target-net.g[e]
		out.append(va+z*(-d*(va-(net.source[e]/net.g[e] if net.g[e]>0. else 0.))/(1.+d*z)))
	return out


func v(id:String) -> float:
	return net.at(id)


## Volts seen by the converter, measured from the PCM's own ground.
func adc(pin:String) -> float:
	return net.at(pin+"c")-net.at("PCM")


func wire_amps(row:int) -> float:
	return net.amps(_wire[row])


func load_amps(id:String,part:=0) -> float:
	return net.amps(_load[id][part])


func fuse_amps(id:String) -> float:
	return net.amps(_fuse[id])
