## Mitsubishi TD04LR-16GK turbo system on the exhaust (firewall, +Z) side: exhaust manifold cast in
## one piece with the 6 cm2 turbine housing (Ni-Resist), centre housing (CHRA), aluminium compressor
## housing with built-in bypass valve, internal wastegate with vacuum actuator, downpipe. mm.
##
## Shape taken from photos of the factory part (Mopar 4884234 / Mitsubishi 49377-10810 casting):
## four port pads feed a shared collector. The flywheel-side branch feeds the lower scroll.
## The axial turbine discharge returns through the arch and meets the bypass before the
## four-bolt face. The elbow and converter behind it are in exhaust.gd. The vacuum actuator
## sits low on the compressor housing, toward the head, its rod running inboard to the arm.
## The model is built in the engine's mirrored build frame (see EngineModel: the root is mirrored
## on X), so "inboard" is -X here and the turbo sits at the flywheel (+X) end.
class_name TurboParts

const S = preload("res://scripts/engine_specs.gd")
const Heater = preload("res://scripts/parts/heater_tubes.gd")
const Flex = preload("res://scripts/parts/hose_flex.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")
const Exhaust = preload("res://scripts/parts/exhaust.gd")

const FLANGE_Z := BlockHead.Head.EXHAUST_FACE     # gasket face on the head port blocks
const PORT_Y := 272.5                            # exhaust port centre height (scan port rows)
const CENTER := Vector3(153.7, 360.86, 265.63)   # CHRA centre; shaft axis = X, measured in the turbine housing
## The measured throat lies 108.5 to 116.3 mm from the engine's middle. The wheel's back is level with its outer edge.
const TURBINE_OFFSET := -49.6                    # turbine wheel centre, inboard (-X)
const COMPRESSOR_OFFSET := 40.0                  # compressor wheel centre, outboard (+X)
const TURBINE_OUTLET_FACE := Exhaust.UPPER
const TURBINE_OUTLET_AXIS := Exhaust.UPPER_AXIS
const DP_FLANGE := Exhaust.LOWER
const DP_NORMAL := Exhaust.LOWER_AXIS

# Cover, bypass valve, actuator and fittings are measured in five photos of loose
# turbochargers. Their cameras are solved on the measured manifold and on parts seen in
# several photos at once (1-3 mm), and checked in the engine bay photos. The factory's own
# drawings show the cover turned about 5 degrees the other way and other fittings.
# The bypass spindle leans with the casting: its bore, the lever, the pin and the valve
# are measured on the housing. Local axes: X across the lever, Y up the spindle, Z along
# the valve's own travel. The 38 degree sweep is a model assumption.
const WG_SHAFT := Vector3(57.48,326.19,198.09)
static var WG_AXIS := Vector3(.2249,.9115,.3442).normalized()
static var WG_FRAME := Basis(WG_AXIS.cross(Vector3(-.0144,-.3501,.9366)).normalized(),WG_AXIS,WG_AXIS.cross(Vector3(-.0144,-.3501,.9366)).normalized().cross(WG_AXIS))
## Eye of the rod on the lever pin, and the valve's seat, in those axes.
const WG_EYE := Vector3(-15.0,19.2,-18.3)
const WG_VALVE := Vector3(-20.0,-66.0,-7.8)
const WG_TRAVEL := 38.0
## Actuator: centre of the crimped lip, its axis toward the inlet, and the rod's
## hole in the base plate.
const ACTUATOR := Vector3(203,393.4,159.8)
static var ACTUATOR_AXIS := Vector3(.9704,-.1774,-.1639).normalized()
static var WG_GLAND := ACTUATOR-ACTUATOR_AXIS*48
const BRACKET_LUGS := [Vector3(161.4,412.9,212.1),Vector3(161.4,347.6,193.2)]
const SURGE_SEAT := CENTER + Vector3(COMPRESSOR_OFFSET + 15.7, -56.4, -49.7)
const SURGE_NORMAL := Vector3(-.055, -.6313, -.7736)
const WG_TAP := Vector3(221.3,419.3,174.8)
const WG_TAP_AXIS := Vector3(.31,.86,.40)
## Hose barbs from the wheel centre: on the label pad, then beside the discharge.
const PRESSURE_TAPS := [Vector3(16.1,6.4,47.4),Vector3(31.4,-65.2,-6.8)]
const COMPRESSOR_OUTLET_LIP := CENTER + Vector3(COMPRESSOR_OFFSET-5.6, -99.0, 13.9)
const COMPRESSOR_OUTLET_AXIS := Vector3(0.0, -.72, .694)
const COMPRESSOR_OUTLET_BEAD_R := 26.4
const COMPRESSOR_INLET_LENGTH := 54.3
const COMPRESSOR_INLET_BEAD_R := 31.9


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
## Centre line of the collector and the scroll in the measured casting. The passages behind
## the visible openings are estimates.
const FEED := [Vector3(-158,273,112),Vector3(-144,274,122),Vector3(-110,276,132),Vector3(-60,277,136),Vector3(-10,277,138),
	Vector3(40,278,142),Vector3(76,281,150),Vector3(94,290,176),Vector3(102,306,212),Vector3(106,318,246),Vector3(110,327,264)]


static func loop_path() -> PackedVector3Array:
	var path := PackedVector3Array(FEED.slice(7))
	# round the wheel, then in through the throat
	for i in range(1,9):
		var a := -PI/2+TAU*.095*i
		var r := lerpf(35.0,25.0,i/8.0)
		path.append(Vector3(112.4,CENTER.y+r*sin(a),CENTER.z+r*cos(a)))
	return path


## From one exhaust port to the start of the loop.
static func runner_path(c:int) -> PackedVector3Array:
	var cx := RotatingParts.cyl_x(c)
	var pts := PackedVector3Array([Vector3(cx,PORT_Y,FLANGE_Z-20.0),Vector3(cx,PORT_Y+1,FLANGE_Z+22.0)])
	if cx>90: pts.append_array([Vector3(120,276,130),Vector3(98,280,146)])
	else:
		for p:Vector3 in FEED.slice(0,7):
			if p.x>cx+18: pts.append(p)
	pts.append(FEED[7])
	return pts


