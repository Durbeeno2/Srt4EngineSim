## Full-screen HUD: left panel (engine specs + live cylinder table), right panel (controls),
## five gauges along the bottom. All controls are built in code. touch_layout.gd or
## desktop_layout.gd then sizes and places them for the device. main.gd calls set_sim(),
## set_model() and set_audio() once, then update(state, delta) every frame.
class_name Hud
extends CanvasLayer

const EngineSpecs := preload("res://scripts/engine_specs.gd")
const EngineStateScript := preload("res://scripts/engine_state.gd")
const GaugeScript := preload("res://scripts/ui/gauge.gd")
const TouchLayout := preload("res://scripts/ui/touch_layout.gd")
const DesktopLayout := preload("res://scripts/ui/desktop_layout.gd")

## View groups of the 3D model (scripts/engine_model.gd GROUPS), in display order.
const GROUPS := [&"block", &"head", &"covers", &"cams", &"valvetrain", &"rotating",
	&"belt", &"intake", &"exhaust", &"turbo", &"shields", &"intercooler", &"airbox", &"solenoids", &"transmission", &"axles", &"engine_mount", &"trans_mount", &"ac_lines", &"ac_cores", &"ac_compressor", &"heater", &"fuel_line", &"radiator", &"recovery", &"sensors", &"wiring", &"body"]
## Groups the HUD starts with switched off (covers: internals on show by default).
const GROUPS_OFF := [&"body",&"shields",&"recovery",&"wiring",&"radiator",&"heater",&"ac_lines",&"ac_cores",&"covers",&"transmission",&"axles",&"engine_mount",&"trans_mount"]

const BG := Color(0.06, 0.07, 0.09, 0.82)
const TEXT := Color(0.82, 0.85, 0.88)
const DIM := Color(0.55, 0.58, 0.62)
const ACCENT := Color(1.0, 0.55, 0.15)
const COL_INTAKE := Color(0.25, 0.55, 0.95)
const COL_COMPRESSION := Color(0.95, 0.85, 0.2)
const COL_POWER := Color(0.95, 0.35, 0.15)
const COL_EXHAUST := Color(0.5, 0.52, 0.55)
const BTN_MIN_Y := 62.0

var sim: Node = null                      # scripts/sim/engine_sim.gd
var model: Node = null                    # scripts/engine_model.gd
var audio: Node = null                    # scripts/audio/engine_audio.gd
var hud_state: EngineStateScript = null   # latest snapshot from main

var _t := 0.0
var _left_collapsed := false
var _right_collapsed := false

# left panel
var _rpm_lbl: Label
var _driveline_lbl: Label
var _crank_lbl: Label
var _fire_lbl: Label
var _output_lbl: Label
var _cyl_chips: Array[Label] = []
var _cyl_piston: Array[Label] = []
var _cyl_intake: Array[Label] = []
var _cyl_exhaust: Array[Label] = []

# right panel
var _drive := preload("res://scripts/ui/t850_panel.gd").new()
var _start_btn: Button
var _throttle_slider: HSlider
var _throttle_title: Label
var _rev_btn: Button
var _step_minus: Button
var _step_plus: Button
var _pause_btn: Button
var _xray_btn: Button
var _cut_btn: Button
var _stroke_btn: Button
var _legend: PanelContainer
var _key_row: HBoxContainer
var _reassemble: Label
var _restore_speed := -1.0
var _explode_slider: HSlider
var _camera_buttons := {}
var _pan_button: Button
var _reset_button: Button
var _labels_btn: Button
var _meter_btn: Button
var _meter: Control # meter card over the engine, made on first use
var _focus_buttons: Array[Button] = []
var _temporary_groups: Array[StringName] = []
var _route_label: Label
var _parts_hint: Label
const ROUTE_NOTES := {
	"FrontDrive":"The Quaife drives the left tripod directly. An intermediate shaft carries the right output across the engine.",
	"IntermediateDrive":"The support bearing locates the passenger-side shaft. Its inner race turns with the shaft.",
	"CarrierView":"Move Exploded view to press the bearing off the shaft and out of its housing. The factory replaces shaft and bearing as one unit.",
	"LeftAxleView":"Driver side. The inner stub engages the left differential gear. The toothed ring turns with the wheel.",
	"RightAxleView":"Passenger side. The inner cup slides over the intermediate shaft. Both sides have equal working spans.",
	"InnerCV":"The tripod can plunge in the cup as the suspension moves. Use Exploded View to inspect the rollers.",
	"OuterCV":"The Rzeppa joint transfers torque through six balls. Spread the parts to see the star, cage and balls.",
	"TripodOpen":"Looking into the left inner cup with the bar and boot removed. The rollers transfer torque along three tracks.",
	"RzeppaOpen":"Looking into the left outer joint with the bar and boot removed. The cage locates six balls around the star.",
	"ThrottlePlugs":"The three-wire plug reads throttle angle. The two-wire plug operates the idle air control motor.",
	"PCMFace":"The 5-speed controller uses C1 (black), C2 (gray) and C3 (white). The green C4 position at the top is blank.",
	"TurboCartridge":"Drag Exploded view to withdraw the cartridge along the shaft. Tap any component for its name.",
	"TurboRotor":"The turbine and shaft stay together. Tap a part to identify it.",
	"TurboJournals":"Two oil-fed journals slide out before their inner retaining clips. Tap a part for its location.",
	"TurboThrust":"Inspect the thrust faces, oil deflector, seal plate and rings. Tap a part for its function.",
	"TurboOil":"Pressurized feed at the top, gravity drain below. Tap a fitting for details.",
	"TurboWater":"Coolant enters the lower eye and leaves from the upper eye. Tap a fitting for details.",
	"PowerCenter":"This fuse and relay center mounts on the left fender extension, behind the air cleaner. Choose PDC open to see inside.",
	"PDCLid":"Tap a fuse or relay on the map to check its circuit and whether it is fitted.",
	"OpenPDC":"Tap a fuse, relay or empty socket. This 2004 SRT-4 has ABS and the five-speed transmission.",
	"Recovery":"Expanding coolant travels from the pressure cap to the bottle. Cooling draws fluid back through the same hose.",
	"Controller":"The PCM mounts upright beside the radiator. The three harness plugs run from C1 at the bottom to C3 near the top.",
	"Electrical":"The loom follows the modeled components. Select PDC open and tap a fuse to see its circuit.",
	"OilPressureSwitch":"A low-pressure switch provides a warning signal rather than a continuous pressure reading.",
	"KnockSensor":"The sensor detects block vibrations associated with knock.",
	"PanBolts":"Tap a bolt to see its size. Rotate to the back for the drain plug.",
	"UpstreamO2":"The upstream oxygen sensor samples exhaust before the catalyst for mixture feedback.",
	"DownstreamO2":"The downstream sensor monitors oxygen after the catalyst.",
	"CoolingModule":"Coolant enters the top tank, flows down through the radiator and returns to the pump through the lower hose.",
	"RadCore":"The upper inlet is on the driver side. The lower outlet and drain are on the passenger side.",
	"CoolingStack":"From the front: charge air cooler, condenser, radiator, shroud and fans. Move Exploded view to separate the stack.",
	"RadFans":"The engine side carries a five-blade driver fan and a seven-blade passenger fan in one shroud.",
	"RadHoses":"The upper hose joins the thermostat outlet to the radiator. The lower hose returns coolant to the water pump inlet tube.",
	"HeaterLoop":"Coolant leaves the thermostat housing, passes through the heater core and returns to the pump through the larger pipe.",
	"HeaterPack":"The two tubes pass through the firewall. Air temperature is controlled by a blend door in the HVAC case.",
	"FuelLine":"One supply line feeds the injector rail from the chassis line. The regulator sits at the tank.",
	"FuelUnion":"The retainer locks the quick connector behind the bead on the rail. Use Exploded view to see the parts.",
	"ACLines":"The small liquid line feeds the expansion valve. The larger suction line returns vapor to the compressor.",
	"ACLoop":"The discharge hose runs to the lower condenser fitting. The suction hose joins the large return at the mid-line block.",
	"ACSystem":"Compressor → condenser → receiver/drier → expansion valve → evaporator → compressor.",
	"ACDrier":"The receiver and desiccant share one canister. Both liquid lines attach to the top.",
	"ACFront":"The discharge hose enters below. The upper outlet sends liquid to the receiver/drier.",
	"ACRear":"The expansion valve meters liquid into the evaporator. The low-pressure switch mounts on the valve.",
	"PSPump":"Pressure leaves the pump through the tube nut. The clamped return feeds the reservoir.",
	"PSLines":"Pump to rack under pressure. The rack outlet feeds the cooler, then the reservoir. The rack is omitted.",
	"PSCooler":"The cooler hangs on the front of the crossmember. The gear's outlet feeds its upper pass, the lower one returns to the reservoir.",
	"HotMounts":"The studs capture both steering clamps. Two M8 nuts secure the lower charge pipe beneath them.",
	"TExterior":"The slave line runs back to the quick connector below the left mount. The master side is hidden here. Choose Hydraulics for both halves.",
	"TTop":"Tap a bolt for size and torque where known. Shift to watch the selector and crossover move.",
	"TCase":"Use Exploded view to lift the shift cover and separate the end housing from the stamped cover.",
	"Starter":"Three bolts attach the starter to the T850. The pinion is shown retracted.",
	"StarterFit":"Starter nose through the upper shield. The cast collar closes the lower edge of the bellhousing.",
	"FlywheelCover":"Stamped upper shield and cast lower collar. Both remain fixed as the drive plate turns.",
	"TBare":"Engine side with the clutch fork removed. The cable support sits above the axle housing.",
	"TForkPort":"The thick plastic insert seals the inspection window beside the clutch slave.",
	"TForkOpen":"Insert removed. Operate the clutch to watch the pushrod meet the fork.",
	"TFill":"Rubber fill plug between two bolts on the end housing. The flat tab pulls out with the seal.",
	"TDrain":"The drain sits in a recess under the differential. Its hex socket faces down.",
	"TBackUp":"Two wires run from the reverse-light switch on the end housing to the connector.",
	"TSpeed":"The three-pin vehicle speed sensor reads the differential. The reverse switch is on the end housing.",
	"TEnd":"End housing removed. The two shaft bearings and reverse idler are exposed.",
	"TPair":"Input shaft below, intermediate shaft above. Front bearings and reverse idler hidden for comparison.",
	"TInputView":"Input gearset. The 3–4 synchronizer rides on this shaft. Move Exploded view to lay out every part in assembly order.",
	"TOutputView":"Output gearset on the intermediate shaft, with the final drive pinion. Move Exploded view to lay out every part in assembly order.",
	"TBell":"The slave rod rocks the fork on its ball. Press CLUTCH to move the bearing toward the flywheel.",
	"TSelector":"Watch a fork slide its sleeve. The synchronizer matches speed before the teeth engage.",
	"T850":"2004 SRT-4 T850 • Tap CLUTCH, pick a gear, then release the clutch with light throttle. Use BRAKE to stop.",
	"TInside":"The selected sleeve locks its gear to the shaft. Use 0.02× for slow rotation. Tooth profiles and clearances are estimated.",
	"QuaifeCore":"Two splined sun gears, six pairs of helical pinions and six Belleville washers. Cycle Road to compare grip. Bias limit is estimated.",
	"ShiftForks":"Three forks ride on two rails. The 1–2 and 5–R forks share a rail. The 3–4 fork operates on the input shaft.",
	"Synchros":"Move Exploded view to inspect the hubs, sleeves, blocker rings, keys, balls, springs and snap rings.",
	"CoverPCV":"Choose PCV hose to see the elbow, clips and line to the intake manifold.",
	"ThrottleBody":"The upper fitting feeds the purge tee. The lower one takes the PCV hose. Inspect either hose to see its route.",
	"PCVHose":"The PCV valve feeds the manifold neck below the throttle adapter. The separate breather connects to the air inlet.",
	"PurgeTee":"The blue line feeds valve 3. The two green check valves separate manifold vacuum from the ejector circuit.",
	"PurgeValve":"The upper hose runs to the two checks. The lower fitting leads to the EVAP canister off the engine. Green marks the service cap.",
	"ChargeInsert":"The two-pin plug serves the air temperature sensor. The red hose carries pressure to TIP solenoid 1.",
	"VacuumLines":"Green 2 controls the wastegate. Blue 3 controls the surge valve. Red 1 switches the TIP sensor."
}
var _guide := preload("res://scripts/ui/service_guide.gd").new()
var _group_buttons := {}                  # StringName -> Button
var _slowmo_buttons: Array[Button] = []

