## Regression for real HUD isolation, projected clearance, moving poses and
## exact reseating. Pass -- --all-steps to exercise every slider detent.
extends SceneTree

var cam: OrbitCamera
var model: EngineModel
var faults := {}
var cases := 0
var meshes := 0
var hud: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, part: String = "") -> void:
	if ok: return
	var key := cam.inspection+" "+what
	if not faults.has(key):
		faults[key] = true
		print("FAIL ",key," at ",model._exploded," ",part)


func _project(mi: MeshInstance3D) -> Rect2:
	# Outline points. The corners of a slanted part's box lie far outside it.
	var tips := OrbitCamera._tips(mi.mesh)
	var rect := Rect2()
	var size := root.get_visible_rect().size
	for i in tips.size():
		var p := mi.global_transform*tips[i]
		var uv := cam.unproject_position(p)/size
		_check(p.is_finite() and uv.is_finite() and cam.is_position_in_frustum(p),"clipping",mi.name)
		if i==0: rect=Rect2(uv,Vector2.ZERO)
		else: rect=rect.expand(uv)
	return rect


## The area that the open panels leave to the engine.
func _free() -> Rect2:
	var size := root.get_visible_rect().size
	var area: Rect2 = hud._guide.frame
	return Rect2(area.position/size,area.size/size).grow(.004)


func _inspect_pose() -> void:
	cases+=1
	for mi in cam._anchors:
		_check(mi.is_visible_in_tree() and bool(cam.cull_mask & mi.layers),"hidden",mi.name)
		_check(mi.global_transform.is_finite(),"invalid transform",mi.name)
		if cam.inspection in OrbitCamera.CLOSE_UP and model._exploded<.14: continue
		var rect := _project(mi)
		_check(_free().encloses(rect),"HUD overlap",mi.name)


func _travel(poses: Dictionary, id: String) -> Vector3:
	var mi := model.find_child(id,true,false) as MeshInstance3D
	if mi==null or not poses.has(mi):
		_check(false,"missing part",id)
		return Vector3.ZERO
	# Undo the X mirror to test motion along the transmission build axes.
	return (mi.global_position-poses[mi].origin)*Vector3(-1,1,1)


func _takeoff(poses: Dictionary, step: int) -> void:
	_check(_travel(poses,"T850Case").length()<.0001,"case moved")
	if step==1:
		for mi in poses:
			_check(mi.global_position.distance_to(poses[mi].origin)<.02,"first step jump",mi.name)
	if step==25:
		var plate := _travel(poses,"ShiftPlate")
		_check(plate.y>.20 and _travel(poses,"ShiftPlateBolts").y>plate.y,"shift plate order")
		_check(_travel(poses,"T850EndHousing").length()<.0001,"early end cover")
	if step==75:
		_check(_travel(poses,"T850DiffBolts").length()<.0001,"early differential screws")
		_check(_travel(poses,"T850ExtensionBolts").x<-.05,"extension screws still seated")
	if step==50:
		var end := _travel(poses,"T850EndHousing")
		_check(end.x>.5 and _travel(poses,"T850EndPlate").x>end.x,"cover order")
		_check(_travel(poses,"ShiftRail15").length()<.0001,"early rail")
	if step<=72:
		var shaft := _travel(poses,"TInputShaft")
		for id in ["TIntermediateShaft","TReverseIdler","Fork34","ShiftRail34"]:
			_check(_travel(poses,id).distance_to(shaft)<.0001,"lifting bar",id)
	if step==100:
		_check(_travel(poses,"TInputShaft").distance_to(Vector3(.35,0,0))<.0001,"axial lift")
		_check(_travel(poses,"Fork34").y>.16 and _travel(poses,"ShiftRail15").y>.19,"fork release")
		_check(_travel(poses,"T850DiffCover").z>_travel(poses,"FinalRing").z and _travel(poses,"FinalRing").z>.24,"differential order")


func _live_pose() -> void:
	var pose := EngineState.new()
	for i in 8:
		pose.crank_deg = i*89.0
		pose.drive.input_angle = i*1.73
		pose.drive.carrier_angle = i*.78
		pose.drive.split_angle = i*.24
		pose.drive.clutch = float(i%2)
		pose.drive.gear = [1,2,3,4,5,0,-1,0][i]
		pose.drive.gate = i%3-1
		pose.drive.selector = 1 if i%2 else -1
		model.apply_state(pose)
		_inspect_pose()
	model.apply_state(EngineState.new())


