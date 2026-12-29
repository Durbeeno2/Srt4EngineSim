## Mouse and keyboard arrangement. Panels fit their contents, every common
## action has a key, and the interface keeps its native size in any window.
extends Node

const Dress = preload("res://scripts/ui/dress.gd")
const LEFT_W := 322.0
const RIGHT_W := 322.0
const BAR := 36.0
const EDGE := 10.0
const TOP := EDGE+BAR+8.0
const KEYS := {
	"DRIVE":[["Space","Hold to rev"],["↑   ↓","Throttle"],["C","Clutch"],["B","Brake"],["1 – 5   N   R","Gears"],["I","Start or stop"]],
	"TIME":[["P","Pause"],[",   .","Turn the crank 1° while paused"],["−   =","Slower or faster playback"]],
	"VIEW":[["Drag","Orbit"],["Right drag","Pan"],["Wheel","Zoom"],["Double-click","Whole engine"],["0","Reset the view"],["[   ]","Exploded view"],["X","X-ray"],["V","Cutaway"],["K","Strokes"],["T","Part names"],["M","Meter and faults"]],
	"WINDOW":[["L","Engine Lab"],["H","Hide or show the controls"],["F   F11","Full screen"],["F1   ?","This list"],["Esc","Back"]]}

var hud
var help := Button.new()
var sheet: Control
var size_label: Button
var full: Button
var _clean := false
var _revving := false


func build(parent) -> void:
	hud=parent
	name="DesktopLayout"
	hud.add_child(self)
	var root:Control=hud._root
	help.name="Shortcuts"
	help.text="?"
	hud._style_button(help,true)
	help.add_theme_stylebox_override("normal",hud._right_tab.get_theme_stylebox("normal").duplicate())
	help.pressed.connect(toggle_sheet)
	root.add_child(help)

	var tools:VBoxContainer=hud._pages["Tools"]
	tools.add_child(hud._h_sect("WINDOW"))
	var row:=HBoxContainer.new()
	tools.add_child(row)
	full=hud._compact_button("FullScreen","Full screen")
	full.pressed.connect(func(): InputProfile.toggle_fullscreen(hud.get_window()))
	row.add_child(full)
	var keys:Button=hud._compact_button("ShortcutList","Shortcuts")
	keys.pressed.connect(toggle_sheet)
	row.add_child(keys)
	var sizes:=HBoxContainer.new()
	tools.add_child(sizes)
	var less:Button=hud._compact_button("SmallerText","A−")
	size_label=hud._compact_button("TextSize","")
	var more:Button=hud._compact_button("LargerText","A+")
	less.pressed.connect(_resize.bind(-1))
	more.pressed.connect(_resize.bind(1))
	size_label.pressed.connect(func():
		InputProfile._size=1.
		_resize(0))
	for b in [less,size_label,more]: sizes.add_child(b)

	for part in [hud._left_panel,hud._right_panel]: Dress.computer(part)
	for b:Button in [hud._left_tab,hud._right_tab,hud._lab_button,hud._release_rig,help]:
		b.custom_minimum_size=Vector2.ZERO
		b.focus_mode=Control.FOCUS_NONE
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size",18 if b in [hud._lab_button,hud._release_rig] else 15)
		var rest:=b.get_theme_stylebox("normal") as StyleBoxFlat
		rest.set_corner_radius_all(8)
		var over:=rest.duplicate() as StyleBoxFlat
		over.bg_color=rest.bg_color.lerp(Color.WHITE,.12)
		over.bg_color.a=.95
		b.add_theme_stylebox_override("hover",over)
		b.add_theme_stylebox_override("pressed",over)
	hud._start_btn.custom_minimum_size.y=40
	hud._start_btn.add_theme_font_size_override("font_size",17)
	for g in hud._drive.gear_buttons: hud._drive.gear_buttons[g].add_theme_font_size_override("font_size",15 if g==0 else 18)
	for b:Button in hud._right_panel.find_children("*","Button",true,false): b.text=InputProfile.say(b.text)
	for l:Label in hud._right_panel.find_children("*","Label",true,false): l.text=InputProfile.say(l.text)
	_hints()
	_label_size()


