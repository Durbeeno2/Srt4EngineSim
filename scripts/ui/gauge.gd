## Round dial gauge drawn entirely with _draw() (no image assets): arc track, redline zone,
## ticks and numbers, needle, label and value text. set_value() smooths the needle towards v.
class_name Gauge
extends Control

@export var gauge_min := 0.0
@export var gauge_max := 100.0
## Fraction of the range where the redline zone starts (1.0 = no redline).
@export var red_from := 1.0
@export var label := "GAUGE"
@export var unit := ""
## Number of label steps around the dial.
@export var ticks := 9
## Dial numbers are shown divided by this (1000 for "x1000 rpm" style faces).
@export var label_div := 1.0

const SWEEP_DEG := 270.0
const START_DEG := 135.0                 # dial angle 0 = +X axis, y down (Godot screen space)
const COL_BG := Color(0.06, 0.07, 0.09, 0.82)
const COL_TRACK := Color(1, 1, 1, 0.14)
const COL_TEXT := Color(0.82, 0.85, 0.88)
const COL_DIM := Color(0.55, 0.58, 0.62)
const COL_RED := Color(1.0, 0.55, 0.15)
const COL_ACCENT := Color(1.0, 0.55, 0.15)

## Face types follow the relative geometry of the supplied Neon cluster photo.
enum Face { POD, SPEED, TACH, COOLANT, FUEL }
var face := Face.POD
const BADGE := [
		[-42,0, -38,-4, -21,-4, -24,-2, -35,-2, -28,0, -26,1, -30,4, -46,4, -43,2, -32,2],
		[-26,4, -18,-4, -3,-4, -2,-2, -6,1, -11,1, -7,7, -18,0, -9,-1, -8,-2, -16,-2, -22,4],
		[0,-4, 19,-4, 16,-2, 10,-2, 4,4, -1,4, 5,-2, -2,-2],
		[17,-1, 25,-1, 23,1, 15,1], [25,2, 39,-4, 44,-4, 38,4, 33,4, 34,2],
	]
const DIAL_FONT := preload("res://assets/fonts/ChakraPetch-BoldItalic.ttf")
var _heavy := FontVariation.new()
var _trip_miles := 0.0

var show_readout := true
var markings := []

var target := 0.0
var shown := 0.0
var _needle: Control


func set_value(v: float) -> void:
	target = v


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heavy.base_font = DIAL_FONT
	_heavy.variation_embolden = 0.85
	# Keep the stock face on the canvas. Only the needle needs to move.
	_needle = Control.new()
	_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_needle)
	_needle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_needle.draw.connect(_draw_needle)


func set_trip_miles(miles: float) -> void:
	if floori(miles * 10) != floori(_trip_miles * 10):
		queue_redraw()
	_trip_miles = miles


func _process(delta: float) -> void:
	if shown == target: return
	shown = lerpf(shown, target, minf(delta * 10.0, 1.0))
	if absf(shown - target) < maxf(gauge_max - gauge_min, 1.0) * 0.00005:
		shown = target
	if face == Face.POD:
		queue_redraw()
	else:
		_needle.queue_redraw()


func _t_angle(frac: float) -> float:
	# fraction 0..1 of the sweep -> screen angle (radians), clockwise from lower-left
	return deg_to_rad(START_DEG + SWEEP_DEG * clampf(frac, 0.0, 1.0))


func _t_point(centre: Vector2, radius: float, frac: float) -> Vector2:
	var a := _t_angle(frac)
	return centre + Vector2(cos(a), sin(a)) * radius


