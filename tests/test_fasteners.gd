## Run with -- --render to capture actual service-guide picks.
extends SceneTree

const Guide = preload("res://scripts/parts/fastener_guide.gd")
var faults:=0
var checks:=0

func _initialize() -> void:
	_run.call_deferred()


func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		faults+=1
		print("FAIL ",what)


func _run() -> void:
	root.size=Vector2i(2400,1080)
	var game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	for i in 64: await process_frame
	game.sim.paused=true
	var hud=game.hud
	var cam=game.get_node("Camera3D")
	var guide=hud._guide
	var registered:={}
	var totals:={}
	for mi:MeshInstance3D in guide._bolt_heads:
		var key:=String(mi.name)
		if not Guide.known(key): continue
		registered[key]=true
		var points:PackedVector3Array=guide._bolt_heads[mi]
		for p in points:
			check(mi.get_aabb().grow(.0002).has_point(p),key+" head on mesh "+str(p))
			var spec:=Guide.at_hit(key,p,points)
			check(not spec.is_empty(),key+" identified "+str(p))
			if spec.is_empty(): continue
			for number in ["6504033","6101527","6100918","6501742","5102725AA","6502034","6102067AA"]:
				if number in spec.detail: totals[number]=totals.get(number,0)+1
	for key in Guide.TRANS.keys()+Guide.Motor.SPECS.keys()+["HeadHardware","GirdleFasteners","ThrottleHardware",
			"ExhaustJointHardware","TransMountBolts","T850BellFasteners","EngineMountBolts","EngineMountLowerBolts",
			"EngineMountUpperBolts","EngineMountSupportBolts"]:
		check(key in registered,key+" present")
	check(totals=={"6504033":10,"6101527":6,"6100918":18,"6501742":3,"5102725AA":1,"6502034":12,"6102067AA":2},"assignments "+str(totals))
	check(Guide.at_hit("HeadHardware",Vector3(.221,.337,.029),[]).is_empty(),"no callout for gallery plug")
	check(Guide.at_hit("ThrottleHardware",Vector3.ZERO,[]).is_empty(),"no callout outside flange")
	for row in [["ShiftPlateBolts",7],["T850CoverBolts",12],["T850EndBolts",11],["T850ExtensionBolts",5],
			["RingBolts",12],["CarrierScrews",11],["T850DiffBolts",8]]:
		check(Guide.tips(row[0]).size()==row[1],row[0]+" head count")
	# Confirm a real head is picked on the default inspection camera with
	# labels turned off. Recheck after teardown and exact reassembly.
	var render:="--render" in OS.get_cmdline_user_args()
	hud._switch_page("Inspect")
	for row in [["Gears & LSD","ShiftTower","ShiftPlateBolts","6100298"],
			["T850 case","TTop","T850EndBolts","5069183AA"],
			["Gears & LSD","Quaife","RingBolts","6502034"]]:
		hud._choose_system(row[0])
		hud._camera_buttons[row[1]].pressed.emit()
		for i in 3: await process_frame
		var mi:=game.model.find_child(row[2],true,false) as MeshInstance3D
		var home:=mi.global_transform
		for t in [0.,1.,0.]:
			hud._explode_slider.value=t
			for i in 3: await process_frame
			var seen:=false
			for tip:Vector3 in guide._bolt_heads[mi]:
				guide.pick(cam.unproject_position(mi.global_transform*tip))
				if guide.chosen==mi and row[3] in guide.caption[1]:
					seen=true
					break
			print(row[1]," ",t," ",guide.caption)
			if render:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://export/scanqa/bolt_%s_%d.png"%[row[1],int(t)])
			check(seen,row[1]+" bolt pick "+str(t))
			if t==0: check(mi.global_transform.is_equal_approx(home),row[1]+" reseats")
		cam._reset()
		await process_frame
	game.audio.set_process(false)
	game.audio.stop()
	await process_frame
	OS.delay_msec(200)
	game.queue_free()
	await process_frame
	print("Fastener checks ",checks," failures ",faults)
	quit(1 if faults else 0)
