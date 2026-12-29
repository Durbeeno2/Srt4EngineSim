## The reconstructed PCM sees signals, not the physical truth column.
## The distinction makes a broken signal and a failing mechanism testable.
extends "res://scripts/ui/lab/surface.gd"
const S = preload("res://scripts/engine_specs.gd")
const Tests = preload("res://scripts/sim/actuators.gd")
const VIEWS := ["Overview","Sensors","Fuel learning","Monitors","Scan list","Actuators"]
var view:=0


func build() -> void:
	for i in VIEWS.size():
		button("View"+str(i),VIEWS[i],i*175,0,167,64,_change.bind(i),21)
	button("Graph","Open scope",1054,0,296,64,func(): navigate.emit(2))
	for i in Tests.ORDER.size():
		button("Test"+Tests.ORDER[i],Tests.TESTS[Tests.ORDER[i]][0],24+(i%2)*314,142+floori(i/2.)*88,302,76,_test.bind(Tests.ORDER[i]),22)
	button("StopTest","Stop",706,666,196,76,func(): sim.actuators.stop(sim),25)
	button("SeePart","Show on engine",916,666,410,76,func(): inspect.emit(Tests.TESTS[sim.actuators.active][2] if sim.actuators.active else ""),25)
	slider("Opening",706,580,620,0,1,.01,func(v:float): sim.actuators.opening=v)
	_change(0)


## Tap a test to start it. Tap it again to stop.
func _test(id:String) -> void:
	var a=sim.actuators
	if a.active==id: a.stop(sim)
	elif not a.start(id,sim): message.emit(a.said)
	refresh()


func refresh() -> void:
	var a=sim.actuators
	var on:=view==5
	for id in Tests.ORDER:
		controls["Test"+id].visible=on
		if on: mark("Test"+id,a.active==id,ORANGE)
	controls.StopTest.visible=on
	controls.StopTest.disabled=a.active.is_empty()
	controls.SeePart.visible=on
	controls.SeePart.disabled=a.active.is_empty()
	controls.Opening.visible=on and a.active=="iac"
	if on: controls.Opening.set_value_no_signal(a.opening)


func _actuators() -> void:
	var a=sim.actuators
	panel(0,82,668,720)
	panel(682,82,668,720)
	heading("Actuator tests",24,113,400)
	word("ENGINE RUNNING" if sim.running else ("KEY ON" if sim.pcm.key else "KEY OFF"),420,113,224,22,GREEN if sim.running or sim.pcm.key else YELLOW,true,2)
	paragraph("One output at a time. The PCM switches it, and its own feedback says whether the circuit answered.",24,716,620,21)
	if a.active.is_empty():
		heading("Nothing driven",706,113,620)
		paragraph(a.said if a.said else "Choose an output on the left. Boost and purge solenoids need the key on and the engine stopped, as in the factory tests.",706,176,610,24)
		return
	heading(Tests.TESTS[a.active][0],706,113,470)
	var ok:bool=a.feedback(sim)
	word("CIRCUIT OK" if ok else "NO RESPONSE",1120,113,206,23,GREEN if ok else RED,true,2)
	var rows:Array=a.readings(sim)
	for i in rows.size(): pair(rows[i][0],rows[i][1],706,180+i*56,620,ORANGE if rows[i][1] in ["ON","CUT OFF"] else TEXT,26)
	paragraph(a.advice(sim),706,470,610,23)


func _change(index:int) -> void:
	view=index
	refresh()
	for i in VIEWS.size(): mark("View"+str(i),view==i,BLUE)
	queue_redraw()


func _draw() -> void:
	match view:
		0: _overview()
		1: _signals()
		2: _learning()
		3: _monitors()
		4: _scan()
		5: _actuators()


