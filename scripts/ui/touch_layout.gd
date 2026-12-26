## Phone and tablet arrangement. Pages open from a rail beside the right
## thumb. Driving uses pedals at the bottom corners and an H gate, with the
## engine clear in the middle. The controls themselves belong to the HUD.
extends Node

const Pedal = preload("res://scripts/ui/touch_pedal.gd")
const Rail = preload("res://scripts/ui/rail_button.gd")
const Dress = preload("res://scripts/ui/dress.gd")
const PAGES := ["Run","Parts","Inspect","Tools"]
const RAIL_W := 66.0
const DRAWER_W := 304.0
const SPECS_W := 292.0
const WIDE_DP := 1000.0 # tablets keep the specs and a drawer open together
const SHORT_BENCH := 420.0 # below this the exploded slider takes its own row
const SMALL_DIALS := 250.0 # narrower than this the dials cannot be read

var hud
var u := 0.0
var rail := {}
var gas := Pedal.new()
var brake := Pedal.new()
var clutch := Pedal.new()
var gate := VBoxContainer.new()
var status := VBoxContainer.new()
var playback := PanelContainer.new()
var bench := PanelContainer.new()
var steady := HSlider.new()
var drive := Control.new()
var _exit_armed := 0
var _steady_title: Label
var _bar := HBoxContainer.new()


func build(parent) -> void:
	hud=parent
	name="TouchLayout"
	hud.add_child(self)
	var root:Control=hud._root
	hud._left_collapsed=true
	hud._nav.hide()
	hud._right_tab.hide()

	drive.name="DrivePad"
	drive.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(drive)
	drive.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row in [[clutch,"CLUTCH","ClutchPedal"],[brake,"BRAKE","BrakePedal"],[gas,"GAS","GasPedal"]]:
		row[0].title=row[1]
		row[0].name=row[2]
		drive.add_child(row[0])
	clutch.latches=true
	brake.analog=false
	clutch.moved.connect(hud._drive.set_pedal)
	brake.moved.connect(func(v:float): hud._drive.brake.button_pressed=v>0.)
	gas.moved.connect(_throttle)

	# The factory pattern, 1-3-5 over 2-4-R with neutral between.
	gate.name="ShiftGate"
	gate.alignment=BoxContainer.ALIGNMENT_END
	drive.add_child(gate)
	for line in [[1,3,5],[0],[2,4,-1]]:
		var row:=HBoxContainer.new()
		gate.add_child(row)
		for g in line: hud._drive.gear_buttons[g].reparent(row,false)
	status.name="DriveStatus"
	status.mouse_filter=Control.MOUSE_FILTER_IGNORE
	drive.add_child(status)
	for label:Label in [hud._drive.header,hud._drive.message]:
		label.reparent(status,false)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text=true
		label.add_theme_color_override("font_outline_color",Color(.02,.04,.07,.92))
	hud._start_btn.reparent(drive,false)

	playback.name="PlaybackStrip"
	playback.add_theme_stylebox_override("panel",hud._panel_style())
	var time:=HBoxContainer.new()
	playback.add_child(time)
	for b:Button in hud._slowmo_buttons+[hud._pause_btn,hud._step_minus,hud._step_plus]: b.reparent(time,false)
	drive.add_child(playback)

	# Parts and Inspect share one long slider under the engine.
	bench.name="ViewBench"
	bench.add_theme_stylebox_override("panel",hud._panel_style())
	root.add_child(bench)
	hud._view_controls.reparent(bench,false)
	var old:Control=hud._pan_button.get_parent()
	for c:Control in [hud._explode_title,hud._explode_slider,hud._pan_button,hud._reset_button]: c.reparent(_bar,false)
	old.queue_free()
	hud._view_controls.add_child(_bar)
	hud._explode_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hud._explode_title.size_flags_horizontal=Control.SIZE_FILL
	hud._explode_title.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	hud._pan_button.text="Pan"
	hud._reset_button.text="Reset"
	hud._step_minus.text="−1°"
	hud._step_plus.text="+1°"

	# Settings that are not needed under a thumb while driving.
	var tools:VBoxContainer=hud._pages["Tools"]
	_steady_title=hud._h_sect("STEADY THROTTLE   0%")
	steady.name="SteadyThrottle"
	steady.max_value=1.
	steady.step=.01
	steady.focus_mode=Control.FOCUS_NONE
	steady.value_changed.connect(_throttle)
	var driveline:Label=hud._h_sect("T850")
	var extra:=[_steady_title,steady,driveline]
	for n in extra: tools.add_child(n)
	hud._drive.views.reparent(tools,false)
	hud._drive.road.reparent(tools,false)
	extra.append_array([hud._drive.views,hud._drive.road])
	for i in extra.size(): tools.move_child(extra[i],i)

	for page in PAGES:
		var b:=Rail.new()
		b.name="Rail"+page
		b.glyph=page
		b.caption=page
		b.pressed.connect(open.bind(page))
		root.add_child(b)
		rail[page]=b
	hud.visibility_changed.connect(_own_back)
	_own_back()


