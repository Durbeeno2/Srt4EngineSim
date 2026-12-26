## Fingers on a phone and a mouse on a computer need different sizes and
## wording. One widget tree serves both. Add `-- --touch` on a computer to
## see the phone layout, or `--touch-dp=800` for a tablet's short edge.
class_name InputProfile
extends RefCounted

const CONFIG := "user://desktop.cfg"
const PHONE_DP := 411.0     # short edge of a current phone, used by --touch
const MIN_DP := 360.0       # shortest edge the touch layout is drawn for
const SMALLEST := Vector2(1180,664)
const SIZES := [.8,.9,1.,1.15,1.3,1.5,1.75,2.]

static var _touch := -1
static var _short := PHONE_DP
static var _size := -1.


static func touch() -> bool:
	if _touch<0:
		_touch=int(OS.has_feature("mobile"))
		for flag in OS.get_cmdline_user_args():
			if flag.begins_with("--touch"): _touch=1
			if flag.begins_with("--touch-dp="): _short=clampf(float(flag.get_slice("=",1)),MIN_DP,1400.)
		if _touch==1 and not OS.has_feature("mobile"): Input.emulate_touch_from_mouse=true
	return _touch==1


## Canvas units in one density-independent pixel. Keeps a finger-sized
## target the same physical size on a phone and a tablet.
static func dp(view:Viewport) -> float:
	var canvas:=view.get_visible_rect().size
	var window:=Vector2(DisplayServer.window_get_size())
	if not OS.has_feature("mobile") or window.y<=0.: return canvas.y/_short
	var density:=maxf(DisplayServer.screen_get_dpi(),120)/160.
	return minf(density*canvas.y/window.y,canvas.y/MIN_DP)


## Screen area clear of camera cutouts and gesture edges, in canvas units.
static func safe_rect(view:Viewport) -> Rect2:
	var canvas:=view.get_visible_rect().size
	var full:=Rect2(Vector2.ZERO,canvas)
	if not OS.has_feature("mobile"): return full
	var area:=DisplayServer.get_display_safe_area()
	var window:=Vector2(DisplayServer.window_get_size())
	if not area.has_area() or window.x<=0. or window.y<=0.: return full
	var ratio:=canvas/window
	var clear:=full.intersection(Rect2(Vector2(area.position)*ratio,Vector2(area.size)*ratio))
	return clear if clear.has_area() else full


## Instructions are written for a touchscreen. A computer clicks.
static func say(text:String) -> String:
	if touch(): return text
	return text.replace("Tap","Click").replace("tap ","click ").replace("TAP","CLICK")


# ------------------------------------------------------------------ desktop
static func ui_size() -> float:
	if _size<0.:
		var file:=ConfigFile.new()
		_size=1.
		if file.load(CONFIG)==OK: _size=clampf(float(file.get_value("window","ui",1.)),SIZES[0],SIZES[-1])
	return _size


static func step_ui_size(window:Window,direction:int) -> void:
	var nearest:=0
	for i in SIZES.size():
		if absf(SIZES[i]-ui_size())<absf(SIZES[nearest]-ui_size()): nearest=i
	_size=SIZES[clampi(nearest+direction,0,SIZES.size()-1)]
	fit_canvas(window)
	remember(window)


## Draw the interface at its native pixel size. A larger window shows more
## of the engine instead of larger buttons.
static func fit_canvas(window:Window) -> void:
	if touch() or DisplayServer.get_name()=="headless": return
	var pixels:=Vector2(window.size)
	if pixels.x<64. or pixels.y<64.: return
	var density:=DisplayServer.screen_get_dpi(window.current_screen)/96. if OS.get_name()=="Windows" else DisplayServer.screen_get_scale(window.current_screen)
	var scale:=clampf(snappedf(density,.25),1.,4.)*ui_size()
	scale=clampf(scale,.5,minf(pixels.x/SMALLEST.x,pixels.y/SMALLEST.y))
	var base:=Vector2(window.content_scale_size)
	window.content_scale_factor=scale/minf(pixels.x/base.x,pixels.y/base.y)


