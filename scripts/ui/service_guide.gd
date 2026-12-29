## Transparent screen-space service guide. The paths are instructional, not CFD.
extends Control

const Routes = preload("res://scripts/ui/service_routes.gd")
const COLORS := Routes.COLORS
const LABELS := {
	"BodyRail":["Frame rail","Inner face 453 mm from the middle of the car at the mounts, mount hole 540.3 mm above the datum line. PL/SRT-4 13 - 9 Fig. 10."],
	"BodyTower":["Strut tower","Top edge 831 mm above the datum line, studs 1101.1 mm apart across the car. 13 - 9 Fig. 10."],
	"BodyApron":["Upper fender rail","Its lip lies 646.9 mm from the middle of the car. 13 - 8 Fig. 9. The sheet below it is not drawn."],
	"BodyCoreSupport":["Core support","Upper and lower crossmember with the front reinforcement, 417.1 to 543.5 mm above the datum line. 13 - 8 and 13 - 9."],
	"BodyDashPanel":["Dash panel and cowl","The lip follows 13 - 8 Fig. 9. Height of the cowl and depth of the panel are estimates."],
	"BodyMountSeats":["Mount faces on the frame rails","The right engine mount and the left transaxle mount bolt on here."],
	"HotElbowClamps":["Intercooler inlet hose clamps","Secure the lower elbow to the charge pipe and intercooler."],
	"Couplers":["Intercooler inlet elbow","Flexible elbow at the timing end of the charge cooler."],
	"ChargeClamps":["Charge air outlet clamps","Secure the cold-side hose connections."],
	"CompressorCuff":["Turbo outlet hose","Joins the compressor outlet to the rigid hot charge pipe."],
	"CompressorCuffClamp":["Turbo outlet hose clamp","1.7 N·m • PL 11-11"],
	"OilCoolerSupply":["Oil cooler supply","Carries coolant from the cylinder block to the oil heat exchanger."],
	"OilCoolerSupplyHose":["Cooler inlet hose","Flex joint between the supply pipe and the cooler."],
	"OilCoolerReturn":["Oil cooler return","Carries coolant toward the larger heater return tube."],
	"OilCoolerReturnHose":["Cooler outlet hose","Connects the cooler outlet to the long return pipe."],
	"OilCoolerJumper":["Coolant jumper","Couples the oil cooler circuit to the heater return branch."],
	"OilCoolerSupplyClamps":["Supply hose clamps","Spring bands retain both ends of the inlet hose."],
	"OilCoolerReturnClamps":["Return hose clamps","Spring bands retain both ends of the outlet hose."],
	"OilCoolerJumperClamps":["Jumper clamps","Retain the short hose on the heater pipe and cooler return."],
	"TurboOilSupply":["Turbo oil feed","Pressurised oil from the block feeds the top of the bearing housing."],
	"TurboWaterSupply":["Turbo coolant supply","From the cylinder block to the lower banjo eye."],
	"TurboWaterReturn":["Turbo coolant return","From the upper banjo eye to the heater supply tube."],
	"TurboSupplyInnerSeal":["Lower banjo seal · inner","Seals the supply eye against the bearing housing."],
	"TurboSupplyOuterSeal":["Lower banjo seal · outer","Fits between the hollow bolt head and the supply eye."],
	"TurboReturnInnerSeal":["Upper banjo seal · inner","Seals the return eye against the bearing housing."],
	"TurboReturnOuterSeal":["Upper banjo seal · outer","Fits between the hollow bolt head and the return eye."],
	"TurboReturnHose":["Coolant return hose","Couples the turbo return pipe to the small heater tube."],
	"TurboReturnClampA":["Spring clamp","Retains the coolant hose on the turbo return pipe."],
	"TurboReturnClampB":["Spring clamp","Retains the coolant hose on the heater branch."],
	"TurboDrainGasket":["Turbo oil drain gasket","Seals the two-bolt flange under the center housing."],
	"TurboDrainTube":["Turbo oil drain","Oil flows by gravity from the cartridge back toward the crankcase."],
	"TurboDrainSleeve":["Oil drain heat sleeve","Shields the return tube from exhaust heat."],
	"TurboDrainNipple":["Block drain nipple","Press-fit tube that receives the oil return hose."],
	"TurboDrainHose":["Oil drain hose","Connects the lower drain tube to the block nipple."],
	"TurboDrainClampA":["Drain hose clamp","Secures the hose to the oil drain tube."],
	"TurboDrainClampB":["Drain hose clamp","Secures the hose to the block nipple."],
	"RadiatorFanRight":["Right radiator fan","Seven blades. The PCM requests cooling from its ECT input."],
	"RadiatorFanLeft":["Left radiator fan","Five blades. A relay fault can prevent the requested speed."],
	"IntakeSupport":["Intake support","Shares the starter’s middle bolt. The upper screw secures the plenum."],
	"CHRA":["Center housing","Supports two oil-fed journals and the thrust system. Coolant surrounds the core."],
	"TurboShaft":["Turbine shaft","Integral with the turbine wheel. Carries the compressor on the reduced end."],
	"TurboShaftNut":["Compressor wheel nut","Retains the compressor and rotating thrust stack."],
	"TurboHeatShield":["Turbine heat shield","Shields the bearing housing from the hot wheel."],
	"TurboTurbineSeal":["Turbine sealing ring","Fits the hot-end shaft groove and seals against the housing."],
	"TurboCompressorSeal":["Compressor sealing ring","Seals the rotating thrust collar against the seal plate."],
	"TurboColdBearing":["Compressor journal","Oil-fed floating journal on the cold side."],
	"TurboHotBearing":["Turbine journal","Oil-fed floating journal on the hot side."],
	"TurboColdClip":["Compressor bearing clip","The inner clip sits behind the compressor-side journal."],
	"TurboHotClip":["Turbine bearing clip","The inner clip sits behind the turbine-side journal."],
	"TurboThrustBearing":["Thrust bearing","Opposed oil films carry axial loads from the turbo rotor."],
	"TurboThrustCollar":["Thrust collar","Rotates with the shaft against the thrust bearing."],
	"TurboThrustSpacer":["Thrust spacer","Forms the inner rotating thrust face."],
	"TurboOilDeflector":["Oil deflector","Directs oil away from the compressor seal."],
	"TurboSealPlate":["Compressor seal plate","Holds the compressor-end seal bore."],
	"TurboPlateOSeal":["Seal plate O-ring","Static seal between the plate and the bearing housing."],
	"TurboPlateClip":["Seal plate retaining ring","Seats in the groove outside the seal plate."],
	"TurboCoverOSeal":["Compressor cover O-ring","Seals the joint to the compressor housing."],
	"CompressorSnapRing":["Compressor cover circlip","Retains the cover on the center housing."],
	"TurboSupport":["Turbo support","Braces the turbine casting against the rear block rail."],
	"O2Housing":["Turbine outlet elbow","Connects the turbine to the converter. The upstream oxygen sensor threads into this casting."],
	"OutletGasket":["Outlet gasket","Seals the converter flange to the elbow."],
	"Downpipe":["Downpipe & catalyst","Exhaust flows through the converter past the downstream oxygen sensor."],
	"ElbowSupport":["Outlet support","Supports the oxygen sensor housing at the block."],
	"UpstreamO2":["Upstream O₂ sensor","Measures residual oxygen before the catalyst for fuel control."],
	"DownstreamO2":["Downstream O₂ sensor","Monitors exhaust oxygen after the catalyst."],
	"OilPressureSwitch":["Oil pressure switch","Signals low oil pressure. It does not measure a continuous value."],
	"KnockSensor":["Knock sensor","Senses block vibration used to identify combustion knock."],
	"ThermostatNeck":["Coolant outlet","The large outlet feeds the radiator. The small nipple under the cap connects to the recovery bottle."],
	"CoolantSensorLead":["Coolant temperature lead","Connects the sensor in the lower thermostat housing to the engine loom."],
	"UpperHose":["Upper radiator hose","Carries hot coolant from the thermostat outlet to the radiator inlet."],
	"FuelSupplyHose":["Fuel supply hose","Feeds the fuel rail from the quick connector on the firewall."],
	"FuelSupplyFittings":["Fuel line quick connector","Joins the fuel feed to the chassis line beside the coolant bottle."],
	"FuelSupplyRetainer":["Fuel line retainer","Locks the firewall connector onto the chassis fuel line."],
	"RecoveryBottle":["Coolant recovery bottle","The lower fitting takes the recovery hose. The short tube by the cap vents to atmosphere."],
	"RecoveryHose":["Coolant recovery hose","One hose carries coolant to the bottle when hot and back as the engine cools."],
	"PowerDistributionCenterLid":["Fuse and relay cover","Use PDC open to inspect the protected circuits."],
	"PowerDistributionCenterLinkNut":["PDC bus nut","Clamps the positive link on the outboard stud."],
	"PowerDistributionCenterFeedNut":["PDC feed nut and washer","Clamps the battery lead to the B+ stud."],
	"PowerDistributionCenterFeed":["PDC battery feed","This stud receives the positive battery cable."],
	"PowerDistributionCenter":["Power distribution center","Distributes battery power through fuses and relays."],
	"PCMCoolingFins":["PCM heat sink","The rear fins increase the area for heat transfer."],
	"PCMMount":["PCM bracket","Holds the controller upright on the radiator support."],
	"PCM":["Powertrain control module","Uses sensor signals to control fuel, ignition and boost."],
	"BatteryFeeds":["Battery cables","Carry supply and return current."],
	"Battery":["Battery","Supplies electrical power for cranking."],
	"TransmissionHarness":["Transmission loom","Carries signals between the transaxle and vehicle wiring."],
	"InjectorLeads":["Injector and MAP wiring","The four injectors share a power feed. Each has an individual PCM control wire. The MAP sensor has its own three-way plug."],
	"OxygenLeads":["O₂ wiring","The upstream branch crosses the timing end of the head. The downstream branch joins the body harness."],
	"ControllerLoom":["PCM loom","Branch of the body harness to C1 and C3 of the controller. C2 belongs to the engine harness."],
	"FrontHarness":["Front body harness","Runs from the splice above the controller along the lower crossmember to the radiator fans. It goes on to the right-hand lamps, which are not drawn."],
	"FrontHarnessTies":["Harness ties","Hold the front body harness on the lower crossmember."],
	"SolenoidBranch":["Solenoid branch","Carries the control wires to the three solenoids at the air cleaner."],
	"TIPBranch":["TIP sensor branch","Protects the three wires to the throttle inlet pressure sensor."],
	"PDCBranch":["Power distribution loom","Trunk of the body harness, from the fuse and relay center forward to the controller and back to the dash panel."],
	"MapWrap":["MAP sensor branch","Protects the wires from the manifold pressure sensor."],
	"IATLead":["Intake air temperature lead","Carries the air temperature signal from the charge pipe."],
	"LowerHarness":["Lower engine harness","Serves the crank sensor, knock sensor, starter control and A/C clutch."],
	"GeneratorField":["Generator field lead","Carries field control to the generator."],
	"DownstreamWrap":["Downstream O₂ branch","Keeps the downstream sensor wiring clear of the hot exhaust."],
	"GeneratorCableEye":["Generator terminal eye","Connects the generator output stud to the charging cable."],
	"StarterCableEye":["Starter terminal eye","Clamped to the starter solenoid battery terminal."],
	"StarterFeed":["Starter cable","Carries battery current into the lower loom on its way to the starter."],
	"StarterTail":["Starter cable","Leaves the lower loom and ends on the battery post of the starter."],
	"GeneratorFeed":["Generator cable","Connects the charging output to the battery circuit."],
	"GeneratorLink":["Generator fusible link","Protects the charging circuit against excess current."],
	"EngineGround":["Engine ground","Returns current from the powertrain to the battery."],
	"BodyGround":["Body ground","Connects the body to the negative battery terminal."],
	"EngineHarness":["Engine loom","Protects wiring to sensors and actuators."],
	"ThrottleTPSPlug":["Throttle position sensor plug","K4 sensor ground · K22 signal · K7 5 V supply"],
	"ThrottleIACPlug":["Idle air control motor plug","K610 control · K961 return"],
	"ThrottleBranch":["Throttle wiring","Branches from the engine loom to the TPS and idle motor."],
	"ThrottleSensors":["Throttle position sensor","Reports the angle of the throttle plate."],
	"ThrottleTPSPins":["TPS terminals","Sensor ground, throttle position signal and 5 V supply."],
	"ThrottleCableBoot":["Throttle cable boot","Protects the cable where it leaves the bracket."],
	"IdleAirMotor":["Idle air control motor","Controls airflow around the closed throttle blade."],
	"IdleAirConnector":["Idle motor socket","Mates with the two-wire control plug."],
	"IntermediateSplines":["Front axle intermediate shaft splines","Couple the right side gear to the passenger-side tripod."],
	"IntermediateClip":["Intermediate shaft retaining ring","Secures the passenger-side joint on the intermediate shaft."],
	"IntermediateSlinger":["Intermediate shaft slinger","Deflects debris away from the support bearing."],
	"IntermediateShaft":["Front axle intermediate shaft","Transfers the right differential output across the engine."],
	"CarrierBearingInner":["Intermediate shaft bearing, inner race","Turns with the intermediate shaft."],
	"CarrierBearingOuter":["Intermediate shaft bearing, outer race","Remains stationary in the housing."],
	"CarrierBalls":["Intermediate shaft bearing, balls","Roll between the shaft race and the stationary outer race."],
	"CarrierCage":["Intermediate shaft bearing, cage","Keeps the rolling elements spaced around the shaft."],
	"CarrierSeal":["Intermediate shaft bearing, seal","Retains lubricant and excludes dirt."],
	"CarrierHousing":["Intermediate shaft bearing housing","Supports the outer race on the engine bracket."],
	"CarrierSupportBolts":["Intermediate shaft bracket bolts","Attach the intermediate shaft support to the block."],
	"CarrierSupport":["Intermediate shaft bracket","Locates the bearing on the rear of the engine block."],
	"CarrierBolts":["Intermediate shaft bearing housing bolts","Fasten the bearing housing to the bracket."],
	"RadiatorCap":["Pressure cap","Controls expansion and recovery as coolant temperature changes."],
	"PCV":["PCV circuit","Meters crankcase vapour into the intake under vacuum."],
	"TIPLeads":["TIP wiring","Connects the pressure signal, sensor ground and 5 V supply to the engine loom."],
	"TIPSensor":["Throttle inlet pressure sensor","Measures charge pressure before the throttle."],
	"OilPickup":["Oil pickup","Draws sump oil through a strainer to the pump."],
	"OilPanGasket":["Oil pan gasket","Seals the pan to the bedplate."],
	"OilPan":["Oil pan","Tap a flange bolt or the drain plug for dimensions."],
	"OilFilter":["Oil filter","Removes particles from the circulating oil."],
	"CrankKey":["Crankshaft key","Locates the timing sprocket on the crank nose."],
	"Crankshaft":["Crankshaft","Converts piston motion into rotation."],
	"WaterPumpImpeller":["Water pump impeller","Circulates coolant through the engine."],
	"WaterPumpSprocket":["Water pump sprocket",""],
	"WaterPumpShaft":["Water pump shaft",""],
	"WaterPump":["Water pump","Circulates coolant through the engine."],
	"Intercooler":["Intercooler","Cools compressed air before it reaches the throttle."],
	"ThrottleBody":["Throttle body","Regulates air entering the intake manifold."]
}