func _own_back() -> void:
	if hud.visible: get_tree().quit_on_go_back=false


func _throttle(v:float) -> void:
	hud._on_throttle(v)
	hud._throttle_slider.set_value_no_signal(v)
	steady.set_value_no_signal(v)


## Choose a page. The page that is already open closes again.
func open(page:String) -> void:
	if hud._active_page==page and not hud._right_collapsed: hud._right_collapsed=true
	else:
		hud._right_collapsed=false
		hud._switch_page(page)
		if page!="Run" and not _wide(): hud._left_collapsed=true
	hud._update_layout()


func specs() -> void:
	hud._left_collapsed=not hud._left_collapsed
	if not hud._left_collapsed and not _wide() and hud._active_page!="Run": hud._right_collapsed=true
	hud._update_layout()


func _wide() -> bool:
	return hud._root.size.x>=WIDE_DP*u


func arrange() -> void:
	var root:Control=hud._root
	var fresh:=InputProfile.dp(root.get_viewport())
	if not is_equal_approx(fresh,u):
		u=fresh
		_dress()
	var s:=InputProfile.safe_rect(root.get_viewport())
	var gap:=8.*u
	var page:String=hud._active_page
	var showing:bool=not hud._right_collapsed
	var driving:=showing and page=="Run"
	var drawer:=showing and page!="Run"
	var specs_open:bool=not hud._left_collapsed

	# Rail, centred on the edge the right thumb rests on and below the
	# playback strip.
	var under:=s.position.y+58.*u
	var item:=Vector2(RAIL_W*u,minf(66.*u,(s.end.y-gap-under-18.*u)/4.))
	var stack:=item.y*4.+6.*u*3.
	var x:=s.end.x-item.x-gap
	var y:=maxf(under,s.position.y+(s.size.y-stack)*.5)
	for i in PAGES.size():
		var b:Rail=rail[PAGES[i]]
		b.unit=u
		b.size=item
		b.position=Vector2(x,y+i*(item.y+6.*u))
		b.set_pressed_no_signal(showing and PAGES[i]==page)
		b.queue_redraw()

	# Corner shortcuts.
	var pill:=Vector2(84,42)*u
	var at:=s.position+Vector2(gap,gap)
	hud._left_tab.position=at
	hud._left_tab.size=pill
	hud._lab_button.position=at+Vector2(pill.x+gap,0)
	hud._lab_button.size=Vector2(118*u,pill.y)
	hud._release_rig.position=at+Vector2(pill.x+gap*2.+118*u,0)
	hud._release_rig.size=Vector2(92*u,pill.y)

	var right:=x-gap
	hud._right_panel.visible=drawer
	hud._right_panel.position=Vector2(right-DRAWER_W*u,s.position.y+gap)
	hud._right_panel.size=Vector2(DRAWER_W*u,minf(s.size.y-gap*2.,hud._pages[page].get_combined_minimum_size().y+24.*u))
	hud._left_panel.visible=specs_open
	hud._left_panel.position=Vector2(at.x,at.y+pill.y+gap)
	hud._left_panel.size=Vector2(SPECS_W*u,minf(s.end.y-gap-hud._left_panel.position.y,hud._left_list.get_combined_minimum_size().y+24.*u))

	# Pedals and gate.
	drive.visible=driving
	var tall:=minf(122.*u,s.size.y*.31)
	var gate_w:=174.*u
	var base:=s.end.y-gap
	gas.size=Vector2(88*u,tall)
	gas.position=Vector2(right-gas.size.x,base-tall)
	brake.size=Vector2(gate_w-gas.size.x-gap,tall*.86)
	brake.position=Vector2(right-gate_w,base-brake.size.y)
	clutch.size=Vector2(94*u,tall)
	clutch.position=Vector2(at.x,base-tall)
	hud._start_btn.size=Vector2(94*u,44*u)
	hud._start_btn.position=Vector2(at.x,clutch.position.y-gap-44*u)
	for p in [gas,brake,clutch]:
		p.unit=u
		p.queue_redraw()
	clutch.visible=not specs_open
	hud._start_btn.visible=not specs_open
	gate.size=Vector2(gate_w,0)
	gate.reset_size()
	gate.size.x=gate_w
	gate.position=Vector2(right-gate_w,gas.position.y-gap-gate.get_combined_minimum_size().y)
	status.size=Vector2(gate_w,0)
	status.position=Vector2(right-gate_w,gate.position.y-status.get_combined_minimum_size().y-2.*u)
	# The strip stays centred until the shortcuts or the edge need the room.
	var lane_left:float=hud._release_rig.position.x+(hud._release_rig.size.x+gap if hud._release_rig.visible else 0.)
	_size_strip(s.end.x-gap-lane_left)
	playback.position=Vector2(clampf(s.get_center().x-playback.size.x*.5,lane_left,maxf(lane_left,s.end.x-gap-playback.size.x)),at.y-3.*u)

	# Everything between the open side panels belongs to the engine.
	var free_left:=s.position.x+gap+(SPECS_W*u+gap if specs_open else 0.)
	var free_right:=right-(DRAWER_W*u+gap if drawer else 0.)
	# The slider stays when the drawer closes, so a part can use the screen.
	var bench_on:bool=page in ["Parts","Inspect"]
	bench.visible=bench_on
	var bench_w:=minf(free_right-free_left,560.*u)
	_fold_bench(bench_w<SHORT_BENCH*u)
	bench.reset_size()
	bench.size.x=bench_w
	bench.position=Vector2((free_left+free_right-bench_w)*.5,base-bench.size.y)

	var dial_left:=free_left
	var dial_right:=free_right
	if driving:
		if not specs_open: dial_left=clutch.position.x+clutch.size.x+gap
		dial_right=right-gate_w-gap
	hud._place_gauges(Rect2(dial_left,base-104.*u,maxf(0.,dial_right-dial_left),104.*u))
	var dials:bool=not bench_on and dial_right-dial_left>=SMALL_DIALS*u
	hud._gauge_row.visible=dials
	hud._cluster_back.visible=dials
	var floor_y:float=bench.position.y if bench_on else (hud._gauge_row.position.y if dials else base)
	hud._guide.frame=Rect2(free_left,at.y+pill.y+gap,maxf(1.,(dial_right if driving else free_right)-free_left),maxf(1.,floor_y-at.y-pill.y-gap*2.))
	hud._guide.unit=u
	var cam=hud.get_node_or_null("../Camera3D")
	if cam: cam.make_room(hud._guide.frame)
	hud._parts_hint.position=Vector2(free_left,at.y+pill.y+gap)
	hud._parts_hint.size=Vector2(maxf(1.,free_right-free_left),24*u)
	hud._legend.reset_size()
	hud._legend.position=Vector2((free_left+free_right-hud._legend.size.x)*.5,at.y+pill.y+gap)


