## Floor pedal for a touchscreen. Follows its own finger, so the clutch and
## the throttle can move together. The gauge of travel is where the finger
## sits: low is a light press, near the top is to the floor.
extends Control

signal moved(amount:float)

const TAP_MS := 230
const RUBBER := Color("#1b222b")
const EDGE := Color("#4b5866")
const LIT := Color("#ff9c45")

var title := ""
var analog := true
## A quick tap holds the pedal down until the next tap.
var latches := false
var amount := 0.0
var latched := false
var unit := 1.0

var _finger := -1
var _since := 0
var _was_latched := false


func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	accessibility_name=title.capitalize()+" pedal"


func set_travel(value:float) -> void:
	value=clampf(value,0.,1.)
	if is_equal_approx(value,amount): return
	amount=value
	queue_redraw()


func let_go() -> void:
	_finger= -1
	latched=false
	_move(0.)


func _move(value:float) -> void:
	set_travel(value)
	moved.emit(amount)


func _follow(at:Vector2) -> void:
	if not analog:
		_move(1.)
		return
	var box:=get_global_rect()
	_move(inverse_lerp(box.end.y-.08*box.size.y,box.position.y+.24*box.size.y,at.y))


func _input(event:InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger<0 and is_visible_in_tree() and get_global_rect().has_point(event.position):
				_finger=event.index
				_since=Time.get_ticks_msec()
				_was_latched=latched
				latched=false
				_follow(event.position)
				get_viewport().set_input_as_handled()
		elif event.index==_finger:
			_finger= -1
			var quick:bool=Time.get_ticks_msec()-_since<TAP_MS and not event.canceled
			if latches and quick and not _was_latched:
				latched=true
				_move(1.)
			else: _move(0.)
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index==_finger:
		_follow(event.position)
		get_viewport().set_input_as_handled()


func _notification(what:int) -> void:
	# Never leave a pedal down behind a closed page or a phone call.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		if _finger>=0:
			_finger= -1
			if not latched: _move(0.)


func _draw() -> void:
	var u:=unit
	var down:=2.*u*amount
	var pad:=Rect2(Vector2(0,down),size-Vector2(0,down))
	var plate:=StyleBoxFlat.new()
	plate.bg_color=Color(RUBBER,.86)
	plate.border_color=EDGE.lerp(LIT,amount)
	plate.set_border_width_all(roundi(1.5*u))
	plate.set_corner_radius_all(roundi(12*u))
	draw_style_box(plate,pad)
	var inset:=9.*u
	var text_space:=26.*u
	var grip:=Rect2(pad.position+Vector2(inset,inset),pad.size-Vector2(inset*2.,inset+text_space))
	if amount>0.:
		var fill:=grip
		fill.position.y=grip.end.y-grip.size.y*amount
		fill.size.y=grip.size.y*amount
		draw_rect(fill,Color(LIT,.30))
	var ribs:=maxi(3,floori(grip.size.y/(11.*u)))
	for i in ribs:
		var y:=grip.position.y+grip.size.y*(i+.5)/ribs
		draw_line(Vector2(grip.position.x,y),Vector2(grip.end.x,y),Color(EDGE,.75) if 1.-(i+.5)/ribs>amount else LIT,3.*u,true)
	var font:=ThemeDB.fallback_font
	var px:=roundi(13*u)
	var label:=title+("  ·  IN" if latched else "")
	draw_string(font,Vector2(0,pad.end.y-9.*u),label,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,LIT if amount>.02 else Color("#e4ebf1"))
