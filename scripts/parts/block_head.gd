## Static castings: cast-iron closed-deck block with split crankcase (bedplate), cylinder liners,
## aluminium head with pent-roof chambers and cam bearing caps, cam cover, timing cover, oil pan.
class_name BlockHead

const S = preload("res://scripts/engine_specs.gd")

const GENERATOR_UPPER := [Vector2(-178,207),Vector2(-128,199)]
const BLOCK_LEN := 4 * S.BORE_SPACING + 46.0          # 430
# Reserve the fitted rear plate between the end web and the T850 face.
# Face-to-face pack thickness inferred from the parts photos, in mm.
const REAR_PLATE_THICKNESS := 1.4
const REAR_PLATE_SEAT := REAR_PLATE_THICKNESS + .05
const SHIELD_SCREW := Vector2(-59,113) # (-Z,Y) on the upper end web
const BLOCK_W := 182.0                                  # Z width at the deck
const INLET_ELBOW := Vector3(-111,95,-132)
# Coolant hose datums are the ends of the rigid necks in build-frame mm.
static var INLET_DOWN := Vector3(-.04,-1,-.15).normalized()
static var INLET_END := INLET_ELBOW+INLET_DOWN*85
static var OUTLET_AXIS := Vector3(.64,-.06,-.766).normalized()
const OUTLET_END := Vector3(-180,341,-224)
# Small recovery tube in the filler, distinct from the large radiator outlet.
const RECOVERY_ROOT := Vector3(-249,385,-164)
const RECOVERY_LENGTH := 14.5
const INLET_STAY := Vector3(-108,149,-113)
const INLET_SEAT := Vector3(-183, 125, -123)            # block socket, pipe inserts along -X
const HEAD_TOP := S.DECK_HEIGHT + 0.71 + S.HEAD_HEIGHT                 # cam cover parting line
const PAN_BOTTOM := -205.0
const PICKUP_SEAT := Vector3(-196.8, -88, 13)
const BEDPLATE_BOTTOM := -60.7
# PL 9-148 Fig. 102, 2004 EDV pan photos 03-oil-pan/05–08. Bedplate
# scan gives the eight side and two rear hole stations. Positions at the
# timing end are fitted to the pump, not a factory dimensioned drawing.
const PAN_PATTERN := [
	Vector2(-201,108),Vector2(-144,116),Vector2(-48,116),Vector2(48,116),Vector2(144,116),
	Vector2(202,69),Vector2(202,-69),Vector2(144,-116),Vector2(48,-116),Vector2(-48,-116),
	Vector2(-144,-116),Vector2(-201,-108),Vector2(-236,-16),Vector2(-236,16)]
const PAN_DRAIN := Vector3(26,PAN_BOTTOM+23,99)
# Timing-end web and oil pump flange share the same drilling pattern (-Z,Y).
# PL 9-150 Fig.107 and 9-163 Fig.143. The two shared M8s hold the
# descending leg of the rear timing cover. The EDV pump alone lists three.
const OIL_PUMP_MOUNTS := [Vector2(9,61),Vector2(55,30),Vector2(84,-43)]
const REAR_SHARED := [Vector2(-84,11),Vector2(-93,-49)]
const REAR_SMALL := [Vector2(-60,346),Vector2(61,346),Vector2(30,189),Vector2(49,61)]
# PL 9-156 Fig.127 and refs/09-timing-cover/00,08,10. Stations fitted
# to the cam, crank and pump axes, in cover coordinates (-z,y).
const FRONT_UPPER := [Vector2(0,443),Vector2(-84,257),Vector2(98,316)]
const FRONT_LOWER := [Vector2(-62,133),Vector2(119,143),Vector2(-64,8),Vector2(79,-5)]
const OIL_ADAPTER_MOUNT := Vector3(-106, -139, 108)
const OIL_SEAT := OIL_ADAPTER_MOUNT + Vector3(27,1,55)
const ADAPTER_BOLTS := [Vector2(-7, 36), Vector2(-13, -36), Vector2(23, -36)]
const ADAPTER_PORTS := [Vector2(-4, 13), Vector2(-3, -12)]
const GASKET_THICKNESS := 0.71                           # 2004 FSM, compressed
const HEAD_DECK_Y := S.DECK_HEIGHT + GASKET_THICKNESS
const HEAD_HALF_WIDTH := (BLOCK_W + 30.0) * 0.5
const ROCKER_WELL_Y := S.DECK_HEIGHT + 59.0
const ROOF_RIDGE_Y := Valvetrain.SEAT_Y + 7.2
const PLUG_TIP_Y := ROOF_RIDGE_Y
const PORT_SECTIONS := 40
const EXHAUST_HALF := Vector2(24,12.5)


const FLAT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const PORT_WALL := 78.0
const HEAD_BOLT_Z := 51.0
const RETURN_Z := 69.0


static func _at(poly: PackedVector2Array, centre: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, centre) * poly


## Registration from the straight-on bare head photo, scaled by the 96 mm
## centres. The fire rings and metering holes belong to the gasket alone.
static func deck_holes(layer: String) -> Array:
	var holes := []
	var meter := layer == "gasket"
	var wedge := PackedVector2Array([Vector2(14,-57),Vector2(16,-59),Vector2(33,-59),
		Vector2(35,-57),Vector2(35,-44),Vector2(33,-43),Vector2(15,-52),Vector2(14,-54)])
	for c in 4:
		var x := RotatingParts.cyl_x(c)
		# The separate rolled fire ring fills the outer 1.25 mm of the gasket opening.
		var chamber := MeshKit.circle(45.5 if meter else S.BORE * 0.5, Vector2.ZERO, 128)
		if layer in ["head","land"]:
			for i in chamber.size():
				chamber[i] = _chamber_edge(chamber[i])
		holes.append(_at(chamber, Vector2(x,0)))
		for side in [-1.0,1.0]:
			if meter:
				holes.append(MeshKit.circle(2.4,Vector2(x+side*25,-54),12))
				holes.append(MeshKit.circle(2.1,Vector2(x+side*24,55),12))
			else:
				holes.append(Transform2D(Vector2(side,0),Vector2.DOWN,Vector2(x,0)) * wedge)
				holes.append(_at(MeshKit.rounded_rect(21,7.5,3.5,3), Vector2(x+side*24,55)))
	for j in 5:
		var x := (j-2)*S.BORE_SPACING
		for side in [-1.0,1.0]:
			var dowel: bool = (j == 0 or j == 4) and side > 0
			holes.append(MeshKit.circle(8.1 if dowel else 6.6,Vector2(x,side*HEAD_BOLT_Z),24))
		if j in [0,4]:
			for side in [-1.0,1.0]:
				holes.append(_at(MeshKit.rounded_rect(6 if meter else 10,10 if meter else 14,2,3),
					Vector2(x*1.025,side*26)))
		else:
			holes.append(MeshKit.circle(6.4,Vector2(x,RETURN_Z),20))
			holes.append(_at(MeshKit.rounded_rect(4,10,1.9,3),Vector2(x,-31)))
			holes.append(MeshKit.circle(1.6,Vector2(x,31),12))
	# Asymmetric tab and transfer opening visible on the bare deck and gasket.
	holes.append(_at(MeshKit.rounded_rect(14.0,10.0,4.5,4),Vector2(105,-70)))
	return holes


static func _chamber_edge(p: Vector2) -> Vector2:
	# Flatten the two quench lands without clipping the outer seat lips.
	p.y *= 1.0 - 0.135 * pow(absf(p.y)/(S.BORE*0.5), 6)
	return p


# The bright sealing land is narrower than the cam box. The three
# drain ears and the opposite offset tab follow the owner's deck photo.
static func _land_contour() -> PackedVector2Array:
	var rim := PackedVector2Array()
	for side in [-1,1]:
		for j in 141:
			var x: float = side*(210-j*3)
			var z := 67.0
			if side > 0:
				var dx := minf(absf(x),absf(absf(x)-96))
				z += 14.0*(1.0-smoothstep(4,20,dx))
			else:
				z += 15.5*(1.0-smoothstep(4,24,absf(x-105)))
			z += 5.0*smoothstep(162,191,absf(x))-4.0*smoothstep(203,210,absf(x))
			rim.append(Vector2(x,side*z))
	return rim


static func _deck(layer: String, bottom: float, depth: float) -> Array:
	var holes := deck_holes(layer)
	var outline := MeshKit.rounded_rect(BLOCK_LEN,BLOCK_W if layer in ["block","block_web"] else 178.0,10)
	if layer=="block_web":
		# Leave the end web and both blind holes open below the land.
		# Keep all cylinder, coolant and head-bolt bores coaxial.
		outline=Geometry2D.intersect_polygons(outline,PackedVector2Array([
			Vector2(-201,-100),Vector2(220,-100),Vector2(220,100),Vector2(-201,100)]))[0]
	if layer == "block_land":
		# Registered block deck. Leave a narrow iron witness around the MLS.
		outline = Geometry2D.offset_polygon(_land_contour(),1.8,Geometry2D.JOIN_ROUND)[0]
	if layer == "gasket": outline = _land_contour()
	if layer == "land": outline = _land_contour()
	return [_drilled(outline,holes,depth),Transform3D(FLAT,Vector3.UP*(bottom+depth/2.0)*MeshKit.MM)]


## Upper walls from the bare-block photographs and Mopar PL cylinder block
## and bedplate plate. Real tapered bosses and core bores on both walls.
## tools/cast_jackets.py preserves the steering and generator foot centres,
## turbo ports and shell relief. Keep baked LODs on this large static mesh.
static func block() -> ArrayMesh:
	var parts := []
	var top := S.DECK_HEIGHT
	parts.append(_deck("block_web",top-14.0,6.5))
	parts.append(_deck("block",top-7.5,5.7))
	parts.append(_deck("block_land",top-1.8,1.8))
	# Machined counterbores at the measured core plug stations, independent
	# of the coarser LOD on the surrounding cast jacket.
	var seat := MeshKit.lathe(PackedVector2Array([Vector2(16,-9),Vector2(22.7,-9),
		Vector2(22.1,-3),Vector2(21.4,-1),Vector2(20.4,0),Vector2(16.6,0),
		Vector2(16,-.65),Vector2(16,-9)]),64)
	for p in CORE_SEATS:
		parts.append([seat,Transform3D(Basis(Vector3.RIGHT,signf(p.z)*PI/2),p*MeshKit.MM)])
	var liner := _cylinder_liner()
	for c in 4:
		parts.append([liner, Transform3D(Basis(), Vector3(RotatingParts.cyl_x(c), 0, 0) * MeshKit.MM)])
		# Cast landing for the piston jet retaining screw, outside the bore (FSM Fig. 115).
		parts.append(MeshKit.plate(MeshKit.rounded_rect(13, 18, 5), 11,
			Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN),
				Vector3(RotatingParts.cyl_x(c) + 38, 70, -42))))
	for side in [-1.0,1.0]:
		parts.append(_crankcase_end(side,true))
	_timing_bosses(parts)
	parts.append([_main_bearings(true), Transform3D.IDENTITY])
	var mesh := preload("res://assets/jackets.res").duplicate() as ArrayMesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, MeshKit.merge(parts).surface_get_arrays(0))
	return mesh


## Bore skirt relief along the rod's swing at the bottom of the liner.
static func _liner_lower_edge(unit_z: float) -> float:
	return 65.0 + 11.0 * smoothstep(0.77, 0.94, absf(unit_z))


static func _cylinder_liner() -> ArrayMesh:
	var rings := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var radius := S.BORE * 0.5
	var top := S.DECK_HEIGHT - 14.0
	for i in 128:
		var d := Vector2.from_angle(TAU * i / 128.0)
		var foot := _liner_lower_edge(d.y)
		rings[0].append(Vector3(d.x * radius, foot, d.y * radius))
		rings[1].append(Vector3(d.x * (radius + 6), foot, d.y * (radius + 6)))
		rings[2].append(Vector3(d.x * (radius + 6), top, d.y * (radius + 6)))
		rings[3].append(Vector3(d.x * radius, top, d.y * radius))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size():
		st.set_smooth_group(0 if i % 2 == 1 else -1)
		_strip(st, rings[i], rings[(i + 1) % rings.size()])
	return MeshKit._finish(st)


# Recess centres measured on both faces of the registered block. Signed Z
# gives the seat depth on that side. The pressed cup is a separate part.
const CORE_SEATS := [Vector3(-48,140,78),Vector3(144,140,74),
	Vector3(-144.4,140,-84.2),Vector3(144,140,-83.8)]


# PL 9-157 Fig. 128 and 9-163 Fig. 144. Registered bare block (-Z,Y),
# rounded to whole mm. The front arm of the carrier sits under one of
# the three pedestal feet. That alignment screw is removed during service.
const TENSIONER_INDEX := Vector2(49,143)
const TENSIONER_EAR := Vector2(-66,160)
const PEDESTAL_STATIONS := [Vector2(-66,224),Vector2(78,224),TENSIONER_INDEX]
const TIMING_STATIONS := PEDESTAL_STATIONS+[TENSIONER_EAR]


static func _timing_bosses(parts: Array) -> void:
	var pose := RotatingParts.y_to_x()
	# Nominal thread envelope, with blind bottoms behind the 9 mm web.
	var boss := MeshKit.lathe(PackedVector2Array([Vector2(5.12,-215),Vector2(12.5,-215),
		Vector2(11.2,-216.3),Vector2(10.6,-218.1),Vector2(10.1,-218.5),
		Vector2(5.92,-218.5),Vector2(5.12,-217.7),Vector2(5.12,-215)]),40)
	var floor_cap := MeshKit.lathe(PackedVector2Array([Vector2(0,-199.4),Vector2(5.12,-201.5),
		Vector2(5.12,-206),Vector2(7,-206),Vector2(7,-198.6),Vector2(0,-198.6)]),40)
	for station in TIMING_STATIONS:
		var xf := Transform3D(pose,Vector3(0,station.y,-station.x)*MeshKit.MM)
		parts.append([boss,xf])
		parts.append([floor_cap,xf])
	var brace := MeshKit.plate(MeshKit.rounded_rect(7,51,3),2.2,
		Transform3D(RotatingParts.yz_plane(),Vector3(-216.1,192,66)))
	parts.append(brace)


static func _crankcase_half_span(y: float) -> float:
	if y >= 0.0:
		return lerpf(103.0, 83.0, smoothstep(19.0, 100.0, y))
	return lerpf(89.0, 103.0, smoothstep(BEDPLATE_BOTTOM, -20.0, y))


static func bedplate_outer(x: float, y: float) -> float:
	var rib := pow(cos(x/S.BORE_SPACING*PI),12.0)
	var rail := 6.0*(1.0-smoothstep(-59,-53,y))+4.5*smoothstep(-10,-6,y)
	return _crankcase_half_span(y)+8.0+rail+rib*(5.5-rail*.8)


static func _bedplate_wall(st: SurfaceTool, side: float) -> void:
	var levels := PackedFloat32Array([BEDPLATE_BOTTOM,-58,-54,-48,-40,-32,-24,-16,-8,-6,0])
	var previous := PackedVector3Array()
	st.set_smooth_group(0)
	for i in 73:
		# Stop inside the end panels, behind the oil pump's lower fasteners.
		var x := lerpf(-BLOCK_LEN*.5+8.8,BLOCK_LEN*.5-8.8,i/72.0)
		var section := PackedVector3Array()
		for y in levels:
			section.append(Vector3(x,y,side*_crankcase_half_span(y)))
		for j in range(levels.size()-1,-1,-1):
			var y := levels[j]
			section.append(Vector3(x,y,side*bedplate_outer(x,y)))
		if i==0 or i==72:
			var outer := section.slice(levels.size())
			outer.reverse()
			st.set_smooth_group(-1)
			_strip(st,section.slice(0,levels.size()),outer,false)
			st.set_smooth_group(0)
		if not previous.is_empty():
			_strip(st,previous,section)
		previous = section


## Keep drilled, indexed panels separate from raw wall strips. Combining
## them before indexing discards every unreferenced wall triangle.
static func _crankcase_end(side: float, upper: bool) -> Array:
	var polygon := PackedVector2Array([Vector2(112, 0)])
	var levels := [30.0, 66.0, 100.0, S.DECK_HEIGHT - 14.0] if upper else [-28.0, -53.0, BEDPLATE_BOTTOM]
	if side<0 and upper: levels[-1]=S.DECK_HEIGHT-7.5
	for y in levels:
		polygon.append(Vector2(_crankcase_half_span(y) + 9.0, y))
	levels.reverse()
	for y in levels:
		polygon.append(Vector2(-_crankcase_half_span(y) - 9.0, y))
	polygon.append(Vector2(-112, 0))
	# The end webs clear the journal fillets and, at the transmission
	# end, the flared drive flange. Bearing fit is in the five webs below.
	var r := 44.8 if side>0 else 33.1
	var bore := MeshKit.circle(r,Vector2.ZERO,48,0,PI) if upper else MeshKit.circle(r,Vector2.ZERO,48,PI,TAU)
	if upper:
		bore.reverse()
	polygon.append_array(bore)
	var xf := Transform3D(RotatingParts.yz_plane(),Vector3(side*(BLOCK_LEN*.5-4.5),0,0)*MeshKit.MM)
	if side>0:
		xf.origin.x -= REAR_PLATE_SEAT*.5*MeshKit.MM
		var rear_holes := [MeshKit.circle(3.4,SHIELD_SCREW,24)] if upper else []
		if upper:
			for datum in [Vector2(-10,190),Vector2(-68,173)]:
				rear_holes.append(MeshKit.circle(6.35,datum,24))
		return [_drilled(polygon,rear_holes,9-REAR_PLATE_SEAT),xf]
	var holes := []
	for p in OIL_PUMP_MOUNTS+REAR_SHARED:
		if (p.y>0)==upper: holes.append(MeshKit.circle(4.08,p,24))
	if upper:
		# Turbo Fig. 50 and VIN S Group 7 Figs. 24–25. Carry the four
		# ears and the crankward transfer loop into the cast pocket.
		const Water = preload("res://scripts/parts/water_pump.gd")
		var axis := Water.axis()
		var centre := Vector2(-axis.z,axis.y)
		var offset := Transform2D(0,centre)
		var seal := Water.gasket_path()
		var union := Geometry2D.merge_polygons(polygon,offset*Water.mounting_face(seal))
		assert(union.size()==1)
		polygon = union[0]
		holes.append(offset*Water._border(seal,-3.65))
		for p in Water.BOLTS:
			holes.append(MeshKit.circle(3.55,centre+p,24))
		for station in TIMING_STATIONS:
			holes.append(MeshKit.circle(5.12,station,40))
		# Smaller independent drilling on the outboard tab.
		holes.append(MeshKit.circle(3.4,Vector2(-82,98),24))
		holes.append(MeshKit.circle(7.2,Vector2(-61,52)))
	else:
		var relief := pickup_relief()
		# Clip the same profile used by the pickup heel.
		polygon = Geometry2D.clip_polygons(polygon,relief)[0]
	return [_drilled(polygon,holes,9),xf]


static func pickup_relief() -> PackedVector2Array:
	var heel := MeshKit.rounded_rect(32,20,1.5)
	for i in heel.size():
		heel[i] += Vector2(-5,BEDPLATE_BOTTOM)
	return heel


