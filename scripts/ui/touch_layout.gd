## Phone and tablet arrangement. The engine owns the middle of the screen and
## every control sits in a narrow column at the side. The eye in the corner
## puts all of them away, so the engine fills the screen. Pages open from the
## rail beside the right thumb. The controls themselves belong to the HUD.
extends Node

const Pedal = preload("res://scripts/ui/touch_pedal.gd")
const Rail = preload("res://scripts/ui/rail_button.gd")
const Dress = preload("res://scripts/ui/dress.gd")
const PAGES := ["Run","Parts","Inspect","Tools"]
const CONFIG := "user://touch.cfg"
const RAIL_W := 50.0
const SIDE_W := 70.0    # column under the left thumb
const GATE_W := 130.0
const PILL := 40.0      # height of the small buttons
const DRAWER_W := 268.0
const WIDE_DRAWER_W := 304.0
const SPECS_W := 286.0
const WIDE_DP := 1000.0 # tablets keep the specs and a drawer open together
const SMALL_DIALS := 250.0 # narrower than this the dials cannot be read
const GLASS := .58      # controls over the engine let it show through
const FILL := Vector2(.99,.97) # share of the free area the engine takes

var hud
var u := 0.0
## All controls put away.
var bare := false
## The instrument cluster. Tablets start with it, phones with the short line.
var dials := false
var rail := {}
var eye := Rail.new()
var gas := Pedal.new()
var brake := Pedal.new()
var clutch := Pedal.new()
var gate := VBoxContainer.new()
var status := VBoxContainer.new()
var playback := PanelContainer.new()
var readout := Button.new()
var bench := PanelContainer.new()
var steady := HSlider.new()
var drive := Control.new()
var _exit_armed := 0
var _steady_title: Label
var _rates_open := false
var _chosen_dials := false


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

	# One line of numbers in place of the dials. A tap brings the dials up.
	playback.name="PlaybackStrip"
	playback.add_theme_stylebox_override("panel",hud._panel_style())
	var time:=HBoxContainer.new()
	playback.add_child(time)
	readout.name="Readout"
	readout.toggle_mode=true
	hud._style_button(readout,true)
	readout.toggled.connect(func(on:bool):
		dials=on
		_chosen_dials=true
		_remember()
		arrange())
	time.add_child(readout)
	for b:Button in hud._slowmo_buttons+[hud._pause_btn,hud._step_minus,hud._step_plus]: b.reparent(time,false)
	for b:Button in hud._slowmo_buttons: b.pressed.connect(_rate)
	drive.add_child(playback)

	# Parts and Inspect share one long slider under the engine.
	bench.name="ViewBench"
	bench.add_theme_stylebox_override("panel",hud._panel_style())
	root.add_child(bench)
	hud._view_controls.reparent(bench,false)
	var old:Control=hud._pan_button.get_parent()
	var bar:=HBoxContainer.new()
	for c:Control in [hud._explode_title,hud._explode_slider]: c.reparent(bar,false)
	for c:Control in [hud._pan_button,hud._reset_button]: c.reparent(root,false)
	old.queue_free()
	hud._view_controls.add_child(bar)
	hud._explode_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hud._explode_title.size_flags_horizontal=Control.SIZE_FILL
	hud._explode_title.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	hud._lab_button.text=lab_text("")
	hud._explode_title.text="EXPLODED   0%"
	hud._pan_button.text="PAN"
	hud._reset_button.text="RESET"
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
	eye.name="HideControls"
	eye.glyph="Hide"
	eye.pressed.connect(clear.bind(-1))
	root.add_child(eye)
	hud.visibility_changed.connect(_own_back)
	_own_back()
	var file:=ConfigFile.new()
	if file.load(CONFIG)==OK and file.has_section_key("view","dials"):
		dials=bool(file.get_value("view","dials"))
		_chosen_dials=true


func _own_back() -> void:
	if hud.visible: get_tree().quit_on_go_back=false


func _remember() -> void:
	var file:=ConfigFile.new()
	file.load(CONFIG)
	file.set_value("view","dials",dials)
	file.save(CONFIG)


func _throttle(v:float) -> void:
	hud._on_throttle(v)
	hud._throttle_slider.set_value_no_signal(v)
	steady.set_value_no_signal(v)


## The strip shows the speed in use. Tap it for the other three.
func _rate() -> void:
	_rates_open=not _rates_open
	arrange()


## Put every control away, or bring them back. Without an argument it swaps.
func clear(on:=-1) -> void:
	bare=not bare if on<0 else on>0
	if bare: gas.let_go()
	_rates_open=false
	hud._update_layout()


