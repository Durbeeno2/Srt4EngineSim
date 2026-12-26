## Live diagnostic records, freeze-frame data, readiness and local history.
## The quick reference uses the same entries as the monitor definitions.
extends "res://scripts/ui/lab/surface.gd"

const ROWS:=7
const REQUIREMENTS:=[
	"Engine running with more than 10 V for the initial component checks.",
	"Accumulate 1,000 synchronized crank revolutions. Severe misses can flash the lamp after 200.",
	"Warm closed-loop operation at low altitude with adequate tank level.",
	"At least 119 seconds running and oxygen sensor above 350 °C.",
	"Warm closed-loop cruise at 1,216–1,952 rpm and 20–55 mph after 90 s. A pass is not repeated until the next key cycle.",
	"Cold start below 55 °C, then allow expected coolant to pass 82 °C."]
var mode:=0
var index:=0
var _selected:=""
var _keys:=[]
var _confirm_until:=0
var _offset:=0
var _wires:=false


func build() -> void:
	for i in 4:
		button("Mode"+str(i),["Records","Readiness","History","Reference"][i],i*247,0,235,64,_mode.bind(i))
	button("Clear","Clear codes",1008,0,342,64,_clear)
	for i in ROWS:
		button("Record"+str(i),"",14,103+i*86,425,75,_select.bind(i),24)
	button("Prev","‹  Prev",14,719,140,65,_flip.bind(-1),24)
	button("Next","Next  ›",300,719,139,65,_flip.bind(1),24)
	button("Wires","Signals",1081,370,237,55,_swap,23)
	button("Pick","Find a fault",506,691,342,71,func(): navigate.emit(3))
	button("Rig","Set conditions",872,691,431,71,func(): navigate.emit(5))


func _mode(which:int) -> void:
	mode=which
	_offset=0
	index=0
	_selected=""
	_confirm_until=0
	_wires=false
	refresh()


func _swap() -> void:
	_wires=not _wires
	refresh()


func _flip(dir:int) -> void:
	_offset=clampi(_offset+ROWS*dir,0,maxi(0,_keys.size()-1))
	_select(0)


func _select(slot:int) -> void:
	index=_offset+slot
	if index>=_keys.size(): return
	_selected=_keys[index]
	refresh()


func _clear() -> void:
	if Time.get_ticks_msec()>=_confirm_until:
		_confirm_until=Time.get_ticks_msec()+4500
		message.emit("Clear codes, history, freeze frames, readiness and fuel trims? Installed faults will remain.")
	else:
		sim.clear_codes()
		_mode(0)
		message.emit("Diagnostic memory and fuel learning reset. Any unresolved fault can set a code again.")
	refresh()


func refresh() -> void:
	var o:=sim.obd
	var armed:=Time.get_ticks_msec()<_confirm_until
	controls.Clear.text="Confirm reset" if armed else "Clear codes"
	mark("Clear",armed,RED)
	match mode:
		0: _keys=o.records.keys()
		1: _keys=OBD.READINESS
		2:
			_keys=[]
			for event in o.history: _keys.append(event.code)
		3: _keys=OBD.DATA.keys()
	if mode==0:
		if _selected.is_empty() and not o.freeze.is_empty(): _selected=o.freeze.code
		index=maxi(0,_keys.find(_selected))
	index=clampi(index,0,maxi(0,_keys.size()-1))
	_offset=floori(float(index)/ROWS)*ROWS
	for i in 4: mark("Mode"+str(i),i==mode,BLUE)
	for i in ROWS:
		var k:=_offset+i
		var id:="Record"+str(i)
		var item:Button=controls[id]
		item.visible=k<_keys.size()
		if not item.visible: continue
		var key:String=_keys[k]
		match mode:
			0:
				var rec:Dictionary=o.records[key]
				var state:="Pending" if not rec.confirmed else ("Stored" if rec.good>=3 else "Confirmed")
				item.text=key+"   "+state+("   •" if rec.current else "")
			1: item.text=key+("   •   Ready" if o.ready.has(key) else "   •   Waiting")
			2: item.text="Trip %d   /   %s   /   %.1f s"%[o.history[k].trip,key,o.history[k].time]
			3: item.text=key+"   "+OBD.DATA[key][0]
		mark(id,index==k,ORANGE)
	controls.Prev.disabled=_offset==0
	controls.Next.disabled=_offset+ROWS>=_keys.size()
	controls.Wires.visible=mode==0 and not _keys.is_empty()
	controls.Wires.text="Engine data" if _wires else "Signals"
	controls.Pick.visible=mode!=0 or _keys.is_empty()
	controls.Rig.visible=controls.Pick.visible
	queue_redraw()


