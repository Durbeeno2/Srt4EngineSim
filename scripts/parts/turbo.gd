## Mitsubishi TD04LR-16GK turbo system on the exhaust (firewall, +Z) side: exhaust manifold cast in
## one piece with the 6 cm2 turbine housing (Ni-Resist), centre housing (CHRA), aluminium compressor
## housing with built-in bypass valve, internal wastegate with vacuum actuator, downpipe. mm.
##
## Shape taken from photos of the factory part (Mopar 4884234 / Mitsubishi 49377-10810 casting):
## four port pads feed a shared collector. The flywheel-side branch feeds the lower scroll.
## The axial turbine discharge returns through the arch and meets the bypass before the
## four-bolt face. The O2 elbow and downpipe have their own downstream joint. The vacuum actuator
## sits low on the compressor housing, toward the head, its rod running inboard to the arm.
## The model is built in the engine's mirrored build frame (see EngineModel: the root is mirrored
## on X), so "inboard" is -X here and the turbo sits at the flywheel (+X) end.
class_name TurboParts

const S = preload("res://scripts/engine_specs.gd")
const Heater = preload("res://scripts/parts/heater_tubes.gd")

const FLANGE_Z := 92.08                          # gasket face on the head port blocks
const PORT_Y := 272.5                            # exhaust port centre height (scan port rows)
const CENTER := Vector3(155.2, 361.0, 265.7)     # CHRA centre; shaft axis = X
const TURBINE_OFFSET := -34.0                    # turbine wheel centre, inboard (-X)
const COMPRESSOR_OFFSET := 40.0                  # compressor wheel centre, outboard (+X)
const TURBINE_OUTLET_FACE := Vector3(11.4, 261.65, 178.2)
const TURBINE_OUTLET_AXIS := Vector3(0.0, -0.9225, 0.3860)
## Angled outlet of the separate O2 elbow (FSM Figs. 10 and 13).
const DP_FLANGE := Vector3(70.0, 153.0, 270.0)
const DP_NORMAL := Vector3(0.0, -0.707107, 0.707107)

# Relative positions from the bare TD04LR and the bent OE actuator photos.
# Y is the common spindle axis. The 38 degree sweep is a model assumption.
# Spindle and eye in the scan at rest, projected onto the lever plane.
const WG_SHAFT := Vector3(60,312,201)
const WG_PIN := Vector3(-14,16,-15)
const WG_TRAVEL := 38.0
const WG_GLAND := Vector3(176,328,158)
# Owner-supplied installed and loose turbo photos, and FSM Fig. 9:
# separate wastegate diaphragm on the head side of the compressor face.
const ACTUATOR := WG_GLAND + Vector3.RIGHT*22
const ACTUATOR_BRACKET := CENTER + Vector3(COMPRESSOR_OFFSET - 7, 4, -62)
const SURGE_SEAT := CENTER + Vector3(COMPRESSOR_OFFSET + 7, -53, -41)
const SURGE_NORMAL := Vector3(0.0, -0.60, -0.80)
const WG_TAP := ACTUATOR+Vector3(19.65,16,-8)
const WG_TAP_AXIS := Vector3(.59,.78,-.21)
const PRESSURE_TAPS := [Vector3(30,4,52),Vector3(30,-49,42)]
const COMPRESSOR_OUTLET_LIP := CENTER + Vector3(COMPRESSOR_OFFSET, -77.0, 52.0)
const COMPRESSOR_OUTLET_AXIS := Vector3(0.0, -0.939693, 0.342020)
const COMPRESSOR_OUTLET_BEAD_R := 27.5
const COMPRESSOR_INLET_LENGTH := 58.0
const COMPRESSOR_INLET_BEAD_R := 34.0


static func turbine_center() -> Vector3:
	return CENTER + Vector3(TURBINE_OFFSET, 0, 0)


static func compressor_center() -> Vector3:
	return CENTER + Vector3(COMPRESSOR_OFFSET, 0, 0)


## Compressor inlet mouth (end of the hose bead), facing +X.
static func compressor_inlet() -> Vector3:
	return compressor_center() + Vector3(COMPRESSOR_INLET_LENGTH, 0, 0)


## Basis for a part built around local Y so that it turns about world X, rolled by `roll` about X.
## flip = false: local +Y -> world +X; flip = true: local +Y -> world -X.
static func axis_basis(roll: float, flip := false) -> Basis:
	var b := Basis(Vector3(0, 0, 1), PI / 2 if flip else -PI / 2)
	return Basis(Vector3.RIGHT, roll) * b


# ------------------------------------------------------------------ exhaust manifold
## PL Group 11 Figs. 9–13 and bare casting photos 00, 02 and 08.
## Follow the same estimated core centres as tools/cast_manifold.py.
## Gas approaches the wheel tangentially from below, then leaves along -X.
static func loop_path() -> PackedVector3Array:
	var path := PackedVector3Array([Vector3(85,275,134)])
	MeshKit.append_bend(path, Vector3(109,284,154), Vector3(103,304,194), Vector3(107,316,223))
	MeshKit.append_bend(path, Vector3(109,324,241), Vector3(111,327,258), Vector3(111,327,271))
	path.append(Vector3(121.2,331,270))
	return path


static func primary_paths() -> Array:
	var out := []
	var loop := loop_path()
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		var pts := PackedVector3Array([Vector3(cx, PORT_Y, FLANGE_Z - 20.0),
			Vector3(cx, PORT_Y, FLANGE_Z + 22.0),Vector3(cx,274,127)])
		pts.append(Vector3(lerpf(cx,85.0,.35),275,135))
		pts.append_array(loop)
		out.append(pts)
	return out


## The upper U-bend connects the exducer to the oxygen sensor housing.
static func turbine_discharge_path() -> PackedVector3Array:
	var path := PackedVector3Array([Vector3(104,361,265.7)])
	MeshKit.append_bend(path,Vector3(47,361,265.7),Vector3(-2,364,265),Vector3(-2,331,202))
	MeshKit.append_bend(path,Vector3(-2,310,163),Vector3(11.4,286,169),TURBINE_OUTLET_FACE)
	return path


