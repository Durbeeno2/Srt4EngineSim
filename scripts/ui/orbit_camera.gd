## Drag to orbit, two fingers or right drag to pan. Pinch/wheel zooms
## about the gesture. Double tap or double click restores the whole engine.
class_name OrbitCamera
extends Camera3D

signal part_tapped(at: Vector2)
## Taps go to the meter card and do not zoom.
var metering := false
# The guide may resolve a small fastener more precisely than its
# projected bounding box. Use that same mesh for exploded-view zoom.
var tapped_mesh: MeshInstance3D

const TARGET := Vector3(0, 0.2, 0)
const DIST_MIN := 0.07
const DIST_MAX := 4.0
const DETAIL_MAX := 10.0
const DIST_START := 1.6
const YAW_START := 35.0
const PITCH_START := 22.0
const PITCH_MIN := -87.0
const PITCH_MAX := 87.0
const MOUSE_ORBIT_SPEED := 0.006
# Include the fully separated cover, pan, belt and charge pipes.
const PAN_MIN := Vector3(-0.75, -1.02, -0.97)
const PAN_MAX := Vector3(0.75, 1.20, 0.97)

# Shared temporary inspection layer. Original group visibility and cylinder
# filtering remain in effect. Clear the bit whenever the selection changes.
const CONTEXT_VIEWS := ["OilCooler","GeneratorBracket","OilPan","Intercooler"]
const DETAIL_LAYER := 1 << 2
const WATER_DETAILS := ["WaterPump","WaterSpindle","WaterImpeller","WaterFlange"]
const AIR_DETAILS := ["Airbox","Solenoids","TIPSensor","VacuumLines","PCVHose","PurgeTee","PurgeValve","ChargeInsert"]
const AXLE_DETAILS := ["FrontDrive","IntermediateDrive","CarrierView","LeftAxleView","RightAxleView","InnerCV","OuterCV","TripodOpen","RzeppaOpen"]
const TRANS_DETAILS := ["TForkPort","TForkOpen","TFill","TDrain","TSpeed","TBackUp","T850","Starter","FlywheelCover","StarterFit","TInside","TBell","TBare","TExterior","TTop","TEnd","TPair","TInputView","TOutputView","TSelector","TCase","GearTrain","Synchros","TReverseView","Quaife","QuaifeCore","ShiftTower","ShiftForks","TClutch","TRelease","THydraulics","TSlave"]
const MOUNT_DETAILS := ["EngineMounts","TransMounts","UpperStrut","LowerStrut"]
const STEERING_DETAILS := ["PSPump","PSLines","PSCooler","HotMounts"]
const CLIMATE_DETAILS := ["ACLines","ACLoop","ACSystem","ACDrier","ACFront","ACRear"]
const SERVICE_PARTS := {
	"UpstreamO2":["UpstreamO2"], "DownstreamO2":["DownstreamO2"],
	"KnockSensor":["KnockSensor"], "OilPressureSwitch":["OilPressureSwitch"],
	"Recovery":["recovery","ThermostatNeck","ThermostatOutletBolts","RadiatorCap","RadiatorCapRivet","RadiatorCapSeals"], "Controller":["PCM"], "PowerCenter":["PowerDistributionCenter"],
	"OpenPDC":["PowerDistributionCenter"], "PDCLid":["PowerDistributionCenterLid"], "PCMFace":["PCM"],
	"BatteryPack":["Battery"], "EngineLoom":EngineModel.Wiring.ENGINE_LOOM, "TransLoom":EngineModel.Wiring.TRANS_LOOM,
	"MainCables":EngineModel.Wiring.MAIN_CABLES,
	"Electrical":["wiring"]
}
const LINE_DETAILS := ["UpstreamO2","DownstreamO2","KnockSensor","OilPressureSwitch","Recovery","Controller","PCMFace","PowerCenter","OpenPDC","PDCLid","BatteryPack","EngineLoom","TransLoom","MainCables","Electrical","CoolingStack","CoolingModule","RadCore","RadFans","RadHoses","HeaterLoop","HeaterPack","FuelLine","FuelUnion"]
const LAB_DETAILS := ["CoilPack","Thermostat","Turbo","TurboCartridge","TurboRotor","TurboJournals",
	"TurboThrust","TurboOil","TurboWater","Wastegate","Crankshaft","OutletStay","ConverterPipe"]
const DETAILS := LAB_DETAILS+ AXLE_DETAILS+LINE_DETAILS+CLIMATE_DETAILS+STEERING_DETAILS+MOUNT_DETAILS+TRANS_DETAILS+WATER_DETAILS+AIR_DETAILS+["Alternator","ACCompressor","OilPump","OilRotors","OilRelief","OilChamber","OilCoolerCore","CoolerLines","OilFilter","DipstickHandle","DipstickTube","DipstickRange","CoverPCV",
	"OilCap","PowerSteeringCap","FuelRail","MAPSensor","PistonSet","BeltDrive","CrankSensor","CamSensor","ThrottleBody","ThrottlePlugs",
	"IntakeManifold","ExhaustManifold","PanBolts"]
var _water_model: EngineModel
var _moving_group: Node3D

var _piston_x := 0.0

signal inspection_changed(part: String)
signal spread_hint(message: String)
var _tap_origin := Vector2.INF
var _detail_zoom := false
var _saved_target := Vector3.ZERO
var _saved_distance := 0.0
var _saved_angles := Vector2.ZERO
var inspection := ""
var _anchors: Array[MeshInstance3D] = []
var _centre := Vector3.ZERO
var _normal_layers: int
var _fit_distance := 1.0
var _fit_pitch := 0.0
var _fit_yaw := 0.0
var _inspected_model: EngineModel
var _whole: EngineModel
var _full_meshes: Array[Node]
var _full_distance := DIST_START
var _full_centre := TARGET
var _view_box := AABB()
var _rest_distance := 0.0
var _rest_center := Vector3.ZERO
var _bias := Vector3.ZERO
# Panels, pedals and dials leave part of the view clear. Parts are sized to
# that part and centred in it. These are the share of the view a part may
# fill, the lift above the middle and the shift beside it.
var _room := Vector2(.62,.62)
var _lift := .13
var _aside := 0.0
var _wanted := Vector4.ZERO
var _view := Vector2.ZERO
var _roomy: Tween
var pan_mode := false
const DOUBLE_TAP_S := 0.3
const DOUBLE_TAP_PX := 48.0

var yaw_deg := YAW_START
var pitch_deg := PITCH_START
var _tray_tilt := 0.0
var dist := DIST_START
var _target := TARGET

var _touches := {}                # touch index -> last position (Vector2)
var _last_tap_us := -1000000
var _last_tap_pos := Vector2.ZERO
var _pan_return_fov := 0.0


func _ready() -> void:
	_normal_layers = cull_mask
	near = 0.003
	far = 16.0
	fov = 38.0          # tighter than the default 75 so the engine fills the view at 1.6 m
	_reset()


func _clear_anchors() -> void:
	if _pan_return_fov>0:
		fov = _pan_return_fov
		_pan_return_fov = 0.0
	_detail_zoom = false
	_tap_origin = Vector2.INF
	spread_hint.emit("")
	if is_instance_valid(_inspected_model): _inspected_model.clear_spread()
	_inspected_model = null
	if is_instance_valid(_water_model):
		_water_model.set_water_detail(false)
	_water_model = null
	if inspection in DETAILS or inspection in CONTEXT_VIEWS:
		for m in _anchors:
			if is_instance_valid(m): m.layers &= ~DETAIL_LAYER
	_anchors.clear()
	_moving_group = null