## Choose a page. The page that is already open closes again.
func open(page:String) -> void:
	if hud._active_page==page and not hud._right_collapsed: hud._right_collapsed=true
	else:
		hud._right_collapsed=false
		hud._switch_page(page)
		if page!="Run" and not _wide(): hud._left_collapsed=true
	hud._update_layout()


func specs() -> void:
	if hud.meter_open():
		hud._left_collapsed=true
		hud.show_meter(false)
	hud._left_collapsed=not hud._left_collapsed
	if not hud._left_collapsed and not _wide() and hud._active_page!="Run": hud._right_collapsed=true
	hud._update_layout()


## A part was chosen from the list. On a phone the list steps aside for it.
func picked(part:String) -> void:
	if part.is_empty() or _wide() or hud._active_page!="Inspect": return
	hud._right_collapsed=true
	hud._update_layout()


func lab_text(warning:String) -> String:
	return "LAB" if warning.is_empty() else warning


func _wide() -> bool:
	return hud._root.size.x>=WIDE_DP*u


func arrange() -> void:
	var root:Control=hud._root
	var fresh:=InputProfile.dp(root.get_viewport())
	if not is_equal_approx(fresh,u):
		u=fresh
		_dress()
	var s:=InputProfile.safe_rect(root.get_viewport())
	var edge:=8.*u
	var gap:=6.*u
	var page:String=hud._active_page
	var showing:bool=not hud._right_collapsed
	var driving:=showing and page=="Run" and not bare
	var drawer:=showing and page!="Run" and not bare
	var metering:bool=hud.meter_open() and not bare
	var specs_open:bool=not hud._left_collapsed and not bare and not metering
	if not _chosen_dials: dials=_wide() and s.size.y>=600.*u

	# The eye stays in the corner. The rail hangs below it.
	eye.unit=u
	eye.glyph="Show" if bare else "Hide"
	eye.faint=bare
	eye.size=Vector2(RAIL_W,PILL+4.)*u
	eye.position=Vector2(s.end.x-edge-eye.size.x,s.position.y+edge)
	eye.set_pressed_no_signal(false)
	eye.queue_redraw()
	var under:=eye.position.y+eye.size.y+gap
	var item:=Vector2(RAIL_W*u,minf(56.*u,(s.end.y-edge-under-gap*3.)/4.))
	var stack:=item.y*4.+gap*3.
	var x:=eye.position.x
	var y:=maxf(under,s.position.y+(s.size.y-stack)*.5)
	for i in PAGES.size():
		var b:Rail=rail[PAGES[i]]
		b.visible=not bare
		b.unit=u
		b.size=item
		b.position=Vector2(x,y+i*(item.y+gap))
		b.set_pressed_no_signal(showing and PAGES[i]==page)
		b.queue_redraw()

	# Shortcuts down the left edge, the starter and the clutch below them.
	var at:=s.position+Vector2(edge,edge)
	var pill:=Vector2(SIDE_W,PILL)*u
	var row:=0
	for b:Button in [hud._left_tab,hud._lab_button,hud._pan_button,hud._reset_button]:
		b.visible=not bare
		b.position=at+Vector2(0,row*(pill.y+gap))
		b.size=pill
		row+=1
	var side_right:=at.x+pill.x+gap
	hud._release_rig.position=Vector2(side_right,hud._lab_button.position.y)
	hud._release_rig.size=Vector2(82*u,pill.y)
	if bare: hud._release_rig.visible=false

	var right:=x-gap
	var drawer_w:=(WIDE_DRAWER_W if _wide() else DRAWER_W)*u
	hud._right_panel.visible=drawer
	hud._right_panel.position=Vector2(right-drawer_w,s.position.y+edge)
	hud._right_panel.size=Vector2(drawer_w,minf(s.size.y-edge*2.,hud._pages[page].get_combined_minimum_size().y+24.*u))
	hud._left_panel.visible=specs_open
	hud._left_panel.position=Vector2(side_right,s.position.y+edge+pill.y+gap+(pill.y+gap if hud._release_rig.visible else 0.))
	hud._left_panel.size=Vector2(SPECS_W*u,minf(s.end.y-edge-hud._left_panel.position.y,hud._left_list.get_combined_minimum_size().y+24.*u))

	# Pedals and gate.
	drive.visible=driving
	var tall:=minf(108.*u,s.size.y*.27)
	var gate_w:=GATE_W*u
	var base:=s.end.y-edge
	gas.size=Vector2(68*u,tall)
	gas.position=Vector2(right-gas.size.x,base-tall)
	brake.size=Vector2(gate_w-gas.size.x-gap,tall*.86)
	brake.position=Vector2(right-gate_w,base-brake.size.y)
	clutch.size=Vector2(pill.x,tall)
	clutch.position=Vector2(at.x,base-tall)
	hud._start_btn.size=pill
	hud._start_btn.position=Vector2(at.x,clutch.position.y-gap-pill.y)
	for p in [gas,brake,clutch]:
		p.unit=u
		p.queue_redraw()
	gate.size=Vector2(gate_w,0)
	gate.reset_size()
	gate.size.x=gate_w
	gate.position=Vector2(right-gate_w,gas.position.y-gap-gate.get_combined_minimum_size().y)
	status.size=Vector2(gate_w,0)
	status.position=Vector2(right-gate_w,gate.position.y-status.get_combined_minimum_size().y-2.*u)

	# The strip runs along the top between the two columns.
	_size_strip(eye.position.x-gap-side_right)
	playback.position=Vector2(clampf(s.get_center().x-playback.size.x*.5,side_right,maxf(side_right,eye.position.x-gap-playback.size.x)),at.y-2.*u)

	# Everything between the open side panels belongs to the engine.
	var card_w:=0.
	if hud._meter: hud._meter.visible=metering
	if metering:
		# The card stands where the specs open, as tall as the screen allows.
		var top:=s.position.y+edge+PILL*u+gap
		var fit:=minf((s.end.y-edge-top)/(hud._meter.EXTENT.y+26.),(SPECS_W+20.)*u/(hud._meter.EXTENT.x+32.))
		hud._meter.scale=Vector2.ONE*fit
		hud._meter.position=Vector2(side_right+16.*fit,top+12.*fit)
		hud._meter.widen(6.)
		card_w=(hud._meter.EXTENT.x+32.)*fit+gap
	var free_left:=side_right+(SPECS_W*u+gap if specs_open else card_w)
	var free_right:=right-(drawer_w+gap if drawer else 0.)
	# The slider stays when the drawer closes, so a part can use the screen.
	var bench_on:bool=page in ["Parts","Inspect"] and not bare
	bench.visible=bench_on
	hud._explode_title.visible=free_right-free_left>=270.*u
	bench.reset_size()
	bench.size.x=minf(free_right-free_left,430.*u)
	bench.position=Vector2((free_left+free_right-bench.size.x)*.5,base-bench.size.y)

	var dial_right:=right-gate_w-gap if driving else free_right
	hud._place_gauges(Rect2(free_left,base-104.*u,maxf(0.,dial_right-free_left),104.*u))
	var dials_on:bool=dials and driving and dial_right-free_left>=SMALL_DIALS*u
	hud._gauge_row.visible=dials_on
	hud._cluster_back.visible=dials_on
	var ceiling:float=at.y+(playback.size.y+2.*u if driving else 0.)
	var floor_y:float=bench.position.y-gap if bench_on else (hud._gauge_row.position.y-gap if dials_on else base)
	hud._guide.frame=Rect2(free_left,ceiling,maxf(1.,(dial_right if driving else free_right)-free_left),maxf(1.,floor_y-ceiling))
	hud._guide.unit=u
	hud._legend.modulate.a=0. if bare else 1.
	hud._parts_hint.position=Vector2(free_left,(at.y+playback.size.y+gap) if driving else at.y)
	hud._parts_hint.size=Vector2(maxf(1.,free_right-free_left),24*u)
	hud._legend.reset_size()
	hud._legend.position=Vector2((free_left+free_right-hud._legend.size.x)*.5,hud._parts_hint.position.y+(26.*u if hud._parts_hint.text else 0.))

	var cam=hud.get_node_or_null("../Camera3D")
	if not cam: return
	var room:Rect2=hud._guide.frame
	if bare: room=Rect2(Vector2.ZERO,root.size)
	elif driving and not specs_open and not metering:
		# The engine stays in the middle of the screen while driving.
		var middle:=root.size.x*.5
		var half:=minf(middle-room.position.x,room.end.x-middle)
		if half>room.size.y*.36: room=Rect2(middle-half,room.position.y,half*2.,room.size.y)
	hud._guide.frame=room if bare else hud._guide.frame
	cam.make_room(room,FILL)


