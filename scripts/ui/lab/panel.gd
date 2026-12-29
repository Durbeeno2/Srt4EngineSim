## Full-size instrument rack. No dependency on a camera or a rendering
## backend. A session persists between visits but never writes settings.
extends "res://scripts/ui/lab/surface.gd"

const VIEWS := [
	preload("res://scripts/ui/lab/live.gd"), preload("res://scripts/ui/lab/flows.gd"),
	preload("res://scripts/ui/lab/scope.gd"), preload("res://scripts/ui/lab/faults.gd"),
	preload("res://scripts/ui/lab/codes.gd"), preload("res://scripts/ui/lab/rig.gd"),
	preload("res://scripts/ui/lab/circuits.gd")]
const TABS := ["Live data","Flow","Scope","Faults","Codes","Test rig","Wiring"]
const PROMPTS := [
	"The sensors page pairs physical values with the signals the controller uses.",
	"Each arrow follows a calculated flow. Switch circuits to compare the branches.",
	"Hold the trace and drag across a plot to read all channels at the same time.",
	"Apply faults separately or together. Some mechanical faults never set a code.",
	"Check the test conditions before clearing. A key cycle starts a new trip.",
	"The rig holds speed in neutral. Its road signal drives air cooling and monitors only.",
	"Touch a cavity, then place a lead on it. Wire colors and cavities follow the 2004 wiring diagrams."]
const DIMENSIONS := Vector2(1840,1000)
## A phone is wider than the rack. Tabs beside the page and a narrow
## control column let every page draw a fifth larger.
const PHONE := Vector2(1790,826)
const FINGER := 15.
var extent := DIMENSIONS
var beside := false
var _toast := Label.new()
var page:=0
var pages:Dictionary={}
var _tip:=""
var _tip_until:=0
var _return_to_back:=false
var waves:Object # Pressure waves behind the engine sound


func build() -> void:
	for i in TABS.size(): button("Tab"+str(i),TABS[i],0,0,170,74,select.bind(i),26)
	button("Close","Back to engine",0,0,284,74,leave.bind(""),28)
	button("Key","Key off",0,0,185,64,_key)
	button("Start","Crank",0,0,224,64,_start)
	slider("Throttle",0,0,420,0,1,.01,func(v:float): sim.throttle=v)
	for i in 3: button("Hold"+str(i),["Idle","Cruise","Pull"][i],0,0,132,66,_preset.bind(i))
	button("Unload","Release rig",0,0,420,59,_unload,24)
	button("Pause","Pause",0,0,191,64,_pause)
	button("Normal","1×",0,0,104,64,_speed.bind(1.))
	button("Fast","5×",0,0,104,64,_speed.bind(5.))
	button("Alerts","Codes",0,0,420,62,select.bind(4),25)
	_toast.name="Notice"
	_toast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_toast.z_index=4
	_toast.add_theme_font_size_override("font_size",25)
	_toast.add_theme_color_override("font_color",ORANGE)
	var box:=_style(INK,ORANGE,14,2).duplicate() as StyleBoxFlat
	box.set_content_margin_all(14)
	_toast.add_theme_stylebox_override("normal",box)
	add_child(_toast)
	arrange(false)
	select(0)


func _page_origin() -> Vector2:
	return Vector2(182,12) if beside else Vector2(0,110)


## Place the rack for a wide phone or for everything else.
func arrange(phone:bool) -> void:
	if phone==beside and size==extent: return
	beside=phone
	extent=PHONE if phone else DIMENSIONS
	size=extent
	var at:={}
	if phone:
		for i in TABS.size(): at["Tab"+str(i)]=Rect2(0,i*102,170,94)
		at.Close=Rect2(0,716,170,110)
		at.merge({"Key":Rect2(1552,100,112,90),"Start":Rect2(1670,100,112,90),"Throttle":Rect2(1556,226,222,84),
			"Unload":Rect2(1552,418,230,78),"Pause":Rect2(1552,536,96,90),
			"Normal":Rect2(1654,536,61,90),"Fast":Rect2(1721,536,61,90),"Alerts":Rect2(1552,636,230,90)})
		for i in 3: at["Hold"+str(i)]=Rect2(1552+i*78.,318,74,90)
	else:
		for i in TABS.size(): at["Tab"+str(i)]=Rect2(293+i*179,12,170,74)
		at.Close=Rect2(1556,12,284,74)
		at.merge({"Key":Rect2(1394,334,185,64),"Start":Rect2(1590,334,224,64),"Throttle":Rect2(1394,459,420,60),
			"Unload":Rect2(1394,610,420,59),"Pause":Rect2(1394,744,191,64),
			"Normal":Rect2(1596,744,104,64),"Fast":Rect2(1710,744,104,64),"Alerts":Rect2(1394,828,420,62)})
		for i in 3: at["Hold"+str(i)]=Rect2(1394+i*144,532,132,66)
	for id in at:
		controls[id].position=at[id].position
		controls[id].size=at[id].size
	controls.Close.text="‹  Engine" if phone else "Back to engine"
	var type:={"Key":[21,26],"Start":[21,26],"Hold0":[20,26],"Hold1":[20,26],"Hold2":[20,26],"Pause":[22,26]}
	for id in type: controls[id].add_theme_font_size_override("font_size",type[id][0 if phone else 1])
	_toast.position=Vector2(332,716)
	_toast.size=Vector2(1050,76)
	for child in pages.values():
		child.position=_page_origin()
		child.widen(FINGER if phone else 0.)
	widen(FINGER if phone else 0.)
	queue_redraw()


