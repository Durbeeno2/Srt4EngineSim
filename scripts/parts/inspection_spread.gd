## Exploded inspection layout. Translations are applied to the real model, in
## metres. Never change mesh scale, visibility, or the simulation's local pivots.
## Keep cast-in features, markings and connector inserts with the parent part.
extends RefCounted

const JOIN := [
	["IntermediateShaft","IntermediateSplines"],
	["CarrierHousing","CarrierSleeves"],
	["ThrottleSensors","ThrottleTPSPins"],["IdleAirMotor","IdleAirConnector"],
	["LeftAxleOuterBell","LeftAxleOuterStub"],["RightAxleOuterBell","RightAxleOuterStub"],
	["LeftAxleInnerCup","LeftAxleInnerStub"],["RightAxleInnerCup","RightAxleInnerStub"],
	["Radiator","RadiatorFins"],["RadiatorFanHarness","RadiatorFanConnectors","RadiatorFanLocks"],
	["RadiatorFanMotors","RadiatorFanFasteners"],
	["HeaterCore","HeaterCoreFins"],
	["ACCondenser","ACCondenserFins"],["ACEvaporator","ACEvaporatorFins"],
	["ACLowSwitch","ACLowSocket"],
	["ChargePipes","HotPipeTabs","HotPipeMark"],
	["T850Bellhousing","T850BellHoles","T850BellPockets","T850BellFloors",
	 "T850BellSeats","T850BellID","T850BellIDInk","T850SplitFace","T850Case",
	 "T850DiffCradle"],
	["T850DrainPlug","T850DrainSealant"],
	["T850VSS","T850VSSsocket","T850VSSpins","T850VSSinsulator"],
	["T850ReverseSwitch","T850ReverseLead","T850ReversePlug","T850ReversePins"],
	["WastegateSolenoid","WastegateSolenoidDot","SolenoidID2"],
	["SurgeSolenoid","SurgeSolenoidDot","SolenoidID3"],
	["TIPSolenoid","TIPSolenoidDot","SolenoidID1"],
	["TIPSensor","TIPContacts"],["TIPPlug","TIPBoots"],
	# Frame the tapped branch and its leads. Grouping the entire loom
	# would zoom back out to the whole engine on every connector tap.
	["TIPBranch","TIPLeads"],["MapWrap","InjectorLeads"],["DownstreamWrap","OxygenLeads"],
	["PurgeValve","PurgeContacts"],
	["PurgeChecks","PurgeCheckBand"],["IATSensor","IATProbe","IATContacts"],
	["OilFilter","OilFilterPrint"],["OilCap","OilCapBadge"],
	["PowerSteeringCap","PowerSteeringCapBadge"],["DipstickHandle","DipstickLabel"],["DipstickBlade","DipstickRange"],
	["IntakeManifold","PCVNipple"],["CrankSensor","CrankSensorPins"],
	["CamSensor","CamSensorPins"],["MAPHousing","MAPContacts"],
	["CrankDamper","DamperBond"]
]

class Part:
	var meshes: Array[MeshInstance3D] = []
	var box: AABB

	func center() -> Vector3:
		var bounds := meshes[0].global_transform*meshes[0].get_aabb()
		for i in range(1,meshes.size()):
			bounds = bounds.merge(meshes[i].global_transform*meshes[i].get_aabb())
		return bounds.get_center()

const Service = preload("res://scripts/parts/t850_inspection.gd")
const Gears = preload("res://scripts/parts/gear_layout.gd")
var view := ""
var parts: Array[Part] = []
var _base: Dictionary[MeshInstance3D,Vector3] = {}
var _steps: Dictionary[MeshInstance3D,Vector3] = {}
var _gearbox: Array[MeshInstance3D] = []
var _stack := {}


func _unit(node: MeshInstance3D) -> String:
	var id := String(node.name)
	for members in JOIN:
		if id in members: return members[0]
	# Anonymous meshes on different pivots are distinct, as are repeated
	# injectors. Preserve the blades and sleeve on each rotating fan.
	var parent := String(node.get_parent().name)
	if parent in ["alternator","ac","exhaust_cam","intake_cam","ThrottlePlate","MAPPlug"]:
		return parent
	if parent in ["UpstreamO2","DownstreamO2"] and id in ["Connector","Seals","SlideLock"]:
		return parent+"Plug"
	if parent.begins_with("Injector") and parent.right(1).is_valid_int():
		return parent if id!="LowerSeal" else parent+id
	if parent=="InjectorPlugs" and not id.begins_with("PlugLock"): return "Plug"+id.right(1)
	return str(node.get_instance_id())


func prepare(anchors: Array[MeshInstance3D], selection: String) -> void:
	view = selection
	var units := {}
	for mi in anchors:
		var key := _unit(mi)
		var bounds := mi.global_transform*mi.get_aabb()
		if not units.has(key):
			var item := Part.new()
			item.box = bounds
			units[key] = item
			parts.append(item)
		var part: Part = units[key]
		part.meshes.append(mi)
		part.box = part.box.merge(bounds)
		if mi.has_meta("section"): _gearbox.append(mi)
	_stack = Gears.plan(view,_gearbox)