## Every rate must read in full. Give up spare width on a narrow phone
## before the type gets smaller.
func _size_strip(space:float) -> void:
	readout.visible=not _rates_open
	readout.set_pressed_no_signal(dials)
	for b:Button in hud._slowmo_buttons: b.visible=_rates_open or b.button_pressed
	for fit in [[54.,70.,46.,214.,13.],[50.,64.,42.,196.,12.],[44.,58.,40.,178.,11.]]:
		for row in [[hud._slowmo_buttons,fit[0]],[[hud._pause_btn],fit[1]],[[hud._step_minus,hud._step_plus],fit[2]],[[readout],fit[3]]]:
			for b:Button in row[0]:
				b.custom_minimum_size=Vector2(row[1],PILL)*u
				b.add_theme_font_size_override("font_size",roundi(fit[4]*u))
		if playback.get_combined_minimum_size().x<=space: break
	playback.reset_size()


func _dress() -> void:
	for part in [hud._left_panel,hud._right_panel,playback,bench,gate,status,hud._legend]: Dress.phone(part,u)
	for b:Button in hud._right_panel.find_children("*","Button",true,false): b.add_theme_font_size_override("font_size",roundi(13*u))
	for panel in [hud._left_panel,hud._right_panel,playback,bench,hud._legend]:
		var box:StyleBoxFlat=panel.get_theme_stylebox("panel")
		box.set_corner_radius_all(roundi(12*u))
		box.set_content_margin_all(roundi((3. if panel in [playback,bench] else 10.)*u))
		if panel in [playback,bench,hud._legend]: box.bg_color.a=GLASS
	for b in [hud._left_tab,hud._lab_button,hud._pan_button,hud._reset_button,hud._release_rig,hud._start_btn]:
		b.custom_minimum_size=Vector2.ZERO
		b.add_theme_font_size_override("font_size",roundi((12. if b==hud._start_btn else 13.)*u))
		for state in ["normal","hover","pressed"]:
			var box:=b.get_theme_stylebox(state) as StyleBoxFlat
			if not box: continue
			box.set_corner_radius_all(roundi(11*u))
			box.set_content_margin_all(roundi(2*u))
			if state!="pressed": box.bg_color=Color(.06,.07,.09,GLASS)
	for g in hud._drive.gear_buttons:
		var b:Button=hud._drive.gear_buttons[g]
		b.custom_minimum_size=Vector2(0,(33. if g==0 else 41.)*u)
		b.add_theme_font_size_override("font_size",roundi((12. if g==0 else 18.)*u))
		var face:=b.get_theme_stylebox("normal") as StyleBoxFlat
		if face: face.bg_color=Color(.08,.10,.13,GLASS)
	for label:Label in [hud._drive.header,hud._drive.message]:
		label.add_theme_font_size_override("font_size",roundi(11*u))
		label.add_theme_constant_override("outline_size",roundi(4*u))
	hud._explode_title.custom_minimum_size.x=112*u
	hud._explode_title.add_theme_font_size_override("font_size",roundi(11.5*u))
	hud._explode_slider.custom_minimum_size.y=46*u
	hud._parts_hint.add_theme_font_size_override("font_size",roundi(14*u))


