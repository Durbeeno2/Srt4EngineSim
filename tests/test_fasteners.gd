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


# An AABB around a batch also contains the empty space between bolts.
# Require the label pin to be on the real triangles, including socket floors.
func _surface(mi: MeshInstance3D) -> TriangleMesh:
	var faces:=mi.mesh.get_faces()
	for i in faces.size(): faces[i]*=1000.0
	var tree:=TriangleMesh.new()
	tree.create_from_faces(faces)
	return tree


## Pins found on a mesh without a list are its own corners.
func _corner(mi:MeshInstance3D,point:Vector3) -> bool:
	for surface in mi.mesh.get_surface_count():
		for v:Vector3 in mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.distance_squared_to(point)<1e-9: return true
	return false


func _touches(tree:TriangleMesh,point:Vector3) -> bool:
	for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		if not tree.intersect_segment(point-axis*.36,point+axis*.36).is_empty(): return true
	return false


# How far a pin that misses stands from its part, for the report.
func _miss(tree:TriangleMesh,point:Vector3) -> String:
	var way:=""
	for axis:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var hit:=tree.intersect_segment(point,point+axis*15)
		if hit: way+=" %.1f%s"%[hit.position.distance_to(point),{Vector3.RIGHT:"+x",Vector3.LEFT:"-x",Vector3.UP:"+y",Vector3.DOWN:"-y",Vector3.BACK:"+z",Vector3.FORWARD:"-z"}[axis]]
	return way


func _right_mount(factory:Node) -> void:
	const Mount=preload("res://scripts/parts/t850_mounts.gd")
	var bracket:=_surface(factory.get_node("engine_mount/EngineMountPedestal"))
	var screws:=_surface(factory.get_node("engine_mount/EngineMountSupportBolts"))
	var cover:=_surface(factory.get_node("covers/TimingCover"))
	var back:=_surface(factory.get_node("belt/TimingBackplate"))
	var roller:=_surface(factory.get_node("belt/TimingMounts"))
	var spindles:=_surface(factory.get_node("belt/TimingSpindles"))
	var iron:=_surface(factory.get_node("block/Block"))
	var pump:=_surface(factory.get_node("belt/WaterPump"))
	var belt:=_surface(factory.get_node("belt/TimingBelt"))
	# The long foot stands on the block, one on the tensioner bracket and
	# one on the spacer boss of the water pump.
	var feet:={BlockHead.PEDESTAL_STATIONS[0]:[-208.9,iron],BlockHead.PEDESTAL_STATIONS[1]:[-222.8,roller],BlockHead.PEDESTAL_STATIONS[2]:[-222.8,pump]}
	for station:Vector2 in BlockHead.PEDESTAL_STATIONS:
		var seat:=Vector3(Mount.SUPPORT_X,station.y,-station.x)
		var end:=seat+Vector3.RIGHT*100
		check(_touches(screws,end),"100 mm support screw reaches block "+str(station))
		check(_touches(bracket,seat+Vector3.UP*8),"pedestal seat under screw "+str(station))
		var support:=Vector3(feet[station][0],seat.y,seat.z)
		check(_touches(bracket,support+Vector3(0,7,3)),"hollow foot reaches casting "+str(station))
		check(_touches(feet[station][1],support+Vector3(0,7,3)),"receiving face "+str(station))
		for i in 16:
			var r:=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/16.0)
			var a:=seat+r*4.97
			var b:=end+r*4.97
			check(iron.intersect_segment(seat+r*4.2,end+r*4.2).is_empty() and bracket.intersect_segment(a,b).is_empty()
				and roller.intersect_segment(a,b).is_empty() and pump.intersect_segment(a,b).is_empty(),"clear through-bore "+str(station))
			a=seat+r*9.65
			b=support+r*9.65
			check(cover.intersect_segment(a,b).is_empty() and back.intersect_segment(a,b).is_empty()
				and belt.intersect_segment(a,b).is_empty(),"pedestal sleeve clearance "+str(station))
		if station==BlockHead.TENSIONER_INDEX:
			check(spindles.intersect_segment(seat,end).is_empty(),"temporary alignment bolt removed")
	var eye:=Mount.SOCKET_SEAT
	var pin:=_surface(factory.get_node("engine_mount/EngineMountBolts"))
	var sleeve:=_surface(factory.get_node("engine_mount/EngineMountSleeve"))
	check(_touches(pin,eye+Vector3.RIGHT*85),"OE isolator bolt length")
	check(pin.intersect_segment(eye-Vector3.RIGHT*15,eye-Vector3.RIGHT*5).is_empty(),"open socket")
	for i in 16:
		var a:=eye+Vector3.UP.rotated(Vector3.RIGHT,i*TAU/16.)*6
		var b:=a+Vector3.RIGHT*85
		var thread:=eye+(a-eye)*.8
		check(sleeve.intersect_segment(a,b).is_empty() and bracket.intersect_segment(thread,thread+Vector3.RIGHT*85).is_empty(),
			"isolator sleeve and thread axes")
	# PL 9-144 Fig. 96: 119 mm, measured level in the car, from the rear ear screw to hole B.
	var level:=Basis(Vector3.RIGHT,Mount.LEAN)
	var mark:=Mount.index_hole()
	var datum:=Mount.leaned(Mount.TOP,Mount.TOP+Vector3(mark.x,30,Mount.TOWER+mark.y))
	var tower_plate:=_surface(factory.get_node("engine_mount/EngineMountUpperTower"))
	var lean:=Mount.turned(Mount.TOP)
	check(absf((datum-lean.y*30-Mount.pad_seat(true)).dot(level*Vector3.BACK)-119.0)<.5,"PL 9-144 projected alignment")
	check(tower_plate.intersect_segment(datum,datum-lean.y*20).is_empty()
		and not tower_plate.intersect_segment(datum+lean.x*9,datum+lean.x*9-lean.y*20).is_empty(),"alignment hole through the body bracket")
	var tower_seat:=Mount.leaned(Mount.TOP,Mount.TOP+Vector3(0,Mount.TOWER_SEAT,Mount.TOWER))
	for id in ["UpperTower","UpperTowerBushing","UpperTowerSleeve","UpperLink","UpperRubber"]:
		var joint:=_surface(factory.get_node("engine_mount/EngineMount"+id))
		for i in 12:
			var a:=tower_seat+lean*Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)*5.8
			check(joint.intersect_segment(a,a-lean.y*64).is_empty(),"upper tower bore "+id)