# gauges
var _gauge_row: Control
var _cluster_back: Panel
var tach: Control
var boost_gauge: Control
var _hp_avg := 0.0
var _tq_avg := 0.0
var speedometer: Control
var coolant_gauge: Control
var fuel_gauge: Control

# panels / tabs
var _layout: Node                       # touch or desktop arrangement
var _refitting := false
var _left_panel: PanelContainer
var _left_list: VBoxContainer
var _right_panel: PanelContainer
var _nav: HBoxContainer
var _controls_scroll: ScrollContainer
var _pages := {}
var _tabs := {}
var _view_controls := VBoxContainer.new()
var _systems := GridContainer.new()
var _detail_grids := {}
var _back_button: Button
var _view_status: Label
var _explode_title: Label
var _active_page := "Run"
var _scroll_finger := -1
var _scroll_origin := Vector2.ZERO
var _scroll_initial := 0
var _scroll_dragging := false
const Lab=preload("res://scripts/ui/lab/panel.gd")
var _lab:Lab
var _lab_button:Button
var _release_rig:Button
var _lab_back:ColorRect
var _was_2d:=false
var _left_tab: Button
var _right_tab: Button

var _root: Control                     # full-rect Control that owns the widget tree


func _ready() -> void:
	# This script lives on the CanvasLayer node 'UI' of main.tscn, so the whole
	# Control tree is built as children of a full-rect root Control created here.
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.resized.connect(_update_layout)
	_build()


func _build() -> void:
	_left_tab = _make_tab("SPECS", true)
	_right_tab = _make_tab("CONTROLS", false)
	_root.add_child(_left_tab)
	_root.add_child(_right_tab)
	_lab_button=_lab_shortcut("EngineLab","ENGINE LAB",206,_open_lab)
	_release_rig=_lab_shortcut("ReleaseRig","END RIG",171,_end_rig)
	_release_rig.visible=false

	_left_panel = _make_panel()
	_right_panel = _make_panel()
	_build_left_panel()
	_build_right_panel()
	_root.add_child(_left_panel)
	_root.add_child(_right_panel)

	_cluster_back = Panel.new()
	_cluster_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bezel := _panel_style()
	bezel.bg_color = Color("#27282a")
	bezel.corner_radius_top_left = 24
	bezel.corner_radius_top_right = 24
	bezel.border_width_top = 4
	bezel.border_width_bottom = 4
	bezel.border_width_left = 3
	bezel.border_width_right = 3
	bezel.border_color = Color(0.24, 0.27, 0.31)
	_cluster_back.add_theme_stylebox_override("panel", bezel)
	_root.add_child(_cluster_back)
	_gauge_row = Control.new()
	_gauge_row.name = "GaugeRow"
	_gauge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_gauge_row)
	_build_gauges()
	_legend = _make_panel()
	_legend.name = "StrokeKey"
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_row = HBoxContainer.new()
	_key_row.add_theme_constant_override("separation", 19)
	_legend.add_child(_key_row)
	var labels := ["Intake", "Port fuel", "Compression", "Spark", "Power", "Exhaust"]
	var colors := ["#58baff","#ffab51","#ffe048","#dbfaff","#ff6633","#b8c4d6"]
	for i in labels.size():
		var item := _label(labels[i],Color(colors[i]),19)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_key_row.add_child(item)
	_reassemble = _label("Return exploded view to zero to see strokes", TEXT, 18)
	_reassemble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_child(_reassemble)
	_legend.hide()
	_root.add_child(_legend)
	_parts_hint = _label("",Color("#edc295"),19)
	_parts_hint.name = "InspectionHint"
	_parts_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_parts_hint)

	_explode_slider.value_changed.connect(_update_key)
	_layout=TouchLayout.new() if InputProfile.touch() else DesktopLayout.new()
	_layout.build(self)
	# Wrapped notes settle a frame after their width does. Fit once more.
	for content:Control in [_left_list]+_pages.values(): content.minimum_size_changed.connect(_refit)
	_update_layout()


# ------------------------------------------------------------------ wiring (called by main.gd)
func set_sim(s: Node) -> void:
	sim = s
	if s is Lab.Simulation: _guide.sim=s


func set_model(m: Node) -> void:
	model = m
	var cam := get_node_or_null("../Camera3D") as OrbitCamera
	if model is EngineModel:
		for g in GROUPS_OFF: model.set_group_visible(g,false)
	if cam and model is EngineModel:
		cam.track_model(model)
		_guide.bind(model,cam)
		cam.inspection_changed.connect(_inspection_changed)
		cam.spread_hint.connect(func(message: String): _parts_hint.text=InputProfile.say(message))