func refresh(d) -> void:
	clutch.set_travel(d.pedal)
	clutch.latched=clutch.latched and d.pedal>=.95
	gas.set_travel(hud.sim.throttle)
	steady.set_value_no_signal(hud.sim.throttle)
	_steady_title.text="STEADY THROTTLE   %d%%"%roundi(hud.sim.throttle*100.)
	var boost:float=hud.hud_state.boost_psi if hud.hud_state else 0.
	readout.text="%d rpm    %+.1f psi    %d mph"%[roundi(hud.hud_state.rpm if hud.hud_state else 0.),boost,roundi(hud.sim.road_speed_mph())]
	if bare: hud._release_rig.visible=false
	if hud._step_minus.visible!=hud.sim.paused:
		hud._step_minus.visible=hud.sim.paused
		hud._step_plus.visible=hud.sim.paused
		arrange()


## Android back closes what is open, one step at a time.
func _notification(what:int) -> void:
	if what!=NOTIFICATION_WM_GO_BACK_REQUEST or not hud or not hud.visible or (hud._lab_back and hud._lab_back.visible): return
	var cam=hud.get_node_or_null("../Camera3D")
	if bare: clear(0)
	elif hud.meter_open(): hud.show_meter(false)
	elif not hud._left_collapsed: specs()
	elif cam and not cam.inspection.is_empty(): hud._inspect("")
	elif hud._active_page!="Run" or hud._right_collapsed: open("Run")
	elif Time.get_ticks_msec()-_exit_armed<2500: get_tree().quit()
	else:
		_exit_armed=Time.get_ticks_msec()
		hud._parts_hint.text="Press back again to close the simulator"
		get_tree().create_timer(2.5).timeout.connect(func():
			if is_instance_valid(hud) and hud._parts_hint.text.begins_with("Press back"): hud._parts_hint.text="")