static func exhaust_manifold() -> ArrayMesh:
	return preload("res://scripts/parts/manifold_casting.gd").build()


# ------------------------------------------------------------------ centre housing
static func center_housing() -> ArrayMesh:
	var parts := []
	# turbine heat shroud, bearing housing, compressor-side flange (profile along the shaft, +X)
	var p := PackedVector2Array([Vector2(0, -20.0), Vector2(24.5,-20.0), Vector2(25,-22.0), Vector2(42,-22.0), Vector2(42,-21.0), Vector2(38,-18.0), Vector2(30.0, -15.0), Vector2(27.0, -8.0), Vector2(27.0, 10.0), Vector2(32,16), Vector2(37,19), Vector2(41,21.7), Vector2(48.9,21.7), Vector2(49.1,22.1), Vector2(49.1,25.6), Vector2(48,26), Vector2(30,26), Vector2(29.6,25.6), Vector2(0,25.6)])
	parts.append([MeshKit.lathe(p, 80), Transform3D(axis_basis(0.0), CENTER * MeshKit.MM)])
	# Recessed shaft shoulders reach both wheel backs.
	_piece(parts,CENTER+Vector3.RIGHT*25.6,Vector3.RIGHT,7.4,1.2,36)
	_piece(parts,CENTER-Vector3.RIGHT*20,Vector3.RIGHT,7.4,1.2,36)
	# Bearing-housing block with the oil feed boss on top and drain flange underneath
	parts.append([MeshKit.box(Vector3(30.0, 64.0, 46.0), CENTER), Transform3D.IDENTITY])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(9.0, 14.0), 16), Transform3D(Basis(), (CENTER + Vector3(0, 36.0, 0)) * MeshKit.MM)])
	parts.append([MeshKit.box(Vector3(30.0, 8.0, 40.0), CENTER + Vector3(0, -34.0, 0)), Transform3D.IDENTITY])
	# Supply below return on the outer face (Group 11, Figs 19-20).
	for sz in [-1.0, 1.0]:
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(8.0, 12.0), 14), Transform3D(Basis(Vector3.RIGHT, PI / 2), (CENTER + Vector3(0, sz * 13.0, 28.0)) * MeshKit.MM)])
	# External tubes, hoses and fittings are separate in plumbing().
	return MeshKit.merge(parts)


# ------------------------------------------------------------------ compressor
## MHI TD04LR, 49377-00240 inlet and rear views, FSM group 11.
## The blended neck, bypass cross-passage, pressure taps and rear pilot
## are machined together in tools/cast_compressor.py. Units in mm.
const COLD_CAST := preload("res://assets/compressor.res")
const ID_ANGLE := .695
const ID_CENTER := CENTER + Vector3(COMPRESSOR_OFFSET+24.5,40.72,33.92)


static func compressor_housing() -> ArrayMesh:
	# The compressor casting was baked around the original CAD datum.
	var shift := CENTER - Vector3(184,302,300)
	var mesh := MeshKit.merge([[COLD_CAST,Transform3D(Basis.IDENTITY,shift*MeshKit.MM)]])
	var bores := [MeshKit.circle(17,Vector2.ZERO,56)]
	for p in _surge_bolt_centres(): bores.append(MeshKit.circle(3.2,p))
	var basis := InductionParts._basis_along(SURGE_NORMAL)
	var parts := [[BlockHead._drilled(_surge_outline(1),bores,3.6),
		Transform3D(basis,(SURGE_SEAT-SURGE_NORMAL*1.8)*MeshKit.MM)]]
	# Lathe the machined hose lands separately so that both thin beads
	# stay circular even at close range and at lower casting LODs.
	var inlet := PackedVector2Array([Vector2(24.6,37),Vector2(31,37),Vector2(31,50),
		Vector2(31.4,51),Vector2(33.7,52.5),Vector2(COMPRESSOR_INLET_BEAD_R,53.3),
		Vector2(COMPRESSOR_INLET_BEAD_R,55.2),Vector2(33.4,56.2),Vector2(31,57.7),
		Vector2(30,58),Vector2(25.4,58),Vector2(24.6,57.3),Vector2(24.6,37)])
	parts.append([MeshKit.lathe(inlet,96),Transform3D(axis_basis(0),compressor_center()*MeshKit.MM)])
	var outlet := PackedVector2Array([Vector2(22.4,-21),Vector2(25.4,-21),Vector2(25.4,-7),
		Vector2(25.7,-6.1),Vector2(COMPRESSOR_OUTLET_BEAD_R,-5),Vector2(COMPRESSOR_OUTLET_BEAD_R,-2),
		Vector2(26.9,-1.2),Vector2(25.6,0),Vector2(23,0),Vector2(22.4,-.6),Vector2(22.4,-21)])
	parts.append([MeshKit.lathe(outlet,96),Transform3D(_duct_basis(COMPRESSOR_OUTLET_AXIS),COMPRESSOR_OUTLET_LIP*MeshKit.MM)])
	for side in [-1,1]:
		_piece(parts,ID_CENTER+id_basis().x*side*14.7+Vector3.RIGHT*.55,Vector3.RIGHT,1.18,1.1)
	var trim := MeshKit.merge(parts)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,trim.surface_get_arrays(0))
	return mesh


static func id_basis() -> Basis:
	# Mirrored factory root. Local X is the baseline as seen from the inlet.
	var up := Vector3(0,cos(ID_ANGLE),sin(ID_ANGLE))
	return Basis(Vector3.RIGHT.cross(up),up,Vector3.RIGHT)


static func compressor_plate() -> ArrayMesh:
	return MeshKit.merge([[MeshKit.extrude(MeshKit.rounded_rect(34,14.6,1.5),1.25),
		Transform3D(id_basis(),ID_CENTER*MeshKit.MM)]])


