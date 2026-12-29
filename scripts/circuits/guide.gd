## Guided circuit tests. Each one names the key position, what to unplug,
## ("@ASD" is a relay out of its socket), where the leads go, the range a sound circuit gives and what a reading
## outside it means. Sources are the 2004 manual (8F, 8I, 8W) and the 2004
## NGC diagnostic book. "Workshop" marks a usual limit that neither prints.
extends RefCounted

const Dvom = preload("res://scripts/circuits/dvom.gd")
enum {OFF,ON,RUN,CRANK}
const KEYS := ["Key off","Key on, engine off","Engine running","Hold the key at start"]

## [id, circuit, title, key, unplug, meter mode, red, black, low, high, source, reading low, reading high]
const TESTS := [
	["bat_rest","Battery","Battery at rest",OFF,[],Dvom.VOLTS,"BAT.+","BAT.-",12.2,12.9,"8F-11, 12.4 V is 75 % charge","The battery is under half charged. Charge it before any other test.","A charger is connected or the battery was charged moments ago."],
	["bat_crank","Battery","Battery while cranking",CRANK,[],Dvom.VOLTS,"BAT.+","BAT.-",9.6,12.4,"8F-34, not below 9.6 V","The battery is weak or the starter draws too much.","The starter draws almost nothing. It isn't turning the engine."],
	["bat_pos","Battery","Positive clamp",CRANK,[],Dvom.VOLTS,"BAT.+","BAT.+c",-.01,.05,"8F-33, post and clamp must not differ","The leads are the wrong way round.","Poor contact between the clamp and the post. Clean both."],
	["bat_neg","Battery","Negative clamp",CRANK,[],Dvom.VOLTS,"BAT.-c","BAT.-",-.01,.05,"8F-33, post and clamp must not differ","The leads are the wrong way round.","Poor contact between the clamp and the post. Clean both."],
	["ground_engine","Battery","Engine ground under load",CRANK,[],Dvom.VOLTS,"ENGINE","BAT.-",-.01,.2,"8F-33, up to 0.2 V","The leads are the wrong way round.","The ground cable at the engine is loose or corroded."],
	["starter_feed","Starter","Starter cable",CRANK,[],Dvom.VOLTS,"BAT.+","STA.B",-.01,.4,"8F-33, up to 0.2 V at the cable and 0.2 V at the studs","The leads are the wrong way round.","Resistance in the battery cable or at the starter stud."],
	["starter_sol","Starter","Solenoid feed",CRANK,[],Dvom.VOLTS,"STA.S","BAT.-",7.,12.6,"Workshop, at least 7 V to pull in","No feed from the starter relay. Test the relay, fuse 9 and the T40 wire.","Reads higher than the battery can supply. Check the leads."],
	["charge","Charging","Charging voltage",RUN,[],Dvom.VOLTS,"BAT.+","BAT.-",13.2,15.1,"8F-27, target set by battery temperature","The generator isn't charging. Test the field circuit and the output wire.","Overcharging. The PCM isn't controlling the field."],
	["gen_drop","Charging","Generator output wire",RUN,[],Dvom.VOLTS,"GEN.B","BAT.+",-.02,.4,"Diagnostic book, below 0.4 V","The generator gives no output.","Resistance between the generator stud and the battery."],
	["gen_case","Charging","Generator case ground",RUN,[],Dvom.VOLTS,"ENGINE","BAT.-",-.05,.1,"Diagnostic book, below 0.1 V","The leads are the wrong way round.","Resistance between the engine and the battery negative post."],
	["gen_field","Charging","Field driver",RUN,[],Dvom.DUTY,"GEN.2","BAT.-",3.,98.,"8F-27, switched 250 times a second","The field gets no drive. Test the K20 wire.","The field is always on. The generator can't keep up."],
	["pcm_batt","PCM power","Battery feed",OFF,[],Dvom.VOLTS,"PCM1.29","BAT.-",11.,13.2,"8W-30, fuse 21","No battery feed. Test fuse 21 and the A14 wire at splice S106.","The engine is running."],
	["pcm_ign","PCM power","Ignition feed",ON,[],Dvom.VOLTS,"PCM1.11","BAT.-",10.5,13.2,"8W-30, fuse block 10","No run feed. Test fuse 10, S109 and the ignition switch.","The engine is running."],
	["pcm_gnd1","PCM power","Ground, cavity 9",RUN,[],Dvom.VOLTS,"PCM1.9","BAT.-",-.02,.2,"Workshop, up to 0.2 V under load","The leads are the wrong way round.","Resistance in the Z11 wire or at ground G102."],
	["pcm_gnd2","PCM power","Ground, cavity 18",RUN,[],Dvom.VOLTS,"PCM1.18","BAT.-",-.02,.2,"Workshop, up to 0.2 V under load","The leads are the wrong way round.","Resistance in the Z12 wire, at S107 or at ground G102."],
	["asd_out","ASD relay","ASD output at the PCM",RUN,[],Dvom.VOLTS,"PCM3.19","BAT.-",11.,15.1,"Diagnostic book, above 11.0 V","The relay doesn't close or the A142 wire is open.","Overcharging."],
	["asd_drop","ASD relay","Drop to the injectors",RUN,[],Dvom.VOLTS,"BAT.+","INJ1.2",-.02,.7,"Workshop, up to 0.7 V through relay, fuse and splices","The leads are the wrong way round.","Resistance on the way. Use the voltage-drop table to find it."],
	["asd_coil","ASD relay","Relay coil",OFF,["@ASD"],Dvom.OHMS,"PDC.34c","PDC.38c",60.,85.,"Diagnostic book, 60 to 85 Ω","The coil is shorted. Replace the relay.","The coil is open. Replace the relay."],
	["five_tps","5-volt supply","Throttle sensor supply",ON,[],Dvom.VOLTS,"TPS.3","TPS.1",4.5,5.2,"Diagnostic book, 4.5 to 5.2 V","The K7 supply is open or shorted. It also feeds the MAP, crank and speed sensors.","The supply touches battery voltage."],
	["five_tip","5-volt supply","TIP sensor supply",ON,[],Dvom.VOLTS,"TIP.3","TIP.2",4.5,5.2,"Diagnostic book, 4.5 to 5.2 V","The K6 supply is open or shorted. It also feeds the cam sensor.","The supply touches battery voltage."],
	["gnd_k4","5-volt supply","Sensor ground K4",ON,[],Dvom.VOLTS,"TPS.1","BAT.-",-.02,.1,"Workshop, up to 0.1 V","The leads are the wrong way round.","The K4 return is open between here and the PCM. Every sensor on splice S130 reads high."],
	["gnd_k167","5-volt supply","Sensor ground K167",ON,[],Dvom.VOLTS,"TIP.2","BAT.-",-.02,.1,"Workshop, up to 0.1 V","The leads are the wrong way round.","The K167 return is open between here and the PCM."],
	["tps_sig","Throttle","Signal at closed throttle",ON,[],Dvom.VOLTS,"TPS.2","TPS.1",.4,1.1,"14-46, about 0.7 V at idle","The signal is shorted to ground or the supply is missing.","The signal is open or the throttle isn't closed."],
	["tps_open","Throttle","Signal wire alone",ON,["TPS"],Dvom.VOLTS,"TPS.2","BAT.-",4.,5.2,"P0122, about 5 V with the sensor unplugged","The K22 wire is open or shorted to ground.","The wire touches battery voltage."],
	["map_sig","Pressure","MAP signal, engine off",ON,[],Dvom.VOLTS,"MAP.1","MAP.2",1.8,2.6,"Sensor curve, about 2.3 V at sea level","Supply missing or the signal is shorted to ground.","The signal or the ground is open."],
	["map_run","Pressure","MAP signal at idle",RUN,[],Dvom.VOLTS,"MAP.1","MAP.2",.8,2.,"Diagnostic book, below 2.0 V at idle","The signal is shorted to ground.","Low vacuum, a leak, or an open signal."],
	["map_open","Pressure","MAP signal wire alone",ON,["MAP"],Dvom.VOLTS,"MAP.1","BAT.-",4.4,5.2,"P0107, 4.5 to 5.2 V with the sensor unplugged","The K1 wire is open or shorted to ground.","The wire touches battery voltage."],
	["ect_open","Temperature","Coolant signal wire alone",ON,["ECT"],Dvom.VOLTS,"ECT.2","ECT.1",4.7,5.2,"P0117, 4.8 to 5.2 V with the sensor unplugged","The K2 wire is shorted to ground or open.","The wire touches battery voltage."],
	["ect_ohm","Temperature","Coolant sensor",OFF,["ECT"],Dvom.OHMS,"ECT.2c","ECT.1c",600.,40000.,"14-31, 9 to 11 kΩ at 25 °C and 0.6 to 0.8 kΩ at 100 °C","The sensor is shorted.","The sensor is open."],
	["iat_open","Temperature","Inlet air signal wire alone",ON,["IAT"],Dvom.VOLTS,"IAT.1","IAT.2",4.7,5.2,"P0112, 4.8 to 5.2 V with the sensor unplugged","The K21 wire is shorted to ground or open.","The wire touches battery voltage."],
	["ckp_5","Crank and cam","Crank sensor supply",ON,[],Dvom.VOLTS,"CKP.1","CKP.2",4.5,5.5,"P0335, 4.5 to 5.5 V","The K7 supply or the K4 ground is open.","The supply touches battery voltage."],
	["ckp_pull","Crank and cam","Crank signal wire alone",ON,["CKP"],Dvom.VOLTS,"CKP.3","BAT.-",4.4,5.1,"P0335, 4.5 to 5.0 V with the sensor unplugged","The K24 wire is open or shorted to ground.","The wire touches battery voltage."],
	["ckp_hz","Crank and cam","Crank signal rate",CRANK,[],Dvom.HERTZ,"CKP.3","CKP.2",60.,220.,"14-29, 32 teeth a turn","No pulses. Test supply, ground and signal, then the sensor.","The rate is higher than cranking speed allows."],
	["cmp_5","Crank and cam","Cam sensor supply",ON,[],Dvom.VOLTS,"CMP.1","CMP.2",4.5,5.5,"P0340, 4.5 to 5.5 V","The K6 supply or the K167 ground is open.","The supply touches battery voltage."],
	["cmp_pull","Crank and cam","Cam signal wire alone",ON,["CMP"],Dvom.VOLTS,"CMP.3","BAT.-",4.4,5.1,"P0340, 4.5 to 5.0 V with the sensor unplugged","The K44 wire is open or shorted to ground.","The wire touches battery voltage."],
	["o2_heat","Oxygen","Front sensor heater",OFF,["O2F"],Dvom.OHMS,"O2F.2c","O2F.1c",3.,9.,"P0032, 3.0 to 4.0 Ω cold. Higher while the sensor is hot","The heater is shorted.","The heater is open."],
	["o2_heat2","Oxygen","Rear sensor heater",OFF,["O2R"],Dvom.OHMS,"O2R.2c","O2R.1c",4.,11.,"P0038, 4.0 to 5.0 Ω cold. Higher while the sensor is hot","The heater is shorted.","The heater is open."],
	["o2_ret","Oxygen","Return bias",ON,["O2F"],Dvom.VOLTS,"O2F.3","BAT.-",2.3,2.7,"P0131, 2.5 V on the return","The K904 return is shorted to ground or open.","The K904 return touches a supply."],
	["inj_feed","Injectors","Injector feed",RUN,[],Dvom.VOLTS,"INJ1.2","BAT.-",11.,15.1,"P0201, above 11.0 V","The A142 feed is open. Test splice S121 and the ASD relay.","Overcharging."],
	["inj_ohm","Injectors","Injector 1 coil",OFF,["INJ1"],Dvom.OHMS,"INJ1.1c","INJ1.2c",10.,14.,"Workshop, about 12 Ω","The coil is shorted.","The coil is open."],
	["inj_hz","Injectors","Injector 1 drive",RUN,[],Dvom.HERTZ,"INJ1.1","BAT.-",4.,60.,"One pulse every two turns","The PCM doesn't switch the injector, or the K11 wire is open.","Reads another circuit. Check the leads."],
	["coil_ohm","Ignition","Coil primary, 1 and 4",OFF,["COIL"],Dvom.OHMS,"COIL.2c","COIL.3c",.45,.65,"8I-2, 0.45 to 0.65 Ω","The primary is shorted.","The primary is open."],
	["coil_ohm2","Ignition","Coil primary, 2 and 3",OFF,["COIL"],Dvom.OHMS,"COIL.2c","COIL.1c",.45,.65,"8I-2, 0.45 to 0.65 Ω","The primary is shorted.","The primary is open."],
	["coil_feed","Ignition","Coil feed",RUN,[],Dvom.VOLTS,"COIL.2","BAT.-",11.,15.1,"P0351, above 11.0 V","The A142 feed is open between S121 and the coil.","Overcharging."],
	["iac_ohm","Idle, solenoids","Idle air valve",OFF,["IAC"],Dvom.OHMS,"IAC.1c","IAC.2c",8.7,10.7,"P0508, 9.7 ±1.0 Ω","The coil is shorted.","The coil is open."],
	["wg_feed","Idle, solenoids","Wastegate solenoid ground",RUN,["WG"],Dvom.OHMS,"WG.2","BODY",-.1,.6,"Workshop, below 0.5 Ω","The leads touch.","The Z1 wire or ground G103 is open."],
	["surge_feed","Idle, solenoids","Surge solenoid feed",RUN,[],Dvom.VOLTS,"SURGE.2","BAT.-",11.,15.1,"8W-30, ASD output","The A142 feed is open at splice S136.","Overcharging."],
	["pump_feed","Fuel pump","Pump feed under load",RUN,[],Dvom.VOLTS,"PUMP.4","PUMP.1",11.5,15.1,"Workshop, within 1.5 V of the battery","Resistance in the A141 feed or the Z1 ground. Use the voltage-drop table.","Overcharging."],
	["pump_gnd","Fuel pump","Pump ground",RUN,[],Dvom.VOLTS,"PUMP.1","BAT.-",-.05,.35,"Workshop, up to 0.3 V at this current","The leads are the wrong way round.","Resistance in the Z1 wire, at S310 or at ground G302."],
	["pump_coil","Fuel pump","Pump relay coil",OFF,["@FPR"],Dvom.OHMS,"PDC.59c","PDC.63c",70.,90.,"P0627, 70 to 90 Ω","The coil is shorted. Replace the relay.","The coil is open. Replace the relay."],
	["fan_coil","Radiator fans","Low-speed relay coil",OFF,["@FLR"],Dvom.OHMS,"PDC.64c","PDC.65c",60.,85.,"P0480, 60 to 85 Ω","The coil is shorted. Replace the relay.","The coil is open. Replace the relay."],
	["fan_feed","Radiator fans","Feed at the relay",ON,[],Dvom.VOLTS,"PDC.66","BAT.-",11.,13.2,"8W-42, fuse 6","Fuse 6 is open.","The engine is running."],
	["oil_pull","Oil switch","Signal wire alone",ON,["OPS"],Dvom.VOLTS,"OPS.1","BAT.-",11.,13.2,"Diagnostic book, above 11.0 V with the switch unplugged","The G6 wire is open or shorted to ground.","The engine is running."],
	["oil_rest","Oil switch","Switch at rest",ON,[],Dvom.VOLTS,"OPS.1","BAT.-",-.05,.5,"8N, closed without oil pressure","The leads are the wrong way round.","The switch is stuck open or doesn't touch the engine."],
	["nvld_ohm","Leak detection","Solenoid",OFF,["NVLD"],Dvom.OHMS,"NVLD.3c","NVLD.1c",7.5,8.5,"P0499, 7.5 to 8.5 Ω","The coil is shorted.","The coil is open."],
]