func inspect(model: EngineModel, part: String) -> void:
	if part == "":
		_reset()
		return
	_clear_anchors()
	var names := [part]
	match part:
		"Thermostat":
			names=["ThermostatHousing","ThermostatFasteners","ThermostatGasket","ThermostatSensor",
				"ThermostatSwitch","ThermostatNeck","ThermostatValve","ThermostatPoppet","ThermostatSeal","ThermostatOutletBolts"]
			yaw_deg=145
			pitch_deg=28
		"CoilPack":
			names=["CoilPack","PlugWires","PlugBoots"]
			yaw_deg=135
			pitch_deg=38
		"TurboJournals":
			names=["TurboHotClip","TurboHotBearing","TurboColdBearing","TurboColdClip"]
			yaw_deg=-29
			pitch_deg=20
		"TurboThrust":
			names=["TurboThrustSpacer","TurboThrustBearing","TurboOilDeflector","TurboThrustCollar",
				"TurboCompressorSeal","TurboPlateOSeal","TurboSealPlate","TurboPlateClip","TurboCoverOSeal"]
			yaw_deg=31
			pitch_deg=14
		"Turbo","TurboCartridge","TurboRotor","TurboOil","TurboWater":
			names.clear()
			for piece in model.get_node("Factory/turbo").get_children():
				var key:=String(piece.name)
				var centre:=key in ["CHRA","TurbineWheel","CompressorWheel"] or piece.has_meta("chra_internal")
				var oil:bool=piece.get_meta("turbo_circuit","")=="oil"
				var water:bool=piece.get_meta("turbo_circuit","")=="water"
				match part:
					"TurboCartridge": if not centre: continue
					"TurboRotor":
						if not (piece.has_meta("chra_internal") or key in ["CompressorWheel","TurbineWheel"]): continue
					"TurboOil": if not oil and key!="CHRA": continue
					"TurboWater": if not water and key!="CHRA": continue
				names.append(key)
			if part=="Turbo": names.append("TurbineClamp")
			yaw_deg=26 if part=="Turbo" else -18
			pitch_deg=16
		"Wastegate":
			names=["ExhaustManifold","WastegateActuator","WastegateRod","WastegateLever","WastegateFlapper"]
			yaw_deg=12
			pitch_deg=21
		"Crankshaft":
			names=["Crankshaft","CrankTarget"]
			yaw_deg=25
			pitch_deg=22
		"OutletStay","ConverterPipe":
			names=["O2Housing","OutletGasket"]+TurboParts.OUTLET_KEYS
			if part=="OutletStay":
				names.append_array(["ElbowSupport","ElbowSupportUpper","ElbowSupportUpperNut","TurboSupport","TurboSupportLower","TurboSupportLowerNut"])
			else:
				names.append_array(["Downpipe","UpstreamO2","DownstreamO2"])
			yaw_deg=29 if part=="OutletStay" else 58
			pitch_deg=5 if part=="OutletStay" else 17
		"Shafts":
			names = ["BalanceShaftLeft","BalanceShaftRight"]
			yaw_deg = 9
			pitch_deg = 30
		"CrankSensor":
			names = ["CrankSensor","CrankSensorBolt","CrankSensorSeal","CrankSensorPins","CrankTarget"]
			yaw_deg = 123
			pitch_deg = 14
		"OilCap", "PowerSteeringCap":
			names = [part,part+"Badge"]
			yaw_deg = 90 if part == "OilCap" else 165
			pitch_deg = 63 if part == "OilCap" else 74
		"CamSensor":
			names = ["CamSensor","CamSensorBolts","CamSensorPins","CamSensorGasket",
				"CamTarget","CamTargetScrew"]
			yaw_deg = -66
			pitch_deg = -19
		"IntakeManifold":
			names = ["IntakeManifold","IntakeSupport","IntakeSupportBolt","IntakeManifoldBolts","IntakeManifoldGasket","PCVNipple"]
			yaw_deg = 153
			pitch_deg = 31
		"ExhaustManifold":
			names = ["ExhaustManifold","ExhaustManifoldGasket","ExhaustJointHardware","WastegateLever","WastegateFlapper",
				"TurboSupport","TurboSupportUpper","TurboSupportLower","TurboSupportUpperNut","TurboSupportLowerNut"]
			yaw_deg = 38
			pitch_deg = 24
		"ThrottleBody":
			names = ["ThrottleAdapterRing","ThrottleSpacer","ThrottleGaskets","ThrottleBody",
				"ThrottleHardware","ThrottleSleeve","ThrottleSensors","ThrottlePlate","ThrottleReturn",
				"IdleAirMotor","IdleAirConnector","ThrottleTPSPlug","ThrottleIACPlug","ThrottleTPSPins","ThrottleCableBoot","ThrottleBranch"]
			yaw_deg = -76
			pitch_deg = -13
		"ThrottlePlugs":
			names = ["ThrottleBody","ThrottleSensors","ThrottleTPSPins","IdleAirMotor","IdleAirConnector","ThrottleTPSPlug","ThrottleIACPlug","ThrottleBranch"]
			yaw_deg = 103
			pitch_deg = 13
		"Airbox":
			names.clear()
			for piece in model.get_node("Factory/airbox").get_children(): names.append(piece.name)
			yaw_deg = 151
			pitch_deg = 31
		"TIPSensor":
			names = ["TIPSensor","TIPBracket","TIPPlug","TIPPlugLock","TIPContacts","TIPClips","TIPBoots","TIPLeads"]
			yaw_deg = 130
			pitch_deg = 36
		"PCVHose":
			names = ["CoverPCV","CoverPCVSeal","PCVHose","PCVClips","PCVNipple","CoverNipple","CrankcaseHoses","BreatherClip"]
			yaw_deg = 155
			pitch_deg = 9
		"PurgeTee":
			names = ["ThrottleSpacer","SurgeReferenceBoot","PurgeReference","PurgeTee","PurgeChecks","PurgeCheckBand",
				"PurgeRetainer","VacuumEjector","EjectorFeed","EjectorReturn","PurgeTrunk","SurgeReference"]
			# Look down the two checked branches so the return leg and
			# the solenoid end of the blue tube do not obscure the tee.
			yaw_deg = 169
			pitch_deg = 76
		"PurgeValve":
			names = ["PurgeValve","PurgeBracket","PurgeContacts","PurgePlug","PurgeLock",
				"PurgeBoots","PurgeServicePort","PurgeServiceCap","PurgeTrunk","PurgeCanisterHose"]
			yaw_deg = -139
			pitch_deg = 13
		"ChargeInsert":
			names = ["ChargeInsert","ChargePressureTap","ChargeFerrules","IATSensor","IATGrommet",
				"IATPlug","IATSeals","IATLock","IATContacts","IATRetainer","IATTerminals","IATProbe",
				"TIPHoseElbow","TIPSupply"]
			yaw_deg = -123
			pitch_deg = 26
		"Solenoids","VacuumLines":
			names.clear()
			for node in model.get_node("Factory/solenoids").get_children():
				if part=="VacuumLines" or "Solenoid" in String(node.name): names.append(node.name)
			yaw_deg = 128 if part=="Solenoids" else 106
			pitch_deg = 41 if part=="Solenoids" else 44
		"MAPSensor":
			names = ["MAPSensor","MAPBolts","MAPPlug"]
			yaw_deg = 154
			pitch_deg = 27
		"CoolingStack":
			names=["Intercooler","IntercoolerFins","IntercoolerStuds","IntercoolerNuts","ACCondenser","ACCondenserFins","ACCondenserMounts"]
			for piece in model.get_node("Factory/radiator").get_children():
				if not piece.name.begins_with("UpperHose") and not piece.name.begins_with("LowerHose"): names.append(piece.name)
			yaw_deg=-52
			pitch_deg=17
		"CoolingModule","RadCore","RadFans","RadHoses":
			names.clear()
			for piece in model.get_node("Factory/radiator").get_children():
				var fan:bool=piece.name.begins_with("RadiatorFan")
				var hose:bool=piece.name.begins_with("UpperHose") or piece.name.begins_with("LowerHose")
				if part=="RadCore" and (fan or hose): continue
				if part=="RadFans" and not fan: continue
				if part=="RadHoses" and not hose: continue
				names.append(piece.name)
			if part=="RadHoses":
				names.append_array(["ThermostatHousing","ThermostatFasteners","ThermostatNeck","ThermostatOutletBolts","ThermostatSeal","WaterPumpInletTube","WaterPumpInletRetainer"])
			yaw_deg={"CoolingModule":-27,"RadCore":13,"RadFans":-10,"RadHoses":148}[part]
			pitch_deg={"CoolingModule":21,"RadCore":11,"RadFans":9,"RadHoses":24}[part]
		"HeaterLoop":
			names=["heater","HeaterSupplyTube","HeaterReturnTube","HeaterBracket","HeaterBolts","HeaterHoses","HeaterClamps"]
			yaw_deg=-56
			pitch_deg=26
		"HeaterPack":
			names=["HeaterCore","HeaterCoreFins","HeaterCoreTanks","HeaterCoreSeal","HeaterRetainer"]
			yaw_deg=147
			pitch_deg=18
		"FuelLine","FuelUnion":
			names=["fuel_line","FuelRail"]
			if part=="FuelLine":
				names.append_array(["FuelRailScrews","FuelInjectors","InjectorPlugs","InjectorClips"])
			yaw_deg=151 if part=="FuelLine" else 152
			pitch_deg=55 if part=="FuelLine" else 30
		"FuelRail":
			names = ["FuelRail","FuelRailScrews","FuelInjectors","InjectorPlugs","InjectorClips"]
			yaw_deg = 164
			pitch_deg = 25
			# With cylinder focus, let the operator orbit just one injector,
			# clip and connector. All restores the full feed rail.
			if model._focus>0:
				names.clear()
				for prefix in ["Injector","Clip","Plug","PlugLock","PlugPins","PlugBoot"]:
					names.append(prefix+str(model._focus))
				yaw_deg = -135
				pitch_deg = 18
		"PistonSet":
			var index := maxi(model._focus,1)
			names = ["Piston%d"%index,"Rod%d"%index,"PistonOilJet%d"%index,"PistonOilJetSeal%d"%index,"PistonOilJetScrew%d"%index]
			_moving_group = model.get_node("Factory/rotating")
			_piston_x = RotatingParts.cyl_x(index-1)*MeshKit.MM
			yaw_deg = -112
			pitch_deg = 12
		"Alternator","ACCompressor":
			var generator := part=="Alternator"
			if generator:
				names = ["GeneratorHousing","GeneratorDetail","GeneratorBolts","GeneratorBracket","GeneratorAdjuster",
					"GeneratorShield","GeneratorShieldScrews","AccessoryWindings","AccessoryLocks","alternator"]
			else:
				names = ["ac_compressor"]
			_moving_group = model.get_node("Factory/belt")
			if not generator: _moving_group = model.get_node("Factory/ac_compressor")
			yaw_deg = -58 if generator else 127
			pitch_deg = 20 if generator else 24
		"BeltDrive":
			names = ["belt","ac_compressor"]
			_moving_group = model.get_node("Factory/belt")
			yaw_deg = 99
			pitch_deg = 7
		"OilPump":
			names = ["OilPumpCover","OilPumpBolts","OilPumpPlate","OilPumpScrews",
				"OilPumpSockets","OilPumpSeal","OilPumpORing","OilPumpInner","OilPumpOuter",
				"OilPumpPlunger","OilPumpSpring","OilPumpPlug","OilPumpClip"]
			yaw_deg = -43
			pitch_deg = 16
		"OilChamber":
			# Open back view, leaving the eccentric seat visible behind the moving gears.
			names = ["OilPumpCover","OilPumpSeal","OilPumpORing","OilPumpInner","OilPumpOuter"]
			yaw_deg = -68
			pitch_deg = 9
		"OilRotors":
			names = ["OilPumpInner","OilPumpOuter"]
			yaw_deg = -73
			pitch_deg = 8
		"OilRelief":
			names = ["OilPumpPlunger","OilPumpSpring","OilPumpPlug","OilPumpClip"]
			yaw_deg = 35
			pitch_deg = -14
		"WaterPump","WaterSpindle","WaterImpeller","WaterFlange":
			_water_model = model
			model.set_water_detail(true)
			names = ["WaterPumpShaft","WaterPumpImpeller","WaterPumpSprocket",
				"WaterPumpBearing","WaterPumpPacking","WaterPumpSeat"]
			if part=="WaterPump":
				names.append_array(["WaterPump","WaterPumpBolts","WaterPumpGasket"])
			elif part=="WaterImpeller":
				names = ["WaterPumpImpeller"]
			elif part=="WaterFlange":
				names = ["WaterPump","WaterPumpGasket"]
			yaw_deg = -29 if part=="WaterSpindle" else -61
			pitch_deg = 15
		"DipstickHandle":
			names = [part,"DipstickLabel","DipstickBlade"]
			yaw_deg = 165
			pitch_deg = 38
		"DipstickTube":
			names = [part,"DipstickSeal"]
			yaw_deg = -122
			pitch_deg = 13
		"DipstickRange":
			names = [part,"DipstickBlade"]
			yaw_deg = 178
			pitch_deg = 0
		"CoverPCV":
			names = [part,"CoverPCVSeal"]
			yaw_deg = 148
			pitch_deg = 23
		"CoolerLines":
			names=["OilCooler","OilCoolerLand","OilCoolerFins","CoolerTubeStud","CoolerTubeNut","CoolerTubeScrew"]
			for mi in model.find_children("OilCooler*","MeshInstance3D",true,false):
				if mi.has_meta("cooler_line"): names.append(mi.name)
			yaw_deg=18
			pitch_deg=10
		"OilCoolerCore":
			names = ["OilCooler","OilCoolerLand","OilCoolerFins"]
			yaw_deg = -67
			pitch_deg = 13
		"OilFilter":
			names = [part,"OilFilterBase","OilFilterGasket","OilFilterPrint"]
			yaw_deg = 37
			pitch_deg = -15
		"OilCooler":
			names = ["OilCooler","OilFilterAdapter","OilAdapterGasket","OilAdapterBolts","OilFilter","OilCoolerBolt","OilCoolerSeal"]
			yaw_deg = 24
			pitch_deg = -14
		"OilPan","PanBolts":
			names = ["OilPan","OilPanGasket","OilPanPlugs","OilDrainPlug","OilDrainSeal"]
			for bolt in model.find_children("OilPanBolt*","MeshInstance3D",true,false):
				_anchors.append(bolt)
			# The underside makes the flange bolt heads accessible even
			# with the adjacent transmission and filter group installed.
			yaw_deg = 0 if part=="PanBolts" else 14
			pitch_deg = -87 if part=="PanBolts" else -37
			if part=="PanBolts":
				# A long lens keeps the deep sump from hiding the end bolts.
				_pan_return_fov = fov
				# Narrower screens need more perspective to see through the
				# collar ear openings at the two flywheel bolt positions.
				fov = 8.0 * clampf(1.85 / get_viewport().get_visible_rect().size.aspect(), 1.0, 2.0)
		"GeneratorBracket":
			names = ["GeneratorBracket","GeneratorAdjuster","GeneratorBolts","GeneratorShield","GeneratorShieldScrews"]
			yaw_deg = 24
			pitch_deg = -27
		"Intercooler":
			names = ["Intercooler","IntercoolerFins","IntercoolerStuds","IntercoolerNuts"]
			yaw_deg = 180
			pitch_deg = 16
	if part in CLIMATE_DETAILS:
		names.clear()
		yaw_deg=65
		pitch_deg=24
		match part:
			"ACLines","ACLoop","ACSystem":
				names.append("ac_lines")
				if part!="ACLines": names.append("ac_compressor")
				if part=="ACSystem": names.append("ac_cores")
			"ACDrier":
				names=["ACReceiver","ACReceiverGrommet","ACServiceCaps","ACRearPair","ACLineFoam","ACLiquidTube","ACLiquidHose","ACSuctionTube","ACSuctionHose"]
				yaw_deg=137
				pitch_deg=31
			"ACFront":
				names=["ACCondenser","ACCondenserFins","ACCondenserMounts"]
				yaw_deg=24
				pitch_deg=14
			"ACRear":
				names=["ACEvaporator","ACEvaporatorFins","ACEvaporatorSeal","ACEvaporatorTray","ACExpansionValve","ACLowSwitch","ACLowSocket","ACDrainElbow"]
				yaw_deg=153
				pitch_deg=18
	if part in STEERING_DETAILS:
		names.clear()
		yaw_deg = 154
		pitch_deg = -28
		if part=="PSPump":
			names = ["ps_pump","PowerSteeringSupport","PowerSteeringPump","PowerSteeringReservoir","PowerSteeringHardware",
				"PowerSteeringCap","PowerSteeringCapBadge","PSPressureTube","PSLineFittings",
				"PSReturnHose","PSPressureHose","PSLineRetainer","PSHoseTies","PSRetainerBolt"]
			yaw_deg=203
			pitch_deg=-16
		elif part=="HotMounts":
			names = ["ChargePipes","HotPipeTabs","HotPipeMark","HotPipeNuts","PSPressureLine","PSReturnLine","PSRoutingClamps",
				"PSClampInserts","T850StructuralCollar","T850CollarStuds"]
			yaw_deg=16
			pitch_deg=-74
		else:
			for piece in model.get_node("Factory/belt").get_children():
				var id := String(piece.name)
				if id.begins_with("PSCooler") or (part=="PSLines" and id.begins_with("PS")):
					names.append(id)
			if part=="PSCooler":
				yaw_deg=34
				pitch_deg=-23
			else:
				yaw_deg=116
				pitch_deg=-25
	if part in MOUNT_DETAILS:
		yaw_deg=126 if part!="TransMounts" else -118
		pitch_deg=26
		names.clear()
		var group := "trans_mount" if part=="TransMounts" else "engine_mount"
		for piece in model.get_node("Factory/"+group).get_children():
			if part=="UpperStrut" and not piece.name.begins_with("EngineMountUpper"): continue
			if part=="LowerStrut" and not piece.name.begins_with("EngineMountLower"): continue
			names.append(piece.name)
	if part in AXLE_DETAILS:
		names.clear()
		# Look from the exhaust side. Vehicle left appears at screen left.
		yaw_deg = 9
		pitch_deg = 13
		if part=="FrontDrive":
			for piece in model.get_node("Factory/transmission").get_children():
				if piece.get_meta("section")=="quaife": names.append(piece.name)
		if part=="CarrierView": yaw_deg=55
		if part in ["InnerCV","OuterCV"]: yaw_deg=-30 if part=="InnerCV" else 35
		if part in ["TripodOpen","RzeppaOpen"]:
			yaw_deg=-70 if part=="TripodOpen" else 71
			pitch_deg=9
		for piece in model.get_node("Factory/axles").get_children():
			var id := String(piece.name)
			match part:
				"IntermediateDrive":
					if not id.begins_with("Intermediate") and not id.begins_with("Carrier"): continue
				"CarrierView":
					if not id.begins_with("Carrier") and not id.begins_with("Intermediate"): continue
				"LeftAxleView":
					if not id.begins_with("LeftAxle"): continue
				"RightAxleView":
					if not id.begins_with("RightAxle"): continue
				"InnerCV":
					if not id.begins_with("LeftAxleInner"): continue
				"OuterCV":
					if not id.begins_with("LeftAxleOuter"): continue
				"TripodOpen":
					if id not in ["LeftAxleInnerCup","LeftAxleInnerSpider","LeftAxleInnerRollers"]: continue
				"RzeppaOpen":
					if id not in ["LeftAxleOuterBell","LeftAxleOuterStar","LeftAxleOuterCage","LeftAxleOuterBalls","LeftAxleOuterToneRing"]: continue
			names.append(id)
	if part in TRANS_DETAILS:
		yaw_deg = -134 if part in ["T850","TCase","ShiftTower","TSlave"] else -155
		pitch_deg = 24
		if part=="T850": yaw_deg=-36
		if part == "TReverseView": yaw_deg = -103

		if part=="Starter":
			# Look into the open side of the drive nose and parked pinion.
			yaw_deg=-36
			pitch_deg=-12
		if part=="FlywheelCover":
			yaw_deg=66
			pitch_deg=-15
		if part=="StarterFit":
			yaw_deg=138
			pitch_deg=9
		if part=="TBell":
			yaw_deg=103
			pitch_deg=6
		if part=="TBare":
			yaw_deg=78
			pitch_deg=36
		if part=="TExterior":
			yaw_deg=-160
			pitch_deg=46
		if part=="TTop":
			yaw_deg=-99
			pitch_deg=46
		if part=="TCase":
			yaw_deg=128
			pitch_deg=26
		if part in ["TForkPort","TForkOpen"]:
			yaw_deg=180
			pitch_deg=-21.65
		if part=="TFill":
			yaw_deg=-144
			pitch_deg=-15
		if part=="TDrain":
			yaw_deg=-155
			pitch_deg=-71
		if part=="TBackUp":
			yaw_deg=-80
			pitch_deg=30
		if part=="TSpeed":
			yaw_deg=38
			pitch_deg=31
		if part=="TEnd":
			yaw_deg=-90
			pitch_deg=3
		if part=="TPair":
			yaw_deg=180
			pitch_deg=0
		if part in ["TInputView","TOutputView"]:
			yaw_deg=-157
			pitch_deg=16
		if part=="TSelector":
			yaw_deg=-160
			pitch_deg=19
		names.clear()
		if part in ["T850","StarterFit","FlywheelCover"]:
			names.append_array(["T850StructuralCollar","T850CollarStuds"])
		for piece in model.get_node("Factory/transmission").get_children():
			var section: String = piece.get_meta("section")
			var id := String(piece.name)
			var fork := id.begins_with("Fork") or id.begins_with("Shoes") or id.begins_with("Needles") or id.begins_with("RailClip") or id.begins_with("ShiftRail")
			var clutch := id.begins_with("ClutchCover") or id.begins_with("ClutchDisc")
			var release := id.begins_with("ClutchRelease")
			match part:
				"Starter": if section!="starter": continue
				"FlywheelCover": if section!="shield": continue
				"StarterFit":
					if section not in ["starter","shield"] and not id.begins_with("T850Bell"): continue
				"TForkPort","TForkOpen":
					if id=="T850ForkPlug":
						if part=="TForkOpen": continue
					elif not release and not id.begins_with("ClutchSlave") and id not in ["T850Bellhousing","T850Case"]: continue
				"TFill":
					if id not in ["T850FillPlug","T850EndHousing","T850SplitFace","T850Case","T850CoverBolts","T850EndPlate","T850EndBolts"]: continue
				"TBackUp":
					if not id.begins_with("T850Reverse") and id not in ["T850Case","T850EndHousing","T850CoverBolts","T850EndPlate"]: continue
				"TDrain":
					if id not in ["T850DrainPlug","T850DrainSealant","T850Case","T850DiffCradle","T850DiffCover","T850DiffBolts"]: continue
				"TSpeed":
					if not id.begins_with("T850VSS") and id not in ["T850Bellhousing","T850Extension","T850ExtensionSeal","T850CradleSeal","T850DiffCradle","T850DiffCover","T850DiffBolts"]: continue
				"TInside": if section not in ["gears","shift","quaife"] or id.begins_with("ShiftCable"): continue
				"TCase","TExterior","TTop":
					# External takeoff views include the seven-bolt tower, with
					# the chassis cables and master side disconnected.
					var tower := section=="shift" and not fork and not id.begins_with("ShiftCable") and not id.begins_with("ShiftLinks")
					var slave := id.begins_with("ClutchSlave") or id in ["ClutchHydraulicLine","ClutchHydraulicCoupling","ClutchHydraulicClip"]
					if id=="T850BellFasteners": continue
					if section!="case" and not tower and not (part=="TExterior" and slave): continue
				"TBell":
					if not release and not id.begins_with("TInputFrontBearing") and not id.begins_with("T850VSS") and not (id.begins_with("T850Bell") and id!="T850BellFasteners") and id not in ["T850DiffCradle","T850Extension","T850ExtensionSeal","T850CradleSeal","ClutchSlavePushrod","ClutchSlaveBoot"]: continue
				"TBare":
					if id=="T850BellFasteners" or (section not in ["case","shift"] and id!="TInputShaft" and not id.begins_with("TInputFrontBearing")): continue
				"TEnd":
					if section!="gears" and not fork and id not in ["T850Case","T850SplitFace","T850Bellhousing","T850DiffCover","T850DiffCradle","T850ExtensionSeal","T850CradleSeal","T850Extension","ShiftPlate","ShiftPlateBolts"]: continue
				"TPair":
					if section!="gears" or id.begins_with("TReverseIdler") or "FrontBearing" in id: continue
				"TInputView":
					if not id.begins_with("TInput") and not id.begins_with("TSync34"): continue
				"TOutputView":
					if not id.begins_with("TIntermediate") and not id.begins_with("TSync12") and not id.begins_with("TSync5R"): continue
				"TSelector": if not (fork or id.begins_with("ShiftLinks") or id.begins_with("TSync") or id=="SelectorFinger"): continue
				"GearTrain": if section != "gears": continue
				"Synchros": if not id.begins_with("TSync"): continue
				"TReverseView": if section != "gears" or not ("Reverse" in id or id.begins_with("TSync5R")): continue
				"Quaife": if section != "quaife": continue
				"QuaifeCore": if section != "quaife" or not ("Planet" in id or id.begins_with("Sun") or id.begins_with("Belleville") or id.begins_with("SpringCup") or id == "CenterBlock"): continue
				"ShiftTower": if section != "shift" or fork: continue
				"ShiftForks": if section != "shift" or not fork: continue
				"TClutch": if not clutch: continue
				"TRelease": if not release: continue
				"THydraulics": if section != "clutch" or clutch or release: continue
				"TSlave": if not id.begins_with("ClutchSlave") and id not in ["ClutchHydraulicLine","ClutchHydraulicCoupling","ClutchHydraulicClip"]: continue
			names.append(id)
		if part=="TSpeed": names.append("SpeedDrive")
		if part=="TBare":
			names.append_array(["TransMountArm","TransMountShell","TransMountIsolator","TransMountCollar","TransMountBolts"])
	if SERVICE_PARTS.has(part):
		names = SERVICE_PARTS[part].duplicate()
		if part in ["Controller","PCMFace","BatteryPack","PowerCenter","OpenPDC"]:
			var prefix: String = names[0]
			names.clear()
			for piece in model.get_node("Factory/wiring").get_children():
				if part=="OpenPDC" and piece.name=="PowerDistributionCenterLid": continue
				if part=="PCMFace" and piece.name in ["PCMPlugs","PCMLocks","PCMSeals","PCMMount","PCMMountScrews","PCMSupportBolts","PCMSupportNut"]: continue
				if piece.name.begins_with(prefix) and piece.name not in SERVICE_PARTS.MainCables:
					names.append(piece.name)
		yaw_deg = 145 if part=="KnockSensor" else 32
		pitch_deg = 28
		if part in ["Controller","PCMFace"]:
			yaw_deg = 12 if part=="PCMFace" else 37
			pitch_deg = 0 if part=="PCMFace" else 12
		if part=="PDCLid":
			yaw_deg=180
			pitch_deg= -87
		if part in ["PowerCenter","OpenPDC","BatteryPack","Electrical"]:
			yaw_deg = 180 if part=="OpenPDC" else (175 if part=="PowerCenter" else 158)
			pitch_deg = 87 if part=="OpenPDC" else (72 if part=="PowerCenter" else 53)
	for key in names:
		var node := model.find_child(key,true,false)
		if node is MeshInstance3D:
			_anchors.append(node)
		elif node:
			for child in node.find_children("*","MeshInstance3D",true,false):
				_anchors.append(child)
	if _anchors.is_empty():
		_reset()
		return
	inspection = part
	cull_mask = EngineModel.SHAFT_LAYER if part == "Shafts" else _normal_layers
	if part in DETAILS or part in CONTEXT_VIEWS:
		cull_mask = DETAIL_LAYER
		for m in _anchors: m.layers |= DETAIL_LAYER
	_fit_pitch = deg_to_rad(pitch_deg)
	_fit_yaw = deg_to_rad(yaw_deg)
	_inspected_model = model
	_tray_tilt=0.
	_follow_tray()
	_rest_distance = 0.0
	model.inspect_parts(_anchors,part,_remember_close_up if part in CLOSE_UP else Callable())
	_context_layers()
	var bounds := _bounds()
	_centre = bounds.get_center()
	_fit_distance = _framing(bounds)
	dist = _fit_distance
	_bias = _cluster_offset(dist)
	_target = _centre+_bias
	_apply()
	inspection_changed.emit(part)
	_show_hint()