func _fold_bench(short:bool) -> void:
	var slider:Control=hud._explode_slider
	if short==(slider.get_parent()!=_bar): return
	slider.reparent(hud._view_controls if short else _bar,false)
	if not short: _bar.move_child(slider,1)
	hud._explode_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL if short else Control.SIZE_FILL
	hud._explode_title.custom_minimum_size.x=(98. if short else 116.)*u
	hud._pan_button.custom_minimum_size.x=(44. if short else 64.)*u
	hud._reset_button.custom_minimum_size.x=(56. if short else 64.)*u


## Every rate must read in full. Give up spare width on a narrow phone
## before the type gets smaller.
func _size_strip(room:float) -> void:
	for fit in [[62.,74.,50.,14.],[52.,62.,44.,14.],[45.,56.,38.,12.]]:
		for row in [[hud._slowmo_buttons,fit[0]],[[hud._pause_btn],fit[1]],[[hud._step_minus,hud._step_plus],fit[2]]]:
			for b:Button in row[0]:
				b.custom_minimum_size=Vector2(row[1],40)*u
				b.add_theme_font_size_override("font_size",roundi(fit[3]*u))
		if playback.get_combined_minimum_size().x<=room: break
	playback.reset_size()


func _dress() -> void:
	for part in [hud._left_panel,hud._right_panel,playback,bench,gate,status,hud._legend]: Dress.phone(part,u)
	for panel in [hud._left_panel,hud._right_panel,playback,bench,hud._legend]:
		var box:StyleBoxFlat=panel.get_theme_stylebox("panel")
		box.set_corner_radius_all(roundi(12*u))
		box.set_content_margin_all(roundi((5. if panel in [playback,bench] else 11.)*u))
	for b in [hud._left_tab,hud._lab_button,hud._release_rig,hud._start_btn]:
		b.custom_minimum_size=Vector2.ZERO
		b.add_theme_font_size_override("font_size",roundi(14*u))
		for state in ["normal","hover","pressed"]:
			var box:=b.get_theme_stylebox(state) as StyleBoxFlat
			if box: box.set_corner_radius_all(roundi(11*u))
	for g in hud._drive.gear_buttons:
		var b:Button=hud._drive.gear_buttons[g]
		b.custom_minimum_size=Vector2(0,(34. if g==0 else 48.)*u)
		b.add_theme_font_size_override("font_size",roundi((13. if g==0 else 19.)*u))
		var face:=b.get_theme_stylebox("normal") as StyleBoxFlat
		if face: face.bg_color=Color(.08,.10,.13,.86)
	var plate:=hud._start_btn.get_theme_stylebox("normal") as StyleBoxFlat
	if plate: plate.bg_color=Color(.08,.10,.13,.86)
	for label:Label in [hud._drive.header,hud._drive.message]: label.add_theme_constant_override("outline_size",roundi(4*u))
	hud._explode_title.custom_minimum_size.x=116*u
	hud._explode_title.add_theme_font_size_override("font_size",roundi(12*u))
	for b in [hud._pan_button,hud._reset_button]:
		b.size_flags_horizontal=Control.SIZE_FILL
		b.custom_minimum_size.x=64*u
	hud._parts_hint.add_theme_font_size_override("font_size",roundi(14*u))