static func primary_paths() -> Array:
	var out := []
	var loop := loop_path().slice(1)
	for c in 4:
		var pts := runner_path(c)
		pts.append_array(loop)
		out.append(pts)
	return out


## From the wheel straight into the bowl, round its far wall and down to the elbow.
static func turbine_discharge_path() -> PackedVector3Array:
	return MeshKit.spline(PackedVector3Array([Vector3(97,CENTER.y,CENTER.z),Vector3(60,CENTER.y,CENTER.z),Vector3(35,360,264),Vector3(12,354,256),
		Vector3(-4,340,238),Vector3(-4,322,217),Vector3(4,304,200),Vector3(9,286,189),TURBINE_OUTLET_FACE]),4)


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
	var ends:=MeshKit.merge([[Cartridge.registers(),Transform3D(Cartridge.UPRIGHT,CENTER*MeshKit.MM)]])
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
		"CompressorHousing","BoostFittings","CompressorPlate","CompressorMark","WastegateActuator","WastegateActuatorBolts","WastegateRod","SurgeValve","SurgeValveBolts":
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
	if key=="WastegateActuatorBolts":
		return Vector3.RIGHT*(x-46*smoothstep(.44,.52,amount))*MeshKit.MM+Vector3.FORWARD*.094*smoothstep(.47,.655,amount)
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
const ID_CENTER := CENTER + Vector3(COMPRESSOR_OFFSET-.5,27.6,47.7)
static var ID_NORMAL := Vector3(.54,.84,-.06).normalized()


static func compressor_housing() -> ArrayMesh:
	# The compressor casting was baked around the original CAD datum.
	var shift := CENTER - Vector3(184,302,300)
	var mesh := MeshKit.merge([[COLD_CAST,Transform3D(Basis.IDENTITY,shift*MeshKit.MM)]])
	var bores := [MeshKit.circle(17,Vector2.ZERO,56)]
	for p in _surge_bolt_centres(): bores.append(MeshKit.circle(3.2,p))
	var basis := surge_frame()
	var parts := [[BlockHead._drilled(_surge_outline(1),bores,3.6),
		Transform3D(basis,(SURGE_SEAT-SURGE_NORMAL*1.8)*MeshKit.MM)]]
	# Lathe the machined hose lands separately so that both thin beads
	# stay circular even at close range and at lower casting LODs.
	var inlet := PackedVector2Array([Vector2(24.6,30),Vector2(30.9,30),Vector2(30.9,47),
		Vector2(31.1,47.6),Vector2(31.7,48.4),Vector2(COMPRESSOR_INLET_BEAD_R,49.2),
		Vector2(COMPRESSOR_INLET_BEAD_R,50.6),Vector2(31.6,51.4),Vector2(30.9,52.2),Vector2(30.9,53.8),
		Vector2(30.5,54.3),Vector2(29.4,54.3),Vector2(28.4,49),Vector2(26,38),Vector2(24.6,34),Vector2(24.6,30)])
	parts.append([MeshKit.lathe(inlet,96),Transform3D(axis_basis(0),compressor_center()*MeshKit.MM)])
	var outlet := PackedVector2Array([Vector2(19.2,-22),Vector2(25.2,-22),Vector2(25.6,-21.5),Vector2(25.6,-5.5),
		Vector2(25.9,-4.8),Vector2(COMPRESSOR_OUTLET_BEAD_R,-4.2),Vector2(COMPRESSOR_OUTLET_BEAD_R,-2),
		Vector2(26,-.9),Vector2(25,0),Vector2(20.4,0),Vector2(19.2,-1.2),Vector2(19.2,-22)])
	parts.append([MeshKit.lathe(outlet,96),Transform3D(_duct_basis(COMPRESSOR_OUTLET_AXIS.normalized()),COMPRESSOR_OUTLET_LIP*MeshKit.MM)])
	for side in [-1,1]:
		_piece(parts,ID_CENTER+id_basis().x*side*12.7+ID_NORMAL*.55,ID_NORMAL,1.18,1.1)
	var trim := MeshKit.merge(parts)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,trim.surface_get_arrays(0))
	return mesh


static func id_basis() -> Basis:
	# Mirrored factory root. Read from in front of the engine, across the pad.
	var across := Vector3.RIGHT.slide(ID_NORMAL).normalized()
	return Basis(across,across.cross(ID_NORMAL),ID_NORMAL)


static func compressor_plate() -> ArrayMesh:
	return MeshKit.merge([[MeshKit.extrude(MeshKit.rounded_rect(28,14.6,1.5),1.25),
		Transform3D(id_basis(),ID_CENTER*MeshKit.MM)]])


static func compressor_fittings() -> ArrayMesh:
	var parts := []
	var start:Vector3 = compressor_center()+PRESSURE_TAPS[1]
	var brass := PackedVector2Array([Vector2(1.65,-4),Vector2(3.6,-4),Vector2(3.6,7),
		Vector2(3.0,7.8),Vector2(3.0,13.4),Vector2(3.85,14.2),Vector2(3.85,15),
		Vector2(3.0,17.2),Vector2(1.65,17.2),Vector2(1.65,-4)])
	var nut := BlockHead._drilled(MeshKit.circle(6.4,Vector2.ZERO,6),[MeshKit.circle(2.1)],6)
	parts.append([nut,Transform3D(InductionParts._basis_along(Vector3.RIGHT),(start+Vector3.RIGHT*3.2)*MeshKit.MM)])
	parts.append([MeshKit.lathe(brass,32),Transform3D(axis_basis(0),start*MeshKit.MM)])
	var barb := PackedVector2Array([Vector2(1.4,-6),Vector2(2.5,-6),Vector2(2.5,8.5),Vector2(3.1,9.4),
		Vector2(3.1,10.2),Vector2(2.3,12),Vector2(1.4,12),Vector2(1.4,-6)])
	parts.append([MeshKit.lathe(barb,28),Transform3D(axis_basis(0),(compressor_center()+PRESSURE_TAPS[0])*MeshKit.MM)])
	return MeshKit.merge(parts)