## Give the engine the area the interface leaves open. It glides across when
## a panel opens or closes and keeps up with a window being resized.
func make_room(area: Rect2, fill := Vector2(.93,.82)) -> void:
	var view := get_viewport().get_visible_rect().size
	if area.size.x<8. or area.size.y<8. or view.x<8. or view.y<8.: return
	var share := (area.size/view*fill).clamp(Vector2.ONE*.2,Vector2.ONE*maxf(.9,fill.y))
	var middle := area.get_center()/view*2.-Vector2.ONE
	var want := Vector4(share.x,share.y,-middle.y,middle.x)
	if _wanted.is_equal_approx(want) and _view==view: return
	var resized := _view!=view
	_wanted = want
	_view = view
	if _roomy: _roomy.kill()
	if resized:
		_set_room(want)
		return
	_roomy = create_tween()
	_roomy.tween_method(_set_room,Vector4(_room.x,_room.y,_lift,_aside),want,.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_room(v: Vector4) -> void:
	_room = Vector2(v.x,v.y)
	_lift = v.z
	_aside = v.w
	if _anchors.is_empty(): frame_assembly()
	elif is_instance_valid(_inspected_model) and not _detail_zoom: _refit()
	_apply()


func _remember_close_up() -> void:
	var rest := _bounds()
	_rest_center = rest.get_center()
	_rest_distance = _framing(rest)


func _expanded() -> bool:
	return is_instance_valid(_inspected_model) and _inspected_model._exploded>0.0


func _cluster_offset(distance: float) -> Vector3:
	var up := _view_frame(_bell_angle()).y
	return -up*_lift*distance*tan(deg_to_rad(fov/2))


# From the input shaft to the intermediate shaft, with the box in the car.
static func _pair_axis() -> Vector3:
	return preload("res://scripts/parts/t850_fit.gd").dir(preload("res://scripts/parts/t850_gears.gd").OUT)


func _view_frame(turn: float) -> Basis:
	var y := _fit_yaw+turn
	var p := _fit_pitch+deg_to_rad(_tray_tilt)
	var frame := Basis.looking_at(-Vector3(sin(y)*cos(p),sin(p),cos(y)*cos(p)),Vector3.UP)
	if inspection=="TPair":
		var axis := _pair_axis()
		frame = Basis(Vector3.RIGHT,atan2(axis.z,axis.y))*frame
	return frame


# Reveal the faces of the stacked gears and the withdrawn release fork.
func _takeoff_turn() -> float:
	match inspection:
		"T850": return deg_to_rad(19)
		"TBell": return deg_to_rad(66)
		"TBare": return deg_to_rad(-54)
		"TPair": return deg_to_rad(26)
		"TEnd": return deg_to_rad(-31)
	return 0.0


func _bell_angle() -> float:
	if not _expanded(): return 0.0
	return _takeoff_turn()*smoothstep(0.0,.95,_inspected_model._exploded)


# These close-ups intentionally start cropped to the service point.
const CLOSE_UP := ["FuelUnion","ACDrier","HotMounts","TForkPort","TForkOpen",
	"TFill","TDrain","TSpeed","TBackUp","TEnd","Solenoids","PurgeTee",
	"PurgeValve","ChargeInsert","DipstickHandle","DipstickRange","BeltDrive"]

func _projected_fit() -> bool:
	return _expanded() or inspection not in CLOSE_UP

func _framing(bounds: AABB) -> float:
	# Keep the part above the instrument cluster. Fit to the usable area
	# between the side panels, allowing for depth and camera inclination.
	var size := get_viewport().get_visible_rect().size
	var tan_half := tan(deg_to_rad(fov/2))
	if _projected_fit():
		return _lens_fit(_view_box.get_center())*1.02
	var vertical := bounds.size.y*cos(_fit_pitch) + bounds.size.z*absf(sin(_fit_pitch))
	var horizontal := bounds.size.x + bounds.size.z*absf(sin(_fit_yaw))
	if inspection in ["TBell","TBare","TEnd"]:
		var yaw := _fit_yaw+_bell_angle()
		horizontal = bounds.size.x*absf(cos(yaw)) + bounds.size.z*absf(sin(yaw))
		vertical = bounds.size.y*cos(_fit_pitch)+bounds.size.x*absf(sin(_fit_pitch))
	if inspection=="TPair":
		vertical = maxf(bounds.size.y,bounds.size.z)
	var fit := maxf(vertical/(_room.y+.01),horizontal*size.y/(size.x*(_room.x-.01)))
	# The side and end takeoff views have tapered corners. The
	# bounding box otherwise leaves the cable posts hard to see.
	var margin := .86 if inspection in ["TExterior","TTop","StarterFit","FlywheelCover"] else 1.0
	if inspection=="PSLines": margin=.81
	if inspection in ["ACLines","ACLoop","ACSystem"]: margin=.72
	if inspection=="ACDrier": margin=.84
	if inspection=="HeaterLoop": margin=.76
	if inspection=="FuelLine": margin=.88
	if inspection=="ACFront": margin=1.07
	if inspection in ["CoolingStack","CoolingModule","RadCore","RadFans","RadHoses"]: margin=.9
	if inspection=="HotMounts": margin=.78
	return clampf(margin*(fit/(2*tan_half)+bounds.size.z*0.5), DIST_MIN, DIST_MAX)


func _bounds() -> AABB:
	if _projected_fit():
		# Include every anchor, including the ends normally cropped in a
		# close-up. Evaluate in view space to avoid fitting empty corners of
		# the world AABB when the assembly opens along several axes.
		var frame := _view_frame(_bell_angle())
		var to_view := Transform3D(frame.transposed(),Vector3.ZERO)
		var first := true
		_corners.clear()
		for mi in _anchors:
			var b := to_view*mi.global_transform*mi.get_aabb()
			var plain := true
			if mi.has_meta("axle_side"):
				b = to_view*EngineModel.AxleDrive.envelope(mi)
				plain = false
			elif inspection=="PistonSet" and mi!=_anchors.back():
				b = to_view*_moving_group.global_transform*AABB(Vector3(_piston_x-.05,-.10,-.09),Vector3(.10,.36,.18))
				plain = false
			if plain:
				var tips := (to_view*mi.global_transform)*_tips(mi.mesh)
				_corners.append_array(tips)
				b = AABB(tips[0],Vector3.ZERO)
				for q in tips: b = b.expand(q)
			else:
				for i in 8: _corners.append(b.get_endpoint(i))
			_view_box = b if first else _view_box.merge(b)
			first=false
		return Transform3D(frame,Vector3.ZERO)*_view_box
	# Fit stationary envelopes, even while the crank is turning. Include
	# the nozzle after it withdraws and fit the upper cam gears and the lower accessory drive.
	if inspection == "PistonSet":
		var sweep := AABB(Vector3(_piston_x-.045,-.09,-.085),Vector3(.09,.33,.17))
		var nozzle := _anchors.back() as MeshInstance3D
		return (_moving_group.global_transform*sweep).merge(nozzle.global_transform*nozzle.get_aabb())
	if inspection in ["Alternator","ACCompressor"]:
		var generator := inspection=="Alternator"
		var seat := Accessories.pulley_center("alternator" if generator else "ac")*MeshKit.MM
		var size := Vector3(.18,.17,.17) if generator else Vector3(.25,.17,.17)
		var start := Vector3(-.023,-.085,-.085) if generator else Vector3(-.041,-.085,-.085)
		return _moving_group.global_transform*AABB(seat+start,size)
	if inspection=="ACDrier":
		var c := Basis.FLIP_X*EngineModel.Climate.H.TOP*MeshKit.MM+Vector3(-.036,-.047,.012)
		return AABB(c-Vector3(.13,.124,.083),Vector3(.26,.248,.166))
	if inspection=="FuelUnion":
		var center:=Basis.FLIP_X*EngineModel.Feed.STEM*MeshKit.MM+Vector3(.019,.012,0)
		var size:=Vector3(.10,.058,.057)
		return AABB(center-size*.5,size)
	if inspection in ["TForkPort","TForkOpen"]:
		# Look through the slave-side opening at the fork seat. The wider
		# shot also shows the installed cover beside the slave cylinder.
		var reach := .076 if inspection=="TForkPort" else .032
		var plug := _inspected_model.get_node("Factory/transmission/T850ForkPlug") as MeshInstance3D
		var c := plug.global_transform*plug.get_aabb().get_center()
		if inspection=="TForkPort": c.x -= .032
		var width := .156 if inspection=="TForkPort" else .080
		return AABB(c-Vector3(width,reach,.024)*.5,Vector3(width,reach,.024))
	if inspection in ["TFill","TDrain","TBackUp","TSpeed"]:
		var focus := {"TFill":"T850FillPlug","TDrain":"T850DrainPlug",
			"TBackUp":"T850ReverseLead","TSpeed":"T850VSS"}
		var part := _inspected_model.get_node("Factory/transmission/"+focus[inspection]) as MeshInstance3D
		var c := part.global_transform*part.get_aabb().get_center()
		var size := Vector3(.095,.052,.022)
		if inspection=="TSpeed":
			c += Vector3(0,.012,.006)
			size = Vector3(.105,.075,.032)
		elif inspection=="TBackUp":
			size = Vector3(.05,.065,.108)
		return AABB(c-size*.5,size)
	if inspection == "BeltDrive":
		var drive := AABB()
		for id in ["TimingBelt","AccessoryBelt","GeneratorBelt","crank/CrankDamper"]:
			var run := _moving_group.get_node(id) as MeshInstance3D
			var around := run.global_transform*run.get_aabb()
			drive = drive.merge(around) if drive.has_volume() else around
		return drive.grow(.012)
	var box := AABB()
	for mi in _anchors:
		# Frame the selected end of the indicator while still drawing the blade.
		if mi.name=="DipstickBlade": continue
		# In the installed view frame the two stud stacks. Retain the
		# whole continuous pipe and both lines when orbiting or spreading.
		if inspection=="HotMounts" and mi.name in ["PSPressureLine","PSReturnLine","ChargePipes"]: continue
		# Frame the open split face. The wider bell and diff are behind it.
		if inspection=="TEnd" and mi.name in ["T850Bellhousing","T850DiffCover","T850DiffCradle","T850ExtensionSeal","T850CradleSeal","T850Extension"]: continue
		# Trace the connected lines beyond the crop without zooming away
		# from the joint. Vacuum lines still frames the complete harness.
		if inspection=="ChargeInsert" and mi.name in ["TIPHoseElbow","TIPSupply"]: continue
		if inspection in ["PurgeTee","PurgeValve"] and mi.name in ["PurgeTrunk","SurgeReference"]: continue
		if mi.has_meta("axle_side"):
			var envelope := EngineModel.AxleDrive.envelope(mi)
			box = envelope if not box.has_volume() else box.merge(envelope)
			continue
		var local := mi.get_aabb()
		var frame := mi.global_transform
		if (inspection in TRANS_DETAILS or inspection=="FrontDrive") and mi.has_meta("section"):
			# Fit the build-frame envelope independently of gear phase.
			frame=mi.get_parent().global_transform*Transform3D(Basis.IDENTITY,Vector3(mi.get_meta("framing_offset",Vector3.ZERO)))
		elif mi.name in ["OilPumpInner","OilPumpOuter"]:
			var r := .043 if mi.name=="OilPumpOuter" else .0344
			local = AABB(Vector3(-.0054,-r,-r),Vector3(.0108,2*r,2*r))
			frame.basis = Basis.FLIP_X
		elif inspection == "Shafts" or mi.name in ["CrankTarget","CamTarget","CamTargetScrew",
				"WaterPumpImpeller","WaterPumpSprocket","WaterPumpShaft"]:
			# Use the rotation envelope instead of a constantly rotating AABB.
			# This keeps the camera still as the crank turns during a drag.
			var r := maxf(local.size.y,local.size.z)*0.5
			local = AABB(Vector3(local.position.x,-r,-r),Vector3(local.size.x,2*r,2*r))
			frame.basis = Basis.FLIP_X
		var world := frame*local
		box = world if not box.has_volume() else box.merge(world)
	return box


func _context_layers() -> void:
	if inspection in CONTEXT_VIEWS:
		cull_mask = DETAIL_LAYER if _expanded() else _normal_layers


func track_model(engine: EngineModel) -> void:
	_whole=engine
	_full_meshes=engine.get_node("Factory").find_children("*","MeshInstance3D",true,false)
	engine.exploded_changed.connect(follow_explosion)
	frame_assembly()


# Size the view from the displayed groups. Otherwise the oil pan and end
# cover disappear behind the gauges and panels as the model spreads.
func frame_assembly() -> void:
	if not is_instance_valid(_whole) or inspection!="": return
	var centre := TARGET
	var view_size := get_viewport().get_visible_rect().size
	# The installed engine is about as wide as the view is tall. Stand back
	# a little when a small window or an open drawer leaves less than that.
	var rest := DIST_START*clampf(.95*view_size.y/(view_size.x*_room.x),1.,1.35)
	var fit := rest
	var touch := InputProfile.touch()
	if touch:
		# On a phone the engine takes the whole clear area. The pipe behind the
		# turbocharger may run out of the picture, as it does in the car.
		var frame := Basis(Vector3.UP,deg_to_rad(YAW_START))*Basis(Vector3.RIGHT,-deg_to_rad(PITCH_START))
		var body := _silhouette(frame,true)
		if body.has_volume():
			var half := tan(deg_to_rad(fov*.5))
			# The boxes of tilted parts stand proud of their outlines.
			rest = _lens_fit(body.get_center(),Vector2(1.12,1.3))
			fit = rest
			centre = frame*body.get_center()-frame.y*_lift*rest*half
	# The optional A/C loop extends both behind and in front of the engine.
	# Frame its installed envelope too, preserving the original engine-only zoom.
	var plumbing:bool=_whole.get_node("Factory/axles").visible or _whole.get_node("Factory/wiring").visible or _whole.get_node("Factory/recovery").visible or _whole.get_node("Factory/ac_lines").visible or _whole.get_node("Factory/ac_cores").visible or _whole.get_node("Factory/heater").visible or _whole.get_node("Factory/radiator").visible
	if _whole._exploded>0 or plumbing:
		var view := Basis(Vector3.UP,deg_to_rad(YAW_START))*Basis(Vector3.RIGHT,-deg_to_rad(PITCH_START))
		var box := _silhouette(view)
		if box.has_volume():
			var tan_half := tan(deg_to_rad(fov*.5))
			var height := maxf(box.size.y/_room.y,box.size.x/(view_size.aspect()*_room.x))
			var blend := 1.0 if plumbing else smoothstep(0,.16,_whole._exploded)
			var whole := _lens_fit(box.get_center()) if touch else height/(2.*tan_half)+box.size.z*.65
			fit = lerpf(rest,maxf(rest,whole),blend)
			centre = centre.lerp(view*box.get_center()-view.y*_lift*fit*tan_half,blend)
	dist=clampf(dist*fit/_full_distance,DIST_MIN,DETAIL_MAX)
	_target=centre+(_target-_full_centre)*(fit/_full_distance)
	_full_distance=fit
	_full_centre=centre
	_apply()


## Long runs that would shrink the engine if the picture had to hold them.
const TAIL := ["Downpipe","DownstreamWrap","OxygenLeads","DownstreamO2","UpstreamO2","LowerHarness","LowerHarnessTape","ControllerLoom","FrontHarness","FrontHarnessTies"]
var _corners := PackedVector3Array()


static var _outlines := {}
const SIDES := [Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1),Vector3(1,1,0),Vector3(1,-1,0),Vector3(0,1,1),Vector3(0,1,-1),
	Vector3(1,0,1),Vector3(1,0,-1),Vector3(1,1,1),Vector3(1,1,-1),Vector3(1,-1,1),Vector3(-1,1,1)]