static func circuits() -> PackedStringArray:
	var out:=PackedStringArray()
	for t in TESTS:
		if not t[1] in out: out.append(t[1])
	return out


static func of(circuit:String) -> Array:
	return TESTS.filter(func(t:Array) -> bool: return t[1]==circuit)


static func find(id:String) -> Array:
	for t in TESTS:
		if t[0]==id: return t
	return []


## Put the car into the state that the test needs.
static func prepare(test:Array,sim) -> void:
	var w=sim.wiring
	for id in w.unplugged.keys():
		if w.guide_out.has(id): w.unplug(id,false)
	w.guide_out.clear()
	match test[3]:
		OFF: sim.key_off()
		ON:
			if sim.running or sim.cranking: sim.key_off()
			sim.key_on()
		RUN:
			if not sim.running: sim.request_start(true)
		CRANK:
			if sim.running: sim.key_off()
			sim.key_on()
	# Unplug after the start, so an engine that is needed can still run.
	for id:String in test[4]:
		if w.unplugged.has(id): continue
		w.unplug(id)
		w.guide_out[id]=true
	w.crank_hold=test[3]==CRANK
	w.meter.mode=test[5]
	w.meter.red=test[6]
	w.meter.black=test[7]
	w.meter.hold=false
	w.meter.reset()
	w.open=true