## Internal circlip, separate from the hot-side V-band and heat ring.
## Two recessed plier eyes share a plane with the split spring steel band.
static func snap_ring() -> ArrayMesh:
	var rim := MeshKit.circle(44.6,Vector2.ZERO,120,.075,TAU-.075)
	var inner := MeshKit.circle(40.2,Vector2.ZERO,120,.075,TAU-.075)
	inner.reverse()
	rim.append_array(inner)
	var eyes := []
	for s in [-1,1]:
		var p := Vector2(40.3,s*6.8)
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


## Three screws on a 41.2 mm radius at the angles seen in the photos, from the
## valve axis: gearbox side, engine side, and the one behind the actuator.
const SURGE_ANGLES := [41.5,167.0,255.0]
static func surge_frame() -> Basis:
	var across := Vector3.RIGHT.slide(SURGE_NORMAL).normalized()
	return Basis(across,SURGE_NORMAL.normalized().cross(across),SURGE_NORMAL.normalized())


static func _surge_bolt_centres() -> PackedVector2Array:
	var points := PackedVector2Array()
	for angle:float in SURGE_ANGLES:
		points.append(Vector2.from_angle(deg_to_rad(angle))*41.2)
	return points


static func _surge_outline(scale: float) -> PackedVector2Array:
	var points := MeshKit.circle(31.0, Vector2.ZERO, 48)
	for bolt in _surge_bolt_centres():
		points.append_array(MeshKit.circle(7.4, bolt, 16))
	var outline := Geometry2D.convex_hull(points)
	outline.remove_at(outline.size() - 1)
	for i in outline.size():
		outline[i] *= scale
	return outline


## One pressed cover: flat rim, a 56 mm diaphragm bowl, a 33 mm spring cap and
## a barb leaving the cap toward the gearbox. Sizes from two photos.
static func surge_valve() -> ArrayMesh:
	var basis := _duct_basis(SURGE_NORMAL.normalized())
	var profile := PackedVector2Array([Vector2(30.4,2.6),Vector2(29.4,3.1),Vector2(28.7,4.2),Vector2(28.3,6),
		Vector2(28,13.5),Vector2(27.3,16.2),Vector2(25.6,18),Vector2(23.4,18.7),Vector2(18.4,18.9),Vector2(17.2,19.5),
		Vector2(16.6,21),Vector2(16.3,31.6),Vector2(15.6,33.4),Vector2(14.2,34.3),Vector2(12.4,34.5),Vector2(0,34.5)])
	var bores := []
	for p in _surge_bolt_centres(): bores.append(MeshKit.circle(3.2,p))
	var nipple := PackedVector2Array([Vector2(3.6,-5),Vector2(3.6,1.5),Vector2(2.4,2.6),
		Vector2(2.4,18.2),Vector2(3.0,19),Vector2(3.0,19.8),Vector2(2.3,21.6),Vector2(1.2,21.6),Vector2(1.2,-5)])
	return MeshKit.merge([
		[BlockHead._drilled(_surge_outline(1.0),bores,2.8), Transform3D(surge_frame(), (SURGE_SEAT + SURGE_NORMAL * 1.4) * MeshKit.MM)],
		[MeshKit.lathe(profile, 56), Transform3D(basis, SURGE_SEAT * MeshKit.MM)],
		[MeshKit.lathe(nipple, 20), Transform3D(_duct_basis(surge_tap_axis()), surge_tap() * MeshKit.MM)],
	])


static func surge_tap() -> Vector3:
	return SURGE_SEAT+SURGE_NORMAL*28+surge_tap_axis()*16


static func surge_tap_axis() -> Vector3:
	return Vector3(.94,.25,-.22).slide(SURGE_NORMAL.normalized()).normalized()


static func surge_valve_bolts() -> ArrayMesh:
	var basis := surge_frame()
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
## The valve hangs on the lower end of the spindle and is lifted off its seat in the
## bowl by the lever on top. Disc, arm and seat are measured on the housing.
static func wastegate_flapper() -> ArrayMesh:
	var disc := PackedVector2Array([Vector2(0,0),Vector2(14.3,0),Vector2(14.7,.4),Vector2(14.7,3.1),Vector2(14.3,3.5),Vector2(5.4,3.5),
		Vector2(5.4,9.6),Vector2(4.8,10.2),Vector2(0,10.2)])
	var face := Basis(Vector3.RIGHT,PI/2)                                      # local +Y of the lathe along +Z
	var hub := WG_VALVE+Vector3(0,0,6.6)
	var arm := MeshKit.sweep(PackedVector3Array([Vector3(0,-52,0),Vector3(0,-60,.2),Vector3(-3,-65,1.4),Vector3(-11,-66,hub.z+.8),hub]),
		PackedFloat32Array([4.6,4.6,5.8,7.2,8.0]),PackedFloat32Array([4.6,4.2,3.6,3.0,2.6]),3,20)
	return MeshKit.merge([[MeshKit.lathe(disc,40),Transform3D(face,WG_VALVE*MeshKit.MM)],[arm,Transform3D.IDENTITY],
		[MeshKit.lathe(RotatingParts._cyl_profile(4.8,66),24),Transform3D(Basis.IDENTITY,Vector3(0,-22,0)*MeshKit.MM)]])


static func gate_basis(opening: float) -> Basis:
	return WG_FRAME*Basis(Vector3.UP,deg_to_rad(WG_TRAVEL)*clampf(opening,0.0,1.0))


## A rigid dogleg with a sliding shank. Its eye follows the wrist pin and its
## straight tail always passes through the hole in the actuator base. Find the
## point of the tail that sits in the hole, then swing the rod about the eye.
## Never stretch or rebuild the rod.
static func rod_pose(opening: float) -> Transform3D:
	var start := WG_SHAFT+WG_FRAME*WG_EYE
	var eye := WG_SHAFT + gate_basis(opening)*WG_EYE
	var home := WG_GLAND - start
	var now := WG_GLAND - eye
	# |home + s*axis| = |now|
	var h := home.dot(ACTUATOR_AXIS)
	var slide := -h+sqrt(h*h-home.length_squared()+now.length_squared())
	var from := (home+ACTUATOR_AXIS*slide).normalized()
	return Transform3D(Basis(Quaternion(from,now.normalized())),eye*MeshKit.MM)


