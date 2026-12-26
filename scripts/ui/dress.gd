## Type sizes, target sizes, sliders and hover states for each kind of
## device. Applied once to a finished control tree and again if the
## density changes, always from the sizes it was built with.
extends RefCounted

const ACCENT := Color("#ff9c45")
const TRACK := Color("#33404d")
const FINGER := 46.0 # dp. Rows sit 6 dp apart, so centres are 52 dp apart.

static var _knobs := {}


static func _knob(px:int,lit:bool) -> ImageTexture:
	var key:=[px,lit]
	if _knobs.has(key): return _knobs[key]
	var im:=Image.create_empty(px,px,false,Image.FORMAT_RGBA8)
	var r:=px*.5
	var face:=ACCENT.lightened(.16) if lit else ACCENT
	for y in px:
		for x in px:
			var d:=Vector2(x+.5-r,y+.5-r).length()
			var ink:=Color("#10161d") if d<r*.34 else face
			im.set_pixel(x,y,Color(ink,clampf(r-d,0.,1.)))
	_knobs[key]=ImageTexture.create_from_image(im)
	return _knobs[key]


static func slider(s:Slider,knob:float,track:float) -> void:
	for state in ["grabber","grabber_highlight","grabber_disabled"]:
		s.add_theme_icon_override(state,_knob(roundi(knob),state=="grabber_highlight"))
	for pair in [["slider",TRACK],["grabber_area",ACCENT],["grabber_area_highlight",ACCENT.lightened(.16)]]:
		var bar:=StyleBoxFlat.new()
		bar.bg_color=pair[1]
		bar.set_corner_radius_all(roundi(track*.5))
		bar.set_content_margin_all(track*.5)
		s.add_theme_stylebox_override(pair[0],bar)


static func _base(n:Control,fallback:int) -> int:
	if not n.has_meta("built_px"):
		n.set_meta("built_px",n.get_theme_font_size("font_size") if n.has_theme_font_size_override("font_size") else fallback)
	return n.get_meta("built_px")


static func _shape(b:Button,radius:float,side:float) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var box:=b.get_theme_stylebox(state) as StyleBoxFlat
		if not box or not b.has_theme_stylebox_override(state): continue
		box.set_corner_radius_all(roundi(radius))
		box.content_margin_left=side
		box.content_margin_right=side


## Fingers. Text never drops under 11 dp.
static func phone(root:Node,u:float) -> void:
	for n:Control in root.find_children("*","Control",true,false):
		if n is Label:
			n.add_theme_font_size_override("font_size",roundi(maxf(11.,_base(n,17)*.77)*u))
			if n.custom_minimum_size.x>0.:
				if not n.has_meta("built_w"): n.set_meta("built_w",n.custom_minimum_size.x)
				n.custom_minimum_size.x=n.get_meta("built_w")*.82*u
		elif n is Button:
			n.add_theme_font_size_override("font_size",roundi(14*u))
			n.custom_minimum_size.y=FINGER*u
			n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			_shape(n,10*u,7*u)
		elif n is Slider:
			slider(n,26*u,6*u)
			n.custom_minimum_size=Vector2(0,FINGER*u) if n is HSlider else Vector2(FINGER*u,FINGER*u)
		elif n is GridContainer:
			n.add_theme_constant_override("h_separation",roundi(6*u))
			n.add_theme_constant_override("v_separation",roundi(6*u))
		elif n is BoxContainer:
			n.add_theme_constant_override("separation",roundi(6*u))


## A mouse. Tighter rows, a visible hover state and a hand cursor.
static func computer(root:Node) -> void:
	for n:Control in root.find_children("*","Control",true,false):
		if n is Label:
			n.add_theme_font_size_override("font_size",maxi(12,roundi(_base(n,17)*.87)))
		elif n is Button:
			n.add_theme_font_size_override("font_size",15)
			n.custom_minimum_size.y=36
			n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			_shape(n,7,7)
			var rest:=n.get_theme_stylebox("normal") as StyleBoxFlat
			if rest and n.has_theme_stylebox_override("normal"):
				var over:=rest.duplicate() as StyleBoxFlat
				over.bg_color=rest.bg_color.lerp(Color.WHITE,.12)
				over.bg_color.a=maxf(rest.bg_color.a,.15)
				n.add_theme_stylebox_override("hover",over)
				var focus:=StyleBoxFlat.new()
				focus.draw_center=false
				focus.border_color=Color("#8fd3ff")
				focus.set_border_width_all(2)
				focus.set_corner_radius_all(7)
				n.add_theme_stylebox_override("focus",focus)
		elif n is Slider:
			slider(n,16,4)
			if n is HSlider: n.custom_minimum_size.y=26