## The five main-bearing bores stay open through both halves of the crankcase.
static func _main_bearings(upper: bool) -> ArrayMesh:
	var bore := RotatingParts.MAIN_SADDLE_R
	var edge := 44.0 if upper else -49.0
	var outline := PackedVector2Array([Vector2(106, 0), Vector2(100, edge * 0.62),
		Vector2(53, edge * 0.79), Vector2(38, edge), Vector2(-38, edge), Vector2(-53, edge * 0.79),
		Vector2(-100, edge * 0.62), Vector2(-106, 0)])
	if not upper:
		# Separate main bearing seats and balance-carrier contacts.
		outline = PackedVector2Array([Vector2(106,0),Vector2(101,-27),Vector2(92,-31),
			Vector2(65,-36),Vector2(60,-42),Vector2(35,-42),Vector2(32,-47),
			Vector2(-32,-47),Vector2(-35,-42),Vector2(-60,-42),Vector2(-65,-36),
			Vector2(-92,-31),Vector2(-101,-27),Vector2(-106,0)])
	# Registered bedplate sections at radii 35–37 mm give 22.8 and
	# 23.4 mm across the interior saddles. Leave the outer webs at
	# their original width for the dipstick, chain and trigger. The
	# block drillings line up 32 degrees toward the exhaust side.
	var webs := {}
	var parts := []
	for i in range(-2,3):
		var half := RotatingParts.THRUST_WEB if i==0 else (11.4 if absi(i)==1 else 7.0)
		if not webs.has(half):
			var shoulder := 42.0 if half>7 else bore
			var arc := MeshKit.circle(shoulder,Vector2.ZERO,64,0.0,PI) if upper else MeshKit.circle(
				shoulder,Vector2.ZERO,64,PI,TAU)
			if upper: arc.reverse()
			var faces := [[MeshKit.extrude(outline+arc,14),Transform3D(RotatingParts.yz_plane(),Vector3.ZERO)]]
			if half>7:
				var a := PI*.5 if upper else -PI*.5
				var section := PackedVector2Array([Vector2(bore,-half),Vector2(shoulder,-half),
					Vector2(shoulder,half),Vector2(bore,half)])
				faces.append([RotatingParts.turned_arc(section,a,a+PI,64),
					Transform3D(RotatingParts.y_to_x(),Vector3.ZERO)])
			var web := MeshKit.merge(faces)
			if upper:
				var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(RotatingParts.WEB_FEED_DEG))
				var entry := preload("res://scripts/parts/fuel_system.gd").port_shell(web,
					[[Vector3.ZERO,axis,3.85,30,42]])
				var drill := RotatingParts.drilling(axis,3.85,41.5,bore,true)
				web = MeshKit.merge([[entry,Transform3D.IDENTITY],[drill,Transform3D.IDENTITY]])
			webs[half]=web
		parts.append([webs[half],Transform3D(Basis(),Vector3.RIGHT*i*S.BORE_SPACING*MeshKit.MM)])
	return MeshKit.merge(parts)


## PL 9-130/131 Figs. 60–61 and registered bedplate underside. The M8
## row is staggered. The four larger carrier bores lie between the rows.
## Stations rounded to mm, not a dimensioned machining drawing.
const MAIN_BOLT_Z := 42.0
const MAIN_SEAT_Y := -47.5
const OUTER_SEATS := [Vector2(-184,-105),Vector2(-96,-105),Vector2(0,-105),
	Vector2(96,-96),Vector2(196,-96),Vector2(-166,123),Vector2(-82,104),
	Vector2(14,104),Vector2(96,104),Vector2(196,96)]
const CARRIER_SEATS := [Vector2(-194,-77),Vector2(-194,77),Vector2(0,-73),Vector2(0,73)]

## PL 2.4 DOHC turbo Figs. 50, 60–61. The rails tie the five lower
## bearing webs into one casting, with a flat split line and a narrower
## pan face. Rib sections and draft estimated from the bare block.
static func bedplate() -> ArrayMesh:
	var parts := [[_main_bearings(false),Transform3D.IDENTITY]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		_bedplate_wall(st,side)
		parts.append(_crankcase_end(side,false))
	parts.append([MeshKit._finish(st),Transform3D.IDENTITY])
	# The scanned pan rails extend out under the perimeter bolts. Blend
	# each machined rail into the narrower, drafted crankcase side.
	var rim := _rail_edges(MeshKit.rounded_rect(426,248,24))
	var rail := _drilled(rim,_rail_bores(true),6.0)
	parts.append([rail,Transform3D(FLAT,Vector3.UP*(BEDPLATE_BOTTOM+3.0)*MeshKit.MM)])
	var receiver := MeshKit.lathe(PackedVector2Array([Vector2(3.05,6),Vector2(7.7,6),
		Vector2(6.7,14),Vector2(6.1,15),Vector2(0,15),Vector2(0,13.8),
		Vector2(3.05,13.1),Vector2(3.05,6)]),24)
	for p in PAN_PATTERN:
		if p.x> -215:
			parts.append([receiver,Transform3D(Basis(),Vector3(p.x,BEDPLATE_BOTTOM,p.y)*MeshKit.MM)])
	var rib := MeshKit.extrude(PackedVector2Array([Vector2(99,-55),Vector2(109,-55),
		Vector2(109,-52),Vector2(119,-49),Vector2(110,-29),Vector2(106,-26)]),9)
	for i in range(-2,3):
		for side in [-1,1]:
			var frame := RotatingParts.yz_plane()
			frame.x *= side
			frame.z *= side
			parts.append([rib, Transform3D(frame,Vector3.RIGHT*(i*S.BORE_SPACING)*MeshKit.MM)])
	# Socket recesses occupy the gap between the bolt lands and pan face.
	var cuts := []
	for p in OUTER_SEATS:
		cuts.append([Vector3(p.x,MAIN_SEAT_Y,p.y),Vector3.DOWN,8.1,0,14])
	for p in CARRIER_SEATS:
		cuts.append([Vector3(p.x,MAIN_SEAT_Y,p.y),Vector3.UP,5.3,0,44])
	parts = [[preload("res://scripts/parts/fuel_system.gd").port_shell(MeshKit.merge(parts),cuts)]]
	var boss := MeshKit.lathe(PackedVector2Array([Vector2(0,MAIN_SEAT_Y),Vector2(8,MAIN_SEAT_Y),
		Vector2(8,BEDPLATE_BOTTOM),Vector2(10,BEDPLATE_BOTTOM),Vector2(10.5,0),Vector2.ZERO]),28,false)
	for p in OUTER_SEATS:
		parts.append([boss,Transform3D(Basis(),Vector3(p.x,0,p.y)*MeshKit.MM)])
	var pad := MeshKit.lathe(PackedVector2Array([Vector2(0,MAIN_SEAT_Y),Vector2(9.6,MAIN_SEAT_Y),
		Vector2(10,-46),Vector2(10,0),Vector2.ZERO]),24)
	var tap := MeshKit.lathe(PackedVector2Array([Vector2(5.25,MAIN_SEAT_Y),Vector2(9.6,MAIN_SEAT_Y),
		Vector2(10,-46),Vector2(10,0),Vector2(0,0),Vector2(0,-4),Vector2(5.25,-7),
		Vector2(5.25,MAIN_SEAT_Y)]),24,false)
	for p in CARRIER_SEATS:
		parts.append([tap,Transform3D(Basis(),Vector3(p.x,0,p.y)*MeshKit.MM)])
	for i in range(-2,3):
		for side in [-1,1]:
			var x := i*S.BORE_SPACING
			parts.append([pad,Transform3D(Basis(),Vector3(x,0,side*MAIN_BOLT_Z)*MeshKit.MM)])
	return MeshKit.merge(parts)


## PL Fig. 61. All twenty seats are occupied before fitting the carrier.
## Main thread length remains unconfirmed. Recess the visual cutoff
## slightly below the split to avoid coplanar end faces when separated.
static func bedplate_fasteners() -> ArrayMesh:
	const Bolt = preload("res://scripts/parts/flange_bolt.gd")
	var parts := []
	var outer := Bolt.make(8,1.25,70,6.7,7.8)
	for p in OUTER_SEATS:
		parts.append(Bolt.place(outer,Vector3(p.x,MAIN_SEAT_Y,p.y),Vector3.DOWN))
	var main := MeshKit.merge([
		[MeshKit.lathe(RotatingParts._cyl_profile(8.65,6.4),6,false),Transform3D(Basis(),Vector3.DOWN*5.6*MeshKit.MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,-2.4),Vector2(9.3,-2.4),Vector2(9.5,-2.1),
			Vector2(9.5,0),Vector2(5.5,0),Vector2(5.5,-MAIN_SEAT_Y-.3),Vector2(0,-MAIN_SEAT_Y-.3)]),28,false)]])
	for i in range(-2,3):
		for side in [-1,1]:
			parts.append(Bolt.place(main,Vector3(i*S.BORE_SPACING,MAIN_SEAT_Y,side*MAIN_BOLT_Z),Vector3.DOWN))
	return MeshKit.merge(parts)