## A few outermost points of a mesh. The box round a slanted pipe is mostly
## empty and would leave the part small on a phone.
static func _tips(mesh: Mesh) -> PackedVector3Array:
	if _outlines.has(mesh): return _outlines[mesh]
	var pick := PackedVector3Array()
	for i in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var step := maxi(1,v.size()/320)
		for k in range(0,v.size(),step): pick.append(v[k])
	var out := PackedVector3Array()
	for d: Vector3 in SIDES:
		var low := pick[0]
		var high := pick[0]
		for p in pick:
			if p.dot(d)<low.dot(d): low = p
			if p.dot(d)>high.dot(d): high = p
		if low not in out: out.append(low)
		if high not in out: out.append(high)
	_outlines[mesh] = out
	return out


## Shortest distance at which every corner of the parts falls inside the
## clear area. A box round all of them stands back much further than needed.
func _lens_fit(centre: Vector3, spare := Vector2.ONE) -> float:
	var half := tan(deg_to_rad(fov*.5))
	var tall := half*_room.y*spare.y
	var wide := half*get_viewport().get_visible_rect().size.aspect()*_room.x*spare.x
	var out := DIST_MIN
	for p in _corners:
		var q := p-centre
		out = maxf(out,q.z+maxf(absf(q.y)/tall,absf(q.x)/wide))
	return minf(out,DETAIL_MAX)