func _draw() -> void:
	panel(0,82,454,720)
	panel(469,82,881,720)
	if _keys.is_empty():
		word("No events" if mode==2 else "No codes",28,333,398,39,GREEN,true,1)
		word("Trip %d"%sim.obd.trip,28,402,398,25,MUTED,true,1)
		heading("On-board diagnostics   /   training subset",505,136,810,BLUE)
		word("No recorded failures",505,223,810,49,TEXT,true)
		paragraph("A clean list can mean the monitor has not run yet. Check readiness, reproduce the symptom, then compare live data and the scope.",505,316,768,27,TEXT)
		paragraph("Some mechanical faults only change flow, temperature, performance or a warning lamp. Many emissions faults require a second qualifying trip.",505,489,768,25)
		return
	word("%d / %d"%[index+1,_keys.size()],157,752,142,25,MUTED,true,1)
	var key:String=_keys[index]
	if mode==1:
		_readiness(key)
		return
	var data:Array=OBD.DATA[key]
	word(key,502,151,203,52,ORANGE,true)
	word(data[0],714,151,598,38,TEXT,true)
	var trips:="1 qualifying trip" if data[2]==1 else "2 qualifying trips"
	word("2004 PL NGC   /   p. %d   /   %s"%[data[3],trips],505,219,804,23,MUTED,true)
	paragraph(data[1],505,270,804,23,TEXT)
	rule(505,350,808)
	if mode==0:
		_record(sim.obd.records[key])
	elif mode==2:
		var e:Dictionary=sim.obd.history[index]
		heading("Event at detection",505,405,652,BLUE)
		word("Trip %02d   /   %s   /   %.2f seconds after key on"%[e.trip,"Confirmed" if e.confirmed else "Pending",e.time],505,463,788,27,TEXT,true)
		paragraph("History contains up to 50 detections, newest first. Records show the first captured data for each code that is still stored.",505,554,766,24)
	else:
		heading("Monitor reference",505,406,755,BLUE)
		paragraph("Recreate the conditions above, inspect the signal and watch for a pending or confirmed record. A code describes the observed failure and can have several causes.",505,463,770,24,TEXT)
		paragraph("A star marks an estimated test condition. Calibration and signal models are educational reconstructions.",505,591,770,22)


func _readiness(key:String) -> void:
	var ready:=sim.obd.ready.has(key)
	heading("Monitor completion   /   %d of %d"%[sim.obd.ready.size(),OBD.READINESS.size()],506,138,808,BLUE)
	word(key,505,215,525,44,TEXT,true)
	word("READY" if ready else "WAITING",1061,215,245,30,GREEN if ready else YELLOW,true,2)
	paragraph(REQUIREMENTS[index],505,312,778,27,TEXT)
	rule(505,426,800)
	paragraph("Ready means the simulated test has run since a reset. Review Records for the result. Turning the key off ends a trip and preserves learned corrections.",505,481,774,25)
	paragraph("These six groups cover the modeled tests only.",505,611,766,23,MUTED)


func _record(rec:Dictionary) -> void:
	var f:Dictionary=rec.frame
	var primary:bool=not sim.obd.freeze.is_empty() and rec.code==sim.obd.freeze.code
	heading("Priority freeze frame" if primary else "First detection snapshot",505,397,542,BLUE)
	word("Trip %d   /   %.2f s   /   %s"%[f.trip,f.time,f.mode],505,456,792,25,TEXT,true)
	var readings:=[
		["Crank","%.0f rpm"%f.rpm],["Road","%.1f mph"%f.mph],
		["MAP","%.1f kPa"%f.map],["TIP","%.1f kPa"%f.tip],
		["Coolant","%.1f °C"%f.ect],["Charge air","%.1f °C"%f.iat],
		["Short trim","%+.1f%%"%(f.stft*100)],["Long trim","%+.1f%%"%(f.ltft*100)]]
	if _wires:
		readings=[["MAP","%.3f V"%f.map_v],["TIP","%.3f V"%f.tip_v],
			["ECT","%.3f V"%f.ect_v],["IAT","%.3f V"%f.iat_v],
			["Throttle","%.3f V"%f.tps_v],["Oil switch","%.3f V"%f.oil_v],
			["O₂ 1/1","%.3f V"%f.front],["O₂ 1/2","%.3f V"%f.rear]]
	for i in readings.size():
		pair(readings[i][0],readings[i][1],505+(i%2)*417,511+floori(i/2.)*49,372,TEXT,23)
	rule(505,698,804)
	word("%d failed trips    /    %d clean    /    %d warm-ups"%[rec.trips,rec.good,rec.warmups],505,730,813,23,MUTED,true)
	word("•  Last test failed" if rec.current else "No active failure reported",505,771,795,22,YELLOW if rec.current else MUTED,true)
