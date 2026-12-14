## Drag to orbit, two fingers or right drag to pan. Pinch/wheel zooms
## about the gesture. Double tap or double click restores the whole engine.
class_name OrbitCamera
extends Camera3D

const TARGET := Vector3(0, 0.2, 0)
const DIST_MIN := 0.07
const DIST_MAX := 4.0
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
const DETAIL_LAYER := 1 << 2
const WATER_DETAILS := ["WaterPump","WaterSpindle","WaterImpeller","WaterFlange"]
const AIR_DETAILS := ["Airbox","Solenoids","TIPSensor","VacuumLines"]
const DETAILS := WATER_DETAILS+AIR_DETAILS+["Alternator","ACCompressor","OilPump","OilRotors","OilRelief","OilChamber","OilCoolerCore","OilFilter","DipstickHandle","DipstickTube","DipstickRange","CoverPCV",
	"OilCap","PowerSteeringCap","FuelRail","MAPSensor","PistonSet","BeltDrive","CrankSensor","CamSensor","Starter","ThrottleBody",
	"IntakeManifold","ExhaustManifold"]
var _water_model: EngineModel
var _moving_group: Node3D
var _standalone: Node3D
var _piston_x := 0.0

signal inspection_changed(part: String)
var inspection := ""
var _anchors: Array[MeshInstance3D] = []
var _centre := Vector3.ZERO
var _normal_layers: int
var _fit_distance := 1.0
var _fit_pitch := 0.0
var _fit_yaw := 0.0
var pan_mode := false
const DOUBLE_TAP_S := 0.3
const DOUBLE_TAP_PX := 48.0

var yaw_deg := YAW_START
var pitch_deg := PITCH_START
var dist := DIST_START
var _target := TARGET

var _touches := {}                # touch index -> last position (Vector2)
var _last_tap_us := -1000000
var _last_tap_pos := Vector2.ZERO


func _ready() -> void:
	_normal_layers = cull_mask
	near = 0.003
	far = 12.0
	fov = 38.0          # tighter than the default 75 so the engine fills the view at 1.6 m
	_reset()


func _clear_anchors() -> void:
	if is_instance_valid(_water_model):
		_water_model.set_water_detail(false)
	_water_model = null
	if inspection in DETAILS:
		for m in _anchors:
			if is_instance_valid(m): m.layers &= ~DETAIL_LAYER
	_anchors.clear()
	_moving_group = null
	if is_instance_valid(_standalone):
		_standalone.free()
	_standalone = null


func inspect(model: EngineModel, part: String) -> void:
	if part == "":
		_reset()
		return
	_clear_anchors()
	var names := [part]
	match part:
		"Shafts":
			names = ["BalanceShaftLeft","BalanceShaftRight"]
			yaw_deg = 9
			pitch_deg = 30
		"Starter":
			_standalone = model.create_starter_reference()
			names = [_standalone.name]
			yaw_deg = -161
			pitch_deg = 17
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
			names = ["IntakeManifold","IntakeManifoldGasket","MAPMount","ThrottleSocket"]
			yaw_deg = 153
			pitch_deg = 31
		"ExhaustManifold":
			names = ["ExhaustManifold","ExhaustManifoldGasket"]
			yaw_deg = 38
			pitch_deg = 24
		"ThrottleBody":
			names = ["ThrottleSocket","ThrottleAdapterRing","ThrottleSpacer","ThrottleGaskets","ThrottleBody",
				"ThrottleHardware","ThrottleSleeve","ThrottleSensors","ThrottlePlate","ThrottleReturn",
				"IdleAirMotor","IdleAirConnector"]
			yaw_deg = -76
			pitch_deg = -13
		"Airbox":
			names = ["Airbox","AirboxLid","AirboxMounts","AirboxHardware","AirFilter","AirFilterSeal","AirboxScrews"]
			yaw_deg = 151
			pitch_deg = 31
		"TIPSensor":
			names = ["TIPSensor","TIPBracket","TIPPlug","TIPPlugLock","TIPContacts","TIPClips","TIPBoots"]
			yaw_deg = 130
			pitch_deg = 36
		"Solenoids","VacuumLines":
			names.clear()
			for node in model.get_node("Factory/solenoids").get_children():
				if part=="VacuumLines" or "Solenoid" in String(node.name): names.append(node.name)
			yaw_deg = 128 if part=="Solenoids" else 106
			pitch_deg = 41 if part=="Solenoids" else 44
		"MAPSensor":
			names = ["MAPSensor","MAPBolts","MAPPlug","MAPMount"]
			yaw_deg = 154
			pitch_deg = 27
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
			names = ["Piston%d"%index,"Rod%d"%index,"PistonOilJet%d"%index]
			_moving_group = model.get_node("Factory/rotating")
			_piston_x = RotatingParts.cyl_x(index-1)*MeshKit.MM
			yaw_deg = -112
			pitch_deg = 12
		"Alternator","ACCompressor":
			var generator := part=="Alternator"
			if generator:
				names = ["GeneratorHousing","GeneratorDetail","GeneratorBolts","GeneratorBracket",
					"AccessoryWindings","AccessoryLocks","alternator"]
			else:
				names = ["ACHousing","ACDetail","ACBolts","CompressorFeet","ac"]
			_moving_group = model.get_node("Factory/belt")
			yaw_deg = -58 if generator else 127
			pitch_deg = 20 if generator else 24
		"BeltDrive":
			names = ["belt"]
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
		"OilCoolerCore":
			names = ["OilCooler","OilCoolerLand","OilCoolerFins"]
			yaw_deg = -67
			pitch_deg = 13
		"OilFilter":
			names = [part,"OilFilterBase","OilFilterGasket","OilFilterPrint"]
			yaw_deg = 37
			pitch_deg = -15
		"OilCooler":
			names = ["OilCooler","OilFilterAdapter","OilFilter","OilCoolerBolt","OilCoolerSeal"]
			yaw_deg = 24
			pitch_deg = -14
		"OilPan":
			yaw_deg = 14
			pitch_deg = -37
		"GeneratorBracket":
			yaw_deg = 24
			pitch_deg = -27
		"Intercooler":
			yaw_deg = 180
			pitch_deg = 16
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
	if part in DETAILS:
		cull_mask = DETAIL_LAYER
		for m in _anchors: m.layers |= DETAIL_LAYER
	var bounds := _bounds()
	_centre = bounds.get_center()
	_target = _centre
	_fit_pitch = deg_to_rad(pitch_deg)
	_fit_yaw = deg_to_rad(yaw_deg)
	_fit_distance = _framing(bounds)
	dist = _fit_distance
	_target.y -= 0.13*dist*tan(deg_to_rad(fov/2))
	_apply()
	inspection_changed.emit(part)