## Two hollow locating pins sharing the end fasteners at the deck joint.
static func dowels() -> ArrayMesh:
	var ring := MeshKit.lathe(PackedVector2Array([Vector2(6.6,-7),Vector2(8,-7),Vector2(8,4.8),
		Vector2(7.6,5.2),Vector2(6.6,5.2),Vector2(6.6,-7)]),32)
	var parts := []
	for x in [-192,192]:
		parts.append([ring,Transform3D(Basis(),Vector3(x,S.DECK_HEIGHT,HEAD_BOLT_Z)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func block_core_plugs() -> ArrayMesh:
	var plug := MeshKit.lathe(PackedVector2Array([Vector2(0,-3.4),Vector2(13.2,-3.4),
		Vector2(14.5,-2),Vector2(14.8,.25),Vector2(15.85,.25),Vector2(15.9,-4.5),
		Vector2(14,-5),Vector2(0,-5)]),48)
	var parts := []
	for p in CORE_SEATS:
		parts.append([plug,Transform3D(Basis(Vector3.RIGHT,signf(p.z)*PI/2),p*MeshKit.MM)])
	return MeshKit.merge(parts)





## 2005 PL/SRT-4 Figs. 102, 145 and Mopar 4792304AC photo. Stamped pan-shaped
## screen, two stand-offs, offset window. Centreline and clearances estimated.
static func oil_pickup() -> Dictionary:
	var tube := []
	var screen := []
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var joint := PICKUP_SEAT
	var head := Vector3(-12,-179,-36)
	var turn := Basis(Vector3.UP, PI/4)
	var seat := turn * flat
	var inlet := head - turn.x * 38
	# Seat the riser square to the pickup flange before bending toward the sump.
	var path := PackedVector3Array([joint+Vector3.DOWN*4, Vector3(-197.5,-137,13)])
	MeshKit.append_bend(path, Vector3(-197.5,-162,13), Vector3(-191,-168,13), Vector3(-166,-168,13))
	path.append(Vector3(-96,-168,13))
	MeshKit.append_bend(path, Vector3(-78,-168,13), inlet - turn.x * 16, inlet)
	tube.append([MeshKit.tube(path,8.5,24,false), Transform3D.IDENTITY])
	var collar := PackedVector2Array([Vector2(6.8,0),Vector2(10,0),Vector2(10,-4),
		Vector2(10,-6),Vector2(9,-9),Vector2(8.3,-9),Vector2(8.3,-4),Vector2(6.8,-4),Vector2(6.8,0)])
	tube.append([MeshKit.lathe(collar,32),Transform3D(Basis(),joint * MeshKit.MM)])
	tube.append([_drilled(MeshKit.rounded_rect(19,36,8),[MeshKit.circle(6.8,Vector2(0,8)),
		MeshKit.circle(3.3,Vector2(0,-10))],4),Transform3D(flat,(joint + Vector3(0,-2,-8)) * MeshKit.MM)])
	# EDV oiling plate 2.4L-710 item 9, coned washer 6100274.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	tube.append(Screw.place(Screw.make(6,1,14,5.2,6.5,true),joint+Vector3(0,-4,-18),Vector3.DOWN))
	# Dish walls run to a folded lip around the pierced bottom plate.
	var rim := MeshKit.rounded_rect(78,48,9,8)
	var slot := MeshKit.rounded_rect(12,24,5.9,8)
	for i in slot.size():
		slot[i].x += 23
	var lip := head + Vector3.DOWN * 8
	tube.append([_drilled(rim, [slot], 1.6), Transform3D(seat, lip * MeshKit.MM)])
	var wall := MeshKit.frame_plate(MeshKit.rounded_rect(76,46,8,8), MeshKit.rounded_rect(72,42,6,8),17)
	tube.append([wall, Transform3D(seat, head * MeshKit.MM)])
	tube.append(MeshKit.plate(MeshKit.rounded_rect(75,45,8), 3, Transform3D(seat, head + Vector3.UP * 9)))
	tube.append([MeshKit.frame_plate(rim,MeshKit.rounded_rect(74,44,7,8),3),
		Transform3D(seat,(lip + Vector3.UP * 0.5) * MeshKit.MM)])
	for pt in [Vector2(-6,-5),Vector2(10,14)]:
		var foot := MeshKit.lathe(PackedVector2Array([Vector2(0,-4),Vector2(2,-4),
			Vector2(4,-3),Vector2(6,-1),Vector2(6.5,0)]),24)
		tube.append([foot,Transform3D(Basis(), (lip + seat * Vector3(pt.x,pt.y,0)) * MeshKit.MM)])
	for i in range(-10,11):
		var at := lip + seat * Vector3(23, i*1.25, -1.2)
		screen.append([MeshKit.box(Vector3(14,0.36,0.36)),Transform3D(turn,at * MeshKit.MM)])
	for i in range(-5,6):
		var at := lip + seat * Vector3(23 + i*1.25, 0, -1.5)
		screen.append([MeshKit.box(Vector3(0.36,0.36,26)),Transform3D(turn,at * MeshKit.MM)])
	return {"tube":MeshKit.merge(tube), "screen":MeshKit.merge(screen)}


## Turbo piston oil jets (2005 PL Figs 75, 115-117 and 2004 Mopar
## 4694659AC). The screw lands at y=64.5. The open tube passes outside
## the 29 mm crank cheek, below the liner and inboard of the thrust pad.
const JET_MOUNT := Vector3(38,64.5,-42)
const JET_TIP := Vector3(31.9,69,-20.5)


static func piston_jet() -> ArrayMesh:
	var parts := []
	var eye := MeshKit.rounded_rect(12.0,24,5.9)
	var holes := [MeshKit.circle(3.25,Vector2(0,-5.5)),MeshKit.circle(4,Vector2(0,5.5))]
	parts.append([_drilled(eye,holes,2.6),Transform3D(FLAT,(JET_MOUNT+Vector3(0,-1.3,5.5))*MeshKit.MM)])
	var root := JET_MOUNT+Vector3.BACK*11
	var valve := PackedVector2Array([Vector2(0,-10),Vector2(3.7,-10),Vector2(5.1,-8.6),
		Vector2(5.1,-3.2),Vector2(5.6,-3.2),Vector2(5.6,-2.6),Vector2(4,-2.6),Vector2(4,0),Vector2.ZERO])
	parts.append([MeshKit.lathe(valve,24),Transform3D(Basis(),root*MeshKit.MM)])
	var bolt := PackedVector2Array([Vector2(0,-4),Vector2(3,-4),Vector2(3,0),Vector2.ZERO])
	parts.append([MeshKit.lathe(bolt,16),Transform3D(Basis(),JET_MOUNT*MeshKit.MM)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(5,5),6,false),
		Transform3D(Basis(),(JET_MOUNT-Vector3.UP*5.9)*MeshKit.MM)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(5.4,1.4),24),
		Transform3D(Basis(),(JET_MOUNT-Vector3.UP*3.3)*MeshKit.MM)])
	var nozzle := PackedVector3Array([root-Vector3.UP*6.7,Vector3(34,57.8,-24.5)])
	MeshKit.append_bend(nozzle,Vector3(31.9,57.8,-20.5),Vector3(31.9,60,-20.5),JET_TIP-Vector3.UP*4)
	parts.append([MeshKit.tube(nozzle,1.6,16,false),Transform3D.IDENTITY])
	var mouth := PackedVector2Array([Vector2(1.6,-4),Vector2(1.6,-2.6),Vector2(1.85,-2.3),
		Vector2(1.85,-0.35),Vector2(1.5,0),Vector2(0.77,0),Vector2(0.77,-4)])
	parts.append([MeshKit.lathe(mouth,24),Transform3D(Basis(),JET_TIP*MeshKit.MM)])
	return MeshKit.merge(parts)


## Extruded pierced face, all bores perpendicular to the machined surface.
## Triangulate distinct bores and a densely sampled perimeter.
static func _drilled(outline: PackedVector2Array, bores: Array, thickness: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var points := PackedVector2Array()
	for ring in [outline] + bores:
		var front := PackedVector3Array()
		var rear := PackedVector3Array()
		for v in ring:
			front.append(Vector3(v.x, v.y, thickness * 0.5))
			rear.append(Vector3(v.x, v.y, -thickness * 0.5))
		_strip(st, front, rear)
		points.append_array(ring)
	var tris := Geometry2D.triangulate_delaunay(points)
	for i in range(0, tris.size(), 3):
		var mid := (points[tris[i]] + points[tris[i+1]] + points[tris[i+2]]) / 3.0
		if not Geometry2D.is_point_in_polygon(mid,outline):
			continue
		var skip := false
		for bore in bores:
			if Geometry2D.is_point_in_polygon(mid, bore):
				skip = true
				break
		if skip:
			continue
		for j in 6:
			var v := points[tris[i + (j if j < 3 else 5-j)]]
			st.add_vertex(Vector3(v.x, v.y, thickness * (0.5 if j < 3 else -0.5)) * MeshKit.MM)
	return MeshKit._finish(st)


## Shared datums from 2003 Fig. 97, 2005 Figs. 100-101 and both pan photos.
## One offset upper lug, broad foot, twin gallery mouths. Dimensions scaled.
static func adapter_face(depth: float, offset: float, margin := 8.0, pocket := false) -> Array:
	var cloud := PackedVector2Array()
	var holes := []
	for p in ADAPTER_BOLTS:
		cloud.append_array(MeshKit.circle(margin, p, 32))
		holes.append(MeshKit.circle(3.4, p))
	for p in ADAPTER_PORTS:
		cloud.append_array(MeshKit.circle(margin + 4.0, p, 32))
		holes.append(MeshKit.circle(7.7, p, 32))
	if pocket:
		var relief := Geometry2D.convex_hull(MeshKit.circle(3.4, Vector2(-1,-34), 16)
			+ MeshKit.circle(3.4, Vector2(10,-34), 16) + MeshKit.circle(3,Vector2(10,-22),16))
		relief.resize(relief.size()-1)
		holes.append(relief)
	var contour := Geometry2D.convex_hull(cloud)
	contour.resize(contour.size() - 1)
	return [_drilled(contour, holes, depth), Transform3D(Basis(), (OIL_ADAPTER_MOUNT + Vector3.BACK * offset) * MeshKit.MM)]


## Same timing-end clearance in both sealing faces for the pump inlet.
static func _rail_edges(profile: PackedVector2Array) -> PackedVector2Array:
	# Limit chord lengths on both sides of the narrow sealing strips.
	# Sparse vertices on the long straight edges let Delaunay triangles
	# bridge the sump opening and omit material beside a fastener.
	var rim := PackedVector2Array()
	for i in profile.size():
		var a := profile[i-1]
		var b := profile[i]
		var n := maxi(1,ceili(a.distance_to(b)/5))
		for j in n: rim.append(a.lerp(b,float(j)/n))
	return rim


static func _pan_opening() -> PackedVector2Array:
	var opening := MeshKit.rounded_rect(397, 178, 14)
	for i in opening.size():
		opening[i].x -= 9.5
	return _rail_edges(opening)


## 2005 Fig. 101, separate pan gasket below the bedplate.
static func _rail_bores(bed := false) -> Array:
	var opening := _pan_opening()
	if bed:
		# Rear main screws must pass the bedplate lip with the pan off.
		for side in [-1,1]:
			var relief := MeshKit.circle(11,Vector2(192,side*MAIN_BOLT_Z),40)
			opening = _rail_edges(Geometry2D.merge_polygons(opening,relief)[0])
	var holes := [opening]
	for p in PAN_PATTERN:
		if bed and p.x< -215: continue
		holes.append(MeshKit.circle(3.05 if bed else 3.6,p,24))
	return holes


static func _pan_outline(inset: float) -> PackedVector2Array:
	# Separate pump bridge and scalloped pads around the two long rails.
	var side := PackedVector2Array([Vector2(-244,20),Vector2(-240,27),
		Vector2(-233,32),Vector2(-233,78),Vector2(-227,87),Vector2(-213,93),
		Vector2(-211,113),Vector2(-204,120),Vector2(-195,120),Vector2(-181,115)])
	for x in [-144,-48,48,144]:
		for i in 13:
			var angle := PI*i/12.0
			side.append(Vector2(x-15*cos(angle),115+10*sin(angle)))
	side.append_array(PackedVector2Array([Vector2(176,113),Vector2(190,103),
		Vector2(203,85),Vector2(212,77),Vector2(214,69),Vector2(210,51)]))
	var rim := side.duplicate()
	for i in range(side.size()-1,-1,-1):
		rim.append(Vector2(side[i].x,-side[i].y))
	if inset>0: rim=Geometry2D.offset_polygon(rim,-inset,Geometry2D.JOIN_ROUND)[0]
	return _rail_edges(rim)


static func pan_gasket() -> ArrayMesh:
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	return MeshKit.merge([[_drilled(_pan_outline(.45),
		_rail_bores(),2.5),Transform3D(flat, Vector3(0,BEDPLATE_BOTTOM-1.25,0) * MeshKit.MM)]])


## FSM Fig. 101 and supplied pan close-ups. The timing-end pocket clears
## the balance drive and the pump pickup, the shallow shelf faces the flywheel.
static func oil_pan() -> ArrayMesh:
	var parts := []
	var wz := BLOCK_W + 10.0
	var y0 := BEDPLATE_BOTTOM - 6.0
	var h := y0 - PAN_BOTTOM
	var len := BLOCK_LEN - 40.0
	var flat := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	# Independent screw-and-washer assemblies are built in pan_fasteners.gd.
	var rim := _drilled(_pan_outline(0),_rail_bores(),9.0)
	parts.append([rim, Transform3D(flat, Vector3(0, y0 - 1.0, 0) * MeshKit.MM)])
	# Longitudinal section (x, y) of the cast sump and transmission shelf.
	var floor := PackedVector2Array([Vector2(-211, -h + 19),
		Vector2(-192, -h), Vector2(53, -h), Vector2(109, -65)])
	var raw := PackedVector2Array([Vector2(-212, 0)])
	raw.append_array(floor)
	raw.append_array(PackedVector2Array([Vector2(117.0, -46.0),
		Vector2(len * 0.5 - 10.0, -46.0), Vector2(len * 0.5, 0.0)]))
	var side := _fillet(raw, [1, 2, 3, 4, 5, 6], 16.0)
	var mid_width := wz - 24.0
	var inner := PackedVector2Array()
	for p in side:
		inner.append(Vector2(p.x * (0.978 if p.x < 0 else 0.965), minf(p.y + 6.0, 0.0)))
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pan_skin(skin, side, y0, wz * 0.5)
	_pan_skin(skin, inner, y0, wz * 0.5 - 7.0)
	parts.append([MeshKit._finish(skin), Transform3D.IDENTITY])
	# Grid across the main sump and its ramp. The shallow end has two ears.
	var fl := _fillet(raw, [1, 2, 3, 4, 5, 6], 16.0)
	fl = fl.slice(2, fl.size() - 9)
	var strip := fl.duplicate()
	for i in range(fl.size() - 1, -1, -1):
		strip.append(fl[i] + _down_normal(fl, i) * 4.0)
	var longitudinal_rib := MeshKit.extrude(strip, 3.5)
	for k in 9:
		var z := lerpf(-mid_width * 0.46, mid_width * 0.46, k / 8.0)
		parts.append([longitudinal_rib, Transform3D(Basis(), Vector3(0, y0, z) * MeshKit.MM)])
	var total := 0.0
	for i in fl.size() - 1:
		total += fl[i].distance_to(fl[i + 1])
	for k in 12:
		var target := total * (0.06 + 0.88 * k / 11.0)
		var acc := 0.0
		for i in fl.size() - 1:
			var seg := fl[i].distance_to(fl[i + 1])
			if acc + seg >= target:
				var q := fl[i].lerp(fl[i + 1], (target - acc) / seg)
				var d := (fl[i + 1] - fl[i]).normalized()
				var n2 := Vector2(d.y, -d.x)
				var normal := Vector3(n2.x, n2.y, 0.0)
				var tangent := Vector3(d.x, d.y, 0.0)
				var centre := Vector3(q.x, y0 + q.y, 0.0) + normal * 1.0
				parts.append([MeshKit.box(Vector3(mid_width - 10.0, 4.0, 3.5)), Transform3D(Basis(Vector3.BACK, normal, tangent), centre * MeshKit.MM)])
				break
			acc += seg
	for sz in [-1.0, 1.0]:
		var ear := Vector2(len * 0.5, sz * 68.0)
		var ring := MeshKit.frame_plate(MeshKit.circle(13.0), MeshKit.circle(5.5), 10.0)
		parts.append([ring, Transform3D(flat, Vector3(ear.x, y0 - 48.0, ear.y) * MeshKit.MM)])
		var web := PackedVector2Array([Vector2(117.0, -38.0), Vector2(151.0, -46.0),
			Vector2(ear.x - 6.0, -53.0), Vector2(ear.x - 6.0, -41.0), Vector2(153.0, -31.0)])
		parts.append(MeshKit.plate(web, 18.0, Transform3D(Basis(), Vector3(0.0, y0, ear.y))))
	# The machined pad has a cored pocket between the lower ears. Only
	# the casting has this relief. The gasket covers it when assembled.
	var drill:=[]
	for p in ADAPTER_BOLTS:
		drill.append([OIL_ADAPTER_MOUNT+Vector3(p.x,p.y,0),Vector3.FORWARD,3.3,0,16])
	parts=[[preload("res://scripts/parts/fuel_system.gd").port_shell(MeshKit.merge(parts),drill)]]
	parts.append(adapter_face(20, -10, 8.8, true))
	var rear := Basis(Vector3.RIGHT, PI / 2)
	var pad := PackedVector2Array([Vector2(7.05,-18),Vector2(11.5,-18),Vector2(15,-11),
		Vector2(13.6,-1),Vector2(12.8,0),Vector2(7.8,0),Vector2(7.05,-.75),Vector2(7.05,-18)])
	parts.append([MeshKit.lathe(pad,48),Transform3D(rear,PAN_DRAIN*MeshKit.MM)])
	return MeshKit.merge(parts)


## One side of the hollow pan shell, with a drafted cross-section at each
## longitudinal station. The rim joins the inner and outer skins.
static func _pan_skin(st: SurfaceTool, profile: PackedVector2Array, y0: float, half_width: float) -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for point in profile:
		var half_span := half_width + point.y * 0.055
		left.append(Vector3(point.x, y0 + point.y, -half_span))
		right.append(Vector3(point.x, y0 + point.y, half_span))
	st.set_smooth_group(-1)
	_strip(st, left, right, false)
	var triangles := Geometry2D.triangulate_polygon(profile)
	for i in range(0, triangles.size(), 3):
		st.add_vertex(left[triangles[i]] * MeshKit.MM)
		st.add_vertex(left[triangles[i + 1]] * MeshKit.MM)
		st.add_vertex(left[triangles[i + 2]] * MeshKit.MM)
	# Pierce both drafted skins, preserving a real drain port when the
	# plug and gasket are removed. The machined boss spans both skins.
	var center := Vector2(PAN_DRAIN.x,PAN_DRAIN.y-y0)
	var points := profile + MeshKit.circle(8.8,center,40)
	var faces := Geometry2D.triangulate_delaunay(points)
	for i in range(0,faces.size(),3):
		var mid := (points[faces[i]]+points[faces[i+1]]+points[faces[i+2]])/3.0
		if mid.distance_to(center)<8.7 or not Geometry2D.is_point_in_polygon(mid,profile): continue
		for j in [0,2,1]:
			var p := points[faces[i+j]]
			st.add_vertex(Vector3(p.x,y0+p.y,half_width+p.y*.055)*MeshKit.MM)


## Rounds the listed corners of a polyline/polygon with circular arcs of radius r (mm).
static func _fillet(poly: PackedVector2Array, corners: Array, r: float, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		if not corners.has(i) or i == 0 or i == poly.size() - 1:
			out.append(poly[i])
			continue
		var p := poly[i]
		var a := (poly[i - 1] - p).normalized()
		var b := (poly[i + 1] - p).normalized()
		var half := a.angle_to(b) * 0.5
		var d := minf(r / tan(absf(half)), minf(poly[i - 1].distance_to(p), poly[i + 1].distance_to(p)) * 0.45)
		var p0 := p + a * d
		var p1 := p + b * d
		for k in steps + 1:
			var t := float(k) / steps
			out.append(p0.lerp(p, t).lerp(p.lerp(p1, t), t))   # quadratic Bezier through the corner
	return out


## Outward (downward) normal of a floor polyline at vertex i, in (z, y).
static func _down_normal(fl: PackedVector2Array, i: int) -> Vector2:
	var d := (fl[mini(i + 1, fl.size() - 1)] - fl[maxi(i - 1, 0)]).normalized()
	return Vector2(d.y, -d.x)


## Machined sealing face with the same chamber outline as the casting.
static func head_land() -> ArrayMesh:
	return MeshKit.merge([_deck("land",HEAD_DECK_Y,2.4)])


## PL/SRT-4 9-106/107 and Figs 18-42. Casting contours are reconstructed
## from the supplied bare-head views. Each port is open to both seat inserts.
static func head() -> ArrayMesh:
	var parts := [_deck("head", HEAD_DECK_Y+2.4, 3.6)]
	_rocker_floor(parts)
	# The water port replaces the end of the no. 1 intake wall.
	# Recess the rough casting behind a separate raised sealing land.
	parts.append(_water_face(30,21,true))
	parts.append(_water_face(6,3))
	# The water transfer terminates in a recessed jacket, behind the
	# thermostat flange. Close its back and join the timing-end cheek.
	var back := MeshKit.rounded_rect(44,73,3)
	parts.append([MeshKit.extrude(back,1.8),Transform3D(Basis(),Vector3(-194,277,-57.15)*MeshKit.MM)])
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var exhaust_wall := SurfaceTool.new()
	exhaust_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	exhaust_wall.set_smooth_group(-1)
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		for intake in [true, false]:
			_head_port(shell,c,cx,intake,exhaust_wall)
			for k in 2:
				var seat := Valvetrain.seat(c,intake,k)
				_chamber_quadrant(shell,cx,seat,Valvetrain.valve_dir(intake),_seat_outer_radius(intake))
		var tube := PackedVector2Array([Vector2(7,ROOF_RIDGE_Y),Vector2(7,ROOF_RIDGE_Y+16),
			Vector2(11.5,ROOF_RIDGE_Y+19),Vector2(11.5,HEAD_TOP),Vector2(21,HEAD_TOP),
			Vector2(22,HEAD_TOP-2),Vector2(20,HEAD_TOP-7),Vector2(16,HEAD_TOP-12),
			Vector2(16,ROCKER_WELL_Y),Vector2(12,ROOF_RIDGE_Y+15),Vector2(7,ROOF_RIDGE_Y)])
		parts.append([MeshKit.lathe(tube,48,false),Transform3D(Basis(),Vector3(cx,0,0)*MeshKit.MM)])
		for side in [-1.0,1.0]:
			var path := PackedVector3Array([Vector3(cx,338,side*12), Vector3(cx,338,side*28),
				Vector3(cx,338,side*35)])
			MeshKit.sweep(path,4.4,37.0,7,16,true,shell)
			for k in 2:
				var intake: bool = side < 0
				var d := Valvetrain.valve_dir(intake)
				var pivot := Valvetrain.follower_pivot(c,intake,k)
				var sleeve := MeshKit.lathe(PackedVector2Array([Vector2(8,-30), Vector2(8,-10),
					Vector2(9,-9), Vector2(11,-9),Vector2(10,-31),Vector2(9,-41),
					Vector2(5,-41),Vector2(5,-30),Vector2(8,-30)]),28)
				parts.append([sleeve,Transform3D(Basis(Vector3.RIGHT,d,Vector3.RIGHT.cross(d)),pivot*MeshKit.MM)])
	# Longitudinal webs join the central bosses without filling the open pockets.
	for side in [-1.0,1.0]:
		for j in 3:
			var x := (j-1)*S.BORE_SPACING
			MeshKit.sweep(PackedVector3Array([Vector3(x-32,331,side*19),Vector3(x+32,331,side*19)]),
				5,16,5,12,true,shell)
		_cam_box(parts,shell,side,exhaust_wall)
		_head_end(parts,side)
	parts.append([MeshKit._finish(shell),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


## Thin raised diamond pattern on the intake casting, stepped outer rails and
## recessed inter-port windows. The exhaust side has rectangular mouths.
static func _cam_box(parts: Array, st: SurfaceTool, side: float, exhaust_wall: SurfaceTool) -> void:
	# The scanned inlet and exhaust planes sit only 94.05 and 92.08 mm
	# off axis. Keep the rough side wall behind both bolt lands.
	var front := side < 0
	var y := InductionParts.PORT_Y if front else TurboParts.PORT_Y
	var bore_z := InductionParts.HEAD_FACE_Z if front else TurboParts.FLANGE_Z
	var outer := 111.0 if front else 109.0
	var root := 95.5
	var rail_y := HEAD_TOP-7
	var section := PackedVector2Array([Vector2(77,310),Vector2(81,310),
		Vector2(86,321),Vector2(88,339),Vector2(root,rail_y-2),Vector2(97,rail_y),
		Vector2(outer-17,rail_y),Vector2(80,343),Vector2(77,327)])
	for i in section.size(): section[i].x *= -side
	var flank := [MeshKit.extrude(section,426),Transform3D(RotatingParts.yz_plane(),Vector3.ZERO)]
	if front:
		parts.append(flank)
	else:
		# PL 11-9 Fig. 13. The upper taps cross the foot of the cam
		# gallery, the lower ones cross the side wall. Bore only these
		# two surfaces, leaving the port bowls and cam wells untouched.
		var backing := MeshKit.merge([flank,[MeshKit._finish(exhaust_wall)]])
		var cuts := []
		for pt:Vector2 in mount_pattern(false):
			var face := Vector3(pt.x,y+pt.y,bore_z)
			cuts.append([face,Vector3.BACK,EXHAUST_TAP_R+.1,-22.,0.])
		parts.append([preload("res://scripts/parts/fuel_system.gd").port_shell(backing,cuts)])
	# Separate, continuous machined ledge. A blind counterbore follows
	# each cover bolt below the sealing surface.
	var taps := []
	var centre_z := (outer-10)*side
	for x in [-172,0,172]:
		taps.append(MeshKit.circle(3.55,Vector2(x,side*101-centre_z),24))
		var boss := PackedVector2Array([Vector2(0,0),Vector2(7,0),Vector2(10,8),
			Vector2(10,14),Vector2(3.55,14),Vector2(3.55,4),Vector2(0,2)])
		parts.append([MeshKit.lathe(boss,32,false),Transform3D(Basis(),Vector3(x,rail_y-14,side*101)*MeshKit.MM)])
	var rail := _drilled(_flange_boundary(MeshKit.rounded_rect(428,20,4)),taps,7)
	parts.append([rail,Transform3D(FLAT,Vector3(0,HEAD_TOP-3.5,centre_z)*MeshKit.MM)])
	# The shallow crosshatch follows the cast surface. EngineMaterial
	# supplies its normal relief without freestanding rods or wire ends.
	# Individual tapered ribs tie the machined pad to the deck, with
	# enough clearance under each mounting ear for the socket.
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		for sign_x in [-1,1]:
			var dx: float = sign_x*22
			MeshKit.sweep(PackedVector3Array([Vector3(cx+dx,244,side*78),Vector3(cx+dx,249,side*80),
				Vector3(cx+dx,y-17,side*82)]),PackedFloat32Array([2,3,4]),
				PackedFloat32Array([3,4,5]),3,12,true,st,Vector3.BACK)
	parts.append_array(manifold_pads(front,true))
	for pt in mount_pattern(front):
		if front and pt.x < -170: continue # also the lower coolant housing ear
		var center := Vector3(pt.x,y+pt.y,bore_z-side*10)
		var r := 4. if front else EXHAUST_TAP_R
		var boss := PackedVector2Array([Vector2(0,-15),Vector2(r,-15),Vector2(r,0),
			Vector2(8.4,0),Vector2(9,-3),Vector2(9.6,-17),Vector2(0,-18)])
		parts.append([MeshKit.lathe(boss,28),Transform3D(Basis(Vector3.RIGHT,side*PI/2),center*MeshKit.MM)])
	for x in [-193,193]:
		var land := PackedVector2Array([Vector2(0,0),Vector2(12,0),Vector2(10,11),
			Vector2(9.5,12),Vector2(4.5,12),Vector2(4,11.5),Vector2(4,2),Vector2(0,1)])
		parts.append([MeshKit.lathe(land,32,false),Transform3D(Basis(Vector3.RIGHT,side*PI/2),
			Vector3(x,335,side*84)*MeshKit.MM)])


const CMP_X := 222.0
const CMP_SPAN := 29.0
const CMP_DROP := -4.0


## The split at each end follows both cam bores, leaving the shaft axes clear.
static func _head_end(parts: Array, side: float) -> void:
	var xf := Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*side*211*MeshKit.MM)
	# Recess the timing end alongside the rectangular water jacket. The
	# socket itself forms the outer corner of the lower casting.
	var edge := 56.0 if side<0 else PORT_WALL
	var shape := PackedVector2Array([Vector2(-PORT_WALL,HEAD_DECK_Y+.15),Vector2(edge,HEAD_DECK_Y+.15),
		Vector2(edge,309),Vector2(80,310),Vector2(87,333),Vector2(89,340),
		Vector2(103,HEAD_TOP-7),Vector2(103,HEAD_TOP),Vector2(90,HEAD_TOP)])
	for intake in [true,false]:
		var cc := Valvetrain.cam_center(intake)
		var centre := Vector2(-cc.y,cc.x)
		var start := asin((centre.y-HEAD_TOP)/19.5)
		var notch := MeshKit.circle(19.5,centre,28,PI+start,TAU-start)
		notch.reverse()
		shape.append_array(notch)
		if intake and side>0:
			_cmp_register(parts,cc)
			continue
		var collar := MeshKit.lathe(PackedVector2Array([Vector2(13.15,0),Vector2(24,0),
			Vector2(27,3),Vector2(27,9),Vector2(24,12),Vector2(18.1,12),Vector2(18.1,6),
			Vector2(13.15,6),Vector2(13.15,0)]),48,false)
		parts.append([collar,Transform3D(Basis(Vector3.BACK,-side*PI/2),Vector3(208*side,cc.x,cc.y)*MeshKit.MM)])
	shape.append_array(PackedVector2Array([Vector2(-90,HEAD_TOP),Vector2(-101,HEAD_TOP),
		Vector2(-101,HEAD_TOP-7),Vector2(-88,340),Vector2(-86,322),Vector2(-PORT_WALL,307)]))
	parts.append([MeshKit.extrude(shape,8),xf])
	var bosses := [Vector2(0,265),Vector2(-29,337),Vector2(29,337),Vector2(67,304)]
	if side>0: bosses.append_array([Vector2(-69,304),Vector2(-69,259)])
	for p in bosses:
		var r := 14.48 if p.x==0 else (7.21 if p.y==337 else 4.2)
		var profile := PackedVector2Array([Vector2(0,0),Vector2(r+5,0),Vector2(r+5,6),
			Vector2(r+4,12),Vector2(r+3.5,13),Vector2(r+.7,13),Vector2(r,12.35),
			Vector2(r,6),Vector2(0,6)])
		parts.append([MeshKit.lathe(profile,36,false),Transform3D(
			Basis(Vector3.BACK,-side*PI/2),Vector3(210*side,p.y,p.x)*MeshKit.MM)])


const COVER_OUTER := [Vector2(-172,-101),Vector2(0,-101),Vector2(172,-101),
	Vector2(-172,101),Vector2(0,101),Vector2(172,101)]
const COVER_PLATEAU := 22.0
const COVER_FRONT := 39.0
const COVER_BACK := 42.0
const COVER_PLUG_Z := -2.0
const COVER_BORE_R := 13.2
const COVER_FILLER_R := 18.5
const COVER_FILLER_X := -174.0
const PCV_LIP := Vector3(-193.0, HEAD_TOP + 44, -15)
const PCV_BORE := 8.45
const COVER_FILLER_Z := -65.0
const COIL_Z := 60.0
const COIL_MOUNT_X := 31.0
const COIL_MOUNT_Z := 29.0
const COVER_PLUG_RIM := 12.0


static func _cover_well_width(x: float) -> float:
	var dist := INF
	for c in 4:
		dist = minf(dist, absf(x - RotatingParts.cyl_x(c)))
	return 13.5 + 16.5 * exp(-pow(dist / 24.0, 2.0))


static func _cover_profile(x: float, rear: bool) -> PackedVector2Array:
	var half_well := _cover_well_width(x)
	var bore := 0.0
	for c in 4:
		var dx := x - RotatingParts.cyl_x(c)
		bore = maxf(bore, sqrt(maxf(0.0, COVER_BORE_R * COVER_BORE_R - dx * dx)))
	var y := COVER_PLATEAU
	var edge := 104.0 - 8.0 * smoothstep(194.0, 213.0, absf(x))
	if rear:
		var baffle := 1.0 - smoothstep(-61.0, -46.0, x)
		var roof := COVER_BACK + 18.0 * baffle - 4.0 * smoothstep(198.0, 213.0, absf(x))
		edge += 3.0*baffle - 6.0*(1.0-smoothstep(5,17,minf(absf(x),absf(absf(x)-172))))
		return PackedVector2Array([
			Vector2(COVER_PLUG_Z + bore, y), Vector2(half_well - 4.0, y),
			Vector2(half_well + 1.0, y + 2.0), Vector2(half_well + 6.0, roof - 5.0),
			Vector2(half_well + 11.0, roof - 0.6), Vector2(edge - 12.0, roof),
			Vector2(edge - 6.0, roof - 2.0), Vector2(edge - 3.0, roof - 9.0),
			Vector2(edge - 2.0, 13.0), Vector2(edge, 10.0), Vector2(edge, 2.0)])
	# A flat pocket beside No. 1 carries the late quarter-turn PCV socket.
	var pcv_dx := x-PCV_LIP.x
	half_well = lerpf(half_well,24,1.0-smoothstep(9,19,absf(pcv_dx)))
	var pcv := sqrt(maxf(0.0,PCV_BORE*PCV_BORE-pcv_dx*pcv_dx))
	var center := clampf(PCV_LIP.z,-half_well-1,COVER_PLUG_Z-bore)
	var filler_dx := x - COVER_FILLER_X
	var filler := sqrt(maxf(0.0, COVER_FILLER_R * COVER_FILLER_R - filler_dx * filler_dx))
	var boss_distance := minf(absf(x), absf(absf(x) - 171.0))
	edge -= 5.0 * (1.0 - smoothstep(5.0, 18.0, boss_distance))
	var front := COVER_FRONT - 3.0 * smoothstep(199.0, 213.0, absf(x))
	# The front deck is split at the filler centre, creating a real hole into the neck.
	return PackedVector2Array([
		Vector2(COVER_PLUG_Z - bore, y), Vector2(center+pcv,y), Vector2(center-pcv,y),
		Vector2(-half_well - 1.0, y),
		Vector2(-half_well - 5.0, y + 2.0), Vector2(-half_well - 10.0, front - 4.0),
		Vector2(-half_well - 14.0, front), Vector2(COVER_FILLER_Z + filler, front),
		Vector2(COVER_FILLER_Z - filler, front), Vector2(-edge + 10.0, front),
		Vector2(-edge + 5.0, front - 2.0), Vector2(-edge + 4.0, front - 8.0),
		Vector2(-edge + 4.0, 25.0), Vector2(-edge + 1.0, 23.0),
		Vector2(-edge + 4.0, 21.0), Vector2(-edge + 4.0, 18.0),
		Vector2(-edge, 16.0), Vector2(-edge + 3.0, 14.0),
		Vector2(-edge + 3.0, 11.0), Vector2(-edge, 9.0), Vector2(-edge, 2.0)])


# Cross the split end caps above the cam axes instead of through them.
static func _seal_arch(intake: bool, height: float) -> PackedVector2Array:
	var cc := Valvetrain.cam_center(intake)
	var radius := 26.0 + height
	var tilt := asin((HEAD_TOP+height-cc.x)/radius)
	var curve := MeshKit.circle(radius,Vector2(cc.y,cc.x-HEAD_TOP),36,tilt,PI-tilt)
	if intake: curve.reverse()
	return curve


static func _cover_closure() -> ArrayMesh:
	var cuts := PackedFloat32Array()
	for i in 143:
		cuts.append(lerpf(-213.0, 213.0, float(i) / 142.0))
	for c in 5:
		var cx := RotatingParts.cyl_x(c) if c < 4 else COVER_FILLER_X
		var radius := COVER_BORE_R if c < 4 else COVER_FILLER_R
		for i in 25:
			cuts.append(cx + radius * cos(PI * i / 24.0))
	for i in 25:
		cuts.append(PCV_LIP.x+PCV_BORE*cos(PI*i/24.0))
	cuts.sort()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rear in [true, false]:
		var previous := PackedVector3Array()
		var last_x := -INF
		for x in cuts:
			if x - last_x < 0.001:
				continue
			var shape := _cover_profile(x, rear)
			var section := PackedVector3Array()
			for p in shape:
				section.append(Vector3(x, HEAD_TOP + p.y, p.x) * MeshKit.MM)
			for j in previous.size() - 1:
				if not rear and j in [1,7]:
					continue
				var vertices := [previous[j], section[j], section[j + 1], previous[j], section[j + 1], previous[j + 1]]
				if rear:
					vertices.reverse()
				for p in vertices:
					st.add_vertex(p)
			last_x = x
			previous = section
		# The two end walls are the same cast sections as the top skin.
		for x in [-213.0, 213.0]:
			var outline := PackedVector2Array()
			for p in _cover_profile(x, rear):
				if outline.is_empty() or p.distance_squared_to(outline[-1]) > 0.00001:
					outline.append(p)
			outline.append_array(_seal_arch(not rear,2.0))
			outline.append(Vector2(COVER_PLUG_Z, 2.0))
			MeshKit.extrude(outline, 2.2, st, Transform3D(
				Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, HEAD_TOP, 0) * MeshKit.MM))
	return MeshKit._finish(st)


static func cam_cover() -> ArrayMesh:
	var parts := [[_cover_closure(), Transform3D.IDENTITY]]
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	for p in COVER_OUTER:
		var shape := PackedVector2Array([Vector2(5.2, 0), Vector2(10.5, 0), Vector2(11.5, 3),
			Vector2(10.2, 9), Vector2(8.1, 11), Vector2(5.2, 11), Vector2(5.2, 0)])
		parts.append([MeshKit.lathe(shape, 24), Transform3D(Basis(), Vector3(p.x, HEAD_TOP, p.y) * MeshKit.MM)])
	for c in 4:
		var rim := PackedVector2Array([Vector2(COVER_BORE_R, -6.0), Vector2(19.2, -2.0),
			Vector2(19.2, 1.0), Vector2(17.0, 6.0), Vector2(16.2, 10.5),
			Vector2(15.1, COVER_PLUG_RIM), Vector2(COVER_BORE_R, COVER_PLUG_RIM),
			Vector2(COVER_BORE_R, -6.0)])
		parts.append([MeshKit.lathe(rim, 40), Transform3D(Basis(), Vector3(RotatingParts.cyl_x(c),
			HEAD_TOP + COVER_PLATEAU, COVER_PLUG_Z) * MeshKit.MM)])
	for x in [-COIL_MOUNT_X, COIL_MOUNT_X]:
		for z in [COIL_Z - COIL_MOUNT_Z, COIL_Z + COIL_MOUNT_Z]:
			parts.append([MeshKit.frame_plate(MeshKit.circle(7.4), MeshKit.circle(3.2), 12.0),
				Transform3D(flat, Vector3(x, HEAD_TOP + COVER_BACK - 1.0, z) * MeshKit.MM)])
	for x in [-174.0,0.0,174.0]:
		parts.append([MeshKit.frame_plate(MeshKit.circle(8.8), MeshKit.circle(4.8), 5.0),
			Transform3D(flat, Vector3(x, HEAD_TOP + COVER_PLATEAU + 1.0, 0.0) * MeshKit.MM)])
	var filler := PackedVector2Array([Vector2(COVER_FILLER_R, -3), Vector2(21.5, -1),
		Vector2(21.5, 3), Vector2(20.1, 6), Vector2(17.5, 6), Vector2(17.5, -3)])
	parts.append([MeshKit.lathe(filler, 40), Transform3D(Basis(),
		Vector3(COVER_FILLER_X, HEAD_TOP + COVER_FRONT, COVER_FILLER_Z) * MeshKit.MM)])
	var socket := PackedVector2Array([Vector2(PCV_BORE,-22),Vector2(12.3,-22),
		Vector2(11.8,-18),Vector2(10.7,-10),Vector2(10.7,-1),Vector2(10,0),
		Vector2(PCV_BORE,0),Vector2(PCV_BORE,-22)])
	parts.append([MeshKit.lathe(socket,48),Transform3D(Basis(),PCV_LIP*MeshKit.MM)])
	# The nipple stands proud of the cover and passes above the cam
	# sensor (refs 00-engine-bay/05, 06-cam-cover/05). Height is a photo fit.
	var breather := PackedVector3Array([Vector3(130, HEAD_TOP + BREATHER_Y - 1, -66),
		Vector3(139, HEAD_TOP + BREATHER_Y, -66), Vector3(190, HEAD_TOP + BREATHER_Y, -66),
		Vector3(205, HEAD_TOP + BREATHER_Y, -66), Vector3(216, HEAD_TOP + BREATHER_Y, -66),
		Vector3((BLOCK_LEN - 24) * 0.5 + 26, HEAD_TOP + BREATHER_Y, -66)])
	parts.append([MeshKit.tube(breather, PackedFloat32Array([3.0, 10.2, 10.2, 8.4, 7.0, 6.7]), 24, false),
		Transform3D.IDENTITY])
	return MeshKit.merge(parts)


const BREATHER_Y := 52.5
static var PCV_DIR := Vector3(-.87,0,-.49).normalized()


## Intersect the elbow bore with each wall of the upright. The same rim
## points join the inside, outside and lateral port without a blind plug.
static func _pcv_elbow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_y in [-1,1]:
		var previous := PackedVector3Array()
		for r in [3.0,7.0]:
			var edge := PackedVector3Array()
			var rim := PackedVector3Array()
			var arc := asin(2.85/r)
			for i in 56:
				var a := -PI/2+i*PI/16.0
				var theta := asin(2.85*sin(a)/r) if i<=16 else arc+(TAU-2*arc)*(i-16)/40
				var v: Vector3 = (PCV_DIR*cos(theta)+PCV_DIR.cross(Vector3.UP)*sin(theta))*r
				var offset := 2.85*cos(a) if i<=16 else 0.0
				edge.append(v+Vector3.UP*(7.6 if sign_y<0 else 21.0))
				rim.append(v+Vector3.UP*(16.4+sign_y*offset))
			st.set_smooth_group(0)
			if sign_y<0: _strip(st,edge,rim)
			else: _strip(st,rim,edge)
			st.set_smooth_group(1)
			if not previous.is_empty(): _strip(st,previous,rim.slice(0,17),false)
			previous = rim.slice(0,17)
	return MeshKit._finish(st)


## MP 98/4626 and 4627, Mopar 4884479AB. Late aluminum turbo cover with
## a quarter-turn plastic elbow, stepped ears and violet O-ring. The early
## threaded valve described in the general cover procedure is a different part.
static func cover_pcv_valve() -> Dictionary:
	var root := Transform3D(Basis(),PCV_LIP*MeshKit.MM)
	var stem := PackedVector2Array([Vector2(3,7.6),Vector2(3,-14),Vector2(5,-14),Vector2(5,-13.3),
		Vector2(6.8,-13.3),Vector2(7.35,-12.6),Vector2(7.35,-5.65),Vector2(6.3,-5.65),
		Vector2(6.3,-3.3),Vector2(7.4,-3.3),Vector2(7.4,1.9),Vector2(7.65,3.4),
		Vector2(7.65,6.2),Vector2(7,7.6)])
	var top := PackedVector2Array([Vector2(7,21),Vector2(6.8,22.4),
		Vector2(5.8,23.1),Vector2(0,23.1),Vector2(0,21),Vector2(3,21)])

	var body := [[MeshKit.lathe(stem,40),root],[MeshKit.lathe(top,40),root],[_pcv_elbow(),root]]
	body.append([MeshKit.frame_plate(MeshKit.circle(10.55,Vector2.ZERO,6),
		MeshKit.circle(5.9,Vector2.ZERO,6),2.4),root*Transform3D(FLAT,Vector3.UP*1.2*MeshKit.MM)])
	for side in [0,1]:
		var ear := MeshKit.circle(8.14,Vector2.ZERO,10,-.6,.6)
		ear.append_array(MeshKit.circle(7.05,Vector2.ZERO,10,.6,-.6))
		var turn := Basis(Vector3.UP,side*PI)
		body.append([MeshKit.extrude(ear,2.8),root*Transform3D(turn*FLAT,Vector3.DOWN*10.45*MeshKit.MM)])
		body.append([MeshKit.box(Vector3(1.1,3.8,1.8),Vector3(6.75,-9.25,-3.0)),root*Transform3D(turn,Vector3.ZERO)])
	# The short two-barb outlet points diagonally toward the timing cover.
	var barb := PackedVector2Array([Vector2(2.85,5),Vector2(4.45,5),Vector2(4.45,8),
		Vector2(4.05,9),Vector2(4.05,15),Vector2(4.6,15),Vector2(4,17.8),
		Vector2(4.5,18.1),Vector2(3.85,21.4),Vector2(2.85,21.4),Vector2(2.85,5)])
	var out := Basis(Quaternion(Vector3.UP,PCV_DIR))
	body.append([MeshKit.lathe(barb,32),root*Transform3D(out,Vector3.UP*16.4*MeshKit.MM)])
	var seal := MeshKit.circle(1.04,Vector2(7.35,-4.47),14)
	seal.append(seal[0])
	return {"body":MeshKit.merge(body),"seal":MeshKit.merge([[MeshKit.lathe(seal,40),root]])}


## Filler seat at the top of the raised lip on the cam cover.
const OIL_LIP := Vector3(COVER_FILLER_X, HEAD_TOP + COVER_FRONT + 6, COVER_FILLER_Z)

## Owner's bare factory cover photos: compact, extended lettering on the flat front deck.
static func cam_cover_text(line: int) -> Dictionary:
	var mesh := TextMesh.new()
	mesh.font = preload("res://assets/fonts/Michroma-Regular.ttf")
	mesh.text = "2.4L TURBO" if line == 0 else "16 VALVE TWIN CAM"
	mesh.font_size = 128
	mesh.pixel_size = MeshKit.MM
	mesh.depth = 0.0025
	mesh.curve_step = 2.0
	var box := mesh.get_aabb()
	var center := box.get_center()
	var height := (15.8 if line == 0 else 9.6) * MeshKit.MM
	var width := (237.0 if line == 0 else 218.0) * MeshKit.MM
	var basis := Basis(Vector3.RIGHT * (width / box.size.x), Vector3.BACK * (height / box.size.y), Vector3.UP)
	var anchor := Vector3(-7.0, HEAD_TOP + COVER_FRONT + 0.9, -55.5 if line == 0 else -72.2)
	return {"mesh": mesh, "xf": Transform3D(basis, anchor * MeshKit.MM - basis * Vector3(center.x, center.y, 0))}


## Owner's coil close-ups and Modern Performance assembly photo. The two
## winding rows share a low potted base. Each tower pair points along X.
static func coil_center() -> Vector3:
	return Vector3(0, HEAD_TOP + COVER_BACK + 23.0, COIL_Z)


## End of the plastic tower, under the wire boot.
static func coil_tower(c: int) -> Vector3:
	var side := -1.0 if c < 2 else 1.0
	var rear_row := c == 0 or c == 3
	return coil_center() + Vector3(side * 57.0, 14.0, 15.0 if rear_row else -15.0)


## VIN S ignition Figs. 11-13 and the supplied coil and cable close-ups.
## Left/right pairs leave the towers axially and turn down into the plug boots.
static func lead_path(c: int) -> PackedVector3Array:
	var tip := coil_tower(c)
	var s := signf(tip.x)
	var path := PackedVector3Array([tip + Vector3.RIGHT * s * 35.0])
	var end := Vector3(RotatingParts.cyl_x(c), HEAD_TOP + COVER_PLATEAU + COVER_PLUG_RIM + 16, COVER_PLUG_Z)
	var outer := c == 0 or c == 3
	var shoulder := Vector3(s * (153.0 if outer else 115.0), tip.y + (2.0 if outer else 5.0), 35.0 if outer else 19.0)
	var tangent := Vector3(5, 0, -27) if outer else Vector3(-7, 0, -15)
	tangent.x *= s
	MeshKit.append_bend(path, path[0] + Vector3.RIGHT * s * (34.0 if outer else 19.0), shoulder - tangent, shoulder)
	MeshKit.append_bend(path, shoulder + tangent, end + Vector3.UP * (24 if outer else 37), end)
	return path


static func coil_and_wires() -> Dictionary:
	var cc := coil_center()
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var pack := []
	var hardware := []
	var terminals := []
	var wires := []
	var rubber := []
	# Potting tray, mould parting line, corner inserts and fasteners.
	for layer in [Vector3(73, 67, 16.6), Vector3(74.2, 68.2, 1.4)]:
		pack.append(MeshKit.plate(MeshKit.rounded_rect(layer.x, layer.y, 8), layer.z,
			Transform3D(flat, cc + Vector3.DOWN * (9.7 if layer.z > 2 else 0.7))))
	for x in [-COIL_MOUNT_X, COIL_MOUNT_X]:
		for z in [-COIL_MOUNT_Z, COIL_MOUNT_Z]:
			var foot := cc + Vector3(x, -9, z)
			pack.append([MeshKit.frame_plate(MeshKit.circle(8.2), MeshKit.circle(4.6), 18.5),
				Transform3D(flat, foot * MeshKit.MM)])
			hardware.append([MeshKit.frame_plate(MeshKit.circle(5.5), MeshKit.circle(3.1), 19),
				Transform3D(flat, foot * MeshKit.MM)])
			hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(4.6, 4.3), 6, false),
				Transform3D(Basis(), (foot + Vector3.UP * 11.5) * MeshKit.MM)])
	for z in [-15.0, 15.0]:
		var winding := PackedVector3Array([cc + Vector3(-18, 6, z), cc + Vector3(18, 6, z)])
		pack.append([MeshKit.sweep(winding, 14.5, 14, 2.3, 32), Transform3D.IDENTITY])
		for s in [-1.0, 1.0]:
			pack.append(MeshKit.plate(MeshKit.rounded_rect(18, 19, 2), 7,
				Transform3D(flat, cc + Vector3(21*s, 3.5, z))))
			pack.append(MeshKit.plate(MeshKit.rounded_rect(9, 14.8, 1.7), 22,
				Transform3D(flat, cc + Vector3(19.5*s, 11, z))))
			pack.append([MeshKit.lathe(RotatingParts._cyl_profile(3.7, 4.0), 24),
				Transform3D(Basis(), (cc + Vector3(s*7.8, 20.2, z)) * MeshKit.MM)])
	for x in [-13.0, 13.0]:
		var rail := PackedVector3Array([cc + Vector3(x,11,-31), cc + Vector3(x,11,31)])
		pack.append([MeshKit.sweep(rail, 5.6, 11.0, 12.0, 32), Transform3D.IDENTITY])
	# Low-voltage socket at the transmission end, with two latch guides.
	var socket_basis := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var socket := cc + Vector3(46.0, -9.0, 0.0)
	pack.append([MeshKit.frame_plate(MeshKit.rounded_rect(23, 14, 3), MeshKit.rounded_rect(19, 10, 2.4), 21),
		Transform3D(socket_basis, socket * MeshKit.MM)])
	for z in [-3.5, 3.5]:
		pack.append([MeshKit.box(Vector3(16, 2.4, 1.5), socket + Vector3(0, 7.7, z)), Transform3D.IDENTITY])
	for z in [-5.4, 0.0, 5.4]:
		terminals.append([MeshKit.box(Vector3(14.0, 1.1, 1.4), socket + Vector3(-3, 0, z)), Transform3D.IDENTITY])
	var tower := MeshKit.lathe(PackedVector2Array([Vector2(0,-4), Vector2(6,-4), Vector2(5.7,1),
		Vector2(5.1,30), Vector2(3,30), Vector2(0,28)]), 32)
	var terminal := MeshKit.lathe(PackedVector2Array([Vector2(0,-4), Vector2(3,-4), Vector2(3,3),
		Vector2(2.5,3.6), Vector2(3,4.3), Vector2(3,7), Vector2(2.2,8.3), Vector2(0,8.3)]), 24)
	var coil_boot := MeshKit.lathe(PackedVector2Array([Vector2(5.6,-17), Vector2(8.4,-17),
		Vector2(8.7,-16.3), Vector2(8.5,-9), Vector2(7.8,3), Vector2(7,3.4), Vector2(6.8,4),
		Vector2(6.1,24), Vector2(5.6,24.5), Vector2(5.4,35), Vector2(5,36), Vector2(3.4,36),
		Vector2(3.4,9), Vector2(5.6,8), Vector2(5.6,-17)]), 28)
	# The long sleeve centres on the plug, the stepped dust shield seats on the well.
	var depth := HEAD_TOP + COVER_PLATEAU + COVER_PLUG_RIM - PLUG_TIP_Y - 38
	var plug_boot := MeshKit.lathe(PackedVector2Array([Vector2(6.2,-depth),Vector2(9,-depth),
		Vector2(9,-31),Vector2(10.4,-28),Vector2(10.4,0.12),Vector2(15.85,0.12),Vector2(17.1,-3),
		Vector2(17.8,-3),Vector2(17.8,1),Vector2(16,3),Vector2(12,4),Vector2(11,5),Vector2(11,10),
		Vector2(13,11),Vector2(13,14),Vector2(12,15),Vector2(6,15),Vector2(5,17),
		Vector2(3.4,18),Vector2(0,18),Vector2(0,-depth+35),Vector2(6.2,-depth+35),Vector2(6.2,-depth)]), 36)
	# The cast well lip is 2 mm forward of the plug axis. Centre the deep
	# socket on the insulator, leaving the dust shield concentric with the lip.
	var sleeve := plug_boot.surface_get_arrays(0)
	var verts: PackedVector3Array = sleeve[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i].z -= COVER_PLUG_Z * MeshKit.MM * smoothstep(31, depth-35, -verts[i].y / MeshKit.MM)
	sleeve[Mesh.ARRAY_VERTEX] = verts
	plug_boot.clear_surfaces()
	plug_boot.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sleeve)
	for c in 4:
		var tip := coil_tower(c)
		var side := signf(tip.x)
		var basis := Basis(Vector3.BACK, -PI * 0.5 * side)
		pack.append([tower, Transform3D(basis, (tip - Vector3.RIGHT * side * 30) * MeshKit.MM)])
		terminals.append([terminal, Transform3D(basis, tip * MeshKit.MM)])
		rubber.append([coil_boot, Transform3D(basis, tip * MeshKit.MM)])
		var cap := Vector3(RotatingParts.cyl_x(c), HEAD_TOP + COVER_PLATEAU + COVER_PLUG_RIM, COVER_PLUG_Z)
		rubber.append([plug_boot, Transform3D(Basis(), cap * MeshKit.MM)])
		for a in 6:
			var turn := Basis(Vector3.UP, a * TAU / 6)
			rubber.append([MeshKit.box(Vector3(2, 21, 1.8)), Transform3D(turn, (cap + turn * Vector3(0,-14,10.5)) * MeshKit.MM)])
		wires.append([MeshKit.tube(lead_path(c), 3.5, 18, false), Transform3D.IDENTITY])
	return {"pack": MeshKit.merge(pack), "wires": MeshKit.merge(wires), "boots": MeshKit.merge(rubber),
		"terminals": MeshKit.merge(terminals), "hardware": MeshKit.merge(hardware)}


