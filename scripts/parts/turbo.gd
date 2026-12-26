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
const Flex = preload("res://scripts/parts/hose_flex.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")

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
const Cartridge = preload("res://scripts/parts/td04_cartridge.gd")
const ROTOR_KEYS := Cartridge.ROTOR_KEYS
const BRONZE_KEYS := Cartridge.BRONZE_KEYS


static func center_housing() -> ArrayMesh:
	# PL 11-12/14 Figs. 19–26, refs/22-turbo-manifold/06,08. Leave
	# room for both banjo tips, the oil union and two M6 drain screws.
	# tools/cast_cartridge.py bakes the socketed middle only.
	var mesh := preload("res://assets/cartridge.res").duplicate() as ArrayMesh
	var ends:=MeshKit.merge([[Cartridge.registers(),Transform3D(Basis.IDENTITY,CENTER*MeshKit.MM)]])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ends.surface_get_arrays(0))
	return mesh


static func cartridge_parts() -> Dictionary:
	return Cartridge.parts()


## Relative to the housing. Draw the cover off before the nut, then the
## compressor and insert. The shaft stays attached to its turbine. Release
## seals from their grooves only once the relevant shaft is out of its bore.
static func cartridge_offset(key:String,amount:float) -> Vector3:
	var x:=0.0
	match key:
		"CompressorHousing","BoostFittings","CompressorPlate","CompressorMark","WastegateActuator","WastegateRod","SurgeValve","SurgeValveBolts":
			x=536*smoothstep(.405,.78,amount)
		"CompressorSnapRing":
			x=-18*smoothstep(.354,.404,amount)-119*smoothstep(.83,.97,amount)
		"TurboShaftNut": x=386*smoothstep(.51,.85,amount)
		"CompressorWheel": x=343*smoothstep(.552,.877,amount)
		"TurboCoverOSeal": x=294*smoothstep(.58,.883,amount)
		"TurboPlateClip": x=259*smoothstep(.617,.891,amount)
		"TurboSealPlate": x=225*smoothstep(.65,.91,amount)
		"TurboPlateOSeal":
			x=225*smoothstep(.65,.91,amount)-34*smoothstep(.83,.98,amount)
		"TurboCompressorSeal":
			x=129*smoothstep(.707,.945,amount)+30*smoothstep(.825,.985,amount)
		"TurboThrustCollar": x=129*smoothstep(.707,.945,amount)
		"TurboOilDeflector": x=106*smoothstep(.723,.955,amount)
		"TurboThrustBearing": x=83*smoothstep(.74,.965,amount)
		"TurboThrustSpacer": x=62*smoothstep(.754,.976,amount)
		# Melett TD04 Fig. 6/7. Expose both internal retaining rings
		# by sliding the two journals off their respective ends first.
		"TurboColdBearing": x=42*smoothstep(.778,.99,amount)
		"TurboColdClip": x=30*smoothstep(.833,1,amount)
		"TurbineWheel","TurboShaft": x=-307*smoothstep(.7,.89,amount)
		"TurboTurbineSeal":
			x=-307*smoothstep(.7,.89,amount)+117*smoothstep(.844,.989,amount)
		"TurboHeatShield": x=-150*smoothstep(.773,.95,amount)
		"TurboHotBearing": x=-79*smoothstep(.812,.981,amount)
		"TurboHotClip": x=-43*smoothstep(.856,1,amount)
	if key in ["WastegateActuator","WastegateRod"]:
		return Vector3.RIGHT*x*MeshKit.MM+Vector3.FORWARD*.094*smoothstep(.47,.655,amount)
	if key=="SurgeValveBolts":
		return Vector3.RIGHT*x*MeshKit.MM+SURGE_NORMAL*.092*smoothstep(.572,.82,amount)
	if key=="SurgeValve":
		return Vector3.RIGHT*x*MeshKit.MM+SURGE_NORMAL*.038*smoothstep(.64,.9,amount)
	if key=="BoostFittings": x+=34*smoothstep(.62,.89,amount)
	return Vector3.RIGHT*x*MeshKit.MM