func _framing(bounds: AABB) -> float:
	# Keep the part above the instrument cluster. Fit to the usable area
	# between the side panels, allowing for depth and camera inclination.
	var size := get_viewport().get_visible_rect().size
	var tan_half := tan(deg_to_rad(fov/2))
	var vertical := bounds.size.y*cos(_fit_pitch) + bounds.size.z*absf(sin(_fit_pitch))
	var horizontal := bounds.size.x + bounds.size.z*absf(sin(_fit_yaw))
	var fit := maxf(vertical/0.63,horizontal*size.y/(size.x*0.61))
	return clampf(fit/(2*tan_half)+bounds.size.z*0.5, DIST_MIN, DIST_MAX)


func _bounds() -> AABB:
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
	if inspection == "BeltDrive":
		return _moving_group.global_transform*AABB(Vector3(-.36,-.142,-.274),Vector3(.166,.584,.52))
	var box := AABB()
	for mi in _anchors:
		# Frame the selected end of the indicator while still drawing the blade.
		if mi.name in ["DipstickBlade","SolenoidLoom"]: continue
		var local := mi.get_aabb()
		var frame := mi.global_transform
		if mi.name in ["OilPumpInner","OilPumpOuter"]:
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


func follow_explosion() -> void:
	if _anchors.is_empty():
		return
	var bounds := _bounds()
	var new_fit := _framing(bounds)
	var next := clampf(dist*new_fit/_fit_distance, DIST_MIN, DIST_MAX)
	_target = bounds.get_center()+(_target-_centre)*(next/dist)
	dist = next
	_fit_distance = new_fit
	_centre = bounds.get_center()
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
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()


func _input(event: InputEvent) -> void:
	# A finger can end over a GUI panel. Always release a tracked touch.
	if event is InputEventScreenTouch and not event.pressed:
		_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_drag_touch(event)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch and event.pressed and _touches.size() < 2:
		_touches[event.index] = event.position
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
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT and not pan_mode:
			yaw_deg -= delta2.x * MOUSE_ORBIT_SPEED * 57.29578
			pitch_deg = clampf(pitch_deg + delta2.y * MOUSE_ORBIT_SPEED * 57.29578, PITCH_MIN, PITCH_MAX)
			_apply()
		elif mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_LEFT):
			_pan(delta2)
			_apply()


func _drag_touch(event: InputEventScreenDrag) -> void:
	var previous: Vector2 = _touches[event.index]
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
	var next := clampf(dist*factor,DIST_MIN,DIST_MAX)
	var centre := get_viewport().get_visible_rect().get_center()
	_pan((after-centre)*(next/dist) - (before-centre))
	dist = next


func _pan(delta: Vector2) -> void:
	var meters_per_pixel := 2.0 * dist * tan(deg_to_rad(fov * 0.5)) / get_viewport().get_visible_rect().size.y
	var shift := (-transform.basis.x * delta.x + transform.basis.y * delta.y) * meters_per_pixel
	_target = (_target + shift).clamp(PAN_MIN,PAN_MAX)


func _apply() -> void:
	var p := deg_to_rad(pitch_deg)
	var y := deg_to_rad(yaw_deg)
	var offset := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist
	global_position = _target + offset
	look_at(_target, Vector3.UP)