# Local service joints which stay together during whole-engine removal.
# Axial offsets are measured along the build axes, never in screen space.
const CV_TRAVEL := {"InnerStub":-.155,"InnerCup":-.155,"InnerSpider":-.04,
	"InnerRollers":-.04,"InnerBoot":.085,"InnerBands":.085,
	"OuterBoot":-.095,"OuterBands":-.095,"OuterStar":.025,"OuterCage":.105,
	"OuterBalls":.105,"OuterBell":.22,"OuterStub":.22,"OuterToneRing":.22,
	"OuterNut":.28,"OuterRetainer":.31}

## Front to rear in the car: charge air cooler, condenser, radiator, shroud.
const STACK := {"Intercooler":Vector3(0,-.02,-.36),"IntercoolerFins":Vector3(0,-.02,-.36),"IntercoolerStuds":Vector3(0,.05,-.36),"IntercoolerNuts":Vector3(0,.12,-.36),
	"ACCondenser":Vector3(0,0,-.19),"ACCondenserFins":Vector3(0,0,-.19),"ACCondenserMounts":Vector3(0,.075,-.19),
	"RadiatorFanShroud":Vector3(0,0,.17),"RadiatorFanRight":Vector3(0,0,.095),"RadiatorFanLeft":Vector3(0,0,.095),
	"RadiatorFanMotors":Vector3(0,0,.26),"RadiatorFanFasteners":Vector3(0,0,.31),
	"RadiatorFanHarness":Vector3(0,.02,.38),"RadiatorFanConnectors":Vector3(0,.02,.38),"RadiatorFanLocks":Vector3(0,.02,.38)}


## Take the bearing off as the shop does: support, retaining ring and
## slinger, then the housing with the bearing pressed off the shaft, the
## bearing pressed out of the housing and last its own parts. The service
## manual replaces shaft and bearing as one unit, so the last step only shows
## how a bearing of this kind is made.
static func press(id: String, t: float) -> Vector3:
	var x := Vector3.LEFT
	var off := smoothstep(.26,.52,t)
	var out := smoothstep(.54,.70,t)
	var open := smoothstep(.72,1,t)
	match id:
		"CarrierSupportBolts": return Vector3.BACK*(.05*smoothstep(0,.08,t)+.13*smoothstep(.06,.24,t))
		"CarrierSupport": return Vector3.BACK*.13*smoothstep(.06,.24,t)
		"CarrierBolts": return x*(.045*smoothstep(.02,.12,t)+.37*smoothstep(.1,.42,t))
		"IntermediateClip": return x*(.35*smoothstep(.10,.38,t)+.21*open)
		"IntermediateSlinger": return x*(.27*smoothstep(.16,.44,t)+.21*open)
		"CarrierHousing","CarrierSleeves": return x*.125*off
	var bearing := x*(.125*off+.062*out)
	match id:
		"CarrierSeals": return bearing+x*.170*open
		"CarrierBearingOuter": return bearing+x*.128*open
		"CarrierBalls": return bearing+x*.090*open
		"CarrierCage": return bearing+x*.058*open
		"CarrierBearingInner": return bearing+x*.024*open
		"CarrierSealInboard": return bearing-x*.008*open
	return Vector3.ZERO


static func press_phase(t: float) -> String:
	if t<.10: return "Bracket screws"
	if t<.26: return "Bracket, retaining ring and slinger"
	if t<.54: return "Housing and bearing pressed off the shaft"
	if t<.72: return "Bearing pressed out of the housing"
	return "Inside the bearing  ·  serviced as one unit"


func _joint(mi: MeshInstance3D) -> Vector3:
	var id := String(mi.name)
	if mi.has_meta("axle_side") and view!="FrontDrive":
		var left := id.begins_with("LeftAxle")
		var suffix := id.trim_prefix("LeftAxle" if left else "RightAxle")
		return Vector3.RIGHT*float(CV_TRAVEL.get(suffix,0.0))*(1 if left else -1)
	if view in ["UpstreamO2","DownstreamO2","KnockSensor","OilPressureSwitch"]:
		if id in ["Connector","SlideLock","Seals"]:
			if view=="KnockSensor": return Vector3.LEFT*.058
			if view=="OilPressureSwitch": return Vector3.BACK*.06
			return Vector3.UP*.052
		if id=="OxygenRetainer": return Vector3.UP*.039
	if view=="CoolingStack" and STACK.has(id): return STACK[id]
	match id:
		"OilFilterGasket": return Vector3.LEFT*.033
		"OilFilterBase": return Vector3.LEFT*.016
		"CoverPCVSeal": return Vector3.DOWN*.028
		"DipstickSeal": return -BlockHead.GUIDE_AXIS.normalized()*.024
		"RadiatorTanks": return Vector3.UP*.075
		"RadiatorTankLower": return Vector3.DOWN*.075
		"RadiatorMounts","ACCondenserMounts": return Vector3.UP*.064
		"RadiatorClips": return Vector3.UP*.108
		"RadiatorDrain": return Vector3(0,-.075,.05)
		"RadiatorFanRight","RadiatorFanLeft": return Vector3.FORWARD*.082
		"RadiatorFanMotors": return Vector3.BACK*.089
		"RadiatorFanFasteners": return Vector3.BACK*.128
		"HeaterCoreSeal": return Vector3.FORWARD*.036
		"ACServiceCaps": return Vector3.UP*.044
		"PSCoolerBolts": return Vector3.UP*.05
	return Vector3.ZERO