func select(index:int) -> void:
	if index<0 or index>=VIEWS.size(): return
	page=index
	_tip=""
	for i in TABS.size():
		mark("Tab"+str(i),i==page)
		if pages.has(i): pages[i].visible=i==page
	if not pages.has(page):
		var child=VIEWS[page].new()
		child.name="Page"+str(page)
		child.position=_page_origin()
		child.size=Vector2(BODY_WIDTH,BODY_HEIGHT)
		child.sim=sim
		if "waves" in child: child.waves=waves
		child.message.connect(notice)
		child.navigate.connect(select)
		child.inspect.connect(leave)
		pages[page]=child
		add_child(child)
		child.widen(FINGER if beside else 0.)
	pages[page].refresh()
	refresh()
	pages[page].queue_redraw()
	queue_redraw()


func enter() -> void:
	_return_to_back=get_tree().quit_on_go_back
	get_tree().quit_on_go_back=false
	_tip=""
	refresh()
	queue_redraw()


func leave(part:String) -> void:
	for child in pages.values():
		if child.has_method("stop"): child.stop()
	get_tree().quit_on_go_back=_return_to_back
	sim.time_rate=1.
	sim.liquid.thermal_rate=1.
	inspect.emit(part)


func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree():
		leave("")


func _input(event:InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave("")
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_7:
			select(event.keycode-KEY_1)
			get_viewport().set_input_as_handled()


func notice(text:String) -> void:
	_tip=text
	_tip_until=Time.get_ticks_msec()+(3000 if beside else 4700)
	queue_redraw()


func _preset(which:int) -> void:
	var point:Array=[[0.,0.,0.],[1600.,.18,35.],[3500.,1.,50.]][which]
	if not sim.running:
		notice("Start the engine first.")
		return
	sim.dyno.cancel(sim)
	if not sim.set_bench(point[0],point[1],point[2]): notice(sim.reason)
	elif which==0: notice("The brake is released. Throttle is closed.")
	else: notice("Speed held at %d rpm with %.0f mph airflow. Release the rig to return to the T850."%[point[0],point[2]])
	refresh()


func _unload() -> void:
	sim.dyno.cancel(sim)
	sim.set_bench(0.,0.)
	refresh()


func _key() -> void:
	if sim.pcm.key: sim.key_off()
	else: sim.key_on()
	refresh()


func _start() -> void:
	if not sim.request_start(true):
		notice(sim.reason if sim.reason!="" else "Use the clutch before starting in gear.")
	else: sim.paused=false
	refresh()


func _pause() -> void:
	sim.paused=not sim.paused
	refresh()


func _speed(v:float) -> void:
	sim.time_rate=v
	sim.paused=false
	refresh()


func refresh() -> void:
	var d:=sim.obd
	controls.Throttle.set_value_no_signal(sim.throttle)
	controls.Key.text="Key off" if sim.pcm.key else "Key on"
	controls.Start.disabled=sim.running or sim.cranking
	controls.Start.text="Running" if sim.running else ("Cranking" if sim.cranking else "Start")
	controls.Pause.text="Resume" if sim.paused else "Pause"
	controls.Unload.disabled=sim.bench_rpm<=0.
	controls.Unload.text="Release rig" if beside and sim.bench_rpm>0 else ("Release rig  ·  %d rpm / %d mph"%[sim.bench_rpm,sim.bench_mph] if sim.bench_rpm>0 else "T850  ·  "+sim.state.drive.label(sim.state.drive.gear))
	mark("Pause",sim.paused)
	mark("Normal",not sim.paused and sim.time_rate==1.,BLUE)
	mark("Fast",not sim.paused and sim.time_rate>1.,BLUE)
	mark("Hold0",sim.running and sim.bench_rpm==0 and sim.throttle==0)
	mark("Hold1",sim.bench_rpm==1600 and is_equal_approx(sim.throttle,.18))
	mark("Hold2",sim.bench_rpm==3500 and is_equal_approx(sim.throttle,1.))
	controls.Tab4.text="Codes  "+str(d.records.size()) if d.records.size() else "Codes"
	var warnings:=PackedStringArray()
	if d.flashing: warnings.append("MISFIRE")
	elif d.illuminated: warnings.append("MIL")
	if d.oil_lamp: warnings.append("OIL")
	if d.heat_lamp: warnings.append("TEMP")
	if d.battery_lamp: warnings.append("BATT")
	var alarm:Button=controls.Alerts
	if warnings.size():
		alarm.text=" · ".join(warnings.slice(0,2) if beside else warnings)+("   /   View codes" if warnings.size()<=2 and not beside else "")
	elif d.records.size(): alarm.text="%d code%s"%[d.records.size(),"" if d.records.size()==1 else "s"] if beside else "%d pending   /   %d stored"%[d.pending,d.confirmed]
	else: alarm.text="No codes" if beside else "No codes   /   Readiness"
	mark("Alerts",not warnings.is_empty() and (not d.flashing or d.illuminated or d.oil_lamp or d.heat_lamp),
		RED if d.oil_lamp or d.heat_lamp or d.flashing else ORANGE)
	if Time.get_ticks_msec()>_tip_until: _tip=""
	_toast.visible=beside and _tip!=""
	_toast.text=_tip


func _draw_phone() -> void:
	panel(1542,0,248,PHONE.y)
	word("%.0f"%sim.state.rpm,1556,38,152,60,TEXT,true,0,true)
	word("RPM",1712,50,68,22,ORANGE,true,2)
	var stopped:=not sim.running and sim.reason!=""
	word(sim.reason if stopped else ("Paused" if sim.paused else sim.pcm.mode),1556,80,224,21,RED if stopped else (ORANGE if sim.paused else GREEN),true)
	heading("Throttle",1556,212,130)
	word("%.0f%%"%(sim.throttle*100.),1688,212,92,24,TEXT,true,2)
	heading("Speed",1556,516,110)
	word(clock(sim.elapsed),1666,516,114,21,MUTED,true,2)
	heading("Trip %d"%sim.obd.trip,1556,756,110)
	word("%d fault%s"%[sim.fault_count(),"" if sim.fault_count()==1 else "s"],1662,756,118,22,ORANGE if sim.fault_count() else MUTED,true,2)
	word("Heat ×%.0f"%sim.liquid.thermal_rate,1556,794,224,21,YELLOW if sim.liquid.thermal_rate>1. else MUTED,true)


func _draw() -> void:
	if beside:
		_draw_phone()
		return
	# Tach stripe and speed needle in the same palette as the 3D gauges.
	draw_arc(Vector2(39,52),32,2.61,6.82,40,BORDER,8,true)
	draw_arc(Vector2(39,52),32,5.34,6.82,20,ORANGE,8,true)
	var needle:=Vector2.from_angle(2.61+4.21*clampf(sim.state.rpm/6600.,0.,1.))
	draw_line(Vector2(39,52),Vector2(39,52)+needle*24,TEXT,5,true)
	draw_circle(Vector2(39,52),6,ORANGE)
	word("ENGINE LAB",85,48,190,34,TEXT,true,0,true)
	panel(1368,110,472,BODY_HEIGHT)
	word("CRANKSHAFT",1396,150,232,21,MUTED,true)
	word("PAUSED" if sim.paused else ("LIVE" if sim.running else sim.pcm.mode.to_upper()),1640,150,172,21,
			ORANGE if sim.paused else (GREEN if sim.running else MUTED),true,2)
	word("%.0f"%sim.state.rpm,1394,216,284,93,TEXT,true,0,true)
	word("RPM",1688,241,124,30,ORANGE,true,2)
	meter(1396,270,414,sim.state.rpm/6400.,RED if sim.state.rpm>6000 else ORANGE,10)
	word(sim.reason if not sim.running and sim.reason!="" else sim.pcm.mode,1396,305,285,24,RED if not sim.running and sim.reason!="" else TEXT,true)
	word("%.2f V"%sim.pcm.battery_v,1690,305,120,23,MUTED,true,2)
	heading("Cable throttle",1396,438,240)
	word("%.0f%%"%(sim.throttle*100.),1670,438,140,30,TEXT,true,2)
	heading("Simulation speed",1396,710,260)
	word(clock(sim.elapsed),1668,710,144,23,MUTED,true,2)
	rule(0,936,1840)
	word(_tip if _tip!="" else PROMPTS[page],4,969,1380,23,ORANGE if _tip!="" else MUTED)
	var state:="TRIP %02d   /   HEAT ×%d   /   %d FAULT%s"%[sim.obd.trip,sim.liquid.thermal_rate,sim.fault_count(),"" if sim.fault_count()==1 else "S"]
	word(state,1400,969,436,22,ORANGE if sim.fault_count() else MUTED,true,2)