const AXLE_LABELS := {
	"InnerCup":["Tripod housing","Three tracks allow the rollers to slide as suspension height changes."],
	"InnerSpider":["Tripod spider","Transfers torque between the three rollers and the axle bar."],
	"InnerRollers":["Tripod rollers","Run in the three tracks inside the inner joint."],
	"InnerBoot":["Inner CV boot","Keeps grease in the plunging joint."],
	"InnerBands":["Inner boot clamps","Seal the bellows against the cup and shaft."],
	"Bar":["Halfshaft bar","Joins the plunging tripod and the fixed outer CV joint."],
	"OuterBell":["Rzeppa housing","Outer ball tracks carry torque to the wheel stub."],
	"OuterStar":["Rzeppa inner race","The star turns with the splined axle bar."],
	"OuterBalls":["Rzeppa balls","Transfer torque between the inner and outer tracks."],
	"OuterCage":["Rzeppa cage","Locates the six balls between the races."],
	"OuterBoot":["Outer CV boot","Protects the joint as the wheel steers."],
	"OuterBands":["Outer boot clamps","Seal the bellows against the shaft and bell."],
	"OuterToneRing":["ABS tone ring","The teeth pass the wheel speed sensor as the axle turns."],
	"OuterStub":["Wheel stub","External splines engage the wheel hub."],
	"OuterNut":["Hub nut","Clamps the hub assembly on the stub."],
	"OuterRetainer":["Hub nut lock","A cotter pin holds the lock in place."]
}