## Flattened eye on the lever pin, a level run across the spindle, a straight climb beside
## the turbine housing and a short tail into the diaphragm. The climb follows the visible
## stretch in 8W-91 Fig. 16 and in the bay photo of a stock car, the level run is hidden
## under the heat shield in both.
static func wastegate_rod() -> ArrayMesh:
	var hole := WG_GLAND-(WG_SHAFT+WG_FRAME*WG_EYE)
	var level := hole.slide(WG_AXIS).normalized()
	var foot := level*66
	var top := hole-ACTUATOR_AXIS*9
	var climb := (top-foot).normalized()
	var path := PackedVector3Array([level*8,level*24])
	path.append(level*54)
	for t:float in [.25,.5,.75,1.0]: path.append((level*54).bezier_interpolate(level*61,foot+climb*5,foot+climb*12,t))
	path.append(top-climb*10)
	for t:float in [.25,.5,.75,1.0]: path.append((top-climb*10).bezier_interpolate(top-climb*4,top+ACTUATOR_AXIS*1,top+ACTUATOR_AXIS*6,t))
	path.append(hole+ACTUATOR_AXIS*12)
	path.append(hole+ACTUATOR_AXIS*22)
	var plate := MeshKit.frame_plate(MeshKit.circle(6.8,Vector2.ZERO,32),MeshKit.circle(4.2,Vector2.ZERO,32),3.6)
	var tongue := PackedVector3Array([level*4.6,level*10,level*16])
	return MeshKit.merge([[plate,Transform3D(WG_FRAME*BlockHead.FLAT,Vector3.ZERO)],
		[MeshKit.tube(path,2.95,16),Transform3D.IDENTITY],
		[MeshKit.sweep(tongue,PackedFloat32Array([5.4,4.6,3]),PackedFloat32Array([1.8,2.2,2.95]),3,16,true,null,WG_AXIS),Transform3D.IDENTITY]])


## Outer lever, drawn in the spindle's own axes: plate 11.5 to 13.8 mm above the bore,
## round ends, 8.2 mm pin up to 26.75 mm, washer and hairpin clip over the rod.
static func wastegate_lever() -> ArrayMesh:
	var pin := Vector2(WG_EYE.x,WG_EYE.z)
	var outline := PackedVector2Array(MeshKit.circle(10.0,Vector2.ZERO,28))
	outline.append_array(MeshKit.circle(8.3,Vector2(pin.x,-pin.y),24))
	outline = Geometry2D.convex_hull(outline)
	outline.remove_at(outline.size()-1)
	var clip := PackedVector3Array()
	for p in [Vector3(5.5,0,0),Vector3(-5,0,0),Vector3(-6,0,3),Vector3(-3,0,5),
			Vector3(1,0,4),Vector3(5,0,5),Vector3(10,0,4)]:
		clip.append(Vector3(pin.x,24.0,pin.y)+p)
	return MeshKit.merge([
		[MeshKit.lathe(PackedVector2Array([Vector2(0,6),Vector2(4.9,6),Vector2(4.9,14.6),Vector2(4.3,15.2),Vector2(0,15.2)]),24),Transform3D.IDENTITY],
		[MeshKit.extrude(outline,2.3),Transform3D(BlockHead.FLAT,Vector3(0,12.65,0)*MeshKit.MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,13.6),Vector2(4.1,13.6),Vector2(4.1,26.1),Vector2(3.5,26.75),Vector2(0,26.75)]),24),Transform3D(Basis.IDENTITY,Vector3(pin.x,0,pin.y)*MeshKit.MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(4.1,21.1),Vector2(7.6,21.1),Vector2(7.6,22.5),Vector2(4.1,22.5)]),24),Transform3D(Basis.IDENTITY,Vector3(pin.x,0,pin.y)*MeshKit.MM)],
		[MeshKit.tube(clip,0.85,10),Transform3D.IDENTITY]])


## Zinc-plated two-piece diaphragm can, from its crimped lip: 76 mm bowl, 46 mm
## neck and 17 mm deep cap. The barb leaves the cap's upper edge.
static func wastegate_actuator() -> ArrayMesh:
	var can := PackedVector2Array([Vector2(3.6,-46),Vector2(22,-46),Vector2(23,-45.6),Vector2(23.4,-44.6),Vector2(23.2,-33),
		Vector2(23.8,-29.5),Vector2(25.6,-27),Vector2(28.4,-25.4),Vector2(33.6,-24),Vector2(36.2,-22.4),Vector2(37.6,-20),
		Vector2(38,-17),Vector2(38,-4),Vector2(38.4,-2.8),Vector2(39.4,-2.3),Vector2(41,-2.2),Vector2(41.9,-1.5),
		Vector2(42.2,-.4),Vector2(41.9,.8),Vector2(41,1.4),Vector2(37.4,1.5),Vector2(35.8,1.9),Vector2(35,3),
		Vector2(34.6,5),Vector2(34.2,11.5),Vector2(33.2,14.4),Vector2(31.2,16.3),Vector2(28.4,17),Vector2(11,17.2),
		Vector2(9.2,17),Vector2(7,15.4),Vector2(5.4,15),Vector2(0,15)])
	var turn := Basis(Quaternion(Vector3.UP,ACTUATOR_AXIS))
	var parts := [[MeshKit.lathe(can,96),Transform3D(turn,ACTUATOR*MeshKit.MM)]]
	var barb := PackedVector2Array([Vector2(1.5,-9),Vector2(4.6,-9),Vector2(4.4,1.2),Vector2(3.3,2.6),
		Vector2(2.95,4),Vector2(2.95,18.6),Vector2(3.55,19.4),
		Vector2(3.55,20.4),Vector2(2.8,22.4),Vector2(1.5,22.4),Vector2(1.5,-9)])
	parts.append([MeshKit.lathe(barb,32),Transform3D(_duct_basis(WG_TAP_AXIS.normalized()),WG_TAP*MeshKit.MM)])
	parts.append([_actuator_plate()])
	return MeshKit.merge(parts)


