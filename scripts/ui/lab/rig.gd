## Setup and reproducible before/after comparisons on a simulated brake rig.
extends "res://scripts/ui/lab/surface.gd"

const Dyno=preload("res://scripts/sim/brake_dyno.gd")
var compare:=false
var _rpm:=3000.
var _mph:=40.


func build() -> void:
	button("Setup","Conditions",0,0,307,64,_select.bind(false))
	button("Dyno","Power sweep",320,0,321,64,_select.bind(true))
	button("Cold","Cold start",704,0,308,64,_soak.bind(false))
	button("Warm","Warm start",1027,0,323,64,_soak.bind(true))
	slider("Ambient",36,178,590,-25,48,1,func(v:float): sim.liquid.ambient_c=v)
	slider("Altitude",36,310,590,0,3500,25,func(v:float): sim.liquid.altitude_m=v)
	slider("Tank",36,441,590,0,sim.liquid.FUEL_L,.1,func(v:float): sim.liquid.tank_l=v)
	slider("Battery",36,573,590,0,1,.01,func(v:float): sim.pcm.battery_soc=v)
	button("Heater","Cabin heat",33,688,275,72,func(): sim.liquid.heater=not sim.liquid.heater)
	button("AmbientReset","Standard setup",323,688,306,72,_defaults)
	slider("SetRPM",720,178,590,750,6200,25,_rpm_change)
	slider("Wind",720,310,590,0,100,1,_speed_change)
	button("Apply","Hold speed",713,416,595,70,_apply)
	for i in 3:
		button("Heat"+str(i),["1×","10×","30×"][i],713+i*202,566,188,69,_heat.bind([1.,10.,30.][i]))
	button("Run","Run sweep",33,697,364,74,_sweep)
	button("Store","Save baseline",416,697,350,74,_store)
	button("Forget","Drop baseline",785,697,300,74,_forget,25)
	button("Trace","Scope",1101,697,215,74,func(): navigate.emit(2))
	_select(false)


func _select(on:bool) -> void:
	compare=on
	for id in controls:
		if id in ["Setup","Dyno","Cold","Warm"]: continue
		controls[id].visible=compare==(id in ["Run","Store","Forget","Trace"])
	mark("Setup",not compare,BLUE)
	mark("Dyno",compare,BLUE)
	refresh()


func _rpm_change(v:float) -> void:
	_rpm=v
	if sim.bench_rpm>0.: _apply()


func _speed_change(v:float) -> void:
	_mph=v
	if sim.bench_rpm>0.: _apply()


func _apply() -> void:
	if sim.dyno.active: return
	if not sim.running:
		message.emit("Start the engine before applying a brake load.")
		return
	if not sim.set_bench(_rpm,sim.throttle,_mph): message.emit(sim.reason)
	else: message.emit("The rig is holding engine speed. Use the throttle to vary load.")
	refresh()


func _heat(speed:float) -> void:
	sim.liquid.thermal_rate=speed
	message.emit("Only the thermal model advances faster. Diagnostic timers use simulation time.")
	refresh()


func _defaults() -> void:
	sim.liquid.ambient_c=25.
	sim.liquid.altitude_m=0.
	sim.liquid.tank_l=sim.liquid.FUEL_L*.5
	sim.pcm.battery_soc=.85
	sim.liquid.thermal_rate=1.
	sim.liquid.heater=false
	_rpm=3000.
	_mph=40.
	sim.set_bench(0.,0.)
	message.emit("Sea level, 25 °C, half tank. Choose a start temperature above.")
	refresh()


func _soak(warm:bool) -> void:
	if sim.soak(warm):
		sim.paused=false
		message.emit("Started a new trip. Faults, fuel level and diagnostic memory are retained.")
	else: message.emit(sim.reason)
	refresh()


func _sweep() -> void:
	if sim.dyno.active: sim.dyno.cancel(sim)
	elif not sim.dyno.start(sim): message.emit(sim.dyno.summary)
	refresh()


func _store() -> void:
	sim.dyno.save_reference()
	message.emit("Baseline saved for comparison until you close the app.")
	refresh()


func _forget() -> void:
	sim.dyno.reference.clear()
	sim.dyno.ref_conditions=""
	refresh()


func refresh() -> void:
	var l:=sim.liquid
	var active:=sim.dyno.active
	for key in ["Ambient","Altitude","Tank","Battery","SetRPM","Wind"]:
		controls[key].editable=not active
	for key in ["Cold","Warm","Apply","Heater","AmbientReset","Heat0","Heat1","Heat2"]:
		controls[key].disabled=active
	controls.Ambient.set_value_no_signal(l.ambient_c)
	controls.Altitude.set_value_no_signal(l.altitude_m)
	controls.Tank.set_value_no_signal(l.tank_l)
	controls.Battery.set_value_no_signal(sim.pcm.battery_soc)
	if sim.bench_rpm>0. and not active:
		_rpm=sim.bench_rpm
		_mph=sim.bench_mph
	controls.SetRPM.set_value_no_signal(_rpm)
	controls.Wind.set_value_no_signal(_mph)
	for i in 3: mark("Heat"+str(i),l.thermal_rate==[1.,10.,30.][i],YELLOW)
	mark("Heater",l.heater,GREEN)
	controls.Heater.text="Cabin heat  ·  "+status(l.heater)
	mark("Apply",sim.bench_rpm>0.)
	controls.Apply.text="Holding  ·  adjust speed above" if sim.bench_rpm>0. else "Hold engine speed"
	mark("Run",true,RED if active else ORANGE)
	controls.Run.text="Stop sweep" if active else "Run sweep"
	controls.Store.disabled=active or sim.dyno.results.is_empty()
	controls.Forget.disabled=sim.dyno.reference.is_empty()
	queue_redraw()