func _tap(point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position=point
	event.pressed=true
	cam._last_tap_us=-1000000
	cam._unhandled_input(event)
	event.pressed=false
	cam._input(event)


func _run() -> void:
	root.size=Vector2i(1920,1080) # headless starts on a square canvas
	var game := preload("res://main.tscn").instantiate()
	root.add_child(game)
	game.sim.paused=true
	game.audio.set_process(false)
	await process_frame
	cam=game.get_node("Camera3D")
	model=game.model
	model.apply_state(EngineState.new())
	var keys := OrbitCamera.DETAILS+OrbitCamera.CONTEXT_VIEWS+["Shafts"]
	var samples := [1,10,25,50,65,72,75,90,100]
	if "--all-steps" in OS.get_cmdline_user_args(): samples=range(1,101)
	hud=game.hud
	var slider: HSlider=game.hud.find_child("ExplodedSlider",true,false)
	var last:=0.
	for i in range(1,1001):
		var fraction:=i*.001
		var progress:float=game.hud.teardown_progress(fraction)
		_check(progress>last and progress<=1.,"monotone release")
		if i==40: _check(absf(progress-.0006)<.000001,"early axial release visible")
		if i>=150: _check(is_equal_approx(progress,fraction),"preserve factory takeoff timings")
		last=progress
	for key in keys:
		# Switch directly from another fully separated inspection.
		game.hud._camera_buttons[key].pressed.emit()
		_check(cam.inspection==key and not cam._anchors.is_empty(),"selection",key)
		if slider.value==1.0: _inspect_pose()
		slider.value=0.0
		var poses := {}
		for mi in cam._anchors: poses[mi] = mi.global_transform
		meshes+=poses.size()
		if key in ["TurboJournals","TurboThrust","TurboRotor","TurboCartridge","ConverterPipe"]:
			_check(cam.cull_mask==OrbitCamera.DETAIL_LAYER,"isolated hardware")
		var fitted := cam.global_transform
		var trace := {}
		for step in samples:
			slider.value = step*.01
			_inspect_pose()
			if key in EngineModel.CARTRIDGE_START and step==25:
				var name:="TurboShaftNut"
				if key=="TurboThrust": name="TurboCoverOSeal"
				if key=="TurboJournals": name="TurboColdBearing"
				var expected:=model.get_node("Factory/turbo/"+name) as MeshInstance3D
				_check(expected.position.x-Vector3(expected.get_meta("cartridge_home")).x>.001,"service phase starts before midtravel",name)
			if key=="T850":
				_takeoff(poses,step)
				trace[step]={}
				for mi in poses: trace[step][mi]=mi.global_transform
		if key=="T850":
			for i in range(samples.size()-1,-1,-1):
				var step: int=samples[i]
				slider.value=step*.01
				for mi in poses: _check(mi.global_transform.is_equal_approx(trace[step][mi]),"reverse travel",mi.name)
			slider.value=1.0
		if key in OrbitCamera.AXLE_DETAILS or key in ["ThrottlePlugs","CoolingModule","RadCore","RadFans","RadHoses","HeaterLoop","HeaterPack","FuelLine","FuelUnion","ACLoop","ACSystem","ACCompressor","T850","TSpeed","TForkPort","TForkOpen","TInside","TSelector","TClutch","Quaife","TSlave","BeltDrive","PistonSet","Shafts","WaterPump","OilPump","ThrottleBody","CrankSensor","CamSensor"]:
			_live_pose()
		if key=="T850":
			var ring := model.find_child("TSync12SnapRing",true,false) as MeshInstance3D
			var point := cam.unproject_position(ring.global_transform*ring.get_aabb().get_center())
			var overview := cam.global_transform
			var distance := cam.dist
			_tap(point)
			_check(cam._detail_zoom and cam.dist<distance*.25 and cam._target.distance_to(ring.global_transform*ring.get_aabb().get_center())<.02,"ring zoom")
			_tap(point)
			_check(cam.global_transform.is_equal_approx(overview),"zoom return")
		slider.value=0.0
		_check(cam.global_transform.is_equal_approx(fitted),"camera return")
		for mi in poses:
			_check(mi.global_transform.is_equal_approx(poses[mi]),"reseat",mi.name)
		slider.value=1.0
	cam._reset()
	_check(model.spread==null and is_equal_approx(model._exploded,1.0),"reset")
	slider.value=0.0
	for group in model.GROUPS: model.set_group_visible(group,true)
	cam.frame_assembly()
	var installed:=cam.global_transform
	for mi:MeshInstance3D in cam._full_meshes:
		if mi.is_visible_in_tree() and mi.mesh:
			_check(_free().encloses(_project(mi)),"installed HUD overlap",mi.name)
	slider.value=1.0
	for mi: MeshInstance3D in cam._full_meshes:
		if not mi.is_visible_in_tree() or not mi.mesh: continue
		var rect := _project(mi)
		_check(_free().encloses(rect),"assembly HUD overlap",mi.name)
	slider.value=0.0
	_check(cam.global_transform.is_equal_approx(installed),"return to installed A/C framing")
	model.set_group_visible(&"ac_lines",false)
	model.set_group_visible(&"ac_cores",false)
	model.set_group_visible(&"heater",false)
	model.set_group_visible(&"radiator",false)
	model.set_group_visible(&"recovery",false)
	model.set_group_visible(&"wiring",false)
	model.set_group_visible(&"axles",false)
	cam.frame_assembly()
	_check(is_equal_approx(cam.dist,OrbitCamera.DIST_START) and cam._target.is_equal_approx(OrbitCamera.TARGET),"whole assembly return")
	print("Exploded view audit ",keys.size()," inspections, ",meshes," mesh selections, ",cases," poses, ",faults.size()," failures")
	game.queue_free()
	await process_frame
	quit(0 if faults.is_empty() else 1)
