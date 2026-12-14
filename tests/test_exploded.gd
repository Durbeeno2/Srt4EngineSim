## Regression for real HUD isolation, projected clearance, moving poses and
## exact reseating. Pass -- --all-steps to exercise every slider detent.
extends SceneTree

var cam: OrbitCamera
var model: EngineModel
var faults := {}
var cases := 0
var meshes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, part: String = "") -> void:
	if ok: return
	var key := cam.inspection+" "+what
	if not faults.has(key):
		faults[key] = true
		print("FAIL ",key," at ",model._exploded," ",part)


func _project(mi: MeshInstance3D) -> Rect2:
	var box := mi.get_aabb()
	var rect := Rect2()
	var size := root.get_visible_rect().size
	for i in 8:
		var p := mi.global_transform*box.get_endpoint(i)
		var uv := cam.unproject_position(p)/size
		_check(p.is_finite() and uv.is_finite() and cam.is_position_in_frustum(p),"clipping",mi.name)
		if i==0: rect=Rect2(uv,Vector2.ZERO)
		else: rect=rect.expand(uv)
	return rect


func _inspect_pose() -> void:
	cases+=1
	var rectangles := {}
	for mi in cam._anchors:
		_check(mi.is_visible_in_tree() and bool(cam.cull_mask & mi.layers),"hidden",mi.name)
		var rect := _project(mi)
		_check(Rect2(.16,.045,.68,.75).encloses(rect),"HUD overlap",mi.name)
		rectangles[mi]=rect
	if not cam._has_parts() or model._exploded<1.0: return
	# A merged casting, its pockets and its labels are one component.
	# No separate unit's screen centre should be covered by another.
	var units := {}
	for part in model.spread.parts:
		var r: Rect2=rectangles[part.meshes[0]]
		for mi in part.meshes: r=r.merge(rectangles[mi])
		for key in units:
			var other: Rect2=units[key]
			_check(not (r.has_point(other.get_center()) or other.has_point(r.get_center())),
					"occluded",str(key.name)+" / "+str(part.meshes[0].name))
		units[part.meshes[0]]=r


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
	var game := preload("res://main.tscn").instantiate()
	root.add_child(game)
	game.sim.paused=true
	game.audio.set_process(false)
	await process_frame
	cam=game.get_node("Camera3D")
	model=game.model
	model.apply_state(EngineState.new())
	var keys := OrbitCamera.DETAILS+OrbitCamera.CONTEXT_VIEWS+["Shafts"]
	var samples := [1,10,25,50,75,90,100]
	if "--all-steps" in OS.get_cmdline_user_args(): samples=range(1,101)
	var slider: HSlider=game.hud.find_child("ExplodedSlider",true,false)
	for key in keys:
		# Switch directly from another fully separated inspection.
		game.hud._camera_buttons[key].pressed.emit()
		_check(cam.inspection==key and not cam._anchors.is_empty(),"selection",key)
		if slider.value==1.0: _inspect_pose()
		slider.value=0.0
		var poses := {}
		for mi in cam._anchors: poses[mi] = mi.global_transform
		meshes+=poses.size()
		var fitted := cam.global_transform
		for step in samples:
			slider.value = step*.01
			_inspect_pose()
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
			_check(Rect2(.16,.045,.68,.75).encloses(_project(mi)),"installed HUD overlap",mi.name)
	slider.value=1.0
	for mi: MeshInstance3D in cam._full_meshes:
		if not mi.is_visible_in_tree() or not mi.mesh: continue
		var rect := _project(mi)
		_check(Rect2(.16,.045,.68,.75).encloses(rect),"assembly HUD overlap",mi.name)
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