func _card(i:int,label:String,reading:String,unit:String,channel:int,color:Color,span:float) -> void:
	var x:float=(i%4)*341.
	var y:float=80+floori(i/4.)*169
	panel(x,y,327,155)
	heading(label,x+20,y+30,291)
	word(reading,x+18,y+81,192,55,TEXT,true)
	word(unit,x+211,y+87,94,23,color,true,2)
	var r:=sim.recorder
	var points:=PackedVector2Array()
	var low:=INF
	var high:=-INF
	for k in range(maxi(0,r.length-120),r.length):
		var v:=r.value(k,channel)
		if not is_finite(v): continue
		low=minf(low,v)
		high=maxf(high,v)
		points.append(Vector2(x+306-(r.length-1-k)*2.4,v))
	if points.size()<2: return
	var centre:=(high+low)*.5
	var scale:=31./maxf(span,high-low)
	for k in points.size():
		points[k].y=y+125.-(points[k].y-centre)*scale
	draw_polyline(points,color,3.,true)


func _overview() -> void:
	var s:=sim.state
	var a:=sim.turbo
	var p:=sim.pcm
	var l:=sim.liquid
	_card(0,"Crank torque","%.1f"%s.torque_lbft,"lb-ft",R.TORQUE,ORANGE,40)
	_card(1,"Power","%.1f"%s.power_hp,"hp",R.HP,ORANGE,36)
	_card(2,"Manifold / gauge","%+.1f"%a.boost_psi,"psi",R.PSI,BLUE,5)
	_card(3,"Turbo speed","%.0f"%(a.turbo_rpm/1000.),"kRPM",R.WHEEL,BLUE,20)
	_card(4,"Air / fuel","%.2f"%s.afr if l.fuel_gs>0 else "—","mass",R.AFR,GREEN,1)
	_card(5,"Injector pulse","%.2f"%p.pulse_ms,"ms",R.PW,GREEN,2)
	_card(6,"Coolant","%.1f"%s.coolant_c,"°C",R.COOLANT,COOL,3)
	_card(7,"Oil gallery","%.0f"%l.oil_kpa,"kPa",R.PRESSURE,YELLOW,42)
	panel(0,418,855,384)
	heading("Cylinder balance",22,453,420)
	word("1    /    3    /    4    /    2",522,453,306,24,ORANGE,true,2)
	for i in 6:
		word(["Cyl","Fuel mg","Spark","Compression","Burn","Misses"][i],[19,109,252,382,590,694][i],505,
			[67,114,104,190,100,136][i],22,MUTED,true,1)
	for i in 4:
		var y:=555+i*62
		rule(22,y-26,806)
		word(str(i+1),19,y,67,30,TEXT,true,1)
		word("%.2f"%sim.burn.fuel_mg[i],109,y,114,25,TEXT,true,1)
		var bit:=1<<i
		var has_spark:=s.spark_mask&bit
		var ok:=s.burn_mask&bit
		var dim:=MUTED if s.fuel_cut else RED
		word("FIRE" if has_spark else "—",252,y,104,22,GREEN if has_spark else dim,true,1)
		meter(404,y-6,145,sim.burn.compression[i],GREEN if sim.burn.compression[i]>.5 else RED,12)
		draw_circle(Vector2(640,y),11,GREEN if ok else dim,true,-1,true)
		word(str(sim.obd.misfires[i]),694,y,136,26,RED if sim.obd.misfires[i] else MUTED,true,1)
	panel(870,418,480,384)
	heading("PCM output",894,453,228)
	word("FALLBACK" if p.fail_safe and sim.running else p.mode.to_upper(),1100,453,224,21,ORANGE if p.fail_safe else GREEN,true,2)
	pair("Intake air","%.1f g/s"%a.cylinder_gs,894,507,428,BLUE)
	pair("Rail pressure","%.0f kPa"%l.rail_kpa,894,557,428)
	pair("Fuel use","%.2f L/h"%l.fuel_lph,894,607,428)
	pair("Spark advance","%.1f°"%p.advance_deg if s.spark_mask else "—",894,657,428)
	pair("Knock retard","%.1f°"%p.knock_retard,894,707,428)
	pair("Gate asked / lift","%.0f / %.0f %%"%[100*p.gate_cmd,100*a.wastegate_open],894,757,428,ORANGE)