const TEMPORARY_DETAILS := OrbitCamera.LAB_DETAILS+["BeltDrive","ThrottleBody","ThrottlePlugs"]+OrbitCamera.AXLE_DETAILS+OrbitCamera.LINE_DETAILS+OrbitCamera.CLIMATE_DETAILS+OrbitCamera.STEERING_DETAILS+OrbitCamera.MOUNT_DETAILS+OrbitCamera.TRANS_DETAILS+OrbitCamera.WATER_DETAILS+OrbitCamera.AIR_DETAILS+["Alternator","ACCompressor","OilPump","OilRotors","OilRelief","OilChamber","OilCap","PowerSteeringCap","DipstickHandle","DipstickTube",
	"DipstickRange","CoverPCV","OilCoolerCore","CoolerLines","OilFilter","PanBolts"]
const INSPECT_SECONDARY := {"ConverterPipe":&"sensors","Wastegate":&"exhaust","Turbo":&"exhaust","Recovery":&"head","TIPSensor":&"wiring","FrontDrive":&"transmission","ThrottlePlugs":&"wiring","ThrottleBody":&"wiring","RadHoses":&"head","HeaterLoop":&"block","FuelLine":&"intake","FuelUnion":&"intake",
	"ACLoop":&"ac_compressor","ACSystem":&"ac_compressor","ACDrier":&"ac_lines","BeltDrive":&"ac_compressor",
	"HotMounts":&"belt","TBare":&"trans_mount","TSpeed":&"axles","PCVHose":&"covers","ChargeInsert":&"solenoids","PurgeTee":&"intake","PistonSet":&"block","CrankSensor":&"rotating","CamSensor":&"cams"}
const INSPECT_GROUP := {
	"CoilPack":&"covers","Thermostat":&"head","Turbo":&"turbo","TurboCartridge":&"turbo","TurboRotor":&"turbo",
	"TurboJournals":&"turbo","TurboThrust":&"turbo",
	"TurboOil":&"turbo","TurboWater":&"turbo","Wastegate":&"turbo",
	"Crankshaft":&"rotating","OutletStay":&"exhaust","ConverterPipe":&"exhaust",
	"FrontDrive":&"axles","IntermediateDrive":&"axles","CarrierView":&"axles","LeftAxleView":&"axles",
	"RightAxleView":&"axles","InnerCV":&"axles","OuterCV":&"axles","ThrottlePlugs":&"intake",
	"TripodOpen":&"axles","RzeppaOpen":&"axles",
	"PCMFace":&"wiring","OpenPDC":&"wiring","PDCLid":&"wiring",
	"UpstreamO2":&"sensors","DownstreamO2":&"sensors","OilPressureSwitch":&"sensors","KnockSensor":&"sensors",
	"Recovery":&"recovery","Controller":&"wiring","PowerCenter":&"wiring","BatteryPack":&"wiring",
	"EngineLoom":&"wiring","TransLoom":&"wiring","MainCables":&"wiring","Electrical":&"wiring",
	"CoolingStack":&"radiator","CoolingModule":&"radiator","RadCore":&"radiator","RadFans":&"radiator","RadHoses":&"radiator",
	"HeaterLoop":&"heater","HeaterPack":&"heater","FuelLine":&"fuel_line","FuelUnion":&"fuel_line",
	"EngineMounts":&"engine_mount","TransMounts":&"trans_mount","UpperStrut":&"engine_mount","LowerStrut":&"engine_mount",
	"PSLines":&"belt","PSPump":&"belt","PSCooler":&"belt","HotMounts":&"intercooler",
	"Starter":&"transmission","StarterFit":&"transmission","FlywheelCover":&"transmission",
	"TExterior":&"transmission","TTop":&"transmission","TBare":&"transmission","TEnd":&"transmission","TPair":&"transmission","TInputView":&"transmission","TOutputView":&"transmission",
	"TBell":&"transmission","TSelector":&"transmission","T850":&"transmission","TInside":&"transmission","TCase":&"transmission","GearTrain":&"transmission","Synchros":&"transmission","TReverseView":&"transmission","Quaife":&"transmission","QuaifeCore":&"transmission","ShiftTower":&"transmission","ShiftForks":&"transmission","TClutch":&"transmission","TRelease":&"transmission","THydraulics":&"transmission","TSlave":&"transmission",
	"TForkPort":&"transmission","TForkOpen":&"transmission","TSpeed":&"transmission","TFill":&"transmission","TDrain":&"transmission","TBackUp":&"transmission",
	"PCVHose":&"intake","ChargeInsert":&"intercooler","PurgeTee":&"solenoids","PurgeValve":&"solenoids",
	"Alternator":&"belt","ACCompressor":&"ac_compressor",
	"ACLoop":&"ac_lines","ACSystem":&"ac_lines","ACLines":&"ac_lines",
	"ACDrier":&"ac_cores","ACRear":&"ac_cores","ACFront":&"ac_cores",
	"Airbox":&"airbox","Solenoids":&"solenoids","VacuumLines":&"solenoids","TIPSensor":&"solenoids",
	"WaterPump":&"belt","WaterSpindle":&"belt","WaterImpeller":&"belt",
	"WaterFlange":&"belt","OilChamber":&"block",
	"OilPump":&"block","OilRotors":&"block","OilRelief":&"block","OilCap":&"covers","PowerSteeringCap":&"belt","CoverPCV":&"covers",
	"DipstickHandle":&"block","DipstickTube":&"block","DipstickRange":&"block",
	"CoolerLines":&"block","OilCoolerCore":&"block","OilFilter":&"block",
	"CrankSensor":&"block","CamSensor":&"head",
	"Shafts": &"block", "OilPan": &"block", "PanBolts": &"block", "OilCooler": &"block",
	"GeneratorBracket": &"belt", "Intercooler": &"intercooler",
	"IntakeManifold": &"intake", "ExhaustManifold": &"exhaust",
	"ThrottleBody": &"intake", "MAPSensor": &"intake", "FuelRail": &"intake", "BeltDrive": &"belt", "PistonSet": &"rotating"}


## Spread the short axial releases over the first 4% of slider travel.
## The monotone cubic returns smoothly to linear travel at 15%. Local
## cartridge inspections already operate on their own service interval.
static func teardown_progress(t:float,view:String="") -> float:
	if t>=.15 or view in EngineModel.CARTRIDGE_START: return t
	if t<=.04: return .015*t
	var u:=(t-.04)/.11
	var a:=.0006+.11*.015*u
	var b:=.15+.11*(u-1.)
	return lerpf(a,b,smoothstep(0.,1.,u))


func _inspection_changed(part: String) -> void:
	# Restore the parent group when leaving a close-up.
	# The camera's reset gesture also comes through this signal.
	for group in _temporary_groups:
		model.set_group_visible(group,_group_buttons[group].button_pressed or meter_open() and group in [&"wiring",&"solenoids"])
	_temporary_groups.clear()
	if _explode_slider and _explode_slider.value>0 and _explode_slider.value<.15:
		var mapped:=teardown_progress(_explode_slider.value,part)
		if not is_equal_approx(mapped,model._exploded): model.set_exploded(mapped)
	if part in TEMPORARY_DETAILS:
		_temporary_groups.append(INSPECT_GROUP[part])
		if INSPECT_SECONDARY.has(part):
			_temporary_groups.append(INSPECT_SECONDARY[part])
		if part=="ACSystem": _temporary_groups.append(&"ac_cores")
		if part=="CoolingStack": _temporary_groups.append_array([&"ac_cores",&"intercooler"])
		if part=="RadHoses": _temporary_groups.append(&"block")
		for group in _temporary_groups:
			model.set_group_visible(group,true)
	_route_label.text = InputProfile.say(ROUTE_NOTES.get(part,""))
	_route_label.visible = not _route_label.text.is_empty()
	var isolated := part == "Shafts" or part in OrbitCamera.DETAILS
	model.set_isolated_view(isolated)
	_legend.visible = _stroke_btn.button_pressed and not isolated
	if part == "":
		_pan_button.set_pressed_no_signal(false)
	_view_status.text = "VIEWING  •  " + _camera_buttons[part].text if part in _camera_buttons else "CHOOSE A SYSTEM"
	for key in _camera_buttons:
		_camera_buttons[key].set_pressed_no_signal(key == part)


func _inspect(part: String) -> void:
	var cam := get_node_or_null("../Camera3D") as OrbitCamera
	if not cam or not model:
		return
	if part == cam.inspection:
		part = ""
	if part == "Intercooler" or part in OrbitCamera.DETAILS:
		_cut_btn.button_pressed = false
	if part in OrbitCamera.DETAILS:
		_xray_btn.button_pressed = false
		_stroke_btn.button_pressed = false
	if INSPECT_SECONDARY.has(part) and part not in TEMPORARY_DETAILS:
		var secondary: StringName = INSPECT_SECONDARY[part]
		if not _group_buttons[secondary].button_pressed:
			_group_buttons[secondary].button_pressed = true
	if INSPECT_GROUP.has(part) and part not in TEMPORARY_DETAILS:
		var group: StringName = INSPECT_GROUP[part]
		if not _group_buttons[group].button_pressed:
			_group_buttons[group].button_pressed = true
			model.set_group_visible(group,true)
	cam.inspect(model,part)
	if _layout is TouchLayout: _layout.picked(part)


