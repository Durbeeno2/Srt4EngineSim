## Phone and tablet layout: finger-sized targets, no overlaps on any screen
## shape, two feet on the pedals at once and the Android back button.
extends SceneTree

const SHAPES := [[Vector2i(1280,720),360.],[Vector2i(1920,1080),411.],[Vector2i(2400,1080),411.],
	[Vector2i(3120,1440),411.],[Vector2i(2208,1840),708.],[Vector2i(2560,1600),800.]]
var checks:=0
var failures:=0
var hud
var pad
var u:=1.


func _initialize() -> void:
	InputProfile._touch=1
	_run.call_deferred()


func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)


func settle(frames:=5) -> void:
	for i in frames: await process_frame


func finger(at:Vector2,down:bool,index:=0) -> void:
	var e:=InputEventScreenTouch.new()
	e.position=at
	e.pressed=down
	e.index=index
	root.push_input(e,true)


func slide(from:Vector2,to:Vector2,index:=0) -> void:
	var e:=InputEventScreenDrag.new()
	e.position=to
	e.relative=to-from
	e.index=index
	root.push_input(e,true)


func fits(b:Button) -> bool:
	var width:=b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
	return width<=b.size.x-4.*u


## Floating groups that must stay apart.
func groups() -> Dictionary:
	var out:={}
	for pair in [["eye",pad.eye],["specs button",hud._left_tab],["lab button",hud._lab_button],["pan",hud._pan_button],["reset",hud._reset_button],["start",hud._start_btn],["gate",pad.gate],
			["gas",pad.gas],["brake",pad.brake],["clutch",pad.clutch],["strip",pad.playback],["bench",pad.bench],
			["drawer",hud._right_panel],["specs",hud._left_panel],["dials",hud._cluster_back],["boost",hud.boost_gauge]]:
		if pair[1].is_visible_in_tree(): out[pair[0]]=pair[1].get_global_rect()
	for page in pad.rail:
		if pad.rail[page].visible: out["rail "+page]=pad.rail[page].get_global_rect()
	return out


func inspect_layout(label:String) -> void:
	var view:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
	var all:=groups()
	var names:=all.keys()
	for i in names.size():
		check(view.grow(.6).encloses(all[names[i]]),"%s: %s leaves the screen %s"%[label,names[i],all[names[i]]])
		for j in range(i+1,names.size()):
			var shared:Rect2=all[names[i]].intersection(all[names[j]])
			check(minf(shared.size.x,shared.size.y)<.6,"%s: %s covers %s"%[label,names[i],names[j]])
	for b:Button in hud._root.find_children("*","Button",true,false):
		if not b.is_visible_in_tree(): continue
		var least:=33. if b==hud._drive.gear_buttons[0] else 40.
		check(b.size.y>=least*u-.6 and b.size.x>=38.*u-.6,"%s: %s is %.0f x %.0f dp"%[label,b.name,b.size.x/u,b.size.y/u])
		check(fits(b),"%s: %s text %s is cut"%[label,b.name,b.text])
	for s:Slider in hud._root.find_children("*","Slider",true,false):
		if s.is_visible_in_tree(): check(s.size.y>=44.*u and s.size.x>=110.*u,"%s: %s is %.0f x %.0f dp"%[label,s.name,s.size.x/u,s.size.y/u])


## Everything the controls cover while driving, as a share of the screen.
func covered() -> float:
	var sum:=0.
	for r:Rect2 in groups().values(): sum+=r.get_area()
	return sum/root.get_visible_rect().get_area()