## 2005 FSM Figs. 99-101, 118-119, refs/32-oil-filter-housing/01,06.
## The two oil ports share one cast elbow with a round cooler seat.
static func oil_filter() -> Dictionary:
	var mount := OIL_ADAPTER_MOUNT
	var seat := OIL_SEAT
	var rear := Basis(Vector3.RIGHT, PI / 2)
	var gasket := [adapter_face(1.6, 0.8, 7.4)]
	var adapter := [adapter_face(8, 5.6)]
	const AdapterBolt = preload("res://scripts/parts/flange_bolt.gd")
	var screw:=AdapterBolt.make(6,1,25,7.6,7) # EDV oiling plate 6102041AA
	var bolts := []
	for p in ADAPTER_BOLTS:
		var centre := mount + Vector3(p.x, p.y, 9.6)
		bolts.append(AdapterBolt.place(screw,centre,Vector3.BACK))
	for p in ADAPTER_PORTS:
		var ring := MeshKit.frame_plate(MeshKit.circle(10.6), MeshKit.circle(7.8), 1.85)
		gasket.append([ring, Transform3D(Basis(), (mount + Vector3(p.x,p.y,0.8)) * MeshKit.MM)])
		var root := mount + Vector3(p.x, p.y, 9)
		var leg := PackedVector3Array([root])
		MeshKit.append_bend(leg, root + Vector3.BACK * 36, seat + Vector3(-39,p.y,0), seat + Vector3(-9,p.y,0))
		adapter.append([MeshKit.tube(leg, 7.7, 32, false), Transform3D.IDENTITY])
	var elbow := PackedVector3Array([mount + Vector3(-3,0,9)])
	MeshKit.append_bend(elbow, elbow[0] + Vector3.BACK * 36, seat + Vector3.LEFT * 39, seat + Vector3.LEFT * 9)
	adapter.append([MeshKit.sweep(elbow, 12.6, 25.6, 3.1, 40, false), Transform3D.IDENTITY])
	# Machined return socket, oil annulus and the locating tang in Fig. 121.
	var dish := PackedVector2Array([Vector2(10,-17),Vector2(23,-17),Vector2(31,-12),
		Vector2(37,-5),Vector2(38.5,-3),Vector2(38.5,0),Vector2(27,0),
		Vector2(26,-1),Vector2(26,-5),Vector2(15,-5),Vector2(14,-1),
		Vector2(14,0),Vector2(10,0),Vector2(10,-17)])
	adapter.append([MeshKit.lathe(dish,64),Transform3D(RotatingParts.y_to_x(),seat*MeshKit.MM)])
	adapter.append([MeshKit.box(Vector3(6.4,5,4.7),seat+Vector3(-.5,-2,39.9))])
	return {"adapter":MeshKit.merge(adapter),"gasket":MeshKit.merge(gasket),"bolts":MeshKit.merge(bolts)}


