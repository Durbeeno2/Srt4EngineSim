## Shared instrument art for boot and the interactive ignition screen.
extends Control

const WHITE := Color("#eef5ff")
const RED := Color("#ff4429")
const DIAL := preload("res://scripts/ui/gauge.gd")
const TYPE := DIAL.DIAL_FONT
const BUTTON_SIZE := Vector2(496,116)
var loading := false
var lit := false
var pressed := false
var sweep := 0.0:
	set(value):
		sweep = value
		queue_redraw()


func _ink(s: String, y: float, em: int, tracking: float, color: Color, x := 0.0) -> void:
	var w := tracking*(s.length()-1)
	for c in s:
		w += TYPE.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,em).x
	x -= w*0.5
	for c in s:
		draw_string(TYPE, Vector2(x,y+0.34*em),c,HORIZONTAL_ALIGNMENT_LEFT,-1,em,color)
		x += TYPE.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,em).x+tracking


func _bezel(w: float,h: float,cut: float,y: float,top: Color,bottom: Color) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for p in [Vector2(-w+cut,-h),Vector2(w-cut,-h),Vector2(w,-h+cut),Vector2(w,h-cut),
			Vector2(w-cut,h),Vector2(-w+cut,h),Vector2(-w,h-cut),Vector2(-w,-h+cut)]:
		points.append(Vector2(p.x-p.y*0.16,p.y+y))
		colors.append(top.lerp(bottom,(p.y/h+1.0)*0.5))
	draw_polygon(points,colors)


func _badge() -> void:
	var unit := 6.25
	for layer in 3:
		for i in DIAL.BADGE.size():
			var stroke: Array = DIAL.BADGE[i]
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			var top := WHITE if i<3 else Color("#ff8466")
			var bottom := Color("#a2b0c4") if i<3 else Color("#ed1b09")
			for j in range(0,stroke.size(),2):
				var y := float(stroke[j+1])
				points.append(Vector2((stroke[j]+1)*unit,-211+y*9.6+[8,4,0][layer]))
				colors.append([Color("#050913"),Color("#586372") if i<3 else Color("#871910"),top.lerp(bottom,clampf((y+4)/8,0,1))][layer])
			draw_polygon(points,colors)
	draw_colored_polygon(PackedVector2Array([Vector2(33*unit,-206.2),Vector2(39*unit,-230.2),Vector2(37*unit,-206.2)]),Color("#251e28"))
	_ink("ENGINE SIMULATOR",-103,41,10,WHITE)


func _button() -> void:
	var y := 4.0 if pressed else 0.0
	for i in range(9,0,-1):
		_bezel(245+i*4,55+i*4,21+i,4,Color(1,0.13,0.03,0.013),Color(1,0.09,0.01,0.023))
	_bezel(253,63,20,5,Color("#121825"),Color("#04060b"))
	_bezel(251,61,20,0,Color("#f2f6ff") if lit else Color("#acbac9"),Color("#596578"))
	_bezel(248,58,19,0,Color("#111523"),Color("#220b10"))
	_bezel(241,51,16,y,Color("#ffb18f"),Color("#ff4528"))
	_bezel(239,49,15,y,Color("#fc4b29") if lit else Color("#e8391e"),Color("#991409") if not pressed else Color("#681307"))
	draw_line(Vector2(-130,-27+y),Vector2(-138,27+y),Color(1,0.75,0.7,0.47),2,true)
	draw_arc(Vector2(-183,y+2),21,-PI*0.34,PI*1.34,64,Color.WHITE,5,true)
	draw_line(Vector2(-183,y-25),Vector2(-183,y+1),Color.WHITE,5,true)
	_ink("START ENGINE",y,43,3,Color.WHITE,48)


func _draw() -> void:
	draw_set_transform(size*0.5,0.0,Vector2.ONE*minf(size.y/1080.0,size.x/1160.0))
	# The dial brackets the wordmark, with the tick sweep tied to the reveal.
	var lo := deg_to_rad(151)
	var hi := deg_to_rad(389)
	draw_arc(Vector2.ZERO,464,lo,hi,200,Color(0.73,0.81,0.91,0.32),2,true)
	draw_arc(Vector2.ZERO,472,lo,hi,200,Color(0.73,0.81,0.91,0.15),1.5,true)
	for i in 81:
		var radial := Vector2.from_angle(lerpf(lo,hi,i/80.0))
		var major := i%10==0
		var ink := RED if i>=62 else Color(0.82,0.9,1.0,0.77 if major else 0.43)
		if sweep>0 and i<=sweep*80: ink=Color("#ff6435")
		draw_line(radial*454,radial*(424 if major else (434 if i%5==0 else 442)),ink,5 if major else 2,true)
		if major:
			_ink(str(i/10),radial.y*393,30,0,ink,radial.x*393)
	draw_arc(Vector2.ZERO,464,lerpf(lo,hi,0.775),hi,50,RED,6,true)
	if sweep>0:
		draw_arc(Vector2.ZERO,464,lo,lerpf(lo,hi,sweep),150,Color("#ff6532"),6,true)
	_badge()
	if loading:
		_ink("LOADING",0,25,6,Color("#f8b093"))
	else:
		_button()
	_ink("2.4L   DOHC   TURBO",148,25,4,Color("#bfcada"))
	var preview:=int(ProjectSettings.get_setting("application/config/service_preview",0))
	if preview>0:
		_ink("PREVIEW %d" % preview,215,30,4,Color("#ffb177"))
	for side in [-1,1]:
		draw_line(Vector2(side*166,148),Vector2(side*246,148),Color(0.71,0.81,0.94,0.32),2)
	draw_set_transform(Vector2.ZERO)