func set_audio(a: Node) -> void:
	audio = a


# ------------------------------------------------------------------ build helpers
func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


func _make_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_style())
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


func _make_tab(txt: String, left: bool) -> Button:
	var b := Button.new()
	b.name = txt.capitalize() + "Tab"
	b.text = txt
	b.custom_minimum_size = Vector2(132, BTN_MIN_Y)
	b.add_theme_font_size_override("font_size", 20)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	b.pressed.connect(_on_tab.bind(left))
	b.visible = false
	return b


func _lab_shortcut(id:String,title:String,width:float,cb:Callable) -> Button:
	var b:=Button.new()
	b.name=id
	b.text=title
	b.size=Vector2(width,BTN_MIN_Y)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#101e2b")
	style.border_color=Color("#905528")
	style.set_corner_radius_all(10)
	style.set_border_width_all(2)
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_font_size_override("font_size",23)
	b.add_theme_font_override("font",preload("res://assets/fonts/ChakraPetch-Bold.ttf"))
	b.add_theme_color_override("font_color",ACCENT)
	b.pressed.connect(cb)
	_root.add_child(b)
	return b


func _end_rig() -> void:
	sim.dyno.cancel(sim)
	sim.set_bench(0.,0.)
	_throttle_slider.set_value_no_signal(0.)
	_release_rig.visible=false


func _open_lab() -> void:
	if sim==null or (_lab_back and _lab_back.visible): return
	if _rev_btn.button_pressed: _on_rev_up()
	_scroll_finger= -1
	_scroll_dragging=false
	if not _lab_back:
		_lab_back=ColorRect.new()
		_lab_back.name="LabBackground"
		_lab_back.color=Lab.INK
		_lab_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_lab_back)
		_lab=Lab.new()
		_lab.name="PowertrainLab"
		_lab.sim=sim
		if audio and "waves" in audio: _lab.waves=audio.waves
		_lab.inspect.connect(_close_lab)
		_lab_back.add_child(_lab)
		_lab_back.resized.connect(_fit_lab)
	_root.visible=false
	_lab_back.visible=true
	_lab.enter()
	_fit_lab()
	var cam:=get_node_or_null("../Camera3D") as OrbitCamera
	if cam: cam.lock_for_lab(true)
	# Release the 3D rendering budget while the opaque instruments are up.
	_was_2d=get_viewport().disable_3d
	get_viewport().disable_3d=true


func _fit_lab() -> void:
	if not _lab_back: return
	var vp:=_lab_back.size
	var rect:=Rect2(Vector2.ZERO,vp)
	if InputProfile.touch(): rect=rect.intersection(InputProfile.safe_rect(get_viewport()))
	if not rect.has_area(): return
	# A wide phone moves the tabs beside the page to give it more height.
	_lab.arrange(InputProfile.touch() and (rect.size.x>rect.size.y*1.9 or rect.size.y<560.*InputProfile.dp(get_viewport())))
	var margin:=Vector2(16,12) if InputProfile.touch() else Vector2(32,24)
	var scale_to_fit:=minf((rect.size.x-margin.x)/_lab.extent.x,(rect.size.y-margin.y)/_lab.extent.y)
	_lab.scale=Vector2.ONE*scale_to_fit
	_lab.position=(rect.get_center()-_lab.extent*scale_to_fit*.5).round()


func _close_lab(part:String) -> void:
	if not _lab_back or not _lab_back.visible: return
	_lab_back.visible=false
	_root.visible=true
	get_viewport().disable_3d=_was_2d
	_pause_btn.set_pressed_no_signal(sim.paused)
	_on_pause(sim.paused)
	_throttle_slider.set_value_no_signal(sim.throttle)
	_release_rig.visible=sim.bench_rpm>0.
	var cam:=get_node_or_null("../Camera3D") as OrbitCamera
	if cam: cam.lock_for_lab(false)
	if not part.is_empty() and cam:
		_right_collapsed=false
		_switch_page("Inspect")
		for system:String in INSPECTIONS:
			for entry in INSPECTIONS[system]:
				if entry[0]==part: _choose_system(system)
		if cam.inspection!=part: _inspect(part)
		_update_layout()


func _on_tab(left: bool) -> void:
	if left:
		_layout.specs()
		return
	_right_collapsed = not _right_collapsed
	_update_layout()


func _style_button(b: Button, small := false) -> void:
	b.custom_minimum_size = Vector2(0, BTN_MIN_Y)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.06)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	var sb_on := sb.duplicate()
	sb_on.bg_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.28)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb_on)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 20 if small else 23)
	b.mouse_filter = Control.MOUSE_FILTER_PASS


func _label(txt: String, col: Color = TEXT, fs: int = 18) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", fs)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _h_sect(title: String) -> Label:
	var l := _label(title, ACCENT, 16)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# ------------------------------------------------------------------ left panel
func _build_left_panel() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left_panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	_left_list = v

	v.add_child(_h_sect("2003-05 DODGE NEON SRT-4"))
	var s := EngineSpecs
	var facts := _label("", TEXT, 17)
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.text = "\n".join([
		"2.4L I4 DOHC turbo  |  %.0f cc" % s.DISPLACEMENT_CC,
		"Bore x stroke  %.1f x %.1f mm" % [s.BORE, s.STROKE],
		"Compression  %.1f:1" % s.COMPRESSION,
		"Turbo  %s" % s.TURBO_MODEL,
		"Boost  %.0f psi (2004)" % s.BOOST_TARGET_PSI_2004,
		"Power  %.0f hp @ %d rpm" % [s.PEAK_HP_2004, s.PEAK_HP_RPM],
		"Torque  %.0f lb-ft @ %d-%d rpm" % [s.PEAK_TORQUE_LBFT, s.PEAK_TORQUE_RPM_LOW, s.PEAK_TORQUE_RPM_HIGH],
	])
	v.add_child(facts)

	v.add_child(_h_sect("LIVE"))
	_rpm_lbl = _label("rpm", TEXT, 16)
	_crank_lbl = _label("crank", TEXT, 17)
	_fire_lbl = _label("firing", TEXT, 17)
	_output_lbl = _label("output", TEXT, 17)
	for l in [_rpm_lbl, _crank_lbl, _fire_lbl, _output_lbl]:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		v.add_child(l)

	_driveline_lbl=_label("",Color("#edc295"),16)
	v.add_child(_driveline_lbl)
	# column headers
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	var widths := [28.0, 86.0, 54.0, 52.0, 53.0]
	var titles := ["CYL", "STROKE", "PISTON", "INTAKE", "EXH"]
	for i in 5:
		var l := _label(titles[i], DIM, 12)
		l.custom_minimum_size = Vector2(widths[i], 0)
		l.clip_text = true
		hdr.add_child(l)
	v.add_child(hdr)

	for c in 4:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 4)
		var lc := _label(str(c + 1), TEXT, 17)
		lc.custom_minimum_size = Vector2(widths[0], 0)
		r.add_child(lc)
		var chip := _label("--", Color.WHITE, 12)
		chip.custom_minimum_size = Vector2(widths[1], 0)
		chip.clip_text = true
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = COL_EXHAUST
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		chip.add_theme_stylebox_override("normal", sb)
		r.add_child(chip)
		var vals: Array[Label] = []
		for i in 3:
			var lv := _label("--", TEXT, 13)
			lv.custom_minimum_size = Vector2(widths[i + 2], 0)
			lv.clip_text = true
			r.add_child(lv)
			vals.append(lv)
		v.add_child(r)
		_cyl_chips.append(chip)
		_cyl_piston.append(vals[0])
		_cyl_intake.append(vals[1])
		_cyl_exhaust.append(vals[2])
	_route_label = _label("",Color("#edc295"),16)
	_route_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_label.visible = false
	v.add_child(_route_label)


# ------------------------------------------------------------------ right panel
func _input(event: InputEvent) -> void:
	if _lab_back and _lab_back.visible: return
	if event is InputEventKey and sim and visible and (_drive.key(event) or (_layout is DesktopLayout and _layout.key(event))):
		get_viewport().set_input_as_handled()
		return
	if _controls_scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _scroll_finger == -1 and _controls_scroll.is_visible_in_tree():
			if _controls_scroll.get_global_rect().has_point(event.position) and not _touching_pedal(event.position):
				_scroll_finger = event.index
				_scroll_origin = event.position
				_scroll_initial = _controls_scroll.scroll_vertical
				_scroll_dragging = false
		elif not event.pressed and event.index == _scroll_finger:
			_scroll_finger = -1
			if _scroll_dragging:
				_controls_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_END)
				_scroll_dragging = false
	elif event is InputEventScreenDrag and event.index == _scroll_finger:
		var offset: float = _scroll_origin.y - event.position.y
		if not _scroll_dragging and absf(offset) > 12:
			_scroll_dragging = true
			_controls_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
			if _rev_btn.button_pressed: _on_rev_up()
		if _scroll_dragging:
			_controls_scroll.scroll_vertical = _scroll_initial + roundi(offset)
			get_viewport().set_input_as_handled()