## Outline of the visible parts along one viewing direction.
func _silhouette(view: Basis, body := false) -> AABB:
	var inverse := Transform3D(view.transposed(),Vector3.ZERO)
	var box := AABB()
	_corners.clear()
	for mi: MeshInstance3D in _full_meshes:
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or not mi.mesh: continue
		if mi.has_meta("ghost"): continue
		if body and (String(mi.name) in TAIL or String(mi.get_parent().name) in TAIL or mi.name.begins_with("PS")): continue
		var to_view := inverse*mi.global_transform
		var local := mi.get_aabb()
		for i in 8: _corners.append(to_view*local.get_endpoint(i))
		var b := to_view*local
		box = b if not box.has_volume() else box.merge(b)
	return box


## The lid, blade terminals and relays all lift normal to the socket
## plane. Ease down to their edge as they withdraw so the cover cannot
## hide the entire tray. Only add the change, preserving manual orbit.
func _follow_tray() -> void:
	if inspection not in ["OpenPDC","PowerCenter"]: return
	var end:=18. if inspection=="PowerCenter" else 25.
	var tilt:=(end-rad_to_deg(_fit_pitch))*smoothstep(0.,.62,_inspected_model._exploded)
	pitch_deg=clampf(pitch_deg+tilt-_tray_tilt,PITCH_MIN,PITCH_MAX)
	_tray_tilt=tilt


