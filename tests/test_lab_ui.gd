## Lab UI through the same root, HUD, controller and camera as a phone.
## Optional -- --render writes reference screens to an existing QA folder.
extends SceneTree

const EngineLab=preload("res://scripts/ui/lab/panel.gd")
const E=preload("res://scripts/sim/engine_sim.gd")
var failures:=0
var checks:=0
var render:="--render" in OS.get_cmdline_user_args()


func _initialize() -> void:
	_run.call_deferred()


func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)


func shot(title:String) -> void:
	if not render: return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png("res://export/service-lab/"+title+".png")==OK,"render "+title)


func buttons(panel:Control) -> void:
	for child in panel.find_children("*","Button",true,false):
		var b:=child as Button
		if not b.is_visible_in_tree(): continue
		check(Rect2(Vector2.ZERO,panel.size).grow(1).encloses(Rect2(b.position,b.size)) if b.get_parent()==panel else Rect2(Vector2.ZERO,b.get_parent().size).grow(1).encloses(Rect2(b.position,b.size)),str(b.name)+" bounds")
		var face:=b.get_theme_font("font")
		var width:=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
		check(width<b.size.x-2,str(b.name)+" clipped "+b.text)
		check(b.size.y>=54.,str(b.name)+" touch height")


## Every connector face, meter, scope, table, repair and guided test page.
func wiring(panel:EngineLab,sim:E,hud) -> void:
	panel.select(6)
	var ui=panel.pages[6]
	var w=sim.wiring
	# Opened for the first time: the connector on show has its cavities and the chosen one is among them.
	check(ui._pads.size()==3 and ui._has(ui.spot),"cavities of the first connector")
	for c in ui.Guide.circuits():
		var steps:PackedFloat32Array=ui.guided_rows(ui.Guide.of(c).size())
		check(steps[4]+22.<=518. and steps[2]-steps[1]>=32. and steps[1]-steps[0]>=100.,"steps of the %s tests clear the line below"%c)
	for mode in 6:
		ui.controls["Mode"+str(mode)].pressed.emit()
		await process_frame
		check(ui.mode==mode,"wiring mode "+str(mode))
		buttons(panel)
	ui.controls.Mode0.pressed.emit()
	var seen:=0
	for g in ui.PLACES.size():
		ui.controls["Set"+str(g)].pressed.emit()
		for k in ui.PLACES[g].size():
			var id:String=ui.PLACES[g][k]
			if id.begins_with("#"): continue
			ui.controls["Place"+str(k)].pressed.emit()
			check(ui.place==id and not ui._pads.is_empty(),"connector face "+id)
			var names:={}
			for pad in ui._pads:
				check(Rect2(0,452,620,284).encloses(pad[0]) and pad[0].size.x>=38. and pad[0].size.y>=38.,"cavity inside its panel "+pad[1])
				check(w.bench.net.index.has(pad[1]) and not names.has(pad[1]),"cavity in the network "+pad[1])
				names[pad[1]]=true
				seen+=1
			var view:String=ui._view()
			check(view=="" or hud.INSPECT_GROUP.has(view),"3D view for "+id)
			if not ui.controls.Plug.disabled:
				ui.controls.Plug.pressed.emit()
				check(w.unplugged.has(id) and not ui._pads.is_empty(),"unplug "+id)
				ui.controls.Plug.pressed.emit()
				check(not w.unplugged.has(id),"plug in "+id)
	check(seen>220,"cavities on show "+str(seen))
	# A tap on a cavity, then a lead on it.
	if not sim.running: sim.request_start(true)
	sim.tick(3.)
	ui._go("TPS","TPS.1")
	var tap:=InputEventMouseButton.new()
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=true
	for pad in ui._pads:
		if pad[1]=="TPS.3": tap.position=pad[0].get_center()+Vector2(9,-6)
	ui._gui_input(tap)
	check(ui.spot=="TPS.3","tap picks the cavity")
	ui.controls.Red.pressed.emit()
	ui.controls.Ground.pressed.emit()
	sim.tick(.2)
	ui.refresh()
	check(ui._reading.valid and absf(ui._reading.value-5.)<.15,"five volts on the meter "+ui._reading.text)
	await shot("wiring-meter")
	ui._go("INJ2","INJ2.1")
	ui.controls.Clamp.pressed.emit()
	sim.tick(.1)
	ui.refresh()
	check(w.meter.mode==ui.Dvom.AMPS and ui._reading.value>.01,"clamp "+ui._reading.text)
	ui.controls.Mode1.pressed.emit()
	ui.controls.Tip.pressed.emit()
	ui.controls.Channel1.pressed.emit()
	ui.controls.Around.pressed.emit()
	sim.tick(.1)
	ui._next_trace=0.
	ui.refresh()
	check(ui._traces.size()==4 and ui._traces[0].on and ui._traces[1].on and ui._traces[0].hi>30.,"two scope channels")
	await shot("wiring-scope")
	ui.controls.Mode2.pressed.emit()
	ui._go("battery","BAT.+")
	ui.controls.From.pressed.emit()
	ui._go("PUMP","PUMP.4")
	ui.controls.To.pressed.emit()
	ui.refresh()
	check(ui._drops.size()>8 and ui._drops.all(func(r:Dictionary) -> bool: return not r.bad),"sound feed in the table")
	ui.controls.Mode3.pressed.emit()
	ui.controls.Side.pressed.emit()
	ui.controls.Corrode.pressed.emit()
	check(w.faults.size()==1,"fault made on one wire")
	sim.tick(.2)
	ui.controls.Side.pressed.emit()
	ui.controls.Mode2.pressed.emit()
	ui.refresh()
	check(ui._drops.filter(func(r:Dictionary) -> bool: return r.bad).size()==1,"table flags the wire")
	await shot("wiring-drop")
	ui.controls.Mode3.pressed.emit()
	ui.controls.Solder.pressed.emit()
	check(w.faults.is_empty(),"splice mends it")
	await shot("wiring-repair")
	ui.controls.Mode4.pressed.emit()
	for c in ui.Guide.circuits().size():
		ui.controls["Circuit"+str(c)].pressed.emit()
		for t in ui.Guide.of(ui.Guide.circuits()[c]).size():
			ui.controls["Step"+str(t)].pressed.emit()
			check(ui._has(ui.spot) and ui.spot in [ui._current()[6],ui._current()[6].trim_suffix("c")],"guided test shows the red lead "+ui._current()[0])
	buttons(panel)
	ui._circuit(4)
	ui._test(2)
	ui.controls.Prepare.pressed.emit()
	sim.tick(1.)
	ui.refresh()
	check(ui._judged.state=="ok","relay coil test "+str(ui._judged))
	await shot("wiring-guided")
	ui.controls.Mode5.pressed.emit()
	check(not w.unplugged.has("@ASD"),"leaving a test puts the relay back")
	ui.case_number=1
	ui.controls.Begin.pressed.emit()
	check(w.hands.case_on and w.secret.size()==1,"practice case")
	sim.tick(4.)
	await shot("wiring-practice")
	ui.controls.Reveal.pressed.emit()
	check(not w.hands.case_on and w.secret.is_empty() and "It was" in ui._message,"case revealed")
	w.repair()
	sim.repair_all()
	sim.clear_codes()
	if not sim.running: sim.request_start(true)
	sim.tick(3.)
	check(sim.running and sim.pcm.loom.is_empty(),"car as before")


