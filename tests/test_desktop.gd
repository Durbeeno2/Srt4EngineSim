## Mouse and keyboard layout: panels fit common windows and every shortcut
## reaches the same control as its button.
extends SceneTree

const SIZES := [Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1080)]
var checks:=0
var failures:=0
var hud


func _initialize() -> void:
	InputProfile._touch=0
	_run.call_deferred()


func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)


func settle(frames:=5) -> void:
	for i in frames: await process_frame


func press(code:Key,down:=true,typed:=0) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.unicode=typed
	e.pressed=down
	root.push_input(e,true)


func tap(code:Key,typed:=0) -> void:
	press(code,true,typed)
	press(code,false,typed)


## Scenes only load the scripts they use. Compile all of them.
func compile(folder:String) -> int:
	var count:=0
	for file in DirAccess.get_files_at(folder):
		if file.get_extension()!="gd": continue
		var script:=load(folder+file) as GDScript
		check(script!=null and script.can_instantiate(),folder+file+" compiles")
		count+=1
	for child in DirAccess.get_directories_at(folder): count+=compile(folder+child+"/")
	return count


func _run() -> void:
	check(compile("res://scripts/")>60,"every script found")
	root.size=SIZES[3]
	var game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await settle(8)
	if game.has_node("Ignition"): game.get_node("Ignition")._ignite()
	await settle(70)
	hud=game.hud
	var desk=hud._layout
	var sim=game.sim
	var cam=game.get_node("Camera3D")
	check(desk.name=="DesktopLayout","desktop layout")

	for size:Vector2i in SIZES:
		root.size=size
		# Draw at the native pixel size, as the app window does.
		root.content_scale_factor=1./minf(size.x/1920.,size.y/1080.)
		await settle(8)
		var view:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
		check(absf(view.size.x-size.x)<2. or absf(view.size.y-size.y)<2.,"native size at %s, canvas %s"%[size,view.size])
		for page in ["Run","Parts","Inspect","Tools"]:
			hud._tabs[page].pressed.emit()
			await settle(6)
			var boxes:={"specs":hud._left_panel,"controls":hud._right_panel,"dials":hud._cluster_back,"boost":hud.boost_gauge,
				"specs button":hud._left_tab,"lab":hud._lab_button,"controls button":hud._right_tab,"help":desk.help}
			var names:=boxes.keys()
			for i in names.size():
				var a:Rect2=boxes[names[i]].get_global_rect()
				check(view.grow(1).encloses(a),"%s %s: %s leaves the window %s"%[size,page,names[i],a])
				for j in range(i+1,names.size()):
					var over:=a.intersection(boxes[names[j]].get_global_rect())
					check(minf(over.size.x,over.size.y)<1.,"%s %s: %s covers %s"%[size,page,names[i],names[j]])
			for b:Button in hud._right_panel.find_children("*","Button",true,false):
				if not b.is_visible_in_tree(): continue
				var width:=b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
				check(width<=b.size.x-4.,"%s %s: %s text is cut"%[size,page,b.text])
				check("Tap" not in b.text and "tap " not in b.text,"mouse wording: "+b.text)
	root.content_scale_factor=1.
	root.size=SIZES[3]
	hud._tabs["Run"].pressed.emit()
	await settle(6)

	press(KEY_SPACE)
	check(sim.throttle==1.,"Space opens the throttle")
	press(KEY_SPACE,false)
	check(sim.throttle==0.,"letting go closes it")
	for i in 4: tap(KEY_UP)
	check(is_equal_approx(sim.throttle,.2),"Up steps the throttle")
	for i in 4: tap(KEY_DOWN)
	check(is_zero_approx(sim.throttle),"Down closes the throttle")
	tap(KEY_C)
	await settle(30)
	check(sim.state.drive.pedal==1.,"C holds the clutch")
	tap(KEY_2)
	await settle(60)
	check(sim.state.drive.gear==2,"2 selects second")
	tap(KEY_N)
	await settle(40)
	check(sim.state.drive.gear==0,"N selects neutral")
	tap(KEY_C)
	check(sim.state.drive.pedal==0.,"C lets the clutch up")
	tap(KEY_B)
	check(sim.state.drive.brake,"B brakes")
	tap(KEY_B)
	tap(KEY_P)
	check(sim.paused,"P pauses")
	var crank:float=sim.state.crank_deg
	tap(KEY_PERIOD)
	check(absf(fposmod(sim.state.crank_deg-crank,720.)-1.)<.01,". turns the crank one degree")
	tap(KEY_COMMA)
	check(absf(fposmod(sim.state.crank_deg-crank+360.,720.)-360.)<.01,", turns it back")
	tap(KEY_P)
	check(not sim.paused,"P resumes")
	tap(KEY_MINUS)
	check(is_equal_approx(sim.slowmo,.25),"minus slows playback")
	tap(KEY_EQUAL)
	check(is_equal_approx(sim.slowmo,1.),"equals restores playback")
	for row in [[KEY_X,hud._xray_btn],[KEY_V,hud._cut_btn],[KEY_K,hud._stroke_btn],[KEY_T,hud._labels_btn]]:
		tap(row[0])
		check(row[1].button_pressed,"%s turns %s on"%[OS.get_keycode_string(row[0]),row[1].text])
		tap(row[0])
		check(not row[1].button_pressed,"%s turns it off"%OS.get_keycode_string(row[0]))
	press(KEY_BRACKETRIGHT)
	check(hud._explode_slider.value>0.,"] opens the engine")
	hud._explode_slider.value=0.
	hud._inspect("Turbo")
	await settle(3)
	tap(KEY_ESCAPE)
	check(cam.inspection=="","Esc leaves the part")
	tap(KEY_H)
	await settle(3)
	check(not hud._left_panel.visible and not hud._right_panel.visible and not hud._gauge_row.visible,"H clears the screen")
	tap(KEY_H)
	await settle(3)
	check(hud._right_panel.visible and hud._gauge_row.visible,"H brings it back")
	tap(KEY_F1)
	check(desk.sheet.visible,"F1 lists the shortcuts")
	tap(KEY_ESCAPE)
	check(not desk.sheet.visible,"Esc closes the list")
	tap(KEY_L)
	await settle(3)
	check(hud._lab!=null and hud._lab.is_visible_in_tree(),"L opens the Engine Lab")
	check(not hud._lab.beside,"full rack on a computer")
	print("----\n",checks," desktop checks, ",failures," failures")
	quit(1 if failures else 0)