func _signals() -> void:
	var p:=sim.pcm
	var a:=sim.turbo
	var l:=sim.liquid
	panel(0,82,868,720)
	panel(882,82,468,720)
	for i in 4:
		heading(["Input","Model","Wire","PCM uses"][i],[24,287,504,657][i],119,[253,205,144,180][i])
	var rows:=[
		["Manifold","%.1f kPa"%a.manifold.kpa(),p.map_v,"%.1f kPa"%p.map_kpa],
		["Pre-throttle","%.1f kPa"%a.charge.kpa(),p.tip_v,"%.1f kPa"%p.tip_kpa],
		["Throttle","%.0f%%"%(sim.throttle*100),p.throttle_v,"%.1f%%"%(100*p.tps)],
		["Charge air","%.1f °C"%a.intercooler_out_temp_c,p.iat_v,"%.1f °C"%p.iat_c],
		["Coolant","%.1f °C"%l.coolant_c,p.ect_v,"%.1f °C"%p.ect_c],
		["Oil switch","%.0f kPa"%l.oil_kpa,p.oil_v,"Low" if p.oil_v<1 else "Open"],
		["Knock","%.1f° retard"%p.knock_retard,p.knock_v,"Tracking" if p.knock_valid else "Fallback"],
		["O₂ upstream","%.0f °C sensor"%p.sensor_c,p.o2_front_v,"Feedback" if p.closed_loop else "Open loop"],
		["O₂ downstream","Exhaust",p.o2_rear_v,"Catalyst"]]
	for i in rows.size():
		var row:Array=rows[i]
		var y:=175+i*62
		rule(24,y-30,820)
		word(row[0],24,y,245,25,TEXT,true)
		word(row[1],287,y,200,23,MUTED)
		word("%.3f V"%row[2],504,y,142,24,RED if row[2]<.09 or row[2]>4.90 else BLUE,true)
		word(row[3] if p.key else "Key off",657,y,192,23,TEXT,true)
	paragraph("Absolute air pressure. Oil is gauge pressure. O₂ wire readings include the NGC 2.5 V offset. Voltage curves are estimates.",24,738,812,21)
	heading("Drivers & references",908,119,405)
	var list:=[
		["Crank / cam",("Yes" if p.crank_sync else "No")+" / "+("Yes" if p.cam_sync else "No")],
		["ASD relay",status(p.asd)],["Pump request",status(p.pump_relay)],
		["Pump feedback",status(p.pump_feedback and p.pump_relay)],
		["Fan request",["Off","Low","High"][p.fan_stage]],
		["Fan response","%.0f%%"%(l.fan*100)],
		["IAC cmd / actual","%.0f / %.0f mm²"%[p.idle_area,a.idle_actual_mm2]],["Idle target","%.0f rpm"%p.idle_target],
		["Battery charge","%.0f%%"%(p.battery_soc*100)],["Air estimate","%.1f g/s"%p.air_estimate_gs],
		["Expected ECT","%.1f °C"%p.reference_c]]
	for i in list.size():
		pair(list[i][0],list[i][1],908,172+i*55,414,TEXT,23)
	var bits:=""
	for i in 4: bits+=(" • " if i else "")+("OK" if p.injector_feedback&(1<<i) else "X")
	pair("Injector circuits",bits,908,771,414,GREEN if p.injector_feedback==15 else RED,22)


func _learning() -> void:
	panel(0,82,851,720)
	panel(865,82,485,720)
	var p:=sim.pcm
	heading("Long-term correction   /   16 cells",26,121,645)
	word("CELL %02d"%p.cell,674,121,151,25,ORANGE,true,2)
	for i in 16:
		var x:float=24+(i%4)*203
		var y:float=163+floori(i/4.)*124
		var active:bool=p.cell==i
		panel(x,y,190,111,PANEL2,ORANGE if active else BORDER,10)
		word("%02d"%i,x+17,y+24,60,21,ORANGE if active else MUTED,true)
		word("%+.2f%%"%(p.trims[i]*100),x+18,y+64,154,36,TEXT,true,1)
		var mid:=Vector2(x+95,y+96)
		draw_line(mid,mid+Vector2(p.trims[i]*304,0),GREEN if p.trims[i]>=0 else BLUE,6.)
	paragraph("Load and speed select a cell. The orange border marks the active one. Positive trim adds fuel. Learned values survive key cycles until you clear codes.",26,690,786,24)
	heading("Fuel control",893,121,376)
	pair("Mode",p.mode,893,184,428,GREEN)
	pair("Run time",clock(p.run_s),893,244,428)
	pair("Target AFR","%.2f"%p.target_afr,893,304,428)
	pair("Short term","%+.2f%%"%(100*p.stft),893,364,428,BLUE)
	pair("Long term","%+.2f%%"%(100*p.ltft),893,424,428,ORANGE)
	pair("Duty cycle","%.1f%%"%(100*p.duty),893,484,428)
	pair("Injector Δp","%.1f kPa"%sim.burn.injector_dp,893,544,428)
	var learning:=p.closed_loop and p.ect_c>=82 and p.run_s>=120
	heading("Learning" if learning else "Learning on hold",893,615,413,GREEN if learning else YELLOW)
	paragraph("Adaptation requires closed loop, coolant at 82 °C or above and at least two minutes of run time.",893,663,420,23)


