## Check the same touch path used by the oil-pan inspection on the phone.
extends SceneTree

const Hardware = preload("res://scripts/parts/pan_fasteners.gd")
var faults := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		faults += 1
		print("FAIL ", message)

func _run() -> void:
	if "--desktop" not in OS.get_cmdline_user_args():
		root.size = Vector2i(2400,1080)
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	for i in 64: await process_frame
	var hud = game.hud
	var cam = game.get_node("Camera3D")
	var guide = hud._guide
	hud._switch_page("Inspect")
	hud._choose_system("Lubrication")
	hud._camera_buttons["PanBolts"].pressed.emit()
	for i in 4: await process_frame
	_check(cam.inspection=="PanBolts" and guide._fasteners.size()==16, "14 screws plus drain plug and seal")
	print("Picking at ", root.get_visible_rect().size)
	var points := Hardware.centers()
	_check(points.size()==14, "EDV screw count")
	var pan = game.model.get_node("Factory/block/OilPan")
	var original := {}
	for mi in guide._fasteners:
		original[mi] = mi.global_transform
		if mi.name.begins_with("OilPanBolt"):
			var i := String(mi.name).right(2).to_int()-1
			var box: AABB = mi.get_aabb()
			var tip: Vector3 = mi.get_meta("pan_bolt_tip")
			_check(tip.is_equal_approx((points[i]+Vector3.DOWN*Hardware.HEX_FACE)*.001), mi.name+" head datum")
			_check(absf(box.end.y*1000-points[i].y+1.3-25)<.01, mi.name+" under-head length")
			_check(box.position.y < pan.get_aabb().end.y and box.end.y > pan.get_aabb().end.y, mi.name+" spans rim")
	var hidden := 0
	for amount in [0.0,1.0,0.0]:
		hud._explode_slider.value = amount
		await process_frame
		for mi in guide._fasteners:
			if amount==0.0:
				_check(original[mi].is_equal_approx(mi.global_transform), mi.name+" reseats")
				if mi.name=="OilDrainSeal": continue # behind the installed plug
			var pt = cam.unproject_position(mi.global_transform*mi.get_meta("pan_bolt_tip"))
			cam._pick_part(pt)
			if amount>0:
				_check(cam._detail_zoom, mi.name+" zoom")
				cam._overview()
			# From straight below the sump hides the heads close to its wall.
			if amount==0.0 and guide.chosen==pan: hidden += 1
			else: _check(guide.chosen==mi, "%s picked at %s"%[mi.name,amount])
			if guide.chosen!=mi: continue
			if mi.name.begins_with("OilPanBolt"):
				_check("M6 × 1 × 25" in guide.caption[1], mi.name+" dimensions")
			elif mi.name=="OilDrainPlug":
				_check("M14 × 1.50" in guide.caption[1], "drain pitch")
	_check(hidden<=4, "%d heads behind the sump"%hidden)
	var target = guide._fasteners[0]
	cam._pick_part(cam.unproject_position(target.global_transform*target.get_meta("pan_bolt_tip")))
	_check(guide.chosen == target, "camera routes bolt tap")
	cam._reset()
	_check(guide.chosen==null and is_equal_approx(cam.fov,38.0),"reset focus")
	var audio = game.get_node("EngineAudio")
	audio.set_process(false)
	audio.stop()
	await process_frame
	OS.delay_msec(250)
	await process_frame
	game.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if not faults else "%d failures"%faults)
	quit(1 if faults else 0)
