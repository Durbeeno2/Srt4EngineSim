## The assembled SRT-4 engine. Builds every part procedurally at _ready and poses the moving parts
## from an EngineState each frame. Geometry is computed from the crank angle itself (slider-crank,
## cam lobes), so pistons, rods, cams and valves can never drift out of time with each other.
class_name EngineModel
extends Node3D

const S = preload("res://scripts/engine_specs.gd")
const M = preload("res://scripts/parts/engine_material.gd")
const MM := 0.001
const Fuel = preload("res://scripts/parts/fuel_system.gd")
const MapSensor = preload("res://scripts/parts/map_sensor.gd")
## Display travel of the MAP sensor once it is clear of its bore.
const MAP_TRAVEL := Vector3(0,.040,-.066)
const Wiring = preload("res://scripts/parts/service_wiring.gd")
const Bottle = preload("res://scripts/parts/service_bottle.gd")
const Cap = preload("res://scripts/parts/pressure_cap.gd")
const PumpDrive = preload("res://scripts/parts/pump_drive.gd")
const CoolerLines = preload("res://scripts/parts/oil_cooler_lines.gd")
const OilStack = preload("res://scripts/parts/oil_stack.gd")
const Indicator = preload("res://scripts/parts/oil_indicator.gd")
const FluidCaps = preload("res://scripts/parts/fluid_caps.gd")
const Heater = preload("res://scripts/parts/heater_tubes.gd")
const Sensors = preload("res://scripts/parts/position_sensors.gd")
const PCV = preload("res://scripts/parts/pcv_hose.gd")
const ChargeInsert = preload("res://scripts/parts/charge_insert.gd")
const ChargeCooler = preload("res://scripts/parts/charge_cooler.gd")
const ChargeHoses = preload("res://scripts/parts/charge_hoses.gd")
const BoostControl = preload("res://scripts/parts/boost_control.gd")
const AirCleaner = preload("res://scripts/parts/air_cleaner.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const Timing = preload("res://scripts/parts/timing_drive.gd")
const BoxFit = preload("res://scripts/parts/t850_fit.gd")
const HeatShields = preload("res://scripts/parts/heat_shields.gd")
const BodyShell = preload("res://scripts/parts/body_shell.gd")
const EngineSeparation = preload("res://scripts/parts/engine_separation.gd")
const AirSeparation = preload("res://scripts/parts/air_separation.gd")
const Steering = preload("res://scripts/parts/steering_lines.gd")
const SHAFT_LAYER := 1 << 1
signal exploded_changed

const GROUPS := [&"block", &"head", &"covers", &"cams", &"valvetrain", &"rotating", &"belt", &"intake", &"exhaust", &"turbo", &"shields", &"intercooler", &"airbox", &"solenoids", &"transmission", &"axles", &"engine_mount", &"trans_mount", &"ac_lines", &"ac_cores", &"ac_compressor", &"heater", &"fuel_line", &"sensors", &"recovery", &"wiring", &"radiator", &"body"]

## How far each group moves (metres) at full exploded view.
const EXPLODE := {
	&"block": Vector3(0, 0, 0), &"head": Vector3(0, 0.22, 0), &"covers": Vector3(0, 0.5, 0), &"cams": Vector3(0, 0.36, 0),
	&"valvetrain": Vector3(0, 0.22, 0), &"rotating": Vector3(0, -0.26, 0), &"belt": Vector3(-0.16, 0, 0),
	&"intake": Vector3(0, 0.1, -0.22), &"exhaust": Vector3(0, 0.06, 0.2), &"turbo": Vector3(0.125, -0.165, 0.505),
	&"shields": Vector3(0,.06,.2), &"body": Vector3.ZERO,
	&"intercooler": InductionParts.COOLER_TRAVEL,
	&"airbox": Vector3(.145,.10,-.22), &"solenoids": Vector3(.145,.60,-.22),
	&"transmission": Vector3(.47,0,0), &"axles":Vector3.ZERO,
	&"engine_mount": Vector3(-.26,.03,0), &"trans_mount": Vector3(.47,.18,0),
	&"ac_compressor": Vector3(-.16,0,0), &"ac_lines": Vector3(-.16,0,0), &"ac_cores": Vector3(-.16,0,0),
	&"heater": Vector3.ZERO, &"fuel_line": Vector3.ZERO, &"radiator": Vector3.ZERO,
	&"sensors":Vector3.ZERO, &"wiring":Vector3.ZERO, &"recovery":Vector3.ZERO,
}

## Turbo wheels are drawn at this fraction of real speed (they would only blur at 150,000 rpm).
var visual_slowmo := 1.0

var _groups := {}
var _crank: Node3D
var _pistons: Array[Node3D] = []
var _rods: Array[Node3D] = []
const Balance := preload("res://scripts/parts/balance.gd")
var _balance := Balance.new()
var _balance_shafts: Array[Node3D] = []
var _intake_cam: Node3D
var _cam_target: Node3D
var _manifold_gaskets: Array[MeshInstance3D] = []
var _rail_end_clip: MeshInstance3D
var _target_screw: MeshInstance3D
var _exhaust_cam: Node3D
var _valves := {}            # [c, intake, k] -> {node, seat, dir}
var _springs := {}
var _followers := {}
var _pulleys := {}
var _compressor_wheel: Node3D
var _turbine_wheel: Node3D
var _wg_flapper: Node3D
var _wg_lever: MeshInstance3D
var _wg_rod: MeshInstance3D
var _cold_offset := Vector3.ZERO
var _cartridge_rotor:Array[MeshInstance3D]=[]
var _throttle_plate: Node3D
var _throttle_return: MeshInstance3D
var _flames: Array[MeshInstance3D] = []
var _flame_mats: Array[ShaderMaterial] = []
var _per_cylinder: Array = [[], [], [], []]
const StrokeView := preload("res://scripts/parts/stroke_view.gd")
var _strokes: StrokeView
var _strokes_on := false
var _focus := 0
var _posed_crank := -INF
var _posed_cycles := 0
var _xray := false
var _cutaway := false
var _exploded := 0.0
var _isolated_view := false
var _indicator := Indicator.new()
var _pumps := PumpDrive.new()
var _belt_teeth: MultiMesh
var _water_detail := false
var _wheel_angle := 0.0
var _last_us := 0


func _ready() -> void:
	M.set_cut(false)
	_refresh_lighting()
	if not has_node("Factory"):
		for build in geometry_steps(): build.call()
	_last_us = Time.get_ticks_usec()
	var st := EngineState.new()
	apply_state(st)


# Launch builds the detached model in stages on the rendering owner thread.
# Tests and direct scene loads use the same sequence synchronously.
func geometry_steps() -> Array[Callable]:
	return [_prepare_groups,_build_static,_build_rotating,_build_valvetrain,
		_build_belt,_build_turbo,_build_induction,_build_steering,_build_vehicle_lines,
		_build_transmission,_build_body,_finish_geometry]


func _prepare_groups() -> void:
	# Parts are built in a frame that is the mirror image of the real car (cylinder 1 / timing belt
	# at -X with the intake at -Z). Mirroring X here shows the true layout: timing belt on the
	# passenger side, turbo and throttle body at the transmission end, every part the right hand.
	var factory := Node3D.new()
	factory.name = "Factory"
	factory.scale = Vector3(-1, 1, 1)
	add_child(factory)
	for g in GROUPS:
		var n := Node3D.new()
		n.name = String(g)
		factory.add_child(n)
		_groups[g] = n


## Ghosted sheet metal with drawn edges, so the clearances in the car show
## without hiding the engine.
func _build_body() -> void:
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(.45,.62,.78,.13)
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(.60,.80,.96)
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var parts := BodyShell.build()
	for key in parts:
		for i in 2:
			var mi := _child(_groups[&"body"],parts[key][i],[sheet,edge][i])
			mi.name = key+("Edges" if i else "")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("ghost",true)
			mi.remove_meta("opaque_mat")


func _finish_geometry() -> void:
	# These pivots spin continuously. A service pin follows the assembly's
	# translation, including a child moving along the shaft during inspection.
	for wheel in _pulleys.values():
		wheel.node.set_meta("spin_pivot",true)
	for pivot in [_crank,_intake_cam,_exhaust_cam,_cam_target,_compressor_wheel,_turbine_wheel]:
		pivot.set_meta("spin_pivot",true)
	for pivot in _balance_shafts:
		pivot.set_meta("spin_pivot",true)
	Compiled.install("shaft",_groups[&"axles"],preload("res://scripts/parts/intermediate_shaft.gd").build)
	Compiled.install("cv",_groups[&"axles"],preload("res://scripts/parts/cv_axles.gd").build)
	_axles.bind(_groups[&"axles"])
	Compiled.install("instruments",_groups[&"sensors"],preload("res://scripts/parts/service_sensors.gd").build)
	Compiled.install("overflow",_groups[&"recovery"],Bottle.build)
	Compiled.install("harness",_groups[&"wiring"],Wiring.build)
	CarFit.settle(_groups)
	_groups[&"recovery"].visible = false
	_groups[&"wiring"].visible = false
	_groups[&"axles"].visible = false
	for g in GROUPS:
		for child in _groups[g].get_children():
			if AirSeparation.handles(child) and not child.has_meta("explode"):
				child.set_meta("explode",Vector3.ZERO)


# Limit the directional shadow pass to the larger external shapes.
const CASTERS := ["Block","Bedplate","OilPan","Head","CamCover","TimingCover",
	"StarterHousing","StarterCase","T850FlywheelShield","T850StructuralCollar",
	"OilCap","CoilPack","PlugWires","PlugBoots","ThermostatHousing","ThermostatNeck","UpperHose","LowerHose","Radiator","RadiatorTanks",
	"RailCover","TimingBelt","Accessories","GeneratorHousing","ACHousing","GeneratorBracket","PowerSteeringPump","PowerSteeringReservoir","PowerSteeringCap",
	"ExhaustManifold","CompressorHousing","Downpipe","O2Housing","WastegateActuator",
	"IntakeManifold","ThrottleSpacer","ThrottleBody","Airbox","AirboxLid","FuelRail","Intercooler","IntercoolerTanks","ChargePipes","InletHose","InletPipe","InletElbow","AirboxElbow","AirboxDuct"]

func _add(group: StringName, mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY, part_name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if part_name in CASTERS:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if part_name != "":
		mi.name = part_name
	mi.set_meta("opaque_mat", mat)
	_groups[group].add_child(mi)
	return mi


# Both pieces travel together, on top of the parent group's own motion.
func _add_filler_cap(group: StringName, key: String, parts: Dictionary, xf: Transform3D, travel: float) -> void:
	var resin := M.make(Color("#1b1c20"),.02,.53,true,.19)
	var finish := M.make(Color("#303035"),.02,.39,true,.12)
	if key == "OilCap":
		finish = M.make(Color("#ffdf38"),0,.61,true,.05)
	_add(group,parts["body"],resin,xf,key).set_meta("explode",Vector3.UP*travel)
	_add(group,parts["badge"],finish,xf,key+"Badge").set_meta("explode",Vector3.UP*travel)


func _pivot(group: StringName, xf: Transform3D, part_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = part_name
	n.transform = xf
	_groups[group].add_child(n)
	return n


func _child(parent: Node3D, mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("opaque_mat", mat)
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ build
const Compiled = preload("res://scripts/parts/compiled_geometry.gd")
const PanHardware = preload("res://scripts/parts/pan_fasteners.gd")
const Crankcase = preload("res://scripts/parts/crankcase.gd")
const OilPan = preload("res://scripts/parts/oil_pan.gd")


func _build_pan_hardware(steel: Material, seal: Material) -> void:
	var parts := Compiled.parts("panhardware_build", PanHardware.build)
	for key in parts:
		var spec := PanHardware.info(key)
		var part := _add(&"block", parts[key], seal if key=="OilDrainSeal" else steel, Transform3D.IDENTITY, key)
		part.set_meta("pan_bolt_title", spec.title)
		part.set_meta("pan_bolt_detail", spec.detail)
		part.set_meta("pan_bolt_tip", spec.tip)
		var pull := Vector3.DOWN * .08
		if key == "OilDrainPlug": pull = Vector3.BACK * .09
		if key == "OilDrainSeal": pull = Vector3.BACK * .045
		part.set_meta("explode", Vector3.DOWN * .62 + pull)


func _build_static() -> void:
	var crankcase_iron := M.make(Color("#24282b"), 0.29, 0.61, true, 0.10)
	_add(&"block", Crankcase.BLOCK, crankcase_iron, Transform3D.IDENTITY, "Block")
	_add(&"block", Crankcase.core_plugs(), M.make(Color("#a68d54"), 0.64, 0.45), Transform3D.IDENTITY, "BlockCorePlugs")
	_pumps.install_oil(self)
	_add(&"block", Crankcase.BEDPLATE, crankcase_iron, Transform3D.IDENTITY, "Bedplate").set_meta("explode", Vector3(0, -0.24, 0))
	_build_balance()
	var pickup := OilPan.pickup()
	var steel := M.make(M.MACHINED_STEEL, 0.72, 0.39)
	var seal := M.make(Color("#302e2c"), 0.12, 0.65)
	_build_electrical(steel)
	_add(&"block", Crankcase.dowels(), steel, Transform3D.IDENTITY, "HeadDowels")
	_add(&"block",Compiled.mesh("bedplate_bolts",Crankcase.fasteners),M.make(M.FORGED_STEEL,.67,.45),Transform3D.IDENTITY,"GirdleFasteners").set_meta("explode",Vector3.DOWN*.24)
	_add(&"block", RotatingParts.main_shells(true), steel, Transform3D.IDENTITY, "UpperMainShells")
	_add(&"block", RotatingParts.main_shells(false), steel, Transform3D.IDENTITY, "LowerMainShells").set_meta("explode", Vector3(0,-0.24,0))
	var jet := Crankcase.jet()
	var jet_seal := Crankcase.jet_seal()
	var jet_screw := Crankcase.jet_screw()
	for c in 4:
		var pos := Vector3.RIGHT * RotatingParts.cyl_x(c) * MM
		_add(&"block", jet, steel, Transform3D(Basis(),pos), "PistonOilJet%d" % (c+1)).set_meta("explode",Vector3.DOWN*.05)
		_add(&"block", jet_seal, seal, Transform3D(Basis(),pos), "PistonOilJetSeal%d" % (c+1)).set_meta("explode",Vector3.DOWN*.05)
		_add(&"block", jet_screw, steel, Transform3D(Basis(),pos), "PistonOilJetScrew%d" % (c+1)).set_meta("explode",Vector3.DOWN*.05)
	var pickup_shift := Vector3(0, -0.458, 0)
	_add(&"block", pickup["tube"], steel, Transform3D.IDENTITY, "OilPickupTube").set_meta("explode", pickup_shift)
	_add(&"block", pickup["screen"], M.make(Color("#555350"), 0.65, 0.48), Transform3D.IDENTITY, "OilPickupScreen").set_meta("explode", pickup_shift)
	_add(&"block", pickup["seal"], seal, Transform3D.IDENTITY, "OilPickupSeal").set_meta("explode", pickup_shift+Vector3.UP*.02)
	_add(&"block", OilPan.gasket(), seal, Transform3D.IDENTITY, "OilPanGasket").set_meta("explode", Vector3(0, -0.56, 0))
	_add(&"block", OilPan.CASTING, M.make(M.CAST_ALU, 0.6, 0.5), Transform3D.IDENTITY, "OilPan").set_meta("explode", Vector3(0, -0.62, 0))
	_add(&"block", OilPan.plugs(), steel, Transform3D.IDENTITY, "OilPanPlugs").set_meta("explode", Vector3(0, -0.62, 0))
	_build_pan_hardware(steel, seal)
	const HeadParts = preload("res://scripts/parts/cylinder_head.gd")
	var bolt_black := M.make(Color("#44434a"),0.8,0.36)
	_add(&"head", Compiled.mesh("head_gasket",HeadParts.gasket), M.make(Color(0.12, 0.12, 0.13), 0.6, 0.5), Transform3D.IDENTITY, "HeadGasket").set_meta("explode",Vector3.DOWN*0.11)
	_add(&"head", HeadParts.HEAD, M.make(M.CAST_ALU, 0.6, 0.45, true, .06, true), Transform3D.IDENTITY, "Head")
	_add(&"head", Compiled.mesh("head_screws",HeadParts.head_screws), bolt_black, Transform3D.IDENTITY,"HeadHardware")
	_add(&"head", HeadParts.plugs(), M.make(Color("#8d8a80"),0.7,0.42), Transform3D.IDENTITY,"HeadPlugs")
	_add(&"head", HeadParts.half_plug(), M.make(M.CAST_ALU,0.5,0.5), Transform3D.IDENTITY,"CamHalfPlug").set_meta("explode",Vector3(.035,.03,0))
	_add(&"head", BlockHead.valve_seats(), M.make(M.FORGED_STEEL, 0.65, 0.46), Transform3D.IDENTITY, "ValveSeats")
	# The caps lift past the shafts, their screws a little further.
	var cap_mat := M.make(M.CAST_ALU, 0.6, 0.45)
	for cap in [["CamCarriers",Compiled.mesh("cam_caps",HeadParts.caps)],["CamCapFront",HeadParts.FRONT_CAP],["CamCapRear",HeadParts.REAR_CAP]]:
		_add(&"head", cap[1], cap_mat, Transform3D.IDENTITY, cap[0]).set_meta("explode",Vector3.UP*.185)
	_add(&"head", Compiled.mesh("cam_cap_screws",HeadParts.cap_screws), bolt_black, Transform3D.IDENTITY, "CamCapBolts").set_meta("explode",Vector3.UP*.215)
	_add(&"covers", HeadParts.COVER_GASKET, seal, Transform3D.IDENTITY,"CoverSeals").set_meta("explode",Vector3.DOWN*0.04)
	_add(&"covers", HeadParts.well_seals(), seal, Transform3D.IDENTITY,"CoverWellSeals").set_meta("explode",Vector3.DOWN*0.025)
	_add(&"covers", HeadParts.isolators(), seal, Transform3D.IDENTITY,"CoverIsolators").set_meta("explode",Vector3.UP*.052)
	_add(&"covers", Compiled.mesh("cover_screws",HeadParts.cover_screws), steel, Transform3D.IDENTITY,"CoverFasteners")
	var plug := HeadParts.spark_plug()
	for c in 4:
		var xf := Transform3D(Basis(), Vector3(RotatingParts.cyl_x(c), HeadParts.PLUG_END, HeadParts.WELL_Z) * MM)
		_add(&"head", plug["metal"], M.make(M.MACHINED_STEEL, 0.9, 0.3, false), xf, "PlugMetal%d" % (c + 1))
		_add(&"head", plug["ceramic"], M.make(Color(0.92, 0.92, 0.9), 0.0, 0.3, false), xf, "PlugCeramic%d" % (c + 1))
	var cover_mat := M.make(M.CAST_ALU, 0.65, 0.45)
	_add(&"covers", HeadParts.COVER, cover_mat, Transform3D.IDENTITY, "CamCover")
	_add(&"covers", HeadParts.breather_nipple(), steel, Transform3D.IDENTITY, "CoverNipple")
	var oil_xf := Transform3D(Basis(Quaternion(Vector3.UP,HeadParts.up()))*Basis(Vector3.UP,PI/2),HeadParts.FILLER_LIP*MM)
	_add_filler_cap(&"covers","OilCap",FluidCaps.oil(),oil_xf,.065)
	var pcv := BlockHead.cover_pcv_valve()
	_add(&"covers",pcv.body,M.make(Color("#202127"),.04,.43),Transform3D.IDENTITY,"CoverPCV").set_meta("explode",Vector3.UP*.052)
	_add(&"covers",pcv.seal,M.make(Color("#513979"),.02,.54),Transform3D.IDENTITY,"CoverPCVSeal").set_meta("explode",Vector3.UP*.052)
	for line in 2:
		var text := HeadParts.lettering(line)
		_add(&"covers", text["mesh"], cover_mat, text["xf"], "CoverText%d" % (line + 1))
	var coil := Compiled.parts("ignition_coil", HeadParts.coil)
	_add(&"covers", coil["pack"], M.make(Color(0.10, 0.10, 0.11), 0.04, 0.56, true, 0.08), Transform3D.IDENTITY, "CoilPack")
	_add(&"covers", coil["hardware"], M.make(M.MACHINED_STEEL, 0.82, 0.34), Transform3D.IDENTITY, "CoilSleeves")
	_add(&"covers", coil["terminals"], M.make(Color(0.66, 0.48, 0.19), 0.78, 0.33), Transform3D.IDENTITY, "CoilTerminals")
	_add(&"covers", coil["wires"], M.make(M.BLACK_PLASTIC, 0.0, 0.6), Transform3D.IDENTITY, "PlugWires")
	_add(&"covers", coil["boots"], M.make(Color("#27282b"), 0.02, 0.53), Transform3D.IDENTITY, "PlugBoots")
	for c in 4:
		var number := TextMesh.new()
		number.text = str(c+1)
		number.font_size = 48
		number.pixel_size = 0.00013
		number.depth = 0.00038
		var p := HeadParts.coil_tower(c)
		p.x = signf(p.x) * 7.8
		p.y = HeadParts.COIL.y + 65.0
		var label := Transform3D(Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP),p * MM)
		_add(&"covers",number, M.make(Color("#090a0c"),0.05,0.52),label,"CoilNumber%d" % (c+1))
	var th := Compiled.parts("blockhead_thermostat_housing", BlockHead.thermostat_housing)
	var pull := BlockHead.WATER_PULL
	var lift := BlockHead.NECK_LIFT
	var cast := M.make(M.CAST_ALU,0.60,0.47,true,.08)
	var rubber := M.make(M.BLACK_PLASTIC,0.0,0.72)
	for part in [
		["metal","ThermostatHousing",cast,pull],
		["gasket","ThermostatGasket",M.make(Color("#32486b"),0.38,0.52),pull*0.46],
		["bolts","ThermostatFasteners",steel,pull],
		["sensor","ThermostatSensor",M.make(Color("#b28a4a"),0.68,0.32),pull],
		["plug","ThermostatSwitch",rubber,pull],
		["bleeder","ThermostatBleeder",steel,pull+Vector3(0,.011,-.017)],
		["valve","ThermostatValve",M.make(M.VALVE_STEEL,0.7,0.32),pull+lift*0.46],
		["seal","ThermostatSeal",seal,pull+lift*0.46],
		["neck","ThermostatNeck",cast,pull+lift],
		["studs","ThermostatOutletBolts",steel,pull+lift]]:
		_add(&"head",th[part[0]],part[2],Transform3D.IDENTITY,part[1]).set_meta("explode",part[3])
	_poppet = _child(_groups[&"head"].get_node("ThermostatValve"),th.poppet,M.make(M.VALVE_STEEL,0.7,0.32))
	_poppet.name = "ThermostatPoppet"
	var cap_parts := Compiled.parts("radiator_cap",Cap.build)
	var finishes := {"RadiatorCap":M.make(Color("#d4d6d5"),0.72,0.31),"RadiatorCapSeals":rubber,
		"RadiatorCapRivet":M.make(Color("#7a5a41"),0.55,0.58)}
	for key in cap_parts:
		_add(&"head",cap_parts[key],finishes[key],Transform3D(Cap.FRAME,Cap.BASE*MM),key).set_meta(
			"explode",pull+lift+Cap.AXIS*0.063)
	var heater := Heater.build(th)
	# Black painted tubes, as in the engine bay photos of stock cars.
	var painted := M.make(Color("#26292b"),.34,.38)
	for key in heater:
		var mat := painted
		if key == "HeaterHoses": mat = rubber
		if key in ["HeaterBolts","HeaterClamps"]: mat = steel
		var pull_out := Heater.PULL
		if key == "HeaterBolts": pull_out.x += .004
		_add(&"block",heater[key],mat,Transform3D.IDENTITY,key).set_meta("explode",pull_out)
	_add(&"block", th["inlet"], M.make(Color("#272a2b"), 0.35, 0.46), Transform3D.IDENTITY, "WaterPumpInletTube")
	_add(&"block", th["inlet_seal"], M.make(Color("#1d1f21"), 0.02, 0.6), Transform3D.IDENTITY, "WaterPumpInletSeal")
	_add(&"block", th["retainer"], M.make(M.MACHINED_STEEL, 0.68, 0.45), Transform3D.IDENTITY, "WaterPumpInletRetainer")
	_add(&"covers", BlockHead.rail_cover(), M.make(Color(0.07, 0.07, 0.08), 0.15, 0.55), Transform3D.IDENTITY, "RailCover")
	var badge := TextMesh.new()
	badge.text = "SRT-4"
	badge.font_size = 92
	badge.font = preload("res://assets/fonts/ChakraPetch-BoldItalic.ttf")
	badge.pixel_size = MM
	badge.depth = 0.0008
	var bxf := BlockHead.rail_cover_text_xf()
	var bounds := badge.get_aabb()
	bxf.basis.x *= .230 / bounds.size.x
	bxf.basis.y *= .0175 / bounds.size.y
	bxf.basis.y += Vector3.RIGHT*.005 / bounds.size.y
	bxf.origin -= bxf.basis * bounds.get_center() / MM
	_add(&"covers", badge, M.make(Color(0.57, 0.047, 0.035), 0.3, 0.4), Transform3D(bxf.basis, bxf.origin * MM), "RailCoverBadge")
	var dip := Compiled.parts("oil_dipstick",BlockHead.dipstick)
	_add(&"block",dip.seal,seal,Transform3D.IDENTITY,"DipstickSeal")
	_add(&"block",dip.tube,M.make(Color("#343632"),.52,.44),Transform3D.IDENTITY,"DipstickTube")
	_indicator.install(self,M.make(M.VALVE_STEEL,.72,.33,false),M.make(Color("#ffcc18"),.01,.45),
		M.make(M.BLACK_PLASTIC,0,.53))
	var oil := BlockHead.oil_filter()
	_add(&"block", oil["gasket"], seal, Transform3D.IDENTITY, "OilAdapterGasket").set_meta("explode", Vector3(0, -0.62, 0.058))
	_add(&"block", oil["adapter"], M.make(M.CAST_ALU, 0.62, 0.5), Transform3D.IDENTITY, "OilFilterAdapter").set_meta("explode", Vector3(0, -0.62, 0.12))
	_add(&"block", oil["bolts"], steel, Transform3D.IDENTITY, "OilAdapterBolts").set_meta("explode", Vector3(0, -0.62, 0.137))
	var cooler := Compiled.parts("oil_cooler",OilStack.cooler)
	var machined := M.make(Color("#c2c2bd"),.8,.29)
	var stack_pull := Vector3(.075,-.62,.12)
	_add(&"block",cooler.seal,seal,Transform3D.IDENTITY,"OilCoolerSeal").set_meta("explode",Vector3(.036,-.62,.12))
	_add(&"block",cooler.cooler,M.make(M.CAST_ALU,.69,.38),Transform3D.IDENTITY,"OilCooler").set_meta("explode",stack_pull)
	_add(&"block",cooler.land,machined,Transform3D.IDENTITY,"OilCoolerLand").set_meta("explode",stack_pull)
	_add(&"block",cooler.fins,M.make(Color("#424140"),.47,.48),Transform3D.IDENTITY,"OilCoolerFins").set_meta("explode",stack_pull)
	_add(&"block",cooler.bolt,steel,Transform3D.IDENTITY,"OilCoolerBolt").set_meta("explode",Vector3(.164,-.62,.12))
	var hoses:=Compiled.parts("cooler_lines",CoolerLines.build)
	for key:String in hoses:
		var finish:=steel
		if key.ends_with("Hose") or key=="OilCoolerJumper": finish=seal
		elif key=="OilCoolerUnion": finish=M.make(Color("#a88039"),.72,.37)
		elif key.ends_with("Clamps"): finish=M.make(Color("#494948"),.74,.4)
		_add(&"block",hoses[key],finish,Transform3D.IDENTITY,key).set_meta("cooler_line",true)
	var spin := Compiled.parts("spin_on_filter",OilStack.filter)
	stack_pull.x = .246
	_add(&"block",spin.can,M.make(Color("#121316"),.22,.27),Transform3D.IDENTITY,"OilFilter").set_meta("explode",stack_pull)
	_add(&"block",spin.base,machined,Transform3D.IDENTITY,"OilFilterBase").set_meta("explode",stack_pull)
	_add(&"block",spin.rubber,seal,Transform3D.IDENTITY,"OilFilterGasket").set_meta("explode",stack_pull)
	_add(&"block",spin.print,M.make(Color("#ecebe6"),.1,.38),Transform3D.IDENTITY,"OilFilterPrint").set_meta("explode",stack_pull)
	_add(&"covers", BlockHead.timing_cover(), M.make(M.BLACK_PLASTIC, 0.1, 0.6), Transform3D.IDENTITY, "TimingCover").set_meta("explode", Vector3(-0.3, -0.5, 0))
	_add(&"covers",preload("res://scripts/parts/timing_covers.gd").plug(),M.make(Color("#26272a"),0.0,.8),Transform3D.IDENTITY,"TimingCoverPlug").set_meta("explode",Vector3(-.36,-.5,0))
	_add(&"covers",BlockHead.cover_screws(true),M.make(M.MACHINED_STEEL,.72,.46),Transform3D.IDENTITY,"TimingCoverScrews").set_meta("explode",Vector3(-.34,-.5,0))
	_groups[&"covers"].visible = false      # internals on show by default; the UI can put the covers back
	# combustion glow and spark, one per chamber, just under the pent roof
	for c in 4:
		var flame := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = S.BORE * 0.42 * MM
		sm.height = 14.0 * MM
		flame.mesh = sm
		var mat := M.make_unique(Color(1.0, 0.45, 0.1), 0.0, 1.0)
		mat.set_shader_parameter("emission", Color(1.0, 0.5, 0.15))
		mat.set_shader_parameter("cuttable", false)
		flame.material_override = mat
		flame.position = Vector3(RotatingParts.cyl_x(c), S.DECK_HEIGHT + 4.0, 0) * MM
		flame.visible = false
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_groups[&"head"].add_child(flame)
		_flames.append(flame)
		_flame_mats.append(mat)


func _build_balance() -> void:
	var casting := M.make(M.CAST_ALU, 0.52, 0.52)
	var steel := M.make(M.FORGED_STEEL, 0.72, 0.42, false)
	var cover := M.make(Color("#77797c"), 0.67, 0.39)
	var polymer := M.make(Color("#3f3329"), 0.05, 0.56)
	var down := Vector3.DOWN * 0.36
	_add(&"block", Balance.carrier(), casting, Transform3D.IDENTITY, "BalanceShaftCarrier").set_meta("explode", down)
	_add(&"block", Balance.mounts(), steel, Transform3D.IDENTITY, "BalanceCarrierBolts").set_meta("explode", down * 1.1)
	_add(&"block", Balance.cover(true), casting, Transform3D.IDENTITY, "BalanceRearCover").set_meta("explode", down + Vector3.RIGHT * 0.285)
	_add(&"block", Balance.cover(false), casting, Transform3D.IDENTITY, "BalanceGearCase").set_meta("explode", down + Vector3.LEFT * 0.090)
	_add(&"block", Balance.access_plate(), cover, Transform3D.IDENTITY, "BalanceAccessPlate").set_meta("explode", down + Vector3.LEFT * 0.280)
	for tensioner in [true, false]:
		var name_root := "BalanceTensioner" if tensioner else "BalanceGuide"
		var offset := down + Vector3(-0.14, 0, -0.055 if tensioner else 0.055)
		_add(&"block", _balance.shoe(tensioner, false), polymer, Transform3D.IDENTITY, name_root).set_meta("explode", offset)
		_add(&"block", _balance.shoe(tensioner, true), steel, Transform3D.IDENTITY, name_root + "Bolts").set_meta("explode", offset)
	var chain := MultiMeshInstance3D.new()
	chain.name = "BalanceDrive"
	chain.multimesh = _balance.chain_mesh()
	chain.material_override = steel
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chain.set_meta("explode", down + Vector3.LEFT * 0.14)
	_groups[&"block"].add_child(chain)
	for driven in [true, false]:
		var side := 1.0 if driven else -1.0
		var centre := Vector3(Balance.GEAR_X, Balance.SHAFT_Y, side * Balance.HALF_SPACING)
		var pivot := _pivot(&"block", Transform3D(Basis(), centre * MM), "BalanceShaftLeft" if driven else "BalanceShaftRight")
		var eccentric := _child(pivot, Balance.shaft(driven), steel)
		eccentric.name = "EccentricShaft"
		# The screw of the shaft without a sprocket sits 1.8 mm further back.
		if not driven: eccentric.set_meta("head_shift",Vector3.RIGHT*1.8*MM)
		_child(pivot, Balance.shaft_gear(driven), steel).name = "HelicalGear"
		if driven:
			_child(pivot, _balance.sprocket(true), steel, Transform3D(Basis(),
				Vector3.RIGHT * (Balance.DRIVE_X - Balance.GEAR_X) * MM)).name = "BalanceSprocket"
		pivot.set_meta("explode", down)
		# PL 9-164. The gears and the sprocket come off the front, then the
		# shafts leave through the opening of the rear cover.
		for part in pivot.get_children():
			part.set_meta("home",part.position)
			part.set_meta("explode",{"EccentricShaft":Vector3.RIGHT*.245,"HelicalGear":Vector3.LEFT*.035,"BalanceSprocket":Vector3.LEFT*.115}[String(part.name)])
		for part in pivot.get_children():
			part.layers |= SHAFT_LAYER
		_balance_shafts.append(pivot)


func _build_electrical(steel: Material) -> void:
	var plastic := M.make(Color("#20242a"),.08,.44)
	var brass := M.make(Color("#d6aa5f"),.74,.3)
	var materials := {"CrankSensor":plastic,"CamSensor":plastic,
		"CrankSensorPins":brass,"CamSensorPins":brass,
		"CrankSensorSeal":M.make(Color("#dc6b58"),.04,.58),
		"CamSensorGasket":M.make(Color("#38a892"),.04,.58)}
	var meshes := Sensors.crank_sensor()
	meshes.merge(Sensors.cam_sensor())
	for key in meshes:
		var head: bool = key.begins_with("CamSensor")
		var pull := Vector3.RIGHT*.128 if head else Vector3.FORWARD*.106
		_add(&"head" if head else &"block",meshes[key],materials.get(key,steel),
			Transform3D.IDENTITY,key).set_meta("explode",pull)


## PL 21-64, T850 Fig. 15. The three bolts attach to the transaxle case.
## PL 8F-37/38, Figs. 19–22. The solenoid and drive are at rest.
func _build_starter() -> void:
	var materials := {
		"StarterHousing":M.make(M.CAST_ALU,.62,.47),
		"StarterCase":M.make(Color("#161c25"),.56,.31),
		"StarterSteel":M.make(M.MACHINED_STEEL,.72,.39),
		"StarterBolts":M.make(M.FORGED_STEEL,.74,.41),
		"StarterInsulators":M.make(Color("#20242a"),.08,.44),
		"StarterTerminals":M.make(Color("#bd7342"),.79,.34),
		"StarterDrive":M.make(M.FORGED_STEEL,.72,.4),
		"StarterPinion":M.make(Color("#585753"),.74,.38)}
	var meshes := Compiled.parts("starter",Starter.build)
	for key in meshes:
		var part := _add(&"transmission",meshes[key],materials[key],Transform3D.IDENTITY,key)
		part.set_meta("section","starter")
		part.set_meta("explode",Vector3.RIGHT*.174)


func _build_rotating() -> void:
	var steel := M.make(M.FORGED_STEEL, 0.85, 0.3, false)
	var machined := M.make(M.MACHINED_STEEL, 0.95, 0.18, false)
	_crank = _pivot(&"rotating", Transform3D.IDENTITY, "Crankshaft")
	_child(_crank, Compiled.mesh("crank",RotatingParts.crankshaft), M.make(Color(0.3, 0.31, 0.33), 0.75, 0.52, false, .04)).name = "CrankForging"
	_child(_crank, RotatingParts.crank_journals(), machined).name = "CrankJournals"
	_child(_crank, RotatingParts.crank_key(), machined).name = "CrankKey"
	_child(_crank,Sensors.crank_target(),steel).name = "CrankTarget"
	_child(_crank, RotatingParts.crank_oil_holes(), M.make(Color(0.03, 0.03, 0.03), 0.2, 0.6, false))
	_child(_crank, _balance.sprocket(false), M.make(M.FORGED_STEEL, 0.72, 0.42, false),
		Transform3D(Basis(), Vector3(Balance.DRIVE_X, 0, 0) * MM)).name = "BalanceCrankSprocket"
	_child(_crank, Compiled.mesh("flywheel",RotatingParts.flywheel), M.make(M.FORGED_STEEL, 0.8, 0.4, false),
		Transform3D(Basis(), Vector3(RotatingParts.FLYWHEEL_X, 0, 0) * MM)).name = "Flywheel"
	_child(_crank,RotatingParts.driveplate_bolts(),steel).name = "DriveplateBolts"
	_child(_crank,RotatingParts.module_bolts(),steel).name = "ModuleBolts"

	var rod_mesh := RotatingParts.connecting_rod()
	var rod_hardware := RotatingParts.cap_screws()
	var shell := RotatingParts.rod_bearing()
	var rings := RotatingParts.rings()
	var piston_mesh := Compiled.mesh("piston",RotatingParts.piston)
	var pin_mesh := RotatingParts.wrist_pin()
	var locks := RotatingParts.pin_locks()
	for c in 4:
		var rod := _pivot(&"rotating", Transform3D.IDENTITY, "Rod%d" % (c + 1))
		_child(rod, rod_mesh, steel).name = "Forging%d" % (c+1)
		_child(rod, rod_hardware, machined).name = "RodHardware%d" % (c+1)
		_child(rod, shell, machined).name = "RodShell%d" % (c+1)
		_rods.append(rod)
		var pst := _pivot(&"rotating", Transform3D.IDENTITY, "Piston%d" % (c + 1))
		_child(pst, piston_mesh, M.make(M.PISTON_ALU, 0.56, 0.385, false))
		_child(pst, pin_mesh, machined,Transform3D(Basis(),Vector3.BACK*S.PIN_Z*MM)).name = "WristPin%d" % (c+1)
		_child(pst, locks, steel).name = "PinLocks%d" % (c+1)
		_child(pst, rings, machined).name = "RingPack%d" % (c+1)
		_pistons.append(pst)
		_per_cylinder[c].append_array([rod, pst])


func _build_valvetrain() -> void:
	var cam_mat := M.make(M.MACHINED_STEEL, 0.95, 0.22, false)
	for intake in [true, false]:
		var cc := Valvetrain.cam_center(intake)
		var cam := _pivot(&"cams", Transform3D(Basis(), Vector3(0, cc.x, cc.y) * MM), "IntakeCam" if intake else "ExhaustCam")
		_child(cam, Valvetrain.camshaft(intake), cam_mat)
		_child(cam, Valvetrain.camshaft_core(intake), M.make(Color(0.2, 0.2, 0.22), 0.7, 0.55, false)).name = "CamCore"
		if intake:
			_intake_cam = cam
			_cam_target = _pivot(&"cams",cam.transform,"MagnetMount")
			_child(_cam_target,Sensors.cam_target(),M.make(Color("#4b4946"),.21,.46,false)).name = "CamTarget"
			_target_screw = _child(_cam_target,Sensors.cam_screw(),cam_mat)
			_target_screw.name = "CamTargetScrew"
		else:
			_exhaust_cam = cam
	var vmesh := {true: Valvetrain.valve(true), false: Valvetrain.valve(false)}
	var spring := Valvetrain.spring_wire()
	var keeper := Valvetrain.retainer()
	var locks := Valvetrain.locks()
	var stem_seals := {true: BlockHead.stem_seal(true), false: BlockHead.stem_seal(false)}
	var seal_rubber := M.make(Color("#3a3c40"),.12,.6,false)
	var spring_steel := M.make(M.SPRING_STEEL, 0.7, 0.4, false)
	var follower := Valvetrain.finger_follower()
	var hla := Valvetrain.lash_adjuster()
	for c in 4:
		for intake in [true, false]:
			var dir := Valvetrain.valve_dir(intake)
			var b := _basis_along(dir)
			for k in 2:
				var seat := Valvetrain.seat(c, intake, k)
				var key := [c, intake, k]
				var v := _pivot(&"valvetrain", Transform3D(b, seat * MM), "Valve%d%s%d" % [c + 1, "I" if intake else "E", k])
				_child(v, vmesh[intake], M.make(M.VALVE_STEEL if intake else Color(0.55, 0.52, 0.48), 0.8, 0.35, false))
				_valves[key] = {"node": v, "seat": seat, "dir": dir, "lift": 0.0}
				var bottom := Valvetrain.spring_base(intake)
				var base := seat + dir * bottom
				var sp := _pivot(&"valvetrain", Transform3D(b, base * MM), "Spring%d%s%d" % [c + 1, "I" if intake else "E", k])
				_springs[key] = _child(sp, spring, spring_steel)
				var cap := _child(v, keeper, cam_mat, Transform3D(Basis(), Vector3.UP * (bottom + S.SPRING_INSTALLED) * MM))
				cap.name = "ValveRetainer"
				var lock := _child(v, locks, spring_steel, cap.transform)
				lock.name = "ValveLocks"
				var stem_seal := _child(_groups[&"valvetrain"], stem_seals[intake], seal_rubber, Transform3D(b, seat * MM))
				stem_seal.name = "StemSeal%d%s%d" % [c + 1, "I" if intake else "E", k]
				var inward := Valvetrain.inward(intake)
				var piv := Valvetrain.follower_pivot(c, intake, k)
				var hla_node := _child(_groups[&"valvetrain"], hla, M.make(M.MACHINED_STEEL, 0.9, 0.3, false), Transform3D(_basis_along(Valvetrain.lash_dir(intake)), piv * MM))
				hla_node.name = "Lash%d%s%d" % [c + 1, "I" if intake else "E", k]
				var fb := Basis.looking_at(inward, dir).orthonormalized()     # +Z from the adjuster toward the valve tip
				var fol := _pivot(&"valvetrain", Transform3D(fb, piv * MM), "Follower%d%s%d" % [c + 1, "I" if intake else "E", k])
				_child(fol, follower, M.make(M.FORGED_STEEL, 0.85, 0.35, false))
				_followers[key] = {"node": fol, "basis": fb, "pos": piv, "dir": dir, "inward": inward}
				_per_cylinder[c].append_array([v, sp, fol, hla_node, stem_seal])
				_valves[key].merge({"cap":cap,"cap_home":cap.position,"locks":lock,"stem_seal":stem_seal,"stem_seal_home":stem_seal.position,"spring":sp,"spring_home":sp.position,"lash":hla_node,"lash_home":hla_node.position,"lash_dir":Valvetrain.lash_dir(intake).normalized(),"follower":fol,"follower_home":fol.position})


## The valves drop out of the chambers along their own guides. Springs,
## retainers, lash adjusters and followers leave the head upwards, each on
## its axis, below the rising camshafts.
func _spread_valves() -> void:
	var t := _exploded
	for key in _valves:
		var v: Dictionary = _valves[key]
		var dir: Vector3 = v.dir
		var drop := .150*t
		v.node.position = (Vector3(v.seat)-dir*float(v.lift))*MM-dir*drop
		v.stem_seal.position = v.stem_seal_home+dir*.036*t
		v.cap.position = v.cap_home+Vector3.UP*(drop+.096*t)
		v.locks.position = v.cap_home+Vector3.UP*(drop+.106*t)
		v.spring.position = v.spring_home+dir*.080*t
		v.lash.position = v.lash_home+Vector3(v.lash_dir)*.074*t
		v.follower.position = v.follower_home+Vector3.UP*.122*t


func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := Vector3.RIGHT
	var z := x.cross(y).normalized()
	return Basis(x, y, z).orthonormalized()


func _build_belt() -> void:
	var belt_mat := M.make(M.BELT_RUBBER, 0.0, 0.8, false)
	_add(&"belt", Timing.belt(), belt_mat, Transform3D.IDENTITY, "TimingBelt")
	_belt_teeth = Timing.belt_teeth()
	var teeth := MultiMeshInstance3D.new()
	teeth.name = "TimingBeltTeeth"
	teeth.multimesh = _belt_teeth
	teeth.material_override = belt_mat
	_groups[&"belt"].add_child(teeth)
	_add(&"belt", BlockHead.timing_backplate(), M.make(Color(0.1, 0.1, 0.11), 0.05, 0.6), Transform3D.IDENTITY, "TimingBackplate")
	var steel := M.make(M.MACHINED_STEEL, 0.9, 0.3, false)
	var seats := Timing.fixed()
	_add(&"belt",seats.cast,M.make(M.CAST_ALU,0.65,0.47),Transform3D.IDENTITY,"TimingMounts")
	_add(&"belt",seats.steel,M.make(Color("#9a958f"),.8,.38),Transform3D.IDENTITY,"TimingTensionerPlate")
	_add(&"belt",seats.spring,M.make(M.SPRING_STEEL,.72,.42),Transform3D.IDENTITY,"TimingTensionerSpring")
	_add(&"belt",BlockHead.cover_screws(false),steel,Transform3D.IDENTITY,"TimingBackplateBolts")
	_add(&"belt",seats.bolts,steel,Transform3D.IDENTITY,"TimingSpindles")
	_add(&"belt",seats.seals,M.make(M.BELT_RUBBER,0.04,0.5),Transform3D.IDENTITY,"CamSeals")
	var cam_gear := M.make(Color("#8a7763"), 0.62, 0.5, false)
	var pulley := M.make(Color(0.19, 0.20, 0.22), 0.7, 0.4, false)
	var rolled := M.make(Color("#b0a99f"), 0.82, 0.32, false)
	for p in Valvetrain.belt_pulleys():
		var c: Vector2 = p["c"]
		var piv := _pivot(&"belt", Transform3D(Basis(), Vector3(Valvetrain.BELT_X, c.x, c.y) * MM), String(p["name"]))
		var mesh: Mesh
		var mat := steel
		match String(p["name"]):
			"intake_cam", "exhaust_cam":
				mesh = Timing.cam_sprocket(p.name=="exhaust_cam")
				mat = cam_gear
				_child(piv,Timing.cam_mark(p.name=="exhaust_cam"),M.make(Color("#e6cf3a"),0,.6,false)).name = "CamMark"
			"crank":
				mesh = Timing.crank_sprocket()
			"water_pump":
				mesh = Timing.pump_sprocket()
				mat = M.make(Color("#6f7379"),0.68,0.45,false)
			"idler":
				mesh = Timing.idler_shell()
				mat = rolled
				_child(piv,Timing.idler_seal(),M.make(Color("#4b2118"),.03,.5,false)).name = "IdlerSeal"
			_:
				mesh = Timing.tensioner_shell()
				mat = rolled
				_child(piv,Timing.tensioner_seal(),M.make(Color("#1c2c4e"),.03,.5,false)).name = "TensionerSeal"
		var wheel := _child(piv, mesh, mat)
		if p.name=="water_pump":
			wheel.name = "WaterPumpSprocket"
			_pumps.install_water(self,piv)
		if p.name=="crank":
			var seat := Transform3D(Basis(),Vector3.RIGHT*(Accessories.DAMPER_X-Valvetrain.BELT_X)*MM)
			_child(piv,BlockHead.crank_damper(),pulley,seat).name = "CrankDamper"
			_child(piv,BlockHead.damper_bond(),belt_mat,seat).name = "DamperBond"
		if p.name.ends_with("_cam"):
			_child(piv,Timing.cam_bolt(),M.make(Color("#2e3034"),0.62,0.45,false)).name="CamSprocketBolt"
		_pulleys[p["name"]] = {"node": piv, "r": p["r"]}
	for piece in _groups[&"belt"].get_children():
		if piece.name.begins_with("Timing") or piece.name==&"CamSeals" or _pulleys.has(String(piece.name)):
			piece.set_meta("timing_seat",piece.position.x)
	# front-end accessory drive (serpentine belt off the crank damper)
	_add(&"belt", Accessories.belt(), belt_mat, Transform3D.IDENTITY, "AccessoryBelt")
	_add(&"belt", Accessories.belt(Accessories.gen_pulleys(), Accessories.GEN_PLANE_X), belt_mat, Transform3D.IDENTITY, "GeneratorBelt")
	var acc: Dictionary = Compiled.parts("accessories_bodies", Accessories.bodies)
	var finishes := {"Housing":M.make(M.CAST_ALU,.6,.5),"Detail":M.make(Color("#151617"),.2,.6),
		"Bolts":M.make(M.MACHINED_STEEL,.85,.35)}
	for unit in ["Generator","AC"]:
		for key in finishes:
			_add(&"ac_compressor" if unit=="AC" else &"belt",acc[unit][key],finishes[key],Transform3D.IDENTITY,unit+key)
	_add(&"belt", acc["bracket"], M.make(M.CAST_ALU, 0.65, 0.52), Transform3D.IDENTITY, "GeneratorBracket")
	const GeneratorMount = preload("res://scripts/parts/generator_mount.gd")
	_add(&"belt",GeneratorMount.ARM,M.make(M.CAST_ALU,.65,.52),Transform3D.IDENTITY,"GeneratorAdjuster")
	_add(&"belt",Compiled.mesh("generator_shield",GeneratorMount.shield),M.make(Color("#8d8b86"),.72,.42),Transform3D.IDENTITY,"GeneratorShield")
	_add(&"belt",GeneratorMount.shield_screws(),M.make(M.MACHINED_STEEL,.85,.35),Transform3D.IDENTITY,"GeneratorShieldScrews")
	_add(&"belt", acc["alu"], M.make(M.CAST_ALU, 0.6, 0.5), Transform3D.IDENTITY, "Accessories")
	_add(&"belt", acc["dark"], M.make(Color(0.08, 0.08, 0.09), 0.2, 0.6), Transform3D.IDENTITY, "AccessoryDetail")
	_add(&"belt", acc["steel"], M.make(M.MACHINED_STEEL, 0.85, 0.35), Transform3D.IDENTITY, "AccessoryBolts")
	_add(&"belt",acc["copper"],M.make(Color("#a96639"),.78,.39),Transform3D.IDENTITY,"AccessoryWindings")
	_add(&"belt",acc["locks"],M.make(Color("#90251c"),.08,.50),Transform3D.IDENTITY,"AccessoryLocks")
	var ps := Compiled.parts("accessories_power_steering", Accessories.power_steering)
	_add(&"belt", ps["body"], M.make(Color("#35373b"), 0.63, 0.53), Transform3D.IDENTITY, "PowerSteeringPump")
	_add(&"belt", ps["tank"], M.make(Color("#24262a"), 0.05, 0.52), Transform3D.IDENTITY, "PowerSteeringReservoir")
	_add_filler_cap(&"belt","PowerSteeringCap",FluidCaps.steering(),Transform3D(Basis(Quaternion(Vector3.UP,Accessories.RESERVOIR_UP.normalized())),Accessories.RESERVOIR_LIP*MM),.095)
	_add(&"belt", ps["hardware"], steel, Transform3D.IDENTITY, "PowerSteeringHardware")
	_add(&"belt", ps["support"], M.make(Color("#999a9b"), 0.58, 0.49), Transform3D.IDENTITY, "PowerSteeringSupport").set_meta("explode",Vector3.FORWARD*.052)
	var out := Basis(Vector3(0, 0, 1), PI / 2)
	for p in Accessories.all_pulleys():
		if p["name"] in ["acc_crank", "gen_crank"]:
			continue
		var piv := _pivot(&"ac_compressor" if p.name=="ac" else &"belt", Transform3D(Basis(), Accessories.pulley_center(p["name"]) * MM), String(p["name"]))
		if p["name"] == "ps_pump":
			_child(piv, Accessories.power_steering_pulley(), M.make(Color("#2a2b30"), 0.72, 0.37, false), Transform3D(out, Vector3.ZERO))
		else:
			var generator: bool = p["name"] == "alternator"
			_child(piv, Accessories.ribbed_pulley(p["r"], 16.0 if generator else 22.5 if p.get("back",false) else 24.0,
				p.get("back", false)), M.make(Color("#25282c"),0.08,0.49,false) if p.name=="acc_tensioner" else pulley, Transform3D(out, Vector3.ZERO))
			if generator:
				_child(piv,Accessories.generator_rotor(),M.make(M.MACHINED_STEEL,.85,.35,false)).name="GeneratorFanAndNut"
			elif p.name=="ac":
				_child(piv,Accessories.clutch_plate(),M.make(Color("#45464a"),0.7,0.44,false),Transform3D(out,Vector3.ZERO))
				_child(piv,Accessories.clutch_hardware(),M.make(M.MACHINED_STEEL,.85,.35,false),Transform3D(out,Vector3.ZERO)).name="ClutchHardware"
		_pulleys[p["name"]] = {"node": piv, "r": p["r"], "acc": true, "back": p.get("back", false)}


func _build_turbo() -> void:
	var ni := M.make(M.NI_RESIST, 0.55, 0.56, true, .05)
	var alu := M.make(M.COMPRESSOR_ALU, 0.8, 0.3)
	_add(&"exhaust", TurboParts.exhaust_manifold(), ni, Transform3D.IDENTITY, "ExhaustManifold").lod_bias = 2.0
	_manifold_gaskets.append(_add(&"exhaust", BlockHead.manifold_gasket(false),
		M.make(Color("#c8c4b9"),.49,.42,true,.08),Transform3D.IDENTITY,"ExhaustManifoldGasket"))
	var casting := preload("res://scripts/parts/manifold_casting.gd")
	var clamp_steel := M.make(Color("#93908b"),0.78,0.36)
	_add(&"exhaust",casting.band(),clamp_steel,Transform3D.IDENTITY,"TurbineClamp").set_meta("explode",Vector3(0.072,0.105,0))
	_add(&"turbo", TurboParts.surge_valve(), M.make(Color(0.64, 0.71, 0.75), 0.78, 0.35), Transform3D.IDENTITY, "SurgeValve")
	_add(&"turbo", TurboParts.surge_valve_bolts(), M.make(Color(0.56, 0.50, 0.33), 0.82, 0.38), Transform3D.IDENTITY, "SurgeValveBolts")
	_add(&"exhaust", TurboParts.outlet_housing(), M.make(Color(0.36, 0.34, 0.31), 0.5, 0.7), Transform3D.IDENTITY, "O2Housing").set_meta("outlet",true)
	_add(&"exhaust", Compiled.mesh("converter",TurboParts.downpipe), M.make(Color(0.42, 0.40, 0.38), 0.7, 0.45), Transform3D.IDENTITY, "Downpipe").set_meta("outlet",true)
	_add(&"exhaust", TurboParts.exhaust_joint_hardware(), M.make(M.MACHINED_STEEL, 0.72, 0.52), Transform3D.IDENTITY, "ExhaustJointHardware")
	# PL 11-8 Fig 11, 11-13 Fig 23. Separate the upper attachments
	# across the casting, the lower studs away from the rear wall.
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	var brace_material:=M.make(Color("#555256"),.7,.5)
	var supports:=Compiled.parts("exhaust_support",Supports.hot)
	for part:String in supports:
		_add(&"exhaust",supports[part],brace_material if part.ends_with("Support") else clamp_steel,
			Transform3D.IDENTITY,part).set_meta("hot_support",true)
	# PL 11-7 Fig. 9. Keep the three captive studs distinct from
	# their removable nuts, the flag nut, bolt and sealing gasket.
	var outlet:=Compiled.parts("elbow_connections",TurboParts.outlet_parts)
	var outlet_steel:=M.make(M.MACHINED_STEEL,.72,.52)
	for part:String in outlet:
		_add(&"exhaust",outlet[part],brace_material if part=="OutletGasket" else outlet_steel,
			Transform3D.IDENTITY,part).set_meta("outlet",true)
	var sheet:=M.make(Color(.60,.59,.56),.72,.46,true,.06)
	_add(&"shields",HeatShields.UPPER,sheet,Transform3D.IDENTITY,"UpperHeatShield").set_meta("explode",Vector3(0,.12,.10))
	_add(&"shields",HeatShields.LOWER,sheet,Transform3D.IDENTITY,"LowerHeatShield").set_meta("explode",Vector3(0,.0,.16))
	_add(&"shields",HeatShields.screws(),clamp_steel,Transform3D.IDENTITY,"HeatShieldScrews").set_meta("explode",Vector3(0,.06,.24))
	_add(&"turbo", Compiled.mesh("turbo_center",TurboParts.center_housing), M.make(Color(0.5, 0.5, 0.52), 0.75, 0.4), Transform3D.IDENTITY, "CHRA")
	# MHI 49377-00220 pattern. Separate the thrust stack, journals and
	# wire rings on their common axis while retaining turbine and shaft.
	var internals:=Compiled.parts("turbo_kit",TurboParts.cartridge_parts)
	var centre:=Transform3D(Basis.IDENTITY,TurboParts.CENTER*MM)
	var bronze:=M.make(Color("#c0914b"),.78,.32)
	var ring:=M.make(Color("#343942"),.82,.39)
	var seal:=M.make(M.BELT_RUBBER,.02,.71)
	var polished:=M.make(M.MACHINED_STEEL,.85,.28,false)
	for key:String in internals:
		var finish:=polished
		if key in TurboParts.BRONZE_KEYS: finish=bronze
		elif key.ends_with("OSeal"): finish=seal
		elif key.ends_with("Clip") or key.ends_with("Seal"): finish=ring
		elif key=="TurboHeatShield": finish=clamp_steel
		elif key=="TurboSealPlate": finish=alu
		var piece:=_add(&"turbo",internals[key],finish,centre,key)
		piece.set_meta("chra_internal",true)
		if key in TurboParts.ROTOR_KEYS:
			piece.set_meta("spin_shaft",true)
			_cartridge_rotor.append(piece)
	var housing := _add(&"turbo",Compiled.mesh("compressor",TurboParts.compressor_housing),alu,Transform3D.IDENTITY,"CompressorHousing")
	housing.lod_bias = 1.75
	_add(&"turbo",TurboParts.snap_ring(),clamp_steel,centre,"CompressorSnapRing")
	_add(&"turbo",TurboParts.compressor_fittings(),M.make(Color("#c08b39"),.78,.32),Transform3D.IDENTITY,"BoostFittings")
	_add(&"turbo",TurboParts.compressor_plate(),M.make(Color("#3b4146"),.59,.42),Transform3D.IDENTITY,"CompressorPlate")
	var ident := TextMesh.new()
	ident.text = "TD04LR"
	ident.font = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
	ident.pixel_size = .000098
	ident.font_size = 51
	ident.depth = .00018
	var baseline := TurboParts.id_basis()
	var anchor := (TurboParts.ID_CENTER+TurboParts.ID_NORMAL*.70)*MM-baseline*ident.get_aabb().get_center()
	_add(&"turbo",ident,alu,Transform3D(baseline,anchor),"CompressorMark")
	_add(&"turbo",TurboParts.wastegate_actuator(),M.make(Color(.69,.72,.73),.78,.33),Transform3D.IDENTITY,"WastegateActuator")
	_add(&"turbo",TurboParts.wastegate_actuator_bolts(),clamp_steel,Transform3D.IDENTITY,"WastegateActuatorBolts")
	var link := M.make(Color("#a0a09a"),0.84,0.29,false)
	_wg_rod = _add(&"turbo",TurboParts.wastegate_rod(),link,TurboParts.rod_pose(0),"WastegateRod")
	var spindle := Transform3D(TurboParts.WG_FRAME,TurboParts.WG_SHAFT*MM)
	_wg_lever = _add(&"exhaust",TurboParts.wastegate_lever(),ni,spindle,"WastegateLever")
	var pipes := Compiled.parts("turbo_pipes",TurboParts.plumbing)
	for key in pipes:
		var mat := M.make(Color("#798082"),0.78,0.33)
		match key:
			"TurboDrainHose","TurboReturnHose","TurboWaterHose": mat = seal
			"TurboWaterUnion","TurboOilUnion": mat = M.make(Color("#b88650"),0.76,0.36)
			"TurboDrainGasket": mat = M.make(Color("#535557"),.29,.64)
			"TurboSupplyInnerSeal","TurboSupplyOuterSeal","TurboReturnInnerSeal","TurboReturnOuterSeal","TurboTopInnerSeal","TurboTopOuterSeal":
				mat = M.make(Color("#bd7647"),.81,.34)
			"TurboDrainSleeve": mat = M.make(Color("#b2a487"),0.22,0.73)
			"TurboWaterReturn": mat = M.make(Color("#363b3d"),0.49,0.4)
		var piece:=_add(&"turbo",pipes[key],mat,Transform3D.IDENTITY,key)
		var oil:bool=key.begins_with("TurboOil") or key.begins_with("TurboTop") or key.begins_with("TurboDrain")
		piece.set_meta("turbo_circuit","oil" if oil else "water")
	_compressor_wheel = _pivot(&"turbo", TurboParts.compressor_wheel_xf(), "CompressorWheel")
	_child(_compressor_wheel, Compiled.mesh("impeller",TurboParts.compressor_wheel), M.make(M.COMPRESSOR_ALU, 0.9, 0.2, false))
	_turbine_wheel = _pivot(&"turbo", TurboParts.turbine_wheel_xf(), "TurbineWheel")
	_child(_turbine_wheel, Compiled.mesh("turbine",TurboParts.turbine_wheel), M.make(Color(0.55, 0.5, 0.45), 0.85, 0.35, false))
	for child in _groups[&"turbo"].get_children():
		if child==_wg_rod or pipes.has(String(child.name)): continue
		child.set_meta("cartridge_home",child.position)
	_wg_flapper = _pivot(&"exhaust", spindle, "WastegateFlapper")
	_child(_wg_flapper, TurboParts.wastegate_flapper(), M.make(M.FORGED_STEEL, 0.8, 0.4, false))


# Independent rigid parts. Preserve the local socket axes when separating
# the locks, wiring ends, retaining clips, injectors and the feed rail.
func _build_fuel() -> void:
	var rubber := M.make(Color("#242427"),0.08,0.58)
	var nylon := M.make(Color("#25262c"),0.13,0.43)
	var blue := M.make(Color("#317da8"),0.08,0.45)
	var shell := M.make(Color("#414349"),0.1,0.52)
	var copper := M.make(Color("#c0995b"),0.74,0.35)
	var metal := M.make(M.MACHINED_STEEL,0.76,0.37)
	var red := M.make(Color("#b33a25"),0.14,0.49)
	var sensor := MapSensor.parts()
	var mount := MapSensor.frame()
	var map := _pivot(&"intake",mount,"MAPSensor")
	map.set_meta("explode",MAP_TRAVEL)
	_child(map,sensor.body,nylon).name="MAPHousing"
	_child(map,sensor.pins,copper).name="MAPContacts"
	_child(map,sensor.seal,blue).name="MAPSeal"
	_add(&"intake",sensor.screws,metal,mount,"MAPBolts").set_meta("explode",MAP_TRAVEL)
	var map_plug := _pivot(&"intake",mount,"MAPPlug")
	map_plug.set_meta("explode",MAP_TRAVEL)
	_child(map_plug,sensor.plug,M.make(Color("#c4af87"),0.06,0.5)).name="MAPConnector"
	_child(map_plug,sensor.lock,red).name="MAPLatch"
	_child(map_plug,sensor.cap,nylon).name="MAPPlugCap"
	_child(map_plug,sensor.contacts,copper)
	_child(map_plug,sensor.boots,rubber).name="MAPBoots"
	_add(&"intake",Fuel.rail(),metal,Transform3D.IDENTITY,"FuelRail").set_meta("explode",Fuel.AXIS*0.138)
	_add(&"intake",Fuel.rail_screws(),metal,Transform3D.IDENTITY,"FuelRailScrews").set_meta("explode",-Fuel.EAR_FRAME.z*.032)
	_add(&"intake",Fuel.rail_cap(),nylon,Transform3D.IDENTITY,"FuelRailCap").set_meta("explode",Vector3.RIGHT*.03)
	var parts := Compiled.parts("injector",Fuel.injector)
	var injectors := _pivot(&"intake",Transform3D.IDENTITY,"FuelInjectors")
	var plugs := _pivot(&"intake",Transform3D.IDENTITY,"InjectorPlugs")
	var clips := _pivot(&"intake",Transform3D.IDENTITY,"InjectorClips")
	for group in [injectors,plugs,clips]: group.set_meta("explode",Fuel.AXIS*0.064)
	for c in 4:
		var xf := Transform3D(Fuel.aim(Fuel.AXIS),Fuel.tip(c)*MM)
		var unit := Node3D.new()
		unit.name = "Injector%d" % (c+1)
		unit.transform = xf
		injectors.add_child(unit)
		_child(unit,parts.body,nylon).name="Moulding"
		_child(unit,parts.steel,metal).name="NozzleAndPins"
		_child(unit,parts.blue,blue).name="BandAndInletSeal"
		_child(unit,parts.seal,rubber).name="LowerSeal"
		var clip := _child(clips,parts.clip,metal,xf)
		clip.name="Clip%d" % (c+1)
		if c==3:
			# The last fork opens inboard and slides away from the strap.
			clip.rotate_object_local(Vector3.UP,PI)
			_rail_end_clip = clip
		var plug := _child(plugs,parts.plug,shell,xf)
		plug.name="Plug%d" % (c+1)
		var lock := _child(plugs,parts.lock,red,xf)
		var contacts := _child(plugs,parts.contacts,copper,xf)
		var boots := _child(plugs,parts.boots,rubber,xf)
		lock.name = "PlugLock%d"%(c+1)
		contacts.name = "PlugPins%d"%(c+1)
		boots.name = "PlugBoot%d"%(c+1)
		_per_cylinder[c].append_array([unit,plug,lock,contacts,boots,clip])


var _complete_wheel: Mesh
var _bare_wheel: Mesh
const Spread = preload("res://scripts/parts/inspection_spread.gd")
var spread: Spread
const AxleDrive = preload("res://scripts/parts/axle_drive.gd")
var _axles := AxleDrive.new()
var _transmission := preload("res://scripts/parts/t850_motion.gd").new()

func _build_steering() -> void:
	for parts in [Compiled.parts("pas_pump",Steering.Pump.build),Compiled.parts("steering",Steering.build),Compiled.parts("pas_mount",Steering.Mount.build)]:
		for key:String in parts:
			var item:Array = parts[key]
			var group := &"intercooler" if key.begins_with("HotPipe") else &"belt"
			var mi := _add(group,item[0],M.make(item[1],item[2],.44),Transform3D.IDENTITY,key)
			mi.set_meta("explode",Vector3.ZERO)


const RadLines = preload("res://scripts/parts/radiator_hoses.gd")
var _fan_rotors:Array[MeshInstance3D]=[]
var _poppet:MeshInstance3D # opens with the thermostat of Engine Lab
const RadFans = preload("res://scripts/parts/radiator_fans.gd")
const CabinHeat = preload("res://scripts/parts/heater_hoses.gd")
const Feed = preload("res://scripts/parts/fuel_feed.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Climate = preload("res://scripts/parts/ac_plumbing.gd")


func _build_line_parts(parts:Dictionary,section:=&"") -> void:
	for id:String in parts:
		var item:Array=parts[id]
		var group:=Climate.group_for(id) if section==&"" else section
		var material:=M.make(item[1],item[2],.42 if item[2]>.3 else .56)
		var mi:=_add(group,item[0],material,Transform3D.IDENTITY,id)
		mi.set_meta("explode",item[3])
		if id in ["RadiatorFanLeft","RadiatorFanRight"]:
			mi.set_meta("fan_center",(RadFans.RH if id=="RadiatorFanRight" else RadFans.LH)*MM)
			mi.set_meta("home",Vector3.ZERO)
			_fan_rotors.append(mi)


func _build_vehicle_lines() -> void:
	_build_line_parts(Compiled.parts("climate_build", Climate.build))
	_build_line_parts(Feed.build(),&"fuel_line")
	_build_line_parts(Compiled.parts("cabinheat_build", CabinHeat.build),&"heater")
	_build_line_parts(Compiled.parts("radlines_core_build", RadLines.Core.build),&"radiator")
	_build_line_parts(Compiled.parts("radfans_build", RadFans.build),&"radiator")
	_build_line_parts(Compiled.parts("radlines_build", RadLines.build),&"radiator")
	_groups[&"radiator"].visible=false
	_groups[&"heater"].visible=false
	_groups[&"ac_cores"].visible=false
	_groups[&"ac_lines"].visible=false


func _build_transmission() -> void:
	# The lower bridge is also the pipe and hydraulic line support.
	# Give it a single home shared by all three visibility switches.
	var collar := Node3D.new()
	collar.name = "collar"
	$Factory.add_child(collar)
	_groups[&"collar"] = collar
	_complete_wheel = _crank.get_node("Flywheel").mesh
	_bare_wheel = Compiled.mesh("drive_plate",RotatingParts.flywheel.bind(false))
	_groups[&"transmission"].visible = false
	var builders := {
		"case": preload("res://scripts/parts/t850_case.gd"),
		"shield": preload("res://scripts/parts/flywheel_shield.gd"),
		"clutch": preload("res://scripts/parts/t850_clutch.gd"),
		"gears": preload("res://scripts/parts/t850_gears.gd"),
		"shift": preload("res://scripts/parts/t850_shift.gd"),
		"quaife": preload("res://scripts/parts/t850_quaife.gd"),
	}
	for section in builders:
		# The cover plate, collar and brace are drawn on the engine.
		var source:Callable = builders[section].build
		if section=="clutch": source=BoxFit.build.bind(source,builders[section].on_engine)
		elif section!="shield": source=BoxFit.build.bind(source)
		var parts := Compiled.parts("t850_" + section, source)
		for key in parts:
			var item: Array = parts[key]
			var casting:bool = key in ["T850StructuralCollar","T850Bellhousing","T850Case","T850EndHousing","T850DiffCover","T850DiffCradle","T850Extension"]
			var surface := M.make(item[1],item[2],.54 if casting else .39,true,.68 if casting else -1.0)
			var shared:bool = key in ["T850StructuralCollar","T850CollarStuds"]
			var mi := _add(&"collar" if shared else &"transmission",item[0],surface,Transform3D.IDENTITY,key)
			mi.set_meta("section",section)
			var turn:=Basis.IDENTITY if section=="shield" else BoxFit.turn()
			mi.set_meta("inspection_pull",turn*item[3])
			mi.set_meta("explode",turn*_transmission.takeoff(section,key,item[3]))
	_build_starter()
	_transmission.bind(_groups[&"transmission"])
	var mounts := Compiled.parts("powertrain_mounts",preload("res://scripts/parts/t850_mounts.gd").build)
	for key in mounts:
		var group := &"engine_mount" if key.begins_with("EngineMount") or key.begins_with("StrutGround") else &"trans_mount"
		var item:Array = mounts[key]
		var node := _add(group,item[0],M.make(item[1],item[2],.45),Transform3D.IDENTITY,key)
		node.set_meta("explode",item[3])
		_groups[group].visible=false



func _build_induction() -> void:
	var alu := M.make(M.CAST_ALU, 0.75, 0.35)
	_add(&"intake", Compiled.mesh("inductionparts_intake_manifold", InductionParts.intake_manifold), alu, Transform3D.IDENTITY, "IntakeManifold")
	# PL 9-155 Fig 124. Lower eye is captured by the starter's middle bolt.
	const Supports = preload("res://scripts/parts/manifold_supports.gd")
	_add(&"intake", Supports.intake_stay(), M.make(Color("#49494b"),.73,.42),
		Transform3D.IDENTITY, "IntakeSupport").set_meta("explode",Vector3.LEFT*.035)
	_add(&"intake", Supports.intake_screw(), M.make(M.FORGED_STEEL,.74,.41),
		Transform3D.IDENTITY, "IntakeSupportBolt").set_meta("explode",Vector3.LEFT*.082)
	_add(&"intake",InductionParts.intake_manifold_bolts(),M.make(M.MACHINED_STEEL,.72,.52),Transform3D.IDENTITY,"IntakeManifoldBolts").set_meta("explode",Vector3.FORWARD*.04)
	_manifold_gaskets.append(_add(&"intake", BlockHead.manifold_gasket(true),
		M.make(Color("#a2a7aa"),.52,.46,true,.08),Transform3D.IDENTITY,"IntakeManifoldGasket"))
	_add(&"intake", InductionParts.pcv_nipple(), M.make(Color("#a8a59a"),.76,.32), Transform3D.IDENTITY, "PCVNipple")
	const Throttle = preload("res://scripts/parts/throttle_unit.gd")
	var travel := InductionParts.TB_TRAVEL
	var iac_travel := travel+Throttle.plate_xf().basis.x*0.071
	var idle := Throttle.idle_motor()
	var black := M.make(M.BLACK_PLASTIC,.14,.41)
	var steel := M.make(M.VALVE_STEEL,.78,.3)
	_add(&"intake",idle.motor,M.make(M.VALVE_STEEL,0.66,0.38),Transform3D.IDENTITY,"IdleAirMotor").set_meta("explode",iac_travel)
	_add(&"intake",idle.connector,black,Transform3D.IDENTITY,"IdleAirConnector").set_meta("explode",iac_travel)
	var seal := M.make(Color("#2a2b2e"), 0.08, 0.6)
	_add(&"intake",Throttle.spacer(),alu,Transform3D.IDENTITY,"ThrottleSpacer").set_meta("explode",travel*0.48)
	_add(&"intake",Throttle.ring(),seal,Transform3D.IDENTITY,"ThrottleAdapterRing").set_meta("explode",travel*0.48)
	_add(&"intake",Throttle.gasket(),M.make(Color("#645e55"),.05,.76),Transform3D.IDENTITY,"ThrottleGaskets").set_meta("explode",travel*.72)
	_add(&"intake",Throttle.body(),alu,Transform3D.IDENTITY,"ThrottleBody").set_meta("explode",travel)
	_add(&"intake",Throttle.hardware(),steel,Transform3D.IDENTITY,"ThrottleHardware").set_meta("explode",travel)
	var tps := Throttle.sensor()
	_add(&"intake",tps.plastic,black,Transform3D.IDENTITY,"ThrottleSensors").set_meta("explode",travel)
	_add(&"intake",tps.pins,steel,Transform3D.IDENTITY,"ThrottleTPSPins").set_meta("explode",travel)
	var cable := Throttle.cable_bracket()
	_add(&"intake",cable.steel,M.make(Color("#8f9296"),.7,.42),Transform3D.IDENTITY,"ThrottleCableBracket").set_meta("explode",travel)
	_add(&"intake",cable.boot,black,Transform3D.IDENTITY,"ThrottleCableBoot").set_meta("explode",travel)
	_add(&"intake",Throttle.sleeve(),M.make(Color("#b3261c"),0.05,0.5),Transform3D.IDENTITY,"ThrottleSleeve").set_meta("explode",travel)
	_throttle_return = _add(&"intake",Throttle.returns(),M.make(Color("#aaa28d"),.74,.31,false),Throttle.plate_xf(),"ThrottleReturn")
	_throttle_return.set_meta("explode",travel)
	_throttle_plate = _pivot(&"intake",Throttle.plate_xf(),"ThrottlePlate")
	_throttle_plate.set_meta("explode",travel)
	_child(_throttle_plate,Throttle.plate(),M.make(Color("#c9c7bf"),0.7,0.34,false))
	var linkage := Throttle.linkage()
	_child(_throttle_plate,linkage.cam,M.make(Color("#242328"),0.1,0.41,false)).name="ThrottleCam"
	_child(_throttle_plate,linkage.lever,M.make(Color("#2b2c31"),0.5,0.44,false)).name="ThrottleLever"
	_child(_throttle_plate,Throttle.spindle(),M.make(Color("#26272b"),.45,.4,false)).name="ThrottleShaft"
	_child(_throttle_plate,Throttle.plate_screws(),M.make(Color("#b99a52"),0.74,0.33,false))
	var rubber := M.make(Color("#2b2e32"),.01,.7)
	_add(&"intake",PCV.hose(),rubber,Transform3D.IDENTITY,"PCVHose")
	_add(&"intake",PCV.clips(),M.make(Color("#65686b"),.7,.4),Transform3D.IDENTITY,"PCVClips").set_meta("explode",InductionParts.pcv_axis()*.03)
	_build_air_cleaner()
	_build_fuel()
	var booster:Dictionary=preload("res://scripts/parts/booster_line.gd").build()
	for id in booster:
		var run := _add(&"intake",booster[id][0],M.make(booster[id][1],booster[id][2],.6),Transform3D.IDENTITY,id)
		if id!="BoosterNipple": run.set_meta("explode",Vector3(-.02,.85,.22))
	_add(&"covers", InductionParts.crankcase_hoses(), M.make(M.BLACK_PLASTIC, 0.0, 0.72),
		Transform3D.IDENTITY, "CrankcaseHoses").set_meta("explode",Vector3.BACK*.022)
	_add(&"covers",PCV.breather_clip(),M.make(Color("#8a8a84"),.7,.4),Transform3D.IDENTITY,"BreatherClip").set_meta("explode",Vector3.BACK*.022)
	_add(&"intercooler", Compiled.mesh("chargecooler_core", ChargeCooler.core), M.make(M.CAST_ALU, 0.8, 0.4), Transform3D.IDENTITY, "Intercooler")
	_add(&"intercooler", ChargeCooler.tanks(), M.make(M.CAST_ALU, 0.8, 0.4), Transform3D.IDENTITY, "IntercoolerTanks")
	var mount_finish:=M.make(M.MACHINED_STEEL,.72,.48)
	_add(&"intercooler",ChargeCooler.studs(),mount_finish,Transform3D.IDENTITY,"IntercoolerStuds")
	_add(&"intercooler",ChargeCooler.nuts(),mount_finish,Transform3D.IDENTITY,"IntercoolerNuts").set_meta("explode",Vector3.FORWARD*.042)
	_add(&"intercooler", Compiled.mesh("chargecooler_fins", ChargeCooler.fins), M.make(Color(0.35, 0.36, 0.37), 0.6, 0.7), Transform3D.IDENTITY, "IntercoolerFins")
	_add(&"intercooler", ChargeHoses.hot_tube(), M.make(M.BLACK_PLASTIC, 0.15, 0.5), Transform3D.IDENTITY, "ChargePipes").set_meta("explode",Vector3.ZERO)
	_add(&"intercooler", ChargeHoses.cold_hose(), M.make(M.BELT_RUBBER, 0.0, 0.65), Transform3D.IDENTITY, "ColdChargePipe")
	var charge := Compiled.parts("chargeinsert_build", ChargeInsert.build)
	for key in charge:
		var item:Array = charge[key]
		var mi := _add(&"intercooler",item[0],M.make(item[1],item[2],.48),Transform3D.IDENTITY,key)
		var pull := ChargeInsert.pull(key)
		if pull != Vector3.ZERO: mi.set_meta("explode",pull)
	var coupler_rubber := M.make(M.BLACK_PLASTIC, 0.0, 0.7)
	var clamp_finish := M.make(M.MACHINED_STEEL, 0.8, 0.38)
	_add(&"intercooler", ChargeHoses.hot_hose(), coupler_rubber, Transform3D.IDENTITY, "Couplers")
	_add(&"intercooler", ChargeHoses.hot_braid(), M.make(Color("#17181a"),.02,.82), Transform3D.IDENTITY, "HotHoseCover")
	_add(&"intercooler", ChargeHoses.hot_clamps(), clamp_finish, Transform3D.IDENTITY, "HotElbowClamps")
	_add(&"intercooler", ChargeHoses.cold_clamps(), clamp_finish, Transform3D.IDENTITY, "ChargeClamps")
	_add(&"intercooler", ChargeHoses.outlet_cuff(), coupler_rubber, Transform3D.IDENTITY, "CompressorCuff")
	_add(&"intercooler", ChargeHoses.outlet_clamp(), clamp_finish, Transform3D.IDENTITY, "CompressorCuffClamp")


func _build_air_cleaner() -> void:
	var parts := Compiled.parts("aircleaner_build", AirCleaner.build)
	var black := M.make(Color("#202328"),.04,.55,true,.11)
	var steel := M.make(M.MACHINED_STEEL,.72,.42)
	var rubber := M.make(M.BELT_RUBBER,.01,.72)
	for key in parts:
		var mat := black
		match key:
			"AirboxHardware","AirboxScrews","AirboxElbowScrews": mat = steel
			"AirboxMounts","AirFilterSeal": mat = rubber
			"AirFilter": mat = M.make(Color("#d8a23a"),0,.87)
			"AirFilterScreen": mat = M.make(Color("#a9aca9"),.62,.46)
			"AirTempSensor","AirTempPlug","AirTempBoots": mat = M.make(Color("#1a1d20"),.02,.6)
			"AirTempLock": mat = M.make(Color("#c9502c"),0,.55)
			"AirTempContacts": mat = M.make(Color("#c6a86c"),.75,.4)
		var mi := _add(&"airbox",parts[key],mat,Transform3D.IDENTITY,key)
		var pull:Vector3 = AirCleaner.PULLS.get(key,Vector3.ZERO)
		if pull != Vector3.ZERO: mi.set_meta("explode",pull)
	var hose := M.make(Color("#1d1f21"),.02,.66)
	_add(&"airbox",Compiled.mesh("inductionparts_inlet_pipe", InductionParts.inlet_pipe),M.make(Color("#26282b"),.05,.34),Transform3D.IDENTITY,"InletPipe")
	_add(&"airbox",Compiled.mesh("inductionparts_inlet_elbow", InductionParts.inlet_elbow),hose,Transform3D.IDENTITY,"InletElbow")
	_add(&"airbox",Compiled.mesh("inductionparts_inlet_hose", InductionParts.inlet_hose),hose,Transform3D.IDENTITY,"InletHose")
	_add(&"airbox",InductionParts.inlet_clamp(),steel,Transform3D.IDENTITY,"InletClamp")
	var vacuum := Compiled.parts("boostcontrol_build", BoostControl.build)
	for key in vacuum:
		var item:Array = vacuum[key]
		var mi := _add(&"solenoids",item[0],M.make(item[1],item[2],.49),Transform3D.IDENTITY,key)
		if key.begins_with("Purge") or key.begins_with("Ejector") or key=="VacuumEjector":
			mi.set_meta("explode",BoostControl.Purge.travel(key,EXPLODE[&"solenoids"]-EXPLODE[&"airbox"]))
		if key=="SolenoidScrews": mi.set_meta("explode",Vector3.UP*.034)
		if key in ["TIPPlug","TIPPlugLock","TIPBoots"]:
			mi.set_meta("explode",Vector3.LEFT*.035)
	var white := M.make(Color("#d2d4ca"),0,.64)
	for i in 3:
		var id := TextMesh.new()
		id.font = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
		id.text = str(BoostControl.NUMBERS[i])
		id.font_size = 52
		id.pixel_size = .0003
		id.depth = .00009
		# Printed across the neck between the plug and the can, tops toward the can.
		var b := Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.UP)*Basis.from_scale(Vector3(.68,1,1))
		var center := (BoostControl.cap(i)+Vector3(-16.6,-.42,0))*MM
		_add(&"solenoids",id,white,Transform3D(b,center-b*id.get_aabb().get_center()),"SolenoidID"+id.text)


# ------------------------------------------------------------------ pose
## Prescribed lift in mm drives both the roller envelope and the display.
static func valve_lift(crank_deg: float, c: int, intake: bool) -> float:
	var local := Kinematics.local_angle(crank_deg,c)
	return Kinematics.intake_lift_mm(local) if intake else Kinematics.exhaust_lift_mm(local)


func apply_state(s: EngineState) -> void:
	if spread: spread.restore()
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_us) / 1e6, 0.0, 0.1)
	_last_us = now
	if s.crank_deg != _posed_crank or s.crank_cycles != _posed_cycles:
		_posed_cycles = s.crank_cycles
		_posed_crank = s.crank_deg
		_pose_crank(_posed_crank)
	_poppet.position=Vector3.DOWN*BlockHead.POPPET_TRAVEL*MM*s.thermostat
	# The rotor meshes were authored in vehicle space. Rotate around
	# each motor axis, leaving the bolted shroud and harness stationary.
	for fan in _fan_rotors:
		var center:Vector3=fan.get_meta("fan_center")
		var rotation_basis:=Basis(Vector3.BACK,s.fan_angle)
		var travel:=RadLines.travel(fan.name,_exploded,Vector3.ZERO)
		fan.transform=Transform3D(rotation_basis,travel+center-rotation_basis*center)
	if _groups[&"axles"].visible: _axles.pose(s.drive)
	_transmission.state=s.drive
	_transmission.crank=deg_to_rad(s.crank_deg)*S.TURN
	if _groups[&"transmission"].visible:
		_transmission.pose(s.drive,_transmission.crank,_exploded)
	# turbo wheels, wastegate, throttle plate
	var wheel_speed := minf(s.turbo_rpm, 240000.0) / 60.0 * TAU * visual_slowmo
	_wheel_angle = fposmod(_wheel_angle + wheel_speed * dt, TAU)
	_compressor_wheel.transform.basis = TurboParts.compressor_wheel_xf().basis * Basis(Vector3.UP, -_wheel_angle)
	_turbine_wheel.transform.basis = TurboParts.turbine_wheel_xf().basis * Basis(Vector3.UP, _wheel_angle)
	var spindle_angle:=Basis(Vector3.RIGHT,-_wheel_angle)
	for part in _cartridge_rotor: part.basis=spindle_angle
	_wg_flapper.transform.basis = TurboParts.gate_basis(s.wastegate_open)
	_wg_lever.transform.basis = _wg_flapper.transform.basis
	_wg_rod.transform = TurboParts.rod_pose(s.wastegate_open)
	_wg_rod.position += _cold_offset
	var opening := clampf(s.throttle_plate_deg,0.0,90.0)
	_throttle_plate.transform.basis = InductionParts.throttle_plate_xf().basis * Basis(Vector3.RIGHT,-deg_to_rad(opening))
	var pull := opening*InductionParts.Throttle.RETURN_STEPS/90.0
	for i in InductionParts.Throttle.RETURN_STEPS:
		_throttle_return.set_blend_shape_value(i,maxf(0,1-absf(pull-(i+1))))
	if _strokes_on and _strokes.visible:
		_strokes.pose(s)
	# combustion: orange flame after the spark, blue-white spark flash
	for c in 4:
		var glow := clampf(s.combustion[c], 0.0, 1.0)
		var spark := clampf(s.spark[c], 0.0, 1.0)
		_flames[c].visible = (not _strokes_on and (_focus == 0 or _focus == c+1) and s.running
			and not s.fuel_cut and (glow > 0.02 or spark > 0.02))
		if not _flames[c].visible: continue
		var col := Color(0.55, 0.7, 1.0).lerp(Color(1.0, 0.45, 0.12), clampf(glow * 1.5, 0.0, 1.0))
		_flame_mats[c].set_shader_parameter("albedo", Color(col, 1.0))
		_flame_mats[c].set_shader_parameter("emission", col)
		_flame_mats[c].set_shader_parameter("emission_energy", glow * 4.0 + spark * 8.0)
		_flames[c].scale = Vector3(1.0, 0.4 + glow * 1.6, 1.0)
	if spread: spread.apply()


func _pose_crank(crank: float) -> void:
	var r := S.CRANK_THROW
	var turn := deg_to_rad(crank)*S.TURN
	_crank.transform.basis = Basis(Vector3.RIGHT, turn)
	_pumps.rotate(crank,_posed_cycles)
	for c in 4:
		var th := deg_to_rad(crank + S.THROW_ANGLE_DEG[c])*S.TURN
		var pin := Vector3(RotatingParts.cyl_x(c), r * cos(th), r * sin(th))
		var py := S.TDC_PIN_Y - Kinematics.piston_mm(crank + S.THROW_ANGLE_DEG[c])
		var wrist := Vector3(RotatingParts.cyl_x(c), py, 0.0)
		_pistons[c].position = wrist * MM
		var d := wrist + Vector3.BACK*S.PIN_Z - pin
		_rods[c].transform = Transform3D(Basis(Vector3.RIGHT, atan2(d.z, d.y)), pin * MM)
	_balance.update_chain(turn)
	for i in _balance_shafts.size():
		_balance_shafts[i].basis = Basis(Vector3.RIGHT, turn * (2.0 if i == 0 else -2.0))
	var cam_rot := Basis(Vector3.RIGHT, turn * 0.5)
	_intake_cam.transform.basis = cam_rot
	_cam_target.basis = cam_rot
	_exhaust_cam.transform.basis = cam_rot
	for key in _valves:
		var c: int = key[0]
		var intake: bool = key[1]
		var lift := valve_lift(crank, c, intake)
		var v: Dictionary = _valves[key]
		v["lift"] = lift
		# PL 9-125 Fig 47. 38.0 mm installed to 29.75 mm at full intake lift.
		# Keep the seat fixed and vary coil pitch, preserving the wire section.
		var spring_mesh: MeshInstance3D = _springs[key]
		spring_mesh.set_blend_shape_value(0,clampf(lift/S.INTAKE_LIFT,0,1))
		var f: Dictionary = _followers[key]
		var tilt := Valvetrain.follower_angle(lift)
		f["node"].transform.basis = Basis(f["basis"]) * Basis(Vector3.RIGHT, tilt)
	_spread_valves()
	Timing.pose(_belt_teeth,turn)
	# belt drive: crank sprocket at crank speed, cam sprockets at half, idlers by belt speed
	_pulleys["crank"]["node"].transform.basis = _crank.transform.basis
	for n in ["intake_cam", "exhaust_cam"]:
		_pulleys[n]["node"].transform.basis = cam_rot
	for n in _pulleys:
		if n in ["crank", "intake_cam", "exhaust_cam"]:
			continue
		var p: Dictionary = _pulleys[n]
		var drive_r: float = (Accessories.GEN_TRACK_R if n == "alternator" else Accessories.DAMPER_R) if p.get("acc", false) else Timing.pitch_radius(Timing.CRANK_TEETH)
		var ratio := drive_r / float(p["r"]) * (-1.0 if p.get("back", false) or n in ["idler", "tensioner"] else 1.0)
		if n=="water_pump":
			ratio = float(Valvetrain.CRANK_TEETH)/Valvetrain.PUMP_TEETH
		p["node"].transform.basis = Basis(Vector3.RIGHT, S.TURN*deg_to_rad(fposmod((crank + 720.0 * _posed_cycles) * ratio, 360.0)))


# ------------------------------------------------------------------ views
func set_group_visible(group: StringName, on: bool) -> void:
	if _groups.has(group):
		_groups[group].visible = on
		_groups[&"collar"].visible = _groups[&"belt"].visible or _groups[&"intercooler"].visible or _groups[&"transmission"].visible
		if group == &"axles" and on and _transmission.state:
			_axles.pose(_transmission.state)
		if group == &"transmission":
			_crank.get_node("Flywheel").mesh = _bare_wheel if on else _complete_wheel
			if _exploded>0.0:
				# Refresh crank sensor clearance even if the slider stays still.
				if spread: spread.restore()
				_pose_exploded(_exploded)
				if spread: spread.separate(_exploded)
			elif on and _transmission.state:
				if spread: spread.restore()
				_transmission.pose(_transmission.state,_transmission.crank,_exploded)
				if spread: spread.apply()
		_refresh_lighting()


# This bake describes the assembled engine only. Avoid shadows from removed parts.
func set_isolated_view(on: bool) -> void:
	_isolated_view = on
	_refresh_lighting()


func _refresh_lighting() -> void:
	var intact := not _isolated_view and not _xray and not _strokes_on and not _cutaway and _exploded == 0.0
	for g in _groups:
		if g in [&"covers",&"body"]: continue
		if _groups[g].visible == (g in [&"shields",&"transmission",&"axles",&"engine_mount",&"trans_mount",&"ac_lines",&"ac_cores",&"heater",&"recovery",&"wiring",&"radiator"]):
			intact = false
	RenderingServer.global_shader_parameter_set("engine_visibility", 1.0 if intact else 0.0)


func set_xray(on: bool) -> void:
	_xray = on
	_refresh_shells()


func set_strokes(on: bool) -> void:
	if on and _strokes == null:
		_strokes = StrokeView.new()
		_strokes.name = "Strokes"
		$Factory.add_child(_strokes)
		_strokes.show_cylinder(_focus)
	_strokes_on = on
	if _strokes: _strokes.visible = on and _exploded == 0.0
	_refresh_shells()


func _refresh_shells() -> void:
	var on := _xray or (_strokes_on and _exploded == 0.0)
	_refresh_lighting()
	var static_groups := [&"block", &"head", &"covers", &"exhaust", &"turbo", &"shields", &"intake", &"intercooler", &"airbox", &"solenoids", &"transmission", &"engine_mount", &"trans_mount", &"belt", &"ac_lines", &"ac_cores", &"ac_compressor", &"heater", &"fuel_line", &"sensors", &"recovery", &"wiring", &"radiator", &"axles", &"collar"]
	for g in static_groups:
		for mi in _groups[g].find_children("*", "MeshInstance3D", true, false):
			if g==&"transmission" and mi.get_meta("section") not in ["case","shield","starter"]: continue
			if mi in _flames:
				continue
			var base: ShaderMaterial = mi.get_meta("opaque_mat", null)
			if base == null or not (base.get_shader_parameter("cuttable") as bool):
				continue      # moving parts inside (wheels, plate, belt pulleys) stay solid
			mi.material_override = M.xray_of(base) if on else base
			if String(mi.name) in CASTERS:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


func set_cutaway(on: bool) -> void:
	_cutaway = on
	_refresh_lighting()
	M.set_cut(on, 0.0)


func set_water_detail(on: bool) -> void:
	if _water_detail==on: return
	_water_detail = on
	_pumps.separate(_exploded,on,AirSeparation.register(_exploded))


# The complete turbo first disconnects lines, then pulls the housing.
# Isolated service stacks skip only those preceding, invisible operations.
const CARTRIDGE_START:={"TurboCartridge":.51,"TurboRotor":.51,"TurboThrust":.55,"TurboJournals":.778}


static func cartridge_time(view:String,t:float) -> float:
	return lerpf(CARTRIDGE_START.get(view,0.),1.,t)


func _cartridge_pose(child:Node3D,t:float) -> void:
	var key:=String(child.name)
	child.position=Vector3(child.get_meta("cartridge_home"))+TurboParts.cartridge_offset(key,t)
	if key.ends_with("Seal") or key.ends_with("Ring") or key.ends_with("Clip"):
		child.scale=TurboParts.cartridge_scale(key,t)


func clear_spread() -> void:
	if spread:
		spread.restore()
		if spread.view in CARTRIDGE_START:
			for child in _groups[&"turbo"].get_children():
				if child.has_meta("cartridge_home"): _cartridge_pose(child,_exploded)
		spread = null


func inspect_parts(anchors: Array[MeshInstance3D], view: String, fitted := Callable()) -> void:
	clear_spread()
	if anchors.size()<2 and not fitted.is_valid(): return
	var t := _exploded
	# Measure once, in the same reference pose whether the user opens a
	# part before or after dragging the slider. No intermediate camera event.
	if t>0: _pose_exploded(0)
	if fitted.is_valid(): fitted.call()
	if anchors.size()>1:
		spread = Spread.new()
		spread.prepare(anchors,view)
	if t>0:
		_pose_exploded(t)
		if spread: spread.separate(t)


func set_exploded(t: float) -> void:
	if spread: spread.restore()
	_pose_exploded(t)
	if spread: spread.separate(_exploded)
	exploded_changed.emit()



func _pose_exploded(t: float) -> void:
	var assembled := _exploded == 0.0
	_exploded = clampf(t, 0.0, 1.0)
	if assembled != (_exploded == 0.0):
		if _strokes_on:
			_strokes.visible = _exploded == 0.0
			_refresh_shells()
		else:
			_refresh_lighting()
	# Release the magnet pins while the cam starts to rise.
	# Keep the magnet coaxial with the head until the return line clears.
	var release := minf(1,_exploded/.001)
	_spread_valves()
	# PL 9-149, 9-156. Clear the nose on axis first. The cover and
	# screws stay between the timing drive and the two damper tracks.
	var register:=AirSeparation.register(_exploded)
	var outboard:=.245*_exploded
	var face:Node3D=_pulleys["crank"].node
	for id in ["CrankDamper","DamperBond"]:
		face.get_node(id).position.x=(Accessories.DAMPER_X-Valvetrain.BELT_X)*MM-outboard
	_crank.get_node("CrankKey").position=Vector3.UP*.007*smoothstep(.0007,.02,_exploded) \
		+Vector3.LEFT*.155*smoothstep(.02,.76,_exploded)
	_cam_target.position.y = _intake_cam.position.y + (EXPLODE[&"head"].y-EXPLODE[&"cams"].y)*_exploded
	_cam_target.position.x = .003*release+.054*smoothstep(.14,1,_exploded)
	_target_screw.position.x = .016*smoothstep(.14,1,_exploded)
	# Update the wastegate rod even when the simulation is paused.
	var rod_travel:=TurboParts.cartridge_offset("WastegateRod",_exploded)
	_wg_rod.position += rod_travel-_cold_offset
	_cold_offset=rod_travel
	for g in GROUPS:
		_groups[g].position = EXPLODE[g] * _exploded
		if g==&"ac_compressor": _groups[g].position+=AirSeparation.compressor(_exploded)
		if g in [&"belt",&"ac_compressor",&"ac_lines",&"ac_cores"]:
			# The crank sprocket recess must leave the projecting lip
			# before the crank and pump start to drop.
			_groups[g].position.x -= .004*(smoothstep(0,.002,_exploded)-_exploded)
		if g == &"intake":
			# Release the cold hose down the throttle axis before lifting the
			# manifold over the installed oil indicator. The hot pipe and clutch
			# keep their original travel.
			var start: Vector3 = InductionParts.early_intake(_exploded)
			var up := 0.1*smoothstep(0.1,0.31,_exploded)
			var clear := Vector3(0,up,-0.22*_exploded)
			_groups[g].position = start.lerp(clear,smoothstep(0.105,0.21,_exploded))
		if g == &"turbo":
			# Draw the turbine wheel out on its axis before separating radially.
			var pull := smoothstep(0.0,0.38,_exploded)
			# Leave the oil feed clear of the cartridge sight line at full travel.
			var delta:Vector3 = EXPLODE[g]-EXPLODE[&"exhaust"]
			_groups[g].position = EXPLODE[&"exhaust"]*_exploded + Vector3.RIGHT*delta.x*pull \
				+ Vector3(0,delta.y,delta.z)*smoothstep(0.38,1.0,_exploded)
	# Withdraw the inlet axially before lifting the filter and bracket.
	var box:Vector3 = _groups[&"intake"].position+Vector3.RIGHT*EXPLODE[&"airbox"].x*smoothstep(0,.19,_exploded)
	box += AirSeparation.lift(_exploded)
	_groups[&"airbox"].position = box
	_groups[&"solenoids"].position = box+(EXPLODE[&"solenoids"]-EXPLODE[&"airbox"])*_exploded
	ChargeInsert.release(_groups[&"solenoids"],BoostControl.port(2,0),_exploded)
	# Use the actual translations after the staged intake pull. The seals
	# inherit manifold visibility but move halfway to the rising head.
	for gasket in _manifold_gaskets:
		gasket.position = (_groups[&"head"].position-gasket.get_parent().position)*.5
	for g in GROUPS:
		# The head has already moved when the hose cuffs follow its neck.
		var neck_offset:=Vector3.ZERO
		if g==&"radiator" or g==&"recovery":
			neck_offset=_groups[&"head"].position+_groups[&"head"].get_node("ThermostatNeck").position
		for child in _groups[g].get_children():
			if g==&"belt":
				if child.has_meta("timing_seat"):
					child.position.x=float(child.get_meta("timing_seat"))-register
					continue
				if child.name in [&"AccessoryBelt",&"GeneratorBelt",&"Accessories",&"AccessoryDetail",&"AccessoryBolts",&"acc_tensioner"]:
					var x:=Accessories.pulley_center("acc_tensioner").x*MM if child.name==&"acc_tensioner" else 0.
					child.position.x=x-register-outboard
					continue
			if child.name in [&"FuelSupplyHose",&"RecoveryHose"]:
				child.set_blend_shape_value(0,smoothstep(0,.0006,_exploded)*(1-smoothstep(.14,.25,_exploded)))
			if g==&"block" and child.has_meta("cooler_line"):
				child.position=CoolerLines.offset(child.name,_exploded)-_groups[g].position
				CoolerLines.flex(child,_exploded)
				continue
			if g==&"turbo" and child.has_meta("turbo_circuit"):
				var datum:Vector3=_groups[g].position
				child.position=TurboParts.plumbing_offset(child.name,_exploded,datum)-datum
				TurboParts.flex(child,_exploded,datum)
				continue
			if g==&"turbo" and child.has_meta("cartridge_home"):
				_cartridge_pose(child,cartridge_time(spread.view,_exploded) if spread and _exploded>0. else _exploded)
				continue
			if g==&"exhaust" and child.has_meta("outlet"):
				child.position=TurboParts.outlet_offset(child.name,_exploded)
				continue
			if g==&"exhaust" and child.has_meta("hot_support"):
				child.transform=preload("res://scripts/parts/manifold_supports.gd").pose(child.name,_exploded,_groups[g].position)
				continue
			if g==&"recovery" and child.name in ["RecoveryHose","RecoveryClips"]:
				child.transform=Bottle.withdrawal(Bottle.release(_exploded),neck_offset)
				continue
			if g==&"intake" and child.name==&"PCVHose":
				PCV.flex(child,_exploded)
				continue
			if child.has_meta("explode"):
				if not child.has_meta("home"):
					child.set_meta("home", child.position)
				var travel := Vector3(child.get_meta("explode"))
				var shift := travel * _exploded
				if child.name in [&"TimingCover",&"TimingCoverScrews",&"TimingCoverPlug"]:
					shift.x-=register+.004*(smoothstep(0,.002,_exploded)-_exploded)
				# Lift the tray and distribution center clear of the mount and
				# solenoid bank before pulling outboard. Retain the end poses.
				if g==&"sensors" and child.name in [&"UpstreamO2",&"DownstreamO2"]:
					# Keep the threads concentric with the moving bung until the
					# full 26 mm probe clears. The pigtail stays on the sensor.
					var axis:=TurboParts.oxygen_axis(child.name==&"UpstreamO2")
					var withdrawn:Vector3=_groups[&"exhaust"].position+axis*.036*smoothstep(0,.06,_exploded)
					shift=withdrawn.lerp(travel,smoothstep(.06,1,_exploded))
				elif g==&"axles":
					shift=AxleDrive.offset(child.name,travel,_exploded)
				elif g==&"wiring" and child.name.begins_with("Throttle"):
					shift=Wiring.throttle_pull(child,_exploded,_groups[&"intake"].position)
				elif g==&"wiring" and (child.name.begins_with("Battery") or child.name.begins_with("PowerDistribution")):
					shift.y+=.160*smoothstep(0,.028,_exploded)*(1.0-smoothstep(.6,1,_exploded))
					shift.x+=.125*smoothstep(.025,.1,_exploded)*(1.0-smoothstep(.5,1,_exploded))
					if child.name.begins_with("PowerDistribution"):
						shift+=Wiring.PDCUnit.release_shift(child.name,_exploded)
				elif g==&"ac_lines" or g==&"ac_cores":
					shift=Climate.travel(child.name,travel,_exploded)
					if child.name.begins_with("ACDischarge"): shift+=AirSeparation.compressor(_exploded)
				elif g==&"recovery":
					# Raise the bottle clear of the rear A/C pair before the tubes separate.
					shift.y+=.032*smoothstep(.01,.014,Bottle.release(_exploded))*(1-smoothstep(.05,.24,_exploded))
				elif g==&"fuel_line":
					shift=Feed.offset(travel,_exploded,_groups[&"intake"].position)
				elif g==&"radiator":
					shift=RadLines.travel(child.name,_exploded,neck_offset)
					# Carry the rotating fan around its own off-origin axis even
					# when the user drags the separation slider while paused.
					if child.has_meta("fan_center"):
						var hub:Vector3=child.get_meta("fan_center")
						shift+=hub-child.basis*hub
				elif g==&"heater":
					shift=CabinHeat.offset(travel,_exploded)
				if child.name=="PowerSteeringSupport":
					shift = travel*minf(_exploded/.15,1)*(1-smoothstep(.48,.8,_exploded))
				# The chain guides must drop below the first main and the
				# end panel before moving out toward the timing belt.
				if child.name.begins_with("BalanceGuide") or child.name.begins_with("BalanceTensioner"):
					shift.x = travel.x*maxf(0,(_exploded-.18)/.82)
				# Withdraw all three bolts through the gasket before moving
				# the water box sideways away from the intake pad.
				if g == &"head" and (child.name.begins_with("Thermostat") or child.name.begins_with("RadiatorCap")):
					# Pull the housing clear of the plenum end before the manifold lifts.
					var lateral := maxf(0,(_exploded-.047)/.953)
					lateral += .04*smoothstep(.047,.09,_exploded)*(1-smoothstep(.14,.24,_exploded))
					shift.x = travel.x*lateral
					if child.name.begins_with("RadiatorCap"):
						# Follow the neck exactly until the two bayonet ears clear.
						var unlock := smoothstep(0,.1,_exploded)
						child.basis = Cap.FRAME*Basis(Vector3.UP,BlockHead.CAP_TURN*unlock)
						shift = (BlockHead.WATER_PULL+BlockHead.NECK_LIFT)*_exploded
						shift.x = BlockHead.WATER_PULL.x*lateral
						shift += Cap.AXIS*.063*smoothstep(.1,1,_exploded)
					if child.name == "ThermostatFasteners":
						shift.z -= 0.013 * minf(_exploded/0.047,1) + 0.032*_exploded
					if child.name == "ThermostatOutletBolts":
						shift.y += 0.022*_exploded
				if child.name.begins_with("CrankSensor"):
					# The sensor is below the motor. Let it pass the projecting nose first.
					var start := .89 if _groups[&"transmission"].visible else .29
					shift.z = travel.z*smoothstep(start,1,_exploded)
				if child.name.begins_with("CamSensor"):
					shift.x = .004*release+(travel.x-.004)*smoothstep(.14,1,_exploded)
				if g==&"block" and child.name.begins_with("Heater"):
					shift=Heater.withdrawal(_exploded,travel)
				if child.name==&"TurbineClamp":
					shift = Vector3(travel.x*smoothstep(0.25,0.46,_exploded),travel.y*smoothstep(0.69,1.0,_exploded),0)
					child.set_blend_shape_value(0,smoothstep(0,.01,_exploded)*(1-smoothstep(.54,.68,_exploded)))
				if child.name in ["MAPSensor","MAPBolts","MAPPlug"]:
					# The plug comes off along the body, the screws and the sensor leave the pad
					# square to it. Clear of the bore, all three move forward and up.
					shift = travel*smoothstep(.55,.95,_exploded)
					if child.name=="MAPPlug":
						shift += MapSensor.plug_axis()*.034*smoothstep(0,.12,_exploded)
					else:
						shift += MapSensor.UP*.022*smoothstep(.26,.5,_exploded)
						if child.name=="MAPBolts": shift += MapSensor.UP*.026*smoothstep(.1,.28,_exploded)
				if child.name=="FuelRailScrews":
					# Withdraw through the strap while the rail is seated.
					shift = travel*smoothstep(.035,.16,_exploded)+Fuel.AXIS*.138*smoothstep(.16,1,_exploded)
				if child.name=="FuelRailCap":
					shift = travel*smoothstep(.3,.6,_exploded)+Fuel.AXIS*.138*smoothstep(.16,1,_exploded)
				if child.name in ["FuelInjectors","FuelRail","InjectorPlugs","InjectorClips"]:
					# Release the forks sideways first. The rail and injectors
					# then withdraw along the common bore axis.
					shift = travel*smoothstep(0.16,1.0,_exploded)
					if child.name=="InjectorClips":
						var slide := .035*smoothstep(0.0,0.16,_exploded)
						shift.x -= slide
						# Only the timing-end clip must clear the outlet elbow.
						var first:=child.get_node("Clip1") as Node3D
						first.position.z=Fuel.tip(0).z*MM+.039*smoothstep(.18,.25,_exploded)*(1-smoothstep(.36,.53,_exploded))
						_rail_end_clip.position.x = Fuel.tip(3).x*MM+2*slide
					elif child.name=="InjectorPlugs":
						# Unplug along the socket axis. Lift in front of the
						# PCV tube before spreading beyond its upper bend.
						shift += Fuel.socket_axis()*(.019*smoothstep(.15,.41,_exploded)
							+.037*smoothstep(.67,.93,_exploded))
						shift.y += .065*smoothstep(.37,.65,_exploded)
						shift.z -= .012*smoothstep(.35,.45,_exploded)*(1.0-smoothstep(.51,.65,_exploded))
				if child.name.begins_with("PistonOilJet"):
					# Drop the nozzle under the liner, then withdraw it out of
					# the piston path before the rotating group comes down.
					shift.y = travel.y*minf(_exploded/0.025,1.0)
					shift.z = travel.z*smoothstep(0.025,0.083,_exploded)
				# Remove the sump stack first so the pickup riser clears the
				# gear case as the balance drive slides out toward the belt.
				if g == &"block" and child.name.begins_with("Oil"):
					shift.y -= 0.09 * (smoothstep(0.0, 0.035, _exploded) - _exploded)
				if g in [&"block", &"head"]:
					shift = EngineSeparation.adjust(child,shift,_exploded)
				if g==&"wiring":
					shift+=AirSeparation.wiring_offset(child.name,_exploded)
				elif child.name in [&"CrankcaseHoses",&"BreatherClip"]:
					shift=Wiring.breather_release(_exploded)
				shift = AirSeparation.adjust(child,shift,_exploded)
				if g==&"wiring": shift=Wiring.cable_shift(child,shift,_exploded)
				if g==&"transmission":
					shift = _transmission.mounting_offset(child.get_meta("section"),child.name,travel,_groups[g].position,_exploded)
				elif g==&"trans_mount":
					shift=preload("res://scripts/parts/t850_mounts.gd").trans_offset(child.name,travel,_exploded)-_groups[g].position
				if child.name.begins_with("PS") or child.name.begins_with("HotPipe") or child.name=="ChargePipes":
					shift = Steering.offset(child.name,_exploded)-_groups[g].position
				child.position = Vector3(child.get_meta("home")) + shift
				if g==&"transmission": child.set_meta("framing_offset",shift)
	for mi in _groups[&"collar"].get_children():
		mi.position = _transmission.mounting_offset("shield",mi.name,mi.get_meta("explode"),Vector3.ZERO,_exploded)
		mi.set_meta("framing_offset",mi.position)
	if _transmission.state:
		_transmission.pose(_transmission.state,_transmission.crank,_exploded)
	for pivot in _balance_shafts:
		for part: Node3D in pivot.get_children(): part.position = Vector3(part.get_meta("home"))+Vector3(part.get_meta("explode"))*_exploded
	_indicator.withdraw(_exploded)
	_pumps.separate(_exploded,_water_detail,register)



## Show only the moving parts of one cylinder (1..4); 0 shows all.
func focus_cylinder(c: int) -> void:
	_focus = c
	if _strokes: _strokes.show_cylinder(c)
	for i in 4:
		for n in _per_cylinder[i]:
			n.visible = c == 0 or c == i + 1


## Curves are in this node's local space (metres), already mirrored like the parts.
func get_flow_paths() -> Dictionary:
	var src := InductionParts.intake_flow_paths()
	src.merge(TurboParts.exhaust_flow_paths())
	var out := {}
	for k in src:
		var c: Curve3D = src[k]
		var m := Curve3D.new()
		for i in c.point_count:
			var p := c.get_point_position(i)
			m.add_point(Vector3(-p.x, p.y, p.z))
		out[k] = m
	return out
