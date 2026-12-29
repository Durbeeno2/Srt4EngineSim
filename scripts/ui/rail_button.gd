## Icon over a short label for the touch navigation rail. The marks are
## drawn as strokes so they stay sharp at every screen density.
extends Button

const REST := Color("#dbe3ea")
const LIT := Color("#191e26")
const BACK := Color(.06,.07,.09,.84)
const ACTIVE := Color("#ff9c45")

var glyph := ""
var caption := ""
var unit := 1.0
## Only the mark, thin enough not to draw the eye off the engine.
var faint := false


func _ready() -> void:
	toggle_mode=true
	focus_mode=Control.FOCUS_NONE
	accessibility_name=caption
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	toggled.connect(func(_on:bool): queue_redraw())


func _draw() -> void:
	var u:=unit
	var box:=StyleBoxFlat.new()
	box.bg_color=ACTIVE if button_pressed else Color(BACK,.26 if faint else .58)
	box.set_corner_radius_all(roundi(12*u))
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	var ink:=LIT if button_pressed else Color(REST,.62 if faint else 1.)
	var c:=Vector2(size.x*.5,size.y*.5-(8.*u if caption else 0.))
	var w:=2.*u
	match glyph:
		"Hide","Show":
			# Two lids and a pupil. The bar through it puts the controls away.
			for side in [-1,1]:
				var lid:=PackedVector2Array()
				for i in 17:
					var t:=i/16.
					lid.append(c+Vector2(lerpf(-11,11,t),side*6.4*sin(PI*t))*u)
				draw_polyline(lid,ink,w,true)
			draw_circle(c,3.2*u,ink)
			if glyph=="Hide": draw_line(c+Vector2(-8,8)*u,c+Vector2(8,-8)*u,ink,w,true)
		"Run":
			draw_arc(c+Vector2(0,3)*u,10.*u,PI*.88,PI*2.12,28,ink,w,true)
			draw_line(c+Vector2(0,3)*u,c+Vector2(5.4,-3.2)*u,ink,w,true)
			draw_circle(c+Vector2(0,3)*u,2.2*u,ink)
		"Parts":
			for i in 3:
				var y:=(i-1)*5.4*u
				var p:=PackedVector2Array([c+Vector2(-10*u,y),c+Vector2(0,y-5.*u),c+Vector2(10*u,y),c+Vector2(0,y+5.*u)])
				if i==0: draw_polyline(PackedVector2Array([p[0],p[1],p[2],p[3],p[0]]),ink,w,true)
				else: draw_polyline(PackedVector2Array([p[0],p[3],p[2]]),ink,w,true)
		"Inspect":
			draw_arc(c+Vector2(-2,-2)*u,7.*u,0,TAU,30,ink,w,true)
			draw_line(c+Vector2(3.2,3.2)*u,c+Vector2(9,9)*u,ink,2.6*u,true)
		"Tools":
			for i in 3:
				var y:=(i-1)*7.*u
				var knob:float=[4.,-4.,2.][i]*u
				draw_line(c+Vector2(-10*u,y),c+Vector2(10*u,y),ink,w,true)
				draw_circle(c+Vector2(knob,y),3.1*u,ink)
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(0,size.y-7.*u),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,roundi(11*u),ink)
