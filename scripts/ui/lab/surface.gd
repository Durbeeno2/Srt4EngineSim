## Drawing and input primitives for a landscape instrument panel. The host
## fits a 1840 × 1000 logical panel inside the actual display safe area.
extends Control

const Simulation = preload("res://scripts/sim/engine_sim.gd")
const R = preload("res://scripts/sim/run_recorder.gd")
const Cases = preload("res://scripts/sim/fault_cases.gd")
const OBD = preload("res://scripts/sim/diagnostics.gd")
const F = preload("res://scripts/sim/fluid_network.gd")
const FACE = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const DISPLAY = preload("res://assets/fonts/ChakraPetch-BoldItalic.ttf")
const INK := Color("080e16")
const PANEL := Color("121e2c")
const PANEL2 := Color("192939")
const BORDER := Color("2a3e50")
const TEXT := Color("edf6ff")
const MUTED := Color("a8bece")
const ORANGE := Color("ffa24f")
const BLUE := Color("65d7ff")
const COOL := Color("78a6ff")
const GREEN := Color("52e5b2")
const RED := Color("ff7977")
const YELLOW := Color("f8d570")
const VIOLET := Color("c2a5ff")
const BODY_WIDTH := 1350.
const BODY_HEIGHT := 802.

# A finger may land just outside a short control and still press it.
class Key extends Button:
	var reach:=Vector2.ZERO
	func _has_point(at:Vector2) -> bool: return Rect2(0,-reach.x,size.x,size.y+reach.x+reach.y).has_point(at)

class Dial extends HSlider:
	var reach:=Vector2.ZERO
	func _has_point(at:Vector2) -> bool: return Rect2(0,-reach.x,size.x,size.y+reach.x+reach.y).has_point(at)

signal message(text:String)
signal navigate(tab:int)
signal inspect(part:String)
var sim:Simulation
var controls:Dictionary={}
var _boxes:Dictionary={}
var _since_update:=0.0
var _body_font:Font
var _last_warning:=""


func _ready() -> void:
	_body_font=ThemeDB.fallback_font
	build()
	refresh()


func build() -> void:
	pass


func refresh() -> void:
	pass


func _process(dt:float) -> void:
	if not is_visible_in_tree(): return
	_since_update+=dt
	if _since_update<.04: return
	_since_update=fmod(_since_update,.04)
	refresh()
	queue_redraw()


func _style(fill:Color,edge:Color,r:int=12,line:int=1) -> StyleBoxFlat:
	var key:=[fill,edge,r,line]
	if not _boxes.has(key):
		var b:=StyleBoxFlat.new()
		b.bg_color=fill
		b.border_color=edge
		b.set_border_width_all(line)
		b.set_corner_radius_all(r)
		b.anti_aliasing=true
		_boxes[key]=b
	return _boxes[key]


func button(id:String,title:String,x:float,y:float,w:float,h:float,cb:Callable,sz:=26) -> Button:
	var b:=Key.new()
	b.name=id
	b.text=title
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.clip_text=true
	b.focus_mode=Control.FOCUS_ALL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",sz)
	b.add_theme_font_override("font",FACE)
	b.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Color("96dcff"),10,3))
	b.add_theme_stylebox_override("disabled",_style(Color("101a26"),BORDER,10))
	b.add_theme_color_override("font_disabled_color",Color("78909f"))
	b.pressed.connect(cb)
	add_child(b)
	controls[id]=b
	mark(id,false)
	return b