## Undo what prepare() unplugged.
static func leave(sim) -> void:
	var w=sim.wiring
	for id in w.guide_out: w.unplug(id,false)
	w.guide_out.clear()
	w.crank_hold=false


## {state: "ok", "low", "high" or "wait", text}
static func judge(test:Array,reading:Dictionary) -> Dictionary:
	if reading.is_empty(): return {"state":"wait","text":""}
	if not reading.valid:
		if test[5] in [Dvom.HERTZ,Dvom.DUTY]: return {"state":"low","text":test[11]}
		return {"state":"wait","text":reading.note}
	var v:float=reading.value
	if v<test[8]: return {"state":"low","text":test[11]}
	if v>test[9]: return {"state":"high","text":test[12]}
	return {"state":"ok","text":"In range. This part of the circuit is sound."}


static func range_text(test:Array) -> String:
	var unit:String={Dvom.VOLTS:"V",Dvom.OHMS:"Ω",Dvom.HERTZ:"Hz",Dvom.DUTY:"%",Dvom.AMPS:"A"}[test[5]]
	var show:=func(v:float) -> String:
		if unit=="Ω" and v>=1000.: return "%.0f kΩ"%(v/1000.)
		return String.num(v,2 if absf(v)<10. and unit!="Ω" else 1).trim_suffix(".0")+" "+unit
	if test[8]<=0.: return "Up to "+show.call(test[9])
	return show.call(test[8])+" to "+show.call(test[9])