## Upper and lower timing covers on the cylinder-1 end, in front of the belt.
static func timing_cover() -> ArrayMesh:
	# outer covers: upper (cams) and lower (crank, pump, tensioner), black plastic shells
	var hull := _belt_outline(16.0)
	var inner := _belt_outline(12.0)
	# Follow the rear plate waist at the water box. The convex envelope
	# bridges the recess and passes through the temperature sender plug.
	for pad in [0.0,4.0]:
		var boundary := PackedVector2Array([Vector2(-200,-100),Vector2(200,-100),
			Vector2(200,202),Vector2(141-pad,202),Vector2(108-pad,243),
			Vector2(104-pad,254),Vector2(112-pad,305),Vector2(140-pad,354),
			Vector2(200,354),Vector2(200,600),Vector2(-200,600)])
		if pad==0: hull=Geometry2D.intersect_polygons(hull,boundary)[0]
		else: inner=Geometry2D.intersect_polygons(inner,boundary)[0]
	var parts := []
	var x_face := Valvetrain.BELT_X - 24.0
	# Fig. 128. The upper section can come off with the bracket installed.
	# The lower section fits around the three cast pedestal sleeves.
	for half in [[240.0, 600.0], [-200.0, 238.0]]:
		var band := PackedVector2Array([Vector2(-400, half[0]), Vector2(400, half[0]), Vector2(400, half[1]), Vector2(-400, half[1])])
		var face := Geometry2D.intersect_polygons(hull, band)
		if face.is_empty():
			continue
		var holes := [MeshKit.circle(23)] if half[0]<0 else []
		if half[0]<0:
			for p in PEDESTAL_STATIONS: holes.append(MeshKit.circle(10.35,p,36))
		var outline:PackedVector2Array = face[0]
		for pt in FRONT_LOWER if half[0]<0 else FRONT_UPPER:
			var ear := MeshKit.circle(8.2,pt,28)
			if not Geometry2D.is_point_in_polygon(pt,outline):
				# Join an outboard ear to the panel with a short tapered web.
				ear.append_array(MeshKit.circle(7,Vector2(pt.x*.58,pt.y),20))
				ear=Geometry2D.convex_hull(ear)
				ear.resize(ear.size()-1)
			outline=Geometry2D.merge_polygons(outline,ear)[0]
			holes.append(MeshKit.circle(2.7,pt,20))
			var boss := Valvetrain._annulus(2.45,6,21.5)
			parts.append([boss,Transform3D(RotatingParts.y_to_x(),Vector3(x_face+12.75,pt.y,-pt.x)*MeshKit.MM)])
		var skin := _drilled(outline,holes,4)
		parts.append([skin, Transform3D(RotatingParts.yz_plane(), Vector3(x_face, 0, 0) * MeshKit.MM)])
		if half[0]<0:
			# Circular moulded pump clearance on the installed lower cover,
			# visible next to the accessory tensioner in refs/09-timing-cover/10.
			var pump: Vector2 = Valvetrain.belt_pulleys()[1].c
			var boss := PackedVector2Array([Vector2(0,1),Vector2(34,1),Vector2(33,2.6),
				Vector2(30,4.8),Vector2(27,7),Vector2(25,7.5),Vector2(22,7),Vector2(20,6),Vector2(0,6)])
			parts.append([MeshKit.lathe(boss,72),Transform3D(Basis(Vector3.BACK,PI/2),
				Vector3(x_face,pump.x,pump.y)*MeshKit.MM)])
		# side wall: the ring between the two outlines, clipped to the same band, up to the rear cover
		var ring_o := Geometry2D.intersect_polygons(hull, band)
		var ring_i := Geometry2D.intersect_polygons(inner, band)
		if not ring_o.is_empty() and not ring_i.is_empty():
			for w in Geometry2D.clip_polygons(ring_o[0], ring_i[0]):
				var depth := 42.5 if half[0]>0 else 23.8
				parts.append([MeshKit.extrude(w, depth), Transform3D(RotatingParts.yz_plane(), Vector3(x_face + depth*0.5, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Belt-drive outline in the cover's (u = -z, v = y) plane, offset outward by `pad` mm.
static func _belt_outline(pad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in Valvetrain.belt_pulleys():
		var c: Vector2 = p["c"]
		pts.append_array(MeshKit.circle(p["r"] + pad, Vector2(-c.y, c.x), 20))
	var hull := Geometry2D.convex_hull(pts)
	hull.remove_at(hull.size() - 1)
	return hull


## Black plastic rear timing cover between the belt and the engine (hourglass outline).
static func timing_backplate() -> ArrayMesh:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for p in Valvetrain.belt_pulleys():
		var c: Vector2 = p["c"]
		var ring := MeshKit.circle(p["r"] + 12.0, Vector2(-c.y, c.x), 20)
		if c.x > 200.0:
			top.append_array(ring)
		else:
			low.append_array(ring)
	# waist: a narrower strip joining the two lobes (hourglass like the factory cover)
	var waist := PackedVector2Array([Vector2(-70, 60), Vector2(90, 60), Vector2(80, 330), Vector2(-60, 330)])
	var poly: PackedVector2Array = Geometry2D.merge_polygons(Geometry2D.convex_hull(top), waist)[0]
	for m in Geometry2D.merge_polygons(poly, Geometry2D.convex_hull(low)):
		if not Geometry2D.is_polygon_clockwise(m) or m.size() > poly.size():
			poly = m
			break
	# Lower edge clears the raised oil pump. Drill the shaft and bearing seats.
	var keep := PackedVector2Array([Vector2(-180,71),Vector2(180,71),Vector2(180,500),Vector2(-180,500)])
	poly = Geometry2D.intersect_polygons(poly,keep)[0]
	var holes := []
	for p in Valvetrain.belt_pulleys():
		if p.name=="crank": continue
		var centre := Vector2(-p.c.y,p.c.x)
		var r := 16.6 if p.name.ends_with("_cam") else 12.6
		if p.name=="water_pump":
			r = 17.2
			for bolt in preload("res://scripts/parts/water_pump.gd").BOLTS:
				var relief := MeshKit.circle(7.3,centre+bolt,32)
				if Geometry2D.is_point_in_polygon(centre+bolt,poly) and Geometry2D.clip_polygons(poly,relief).size()>1:
					holes.append(relief)
				else:
					poly = Geometry2D.clip_polygons(poly,relief)[0]
		if p.name=="tensioner":
			r = 18
			centre += Vector2(-3,2)
		holes.append(MeshKit.circle(r,centre,32))
	# Return tab below the pump and the narrow leg beside the oil passage.
	var tab := PackedVector2Array([Vector2(38,75),Vector2(40,55),Vector2(49,52),Vector2(57,55),Vector2(62,75)])
	poly=Geometry2D.merge_polygons(poly,tab)[0]
	# The fitted permanent bolt stays on the block during cover removal.
	# Two outer lands break out of the panel edge, the others are holes.
	for p in TIMING_STATIONS:
		var relief:=MeshKit.circle(11.15 if p==TENSIONER_EAR else 10.35,p,36)
		var clipped:=Geometry2D.clip_polygons(poly,relief)
		if clipped.size()>1 and Geometry2D.is_point_in_polygon(p,poly):
			holes.append(relief)
		elif not clipped.is_empty():
			poly=clipped[0]
	for p in REAR_SMALL: holes.append(MeshKit.circle(3.35,p,24))
	var yz:=RotatingParts.yz_plane()
	var leg:=MeshKit.circle(9,Vector2(-74,79),24)
	var bores:=[]
	for p in REAR_SHARED:
		leg.append_array(MeshKit.circle(9,p,24))
		bores.append(MeshKit.circle(4.45,p,24))
	leg=Geometry2D.convex_hull(leg)
	leg.resize(leg.size()-1)
	return MeshKit.merge([[_drilled(poly,holes,3),Transform3D(yz,Vector3.LEFT*226*MeshKit.MM)],
		[_drilled(leg,bores,3),Transform3D(yz,Vector3.LEFT*231.5*MeshKit.MM)],
		[MeshKit.box(Vector3(4,10,12),Vector3(-228.5,80,74))]])


static func cover_screws(front:bool) -> ArrayMesh:
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var parts:=[]
	var fastener:=Screw.make(4.8,1.59,25,4.6,5.6) if front else Screw.make(6,1,20,5,6.5)
	for p in FRONT_UPPER+FRONT_LOWER if front else REAR_SMALL:
		parts.append(Screw.place(fastener,Vector3(-272 if front else -227.5,p.y,-p.x),Vector3.LEFT))
	if not front:
		for p in REAR_SHARED:
			parts.append(Screw.place(Screw.make(8,1.25,27,6.5,7.9),Vector3(-233,p.y,-p.x),Vector3.LEFT))
	return MeshKit.merge(parts)


## Stripped engine photo: flanged inlet seat and bent pipe retaining tab.
static func _inlet_retainer() -> ArrayMesh:
	var x_axis := RotatingParts.y_to_x()
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	# The ferrule starts behind the impeller bowl. Clearance around the
	# tube prevents the insert and tube surfaces shimmering at close range.
	var socket := PackedVector2Array([Vector2(15.15,-16),Vector2(19.8,-16),Vector2(20.3,-12),
		Vector2(21,-9),Vector2(22,-2),Vector2(21,0),Vector2(15.15,0),Vector2(15.15,-16)])
	var band := PackedVector2Array([Vector2(14.9,-6), Vector2(16.5,-6), Vector2(17,-5),
		Vector2(17,5), Vector2(16.5,6), Vector2(14.9,6), Vector2(14.9,-6)])
	var tab := PackedVector3Array([Vector3(-155, 127, -139), Vector3(-155, 136, -136),
		Vector3(-150, 145, -125), Vector3(-139, 149, -117),
		Vector3(-126, 149, -113), Vector3(-116, 149, -113)])
	# 2004 EDV plate 7-210 item 8: one 6100274 at the pipe's folded stay.
	var pad:=_drilled(MeshKit.rounded_rect(18,14,5),[MeshKit.circle(3.3,Vector2.ZERO,24)],3.2)
	return MeshKit.merge([
		[MeshKit.lathe(socket, 40), Transform3D(x_axis, INLET_SEAT * MeshKit.MM)],
		[MeshKit.lathe(band, 36), Transform3D(x_axis, (INLET_SEAT + Vector3.RIGHT * 28) * MeshKit.MM)],
		[MeshKit.sweep(tab, 6, 1.6, 4, 12, true, null, Vector3.FORWARD), Transform3D.IDENTITY],
		[pad,Transform3D(Basis(),INLET_STAY*MeshKit.MM)],
		Screw.place(Screw.make(6,1,14,5.2,6.5,true),INLET_STAY+Vector3.FORWARD*1.6,Vector3.FORWARD)])


## 2003-04 FSM Valve Seat: 34.37-34.63 mm intake, 27.06-27.32 mm exhaust,
## 44.5-45 degree seat angle and 0.9-1.3 mm seat width.
static func valve_seats() -> ArrayMesh:
	var parts := []
	for intake in [true, false]:
		var contact_r := _seat_contact_radius(intake)
		var head_r := _valve_head_radius(intake)
		var top_r := _seat_throat_radius(intake)
		# Meet the poppet on the actual 45 degree cone at zero lift.
		# Radial widths project to 1.10 and 0.92 mm along the face.
		var land := 0.78 if intake else 0.65
		var bevel_y := (1.45 if intake else 1.15) + head_r - contact_r
		var rim := _seat_outer_radius(intake)
		var profile := PackedVector2Array([Vector2(rim,0),Vector2(head_r+0.1,0),
			Vector2(head_r+0.1,bevel_y-0.5*(head_r+0.1-contact_r)),
			Vector2(contact_r,bevel_y),Vector2(contact_r-land,bevel_y+land),
			Vector2(top_r,4.0),Vector2(rim,4.0),Vector2(rim,0)])
		var dir := Valvetrain.valve_dir(intake)
		var basis := Basis(Vector3.RIGHT, dir, Vector3.RIGHT.cross(dir))
		var seat_mesh := MeshKit.lathe(profile, 48)
		for c in 4:
			for k in 2:
				parts.append([seat_mesh, Transform3D(basis, Valvetrain.seat(c, intake, k) * MeshKit.MM)])
		var h := Valvetrain.spring_base(intake)
		var nose := 21.0 if intake else 17.0
		var guide := MeshKit.lathe(PackedVector2Array([Vector2(4.05,nose),Vector2(4.7,nose),
			Vector2(5.5,nose+5),Vector2(5.5,h+12.7),Vector2(4.7,h+13.5),
			Vector2(3,h+13.5),Vector2(3,nose+3.4),Vector2(4.05,nose)]),64)
		var foot := MeshKit.lathe(PackedVector2Array([Vector2(5.51,h-1.5), Vector2(14,h-1.5),
			Vector2(14,h),Vector2(7.5,h),Vector2(7.5,h+5),Vector2(6.4,h+6),Vector2(6.4,h+12),
			Vector2(6.9,h+13),Vector2(6.1,h+14),Vector2(3.1,h+14),Vector2(3.1,h+13.5),
			Vector2(5.51,h+13.5),Vector2(5.51,h-1.5)]),28,false)
		for c in 4:
			for k in 2:
				var xf := Transform3D(basis,Valvetrain.seat(c,intake,k)*MeshKit.MM)
				parts.append([guide,xf])
				parts.append([foot,xf])
	return MeshKit.merge(parts)


static func _valve_head_radius(intake: bool) -> float:
	return (S.INTAKE_VALVE_D if intake else S.EXHAUST_VALVE_D) * 0.5


static func _seat_outer_radius(intake: bool) -> float:
	return _valve_head_radius(intake) + (0.16 if intake else 0.9)


static func _seat_contact_radius(intake: bool) -> float:
	return (34.50 if intake else 27.19) * 0.5


static func _seat_throat_radius(intake: bool) -> float:
	return _seat_contact_radius(intake) - 1.6


## A two-dimensional section with one aperture. Sample rays at both the
## standard angles and the outer polygon's corners so the outer edges stay exact.
static func _aperture(outline: PackedVector2Array, centre: Vector2, radius: Vector2, exponent: float) -> Array[PackedVector2Array]:
	var angles := PackedFloat32Array()
	for p in outline:
		angles.append(fposmod((p - centre).angle(), TAU))
	for i in 48:
		angles.append(TAU * i / 48.0)
	angles.sort()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var last := -1.0
	for angle in angles:
		if angle - last < 0.00001:
			continue
		last = angle
		var ray := Vector2.from_angle(angle)
		var hit := INF
		for i in outline.size():
			var a := outline[i] - centre
			var edge := outline[(i + 1) % outline.size()] - outline[i]
			var denom := ray.cross(edge)
			if absf(denom) < 0.00001:
				continue
			var t := a.cross(edge) / denom
			var u := a.cross(ray) / denom
			if t > 0.0 and u >= -0.00001 and u <= 1.00001:
				hit = minf(hit, t)
		var scale := pow(pow(absf(ray.x) / radius.x, exponent) + pow(absf(ray.y) / radius.y, exponent), -1.0 / exponent)
		outer.append(centre + ray * hit)
		inner.append(centre + ray * scale)
	return [outer, inner]


static func _strip(st: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, closed := true) -> void:
	var edges := a.size() if closed else a.size() - 1
	for i in edges:
		var j := (i + 1) % a.size()
		st.add_vertex(a[i] * MeshKit.MM)
		st.add_vertex(b[i] * MeshKit.MM)
		st.add_vertex(b[j] * MeshKit.MM)
		st.add_vertex(a[i] * MeshKit.MM)
		st.add_vertex(b[j] * MeshKit.MM)
		st.add_vertex(a[j] * MeshKit.MM)


static func _plug_notch(outline: PackedVector2Array, sx: float, sz: float, radius: float) -> void:
	for i in range(4, -1, -1):
		var a := PI * i / 8.0
		outline.append(Vector2(sx * cos(a), sz * sin(a)) * radius)


static func _chamber_quadrant(st: SurfaceTool, cx: float, seat: Vector3, dir: Vector3, radius: float) -> void:
	var sx := signf(seat.x - cx)
	var sz := signf(seat.z)
	var rim := PackedVector3Array()
	var foot := PackedVector3Array()
	var outline := PackedVector2Array()
	var roof_slope := 7.2 / absf(seat.z)
	for i in 33:
		var a := PI * i / 64.0
		var p := _chamber_edge(Vector2(sx * cos(a), sz * sin(a)) * (S.BORE * 0.5))
		outline.append(p)
		rim.append(Vector3(cx + p.x, maxf(HEAD_DECK_Y, ROOF_RIDGE_Y - roof_slope * absf(p.y)), p.y))
		foot.append(Vector3(cx + p.x, HEAD_DECK_Y, p.y))
	_plug_notch(outline, sx, sz, 7.0)
	var aperture := _aperture(outline, Vector2(seat.x - cx, seat.z), Vector2(radius, radius * dir.y), 2.0)
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for p in aperture[0]:
		outer.append(Vector3(cx + p.x, maxf(HEAD_DECK_Y, ROOF_RIDGE_Y - roof_slope * absf(p.y)), p.y))
	for p in aperture[1]:
		var y := seat.y - (p.y - seat.z) * dir.z / dir.y
		inner.append(Vector3(cx + p.x, y, p.y))
	st.set_smooth_group(-1)
	_strip(st, outer, inner)
	_strip(st, foot, rim, false)


## The cam box has a continuous floor with individual guide, plug, head-bolt
## and return openings. The three rear drains continue through the casting.
static func _rocker_floor(parts: Array) -> void:
	var holes := []
	for c in 4:
		holes.append(MeshKit.circle(11.5,Vector2(RotatingParts.cyl_x(c),0),32))
		for intake in [true,false]:
			var d := Valvetrain.valve_dir(intake)
			for k in 2:
				var seat := Valvetrain.seat(c,intake,k)
				var where := seat+d*((ROCKER_WELL_Y-seat.y)/d.y)
				holes.append(MeshKit.circle(7.5,Vector2(where.x,where.z),20))
				var height := Valvetrain.spring_base(intake)-1.5
				var pedestal := MeshKit.lathe(PackedVector2Array([Vector2(5.51,43),Vector2(10,43),
					Vector2(13.8,height-5),Vector2(14,height),Vector2(5.51,height),Vector2(5.51,43)]),28)
				parts.append([pedestal,Transform3D(Basis(Vector3.RIGHT,d,Vector3.RIGHT.cross(d)),seat*MeshKit.MM)])
	for j in 5:
		var x := (j-2)*S.BORE_SPACING
		for side in [-1.0,1.0]:
			holes.append(MeshKit.circle(6.6,Vector2(x,side*HEAD_BOLT_Z),24))
			var tower := MeshKit.lathe(PackedVector2Array([Vector2(6.6,HEAD_DECK_Y+6),
				Vector2(11,HEAD_DECK_Y+6),Vector2(12,ROCKER_WELL_Y+9),Vector2(11,ROCKER_WELL_Y+11),
				Vector2(6.6,ROCKER_WELL_Y+11),Vector2(6.6,HEAD_DECK_Y+6)]),24)
			parts.append([tower,Transform3D(Basis(),Vector3(x,0,side*HEAD_BOLT_Z)*MeshKit.MM)])
		if j in [1,2,3]:
			holes.append(MeshKit.circle(6.4,Vector2(x,RETURN_Z),20))
			parts.append([MeshKit.lathe(PackedVector2Array([Vector2(6.4,HEAD_DECK_Y+6),Vector2(10,HEAD_DECK_Y+6),
				Vector2(10,ROCKER_WELL_Y),Vector2(6.4,ROCKER_WELL_Y),Vector2(6.4,HEAD_DECK_Y+6)]),20),
				Transform3D(Basis(),Vector3(x,0,RETURN_Z)*MeshKit.MM)])
	# The intake roof rises above the rocker well. Turn the floor up
	# along the port bank instead of running a flat sheet through it.
	var floor_edge := _at(MeshKit.rounded_rect(420,136,3),Vector2(0,9))
	parts.append([_drilled(floor_edge,holes,4),
		Transform3D(FLAT,Vector3.UP*(ROCKER_WELL_Y-2)*MeshKit.MM)])
	var rise := PackedVector2Array([Vector2(58,ROCKER_WELL_Y-4),
		Vector2(60,ROCKER_WELL_Y-4),Vector2(81,311),Vector2(81,318),
		Vector2(77,318),Vector2(58,ROCKER_WELL_Y)])
	parts.append([MeshKit.extrude(rise,420),Transform3D(RotatingParts.yz_plane(),Vector3.ZERO)])


static func _port_offset(angle: float, half_size: Vector2) -> Vector2:
	var p := Vector2.from_angle(angle)
	return Vector2(signf(p.x) * sqrt(absf(p.x)), signf(p.y) * sqrt(absf(p.y))) * half_size


## Modern Performance Neon SRT-4 gasket comparison and bare 49377-00240
## manifold. XY offsets are scaled from the 96 mm pitch, not drill templates.
## One five-hole intake rail and four individually machined exhaust pads.
static func mount_pattern(intake: bool) -> Array:
	if intake:
		# Five open holes in the scanned intake face. The outer pair lie
		# below the ports, not above them as on the earlier proxy.
		return [Vector2(-177,-38.5),Vector2(-88.5,-15),Vector2(.5,19.5),
			Vector2(89.25,-14.75),Vector2(177.75,-38.25)]
	return [Vector2(-176,34.5),Vector2(-110,34.5),Vector2(-176,-23.5),
		Vector2(-15,34.5),Vector2(-81,-23.5),Vector2(15,34.5),Vector2(81,-23.5),
		Vector2(111,34.5),Vector2(178,34.5),Vector2(178,-22)]


static func port_section(intake: bool, angle: float) -> Vector2:
	if not intake: return _port_offset(angle,EXHAUST_HALF)
	var v := Vector2.from_angle(angle)
	var p := Vector2(signf(v.x)*pow(absf(v.x),0.8)*22,signf(v.y)*pow(absf(v.y),0.8)*17)
	if p.y>0: p.y += 2.6*(1.0-smoothstep(0,6,absf(p.x)))
	return p


# Supply short boundary constraints to _drilled. A single long edge
# across several ports can let the triangulation bridge a scallop.
static func _flange_boundary(edge: PackedVector2Array) -> PackedVector2Array:
	var sampled := PackedVector2Array()
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i+1)%edge.size()]
		var n := ceili(a.distance_to(b)/4.0)
		for j in n: sampled.append(a.lerp(b,float(j)/n))
	return sampled


static func _intake_outline() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-151,-24),Vector2(151,-24),
		Vector2(158,-27),Vector2(167,-39),Vector2(171,-46),Vector2(178,-48),
		Vector2(185,-45),Vector2(187,-39),Vector2(185,-32),Vector2(176,-22),
		Vector2(174,-10),Vector2(174,8),Vector2(169,20),Vector2(158,28),
		Vector2(-158,28),Vector2(-169,20),Vector2(-174,8),Vector2(-174,-10),
		Vector2(-176,-22),Vector2(-185,-32),Vector2(-187,-39),Vector2(-185,-45),
		Vector2(-178,-48),Vector2(-171,-46),Vector2(-167,-39),Vector2(-158,-27)])