## Restore the last window, or open at most of the desktop's work area. The
## wallpaper and a window that starts maximized or full screen stay as they are.
static func open_window(window:Window) -> void:
	if touch() or DisplayServer.get_name()=="headless" or window.is_embedded(): return
	window.min_size=Vector2i(960,560)
	window.size_changed.connect(fit_canvas.bind(window))
	if "--srt-wallpaper" in OS.get_cmdline_user_args() or window.mode!=Window.MODE_WINDOWED:
		fit_canvas(window)
		return
	var file:=ConfigFile.new()
	var screen:=DisplayServer.screen_get_usable_rect(window.current_screen)
	var saved:=file.load(CONFIG)==OK
	var size:Vector2i=file.get_value("window","size",Vector2i.ZERO) if saved else Vector2i.ZERO
	var mode:=int(file.get_value("window","mode",Window.MODE_WINDOWED)) if saved else Window.MODE_WINDOWED
	if size.x<window.min_size.x or size.y<window.min_size.y or size.x>screen.size.x or size.y>screen.size.y:
		size=Vector2i(Vector2(screen.size)*Vector2(.88,.86))
		size.x=mini(size.x,roundi(size.y*2.2))
	window.size=size.max(window.min_size)
	window.position=screen.position+(screen.size-window.size)/2
	if mode in [Window.MODE_MAXIMIZED,Window.MODE_FULLSCREEN]: window.mode=mode
	fit_canvas(window)


static func remember(window:Window) -> void:
	if touch() or DisplayServer.get_name()=="headless" or "--srt-wallpaper" in OS.get_cmdline_user_args(): return
	var file:=ConfigFile.new()
	file.load(CONFIG)
	file.set_value("window","ui",ui_size())
	file.set_value("window","mode",window.mode)
	if window.mode==Window.MODE_WINDOWED: file.set_value("window","size",window.size)
	file.save(CONFIG)


static func toggle_fullscreen(window:Window) -> void:
	if touch(): return
	var full:=window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	window.mode=Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
	remember(window)


# ------------------------------------------------------------------ dialogs
static func _plate(fill:Color,edge:Color,radius:float,inset:Vector2) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.border_color=edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(roundi(radius))
	box.content_margin_left=inset.x
	box.content_margin_right=inset.x
	box.content_margin_top=inset.y
	box.content_margin_bottom=inset.y
	return box


## Buttons as used across the app, for controls outside the HUD.
static func dress_button(b:Button,u:float,main:=false) -> void:
	var rest:=Color("#ff9c45") if main else Color("#1b2836")
	var ink:=Color("#191e26") if main else Color("#edf6ff")
	for row in [["normal",0.],["hover",.10],["pressed",.20]]:
		b.add_theme_stylebox_override(row[0],_plate(rest.lerp(Color.WHITE,row[1]),Color("#33475a") if not main else rest,9*u,Vector2(16,4)*u))
	var ring:=_plate(Color.TRANSPARENT,Color("#8fd3ff"),9*u,Vector2(16,4)*u)
	ring.draw_center=false
	ring.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",ring)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]: b.add_theme_color_override(state,ink)


static func dress_dialog(dialog:AcceptDialog,view:Viewport) -> void:
	var u:=dp(view) if touch() else 1.
	var type:=roundi((15. if touch() else 16.)*u)
	var title:=roundi((42. if touch() else 38.)*u)
	var look:=Theme.new()
	look.default_font_size=type
	var card:=_plate(Color("#111a24"),Color("#111a24"),0,Vector2(20,16)*u)
	card.content_margin_bottom=22*u
	look.set_stylebox("panel","AcceptDialog",card)
	for state in ["embedded_border","embedded_unfocused_border"]:
		var frame:=_plate(Color("#111a24"),Color("#33475a"),12*u,Vector2(4,4)*u)
		frame.set_expand_margin_all(1)
		frame.expand_margin_top=title
		frame.shadow_color=Color(0,0,0,.5)
		frame.shadow_size=roundi(18*u)
		look.set_stylebox(state,"Window",frame)
	look.set_constant("title_height","Window",title)
	look.set_font_size("title_font_size","Window",type)
	look.set_color("title_color","Window",Color("#ffb16a"))
	# Both choices have a button, so the corner mark is not needed.
	var blank:=ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8))
	for mark in ["close","close_pressed"]: look.set_icon(mark,"Window",blank)
	look.set_constant("buttons_min_width","AcceptDialog",roundi(120*u))
	look.set_constant("buttons_min_height","AcceptDialog",roundi((48. if touch() else 38.)*u))
	look.set_constant("buttons_separation","AcceptDialog",roundi(12*u))
	dialog.theme=look
	dialog.dialog_autowrap=true
	dialog.min_size=Vector2i(roundi((400. if touch() else 440.)*u),0)
	dress_button(dialog.get_ok_button(),u,true)
	if dialog is ConfirmationDialog: dress_button(dialog.get_cancel_button(),u)