func lab_text(warning:String) -> String:
	return "ENGINE LAB" if warning.is_empty() else "LAB  ·  "+warning


func _hints() -> void:
	var notes:={
		hud._left_tab:"Show or hide engine specs and live readings",hud._right_tab:"Show or hide the controls",
		hud._lab_button:"Instruments, faults, codes and power sweeps  (L)",hud._release_rig:"Release the brake stand",
		help:"Keyboard and mouse shortcuts  (F1)",hud._start_btn:"Start or stop the engine with the clutch in  (I)",
		hud._rev_btn:"Full throttle while held  (Space)",hud._throttle_slider:"Throttle  (Up and Down)",
		hud._drive.clutch:"Clutch in or out  (C)",hud._drive.brake:"Brake  (B)",hud._drive.pedal:"Clutch pedal travel",
		hud._drive.road:"Change the grip on each drive wheel",hud._pause_btn:"Freeze the engine  (P)",
		hud._step_minus:"Turn the crank back 1°  (,)",hud._step_plus:"Turn the crank forward 1°  (.)",
		hud._xray_btn:"See through the castings  (X)",hud._cut_btn:"Remove the rear half  (V)",
		hud._stroke_btn:"Color the gas in each cylinder  (K)",hud._labels_btn:"Click any part for its name  (T)",
		hud._explode_slider:"Pull the engine apart  ([ and ])",hud._pan_button:"Left drag moves the view instead of turning it",
		hud._reset_button:"Return to the whole engine  (0)",size_label:"Reset the interface size",full:"Fill the screen  (F11)"}
	for control in notes: control.tooltip_text=notes[control]
	for g in hud._drive.gear_buttons:
		hud._drive.gear_buttons[g].tooltip_text="Neutral  (N)" if g==0 else ("Reverse  (R)" if g<0 else "Gear %d  (%d)"%[g,g])


func _resize(direction:int) -> void:
	InputProfile.step_ui_size(hud.get_window(),direction)
	_label_size()
	hud._update_layout()


func _label_size() -> void:
	size_label.text="%d%%"%roundi(InputProfile.ui_size()*100.)


func specs() -> void:
	if hud.meter_open():
		hud._left_collapsed=true
		hud.show_meter(false)
	hud._left_collapsed=not hud._left_collapsed
	hud._update_layout()