## 2.6 mm plate. Flat on the two lugs of the cover, then bent to stand square to the can.
static func _actuator_plate() -> ArrayMesh:
	var hub := Vector2(-WG_GLAND.z,WG_GLAND.y)
	var hull := MeshKit.circle(24.5,hub,40)
	var holes := [MeshKit.circle(4.2,hub,24)]
	for lug:Vector3 in BRACKET_LUGS:
		hull.append_array(MeshKit.circle(10.5,Vector2(-lug.z,lug.y),24))
		holes.append(MeshKit.circle(3.4,Vector2(-lug.z,lug.y),20))
	hull = Geometry2D.convex_hull(hull)
	hull.remove_at(hull.size()-1)
	hull = BlockHead._flange_boundary(hull)
	var points := hull.duplicate()
	for h in holes: points.append_array(h)
	for a in range(-60,61,5):
		for b in range(-75,61,5):
			var q := hub+Vector2(a,b)
			if not Geometry2D.is_point_in_polygon(q,hull): continue
			var clear := true
			for h:PackedVector2Array in holes:
				if q.distance_to(h[0].lerp(h[h.size()/2],.5))<h[0].distance_to(h[h.size()/2])*.5+2.5: clear = false
			for k in hull.size():
				if q.distance_to(hull[k])<2.6: clear = false
			if clear: points.append(q)
	var at := func(q:Vector2,side:float) -> Vector3:
		var d := Vector3(0,q.y-WG_GLAND.y,-q.x-WG_GLAND.z)
		var square := WG_GLAND.x-(d.y*ACTUATOR_AXIS.y+d.z*ACTUATOR_AXIS.z)/ACTUATOR_AXIS.x
		return Vector3(lerpf(square,160.0,smoothstep(24.0,38.0,q.distance_to(hub)))+side*1.3,q.y,-q.x)*MeshKit.MM
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_delaunay(points)
	for side:float in [1.0,-1.0]:
		st.set_smooth_group(1 if side>0 else 2)
		for i in range(0,tris.size(),3):
			var mid := (points[tris[i]]+points[tris[i+1]]+points[tris[i+2]])/3.0
			var solid := Geometry2D.is_point_in_polygon(mid,hull)
			for h in holes: solid = solid and not Geometry2D.is_point_in_polygon(mid,h)
			if solid:
				for k in 3: st.add_vertex(at.call(points[tris[i+(k if side<0 else 2-k)]],side))
	st.set_smooth_group(-1)
	for ring:PackedVector2Array in [hull]+holes:
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i+1)%ring.size()]
			for q:Vector3 in [at.call(a,1.0),at.call(a,-1.0),at.call(b,-1.0),at.call(a,1.0),at.call(b,-1.0),at.call(b,1.0)]: st.add_vertex(q)
	return MeshKit._finish(st)


## Two M6 flange screws hold the actuator plate on the cover's lugs.
static func wastegate_actuator_bolts() -> ArrayMesh:
	var bolt := FlangeBolt.make(6,1,16,5,6.8)
	var parts := []
	for lug:Vector3 in BRACKET_LUGS:
		parts.append(FlangeBolt.place(bolt,Vector3(158.7,lug.y,lug.z),Vector3.LEFT))
	return MeshKit.merge(parts)


# ------------------------------------------------------------------ outlet, see exhaust.gd
const OUTLET_KEYS := Exhaust.KEYS


static func outlet_path() -> PackedVector3Array: return Exhaust.elbow_path()
static func outlet_housing() -> ArrayMesh: return Exhaust.elbow()
static func downpipe_path() -> PackedVector3Array: return Exhaust.converter_path()
static func downpipe() -> ArrayMesh: return Exhaust.converter()
static func outlet_parts() -> Dictionary: return Exhaust.joint()
static func outlet_tips(key:String) -> PackedVector3Array: return Exhaust.tips(key)
static func outlet_hit(p:Vector3,key:String) -> Dictionary: return Exhaust.hit(p,key)
static func outlet_offset(key:String,t:float) -> Vector3: return Exhaust.offset(key,t)
static func oxygen_axis(upstream:bool) -> Vector3: return Exhaust.oxygen_axis(upstream)
static func oxygen_seat(upstream:bool) -> Vector3: return Exhaust.oxygen_seat(upstream)


## Manifold to head, 9-121 and the 2004 parts list: six M8 x 52 studs with nuts along the
## top, four M8 x 30 screws below. Seats follow the spot-faced lands of the casting.
const LAND := 108.2


static func exhaust_joint_hardware() -> ArrayMesh:
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	var parts := []
	var screw := FlangeBolt.make(8,1.25,30,6,8.6)
	var nut := Supports._nut(8)
	for pt:Vector2 in BlockHead.mount_pattern(false):
		var seat := Vector3(pt.x,PORT_Y+pt.y,LAND)
		if pt.y<0: parts.append(FlangeBolt.place(screw,seat,Vector3.BACK))
		else:
			parts.append([Exhaust._stud(Vector3(seat.x,seat.y,FLANGE_Z),Vector3.BACK,16,36)])
			parts.append([nut,Transform3D(Basis(Vector3.RIGHT,PI/2),seat*MeshKit.MM)])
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
	var valve := WG_SHAFT+WG_FRAME*WG_VALVE
	var wg := PackedVector3Array([Vector3(20,277,139),valve-WG_FRAME.z*22,valve+WG_FRAME.z*4,valve+WG_FRAME.z*13+Vector3(-7,-6,-2)])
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
## The centre housing stands upright in the car although the engine leans back, so the
## drain falls plumb. Its ports sit 3.2 mm toward the turbine from the datum.
const PLUMB := Vector3(0,.98388,-.17880)
const REARWARD := Vector3(0,.17880,.98388)
const PORTS := CENTER + Vector3(-3.2,0,0)
const DRAIN_LIP := PORTS - PLUMB*38
const OIL_TOP := PORTS + PLUMB*43
## Double ended stud at the gearbox end of the head cover, FSM 9-121 Fig. 38. The figure is
## solved on the head's own plugs and lugs, the line runs level just outside the stud.
const RETURN_STUD := Vector3(237.75,399.0,14.05)
const RETURN_BAND := Vector3(267,396.4,14)
const DRAIN_PITCH := 37.92 # Turbo International 8-E-1243 outlet gasket
const LINE_KEYS := ["TurboDrainBoltA","TurboDrainBoltB","TurboReturnNut",
	"TurboOilUnion","TurboOilFlare","TurboWaterUnion","TurboWaterFlare",
	"TurboTopBanjo","TurboSupplyBanjo","TurboReturnBanjo"]


