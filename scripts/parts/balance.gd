## 2005 SRT-4 FSM Fig. 145 and Chrysler 2.4L Figs. 45-49.
## EPG C6194S sprockets and Mopar 4621996 chain. End profiles use (-Z, Y).
## Carrier dimensions are scaled to the model's bearing stations and sump.
extends RefCounted

const MM := MeshKit.MM
const GEAR_X := -162.0
const DRIVE_X := -179.0
const SHAFT_Y := -119.0
const HALF_SPACING := 29.0
const LOWER := Vector2(-HALF_SPACING, SHAFT_Y)
const LINKS := 60
const UPPER_TEETH := 36
const LOWER_TEETH := 18
const SHAFT_GEAR_TEETH := 30

# Solve the open chain's pitch line from the shaft centres, tooth counts and
# total link count. Both straight runs meet the pitch circles tangentially.
var pitch := 7.5
var upper_radius: float
var lower_radius: float
var start_angle: float
var end_angle: float
var upper_arc: float
var lower_arc: float
var span: float
var links: MultiMesh


func _init() -> void:
	var distance := LOWER.length()
	for iteration in 18:
		upper_radius = pitch * UPPER_TEETH / TAU
		lower_radius = pitch * LOWER_TEETH / TAU
		var tangent := acos((upper_radius - lower_radius) / distance)
		start_angle = LOWER.angle() + tangent
		end_angle = LOWER.angle() - tangent
		upper_arc = upper_radius * (TAU - 2 * tangent)
		lower_arc = lower_radius * 2 * tangent
		span = distance * sin(tangent)
		pitch = (upper_arc + lower_arc + 2 * span) / LINKS


func chain_point(distance: float) -> Vector2:
	var s := fposmod(distance, LINKS * pitch)
	if s < upper_arc:
		return Vector2.from_angle(start_angle + s / upper_radius) * upper_radius
	s -= upper_arc
	if s < span:
		var normal := Vector2.from_angle(end_angle)
		return (normal * upper_radius).lerp(LOWER + normal * lower_radius, s / span)
	s -= span
	if s < lower_arc:
		return LOWER + Vector2.from_angle(end_angle + s / lower_radius) * lower_radius
	var normal := Vector2.from_angle(start_angle)
	return (LOWER + normal * lower_radius).lerp(normal * upper_radius, (s - lower_arc) / span)


static func _axial(mesh: Mesh, x: float, y: float, z: float) -> Array:
	return [mesh, Transform3D(RotatingParts.yz_plane(), Vector3(x, y, z) * MM)]


static func _round(radius: float, width: float, x: float, y: float, z: float, sides := 32) -> Array:
	return [MeshKit.lathe(RotatingParts._cyl_profile(radius, width), sides),
		Transform3D(RotatingParts.y_to_x(), Vector3(x, y, z) * MM)]


static func _ring(outer: float, inner: float, width: float, x: float, y: float, z: float) -> Array:
	return _axial(MeshKit.frame_plate(MeshKit.circle(outer, Vector2.ZERO, 40),
		MeshKit.circle(inner, Vector2.ZERO, 40), width), x, y, z)