static func compressor_fittings() -> ArrayMesh:
	var parts := []
	var profile := PackedVector2Array([Vector2(1.65,-3),Vector2(3.6,-3),Vector2(3.6,5),
		Vector2(3.15,6),Vector2(3.15,12),Vector2(3.85,12.5),Vector2(3.85,13.3),
		Vector2(3.15,15),Vector2(1.65,15),Vector2(1.65,-3)])
	var nut := BlockHead._drilled(MeshKit.circle(6.4,Vector2.ZERO,6),[MeshKit.circle(2.1)],5.3)
	for point in PRESSURE_TAPS:
		var start:Vector3 = compressor_center()+point
		parts.append([nut,Transform3D(InductionParts._basis_along(Vector3.RIGHT),(start+Vector3.RIGHT*2.5)*MeshKit.MM)])
		parts.append([MeshKit.lathe(profile,32),Transform3D(axis_basis(0),start*MeshKit.MM)])
	return MeshKit.merge(parts)


## Internal circlip, separate from the hot-side V-band and heat ring.
## Two recessed plier eyes share a plane with the split spring steel band.
static func snap_ring() -> ArrayMesh:
	var rim := MeshKit.circle(51.2,Vector2.ZERO,120,.066,TAU-.066)
	var inner := MeshKit.circle(46.4,Vector2.ZERO,120,.066,TAU-.066)
	inner.reverse()
	rim.append_array(inner)
	var eyes := []
	for s in [-1,1]:
		var p := Vector2(45,s*6.8)
		var outlines := Geometry2D.merge_polygons(rim,MeshKit.circle(3.95,p))
		rim = outlines[0]
		eyes.append(MeshKit.circle(1.65,p))
	var basis := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	return MeshKit.merge([[BlockHead._drilled(rim,eyes,2.45),
		Transform3D(basis,(compressor_center()-Vector3.RIGHT*19.65)*MeshKit.MM)]])


static func _duct_basis(axis: Vector3) -> Basis:
	return InductionParts._basis_along(axis) * Basis(Vector3.RIGHT, PI / 2)


static func _surge_bolt_centres() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 3:
		points.append(Vector2.from_angle(deg_to_rad(46.0) + i * TAU / 3.0) * 31.0)
	return points


static func _surge_outline(scale: float) -> PackedVector2Array:
	var points := MeshKit.circle(29.0, Vector2.ZERO, 48)
	for bolt in _surge_bolt_centres():
		points.append_array(MeshKit.circle(7.0, bolt, 16))
	var outline := Geometry2D.convex_hull(points)
	outline.remove_at(outline.size() - 1)
	for i in outline.size():
		outline[i] *= scale
	return outline


## Owner turbo closeup and 2003 FSM Fig. 9. The cover is one rounded triangular
## stamping with a circular pressed rim, a stepped diaphragm dome and an
## offset barb. It caps the end of the cast pocket down and forward of the inlet.
static func surge_valve() -> ArrayMesh:
	var flange_basis := InductionParts._basis_along(SURGE_NORMAL)
	var basis := _duct_basis(SURGE_NORMAL)
	var profile := PackedVector2Array([Vector2(28.5, 1.5), Vector2(27.7, 3.4), Vector2(25.3, 4.1),
		Vector2(23.8, 4.8), Vector2(22.6, 8.8), Vector2(20.4, 11.3),
		Vector2(16.4, 11.9), Vector2(15.3, 12.8), Vector2(14.6, 16.5), Vector2(12.3, 17.8),
		Vector2(0, 17.8)])
	var nipple_axis := surge_tap_axis()
	var nipple_base := surge_tap()
	var nipple_basis := _duct_basis(nipple_axis)
	var nipple := PackedVector2Array([Vector2(4.0, -2.0), Vector2(4.0, 3.0), Vector2(2.3, 4.0),
		Vector2(2.3, 13.0), Vector2(2.9, 14.0), Vector2(2.3, 15.0), Vector2(1.1, 15.0)])
	return MeshKit.merge([
		[MeshKit.extrude(_surge_outline(1.0), 2.8), Transform3D(flange_basis, (SURGE_SEAT + SURGE_NORMAL * 1.4) * MeshKit.MM)],
		[MeshKit.lathe(profile, 48), Transform3D(basis, SURGE_SEAT * MeshKit.MM)],
		[MeshKit.lathe(nipple, 16), Transform3D(nipple_basis, nipple_base * MeshKit.MM)],
	])


static func surge_tap() -> Vector3:
	var face := InductionParts._basis_along(SURGE_NORMAL)
	return SURGE_SEAT+SURGE_NORMAL*14+face.x*5-face.y*12


static func surge_tap_axis() -> Vector3:
	return (SURGE_NORMAL*.34-InductionParts._basis_along(SURGE_NORMAL).y*.93).normalized()