## Radial deflection of the split rings while traversing a shoulder.
static func cartridge_scale(key:String,amount:float) -> Vector3:
	var r:=1.0
	match key:
		"CompressorSnapRing": r-=.044*(smoothstep(.32,.354,amount)-smoothstep(.377,.388,amount))
		"TurboCoverOSeal": r+=.072*(smoothstep(.55,.58,amount)-smoothstep(.61,.66,amount))
		"TurboPlateClip": r-=.085*(smoothstep(.593,.617,amount)-smoothstep(.65,.68,amount))
		"TurboColdClip": r-=.056*(smoothstep(.808,.833,amount)-smoothstep(.908,.952,amount))
		"TurboHotClip": r-=.056*(smoothstep(.832,.856,amount)-smoothstep(.920,.960,amount))
		"TurboPlateOSeal": r+=.19*(smoothstep(.804,.83,amount)-smoothstep(.894,.94,amount))
		"TurboCompressorSeal": r+=.157*(smoothstep(.798,.825,amount)-smoothstep(.89,.94,amount))
		"TurboTurbineSeal": r+=.132*(smoothstep(.815,.844,amount)-smoothstep(.89,.94,amount))
	return Vector3(1,r,r)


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
	var rim := MeshKit.circle(50.86,Vector2.ZERO,120,.066,TAU-.066)
	var inner := MeshKit.circle(46.4,Vector2.ZERO,120,.066,TAU-.066)
	inner.reverse()
	rim.append_array(inner)
	var eyes := []
	for s in [-1,1]:
		var p := Vector2(46.55,s*6.8)
		var outlines := Geometry2D.merge_polygons(rim,MeshKit.circle(3.51,p))
		rim = outlines[0]
		eyes.append(MeshKit.circle(1.65,p))
	# The plier tabs leave the oil feed clear while the clip passes over
	# the register. Clock relative to the -Z side of the centre barrel.
	var basis := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
	return MeshKit.merge([[BlockHead._drilled(rim,eyes,2.17),
		Transform3D(basis,Vector3.RIGHT*20.35*MeshKit.MM)]])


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
	# Leave a flat annulus clear of the three flange heads on the 31 mm radius.
	var profile := PackedVector2Array([Vector2(24.8, 2.6), Vector2(24.6, 3.4), Vector2(24.3, 4.1),
		Vector2(23.8, 4.8), Vector2(22.6, 8.8), Vector2(20.4, 11.3),
		Vector2(16.4, 11.9), Vector2(15.3, 12.8), Vector2(14.6, 16.5), Vector2(12.3, 17.8),
		Vector2(0, 17.8)])
	var nipple_axis := surge_tap_axis()
	var nipple_base := surge_tap()
	var nipple_basis := _duct_basis(nipple_axis)
	var bores := []
	for p in _surge_bolt_centres(): bores.append(MeshKit.circle(3.2,p))
	var nipple := PackedVector2Array([Vector2(4.0, -2.0), Vector2(4.0, 3.0), Vector2(2.3, 4.0),
		Vector2(2.3, 13.0), Vector2(2.9, 14.0), Vector2(2.3, 15.0), Vector2(1.1, 15.0)])
	return MeshKit.merge([
		[BlockHead._drilled(_surge_outline(1.0),bores,2.8), Transform3D(flange_basis, (SURGE_SEAT + SURGE_NORMAL * 1.4) * MeshKit.MM)],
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
	# Through the cover and into the three bored compressor ears. Reach and
	# diameter fitted to the modeled casting. No unverified pitch displayed.
	var fastener := FlangeBolt.make(6,0,12,5,6.1)
	var parts := []
	for p in _surge_bolt_centres():
		var seat := SURGE_SEAT + basis * Vector3(p.x,p.y,2.8)
		parts.append(FlangeBolt.place(fastener,seat,SURGE_NORMAL))
	return MeshKit.merge(parts)


## 49377-00220 superback, 6 full + 6 splitter blades, drilled for the 5 mm nose.
static func compressor_wheel() -> ArrayMesh:
	return MeshKit.impeller(S.COMPRESSOR_BLADES / 2, S.COMPRESSOR_WHEEL_EXDUCER * 0.5,
		6.8, S.COMPRESSOR_WHEEL_INDUCER * 0.5, 26.0, 5.3, 32.0, true,2.53)


## Turbine wheel (TD04LR reverse rotation): twelve blades, radial at the 47.2 mm inlet rim and
## twisted at the 41.2 mm exducer, on a short hub.
static func turbine_wheel() -> ArrayMesh:
	return MeshKit.impeller(S.TURBINE_BLADES, S.TURBINE_WHEEL_INDUCER * 0.5, 7.2, S.TURBINE_WHEEL_EXDUCER * 0.5, 22.0, 9.0, 21.0, false)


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
	path[-2] = path[-1] + (path[-2]-path[-1]).project(DP_NORMAL)
	return path


static func outlet_housing() -> ArrayMesh:
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	var path := outlet_path()
	var radii := PackedFloat32Array()
	for i in path.size():
		radii.append(lerpf(33.0, 30.5, smoothstep(0.0, 1.0, float(i) / (path.size() - 1))))
	var upper := InductionParts._basis_along(TURBINE_OUTLET_AXIS)
	var lower := InductionParts._basis_along(DP_NORMAL)
	var tube := _probe_shell(path,radii,true)
	var parts := [
		[tube, Transform3D.IDENTITY],
		[_exhaust_flange(10.0, true), Transform3D(upper, (TURBINE_OUTLET_FACE + TURBINE_OUTLET_AXIS * 5.0) * MeshKit.MM)],
		[_exhaust_flange(10.0, false), Transform3D(lower, (DP_FLANGE - DP_NORMAL * 5.0) * MeshKit.MM)],
		_oxygen_bung(true),
		[Supports.elbow_lug(tube)],
	]
	return MeshKit.merge(parts)


static func _bolt_pattern(upper: bool) -> PackedVector2Array:
	# Four measured hole centres projected onto the outlet plane.
	if upper:
		return PackedVector2Array([Vector2(56.73,11.89),Vector2(-12.04,56.75),
			Vector2(-56.71,-11.89),Vector2(11.98,-56.77)])
	# Keep the flag nut clear of the 30.5 mm radius neck. This circle is
	# fitted to the four ears in Fig. 9, not a measured bolt pattern.
	var x := 40.0
	var y := 40.0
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
		# Subdivide the tangencies too. Linear chords to the nearest
		# outer sample otherwise shave the crest off an M8 thread.
		for j in range(-6,7):
			var offset := asin(drill * sin(j*PI/12) / bolt.length())
			angles.append(fposmod(bolt.angle()+offset,TAU))
	angles.sort()
	for i in range(angles.size()-1,0,-1):
		if angles[i]-angles[i-1] < .000001: angles.remove_at(i)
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


## PL 11-9 Fig. 13 fixes the ten locations. Modern Performance 220249-KIT
## specifies eight bolts and two studs, but the chart does not distinguish
## them. Show their common hex flange and M8 thread envelope without
## assigning unverified stud positions. Seat follows the machined pad.
static func exhaust_joint_hardware() -> ArrayMesh:
	var parts := []
	var screw := FlangeBolt.make(8,1.25,30,6,8.6)
	for pt:Vector2 in BlockHead.mount_pattern(false):
		var seat := Vector3(pt.x,PORT_Y+pt.y,FLANGE_Z+11)
		parts.append(FlangeBolt.place(screw,seat,Vector3.BACK))
	return MeshKit.merge(parts)


## PL 11-7, Fig. 9. Three projecting studs with nuts, plus the upper
## through-bolt retained by a flagged nut. The two 10 mm flanges sandwich
## a 1.4 mm gasket. Hidden engagement, clocking and spanner sizes are fits.
const PIPE_SEAT := 11.4
const ELBOW_SEAT := 10.0
const FLAG_INDEX := 1


static func _outlet_frame(upper:bool) -> Transform3D:
	var normal := TURBINE_OUTLET_AXIS if upper else DP_NORMAL
	return Transform3D(InductionParts._basis_along(normal),TURBINE_OUTLET_FACE if upper else DP_FLANGE)


const OUTLET_KEYS := ["ElbowBoltA","ElbowBoltB","ElbowBoltC","ElbowBoltD",
	"OutletStudA","OutletStudB","OutletStudC","OutletNutA","OutletNutB","OutletNutC",
	"OutletBolt","OutletFlag"]


## Keep the four upper screws, three lower stud pairs, one flagged pair
## and the gasket individually selectable. A/B/C/D follow the bolt
## pattern, skipping the flagged station in the lower three-piece sets.
static func _outlet_station(key:String) -> int:
	var index:=OUTLET_KEYS.find(key)
	if index<4: return index
	if index>=10: return FLAG_INDEX
	var slot:=(index-4)%3
	return slot if slot<FLAG_INDEX else slot+1


static func outlet_parts() -> Dictionary:
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	var lower := _outlet_frame(false)
	var out:={"OutletGasket":MeshKit.merge([[_exhaust_flange(1.4,false),
		Transform3D(lower.basis,(lower*Vector3(0,0,.7))*MeshKit.MM)]])}
	# Modern Performance, 24 June 2014. Stock four-bolt O2 housing.
	var upper_bolt := FlangeBolt.make(8,1.25,20,6,8.3)
	# PL 11-7 Fig. 9, 2004 Neon exhaust plate items 5/6/8. Mopar
	# 6101513 supersedes 6100307 at the flagged converter position.
	# The 6100517 nuts identify the exposed pitch on the other three.
	var bolt := FlangeBolt.make(8,1.25,40,6,8.3)
	var nut := Supports._nut(8)
	var thread := FlangeBolt.thread(4,1.25,.5,21.4,16)
	for key:String in OUTLET_KEYS:
		var upper:=key.begins_with("Elbow")
		var frame:=_outlet_frame(upper)
		var axis:=frame.basis.z
		var hole:=_bolt_pattern(upper)[_outlet_station(key)]
		var base:=frame*Vector3(hole.x,hole.y,0)
		var parts:=[]
		if upper:
			parts.append(FlangeBolt.place(upper_bolt,base+axis*ELBOW_SEAT,axis))
		elif key=="OutletBolt":
			parts.append(FlangeBolt.place(bolt,base+axis*PIPE_SEAT,axis))
		elif key=="OutletFlag":
			parts.append([nut,Transform3D(_duct_basis(-axis),(base-axis*10)*MeshKit.MM)])
			var flag:=MeshKit.extrude(MeshKit.rounded_rect(14,6,1.5),2)
			var tab:=base+frame.basis*Vector3(12.5,0,-11)
			parts.append([flag,Transform3D(frame.basis,tab*MeshKit.MM)])
		elif key.begins_with("OutletStud"):
			# Only the projecting threads are identified. Leave the
			# fitted portion in the casting plain.
			_piece(parts,base-axis*4.75,axis,4,10.5,24)
			parts.append([thread,Transform3D(_duct_basis(axis),base*MeshKit.MM)])
			_piece(parts,base+axis*21.3,axis,3.32,.2,16)
		else:
			parts.append([nut,Transform3D(_duct_basis(axis),(base+axis*PIPE_SEAT)*MeshKit.MM)])
		out[key]=MeshKit.merge(parts)
	return out


static func outlet_tips(key:String) -> PackedVector3Array:
	var slot:=_outlet_station(key)
	if slot<0: return PackedVector3Array()
	var upper:=key.begins_with("Elbow")
	var p:=_bolt_pattern(upper)[slot]
	var reach:=PIPE_SEAT+6
	if upper: reach=ELBOW_SEAT+6
	elif key=="OutletFlag":
		reach=-17.36
		p.x+=5.28
	elif key.begins_with("OutletStud"):
		reach=21.4
	elif key.begins_with("OutletNut"):
		reach=PIPE_SEAT+7.36
		p.x+=5.28
	return PackedVector3Array([_outlet_frame(upper)*Vector3(p.x,p.y,reach)])


static func outlet_hit(p:Vector3,key:String) -> Dictionary:
	var slot:=_outlet_station(key)
	if slot<0: return {}
	var upper:=key.begins_with("Elbow")
	var local:=_outlet_frame(upper).inverse()*p
	var d:=Vector2(local.x,local.y)-_bolt_pattern(upper)[slot]
	if upper:
		if d.length()<8.4 and local.z>=-10.1 and local.z<=16.1:
			return {"title":"Elbow to turbocharger","detail":"M8 × 1.25 × 20 mm • 4 bolts • 28 N·m • PL 11-9"}
		return {}
	var kind:=""
	if key=="OutletFlag":
		var tab:=absf(d.x-12.5)<7.1 and absf(d.y)<3.1 and absf(local.z+11)<1.1
		if tab or (d.length()<=8.5 and local.z>=-17.5 and local.z<=-9.95):
			kind="Flag nut"
	elif key=="OutletBolt":
		if d.length()<=8.5 and local.z>=-28.7 and local.z<=17.5: kind="Through-bolt"
	elif key.begins_with("OutletStud"):
		if d.length()<=4.1 and local.z>=-10.1 and local.z<=21.5: kind="Stud"
	elif d.length()<8.5 and local.z>=PIPE_SEAT-.05 and local.z<=18.85:
		kind="Flange nut"
	if kind.is_empty():return {}
	var size:="M8 × 1.25 × 40 mm" if key=="OutletBolt" else "M8 × 1.25"
	return {"title":"Converter to elbow","detail":kind+" • "+size+" • Joint 28 N·m • PL Fig. 9"}


## Parent-relative separation in metres. Release the nuts and flag
## first, then pull the pipe and gasket straight off the three studs.
static func outlet_offset(key:String,t:float) -> Vector3:
	var elbow:=Vector3.DOWN*.064*smoothstep(.22,.64,t)
	if key.begins_with("ElbowBolt"):
		var face:=_outlet_frame(true)
		var p:=_bolt_pattern(true)[_outlet_station(key)]
		var radial:=(face.basis.x*p.x+face.basis.y*p.y).normalized()
		return face.basis.z*.0215*smoothstep(.045,.166,t)+radial*.041*smoothstep(.166,.362,t)
	var withdraw:=smoothstep(.085,.49,t)
	var lift:=smoothstep(.0,.16,t)
	if key=="O2Housing":return elbow
	if key=="OutletFlag": return elbow-DP_NORMAL*.031*lift
	if key.begins_with("OutletStud"):
		return elbow+DP_NORMAL*.022*smoothstep(.438,.715,t)
	if key=="OutletGasket":
		return elbow+DP_NORMAL*.059*smoothstep(.272,.655,t)
	var pipe:=elbow+DP_NORMAL*.122*withdraw
	if key=="Downpipe":return pipe
	if key=="OutletBolt":return pipe+DP_NORMAL*.061*lift
	if key.begins_with("OutletNut"):return pipe+DP_NORMAL*.04*lift
	return Vector3.ZERO


## 2004 SRT-4 Group 14, heated oxygen sensor M18 x 1.5 seat.
## Retain the bung on the pipe when the wired probes are withdrawn.
static func oxygen_axis(upstream:bool) -> Vector3:
	return (Vector3(-.74,.22,.636) if upstream else Vector3(-.48,.86,.167)).normalized()


static func oxygen_seat(upstream:bool) -> Vector3:
	var center := outlet_path()[7] if upstream else DOWNPIPE_TUNNEL + DOWNPIPE_TUNNEL_AXIS.normalized()*183.0
	return center + oxygen_axis(upstream)*(44.0 if upstream else 40.0)


static func _oxygen_bung(upstream:bool) -> Array:
	var boss := PackedVector2Array([Vector2(9.22,-21),Vector2(15,-21),Vector2(15,-12),
		Vector2(13,-9),Vector2(13,-1),Vector2(12,0),Vector2(9.22,0),Vector2(9.22,-21)])
	return [MeshKit.lathe(boss,32), Transform3D(_duct_basis(oxygen_axis(upstream)),oxygen_seat(upstream)*MeshKit.MM)]


## PL 14, heated oxygen sensors. The probe projects into the stream
## through both walls. Cut along the actual inclined M18 thread axis.
static func _probe_shell(path:PackedVector3Array,radii,upstream:bool) -> ArrayMesh:
	var inside:=path.duplicate()
	var bore:=PackedFloat32Array()
	if upstream:
		inside=inside.slice(1,-1)
		inside[0]=path[0]+TURBINE_OUTLET_AXIS*10
		inside[1]=inside[0]+TURBINE_OUTLET_AXIS*4
		inside[-1]=path[-1]-DP_NORMAL*10
		inside[-2]=inside[-1]-DP_NORMAL*4
		for i in inside.size(): bore.append(lerpf(28,26.5,i/float(inside.size()-1)))
	else:
		inside[0]+=DP_NORMAL*10
		bore.resize(inside.size())
		bore.fill(26.5)
	var shell:=MeshKit.merge([[MeshKit.tube(path,radii,40,false)],[MeshKit.tube(inside,bore,40,false)]])
	return InductionParts.Fuel.port_shell(shell,[[oxygen_seat(upstream),oxygen_axis(upstream),9.5,-32.0,0.0]])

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
	var edge:=MeshKit.lathe(PackedVector2Array([Vector2(26.5,0),Vector2(29,0)]),40)
	var parts := [[_probe_shell(path,29.0,false), Transform3D.IDENTITY],
		[edge,Transform3D(_duct_basis(underfloor),path[-1]*MeshKit.MM)]]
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

# 2005 PL/SRT-4 11-12/14, Figs. 19–26. Registered EDV rear casting.
# Oil below the inboard cup, water above the flywheel-end cup, and the
# drain at the sloping press-in stub. Bends and hidden seats fitted in mm.
const OIL_PORT := Vector3(-24,92.5,81)
const WATER_PORT := Vector3(144,180.5,73)
const DRAIN_PORT := Vector3(114,48,113.3)
const DRAIN_AXIS := Vector3(0,.74895572,.66262005)
const DRAIN_STUB := 40.5
const DRAIN_LIP := CENTER + Vector3(0,-38,0)
const OIL_TOP := CENTER + Vector3.UP*43
const RETURN_STUD := Vector3(172,BlockHead.HEAD_TOP+20.1,101)
const DRAIN_PITCH := 37.92 # Turbo International 8-E-1243 outlet gasket
const LINE_KEYS := ["TurboDrainBoltA","TurboDrainBoltB","TurboReturnNut",
	"TurboOilUnion","TurboOilFlare","TurboWaterUnion","TurboWaterFlare",
	"TurboTopUnion","TurboTopFlare","TurboSupplyBanjo","TurboReturnBanjo"]


static func drain_path() -> PackedVector3Array:
	var a := PackedVector3Array([DRAIN_LIP, DRAIN_LIP+Vector3.DOWN*22])
	MeshKit.append_bend(a,Vector3(155,253,266),Vector3(155,211,258),Vector3(147,182,228))
	MeshKit.append_bend(a,Vector3(138,149,194),Vector3(121,133,182),Vector3(116,119,170))
	a.append(Vector3(115.8,117.6,168.8))
	a.append(Vector3(114,105,158))
	return a


static func drain_hose() -> PackedVector3Array:
	var p := drain_path()
	var axis := (p[-1]-p[-2]).normalized()
	var a := PackedVector3Array([p[-1]-axis*14,p[-1],p[-1]+axis*2])
	MeshKit.append_bend(a,a[-1]+axis*12,DRAIN_PORT+DRAIN_AXIS*53,DRAIN_PORT+DRAIN_AXIS*43)
	a.append(DRAIN_PORT+DRAIN_AXIS*41)
	a.append(DRAIN_PORT+DRAIN_AXIS*20)
	return a


## PL 11-12 Fig. 19 and 11-13 Fig. 24. Paths run from the CHRA
## back to the block and start inside the flared tube ends.
static func oil_path() -> PackedVector3Array:
	var a := PackedVector3Array([OIL_TOP+Vector3.UP*8,OIL_TOP+Vector3.UP*27])
	MeshKit.append_bend(a,Vector3(155,451,266),Vector3(151,454,239),Vector3(153,448,211))
	MeshKit.append_bend(a,Vector3(158,438,154),Vector3(204,429,113),Vector3(204,410,113))
	a.append(Vector3(204,366,113))
	a.append(Vector3(204,281,113))
	# Keep the vertical leg outboard until it passes the lower No. 4
	# fastener. The bend needs to clear the hex during flare release.
	MeshKit.append_bend(a,Vector3(204,202,113),Vector3(201,201,122),Vector3(111,184,131))
	a.append(Vector3(-3,105,131))
	MeshKit.append_bend(a,Vector3(-18,94.5,131),Vector3(-24,92.5,128),OIL_PORT+Vector3.BACK*29)
	a.append(OIL_PORT+Vector3.BACK*12)
	return a


static func water_path() -> PackedVector3Array:
	var a := PackedVector3Array([CENTER+Vector3(0,-23.5,41),CENTER+Vector3(0,-46,41)])
	MeshKit.append_bend(a,Vector3(155,258,306),Vector3(174,233,284),Vector3(177,214,260))
	MeshKit.append_bend(a,Vector3(180,195,236),Vector3(174,190,208),Vector3(165,186,178))
	MeshKit.append_bend(a,Vector3(156,182,148),Vector3(144,180.5,131),WATER_PORT+Vector3.BACK*31)
	a.append(WATER_PORT+Vector3.BACK*12)
	return a


static func _piece(parts: Array, p: Vector3, d: Vector3, r: float, height: float, segments := 24) -> void:
	var h := height*0.5
	var bevel := minf(0.6,h*0.6)
	var profile := PackedVector2Array([Vector2(0,-h),Vector2(r-bevel,-h),Vector2(r,bevel-h),
		Vector2(r,h-bevel),Vector2(r-bevel,h),Vector2(0,h)])
	parts.append([MeshKit.lathe(profile,segments,segments>8),Transform3D(Basis(Quaternion(Vector3.UP,d)),p*MeshKit.MM)])


## PL 11-12/14 Figs. 21, 24, 25. MPx stock system items 3, 5 and 22.
## A drilled brass adapter and a separate flared tube end. The AGP block
## adapter confirms a 3/8 NPT oil tapping. Hexes and reaches are fits.
static func line_joint(p:Vector3,axis:Vector3,r:float,head:bool=false,cooler:bool=false) -> Array:
	var frame := Transform3D(Basis(Quaternion(Vector3.UP,axis)),p*MeshKit.MM)
	var feed := r-.95
	var depth := 9.0 if head else 12.0
	var boss := 6.0 if head else 8.575
	var end := 7.0 if head else 11.0
	var outer := 9.0 if head else (12.8 if cooler else 11.2)
	var relief := boss-1.0
	var ring := PackedVector2Array([Vector2(feed,-depth),Vector2(relief,-depth)])
	var brass := []
	if head or cooler:
		ring.append_array(PackedVector2Array([Vector2(boss,1-depth),Vector2(boss,0)]))
	else:
		# Do not close the drilling with a cap behind the exposed thread.
		brass.append([FlangeBolt.thread(boss,25.4/18,-depth,0,20)])
		ring.append(Vector2(relief,0))
	ring.append_array(PackedVector2Array([Vector2(outer*.855,0),Vector2(outer*.855,.7),
		Vector2(feed,.7),Vector2(feed,-depth)]))
	brass.append([MeshKit.lathe(ring,32)])
	var hex := PackedVector2Array([Vector2(feed*1.16,.7),Vector2(outer*.88,.7),Vector2(outer,1.55),
		Vector2(outer,end-.9),Vector2(outer*.88,end),Vector2((r+.3)*1.16,end),
		Vector2(feed*1.16,end-1.6),Vector2(feed*1.16,.7)])
	brass.append([MeshKit.lathe(hex,6,false)])
	# The enlarged flare rests inside the chamfer of the brass adapter.
	var reach := 19.0 if head else 22.0
	var size := outer*.87
	var lip := PackedVector2Array([Vector2((r+.25)*1.16,end),Vector2(size*.87,end),
		Vector2(size,end+.85),Vector2(size,reach-2),Vector2(size*.87,reach-1.2),
		Vector2((r+.25)*1.16,reach-1.2),Vector2((r+.25)*1.16,end)])
	var shoulder := PackedVector2Array([Vector2(r+.25,reach-1.2),Vector2(size*.84,reach-1.2),
		Vector2(size*.84,reach-.45),Vector2(size*.79,reach),Vector2(r+.25,reach),
		Vector2(r+.25,reach-1.2)])
	var rolled := PackedVector2Array([Vector2(feed,end-1.35),Vector2(r,end),Vector2(r,end+1),
		Vector2(feed,end+1),Vector2(feed,end-1.35)])
	var nut := MeshKit.merge([[MeshKit.lathe(lip,6,false)],[MeshKit.lathe(shoulder,28)]])
	return [[MeshKit.merge(brass),frame],[nut,frame],[MeshKit.lathe(rolled,28),frame]]


static func line_tips(key:String) -> PackedVector3Array:
	var tips := PackedVector3Array()
	if key.begins_with("TurboDrainBolt"):
		tips.append(DRAIN_LIP+Vector3(0,-10,DRAIN_PITCH*(-.5 if key.ends_with("A") else .5)))
	elif key=="TurboReturnNut": tips.append(RETURN_STUD+Vector3(4.1,7.5,0))
	elif key.ends_with("Banjo"):
		tips.append(CENTER+Vector3(0,-13 if key=="TurboSupplyBanjo" else 13,WATER_SEAT+WATER_HEAD))
	elif key in LINE_KEYS:
		var brass := key.ends_with("Union")
		var flat := cos(PI/6)*(1.0 if brass else .87)
		if key.begins_with("TurboTop"):
			tips.append(OIL_TOP+Vector3(0,3.5 if brass else 13,flat*9.0))
		else:
			var p:=OIL_PORT if key.begins_with("TurboOil") else WATER_PORT
			tips.append(p+Vector3(0,flat*11.2,5 if brass else 17))
	return tips


static func line_hint(key:String,p:Vector3) -> Dictionary:
	if key not in LINE_KEYS: return {}
	if key.begins_with("TurboDrainBolt"):
		return {"title":"Turbo oil drain","detail":"M6 × 1 × 16 mm • 6500464 • 2 bolts • 12 N·m • PL 11-9"}
	if key=="TurboReturnNut":
		return {"title":"Turbo coolant return","detail":"Nut on valve cover stud • PL 11-13 Fig. 22 • Torque unconfirmed"}
	if key.ends_with("Banjo"):
		var line:="supply" if p.y<CENTER.y else "return"
		return {"title":"Turbo coolant "+line,"detail":"M12 × 1.25 • 37 N·m • 2 new washers • PL 11-9"}
	var name:="Oil feed at turbo" if key.begins_with("TurboTop") else ("Coolant at block" if key.begins_with("TurboWater") else "Oil feed at block")
	if key.ends_with("Union"):
		return {"title":name,"detail":"Brass fitting • 41 N·m • PL 11-12 to 11-14"}
	return {"title":name,"detail":"Flare nut • 31 N·m • PL 11-12 to 11-14"}


## PL 11-13 Fig. 22 and 9-115 Fig. 38. Use the projecting cover stud,
## with a punched foot and a close-fitting sleeve around the curved tube.
static func _return_bracket() -> ArrayMesh:
	var plate := MeshKit.rounded_rect(12.2,18,5.8)
	for i in plate.size(): plate[i]+=Vector2(0,3.8)
	var base := BlockHead._drilled(plate,[MeshKit.circle(3.45)],2)
	var arm := PackedVector2Array([Vector2(-112,RETURN_STUD.y),
		Vector2(-116,RETURN_STUD.y),Vector2(-127,404.7),Vector2(-124.7,406.0),
		Vector2(-114.8,RETURN_STUD.y+2),Vector2(-112,RETURN_STUD.y+2)])
	return MeshKit.merge([[base,Transform3D(BlockHead.FLAT,(RETURN_STUD+Vector3.UP)*MeshKit.MM)],
		[MeshKit.extrude(arm,10),Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*172*MeshKit.MM)],
		[Valvetrain._annulus(6.05,8.1,13),Transform3D(RotatingParts.y_to_x(),Vector3(172,411,129)*MeshKit.MM)]])


static func _return_nut() -> ArrayMesh:
	var washer := PackedVector2Array([Vector2(3.25,2),Vector2(5.1,2),Vector2(5.35,2.4),
		Vector2(5.1,3),Vector2(3.25,3),Vector2(3.25,2)])
	var nut := PackedVector2Array([Vector2(3.5,3),Vector2(5.75,3),Vector2(5.75,6.95),
		Vector2(5.15,7.5),Vector2(3.5,7.5),Vector2(3.5,3)])
	var pivot := Transform3D(Basis.IDENTITY,RETURN_STUD*MeshKit.MM)
	return MeshKit.merge([[MeshKit.lathe(washer,28),pivot],[MeshKit.lathe(nut,6,false),pivot]])


## PL 11-9 Fig.14, EDV plate 2.4L p.171 items 7, 8, 18 and OEM
## 4852389AA photo. The body is cross-drilled through a reduced neck.
## Bore, head and reach are photo fits. The replacement lists M12 x 1.25.
const EYE_OFFSET := 41.0
const WATER_SEAT := EYE_OFFSET+6+1.4
const WATER_HEAD := 6.0


static func banjo_bolt() -> ArrayMesh:
	# Local +Y goes into the centre housing. Form both cylinders around
	# the same radial window, then bridge the two edges of the drill.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid:=7.4
	var drill:=2.25
	for sign_x in [-1,1]:
		var prior:=PackedVector3Array()
		for r in [5.25,3.1]:
			var upper:=PackedVector3Array()
			var lower:=PackedVector3Array()
			var start:=PackedVector3Array()
			var end:=PackedVector3Array()
			for i in range(-6,23):
				var a:=clampi(i,0,16)*PI/16
				var z:float=-drill*cos(a)
				if i<0 or i>16:
					var edge:=asin(drill/r)
					z=signf(z)*r*sin(lerpf(edge,PI/2,absf(i-clampi(i,0,16))/6))
				var x:float=sign_x*sqrt(maxf(0,r*r-z*z))
				start.append(Vector3(x,0,z))
				end.append(Vector3(x,14,z))
				upper.append(Vector3(x,mid-drill*sin(a),z))
				lower.append(Vector3(x,mid+drill*sin(a),z))
			# Reverse winding at the mirror plane and again inside the bore.
			if (sign_x>0)==(r>4):
				BlockHead._strip(st,upper,start,false)
				BlockHead._strip(st,end,lower,false)
			else:
				BlockHead._strip(st,start,upper,false)
				BlockHead._strip(st,lower,end,false)
			var window:=upper.slice(6,23)
			var opposite:=lower.slice(7,22)
			opposite.reverse()
			window.append_array(opposite)
			if not prior.is_empty():
				if sign_x>0: BlockHead._strip(st,prior,window)
				else: BlockHead._strip(st,window,prior)
			prior=window
	var head:=PackedVector2Array([Vector2(0,-WATER_HEAD),Vector2(9,-WATER_HEAD),
		Vector2(10.4,-5.2),Vector2(10.4,-1),Vector2(9,-.6),Vector2(0,-.6)])
	var rim:=PackedVector2Array([Vector2(0,-.6),Vector2(9,-.6),Vector2(9,0),Vector2(0,0)])
	var tail:=PackedVector2Array([Vector2(5.25,14),Vector2(6,14.8),Vector2(3.1,14.8),
		Vector2(3.1,14),Vector2(5.25,14)])
	var bore:=PackedVector2Array([Vector2(3.1,14.8),Vector2(3.1,25.6),Vector2(3.5,26),Vector2(6,26)])
	return MeshKit.merge([[MeshKit._finish(st)],[MeshKit.lathe(head,6,false)],[MeshKit.lathe(rim,32)],
		[MeshKit.lathe(tail,32)],[FlangeBolt.thread(6,1.25,14.8,26,32)],[MeshKit.lathe(bore,32)]])


## Model the drilled eye as part of the bent steel tube. A radial opening
## intersects the banjo annulus, which feeds the bolt's lateral drill.
static func _eye(side:int,pipe_r:float) -> Array:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face_a:=PackedVector3Array()
	var face_b:=PackedVector3Array()
	for outside in [true,false]:
		var r:=10.0 if outside else 6.4
		var port:=pipe_r if outside else pipe_r-.95
		var lower:=PackedVector3Array()
		var upper:=PackedVector3Array()
		var lo:=PackedVector3Array()
		var hi:=PackedVector3Array()
		var rim:=PackedVector3Array()
		var axis:=asin(port/r)
		for i in 36:
			var a:=PI*i/12
			var b:=asin(-port*cos(a)/r) if i<=12 else lerpf(axis,TAU-axis,(i-12.0)/24)
			var p:=Vector3(r*sin(b),r*cos(b),0)
			var z:=port*sin(a) if i<=12 else 0.0
			lo.append(p-Vector3.BACK*6)
			hi.append(p+Vector3.BACK*6)
			lower.append(p-Vector3.BACK*z)
			upper.append(p+Vector3.BACK*z)
		var window:=upper.slice(0,13)
		var opposite:=lower.slice(1,12)
		opposite.reverse()
		window.append_array(opposite)
		for v in window: rim.append(Vector3(v.x,10.5,v.z))
		if outside:
			BlockHead._strip(st,lo,lower)
			BlockHead._strip(st,upper,hi)
			BlockHead._strip(st,window,rim)
			face_a=lo
			face_b=hi
		else:
			BlockHead._strip(st,lower,lo)
			BlockHead._strip(st,hi,upper)
			BlockHead._strip(st,rim,window)
			st.set_smooth_group(-1)
			BlockHead._strip(st,lo,face_a)
			BlockHead._strip(st,face_b,hi)
	var xf:=Transform3D(Basis(Vector3.BACK,PI if side<0 else 0.0),
		(CENTER+Vector3(0,side*13,EYE_OFFSET))*MeshKit.MM)
	return [MeshKit._finish(st),xf]


## Return leg bends, oil-return flange and bolt extraction directions
## follow PL 11-12/14 Figs. 19–26. Keep brazed eyes, mounting tab and
## formed ends with their hard lines. Flare nuts remain captive on tubes.
static func return_path() -> PackedVector3Array:
	var back := PackedVector3Array([CENTER+Vector3(0,23.5,EYE_OFFSET),CENTER+Vector3(0,68,EYE_OFFSET)])
	MeshKit.append_bend(back,Vector3(155,441,307),Vector3(141,442,306),Vector3(133,441,290))
	MeshKit.append_bend(back,Vector3(119,440,251),Vector3(128,421,204),Vector3(128,411,164))
	MeshKit.append_bend(back,Vector3(128,411,137),Vector3(135,411,129),Vector3(157,411,129))
	# PL 11-13 Fig. 22 and installed MPx 11054/55. Cross the cover end
	# before dropping toward the upturned takeoff on the smaller heater tube.
	back.append(Vector3(220,411,129))
	MeshKit.append_bend(back,Vector3(245,411,129),Vector3(246,407,115),Vector3(246,406,87))
	back.append(Vector3(246,403,-38))
	MeshKit.append_bend(back,Vector3(246,402,-66),Vector3(254,389,-83),Vector3(268,367,-82))
	back.append(Vector3(269.3,364.9,-81))
	back.append(Vector3(281,346,-72))
	return back


const RETURN_LEG := Vector3(.5200,-.8400,.4000)


static func return_hose() -> PackedVector3Array:
	var tip:=Heater.TURBO_ROOT+Heater.TURBO_AXIS*38
	var leg:=RETURN_LEG.normalized()
	var p:=return_path()[-1]
	var join:=PackedVector3Array([p-leg*16,p,p+leg*2])
	MeshKit.append_bend(join,p+leg*18,tip+Heater.TURBO_AXIS*18,tip)
	join.append(tip-Heater.TURBO_AXIS*2)
	join.append(tip-Heater.TURBO_AXIS*7)
	join.append(tip-Heater.TURBO_AXIS*10)
	join.append(tip-Heater.TURBO_AXIS*19)
	return join


static func _return_socket(path:PackedVector3Array) -> ArrayMesh:
	# The heater tee has a rolled lip at 33–35 mm, underneath the rubber.
	# Leave the small counterbore in the visible hose when it is removed.
	var bore:=PackedFloat32Array()
	bore.resize(path.size())
	bore.fill(6.17)
	for i in range(-6,0): bore[i]=6.82
	var tube:=[[MeshKit.tube(path,9,24,false)],[MeshKit.tube(path,bore,24,false)]]
	for end in [0,-1]:
		var axis:=(path[1 if end==0 else -2]-path[end]).normalized()
		var cap:=PackedVector2Array([Vector2(bore[end],0),Vector2(9,0)])
		tube.append([MeshKit.lathe(cap,24),Transform3D(Basis(Quaternion(Vector3.UP,axis)),path[end]*MeshKit.MM)])
	return MeshKit.merge(tube)


static func _drain_plate(t:float,h:float) -> ArrayMesh:
	# Turbo International gasket 8-E-1243, two Ø6.86 holes on 37.92 centres.
	# Redat TD04 kit 2 455 060. Taper down to the two narrow mounting ears.
	var outline:=MeshKit.circle(12,Vector2.ZERO,48)
	for side in [-1,1]:
		outline.append_array(MeshKit.circle(6.9,Vector2(0,side*DRAIN_PITCH*.5),32))
	outline=Geometry2D.convex_hull(outline)
	outline.resize(outline.size()-1)
	var pad:=BlockHead._drilled(BlockHead._flange_boundary(outline),[MeshKit.circle(7.52),
		MeshKit.circle(3.43,Vector2(0,DRAIN_PITCH*.5)),MeshKit.circle(3.43,Vector2(0,-DRAIN_PITCH*.5))],t)
	return MeshKit.merge([[pad,Transform3D(BlockHead.FLAT,(DRAIN_LIP+Vector3.DOWN*h)*MeshKit.MM)]])


static func plumbing() -> Dictionary:
	var out:={}
	var oil:=line_joint(OIL_PORT,Vector3.BACK,3.5)
	var water:=line_joint(WATER_PORT,Vector3.BACK,5.2)
	var top:=line_joint(OIL_TOP,Vector3.UP,3.5,true)
	for entry in [["TurboOil",oil],["TurboWater",water],["TurboTop",top]]:
		out[entry[0]+"Union"]=MeshKit.merge([entry[1][0]])
		out[entry[0]+"Flare"]=MeshKit.merge([entry[1][1]])
	out.TurboOilSupply=MeshKit.merge([[Heater.sleeve(oil_path(),3.5,2.55,2.55)],oil[2],top[2]])
	out.TurboWaterSupply=MeshKit.merge([[Heater.sleeve(water_path(),5.2,4.25,4.25)],water[2],_eye(-1,5.2)])
	out.TurboWaterReturn=MeshKit.merge([[Heater.sleeve(return_path(),6,5.05,5.05)],
		_eye(1,6),[_return_bracket()]])
	out.TurboReturnNut=_return_nut()
	var z_axis:=Basis(Vector3.RIGHT,PI/2)
	var water_screw:=banjo_bolt()
	var washer:=Valvetrain._annulus(6.1,9.3,1.4)
	for side in [-1,1]:
		var base:=CENTER+Vector3(0,side*13,EYE_OFFSET)
		var prefix:="TurboSupply" if side<0 else "TurboReturn"
		for z in [-6.7,6.7]:
			var seal:=Transform3D(z_axis,(base+Vector3.BACK*z)*MeshKit.MM)
			out[prefix+("InnerSeal" if z<0 else "OuterSeal")]=MeshKit.merge([[washer,seal]])
		out[prefix+"Banjo"]=MeshKit.merge([FlangeBolt.place(water_screw,base+Vector3.BACK*7.4,Vector3.BACK)])
	# Separate thin oil-return gasket, flange, formed pipe, insulated run,
	# hose and press-in block nipple. Five mm total grip on the two M6s.
	out.TurboDrainGasket=_drain_plate(.7,.35)
	var screw:=FlangeBolt.make(6,1,16,5,6.2)
	for side in [-1,1]:
		var seat:=DRAIN_LIP+Vector3(0,-5,side*DRAIN_PITCH*.5)
		out["TurboDrainBolt"+("A" if side<0 else "B")]=MeshKit.merge([FlangeBolt.place(screw,seat,Vector3.DOWN)])
	var p:=drain_path()
	p[0]+=Vector3.DOWN*5
	out.TurboDrainTube=MeshKit.merge([[_drain_plate(4.3,2.85)],[Heater.sleeve(p,9.4,7.52,7.52)]])
	out.TurboDrainSleeve=Heater.sleeve(p.slice(11,p.size()-3),12.6,9.8,9.8)
	var nipple:=MeshKit.lathe(PackedVector2Array([Vector2(7.3,-13),Vector2(8.3,-13),
		Vector2(8.4,0),Vector2(10.2,.24),Vector2(10.2,2),Vector2(8.5,3),
		Vector2(8.5,36),Vector2(8.78,37),Vector2(8.78,39),
		Vector2(8.4,DRAIN_STUB),Vector2(7.3,DRAIN_STUB),Vector2(7.3,-13)]),32)
	out.TurboDrainNipple=MeshKit.merge([[nipple,Transform3D(Basis(Quaternion(Vector3.UP,DRAIN_AXIS)),DRAIN_PORT*MeshKit.MM)]])
	for drain in [true,false]:
		var prefix:="TurboDrain" if drain else "TurboReturn"
		var path:=drain_hose() if drain else return_hose()
		var radius:=12.1 if drain else 9.0
		var rubber:=Heater.sleeve(path,radius,9.55,8.94) if drain else _return_socket(path)
		var socket:=DRAIN_PORT+DRAIN_AXIS*41 if drain else Heater.TURBO_ROOT+Heater.TURBO_AXIS*38
		var leg:=(socket-path[1]).normalized()
		out[prefix+"Hose"]=Flex.coupling(rubber,path[1]+leg*4,leg,path[1].distance_to(socket)-9,
			Vector3.ZERO if drain else socket)
		for end in [0,-1]:
			var axis:Vector3=(path[1 if end==0 else -2]-path[end]).normalized()
			out[prefix+("ClampA" if end==0 else "ClampB")]=BlockHead._hose_clamp(
				path[end]+axis*6,axis,radius+.19,Vector3.RIGHT if absf(axis.y)>.9 else Vector3.UP)
	return out


## The block and heater ends come out of their own sockets before
## joining the turbo travel. Stay with the respective local clamp.
static func _hose_end(drain:bool,t:float,travel:Vector3) -> Vector3:
	if drain:
		var draw:=DRAIN_AXIS*.026*smoothstep(.005,.056,t)
		draw.x=travel.x*smoothstep(.056,.085,t)
		return draw.lerp(travel,smoothstep(.082,.117,t))
	var heater:=Heater.withdrawal(t)
	var draw:=heater+Heater.TURBO_AXIS*.03*smoothstep(.061,.094,t)
	return draw.lerp(travel,smoothstep(.094,.136,t))


static func flex(child:MeshInstance3D,t:float,datum:Vector3) -> void:
	var travel:=child.position+datum
	if child.name in [&"TurboOilSupply",&"TurboOilFlare",&"TurboTopFlare"]:
		# Swing the block end around the outboard edge of the manifold
		# before lifting the flared line through the gap above the actuator.
		var pitch:=.01*smoothstep(0,.00029,t)+.037*smoothstep(.001,.013,t)-.047*smoothstep(.117,.15,t)
		var roll:=.229*smoothstep(.001,.024,t)-.016*smoothstep(.035,.059,t)+.028*smoothstep(.086,.121,t)
		# Lead the lower tube outboard before drawing it past the
		# partly released lower No. 4 manifold fastener.
		roll+=.085*(smoothstep(.116,.139,t)-smoothstep(.153,.176,t))
		roll*=1-smoothstep(.254,.391,t)
		var turn:=Basis(Vector3.BACK,roll)*Basis(Vector3.LEFT,pitch)
		var pivot:=(OIL_TOP+Vector3.UP*14)*MeshKit.MM
		var slide:=travel-plumbing_offset("TurboOilSupply",t,datum)
		child.transform=Transform3D(turn,child.position+pivot-slide-turn*(pivot-slide))
	if child.name==&"TurboDrainHose":
		Flex.pose(child,_hose_end(true,t,travel)-travel)
	if child.name in [&"TurboWaterReturn",&"TurboReturnHose",&"TurboReturnClampA"]:
		var angle:=.23*smoothstep(.0006,.002,t)-.04*smoothstep(.01,.032,t)-.19*smoothstep(.07,.131,t)
		angle+=.028*(smoothstep(.019,.03,t)-smoothstep(.041,.054,t))
		var turn:=Basis(Vector3.LEFT,angle)
		var pivot:=RETURN_STUD*MeshKit.MM
		child.transform=Transform3D(turn,child.position+pivot-turn*pivot)
		if child.name==&"TurboReturnHose":
			var socket:=(Heater.TURBO_ROOT+Heater.TURBO_AXIS*38)*MeshKit.MM
			var target:=socket+_hose_end(false,t,travel)
			Flex.pose(child,child.transform.affine_inverse()*(target-datum)-socket,angle)


## Absolute offset in metres before mirroring. The assembly starts at the
## turbo datum. Draw screws first, then their washers and pipes. At full
## extension each washer is still on the line of its own drilled eye.
static func plumbing_offset(key:String,t:float,group_delta:=Vector3.ZERO) -> Vector3:
	var unlock:=smoothstep(.0,.115,t)
	var clear:=smoothstep(.067,.245,t)
	var spread:=smoothstep(.128,.64,t)
	var late:=smoothstep(.236,.79,t)
	var p:=group_delta
	# Block ends stay on their drilled axes until the flares and the drain
	# hose come away. The block does not translate with the cartridge.
	if key in ["TurboOilUnion","TurboWaterUnion"]: return Vector3.BACK*.042*smoothstep(.32,.72,t)
	if key=="TurboDrainNipple": return DRAIN_AXIS*.025*smoothstep(.6,.88,t)
	if key.begins_with("TurboDrain"):
		# Lower the flange off its gasket, then pass beside the
		# water feed and around the intermediate shaft support.
		var drop:=Vector3.DOWN*.095*smoothstep(.077,.244,t)+Vector3.LEFT*.061*smoothstep(.16,.316,t)
		drop+=Vector3.RIGHT*.029*(smoothstep(.336,.45,t)-smoothstep(.54,.663,t))
		if key=="TurboDrainGasket": return p+Vector3.DOWN*.036*smoothstep(.077,.244,t)
		if key.begins_with("TurboDrainBolt"): return p+drop+Vector3.DOWN*.034*unlock
		p+=drop
		var axis:=Vector3(-2,-14,-12).normalized()
		match key:
			"TurboDrainTube","TurboDrainSleeve": return p
			"TurboDrainClampA": return p+axis*(.079*spread-.032*late)
			"TurboDrainClampB": return _hose_end(true,t,p+axis*.079*spread)-DRAIN_AXIS*.052*late
			"TurboDrainHose": return p+axis*.079*spread
	if key.begins_with("TurboOil") or key.begins_with("TurboTop"):
		# The rigid oil tube has to clear two perpendicular flare seats.
		# The first lift works with the pivot in flex(). The small Z
		# corrections thread its lower leg between the coolant pipes as
		# the upper eye passes behind it, then clear the cooler jumper.
		var oil_free:=.38*smoothstep(.0,.0011,t)+.62*clear
		p+=Vector3.UP*.084*oil_free+Vector3(.065,.22,.10)*smoothstep(.265,.727,t)
		p+=Vector3.UP*.049*(smoothstep(.003,.029,t)-smoothstep(.45,.615,t))
		p+=Vector3.RIGHT*.103*(smoothstep(.29,.453,t)-smoothstep(.54,.737,t))
		p+=Vector3.RIGHT*.087*(smoothstep(.145,.207,t)-smoothstep(.32,.423,t))
		p+=Vector3.FORWARD*.025*(smoothstep(.134,.164,t)-smoothstep(.216,.289,t))
		p+=Vector3.BACK*.016*(smoothstep(.178,.196,t)-smoothstep(.219,.263,t))
		p+=Vector3.FORWARD*.09*(smoothstep(.298,.42,t)-smoothstep(.51,.716,t))
		p+=Vector3.LEFT*.31*smoothstep(.58,.934,t)
		match key:
			"TurboTopUnion": return group_delta+Vector3.UP*.043*smoothstep(.15,.32,t)
			"TurboOilFlare": return p+Vector3.BACK*.005*unlock
			"TurboTopFlare": return p+Vector3.UP*.005*unlock
			_: return p
	if key.begins_with("TurboSupply") or key in ["TurboWaterSupply","TurboWaterFlare","TurboWaterUnion"]:
		p+=Vector3.BACK*(.051*clear+.161*smoothstep(.213,.7,t))
		match key:
			"TurboWaterFlare": return p+Vector3.BACK*.006*unlock
			"TurboSupplyInnerSeal": return p+Vector3.FORWARD*.043*clear
			"TurboSupplyOuterSeal": return p+Vector3.BACK*.033*unlock
			"TurboSupplyBanjo": return p+Vector3.BACK*.094*unlock
			_: return p
	# Release the upper eye bolt first. Lift the cover tab off its stud
	# before it can catch on the rising cover.
	var free:=smoothstep(.0,.0008,t)
	var lift:=.025*smoothstep(.0006,.002,t)+.033*smoothstep(.002,.095,t)
	lift+=.004*(smoothstep(.019,.03,t)-smoothstep(.041,.054,t))
	lift+=.44*minf(.0007,t)*(1-smoothstep(.001,.002,t))
	var rise:=Vector3.UP*(lift+.143*smoothstep(.086,.508,t)-.201*smoothstep(.683,1,t))
	# Move the heater end behind the oil line before that line swings
	# outboard. Settle onto the same rearward track as the other eye.
	var swing:=lerpf(.135*smoothstep(.112,.16,t),.31*spread,smoothstep(.26,.37,t))
	p+=Vector3.BACK*(.107*clear+swing)
	match key:
		"TurboReturnInnerSeal": return p+Vector3.FORWARD*.043*clear
		"TurboReturnOuterSeal": return p+Vector3.BACK*.033*free
		"TurboReturnBanjo": return p+Vector3.BACK*.094*free
	p+=rise
	match key:
		"TurboReturnNut":
			# Lift off the cover stud, pass outside the feed line, then
			# follow the return tab once both pipes clear the cover.
			var jog:=smoothstep(.048,.112,t)-smoothstep(.33,.48,t)
			return p+Vector3.UP*.064*free+Vector3.RIGHT*.034*jog
		"TurboReturnHose": return p+RETURN_LEG.normalized()*.098*spread
		"TurboReturnClampA": return p+RETURN_LEG.normalized()*(.098*spread-.037*late)
		"TurboReturnClampB": return _hose_end(false,t,p+RETURN_LEG.normalized()*.098*spread)-Heater.TURBO_AXIS*.039*late
	return p