## Two machined bearing pairs, open top, stiffening rails, drain holes and
## integral bolt towers. Both mounting pairs sit on bedplate bearing webs.
static func carrier() -> ArrayMesh:
	var parts := []
	var floor_shape := MeshKit.rounded_rect(108, 98, 10, 9)
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var panel := MeshKit.frame_plate(floor_shape, MeshKit.circle(5, Vector2.ZERO, floor_shape.size()), 5)
	for x in [-91.0, 17.0]:
		parts.append([panel, Transform3D(flat, Vector3(x, SHAFT_Y - 29, 0) * MM)])
	for x in [-146.0, 68.0]:
		parts.append([MeshKit.box(Vector3(12, 24, 17), Vector3(x, SHAFT_Y - 8, 0)), Transform3D.IDENTITY])
	for side in [-1.0, 1.0]:
		var z: float = side * HALF_SPACING
		for x in [-146.0, 68.0]:
			parts.append(_ring(26.5, 15.2, 13.0, x, SHAFT_Y, z))
			parts.append(_ring(23.5, 15.2, 16.0, x, SHAFT_Y, z))
		var edge: float = side * 54
		# Tie the carrier ears together outside the crank envelope.
		# Taper toward the centre pair to pass inboard of the dipstick.
		var tie := PackedVector3Array([Vector3(-188,-83,side*73),
			Vector3(-76,-83,side*70),Vector3(-6,-83,side*68)])
		parts.append([MeshKit.sweep(tie,3.5,3.5,4,12),Transform3D.IDENTITY])
		var rail := PackedVector3Array([Vector3(-152, -116, edge), Vector3(-138, -126, edge),
			Vector3(-104, -129, edge), Vector3(34, -129, edge), Vector3(73, -110, edge)])
		parts.append([MeshKit.sweep(rail, 3.5, 4, 3.0, 12), Transform3D.IDENTITY])
		var wall := PackedVector2Array([Vector2(-150,-113), Vector2(-132,-125), Vector2(-89,-126),
			Vector2(30,-126), Vector2(70,-107), Vector2(70,-139), Vector2(59,-150), Vector2(-142,-150)])
		parts.append([MeshKit.extrude(wall, 5), Transform3D(Basis(), Vector3(0,0,edge) * MM)])
		parts.append([MeshKit.box(Vector3(203, 6, 10), Vector3(-38,-147,side * 49)), Transform3D.IDENTITY])
	# PL 9-165 Fig. 149. Four carrier bolts outside the main bearing row.
	for p in BlockHead.CARRIER_SEATS:
		var side := signf(p.y)
		var base := -132.0 if p.x < 0 else -110.0
		var top := BlockHead.MAIN_SEAT_Y
		var tower := PackedVector2Array([Vector2(5.3,base),Vector2(10.5,base),Vector2(9,base + 10),
			Vector2(8.6,-63),Vector2(9.8,-61),Vector2(9.8,top),Vector2(5.3,top),Vector2(5.3,base)])
		parts.append([MeshKit.lathe(tower,24,false), Transform3D(Basis(), Vector3(p.x,0,p.y) * MM)])
		var foot := Vector3(-145 if p.x<0 else 0,-124,side * 53)
		var brace := PackedVector3Array([Vector3(p.x+7 if p.x<0 else p.x,base+12,p.y-side*6),
			Vector3(foot.x,-105,p.y-side*7),foot])
		parts.append([MeshKit.sweep(brace,4,5,3,12),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


static func mounts() -> ArrayMesh:
	var parts := []
	for p in BlockHead.CARRIER_SEATS:
		var base := -132.0 if p.x < 0 else -110.0
		var pos := Vector3(p.x,base,p.y) * MM
		var h := BlockHead.MAIN_SEAT_Y - base
		parts.append([MeshKit.lathe(PackedVector2Array([Vector2(0,-3), Vector2(9,-3),
			Vector2(9,0), Vector2(5,0), Vector2(5,h), Vector2(0,h)]), 24,false),
			Transform3D(Basis(),pos)])
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(8.65,6),6,false),
			Transform3D(Basis(),pos + Vector3.DOWN * 6 * MM)])
	return MeshKit.merge(parts)