func _draw() -> void:
	if face != Face.POD:
		_draw_cluster_face()
		return
	var w := size.x
	var h := size.y
	var dial := minf(w, h * 0.86) * (0.82 if ticks == 2 else 1.0)
	var centre := Vector2(w * 0.5, h * 0.44)
	# Drawn at 150 pixels across, then scaled with the pod.
	var k := dial / 150.0
	var r := dial * 0.5 - 6.0 * k
	var span := gauge_max - gauge_min
	if span <= 0.0:
		span = 1.0

	# dial backing
	var ink := COL_TEXT
	draw_circle(centre, r + 7 * k, Color(0.21, 0.23, 0.26), true, -1.0, true)
	draw_circle(centre, r + 3 * k, COL_BG, true, -1.0, true)
	# track
	draw_arc(centre, r, _t_angle(0.0), _t_angle(1.0), 48, COL_TRACK, 7.0 * k)
	# redline zone
	if red_from < 1.0:
		draw_arc(centre, r, _t_angle(red_from), _t_angle(1.0), 24, COL_RED, 7.0 * k)

	# ticks and numbers
	var font := get_theme_default_font()
	var font_size := maxf(8.0, dial * 0.075)
	for i in ticks + 1:
		var frac := float(i) / float(ticks)
		var major := true
		var a := _t_angle(frac)
		var dir := Vector2(cos(a), sin(a))
		var in_col: Color = COL_RED if frac >= red_from else ink
		draw_line(centre + dir * (r - 4.0 * k), centre + dir * (r - 14.0 * k), in_col, (2.5 if major else 1.5) * k, true)
		# minor ticks between majors
		if i < ticks:
			var am := _t_angle(frac + 0.5 / float(ticks))
			var dm := Vector2(cos(am), sin(am))
			draw_line(centre + dm * (r - 4.0 * k), centre + dm * (r - 9.0 * k), COL_DIM, k, true)
		var val := gauge_min + span * frac
		var txt: String = markings[i] if i < markings.size() else str(roundi(val / label_div))
		var pos := centre + dir * (r - 24.0 * k)
		draw_string(font, pos - Vector2(_text_w(font, txt, font_size) * 0.5, -font_size * 0.35), txt,
			HORIZONTAL_ALIGNMENT_CENTER, -1.0, font_size, ink)

	# needle
	var frac := clampf((shown - gauge_min) / span, 0.0, 1.0)
	var a := _t_angle(frac)
	var tip := centre + Vector2(cos(a), sin(a)) * (r - 10.0 * k)
	draw_line(centre, tip, Color(0.92, 0.23, 0.12), 3.5 * k, true)
	draw_circle(centre, 6.0 * k, Color(0.2, 0.22, 0.25), true, -1.0, true)
	draw_circle(centre, 3.0 * k, COL_ACCENT, true, -1.0, true)

	# label and value (value turns red inside the redline zone)
	var in_red := shown >= gauge_min + span * red_from
	var value_txt := _fmt(shown) if show_readout else ""
	if unit != "":
		value_txt += " " + unit
	var f_size := maxf(12.0, dial * 0.14)
	draw_string(font, Vector2(w * 0.5, h * 0.80) - Vector2(_text_w(font, value_txt, f_size) * 0.5, 0),
		value_txt, HORIZONTAL_ALIGNMENT_CENTER, w, f_size, COL_ACCENT if in_red else COL_TEXT)
	var l_size := maxf(9.0, dial * 0.09)
	draw_string(font, Vector2(0, h * 0.96), label.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, w, l_size, COL_DIM)