func _run() -> void:
	var main=preload("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 6: await process_frame
	if main.has_node("Ignition"): main.get_node("Ignition")._ignite()
	for i in 65: await process_frame
	var hud=main.hud
	var cam=main.get_node("Camera3D")
	var sim:E=main.sim
	sim.set_process(false)
	sim.tick(3.)
	check(hud._lab==null,"no lazy pages before opening")
	hud._lab_button.pressed.emit()
	var panel:EngineLab=hud._lab
	await process_frame
	check(panel.is_visible_in_tree() and not hud._root.visible,"modal instrument surface")
	check(not cam.is_processing_input() and not cam.is_processing_unhandled_input(),"modal captures camera input")
	for i in panel.TABS.size():
		panel.controls["Tab"+str(i)].pressed.emit()
		await process_frame
		check(panel.page==i and panel.pages[i].visible,"instrument page "+str(i))
		buttons(panel)
		if i<2:
			var ui=panel.pages[i]
			for j in 5:
				ui.controls[("View" if i==0 else "Loop")+str(j)].pressed.emit()
				await shot(("live" if i==0 else "flow")+str(j))
			ui.controls[("View" if i==0 else "Loop")+"0"].pressed.emit()
		if i==4: await shot("clear")
	await wiring(panel,sim,hud)
	panel.controls.Hold2.pressed.emit()
	check(sim.bench_rpm==3500. and sim.throttle==1.,"loaded pull")
	sim.tick(4.)
	panel.refresh()
	panel.select(2)
	var scope=panel.pages[2]
	for i in scope.GROUPS.size():
		scope.controls["Signal"+str(i)].pressed.emit()
		check(scope._traces.size()==3 and not scope._traces[0].is_empty(),"scope plots group "+str(i))
	scope.controls.Signal8.pressed.emit()
	scope.controls.Span0.pressed.emit()
	scope.controls.Hold.pressed.emit()
	var held:=sim.recorder.length
	sim.tick(.4)
	check(sim.recorder.length==held,"hold independent of plant")
	var mouse:=InputEventMouseButton.new()
	mouse.position=Vector2(954,382)
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	scope._gui_input(mouse)
	check(scope.cursor<held-1 and scope.cursor>0,"trace time cursor")
	await shot("trace")
	scope.controls.Hold.pressed.emit()
	sim.tick(.2)
	check(sim.recorder.length>held,"continued log")
	var snapshot:String=sim.recorder.csv()
	var count:int=sim.recorder.length
	scope._saving=true
	scope.refresh()
	check(scope.controls.Export.disabled,"disable duplicate save while picker is open")
	scope._file_selected(false,PackedStringArray(),0,snapshot,count)
	check(not scope.controls.Export.disabled,"cancel save keeps the trace available")
	var saved:String=OS.get_user_data_dir().path_join("trace-%d.csv"%Time.get_ticks_usec())
	sim.tick(.6)
	scope._file_selected(true,PackedStringArray([saved]),0,snapshot,count)
	check(sim.recorder.length>count and FileAccess.get_file_as_string(saved)==snapshot,"save captures values at tap time")
	if FileAccess.file_exists(saved): DirAccess.remove_absolute(saved)
	panel.controls.Unload.pressed.emit()
	sim.tick(3.)
	panel.select(3)
	var faults=panel.pages[3]
	for category in faults.Cases.CASES.size():
		faults._group(category)
		var pages:=ceili(float(faults.Cases.CASES[category].size())/faults.PER_PAGE)
		for pg in pages:
			buttons(panel)
			if pg+1<pages: faults.controls.Next.pressed.emit()
	faults.controls.Group1.pressed.emit()
	faults.controls.Case1.pressed.emit()
	faults.controls.Toggle.pressed.emit()
	check(sim.faults.has("injector2") and not sim.obd.records.has("P0202"),"fault changes hardware first")
	sim.tick(18.)
	panel.refresh()
	await shot("case")
	panel.select(4)
	var codes=panel.pages[4]
	check(sim.obd.records.has("P0202") and codes._keys.has("P0202"),"detected injector open")
	codes.refresh()
	buttons(panel)
	await shot("freeze")
	codes.controls.Wires.pressed.emit()
	await shot("wires")
	for i in [1,2,3,0]:
		codes.controls["Mode"+str(i)].pressed.emit()
		for j in codes._keys.size():
			codes.index=j
			codes._offset=floori(j/float(codes.ROWS))*codes.ROWS
			codes.refresh()
			if j%codes.ROWS==0: buttons(panel)
		if i!=0: await shot("codes"+str(i))
	panel.select(3)
	faults.controls.Repair.pressed.emit()
	check(sim.faults.is_empty() and sim.obd.records.has("P0202"),"repair preserves codes")
	panel.select(4)
	codes.controls.Clear.pressed.emit()
	check(not sim.obd.records.is_empty(),"confirmation required")
	codes.controls.Clear.pressed.emit()
	check(sim.obd.records.is_empty(),"reset")
	panel.select(3)
	faults.controls.Exercise.pressed.emit()
	check(panel.page==0 and faults.mystery!="" and sim.faults.size()==1,"hidden case")
	sim.tick(2.)
	panel.select(3)
	faults._group(0)
	faults._pick(0)
	faults._toggle()
	check(faults.mystery!="" and faults.attempts==1 and sim.faults.size()==1,"wrong guess preserves fault")
	var answer:String=faults.mystery
	faults._exercise()
	check(faults._row()[0]==answer and faults.mystery=="","case reveal")
	faults._toggle()
	check(sim.faults.is_empty(),"repair after reveal")
	panel.select(5)
	var rig=panel.pages[5]
	rig.controls.Ambient.value=9.
	rig.controls.Altitude.value=1250.
	rig.controls.Cold.pressed.emit()
	sim.tick(1.)
	check(sim.liquid.coolant_c<12. and sim.running,"cold soak")
	rig.controls.AmbientReset.pressed.emit()
	rig.controls.Warm.pressed.emit()
	sim.tick(2.)
	check(sim.running and sim.liquid.coolant_c>85.,"warm soak")
	await shot("setup")
	rig.controls.Dyno.pressed.emit()
	rig.controls.Run.pressed.emit()
	check(sim.dyno.active,"stand load")
	sim.tick(15.)
	rig.refresh()
	buttons(panel)
	rig.controls.Store.pressed.emit()
	check(not sim.dyno.active and sim.dyno.reference.size()==48,"baseline captured")
	sim.set_fault("boost_leak",true)
	rig.controls.Run.pressed.emit()
	sim.tick(15.)
	panel.refresh()
	rig.refresh()
	await shot("compare")
	sim.repair_all()
	panel.controls.Normal.pressed.emit()
	rig.controls.Setup.pressed.emit()
	rig.controls.Heat2.pressed.emit()
	panel.controls.Fast.pressed.emit()
	check(sim.time_rate==5. and sim.liquid.thermal_rate==30.,"independent clocks")
	panel.controls.Key.pressed.emit()
	check(not sim.pcm.key and not sim.running,"off")
	panel.controls.Key.pressed.emit()
	check(not sim.running and sim.pcm.key,"key on, engine stopped")
	panel.controls.Start.pressed.emit()
	sim.tick(1.)
	check(sim.running,"starter button")
	panel.controls.Pause.pressed.emit()
	panel.controls.Close.pressed.emit()
	check(hud._root.visible and not panel.is_visible_in_tree() and sim.paused,"leave lab")
	check(cam.is_processing_input() and cam.is_processing_unhandled_input(),"camera restored")
	check(hud._pause_btn.button_pressed and sim.liquid.thermal_rate==1. and sim.time_rate==1.,"3D synchronization")
	hud._open_lab()
	panel.select(3)
	for list in faults.Cases.CASES:
		for row in list:
			check(hud.INSPECT_GROUP.has(row[4]),"camera target "+row[4])
	faults._group(1)
	faults._pick(0)
	faults.controls.Find.pressed.emit()
	check(cam.inspection=="FuelRail" and hud._active_page=="Inspect","live 3D inspection")
	await shot("lab-return")
	main.queue_free()
	await process_frame
	print("Engine Lab UI checks ",checks," failures ",failures)
	quit(int(failures>0))
