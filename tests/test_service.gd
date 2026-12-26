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
	var bolts:AABB = model.get_node("Factory/trans_mount/TransMountFrameBolts").get_aabb()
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


# Use actual triangles in build mm. Tiny relief strokes fall below
# TriangleMesh's segment tolerance when tested directly in metres.
func lid_height(surface:TriangleMesh,x:float,z:float,above:=true) -> float:
	var p := PDC.BASE+Vector3(x,0,z)
	var a := p+Vector3.UP*116
	var b := p+Vector3.UP*100
	var hit := surface.intersect_segment(a,b) if above else surface.intersect_segment(b,a)
	return hit.position.y-PDC.BASE.y if hit else -INF


func check_pdc(model:EngineModel):
	var wiring := model.get_node("Factory/wiring")
	var lid := wiring.get_node("PowerDistributionCenterLid") as MeshInstance3D
	var feed := wiring.get_node("PowerDistributionCenterFeed") as MeshInstance3D
	var nut := wiring.get_node("PowerDistributionCenterFeedNut") as MeshInstance3D
	var eye := wiring.get_node("BatteryCableEyes") as MeshInstance3D
	var surface := TriangleMesh.new()
	var scale_mm := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),Vector3.ZERO)
	surface.create_from_faces(scale_mm*lid.mesh.get_faces())
	# From the radiator, screen right is build +X after the Factory mirror.
	# Test the upright of the first F and both bars, including the open foot.
	var y := PDC.LID_Y+PDC.STEP
	check(lid.global_basis.x.x<0 and lid_height(surface,-73.3,24)>y+.25
		and lid_height(surface,-70,29.5)>y+.25 and lid_height(surface,-70,26.25)>y+.25
		and absf(lid_height(surface,-70,24)-y)<.03,"readable raised F from the bumper")
	check(lid_height(surface,PDC.RELEASE_X,58.0)>y+.2
		and lid_height(surface,PDC.RELEASE_X,54.0)<y+.05
		and lid_height(surface,PDC.RELEASE_X+3,51.4)>y+.2,"outlined triangle points at the release")
	var directions:=0
	for z in [47.,42.]:
		for col in 134:
			if lid_height(surface,PDC.RELEASE_X-13.+.2*col,z)>y+.2:
				directions+=1
				break
	check(directions==2,"PUSH TAB above TO OPEN")
	var rows := 0
	var bullets:=0
	for i in 4:
		var z:float=PDC.WARNING_Z[i]
		if lid_height(surface,PDC.DOT_X,z)>PDC.LID_Y+.2 and i!=2: bullets+=1
		for col in 15:
			if lid_height(surface,PDC.TYPE_X+.08+.18*col,z)>PDC.LID_Y+.2:
				rows+=1
				break
	check(rows==4 and bullets==3 and lid_height(surface,PDC.DOT_X,PDC.WARNING_Z[2])<PDC.LID_Y+.05,
		"three bullet warnings over four left-aligned lines")
	var roof_ok := true
	for i in 35:
		var z := 3+i*.52
		var outer := lid_height(surface,-77,z) # clear of raised text and inside ink
		var inner := lid_height(surface,-77,z,false)
		if absf(outer-PDC.LID_Y-PDC._rise(z))>.08 or absf(outer-inner-PDC.WALL)>.06:
			roof_ok=false
	check(roof_ok and lid_height(surface,53,-52)==-INF,"continuous stepped roof, notch clear")
	var through := surface.intersect_segment(PDC.FEED+Vector3.BACK*20,PDC.FEED+Vector3.BACK*32)
	var arch := surface.intersect_segment(PDC.FEED+Vector3(0,8.75,20),PDC.FEED+Vector3(0,8.75,32))
	check(through.is_empty() and not arch.is_empty(),"B+ lead passes below the moulded arch")
	var key_ok := true
	var fitted := 0
	var clear := true
	for n in range(2,24):
		var p := PDC.fuse_position(n)
		var x := p.x-PDC.BASE.x
		var z := -8.0 if n%2 else -25.0
		var wall := PDC.LID_Y-PDC.WALL
		# Each cavity has a physical white key outline on the inner face.
		if absf(lid_height(surface,x,z-8.15,false)-(wall-.15))>.055: key_ok=false
		check(PDC.identify_lid(PDC.BASE+Vector3(x,wall,z))==PDC.identify(p),"inside cover matches cavity "+str(n))
		if PDC.AMPS[n]:
			fitted+=1
			var caption := PDC.identify(p)
			if not caption[0].begins_with("Fuse %d · "%n) or caption[1]!=PDC.CIRCUITS[n]: key_ok=false
		if n>3:
			var previous := PDC.fuse_position(n-2)
			if p.x-previous.x<=(12.0 if n<12 else 3.8): clear=false
	check(fitted==14 and key_ok,"22 keyed positions match the 14 fitted fuses and tap labels")
	check(clear and PDC.COLORS[30]=="#e6869b" and PDC.COLORS[40]=="#278453","pink 30A and green 40A cartridge caps clear each other")
	for amp in PDC.COLORS:
		var fuse := wiring.get_node("PowerDistributionCenterFuse%d"%amp) as MeshInstance3D
		# The MINI's two exposed blades are in the metal contacts mesh.
		var h := fuse.get_aabb().end.y*1000-PDC.fuse_position(3).y
		check(absf(h-(27.0 if amp>=30 else 16.3))<.01,"cartridge or blade height %d A"%amp)
	var link:=wiring.get_node("PowerDistributionCenterLinkNut") as MeshInstance3D
	check((link.get_aabb().get_center().x-nut.get_aabb().get_center().x)>.016,"B+ has separate cable and bus fasteners")
	model.set_exploded(.003)
	check((eye.position-feed.position).length()<.0001 and nut.position.y-eye.position.y>.020
		and lid.position.y-nut.position.y>.015,"cover then clamp release before the feed eye")
	model.set_exploded(.0085)
	check(absf(eye.position.x-feed.position.x)<.0001 and eye.position.y-feed.position.y>.014,
		"eye clears stud axially")
	model.set_exploded(.018)
	check(feed.position.x-eye.position.x>.035,"feed cleared before outboard separation")
	model.set_exploded(1.)
	var blades:=wiring.get_node("PowerDistributionCenterContacts") as MeshInstance3D
	var case:=wiring.get_node("PowerDistributionCenterFuse15") as MeshInstance3D
	var relay:=wiring.get_node("PowerDistributionCenterRelays") as MeshInstance3D
	check(case.position.is_equal_approx(blades.position) and absf(case.position.y-feed.position.y-.04)<.0001,
		"blade fuses lift together with contacts")
	check(relay.position.y>case.position.y and lid.position.y>relay.position.y,"relays clear sockets under the raised cover")
	model.set_exploded(1)
	check(absf(lid.position.y-feed.position.y-.116)<.0001,"room below opened lid")
	model.set_exploded(0)
	check(eye.position.is_zero_approx() and nut.position.is_zero_approx()
		and lid.position.is_zero_approx(),"PDC returns to its assembled pose")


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
	check_pdc(model)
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
	for key in ["Recovery","Controller","PCMFace","PowerCenter","PDCLid","OpenPDC","BatteryPack","EngineLoom","TIPSensor","UpstreamO2","DownstreamO2","Electrical"]:
		guide.enable_labels(key not in ["PDCLid","OpenPDC"])
		if key in ["PowerCenter","PDCLid","OpenPDC"]:
			hud._switch_page("Inspect")
			hud._choose_system("Electrical")
			await process_frame
			var button := hud.find_child("Inspect"+key,true,false) as Button
			check(button and button.is_visible_in_tree(),key+" button in Electrical")
			hud._controls_scroll.ensure_control_visible(button)
			button.pressed.emit()
		else:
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
		if key in ["PowerCenter","OpenPDC"]:
			var home_angle:float=cam.pitch_deg
			var slider:=hud.find_child("ExplodedSlider",true,false) as HSlider
			slider.value=.32
			var partial:float=cam.pitch_deg
			slider.value=1.
			check(home_angle>partial and partial>cam.pitch_deg and cam.pitch_deg<=26.,
				"inspection camera reveals tray below the lifted cover")
			var tray:=model.get_node("Factory/wiring/PowerDistributionCenterRelays") as MeshInstance3D
			if key=="PowerCenter":
				var roof:=model.get_node("Factory/wiring/PowerDistributionCenterLid") as MeshInstance3D
				var p:Vector2=cam.unproject_position(roof.to_global(roof.get_aabb().get_center()))
				var q:Vector2=cam.unproject_position(tray.to_global(tray.get_aabb().get_center()))
				check(p.y<q.y-root.get_visible_rect().size.y*.10,"lid and relays separate in projection")
			slider.value=0.
			check(is_equal_approx(cam.pitch_deg,home_angle),"inspect tray camera reseats")
		if key=="PDCLid":
			check(included==[&"PowerDistributionCenterLid"],"lid key visible on its own")
			var cover := model.get_node("Factory/wiring/PowerDistributionCenterLid") as MeshInstance3D
			var middle := PDC.BASE+Vector3(0,PDC.LID_Y-PDC.WALL,-15)
			var at:Vector2 = cam.unproject_position(cover.to_global(middle*.001))
			var right:Vector2 = cam.unproject_position(cover.to_global((middle+Vector3.RIGHT*20)*.001))
			var down:Vector2 = cam.unproject_position(cover.to_global((middle+Vector3.BACK*20)*.001))
			check(right.x>at.x and down.y>at.y and cam.global_position.y<cover.to_global(middle*.001).y,
				"underside map faces the camera upright")
			var target:=PDC.BASE+Vector3(PDC.fuse_position(4).x-PDC.BASE.x,PDC.LID_Y-PDC.WALL,-25)
			guide.pick(cam.unproject_position(cover.to_global(target*.001)))
			check(guide.chosen==cover and guide.caption==PDC.identify(PDC.fuse_position(4)),"tap underside diagram for the live circuit")
		if key=="OpenPDC":
			var panel = model.get_node("Factory/wiring/PowerDistributionCenterFuse40")
			var point: Vector3 = panel.to_global((PDC.fuse_position(3)+Vector3.UP*(PDC.CARTRIDGE_H-.225))*.001)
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