func follow_explosion() -> void:
	if _detail_zoom: _overview()
	_show_hint()
	_context_layers()
	if _anchors.is_empty():
		frame_assembly()
		return
	_follow_tray()
	_refit()


func _refit() -> void:
	var bounds := _bounds()
	var new_fit := _framing(bounds)
	var center := bounds.get_center()
	if not _expanded():
		_rest_center = center
		_rest_distance = new_fit
	elif _rest_distance>0 and inspection in CLOSE_UP:
		# Ease the lens from the fitted detail into the full service view.
		var transition := smoothstep(0,.14,_inspected_model._exploded)
		new_fit = lerpf(_rest_distance,new_fit,transition)
		center = _rest_center.lerp(center,transition)
	var next := clampf(dist*new_fit/_fit_distance, DIST_MIN, DETAIL_MAX if _inspected_model or _full_distance>DIST_START else DIST_MAX)
	var pan := (_target-_centre-_bias)*(next/dist)
	_bias = _cluster_offset(next)
	_target = center+pan+_bias
	dist = next
	_fit_distance = new_fit
	_centre = center
	_apply()


func _reset() -> void:
	_clear_anchors()
	inspection = ""
	pan_mode = false
	cull_mask = _normal_layers
	inspection_changed.emit("")
	yaw_deg = YAW_START
	pitch_deg = PITCH_START
	dist = DIST_START
	_target = TARGET
	_full_distance=DIST_START
	_full_centre=TARGET
	frame_assembly()
	_apply()


