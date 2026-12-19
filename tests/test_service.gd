extends SceneTree
var failures := 0
const PDC = preload("res://scripts/parts/service_pdc.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")
const Sensors = preload("res://scripts/parts/service_sensors.gd")
const PCM = preload("res://scripts/parts/service_pcm.gd")

func check(ok:bool, title:String):
	if not ok:
		print("FAIL ",title)
		failures+=1
	else: print("PASS ",title)

func shot(id:String):
	await process_frame
	if "capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("export/serviceqa/"+id+".png")

# Relative bounds in the engine build frame, before the vehicle mirror.
# Guard the photographed spacing, not an assumed production tolerance.
func check_bay(model:EngineModel):
	var battery:AABB = model.get_node("Factory/wiring/Battery").get_aabb()
	var tray:AABB = model.get_node("Factory/wiring/BatteryTray").get_aabb()
	var pdc:AABB = model.get_node("Factory/wiring/PowerDistributionCenterLid").get_aabb()
	var lid:AABB = model.get_node("Factory/airbox/AirboxLid").get_aabb()
	var bolts:AABB = model.get_node("Factory/trans_mount/TransMountBolts").get_aabb()
	var seat := InductionParts.AIRBOX*.001
	var battery_gap := battery.position.z-lid.end.z
	var side_gap := pdc.position.x-battery.end.x
	var front_gap := pdc.position.z-(seat.z+.064)
	check(tray.position.y>bolts.end.y and tray.position.y-bolts.end.y<.012,"tray clears T850 mount bolts")
	check(battery_gap>.003 and battery_gap<.025 and side_gap>.003 and side_gap<.025,"airbox and fuse box sit close to battery")
	check(front_gap>.004 and front_gap<.03 and pdc.position.z<battery.position.z,"PDC fits behind the airbox step")
	check(absf(pdc.end.y-battery.end.y)<.035 and absf(seat.y+.068-pdc.end.y)<.025,"airbox roof, PDC lid and battery top heights")
	var outline := EngineModel.AirCleaner.outline()
	var left := INF
	var right := INF
	for p in outline:
		if p.x<-80: left=minf(left,p.y)
		if p.x>30: right=minf(right,p.y)
	check(right-left>15 and right-left<40,"front lip sweeps back toward fender")


# Compare actual transformed wire ends and seal rims in the unmirrored
# Factory frame. This catches a plug being re-clocked independently of
# the harness, even if its new orientation still fits the rail.
func near_vertex(factory:Node3D,mesh:MeshInstance3D,mm:Vector3,tolerance:float) -> bool:
	var local := mesh.to_local(factory.to_global(mm*.001))
	var limit := tolerance*tolerance*.000001
	for vertex:Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if vertex.distance_squared_to(local)<limit: return true
	return false


func check_harness(model:EngineModel):
	var factory := model.get_node("Factory") as Node3D
	var rail := factory.get_node("wiring/InjectorLeads") as MeshInstance3D
	var oxygen := factory.get_node("wiring/OxygenLeads") as MeshInstance3D
	var loom := factory.get_node("wiring/EngineHarness") as MeshInstance3D
	check(Fuel.socket_axis().y>.65 and Fuel.socket_axis().z>0,"injector plugs point up behind the rail")
	for i in 4:
		var boots := factory.get_node("intake/InjectorPlugs/PlugBoot%d"%(i+1)) as MeshInstance3D
		for pin in 2:
			var p := Fuel.injector_boot(i,pin)
			check(near_vertex(factory,boots,p,1.1) and near_vertex(factory,rail,p,1.0),
				"injector %d wire %d seated"%[i+1,pin+1])
		check(near_vertex(factory,loom,Vector3(Fuel.tip(i).x,408,-121),16),
			"loom above injector %d"%(i+1))
	for pin in 3:
		var p := Fuel.MAP_FACE+Vector3((pin-1)*4.7,55.3,0)
		check(near_vertex(factory,factory.get_node("intake/MAPPlug/MAPBoots"),p,1.1)
			and near_vertex(factory,rail,p,1.4),"MAP wire %d seated"%(pin+1))
	check(near_vertex(factory,loom,Vector3(-210,468,-44),10)
		and near_vertex(factory,loom,Vector3(-191,454,60),13),"loom crosses over timing shoulder")
	for upper in [true,false]:
		var name := "UpstreamO2" if upper else "DownstreamO2"
		var end := Sensors.UPPER if upper else Sensors.LOWER
		var sensor := factory.get_node("sensors/"+name)
		for pin in 4:
			var p := end+Sensors.oxygen_cavity(pin)
			check(near_vertex(factory,sensor.get_node("Seals"),p,1.1)
				and near_vertex(factory,oxygen,p,1.0)
				and near_vertex(factory,sensor.get_node("BootAndLead"),p-Vector3.UP*34,1.1),
				"%s wire %d seated on both sides"%[name,pin+1])
	check(Sensors.UPPER.x< -165 and Sensors.UPPER.y>350 and Sensors.LOWER.z>450
		and Sensors.LOWER.x>0,"upstream at timing end, downstream on body side")