static func _manifold_port(c: int, intake: bool, scale := Vector2.ONE) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var cx := RotatingParts.cyl_x(c)
	for i in PORT_SECTIONS:
		ring.append(Vector2(cx,0)+port_section(intake,PI*.5-TAU*i/PORT_SECTIONS)*scale)
	return ring


## PL/SRT-4 service Figs. 122–125 and Modern Performance's Mopar intake
## and exhaust gasket photos. Each is a continuous four-port sheet.
## Thicknesses are visual estimates, including the raised sealing bands.
static func manifold_seal_thickness(intake: bool) -> float:
	return 1.25 if intake else 1.0


static func _exhaust_seal_outline() -> PackedVector2Array:
	var edge := _at(MeshKit.rounded_rect(380,58,10),Vector2(0,-3))
	for pt in mount_pattern(false):
		if pt.y>0:
			edge = Geometry2D.merge_polygons(edge,MeshKit.circle(10,pt))[0]
	var bridge := _at(MeshKit.rounded_rect(36,18,4),Vector2(0,29))
	return Geometry2D.merge_polygons(edge,bridge)[0]


# Slightly crowned embossing on both sides, with the crest tangent to
# the matching machined face. The skirts terminate inside the sheet.
static func _port_bead(c: int, intake: bool, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		var prev := PackedVector3Array()
		for section in [Vector2(0.65,.16),Vector2(1.15,0),Vector2(1.85,0),Vector2(2.4,.16)]:
			var size := Vector2(22,17) if intake else EXHAUST_HALF
			var ring := PackedVector3Array()
			for p in _manifold_port(c,intake,Vector2.ONE+Vector2.ONE*section.x/size):
				ring.append(Vector3(p.x,p.y,side*(thick*.5-section.y)))
			if not prev.is_empty(): _strip(st,prev,ring)
			prev=ring
	return MeshKit._finish(st)


static func manifold_gasket(intake: bool) -> ArrayMesh:
	var side := -1.0 if intake else 1.0
	var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
	var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	var thick := manifold_seal_thickness(intake)
	var xf := Transform3D(Basis.IDENTITY,Vector3(0,y,z+side*thick*.5)*MeshKit.MM)
	var edge := _intake_outline() if intake else _exhaust_seal_outline()
	var holes := []
	var parts := []
	for pt in mount_pattern(intake):
		holes.append(MeshKit.circle(4.6 if intake else 5.2,pt))
	for c in 4:
		holes.append(_manifold_port(c,intake,Vector2(1.025,1.03)))
		parts.append([_port_bead(c,intake,thick),xf])
	parts.append([_drilled(_flange_boundary(edge),holes,thick-.26),xf])
	return MeshKit.merge(parts)


# Visual relief around the M8 major diameter while the screw translates.
# This smooth bore does not represent a tap drill or the thread root.
const EXHAUST_TAP_R := 4.25


static func manifold_pads(intake: bool, head: bool) -> Array:
	var side := -1.0 if intake else 1.0
	var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
	var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	# Keep the head and runner datums fixed. Seat the seal within the
	# former flange envelope so it contacts both machined faces.
	var seat := 0.0 if head else manifold_seal_thickness(intake)
	var thick := 10.0 if head else (12.0 if intake else 11.0)-seat
	var xf := Transform3D(Basis.IDENTITY,Vector3(0,y,z+side*(seat+(-thick if head else thick)*.5))*MeshKit.MM)
	var parts := []
	var holes := []
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		holes.append(_manifold_port(c,intake))
		if intake: continue
		var outline := _at(MeshKit.rounded_rect(68,40,9),Vector2(cx,0))
		for pt in mount_pattern(false):
			if absf(pt.x-cx)>42: continue
			# A short drafted neck under each ear preserves the scallops.
			var neck := Vector2(pt.x+signf(cx-pt.x)*4,signf(pt.y)*9)
			var ear := Geometry2D.convex_hull(MeshKit.circle(10.4,pt)+MeshKit.circle(12,neck))
			ear.resize(ear.size()-1)
			outline = Geometry2D.merge_polygons(outline,ear)[0]
			holes.append(MeshKit.circle(EXHAUST_TAP_R if head else 5.2,pt))
		parts.append([_drilled(outline,holes,thick),xf])
		holes=[]
	if intake:
		for pt in mount_pattern(true): holes.append(MeshKit.circle(3.8 if head else 4.6,pt))
		parts.append([_drilled(_flange_boundary(_intake_outline()),holes,thick),xf])
	return parts


## Walls of one recessed duct, behind the common machined port land.
static func _head_port(st: SurfaceTool, c: int, cx: float, intake: bool, exhaust_wall: SurfaceTool) -> void:
	var sz := -1.0 if intake else 1.0
	var face_y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
	var face_z := (InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z) - sz*10
	var half_size := Vector2(22.0, 17.0) if intake else EXHAUST_HALF
	var side_z := sz * PORT_WALL
	var edge_y := 316.0
	var first_x := -BLOCK_LEN * 0.5 - cx if c == 0 else -S.BORE_SPACING * 0.5
	if c == 0 and intake:
		first_x = WATER_FACE.x+32-cx
	var last_x := BLOCK_LEN * 0.5 - cx if c == 3 else S.BORE_SPACING * 0.5
	var outline := PackedVector2Array([Vector2(first_x, HEAD_DECK_Y+2.4), Vector2(last_x, HEAD_DECK_Y+2.4),
		Vector2(last_x, edge_y), Vector2(first_x, edge_y)])
	var boundary := _aperture(outline, Vector2(0.0, face_y), half_size, 2.5 if intake else 4.0)
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for p in boundary[0]:
		outer.append(Vector3(cx + p.x, p.y, side_z))
	for p in boundary[1]:
		inner.append(Vector3(cx + p.x, p.y, side_z))
	st.set_smooth_group(-1)
	_strip(st if intake else exhaust_wall, outer, inner)
	# Raised machined pad at the manifold interface.
	var face := PackedVector3Array()
	var pad := PackedVector3Array()
	var pad_root := PackedVector3Array()
	var fork := PackedVector3Array()
	var fork_y := S.DECK_HEIGHT + 39.0
	for i in PORT_SECTIONS:
		var a := PI * 0.5 - TAU * i / PORT_SECTIONS
		var p := port_section(intake,a)
		var outside := _port_offset(a, half_size + Vector2(10.0, 6.0))
		face.append(Vector3(cx + p.x, face_y + p.y, face_z))
		pad.append(Vector3(cx + outside.x, face_y + outside.y, face_z))
		pad_root.append(Vector3(cx + outside.x, face_y + outside.y, side_z))
		fork.append(Vector3(cx + p.x * 0.86, fork_y + p.y * 0.78, sz * (60.0 if intake else 55.0)))
	_strip(st, pad, pad_root)
	st.set_smooth_group(0)
	_strip(st, fork, face)
	var axis := Valvetrain.valve_dir(intake)
	var up := Vector3(0.0, absf(axis.z), -sz * axis.y)
	for k in 2:
		var sx := -1.0 if k == 0 else 1.0
		var junction := PackedVector3Array()
		var shoulder := PackedVector3Array()
		var throat := PackedVector3Array()
		var centre := Valvetrain.seat(c, intake, k) + axis * 4.0
		for i in PORT_SECTIONS:
			var a := PI * 0.5 - TAU * i / PORT_SECTIONS
			var fork_index := i if sx > 0.0 else posmod(-i, PORT_SECTIONS)
			var start := fork[fork_index]
			if i > PORT_SECTIONS / 2:
				start.x = cx
			var radial := (Vector3.RIGHT * (sx * cos(a)) + up * sin(a)) * _seat_throat_radius(intake)
			var exit := centre + radial
			junction.append(start)
			shoulder.append(start.lerp(exit, 0.62) + axis * 6.0)
			throat.append(exit)
		# Bore the roof on the same line used by the moving valve.
		_guide_strip(st,junction,shoulder,centre,axis)
		_guide_strip(st,shoulder,throat,centre,axis)


static func _guide_strip(st: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array,
		origin: Vector3, axis: Vector3) -> void:
	var cross_axis := Vector3.RIGHT.cross(axis)
	var planes: Array[Plane] = []
	for k in 20:
		var normal := Vector3.RIGHT.rotated(axis,k*TAU/20.0)
		planes.append(Plane(normal,normal.dot(origin)+4.15))
	for i in a.size():
		var j := (i+1)%a.size()
		for tri in [PackedVector3Array([a[i],b[i],b[j]]),PackedVector3Array([a[i],b[j],a[j]])]:
			# Fast reject triangles wholly outside the passage.
			var bounds := Rect2(Vector2(tri[0].x-origin.x,cross_axis.dot(tri[0]-origin)),Vector2.ZERO)
			for k in [1,2]:
				bounds = bounds.expand(Vector2(tri[k].x-origin.x,cross_axis.dot(tri[k]-origin)))
			if not bounds.intersects(Rect2(-4.3,-4.3,8.6,8.6),true):
				for point in tri: st.add_vertex(point*MeshKit.MM)
				continue
			# Retain the outside of each plane once, passing only the
			# remaining polygon to the next plane of the guide cut.
			var inside: PackedVector3Array = tri
			for plane in planes:
				var outside := Geometry3D.clip_polygon(inside,-plane)
				for t in range(2,outside.size()):
					st.add_vertex(outside[0]*MeshKit.MM)
					st.add_vertex(outside[t-1]*MeshKit.MM)
					st.add_vertex(outside[t]*MeshKit.MM)
				inside = Geometry3D.clip_polygon(inside,plane)
				if inside.size() < 3: break


## Spark plug (14 mm thread, white insulator, hex) along +Y from its firing tip at y = 0.
static func spark_plug() -> Dictionary:
	# factory copper-core plug: 14 mm thread, gasket seat, 16 mm hex, ribbed insulator, terminal nut
	var metal := MeshKit.lathe(PackedVector2Array([Vector2(0, -1.5), Vector2(1.2, -1.5), Vector2(1.2, 0), Vector2(7.0, 0), Vector2(7.0, 19.0), Vector2(9.5, 19.0), Vector2(9.5, 21.0), Vector2(9.2, 22.0), Vector2(9.2, 31.0), Vector2(7.5, 33.0), Vector2(6.0, 35.0), Vector2(0, 35.0)]), 6 * 3)
	var ins := PackedVector2Array([Vector2(0, 35.0), Vector2(5.8, 35.0)])
	for k in 5:
		var y := 40.0 + k * 4.2
		ins.append(Vector2(5.4, y)); ins.append(Vector2(5.9, y + 1.4)); ins.append(Vector2(5.4, y + 2.8))
	ins.append_array(PackedVector2Array([Vector2(4.8, 62.0), Vector2(3.0, 63.0), Vector2(3.0, 66.0), Vector2(3.8, 67.0), Vector2(3.8, 70.0), Vector2(0, 70.0)]))
	var ceramic := MeshKit.lathe(ins, 16)
	return {"metal": metal, "ceramic": ceramic}


## Accessory Drive Fig. 1, refs/14-crank-pulley/00, Mopar 4777618AI.
## Three swept windows pierced through one web. Both tracks share a
## single profiled rim, with a shallow recess ahead of the elastomer.
static func damper_window(angle: float) -> PackedVector2Array:
	var half := deg_to_rad(23)
	var path := PackedVector2Array()
	for i in 2:
		var s := 1 if i==0 else -1
		var a := angle-half*s
		var b := angle+half*s
		path.append_array(MeshKit.circle(39+6*s,Vector2.ZERO,21,a,b))
		for k in range(1,10):
			path.append(Vector2.from_angle(b)*39+Vector2.from_angle(b+k*PI/10)*6*s)
	return path


static func crank_damper() -> ArrayMesh:
	var parts := []
	var out := Basis(Vector3.BACK, PI/2)
	var rim := PackedVector2Array([Vector2(70,0),Vector2(75.25,0)])
	rim.append_array(Accessories.groove_section(Accessories.GEN_TRACK_R,18))
	rim.append_array(PackedVector2Array([Vector2(78,18.4),Vector2(79.5,19.4),Vector2(79.5,21.1)]))
	rim.append_array(Accessories.groove_section(Accessories.DAMPER_R,20,22))
	rim.append_array(PackedVector2Array([Vector2(77,42.8),Vector2(72,42.8),Vector2(70.5,41.4),
		Vector2(70.5,27),Vector2(69,24),Vector2(66,22.5),Vector2(56,22.5),Vector2(54,24),
		Vector2(54,34),Vector2(52,36),Vector2(49,36),Vector2(48,34.8),Vector2(48,14),
		Vector2(50,12),Vector2(67,12),Vector2(69,10),Vector2(69,1),rim[0]]))
	parts.append([MeshKit.lathe(rim,112),Transform3D(out,Vector3.ZERO)])
	var holes := [MeshKit.circle(23.5,Vector2.ZERO,64)]
	for i in 3: holes.append(damper_window(PI/2+i*TAU/3))
	var web := _drilled(MeshKit.circle(48.1,Vector2.ZERO,112),holes,8.0)
	parts.append([web,Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*19*MeshKit.MM)])
	# Registered crank nose ends at X -297.69. Its turned shoulder is
	# ~15 mm radius and the fastener bore is ~6.3 mm radius.
	# The keyed sprocket boss continues behind the shell to x -268.6.
	var hub := PackedVector2Array([Vector2(15.08,-15.4),Vector2(19,-15.4),Vector2(20,-14.4),
		Vector2(20,11),Vector2(24,15),Vector2(24,23),Vector2(22,25),Vector2(20.5,28),
		Vector2(20.5,34.5),Vector2(19.5,35.5),Vector2(15.08,35.5),Vector2(15.08,-15.4)])
	parts.append([MeshKit.lathe(hub,80),Transform3D(out,Vector3.ZERO)])
	# EDV 2.4L-610 item 15. Seat beneath the flange, 87.5 mm to tip.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var stem:=MeshKit.lathe(PackedVector2Array([Vector2(0,0),Vector2(6,0),Vector2(6,60),
		Vector2(5.055,60.5),Vector2(0,60.5)]),24)
	var seat:=Vector3.LEFT*35.5
	parts.append(Screw.place(stem,seat,Vector3.LEFT))
	parts.append(Screw.place(Screw.thread(6,1.75,60.5,87.5,20),seat,Vector3.LEFT))
	Valvetrain.station(parts,Vector3.ZERO,5.055,51.9,52)
	Valvetrain.station(parts,Vector3.ZERO,20,-39,-35.5)
	Valvetrain.station(parts,Vector3.ZERO,11,-48,-39,6)
	return MeshKit.merge(parts)