func _axle_takeoff(mi: MeshInstance3D, t: float) -> Vector3:
	var id := String(mi.name)
	var x := Vector3.RIGHT
	if id.begins_with("LeftAxle") or id.begins_with("RightAxle"):
		if view=="FrontDrive":
			return x*(.15 if id.begins_with("LeftAxle") else -.55)*smoothstep(0,1,t)
		return _joint(mi)*smoothstep(0,1,t)
	if view in ["CarrierView","IntermediateDrive"]: return press(id,t)
	# The sealed bearing comes off the small end as one piece.
	# Keep the sleeves pressed into the removable housing.
	var pull := -x*.135*t if view=="FrontDrive" else Vector3.ZERO
	match id:
		"CarrierSupport": return Vector3.BACK*.11*t
		"CarrierSupportBolts": return Vector3.BACK*.165*t
		"CarrierHousing","CarrierSleeves": return pull-x*.224*t
		"CarrierBolts": return pull-x*.279*t
		"IntermediateClip": return pull-x*.16*t
		"IntermediateSlinger": return pull-x*.132*t
	if id.begins_with("Carrier"): return pull-x*.108*t
	return pull


## Close-ups of a few small parts whose lead or hose leaves with the whole harness in the full
## engine. Here it only comes off its joint, in the same direction, so the parts stay in view.
const NEAR := ["ThrottleBody","ThrottlePlugs","FuelLine","FuelUnion","ChargeInsert","PCVHose","PSLines",
	"PSCooler","CoolerLines","CrankSensor","Wastegate","TurboOil","RadHoses","Recovery","MainCables","TransLoom"]


func _shorten() -> void:
	var main := parts[0]
	var whole := main.box
	for item in parts:
		whole = whole.merge(item.box)
		if item.box.get_volume()>main.box.get_volume(): main = item
	var reach := clampf(whole.size.length()*.28,.035,.13)
	var base := main.center()-main.box.get_center()
	for item in parts:
		var away := item.center()-item.box.get_center()-base
		var far := away.length()
		if far<.001: continue
		var less := away*(reach*(1.0-exp(-far/reach))/far-1.0)
		for mi in item.meshes:
			_steps[mi] = _steps.get(mi,Vector3.ZERO)+(mi.get_parent() as Node3D).global_basis.inverse()*less


func separate(t: float) -> void:
	_steps.clear()
	if t<=0 or parts.size()<2: return
	if view in NEAR: _shorten()
	if view in ["TransMounts","TBare"]:
		const Mount = preload("res://scripts/parts/t850_mounts.gd")
		for item in parts:
			for mi in item.meshes:
				if mi.get_parent().name!="trans_mount": continue
				var target:=Mount.inspection_offset(view,mi.name,t)
				_steps[mi]=target-mi.position-mi.get_parent().position
	if _gearbox.is_empty() or view=="FrontDrive":
		for item in parts:
			for mi in item.meshes:
				if mi.get_parent().name=="axles":
					# The installed axle axes stay fixed in inspection. Leave
					# the car-wide clearance manoeuvre to the full model.
					var travel: Vector3 = mi.get_meta("explode")
					var normal := EngineModel.AxleDrive.offset(mi.name,travel,t)
					_steps[mi] = _axle_takeoff(mi,t)-normal
					continue
				var pull := _joint(mi)
				if pull!=Vector3.ZERO: _steps[mi]=_steps.get(mi,Vector3.ZERO)+pull*smoothstep(0,1,t)
	for mi in _gearbox:
		var travel: Vector3 = mi.get_meta("inspection_pull",Vector3.ZERO)
		var offset := Gears.offset(view,_stack[String(mi.name)],t) if _stack.has(String(mi.name)) else Service.offset(view,mi.get_meta("section"),mi.name,travel,t)
		# Both collar and transmission are siblings in Factory coordinates.
		# Subtract only the native takeoff, preserving animated rotations,
		# clutch and selector travel, including the orbital planet pivots.
		var native: Vector3 = mi.get_meta("framing_offset",Vector3.ZERO)
		_steps[mi] = offset-native-mi.get_parent().position
	apply()


## Local inspection displacement independent of the simulation pose.
func offset_for(mi: MeshInstance3D) -> Vector3:
	return _steps.get(mi,Vector3.ZERO)


func restore() -> void:
	for mi in _base: mi.position = _base[mi]
	_base.clear()


func apply() -> void:
	for mi in _steps:
		_base[mi] = mi.position
		mi.position += _steps[mi]