func refresh(d) -> void:
	clutch.set_travel(d.pedal)
	clutch.latched=clutch.latched and d.pedal>=.95
	gas.set_travel(hud.sim.throttle)
	steady.set_value_no_signal(hud.sim.throttle)
	_steady_title.text="STEADY THROTTLE   %d%%"%roundi(hud.sim.throttle*100.)
	if hud._step_minus.visible!=hud.sim.paused:
		hud._step_minus.visible=hud.sim.paused
		hud._step_plus.visible=hud.sim.paused
		arrange()


## Android back closes what is open, one step at a time.
func _notification(what:int) -> void:
	if what!=NOTIFICATION_WM_GO_BACK_REQUEST or not hud or not hud.visible or (hud._lab_back and hud._lab_back.visible): return
	var cam=hud.get_node_or_null("../Camera3D")
	if not hud._left_collapsed: specs()
	elif cam and not cam.inspection.is_empty(): hud._inspect("")
	elif hud._active_page!="Run" or hud._right_collapsed: open("Run")
	elif Time.get_ticks_msec()-_exit_armed<2500: get_tree().quit()
	else:
		_exit_armed=Time.get_ticks_msec()
		hud._parts_hint.text="Press back again to close the simulator"
		get_tree().create_timer(2.5).timeout.connect(func():
			if is_instance_valid(hud) and hud._parts_hint.text.begins_with("Press back"): hud._parts_hint.text="")