func _monitors() -> void:
	var p:=sim.pcm
	var a:=sim.turbo
	var d:=sim.obd
	var l:=sim.liquid
	panel(0,82,664,347)
	heading("Misfire detection",24,121,394)
	var state:="FLASHING" if d.flashing else ("ARMED" if d.monitoring else "WAITING")
	word(state,430,121,209,23,RED if d.flashing else (GREEN if d.monitoring else MUTED),true,2)
	for i in 2:
		var turns:=200 if i==0 else 1000
		var y:=183+i*108
		var amount:=d.severe_miss_pct if i==0 else d.recent_miss_pct
		word("Type A   /   Catalyst" if i==0 else "Type B   /   Emissions",24,y,344,26,TEXT,true)
		word("%d / %d rev"%[d.window_revs()%turns,turns],353,y,288,23,MUTED,true,2)
		meter(24,y+29,616,(d.window_revs()%turns)/float(turns),ORANGE if i==0 else BLUE,9)
		word("Last window   /   %.2f%% missed"%amount if d.window_revs()>=turns else "Counting firing events",24,y+66,610,22,YELLOW if amount>0 else MUTED)
	panel(680,82,670,347)
	heading("EVAP purge",704,121,340)
	word("Circuit OK" if p.purge_feedback else "Open circuit",1055,121,266,24,GREEN if p.purge_feedback else RED,true,2)
	pair("Solenoid duty","%.1f%%"%(p.purge_duty*100.),704,178,618)
	pair("Ejector air" if a.purge_suction_gs>0. else "Manifold purge air","%.3f g/s"%a.purge_air_gs,704,229,618,BLUE)
	pair("Fuel vapor","%.2f mg/s"%(1000.*l.vapor_gs),704,280,618,GREEN)
	pair("Canister content","%.3f g"%l.canister_g,704,331,618)
	pair("Fuel correction","%+.2f%%"%((p.purge_multiplier-1.)*100.),704,382,618)
	panel(0,445,664,357)
	heading("Idle air motor",24,488,430)
	pair("Speed / target","%.0f / %.0f rpm"%[sim.state.rpm,p.idle_target],24,551,616)
	pair("Requested bypass","%.1f mm²"%p.idle_area,24,613,616,ORANGE)
	meter(24,640,616,p.idle_area/70.,ORANGE)
	pair("Actual bypass","%.1f mm²"%a.idle_actual_mm2,24,708,616,BLUE)
	meter(24,735,616,a.idle_actual_mm2/70.,BLUE)
	panel(680,445,670,357)
	heading("Cold-start prediction",704,488,594)
	pair("Modeled coolant","%.1f °C"%l.coolant_c,704,550,618,COOL)
	pair("Expected coolant","%.1f °C"%p.reference_c,704,604,618,ORANGE)
	pair("Measured − expected","%+.1f °C"%(p.ect_c-p.reference_c) if .1<=p.ect_v and p.ect_v<=4.9 else "Unavailable",704,658,618)
	paragraph("From a cold start, watch for a difference over 10 °C when the expected value crosses 82 °C.",704,718,611,22)


# --- scan list ----------------------------------------------------------------