func lock_for_lab(locked:bool) -> void:
	_touches.clear()
	_tap_origin=Vector2.INF
	_last_tap_us= -1000000
	set_process_input(not locked)
	set_process_unhandled_input(not locked)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()
		_tap_origin = Vector2.INF


func _has_parts() -> bool:
	return _expanded() and _inspected_model.spread and _inspected_model.spread.parts.size()>1


func _show_hint() -> void:
	if inspection in EngineModel.CARTRIDGE_START and _has_parts():
		var t:=EngineModel.cartridge_time(inspection,_inspected_model._exploded)
		var stage:="Wheel nut and compressor"
		if t>=.95: stage="Bearing stack  ·  Tap a part"
		elif t>=.81: stage="Journals and inner clips"
		elif t>=.70: stage="Turbine shaft and thrust pack"
		elif t>=.59: stage="Cover seal and backplate"
		spread_hint.emit(stage)
	elif inspection in ["CarrierView","IntermediateDrive"] and _has_parts():
		spread_hint.emit(preload("res://scripts/parts/inspection_spread.gd").press_phase(_inspected_model._exploded))
	elif inspection=="T850" and _has_parts():
		spread_hint.emit(preload("res://scripts/parts/t850_inspection.gd").phase(_inspected_model._exploded))
	else:
		spread_hint.emit("Tap a part to zoom" if _has_parts() else "")