## The short-hub gear drives the long-hub gear. Opposite helix angles and
## half a tooth of offset keep teeth interleaved with both keys up at TDC.
static func _teeth(radius: float, teeth: int, bore: float, width: float, phase: float, twist: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var front_bore := PackedVector3Array()
	var back_bore := PackedVector3Array()
	for i in teeth:
		for f in [0.0, 0.22, 0.36, 0.64, 0.78]:
			var a: float = phase + TAU * (i + f) / teeth
			var r := radius + (1.65 if f == 0.36 or f == 0.64 else -1.75)
			var p := Vector3(0,sin(a),-cos(a))
			var q := p.rotated(Vector3.RIGHT,twist)
			var half := Vector3.RIGHT * (width * 0.5)
			front.append(p * r - half)
			back.append(q * r + half)
			front_bore.append(p * bore - half)
			back_bore.append(q * bore + half)
	BlockHead._strip(st, front, back)
	BlockHead._strip(st, back, back_bore)
	BlockHead._strip(st, back_bore, front_bore)
	BlockHead._strip(st, front_bore, front)
	return MeshKit._finish(st)


static func shaft_gear(driven: bool) -> ArrayMesh:
	var twist := 0.14 if driven else -0.14
	var phase := (0.0 if driven else PI / SHAFT_GEAR_TEETH) - twist * 0.5
	var gear := _teeth(HALF_SPACING, SHAFT_GEAR_TEETH, 10.0, 12, phase, twist)
	var hub_width := 16.0 if driven else 21.0
	return MeshKit.merge([[gear, Transform3D.IDENTITY], _ring(15,9,hub_width,8 - hub_width * 0.5,0,0)])


static func shaft(driven: bool) -> ArrayMesh:
	var start := -23.0 if driven else -14.0
	var shaft_body := MeshKit.lathe(PackedVector2Array([Vector2(0,start),Vector2(9,start),
		Vector2(9,7),Vector2(15,8),Vector2(15,24),Vector2(10,26),Vector2(10,218),
		Vector2(15,220),Vector2(15,237),Vector2(0,237)]), 40)
	var parts := [[shaft_body, Transform3D(RotatingParts.y_to_x(), Vector3.ZERO)]]
	var sector := MeshKit.circle(22.5, Vector2.ZERO, 26, PI + 0.08, TAU - 0.08)
	sector.append_array(PackedVector2Array([Vector2(9,4),Vector2(-9,4)]))
	for x in [68.0, 174.0]:
		parts.append(_axial(MeshKit.extrude(sector, 80), x, 0, 0))
		for offset in [-40.0,40.0]:
			parts.append(_round(13, 3, x + offset, 0, 0))
	parts.append([MeshKit.box(Vector3(12, 4, 4), Vector3(0, 9, 0)), Transform3D.IDENTITY])
	return MeshKit.merge(parts)


func sprocket(driven: bool) -> ArrayMesh:
	var phase := start_angle
	if driven:
		phase = end_angle - (upper_arc + span) / lower_radius
		return MeshKit.merge([[_teeth(lower_radius, LOWER_TEETH, 9, 6, phase, 0), Transform3D.IDENTITY],
			_round(11, 2, -4, 0, 0), _round(7, 5, -7, 0, 0, 6)])
	return _teeth(upper_radius, UPPER_TEETH, 30.0, 6, phase, 0)


## Separate shallow rear cover, front gear case and stamped access cover.
static func cover(rear: bool) -> ArrayMesh:
	var parts := []
	var x := 78.0 if rear else -171.0
	var size := 25.0 if rear else 34.5
	var outline := MeshKit.rounded_rect(2 * (HALF_SPACING + size), size * 2, size - 4, 10)
	if rear:
		parts.append(_axial(MeshKit.extrude(outline, 5), x, SHAFT_Y, 0))
		parts.append(_axial(MeshKit.frame_plate(outline, MeshKit.rounded_rect(100, 42, 17, 10), 3), x + 3, SHAFT_Y, 0))
		for z in [-HALF_SPACING,HALF_SPACING]:
			parts.append(_round(19, 6, x + 4, SHAFT_Y, z))
	else:
		# Split the case face at the centre so the two hub bores stay open.
		for side in [-1, 1]:
			var z: float = side * HALF_SPACING
			var half := MeshKit.circle(size, Vector2.ZERO, 48)
			for i in half.size():
				half[i].x = side * minf(half[i].x * side, HALF_SPACING)
			var bore := MeshKit.circle(12.0 if z > 0 else 16.0, Vector2.ZERO, 48)
			parts.append(_axial(MeshKit.frame_plate(half, bore, 4), x, SHAFT_Y, z))
		# Open sidewalls bridge the gear pair without passing through the mesh point.
		var rim := MeshKit.frame_plate(outline, MeshKit.rounded_rect(121,63,27.5,10), 18)
		parts.append(_axial(rim, x + 9, SHAFT_Y, 0))
	for side in [-1,1]:
		for y in [-1,1]:
			var z: float = side * (HALF_SPACING + size * 0.59)
			var h: float = SHAFT_Y + y * size * 0.73
			parts.append(_round(6.0, 5, x, h, z))
			parts.append(_round(4.3, 4, x + (5 if rear else -5), h, z, 6))
	return MeshKit.merge(parts)


static func access_plate() -> ArrayMesh:
	var shape := MeshKit.rounded_rect(53, 46, 14, 8)
	var parts := [_axial(MeshKit.extrude(shape, 2), -175.5, SHAFT_Y, -HALF_SPACING)]
	parts.append(_axial(MeshKit.frame_plate(shape, MeshKit.rounded_rect(47,40,11,8), 3), -174, SHAFT_Y, -HALF_SPACING))
	parts.append(_round(15, 4, -178, SHAFT_Y, -HALF_SPACING))
	parts.append(_round(6, 5, -182, SHAFT_Y, -HALF_SPACING, 6))
	return MeshKit.merge(parts)


## Shoe contact faces follow the two tangents. The shorter shoe pivots near
## the gear case. The opposite span has a longer fixed rail.
func shoe(tensioner: bool, hardware: bool) -> ArrayMesh:
	var outward := Vector2.from_angle(end_angle if tensioner else start_angle)
	var upper := upper_radius * outward
	var lower := LOWER + lower_radius * outward
	var dir := (lower - upper).normalized()
	var start := 0.43 if tensioner else 0.21
	var finish := 0.87 if tensioner else 0.82
	var parts := []
	if hardware:
		for t in [start + 0.09,finish - 0.07]:
			var pos := upper.lerp(lower,t) + outward * 13
			parts.append(_round(7, 13, DRIVE_X, pos.y, -pos.x))
			# Backing ears join the rail studs to the gear case.
			var seat := Vector2(-54 if tensioner else 29, SHAFT_Y + 23)
			var ear := Geometry2D.convex_hull(MeshKit.circle(8, pos) + MeshKit.circle(9, seat))
			parts.append(_axial(MeshKit.extrude(ear, 4), -172, 0, 0))
			parts.append(_round(5, 4, DRIVE_X - 8, pos.y, -pos.x, 6))
	else:
		var a := upper.lerp(lower,start) + outward * 3.65
		var b := upper.lerp(lower,finish) + outward * 3.65
		var shape := PackedVector2Array([a - dir * 4 + outward * 4,a,b,b + dir * 4 + outward * 3,
			b + outward * 13,b - dir * 8 + outward * 19,a + dir * 6 + outward * 14])
		parts.append(_axial(MeshKit.extrude(shape, 11), DRIVE_X, 0, 0))
	return MeshKit.merge(parts)


## A single instanced draw call for the rollers and alternating side plates.
func chain_mesh() -> MultiMesh:
	var parts := [_round(1.7, 9, 0, 0, 0, 12), _round(2.05, 6.7, 0, 0, 0, 12)]
	var plate := MeshKit.extrude(MeshKit.rounded_rect(pitch + 5.4, 6.5, 3.2, 5), 0.95)
	for side in [-1,1]:
		parts.append(_axial(plate, side * 3.85, 0, -pitch * 0.5))
	links = MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	links.mesh = MeshKit.merge(parts)
	links.instance_count = LINKS
	return links


func update_chain(crank_radians: float) -> void:
	var advance := crank_radians * upper_radius
	var a := chain_point(advance)
	for i in LINKS:
		var b := chain_point(advance + (i + 1) * pitch)
		var origin := Vector3(DRIVE_X, a.y, -a.x) * MM
		var basis := Basis(Vector3.RIGHT, (b - a).angle())
		basis.x *= 1.32 if i % 2 == 0 else 1.0
		links.set_instance_transform(i, Transform3D(basis,origin))
		a = b