static func drain_path() -> PackedVector3Array:
	return MeshKit.spline(PackedVector3Array([DRAIN_LIP,DRAIN_LIP-PLUMB*22,Vector3(145.5,276,272.5),Vector3(137.2,248.5,261),
		Vector3(129.9,219.9,244.3),Vector3(123.5,190.9,225.8),Vector3(118.3,162.1,205.6),Vector3(115,133.8,185.4),
		DRAIN_PORT+DRAIN_AXIS*92,DRAIN_PORT+DRAIN_AXIS*76]),4)


static func drain_hose() -> PackedVector3Array:
	var p := drain_path()
	var axis := (p[-1]-p[-2]).normalized()
	var a := PackedVector3Array([p[-1]-axis*14,p[-1],p[-1]+axis*2])
	for reach:float in [66,55,43,41,20]: a.append(DRAIN_PORT+DRAIN_AXIS*reach)
	return a


## The oil line lies on the housing under a banjo bolt, as the 2004 installation text and
## all four bay photos have it (Fig. 25 still draws the earlier flared end). It drops
## straight down in front of the housing, seen in the photos, then runs under the
## manifold to the block. The lower run is a clear route, not a measured one.
static func oil_path() -> PackedVector3Array:
	var eye := OIL_TOP+PLUMB*7.4
	return MeshKit.spline(PackedVector3Array([eye-REARWARD*10.5,eye-REARWARD*16.5,Vector3(150.5,403.5,235.5),Vector3(150.7,393,228.5),
		Vector3(150.6,377,225),Vector3(149.9,354,221),Vector3(147,321.3,216),Vector3(140.5,284.3,211.6),Vector3(127.7,248.8,205.8),
		Vector3(107.1,216.6,199),Vector3(82.9,193,190),Vector3(57.2,172,178.5),Vector3(31.4,152,165.5),Vector3(7,131,151),Vector3(-4,119,147.5),
		Vector3(-15.5,105.5,135.5),OIL_PORT+Vector3.BACK*31,OIL_PORT+Vector3.BACK*12]),5)


## Two rubber ends on each side: edge of the hose, end of the pipe inside it.
const WATER_HOSE := [Vector3(150.5,281,317.4),Vector3(150.5,264,318.6),Vector3(148.2,200.9,297.7),Vector3(148.9,202.7,277.7)]


## Figs. 19 and 20. Down behind the oil drain, round an elbow of hose, then forward to the block.
static func water_path() -> PackedVector3Array:
	var eye := PORTS-PLUMB*13+REARWARD*EYE_OFFSET
	return MeshKit.spline(PackedVector3Array([eye-PLUMB*10.5,eye-PLUMB*28,Vector3(150.5,300,316.5),WATER_HOSE[0],WATER_HOSE[1],
		Vector3(147.2,245.6,326.5),Vector3(144.6,226,337),Vector3(144.4,211.2,335.4),Vector3(146.4,203.4,319.6),WATER_HOSE[2],WATER_HOSE[3],
		Vector3(149,199.5,250),Vector3(147.4,193.8,213),Vector3(145.6,187.3,170),Vector3(144.6,182.8,136),WATER_PORT+Vector3(.1,.4,42),WATER_PORT+Vector3.BACK*22,WATER_PORT+Vector3.BACK*12]),5)


## Elbow of rubber between the two steel ends of the feed line, item 3 in 11 - 8 Fig. 8. The
## figure gives its place across the view. Its distance from the engine keeps the straight pipe
## in front of the oil cooler's return line, as drawn.
static func water_hose() -> PackedVector3Array:
	return MeshKit.spline(PackedVector3Array([WATER_HOSE[0],WATER_HOSE[1],Vector3(147.2,245.6,326.5),Vector3(144.6,226,337),
		Vector3(144.4,211.2,335.4),Vector3(146.4,203.4,319.6),WATER_HOSE[2],WATER_HOSE[3]]),5)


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
		tips.append(DRAIN_LIP-PLUMB*10+REARWARD*DRAIN_PITCH*(-.5 if key.ends_with("A") else .5))
	elif key=="TurboReturnNut": tips.append(RETURN_STUD+Vector3(4.1,7.5,0))
	elif key=="TurboTopBanjo": tips.append(OIL_TOP+PLUMB*20.8)
	elif key.ends_with("Banjo"):
		tips.append(PORTS+PLUMB*(-13 if key=="TurboSupplyBanjo" else 13)+REARWARD*(WATER_SEAT+WATER_HEAD))
	elif key in LINE_KEYS:
		var brass := key.ends_with("Union")
		var flat := cos(PI/6)*(1.0 if brass else .87)
		var p:=OIL_PORT if key.begins_with("TurboOil") else WATER_PORT
		tips.append(p+Vector3(0,flat*11.2,5 if brass else 17))
	return tips