static func damper_bond() -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(54,22.4),Vector2(69,22.4),Vector2(69,24),
		Vector2(67,25),Vector2(55,25),Vector2(54,24),Vector2(54,22.4)])
	return MeshKit.merge([[MeshKit.lathe(profile,96),Transform3D(Basis(Vector3.BACK,PI/2),Vector3.ZERO)]])


## 2003 2.4 turbo FSM cooling Figs 16, 23 and 2005 Group 9, owner's
## installed head and loose outlet views. FEL-PRO 35681 gives the asymmetric
## three-hole seal. The projected port sizes and heights are photo fits.
## The same aperture drives both faces. The casting cores (tools/cast_water.py)
## join the jacket, heater takeoff and valve pocket and the two upper outlets.
## Three-hole register and filler height taken from the reference casting.
## Build both flanges, bolt bores and beads from the shared joint datums.
const WATER_FACE := Vector3(-203.5,284,-93.8)
const WATER_BOLTS := [Vector2(-12.5,35.8),Vector2(-12.5,-36.3),Vector2(26.2,-34.3)]
const WATER_CROWN := Vector3(-224,309,-167)
const CAP_CLOCK := 2.47
const CAP_TURN := PI/4
static var FILLER_AXIS := Vector3(0,1,-.18).normalized()
static var FILLER_LIP := Vector3(-222,395,-182)
const CROWN_BOLTS := [Vector2(-35,-20),Vector2(35,20)]
const WATER_PULL := Vector3(-0.076,0,-0.126)
const NECK_LIFT := Vector3(0,0.108,0)


static func _water_face(depth: float, offset: float, _head_face := false) -> Array:
	var edge := MeshKit.rounded_rect(43,58,7)
	for center in WATER_BOLTS:
		edge.append_array(MeshKit.circle(8.7,center,24))
	edge = Geometry2D.convex_hull(edge)
	edge.resize(edge.size()-1)
	var holes := [MeshKit.rounded_rect(24,39,5)]
	for p in WATER_BOLTS:
		# Clear the full thread envelope in the simplified tapped bore.
		holes.append(MeshKit.circle(4.05 if offset > 0 else 4.30,p,24))
	return [_drilled(edge,holes,depth),Transform3D(Basis(),(WATER_FACE+Vector3.BACK*offset)*MeshKit.MM)]


## Outer rim and ears fitted to the registered housing between y=298
## and y=320. The main bore still follows the two cored castings.
static func _water_lid(top: bool) -> Array:
	var radius := 16.5 if top else 18.6
	var shell := MeshKit.circle(28,Vector2.ZERO,56)
	var holes := [MeshKit.circle(radius,Vector2.ZERO,56)]
	for p in CROWN_BOLTS:
		shell.append_array(MeshKit.circle(9,p,24))
		holes.append(MeshKit.circle(3.35 if top else 3.05,p,24))
	var outline := Geometry2D.convex_hull(shell)
	outline.resize(outline.size()-1)
	var y := 6.0 if top else -5.5
	return [_drilled(outline,holes,10 if top else 11),Transform3D(FLAT,(WATER_CROWN+Vector3.UP*y)*MeshKit.MM)]


static func _trim_water_casting(base: ArrayMesh, parts: Array) -> ArrayMesh:
	var mesh := base.duplicate() as ArrayMesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,MeshKit.merge(parts).surface_get_arrays(0))
	return mesh


static func _water_bolt(parts: Array, p: Vector3, axis: Vector3, r: float, depth: float) -> void:
	var b := Basis(Quaternion(Vector3.UP,axis))
	for data in [[r*0.94,depth,-depth*0.5,18],[r*1.94,2,1,28],[r*1.58,5.6,4.7,6]]:
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(data[0],data[1]),data[3],false),
			Transform3D(b,(p+axis*data[2])*MeshKit.MM)])


## Group 7 Fig. 16. 5278144AA replacement envelope (Stant 14209),
## flange 1.805 in, 0.94 in below and 0.56 in above. Seat the cold
## poppet against the flange. Section and spring proportions estimated.
const THERMOSTAT_R := 1.805*25.4*.5


static func _water_valve() -> ArrayMesh:
	var parts := []
	var xf := Transform3D(Basis(),WATER_CROWN*MeshKit.MM)
	var seat := PackedVector2Array([Vector2(13,-1),Vector2(15,-1),Vector2(16.8,.19),
		Vector2(THERMOSTAT_R,.19),Vector2(THERMOSTAT_R,.81),Vector2(16.5,.81),
		Vector2(14.8,-.34),Vector2(13.4,-.34),Vector2(13,-1)])
	parts.append([MeshKit.lathe(seat,64),xf])
	var disc := PackedVector2Array([Vector2(0,-23.38),Vector2(5,-23.38),Vector2(6,-20),
		Vector2(6,-6),Vector2(15,-3),Vector2(15,-1),Vector2(12,-1),
		Vector2(9,1),Vector2(4,2),Vector2(2,4),Vector2(2,13),Vector2(0,13)])
	parts.append([MeshKit.lathe(disc,64),xf])
	parts.append([MeshKit.helix(9,17,5.3,1.8),Transform3D(Basis(),(WATER_CROWN+Vector3.DOWN*21)*MeshKit.MM)])
	for side in [-1,1]:
		var path := PackedVector3Array([Vector3(0,-22,0),Vector3(11*side,-22,0),Vector3(14*side,-18,0),
			Vector3(16.5*side,-1,0),Vector3(16.5*side,0,0)])
		parts.append([MeshKit.sweep(path,1,3.2,4,10,true,null,Vector3.BACK),xf])
		var bridge := PackedVector3Array([Vector3(15.5*side,.1,0),Vector3(12*side,4,0),
			Vector3(7*side,12,0),Vector3(0,13.72,0)])
		parts.append([MeshKit.sweep(bridge,1,3.2,4,10,true,null,Vector3.BACK),xf])
	return MeshKit.merge(parts)


## ST18 rolled rim. Two opposed entrances let the folded ears pass
## after a partial turn. Slot arcs and clocking are photo estimates.
static func _filler_rim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prior := PackedVector3Array()
	for v in [[19.7,-8,0],[22,-8,0],[22,-4,0],[24.89,-3.6,2.4],
			[24.89,-.5,2.4],[24.4,0,1.9],[19.7,0,0],[19.7,-8,0]]:
		var row := PackedVector3Array()
		for i in 128:
			var a := TAU*i/128
			var angle := a+CAP_CLOCK+CAP_TURN-PI/4
			var slot := 1.0-smoothstep(.25,.34,absf(wrapf(angle,-PI/2,PI/2)))
			var r: float = v[0]-v[2]*slot
			row.append(Vector3(r*cos(a),v[1],r*sin(a)))
		if not prior.is_empty(): _strip(st,prior,row)
		prior=row
	return MeshKit._finish(st)


static func thermostat_housing() -> Dictionary:
	var metal := [_water_face(12,-7),_water_lid(false)]
	var upper := [_water_lid(true)]
	# Hose connections terminate on the same axes as the sleeves and clamps.
	upper.append([_coolant_barb(OUTLET_END-OUTLET_AXIS*22,OUTLET_AXIS,22,18.55)])
	upper.append([_coolant_barb(RECOVERY_ROOT,Vector3.LEFT,RECOVERY_LENGTH,4.1)])
	var gasket := [_water_face(1,-0.5)]
	# 2004 Neon catalog 3 x 6504171. EDV thermostat plate #10
	# (same 4884220AA and 4792637AA) places them at the lower joint.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var mounting := Screw.make(8,1.25,32,7.5,8.25)
	var bolts := []
	for p in WATER_BOLTS:
		bolts.append(Screw.place(mounting,WATER_FACE+Vector3(p.x,p.y,-13),Vector3.FORWARD))
	var neck_bolts := []
	# 2004 PL radiator plate #18, 6101939. The two screws seat on
	# the outlet. Boss and head profiles fitted to the assembled scan.
	var bolt := Screw.make(6,1,30,5.9,7.25)
	for p in CROWN_BOLTS:
		neck_bolts.append(Screw.place(bolt,WATER_CROWN+Vector3(p.x,11,p.y),Vector3.UP))
		var end := -16.0 if p.x<0 else -22.0
		var boss := PackedVector2Array([Vector2(3.05,end),Vector2(8.45,end),Vector2(8.95,-11),
			Vector2(3.05,-11),Vector2(3.05,end)])
		metal.append([MeshKit.lathe(boss,32),Transform3D(Basis(),(WATER_CROWN+Vector3(p.x,0,p.y))*MeshKit.MM)])
	var ring := PackedVector2Array([Vector2(18.6,0),Vector2(25,0),Vector2(25,1),Vector2(18.6,1),
		Vector2(18.6,.81),Vector2(THERMOSTAT_R,.81),Vector2(THERMOSTAT_R,.19),
		Vector2(18.6,.19),Vector2(18.6,0)])
	var seal := MeshKit.merge([[MeshKit.lathe(ring,64),Transform3D(Basis(),WATER_CROWN*MeshKit.MM)]])
	var cap_axis := FILLER_AXIS
	var cap_basis := Basis(Quaternion(Vector3.UP,cap_axis))
	var neck := FILLER_LIP
	upper.append([_filler_rim(),Transform3D(cap_basis,neck*MeshKit.MM)])
	upper.append([MeshKit.lathe(PackedVector2Array([Vector2(15,-18.54),Vector2(20.5,-18.54),
		Vector2(20.5,-20),Vector2(15,-20),Vector2(15,-18.54)]),64),Transform3D(cap_basis,neck*MeshKit.MM)])
	# ECT sender and the small brass vent above it.
	var probe := Vector3(-241,272,-135)
	var probe_basis := Basis(Vector3.BACK,PI/2)
	var brass := []
	for spec in [[6.1,21,-9,24],[9,8,4,6],[6.8,5,9,24]]:
		brass.append([MeshKit.lathe(RotatingParts._cyl_profile(spec[0],spec[1]),spec[3],false),
			Transform3D(probe_basis,(probe+Vector3.LEFT*spec[2])*MeshKit.MM)])
	var plug := MeshKit.merge([MeshKit.plate(MeshKit.rounded_rect(12,14,4),8,
		Transform3D(RotatingParts.yz_plane(),probe+Vector3.LEFT*14)),
		[MeshKit.frame_plate(MeshKit.rounded_rect(12,14,4),MeshKit.rounded_rect(9,11,3),10),
		Transform3D(RotatingParts.yz_plane(),(probe+Vector3.LEFT*23)*MeshKit.MM)]])
	var bypass_axis := Vector3(.84,-.54,.055).normalized()
	var bypass_tip := Vector3(-145,248,-155)
	metal.append([_coolant_barb(bypass_tip-bypass_axis*20,bypass_axis,20,9.25)])

	# The formed inlet seats horizontally, then turns down beside the support.
	# Both the takeoff and rolled lower mouth follow the pipe centreline.
	var lower := PackedVector3Array([INLET_SEAT - Vector3.RIGHT * 17, INLET_SEAT + Vector3.RIGHT * 42])
	var down := INLET_DOWN
	var elbow := INLET_ELBOW
	MeshKit.append_bend(lower, lower[-1] + Vector3.RIGHT * 17, elbow - down * 17, elbow)
	var return_base := lower[1 + roundi((lower.size() - 2) * 0.625)]
	var mouth := INLET_END
	lower.append(mouth - down * 25)
	# Carry the wall around the rolled lip and back up inside the open lower end.
	var lip := PackedVector2Array([Vector2(15,-25), Vector2(15,-8), Vector2(15.3,-7),
		Vector2(16.3,-5.5), Vector2(16.3,-3), Vector2(15.3,-1), Vector2(15,-0.3),
		Vector2(14.6,0), Vector2(13.4,0), Vector2(13,-0.5), Vector2(13,-42)])
	var return_axis := Vector3(1, 0.32, -0.05).normalized()
	var return_tip := return_base + return_axis * 34
	var tube := MeshKit.merge([[MeshKit.tube(lower, 15.0, 36, false), Transform3D.IDENTITY],
		[_coolant_barb(return_base, return_axis, 34.0, 8.7), Transform3D.IDENTITY],
		[MeshKit.lathe(lip, 36), Transform3D(Basis(Quaternion(Vector3.UP, down)), mouth * MeshKit.MM)]])
	return {"metal":_trim_water_casting(preload("res://assets/waterbox.res"),metal),
		"neck":_trim_water_casting(preload("res://assets/filler.res"),upper),
		"gasket":MeshKit.merge(gasket),"bolts":MeshKit.merge(bolts),"studs":MeshKit.merge(neck_bolts),
		"sensor":MeshKit.merge(brass),"plug":plug,"valve":_water_valve(),"seal":seal,
		"inlet":tube,"retainer":_inlet_retainer(),"supply_tip":bypass_tip,"supply_axis":bypass_axis,
		"return_tip":return_tip,"return_axis":return_axis}


static func _coolant_barb(root: Vector3, axis: Vector3, length: float, r: float) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(r * 0.80, 0), Vector2(r, 0), Vector2(r, length - 7),
		Vector2(r + 1.1, length - 5), Vector2(r + 1.1, length - 2), Vector2(r, length),
		Vector2(r * 0.80, length), Vector2(r * 0.80, 0)])
	var basis := Basis(Quaternion(Vector3.UP, axis))
	return MeshKit.merge([[MeshKit.lathe(profile, 36), Transform3D(basis, root * MeshKit.MM)]])


