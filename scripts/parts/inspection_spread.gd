## Exploded inspection layout. Translations are applied to the real model, in
## metres. Never change mesh scale, visibility, or the simulation's local pivots.
## Keep cast-in features, markings and connector inserts with the parent part.
extends RefCounted

const JOIN := [
	["IntermediateShaft","IntermediateSplines"],
	# One sealed bearing moves as a unit. Its races and cage still turn
	# independently, and the slotted housing comes off separately.
	["CarrierBearingOuter","CarrierBearingInner","CarrierBalls","CarrierCage","CarrierSeals"],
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
	["TIPSensor","TIPContacts"],["TIPPlug","TIPBoots"],["EngineHarness","TIPLeads","InjectorLeads","OxygenLeads"],["PurgeValve","PurgeContacts"],
	["PurgeChecks","PurgeCheckBand"],["IATSensor","IATProbe","IATContacts"],
	["OilFilter","OilFilterPrint"],["OilCap","OilCapBadge"],
	["PowerSteeringCap","PowerSteeringCapBadge"],["DipstickHandle","DipstickLabel"],["DipstickBlade","DipstickRange"],
	["IntakeManifold","MAPMount","ThrottleSocket"],["CrankSensor","CrankSensorPins"],
	["CamSensor","CamSensorPins"],["MAPHousing","MAPContacts"],
	["CrankDamper","DamperBond"]
]

class Part:
	var meshes: Array[MeshInstance3D] = []
	var box: AABB
	var slot := Vector3.ZERO
	var size := Vector2.ZERO
	var family := ""
	var order := 0.0
	var transmission := false
	var orbits_carrier := false

var parts: Array[Part] = []
var _base: Dictionary[MeshInstance3D,Vector3] = {}
var _steps: Dictionary[MeshInstance3D,Vector3] = {}
var _frame: Basis
var _center: Vector3
var _gap := 0.0
var _lanes: Array[Array] = []
var _tracked: Array[Part] = []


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


# The shafts and synchro sets read in axial order, even in the end-on view.
func _family(id: String, section: String) -> String:
	for prefix in ["TInput","TIntermediate","TReverse","TSync12","TSync34","TSync5R",
			"ClutchDisc","ClutchCover","ClutchRelease","ClutchSlave","ClutchMaster",
			"RightPlanet","LeftPlanet","Belleville"]:
		if id.begins_with(prefix): return prefix
	return section


func _envelope(mi: MeshInstance3D) -> AABB:
	if mi.has_meta("axle_side"):
		return preload("res://scripts/parts/axle_drive.gd").envelope(mi)
	var box := mi.get_aabb()
	var xf := mi.global_transform
	var id := String(mi.name)
	if mi.has_meta("section"):
		# Frame rotating hardware before applying shaft phase. Allow for
		# keys and balls whose centroid is off axis, shift and clutch travel.
		xf = mi.get_parent().global_transform
		var section: String = mi.get_meta("section")
		if section=="gears" or section=="quaife" or id.begins_with("ClutchDisc") or id.begins_with("ClutchCover"):
			var radius := maxf(box.size.y,box.size.z)*.5
			var c := box.get_center()
			if id.begins_with("TSync"):
				var axis := Vector3.ZERO if id.begins_with("TSync34") else preload("res://scripts/parts/t850_gears.gd").OUT*.001
				radius += Vector2(c.y-axis.y,c.z-axis.z).length()
				c.y=axis.y
				c.z=axis.z
			box = AABB(Vector3(box.position.x,c.y-radius,c.z-radius),Vector3(box.size.x,2*radius,2*radius))
		if id in ["SelectorArm","CrossoverArm","SelectorFinger"]: box=box.grow(.034)
		elif id.begins_with("ClutchSlave") or id.begins_with("ClutchMaster") or id=="ClutchReleaseFork": box=box.grow(.017)
		elif section=="shift" or id.ends_with("Sleeve"): box=box.grow(.008)
		return xf*box
	if id in ["OilPumpInner","OilPumpOuter"]:
		var r := .043 if id=="OilPumpOuter" else .0344
		return AABB(xf.origin-Vector3(.0054,r,r),Vector3(.0108,2*r,2*r))
	if mi.get_parent().name in ["crank","water_pump","alternator","ac","idler","intake_cam",
			"exhaust_cam","acc_tensioner","ps_pump","tensioner","MagnetMount","Crankshaft","BalanceShaftLeft","BalanceShaftRight"]:
		var radius := maxf(box.size.y,box.size.z)*.5
		xf.basis = Basis.FLIP_X
		box = AABB(Vector3(box.position.x,-radius,-radius),Vector3(box.size.x,2*radius,2*radius))
	return xf*box