func _initialize():
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	var hud = game.hud
	var cam = game.get_node("Camera3D")
	var guide = hud._guide
	var model = game.model
	var pins = hud.find_child("PartLabels",true,false)
	pins.button_pressed=true
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	for i in 63: await process_frame
	for group in [&"wiring",&"recovery",&"radiator"]:
		var b = hud._group_buttons[group]
		b.button_pressed=true
		b.pressed.emit()
		check(model.get_node("Factory/"+group).visible,group)
	hud._switch_page("Tools")
	await process_frame
	hud._controls_scroll.ensure_control_visible(hud.find_child("VacuumFlow",true,false))
	await shot("hardware")
	check_bay(model)
	check_harness(model)
	var controller = model.get_node("Factory/wiring/PCM")
	var box := AABB()
	for id in ["PCM","PCMCoolingFins","PCMHousing","PCMReceptacles"]:
		var b: AABB = model.get_node("Factory/wiring/"+id).get_aabb()
		box = box.merge(b) if box.has_volume() else b
	check((box.size*1000).distance_to(Vector3(152.91,228.85,50.04))<.03,"replacement PCM envelope")
	check(controller.basis.y.dot(Vector3.UP)>.999 and controller.position.z<-.39 and controller.basis.z.z>.94,"upright PCM facing powertrain at radiator")
	check(PCM.port(3).y>PCM.port(0).y and PCM.BOLTS.size()==3,"PCM clocking and mount holes")
	check(PDC.AMPS==[0,0,0,40,40,30,30,0,40,30,40,0,0,20,20,15,0,0,15,0,0,20,10,15],"PL 366 turbo MTX ABS fuse ratings")
	for key in guide.COLORS:
		var button = hud.find_child(key+"Flow",true,false)
		button.button_pressed=true
		check(guide.paths.has(key) and guide.paths[key][0].get_baked_length()>.2,key)
		await shot(key)
	await shot("combined")
	hud._inspect("KnockSensor")
	await process_frame
	var found := false
	for mi in cam._anchors:
		var pos = cam.unproject_position(mi.global_transform*mi.get_aabb().get_center())
		cam._pick_part(pos)
		if guide.chosen:
			found = guide.caption[0]=="Knock sensor"
			if found: break
	check(found,"pin on actual sensor surface")
	await shot("sensor")
	hud._inspect("KnockSensor")
	for key in guide.COLORS: hud.find_child(key+"Flow",true,false).button_pressed=false
	for key in ["Recovery","Controller","PCMFace","PowerCenter","OpenPDC","BatteryPack","EngineLoom","TIPSensor","UpstreamO2","DownstreamO2","Electrical"]:
		hud._inspect(key)
		check(cam.inspection==key,key)
		check(guide.chosen==null,"clear previous pin")
		var included = cam._anchors.map(func(n):return n.name)
		if key=="Recovery":
			check("RecoveryHose" in included and "ThermostatNeck" in included and "RadiatorCap" in included,
				"recovery inspection includes the pressure cap and filler connection")
		if key in ["TIPSensor","EngineLoom"]:
			check("TIPLeads" in included and model.get_node("Factory/wiring/TIPLeads").is_visible_in_tree(),"three lead branch visible in "+key)
		if key=="EngineLoom":
			check("InjectorLeads" in included and "OxygenLeads" in included,"both branches in engine loom")
			for amount:float in [.025,.5,1,0]:
				hud.find_child("ExplodedSlider",true,false).value=amount
				var loom := model.get_node("Factory/wiring/EngineHarness") as MeshInstance3D
				for id in ["InjectorLeads","OxygenLeads"]:
					var leads := model.get_node("Factory/wiring/"+id) as MeshInstance3D
					check(leads.global_transform.is_equal_approx(loom.global_transform),id+" follows conduit")
		if key in ["Controller","PCMFace"]:
			check("PCMContacts" in included and "PCMReceptacles" in included and ("PCMPlugs" in included)==(key=="Controller"),"populated module and plug visibility")
		if key in ["PowerCenter","OpenPDC"]:
			check("PowerDistributionCenterRelays" in included and ("PowerDistributionCenterLid" in included)==(key=="PowerCenter"),"PDC cover and relays")
		await shot(key)
		if key=="OpenPDC":
			var panel = model.get_node("Factory/wiring/PowerDistributionCenterFuse40")
			var point: Vector3 = panel.to_global((PDC.fuse_position(3)+Vector3.UP*17)*.001)
			guide.pick(cam.unproject_position(point))
			check(guide.chosen and guide.caption[0]=="Fuse 3 · 40 A" and guide.caption[1]=="Headlamps","tap calibrated PDC cavity")
			await shot("PDCpin")
		if key=="PCMFace":
			var point: Vector3 = controller.to_global((PCM.port(3)+Vector3.RIGHT*15)*.001)
			guide.pick(cam.unproject_position(point))
			check(guide.chosen and guide.caption[0]=="PCM C4 · Green","tap unpopulated C4 shroud")
			await shot("PCMpin")
	hud._inspect("")
	guide.enable_labels(false)
	check(not guide.is_processing(),"guide off")
	game.audio.set_process(false)
	game.audio.stop()
	await process_frame
	OS.delay_msec(250)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
