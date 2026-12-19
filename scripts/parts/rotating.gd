## Crankshaft, connecting rods, pistons and wrist pins, built from EngineSpecs (mm).
## Crank axis = X. Built at crank angle 0: cylinders 1 and 4 throws point up (+Y), 2 and 3 down.
class_name RotatingParts

const S = preload("res://scripts/engine_specs.gd")

## Rotation that turns a part built along local Y so it runs along world X.
static func y_to_x() -> Basis:
	return Basis(Vector3(0, 0, 1), -PI / 2)

## Rotation that maps a polygon drawn in (u = -Z, v = Y) and extruded along local Z onto world
## X (thickness), keeping a right-handed frame.
static func yz_plane() -> Basis:
	return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))


static func cyl_x(i: int) -> float:
	return (i - 1.5) * S.BORE_SPACING          # i = 0..3


## Forged crankshaft (factory part, fully counterweighted: eight counterweights). The forged
## body (webs, counterweights, nose, flange) and the ground journals are separate meshes so the
## journals can be shiny and the webs dark as-forged. Built along X, pins at +-CRANK_THROW in Y.
static func crankshaft() -> ArrayMesh:
	var parts := []
	var r := S.CRANK_THROW
	var web_t := 17.0
	var pin_len := 24.0
	for i in 4:
		var x := cyl_x(i)
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		for side in [-1.0, 1.0]:
			var wx: float = x + side * (pin_len * 0.5 + web_t * 0.5)
			var poly := _web_polygon(r, up, i in [1,2])
			# web body plus a narrower chamfer layer on each face (forging draft)
			parts.append([MeshKit.extrude(poly, web_t - 4.0), Transform3D(yz_plane(), Vector3(wx, 0, 0) * MeshKit.MM)])
			var inner := Geometry2D.offset_polygon(poly, -3.0)
			if not inner.is_empty():
				parts.append([MeshKit.extrude(inner[0], web_t), Transform3D(yz_plane(), Vector3(wx, 0, 0) * MeshKit.MM)])
	# PL 9-151 Fig. 112, refs/10-crankshaft/03. Drive flats ahead of the
	# first main, then the 32 mm front seal journal and sprocket nose.
	var gear := preload("res://scripts/parts/gerotor.gd")
	parts.append(MeshKit.plate(gear.drive(0),16.46,
		Transform3D(yz_plane(),Vector3(-220.23,0,0))))
	var nose := PackedVector2Array([Vector2(0,-228.46),Vector2(16,-228.46),
		Vector2(16,-234.56),Vector2(14,-234.56),Vector2(14,-311),Vector2(0,-311)])
	parts.append([MeshKit.lathe(nose,48),Transform3D(y_to_x(),Vector3.ZERO)])
	var flange_x := 2.0 * S.BORE_SPACING + 20.0
	parts.append([MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(38, 0), Vector2(46, 4), Vector2(46, 14), Vector2(0, 14)]), 32), Transform3D(y_to_x(), Vector3(flange_x, 0, 0) * MeshKit.MM)])
	for k in 6:
		var a := TAU * k / 6.0
		parts.append([MeshKit.lathe(_cyl_profile(5.0, 4.0), 8), Transform3D(y_to_x(), Vector3(flange_x + 16.0, cos(a) * 32.0, sin(a) * 32.0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Ground main and rod journals with their fillets and drilled oil holes.
static func crank_journals() -> ArrayMesh:
	var parts := []
	var r := S.CRANK_THROW
	var main_r := S.MAIN_JOURNAL_D * 0.5
	var pin_r := S.ROD_JOURNAL_D * 0.5
	for k in 5:
		var x := -2.0 * S.BORE_SPACING + k * S.BORE_SPACING
		parts.append([MeshKit.lathe(_journal_profile(main_r, 40.0), 128), Transform3D(y_to_x(), Vector3(x, 0, 0) * MeshKit.MM)])
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		parts.append([MeshKit.lathe(_journal_profile(pin_r, 24.0), 128), Transform3D(y_to_x(), Vector3(cyl_x(i), up * r, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Dark oil-hole spots on the journals (drawn as tiny discs just proud of the surface).
static func crank_oil_holes() -> ArrayMesh:
	var parts := []
	var main_r := S.MAIN_JOURNAL_D * 0.5
	var pin_r := S.ROD_JOURNAL_D * 0.5
	for k in 5:
		var x := -2.0 * S.BORE_SPACING + k * S.BORE_SPACING
		parts.append([MeshKit.lathe(_cyl_profile(2.6, 1.0), 10), Transform3D(Basis(), Vector3(x + 6.0, main_r + 0.2, 0) * MeshKit.MM)])
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		parts.append([MeshKit.lathe(_cyl_profile(2.6, 1.0), 10), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(cyl_x(i), up * S.CRANK_THROW, pin_r + 0.2) * MeshKit.MM)])
	return MeshKit.merge(parts)


static func _journal_profile(radius: float, length: float) -> PackedVector2Array:
	var h := length * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(radius + 2.5, -h), Vector2(radius + 0.5, -h + 1.5), Vector2(radius, -h + 2.5), Vector2(radius, h - 2.5), Vector2(radius + 0.5, h - 1.5), Vector2(radius + 2.5, h), Vector2(0, h)])


static func _cyl_profile(radius: float, length: float) -> PackedVector2Array:
	var h := length * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(radius - 1.0, -h), Vector2(radius, -h + 1.0), Vector2(radius, h - 1.0), Vector2(radius - 1.0, h), Vector2(0, h)])


## Free sections of the registered crank (X about -165, -123, -69 and
## -27 mm), refs/10-crankshaft. An 81 mm swing radius and a narrowed
## waist behind the main distinguish the forged cheeks from a convex fan.
## The faces are mirrored about the crankpin plane. Preserve the existing
## axial journal clearances at the oil drive, shells and trigger wheel.
static func _web_polygon(throw: float, up: float, inner: bool) -> PackedVector2Array:
	var profile := PackedVector2Array()
	var angle := deg_to_rad(70.0 if inner else 66.0)
	for k in 41:
		var a := lerpf(-angle,angle,k/40.0)
		profile.append(Vector2(81*sin(a),-81*cos(a)))
	var side := PackedVector2Array([Vector2(71,-26) if inner else Vector2(70,-30),
		Vector2(47,-25) if inner else Vector2(43,-29),
		Vector2(36,-21) if inner else Vector2(32,-22),Vector2(35.5,-10),
		Vector2(40,0),Vector2(44,15),Vector2(44.6,25),Vector2(42,40),
		Vector2(35,throw+4.5),Vector2(28,throw+14.5),Vector2(20,throw+21.5),
		Vector2(13,throw+24.5),Vector2(0,throw+25.5)])
	profile.append_array(side)
	for i in range(side.size()-2,-1,-1):
		profile.append(Vector2(-side[i].x,side[i].y))
	for i in profile.size(): profile[i].y *= up
	return profile


## Group 9, VIN S piston/rod description and refs/12-pistons/00,06.
## The forged I-beam has recessed cheeks, a split cap, oil drillings
## and two screws inserted from the bottom. See tools/cast_rotating.py.
static func connecting_rod() -> ArrayMesh:
	return preload("res://assets/beam.res") as ArrayMesh


static func cap_screws() -> ArrayMesh:
	var parts := []
	for side in [-1,1]:
		var c := Vector3(0,-19,side*31.7)
		var head := PackedVector2Array([Vector2(0,-6),Vector2(5.25,-6),Vector2(6,-5.4),
			Vector2(6,-1.4),Vector2(0,-1.4)])
		parts.append([MeshKit.lathe(head,6,false),Transform3D(Basis(),c*MeshKit.MM)])
		var seat := PackedVector2Array([Vector2(0,-1.5),Vector2(6.5,-1.5),Vector2(6.8,-1.15),
			Vector2(6.8,0),Vector2(4,0),Vector2(4,31),Vector2(0,31)])
		parts.append([MeshKit.lathe(seat,28),Transform3D(Basis(),c*MeshKit.MM)])
		parts.append([_sleeve(S.ROD_HOUSING_D*0.5,29.45,0.42,96),
			Transform3D(y_to_x(),Vector3.RIGHT*side*10.8*MeshKit.MM)])
	return MeshKit.merge(parts)


## DNJ P164 VIN S replacement top view. The recesses are cut into the
## annulus on the valve axes. Their depths and the dish radius are estimates.
static func crown_height(x: float, z: float) -> float:
	var r := Vector2(x,z).length()
	var dish := 4.5*(1.0-smoothstep(28.4,32.4,r))
	var intake := z < 0
	var cx := Valvetrain.INTAKE_VALVE_X if intake else Valvetrain.EXHAUST_VALVE_X
	var rz := absf(Valvetrain.INTAKE_SEAT_Z if intake else Valvetrain.EXHAUST_SEAT_Z)
	var angle := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	var cutter := 0.5 * (S.INTAKE_VALVE_D if intake else S.EXHAUST_VALVE_D) + 0.65
	var edge := Vector2(absf(x)-cx,(absf(z)-rz)/cos(angle)).length()
	var relief := (1.0-smoothstep(cutter-0.65,cutter+0.3,edge))*clampf((absf(z)-21)*tan(angle),0,3.25)
	return S.PISTON_COMPRESSION_HEIGHT - maxf(dish,relief)


static func piston() -> ArrayMesh:
	var radius := S.PISTON_SKIRT_D*0.5
	var ch := S.PISTON_COMPRESSION_HEIGHT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var prev := PackedVector3Array()
	# Add rows on the elliptical cut line itself to avoid serrated eyebrows.
	var limits := PackedFloat32Array()
	for i in 128:
		var dir := Vector2.from_angle(i*TAU/128)
		var a := 22.0
		var b := 42.4
		for j in 13:
			var mid := (a+b)*0.5
			if crown_height(dir.x*mid,dir.y*mid)<ch-0.02: a=mid
			else: b=mid
		limits.append(b)
	for ring in 29:
		var row := PackedVector3Array()
		for i in 128:
			var r := 22.0+0.55*ring
			if ring>=17: r=lerpf(30.8,maxf(30.82,limits[i]-0.83),(ring-16)/6.0)
			if ring>22: r=limits[i]+[-0.73,-0.4,-0.1,0.14,0.55,42.4-limits[i]][ring-23]
			var pt := Vector2.from_angle(i*TAU/128)*r
			row.append(Vector3(pt.x,crown_height(pt.x,pt.y),pt.y))
		if ring>0: BlockHead._strip(st,prev,row)
		prev = row
	var parts := [[MeshKit._finish(st),Transform3D.IDENTITY]]
	var profile := PackedVector2Array([Vector2(42.4,ch),Vector2(43.28,ch-0.65),Vector2(43.4,ch-2)])
	var y := ch-6.0
	for g in RING_PACK:
		profile.append(Vector2(43.46,y))
		profile.append(Vector2(radius-g[1],y))
		profile.append(Vector2(radius-g[1],y-g[0]))
		profile.append(Vector2(43.46,y-g[0]))
		y -= g[0]+4.0
	profile.append_array(PackedVector2Array([Vector2(43.54,y+1),Vector2(38.05,y+1),
		Vector2(37.3,21),Vector2(35,24.5),Vector2(30,25.5),Vector2(0,25.5)]))
	parts.append([MeshKit.lathe(profile,128),Transform3D.IDENTITY])
	parts.append([MeshKit.lathe(PackedVector2Array([Vector2(0,ch-4.5),Vector2(22,ch-4.5)]),128),Transform3D.IDENTITY])
	# Merge with the coloured thrust panels first to retain their coating.
	var casting := preload("res://assets/skirt.res")
	parts.push_front([casting,Transform3D.IDENTITY])
	return MeshKit.merge(parts)


const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
# Groove height, radial depth, installed ring height. The oil pack is
# represented by its envelope. Gap clocking is illustrative.
const RING_PACK := [[1.24,4.0,1.18],[1.54,4.5,1.48],[2.86,4.5,2.76]]


static func _arc_band(ri: float, ro: float, a: float, b: float, n: int) -> PackedVector2Array:
	var path := MeshKit.circle(ro,Vector2.ZERO,n,a,b)
	var back := MeshKit.circle(ri,Vector2.ZERO,n,a,b)
	back.reverse()
	path.append_array(back)
	return path


static func rings() -> ArrayMesh:
	var parts := []
	var y := S.PISTON_COMPRESSION_HEIGHT-6.0
	for j in RING_PACK.size():
		var g: Array = RING_PACK[j]
		var a := j * TAU/3
		var r := S.BORE/2.0
		var band := _arc_band(r-g[1]+0.35,r-0.015,a,a+TAU-0.30/r,128)
		parts.append([MeshKit.extrude(band,g[2]),Transform3D(FLAT,Vector3.UP*(y-g[0]*0.5)*MeshKit.MM)])
		y -= g[0]+4.0
	return MeshKit.merge(parts)


static func _sleeve(ri: float, ro: float, length: float, n: int) -> ArrayMesh:
	var h := length * 0.5
	return MeshKit.lathe(PackedVector2Array([Vector2(ri,-h),Vector2(ro,-h),
		Vector2(ro,h),Vector2(ri,h),Vector2(ri,-h)]),n,false)


static func wrist_pin() -> ArrayMesh:
	return MeshKit.merge([[_sleeve(6.6,S.PISTON_PIN_D*0.5,S.PIN_LENGTH,160),Transform3D(y_to_x(),Vector3.ZERO)]])


## Full floating pin locks, refs/12-pistons/00. The retaining groove
## starts beyond the pin ends. Wire section and end gap are estimated.
static func pin_locks() -> ArrayMesh:
	var parts := []
	for side in [-1,1]:
		var centre := Vector3(side*33.47,0,S.PIN_Z)
		var line := PackedVector3Array()
		for i in 61:
			var a := lerpf(.19,TAU-.19,i/60.0)-PI*.5
			line.append(centre+Vector3(0,cos(a),sin(a))*11.03)
		parts.append([MeshKit.tube(line,.565,10,true),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


static func rod_bearing() -> ArrayMesh:
	return MeshKit.merge([[_sleeve(S.ROD_BEARING_ID/2,S.ROD_HOUSING_D/2,18,128),
		Transform3D(y_to_x(),Vector3.ZERO)]])


static func main_shells(upper: bool) -> ArrayMesh:
	var parts := []
	var a := 0.0 if upper else PI
	var half := MeshKit.extrude(_arc_band(S.MAIN_BEARING_ID/2,S.MAIN_JOURNAL_D/2+1.55,a,a+PI,64),14.0)
	for j in 5:
		parts.append([half,Transform3D(yz_plane(),Vector3.RIGHT*(j-2)*S.BORE_SPACING*MeshKit.MM)])
	return MeshKit.merge(parts)


## Model dimensions shared with the starter pinion. Factory pitch unverified.
const RING_TEETH := 132
const RING_TIP := 141.0
const RING_ROOT := 136.5
const FLYWHEEL_X := 2.0 * S.BORE_SPACING + 34.0


## Flywheel at the transmission end, with the starter ring gear on its rim,
## three drive-strap bosses and diaphragm-spring fingers around the release bearing.
static func flywheel(with_clutch := true) -> ArrayMesh:
	var parts := []
	var p := PackedVector2Array([Vector2(0, 0), Vector2(126, 0), Vector2(126, 22), Vector2(60, 22), Vector2(48, 14), Vector2(0, 14)])
	parts.append([MeshKit.lathe(p, 64), Transform3D(y_to_x(), Vector3.ZERO)])
	# ring gear: 132 teeth on a band round the rim
	var teeth := PackedVector2Array()
	for t in RING_TEETH:
		for k in 4:
			var a := TAU * (t + k / 4.0) / RING_TEETH
			teeth.append(Vector2(cos(a), sin(a)) * (RING_TIP if k in [1, 2] else RING_ROOT))
	var inner := PackedVector2Array()
	for i in teeth.size():
		var a2 := TAU * i / teeth.size()
		inner.append(Vector2(cos(a2), sin(a2)) * 125.0)
	parts.append([MeshKit.frame_plate(teeth, inner, 13.0), Transform3D(yz_plane(), Vector3(7.0, 0, 0) * MeshKit.MM)])
	if not with_clutch: return MeshKit.merge(parts)
	# pressure plate cover
	var cov := PackedVector2Array([Vector2(118.0, 22.0), Vector2(118.0, 30.0), Vector2(112.0, 44.0), Vector2(104.0, 48.0), Vector2(60.0, 50.0), Vector2(40.0, 50.0), Vector2(40.0, 46.0)])
	parts.append([MeshKit.lathe(cov, 48), Transform3D(y_to_x(), Vector3.ZERO)])
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		parts.append([MeshKit.box(Vector3(10.0, 34.0, 22.0), Vector3(36.0, cos(a) * 112.0, sin(a) * 112.0)), Transform3D.IDENTITY])
	for k in 18:
		var a := TAU * k / 18.0
		var finger := PackedVector2Array([Vector2(24.0, -4.0), Vector2(60.0, -6.0), Vector2(60.0, 6.0), Vector2(24.0, 4.0)])
		parts.append([MeshKit.extrude(finger, 2.0), Transform3D(yz_plane() * Basis(Vector3(0, 0, 1), a), Vector3(49.0, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)