var sim: EngineSim
var model: EngineModel
## Clear area between open panels and the size of the captions, set by the
## layout that is in use.
var frame := Rect2()
var unit := 1.0
var cam: Camera3D
var labels := false
var chosen: MeshInstance3D
var local_point: Vector3
var caption: Array = []
var number := ""             # factory part number line under the caption
var enabled := {}
var paths := {}
var _phase: Dictionary = {}
var triangles := {}
var _pan_focus := false
var _detail_labels:=false
const FlexSurface=preload("res://scripts/ui/guide_surface.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const PDC = preload("res://scripts/parts/service_pdc.gd")
const PCM = preload("res://scripts/parts/service_pcm.gd")
const PartName=preload("res://scripts/ui/part_name.gd")
const Catalog=preload("res://scripts/parts/part_catalog.gd")
var _face:=-1
var _flex_pin:=PackedVector3Array()
const Hardware = preload("res://scripts/parts/fastener_guide.gd")
var _fasteners: Array[MeshInstance3D] = [] # independent sump hardware
var _bolt_heads: Dictionary = {} # also supports groups in a single draw call
var _near_tip: Vector3
var _hardware_selected := false

enum PinFrame { SURFACE, PIVOT, SHAFT, TRANSAXLE }
var _pin_frame := PinFrame.SURFACE
var _tap_basis := Basis.IDENTITY
var _tap_offset := Vector3.ZERO

const WHEEL_NAMES := {
	"crank":"Crankshaft sprocket", "intake_cam":"Intake camshaft sprocket", "exhaust_cam":"Exhaust camshaft sprocket",
	"idler":"Timing belt idler pulley", "tensioner":"Timing belt tensioner pulley", "ps_pump":"Power steering pump pulley",
	"alternator":"Generator pulley", "acc_tensioner":"Accessory belt tensioner", "ac":"A/C compressor pulley",
	"CompressorWheel":"Compressor wheel", "TurbineWheel":"Turbine wheel",
	"IntakeCam":"Intake camshaft", "ExhaustCam":"Exhaust camshaft"
}

func _ready() -> void:
	name = "ServiceGuide"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func bind(engine: EngineModel, camera: Camera3D) -> void:
	model = engine
	cam = camera
	cam.connect("part_tapped",pick)
	cam.connect("inspection_changed",_on_inspection)
	for mi in model.find_children("*","MeshInstance3D",true,false):
		if mi.has_meta("pan_bolt_title"):
			_fasteners.append(mi)
			_bolt_heads[mi]=PackedVector3Array([mi.get_meta("pan_bolt_tip")])
		elif Hardware.known(mi.name):
			_bolt_heads[mi]=Hardware.tips(mi.name)
			if mi.has_meta("head_shift"):
				var heads:PackedVector3Array=_bolt_heads[mi]
				for i in heads.size(): heads[i]+=mi.get_meta("head_shift")
				_bolt_heads[mi]=heads
			if _bolt_heads[mi].is_empty(): _bolt_heads[mi]=Hardware.loose(mi.mesh)

func _on_inspection(part: String) -> void:
	chosen = null
	_pan_focus = part in ["OilPan","PanBolts"]
	_detail_labels=part in ["OpenPDC","PDCLid","TurboCartridge","TurboRotor","TurboJournals","TurboThrust","TurboOil","TurboWater","CoolerLines"]
	_refresh()

func enable_labels(on: bool) -> void:
	labels = on
	chosen = null
	triangles.clear()
	_refresh()

func toggle(on: bool, key: String) -> void:
	if on:
		if paths.is_empty(): paths=Routes.build()
		enabled[key] = true
	else:
		enabled.erase(key)
	_refresh()

func _refresh() -> void:
	set_process(labels or _pan_focus or is_instance_valid(chosen) or not enabled.is_empty())
	queue_redraw()

func _process(delta: float) -> void:
	if not enabled.is_empty() and is_instance_valid(sim) and not sim.paused and model._exploded==0 and cam.inspection.is_empty():
		for key in enabled:
			for c:Curve3D in paths[key]:
				var rate:=Routes.rate(sim,c.get_meta("channel"))
				if absf(rate)<.0005: continue
				var strength:=sqrt(clampf(absf(rate)/float(c.get_meta("range")),0.,1.))
				var speed:=signf(rate)*(36.+106.*strength)
				_phase[c]=fposmod(_phase.get(c,0.)+speed*delta,100.)
	queue_redraw()


func _hit_test(at: Vector2) -> void:
	chosen = null
	var origin := cam.project_ray_origin(at)
	var dir := cam.project_ray_normal(at)
	var best := INF
	var candidates := []
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if (mi.layers & cam.cull_mask)==0 or not mi.is_visible_in_tree() or not mi.mesh or absf(mi.global_basis.determinant())<1e-12: continue
		var inv := mi.global_transform.affine_inverse()
		var entry = mi.get_aabb().intersects_ray(inv*origin,inv.basis*dir)
		if entry != null:
			# The ghosted body only answers where nothing else is under the finger.
			candidates.append([origin.distance_squared_to(mi.global_transform*entry)+(1e4 if mi.has_meta("ghost") else 0.),mi,inv])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for item in candidates:
		if item[0]>best: break
		var mi: MeshInstance3D = item[1]
		var inv: Transform3D = item[2]
		var id := mi.mesh.get_instance_id()
		# Test in millimetres. In metres the triangle solver treats anything
		# under about 5 square millimetres as parallel to the ray, so a tap
		# passed straight through finely modelled parts such as turbo wheels.
		var flex:=mi.mesh is ArrayMesh and mi.get_blend_shape_count()>0
		var mesh:TriangleMesh
		if flex:
			mesh=FlexSurface.shape(mi)
		elif not triangles.has(id):
			if triangles.size()>=72: triangles.clear()
			var skin := mi.mesh.get_faces()
			if not skin.is_empty():
				mesh=TriangleMesh.new()
				mesh.create_from_faces(FlexSurface.SCALE*skin)
			triangles[id]=mesh
		else:
			mesh=triangles[id]
		if not mesh: continue
		var hit := mesh.intersect_ray((inv*origin)*FlexSurface.MM,(inv.basis*dir).normalized())
		if hit.is_empty(): continue
		var point: Vector3 = hit.position/FlexSurface.MM
		var world := mi.global_transform*point
		if model._cutaway and world.z < 0 and mi.has_meta("opaque_mat") and mi.get_meta("opaque_mat").get_shader_parameter("cuttable"): continue
		var d := world.distance_squared_to(origin)+(1e4 if mi.has_meta("ghost") else 0.)
		if d<best:
			best = d
			chosen = mi
			local_point = point
			_face=hit.face_index if flex else -1

# A small touch allowance compensates for projected bolt heads being
# narrower than a fingertip. Verify visibility with the normal mesh picker
# before accepting a snapped hit, including when the pan is upside down.
func _nearest_fastener(at: Vector2) -> MeshInstance3D:
	var nearest: MeshInstance3D
	var limit := clampf(size.y*.037,19.0,38.0)
	for mi: MeshInstance3D in _bolt_heads:
		if not mi.is_visible_in_tree() or (mi.layers & cam.cull_mask)==0: continue
		for tip:Vector3 in _bolt_heads[mi]:
			var world := mi.global_transform*tip
			if cam.is_position_behind(world): continue
			var distance := at.distance_to(cam.unproject_position(world))
			if distance<limit:
				nearest=mi
				_near_tip=tip
				limit=distance
	return nearest

func _hardware_info() -> Dictionary:
	if not chosen or chosen not in _bolt_heads: return {}
	if chosen.has_meta("pan_bolt_title"):
		return {"title":chosen.get_meta("pan_bolt_title"),"detail":chosen.get_meta("pan_bolt_detail")}
	return Hardware.at_hit(chosen.name,local_point,_bolt_heads[chosen])

# The T850 turns vertices about off-centre axes in a common build frame.
# Its node origin can orbit even when the gear itself has not moved.
func _transaxle_travel() -> Vector3:
	var travel: Vector3 = chosen.get_meta("framing_offset",Vector3.ZERO)
	if model.spread: travel += model.spread.offset_for(chosen)
	# Preserve live sleeve and clutch travel along the shafts.
	if chosen.name!=&"T850VSSpinion": travel.x=chosen.position.x
	return travel


func _capture_pin() -> void:
	var parent := chosen.get_parent_node_3d()
	var id := String(chosen.name)
	_pin_frame = PinFrame.SURFACE
	_flex_pin=FlexSurface.pin(chosen,_face,local_point) if _face>=0 else PackedVector3Array()
	if parent.has_meta("spin_pivot"):
		_pin_frame = PinFrame.PIVOT
		_tap_basis = parent.basis
	elif chosen.has_meta("spin_shaft") or chosen.has_meta("fan_center") or chosen.has_meta("axle_side") or id in ["OilPumpInner","OilPumpOuter"]:
		_pin_frame = PinFrame.SHAFT
		_tap_offset = chosen.basis*(local_point-Vector3(chosen.get_meta("fan_center",Vector3.ZERO)))
	elif (chosen.get_meta("section","") in ["gears","quaife"]
			or id in ["T850VSSpinion","ClutchReleaseBearing"]
			or id.begins_with("ClutchCover") or id.begins_with("ClutchDisc")):
		_pin_frame = PinFrame.TRANSAXLE
		_tap_offset = chosen.transform*local_point-_transaxle_travel()


func _pin_world() -> Vector3:
	var parent := chosen.get_parent_node_3d()
	match _pin_frame:
		PinFrame.PIVOT:
			return parent.get_parent_node_3d().to_global(parent.position+_tap_basis*(chosen.transform*local_point))
		PinFrame.SHAFT:
			return parent.to_global(chosen.position+chosen.basis*Vector3(chosen.get_meta("fan_center",Vector3.ZERO))+_tap_offset)
		PinFrame.TRANSAXLE:
			return parent.to_global(_transaxle_travel()+_tap_offset)
	if not _flex_pin.is_empty(): return chosen.to_global(FlexSurface.follow(chosen,_flex_pin))
	return chosen.to_global(local_point)


## Meter card open over the engine, see meter_card.gd.
var meter: Control
const LoomMap := preload("res://scripts/circuits/loom_map.gd")


## A wire is thinner than a finger. Try the touched spot, then two rings around
## it, and take the first thing the meter can use.
func _pick_circuit(at: Vector2) -> void:
	for ring in [0.,9.,18.]:
		for i in (1 if ring==0. else 8):
			_hit_test(at+Vector2.from_angle(i*TAU/8.)*ring*unit)
			if not chosen: continue
			var title := String(chosen.name)
			# Boxes in a view of their own keep their mesh coordinates.
			var spot := local_point*1000
			if model._exploded<.001 and cam.inspection.is_empty(): spot = model.get_node("Factory").to_local(chosen.to_global(local_point))*1000
			if meter.touch(LoomMap.identify(title,spot)):
				chosen = null
				_refresh()
				return
	chosen = null
	_refresh()


func pick(at: Vector2) -> void:
	if not is_instance_valid(model): return
	if meter and meter.open:
		_pick_circuit(at)
		return
	chosen = null
	caption = []
	number = ""
	_hardware_selected=false
	var near := _nearest_fastener(at)
	if not labels and not _detail_labels and not _pan_focus and not near and not _fastener_bounds_hit(at):
		_refresh()
		return
	_hit_test(at)
	var spec:=_hardware_info()
	if near and spec.is_empty():
		var original := chosen
		var face:=_face
		var point := local_point
		_hit_test(cam.unproject_position(near.global_transform*_near_tip))
		if chosen!=near:
			chosen=original
			_face=face
			local_point=point
		else:
			spec=_hardware_info()
	if chosen: _capture_pin()
	if not spec.is_empty():
		cam.tapped_mesh = chosen
		caption = [spec.title,_with_number(spec.detail)]
		_hardware_selected=true
		_refresh()
		return
	if not labels and not _detail_labels and not _pan_focus:
		chosen = null
		_refresh()
		return
	if chosen:
		cam.tapped_mesh=chosen
		_refresh()
		_describe()


## Point under the finger in the frame that the part was drawn in, mm. The
## boxes on the body are laid out level and then moved to their place.
func _laid_out() -> Vector3:
	return CarFit.frame_of(String(chosen.name)).affine_inverse()*(local_point*1000)


## Factory name, note and part number of the chosen piece.
func _describe() -> void:
	number = Catalog.line(chosen.name,chosen.get_parent().name)
	var title := String(chosen.name)
	var pivot := String(chosen.get_parent().name)
	if title.begins_with("TIntermediateGear") or title.begins_with("TInputGear"):
		title = title.trim_prefix("T")
	if pivot in WHEEL_NAMES and title.begins_with("@") and not (pivot=="ac" and chosen.get_index()==1):
		caption = [WHEEL_NAMES[pivot],""]
		return
	if pivot=="ac" and chosen.get_index()==1:
		caption = ["A/C clutch plate",""]
		return
	if title.begins_with("LeftAxle") or title.begins_with("RightAxle"):
		var left := title.begins_with("LeftAxle")
		var key := title.trim_prefix("LeftAxle" if left else "RightAxle")
		if key=="InnerStub":
			caption = ["Left · Differential stub","Splines into the left Quaife side gear."] if left else [
				"Right · Tripod socket","Fits over the passenger-side intermediate shaft."]
			return
		if AXLE_LABELS.has(key):
			caption = [("Left · " if left else "Right · ")+AXLE_LABELS[key][0],AXLE_LABELS[key][1]]
			return
	if title not in LABELS and not PartName.EXACT.has(title) and pivot in LABELS: title=pivot
	if title=="PowerDistributionCenterLid" and cam.inspection=="PDCLid":
		caption=PDC.identify_lid(_laid_out())
		return
	if title.begins_with("PowerDistributionCenterFuse") or title in ["PowerDistributionCenterRelays","PowerDistributionCenterAmps","PowerDistributionCenterSockets","PowerDistributionCenterContacts"]:
		caption = PDC.identify(_laid_out())
		return
	if title in ["PCMReceptacles","PCMContacts","PCMPlugs","PCMLocks","PCMSeals"] or title.begins_with("PCMConnectorC"):
		var bank := PCM.bank_at(_laid_out())
		caption = ["PCM C%d · %s" % [bank+1,["Black","Gray","White","Green"][bank]],"Blank position on the five-speed unit." if bank==3 else "38-way engine controller connection"]
		return
	# An unnamed piece belongs to the assembly that holds it.
	if title.begins_with("@"): title=pivot
	caption = [PartName.readable(title),""]
	# Use the most specific match. A shaft nut must not inherit the
	# shaft label just because that entry appears earlier.
	var matched:=0
	for prefix:String in LABELS:
		if prefix.length()>matched and title.begins_with(prefix):
			caption=LABELS[prefix]
			matched=prefix.length()
	# A factory name of its own comes before the label of a whole group.
	if matched<title.length() and PartName.EXACT.has(title): caption=[PartName.EXACT[title],""]

func _fastener_bounds_hit(at: Vector2) -> bool:
	# At high magnification the user can tap the thread well away
	# from the head. Skip the full scene query on unrelated taps.
	var origin := cam.project_ray_origin(at)
	var ray := cam.project_ray_normal(at)
	for mi: MeshInstance3D in _bolt_heads:
		if not mi.is_visible_in_tree() or (mi.layers & cam.cull_mask)==0: continue
		var inv := mi.global_transform.affine_inverse()
		if mi.get_aabb().intersects_ray(inv*origin,inv.basis*ray)!=null: return true
	return false

func _draw() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(model): return
	var mid := frame.get_center().x
	var step := 38.*_text_scale()
	var y := frame.position.y+step*.5
	var show_paths: bool = model._exploded == 0 and cam.inspection.is_empty()
	if not enabled.is_empty() and not show_paths:
		_badge(Vector2(mid,y),"Flow paused · return to assembled view",Color.WHITE)
	elif show_paths:
		for key in enabled:
			for curve in paths[key]: _route(curve,COLORS[key])
			_badge(Vector2(mid,y),Routes.caption(sim,key),COLORS[key])
			y+=step
		if not enabled.is_empty(): _badge(Vector2(mid,y),"Schematic paths · arrow speed is relative",Color.WHITE)
	if not labels and not _detail_labels and not _pan_focus and not is_instance_valid(chosen): return
	if not is_instance_valid(chosen) or not chosen.is_visible_in_tree() or (chosen.layers & cam.cull_mask)==0:
		if _pan_focus:
			_badge(Vector2(mid,frame.end.y-step*.5),InputProfile.say("Tap a bolt for its size"),Color.WHITE)
		elif labels:
			_badge(Vector2(mid,frame.end.y-step*.5),InputProfile.say("Tap a part to identify it"),Color.WHITE)
		return
	var pos := _pin_world()
	if cam.is_position_behind(pos): return
	var pt := cam.unproject_position(pos)
	if not get_rect().has_point(pt): return
	var c := Color("#ffb653")
	if _hardware_selected:
		_fastener_badge(pt,c)
		return
	var reach := frame.size.x*.19
	var rows := 1+int(caption[1]!="")+int(number!="")
	var anchor := Vector2(clampf(pt.x,mid-reach,mid+reach),clampf(pt.y-(48+30*rows)*_text_scale(),y+step*.6,maxf(y+step*.6,frame.end.y-step*(rows-.4))))
	draw_line(pt,anchor,Color.BLACK,6,true)
	draw_line(pt,anchor,c,3,true)
	draw_circle(pt,11,Color("#101824"))
	draw_arc(pt,10,0,TAU,32,c,3,true)
	draw_circle(pt,4,c)
	_badge(anchor,caption[0],c)
	if caption[1]!="": _badge(anchor+Vector2(0,step*.97),InputProfile.say(caption[1]),Color.WHITE)
	if number!="": _badge(anchor+Vector2(0,step*.97*(rows-1)),number,Color("#9fd3ff"))


## Most fasteners list their number with the size. Add it where it is missing.
func _with_number(detail: String) -> String:
	if RegEx.create_from_string("\\b(J?\\d{7}|\\d{8})").search(detail): return detail
	var row := Catalog.line(chosen.name,chosen.get_parent().name)
	return detail if row=="" else (detail+" • "+row if detail else row)


func _fastener_badge(pt: Vector2, accent: Color) -> void:
	# Keep full-size dimensions on screen even when notes wrap. Place
	# the readout opposite the selected bolt and above the gauges.
	var font := ThemeDB.fallback_font
	var k := _text_scale()
	var big := roundi(30*k)
	var small := roundi(26*k)
	var limit := frame.size.x*.86
	var lines: Array[String] = []
	var line := ""
	var width := font.get_string_size(caption[0],HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
	for word in String(caption[1]).split(" ",false):
		var next := word if line.is_empty() else line+" "+word
		var w := font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x
		if w>limit and not line.is_empty():
			lines.append(line)
			line=word
		else:
			width=maxf(width,w)
			line=next
	if not line.is_empty(): lines.append(line)
	var height := (58.0+lines.size()*34)*k
	var top := frame.end.y-height if pt.y<frame.get_center().y else frame.position.y
	var box := Rect2(frame.get_center().x-width*.5-22*k,top,width+44*k,height)
	var target := Vector2(clampf(pt.x,box.position.x+16,box.end.x-16),box.position.y if pt.y<top else box.end.y)
	draw_line(pt,target,Color.BLACK,6,true)
	draw_line(pt,target,accent,3,true)
	draw_circle(pt,13,Color("#101824"))
	draw_arc(pt,12,0,TAU,32,accent,3,true)
	draw_circle(pt,4,accent)
	draw_rect(box,Color(.025,.045,.075,.96))
	draw_rect(box,accent,false,2)
	var baseline := box.position+Vector2(22,38)*k
	draw_string(font,baseline,caption[0],HORIZONTAL_ALIGNMENT_CENTER,width,big,accent)
	for text in lines:
		baseline.y+=34*k
		draw_string(font,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,width,small,Color.WHITE)


## Captions were drawn for a 24 px badge. Phones pass canvas units per dp,
## which makes the smallest badge 14 dp.
func _text_scale() -> float:
	return unit*14./24. if InputProfile.touch() else unit

func _badge(center:Vector2, message:String, color:Color) -> void:
	var f := ThemeDB.fallback_font
	var k := _text_scale()
	var fs := roundi(24*k)
	while fs>roundi(16*k) and f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>frame.size.x-24*k: fs-=1
	var width := f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var x := clampf(center.x,frame.position.x+width*.5+12*k,maxf(frame.position.x+width*.5+12*k,frame.end.x-width*.5-12*k))-width*.5
	draw_rect(Rect2(x-11*k,center.y-18*k,width+22*k,36*k),Color(.025,.045,.075,.95))
	draw_string(f,Vector2(x,center.y+fs*.34),message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _route(curve:Curve3D,color:Color) -> void:
	var points := PackedVector2Array()
	for p in curve.get_baked_points():
		var pos := model.to_global(p)
		if cam.is_position_behind(pos): return
		points.append(cam.unproject_position(pos))
	if points.size()<2: return
	var rate:=Routes.rate(sim,curve.get_meta("channel"))
	var active:=absf(rate)>=.0005
	draw_polyline(points,Color(0,0,0,.7),7,true)
	draw_polyline(points,Color(color,.75 if active else .27),3,true)
	if not active: return
	# Space arrows in screen pixels so foreshortened bends stay legible.
	var span:=0.
	for i in range(1,points.size()):
		span+=points[i].distance_to(points[i-1])
		if span>=100.: break
	if span<4.: return
	# Preserve one directional cue on a short projected branch.
	var step:=minf(span,100.)
	var remaining := float(_phase.get(curve,0.))*step*.01
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var length := a.distance_to(b)
		if length < .001: continue
		var u := (b-a)/length
		var side := u.orthogonal()*8
		while remaining < length:
			var tip := a+u*remaining
			var dir:=u*minf(10.,maxf(5.,a.distance_to(points[-1])*.25))*signf(rate)
			draw_colored_polygon(PackedVector2Array([tip+dir,tip-dir+side,tip-dir-side]),color)
			remaining+=step
		remaining-=length