const INSPECTIONS := {
	"Engine": [
		["PistonSet","Piston + rod"],["Crankshaft","Crankshaft"],["Shafts","Shafts only"],["BeltDrive","Pulleys"],
		["OilCap","Oil cap"],["CoverPCV","PCV valve"],["GeneratorBracket","Gen. mount"],
		["Alternator","Generator"],["Starter","Starter only"],["StarterFit","Starter fit"],
		["FlywheelCover","Flywheel cover"],["EngineMounts","Engine mount"],["TransMounts","Trans mount"],
		["UpperStrut","Upper strut"],["LowerStrut","Lower strut"]],
	"Intake & fuel": [
		["IntakeManifold","Intake manifold"],["ThrottleBody","Throttle body"],["ThrottlePlugs","Throttle plugs"],
		["MAPSensor","MAP sensor"],["FuelRail","Injectors"],["FuelLine","Fuel line"],
		["FuelUnion","Rail fitting"],["Airbox","Airbox"],["Intercooler","Intercooler"],
		["ExhaustManifold","Exh. manifold"],["OutletStay","Elbow & stay"],["ConverterPipe","Downpipe"]],
	"Boost & vacuum": [
		["TIPSensor","TIP sensor"],["ChargeInsert","IAT / TIP"],["Solenoids","Solenoids"],
		["VacuumLines","Vacuum lines"],["PCVHose","PCV hose"],["PurgeTee","Purge tee"],
		["PurgeValve","Purge valve"],["HotMounts","Pipe mounts"],["Turbo","TD04LR"],["Wastegate","Wastegate"],
		["TurboCartridge","Cartridge"],["TurboRotor","Shaft & wheels"],
		["TurboJournals","Journal bearings"],["TurboThrust","Thrust & seals"],
		["TurboOil","Turbo oil lines"],["TurboWater","Turbo coolant"]],
	"Lubrication": [
		["OilPump","Oil pump"],["OilRotors","Oil rotors"],["OilRelief","Relief valve"],
		["OilChamber","Rotor seat"],["OilPan","Oil pan"],["PanBolts","Pan bolts"],["OilCooler","Filter stack"],
		["OilCoolerCore","Oil cooler"],["CoolerLines","Cooler lines"],["OilFilter","Oil filter"],["DipstickHandle","Dipstick"],
		["DipstickTube","Guide tube"],["DipstickRange","MIN / MAX"]],
	"Cooling": [
		["CoolingStack","Core stack"],["CoolingModule","Rad assembly"],["RadCore","Radiator"],["RadFans","Rad fans"],
		["RadHoses","Rad hoses"],["Recovery","Coolant bottle"],["WaterPump","Water pump"],
		["WaterImpeller","Impeller"],["WaterSpindle","Pump shaft"],["WaterFlange","Pump seal"],
		["HeaterLoop","Heater hoses"],["HeaterPack","Heater core"],["Thermostat","Thermostat"]],
	"A/C & steering": [
		["ACSystem","A/C system"],["ACCompressor","A/C clutch"],["ACLines","Lines only"],
		["ACLoop","Lines + comp."],["ACDrier","A/C drier"],["ACFront","Condenser"],
		["ACRear","Evap + TXV"],["PSPump","P/S pump"],["PSLines","P/S lines"],
		["PSCooler","P/S cooler"],["PowerSteeringCap","Steering cap"]],
	"Sensors": [
		["CrankSensor","Crank sensor"],["CamSensor","Cam sensor"],["UpstreamO2","O₂ upstream"],
		["DownstreamO2","O₂ downstream"],["KnockSensor","Knock sensor"],["OilPressureSwitch","Oil switch"]],
	"Electrical": [
		["Electrical","Electrical"],["Controller","PCM"],["PCMFace","PCM face"],
		["BatteryPack","Battery"],["PowerCenter","PDC"],["OpenPDC","PDC open"],["PDCLid","PDC lid map"],
		["EngineLoom","Engine loom"],["TransLoom","Trans loom"],["MainCables","Power feeds"],["CoilPack","Coil & leads"]],
	"T850 case": [
		["T850","T850"],["TInside","T850 open"],["TExterior","Slave side"],
		["TTop","End case"],["TBare","Case face"],["TEnd","End cover off"],
		["TBell","Bellhousing"],["TCase","Housing"],["TFill","Fill plug"],
		["TDrain","Drain socket"],["TSpeed","Speed sensor"],["TBackUp","Reverse light"]],
	"Gears & LSD": [
		["TPair","Shaft pair"],["TInputView","Input gearset"],["TOutputView","Output gearset"],["GearTrain","Gear train"],
		["TSelector","Engagement"],["Synchros","Synchros"],["TReverseView","Reverse"],
		["Quaife","Quaife LSD"],["QuaifeCore","LSD internals"],["ShiftTower","Shift plate"],
		["ShiftForks","Shift forks"]],
	"Clutch": [
		["TClutch","Clutch"],["TRelease","Fork / pivot"],["THydraulics","Hydraulics"],
		["TSlave","Slave"],["TForkPort","Fork plug"],["TForkOpen","Fork window"]],
	"Axles & CV": [
		["FrontDrive","Front drive"],["IntermediateDrive","Intermediate"],["LeftAxleView","Left axle"],
		["RightAxleView","Right axle"],["InnerCV","Inner CV"],["OuterCV","Outer CV"],
		["TripodOpen","Tripod open"],["RzeppaOpen","Rzeppa open"],["CarrierView","Carrier bearing"]],
}


func _touching_pedal(point: Vector2) -> bool:
	return _active_page == "Run" and (_throttle_slider.get_global_rect().has_point(point)
		or _drive.pedal.get_global_rect().has_point(point))


func _switch_page(title: String) -> void:
	if _active_page == "Run" and _rev_btn.button_pressed:
		_on_rev_up()
	_active_page = title
	for key in _pages:
		_pages[key].visible = key == title
		_tabs[key].set_pressed_no_signal(key == title)
	_view_controls.visible = title in ["Inspect", "Parts"]
	_controls_scroll.scroll_vertical = 0
	_update_layout()


func _choose_system(title: String) -> void:
	_systems.visible = title.is_empty()
	_back_button.visible = not title.is_empty()
	_back_button.text = "<  Systems    /    " + title
	for key in _detail_grids:
		_detail_grids[key].visible = key == title
	_controls_scroll.scroll_vertical = 0
	_update_layout()