func _mount_travel(model:EngineModel) -> void:
	var mount:=model.get_node("Factory/engine_mount") as Node3D
	for t in [.002,.05,.16,.3,.44,.53,1.,0.]:
		model.set_exploded(t)
		var bracket:Vector3=mount.get_node("EngineMountPedestal").position
		var hardware:Vector3=mount.get_node("EngineMountSupportBolts").position
		var tower:Vector3=mount.get_node("EngineMountUpperTowerBolt").position
		var link:Vector3=mount.get_node("EngineMountUpperLink").position
		check(absf(tower.x-link.x)<.00001 and absf(tower.z-link.z)<.00001,"tower bolt lifts on axis")
		check(absf(bracket.y-hardware.y)<.00001 and absf(bracket.z-hardware.z)<.00001,
			"all support screws stay centered in sleeves")
		if t<.54: check(absf((bracket+mount.position).y)<.00001,"pedestal stays in cover axis")
		if t==1.:
			check(tower.y-link.y>.065 and bracket.x-hardware.x>.101,"tower and bracket screws completely clear")
		elif t==0.:
			check(hardware.is_zero_approx() and tower.is_zero_approx() and bracket.is_zero_approx(),"mount reseats")


func _drive_fits(model:EngineModel) -> void:
	var factory:=model.get_node("Factory") as Node3D
	var nose:=_surface(factory.get_node("rotating/Crankshaft/CrankJournals"))
	var key:=_surface(factory.get_node("rotating/Crankshaft/CrankKey"))
	var hub:=_surface(factory.get_node("belt/crank").get_child(0))
	var arm:=_surface(factory.get_node("belt/Accessories"))
	var seat:=_surface(factory.get_node("engine_mount/EngineMountLowerBracket"))
	var pivot:=Accessories.TENSIONER_PIVOT
	check(_touches(nose,Vector3(-297.7,10,0)),"scan-registered crank end face")
	check(not nose.intersect_segment(Vector3(-232,0,0),Vector3(-228,0,0)).is_empty(),
		"blind hole ends behind the M12 damper screw")
	for i in 16:
		var r:=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/16.)
		check(nose.intersect_segment(Vector3.LEFT*300+r*6,Vector3.LEFT*233+r*6).is_empty(),
			"full damper screw envelope enters the crank")
		var a:=pivot+Vector3.RIGHT*6+r*5
		check(arm.intersect_segment(a,a+Vector3.RIGHT*44).is_empty(),"M10 clears tensioner arm and drum")
		var thread:=pivot+r*4.1
		check(seat.intersect_segment(thread+Vector3.RIGHT*43,thread+Vector3.RIGHT*64).is_empty(),
			"tensioner pivot thread enters the lower bracket")
	check(_touches(arm,pivot+Vector3(6,9,0)) and _touches(seat,pivot+Vector3(44.7,9,0)),
		"tensioner arm washer recess and support face")
	check(_touches(nose,Vector3(-260.1,11.8,0)) and _touches(key,Vector3(-260.1,11.91,0))
		and _touches(key,Vector3(-260.1,16.77,0)),"Woodruff arc nests in the crank")
	for side in [-1.,1.]:
		var p:=Vector3(-260.1,12,side*2.2)
		check(nose.intersect_segment(p,p+Vector3.UP*5).is_empty(),"clear Woodruff slot")
		var edge:=Vector3(0,16.8,side*2.225)
		check(hub.intersect_segment(edge-Vector3.RIGHT*23,edge+Vector3.RIGHT*15).is_empty()
			and _touches(hub,edge-Vector3.RIGHT*10+Vector3.UP*.55),"sprocket keyway length and depth")
	for row in [["fuel_line/FuelSupplyHose",preload("res://scripts/parts/fuel_feed.gd").supply()],
			["recovery/RecoveryHose",preload("res://scripts/parts/service_bottle.gd").route()]]:
		var mesh:ArrayMesh=factory.get_node(row[0]).mesh
		var rest:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var flex:PackedVector3Array=mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
		for endpoint:Vector3 in [row[1][0],row[1][-1]]:
			var collar:=0
			var motion:=0.
			for i in rest.size():
				if (rest[i]*1000).distance_to(endpoint)<10.:
					collar+=1
					motion=maxf(motion,rest[i].distance_to(flex[i]))
			check(collar>=24 and motion<.00001,"fixed hose coupling ring "+row[0])
	var gear:=factory.get_node("belt/crank") as Node3D
	var grille:=factory.get_node("covers/TimingCover") as Node3D
	var damper:=gear.get_node("CrankDamper") as Node3D
	var screws:=factory.get_node("covers/TimingCoverScrews") as Node3D
	var driver:=factory.get_node("belt/AccessoryBolts") as Node3D
	for t in [.0002,.0004,.0006,.001,.02,.05,.14,.35,.58,.83,1.,0.]:
		model.set_exploded(t)
		var pull:=gear.global_position.x+Valvetrain.BELT_X*.001
		var outside:=damper.global_position.x+Accessories.DAMPER_X*.001
		check(pull<=grille.global_position.x+.00001 and grille.global_position.x<=screws.global_position.x+.00001
			and screws.global_position.x<=outside+.00001,"cover stays between damper and sprocket "+str(t))
		check(absf(outside-driver.global_position.x)<.00001,"tensioner and damper move as one accessory train")
		if t==.0006: check(pull>.064,"gear clears crank tip before lateral travel")
		if t==0.:
			check(absf(pull)<.00001 and absf(outside)<.00001,"front drive reseats")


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
	_right_mount(game.model.get_node("Factory"))
	_mount_travel(game.model)
	_drive_fits(game.model)
	# Inspect the actual bores along each bolt axis, not just the head centres.
	var belt:=_surface(game.model.get_node("Factory/belt/TimingBelt"))
	for pair in [["covers/TimingCover","TimingCoverScrews",-246.6],["belt/TimingBackplate","TimingBackplateBolts",-221]]:
		var plate:=_surface(game.model.get_node("Factory/"+pair[0]))
		for tip in Guide.tips(pair[1]):
			var start:=tip*1000.0
			var end:=Vector3(pair[2],start.y,start.z)
			check(plate.intersect_segment(start,end).is_empty(),pair[1]+" open through bore "+str(start))
			if pair[1]=="TimingCoverScrews":
				for j in 12:
					var offset:=Vector3.UP.rotated(Vector3.RIGHT,j*TAU/12.0)*5.6
					check(belt.intersect_segment(start+offset,end+offset).is_empty(),"belt clearance at "+str(start))
	for pair in [["engine_mount/EngineMountLowerBracket","EngineMountLowerSideBolts",Vector3.BACK]]:
		var bracket:=_surface(game.model.get_node("Factory/"+pair[0]))
		for tip in Guide.tips(pair[1]):
			var start:=tip*1000.0
			check(bracket.intersect_segment(start,start+pair[2]*40).is_empty(),pair[1]+" clear axis "+str(start))
			var rim:Vector3=start+Vector3.UP*8
			check(not bracket.intersect_segment(rim,rim+pair[2]*10.5).is_empty(),pair[1]+" seat "+str(start))
	var pins:=0
	var registered:={}
	var totals:={}
	for mi:MeshInstance3D in guide._bolt_heads:
		var key:=String(mi.name)
		if not Guide.known(key): continue
		registered[key]=true
		var points:PackedVector3Array=guide._bolt_heads[mi]
		pins+=points.size()
		var tree:=_surface(mi)
		check(not points.is_empty(),key+" has an inspection point")
		for p in points:
			check(_touches(tree,p*1000) or _corner(mi,p),key+" pin touches hardware "+str((p*1000).snappedf(.1))+" "+_miss(tree,p*1000))
			check(mi.get_aabb().grow(.0002).has_point(p),key+" head on mesh "+str(p))
			var spec:=Guide.at_hit(key,p,points)
			check(not spec.is_empty(),key+" identified "+str(p))
			if spec.is_empty(): continue
			for number in ["6504033","6101527","6100918","6501742","5102725AA","6502034","6102067AA","6506379AA","6503703"]:
				if number in spec.detail: totals[number]=totals.get(number,0)+1
	for key in Guide.TRANS.keys()+Guide.Motor.SPECS.keys()+["HeadHardware","GirdleFasteners","ThrottleHardware",
			"ExhaustJointHardware","TransMountBolts","T850BellFasteners","EngineMountBolts","EngineMountLowerBolts",
			"EngineMountUpperBolts","EngineMountSupportBolts"]:
		check(key in registered,key+" present")
	check(totals=={"6504033":10,"6100918":18,"6501742":3,
		"6502034":12,"6102067AA":8,"6506379AA":1,"6503703":3},"assignments "+str(totals))
	check(Guide.at_hit("HeadHardware",Vector3(.221,.337,.029),[]).is_empty(),"no callout for gallery plug")
	check(Guide.at_hit("ThrottleHardware",Vector3.ZERO,[]).is_empty(),"no callout outside flange")
	for row in [["WaterPumpInletRetainer",1],["ThermostatFasteners",3],["ThermostatOutletBolts",2],
			["TimingCoverScrews",7],["TimingBackplateBolts",6],["CrankTarget",4],
			["GirdleFasteners",20],["HeadHardware",10],["CamCapBolts",25],["BalanceCarrierBolts",4],
			["DriveplateBolts",8],["ModuleBolts",4],["T850BellRetainerScrews",2],["T850IdlerBolt",1],
			["EngineMountUpperPadBolts",2],["EngineMountLowerSideBolts",4],["EngineMountSupportBolts",3],
			["EngineMountBolts",1],["EngineMountRailBolts",4],["TimingSpindles",3],
			["EngineMountUpperTowerBolt",1],["EngineMountUpperBolts",2],["EngineMountUpperCoreBolt",1],
			["ACBolts",4],["PowerSteeringHardware",5],["GeneratorBolts",9],["AccessoryBolts",2],
			["TurboSupportUpper",1],["TurboSupportLower",1],["ElbowSupportUpper",1],
			["TurboSupportUpperNut",1],["TurboSupportLowerNut",1],["ElbowSupportUpperNut",1],
			["IntakeSupportBolt",1],["IntakeManifoldBolts",5],["ExhaustJointHardware",10],["OilPumpBolts",5],
			["IntercoolerStuds",4],["IntercoolerNuts",4],["SurgeValveBolts",3],
			["StarterOutputNut",1],["GeneratorOutputNut",1],
			["PowerDistributionCenterMounts",2],["PowerDistributionCenterFeedNut",1],["PowerDistributionCenterLinkNut",1],
			["TransMountBolts",3],["TransMountThroughBolt",1],["TransMountFrameBolts",4],["TransMountFrameNut",1],["BatteryTrayScrews",2],["BatteryTrayNuts",2],["BatteryHoldDownBolt",1],
			["ShiftPlateBolts",7],["T850ImpactNuts",2],["ShiftCableBolts",2],["T850CoverBolts",12],["T850EndBolts",11],["T850ExtensionBolts",5],
			["RingBolts",12],["CarrierScrews",11],["T850DiffBolts",8]]:
		check(row[0] in registered,row[0]+" attached to running model")
		check(Guide.tips(row[0]).size()==row[1],row[0]+" head count")
	for name in TurboParts.OUTLET_KEYS+TurboParts.LINE_KEYS+EngineModel.CoolerLines.KEYS:
		check(registered.has(name) and Guide.tips(name).size()==1,name+" independent fitting guide")
	# Confirm a real head is picked on the default inspection camera with
	# labels turned off. Recheck after teardown and exact reassembly.
	var render:="--render" in OS.get_cmdline_user_args()
	hud._switch_page("Inspect")
	for row in [["Gears & LSD","ShiftTower","ShiftPlateBolts","6100298"],
			["Engine","EngineMounts","EngineMountBolts","6506379AA"],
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
	print("Verified ",pins," fastener targets in ",registered.size()," named groups")
	print("Fastener checks ",checks," failures ",faults)
	quit(1 if faults else 0)