static func surge_valve_bolts() -> ArrayMesh:
	var basis := InductionParts._basis_along(SURGE_NORMAL)
	var lathe_basis := basis * Basis(Vector3.RIGHT, PI / 2)
	var washer := MeshKit.lathe(RotatingParts._cyl_profile(5.6, 1.3), 24)
	var head := MeshKit.lathe(RotatingParts._cyl_profile(4.6, 4.0), 6, false)
	var parts := []
	for p in _surge_bolt_centres():
		var bolt := SURGE_SEAT + basis * Vector3(p.x, p.y, 0.0)
		parts.append([washer, Transform3D(lathe_basis, (bolt + SURGE_NORMAL * 3.25) * MeshKit.MM)])
		parts.append([head, Transform3D(lathe_basis, (bolt + SURGE_NORMAL * 5.6) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Compressor wheel: 6 full + 6 splitter blades swept back at the inducer, flat backplate.
static func compressor_wheel() -> ArrayMesh:
	var wheel := MeshKit.impeller(S.COMPRESSOR_BLADES / 2, S.COMPRESSOR_WHEEL_EXDUCER * 0.5,
		7.5, S.COMPRESSOR_WHEEL_INDUCER * 0.5, 26.0, 4.5, 52.0, true)
	var parts := [[wheel,Transform3D.IDENTITY]]
	_piece(parts,Vector3.UP*26.7,Vector3.UP,6.6,1.8,36)
	_piece(parts,Vector3.UP*29.6,Vector3.UP,5.8,4.7,6)
	_piece(parts,Vector3.UP*32.1,Vector3.UP,3.15,1.3,32)
	return MeshKit.merge(parts)


## Turbine wheel (TD04LR reverse rotation): nine blades, radial at the 47.2 mm inlet rim and
## twisted at the 41.2 mm exducer, on a short hub.
static func turbine_wheel() -> ArrayMesh:
	return MeshKit.impeller(S.TURBINE_BLADES, S.TURBINE_WHEEL_INDUCER * 0.5, 8.0, S.TURBINE_WHEEL_EXDUCER * 0.5, 22.0, 9.0, -38.0, false)


## Transforms (metres) for the two wheels; spin them about their local Y. The compressor inducer
## faces outboard (+X), the turbine exducer inboard (-X).
static func compressor_wheel_xf() -> Transform3D:
	return Transform3D(axis_basis(0.0), (compressor_center() - Vector3(12.0, 0, 0)) * MeshKit.MM)


static func turbine_wheel_xf() -> Transform3D:
	return Transform3D(axis_basis(0.0, true), (turbine_center() + Vector3(12.0, 0, 0)) * MeshKit.MM)


# ------------------------------------------------------------------ wastegate
## The internal arm and the external lever share the vertical spindle.
static func wastegate_flapper() -> ArrayMesh:
	# Same spindle as the outer bellcrank. The poppet sits inside the cast outlet.
	var arm := MeshKit.tube(PackedVector3Array([Vector3(0,-13,0),Vector3(0,-17,0),
		Vector3(-17,-17,-3)]),4,16)
	return MeshKit.merge([[arm,Transform3D.IDENTITY],
		[MeshKit.lathe(RotatingParts._cyl_profile(12,3.6),28),
			Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-17,-17,-4)*MeshKit.MM)]])


static func gate_basis(opening: float) -> Basis:
	return Basis(Vector3.UP,deg_to_rad(WG_TRAVEL)*clampf(opening,0.0,1.0))


## A rigid dogleg with a sliding shank. Solve the slider position from the
## wrist-pin arc, then rotate about the eye. Never stretch or rebuild the rod.
static func rod_pose(opening: float) -> Transform3D:
	var eye := WG_SHAFT + gate_basis(opening)*WG_PIN
	var span := WG_GLAND - (WG_SHAFT + WG_PIN)
	# In the eye frame the straight tail runs parallel to X at z = span.z.
	# Solve for the rotation that keeps the fixed gland on that line.
	var delta := WG_GLAND - eye
	var angle := asin(span.z/delta.length()) - atan2(delta.z,delta.x)
	return Transform3D(Basis(Vector3.UP,angle),eye*MeshKit.MM)


static func wastegate_rod() -> ArrayMesh:
	var span := WG_GLAND - (WG_SHAFT + WG_PIN)
	var path := PackedVector3Array([Vector3(5,0,0),Vector3(18,0,0)])
	MeshKit.append_bend(path,Vector3(26,0,0),Vector3(26,0,-1),Vector3(34,0,-4))
	MeshKit.append_bend(path,Vector3(54,0,-12),Vector3(83,0,-28),Vector3(98,0,-28))
	path.append(span + Vector3.RIGHT*21)
	var eye := MeshKit.frame_plate(MeshKit.circle(7.6,Vector2.ZERO,32),MeshKit.circle(3.6,Vector2.ZERO,32),4.2)
	return MeshKit.merge([[eye,Transform3D(BlockHead.FLAT,Vector3.ZERO)],
		[MeshKit.tube(path,2.7,16),Transform3D.IDENTITY],
		[MeshKit.sweep(PackedVector3Array([Vector3(5,0,0),Vector3(12,0,0),Vector3(19,0,0)]),
			PackedFloat32Array([5.2,4,2.8]),PackedFloat32Array([2,2,2.7]),3,16),Transform3D.IDENTITY]])


static func wastegate_lever() -> ArrayMesh:
	var pivot := Vector3.UP*8.5
	var pin := WG_PIN - Vector3.UP*7.5
	var flank := pin - pivot
	var frame := Basis(flank.normalized(),flank.normalized().cross(Vector3.UP),Vector3.DOWN)
	var arm := MeshKit.extrude(MeshKit.rounded_rect(flank.length()+16,16,7.9),6.5)
	var clip := PackedVector3Array()
	for p in [Vector3(5.5,0,0),Vector3(-5,0,0),Vector3(-6,0,3),Vector3(-3,0,5),
			Vector3(1,0,4),Vector3(5,0,5),Vector3(10,0,4)]:
		clip.append(WG_PIN + Vector3.UP*4.9 + p)
	return MeshKit.merge([
		[MeshKit.tube(PackedVector3Array([Vector3.DOWN*18,Vector3.UP*13]),4.8,20),Transform3D.IDENTITY],
		[arm,Transform3D(frame,(pivot+pin)*.5*MeshKit.MM)],
		[MeshKit.lathe(RotatingParts._cyl_profile(7.4,5.5),20),Transform3D(Basis(),pivot*MeshKit.MM)],
		[MeshKit.lathe(RotatingParts._cyl_profile(6,5.5),20),Transform3D(Basis(),pin*MeshKit.MM)],
		[MeshKit.lathe(RotatingParts._cyl_profile(3.4,16),20),Transform3D(Basis(),(pin+Vector3.UP*6)*MeshKit.MM)],
		[MeshKit.lathe(RotatingParts._cyl_profile(5.2,2.2),20),Transform3D(Basis(),(WG_PIN+Vector3.UP*3.2)*MeshKit.MM)],
		[MeshKit.tube(clip,0.85,10),Transform3D.IDENTITY]])


static func wastegate_actuator() -> ArrayMesh:
	var parts := []
	# Stock stamped actuator (installed TD04LR and refs/27/01,05,08).
	# The centre is a die impression. The pressure nipple leaves an
	# offset raised land and points obliquely away from the scroll.
	var can := PackedVector2Array([Vector2(3.6,-22),Vector2(23,-22),Vector2(25.2,-21.7),
		Vector2(27.5,-20.6),Vector2(29.5,-18.8),Vector2(30.6,-16.4),Vector2(31,-14),
		Vector2(31.5,-4),Vector2(32.3,-3),Vector2(34.1,-2.8),Vector2(35,-2),
		Vector2(35,1),Vector2(34.7,2.2),Vector2(33.8,2.9),Vector2(32.4,3.1),
		Vector2(31.8,3.6),Vector2(31.6,5),Vector2(31.2,13.6),Vector2(30.8,15.5),
		Vector2(29.9,17.5),Vector2(28.6,18.9),Vector2(26.8,19.9),Vector2(24.8,20.3),
		Vector2(10,20.5),Vector2(8.5,20.3),Vector2(6.4,18.6),Vector2(5,18.2),Vector2(0,18.2)])
	var xf := Transform3D(axis_basis(0),ACTUATOR*MeshKit.MM)
	parts.append([MeshKit.lathe(can,96),xf])
	var hem := MeshKit.circle(.72,Vector2(34.84,-1.4),10)
	hem.append(hem[0])
	parts.append([MeshKit.lathe(hem,96),xf])
	var base := WG_TAP
	var exit := WG_TAP_AXIS.normalized()
	var spigot := PackedVector2Array([Vector2(1.5,-3),Vector2(4.9,-3),Vector2(4.7,2),
		Vector2(3.8,3.5),Vector2(2.95,5),Vector2(2.95,20),Vector2(3.55,20.6),
		Vector2(3.55,21.5),Vector2(2.9,23),Vector2(1.5,23),Vector2(1.5,-3)])
	parts.append([MeshKit.lathe(spigot,32),Transform3D(_duct_basis(exit),base*MeshKit.MM)])
	# Bent bracket carries the can on the head side, separate from the surge cover.
	var bracket := PackedVector3Array([WG_GLAND+Vector3.BACK*9,WG_GLAND+Vector3.BACK*24,ACTUATOR_BRACKET])
	parts.append([MeshKit.sweep(bracket, 3, 13, 4, 16, true, null, Vector3.RIGHT), Transform3D.IDENTITY])
	var gland := MeshKit.lathe(PackedVector2Array([Vector2(3.5,-6), Vector2(6,-6),
		Vector2(8,0), Vector2(3.5,0), Vector2(3.5,-6)]),24)
	parts.append([gland,Transform3D(axis_basis(0),WG_GLAND*MeshKit.MM)])
	return MeshKit.merge(parts)


# ------------------------------------------------------------------ downpipe
## Mopar 4884275AB, FSM Figs. 10 and 13, and Modern Performance stock-turbo
## MPx elbow photos. The four M8 fasteners attach to the cast turbine face.
## The separate lower diamond turns farther aft to seat the downpipe gasket.
static func outlet_path() -> PackedVector3Array:
	var path := PackedVector3Array([TURBINE_OUTLET_FACE])
	MeshKit.append_bend(path, TURBINE_OUTLET_FACE + TURBINE_OUTLET_AXIS * 36.0,
		DP_FLANGE - DP_NORMAL * 40.0, DP_FLANGE)
	# Keep the first tube ring square to the flange. The first chord of
	# the sampled curve otherwise crosses the manifold's machined face.
	path[1] = path[0] + (path[1]-path[0]).project(TURBINE_OUTLET_AXIS)
	return path


static func outlet_housing() -> ArrayMesh:
	var path := outlet_path()
	var radii := PackedFloat32Array()
	for i in path.size():
		radii.append(lerpf(33.0, 30.5, smoothstep(0.0, 1.0, float(i) / (path.size() - 1))))
	var upper := InductionParts._basis_along(TURBINE_OUTLET_AXIS)
	var lower := InductionParts._basis_along(DP_NORMAL)
	var parts := [
		[MeshKit.tube(path, radii, 40, false), Transform3D.IDENTITY],
		[_exhaust_flange(10.0, true), Transform3D(upper, (TURBINE_OUTLET_FACE + TURBINE_OUTLET_AXIS * 5.0) * MeshKit.MM)],
		[_exhaust_flange(10.0, false), Transform3D(lower, (DP_FLANGE - DP_NORMAL * 5.0) * MeshKit.MM)],
		_oxygen_bung(true),
		[MeshKit.lathe(RotatingParts._cyl_profile(8.0, 15.0), 18), Transform3D(_duct_basis(Vector3.LEFT),
			(path[11] + Vector3(-33.0, 0.0, -9.0)) * MeshKit.MM)],
	]
	return MeshKit.merge(parts)


static func _bolt_pattern(upper: bool) -> PackedVector2Array:
	# Four measured hole centres projected onto the outlet plane.
	if upper:
		return PackedVector2Array([Vector2(56.73,11.89),Vector2(-12.04,56.75),
			Vector2(-56.71,-11.89),Vector2(11.98,-56.77)])
	var x := 40.0
	var y := 38.0
	return PackedVector2Array([Vector2(x, 0), Vector2(0, y), Vector2(-x, 0), Vector2(0, -y)])


## Rounded diamond flange with an open gas bore and four drilled ears.
static func _exhaust_flange(thickness: float, upper: bool) -> ArrayMesh:
	var pattern := _bolt_pattern(upper)
	var drill := 4.5
	var ear_points := PackedVector2Array()
	var angles := PackedFloat32Array()
	for k in 192:
		angles.append(TAU * k / 192)
	for bolt in pattern:
		ear_points.append_array(MeshKit.circle(9.5, bolt, 12))
		var half_angle := asin(drill / bolt.length())
		angles.append(fposmod(bolt.angle() - half_angle, TAU))
		angles.append(fposmod(bolt.angle() + half_angle, TAU))
	angles.sort()
	var outline := Geometry2D.convex_hull(ear_points)
	var edge := PackedVector2Array()
	for a in angles:
		var ray := Vector2.from_angle(a)
		for i in outline.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, ray * 70.0, outline[i], outline[i + 1])
			if hit != null:
				edge.append(hit - ray * (2.0 * pow(absf(sin(2.0 * a)), 4.0)))
				break
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bore := 28.0 if upper else 26.5
	var half := thickness * 0.5
	for i in angles.size():
		var j := (i + 1) % angles.size()
		var a := Vector2.from_angle(angles[i])
		var b := Vector2.from_angle(angles[j])
		var mid := (a + b).normalized()
		var bolt := pattern[posmod(roundi(mid.angle() / (PI * 0.5)), 4)]
		var inner_a := a * bore
		var inner_b := b * bore
		_flange_wall(st, inner_b, inner_a, half)
		_flange_wall(st, edge[i], edge[j], half)
		if absf(mid.cross(bolt)) >= drill:
			_flange_faces(st, inner_a, inner_b, edge[i], edge[j], half)
			continue
		# Radial rays split at the near and far arcs of the bolt hole.
		var a_span := sqrt(maxf(0.0, drill * drill - a.cross(bolt) * a.cross(bolt)))
		var b_span := sqrt(maxf(0.0, drill * drill - b.cross(bolt) * b.cross(bolt)))
		var near_a := a * (a.dot(bolt) - a_span)
		var near_b := b * (b.dot(bolt) - b_span)
		var far_a := a * (a.dot(bolt) + a_span)
		var far_b := b * (b.dot(bolt) + b_span)
		_flange_faces(st, inner_a, inner_b, near_a, near_b, half)
		_flange_faces(st, far_a, far_b, edge[i], edge[j], half)
		_flange_wall(st, near_a, near_b, half)
		_flange_wall(st, far_b, far_a, half)
	return MeshKit._finish(st)