func _compact_button(id: String, title: String) -> Button:
	var b := Button.new()
	b.name = id
	b.text = title
	_style_button(b,true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 58
	b.add_theme_font_size_override("font_size",17)
	return b


func _build_inspection_picker(page: VBoxContainer) -> void:
	_view_status = _label("CHOOSE A SYSTEM",ACCENT,16)
	page.add_child(_view_status)
	_back_button = _compact_button("AllSystems","")
	_back_button.pressed.connect(_choose_system.bind(""))
	_back_button.add_theme_color_override("font_color",ACCENT)
	page.add_child(_back_button)
	_systems.columns = 2
	page.add_child(_systems)
	for title in INSPECTIONS:
		var system := _compact_button("System"+str(_systems.get_child_count()),title)
		system.pressed.connect(_choose_system.bind(title))
		system.custom_minimum_size.y = 69
		_systems.add_child(system)
		var grid := GridContainer.new()
		grid.columns = 2
		_detail_grids[title] = grid
		page.add_child(grid)
		for item in INSPECTIONS[title]:
			var button := _compact_button("Inspect"+item[0],item[1])
			button.toggle_mode = true
			button.pressed.connect(_inspect.bind(item[0]))
			_camera_buttons[item[0]] = button
			grid.add_child(button)
	_choose_system("")


func _build_right_panel() -> void:
	var scroll := ScrollContainer.new()
	_controls_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_deadzone = 12
	scroll.scroll_started.connect(func():
		if _rev_btn.button_pressed: _on_rev_up())
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var stack := VBoxContainer.new()
	_right_panel.add_child(stack)
	var nav := HBoxContainer.new()
	_nav = nav
	nav.add_theme_constant_override("separation",3)
	stack.add_child(nav)
	stack.add_child(_view_controls)
	stack.add_child(scroll)
	scroll.follow_focus = true
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	for title in ["Run", "Parts", "Inspect", "Tools"]:
		var tab := _compact_button("Tab"+title,title)
		tab.toggle_mode = true
		var active := StyleBoxFlat.new()
		active.bg_color = Color("#ff9c45")
		active.set_corner_radius_all(8)
		tab.add_theme_stylebox_override("pressed",active)
		tab.add_theme_stylebox_override("hover_pressed",active)
		tab.add_theme_color_override("font_pressed_color",Color("#191e26"))
		tab.add_theme_color_override("font_hover_pressed_color",Color("#191e26"))
		tab.pressed.connect(_switch_page.bind(title))
		_tabs[title] = tab
		nav.add_child(tab)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation",6)
		page.name = title+"Page"
		pages.add_child(page)
		_pages[title] = page
	var v: VBoxContainer = _pages["Run"]

	v.add_theme_constant_override("separation",3)
	_start_btn = Button.new()
	_start_btn.name = "StartStop"
	_start_btn.text = "RUNNING"
	_start_btn.toggle_mode = true
	_start_btn.button_pressed = true
	_style_button(_start_btn)
	_start_btn.toggled.connect(_on_start_stop)
	v.add_child(_start_btn)

	# throttle: a full-width slider over the hold-to-rev button
	_throttle_title = _h_sect("THROTTLE   0%")
	v.add_child(_throttle_title)
	_throttle_slider = HSlider.new()
	_throttle_slider.name = "ThrottleSlider"
	_throttle_slider.min_value = 0.0
	_throttle_slider.max_value = 1.0
	_throttle_slider.step = 0.01
	_throttle_slider.focus_mode = Control.FOCUS_NONE
	_throttle_slider.value_changed.connect(_on_throttle)
	v.add_child(_throttle_slider)
	_rev_btn = Button.new()
	_rev_btn.name = "HoldToRev"
	_rev_btn.text = "HOLD TO REV"
	_style_button(_rev_btn)
	_rev_btn.button_down.connect(_on_rev_down)
	_rev_btn.button_up.connect(_on_rev_up)
	v.add_child(_rev_btn)
	_drive.setup(self)
	v.add_child(_drive)

	v.add_child(_h_sect("PLAYBACK SPEED"))
	var slow_row := HBoxContainer.new()
	slow_row.add_theme_constant_override("separation", 4)
	for f in [1.0, 0.25, 0.1, 0.02]:
		var b := Button.new()
		b.name = "Slowmo" + str(f).replace("0.", "p")
		b.text = "x%s" % str(f)
		_style_button(b, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = is_equal_approx(f, 1.0)
		b.pressed.connect(_on_slowmo.bind(f))
		slow_row.add_child(b)
		_slowmo_buttons.append(b)
	v.add_child(slow_row)

	var step_row := HBoxContainer.new()
	step_row.add_theme_constant_override("separation", 4)
	_step_minus = Button.new()
	_step_minus.name = "CrankStepMinus"
	_step_minus.text = "-1 deg"
	_style_button(_step_minus, true)
	_step_minus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_minus.disabled = true
	_step_minus.pressed.connect(func() -> void:
		if sim != null:
			sim.step_crank(-1.0))
	step_row.add_child(_step_minus)
	_step_plus = Button.new()
	_step_plus.name = "CrankStepPlus"
	_step_plus.text = "+1 deg"
	_style_button(_step_plus, true)
	_step_plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_plus.disabled = true
	_step_plus.pressed.connect(func() -> void:
		if sim != null:
			sim.step_crank(1.0))
	step_row.add_child(_step_plus)
	_pause_btn = Button.new()
	_pause_btn.name = "Pause"
	_pause_btn.text = "PAUSE"
	_style_button(_pause_btn, true)
	_pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_btn.toggle_mode = true
	_pause_btn.toggled.connect(_on_pause)
	step_row.add_child(_pause_btn)
	v.add_child(step_row)

	v = _pages["Tools"]
	v.add_child(_h_sect("ENGINE VIEW"))
	var xr_row := HBoxContainer.new()
	xr_row.add_theme_constant_override("separation", 4)
	_xray_btn = Button.new()
	_xray_btn.name = "ToggleXray"
	_xray_btn.text = "X-RAY"
	_style_button(_xray_btn, true)
	_xray_btn.toggle_mode = true
	_xray_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xray_btn.toggled.connect(func(on: bool) -> void:
		if model != null:
			model.set_xray(on))
	xr_row.add_child(_xray_btn)
	_cut_btn = Button.new()
	_cut_btn.name = "ToggleCutaway"
	_cut_btn.text = "CUTAWAY"
	_style_button(_cut_btn, true)
	_cut_btn.toggle_mode = true
	_cut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cut_btn.toggled.connect(func(on: bool) -> void:
		# The entire seal and flange lie forward of the cut plane.
		if on and (_camera_buttons["Intercooler"].button_pressed or _camera_buttons["WaterFlange"].button_pressed):
			_inspect("")
		if model != null:
			model.set_cutaway(on))
	xr_row.add_child(_cut_btn)
	_stroke_btn = Button.new()
	_stroke_btn.name = "ToggleStrokes"
	_stroke_btn.text = "STROKES"
	_style_button(_stroke_btn, true)
	_stroke_btn.toggle_mode = true
	_stroke_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stroke_btn.toggled.connect(_on_strokes)
	xr_row.add_child(_stroke_btn)
	for btn in [_xray_btn,_cut_btn,_stroke_btn]:
		btn.add_theme_font_size_override("font_size",17)
	v.add_child(xr_row)

	_root.add_child(_guide)
	_root.move_child(_guide,0)
	v.add_child(_h_sect("SERVICE GUIDE"))
	var pins := Button.new()
	pins.name = "PartLabels"
	pins.text = "Tap for part names"
	pins.toggle_mode = true
	_style_button(pins,true)
	pins.toggled.connect(_guide.enable_labels)
	_labels_btn = pins
	v.add_child(pins)
	_meter_btn = Button.new()
	_meter_btn.name = "MeterFaults"
	_meter_btn.text = "Meter & faults"
	_meter_btn.toggle_mode = true
	_style_button(_meter_btn,true)
	_meter_btn.toggled.connect(show_meter)
	v.add_child(_meter_btn)
	var modes := GridContainer.new()
	modes.columns = 2
	v.add_child(modes)
	for key in _guide.COLORS:
		var mode := Button.new()
		mode.name = key + "Flow"
		mode.text = key
		mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode.toggle_mode = true
		_style_button(mode,true)
		for state in ["font_color","font_pressed_color","font_hover_color"]:
			mode.add_theme_color_override(state,_guide.COLORS[key])
		mode.toggled.connect(_guide.toggle.bind(key))
		modes.add_child(mode)
	v = _pages["Parts"]
	v.add_child(_h_sect("VISIBLE PARTS  •  TAP TO TOGGLE"))
	var filters := HBoxContainer.new()
	v.add_child(filters)
	var grids := {}
	var tabs := {}
	for title in ["Engine", "Vehicle"]:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.visible = title == "Engine"
		grids[title] = grid
		v.add_child(grid)
		var tab := _compact_button("Parts"+title,title)
		tab.toggle_mode = true
		tab.button_pressed = grid.visible
		tabs[title] = tab
		tab.pressed.connect(func():
			for key in grids:
				grids[key].visible = key == title
				tabs[key].set_pressed_no_signal(key == title)
			_controls_scroll.scroll_vertical = 0
			_update_layout())
		filters.add_child(tab)
	for g in GROUPS:
		var b := Button.new()
		b.name = "Toggle" + String(g).capitalize()
		b.text = {&"shields":"Heat shields",&"axles":"Axles & carrier",&"ac_lines":"A/C lines",&"ac_cores":"A/C cores & drier",&"ac_compressor":"A/C compressor",
			&"recovery":"Coolant bottle", &"sensors":"O₂, knock & oil", &"wiring":"PCM, power & looms",
			&"radiator":"Radiator & hoses",&"heater":"Heater core & hoses",&"fuel_line":"Fuel line"}.get(g,String(g).capitalize())
		_style_button(b, true)
		b.toggle_mode = true
		b.button_pressed = not GROUPS_OFF.has(g)
		b.pressed.connect(_on_group_toggle.bind(g))
		_group_buttons[g] = b
		b.custom_minimum_size.y = 54
		b.add_theme_font_size_override("font_size",17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = {&"ac_cores":"Cores & drier", &"ac_compressor":"Compressor",
			&"heater":"Heater loop", &"radiator":"Radiator", &"wiring":"PCM & wiring",
			&"engine_mount":"Engine mount", &"trans_mount":"Trans mount", &"body":"Body outline"}.get(g,b.text)
		var engine_group: bool = g in [&"block",&"head",&"covers",&"cams",&"valvetrain",&"rotating",
			&"belt",&"intake",&"exhaust",&"turbo",&"shields",&"intercooler",&"airbox",&"solenoids",&"fuel_line"]
		grids["Engine" if engine_group else "Vehicle"].add_child(b)

	_explode_title = _h_sect("EXPLODED VIEW    0%")
	_view_controls.add_child(_explode_title)
	_explode_slider = HSlider.new()
	_explode_slider.name = "ExplodedSlider"
	_explode_slider.min_value = 0.0
	_explode_slider.max_value = 1.0
	_explode_slider.step = 0.001
	_explode_slider.custom_minimum_size = Vector2(0, BTN_MIN_Y)
	_explode_slider.value_changed.connect(func(t: float) -> void:
		if model != null:
			var cam:=get_node_or_null("../Camera3D") as OrbitCamera
			var view:=cam.inspection if cam else ""
			model.set_exploded(teardown_progress(t,view))
		var progress:="%.1f" % (t*100) if t>0. and t<.1 else str(roundi(t*100))
		_explode_title.text=("EXPLODED   " if InputProfile.touch() else "EXPLODED VIEW    ")+progress+"%")
	_view_controls.add_child(_explode_slider)
	var camera_row := HBoxContainer.new()
	_view_controls.add_child(camera_row)
	_pan_button = Button.new()
	_pan_button.name = "PanMode"
	_pan_button.text = "Pan mode"
	_pan_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pan_button.toggle_mode = true
	_style_button(_pan_button,true)
	_pan_button.toggled.connect(func(on: bool) -> void:
		var cam := get_node_or_null("../Camera3D") as OrbitCamera
		if cam: cam.pan_mode = on)
	camera_row.add_child(_pan_button)
	var reset := _compact_button("ResetView","Reset view")
	reset.pressed.connect(_inspect.bind(""))
	_reset_button = reset
	camera_row.add_child(reset)
	_build_inspection_picker(_pages["Inspect"])
	v = _pages["Tools"]
	v.add_child(_h_sect("CYLINDER FOCUS"))
	var focus_row := HBoxContainer.new()
	focus_row.add_theme_constant_override("separation", 4)
	for i in 5:
		var b := Button.new()
		b.name = "Focus" + ("All" if i == 0 else str(i))
		b.text = "All" if i == 0 else str(i)
		_style_button(b, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = i == 0
		b.pressed.connect(_on_focus.bind(i))
		focus_row.add_child(b)
		_focus_buttons.append(b)
	v.add_child(focus_row)

	v.add_child(_h_sect("RENDERING"))
	var quality := HBoxContainer.new()
	var shadows := Button.new()
	shadows.name = "ToggleShadows"
	shadows.text = "SHADOWS"
	_style_button(shadows,true)
	shadows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shadows.toggle_mode = true
	shadows.button_pressed = true
	shadows.toggled.connect(func(on: bool) -> void:
		var key := get_node_or_null("../StudioEnv/Key") as DirectionalLight3D
		if key: key.shadow_enabled = on)
	quality.add_child(shadows)
	var scale_btn := Button.new()
	scale_btn.name = "RenderScale"
	scale_btn.text = "3D 100%"
	_style_button(scale_btn,true)
	scale_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_btn.toggle_mode = true
	scale_btn.toggled.connect(func(on: bool) -> void:
		get_viewport().scaling_3d_scale = 0.75 if on else 1.0
		scale_btn.text = "3D 75%" if on else "3D 100%")
	quality.add_child(scale_btn)
	v.add_child(quality)
	var graphics := preload("res://scripts/graphics/render_options.gd").new()
	graphics.name = "GraphicsOptions"
	add_child(graphics)
	graphics.build(self,v,scale_btn)
	_switch_page("Run")


# ------------------------------------------------------------------ gauges
func _make_gauge(gmin: float, gmax: float, red: float, lbl: String, unit: String) -> Control:
	var g: Control = GaugeScript.new()
	g.gauge_min = gmin
	g.gauge_max = gmax
	g.red_from = red
	g.label = lbl
	g.unit = unit
	g.ticks = 8
	g.custom_minimum_size = Vector2(120, 150)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return g


func _build_gauges() -> void:
	var red_frac := 6000.0 / 8000.0
	tach = _make_gauge(0.0, 8000.0, red_frac, "RPM x1000", "")
	tach.name = "Tachometer"
	tach.ticks = 8
	tach.label_div = 1000.0
	boost_gauge = _make_gauge(-30.0, 20.0, (15.0 + 30.0) / 50.0, "BOOST psi", "")
	boost_gauge.name = "BoostGauge"
	boost_gauge.ticks = 5
	# 2004 Neon SRT-4 owner manual, Turbo instrument cluster, p. 62.
	speedometer = _make_gauge(0, 160, 1, "MPH", "")
	speedometer.name = "Speedometer"
	coolant_gauge = _make_gauge(140, 260, 0.9, "COOLANT F", "")
	coolant_gauge.name = "CoolantGauge"
	coolant_gauge.ticks = 2
	coolant_gauge.markings = ["140", "200°F", "260"]
	fuel_gauge = _make_gauge(0, 1, 1, "FUEL", "")
	fuel_gauge.name = "FuelGauge"
	fuel_gauge.markings = ["0/1", "1/2", "1/1"]
	fuel_gauge.ticks = 2
	coolant_gauge.face = GaugeScript.Face.COOLANT
	speedometer.face = GaugeScript.Face.SPEED
	tach.face = GaugeScript.Face.TACH
	fuel_gauge.face = GaugeScript.Face.FUEL
	for g in [coolant_gauge, speedometer, tach, fuel_gauge, boost_gauge]:
		_gauge_row.add_child(g)
	boost_gauge.markings = ["30", "20", "10", "0", "10", "20"]
	boost_gauge.label = "inHg  /  psi"
	boost_gauge.show_readout = false


# ------------------------------------------------------------------ layout
func _refit() -> void:
	if _refitting: return
	_refitting=true
	await get_tree().process_frame
	_refitting=false
	_update_layout()


func _update_layout() -> void:
	if _root == null or _layout == null:
		return
	_update_key()
	_left_tab.visible = true
	_layout.arrange()
	_fit_lab()


## Four factory dial positions and a physically separate boost pod, centred
## along the bottom of the given area.
func _place_gauges(area: Rect2) -> void:
	var scale_factor := minf((area.size.x - 8) / 948.0, area.size.y / 206.0)
	var group_size := Vector2(948, 206) * maxf(scale_factor,.01)
	_gauge_row.position = Vector2(area.get_center().x - group_size.x * 0.5, area.end.y - group_size.y)
	_gauge_row.size = group_size
	_cluster_back.position = _gauge_row.position
	_cluster_back.size = Vector2(760, 206) * scale_factor
	var gauges := [coolant_gauge, speedometer, tach, fuel_gauge, boost_gauge]
	var dial_rects := [Rect2(31, 75, 114, 114), Rect2(162, 9, 185, 185),
		Rect2(387, 9, 185, 185), Rect2(601, 75, 114, 114), Rect2(776, 17, 170, 174)]
	for i in gauges.size():
		var dial: Control = gauges[i]
		dial.custom_minimum_size = Vector2.ZERO
		dial.position = dial_rects[i].position * scale_factor
		dial.size = dial_rects[i].size * scale_factor



# ------------------------------------------------------------------ callbacks
## Meter and fault card over the 3D engine. It takes the place of the specs.
func show_meter(on: bool) -> void:
	if on and not _meter:
		_meter = preload("res://scripts/ui/meter_card.gd").new()
		_meter.sim = sim
		_meter.guide = _guide
		_root.add_child(_meter.overlay)
		_root.move_child(_meter.overlay,1)
		_root.add_child(_meter)
		_guide.meter = _meter
		_meter.closed.connect(func(): _meter_btn.set_pressed_no_signal(false); show_meter(false))
	if not _meter: return
	if not on and _meter.open: _meter.show_card(false) # comes back here through closed
	if on:
		_meter.show_card(true)
		_left_collapsed = true
		if _layout is TouchLayout and not _layout._wide(): _right_collapsed = true
	# The harness has to be there to be touched. The buttons on Parts keep their state.
	for g in [&"wiring",&"solenoids"]: model.set_group_visible(g,on or _group_buttons[g].button_pressed or g in _temporary_groups)
	var cam := get_node_or_null("../Camera3D")
	if cam: cam.metering = on
	_meter_btn.set_pressed_no_signal(on)
	_update_layout()


func meter_open() -> bool:
	return _meter!=null and _meter.open


func _on_start_stop(on: bool) -> void:
	if on and sim:
		if sim.state.drive.pedal<.95 or sim.state.drive.clutch<.9:
			sim.state.drive.warn("Clutch in to start")
			_start_btn.set_pressed_no_signal(false)
			return
		sim.request_start()
	elif sim != null:
		sim.key_off()
		_throttle_slider.set_value_no_signal(0.0)
	_start_btn.text = "RUNNING" if on else "START"


func _on_throttle(v: float) -> void:
	if sim != null:
		sim.throttle = v


func _on_rev_down() -> void:
	if sim != null and sim.running:
		sim.throttle = 1.0
		_throttle_slider.set_value_no_signal(1.0)


func _on_rev_up() -> void:
	if sim != null:
		sim.throttle = 0.0
		_throttle_slider.set_value_no_signal(0.0)


func _on_strokes(on: bool) -> void:
	if on and model != null and model._isolated_view:
		_inspect("")
	if model != null: model.set_strokes(on)
	_legend.visible = on
	if on:
		_update_key()
		# One idle cycle takes ~7 s at this rate. Respect manual overrides.
		if sim != null and sim.slowmo > 0.02:
			var previous: float = sim.slowmo
			_on_slowmo(0.02)
			_restore_speed = previous
	elif _restore_speed > 0.0:
		_on_slowmo(_restore_speed)


func _update_key(_amount := 0.0) -> void:
	if _legend == null: return
	_key_row.visible = _explode_slider.value == 0.0
	_reassemble.visible = not _key_row.visible
	var middle := _legend.position.x+_legend.size.x*.5
	_legend.reset_size()
	_legend.position.x = middle-_legend.size.x*.5


func _on_slowmo(f: float) -> void:
	_restore_speed = -1.0
	if sim != null:
		sim.slowmo = f
	for b in _slowmo_buttons:
		b.button_pressed = b.text == "x%s" % str(f)


func _on_pause(on: bool) -> void:
	if sim != null:
		sim.paused = on
	_step_minus.disabled = not on
	_step_plus.disabled = not on
	_pause_btn.text = "RESUME" if on else "PAUSE"


func _on_group_toggle(g: StringName) -> void:
	var b: Button = _group_buttons[g]
	if model != null:
		model.set_group_visible(g, b.button_pressed)
		var cam := get_node_or_null("../Camera3D") as OrbitCamera
		if cam and cam.inspection.is_empty(): cam.frame_assembly()
		if cam and (cam.inspection == "Shafts" or (not b.button_pressed and (
				g in _temporary_groups or INSPECT_GROUP.get(cam.inspection) == g or INSPECT_SECONDARY.get(cam.inspection) == g))):
			cam._reset()


func _on_focus(i: int) -> void:
	if model != null:
		model.focus_cylinder(i)
		var camera := get_node_or_null("../Camera3D") as OrbitCamera
		if camera and camera.inspection in ["PistonSet","FuelRail"]:
			camera.inspect(model,camera.inspection)
	for j in _focus_buttons.size():
		_focus_buttons[j].button_pressed = j == i


# ------------------------------------------------------------------ live update
func update(state: EngineStateScript, delta: float) -> void:
	hud_state = state
	_t += delta
	if state == null: return
	if _stroke_btn.button_pressed:
		_update_phases(state)
	if _t < 0.1:
		return
	_t = 0.0
	# readouts average over ~0.3 s so rev-limiter fuel cuts don't flicker the numbers to zero
	_hp_avg = lerpf(_hp_avg, state.power_hp, 0.15)
	_tq_avg = lerpf(_tq_avg, state.torque_lbft, 0.15)
	_drive.refresh(state.drive)
	_layout.refresh(state.drive)
	_show_cooling()
	var d:=state.drive
	_driveline_lbl.text="T850  %s    %+.1f mph    In %.0f rpm\nL  %+.0f rpm     %+.0f Nm\nR  %+.0f rpm     %+.0f Nm" % [
		d.label(d.gear),d.speed*2.23694,d.input_w/d.RAD,
		(d.carrier_w+d.split_w)/d.RAD,d.left_nm,(d.carrier_w-d.split_w)/d.RAD,d.right_nm]
	if sim is Lab.Simulation:
		var warnings:=PackedStringArray()
		if sim.obd.oil_lamp: warnings.append("OIL")
		if sim.obd.heat_lamp: warnings.append("TEMP")
		if sim.obd.battery_lamp: warnings.append("BATT")
		if state.mil: warnings.append("MIL")
		_lab_button.text=_layout.lab_text(warnings[0] if not warnings.is_empty() else "")
		_lab_button.add_theme_color_override("font_color",Lab.RED if not warnings.is_empty() else ACCENT)
		if _release_rig.visible and sim.bench_rpm==0.: _throttle_slider.set_value_no_signal(sim.throttle)
		_release_rig.visible=sim.bench_rpm>0.
		_start_btn.disabled=sim.cranking
	if sim and sim.running!=_start_btn.button_pressed:
		_start_btn.set_pressed_no_signal(sim.running)
		_start_btn.text="RUNNING" if sim.running else "START"
		if not sim.running: _throttle_slider.set_value_no_signal(0)
	_throttle_title.text="THROTTLE   %d%%"%roundi(sim.throttle*100. if sim else 0.)
	if state.cranking: _start_btn.text="CRANKING"
	elif not state.running and not _start_btn.button_pressed: _start_btn.text="START"
	_rpm_lbl.text = "%.0f rpm   %.0f hp   %.0f lb-ft" % [state.rpm, _hp_avg, _tq_avg]
	_crank_lbl.text = "crank %.0f deg   advance %.0f deg" % [state.crank_deg, state.ignition_advance_deg]
	var fired := _firing_cylinder(state)
	_fire_lbl.text = "firing %s   turbo %.0f rpm" % ["cyl %d" % fired if state.burn_mask & (1 << (fired - 1)) else "—", state.turbo_rpm]
	var mixture:="%.1f"%state.afr if state.fuel_gs>0. else "—"
	_output_lbl.text = "MAP %+.1f psi   AFR %s   EGT %.0f C" % [state.boost_psi, mixture, state.exhaust_gas_temp_c]
	if not _stroke_btn.button_pressed: _update_phases(state)
	for c in 4:
		_cyl_piston[c].text = "%.1f" % state.piston_mm[c]
		_cyl_intake[c].text = "%.2f" % state.intake_lift_mm[c]
		_cyl_exhaust[c].text = "%.2f" % state.exhaust_lift_mm[c]

	# gauges
	(tach as GaugeScript).set_value(state.rpm)
	if state.boost_psi < 0.0:
		(boost_gauge as GaugeScript).set_value(state.boost_psi * 2.036)   # vacuum: inHg below zero
	else:
		(boost_gauge as GaugeScript).set_value(state.boost_psi)
	(speedometer as GaugeScript).set_value(sim.road_speed_mph() if sim != null else 0.0)
	(speedometer as GaugeScript).set_trip_miles(sim.trip_miles if sim != null else 0.0)
	# Keep the mechanical plant and the PCM's substituted ECT distinct.
	var indicated:float=sim.pcm.ect_c if sim else state.coolant_c
	(coolant_gauge as GaugeScript).set_value(indicated*1.8+32.)
	(fuel_gauge as GaugeScript).set_value(state.fuel_fraction)


const COOLING_VIEWS := ["CoolingStack","CoolingModule","RadFans","Thermostat"]

## The fans and the thermostat on screen follow Engine Lab. Say what they do.
func _show_cooling() -> void:
	var cam := get_node_or_null("../Camera3D") as OrbitCamera
	if not cam or not sim is Lab.Simulation or cam.inspection not in COOLING_VIEWS: return
	var asked: String = ["off","low speed","high speed"][sim.pcm.fan_stage]
	_parts_hint.text = "Fans %s, %d%%  ·  Coolant %d °C  ·  Thermostat %d%% open" % [
		asked,roundi(hud_state.fan_fraction*100),roundi(hud_state.coolant_c),roundi(hud_state.thermostat*100)]


func _update_phases(state: EngineStateScript) -> void:
	for c in 4:
		var phase: String = state.stroke_phase[c]
		var chip := _cyl_chips[c]
		if chip.text == phase.capitalize(): continue
		chip.text = phase.capitalize()
		var col: Color
		match phase:
			"intake":
				col = COL_INTAKE
			"compression":
				col = COL_COMPRESSION
			"power":
				col = COL_POWER
			_:
				col = COL_EXHAUST
		chip.add_theme_color_override("font_color", Color(0.12, 0.1, 0.02) if phase == "compression" else Color.WHITE)
		var sb: StyleBoxFlat = chip.get_theme_stylebox("normal") as StyleBoxFlat
		if sb != null:
			sb.bg_color = col


func _firing_cylinder(state: EngineStateScript) -> int:
	# The cylinder whose plug fired last. The next one takes over at its own spark, before TDC.
	var best := 1
	var least := 720.0
	for c in 4:
		var since: float = fposmod(state.crank_deg - EngineSpecs.FIRE_OFFSET_DEG[c] + state.ignition_advance_deg, 720.0)
		if since < least:
			least = since
			best = c + 1
	return best