func arrange() -> void:
	var vp:Vector2=hud._root.get_viewport_rect().size
	var shown:=not _clean
	hud._left_tab.position=Vector2(EDGE,EDGE)
	hud._left_tab.size=Vector2(86,BAR)
	hud._lab_button.position=Vector2(EDGE+94,EDGE)
	hud._lab_button.size=Vector2(146,BAR)
	hud._release_rig.position=Vector2(EDGE+248,EDGE)
	hud._release_rig.size=Vector2(98,BAR)
	hud._right_tab.position=Vector2(vp.x-EDGE-112,EDGE)
	hud._right_tab.size=Vector2(112,BAR)
	help.size=Vector2(BAR,BAR)
	help.position=Vector2(hud._right_tab.position.x-8-BAR,EDGE)
	for b in [hud._left_tab,hud._right_tab,hud._lab_button,help]: b.visible=shown
	var metering:bool=hud.meter_open()
	hud._left_panel.visible=shown and not hud._left_collapsed and not metering
	hud._right_panel.visible=shown and not hud._right_collapsed

	# The dials keep to the middle. Side panels may run beside them.
	var dial_h:=clampf(vp.y*.185,126.,198.)
	var dial_w:=948.*dial_h/206.
	var beside:=vp.x-dial_w>=(RIGHT_W+EDGE*2.)*2.
	var floor_y:=vp.y-EDGE-(0. if beside else dial_h+EDGE)
	var room:=maxf(120.,floor_y-TOP)
	hud._left_panel.position=Vector2(EDGE,TOP)
	hud._left_panel.size=Vector2(LEFT_W,minf(room,hud._left_list.get_combined_minimum_size().y+22.))
	hud._right_panel.position=Vector2(vp.x-RIGHT_W-EDGE,TOP)
	var stack:Control=hud._nav.get_parent()
	var need:float=22.+hud._nav.get_combined_minimum_size().y+stack.get_theme_constant("separation")*2.
	need+=hud._pages[hud._active_page].get_combined_minimum_size().y
	if hud._view_controls.visible: need+=hud._view_controls.get_combined_minimum_size().y
	hud._right_panel.size=Vector2(RIGHT_W,minf(room,need))
	hud._place_gauges(Rect2(0,vp.y-dial_h-6.,vp.x,dial_h))
	hud._gauge_row.visible=shown
	hud._cluster_back.visible=shown

	if hud._meter: hud._meter.visible=metering and shown
	var card_w:=0.
	if metering:
		var fit:=minf(room/(hud._meter.EXTENT.y+26.),.72)
		hud._meter.scale=Vector2.ONE*fit
		hud._meter.position=Vector2(EDGE+16.*fit,TOP+12.*fit)
		card_w=(hud._meter.EXTENT.x+32.)*fit+EDGE if shown else 0.
	var left:=EDGE+(LEFT_W+EDGE if hud._left_panel.visible else card_w)
	var right:=vp.x-EDGE-(RIGHT_W+EDGE if hud._right_panel.visible else 0.)
	hud._guide.frame=Rect2(left,TOP,right-left,vp.y-dial_h-TOP-20.)
	hud._guide.unit=.84
	var cam=hud.get_node_or_null("../Camera3D")
	if cam: cam.make_room(hud._guide.frame)
	hud._parts_hint.position=Vector2(0,14)
	hud._parts_hint.size=Vector2(vp.x,26)
	hud._legend.reset_size()
	hud._legend.position=Vector2((vp.x-hud._legend.size.x)*.5,EDGE)
	if sheet: sheet.size=vp


func refresh(_d) -> void:
	pass


# ------------------------------------------------------------------ keyboard
func key(event:InputEventKey) -> bool:
	if event.pressed and event.alt_pressed and event.keycode==KEY_ENTER:
		InputProfile.toggle_fullscreen(hud.get_window())
		return true
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return false
	if event.keycode==KEY_SPACE:
		if event.pressed and not event.echo and not _revving:
			_revving=true
			hud._on_rev_down()
		elif not event.pressed: _release()
		return true
	if not event.pressed: return false
	# Repeat only where holding the key makes sense.
	match event.keycode:
		KEY_UP: _nudge(.05)
		KEY_DOWN: _nudge(-.05)
		KEY_BRACKETLEFT: hud._explode_slider.value-=.012
		KEY_BRACKETRIGHT: hud._explode_slider.value+=.012
		KEY_COMMA: _crank(-1.)
		KEY_PERIOD: _crank(1.)
		_:
			if event.echo: return false
			return _press(event)
	return true


func _press(event:InputEventKey) -> bool:
	if event.unicode==63:
		toggle_sheet()
		return true
	match event.keycode:
		KEY_I: hud._start_btn.button_pressed=not hud._start_btn.button_pressed
		KEY_P: hud._pause_btn.button_pressed=not hud._pause_btn.button_pressed
		KEY_MINUS: _pace(1)
		KEY_EQUAL: _pace(-1)
		KEY_X: hud._xray_btn.button_pressed=not hud._xray_btn.button_pressed
		KEY_V: hud._cut_btn.button_pressed=not hud._cut_btn.button_pressed
		KEY_K: hud._stroke_btn.button_pressed=not hud._stroke_btn.button_pressed
		KEY_T: hud._labels_btn.button_pressed=not hud._labels_btn.button_pressed
		KEY_M: hud.show_meter(not hud.meter_open())
		KEY_0,KEY_HOME: _overview()
		KEY_L: hud._open_lab()
		KEY_H: hide_controls(not _clean)
		KEY_F,KEY_F11: InputProfile.toggle_fullscreen(hud.get_window())
		KEY_F1: toggle_sheet()
		KEY_ESCAPE: return _back()
		_: return false
	return true