## Stock US 160 MPH faces. Layout measured against the installed 2004
## AutoHunter cluster and a loose factory cluster, relative to the bezel radius.
func _draw_cluster_face() -> void:
	var r := minf(size.x, size.y) * 0.5 - 3.0
	if r < 8.0:
		return
	var c := size * 0.5
	var ink := Color("#24252b")
	var compact := face in [Face.COOLANT, Face.FUEL]
	var speed := face == Face.SPEED
	var red := Color("#e0301b")
	draw_circle(c, r + 2.0, Color("#13151a"), true, -1, true)
	draw_circle(c, r, Color("#96989b"), true, -1, true)
	draw_circle(c, r * 0.977, Color("#e2e2df"), true, -1, true)
	draw_arc(c, r * 0.952, 0, TAU, 96, Color("#999998"), r * 0.018, true)
	var pivot := c + Vector2.RIGHT * r * 0.43 if compact else c
	var start := 152.0 if compact else 154.0
	var sweep := 56.0 if compact else 232.0
	var count := 2 if compact else 8
	var divisions := 4 if speed else 2
	if face == Face.TACH:
		var sector := deg_to_rad(start + sweep * red_from)
		# One canvas batch for the entire printed redline stipple.
		var dots := PackedVector2Array()
		var indices := PackedInt32Array()
		const SIDES := 12
		for row in range(-12, 12):
			for col in range(5, 23):
				var dot := Vector2(col, row) * 0.036
				if dot.length() < 0.825 and dot.angle() >= sector - TAU and dot.angle() <= 0.41:
					var origin := dots.size()
					dots.append(c+dot*r)
					for k in SIDES:
						dots.append(c+(dot+Vector2.from_angle(TAU*k/SIDES)*0.006)*r)
						indices.append(origin)
						indices.append(origin+1+k)
						indices.append(origin+1+(k+1)%SIDES)
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,dots,PackedColorArray([Color("#926769")]))
		draw_arc(c, r * 0.82, sector, deg_to_rad(start + sweep), 32, red.darkened(0.25), r * 0.032, true)
	if not compact:
		draw_arc(c, r * 0.85, deg_to_rad(start), deg_to_rad(start + sweep), 80, Color("#67676c"), r * 0.009, true)
	for i in count * divisions + 1:
		var dir := Vector2.from_angle(deg_to_rad(start + sweep * i / (count * divisions)))
		var major := i % divisions == 0
		var outer := pivot + dir * r * (1.19 if compact else 0.953)
		draw_line(outer, outer - dir * r * (0.135 if major else 0.075), ink, r * (0.026 if major else 0.012), true)
		if compact and ((i == 0 and face == Face.FUEL) or (i == 4 and face == Face.COOLANT)):
			draw_line(outer, outer - dir * r * 0.12, red, r * 0.052, true)
	for i in count + 1:
		var t := float(i) / count
		var dir := Vector2.from_angle(deg_to_rad(start + sweep * t))
		if compact:
			var width := 0.47 if face == Face.COOLANT and i == 1 else 0.32
			_face_text(pivot + dir * r * 0.79, markings[i], r * width, r * 0.118, ink)
		elif speed:
			# Three-digit labels move inward at the right edge to clear the ticks.
			var label_pos := [Vector2(-0.64, 0.30), Vector2(-0.69, 0), Vector2(-0.59, -0.35),
				Vector2(-0.36, -0.60), Vector2(0, -0.716), Vector2(0.33, -0.60),
				Vector2(0.55, -0.36), Vector2(0.64, 0), Vector2(0.605, 0.29)]
			var text := str(i * 20)
			var width := 0.109 * text.length() - (0.035 if i >= 5 else 0.0)
			_face_text(c + label_pos[i] * r, text, width * r, 0.098 * r, ink, true)
		else:
			_face_text(c + dir * r * 0.702, str(i), r * (0.065 if i == 1 else 0.105), r * 0.103, ink, true)
	if compact:
		_draw_small_symbol(c + Vector2(0.18, -0.65) * r, r, ink)
	else:
		var window := PackedVector2Array()
		for i in 33:
			var angle := lerpf(0.63, PI - 0.63, i / 32.0)
			window.append(c + Vector2.from_angle(angle) * r * 0.856)
		draw_colored_polygon(window, Color("#222429"))
		if speed:
			var km_positions := [Vector2(-0.46, -0.08), Vector2(-0.34, -0.37),
				Vector2(-0.085, -0.54), Vector2(0.25, -0.45), Vector2(0.34, -0.21), Vector2(0.37, 0.125)]
			for k in range(1, 7):
				var angle := deg_to_rad(start + sweep * k * 40.0 / 1.609344 / gauge_max)
				var dir := Vector2.from_angle(angle)
				draw_circle(c + dir * r * 0.405, r * 0.011, ink)
				var metric := str(k * 40)
				_face_text(c + km_positions[k - 1] * r, metric,
					metric.length() * r * 0.062, 0.058 * r, ink.lightened(0.18))
			_draw_trip_digits(Rect2(c + Vector2(-0.39, 0.62) * r, Vector2(0.78, 0.17) * r))
		else:
			_draw_badge(c + Vector2(0, -0.377) * r, r, ink)
		_face_text(c + Vector2(-0.085, 0.341) * r, "km/h" if speed else "x1000", r * 0.23, r * 0.06, ink)
		_face_text(c + Vector2(0.234, 0.31) * r, "MPH" if speed else "RPM", r * 0.32, r * 0.096, ink, true)
		var caption := "performance vehicle operations" if speed else "premium unleaded fuel only"
		_face_text(c + Vector2(0, 0.455) * r, caption, r * (1.23 if speed else 1.07), r * 0.047, ink)


func _draw_needle() -> void:
	if face == Face.POD: return
	var r := minf(size.x, size.y) * 0.5 - 3.0
	if r < 8.0: return
	var compact := face in [Face.COOLANT, Face.FUEL]
	var pivot := size * 0.5 + Vector2.RIGHT * r * (0.43 if compact else 0.0)
	var red := Color("#e0301b")
	var start := 152.0 if compact else 154.0
	var sweep := 56.0 if compact else 232.0
	var fraction := clampf(inverse_lerp(gauge_min, gauge_max, shown), 0.0, 1.0)
	var direction := Vector2.from_angle(deg_to_rad(start + sweep * fraction))
	var tip := pivot + direction * r * (1.23 if compact else 0.94)
	_needle.draw_circle(pivot + Vector2.ONE, r * (0.255 if compact else 0.18), Color("#737679"), true, -1, true)
	_needle.draw_circle(pivot, r * (0.244 if compact else 0.174), Color("#c6c9ca"), true, -1, true)
	var base := pivot + direction * r * 0.16
	var half := direction.orthogonal() * r * (0.045 if compact else 0.032)
	_needle.draw_colored_polygon(PackedVector2Array([base - half, tip - half * 0.36, tip + half * 0.36, base + half]), red)
	_needle.draw_circle(base, half.length(), red, true, -1, true)