func prepare(anchors: Array[MeshInstance3D], frame: Basis, aspect: float) -> void:
	_frame = frame
	var units := {}
	var extent := AABB()
	for mi in anchors:
		var key := _unit(mi)
		var b := _envelope(mi)
		extent = b if units.is_empty() else extent.merge(b)
		if not units.has(key):
			var item := Part.new()
			item.box = b
			item.transmission = mi.has_meta("section")
			# The single locating dowel is off-axis like the planet gears.
			item.orbits_carrier = "Planet" in mi.name or mi.name=="BodyDowel"
			item.family = _family(mi.name,mi.get_meta("section",""))
			item.order = -b.get_center().x
			if item.orbits_carrier or mi.get_parent().get_parent().name!="Factory": _tracked.append(item)
			units[key] = item
			parts.append(item)
		var part: Part = units[key]
		part.meshes.append(mi)
		part.box = part.box.merge(b)
	_center = extent.get_center()
	if parts.size()<2: return
	var area := 0.0
	var widest := 0.0
	_gap = clampf(extent.size.length()*.028,.005,.023)
	for item in parts:
		var s := (Transform3D(frame.transposed(),Vector3.ZERO)*item.box).size
		# Reserve perspective and a visible gap on all four sides.
		item.size = Vector2(s.x+.32*s.z+_gap,s.y+.19*s.z+_gap)
		area += item.size.x*item.size.y
		widest = maxf(widest,item.size.x)
	var ordered: Array[Part] = []
	var families := {}
	for item in parts:
		if not families.has(item.family): families[item.family]=[]
		families[item.family].append(item)
	for group: String in families:
		if group in ["TInput","TIntermediate","TSync12","TSync34","TSync5R"]:
			families[group].sort_custom(func(a,b): return a.order<b.order)
		ordered.append_array(families[group])
	# Search a short range of row widths once per inspection. Favour a
	# compact fit inside the two panels without splitting small sets.
	var best := INF
	var width := widest
	for i in range(7,22):
		var trial := maxf(widest,sqrt(area*aspect)*i*.1)
		var size := _rows(ordered,trial,false)
		var cost := maxf(size.x/aspect,size.y)
		if cost<best:
			width = trial
			best = cost
	_rows(ordered,width,true)


func _rows(items: Array[Part], limit: float, place: bool) -> Vector2:
	var size := Vector2.ZERO
	var row := Vector2.ZERO
	var start := 0
	for i in items.size()+1:
		if i==items.size() or (i>start and row.x+items[i].size.x>limit+.00001):
			if place: _lanes.append(items.slice(start,i))
			size.x=maxf(size.x,row.x)
			size.y+=row.y
			row=Vector2.ZERO
			start=i
		if i<items.size():
			row.x+=items[i].size.x
			row.y=maxf(row.y,items[i].size.y)
	return size


# Zero is the fitted assembly. The first positive detent opens a compact
# three-dimensional parts layout. As the rows fan toward the viewer, project
# each swept envelope onto the CURRENT axes. This preserves a separating
# plane between adjacent parts at every positive slider position. Interpolating
# centres directly from fitted to open would pull the gears through the case.
func _arrange(t: float) -> void:
	var open := smoothstep(0,1,t)
	var tilt := 1.0-open
	var axes := _frame*Basis(Vector3.UP,.72*tilt)*Basis(Vector3.RIGHT,.68*tilt)
	var to_axes := Transform3D(axes.transposed(),Vector3.ZERO)
	var gap := lerpf(.002,_gap,t)
	var y := 0.0
	for lane in _lanes:
		var w := 0.0
		var h := 0.0
		for item: Part in lane:
			var s := (to_axes*item.box).size
			item.size=Vector2(s.x+.32*s.z*open+gap,s.y+.19*s.z*open+gap)
			w += item.size.x
			h = maxf(h,item.size.y)
		var x := -.5*w
		for item: Part in lane:
			item.slot=Vector3(x+.5*item.size.x,-y-.5*h,0)
			x+=item.size.x
		y+=h
	for item in parts:
		item.slot = _center+axes*(item.slot+Vector3.UP*.5*y)


# Preserve the exact native pose instead of subtracting rounded deltas over
# thousands of frames. Restore before re-posing, switching views or resetting.
func restore() -> void:
	for mi in _base:
		mi.position = _base[mi]
	_base.clear()


func _pivot(item: Part) -> Vector3:
	var mi := item.meshes[0]
	if item.orbits_carrier: return mi.global_transform*mi.get_aabb().get_center()
	if item.transmission:
		return item.box.get_center()+mi.get_parent().global_position+Basis.FLIP_X*Vector3(mi.get_meta("framing_offset",Vector3.ZERO))
	var b := _envelope(mi)
	for i in range(1,item.meshes.size()): b=b.merge(_envelope(item.meshes[i]))
	return b.get_center()


func separate(t: float) -> void:
	_steps.clear()
	if t<=0 or parts.size()<2: return
	_arrange(t)
	for part in parts: _locate(part)
	apply()


func _locate(part: Part) -> void:
	var shift := part.slot-_pivot(part)
	for mi in part.meshes:
		_steps[mi] = mi.get_parent().global_basis.inverse()*shift


func apply() -> void:
	# Follow moving parent frames. Orbiting pieces turn on their own
	# pins without orbiting into the next row. No changes to shaft speeds.
	if _steps.is_empty(): return
	for part in _tracked: _locate(part)
	for mi in _steps:
		_base[mi]=mi.position
		mi.position+=_steps[mi]
