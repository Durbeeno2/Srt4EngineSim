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
	for i in 6:
		panel.controls["Tab"+str(i)].pressed.emit()
		await process_frame
		check(panel.page==i and panel.pages[i].visible,"instrument page "+str(i))
		buttons(panel)
		if i<2:
			var ui=panel.pages[i]
			for j in 4:
				ui.controls[("View" if i==0 else "Loop")+str(j)].pressed.emit()
				await shot(("live" if i==0 else "flow")+str(j))
			ui.controls[("View" if i==0 else "Loop")+"0"].pressed.emit()
		if i==4: await shot("clear")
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