func mark(id:String,active:bool,tint:=ORANGE) -> void:
	var b:Button=controls[id]
	var key:=[active,tint]
	if b.get_meta("state",[])==key: return
	b.set_meta("state",key)
	var back:=tint if active else PANEL2
	var fore:=INK if active else TEXT
	b.add_theme_stylebox_override("normal",_style(back,tint if active else BORDER,10))
	b.add_theme_stylebox_override("hover",_style(back.lightened(.08),tint,10,2))
	b.add_theme_stylebox_override("pressed",_style(tint.lightened(.08),tint,10,2))
	for state in ["font_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(state,fore)
	b.add_theme_color_override("font_pressed_color",INK)


func slider(id:String,x:float,y:float,w:float,low:float,high:float,quantum:float,cb:Callable) -> HSlider:
	var h:=Dial.new()
	h.name=id
	h.min_value=low
	h.max_value=high
	h.step=quantum
	h.size=Vector2(w,60)
	h.position=Vector2(x,y)
	h.scrollable=false
	h.add_theme_stylebox_override("slider",_style(BORDER,BORDER,5,5))
	h.add_theme_stylebox_override("grabber_area",_style(ORANGE,ORANGE,5,5))
	h.add_theme_stylebox_override("grabber_area_highlight",_style(YELLOW,YELLOW,5,5))
	# A full-size target with a high contrast thumb on small touch displays.
	var im:=Image.create_empty(40,40,false,Image.FORMAT_RGBA8)
	for j in 40:
		for i in 40:
			var d:=Vector2(i-19.5,j-19.5).length()
			if d<=19.5: im.set_pixel(i,j,INK if d<7. else ORANGE)
	var handle:=ImageTexture.create_from_image(im)
	for style in ["grabber","grabber_highlight"]: h.add_theme_icon_override(style,handle)
	h.value_changed.connect(cb)
	add_child(h)
	controls[id]=h
	return h


## Spread each target into the space around it, up to a limit. Neighbours
## above and below share the gap, so two targets never overlap.
func widen(limit:float) -> void:
	for a:Control in controls.values():
		var room:=Vector2(limit,limit)
		var box:=Rect2(a.position,a.size)
		for b:Control in controls.values():
			var other:=Rect2(b.position,b.size)
			if b==a or other.position.x>=box.end.x or other.end.x<=box.position.x: continue
			if other.position.y>=box.end.y: room.y=minf(room.y,(other.position.y-box.end.y)*.5)
			elif other.end.y<=box.position.y: room.x=minf(room.x,(box.position.y-other.end.y)*.5)
		a.reach=room


func panel(x:float,y:float,w:float,h:float,fill:=PANEL,edge:=BORDER,r:=16) -> void:
	draw_style_box(_style(fill,edge,r),Rect2(x,y,w,h))


## Text is aligned by vertical centre. Fit short readings without changing
## columns when the number of digits changes. Use paragraph() for prose.
func word(value:String,x:float,y:float,w:float,px:=25,color:=TEXT,strong:=false,align:=0,italic:=false) -> void:
	var face:Font=(DISPLAY if italic else FACE) if strong else _body_font
	var measure:=face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if measure>w:
		px=maxi(15,floori(px*w/measure))
		measure=face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var dx:=0. if align==0 else (w-measure)*(.5 if align==1 else 1.)
	draw_string(face,Vector2(x+dx,y+.5*(face.get_ascent(px)-face.get_descent(px))).round(),
		value,HORIZONTAL_ALIGNMENT_LEFT,w+2,px,color)


func paragraph(value:String,x:float,y:float,w:float,px:=24,color:=MUTED) -> float:
	var line:=""
	for token in value.split(" ",false):
		var trial:=token if line=="" else line+" "+token
		if line!="" and _body_font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
			word(line,x,y,w,px,color)
			y+=px+8
			line=token
		else: line=trial
	if not line.is_empty(): word(line,x,y,w,px,color)
	return y+px+8


func rule(x:float,y:float,w:float) -> void:
	draw_line(Vector2(x,y),Vector2(x+w,y),BORDER,1.5)


func pair(label:String,value:String,x:float,y:float,w:float,tint:=TEXT,px:=24) -> void:
	word(label,x,y,w*.56,px,MUTED)
	word(value,x+w*.56,y,w*.44,px+2,tint,true,2)


func meter(x:float,y:float,w:float,value:float,tint:Color,h:=7.) -> void:
	draw_rect(Rect2(x,y,w,h),BORDER)
	draw_rect(Rect2(x,y,w*clampf(value,0.,1.),h),tint)


func heading(title:String,x:float,y:float,w:float,tint:=MUTED) -> void:
	word(title.to_upper(),x,y,w,22,tint,true)


func status(value:bool) -> String:
	return "ON" if value else "OFF"


func clock(seconds:float) -> String:
	return "%02d:%02d"%[floori(seconds/60.),int(seconds)%60]