static func line_hint(key:String,p:Vector3) -> Dictionary:
	if key not in LINE_KEYS: return {}
	if key.begins_with("TurboDrainBolt"):
		return {"title":"Turbo oil drain","detail":"M6 × 1 × 16 mm • 6500464 • 2 bolts • 12 N·m • PL 11-9"}
	if key=="TurboReturnNut":
		return {"title":"Turbo coolant return","detail":"Nut on valve cover stud • PL 11-13 Fig. 22 • Torque unconfirmed"}
	if key=="TurboTopBanjo":
		return {"title":"Turbo oil supply","detail":"Banjo bolt • 37 N·m • new washers • PL 11-9"}
	if key.ends_with("Banjo"):
		var line:="supply" if p.y<CENTER.y else "return"
		return {"title":"Turbo coolant "+line,"detail":"M12 × 1.25 • 37 N·m • 2 new washers • PL 11-9"}
	var name:="Coolant at block" if key.begins_with("TurboWater") else "Oil feed at block"
	if key.ends_with("Union"):
		return {"title":name,"detail":"Brass fitting • 41 N·m • PL 11-12 to 11-14"}
	return {"title":name,"detail":"Flare nut • 31 N·m • PL 11-12 to 11-14"}


## FSM 9-121 Fig. 38. A flat tab under the nut and a rolled band with two
## rubber collars around the line.
static func _return_bracket() -> ArrayMesh:
	var reach := RETURN_BAND.x-RETURN_STUD.x
	var plate := PackedVector2Array()
	plate.append_array(MeshKit.circle(6.6,Vector2.ZERO,20,PI*.5,PI*1.5))
	plate.append_array(PackedVector2Array([Vector2(reach-8,-7.5),Vector2(reach-6.2,-7.5),Vector2(reach-6.2,7.5),Vector2(reach-8,7.5)]))
	var tab := BlockHead._drilled(BlockHead._flange_boundary(plate),[MeshKit.circle(3.3)],2)
	# The figure looks up at the tab from outside, local y is the car's rear.
	var at := Transform3D(Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),(RETURN_STUD+Vector3.UP)*MeshKit.MM)
	var band := Valvetrain._annulus(6.05,8.4,17)
	var line := Vector3(-.12,.05,.99).normalized()
	var turn := Basis(Quaternion(Vector3.UP,line))
	var parts := [[tab,at],[band,Transform3D(turn,RETURN_BAND*MeshKit.MM)]]
	for side in [-1.0,1.0]:
		var ring := PackedVector2Array([Vector2(6.05,-3.6),Vector2(9.4,-3.6),Vector2(10.3,-2.6),Vector2(10.3,2.6),Vector2(9.4,3.6),Vector2(6.05,3.6),Vector2(6.05,-3.6)])
		parts.append([MeshKit.lathe(ring,32),Transform3D(turn,(RETURN_BAND+line*side*4.6)*MeshKit.MM)])
	return MeshKit.merge(parts)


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
	var upright:=Basis(Vector3.RIGHT,PLUMB,REARWARD)
	var xf:=Transform3D(upright*Basis(Vector3.BACK,PI if side<0 else 0.0),
		(PORTS+PLUMB*side*13+REARWARD*EYE_OFFSET)*MeshKit.MM)
	return [MeshKit._finish(st),xf]


## Return leg bends, oil-return flange and bolt extraction directions
## follow PL 11-12/14 Figs. 19–26. Keep brazed eyes, mounting tab and
## formed ends with their hard lines. Flare nuts remain captive on tubes.
static func return_path() -> PackedVector3Array:
	# Over the compressor, between the inlet pipe and the head cover, then along the end
	# of the head. The centre line fits four engine bay photos within 1-3 mm.
	var eye := PORTS+PLUMB*13+REARWARD*EYE_OFFSET
	return MeshKit.spline(PackedVector3Array([eye+PLUMB*10.5,eye+PLUMB*21,Vector3(152,407.5,298.7),Vector3(157.5,415.8,297.3),
		Vector3(168,421.6,295.7),Vector3(184,425.6,292.6),Vector3(204,428.4,286.6),Vector3(222,425,273.8),Vector3(236,418.5,253),
		Vector3(245.5,417,226),Vector3(245,413.8,192),Vector3(241.5,408.6,150),Vector3(250,400.8,98),Vector3(262.5,397.3,46),
		RETURN_BAND,Vector3(268.8,395.9,-6),Vector3(269.8,395.2,-28)]),5)


const RETURN_LEG := Vector3(.03,-.03,-.999)


## 9-121 Fig. 38. The hose drops in front of the cam sensor to the heater tee,
## behind the breather that crosses above it in the photos.
static func return_hose() -> PackedVector3Array:
	var tip:=Heater.TURBO_ROOT+Heater.TURBO_AXIS*Heater.TURBO_STUB
	return MeshKit.spline(PackedVector3Array([Vector3(269.1,395.8,-12),Vector3(269.8,395.2,-28),Vector3(269.87,395.13,-30),Vector3(270.2,393,-43),
		Vector3(270.4,384.5,-57),Vector3(270.3,369,-67),Vector3(269.8,354,-76.5),Vector3(269.4,338,-84.5),Vector3(269.4,325,-86),
		tip+Heater.TURBO_AXIS*7,tip,tip-Heater.TURBO_AXIS*8,tip-Heater.TURBO_AXIS*16]),4)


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
	return MeshKit.merge([[pad,Transform3D(Basis(Vector3.RIGHT,REARWARD,-PLUMB),(DRAIN_LIP-PLUMB*h)*MeshKit.MM)]])