## What a scan tool reads from this PCM, in the steps that it sends. The steps
## of engine speed, pressure, spark, trims, throttle, supply and temperature
## were read from logs of a 2004 SRT-4. [name, value, step, unit, decimals]
func _channels() -> Array:
	var p:=sim.pcm
	var s:=sim.state
	var o:=sim.obd
	var turning:=s.rpm>60.
	var air_k:float=p.iat_c+273.15
	var full:float=p.map_kpa*1000./(287.*air_k)*S.DISPLACEMENT_CC*1e-6*s.rpm/120.*1000.
	var none:=NAN
	return [
		["Engine speed",s.rpm,1.,"rpm",0],["Vehicle speed",sim.bench_mph if sim.bench_rpm>0. else sim.road_speed_mph(),1.,"mph",0],
		["MAP",p.map_kpa,.2,"kPa",1],["TIP",p.tip_kpa,.2,"kPa",1],
		["Barometer",sim.turbo.baro,.2,"kPa",1],["Throttle sensor",p.throttle_v,1./204.6,"V",3],
		["Throttle opening",p.tps*100.,.2,"%",1],["Coolant",p.ect_c,1.,"°C",0],
		["Inlet air",p.iat_c,1.,"°C",0],["Outside air",sim.liquid.ambient_c,1.,"°C",0],
		["Battery",p.battery_v,.06177,"V",2],["Air flow",p.air_estimate_gs if turning else 0.,1./1024.,"g/s",2],
		["Volumetric efficiency",100.*p.air_estimate_gs/full if turning and full>.1 else none,.1,"%",1],
		["Spark advance, 1",p.advance_deg if turning else none,.5,"°",1],
		["Knock retard",p.knock_retard,.5,"°",1],["Knock sensor",p.knock_v,.02,"V",2],
		["Injector pulse, 1",p.pulse_ms if turning else none,.008,"ms",3],["Injector duty",p.duty*100.,.1,"%",1],
		["Desired air / fuel",p.target_afr if turning else none,.01,"",2],["Fuel system",p.mode,0.,"",0],
		["Short-term trim",p.stft*100.,.1953,"%",2],["Long-term trim",p.ltft*100.,.1953,"%",2],
		["Fuel cell",float(p.cell),1.,"",0],["O₂ sensor 1/1",p.o2_front_v,.0196,"V",2],
		["O₂ sensor 1/2",p.o2_rear_v,.0196,"V",2],["Desired idle",p.idle_target,8.,"rpm",0],
		["Idle air opening",p.idle_area,.1,"mm²",1],["Wastegate solenoid",p.gate_duty*100.,.4,"%",1],
		["Purge duty",p.purge_duty*100.,.4,"%",1],["Fan relays",["Off","Low","High"][p.fan_stage],0.,"",0],
		["Misfires, 1 / 2 / 3 / 4","%d / %d / %d / %d"%[o.misfires[0],o.misfires[1],o.misfires[2],o.misfires[3]],0.,"",0],
		["Codes, stored / pending","%d / %d"%[o.confirmed,o.pending],0.,"",0]]


func _scan() -> void:
	panel(0,82,668,682)
	panel(682,82,668,682)
	# Without a battery feed or with the key off nothing answers the scan tool.
	var dead:bool=not sim.pcm.key or sim.pcm.loom.get("dead",false)
	var rows:=_channels()
	for i in rows.size():
		var row:Array=rows[i]
		var x:=24.+682.*floori(i/16.)
		var y:=112.+(i%16)*42.
		if i%16>0: rule(x,y-21,620)
		word(row[0],x,y,330,23,TEXT)
		var text:="—"
		if not dead:
			if row[1] is String: text=row[1]
			elif is_finite(row[1]): text=String.num(snappedf(row[1],row[2]),row[4]).pad_decimals(row[4])
		word(text,x+330,y,196,26,TEXT if text!="—" else MUTED,true,2)
		word(row[3],x+540,y,80,20,MUTED)
	if dead: word("No answer from the PCM. Turn the key on." if not sim.pcm.key else "No answer. The PCM has no power.",6,786,1300,21,YELLOW)
	else: word("Steps as a 2004 PCM sends them. It reports what its sensors tell it, right or wrong.",6,786,1300,21,MUTED)