static func _hose_clamp(center: Vector3, axis: Vector3, radius: float, clock: Vector3) -> ArrayMesh:
	var radial := (clock - axis * clock.dot(axis)).normalized()
	var cross := axis.cross(radial).normalized()
	var clamp_profile := PackedVector2Array([Vector2(radius - 0.15, -3.7), Vector2(radius + 0.8, -3.7),
		Vector2(radius + 0.8, 3.7), Vector2(radius - 0.15, 3.7), Vector2(radius - 0.15, -3.7)])
	var band := MeshKit.lathe(clamp_profile, 40)
	var saddle := MeshKit.extrude(MeshKit.rounded_rect(8.2, 5.2, 1.3), 9.0)
	var screw := MeshKit.lathe(RotatingParts._cyl_profile(3.1, 8.8), 8, false)
	return MeshKit.merge([
		[band, Transform3D(Basis(Quaternion(Vector3.UP, axis)), center * MeshKit.MM)],
		[saddle, Transform3D(Basis(axis, radial, -cross), (center + radial * (radius + 2.6)) * MeshKit.MM)],
		[screw, Transform3D(Basis(Quaternion(Vector3.UP, cross)), (center + radial * (radius + 4.2) + cross * 2.5) * MeshKit.MM)]])


## Stock Neon shield, loose cover and installed engine views. The raised
## strip follows a shallow rake. A scallop clears the oil indicator below.
static func rail_cover() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	var stations := PackedFloat32Array([-174,-173,-171,-166,-153,-149,-32])
	for i in 25: stations.append(-27*cos(PI*i/24))
	stations.append_array(PackedFloat32Array([32,166,171,173,174]))
	for x in stations:
		var cut := 19*sqrt(maxf(0,1-(x/27)**2))
		var roll := 3*smoothstep(170,174,absf(x))
		var yz := PackedVector2Array([
			Vector2(-132,352),Vector2(-132,361),Vector2(-133,364),Vector2(-137,366),
			Vector2(-141,366),Vector2(-143,368),Vector2(-145,369),Vector2(-184,363),
			Vector2(-186,362),Vector2(-187,359),Vector2(-195,356),Vector2(-201,352),
			Vector2(-205,347),Vector2(-208,340),Vector2(-209,331+cut*.42),
			Vector2(-209,316+cut),Vector2(-208,314+cut),Vector2(-205,314+cut),
			Vector2(-205,331+cut*.42),Vector2(-204,340),Vector2(-201,346),Vector2(-194,352),
			Vector2(-183,356),Vector2(-181,359),Vector2(-146,365),Vector2(-140,362),
			Vector2(-136,360),Vector2(-136,352)])
		var sec := PackedVector3Array()
		# Ease the lower timing-end corner around the radiator outlet cuff.
		for q in yz:
			var relief:=16.0*smoothstep(149,174,-x)*smoothstep(173,203,-q.x)
			sec.append(Vector3(x+relief,q.y-roll,q.x))
		st.set_smooth_group(0)
		if not prev.is_empty(): _strip(st,prev,sec)
		if absf(x)==174:
			st.set_smooth_group(-1)
			var ids := Geometry2D.triangulate_polygon(yz)
			if x<0: ids.reverse()
			for id in ids: st.add_vertex(sec[id]*MeshKit.MM)
		prev=sec
	return MeshKit._finish(st)


static func rail_cover_text_xf() -> Transform3D:
	var phi := atan2(6,39)
	var b := Basis(Vector3.RIGHT, Vector3(0,sin(phi),cos(phi)), Vector3(0,cos(phi),-sin(phi)))
	return Transform3D(b, Vector3(0,366.6,-164.5))


const DIPSTICK_TOP := Vector3(0.0, HEAD_TOP - 104.0, -196.0)
const DIPSTICK_AXIS := Vector3(0.0, 0.943858, -0.330350)


## Mopar PL EDV engine oiling, items 5-7 (guide 5045005AA), 2005
## FSM 9-146 and owner handle photo. Top brace, dogleg and sealing bead.
## The wall seat is defined in tools/cast_jackets.py. Bend radii, insertion
## and witness marks are estimates, not a calibrated oil level.
const GUIDE_SEAT := Vector3(-13,60,-117.2)
const GUIDE_AXIS := Vector3(0,1,-0.42)
const BLADE_TIP := Vector3(-13,-166,-76)


static func guide_path() -> PackedVector3Array:
	var axis := GUIDE_AXIS.normalized()
	var path := PackedVector3Array([GUIDE_SEAT-axis*51,GUIDE_SEAT,GUIDE_SEAT+axis*30])
	MeshKit.append_bend(path,GUIDE_SEAT+axis*52,Vector3(-14,113,-149),Vector3(-14,144,-155))
	MeshKit.append_bend(path,Vector3(-14,179,-162),DIPSTICK_TOP-DIPSTICK_AXIS*66,
		DIPSTICK_TOP-DIPSTICK_AXIS*19)
	path.append(DIPSTICK_TOP)
	return path


static func blade_path() -> PackedVector3Array:
	var axis := GUIDE_AXIS.normalized()
	var path := PackedVector3Array([BLADE_TIP,Vector3(-13,-80,-76)])
	MeshKit.append_bend(path,Vector3(-13,-31,-76),GUIDE_SEAT-axis*75,GUIDE_SEAT-axis*51)
	path.append_array(guide_path().slice(1))
	return path


static func dipstick() -> Dictionary:
	var axis := GUIDE_AXIS.normalized()
	var base := Transform3D(Basis(Quaternion(Vector3.UP,axis)),GUIDE_SEAT*MeshKit.MM)
	var path := guide_path()
	var wall := [[MeshKit.tube(path,4.85,28,false)],[MeshKit.tube(path,3.72,28,false)]]
	# Swaged stop, lower seal and formed mouth. The rolled bell accepts
	# the yellow plug while the long blade clears the smaller steel bore.
	var bead := PackedVector2Array([Vector2(4.8,2.55),Vector2(6,2.55),Vector2(7,3.1),
		Vector2(7.1,4.2),Vector2(6.8,5),Vector2(4.8,6.3),Vector2(4.8,2.55)])
	wall.append([MeshKit.lathe(bead,32),base])
	var ring := MeshKit.circle(1.19,Vector2(6.06,1.25),16)
	ring.append(ring[0])
	var seal := MeshKit.merge([[MeshKit.lathe(ring,32),base]])
	var flare := PackedVector2Array([Vector2(4.85,-19),Vector2(5.4,-16),Vector2(5.65,-6),
		Vector2(6.2,-4.1),Vector2(6.65,-3.7),Vector2(6.75,-1.4),Vector2(6.45,-.5),
		Vector2(5.9,0),Vector2(3.72,0),Vector2(3.72,-.7),Vector2(4.85,-.7),Vector2(4.85,-19)])
	wall.append([MeshKit.lathe(flare,36),Transform3D(Basis(Quaternion(Vector3.UP,DIPSTICK_AXIS)),DIPSTICK_TOP*MeshKit.MM)])
	var rim := PackedVector2Array([Vector2(3.72,0),Vector2(4.85,0),Vector2(4.6,.65),Vector2(3.72,.65),Vector2(3.72,0)])
	wall.append([MeshKit.lathe(rim,28),Transform3D(Basis(Quaternion(Vector3.UP,-axis)),path[0]*MeshKit.MM)])
	var mount := Vector3(-2,195,-106)
	# Locate the wrap on the bent centreline. A stay taken to the tube
	# centre would go through the blade on the inside of this bend.
	var wrap := PackedVector2Array([Vector2(4.8,-5.8),Vector2(6.1,-5.8),
		Vector2(6.1,5.8),Vector2(4.8,5.8),Vector2(4.8,-5.8)])
	var anchor := Vector3.ZERO
	for i in range(1,path.size()):
		if path[i-1].y <= mount.y and path[i].y > mount.y:
			var tangent := (path[i]-path[i-1]).normalized()
			anchor = path[i-1]+tangent*((mount.y-path[i-1].y)/tangent.y)
			var xf := Transform3D(Basis(Quaternion(Vector3.UP,tangent)),anchor*MeshKit.MM)
			wall.append([MeshKit.lathe(wrap,32),xf])
			break
	var stay := PackedVector3Array([anchor+Vector3.RIGHT*5.7,anchor+Vector3(9,0,3),
		Vector3(5,195,-160),Vector3(10,195,-152),Vector3(10,195,-113),Vector3(9,195,-110),Vector3(6,195,-108.5)])
	wall.append([MeshKit.sweep(stay,1.25,6,4,12,true,null,Vector3.UP),Transform3D.IDENTITY])
	wall.append([_drilled(MeshKit.rounded_rect(20,15,5),[MeshKit.circle(4)],2),
		Transform3D(Basis(),(mount+Vector3.FORWARD)*MeshKit.MM)])
	_water_bolt(wall,mount+Vector3.FORWARD*2,Vector3.FORWARD,3.15,14)
	return {"tube":MeshKit.merge(wall),"seal":seal}


## Multi-layer steel head gasket with four open bores, 2004 FSM compressed thickness.
static func head_gasket() -> ArrayMesh:
	var parts := [_deck("gasket", S.DECK_HEIGHT, GASKET_THICKNESS)]
	for c in 4:
		var h := GASKET_THICKNESS*.5
		var lip := MeshKit.lathe(PackedVector2Array([Vector2(44.25,-h),Vector2(45.5,-h),
			Vector2(45.5,h),Vector2(44.25,h),Vector2(44.25,-h)]),128,false)
		parts.append([lip,Transform3D(Basis(),Vector3(RotatingParts.cyl_x(c),HEAD_DECK_Y-h,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func _cmp_register(parts: Array, cc: Vector2) -> void:
	# CMP register and two tapped ears replace the blind end plug.
	# PL CMP Fig. 5 and MPx 11054. Clear the magnet behind the seal.
	var seat := MeshKit.lathe(PackedVector2Array([Vector2(13.15,208),Vector2(24,208),
		Vector2(26,211),Vector2(26,215),Vector2(18.1,215),Vector2(18.1,211.5),
		Vector2(13.15,211.5),Vector2(13.15,208)]),48)
	parts.append([seat,Transform3D(RotatingParts.y_to_x(),Vector3(0,cc.x,cc.y)*MeshKit.MM)])
	var outline := MeshKit.circle(25,Vector2.ZERO,18,.91,PI-.91)
	var taps := [MeshKit.circle(18.1,Vector2.ZERO,48)]
	for s in [-1,1]:
		var eye := Vector2(s*CMP_SPAN,CMP_DROP)
		taps.append(MeshKit.circle(3.2,eye))
		var a := PI if s<0 else TAU
		outline.append_array(MeshKit.circle(8.5,eye,16,a-1.06,a+1.06))
		if s<0: outline.append_array(MeshKit.circle(25,Vector2.ZERO,14,PI+1.16,TAU-1.16))
	parts.append([_drilled(outline,taps,7),Transform3D(RotatingParts.yz_plane(),
		Vector3(CMP_X-3.5,cc.x,cc.y)*MeshKit.MM)])


## PL 9-120 Figs. 32–33. Rounded screw ears with a machined seat clear of
## the raised arch. Pad widths and outer casting radii are fitted details.
static func _cam_cap(large: bool) -> ArrayMesh:
	var half := 8.2 if large else 6.7
	var arch := PackedVector2Array([Vector2(-13.8,0),Vector2(-13.8,10),
		Vector2(-11.4,14),Vector2(-7.0,18),Vector2(-5.0,19),
		Vector2(5.0,19),Vector2(7.0,18),Vector2(11.4,14),
		Vector2(13.8,10),Vector2(13.8,0)])
	arch.append_array(MeshKit.circle(S.CAM_BORE*.5,Vector2.ZERO,64,0,PI))
	var parts := [[MeshKit.extrude(arch,2*half),Transform3D(RotatingParts.yz_plane(),Vector3.ZERO)]]
	var pad := MeshKit.circle(half,Vector2.ZERO,16,0,PI)
	# Return along the three straight sides to the foot of the arch.
	for i in range(1,16):
		pad.append(Vector2(half*clampf((i-8)*.25,-1,1),-8.2*minf(1,mini(i,16-i)*.25)))
	var ear := MeshKit.frame_plate(pad,MeshKit.circle(4.3 if large else 3.3,Vector2.ZERO,32),5)
	for sign_z in [-1,1]:
		var flat := Basis(Vector3.RIGHT*sign_z,Vector3.BACK*sign_z,Vector3.DOWN)
		parts.append([ear,Transform3D(flat,Vector3(0,2.5,22*sign_z)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func cam_carriers() -> ArrayMesh:
	var parts := []
	var radius := S.CAM_BORE * 0.5
	var cap := _cam_cap(false)
	var end_cap := _cam_cap(true)
	var journals := Valvetrain.cam_journal_xs()
	for intake in [true, false]:
		var cc := Valvetrain.cam_center(intake)
		# The intake saddle follows the raised runner roof. A square
		# foot at rocker floor height would protrude into every port.
		var floor_y := ROCKER_WELL_Y-cc.x-1.5
		var saddle := PackedVector2Array([Vector2(-28,0),Vector2(-26,-15),Vector2(-20,floor_y)])
		if intake:
			saddle.append(Vector2(58+cc.y,floor_y))
			saddle.append(Vector2(17,315-cc.x))
		else:
			saddle.append(Vector2(20,floor_y))
		saddle.append_array(PackedVector2Array([Vector2(26,-15),Vector2(28,0)]))
		var arc := MeshKit.circle(radius, Vector2.ZERO, 64, PI, TAU)
		arc.reverse()
		saddle.append_array(arc)
		var saddle_mesh := MeshKit.extrude(saddle, 8.5)
		for jx in journals:
			var saddle_xf := Transform3D(RotatingParts.yz_plane(), Vector3(jx, cc.x, cc.y) * MeshKit.MM)
			parts.append([saddle_mesh, saddle_xf])
			var large: bool = jx==journals[0] or (intake and jx==journals[-1])
			parts.append([end_cap if large else cap,Transform3D(Basis(),saddle_xf.origin)])
	# The timing-end L1 and R1 caps share a single bridge (Fig. 32).
	var ci := Valvetrain.cam_center(true)
	var ce := Valvetrain.cam_center(false)
	var a := Vector3(journals[0],ci.x+2.5,ci.y+27.6)
	var b := Vector3(journals[0],ce.x+2.5,ce.y-27.6)
	var tilt := Basis(Vector3.RIGHT,-atan2(b.y-a.y,b.z-a.z))
	parts.append([MeshKit.box(Vector3(11,4.5,a.distance_to(b))),Transform3D(tilt,(a+b)*.5*MeshKit.MM)])
	return MeshKit.merge(parts)

## Head fasteners, cap screws and gallery plugs. Locating sleeves stay with the block.
static func head_hardware() -> ArrayMesh:
	# PL 9-120 Figs. 32,35–36. Front bridge and intake thrust cap
	# take the six larger screws. EDV cylinder head plate items 12–14.
	const Bolt = preload("res://scripts/parts/flange_bolt.gd")
	var parts := []
	var bearing := Bolt.make(6,1,35,8.2,6.4)
	var end := Bolt.make(8,1.25,40,8.2,8)
	var journals := Valvetrain.cam_journal_xs()
	for intake in [true,false]:
		var cc := Valvetrain.cam_center(intake)
		for x in journals:
			var large: bool = x==journals[0] or (intake and x==journals[-1])
			for offset in [-22,22]:
				var p := Vector3(x,cc.x+5,cc.y+offset)
				parts.append(Bolt.place(end if large else bearing,p,Vector3.UP))
	var head := Bolt.make(11,1.5,146,10,10.5)
	for j in 5:
		var x := (j-2)*S.BORE_SPACING
		for side in [-1.0,1.0]:
			var p := Vector3(x,ROCKER_WELL_Y+11,side*HEAD_BOLT_Z)
			parts.append(Bolt.place(head,p,Vector3.UP))
	for side in [-1.0,1.0]:
		var axis := Basis(Vector3.BACK,-side*PI/2)
		for z in [-29,29]:
			var centre := Vector3(side*221,337,z)
			parts.append([_drilled(MeshKit.circle(7.1),[MeshKit.rounded_rect(5.6,5.6,0.4,2)],4),
				Transform3D(RotatingParts.yz_plane(),centre*MeshKit.MM)])
		# Cup plug on the machined seat of the scanned end web.
		var cup := PackedVector2Array([Vector2(0,0),Vector2(13.8,0),Vector2(14.3,.55),
			Vector2(14.3,6),Vector2(13.85,6.5),Vector2(12.55,6.5),Vector2(12.1,6.05),
			Vector2(12.1,2.2),Vector2(11.45,1.55),Vector2(0,1.55)])
		parts.append([MeshKit.lathe(cup,48,false),Transform3D(axis,Vector3(side*216,265,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func head_seals() -> ArrayMesh:
	var parts := []
	for intake in [true,false]:
		var cc := Valvetrain.cam_center(intake)
		for side in [-1,1]:
			if intake and side>0: continue # CMP gasket closes this end.
			var inner := 12.52 if side < 0 else 0.0
			var seal := MeshKit.lathe(PackedVector2Array([Vector2(inner,0),Vector2(18,0),
				Vector2(18,6),Vector2(16,6),Vector2(15,4),Vector2(inner,5),Vector2(inner,0)]),40)
			parts.append([seal,Transform3D(Basis(Vector3.BACK,-side*PI/2),Vector3(215*side,cc.x,cc.y)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func cover_seals() -> ArrayMesh:
	var parts := []
	var path := PackedVector3Array()
	for side in [-1,1]:
		for j in 141:
			var x: float = (210.0 - j*3.0)*side
			var recess := 1.0-smoothstep(3.0,16.0,minf(absf(x),absf(absf(x)-172)))
			path.append(Vector3(x,HEAD_TOP+1,(101.5-6*recess-6*smoothstep(194,210,absf(x)))*side))
		for intake in [side < 0,side > 0]:
			var arch := _seal_arch(intake,1.0)
			if intake == (side > 0): arch.reverse()
			for p in arch:
				path.append(Vector3(-210.0*side,HEAD_TOP+p.y,p.x))
	path.append(path[0])
	parts.append([MeshKit.sweep(path,2.5,1.15,3,10,false),Transform3D.IDENTITY])
	for c in 4:
		parts.append([MeshKit.lathe(PackedVector2Array([Vector2(12,0),Vector2(19.5,0),Vector2(18.5,3),
			Vector2(15.5,5),Vector2(15,17),Vector2(13.65,17),Vector2(13.65,4),Vector2(12,0)]),36),
			Transform3D(Basis(),Vector3(RotatingParts.cyl_x(c),HEAD_TOP,0)*MeshKit.MM)])
	for p in COVER_OUTER + [Vector2(-174,0),Vector2.ZERO,Vector2(174,0)]:
		var y := HEAD_TOP + (11.0 if p.y != 0 else COVER_PLATEAU+3.5)
		var rubber := MeshKit.lathe(PackedVector2Array([Vector2(3.3,0),Vector2(8,0),
			Vector2(7.6,2.8),Vector2(6,3.8),Vector2(3.3,3.8),Vector2(3.3,0)]),24)
		parts.append([rubber,Transform3D(Basis(),Vector3(p.x,y,p.y)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func cover_fasteners() -> ArrayMesh:
	const Stud = preload("res://scripts/parts/flange_bolt.gd")
	var parts := []
	for p in COVER_OUTER + [Vector2(-174,0),Vector2.ZERO,Vector2(174,0)]:
		var y := HEAD_TOP + (11.0 if p.y != 0 else COVER_PLATEAU+3.5)
		var p3 := Vector3(p.x,y,p.y)
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(5.9,5.4),6,false),Transform3D(Basis(),(p3+Vector3.UP*6.4)*MeshKit.MM)])
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(3,12),16),Transform3D(Basis(),p3*MeshKit.MM)])
		# PL 9-115 Fig. 38 and 11-13 Fig. 22. The coolant tube stay
		# sits on the outer hex. Keep the upper thread with the cover.
		if p==Vector2(172,101):
			var land := Transform3D(Basis.IDENTITY,(p3+Vector3.UP*9.1)*MeshKit.MM)
			parts.append([Stud.thread(3,1,0,18,16),land])
			parts.append([MeshKit.lathe(PackedVector2Array([Vector2(2.46,18),Vector2(0,18)]),16),land])
	return MeshKit.merge(parts)
