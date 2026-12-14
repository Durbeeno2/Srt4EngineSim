## Transparent screen-space service guide. The paths are instructional, not CFD.
extends Control

const Rad = preload("res://scripts/parts/radiator_hoses.gd")
const PCV = preload("res://scripts/parts/pcv_hose.gd")
const Lines = preload("res://scripts/parts/boost_control.gd")
const Water = preload("res://scripts/parts/water_pump.gd")
const COLORS := {"Oil":Color("#ffbc46"),"Coolant":Color("#4cdcff"),"Vacuum":Color("#b6ff91"),"Boost":Color("#ff7294")}
const NOTES := {
	"Oil":"Pickup → pump → filter assembly → main gallery",
	"Coolant":"Hot engine · thermostat → radiator → pump",
	"Vacuum":"PCV vapour → intake · reference → solenoid",
	"Boost":"Compressor → intercooler → throttle"
}
const LABELS := {
	"UpstreamO2":["Upstream O₂ sensor","Measures residual oxygen before the catalyst for fuel control."],
	"DownstreamO2":["Downstream O₂ sensor","Monitors exhaust oxygen after the catalyst."],
	"OilPressureSwitch":["Oil pressure switch","Signals low oil pressure. It does not measure a continuous value."],
	"KnockSensor":["Knock sensor","Senses block vibration used to identify combustion knock."],
	"RecoveryBottle":["Coolant recovery bottle","Stores expanded coolant and returns it as the engine cools."],
	"RecoveryHose":["Coolant recovery hose","Connects the pressure cap outlet to the recovery bottle."],
	"PowerDistributionCenterLid":["Fuse and relay cover","Use PDC open to inspect the protected circuits."],
	"PowerDistributionCenterFeed":["PDC battery feed","This stud receives the positive battery cable."],
	"PowerDistributionCenter":["Power distribution center","Distributes battery power through fuses and relays."],
	"PCMSupportSeat":["Radiator support seat","Local mounting surface for the upright controller bracket."],
	"PCMCoolingFins":["PCM heat sink","The rear fins increase the area for heat transfer."],
	"PCMMount":["PCM support","Secures the powertrain control module."],
	"PCM":["Powertrain control module","Uses sensor signals to control fuel, ignition and boost."],
	"BatteryFeeds":["Battery cables","Carry supply and return current."],
	"Battery":["Battery","Supplies electrical power for cranking."],
	"TransmissionHarness":["Transmission loom","Carries signals between the transaxle and vehicle wiring."],
	"InjectorLeads":["Injector and MAP wiring","The four injectors share a power feed. Each has an individual PCM control wire. The MAP sensor has its own three-way plug."],
	"OxygenLeads":["O₂ wiring","The upstream branch crosses the timing end of the head. The downstream branch joins the body harness."],
	"EngineHarness":["Engine loom","Protects wiring to sensors and actuators."],
	"ThrottleTPSPlug":["Throttle position sensor plug","K4 sensor ground · K22 signal · K7 5 V supply"],
	"ThrottleIACPlug":["Idle air control motor plug","K610 control · K961 return"],
	"ThrottleBranch":["Throttle wiring","Branches from the engine loom to the TPS and idle motor."],
	"ThrottleSensors":["Throttle position sensor","Reports the angle of the throttle plate."],
	"ThrottleTPSPins":["TPS terminals","Sensor ground, throttle position signal and 5 V supply."],
	"ThrottleCableBoot":["Throttle cable boot","Protects the cable where it leaves the bracket."],
	"IdleAirMotor":["Idle air control motor","Controls airflow around the closed throttle blade."],
	"IdleAirConnector":["Idle motor socket","Mates with the two-wire control plug."],
	"IntermediateSplines":["Intermediate shaft splines","Couple the right side gear to the passenger-side tripod."],
	"IntermediateClip":["Retaining ring","Secures the passenger-side joint on the intermediate shaft."],
	"IntermediateSlinger":["Slinger","Deflects debris away from the support bearing."],
	"IntermediateShaft":["Intermediate shaft","Transfers the right differential output across the engine."],
	"CarrierBearingInner":["Bearing inner race","Turns with the intermediate shaft."],
	"CarrierBearingOuter":["Bearing outer race","Remains stationary in the housing."],
	"CarrierBalls":["Bearing balls","Roll between the shaft race and the stationary outer race."],
	"CarrierCage":["Bearing cage","Keeps the rolling elements spaced around the shaft."],
	"CarrierSeals":["Bearing seals","Retain lubricant and exclude dirt."],
	"CarrierHousing":["Bearing housing","Supports the outer race on the engine bracket."],
	"CarrierSupportBolts":["Bracket bolts","Attach the intermediate shaft support to the block."],
	"CarrierSupport":["Intermediate shaft bracket","Locates the bearing on the rear of the engine block."],
	"CarrierBolts":["Housing bolts","Fasten the bearing housing to the bracket."],
	"RadiatorCap":["Pressure cap","Controls expansion and recovery as coolant temperature changes."],
	"PCV":["PCV circuit","Meters crankcase vapour into the intake under vacuum."],
	"TIPLeads":["TIP wiring","Connects the pressure signal, sensor ground and 5 V supply to the engine loom."],
	"TIPSensor":["Throttle inlet pressure sensor","Measures charge pressure before the throttle."],
	"OilPickup":["Oil pickup","Draws sump oil through a strainer to the pump."],
	"OilFilter":["Oil filter","Removes particles from the circulating oil."],
	"Crankshaft":["Crankshaft","Converts piston motion into rotation."],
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

var model: Node3D
var cam: Camera3D
var labels := false
var chosen: MeshInstance3D
var local_point: Vector3
var caption: Array = []
var enabled := {}
var paths := {}
var phase := 0.0
var triangles := {}

func _ready() -> void:
	name = "ServiceGuide"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func bind(engine: Node3D, camera: Camera3D) -> void:
	model = engine
	cam = camera
	cam.connect("part_tapped",pick)
	cam.connect("inspection_changed",func(_part): chosen = null)

func enable_labels(on: bool) -> void:
	labels = on
	chosen = null
	triangles.clear()
	_refresh()

func toggle(on: bool, key: String) -> void:
	if on:
		if paths.is_empty(): _routes()
		enabled[key] = true
	else:
		enabled.erase(key)
	_refresh()

func _refresh() -> void:
	set_process(labels or not enabled.is_empty())
	queue_redraw()

func _process(delta: float) -> void:
	phase = fmod(phase + delta * 54.0,100.0)
	queue_redraw()

func _routes() -> void:
	# External legs reuse the exact builder centerlines. Gallery waypoints
	# indicate circuit order only, not drilled locations or all branches.
	var oil := PackedVector3Array([Vector3(-12,-179,-36),Vector3(-39,-168,-9),Vector3(-96,-168,13),Vector3(-166,-168,13),Vector3(-197,-137,13),BlockHead.PICKUP_SEAT,Vector3(-219,0,0),Vector3(-190,-54,78),BlockHead.OIL_ADAPTER_MOUNT,BlockHead.OIL_SEAT,BlockHead.OIL_SEAT+Vector3.BACK*45,BlockHead.OIL_SEAT+Vector3.UP*20,Vector3(-128,38,74),Vector3(162,38,74)])
	var coolant := Rad.route(true)
	coolant.append(Rad.Core.INLET - Vector3.UP * 70)
	coolant.append(Rad.Core.OUTLET + Vector3.UP * 70)
	var lower := Rad.route(false)
	lower.reverse()
	coolant.append_array(lower)
	coolant.append_array(PackedVector3Array([BlockHead.INLET_ELBOW,Water.axis(),Vector3(-136,114,0),Vector3(135,133,0),Vector3(120,270,0),Vector3(-150,270,0),coolant[0]]))
	var boost := InductionParts.hot_pipe_path()
	boost.append(InductionParts.IC_CENTER)
	boost.append_array(InductionParts.cold_pipe_path())
	boost.append(InductionParts.TB_FACE)
	var ref: PackedVector3Array = Lines.routes()["SurgeReference"]
	ref.reverse()
	# Reference pressure travels from the manifold to the control valve.
	for key in COLORS: paths[key] = []
	for row in [["Oil",oil],["Coolant",coolant],["Boost",boost],["Vacuum",PCV.path()],["Vacuum",ref]]:
		var curve := Curve3D.new()
		curve.bake_interval = .009
		for p in row[1]: curve.add_point(Vector3(-p.x,p.y,p.z)*.001)
		paths[row[0]].append(curve)

func pick(at: Vector2) -> void:
	if not labels or not is_instance_valid(model): return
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
			candidates.append([origin.distance_squared_to(mi.global_transform*entry),mi,inv])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for item in candidates:
		if item[0]>best: break
		var mi: MeshInstance3D = item[1]
		var inv: Transform3D = item[2]
		var id := mi.mesh.get_instance_id()
		if not triangles.has(id):
			if triangles.size()>=72: triangles.clear()
			triangles[id] = mi.mesh.generate_triangle_mesh()
		var mesh: TriangleMesh = triangles[id]
		if not mesh: continue
		var hit := mesh.intersect_ray(inv*origin,(inv.basis*dir).normalized())
		if hit.is_empty(): continue
		var point: Vector3 = hit.position
		var world := mi.global_transform*point
		if model._cutaway and world.z < 0 and mi.has_meta("opaque_mat") and mi.get_meta("opaque_mat").get_shader_parameter("cuttable"): continue
		var d := world.distance_squared_to(origin)
		if d<best:
			best = d
			chosen = mi
			local_point = point
	if chosen:
		var title := String(chosen.name)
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
		if chosen.get_parent().name in LABELS: title = String(chosen.get_parent().name)
		if title.begins_with("PowerDistributionCenterFuse") or title in ["PowerDistributionCenterRelays","PowerDistributionCenterAmps","PowerDistributionCenterSockets","PowerDistributionCenterContacts"]:
			caption = preload("res://scripts/parts/service_pdc.gd").identify(local_point*1000)
			return
		if title in ["PCMReceptacles","PCMContacts","PCMPlugs","PCMLocks","PCMSeals"] or title.begins_with("PCMConnectorC"):
			var bank := clampi(roundi((local_point.y*1000+62.4)/43.8),0,3)
			caption = ["PCM C%d · %s" % [bank+1,["Black","Orange","White","Green"][bank]],"Blank position on the five-speed unit." if bank==3 else "38-way engine controller connection"]
			return
		var rx := RegEx.new()
		rx.compile("([a-z0-9])([A-Z])")
		caption = [rx.sub(title,"$1 $2",true).capitalize(),""]
		for prefix in LABELS:
			if title.begins_with(prefix):
				caption = LABELS[prefix]
				break

func _draw() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(model): return
	var y := 30.0
	var show_paths: bool = model._exploded == 0 and cam.inspection.is_empty()
	if not enabled.is_empty() and not show_paths:
		_badge(Vector2(size.x*.5,y),"Flow paused · return to assembled view",Color.WHITE)
	elif show_paths:
		for key in enabled:
			for curve in paths[key]: _route(curve,COLORS[key])
			_badge(Vector2(size.x*.5,y),key+"  ·  "+NOTES[key],COLORS[key])
			y+=38
		if not enabled.is_empty(): _badge(Vector2(size.x*.5,y),"Schematic paths · arrows show direction only",Color.WHITE)
	if not labels: return
	if not is_instance_valid(chosen) or not chosen.is_visible_in_tree() or (chosen.layers & cam.cull_mask)==0:
		_badge(Vector2(size.x*.5, size.y*.74),"Tap a part to identify it",Color.WHITE)
		return
	var pos := chosen.global_transform*local_point
	if cam.is_position_behind(pos): return
	var pt := cam.unproject_position(pos)
	if not get_rect().has_point(pt): return
	var c := Color("#ffb653")
	var anchor := Vector2(clampf(pt.x,size.x*.405,size.x*.595),clampf(pt.y-108,y+75,size.y*.70))
	draw_line(pt,anchor,Color.BLACK,6,true)
	draw_line(pt,anchor,c,3,true)
	draw_circle(pt,11,Color("#101824"))
	draw_arc(pt,10,0,TAU,32,c,3,true)
	draw_circle(pt,4,c)
	_badge(anchor,caption[0],c)
	if caption[1]!="": _badge(anchor+Vector2(0,37),caption[1],Color.WHITE)

func _badge(center:Vector2, message:String, color:Color) -> void:
	var f := ThemeDB.fallback_font
	var fs := 24
	while fs>16 and f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>size.x*.48: fs-=1
	var width := f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var x := clampf(center.x,width*.5+12,size.x-width*.5-12)-width*.5
	draw_rect(Rect2(x-11,center.y-18,width+22,36),Color(.025,.045,.075,.95))
	draw_string(f,Vector2(x,center.y+fs*.34),message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _route(curve:Curve3D,color:Color) -> void:
	var points := PackedVector2Array()
	for p in curve.get_baked_points():
		var pos := model.to_global(p)
		if cam.is_position_behind(pos): return
		points.append(cam.unproject_position(pos))
	draw_polyline(points,Color(0,0,0,.7),7,true)
	draw_polyline(points,Color(color,.75),3,true)
	# Space arrows in screen pixels so foreshortened bends stay legible.
	var remaining := phase
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var length := a.distance_to(b)
		if length < .001: continue
		var u := (b-a)/length
		var side := u.orthogonal()*8
		while remaining < length:
			var tip := a+u*remaining
			draw_colored_polygon(PackedVector2Array([tip+u*10,tip-u*10+side,tip-u*10-side]),color)
			remaining+=100
		remaining-=length