func _release() -> void:
	if not _revving: return
	_revving=false
	hud._on_rev_up()


func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT: _release()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST and hud: InputProfile.remember(hud.get_window())


func _nudge(step:float) -> void:
	hud._throttle_slider.value=clampf(hud._throttle_slider.value+step,0.,1.)


func _crank(degrees:float) -> void:
	if hud.sim and hud.sim.paused: hud.sim.step_crank(degrees)


func _pace(direction:int) -> void:
	var rates:=[1.,.25,.1,.02]
	var now:=0
	for i in rates.size():
		if hud.sim and is_equal_approx(hud.sim.slowmo,rates[i]): now=i
	hud._on_slowmo(rates[clampi(now+direction,0,rates.size()-1)])


func _overview() -> void:
	hud._inspect("")
	var cam=hud.get_node_or_null("../Camera3D")
	if cam: cam._reset()


func _back() -> bool:
	var cam=hud.get_node_or_null("../Camera3D")
	if sheet and sheet.visible: toggle_sheet()
	elif _clean: hide_controls(false)
	elif hud.meter_open(): hud.show_meter(false)
	elif cam and not cam.inspection.is_empty(): hud._inspect("")
	elif hud.get_window().mode==Window.MODE_FULLSCREEN: InputProfile.toggle_fullscreen(hud.get_window())
	else: return false
	return true


func hide_controls(on:bool) -> void:
	_clean=on
	hud._parts_hint.text="Press H to show the controls" if on else ""
	hud._update_layout()
	if on:
		get_tree().create_timer(2.2).timeout.connect(func():
			if is_instance_valid(hud) and hud._parts_hint.text.begins_with("Press H"): hud._parts_hint.text="")


# ------------------------------------------------------------------ help
func toggle_sheet() -> void:
	if not sheet: _build_sheet()
	sheet.visible=not sheet.visible
	sheet.size=hud._root.get_viewport_rect().size
	sheet.move_to_front()


func _build_sheet() -> void:
	sheet=ColorRect.new()
	sheet.name="ShortcutSheet"
	sheet.color=Color(.01,.02,.035,.66)
	sheet.visible=false
	sheet.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.pressed: toggle_sheet())
	hud._root.add_child(sheet)
	var middle:=CenterContainer.new()
	middle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card:=PanelContainer.new()
	var skin:StyleBoxFlat=hud._panel_style()
	skin.bg_color=Color("#111a24")
	skin.border_color=Color("#2a3e50")
	skin.set_border_width_all(1)
	skin.set_content_margin_all(26)
	card.add_theme_stylebox_override("panel",skin)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	middle.add_child(card)
	var columns:=HBoxContainer.new()
	columns.add_theme_constant_override("separation",46)
	card.add_child(columns)
	for pair in [["DRIVE","TIME"],["VIEW"],["WINDOW"]]:
		var column:=VBoxContainer.new()
		column.add_theme_constant_override("separation",9)
		columns.add_child(column)
		for title:String in pair:
			if title!=pair[0]:
				var space:=Control.new()
				space.custom_minimum_size.y=12
				column.add_child(space)
			column.add_child(hud._label(title,hud.ACCENT,14))
			for row in KEYS[title]:
				var line:=HBoxContainer.new()
				line.add_theme_constant_override("separation",14)
				var cap:Label=hud._label(row[0],Color("#eaf2f8"),15)
				var face:=StyleBoxFlat.new()
				face.bg_color=Color("#1d2a38")
				face.border_color=Color("#3b5064")
				face.set_border_width_all(1)
				face.border_width_bottom=2
				face.set_corner_radius_all(5)
				face.content_margin_left=9
				face.content_margin_right=9
				face.content_margin_top=3
				face.content_margin_bottom=3
				cap.add_theme_stylebox_override("normal",face)
				cap.custom_minimum_size.x=118
				cap.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				line.add_child(cap)
				line.add_child(hud._label(row[1],Color("#b9c8d4"),16))
				column.add_child(line)