func _draw() -> void:
	if compare:
		_report()
		return
	var l:=sim.liquid
	panel(0,85,664,717)
	panel(681,85,669,717)
	pair("Ambient air","%.0f °C"%l.ambient_c,36,145,585,BLUE,27)
	pair("Altitude","%d m"%l.altitude_m,36,277,585,BLUE,27)
	pair("Fuel in tank","%.1f / 47.5 L"%l.tank_l,36,408,585,GREEN,27)
	pair("Battery charge","%.0f%%"%(sim.pcm.battery_soc*100),36,540,585,GREEN,27)
	pair("Stand speed","%d rpm"%_rpm,715,145,587,ORANGE,27)
	pair("Road signal & air","%d mph"%_mph,715,277,587,ORANGE,27)
	heading("Thermal time only",718,530,551,YELLOW)
	paragraph("Use 1× for coupled measurements. Faster heat lets you explore warm-up and fan operation. Closing the lab restores both clocks to 1×.",717,675,585,22)


func _report() -> void:
	var d:=sim.dyno
	panel(0,85,1350,717)
	word("CRANK OUTPUT",33,131,298,25,MUTED,true)
	word("Torque   lb-ft",353,131,226,24,ORANGE,true)
	word("Power   hp",598,131,186,24,BLUE,true)
	word(d.summary if d.summary else "Ready in neutral",830,131,485,24,TEXT,true,2)
	var plot:=Rect2(89,187,855,346)
	for n in 7:
		var at:=plot.end.y-plot.size.y*n/6.
		draw_line(Vector2(plot.position.x,at),Vector2(plot.end.x,at),BORDER,1.5)
		word(str(n*50),15,at,59,20,MUTED,true,2)
	for rpm in [1500,2500,3500,4500,5500,6200]:
		var x:=remap(rpm,Dyno.START,Dyno.END,plot.position.x,plot.end.x)
		draw_line(Vector2(x,plot.position.y),Vector2(x,plot.end.y),BORDER,1.5)
		word(str(rpm),x-36,559,72,20,MUTED,true,1)
	for axis in [1,2]:
		var tint:=BLUE if axis==2 else ORANGE
		_curve(d.reference,plot,axis,tint.darkened(.49),3.)
		_curve(d.results,plot,axis,tint,5.)
	if d.results.is_empty() and d.reference.is_empty():
		panel(173,265,682,176,INK)
		word("1,500 to 6,200 rpm",198,314,629,39,TEXT,true,1)
		word("Full throttle    /    400 rpm per second    /    45 mph air",198,388,635,23,MUTED,true,1)
	for axis in [1,2]:
		var y:float=202+165*(axis-1)
		var v:=Dyno.peak(d.results,axis)
		var ref:=Dyno.peak(d.reference,axis)
		heading("Peak torque" if axis==1 else "Peak power",998,y,306,ORANGE if axis==1 else BLUE)
		word("%.1f  at  %d rpm"%[v.y,v.x] if v.y else "—",998,y+50,315,30,TEXT,true)
		word("Baseline   %.1f"%ref.y if ref.y else "No baseline",998,y+100,300,23,MUTED,true)
	if sim.bench_rpm>0.:
		var pos:=remap(clampf(sim.state.rpm,Dyno.START,Dyno.END),Dyno.START,Dyno.END,plot.position.x,plot.end.x)
		draw_line(Vector2(pos,plot.position.y),Vector2(pos,plot.end.y),TEXT,2.)
	word("RPM",999,552,218,22,MUTED,true)
	word("Run     "+d.conditions if d.conditions else "Hold the stock setup for a baseline, then repeat after a change.",36,609,1287,23,TEXT)
	word("Baseline     "+d.ref_conditions if d.ref_conditions else "Simulated crank output. Keep air and start temperatures consistent between runs.",36,653,1287,23,MUTED)


func _curve(data:Array[Vector4],plot:Rect2,axis:int,color:Color,width:float) -> void:
	var points:=PackedVector2Array()
	for row in data:
		var x:=remap(row.x,Dyno.START,Dyno.END,plot.position.x,plot.end.x)
		points.append(Vector2(x,plot.end.y-plot.size.y*row[axis]/300.))
	if points.size()>1: draw_polyline(points,color,width,true)
