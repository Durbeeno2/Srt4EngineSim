## Exercise the actual tap picker at several gear phases and teardown positions.
extends SceneTree

const Surface=preload("res://scripts/ui/guide_surface.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",message)


func _tap_visible(guide, cam, mesh: MeshInstance3D) -> bool:
	var faces := Surface.faces(mesh) if mesh.get_blend_shape_count()>0 else mesh.mesh.get_faces()
	for i in range(0,faces.size(),3*maxi(1,faces.size()/450)):
		var world := mesh.to_global((faces[i]+faces[i+1]+faces[i+2])/3)
		var pixel: Vector2 = cam.unproject_position(world)
		if not guide.get_rect().has_point(pixel): continue
		cam._pick_part(pixel)
		if guide.chosen==mesh: return true
	return false


func _hose_tap(hud,guide,cam,model:EngineModel,view:String,key:String,t:float) -> void:
	hud._inspect(view)
	model.set_exploded(t)
	for i in 2: await process_frame
	var part:=model.find_child(key,true,false) as MeshInstance3D
	var rest:=part.mesh.get_faces()
	var posed:=Surface.faces(part)
	var hit:=false
	for i in range(0,posed.size(),3*maxi(1,posed.size()/90)):
		if posed[i].distance_squared_to(rest[i])<.000009: continue
		var center:Vector3=(posed[i]+posed[i+1]+posed[i+2])/3
		if not guide.get_rect().has_point(cam.unproject_position(part.to_global(center))): continue
		guide.pick(cam.unproject_position(part.to_global(center)))
		if guide.chosen!=part or guide._flex_pin.is_empty(): continue
		if guide._flex_pin[0].distance_to(guide.local_point)<.002: continue
		hit=true
		break
	check(hit,key+" identify deformed surface without enabling all labels")
	if hit:
		var point:Vector3=guide.local_point
		check(guide._pin_world().distance_to(part.to_global(point))<.00002,key+" accurate contact")
		var j:int=guide._face*3
		var weights:=Geometry3D.get_triangle_barycentric_coords(point*1000.,posed[j]*1000.,posed[j+1]*1000.,posed[j+2]*1000.)
		check(weights[weights.min_axis_index()]>-.001,key+" inside selected triangle")
		for step in [.075,.31,1.,0.,t]:
			model.set_exploded(step)
			await process_frame
			var pin:Vector3=part.to_local(guide._pin_world())
			var f:=Surface.faces(part)
			var mm:=pin*1000.
			var near:=(f[j]*weights.x+f[j+1]*weights.y+f[j+2]*weights.z)*1000.
			check(mm.distance_to(near)<.025,"%s station at %.3f, error %.6f mm"%[key,step,mm.distance_to(near)])
		check(guide._pin_world().distance_to(part.to_global(point))<.00002,key+" no cumulative error")
	model.set_exploded(0.)
	cam._reset()


func _run() -> void:
	root.size = Vector2i(2400,1080)
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	for i in 64: await process_frame
	game.sim.paused = true
	game.set_process(false)
	var hud = game.hud
	var guide = hud._guide
	var cam = game.get_node("Camera3D")
	var model: EngineModel = game.model
	var state := EngineState.new()
	var render := "--render" in OS.get_cmdline_user_args()
	hud._switch_page("Inspect")
	guide.enable_labels(true)
	for row in [["BeltDrive","intake_cam"],["WaterSpindle","WaterPumpImpeller"],["OilRotors","OilPumpInner"],
			["GearTrain","TIntermediateGear1"],["TInputView","TInputGear3"],["Quaife","RingBolts"],
			["TurboRotor","CompressorWheel"],["TurboRotor","TurbineWheel"],
			["TurboRotor","TurboShaftNut"],["RadFans","RadiatorFanRight"],["RadFans","RadiatorFanLeft"]]:
		hud._inspect(row[0])
		state.crank_deg = 43.
		state.drive.input_angle = .51
		state.drive.carrier_angle = .28
		state.fan_angle=.13
		state.turbo_rpm=5458.
		model.apply_state(state)
		for i in 3: await process_frame
		var target := model.find_child(row[1],true,false)
		var mesh := (target if target is MeshInstance3D else target.get_child(0)) as MeshInstance3D
		var picked := _tap_visible(guide,cam,mesh)
		check(picked,"pick "+row[1])
		if picked:
			print(row[1]," ",guide.caption," ",cam.unproject_position(guide._pin_world()))
			if row[1]=="TurboShaftNut":
				check(guide.caption[0]=="Compressor wheel nut","nut label distinct from shaft")
			var original: Vector3 = mesh.to_global(guide.local_point)
			check(original.distance_to(guide._pin_world())<.000001,"tap alignment "+row[1])
			var old_angle: Basis = mesh.global_basis
			for t in [0.,.55,1.,0.]:
				hud._explode_slider.value = t
				for i in 3: await process_frame
				var start: Vector3 = guide._pin_world()
				var pixel: Vector2 = cam.unproject_position(start)
				if t==0.: check(start.distance_to(original)<.000001,"reseat "+row[1])
				if t==1.: check(start.distance_to(original)>.001,"travel "+row[1])
				for j in 13:
					state.crank_deg = fmod(state.crank_deg+67.,720.)
					state.drive.input_angle += .61
					state.drive.carrier_angle += .33
					state.fan_angle+=.41
					# Fix only the visual integration step. Headless runs may
					# render consecutive poses in a single millisecond.
					model._last_us=Time.get_ticks_usec()-15800
					model.apply_state(state)
					check(cam.unproject_position(guide._pin_world()).distance_to(pixel)<.01,"stationary "+row[1])
					if render and t==0. and j in [0,5]:
						await process_frame
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png("res://export/scanqa/pin_%s_%d.png"%[row[1],j])
				check(not old_angle.is_equal_approx(mesh.global_basis),"rotation "+row[1])
			cam.yaw_deg += 12
			cam._apply()
			check(cam.unproject_position(guide._pin_world()).distance_to(cam.unproject_position(original))<.01,"orbit "+row[1])
		cam._reset()
		await process_frame
		check(guide.chosen==null,"clear "+row[1])
	guide.enable_labels(false)
	await _hose_tap(hud,guide,cam,model,"TurboOil","TurboDrainHose",.057)
	await _hose_tap(hud,guide,cam,model,"TurboWater","TurboReturnHose",.091)
	for row in [["TurboJournals","TurboHotBearing"],["TurboThrust","TurboThrustCollar"],["TurboThrust","TurboThrustSpacer"],["Crankshaft","CrankKey"]]:
		# Switch on names for the crank. The turbo views self-label.
		guide.enable_labels(row[0]=="Crankshaft")
		hud._inspect(row[0])
		hud._explode_slider.value=1.
		for i in 3: await process_frame
		var piece:=model.find_child(row[1],true,false) as MeshInstance3D
		var picked:=_tap_visible(guide,cam,piece)
		check(picked and guide.caption==guide.LABELS[row[1]],"close view tap on "+row[1])
		if picked:
			var pin:Vector3=guide._pin_world()
			model._last_us=Time.get_ticks_usec()-15800
			model.apply_state(state)
			check(pin.distance_to(guide._pin_world())<.00001,"stable close-up pin "+row[1])
		hud._explode_slider.value=0.
		cam._reset()
	game.audio.set_process(false)
	game.audio.stop()
	await process_frame
	OS.delay_msec(200)
	game.queue_free()
	await process_frame
	print("Rotating label checks ",checks," failures ",failures)
	quit(1 if failures else 0)
