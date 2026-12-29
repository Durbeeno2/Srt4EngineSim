## Buttons latch the pedal so a mouse can work both pedal and gate. A phone
## moves the gate beside its own pedals, see touch_layout.gd.
extends VBoxContainer
const Drive = preload("res://scripts/sim/t850_drive.gd")
const CONDITIONS := ["Straight","Left bend","Right bend","Low grip L","Low grip R"]
var hud
var pedal: HSlider
var clutch: Button
var brake: Button
var road: Button
var gear_buttons := {}
var header: Label
var message: Label
var views: HBoxContainer



func _button(row:Control,id:String,title:String,toggle:=false) -> Button:
	var b := Button.new()
	b.name=id
	b.text=title
	b.toggle_mode=toggle
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.focus_mode=Control.FOCUS_NONE
	hud._style_button(b,true)
	row.add_child(b)
	return b


func setup(parent) -> void:
	hud=parent
	name="ManualT850"
	header=hud._h_sect("T850   •   NEUTRAL")
	add_child(header)
	var pedals:=HBoxContainer.new()
	add_child(pedals)
	clutch=_button(pedals,"Clutch","CLUTCH",true)
	clutch.toggled.connect(func(on:bool): set_pedal(1 if on else 0))
	brake=_button(pedals,"Brake","BRAKE",true)
	brake.toggled.connect(func(on:bool): hud.sim.state.drive.brake=on)
	pedal=HSlider.new()
	pedal.name="ClutchTravel"
	pedal.step=.01
	pedal.max_value=1
	pedal.custom_minimum_size.y=47
	pedal.value_changed.connect(set_pedal)
	add_child(pedal)
	for row in [[1,3,5],[2,4,-1]]:
		var line:=HBoxContainer.new()
		add_child(line)
		for g in row: _add_gear(line,g)
	_add_gear(self,0)
	message=hud._label("",hud.TEXT,19)
	add_child(message)
	views=HBoxContainer.new()
	add_child(views)
	_button(views,"SeeDrive","Gears").pressed.connect(func(): hud._inspect("TInside"))
	_button(views,"SeeForks","Forks").pressed.connect(func(): hud._inspect("TSelector"))
	_button(views,"SeeATB","LSD").pressed.connect(func(): hud._inspect("QuaifeCore"))
	road=_button(self,"RoadCondition","Road • Straight")
	road.pressed.connect(func():
		var d:Drive=hud.sim.state.drive
		d.condition=(d.condition+1)%CONDITIONS.size()
		road.text="Road • "+CONDITIONS[d.condition])




func _add_gear(row:Control,g:int) -> void:
	var b:=_button(row,"Gear"+Drive.label(g),"N   •   Neutral" if g==0 else Drive.label(g),true)
	b.add_theme_font_size_override("font_size",21 if g==0 else 25)
	b.pressed.connect(choose.bind(g))
	gear_buttons[g]=b


func choose(g:int) -> void:
	var d:Drive=hud.sim.state.drive
	if hud.sim.paused: d.warn("Resume to shift")
	else: d.request(g)
	refresh(d)


func set_pedal(amount:float) -> void:
	var d:Drive=hud.sim.state.drive
	d.pedal=clampf(amount,0,1)
	d.notice_time=0
	pedal.set_value_no_signal(d.pedal)
	clutch.set_pressed_no_signal(d.pedal>=.95)
	refresh(d)


func key(event:InputEventKey) -> bool:
	if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return false
	match event.keycode:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5: choose(event.keycode-KEY_0)
		KEY_N: choose(0)
		KEY_R: choose(-1)
		KEY_C: set_pedal(0 if clutch.button_pressed else 1)
		KEY_B: brake.button_pressed=not brake.button_pressed
		_: return false
	return true


func refresh(d:Drive) -> void:
	for g in gear_buttons: gear_buttons[g].set_pressed_no_signal(g==d.gear)
	header.text=("%s  •  CLUTCH %d%%" if InputProfile.touch() else "T850   •   %s      CLUTCH  %d%%") % [Drive.label(d.gear),roundi(d.clutch*100)]
	message.text=InputProfile.say(d.status())