static func plumbing() -> Dictionary:
	var out:={}
	var oil:=line_joint(OIL_PORT,Vector3.BACK,3.5)
	var water:=line_joint(WATER_PORT,Vector3.BACK,5.2)
	for entry in [["TurboOil",oil],["TurboWater",water]]:
		out[entry[0]+"Union"]=MeshKit.merge([entry[1][0]])
		out[entry[0]+"Flare"]=MeshKit.merge([entry[1][1]])
	var feed:=OIL_TOP+PLUMB*7.4
	var flat:=Basis(Vector3.RIGHT,-REARWARD,PLUMB)
	out.TurboOilSupply=MeshKit.merge([[Heater.sleeve(oil_path(),3.5,2.55,2.55)],oil[2],[_eye(1,3.5)[0],Transform3D(flat,feed*MeshKit.MM)]])
	out.TurboWaterSupply=MeshKit.merge([[Heater.sleeve(water_path(),5.2,4.25,4.25)],water[2],_eye(-1,5.2)])
	out.TurboWaterHose=Heater.sleeve(water_hose(),8.8,5.3,5.3)
	var bands:=[]
	for end in [0,-1]:
		var hose:=water_hose()
		var axis:Vector3=(hose[2 if end==0 else -3]-hose[end]).normalized()
		bands.append([BlockHead._hose_clamp(hose[end]+axis*8,axis,9.0,Vector3.RIGHT)])
	out.TurboWaterBands=MeshKit.merge(bands)
	out.TurboWaterReturn=MeshKit.merge([[Heater.sleeve(return_path(),6,5.05,5.05)],
		_eye(1,6),[_return_bracket()]])
	out.TurboReturnNut=_return_nut()
	var z_axis:=Basis(Quaternion(Vector3.UP,REARWARD))
	var water_screw:=banjo_bolt()
	var washer:=Valvetrain._annulus(6.1,9.3,1.4)
	for side in [-1,1]:
		var base:Vector3=PORTS+PLUMB*side*13+REARWARD*EYE_OFFSET
		var prefix:="TurboSupply" if side<0 else "TurboReturn"
		for z in [-6.7,6.7]:
			var seal:=Transform3D(z_axis,(base+REARWARD*z)*MeshKit.MM)
			out[prefix+("InnerSeal" if z<0 else "OuterSeal")]=MeshKit.merge([[washer,seal]])
		out[prefix+"Banjo"]=MeshKit.merge([FlangeBolt.place(water_screw,base+REARWARD*7.4,REARWARD)])
	for z in [-6.7,6.7]:
		out["TurboTop"+("InnerSeal" if z<0 else "OuterSeal")]=MeshKit.merge([[washer,
			Transform3D(Basis(Quaternion(Vector3.UP,PLUMB)),(feed+PLUMB*z)*MeshKit.MM)]])
	out.TurboTopBanjo=MeshKit.merge([FlangeBolt.place(water_screw,feed+PLUMB*7.4,PLUMB)])
	# Separate thin oil-return gasket, flange, formed pipe, insulated run,
	# hose and press-in block nipple. Five mm total grip on the two M6s.
	out.TurboDrainGasket=_drain_plate(.7,.35)
	var screw:=FlangeBolt.make(6,1,16,5,6.2)
	for side in [-1,1]:
		var seat:Vector3=DRAIN_LIP-PLUMB*5+REARWARD*side*DRAIN_PITCH*.5
		out["TurboDrainBolt"+("A" if side<0 else "B")]=MeshKit.merge([FlangeBolt.place(screw,seat,-PLUMB)])
	var p:=drain_path()
	p[0]-=PLUMB*5
	out.TurboDrainTube=MeshKit.merge([[_drain_plate(4.3,2.85)],[Heater.sleeve(p,9.4,7.52,7.52)]])
	# Wide heat sleeve over the hose, open at both ends. It lies on the axis of the block port
	# in both 11 - 8 Fig. 8 and Fig. 11, about 43 mm across.
	out.TurboDrainSleeve=Heater.sleeve(PackedVector3Array([DRAIN_PORT+DRAIN_AXIS*6,DRAIN_PORT+DRAIN_AXIS*36,DRAIN_PORT+DRAIN_AXIS*92,DRAIN_PORT+DRAIN_AXIS*122]),21.6,20.4,20.4)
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
		var socket:=DRAIN_PORT+DRAIN_AXIS*41 if drain else Heater.TURBO_ROOT+Heater.TURBO_AXIS*Heater.TURBO_STUB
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
	if child.name==&"TurboDrainHose":
		Flex.pose(child,_hose_end(true,t,travel)-travel)
	if child.name in [&"TurboWaterReturn",&"TurboReturnHose",&"TurboReturnClampA"]:
		var angle:=.23*smoothstep(.0006,.002,t)-.04*smoothstep(.01,.032,t)-.19*smoothstep(.07,.131,t)
		angle+=.028*(smoothstep(.019,.03,t)-smoothstep(.041,.054,t))
		var turn:=Basis(Vector3.LEFT,angle)
		var pivot:=RETURN_STUD*MeshKit.MM
		child.transform=Transform3D(turn,child.position+pivot-turn*pivot)
		if child.name==&"TurboReturnHose":
			var socket:=(Heater.TURBO_ROOT+Heater.TURBO_AXIS*Heater.TURBO_STUB)*MeshKit.MM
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
		# Bolt and washers come up off the eye, the tube follows once its block end is off.
		p+=PLUMB*.11*clear+Vector3(-.04,.15,.02)*spread
		match key:
			"TurboTopBanjo": return p+PLUMB*(.05*unlock+.04*clear)
			"TurboTopOuterSeal": return p+PLUMB*.03*clear
			"TurboTopInnerSeal": return p-PLUMB*.03*clear
			"TurboOilFlare": return p+Vector3.BACK*.005*unlock
			_: return p
	if key.begins_with("TurboSupply") or key in ["TurboWaterSupply","TurboWaterFlare","TurboWaterUnion","TurboWaterHose","TurboWaterBands"]:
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
	# The hose ends behind the row of cartridge parts.
	var away:=Vector3.BACK*.12*smoothstep(.62,.95,t)
	match key:
		"TurboReturnNut":
			# Lift off the cover stud, pass outside the feed line, then
			# follow the return tab once both pipes clear the cover.
			var jog:=smoothstep(.048,.112,t)-smoothstep(.33,.48,t)
			return p+Vector3.UP*.064*free+Vector3.RIGHT*.034*jog
		"TurboReturnHose": return p+RETURN_LEG.normalized()*.098*spread+away
		"TurboReturnClampA": return p+RETURN_LEG.normalized()*(.098*spread-.037*late)+away
		"TurboReturnClampB": return _hose_end(false,t,p+RETURN_LEG.normalized()*.098*spread)-Heater.TURBO_AXIS*.039*late+away
	return p