static func _flange_faces(st: SurfaceTool, ia: Vector2, ib: Vector2, oa: Vector2, ob: Vector2, half: float) -> void:
	for z in [half, -half]:
		var points := [ia, oa, ob, ia, ob, ib] if z < 0.0 else [ia, ob, oa, ia, ib, ob]
		for p in points:
			st.add_vertex(Vector3(p.x, p.y, z) * MeshKit.MM)


static func _flange_wall(st: SurfaceTool, a: Vector2, b: Vector2, half: float) -> void:
	var front_a := Vector3(a.x, a.y, half)
	var front_b := Vector3(b.x, b.y, half)
	var back_a := Vector3(a.x, a.y, -half)
	var back_b := Vector3(b.x, b.y, -half)
	for p in [front_a, front_b, back_b, front_a, back_b, back_a]:
		st.add_vertex(p * MeshKit.MM)


static func exhaust_joint_hardware() -> ArrayMesh:
	var flat := InductionParts._basis_along(DP_NORMAL)
	var parts := [[_exhaust_flange(1.4, false), Transform3D(flat, (DP_FLANGE + DP_NORMAL * 0.7) * MeshKit.MM)]]
	# Seat the manifold hardware on the ten ears without filling the
	# casting bores. The joint hardware withdraws as a separate item.
	for bolt in BlockHead.mount_pattern(false):
		var base := Vector3(bolt.x, PORT_Y + bolt.y, FLANGE_Z)
		_piece(parts,base+Vector3.BACK*6,Vector3.BACK,3.85,30,20)
		_piece(parts,base+Vector3.BACK*12,Vector3.BACK,8.6,2,28)
		_piece(parts,base+Vector3.BACK*16.5,Vector3.BACK,7.55,7,6)
	for upper in [true, false]:
		var axis := TURBINE_OUTLET_AXIS if upper else DP_NORMAL
		var face := TURBINE_OUTLET_FACE if upper else DP_FLANGE
		var flange_basis := InductionParts._basis_along(axis)
		var bolt_basis := _duct_basis(axis)
		var offset := 13.0 if upper else 14.0
		for p in _bolt_pattern(upper):
			var origin := face + flange_basis * Vector3(p.x, p.y, offset)
			parts.append([MeshKit.lathe(RotatingParts._cyl_profile(6.8, 6.0), 6, false),
				Transform3D(bolt_basis, origin * MeshKit.MM)])
			parts.append([MeshKit.lathe(RotatingParts._cyl_profile(4.0, 20.0), 12),
				Transform3D(bolt_basis, (origin - axis * 12.0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## 2004 SRT-4 Group 14, heated oxygen sensor M18 x 1.5 seat.
## Retain the bung on the pipe when the wired probes are withdrawn.
static func oxygen_axis(upstream:bool) -> Vector3:
	return (Vector3(-.74,.22,.636) if upstream else Vector3(-.48,.86,.167)).normalized()


static func oxygen_seat(upstream:bool) -> Vector3:
	var center := outlet_path()[7] if upstream else DOWNPIPE_TUNNEL + DOWNPIPE_TUNNEL_AXIS.normalized()*183.0
	return center + oxygen_axis(upstream)*(44.0 if upstream else 40.0)


static func _oxygen_bung(upstream:bool) -> Array:
	var boss := PackedVector2Array([Vector2(9,-21),Vector2(15,-21),Vector2(15,-12),
		Vector2(13,-9),Vector2(13,-1),Vector2(12,0),Vector2(9,0),Vector2(9,-21)])
	return [MeshKit.lathe(boss,32), Transform3D(_duct_basis(oxygen_axis(upstream)),oxygen_seat(upstream)*MeshKit.MM)]

const DOWNPIPE_TUNNEL := Vector3(57, -74, 509)
const DOWNPIPE_TUNNEL_AXIS := Vector3(-0.08, -0.233, 0.969)


## FSM Fig. 10 and Modern Performance's catted Neon downpipe side profile:
## a straight inclined entry and one bend into the underfloor converter run.
static func downpipe_path() -> PackedVector3Array:
	var straight := DP_FLANGE + DP_NORMAL * 87.0
	var underfloor := DOWNPIPE_TUNNEL_AXIS.normalized()
	var path := PackedVector3Array([DP_FLANGE + DP_NORMAL * 1.4, straight])
	MeshKit.append_bend(path, straight + DP_NORMAL * 97.0, DOWNPIPE_TUNNEL - underfloor * 87.0, DOWNPIPE_TUNNEL)
	path.append(DOWNPIPE_TUNNEL + underfloor * 292.0)
	return path


static func downpipe() -> ArrayMesh:
	var path := downpipe_path()
	var underfloor := DOWNPIPE_TUNNEL_AXIS.normalized()
	var parts := [[MeshKit.tube(path, 29.0, 40, false), Transform3D.IDENTITY]]
	parts.append([_exhaust_flange(10.0, false), Transform3D(InductionParts._basis_along(DP_NORMAL),
		(DP_FLANGE + DP_NORMAL * 6.4) * MeshKit.MM)])
	var catalyst := PackedVector2Array([Vector2(29, 0), Vector2(31, 5), Vector2(39, 19),
		Vector2(43, 34), Vector2(43, 115), Vector2(39, 130), Vector2(31, 144), Vector2(29, 150)])
	parts.append([MeshKit.lathe(catalyst, 40), Transform3D(_duct_basis(underfloor), (DOWNPIPE_TUNNEL + underfloor * 17.0) * MeshKit.MM)])
	parts.append(_oxygen_bung(false))
	var flex := PackedVector2Array([Vector2(29, 206), Vector2(35, 209)])
	for i in 12:
		flex.append(Vector2(36, 212.0 + 4.5 * i))
		flex.append(Vector2(34, 214.0 + 4.5 * i))
	flex.append(Vector2(35, 269))
	flex.append(Vector2(29, 274))
	parts.append([MeshKit.lathe(flex, 40), Transform3D(_duct_basis(underfloor), DOWNPIPE_TUNNEL * MeshKit.MM)])
	return MeshKit.merge(parts)


## Paths for airflow particles (metres): exhaust from each port to the downpipe, and the wastegate
## bypass branch.
static func exhaust_flow_paths() -> Dictionary:
	var out := {}
	var down := downpipe_path()
	var discharge := turbine_discharge_path()
	var elbow := outlet_path()
	var paths := primary_paths()
	for c in 4:
		var pts := PackedVector3Array()
		pts.append_array(paths[c])
		pts.append(turbine_center())
		pts.append_array(discharge)
		pts.append_array(elbow)
		pts.append_array(down)
		out["exhaust_%d" % (c + 1)] = _curve(pts)
	var wg := PackedVector3Array([Vector3(43,274,127),Vector3(43,295,160),Vector3(43,295,182),
		WG_SHAFT + Vector3(-17,-17,-4),Vector3(43,295,208),Vector3(19,290,188)])
	wg.append_array(elbow)
	wg.append_array(down)
	out["wastegate"] = _curve(wg)
	return out


static func _curve(pts_mm: PackedVector3Array) -> Curve3D:
	var c := Curve3D.new()
	for p in pts_mm:
		c.add_point(p * MeshKit.MM)
	return c

# 2005 PL/SRT-4 Group 11, Figs 19-26. Rear face fittings share datums
# with the block bosses. Bend radii are fitted to this engine, in mm.
const OIL_PORT := Vector3(130,94,103)
const WATER_PORT := Vector3(171,178,103)
const DRAIN_PORT := Vector3(40,52,113)
const DRAIN_LIP := CENTER + Vector3(0,-38,0)
const RETURN_STUD := Vector3(172,BlockHead.HEAD_TOP+20,101)


static func drain_path() -> PackedVector3Array:
	var a := PackedVector3Array([DRAIN_LIP, DRAIN_LIP+Vector3.DOWN*22])
	MeshKit.append_bend(a,Vector3(155,246,266),Vector3(151,211,258),Vector3(156,180,223))
	MeshKit.append_bend(a,Vector3(132,155,183),Vector3(103,130,153),Vector3(85,111,146))
	a.append(Vector3(70,95,140))
	return a


static func drain_hose() -> PackedVector3Array:
	var p := drain_path()
	var axis := (p[-1]-p[-2]).normalized()
	var a := PackedVector3Array([p[-1]-axis*9,p[-1]+axis*10])
	MeshKit.append_bend(a,a[-1]+axis*20,DRAIN_PORT+Vector3(1,6,26),DRAIN_PORT+Vector3(0,0,16))
	a.append(DRAIN_PORT+Vector3(0,0,5))
	return a


static func _piece(parts: Array, p: Vector3, d: Vector3, r: float, height: float, segments := 24) -> void:
	var h := height*0.5
	var bevel := minf(0.6,h*0.6)
	var profile := PackedVector2Array([Vector2(0,-h),Vector2(r-bevel,-h),Vector2(r,bevel-h),
		Vector2(r,h-bevel),Vector2(r-bevel,h),Vector2(0,h)])
	parts.append([MeshKit.lathe(profile,segments,segments>8),Transform3D(Basis(Quaternion(Vector3.UP,d)),p*MeshKit.MM)])


static func plumbing() -> Dictionary:
	var hoses := []
	var unions := []
	var feed := []
	var drain := []
	var supply := []
	var ret := []
	var hardware := []
	var top := CENTER + Vector3.UP*43
	for p in [OIL_PORT,WATER_PORT]:
		_piece(unions,p+Vector3.BACK*4,Vector3.BACK,10,10,6)
		_piece(hardware,p+Vector3.BACK*14,Vector3.BACK,8,11,6)
	_piece(unions,top+Vector3.UP*3,Vector3.UP,8.4,8,6)
	_piece(hardware,top+Vector3.UP*13,Vector3.UP,7.8,12,6)
	var oil := PackedVector3Array([top+Vector3.UP*18, top+Vector3.UP*27])
	MeshKit.append_bend(oil,Vector3(155,451,266),Vector3(151,454,239),Vector3(153,448,211))
	MeshKit.append_bend(oil,Vector3(157,436,154),Vector3(196,396,138),Vector3(196,326,146))
	oil.append(Vector3(196,157,146))
	MeshKit.append_bend(oil,Vector3(196,116,146),Vector3(171,94,154),Vector3(146,94,146))
	MeshKit.append_bend(oil,Vector3(134,94,142),Vector3(130,94,138),OIL_PORT+Vector3.BACK*18)
	feed.append([MeshKit.tube(oil,3.5,16,false),Transform3D.IDENTITY])
	# Two vertically stacked banjos on the same side, each with two crush washers.
	for s in [-1,1]:
		var pivot := CENTER + Vector3(0,13*s,41)
		_piece(hardware,pivot,Vector3.BACK,10,12)
		for offset in [-6.7,6.7]:
			_piece(unions,pivot+Vector3.BACK*offset,Vector3.BACK,9.3,1.4)
		_piece(hardware,pivot+Vector3.BACK*11,Vector3.BACK,8.4,7.5,6)
	var water := PackedVector3Array([CENTER+Vector3(0,-21,41),CENTER+Vector3(0,-46,41)])
	MeshKit.append_bend(water,Vector3(155,258,306),Vector3(156,233,284),Vector3(164,214,260))
	MeshKit.append_bend(water,Vector3(172,195,236),Vector3(185,189,221),Vector3(189,186,185))
	MeshKit.append_bend(water,Vector3(178,182,162),Vector3(171,178,149),WATER_PORT+Vector3.BACK*18)
	supply.append([MeshKit.tube(water,5.2,20,false),Transform3D.IDENTITY])
	var back := PackedVector3Array([CENTER+Vector3(0,21,41),CENTER+Vector3(0,68,41)])
	MeshKit.append_bend(back,Vector3(155,441,307),Vector3(141,442,306),Vector3(133,441,290))
	MeshKit.append_bend(back,Vector3(119,440,251),Vector3(128,421,204),Vector3(128,411,164))
	MeshKit.append_bend(back,Vector3(128,411,137),Vector3(135,411,129),Vector3(157,411,129))
	# PL 11-13 Fig. 22 and installed MPx 11054/55. Cross the cover end
	# before dropping toward the upturned takeoff on the smaller heater tube.
	back.append(Vector3(220,411,129))
	MeshKit.append_bend(back,Vector3(245,411,129),Vector3(246,407,115),Vector3(246,406,87))
	back.append(Vector3(246,403,-38))
	MeshKit.append_bend(back,Vector3(246,402,-66),Vector3(254,389,-83),Vector3(268,367,-82))
	var tip := Heater.TURBO_ROOT+Heater.TURBO_AXIS*38
	var leg := Vector3(.52,-.84,.4).normalized()
	back.append(Vector3(281,346,-72))
	ret.append([MeshKit.tube(back,6,20,false),Transform3D.IDENTITY])
	_piece(hardware,RETURN_STUD,Vector3.UP,3.2,20)
	_piece(hardware,RETURN_STUD+Vector3.UP*6,Vector3.UP,6,5,6)
	hardware.append([MeshKit.sweep(PackedVector3Array([RETURN_STUD,Vector3(172,408,116),
		Vector3(172,404,129)]),7,1.6,4,10),Transform3D.IDENTITY])
	_piece(hardware,Vector3(172,411,129),Vector3.RIGHT,8.1,13)
	var join := PackedVector3Array([back[-1]-leg*16,back[-1]])
	MeshKit.append_bend(join,back[-1]+leg*18,tip+Heater.TURBO_AXIS*18,tip)
	join.append(tip-Heater.TURBO_AXIS*19)
	hoses.append([Heater.sleeve(join,9,6,5.65)])
	# Two-bolt drain flange, followed by the formed tube, heat sleeve and hose.
	var pad := BlockHead._drilled(MeshKit.rounded_rect(24,48,11),[MeshKit.circle(7.9),
		MeshKit.circle(3.1,Vector2(0,17)),MeshKit.circle(3.1,Vector2(0,-17))],5)
	drain.append([pad,Transform3D(BlockHead.FLAT,(DRAIN_LIP+Vector3.DOWN*2.5)*MeshKit.MM)])
	for s in [-1,1]:
		_piece(hardware,DRAIN_LIP+Vector3(0,-7.5,s*17),Vector3.UP,5.3,5,6)
	var p := drain_path()
	# The gasket face sees an open bore. The outer wall begins below the flange.
	drain.append([MeshKit.tube(p,7.9,24,false),Transform3D.IDENTITY])
	p[0] += Vector3.DOWN*5
	drain.append([MeshKit.tube(p,9.4,24,false),Transform3D.IDENTITY])
	var wrap := MeshKit.tube(p.slice(11,p.size()-2),12.6,24,false)
	var hose := drain_hose()
	hoses.append([MeshKit.tube(hose,12.1,24,false),Transform3D.IDENTITY])
	var nipple := MeshKit.lathe(PackedVector2Array([Vector2(7.7,0),Vector2(10.6,0),Vector2(10.6,3),
		Vector2(9.6,4),Vector2(9.6,14),Vector2(10,15),Vector2(9.6,16),Vector2(7.7,16),Vector2(7.7,0)]),32)
	drain.append([nipple,Transform3D(Basis(Vector3.RIGHT,PI/2),DRAIN_PORT*MeshKit.MM)])
	for path in [hose,join]:
		var r := 12.1 if path == hose else 9.0
		for end in [0,-1]:
			var axis: Vector3 = (path[1 if end == 0 else -2]-path[end]).normalized()
			hardware.append([BlockHead._hose_clamp(path[end]+axis*6,axis,r,Vector3.RIGHT if absf(axis.y)>.9 else Vector3.UP),Transform3D.IDENTITY])
	return {"TurboOilSupply":MeshKit.merge(feed),"TurboDrainTube":MeshKit.merge(drain),
		"TurboWaterSupply":MeshKit.merge(supply),"TurboWaterReturn":MeshKit.merge(ret),
		"TurboUnions":MeshKit.merge(unions),"TurboLineFittings":MeshKit.merge(hardware),
		"TurboLineHoses":MeshKit.merge(hoses),"TurboDrainSleeve":wrap}