func _run() -> void:
	root.size=SHAPES[2][0]
	InputProfile._short=SHAPES[2][1]
	var game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await settle(8)
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	await settle(70)
	hud=game.hud
	pad=hud._layout
	var cam=game.get_node("Camera3D")
	var sim=game.sim
	check(pad.name=="TouchLayout" and hud._left_collapsed,"touch layout opens with the engine clear")

	for shape in SHAPES:
		root.size=shape[0]
		InputProfile._short=shape[1]
		hud._left_collapsed=true
		hud._right_collapsed=false
		hud._switch_page("Run")
		hud._update_layout()
		await settle(20)
		u=InputProfile.dp(root)
		var label:="%dx%d"%[shape[0].x,shape[0].y]
		inspect_layout(label+" run")
		if not pad._wide(): check(covered()<.34,"%s: driving controls cover %d%% of the screen"%[label,roundi(covered()*100)])
		var middle:Vector2=root.get_visible_rect().get_center()
		if shape[1]<560.: check(absf(cam.unproject_position(cam._target).x-middle.x)<8.,label+": the engine is in the middle of the screen")
		for group in groups(): check(not groups()[group].has_point(middle),label+": "+group+" lies over the engine")
		pad._rate()
		await settle(3)
		inspect_layout(label+" speeds")
		check(hud._slowmo_buttons.all(func(b): return b.visible),label+": all four speeds are offered")
		hud._slowmo_buttons[1].pressed.emit()
		await settle(3)
		check(is_equal_approx(sim.slowmo,.25) and hud._slowmo_buttons.filter(func(b): return b.visible).size()==1,label+": the strip closes on the chosen speed")
		hud._on_slowmo(1.)
		var before:float=cam.dist
		pad.clear()
		await settle(20)
		var left:Array=[]
		for c:Control in hud._root.find_children("*","Button",true,false):
			if c.is_visible_in_tree(): left.append(c.name)
		check(pad.bare and left==[&"HideControls"] and not pad.drive.visible,label+": only the eye stays "+str(left))
		check(cam.dist<before,label+": the engine grows when the controls are away")
		pad.clear()
		await settle(20)
		check(not pad.bare and pad.drive.visible,label+": the controls come back")
		pad.readout.set_pressed(not pad.dials)
		await settle(16)
		inspect_layout(label+" dials")
		pad.readout.set_pressed(not pad.dials)
		await settle(4)
		sim.paused=true
		await settle(16)
		inspect_layout(label+" paused")
		sim.paused=false
		pad.specs()
		await settle(16)
		inspect_layout(label+" specs")
		pad.specs()
		for page in ["Parts","Inspect","Tools"]:
			pad.open(page)
			await settle(16)
			check(hud._right_panel.visible and hud._active_page==page,label+" "+page+" opens")
			inspect_layout(label+" "+page)
			if page=="Inspect":
				for system in hud.INSPECTIONS:
					hud._choose_system(system)
					await settle(3)
					for b:Button in hud._right_panel.find_children("*","Button",true,false):
						if b.is_visible_in_tree(): check(fits(b),label+" "+system+" "+b.text+" is cut")
				hud._choose_system("")
			# The engine moves to the middle of what is left.
			await settle(20)
			var clear:Rect2=hud._guide.frame
			var shown:Vector2=cam.unproject_position(cam._target)
			check(absf(shown.x-clear.get_center().x)<8.,"%s %s engine at %.0f, open area centre %.0f"%[label,page,shown.x,clear.get_center().x])
			pad.open(page)
			await settle(4)
			check(not hud._right_panel.visible,label+" "+page+" closes")
			check(pad.bench.visible==(page!="Tools"),label+" exploded slider stays with "+page)

	# Both feet. The clutch and gas follow separate fingers.
	root.size=SHAPES[2][0]
	InputProfile._short=SHAPES[2][1]
	pad.open("Run")
	await settle(20)
	u=InputProfile.dp(root)
	var gas:Rect2=pad.gas.get_global_rect()
	var clutch:Rect2=pad.clutch.get_global_rect()
	var top:=Vector2(gas.get_center().x,gas.position.y+gas.size.y*.2)
	var mid:=Vector2(gas.get_center().x,gas.get_center().y)
	finger(clutch.get_center()-Vector2(0,clutch.size.y*.3),true,0)
	finger(top,true,1)
	await settle(1)
	check(sim.state.drive.pedal>.95,"clutch to the floor")
	check(sim.throttle>.95,"throttle open with the clutch in")
	slide(top,mid,1)
	await settle(1)
	check(sim.throttle>.3 and sim.throttle<.8,"part throttle follows the finger, %.2f"%sim.throttle)
	check(sim.state.drive.pedal>.95,"clutch stays down while the throttle moves")
	finger(mid,false,1)
	await settle(1)
	check(sim.throttle==0.,"throttle closes on release")
	OS.delay_msec(260) # longer than a tap
	finger(clutch.get_center(),false,0)
	await settle(1)
	check(sim.state.drive.pedal==0.,"held clutch comes up on release")
	finger(clutch.get_center(),true,0)
	finger(clutch.get_center(),false,0)
	await settle(2)
	check(sim.state.drive.pedal>.95 and pad.clutch.latched,"a tap holds the clutch in")
	hud._drive.gear_buttons[1].pressed.emit()
	await create_timer(.8).timeout
	check(sim.state.drive.gear==1,"first gear from the gate")
	finger(clutch.get_center(),true,0)
	finger(clutch.get_center(),false,0)
	await settle(2)
	check(sim.state.drive.pedal==0. and not pad.clutch.latched,"a second tap lets it up")
	var brake:Vector2=pad.brake.get_global_rect().get_center()
	finger(brake,true,3)
	await settle(1)
	check(sim.state.drive.brake,"brake on")
	finger(brake,false,3)
	await settle(1)
	check(not sim.state.drive.brake,"brake off")
	finger(top,true,1)
	await settle(1)
	pad.open("Tools")
	await settle(2)
	check(sim.throttle==0.,"leaving the page releases the throttle")
	pad.steady.value=.4
	await settle(1)
	check(is_equal_approx(sim.throttle,.4),"steady throttle holds")
	pad.steady.value=0.

	# A chosen part takes the screen. The list steps aside on a phone.
	pad.open("Inspect")
	hud._inspect("Turbo")
	await settle(10)
	check(not hud._right_panel.visible and pad.bench.visible and cam.inspection=="Turbo","the list closes and the slider stays")
	hud._reset_button.pressed.emit()
	await settle(3)
	check(cam.inspection=="","reset returns to the whole engine")
	# One finger pans when PAN is lit. Two fingers always do.
	hud._pan_button.button_pressed=true
	var aim:Vector3=cam._target
	var centre:Vector2=root.get_visible_rect().get_center()
	finger(centre,true,0)
	slide(centre,centre+Vector2(90,0),0)
	finger(centre+Vector2(90,0),false,0)
	await settle(2)
	check(cam._target.distance_to(aim)>.02,"one finger pans in pan mode")
	hud._pan_button.button_pressed=false
	aim=cam._target
	finger(centre-Vector2(100,0),true,0)
	finger(centre+Vector2(100,0),true,1)
	slide(centre-Vector2(100,0),centre-Vector2(100,80),0)
	slide(centre+Vector2(100,0),centre+Vector2(100,-80),1)
	finger(centre-Vector2(100,80),false,0)
	finger(centre+Vector2(100,-80),false,1)
	await settle(2)
	check(cam._target.distance_to(aim)>.02,"two fingers pan")
	hud._reset_button.pressed.emit()
	pad.open("Run")
	await settle(3)

	# Back closes one thing at a time and never quits on the first press.
	pad.clear(1)
	await settle(2)
	pad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not pad.bare,"back brings the controls up first")
	pad.specs()
	await settle(2)
	pad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hud._left_collapsed,"back closes the specs")
	pad.open("Inspect")
	hud._inspect("Turbo")
	await settle(3)
	pad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle(3)
	check(cam.inspection=="","back leaves the part")
	pad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hud._active_page=="Run","back returns to driving")
	pad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hud._parts_hint.text.begins_with("Press back"),"back asks before closing")

	# Engine Lab beside its tabs.
	hud._open_lab()
	var lab=hud._lab
	for shape in SHAPES:
		InputProfile._short=shape[1]
		root.size=shape[0]
		await settle(5)
		hud._fit_lab()
		var view:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
		var dp:float=lab.scale.x/InputProfile.dp(root)
		check(view.grow(1).encloses(Rect2(lab.position,lab.extent*lab.scale)),"lab fits %s"%shape[0])
		check(lab.beside==(shape[1]<560.),"lab arrangement on %s"%shape[0])
		for i in lab.pages.size():
			lab.select(i)
			await settle(2)
			for surface in [lab,lab.pages[i]]:
				for id in surface.controls:
					var c:Control=surface.controls[id]
					if not c.is_visible_in_tree(): continue
					var bounds:=Rect2(Vector2.ZERO,surface.size).grow(1)
					check(bounds.encloses(Rect2(c.position,c.size)),"lab %s %s bounds"%[shape[0],id])
					# Small old phones scale the rack down. Current ones reach a fingertip.
					if shape[0].x>=2400 and lab.beside: check((c.size.y+c.reach.x+c.reach.y)*dp>=33.,"lab %s target %.0f dp"%[id,(c.size.y+c.reach.x+c.reach.y)*dp])
					if c is Button:
						var width:float=c.get_theme_font("font").get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x
						check(width<c.size.x-2.,"lab %s text %s is cut"%[id,c.text])
	print("----\n",checks," touch checks, ",failures," failures")
	quit(1 if failures else 0)