func _face_text(at: Vector2, txt: String, width: float, height: float, ink: Color, heavy := false) -> void:
	var font: Font = _heavy if heavy else DIAL_FONT
	# Rasterize close to the final size so small print survives texture filtering.
	var em := maxi(14, roundi(height / 0.69))
	var advance := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, em).x
	draw_set_transform(at, 0.0, Vector2(width / advance, height / (em * 0.69)))
	draw_string(font, Vector2(-advance * 0.5, em * 0.345), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, em, ink)
	draw_set_transform(Vector2.ZERO)


## Low, forward-swept strokes and the long leg on the R from the tach photograph.
func _draw_badge(at: Vector2, radius: float, ink: Color) -> void:
	draw_set_transform(at, 0, Vector2(0.0076, 0.0095) * radius)
	for stroke in BADGE:
		var polygon := PackedVector2Array()
		for j in range(0, stroke.size(), 2):
			polygon.append(Vector2(stroke[j], stroke[j + 1]))
		draw_colored_polygon(polygon, ink)
	draw_colored_polygon(PackedVector2Array([Vector2(32, 0.5), Vector2(38, -2), Vector2(36, 0.5)]), Color("#e2e2df"))
	draw_set_transform(Vector2.ZERO)


func _draw_small_symbol(at: Vector2, r: float, ink: Color) -> void:
	draw_set_transform(at, 0, Vector2.ONE * r)
	if face == Face.COOLANT:
		draw_line(Vector2(0, -0.12), Vector2(0, 0.02), ink, 0.029, true)
		draw_circle(Vector2(0, 0.02), 0.036, ink)
		for y in [-0.09, -0.05, -0.01]:
			draw_line(Vector2(0, y), Vector2(0.06, y), ink, 0.015, true)
		for y in [0.07, 0.11]:
			draw_polyline(PackedVector2Array([Vector2(-0.13,y), Vector2(-0.06,y-0.02), Vector2(0,y),
				Vector2(0.06,y-0.02), Vector2(0.13,y)]), ink, 0.018, true)
	else:
		draw_rect(Rect2(-0.09,-0.11,0.14,0.22), ink)
		draw_rect(Rect2(-0.07,-0.09,0.10,0.07), Color("#e2e2df"))
		draw_polyline(PackedVector2Array([Vector2(0.04,0), Vector2(0.08,0.08), Vector2(0.11,0.06),
			Vector2(0.11,-0.05), Vector2(0.07,-0.10)]), ink, 0.022, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0.16,-0.04),Vector2(0.26,0),Vector2(0.16,0.04)]), ink)
	draw_set_transform(Vector2.ZERO)


## Seven segments in top, upper right, lower right, bottom, lower left, upper left, middle order.
const SEGMENT_MASKS := [63, 6, 91, 79, 102, 109, 125, 7, 127, 111]
const SEGMENTS := [
	[Vector2(0.15, 0.06), Vector2(0.85, 0.06)], [Vector2(0.93, 0.13), Vector2(0.93, 0.43)],
	[Vector2(0.93, 0.56), Vector2(0.93, 0.86)], [Vector2(0.15, 0.93), Vector2(0.85, 0.93)],
	[Vector2(0.07, 0.56), Vector2(0.07, 0.86)], [Vector2(0.07, 0.13), Vector2(0.07, 0.43)],
	[Vector2(0.15, 0.50), Vector2(0.85, 0.50)],
]


func _draw_trip_digits(display: Rect2) -> void:
	var digits := "%05d" % (floori(_trip_miles * 10.0) % 100000)
	var height := display.size.y * 0.67
	var glyph := Vector2(height * 0.52, height)
	var step := glyph.x * 1.45
	var origin := display.get_center() - Vector2(step * 2.2 + glyph.x * 0.5, height * 0.5)
	var lit := Color("#a5be9a")
	var lit_lines := PackedVector2Array()
	var dim_lines := PackedVector2Array()
	for i in digits.length():
		var offset := origin + Vector2(step * (i + (0.36 if i == 4 else 0.0)), 0)
		var mask: int = SEGMENT_MASKS[digits[i].to_int()]
		for j in SEGMENTS.size():
			var ends: Array = SEGMENTS[j]
			var on := (mask & (1 << j)) != 0
			var lines := lit_lines if on else dim_lines
			lines.append(offset + ends[0] * glyph)
			lines.append(offset + ends[1] * glyph)
	var width := maxf(0.7, height * 0.102)
	if not dim_lines.is_empty(): draw_multiline(dim_lines,Color("#314034"),width,true)
	if not lit_lines.is_empty(): draw_multiline(lit_lines,lit,width,true)
	draw_circle(origin + Vector2(step * 3.98, height * 0.93), maxf(0.5, height * 0.07), lit, true, -1, true)


func _fmt(v: float) -> String:
	if absf(v) >= 100.0:
		return str(int(round(v)))
	elif absf(v) >= 10.0:
		return "%.0f" % v
	else:
		return "%.1f" % v


func _text_w(font: Font, txt: String, sz: float) -> float:
	return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz).x