func _overview() -> void:
	_detail_zoom = false
	_target = _saved_target
	dist = _saved_distance
	yaw_deg = _saved_angles.x
	pitch_deg = _saved_angles.y
	_apply()
	_show_hint()


# Many T850 rings are smaller than a fingertip in the overview. Prefer a
# projected box hit, then the nearest centre within a small finger allowance.
func _pick_part(at: Vector2) -> void:
	tapped_mesh = null
	part_tapped.emit(at)
	if not _has_parts() or metering: return
	if _detail_zoom:
		_overview()
		return
	var best := INF
	var chosen
	for part in _inspected_model.spread.parts:
		if tapped_mesh and tapped_mesh in part.meshes:
			chosen = part
			break
		var pos: Vector3 = part.center()
		if is_position_behind(pos): continue
		var centre := unproject_position(pos)
		var rect := Rect2(centre,Vector2.ZERO)
		for mi in part.meshes:
			var bounds := mi.get_aabb()
			for i in 8:
				var corner := mi.global_transform*bounds.get_endpoint(i)
				if not is_position_behind(corner): rect=rect.expand(unproject_position(corner))
		var score := centre.distance_to(at)
		if not rect.has_point(at):
			if score>26: continue
			score+=1000
		if score<best:
			best = score
			chosen = part
	if chosen==null: return
	_saved_distance=dist
	_saved_angles=Vector2(yaw_deg,pitch_deg)
	_saved_target=_target
	_detail_zoom=true
	dist=clampf(chosen.box.size.length()/(1.19*tan(deg_to_rad(fov*.5))),DIST_MIN,dist)
	_target=chosen.center()-global_basis.y*_lift*dist*tan(deg_to_rad(fov*.5))
	_apply()
	spread_hint.emit("Tap to return to all parts")


func _input(event: InputEvent) -> void:
	# A finger can end over a GUI panel. Always release a tracked touch.
	if event is InputEventScreenTouch and not event.pressed:
		if _touches.has(event.index) and _touches.size()==1 and not event.canceled and _tap_origin.distance_to(event.position)<10:
			_pick_part(event.position)
		_tap_origin=Vector2.INF
		_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_drag_touch(event)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch and event.pressed and _touches.size() < 2:
		_touches[event.index] = event.position
		_tap_origin = event.position if _touches.size()==1 else Vector2.INF
		if _touches.size() == 2:
			_last_tap_us = -1000000
		else:
			var now := Time.get_ticks_usec()
			if event.double_tap or (now - _last_tap_us < DOUBLE_TAP_S * 1e6 and event.position.distance_to(_last_tap_pos) < DOUBLE_TAP_PX):
				_reset()
				_last_tap_us = -1000000
			else:
				_last_tap_us = now
				_last_tap_pos = event.position

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_tap_origin=mb.position
			else:
				if _tap_origin.distance_to(mb.position)<10: _pick_part(mb.position)
				_tap_origin=Vector2.INF
		if mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_reset()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom(mb.position, mb.position, 0.9)
			_apply()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom(mb.position, mb.position, 1.0/0.9)
			_apply()
	elif event is InputEventMouseMotion:
		# mouse drags: buttons are held down by the OS while a button-drag continues
		var mm := event as InputEventMouseMotion
		var delta2 := mm.relative
		if _tap_origin.distance_to(mm.position)>=10: _tap_origin=Vector2.INF
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT and not pan_mode:
			yaw_deg -= delta2.x * MOUSE_ORBIT_SPEED * 57.29578
			pitch_deg = clampf(pitch_deg + delta2.y * MOUSE_ORBIT_SPEED * 57.29578, PITCH_MIN, PITCH_MAX)
			_apply()
		elif mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_LEFT):
			_pan(delta2)
			_apply()


func _drag_touch(event: InputEventScreenDrag) -> void:
	var previous: Vector2 = _touches[event.index]
	if _tap_origin.distance_to(event.position)>=10: _tap_origin=Vector2.INF
	var delta := event.position - previous
	_touches[event.index] = event.position
	if delta.length() > 8:
		_last_tap_us = -1000000
	if _touches.size() == 1 and pan_mode:
		_pan(delta)
	elif _touches.size() == 1:
		var sensitivity := 220.0 / get_viewport().get_visible_rect().size.y
		yaw_deg -= delta.x * sensitivity
		pitch_deg = clampf(pitch_deg + delta.y * sensitivity, PITCH_MIN, PITCH_MAX)
	else:
		var other := Vector2.ZERO
		for index in _touches:
			if index != event.index:
				other = _touches[index]
		var old_span := previous.distance_to(other)
		var new_span := event.position.distance_to(other)
		var factor := old_span/new_span if minf(old_span,new_span) > 32 else 1.0
		_zoom((previous+other)*0.5, (event.position+other)*0.5, factor)
	_apply()


# Keep the same point on the orbit plane under the moving pinch centre.
func _zoom(before: Vector2, after: Vector2, factor: float) -> void:
	var next := clampf(dist*factor,DIST_MIN,DETAIL_MAX if _inspected_model or _full_distance>DIST_START else DIST_MAX)
	var view := get_viewport().get_visible_rect()
	var centre := view.get_center()+Vector2(_aside*view.size.x*.5,0)
	_pan((after-centre)*(next/dist) - (before-centre))
	dist = next


func _pan(delta: Vector2) -> void:
	var meters_per_pixel := 2.0 * dist * tan(deg_to_rad(fov * 0.5)) / get_viewport().get_visible_rect().size.y
	var shift := (-transform.basis.x * delta.x + transform.basis.y * delta.y) * meters_per_pixel
	if _inspected_model or _full_distance>DIST_START:
		var reach := Vector3.ONE*maxf(.65,(_fit_distance if _inspected_model else _full_distance)*.85)
		var anchor := _centre if _inspected_model else _full_centre
		_target = (_target+shift).clamp(anchor-reach,anchor+reach)
	else:
		_target = (_target + shift).clamp(PAN_MIN,PAN_MAX)


func _apply() -> void:
	var p := deg_to_rad(pitch_deg)
	var y := deg_to_rad(yaw_deg)+_bell_angle()
	var offset := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist
	h_offset = -_aside*dist*tan(deg_to_rad(fov*.5))*get_viewport().get_visible_rect().size.aspect()
	if inspection=="TPair":
		# Sight perpendicular to the plane of the actual two shaft axes.
		# Rotating the viewing frame also keeps orbit dragging continuous.
		var pair_axis := _pair_axis()
		var plane := Basis(Vector3.RIGHT,atan2(pair_axis.z,pair_axis.y))
		global_position = _target + plane*offset
		look_at(_target,plane.y)
		return
	global_position = _target + offset
	look_at(_target, Vector3.UP)
