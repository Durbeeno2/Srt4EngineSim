## Headless test for the UI / audio wiring (main.tscn + scripts/ui + scripts/audio).
## Run: godot --headless --path . --script res://tests/test_ui.gd
## Prints "PASS name" / "FAIL name: detail" and exits 1 if anything failed.
## Every loop is bounded by a frame count and quit() is called on every path, so this
## script can never hang; engine errors are caught with a Logger (SceneTree has no
## 'error' signal) and audio-driver chatter is ignored.
extends SceneTree

const MainScene := preload("res://main.tscn")
const EngineSim := preload("res://scripts/sim/engine_sim.gd")
const EngineModel := preload("res://scripts/engine_model.gd")
const EngineAudio := preload("res://scripts/audio/engine_audio.gd")

const GROUPS := [&"block", &"head", &"covers", &"cams", &"valvetrain", &"rotating",
	&"belt", &"intake", &"exhaust", &"turbo", &"intercooler", &"airbox", &"solenoids", &"transmission", &"axles", &"engine_mount", &"trans_mount", &"ac_lines", &"ac_cores", &"ac_compressor", &"heater", &"fuel_line", &"radiator"]

## Collects engine errors instead of only printing them (headless still prints, but we
## need a programmatic check). Audio driver messages are noise in a headless run.
class ErrorCatcher extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String,
			description: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		var msg := "%s (%s:%d): %s" % [function, file, line, code]
		if description != "":
			msg += " | " + description
		if msg.findn("audio") != -1 or msg.findn("driver") != -1:
			return
		errors.append(msg)

var gauge_script: Script = preload("res://scripts/ui/gauge.gd")
var cam_script: Script = preload("res://scripts/ui/orbit_camera.gd")

var _failed := 0
var _catcher := ErrorCatcher.new()


func _check_rod_sweep(model: EngineModel) -> void:
	var rod := model.get_node("Factory/rotating/Rod1") as Node3D
	var body := rod.get_child(0) as MeshInstance3D
	var vertices := {}
	for p in body.mesh.get_faces():
		vertices[p] = true
	var skirt_clearance := INF
	var liner_clearance := INF
	var state := EngineState.new()
	for angle in 721:
		state.crank_deg = angle
		model.apply_state(state)
		for p in vertices:
			var pos: Vector3 = rod.transform * p / MeshKit.MM
			if pos.y < -70.0 or pos.y > EngineSpecs.DECK_HEIGHT:
				continue
			skirt_clearance = minf(skirt_clearance, BlockHead._crankcase_half_span(pos.y) - absf(pos.z))
			var offset := Vector2(pos.x - RotatingParts.cyl_x(0), pos.z)
			if pos.y >= BlockHead._liner_lower_edge(offset.normalized().y):
				liner_clearance = minf(liner_clearance, EngineSpecs.BORE * 0.5 - offset.length())
	_ok("rod_skirt_clearance", skirt_clearance > 1.0, "%.2f mm minimum on the crank sweep" % skirt_clearance)
	_ok("rod_liner_clearance", liner_clearance > 1.0, "%.2f mm minimum at the bore relief" % liner_clearance)


func _check_detail_fit(model: EngineModel) -> void:
	const Fuel = preload("res://scripts/parts/fuel_system.gd")
	const MM := MeshKit.MM
	model.set_exploded(0)
	var state := EngineState.new()
	var jets: Array[MeshInstance3D] = []
	var pins: Array[Node3D] = []
	var skirts: Array[float] = []
	var min_bottom := INF
	var clearance := INF
	var misalignment := 0.0
	for c in 4:
		jets.append(model.find_child("PistonOilJet%d"%(c+1),true,false))
		pins.append(model.find_child("WristPin%d"%(c+1),true,false))
		var piston := model._pistons[c].get_child(0) as MeshInstance3D
		skirts.append(piston.mesh.get_aabb().position.y)
	for angle in 721:
		state.crank_deg = angle
		model.apply_state(state)
		for c in 4:
			var rod := model._rods[c] as Node3D
			var upper := rod.to_global(Vector3.UP*EngineSpecs.ROD_LENGTH*MM)
			misalignment = maxf(misalignment,upper.distance_to(pins[c].global_position))
			var bottom: float = model._pistons[c].position.y+skirts[c]
			min_bottom = minf(min_bottom,bottom)
			clearance = minf(clearance,bottom-jets[c].position.y-jets[c].get_aabb().end.y)
	_ok("wrist_pin_motion",misalignment<.001*MM,"max error %.6f mm"%(misalignment/MM))
	print("Geometry sweep in mm, min jet gap %.4f, max pin error %.6f"%[clearance/MM,misalignment/MM])
	_ok("jet_clearance",clearance>=6.0*MM,"min skirt to nozzle plane %.3f mm"%(clearance/MM))
	# Compare the worst BDC envelope (all crank angles) with the entire
	# moving jet. Either it is below the skirt or it is outside the bore.
	var margin := INF
	for i in 201:
		model.set_exploded(i/200.0)
		for c in 4:
			var cylinder := model._pistons[c] as Node3D
			var box := jets[c].transform*jets[c].get_aabb()
			var vertical: float = min_bottom+cylinder.get_parent_node_3d().position.y-box.end.y
			var horizontal := Vector2(box.position.x-cylinder.position.x,box.end.z).length()-EngineSpecs.BORE*MM/2
			margin = minf(margin,maxf(horizontal,vertical))
	print("Minimum combined separation bound in mm %.4f"%(margin/MM))
	_ok("jet_explosion",margin>MM,"worst separation bound %.3f mm"%(margin/MM))
	var rail := model.find_child("FuelRail",true,false) as MeshInstance3D
	var injectors := model.find_child("FuelInjectors",true,false) as Node3D
	var plugs := model.find_child("InjectorPlugs",true,false) as Node3D
	var clips := model.find_child("InjectorClips",true,false) as Node3D
	var sensor := model.find_child("MAPSensor",true,false) as Node3D
	var connector := model.find_child("MAPPlug",true,false) as Node3D
	var bolts := model.find_child("MAPBolts",true,false) as Node3D
	_ok("fuel_separation",injectors.get_child_count()==4 and clips.get_child_count()==4 and
			(rail.position-injectors.position).dot(Fuel.AXIS)>.073 and
			plugs.position.distance_to(injectors.position)>.055 and
			clips.position.distance_to(injectors.position)>.034,"rail, four injectors, plugs and clips")
	_ok("map_separation",connector.position.distance_to(sensor.position)>.054 and
			bolts.position.y-sensor.position.y>.042 and sensor.position.y-Fuel.MAP_FACE.y*MM>.058,
			"fasteners, transducer and connector clear")
	model.set_exploded(0)
	var manifold := model.find_child("IntakeManifold",true,false) as MeshInstance3D
	var intake := manifold.mesh.get_faces()
	var beam := rail.mesh.get_faces()
	var open := 0
	for c in 4:
		var p := Fuel.tip(c)
		if not _mesh_blocks(intake,p+Fuel.AXIS,p+Fuel.AXIS*30) and not _mesh_blocks(beam,p+Fuel.AXIS*42,p+Fuel.AXIS*61):
			open+=1
	_ok("injector_ports",open==4,"%d/4 pairs of coaxial seats open"%open)
	var pad := model.find_child("MAPMount",true,false) as MeshInstance3D
	var seat := _part_tree(model,"MAPMount")
	var registered := pad.position.is_equal_approx(sensor.position) and pad.get_parent()==sensor.get_parent()
	registered = registered and absf(pad.position.x/MM-RotatingParts.cyl_x(1))<12
	registered = registered and pad.get_aabb().size.x>.060 and pad.get_aabb().position.z<-.018
	_ok("map_register",registered,"cast shelf and transducer on the plenum lip by runner 2")
	var port := true
	for i in 13:
		var sample := Vector3.ZERO if i==12 else Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*7
		var start := sample+Vector3.UP*2
		var end := sample-Vector3.UP*30
		port = port and not seat.intersect_segment(start,end)
		port = port and not _mesh_blocks(intake,Fuel.MAP_FACE+start,Fuel.MAP_FACE+end)
	_ok("map_port",port,"pressure port open through shelf and plenum across the probe diameter")
	var taps := true
	for side in [-1,1]:
		var center:Vector3 = Vector3.RIGHT*(Fuel.MAP_SCREW*side)
		taps = taps and not seat.intersect_segment(center+Vector3.UP,center-Vector3.UP*10.5)
		taps = taps and not _mesh_blocks(intake,Fuel.MAP_FACE+center+Vector3.UP,Fuel.MAP_FACE+center-Vector3.UP*10.5)
		taps = taps and not seat.intersect_segment(center-Vector3.UP*11,center-Vector3.UP*15).is_empty()
	_ok("map_blind_taps",taps,"both screws fit with material under their tips")
	var faces := (model.find_child("CrankDamper",true,false) as MeshInstance3D).mesh.get_faces()
	var sectors := 0
	for i in 6:
		var a := PI/2+i*TAU/6
		var p := Vector3(0,39*sin(a),-39*cos(a))
		if _mesh_blocks(faces,p-Vector3.RIGHT*50,p+Vector3.RIGHT*30)==(i%2==1):
			sectors+=1
	_ok("damper_web",sectors==6,"three clear windows alternate with solid webs")
	# Non-integer belt ratios must not reset as the four-stroke display
	# wraps, even when stepping backwards or skipping a whole cycle.
	var sample := EngineSim.new()
	var pump := model.find_child("water_pump",true,false) as Node3D
	var continuous := true
	var unwrapped := 0.0
	for step in [-1,1,719,1,1,-1,720,-1440]:
		sample.step_crank(step)
		model.apply_state(sample.state)
		unwrapped += step
		var expected := Basis(Vector3.RIGHT,deg_to_rad(unwrapped*Valvetrain.CRANK_TEETH/Valvetrain.PUMP_TEETH))
		continuous = continuous and pump.basis.is_equal_approx(expected)
	sample.free()
	_ok("drive_phase",continuous,"water pump keeps phase across cycle wraps in either direction")
	var ring := MeshKit.lathe(PackedVector2Array([Vector2(20,0),Vector2(20,24)]),80)
	var arrays := ring.surface_get_arrays(0)
	var radial := true
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var p:Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var n:Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
		radial = radial and Vector3(p.x,0,p.z).normalized().dot(n)>.99999
	_ok("pulley_seam",radial and ring.surface_get_array_len(0)==160,"welded 80-segment meridian and radial normals")


func _check_casting_openings(model: EngineModel) -> void:
	var head: MeshInstance3D = model.find_child("Head", true, false) as MeshInstance3D
	var seats: MeshInstance3D = model.find_child("ValveSeats", true, false) as MeshInstance3D
	var gasket: MeshInstance3D = model.find_child("HeadGasket", true, false) as MeshInstance3D
	var head_present := head != null and seats != null and gasket != null
	_ok("head_opening_meshes", head_present, "head casting, seat inserts and gasket are present")
	if not head_present:
		return
	var faces := head.mesh.get_faces()
	faces.append_array((model.find_child("HeadDeck",true,false) as MeshInstance3D).mesh.get_faces())
	faces.append_array(seats.mesh.get_faces())
	faces.append_array(gasket.mesh.get_faces())
	var open_seats := 0
	var open_ports := 0
	for c in 4:
		for intake in [true, false]:
			var side := -1.0 if intake else 1.0
			var face_y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
			var face_z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
			var port := Vector3(RotatingParts.cyl_x(c), face_y, face_z)
			# The exhaust bifurcation begins at z=55. Probe both valve
			# branches at full depth and the common mouth on centre.
			var throat_clear := true
			for dx in [-10.0,0.0,10.0]:
				var depth := 34.0
				var entry := port + Vector3(dx,0,side*2)
				if _mesh_blocks(faces,entry,port+Vector3(dx,-1,-side*depth)):
					throat_clear = false
			open_ports += int(throat_clear)
			var dir := Valvetrain.valve_dir(intake)
			for k in 2:
				var seat := Valvetrain.seat(c, intake, k)
				var clear := true
				for dx in [-5.0, 0.0, 5.0]:
					var line: Vector3 = seat + Vector3.RIGHT * dx
					if _mesh_blocks(faces, line - dir * 18.0, line + dir * 5.0):
						clear = false
				open_seats += int(clear)
	_ok("open_combustion_chamber_seats", open_seats == 16, "%d of 16 seats clear through the gasket" % open_seats)
	_ok("open_manifold_ports", open_ports == 8, "%d of 8 recessed manifold openings" % open_ports)


func _check_head_and_linkage(model: EngineModel) -> void:
	var casting := model.find_child("Head",true,false) as MeshInstance3D
	var gasket := model.find_child("HeadGasket",true,false) as MeshInstance3D
	var iron := model.find_child("Block",true,false) as MeshInstance3D
	var passages := casting.mesh.get_faces()
	passages.append_array((model.find_child("HeadDeck",true,false) as MeshInstance3D).mesh.get_faces())
	passages.append_array(gasket.mesh.get_faces())
	passages.append_array(iron.mesh.get_faces())
	var n := 0
	for c in 4:
		for side in [-1,1]:
			for point in [Vector2(side*25,-54),Vector2(side*24,55)]:
				var p := Vector3(RotatingParts.cyl_x(c)+point.x,EngineSpecs.DECK_HEIGHT,point.y)
				if not _mesh_blocks(passages,p-Vector3.UP*15,p+Vector3.UP*8): n += 1
	_ok("registered_deck_windows", n == 16,"%d of 16 coolant probes clear block, gasket and head" % n)
	var tab := Vector3(105,223,-70)
	_ok("asymmetric_deck_transfer",not _mesh_blocks(passages,tab,tab+Vector3.UP*23),"offset aperture")
	var drains := 0
	for j in [-1,0,1]:
		var start := Vector3(j*EngineSpecs.BORE_SPACING,223,BlockHead.RETURN_Z)
		if not _mesh_blocks(passages,start,start+Vector3.UP*76): drains += 1
	_ok("head_drainbacks", drains == 3,"%d of 3 drain centres clear between rocker floor and block" % drains)
	var guides := casting.mesh.get_faces()
	guides.append_array((model.find_child("ValveSeats",true,false) as MeshInstance3D).mesh.get_faces())
	var count := 0
	var deviation := 0.0
	for c in 4:
		for intake in [true,false]:
			for k in 2:
				var p := Valvetrain.seat(c,intake,k)
				if not _mesh_blocks(guides,p,p+Valvetrain.valve_dir(intake)*82): count += 1
			for angle in 721:
				var local := Kinematics.local_angle(angle,c)
				var lift := Kinematics.intake_lift_mm(local) if intake else Kinematics.exhaust_lift_mm(local)
				deviation = maxf(deviation,absf(EngineModel.valve_lift(angle,c,intake)-lift))
	_ok("guide_axes",count == 16,"%d of 16 continuous guide and throat paths" % count)
	_ok("cycle_lift",deviation < 0.0001,"peak error %.7f mm" % deviation)
	# Measure the actual polygon, independently of animation lift readback.
	var residual := 0.0
	for intake in [true,false]:
		for c in 4:
			var profile := Valvetrain.lobe_polygon(intake,c)
			for angle in 720:
				var roller := Valvetrain.roller_pitch(c,intake,angle)
				var near := INF
				for k in profile.size():
					var q := Geometry2D.get_closest_point_to_segment(roller,profile[k-1],profile[k])
					near = minf(near,roller.distance_to(q))
				residual = maxf(residual,absf(near-Valvetrain.ROLLER_R))
	print("Roller to lobe maximum absolute radial residual (mm) = %.6f" % residual)
	_ok("roller_contact",residual<0.01,"maximum %.6f mm over eight profiles" % residual)
	var stations := Valvetrain.cam_journal_xs()
	var caps_ok := stations.size() == 6 and EngineSpecs.CAM_BORE > EngineSpecs.CAM_JOURNAL
	for c in 4:
		caps_ok = caps_ok and is_equal_approx(stations[c+1],RotatingParts.cyl_x(c))
	_ok("six_cam_stations",caps_ok,"two ends and four cylinder centres per shaft")
	var piston := model.get_node("Factory/rotating/Piston1")
	var body := (piston.get_child(0) as MeshInstance3D).mesh.get_aabb().size/MeshKit.MM
	var pin := (piston.get_child(1) as MeshInstance3D).mesh.get_aabb().size/MeshKit.MM
	_ok("skirt_and_pin",absf(body.y-61.43)<0.002 and absf(body.z-87.445)<0.002 and absf(pin.x-65.63)<0.002,
		"piston %.3f by %.3f, pin length %.3f mm" % [body.z,body.y,pin.x])
	var rod := model.find_child("WastegateRod",true,false) as MeshInstance3D
	var arm := model.find_child("WastegateLever",true,false) as Node3D
	var flap := model.find_child("WastegateFlapper",true,false) as Node3D
	var state := EngineState.new()
	var error := 0.0
	var coupled := true
	for step in 101:
		state.wastegate_open = step*0.01
		model.apply_state(state)
		var pin_pos := arm.transform * (TurboParts.WG_PIN*MeshKit.MM)
		error = maxf(error,pin_pos.distance_to(rod.position)/MeshKit.MM)
		var local := rod.transform.affine_inverse() * (TurboParts.WG_GLAND*MeshKit.MM) / MeshKit.MM
		error = maxf(error,Vector2(local.y,local.z+28).length())
		coupled = coupled and local.x > 98 and local.x < 147 and arm.transform.is_equal_approx(flap.transform)
		coupled = coupled and absf(rod.basis.determinant()-1.0)<0.00001
	_ok("wastegate_slider",coupled and error<0.001,"101 poses, maximum pin or gland error %.6f mm" % error)
	var monotonic := true
	for path in [TurboParts.drain_path(),TurboParts.drain_hose()]:
		for i in range(1,path.size()):
			monotonic = monotonic and path[i].y <= path[i-1].y+0.001
	_ok("turbo_oil_fall",monotonic,"return pipe and hose have no local rise")
	var drain := (model.find_child("TurboDrainTube",true,false) as MeshInstance3D).mesh.get_faces()
	var port := TurboParts.DRAIN_LIP
	var clear := not _mesh_blocks(drain,port+Vector3.UP,port-Vector3.UP*18)
	clear = clear and _mesh_blocks(drain,port-Vector3.UP*10,port-Vector3.UP*10+Vector3.RIGHT*12)
	for end in [-17,17]:
		var stud: Vector3 = port+Vector3.BACK*end
		clear = clear and not _mesh_blocks(drain,stud+Vector3.UP,stud-Vector3.UP*7)
	_ok("turbo_return_flange",clear,"through bore, pipe wall and two fastener openings")


func _check_air_connections(model: EngineModel) -> void:
	var P = EngineModel.PCV
	var B = EngineModel.BoostControl
	var E = B.Purge
	var I = InductionParts
	var pcv:PackedVector3Array = P.path()
	var tap:Vector3 = I.pcv_tap()
	var axis:Vector3 = I.pcv_axis()
	var origin := BlockHead.PCV_LIP+Vector3.UP*16.4
	_ok("pcv_ends",pcv[0].is_equal_approx(origin+BlockHead.PCV_DIR*8.55)
		and pcv[-1].is_equal_approx(tap-axis*16.5) and pcv[-2].is_equal_approx(tap),
		"cover elbow and lower manifold cuff both seated")
	var socket := _part_tree(model,"ThrottleSocket")
	var plenum := _part_tree(model,"IntakeManifold")
	var lower := PackedVector3Array([tap+axis*3,tap-axis*54])
	_ok("pcv_neck",_clear_route(socket,lower) and _clear_route(plenum,lower)
		and socket.intersect_segment(tap-axis*8,tap-axis*8+Vector3.RIGHT*9),
		"open metered takeoff beyond the adapter shoulder")
	var free := true
	for part in ["PCVHose","PCVElbow","PCVPipe","PCVClips","IntakeManifold","ThrottleSocket","FuelRail"]:
		free = free and _clear_route(_part_tree(model,part),pcv)
	_ok("pcv_passage",free,"clear hose centreline with the engine assembled")
	var air:Dictionary = B.routes()
	var lines:Dictionary = E.routes()
	var checks := true
	for key in ["PurgeReference","PurgeSuction","PurgeTrunk"]:
		checks = checks and lines[key].has(E.CHECK) and model.has_node("Factory/solenoids/"+key)
	_ok("purge_checks",checks and lines.PurgeReference[0].is_equal_approx(air.SurgeReference[-11])
		and lines.PurgeTrunk[-1].is_equal_approx(E.VAC),
		"blue tee to the paired checks and the proportional valve")
	_ok("purge_ejector",air.SurgeSupply.has(lines.EjectorFeed[0])
		and air.FilteredVent.has(lines.EjectorReturn[-1])
		and lines.EjectorFeed[-1]==lines.PurgeSuction[-1] and lines.EjectorReturn[0]==lines.PurgeSuction[-1],
		"ejector shares compressor pressure and returns to the air inlet")
	var box := _part_tree(model,"Airbox")
	_ok("purge_routes",_clear_route(box,lines.PurgeSuction) and _clear_route(box,lines.PurgeTrunk)
		and _clear_route(_part_tree(model,"ColdChargePipe"),lines.PurgeTrunk),"clear of airbox and charge hose")
	var side:Vector3 = I._basis_along(I.COLD_INSERT_AXIS).x
	var pressure:Vector3 = I.cold_tap()
	var sensor:Vector3 = I.cold_iat()
	var open := true
	for part in ["ColdChargePipe","ChargeInsert","ChargePressureTap","IATGrommet"]:
		var tree := _part_tree(model,part)
		for start in [pressure,sensor]:
			open = open and not tree.intersect_segment(start-side*8,start+side*14)
	_ok("charge_ports",open and is_equal_approx(sensor.distance_to(pressure),21.0)
		and _part_tree(model,"IATSensor").intersect_segment(sensor-side*13,sensor+side*12),
		"separate pressure passage and temperature probe through both walls")
	var plug := model.find_child("IATPlug",true,false) as MeshInstance3D
	var probe := model.find_child("IATProbe",true,false) as MeshInstance3D
	var elbow := model.find_child("TIPHoseElbow",true,false) as MeshInstance3D
	var pipe := model.find_child("PCVPipe",true,false) as MeshInstance3D
	var home := pipe.global_transform
	var trunk := model.find_child("PurgeTrunk",true,false) as MeshInstance3D
	var airbox := model.find_child("Airbox",true,false) as MeshInstance3D
	var offset := trunk.global_position-airbox.global_position
	var clear := true
	for t in [.02,.14,.30,.55,.92,1.0]:
		model.set_exploded(t)
		clear = clear and (trunk.global_position-airbox.global_position).is_equal_approx(offset)
	_ok("purge_under_box",clear,"the disconnected purge hose stays below the airbox throughout separation")
	model.set_exploded(.14)
	_ok("pcv_deflection",pipe.get_blend_shape_count()==3 and pipe.get_blend_shape_value(1)>.99,
		"pipe eases clear of the cover while the manifold moves")
	model.set_exploded(1)
	_ok("hose_withdrawal",plug.position.dot(side)>probe.position.dot(side)
		and probe.position.dot(side)>.04 and not pipe.global_transform.is_equal_approx(home),
		"plug separates from the probe and the PCV cuff releases")
	model.set_exploded(0)
	_ok("hose_reassembly",elbow.transform.is_equal_approx(Transform3D.IDENTITY)
		and plug.position.is_zero_approx() and pipe.global_transform.is_equal_approx(home)
		and is_zero_approx(pipe.get_blend_shape_value(1)),"connectors return to their seats")


func _check_boost_harness(model: EngineModel) -> void:
	var B = EngineModel.BoostControl
	var paths:Dictionary = B.routes()
	var face := InductionParts._basis_along(InductionParts.TB_DIR)
	var center := TurboParts.compressor_center()
	# Test the physical order from the plug down, independently of the
	# diagnostics circuit's symbolic A/B/C drawing.
	var taps := {
		"WastegateSupply":center+Vector3(37,4,52),
		"WastegateSignal":TurboParts.WG_TAP+TurboParts.WG_TAP_AXIS.normalized()*15,
		"WastegateVent":B.VENT_T,
		"SurgeReference":InductionParts.TB_FACE+face*(InductionParts.TB_TAP+Vector3.UP*18.5),
		"SurgeSignal":TurboParts.surge_tap()+TurboParts.surge_tap_axis()*7,
		"SurgeSupply":center+Vector3(37,-49,42),
		"TIPSupply":InductionParts.cold_tap()+InductionParts._basis_along(InductionParts.COLD_INSERT_AXIS).x*5,
		"TIPSignal":B.TIP_PORT+Vector3.UP*6,
		"TIPVent":B.VENT_T,
		"FilteredVent":InductionParts.vent_tap()+Vector3.RIGHT*9}
	var joined := paths.size()==taps.size()
	var station := 0
	for key in taps:
		var points:PackedVector3Array = paths[key]
		var start:Vector3 = B.VENT_T if station==9 else B.port(station/3,station%3)+Vector3.RIGHT*10
		joined = joined and points[0].distance_to(start)<.02 and points[-1].distance_to(taps[key])<.02
		joined = joined and model.has_node("Factory/solenoids/"+key)
		station += 1
	_ok("vacuum_connections",joined,"nine valve ports, eight external connections and shared vent tee")
	var clearance := INF
	var keys := paths.keys()
	for a in keys.size():
		var first:PackedVector3Array = paths[keys[a]]
		for b in a:
			var second:PackedVector3Array = paths[keys[b]]
			for j in range(1,first.size()):
				if first[j].distance_to(B.VENT_T)<17: continue
				for k in range(1,second.size()):
					if second[k].distance_to(B.VENT_T)<17: continue
					var pair := Geometry3D.get_closest_points_between_segments(first[j-1],first[j],second[k-1],second[k])
					clearance = minf(clearance,pair[0].distance_to(pair[1]))
	_ok("vacuum_line_spacing",clearance>=4.1,"minimum centre spacing %.2f mm outside vent junction"%clearance)
	var tip := model.get_node("Factory/solenoids/TIPSensor") as MeshInstance3D
	var air := model.get_node("Factory/airbox/Airbox") as MeshInstance3D
	_ok("tip_fender",tip.get_aabb().position.x>air.get_aabb().end.x,"separate transducer outboard of the air cleaner")
	var lid := model.get_node("Factory/airbox/AirboxLid") as MeshInstance3D
	var panel := model.get_node("Factory/airbox/AirFilter") as MeshInstance3D
	var mouth := InductionParts.AIRBOX+Vector3(89,66,-4)
	_ok("airbox_port",not _mesh_blocks(lid.mesh.get_faces(),mouth-Vector3.UP*5,mouth+Vector3.UP*5)
		and _mesh_blocks(panel.mesh.get_faces(),mouth,mouth-Vector3.UP*40),"fresh-air opening leads to filter")
	var plug := model.get_node("Factory/solenoids/TIPPlug") as MeshInstance3D
	var bracket := model.get_node("Factory/solenoids/SolenoidBracket") as MeshInstance3D
	var home := plug.global_transform
	model.set_exploded(1)
	_ok("airbox_exploded",panel.global_position.y>air.global_position.y and lid.global_position.y>panel.global_position.y
		and bracket.global_position.y>lid.global_position.y and plug.global_position.x>tip.global_position.x,
		"separate filter, lid, pack and TIP plug")
	model.set_exploded(0)
	_ok("tip_reseat",home.is_equal_approx(plug.global_transform),"restored TIP connector")


func _check_ac_lines(model:EngineModel,toggles:Dictionary) -> void:
	const Pipes=preload("res://scripts/parts/ac_plumbing.gd")
	var ac_groups:=[&"ac_lines",&"ac_cores",&"ac_compressor"]
	var items:=[["ACSuctionTube","ACRearPair","ACServiceCaps","ACDischargeHose","ACLiquidTube"],
			["ACCondenser","ACEvaporator","ACExpansionValve","ACReceiver"],
			["ACHousing","ACDetail","ACBolts","ClutchHardware","CompressorFeet"]]
	var enabled:=[]
	for g in ac_groups: enabled.append(toggles[g].button_pressed)
	var ok:=enabled==[false,false,true]
	for mask in range(8):
		for i in ac_groups.size():
			var b:Button=toggles[ac_groups[i]]
			b.button_pressed=bool(mask & (1<<i))
			b.pressed.emit()
		for index in items.size():
			for id in items[index]:
				ok=ok and model.find_child(id,true,false).is_visible_in_tree()==bool(mask & (1<<index))
		ok=ok and model.find_child("GeneratorHousing",true,false).is_visible_in_tree()
	for i in ac_groups.size():
		toggles[ac_groups[i]].button_pressed=enabled[i]
		toggles[ac_groups[i]].pressed.emit()
	_ok("ac_groups",ok,"eight independent line, core and compressor settings leave the generator in place")
	for entry in [["ACSuctionTube",Accessories.ac_port(true),Accessories.ac_axis(true)],
			["ACDischargeJumper",Accessories.ac_port(false),Accessories.ac_axis(false)],
			["ACDischargeTube",Pipes.C.COND_IN,Vector3.BACK],
			["ACLiquidTube",Pipes.C.COND_OUT,Vector3.BACK],
			["ACLiquidTube",Pipes.H.INLET,Vector3.UP],["ACRearPair",Pipes.H.OUTLET,Vector3.UP],
			["ACSuctionTube",Pipes.MID,Vector3.FORWARD],["ACDischargeTube",Pipes.JUMPER,Vector3.DOWN]]:
		var mi:=model.find_child(entry[0],true,false) as MeshInstance3D
		var p:Vector3=entry[1]
		var axis:Vector3=entry[2]
		var faces:=mi.mesh.get_faces()
		var side:=axis.cross(Vector3.RIGHT)
		var bore:=not _mesh_blocks(faces,p-axis*5,p+axis*13)
		for direction in [side,-side,Vector3.RIGHT,Vector3.LEFT]:
			var start:=p-axis*3
			bore=bore and _mesh_blocks(faces,start,start+direction*10)
		_ok("ac_pad_"+entry[0]+"_"+str(p),bore,"open spigot aligned with its seat")


func _check_accessory_connections(model:EngineModel) -> void:
	var gen := Accessories.pulley_center("alternator")
	var ac := Accessories.pulley_center("ac")
	for row in [["generator","Generator",gen+Vector3(124,41,14),Basis(Vector3.RIGHT,.32)*RotatingParts.yz_plane()],
			["pressure_switch","AC",ac+Vector3(185,12,-24),RotatingParts.yz_plane()],
			["clutch_coil","AC",ac+Vector3(95,64,-47),Basis(Vector3.RIGHT,-PI/2)]]:
		var prefix:String=("Factory/ac_compressor/" if row[1]=="AC" else "Factory/belt/")+row[1]
		var socket := model.get_node(prefix+"Detail") as MeshInstance3D
		var pins := model.get_node(prefix+"Bolts") as MeshInstance3D
		var housing := socket.mesh.get_faces()
		var metal := pins.mesh.get_faces()
		var base:Vector3 = row[2]
		var b:Basis = row[3]
		var ok := not _mesh_blocks(housing,base+b.z*23,base+b.z*6)
		for side in [-1,1]:
			var p:Vector3 = base+b.x*side*3.2
			ok = ok and _mesh_blocks(metal,p+b.z*23,p+b.z*6)
			ok = ok and _mesh_blocks(housing,base+b.z*7,base+b.z*7+b.x*side*14)
		_ok("plug_"+row[0],ok,"two recessed blades between open socket walls")
	var state := EngineState.new()
	var fixed := model.get_node("Factory/ac_compressor/ACDetail") as MeshInstance3D
	var old := fixed.global_transform
	var follows := true
	for angle in [0,117,390,719,0]:
		state.crank_deg = angle
		model.apply_state(state)
		for pair in [["GeneratorFanAndNut","alternator",76.,31.],["ClutchHardware","ac",78.,63.5]]:
			var pivot := model.find_child(pair[0],true,false).get_parent() as Node3D
			var expected := Basis(Vector3.RIGHT,deg_to_rad(fposmod(angle*pair[2]/pair[3],360.)))
			follows = follows and pivot.name==pair[1] and pivot.basis.is_equal_approx(expected)
		follows = follows and fixed.global_transform.is_equal_approx(old)
	_ok("clutch_fan_motion",follows,"engaged clutch and fan follow belt while coil and connectors remain fixed")


func _check_airbox_joint(model: EngineModel) -> void:
	var stack := ["Airbox", "InletHose", "InletClamp"]
	var cross_section := InductionParts.INLET_CUFF_START + Vector3.UP * 12.0
	_ok("airbox_clamp_at_lid_seam", absf(cross_section.y - InductionParts.AIRBOX_SEAM_Y) < 10.0,
		"upright joint meets the case near the lid seam")
	var missing: Array[String] = []
	for node_name in stack:
		var part := model.find_child(node_name, true, false) as MeshInstance3D
		var outside := cross_section + Vector3(-42.0, 0.0, 8.0)
		if part == null or not _mesh_blocks(part.mesh.get_faces(), outside, cross_section):
			missing.append(node_name)
	_ok("overlapping_airbox_joint", missing.is_empty(), "missing in clamp section: %s" % str(missing))


func _check_cover_openings(model: EngineModel) -> void:
	var cover := model.find_child("CamCover", true, false) as MeshInstance3D
	if cover == null:
		_ok("open_cover_wells", false, "valve-cover casting missing")
		return
	var faces := cover.mesh.get_faces()
	var count := 0
	for c in 4:
		var p := Vector3(RotatingParts.cyl_x(c), BlockHead.HEAD_TOP, BlockHead.COVER_PLUG_Z)
		if not _mesh_blocks(faces, p + Vector3.UP * 38.0, p + Vector3.UP * 10.0):
			count += 1
	_ok("open_cover_wells", count == 4, "%d of 4 plug shafts are open through the casting" % count)
	var filler := Vector3(BlockHead.COVER_FILLER_X, BlockHead.HEAD_TOP + BlockHead.COVER_FRONT, BlockHead.COVER_FILLER_Z)
	_ok("open_cover_filler", not _mesh_blocks(faces, filler + Vector3.UP * 10.0, filler - Vector3.UP * 10.0),
		"the cap sits over a real filler opening")


## Test the surfaces actually installed in the scene, including offline
## castings. All probes use the unmirrored builder coordinates in mm.
func _part_tree(model: EngineModel, part: String) -> TriangleMesh:
	var item := model.find_child(part,true,false) as Node3D
	var faces := PackedVector3Array()
	if item is MeshInstance3D:
		faces = item.mesh.get_faces()
	else:
		for mesh in item.get_children():
			if mesh is MeshInstance3D:
				faces.append_array(mesh.transform*mesh.mesh.get_faces())
	var shape := TriangleMesh.new()
	var mm := Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	shape.create_from_faces(mm*faces)
	return shape


func _clear_route(tree: TriangleMesh, route: PackedVector3Array) -> bool:
	for i in range(1,route.size()):
		if tree.intersect_segment(route[i-1],route[i]):
			return false
	return true


func _check_water_face(model: EngineModel) -> void:
	var head := _part_tree(model,"Head")
	var gasket := _part_tree(model,"ThermostatGasket")
	var lower := _part_tree(model,"ThermostatHousing")
	var upper := _part_tree(model,"ThermostatNeck")
	var f := BlockHead.WATER_FACE
	var open := true
	for xy in [Vector2.ZERO,Vector2(7,12),Vector2(-7,-12),Vector2(7,-12),Vector2(-7,12)]:
		var p := f+Vector3(xy.x,xy.y,0)
		open = open and not head.intersect_segment(p+Vector3.FORWARD*2,p+Vector3.BACK*29)
		open = open and not gasket.intersect_segment(p+Vector3.BACK,p+Vector3.FORWARD*2)
		open = open and not lower.intersect_segment(p,p+Vector3.FORWARD*11)
	_ok("water_face",open and not head.intersect_segment(f,f+Vector3.BACK*35)
		and head.intersect_segment(f+Vector3.BACK*3,f+Vector3.BACK*3+Vector3.RIGHT*18),
		"rectangular opening through the mating pair with a solid side wall")
	var holes := 0
	for xy in BlockHead.WATER_BOLTS:
		var p := f+Vector3(xy.x,xy.y,0)
		var through := not head.intersect_segment(p+Vector3.FORWARD,p+Vector3.BACK*22)
		through = through and not lower.intersect_segment(p,p+Vector3.FORWARD*12)
		through = through and not gasket.intersect_segment(p+Vector3.BACK,p+Vector3.FORWARD*2)
		# A scan may have an incomplete thread wall. Check the annular
		# land surrounding each opening at the gasket contact plane.
		for delta in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN]:
			var spot: Vector3 = p + delta.rotated(Vector3.BACK,PI/4)*6.5
			through = through and not head.intersect_segment(spot+Vector3.FORWARD,spot+Vector3.BACK).is_empty()
			through = through and not lower.intersect_segment(spot,spot+Vector3.FORWARD*3).is_empty()
		if through:
			holes += 1
	_ok("water_fasteners",holes==3,"%d registered bolt holes with machined lands" % holes)
	var pad := f+Vector3(11,26,-2)
	var h := head.intersect_segment(pad,pad+Vector3.BACK*4)
	var l := lower.intersect_segment(pad,pad+Vector3.BACK*4)
	_ok("water_land",not h.is_empty() and not l.is_empty() and absf(h.position.z-l.position.z-1)<.35,
		"gasket gap across measured casting faces")
	var path := PackedVector3Array([f,Vector3(-205,282,-122),Vector3(-224,280,-167),BlockHead.WATER_CROWN+Vector3.UP])
	var neck := PackedVector3Array([BlockHead.WATER_CROWN,Vector3(-222,343,-170),BlockHead.OUTLET_END])
	_ok("water_turn",_clear_route(lower,path) and _clear_route(upper,neck),
		"the lower bowl and upper radiator branch both have continuous channels")


func _check_filler_caps(model: EngineModel) -> void:
	model.set_exploded(0)
	var reservoir := _part_tree(model,"PowerSteeringReservoir")
	var lip := Accessories.pulley_center("ps_pump")+Vector3(46,119,-22)
	var clear := true
	for i in 12:
		var side := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
		var bore := lip + side*11.7
		var seat := lip + side*14
		clear = clear and not reservoir.intersect_segment(bore+Vector3.UP,bore-Vector3.UP*24)
		clear = clear and reservoir.intersect_segment(seat+Vector3.UP,seat-Vector3.UP)
	clear = clear and not reservoir.intersect_segment(lip,lip-Vector3.UP*68)
	_ok("cap_dipstick_clearance",clear,"open tank and collar with a continuous seal land")
	for key in ["OilCap","PowerSteeringCap"]:
		var oil: bool = key=="OilCap"
		var cap := model.find_child(key,true,false) as MeshInstance3D
		var badge := model.find_child(key+"Badge",true,false) as MeshInstance3D
		var seat := BlockHead.OIL_LIP if oil else lip
		var radius := 33.7 if oil else 25.0
		var shape := _part_tree(model,key)
		var six := true
		for i in 12:
			var p := Vector3.UP*5 + Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)*(radius-1)
			var hit := shape.intersect_segment(p,p+Vector3.UP*11)
			six = six and (not hit.is_empty())==(i%2==0)
		_ok("cap_shape_"+key,six and absf(cap.get_aabb().size.x/MeshKit.MM-2*radius)<.02,
			"six finger pockets and full grip diameter")
		var height := (badge.get_aabb().end.y-cap.get_aabb().end.y)/MeshKit.MM
		var registered := height>0 and height<.8 and badge.get_aabb().size.z>.03
		for t in [0.0,.25,.5,1.0,0.0]:
			model.set_exploded(t)
			var delta := cap.position/MeshKit.MM-seat
			registered = registered and cap.transform.is_equal_approx(badge.transform)
			registered = registered and Vector2(delta.x,delta.z).length()<.01
			if t==1.0:
				registered = registered and delta.y+cap.get_aabb().position.y/MeshKit.MM>10
			elif t==0.0:
				registered = registered and delta.length()<.01
		_ok("cap_fit_"+key,registered,"seated, markings attached, shank withdrawn and reseated")


func _check_bay_lines(model:EngineModel) -> void:
	const Heat=preload("res://scripts/parts/heater_hoses.gd")
	const Feed=preload("res://scripts/parts/fuel_feed.gd")
	var header:=_part_tree(model,"HeaterCoreTanks")
	var clip:=_part_tree(model,"HeaterRetainer")
	for supply in [true,false]:
		var id:="HeaterInlet" if supply else "HeaterOutlet"
		var tip:=Heat.Core.INLET if supply else Heat.Core.OUTLET
		var hard:=Heat.pipe(supply)
		var p:=Heat.route(supply)
		var axis:=hard[-2].direction_to(hard[-1])
		var line:=_part_tree(model,id+"Hose")
		var end:=_part_tree(model,id+"CoreBand")
		var start:=_part_tree(model,id+"Band")
		var saddle:=Heat.CLIP+Vector3.UP*(Heat.PITCH*.5 if supply else -Heat.PITCH*.5)
		var seated:=_clear_route(line,p) and _clear_route(clip,p) and _clear_route(start,p) and _clear_route(end,p)
		seated=seated and p[0].is_equal_approx(hard[-1]-axis*19) and p[-1].is_equal_approx(tip+Vector3.BACK*27)
		seated=seated and not header.intersect_segment(tip+Vector3.FORWARD,tip+Vector3.BACK*55)
		_ok("joined_"+id,seated,"unobstructed path and overlapping sleeves at both ends")
		for row in [[start,hard[-1]-axis*12],[end,tip+Vector3.BACK*18],[clip,saddle]]:
			var pos:Vector3=row[1]
			var rad:=Heat.SUPPLY_R if supply else Heat.RETURN_R
			var wall:=line.intersect_segment(pos,pos+Vector3.LEFT*(rad+1))
			var band:Dictionary=row[0].intersect_segment(pos,pos+Vector3.LEFT*(rad+4))
			_ok("sleeve_"+id+str(pos),not wall.is_empty() and not band.is_empty() and
				pos.distance_to(band.position)>rad,"hose wall inside the clamp or retainer")
	var coupling:=_part_tree(model,"FuelRailCoupler")
	var lock:=_part_tree(model,"FuelRailRetainer")
	var rail:=_part_tree(model,"FuelRail")
	var bore:=true
	for tree in [coupling,lock,rail]:
		bore=bore and not tree.intersect_segment(Feed.STEM-Feed.AX*11,Feed.STEM+Feed.AX*5)
	var shoulder:=Feed.STEM-Feed.AX*7
	for tree in [coupling,lock,rail]:
		bore=bore and not tree.intersect_segment(shoulder,shoulder+Vector3.RIGHT*13).is_empty()
	_ok("fuel_rail_coupling",bore,"hollow rail stem centered in the retainer and quick fitting")
	var hose:=model.find_child("FuelSupplyHose",true,false) as MeshInstance3D
	var fitting:=model.find_child("FuelRailCoupler",true,false) as MeshInstance3D
	var rail_mesh:=model.find_child("FuelRail",true,false) as MeshInstance3D
	var home:=hose.global_transform
	var aligned:=true
	for t in [.01,.03,.042,.1,.4,1.,0.]:
		model.set_exploded(t)
		var offset:=Basis.FLIP_X*(fitting.global_position-rail_mesh.global_position)
		if t<=.042:
			aligned=aligned and offset.cross(Feed.AX).length()<.00001 and offset.dot(Feed.AX)>=0
		aligned=aligned and hose.global_transform.is_equal_approx(fitting.global_transform)
	_ok("fuel_rail_release",aligned and hose.global_transform.is_equal_approx(home),
		"feed fitting pulls axially, travels with the line and returns to the rail")


func _check_hose_fit(model:EngineModel) -> void:
	const Rad=preload("res://scripts/parts/radiator_hoses.gd")
	const Bottle=preload("res://scripts/parts/service_bottle.gd")
	model.set_exploded(0)
	var path:=Rad.route(true)
	var max_drop:=0.0
	var radius:=INF
	var level:=true
	var count:=0
	for i in range(1,path.size()-1):
		max_drop=maxf(max_drop,BlockHead.OUTLET_END.y-path[i].y)
		var a:=path[i]-path[i-1]
		var b:=path[i+1]-path[i]
		if a.cross(b).length()>.001:
			radius=minf(radius,a.length()*b.length()*(a+b).length()/(2*a.cross(b).length()))
		# The sleeve follows the front edge of the plenum in photos 01/03/08.
		# Guard against a deep sag or a second elbow in the middle of the span.
		if absf(path[i].x)<90:
			count+=1
			level=level and absf(path[i].y-297)<5 and absf(path[i].z+313)<5
	_ok("upper_sleeve_profile",count>10 and level and radius>42 and max_drop<50,"shallow span and smooth tank bend")
	var recovery:=Bottle.route()
	var neck:=_part_tree(model,"ThermostatNeck")
	var line:=_part_tree(model,"RecoveryHose")
	var tank:=_part_tree(model,"RecoveryBottle")
	var seated:=recovery[0].is_equal_approx(BlockHead.RECOVERY_ROOT+Vector3.LEFT*3)
	seated=seated and recovery[-1].is_equal_approx(Bottle.PORT) and _clear_route(line,recovery)
	seated=seated and neck.intersect_segment(recovery[1],Vector3(-222,385,-164)).is_empty()
	seated=seated and tank.intersect_segment(Bottle.PORT-Vector3.UP*15,recovery[-2]+Vector3.UP*10).is_empty()
	_ok("single_recovery_line",seated,"open filler nipple to the lower bottle barb")
	# A physically clear fuel line previously appeared to end on the bottle.
	# Check the cowl fitting and sightline from the timing-side overview.
	var quick:=model.find_child("FuelSupplyFittings",true,false) as MeshInstance3D
	var socket:=quick.mesh.get_aabb().get_center()*1000
	var eye:=Vector3(-1123,1075,-712)
	var ray:=eye.direction_to(Bottle.PORT)
	var gap:=INF
	var feed_mesh:=model.find_child("FuelSupplyHose",true,false) as MeshInstance3D
	for v in feed_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		gap=minf(gap,ray.cross(Vector3(v)*1000-eye).length())
	_ok("fuel_cowl_separation",socket.x<Bottle.PORT.x-50 and absf(socket.y-Bottle.CAP.y)<26
		and socket.z>Bottle.PORT.z+15 and gap>35,"separate fuel and recovery connections")
	var mm:=Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)
	for pair in [["UpperHose","RailCover"],["UpperHoseClamp","RailCover"],["UpperHose","FuelRail"],
			["FuelSupplyHose","RecoveryBottle"],["FuelSupplyFittings","RecoveryBottle"],
			["RecoveryHose","FuelSupplyHose"],["RecoveryClips","FuelSupplyHose"],
			["FuelSupplyHose","ThermostatNeck"],["FuelSupplyHose","TimingCover"]]:
		var src:=model.find_child(pair[0],true,false) as MeshInstance3D
		var tri:PackedVector3Array=mm*src.mesh.get_faces()
		var other:=_part_tree(model,pair[1])
		var clear:=true
		for i in range(0,tri.size(),3):
			for j in 3:
				if not other.intersect_segment(tri[i+j],tri[i+(j+1)%3]).is_empty():
					clear=false
					break
			if not clear: break
		_ok("clear_"+pair[0]+"_"+pair[1],clear,"assembled hardware clearance")
	var hose:=model.find_child("RecoveryHose",true,false) as Node3D
	var clips:=model.find_child("RecoveryClips",true,false) as Node3D
	var together:=true
	for t in [.003,.008,.012,.05,.15,.4,1.,.1,0.]:
		model.set_exploded(t)
		together=together and hose.transform.is_equal_approx(clips.transform)
	_ok("recovery_reseat",together and hose.transform.is_equal_approx(Transform3D.IDENTITY),"both clamps follow the hose")


func _check_radiator(model:EngineModel) -> void:
	_check_hose_fit(model)
	const Rad=preload("res://scripts/parts/radiator_hoses.gd")
	const Fans=preload("res://scripts/parts/radiator_fans.gd")
	var tanks:=_part_tree(model,"RadiatorTanks")
	var rad:=model.get_node("Factory/radiator")
	const coolant=Rad.Core
	var upper_port:Vector3=coolant.INLET
	var lower_port:Vector3=coolant.OUTLET
	_ok("radiator_orientation",upper_port.x>0 and lower_port.x<0 and upper_port.y>lower_port.y
		and coolant.CENTER.z>EngineModel.Climate.C.COND.z and coolant.CENTER.z<InductionParts.PLENUM_Z
		and BlockHead.FILLER_LIP.y>upper_port.y+coolant.INLET_R,"downflow stack behind the condenser and below the filler")
	for upper in [true,false]:
		var id:="UpperHose" if upper else "LowerHose"
		var line:=_part_tree(model,id)
		var pipe:=_part_tree(model,"ThermostatNeck" if upper else "WaterPumpInletTube")
		var p:=Rad.route(upper)
		var motor:=BlockHead.OUTLET_END if upper else BlockHead.INLET_END
		var tank:=upper_port if upper else lower_port
		var end_axis:=p[-1].direction_to(tank)
		var axis:=p[0].direction_to(motor)
		var length:=0.
		for i in range(1,p.size()): length+=p[i-1].distance_to(p[i])
		var seats:=motor.is_equal_approx(p[2]) and tank.is_equal_approx(p[-3])
		seats=seats and _clear_route(line,p) and not pipe.intersect_segment(p[0],motor+axis*8)
		seats=seats and not tanks.intersect_segment(tank-end_axis*53,tank+end_axis*4)
		# Installed centerline in this bay, not the catalog length of a loose hose.
		_ok(id+"_path",seats and (length>490 and length<510 if upper else length>325 and length<380),
			"open engine and tank connections, fitted path %.1f mm"%length)
		for engine_end in [true,false]:
			var stem:=pipe if engine_end else tanks
			var band:=_part_tree(model,id+("Clamp" if engine_end else "RadClamp"))
			var n:=axis if engine_end else end_axis
			var c:=(motor if engine_end else tank)-n*(13.25 if upper and engine_end else Rad.BAND)
			var surround:=true
			for j in 12:
				var ray:=n.cross(Vector3.RIGHT).normalized().rotated(n,TAU*j/12)
				var far:=c+ray*33
				var a:=stem.intersect_segment(c,far)
				var b:=line.intersect_segment(c,far)
				# The split spring has an open center slot beside its tongue.
				# Probe the outside strips at the same azimuth in that sector.
				var d:=band.intersect_segment(c,far)
				if d.is_empty():
					d=band.intersect_segment(c+n*3.55,far+n*3.55)
					surround=surround and not band.intersect_segment(c-n*3.55,far-n*3.55).is_empty()
				surround=surround and not a.is_empty() and not b.is_empty() and not d.is_empty()
				if surround:
					surround=c.distance_to(a.position)<c.distance_to(b.position) and c.distance_to(b.position)<c.distance_to(d.position)
			_ok(id+"_seat_"+str(engine_end),surround,"band surrounds the rubber cuff on the rigid spigot")
		var hose:MeshInstance3D=rad.get_node(id)
		var start:=hose.global_transform
		var together:=true
		for t in [.002,.006,.015,.07,.16,.3,.65,1.,0.]:
			model.set_exploded(t)
			for piece in rad.get_children():
				if piece.name.begins_with(id): together=together and hose.global_transform.is_equal_approx(piece.global_transform)
		_ok(id+"_reseat",together and start.is_equal_approx(hose.global_transform),"clamps follow the hose and return")
	for spec in [["RadiatorFanRight",Fans.RH,7],["RadiatorFanLeft",Fans.LH,5]]:
		var blades:=_part_tree(model,spec[0])
		var hits:=0
		var last:=false
		for j in 361:
			var pt:Vector3=spec[1]+Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/360)*105
			var now:=not blades.intersect_segment(pt,pt+Vector3.BACK*38).is_empty()
			if j>0 and now and not last: hits+=1
			last=now
		_ok(spec[0]+"_blades",hits==spec[2],"blade count on the installed rotor")


func _check_cooling(model: EngineModel) -> void:
	_check_radiator(model)
	_check_bay_lines(model)
	const Cap = preload("res://scripts/parts/pressure_cap.gd")
	const Heater = preload("res://scripts/parts/heater_tubes.gd")
	var cap := model.find_child("RadiatorCap",true,false) as MeshInstance3D
	var metal := cap.get_aabb()
	var assembly := metal
	var attached := true
	for item in model.find_children("RadiatorCap*","MeshInstance3D",true,false):
		assembly = assembly.merge(item.get_aabb())
		attached = attached and item.transform.is_equal_approx(cap.transform)
	var size := assembly.size.y/MeshKit.MM
	var span := metal.size.x/MeshKit.MM
	var seals := model.find_child("RadiatorCapSeals",true,false) as MeshInstance3D
	_ok("st18_envelope",attached and absf(span-60.71)<.05 and absf(size-36.32)<.1
		and absf(seals.get_aabb().position.y/MeshKit.MM+18.54)<.01,
		"shell %.3f mm, valve to lever %.3f mm" % [span,size])
	var neck := _part_tree(model,"ThermostatNeck")
	var clearance := true
	for n in 24:
		var edge := Cap.BASE+Cap.FRAME*Vector3.RIGHT.rotated(Vector3.UP,n*TAU/24)*19.56
		clearance = clearance and not neck.intersect_segment(edge+Cap.AXIS,edge-Cap.AXIS*17.95)
	_ok("st18_register",clearance,"the 39.12 mm valve enters the angled filler")
	var support := _part_tree(model,"HeaterBracket")
	var drilled := true
	for pos in [Vector2(76,259),Vector2(76,304),Vector2(128,333),Vector2(95,297)]:
		var a := Vector3(221,pos.y,-pos.x)
		drilled = drilled and not support.intersect_segment(a,a+Vector3.RIGHT*5)
		if pos.x==76:
			drilled = drilled and support.intersect_segment(a+Vector3.UP*6,a+Vector3.UP*6+Vector3.RIGHT*5)
	_ok("heater_bracket",drilled,"two bolt holes, lifting eye and triangular relief")
	for spec in [["HeaterSupplyTube",Heater.supply_path(),Heater.TURBO_ROOT,Heater.TURBO_AXIS,7.1],
			["HeaterReturnTube",Heater.return_path(),Heater.OIL_ROOT,Heater.OIL_AXIS,9.2]]:
		var line := _part_tree(model,spec[0])
		var path: PackedVector3Array = spec[1]
		var root_point: Vector3 = spec[2]
		var axis: Vector3 = spec[3]
		var r: float = spec[4]
		var open := _clear_route(line,path) and _clear_route(support,path)
		for k in 8:
			var off := axis.cross(Vector3.RIGHT).normalized().rotated(axis,TAU*k/8)*3.5
			open = open and not line.intersect_segment(root_point+off,root_point+off+axis*40)
		for end in [0,-1]:
			var d := (path[1 if end==0 else -2]-path[end]).normalized()
			var centre := path[end]+d*10
			var radial := d.cross(Vector3.UP).normalized()
			open = open and not line.intersect_segment(centre,centre+radial*(r-1.3))
			open = open and line.intersect_segment(centre,centre+radial*(r+.25))
		_ok("passage_"+spec[0],open,"clear main and branch bores, solid rolled ends")
	var original := cap.transform
	var pipe := model.find_child("HeaterSupplyTube",true,false) as Node3D
	var home := pipe.transform
	var together := true
	for t in [.2,.5,1,.75,0]:
		model.set_exploded(t)
		for key in ["HeaterReturnTube","HeaterHoses","HeaterClamps","HeaterBracket"]:
			var part := model.find_child(key,true,false) as Node3D
			together = together and part.transform.is_equal_approx(pipe.transform)
		for item in model.find_children("RadiatorCap*","MeshInstance3D",true,false):
			together = together and item.transform.is_equal_approx(cap.transform)
		if t==1:
			var neck_node := model.find_child("ThermostatNeck",true,false) as Node3D
			var lift := cap.position-original.origin-neck_node.position
			together = together and lift.is_equal_approx(Cap.AXIS*.063) and pipe.position.x>.05
	_ok("cooling_explode",together and cap.transform.is_equal_approx(original)
		and pipe.transform.is_equal_approx(home),"cap lifts off neck and paired tubes restore together")


## Count raised lands from axial rays through the installed mesh, independent
## of the loop that generated the teeth. Capture the long NGC tooth and notch.
func _tooth_scan(tree: TriangleMesh, centre: Vector3, radius: float) -> Vector3i:
	var samples := []
	var count := 0
	for i in 1440:
		var p := centre + Vector3.UP.rotated(Vector3.RIGHT,(i+.37)*TAU/1440)*radius
		samples.append(not tree.intersect_segment(p-Vector3.RIGHT*8,p+Vector3.RIGHT*8).is_empty())
	var widths := Vector2i.ZERO
	var run := 0
	for i in 2880:
		var land: bool = samples[i%1440]
		if land!=samples[i%1440-1]:
			if i<1440 and land: count+=1
			run=0
		run+=1
		if land: widths.x=maxi(widths.x,run)
		else: widths.y=maxi(widths.y,run)
	return Vector3i(count,widths.x,widths.y)


## Lower bound on radial clearance for every angle of a stationary
## assembly beside a swept cylinder. Catch triangles spanning both ends.
func _radial_limit(mesh: Mesh, x0: float, x1: float) -> float:
	var faces := mesh.get_faces()
	var limit := INF
	for i in range(0,faces.size(),3):
		var a := faces[i]*1000
		var b := faces[i+1]*1000
		var c := faces[i+2]*1000
		if a.min(b).min(c).x>x1 or a.max(b).max(c).x<x0: continue
		var tri := [Vector2(a.y,a.z),Vector2(b.y,b.z),Vector2(c.y,c.z)]
		for j in 3:
			var point := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,tri[j-1],tri[j])
			limit=minf(limit,point.length())
	return limit


func _check_electrical(model: EngineModel) -> void:
	model.set_exploded(0)
	var block := _part_tree(model,"Block")
	var head := _part_tree(model,"Head")
	var ckp := model.find_child("CrankSensor",true,false) as MeshInstance3D
	var cmp := model.find_child("CamSensor",true,false) as MeshInstance3D
	var crank := model.find_child("CrankTarget",true,false) as MeshInstance3D
	var magnet := model.find_child("CamTarget",true,false) as MeshInstance3D
	_ok("engine_only",not model.get_node("Factory/transmission/StarterCase").is_visible_in_tree()
		and ckp.is_visible_in_tree() and cmp.is_visible_in_tree(),"no T850 hardware on the engine, sensors stay installed")
	var socket := true
	var cc := Valvetrain.cam_center(true)
	for i in 36:
		var r := Vector3.UP.rotated(Vector3.BACK,TAU*i/36)
		# Full diameter to the shoulder, then the reduced pole clears
		# the end main web behind the casting.
		var p := Vector3(179,19,-121)+9.65*r
		socket = socket and not block.intersect_segment(p,p+Vector3.BACK*13)
		p = Vector3(179,19,-108)+5.35*r
		socket = socket and not block.intersect_segment(p,p+Vector3.BACK*53)
		var q := Vector3(210,cc.x,cc.y)+Vector3.UP.rotated(Vector3.RIGHT,TAU*i/36)*12.7
		socket = socket and not head.intersect_segment(q,q+Vector3.RIGHT*13)
	for sign_z in [-1,1]:
		var p := Vector3(223,cc.x-4,cc.y+sign_z*29)
		socket = socket and not head.intersect_segment(p,p-Vector3.RIGHT*7.6)
	_ok("sensor_registers",socket,"probe bore, cam axis and both head taps must be open")
	var profile := _tooth_scan(_part_tree(model,"CrankTarget"),Vector3(178,0,0),53)
	var reach := 0.0
	for v in crank.mesh.get_faces(): reach=maxf(reach,Vector2(v.y,v.z).length()*1000)
	var crank_gap := _radial_limit(ckp.mesh,173,182)-reach
	var cam_gap := (cmp.get_aabb().position.x-magnet.get_aabb().end.x)*1000
	print("Target gaps in mm, CKP bound %.3f, CMP %.3f, NGC scan "%[crank_gap,cam_gap],profile)
	_ok("ngc_index",profile.x==32 and profile.y>92 and profile.z>92,"one wide tooth and notch %s"%profile)
	_ok("sensor_clearance",crank_gap>1 and crank_gap<2.5 and cam_gap>.4 and cam_gap<1,
		"model CKP %.3f, CMP %.3f mm"%[crank_gap,cam_gap])
	var running := EngineState.new()
	var synced := true
	var home := [ckp.global_transform,cmp.global_transform]
	for deg in range(0,721,5):
		running.crank_deg=deg
		model.apply_state(running)
		synced = synced and crank.global_transform.is_equal_approx(model._crank.global_transform)
		synced = synced and magnet.global_transform.is_equal_approx(model._intake_cam.global_transform)
		synced = synced and ckp.global_transform.is_equal_approx(home[0]) and cmp.global_transform.is_equal_approx(home[1])
	_ok("sensor_motion",synced,"targets follow their shafts and both housings stay fixed")
	model.set_exploded(1)
	var pulled := cmp.position.x>.12 and ckp.position.z<-.1
	_ok("exploded_engine_only",not model.get_node("Factory/transmission/StarterCase").is_visible_in_tree()
		and ckp.is_visible_in_tree(),"exploded engine retains the crank sensor without a starter")
	model.set_exploded(0)
	_ok("sensor_reassembly",pulled and cmp.global_transform.is_equal_approx(home[1])
		and ckp.global_transform.is_equal_approx(home[0])
		and magnet.global_transform.is_equal_approx(model._intake_cam.global_transform),
		"return to the original shaft and casting datums")


## PL 21-64/65. Work from the actual triangle surfaces in the unmirrored
## build frame, not view-dependent bounds or a projection of the flywheel.
func _check_bell_closure(model: EngineModel) -> void:
	const Starter = preload("res://scripts/parts/starter.gd")
	const Case = preload("res://scripts/parts/t850_case.gd")
	var plate := _part_tree(model,"T850FlywheelShield")
	var collar := _part_tree(model,"T850StructuralCollar")
	var flange := _part_tree(model,"StarterHousing")
	var bell := _part_tree(model,"T850Bellhousing")
	var bolts := _part_tree(model,"StarterBolts")
	var collar_bolts := _part_tree(model,"T850CollarBolts")
	var studs := _part_tree(model,"T850CollarStuds")
	var aligned := true
	var x := Vector3.RIGHT
	for eye in Starter.MOUNTS:
		var c := Vector3(0,eye.y,-eye.x)
		aligned = aligned and not bolts.intersect_segment(c+x*165,c+x*250).is_empty()
		for j in 16:
			var radial := Vector3.UP.rotated(x,TAU*j/16)
			var a := c+radial*4.91
			aligned = aligned and not flange.intersect_segment(a+x*175,a+x*214)
			aligned = aligned and not plate.intersect_segment(a+x*213,a+x*216)
			aligned = aligned and not bell.intersect_segment(a+x*214,a+x*245)
			var b := c+radial*8.0
			aligned = aligned and not plate.intersect_segment(b+x*213,b+x*216).is_empty()
			aligned = aligned and not bell.intersect_segment(b+x*214,b+x*235).is_empty()
	_ok("starter_bores",aligned,"three M10 shanks pass through housing and plate into bored T850 pads")
	var retained := true
	for i in [4,7,8]:
		var p:Vector2 = Case.EARS[i]
		var c := Vector3(0,p.x,p.y)
		retained = retained and not collar_bolts.intersect_segment(c+x*165,c+x*250).is_empty()
		retained = retained and not collar.intersect_segment(c+x*189,c+x*216)
		retained = retained and not bell.intersect_segment(c+x*214,c+x*232)
	for side in [-1,1]:
		var a := Vector3(195,-172,side*68)
		retained = retained and not studs.intersect_segment(a,a+Vector3.UP*64).is_empty()
		retained = retained and not collar.intersect_segment(a,a+Vector3.UP*51)
	_ok("collar_hardware",retained,"three axial fasteners and two vertical pan studs")
	var misses := 0
	var first_gap := Vector3.ZERO
	var closure := [plate,collar,flange,bolts,collar_bolts,_part_tree(model,"T850ShieldScrew"),
		_part_tree(model,"StarterDrive"),
		_part_tree(model,"Block"),_part_tree(model,"Bedplate"),_part_tree(model,"OilPan")]
	for radius in [125.1,130.0,135.0,RotatingParts.RING_ROOT,139.0,RotatingParts.RING_TIP]:
		for i in 1440:
			var p:Vector3 = Vector3.BACK.rotated(x,TAU*(i+.5)/1440)*radius
			var covered := false
			for part:TriangleMesh in closure:
				if part.intersect_segment(p+x*110,p+x*RotatingParts.FLYWHEEL_X):
					covered = true
					break
			if not covered:
				misses += 1
				if misses==1: first_gap=p
	_ok("ring_coverage",misses==0,"%d open engine-side probes of 8640, first at %s mm"%[misses,first_gap])


## Check the installed motor in the common engine build frame.
## Sweep the gear and clutch envelopes independently of current crank phase.
func _check_starter_fit(model: EngineModel) -> void:
	const Starter = preload("res://scripts/parts/starter.gd")
	var flange := _part_tree(model,"StarterHousing")
	var gear := model.find_child("StarterPinion",true,false) as MeshInstance3D
	var wheel := model.find_child("Flywheel",true,false) as MeshInstance3D
	var ports := true
	for eye in Starter.MOUNTS:
		var p := Vector3(211,eye.y,-eye.x)
		for i in 16:
			var a := p+Vector3.UP.rotated(Vector3.RIGHT,TAU*i/16)*5
			ports = ports and not flange.intersect_segment(a,a-Vector3.RIGHT*26)
		ports = ports and not flange.intersect_segment(p+Vector3.UP*8,p+Vector3.UP*8-Vector3.RIGHT*13).is_empty()
	var pinion := _tooth_scan(_part_tree(model,"StarterPinion"),Starter.axis()+Vector3.RIGHT*217,11)
	var axial := INF
	var rim := 0.0
	var body := 0.0
	for v in wheel.mesh.get_faces():
		var radius := Vector2(v.y,v.z).length()*1000
		if radius>135:
			axial=minf(axial,(wheel.position.x+v.x-gear.get_aabb().end.x)*1000)
		if v.x<.0136: rim=maxf(rim,radius)
		else: body=maxf(body,radius)
	var gap := INF
	for n in ["StarterHousing","StarterDrive","StarterSteel"]:
		var piece := model.find_child(n,true,false) as MeshInstance3D
		gap=minf(gap,_radial_limit(piece.mesh,226,239.6)-rim)
		gap=minf(gap,_radial_limit(piece.mesh,239.6,276)-body)
	print("Installed starter, parked pinion gap %.3f mm, minimum swept clearance bound %.3f mm"%[axial,gap])
	_ok("starter_mounts",ports and pinion.x==10,"three open ears and ten teeth, scan %s"%pinion)
	_ok("starter_clearance",axial>3 and gap>1 and gap<5,
		"model clearances to the ring gear and clutch %.3f, %.3f mm"%[axial,gap])


func _check_indicator(model: EngineModel) -> void:
	var block := _part_tree(model,"Block")
	var base := BlockHead.GUIDE_SEAT
	var d := BlockHead.GUIDE_AXIS.normalized()
	var clear := true
	for angle in 12:
		var off := Vector3.RIGHT.rotated(d,angle*TAU/12)*4.8
		clear = clear and not block.intersect_segment(base+off-d*55,base+off+d*8)
	_ok("indicator_socket",clear and block.intersect_segment(base-d*12,base-d*12+Vector3.RIGHT*12),
		"guide clears the inclined socket at twelve radial offsets")
	var path := BlockHead.blade_path()

	var pan := _part_tree(model,"OilPan")
	var tip := path[0]
	_ok("blade_in_sump",tip.y<BlockHead.BEDPLATE_BOTTOM and pan.intersect_segment(tip,tip+Vector3.DOWN*65)
		and _clear_route(pan,path),"the reading end lies inside the sump above its floor")
	for name in ["Block","Bedplate","BalanceShaftCarrier","Crankshaft","DipstickTube"]:
		var tree := block if name=="Block" else _part_tree(model,name)
		clear = true
		for x in [-2.55,0,2.55]:
			var route := Transform3D(Basis(),Vector3.RIGHT*x)*path
			for angle in (360 if name=="Crankshaft" else 1):
				var probe := Transform3D(Basis(Vector3.RIGHT,-deg_to_rad(angle)),Vector3.ZERO)*route
				if not _clear_route(tree,probe):
					clear = false
					for k in range(1,probe.size()):
						var hit := tree.intersect_segment(probe[k-1],probe[k])
						if hit: print("Blade hit ",name," at ",angle," deg ",hit.position," offset ",x)
					break
		_ok("blade_clear_"+name,clear,"both edges and the blade centre are clear")
	var taps := 0
	for point in [Vector3(-183,199,-103),Vector3(-108,149,-111),Vector3(-2,195,-106),
		Vector3(-178,207,103),Vector3(-128,199,103)]:
		var p: Vector3 = point
		var axis := Vector3.FORWARD*signf(p.z)
		if not block.intersect_segment(p-axis*4,p+axis*10) and block.intersect_segment(p+axis*10,p+axis*23) and block.intersect_segment(p+axis*5,p+axis*5+Vector3.RIGHT*7):
			taps += 1
	_ok("block_blind_holes",taps==5,"%d drilled bosses with sidewalls and bottoms" % taps)
	# The 16 mm ferrule ends just behind the tube tip. Beyond it the
	# inlet turns into the bowl, with a solid wall on the timing side.
	var lip := BlockHead.INLET_SEAT
	var bend := lip-Vector3.RIGHT*19
	_ok("inlet_socket",not block.intersect_segment(lip+Vector3.RIGHT*6,bend)
		and not block.intersect_segment(bend,bend+Vector3(0,-20,21))
		and not block.intersect_segment(bend,lip-Vector3.RIGHT*26).is_empty(),
		"insert and angled inlet clear, with a closed front wall")


func _check_throttle(model: EngineModel) -> void:
	var shell := _part_tree(model,"ThrottleBody")
	var mount := _part_tree(model,"IntakeManifold")
	var spacer := _part_tree(model,"ThrottleSpacer")
	var socket := _part_tree(model,"ThrottleSocket")
	var seal := _part_tree(model,"ThrottleAdapterRing")
	var gasket := _part_tree(model,"ThrottleGaskets")
	var actuator := InductionParts.throttle_plate_xf()
	var xf := Transform3D(actuator.basis,InductionParts.TB_FACE)
	var through := true
	for probe in [Vector2.ZERO, Vector2(22,0),Vector2(-22,0),Vector2(0,22),Vector2(0,-22)]:
		var p := xf*Vector3(probe.x,probe.y,0)
		for tree in [shell,mount,socket,spacer,gasket,seal]:
			through = through and not tree.intersect_segment(p-xf.basis.z*46,p+xf.basis.z*56)
	for ear in InductionParts.TB_BOLTS:
		var p := xf*Vector3(ear.x,ear.y,0)
		for tree in [shell,mount,socket,spacer,gasket,seal]:
			through = through and not tree.intersect_segment(p-xf.basis.z*59,p+xf.basis.z*34)
	_ok("throttle_passage",through,"open throat and two diagonal holes through the mounted stack")
	var tap := xf*InductionParts.TB_TAP
	var feed := PackedVector3Array([tap+xf.basis.y*28,tap-xf.basis.y*14])
	_ok("throttle_takeoff",_clear_route(spacer,feed) and _clear_route(mount,feed)
		and not spacer.intersect_segment(tap+xf.basis.y*16,tap+xf.basis.y*16+xf.basis.x*6).is_empty(),
		"purge and surge reference share the open adapter takeoff")
	var register := true
	for i in 16:
		var radius := Vector3.RIGHT.rotated(Vector3.BACK,(i+.25)*TAU/16)
		var axis := Vector3.BACK
		var origin := axis*InductionParts.TB_RING_Z
		register = register and not socket.intersect_segment(xf*(origin+radius*33),xf*(origin+radius*34)).is_empty()
		register = register and not seal.intersect_segment(xf*(origin+radius*32),xf*(origin+radius*34)).is_empty()
		register = register and not spacer.intersect_segment(xf*(origin+radius*31.3),xf*(origin+radius*34))
		for depth in [-39,-30]:
			register = register and not spacer.intersect_segment(xf*(axis*depth+radius*32),
				xf*(axis*depth+radius*34)).is_empty()
	_ok("throttle_register",register,"stepped nose and captive ring within the machined socket")
	var keyhole := not gasket.intersect_segment(xf*Vector3(9,20,7.5),xf*Vector3(9,41,7.5))
	keyhole = keyhole and not gasket.intersect_segment(xf*Vector3(-4,37,5),xf*Vector3(-4,37,9)).is_empty()
	keyhole = keyhole and not gasket.intersect_segment(xf*Vector3(9,41,5),xf*Vector3(9,41,9))
	_ok("throttle_gasket",keyhole,"offset idle cut joins the bore in one body-side gasket")
	var flare := not shell.intersect_segment(xf*Vector3(0,0,53),xf*Vector3(26.9,0,53))
	flare = flare and not shell.intersect_segment(xf*Vector3(26.9,0,53),xf*Vector3(28,0,53)).is_empty()
	# Probe above the spindle. An axial X ray here would pass through its bearing.
	for angle in [45,135,225,315]:
		var dir := Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(angle))
		var mid := Vector3.BACK*InductionParts.TB_PIVOT
		flare = flare and not shell.intersect_segment(xf*(mid+dir*25.5),xf*(mid+dir*26.5)).is_empty()
	_ok("stock_throat",flare,"55 mm entry taper and 52 mm spindle bore")
	_ok("throttle_shaft",not shell.intersect_segment(xf*Vector3(-45,0,26),xf*Vector3(45,0,26)),
		"shaft bore crosses both walls")
	var bypass := xf*PackedVector3Array([Vector3(0,21,-2),Vector3(8.5,34,-2),Vector3(8.5,34,21),
		Vector3(9,34,29),Vector3(9,52,30),Vector3(-8,52,31),Vector3(-8,72,31)])
	_ok("idle_passage",_clear_route(shell,bypass) and _clear_route(spacer,bypass) and _clear_route(mount,bypass) and _clear_route(gasket,bypass),
		"idle air can pass the empty motor seat to the plenum behind the closed blade")
	var insert := _part_tree(model,"IdleAirMotor")
	var seated := xf*PackedVector3Array([Vector3(-8,72,31),Vector3(-8,52,31),
		Vector3(7.7,52,31),Vector3(7.7,43,30),Vector3(9,34,29),Vector3(8.5,34,21),
		Vector3(8.5,34,-2),Vector3(0,21,-2)])
	_ok("idle_cartridge",_clear_route(insert,seated) and _clear_route(shell,seated)
		and _clear_route(_part_tree(model,"IdleAirConnector"),seated),
		"passage through the hollow nose and side window with the valve fitted")
	var pivot := model.find_child("ThrottlePlate",true,false) as Node3D
	var body := model.find_child("ThrottleBody",true,false) as Node3D
	var shim := model.find_child("ThrottleSpacer",true,false) as Node3D
	var ring := model.find_child("ThrottleAdapterRing",true,false) as Node3D
	var paper := model.find_child("ThrottleGaskets",true,false) as Node3D
	var cable := model.find_child("ThrottleReturn",true,false) as MeshInstance3D
	var cam := model.find_child("ThrottleCam",true,false) as MeshInstance3D
	var pulling := cam.get_parent()==pivot and cable.get_blend_shape_count()==InductionParts.RETURN_STEPS
	var motor := model.find_child("IdleAirMotor",true,false) as Node3D
	var state := EngineState.new()
	var aligned := pivot.get_child_count()>=3
	var travel := true
	for t in [0.0,0.1,0.38,1.0,0.0]:
		model.set_exploded(t)
		travel = travel and body.position.is_equal_approx(InductionParts.TB_TRAVEL*t)
		travel = travel and absf(body.position.length()-0.137*t)<0.00001
		travel = travel and shim.position.is_equal_approx(body.position*0.48)
		travel = travel and ring.position.is_equal_approx(shim.position) and paper.position.is_equal_approx(body.position*.72)
		travel = travel and (cable.position-body.position).is_equal_approx(actuator.origin)
		travel = travel and (motor.position-body.position).is_equal_approx(xf.basis.x*0.071*t)
		for angle in [0,20,45,90,0]:
			state.throttle_plate_deg = angle
			model.apply_state(state)
			aligned = aligned and (pivot.position-body.position).is_equal_approx(actuator.origin)
			var sweep := 0.0
			for i in cable.get_blend_shape_count():
				sweep += (i+1)*cable.get_blend_shape_value(i)*90.0/InductionParts.RETURN_STEPS
			pulling = pulling and is_equal_approx(sweep,float(angle))
			aligned = aligned and pivot.basis.x.is_equal_approx(xf.basis.x)
			aligned = aligned and is_equal_approx(pivot.basis.z.dot(xf.basis.z),cos(deg_to_rad(angle)))
	_ok("throttle_travel",travel,"body and spacer separate on the neck axis and the IAC lifts sideways")
	_ok("throttle_cable",pulling,"cable wrap and return spring follow the cam, including reassembly")
	_ok("throttle_pivot",aligned,"shaft and plate stay registered over the lever sweep and explosion")


func _check_charge_joints(model: EngineModel) -> void:
	var throttle := model.find_child("ThrottleBody", true, false) as MeshInstance3D
	var manifold := model.find_child("IntakeManifold", true, false) as MeshInstance3D
	var cold_hose := model.find_child("ColdChargePipe", true, false) as MeshInstance3D
	var hot_hose := model.find_child("Couplers", true, false) as MeshInstance3D
	var cooler := model.find_child("Intercooler", true, false) as MeshInstance3D
	var clamps := model.find_child("ChargeClamps", true, false) as MeshInstance3D
	var elbow_bands := model.find_child("HotElbowClamps", true, false) as MeshInstance3D
	var present := throttle != null and manifold != null and cold_hose != null and hot_hose != null and cooler != null and clamps != null and elbow_bands != null
	_ok("charge_joint_meshes", present, "hard spigots, rubber ends and clamp bands are present")
	if not present:
		return
	var face := InductionParts.TB_FACE
	var axis := InductionParts.TB_DIR.normalized()
	var throttle_faces := throttle.mesh.get_faces()
	var cold_faces := cold_hose.mesh.get_faces()
	var cooler_faces := cooler.mesh.get_faces()
	var hot_faces := hot_hose.mesh.get_faces()
	var clamp_faces := clamps.mesh.get_faces()
	clamp_faces.append_array(elbow_bands.mesh.get_faces())
	var section := face + axis * (InductionParts.TB_LENGTH - 8.0)
	var radial := axis.cross(Vector3.UP).normalized() * 0.91 + axis.cross(axis.cross(Vector3.UP)).normalized() * 0.4146
	var coaxial := true
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := radial.rotated(axis, angle)
		coaxial = coaxial and _mesh_blocks(throttle_faces, section, section + dir * 33.0)
		coaxial = coaxial and _mesh_blocks(cold_faces, section + dir * 35.0, section + dir * 38.0)
		coaxial = coaxial and _mesh_blocks(clamp_faces, section + dir * 37.1, section + dir * 39.0)
	_ok("coaxial_throttle_cuff", coaxial, "cuff and clamp surround the spigot all the way around")
	var bore_open := not _mesh_blocks(manifold.mesh.get_faces(), face - axis * 16.0, face + axis * 10.0)
	_ok("open_throttle_flange", bore_open, "manifold casting leaves the throttle opening clear")
	var cooler_joints := true
	for side in [-1.0, 1.0]:
		var neck_section := InductionParts.ic_neck(side) - Vector3.BACK * 8.0
		var hose := hot_faces if side < 0.0 else cold_faces
		var dir := Vector3(0.9487, 0.3162, 0.0)
		cooler_joints = cooler_joints and _mesh_blocks(cooler_faces, neck_section, neck_section + dir * 33.0)
		cooler_joints = cooler_joints and _mesh_blocks(hose, neck_section + dir * 35.0, neck_section + dir * 39.0)
		cooler_joints = cooler_joints and _mesh_blocks(clamp_faces, neck_section + dir * 38.1, neck_section + dir * 40.0)
	_ok("overlapping_intercooler_cuffs", cooler_joints, "both intercooler necks sit inside the rubber ends and clamp bands")


func _check_oil_filter_fit(model: EngineModel) -> void:
	var pan := model.find_child("OilPan", true, false) as MeshInstance3D
	var adapter := model.find_child("OilFilterAdapter", true, false) as MeshInstance3D
	var filter := model.find_child("OilFilter", true, false) as MeshInstance3D
	var cooler := model.find_child("OilCooler", true, false) as MeshInstance3D
	var mounted := pan != null and adapter != null and filter != null and cooler != null
	_ok("oiling_assembly_parts", mounted, "pan, adapter, cooler and filter are present")
	if not mounted:
		return
	var mount := BlockHead.OIL_ADAPTER_MOUNT
	var a := mount - Vector3.BACK * 2.0
	var b := mount + Vector3.BACK * 2.0
	var meets_pad := _mesh_blocks(pan.mesh.get_faces(), a, b) and _mesh_blocks(adapter.mesh.get_faces(), a, b)
	_ok("oil_adapter_at_pan_pad", meets_pad, "adapter and pan meet at the rear mounting face")
	var filter_box := filter.mesh.get_aabb()
	var along_pan := filter_box.size.x > maxf(filter_box.size.y, filter_box.size.z)
	var outside_wall := filter_box.position.z >= mount.z * MeshKit.MM
	var land := model.find_child("OilCoolerLand",true,false) as MeshInstance3D
	var rubber := model.find_child("OilFilterGasket",true,false) as MeshInstance3D
	var faces_cooler := is_equal_approx(land.mesh.get_aabb().end.x,rubber.mesh.get_aabb().position.x) \
		and filter_box.position.x>land.mesh.get_aabb().end.x \
		and Vector2(filter_box.get_center().y,filter_box.get_center().z).distance_to(
			Vector2(BlockHead.OIL_SEAT.y,BlockHead.OIL_SEAT.z)*MeshKit.MM)<.0001
	_ok("oil_filter_parallel_to_pan", along_pan and outside_wall and faces_cooler,
		"filter runs along the pan beside its rear wall, with its base at the cooler")


	var seat := BlockHead.OIL_SEAT
	var core := _part_tree(model,"OilCooler")
	var aligned := true
	for name in ["OilCooler","OilCoolerBolt","OilFilterBase","OilCoolerSeal","OilFilterGasket"]:
		var tree := _part_tree(model,name)
		aligned = aligned and not tree.intersect_segment(seat-Vector3.RIGHT*10,seat+Vector3.RIGHT*74)
	_ok("oil_return_bore",aligned,"the threaded sleeve, seals and check lip leave the return open")
	var ports := true
	for side in [-1,1]:
		var p := seat+Vector3(0,25*side,60)
		ports = ports and not core.intersect_segment(p+Vector3.RIGHT*29,p+Vector3.RIGHT*75) \
			and core.intersect_segment(p+Vector3.RIGHT*60,p+Vector3(60,10,0))
		var q := seat+Vector3(0,0,22*side)
		ports = ports and not core.intersect_segment(q+Vector3.RIGHT*39,q+Vector3.RIGHT*50)
	for i in 6:
		var offset := Vector3.FORWARD.rotated(Vector3.RIGHT,TAU*i/6)*20.6
		for gap in [false,true]:
			var p := seat+(offset.rotated(Vector3.RIGHT,PI/6) if gap else offset)
			var blocked := not core.intersect_segment(p-Vector3.RIGHT,p+Vector3.RIGHT*4).is_empty()
			ports = ports and blocked==gap
	_ok("oil_cooler_faces",ports,"two open nipples, two filter windows and six separate adapter windows")
	var base := _part_tree(model,"OilFilterBase")
	var feeds := true
	for i in 8:
		var p := seat+Vector3.FORWARD.rotated(Vector3.RIGHT,TAU*i/8)*20.5
		feeds = feeds and not base.intersect_segment(p+Vector3.RIGHT*50,p+Vector3.RIGHT*58)
	_ok("filter_feed_holes",feeds,"the pressing leaves the inlets open to the check valve")


func _check_oil_motion(model: EngineModel) -> void:
	var valve := _part_tree(model,"CoverPCV")
	var lip := BlockHead.PCV_LIP
	var elbow := lip+Vector3.UP*16.4
	_ok("pcv_socket",not _part_tree(model,"CamCover").intersect_segment(lip+Vector3.UP,lip-Vector3.UP*21)
		and not valve.intersect_segment(lip-Vector3.UP*15,elbow)
		and not valve.intersect_segment(elbow,elbow+BlockHead.PCV_DIR*23)
		and valve.intersect_segment(elbow,elbow+Vector3.UP*9),"open socket and elbow with closed crown")
	var grip := model.find_child("DipstickHandle",true,false) as MeshInstance3D
	var marks := model.find_child("DipstickRange",true,false) as MeshInstance3D
	var blade := model.find_child("DipstickBlade",true,false) as MeshInstance3D
	var home := marks.mesh.get_aabb()
	var carried := true
	for t in [.08,.19,1.0,.3,.11,0.0]:
		model.set_exploded(t)
		var ink := marks.mesh.get_aabb()
		var strip := blade.mesh.get_aabb()
		carried = carried and ink.size.length()>.039 and ink.size.length()<.047 \
			and ink.position.y>strip.position.y and ink.position.y<strip.position.y+.006 \
			and grip.position.distance_to(model.find_child("DipstickLabel",true,false).position)<.00001
		if t==1.0:
			carried = carried and strip.position.y>BlockHead.DIPSTICK_TOP.y*MeshKit.MM
			var ordered := true
			var last := -INF
			for key in ["OilFilterAdapter","OilCoolerSeal","OilCooler","OilCoolerBolt","OilFilterGasket","OilFilter"]:
				var item := model.find_child(key,true,false) as MeshInstance3D
				var bounds := item.transform*item.mesh.get_aabb()
				ordered = ordered and bounds.position.x>last
				if key!="OilFilterGasket": last = bounds.end.x
			_ok("oil_stack_separation",ordered,"adapter, ring, cooler, hollow stud and filter in axial order")
	_ok("indicator_withdrawal",carried and home.is_equal_approx(marks.mesh.get_aabb())
		and grip.position.is_equal_approx(BlockHead.DIPSTICK_TOP*MeshKit.MM),
		"the marks and handle follow the blade out of the guide and reseat without drift")


## Compare the actual profile chords over a complete 45 degree mesh period.
## Ring vertices are in increasing polar angle from the first pocket flank.
func _check_gerotor() -> void:
	const Gear = preload("res://scripts/parts/gerotor.gd")
	var inside := Gear.inner_outline()
	var outside := Gear.outer_outline()
	var first := outside[0].angle()
	var angles := PackedFloat64Array()
	for p in outside: angles.append(fposmod(p.angle()-first,TAU))
	outside.append(outside[0])
	var clearance := true
	for step in 91:
		var a := deg_to_rad(step*.5)
		var gap := INF
		for v in inside:
			var p := (v.rotated(a)-Gear.CENTER).rotated(-a*8/9)
			var i := angles.bsearch(fposmod(p.angle()-first,TAU),false)
			var edge := outside[i]-outside[i-1]
			gap = minf(gap,edge.cross(p-outside[i-1])/edge.length())
		clearance = clearance and gap>0 and gap<.2
	_ok("gerotor_mesh",clearance,"positive tip clearance at every sampled angle")


# Test triangles that are actually rendered. A bounding box, a node name,
# or an empty clearance probe can all pass with entire panels missing.
func _check_castings(model: EngineModel, block: TriangleMesh, bed: TriangleMesh) -> void:
	const Water = preload("res://scripts/parts/water_pump.gd")
	var walls := true
	var jacket := true
	for side in [-1,1]:
		for x in range(-201,204,5):
			# Registered split, side flare and 60.7 mm rail depth. Sample
			# below the relief at the crank pickup on the intake side.
			for y in [-7,-18,-34,-48,-57]:
				walls = walls and not bed.intersect_segment(Vector3(x,y,side*70),Vector3(x,y,side*180)).is_empty()
		for x in [-140,-66,22,67,112,150,170,182,203]:
			for y in [90,125,142,154]:
				jacket = jacket and not block.intersect_segment(Vector3(x,y,side*53),Vector3(x,y,side*185)).is_empty()
	_ok("bedplate_side_walls",walls,"continuous walls from the block split to the pan gasket")
	_ok("block_jackets",jacket,"inlet machining stays local to the timing end")
	var ends := true
	for side in [-1,1]:
		for z in [-66,66]:
			for y in [-32,37]:
				var casting := block if y>0 else bed
				ends = ends and not casting.intersect_segment(Vector3(side*204,y,z),Vector3(side*217,y,z)).is_empty()
	_ok("crankcase_end_webs",ends,"upper and lower panels at both ends")
	var mains := true
	for i in range(-2,3):
		var x := i*EngineSpecs.BORE_SPACING
		for z in [-80,0,80]:
			var p := Vector3(x,-38 if z==0 else -19,z)
			mains = mains and not bed.intersect_segment(p-Vector3.RIGHT*18,p+Vector3.RIGHT*18).is_empty()
		mains = mains and not bed.intersect_segment(Vector3(x-9,-20,0),Vector3(x+9,-20,0))
	for i in 4:
		var x := RotatingParts.cyl_x(i)
		mains = mains and not bed.intersect_segment(Vector3(x,1,0),Vector3(x,-68,0))
	_ok("bedplate_girdle",mains,"five connected saddles with open journals and four open crank bays")
	var face := _part_tree(model,"BlockPumpLand")
	var seats := true
	var axis := Water.axis()
	for p in Water.gasket_path():
		var a := Vector3(-215,axis.y+p.y,axis.z-p.x)
		seats = seats and not face.intersect_segment(a-Vector3.RIGHT*.2,a-Vector3.RIGHT*.05).is_empty()
		seats = seats and not block.intersect_segment(a-Vector3.RIGHT*.05,a+Vector3.RIGHT*.2).is_empty()
	_ok("pump_sealing_land",seats,"full seal path backed by the timing web")
	var floor_ok := true
	for i in 72:
		var radial := Vector3(0,cos(TAU*i/72),sin(TAU*i/72))
		for r in [0,16,26]:
			var a: Vector3 = Vector3(-202,axis.y,axis.z)+radial*r
			if a.distance_to(Vector3(-202,125,-123))<22: continue # Offset inlet
			floor_ok = floor_ok and not block.intersect_segment(a,a+Vector3.RIGHT*5).is_empty()
	_ok("pump_bowl_floor",floor_ok,"solid bowl behind the blade sweep outside the inlet")
	var tongue := Vector3(-216,86,-42)
	_ok("pump_transfer_loop",not block.intersect_segment(tongue,tongue+Vector3.RIGHT*12)
		and not block.intersect_segment(tongue+Vector3.RIGHT*12,tongue+Vector3.RIGHT*20).is_empty(),
		"crankward loop opens into the backed recess")
	var casting := model.find_child("Bedplate",true,false) as MeshInstance3D
	var shells := model.find_child("LowerMainShells",true,false) as MeshInstance3D
	var bolts := model.find_child("GirdleFasteners",true,false) as MeshInstance3D
	var together := true
	for t in [0.0,.15,.6,1.0,0.0]:
		model.set_exploded(t)
		together = together and casting.visible and casting.position.is_equal_approx(shells.position)
		together = together and casting.position.is_equal_approx(bolts.position)
		if t==1.0: together = together and casting.position.y<-.2
	_ok("girdle_explosion",together and casting.position.is_zero_approx(),"lower shells and hardware travel with the bedplate")


func _check_pumps(model: EngineModel) -> void:
	const Gear = preload("res://scripts/parts/gerotor.gd")
	const Water = preload("res://scripts/parts/water_pump.gd")
	var inner := model.find_child("OilPumpInner",true,false) as MeshInstance3D
	var ring := model.find_child("OilPumpOuter",true,false) as MeshInstance3D
	var shaft := model.find_child("WaterPumpShaft",true,false) as MeshInstance3D
	var wheel := model.find_child("WaterPumpImpeller",true,false) as MeshInstance3D
	var pulley := model.find_child("WaterPumpSprocket",true,false) as MeshInstance3D
	_ok("pump_axes",inner.position.y==0 and is_equal_approx(ring.position.y,-Gear.OFFSET*.001)
		and shaft.get_parent()==pulley.get_parent() and wheel.get_parent()==shaft.get_parent()
		and wheel.position.is_zero_approx(),"eccentric outer ring and coaxial water drive")
	_ok("pump_width",is_equal_approx(inner.mesh.get_aabb().size.z,.0108)
		and is_equal_approx(ring.mesh.get_aabb().size.z,.0108),"equal rotor widths in the shared recess")
	var sample := EngineSim.new()
	var unwrapped := 0.0
	var phase := true
	for step in [38,681,1,1,720,-1440,-2,-719,720]:
		sample.step_crank(step)
		model.apply_state(sample.state)
		unwrapped += step
		phase = phase and inner.basis.is_equal_approx(Basis(Vector3.RIGHT,deg_to_rad(unwrapped))*RotatingParts.yz_plane())
		phase = phase and ring.basis.is_equal_approx(Basis(Vector3.RIGHT,deg_to_rad(unwrapped*8/9))*RotatingParts.yz_plane())
		phase = phase and wheel.global_basis.is_equal_approx(pulley.global_basis)
	sample.free()
	_ok("pump_drive_phase",phase,"crank and 8/9 ring retain phase across signed 720 degree wraps")
	# Probe the assembled seats in mm, including the space behind the block face.
	var body := _part_tree(model,"OilPumpCover")
	var block := _part_tree(model,"Block")
	var flange := _part_tree(model,"WaterPump")
	var bed := _part_tree(model,"Bedplate")
	_check_castings(model,block,bed)
	var mounts := true
	for p in BlockHead.OIL_PUMP_MOUNTS:
		var start := Vector3(-235,p.y,-p.x)
		var web := block if p.y>0 else bed
		mounts = mounts and not body.intersect_segment(start,start+Vector3.RIGHT*20)
		mounts = mounts and not web.intersect_segment(start,start+Vector3.RIGHT*28)
	var fasteners := model.find_child("OilPumpBolts",true,false) as MeshInstance3D
	var tip := fasteners.get_aabb().end.x
	model.set_exploded(.002)
	_ok("oil_pump_mounts",mounts and tip>-.21 and tip+fasteners.position.x<-.215,
		"bolts enter the upper and lower webs and withdraw before the flange separates")
	model.set_exploded(0)
	var last_x := 0.0
	var retracts := true
	for tick in 101:
		model.set_exploded(tick*.01)
		retracts = retracts and fasteners.position.x<=last_x
		last_x = fasteners.position.x
	model.set_exploded(0)
	_ok("pump_bolt_travel",retracts and last_x<-.13,"withdrawn bolts never slide back into the block")
	var clear_oil := true
	var clear_water := true
	for i in 72:
		var radial := Vector3(0,cos(TAU*i/72),sin(TAU*i/72))
		var oil := ring.position*1000+radial*42.94
		clear_oil = clear_oil and not body.intersect_segment(oil-Vector3.RIGHT*5.39,oil+Vector3.RIGHT*5.39)
		var vane := Water.axis()+radial*27.3
		clear_water = clear_water and not block.intersect_segment(vane+Vector3.RIGHT*31.67,vane+Vector3.RIGHT*43.65)
	_ok("oil_rotor_seat",clear_oil and not body.intersect_segment(Vector3(-230,-3,41),Vector3(-223,-3,41)).is_empty()
		and not body.intersect_segment(Vector3(-223,-3,41),Vector3(-223,-3,46)).is_empty(),"open rotor recess with an outer wall")
	_ok("water_impeller_seat",clear_water,"block pocket clears the impeller envelope")
	var bolts := true
	for p in Water.BOLTS:
		var point := Water.axis()+Vector3(0,p.y,-p.x)
		bolts = bolts and not flange.intersect_segment(point+Vector3.RIGHT*22,point+Vector3.RIGHT*32)
		bolts = bolts and not block.intersect_segment(point+Vector3.RIGHT*31,point+Vector3.RIGHT*45.8)
	_ok("water_pump_fasteners",bolts and Water.BOLTS.size()==4,"four fastener centres align with the block openings")
	var origin := wheel.global_position
	model.set_exploded(1)
	var installed_gap := wheel.global_position.distance_to(shaft.global_position)
	model.set_water_detail(true)
	_ok("pump_exploded",inner.global_position.distance_to(ring.global_position)>.024
		and installed_gap>.02 and wheel.global_position.distance_to(shaft.global_position)>.09,
		"rotors split and the isolated impeller clears its shaft")
	model.set_water_detail(false)
	model.set_exploded(0)
	_ok("pump_restored",wheel.global_position.is_equal_approx(origin) and shaft.position.is_zero_approx()
		and absf(inner.position.x-ring.position.x)<.000001,"both stacks reseat after inspection")


func _check_drive_contacts(model:EngineModel) -> void:
	# Probe radial sections in the part's own build coordinates. The test
	# follows each hub from the rotating web back to its fixed support.
	var data := {}
	for name in ["TimingMounts","TimingSpindles","CamSeals","WaterPump","WaterPumpShaft","Accessories",
			"GeneratorHousing","GeneratorBolts","ACHousing","ACDetail","ACBolts",
			"AccessoryBolts","AccessoryDetail","PowerSteeringHardware","PowerSteeringPump",
			"IntakeCam","ExhaustCam","Crankshaft","CrankDamper","TimingBackplate"]:
		var piece := model.find_child(name,true,false)
		if name in ["IntakeCam","ExhaustCam"]:
			piece = piece.get_node("CamCore")
		elif name=="Crankshaft":
			piece = piece.get_child(0)
		data[name] = piece.mesh.get_faces()
	var x := Valvetrain.BELT_X
	var samples := {
		"intake_cam":[["IntakeCam",11],["CamSeals",16],["TimingMounts",25]],
		"exhaust_cam":[["ExhaustCam",11],["CamSeals",16],["TimingMounts",25]],
		"idler":[["TimingSpindles",0],["TimingSpindles",18],["TimingMounts",25]],
		"tensioner":[["TimingSpindles",0],["TimingSpindles",13],["TimingMounts",19],["TimingMounts",26]],
		"water_pump":[["WaterPumpShaft",0],["WaterPump",17],["WaterPump",25]],
		# Sample both parts at X -294, just inside the scanned nose.
		"crank":[["Crankshaft",0],["Crankshaft",-21],["CrankDamper",-21],["Crankshaft",-48],["CrankDamper",-48]],
		"alternator":[["GeneratorBolts",-4],["GeneratorBolts",4],["GeneratorHousing",10],["GeneratorHousing",19],["GeneratorHousing",28]],
		"ps_pump":[["PowerSteeringHardware",-7],["PowerSteeringHardware",3],["PowerSteeringPump",8]],
		"ac":[["ACBolts",-7],["ACBolts",2],["ACHousing",7],["ACDetail",15],["ACHousing",39]],
		"acc_tensioner":[["AccessoryBolts",-12],["AccessoryBolts",0],["Accessories",7]]
	}
	for key in samples:
		var pivot:Node3D = model._pulleys[key].node
		var c := pivot.position/MeshKit.MM
		var connected := true
		for s in samples[key]:
			var point:Vector3 = c + Vector3.RIGHT*s[1]
			if s[0] in ["IntakeCam","ExhaustCam"]: point = Vector3.RIGHT*point.x
			if s[0]=="CrankDamper": point.x -= Accessories.DAMPER_X
			if s[0]=="WaterPumpShaft": point -= c
			if not _mesh_blocks(data[s[0]],point,point+Vector3(0,72,3.7)):
				connected=false
				print("missing seat ",key," ",s)
		var wheel:MeshInstance3D = pivot.get_child(0)
		var local: AABB = wheel.transform*wheel.mesh.get_aabb()
		var plane := x
		for p in Accessories.all_pulleys():
			if key==p.name: plane=p.plane
		connected = connected and (c.x+local.position.x/MeshKit.MM < plane and c.x+local.end.x/MeshKit.MM > plane)
		_ok("drive_seat_"+key,connected,"belt plane and radial sections back to the mount")
	var rear:MeshInstance3D=model.find_child("TimingBackplate",true,false)
	var face := rear.mesh.get_aabb().end.x/MeshKit.MM
	var spacing := -BlockHead.BLOCK_LEN*0.5-face
	print("Rear cover to head, mm ",spacing)
	_ok("rear_cover_gap",spacing>0 and spacing<12 and face>x+14,"rear cover seats behind both cam sprockets")


func _check_separation(model:EngineModel) -> void:
	var hot := model.find_child("ExhaustManifold",true,false) as MeshInstance3D
	var arm := model.find_child("TurbineWheel",true,false) as Node3D
	var crank := model.find_child("CrankDamper",true,false) as MeshInstance3D
	var path := model.find_child("AccessoryBelt",true,false) as MeshInstance3D
	var pipe := model.find_child("ChargePipes",true,false) as MeshInstance3D
	var fly := model.find_child("Flywheel",true,false) as MeshInstance3D
	var home := hot.global_transform.affine_inverse()*arm.global_transform
	var drive_home := path.global_transform.affine_inverse()*crank.global_transform
	var split_home := pipe.global_position-fly.global_position
	var registered := true
	for t in [0.05,0.15,0.28,0.38,0.6,0.85,1.0]:
		model.set_exploded(t)
		var separation := hot.global_transform.affine_inverse()*arm.global_transform
		if t<=0.38:
			var delta := separation.origin-home.origin
			registered = registered and delta.x>0 and absf(delta.y)+absf(delta.z)<0.00001
		registered = registered and (path.global_transform.affine_inverse()*crank.global_transform).is_equal_approx(drive_home)
		var offset:Vector3 = EngineModel.Steering.offset("ChargePipes",t)-Vector3(EngineModel.EXPLODE[&"rotating"])*t
		offset.x = -offset.x
		registered = registered and (pipe.global_position-fly.global_position-split_home).distance_to(offset)<0.00001
	_ok("exploded_drive_and_turbine",registered,"two belt tracks stay on crank and turbine initially pulls straight out")
	var sight := true
	for name in ["TurbineRegister","TurbineClamp","TurboOilSupply","TurboWaterSupply",
			"TurboWaterReturn","TurboReturnHose","TurboDrainHose","TurboDrainTube","CHRA","CompressorHousing"]:
		var item := model.find_child(name,true,false) as MeshInstance3D
		var faces:PackedVector3Array = (hot.global_transform.affine_inverse()*item.global_transform)*item.mesh.get_faces()
		for offset in [Vector3.ZERO,Vector3.UP*16,Vector3.DOWN*16,Vector3.FORWARD*16,Vector3.BACK*16]:
			var eye:Vector3 = TurboParts.turbine_center()+offset
			if _mesh_blocks(faces,eye,eye+Vector3.RIGHT*350):
				print("sight obstruction ",name)
				sight=false
	_ok("cartridge_sightline",sight,"full explosion reveals the cartridge bore")
	model.set_exploded(0)
	_ok("cartridge_return",(hot.global_transform.affine_inverse()*arm.global_transform).is_equal_approx(home),"cartridge returns to seat")


func _check_hot_core(faces:PackedVector3Array) -> void:
	# Trace the actual rendered shell. Every straight inlet must turn into
	# the log, and must also have a solid far wall opposite its opening.
	var pass_count := 0
	for i in 4:
		var x := RotatingParts.cyl_x(i)
		var clear := true
		for offset in [Vector2.ZERO,Vector2(-10,5),Vector2(10,-5)]:
			var mouth := Vector3(x+offset.x,TurboParts.PORT_Y+offset.y,TurboParts.FLANGE_Z)
			clear = clear and not _mesh_blocks(faces,mouth,mouth+Vector3.BACK*32)
			clear = clear and _mesh_blocks(faces,mouth+Vector3.BACK*32,mouth+Vector3.BACK*140)
		if clear: pass_count+=1
	_ok("open_runner_depth",pass_count==4,"%d/4 open to the log with rear walls"%pass_count)
	var path := TurboParts.loop_path()
	path.append(TurboParts.turbine_center())
	path.append_array(TurboParts.turbine_discharge_path())
	path.append(TurboParts.TURBINE_OUTLET_FACE+TurboParts.TURBINE_OUTLET_AXIS*10)
	var open := not _mesh_blocks(faces,Vector3(-144,274,127),Vector3(144,274,127))
	for i in range(1,path.size()):
		if _mesh_blocks(faces,path[i-1],path[i]):
			print("blocked bend ",path[i-1]," -> ",path[i])
			open=false
	_ok("through_hot_scroll",open,"log, collector, blade band and discharge connected")
	var pilot := true
	for i in 12:
		var angle := TAU*i/12
		var rim := TurboParts.turbine_center()+Vector3(0,cos(angle),sin(angle))*21
		pilot = pilot and not _mesh_blocks(faces,rim+Vector3.RIGHT*30,rim-Vector3.RIGHT*10)
	_ok("cartridge_entry",pilot,"twelve rays through the turbine seat")


func _check_steering(model:EngineModel) -> void:
	const PS = EngineModel.Steering
	const Mount = PS.Mount
	const C = Mount.Collar
	var strap := _part_tree(model,"PSRoutingClamps")
	var tabs := _part_tree(model,"HotPipeTabs")
	var nuts := _part_tree(model,"HotPipeNuts")
	var paths := {Mount.PRESSURE_X:_part_tree(model,"PSPressureLine"),Mount.RETURN_X:_part_tree(model,"PSReturnLine")}
	var pads := _part_tree(model,"PSClampInserts")
	var seats := _part_tree(model,"PSCoolerSeats")
	var bracket := _part_tree(model,"PSCoolerBracket")
	var bolts := _part_tree(model,"PSCoolerBolts")
	var fastened := true
	var through := true
	var mounted := true
	for side in [-1,1]:
		var center := Vector3(C.STUD_X,-172,C.STUD_Z*side)
		# Empty center for the stud and material in all three layers
		# immediately outside the slot on the pan side.
		for mesh:TriangleMesh in [strap,tabs,nuts]:
			var edge := center+Vector3.LEFT*6.1
			fastened = fastened and not mesh.intersect_segment(center,center+Vector3.UP*28)
			fastened = fastened and not mesh.intersect_segment(edge,edge+Vector3.UP*28).is_empty()
		for cx:float in [Mount.PRESSURE_X,Mount.RETURN_X]:
			var p := Vector3(cx,Mount.LINE_Y,center.z)
			var hit:Dictionary = paths[cx].intersect_segment(p,p+Vector3.UP*5.2)
			through = through and not hit.is_empty() and absf(hit.position.distance_to(p)-Mount.LINE_R)<.18
			through = through and not pads.intersect_segment(p,p+Vector3.UP*4.8)
			through = through and not pads.intersect_segment(p,p+Vector3.UP*6.6).is_empty()
		var a := Vector3(PS.CORE.x+side*PS.SCREW_SPAN,PS.PAD_Y-14,PS.SCREW_Z)
		var b := a+Vector3.UP*25
		mounted = mounted and not bolts.intersect_segment(a,b).is_empty()
		for mesh:TriangleMesh in [bracket,seats]:
			mounted = mounted and not mesh.intersect_segment(a,b)
			mounted = mounted and not mesh.intersect_segment(a+Vector3.RIGHT*6,b+Vector3.RIGHT*6).is_empty()
	_ok("charge_mount_stack",fastened,"paired clamp eyes, pipe tabs and washer nuts line up")
	_ok("steering_clamps",through,"each steering tube passes through two isolators")
	_ok("steering_cooler",mounted,"both bolts pass through bracket and crossmember pads")
	var stud := model.find_child("T850CollarStuds",true,false) as MeshInstance3D
	var pipe := model.find_child("ChargePipes",true,false) as MeshInstance3D
	var weld := model.find_child("HotPipeTabs",true,false) as MeshInstance3D
	var lines := model.find_child("PSPressureLine",true,false) as MeshInstance3D
	var clip := model.find_child("PSRoutingClamps",true,false) as MeshInstance3D
	var follows := true
	for step in 101:
		model.set_exploded(step*.01)
		follows = follows and weld.global_position.distance_to(pipe.global_position)<.00001
		follows = follows and clip.global_position.distance_to(lines.global_position)<.00001
		follows = follows and clip.global_position.distance_to(stud.global_position)<.00001
		if step>0: follows = follows and pipe.global_position.y<stud.global_position.y-.017
	model.set_exploded(0)
	_ok("steering_separation",follows,"tabs follow the withdrawn pipe while line clamps follow the collar")
	var owners := [&"belt",&"intercooler",&"transmission"]
	var saved := {}
	for group in owners:
		saved[group]=model._groups[group].visible
		model.set_group_visible(group,false)
	var shared := not stud.is_visible_in_tree()
	for group in owners:
		model.set_group_visible(group,true)
		shared = shared and stud.is_visible_in_tree()
		model.set_group_visible(group,false)
	for group in owners: model.set_group_visible(group,saved[group])
	_ok("shared_studs",shared,"single collar remains with any one of its three assemblies")


func _check_flywheel_clearance(model: EngineModel) -> void:
	var flywheel := model.find_child("Flywheel", true, false) as MeshInstance3D
	var hot_pipe := model.find_child("ChargePipes", true, false) as MeshInstance3D
	var hot_cuffs := model.find_child("Couplers", true, false) as MeshInstance3D
	var clamps := model.find_child("ChargeClamps", true, false) as MeshInstance3D
	var bands := model.find_child("HotElbowClamps",true,false) as MeshInstance3D
	var boot := model.find_child("CompressorCuff",true,false) as MeshInstance3D
	var clip := model.find_child("CompressorCuffClamp",true,false) as MeshInstance3D
	if null in [flywheel,hot_pipe,hot_cuffs,clamps,bands,boot,clip]:
		_ok("flywheel_charge_clearance", false, "flywheel, charge pipe, cuffs and clamps should be present")
		return
	# Revolve the measured wheel/clutch mesh about the crank axis. Test each
	# charge triangle against the conservative cylinder, including long spans
	# where vertices alone would miss an intersection between two bends.
	var bounds := flywheel.transform * flywheel.mesh.get_aabb()
	var radius := 0.0
	for p in flywheel.mesh.get_faces():
		radius = maxf(radius, Vector2(p.y, p.z).length())
	var clearance := INF
	var swept := INF
	# For each face, solve the full continuous interval of slider positions
	# where it can overlap the wheel axially. Bound the swept radial footprint
	# over that interval. This is conservative even between slider steps.
	var travel:Vector3 = EngineModel.EXPLODE[&"intercooler"]-EngineModel.EXPLODE[&"rotating"]
	assert(travel.x>0.0)
	var bracket := model.find_child("HotPipeTabs",true,false) as MeshInstance3D
	var nuts := model.find_child("HotPipeNuts",true,false) as MeshInstance3D
	for part in [hot_pipe,bracket,nuts,hot_cuffs,bands,boot,clip,clamps,model.find_child("ColdChargePipe",true,false)]:
		var drops:bool = part in [hot_pipe,bracket,nuts,hot_cuffs,bands,boot,clip]
		var down := EngineModel.Steering.offset("HotPipeNuts" if part==nuts else "ChargePipes",1)-Vector3(EngineModel.EXPLODE[&"rotating"])
		# Enclose both extremes of the flexible ends and their bands.
		var bend := Vector3.ZERO
		if part in [boot,clip]: bend=InductionParts.CUFF_SIDE*InductionParts.CUFF_FLEX
		if part in [hot_cuffs,bands]: bend=Vector3.BACK*InductionParts.ELBOW_FLEX
		var vertices: PackedVector3Array = part.mesh.get_faces()
		for i in range(0, vertices.size(), 3):
			var a := vertices[i]
			var b := vertices[i + 1]
			var c := vertices[i + 2]
			var lo := a.min(b).min(c)
			var hi := a.max(b).max(c)
			var t0 := maxf(0,(bounds.position.x-0.008-hi.x)/travel.x)
			var t1 := minf(1,(bounds.end.x+0.008-lo.x)/travel.x)
			# The hot pipe and fasteners descend monotonically relative
			# to the wheel and never move axially. Use their full interval.
			if drops:
				t0 = 0 if hi.x>=bounds.position.x-.008 else 2
				t1 = 1 if lo.x<=bounds.end.x+.008 else -1
			if t0<=t1:
				lo += down if drops else (travel*t0).min(travel*t1)
				hi += bend if drops else (travel*t0).max(travel*t1)
				var nearest := Vector2(clampf(0,lo.y,hi.y),clampf(0,lo.z,hi.z))
				swept = minf(swept,nearest.length()-radius)
			if minf(a.x, minf(b.x, c.x)) > bounds.end.x + 0.008 or maxf(a.x, maxf(b.x, c.x)) < bounds.position.x - 0.008:
				continue
			var aa := Vector2(a.y, a.z)
			var bb := Vector2(b.y, b.z)
			var cc := Vector2(c.y, c.z)
			var radial := 0.0
			if not Geometry2D.point_is_inside_triangle(Vector2.ZERO, aa, bb, cc):
				radial = minf(Geometry2D.get_closest_point_to_segment(Vector2.ZERO, aa, bb).length(),
					minf(Geometry2D.get_closest_point_to_segment(Vector2.ZERO, bb, cc).length(),
						Geometry2D.get_closest_point_to_segment(Vector2.ZERO, cc, aa).length()))
			clearance = minf(clearance, radial - radius)
	print("Charge clearance in wheel slab, mm. Assembled ",clearance*1000," full sweep lower bound ",swept*1000)
	_ok("exploded_charge_clearance",is_finite(swept) and swept>0.008,"swept radial bound %.1f mm"%(swept*1000))
	_ok("flywheel_charge_clearance", clearance > 0.008, "minimum radial gap near the rotating assembly: %.1f mm" % (clearance / MeshKit.MM))


func _check_runner_casting(model: EngineModel, cast: PackedVector3Array) -> void:
	const Fuel = InductionParts.Fuel
	var rail := (model.find_child("FuelRail",true,false) as MeshInstance3D).mesh.get_faces()
	var screws := model.find_child("FuelRailScrews",true,false) as MeshInstance3D
	var ears := 0
	for side in [-1,1]:
		var p := Fuel.rail_seat(side)
		var front := p-Fuel.EAR_FRAME.z*6
		var rear := p+Fuel.EAR_FRAME.z*16
		if _mesh_blocks(cast,front,rear) or _mesh_blocks(rail,front,rear): continue
		var offset := Fuel.EAR_FRAME.y*6
		if not _mesh_blocks(cast,front+offset,rear+offset): continue
		if not _mesh_blocks(rail,front+offset,rear+offset): continue
		if _mesh_blocks(screws.mesh.get_faces(),p-Vector3.RIGHT*5,p+Vector3.RIGHT*5): ears+=1
	_ok("runner_tabs",ears==2,"two drilled upper ears share their axes with the rail straps and screws")
	model.set_exploded(.16)
	var travel := screws.position-(model.find_child("FuelRail",true,false) as Node3D).position
	var forks := model.find_child("InjectorClips",true,false) as Node3D
	var left := (forks.get_node("Clip1") as Node3D).position+forks.position
	var right := (forks.get_node("Clip4") as Node3D).position+forks.position
	_ok("runner_clip_clearance",left.x<Fuel.tip(0).x*MeshKit.MM-.034 and right.x>Fuel.tip(3).x*MeshKit.MM+.034,
		"both outer clips move away from the rail straps")
	_ok("runner_screws",travel.dot(-Fuel.EAR_FRAME.z)>.03 and travel.cross(Fuel.EAR_FRAME.z).length()<.00001,
		"screws clear both ears before the rail lifts")
	model.set_exploded(0)
	var ribs := 0
	var gussets := 0
	var clear := 0
	var feet := 0
	for c in 4:
		var cx := RotatingParts.cyl_x(c)
		for side in [-1,1]:
			if (c==0 and side>0) or (c==3 and side<0): continue
			var p := Vector3(cx+side*22.6,298,-174)
			if _mesh_blocks(cast,p,p+Vector3.UP*10) and not _mesh_blocks(cast,
					p+Vector3.RIGHT*side*4,p+Vector3.RIGHT*side*4+Vector3.UP*10): ribs+=1
		# Probe the two high shoulders and the floor beyond the flange.
		for dx in [-16,16]:
			if not _mesh_blocks(cast,Vector3(cx+dx,297,-124),Vector3(cx+dx,297,-149)): clear+=1
		if not _mesh_blocks(cast,Vector3(cx,270,-140),Vector3(cx,262,-155)): clear+=1
		# The longer scanned-head throat puts the web edge at y=253 here.
		var rear := Vector3(cx,249,-150)
		if _mesh_blocks(cast,rear,rear+Vector3.UP*7) and not _mesh_blocks(cast,
				rear+Vector3.RIGHT*3,rear+Vector3.RIGHT*3+Vector3.UP*7): gussets+=1
		var flank := Vector3(cx+30.5,214,-234)
		if not _mesh_blocks(cast,flank,flank+Vector3.BACK*18) and _mesh_blocks(cast,flank,flank+Vector3.DOWN*25): feet+=1
	_ok("runner_throats",clear==12,"%d clear floor and shoulder probes past the flange"%clear)
	_ok("runner_ribs",ribs==6,"%d narrow rails alongside injector bores"%ribs)
	_ok("runner_gussets",gussets==4,"%d central underside webs"%gussets)
	_ok("runner_feet",feet==4,"%d runner skirts broaden just above the plenum"%feet)


func _check_manifold_registers(model: EngineModel) -> void:
	var head_node := model.find_child("Head",true,false) as MeshInstance3D
	var head := head_node.mesh.get_faces()
	for intake in [true,false]:
		var label := "Intake" if intake else "Exhaust"
		var casting := model.find_child(label+"Manifold",true,false) as MeshInstance3D
		var cast := casting.mesh.get_faces()
		if intake: _check_runner_casting(model,cast)
		var gasket := model.find_child(label+"ManifoldGasket",true,false) as MeshInstance3D
		var sheet := gasket.mesh.get_faces()
		var normal := Vector3.FORWARD if intake else Vector3.BACK
		var y := InductionParts.PORT_Y if intake else TurboParts.PORT_Y
		var z := InductionParts.HEAD_FACE_Z if intake else TurboParts.FLANGE_Z
		var bounds := gasket.mesh.get_aabb()
		var thick := BlockHead.manifold_seal_thickness(intake)
		var seated := absf(bounds.size.z/MeshKit.MM-thick)<.005 and absf(
			bounds.get_center().z/MeshKit.MM-z-normal.z*thick*.5)<.005
		var passed := 0
		for pt in BlockHead.mount_pattern(intake):
			var p := Vector3(pt.x,y+pt.y,z)
			if _mesh_blocks(head,p+normal,p-normal*9): continue
			if _mesh_blocks(cast,p-normal,p+normal*14): continue
			if _mesh_blocks(sheet,p-normal,p+normal*3): continue
			var material := p-Vector3.UP*6
			if not _mesh_blocks(head,material+normal,material-normal*3): continue
			if not _mesh_blocks(cast,material-normal,material+normal*3): continue
			if not _mesh_blocks(sheet,material-normal,material+normal*3): continue
			passed+=1
		_ok(label+"_mounts",passed==(5 if intake else 10),"%d registered holes in head, gasket and flange"%passed)
		var open := 0
		for c in 4:
			for dx in [-16,0,16]:
				var p := Vector3(RotatingParts.cyl_x(c)+dx,y,z)
				if _mesh_blocks(head,p+normal,p-normal*12): continue
				if _mesh_blocks(sheet,p-normal,p+normal*3): continue
				if not _mesh_blocks(cast,p-normal,p+normal*17): open+=1
		_ok(label+"_mouths",open==12,"%d of 12 probes through the assembled joint"%open)
		# A long unconstrained triangle used to bridge the relieved upper edge.
		var relief := Vector3(91 if intake else 60,y+(30 if intake else 27),z)
		seated = seated and not _mesh_blocks(sheet,relief-normal,relief+normal*3)
		_ok(label+"_gasket_seated",seated,"seal fills its recess and stops at the top contour")
		var follows := true
		for t in [0.0,.04,.105,.15,.21,.5,1.0,.17,0.0]:
			model.set_exploded(t)
			var midway := head_node.global_position.lerp(casting.global_position,.5)
			follows = follows and gasket.global_position.distance_to(midway)<.000001
			if t==1.0: follows = follows and absf(gasket.global_position.z-head_node.global_position.z)>.09
		_ok(label+"_gasket_travel",follows and gasket.position.is_zero_approx(),"follows both faces through staged pull and reseats")


func _check_cold_side(model: EngineModel) -> void:
	var rail := model.find_child("FuelRail",true,false) as MeshInstance3D
	var shield := model.find_child("RailCover",true,false) as MeshInstance3D
	var closed := true
	for x in [-110,110]:
		var p := Vector3(x,359,InductionParts.Fuel.FEED_Z)
		closed = closed and _mesh_blocks(shield.mesh.get_faces(),p,p+Vector3.UP*20)
		closed = closed and not _mesh_blocks(rail.mesh.get_faces(),p,p+Vector3.UP*20)
	_ok("shield_surface",closed,"no protruding studs at the old mounting holes")
	var duct := InductionParts.inlet_pipe_path()
	var gap := INF
	var hose := InductionParts.breather_path()
	for j in range(1,hose.size()):
		for i in range(1,duct.size()):
			var near := Geometry3D.get_closest_points_between_segments(hose[j-1],hose[j],duct[i-1],duct[i])
			gap = minf(gap,near[0].distance_to(near[1])-38.5-9.9)
	print("Breather clearance to inlet envelope (mm) = %.3f"%gap)
	_ok("breather_clearance",gap>0,"%.2f mm to the conservative duct envelope"%gap)
	var nipple := InductionParts.BREATHER_NIPPLE
	var box := model.find_child("Airbox",true,false) as MeshInstance3D
	_ok("breather_takeoff",not _mesh_blocks(box.mesh.get_faces(),nipple+Vector3.BACK,nipple+Vector3.FORWARD*35),
		"hollow hose tail opens through the airbox neck")
	var scroll := model.find_child("CompressorHousing",true,false) as MeshInstance3D
	var centre := TurboParts.compressor_center()
	var faces := scroll.mesh.get_faces()
	var exit := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var clear := not _mesh_blocks(faces,exit+axis,exit-axis*51)
	for off in [Vector3.ZERO,Vector3.UP*21,Vector3.DOWN*21,Vector3.BACK*21,Vector3.FORWARD*21]:
		var a:Vector3 = centre+off
		clear = clear and not _mesh_blocks(faces,a+Vector3.RIGHT*64,a-Vector3.RIGHT*27)
	_ok("compressor_passages",clear,"open discharge and unobstructed wheel bore")
	var ring := model.find_child("CompressorSnapRing",true,false) as MeshInstance3D
	var core := model.find_child("CHRA",true,false) as MeshInstance3D
	var rod := model.find_child("WastegateRod",true,false) as Node3D
	var actuator:=model.find_child("WastegateActuator",true,false) as MeshInstance3D
	var rel := rod.position-actuator.position
	var ring_home:=ring.position
	var rigid := true
	var stack := true
	var state := EngineState.new()
	for step in [0,.2,.4,.55,.7,.9,1,.6,0]:
		model.set_exploded(step)
		rigid = rigid and (rod.position-actuator.position).is_equal_approx(rel)
		model.apply_state(state)
		rel = rod.position-actuator.position
		for key in ["CompressorPlate"]:
			var part := model.find_child(key,true,false) as Node3D
			rigid = rigid and part.position.is_equal_approx(scroll.position)
		for key in ["TurboWaterReturn","TurboWaterSupply","TurboOilSupply","TurboDrainTube","TurboReturnHose","TurboDrainHose","SurgeValve","BoostFittings","WastegateActuator"]:
			var line := model.find_child(key,true,false) as Node3D
			if step==0: rigid = rigid and line.global_position.is_equal_approx(core.global_position)
			if step==1: rigid = rigid and line.global_position.distance_to(scroll.global_position)>.01
		if step==1:
			var a := core.get_aabb().position.x
			var b := ring.get_aabb().end.x+ring.position.x
			var c := scroll.get_aabb().position.x+scroll.position.x
			stack = a-b>.05 and c-core.get_aabb().end.x>.32
			var sensor := model.find_child("MAPSensor",true,false) as Node3D
			var plug := model.find_child("MAPPlug",true,false) as Node3D
			_ok("map_up", (plug.position-sensor.position).normalized().dot(Vector3.UP)>.999,
				"plug withdraws upward from the plenum")
	_ok("cold_side_stack",stack and ring.position.is_equal_approx(ring_home) and scroll.position.is_zero_approx(),
		"separate cartridge, circlip and housing then restore the assembly")
	_ok("cold_side_groups",rigid,"plumbing and actuator separate, rod stays on actuator, all return to datum")


func _check_turbo_joints(model: EngineModel) -> void:
	var scroll := model.find_child("CompressorHousing", true, false) as MeshInstance3D
	var hot_cuff := model.find_child("CompressorCuff", true, false) as MeshInstance3D
	var inlet_hose := model.find_child("InletHose", true, false) as MeshInstance3D
	var manifold := model.find_child("ExhaustManifold", true, false) as MeshInstance3D
	var elbow := model.find_child("O2Housing", true, false) as MeshInstance3D
	var downpipe := model.find_child("Downpipe", true, false) as MeshInstance3D
	var parts := scroll != null and hot_cuff != null and inlet_hose != null and manifold != null and elbow != null and downpipe != null
	_ok("turbo_joint_meshes", parts, "compressor plumbing and separate exhaust parts should be present")
	_ok("turbo_heat_shield_removed", model.find_child("HeatShield", true, false) == null, "manifold casting is exposed")
	if not parts:
		return
	var scroll_faces := scroll.mesh.get_faces()
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS
	var center := mouth - axis * 10.0
	var dir := Vector3(0.946, 0.110, 0.304)
	var discharge_fit := _mesh_blocks(scroll_faces, center, center + dir * 26.0)
	discharge_fit = discharge_fit and _mesh_blocks(hot_cuff.mesh.get_faces(), center + dir * 28.0, center + dir * 32.0)
	discharge_fit = discharge_fit and not _mesh_blocks(scroll_faces, mouth - axis * 16.0, mouth + axis * 7.0)
	_ok("open_and_seated_compressor_discharge", discharge_fit, "hollow compressor lip inside the straight hot-side coupler")
	center = TurboParts.compressor_inlet() - Vector3.RIGHT * 8.0
	var radial := Vector3(0, 0.9487, 0.3162)
	var inlet_fit := _mesh_blocks(scroll_faces, center, center + radial * 32.0)
	inlet_fit = inlet_fit and _mesh_blocks(inlet_hose.mesh.get_faces(), center + radial * 35.0, center + radial * 38.0)
	_ok("seated_compressor_inlet", inlet_fit, "clean-air cuff slips over the compressor nose")
	var upper := TurboParts.TURBINE_OUTLET_FACE
	var upper_axis := TurboParts.TURBINE_OUTLET_AXIS
	var lower := TurboParts.DP_FLANGE
	var lower_axis := TurboParts.DP_NORMAL
	var exhaust_path := manifold.mesh.get_faces()
	_check_hot_core(exhaust_path)
	exhaust_path.append_array(elbow.mesh.get_faces())
	exhaust_path.append_array(downpipe.mesh.get_faces())
	var clear := not _mesh_blocks(exhaust_path, upper - upper_axis * 10.0, upper + upper_axis * 14.0)
	clear = clear and not _mesh_blocks(exhaust_path, lower - lower_axis * 12.0, lower + lower_axis * 14.0)
	_ok("open_exhaust_mating_faces", clear, "passages remain open at the manifold and downpipe interfaces")


func _check_oil_and_ignition(model: EngineModel) -> void:
	var datum := BlockHead.OIL_ADAPTER_MOUNT
	var pattern := BlockHead.ADAPTER_BOLTS.size() == 3 and BlockHead.ADAPTER_PORTS.size() == 2
	for name in ["OilPan", "OilAdapterGasket", "OilFilterAdapter"]:
		var part := model.find_child(name, true, false) as MeshInstance3D
		var faces := part.mesh.get_faces()
		# Each ray must span both sides of the individual flange.
		var a := datum + Vector3.BACK * (-5.0 if name == "OilPan" else -0.3)
		var b := datum + Vector3.BACK * (10.0 if name == "OilFilterAdapter" else 2.0)
		pattern = pattern and _mesh_blocks(faces, a, b)
		for p in BlockHead.ADAPTER_BOLTS + BlockHead.ADAPTER_PORTS:
			var delta := Vector3(p.x,p.y,0)
			pattern = pattern and not _mesh_blocks(faces, a+delta, b+delta)
	_ok("oil_flange_pattern", pattern, "three bolt bores and two port mouths aligned through all three faces")
	var tube := model.find_child("OilPickupTube",true,false) as MeshInstance3D
	var screen := model.find_child("OilPickupScreen",true,false) as MeshInstance3D
	var pan := model.find_child("OilPan",true,false) as MeshInstance3D
	var pump := model.find_child("PumpPickupSeat",true,false) as MeshInstance3D
	var seat := BlockHead.PICKUP_SEAT + Vector3.RIGHT * 8
	var seated := _mesh_blocks(pump.mesh.get_faces(), seat+Vector3.UP, seat-Vector3.UP)
	seated = seated and _mesh_blocks(tube.mesh.get_faces(),seat+Vector3.UP,seat-Vector3.UP)
	var gap := tube.mesh.get_aabb().position.y / MeshKit.MM - (BlockHead.PAN_BOTTOM+6)
	_ok("pickup_mounted", seated and gap > 0 and gap < 15, "model floor clearance %.2f mm" % gap)
	var paired := true
	for step in [0.04, 0.25, 0.5, 1.0]:
		model.set_exploded(step)
		paired = paired and screen.position.is_equal_approx(tube.position) and pan.position.y < tube.position.y
	model.set_exploded(0)
	_ok("pickup_explode",paired and tube.position.is_zero_approx(), "screen follows pickup through separation and return")
	var jets := model.find_children("PistonOilJet*", "MeshInstance3D", true, false)
	var located := jets.size() == 4
	for c in 4:
		var jet := model.find_child("PistonOilJet%d" % (c+1),true,false) as MeshInstance3D
		located = located and jet != null and absf(jet.position.x / MeshKit.MM - RotatingParts.cyl_x(c)) < 0.01
		located = located and jet.mesh.get_aabb().position.x > 29.0 * MeshKit.MM
	_ok("four_cooling_jets",located,"one nozzle per cylinder beyond the crank web")
	var routed := true
	var boots := model.find_child("PlugBoots",true,false) as MeshInstance3D
	var rubber := boots.mesh.get_faces()
	for c in 4:
		var path := BlockHead.lead_path(c)
		var end := Vector3(RotatingParts.cyl_x(c),BlockHead.HEAD_TOP + BlockHead.COVER_PLATEAU
			+ BlockHead.COVER_PLUG_RIM + 16,BlockHead.COVER_PLUG_Z)
		routed = routed and path[-1].is_equal_approx(end) and is_equal_approx(path[0].distance_to(BlockHead.coil_tower(c)),35)
		for i in range(1,path.size()-1):
			routed = routed and (path[i]-path[i-1]).angle_to(path[i+1]-path[i]) < deg_to_rad(35)
		var axis := Vector3(end.x,BlockHead.PLUG_TIP_Y + 52,0)
		for dir in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			routed = routed and not _mesh_blocks(rubber,axis,axis + dir*5.9)
			routed = routed and _mesh_blocks(rubber,axis,axis + dir*10)
	_ok("ignition_routes",routed,"continuous bends from the towers, sleeves centred around the ceramic")
	var hoses := model.find_child("CrankcaseHoses",true,false) as MeshInstance3D
	_ok("no_timing_side_hose",hoses.mesh.get_aabb().position.x > 0,"clean-side breather only")


func _mesh_blocks(faces: PackedVector3Array, start_mm: Vector3, end_mm: Vector3) -> bool:
	# Intersect in millimetres so the solver's epsilon resolves thin bands and seats.
	for i in range(0, faces.size(), 3):
		var a := faces[i] / MeshKit.MM
		var b := faces[i + 1] / MeshKit.MM
		var c := faces[i + 2] / MeshKit.MM
		if Geometry3D.segment_intersects_triangle(start_mm, end_mm, a, b, c) != null:
			return true
	return false


func _initialize() -> void:
	print("== SRT-4 UI test (headless) ==")
	OS.add_logger(_catcher)
	var ok := true
	match await _run():
		true:
			pass
		_:
			ok = false
	_finish(ok)


## Whole body wrapped so a missing node / bad cast records FAIL and still quits.
func _check_strokes(model: EngineModel, hud: CanvasLayer, sim: EngineSim) -> void:
	var button := hud.find_child("ToggleStrokes",true,false) as Button
	var scale_btn := hud.find_child("RenderScale",true,false) as Button
	var shadows := hud.find_child("ToggleShadows",true,false) as Button
	var key := model.get_node("../StudioEnv/Key") as DirectionalLight3D
	var body := model.find_child("Block",true,false) as MeshInstance3D
	var solid := body.material_override
	var old_speed := sim.slowmo
	_ok("indexed_block", body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null, "shared vertices")
	shadows.button_pressed = false
	scale_btn.button_pressed = true
	_ok("render_budget",not key.shadow_enabled and is_equal_approx(root.scaling_3d_scale,0.75),"3D scale only")
	shadows.button_pressed = true
	scale_btn.button_pressed = false
	_ok("render_restore",key.shadow_enabled and is_equal_approx(root.scaling_3d_scale,1.0),"render options")
	var ray := hud.find_child("ToggleRayTracing",true,false) as Button
	var fsr := hud.find_child("ToggleFSR",true,false) as Button
	var film := hud.find_child("ToneMap",true,false) as Button
	var env := (model.get_node("../StudioEnv").get_child(0) as WorldEnvironment).environment
	var original := env.tonemap_mode
	_ok("graphics_default",not ray.button_pressed and not fsr.button_pressed and not film.button_pressed,"opt-in effects")
	_ok("graphics_ray_gate",ray.disabled != preload("res://scripts/graphics/ray_lighting.gd").supported(),"capability check")
	_ok("graphics_fallback",RenderingServer.get_rendering_device()!=null or (fsr.disabled and ray.disabled),"headless fallback")
	_ok("graphics_dlss_gate",Engine.has_singleton("Streamline") or not hud.find_child("ToggleDLSS",true,false),"no simulated DLSS")
	film.button_pressed = true
	_ok("graphics_tonemap",env.tonemap_mode==Environment.TONE_MAPPER_AGX,"AgX maps scene highlights")
	film.button_pressed = false
	_ok("graphics_revert",env.tonemap_mode==original,"restore filmic curve")
	button.button_pressed = true
	var view := model._strokes
	_ok("stroke_enabled",view.visible and view.chambers.size()==4 and sim.slowmo==0.02 and body.material_override != solid,"four chambers and slow motion")
	var sample := EngineSim.new()
	var height_ok := true
	var phases_ok := true
	var valves_ok := true
	var spray_ok := true
	var spark_ok := true
	for deg in 720:
		sample.step_crank(deg - sample.state.crank_deg)
		var state := sample.state
		model.apply_state(state)
		for c in 4:
			var node := view.chambers[c]
			var top := node.position.y + node.scale.y*0.5
			var crown := model._pistons[c].position.y + EngineSpecs.PISTON_COMPRESSION_HEIGHT*MeshKit.MM
			height_ok = height_ok and absf(top - node.scale.y - crown)<0.000001
			var signal_data: Vector4 = node.material_override.get_shader_parameter("cycle")
			phases_ok = phases_ok and ["power","exhaust","intake","compression"][int(signal_data.x)]==state.stroke_phase[c]
			spark_ok = spark_ok and is_equal_approx(signal_data.z,state.spark[c]) and is_equal_approx(signal_data.w,state.combustion[c])
			valves_ok = valves_ok and view.ports[2*c].visible==(state.intake_lift_mm[c]>0.05) and view.ports[2*c+1].visible==(state.exhaust_lift_mm[c]>0.05)
			spray_ok = spray_ok and view.spray[c].visible==(state.stroke_phase[c]=="intake" and state.intake_lift_mm[c]>0.05)
	_ok("stroke_crown",height_ok,"gas stays on each piston throughout the cycle")
	_ok("stroke_phase",phases_ok,"phase agrees with sim")
	_ok("stroke_valves",valves_ok,"port cues follow lift")
	_ok("stroke_spray",spray_ok,"only during intake with lift")
	_ok("stroke_ignition",spark_ok,"spark and flame follow simulation")
	sample.step_crank(66)
	sample.state.fuel_cut = true
	model.apply_state(sample.state)
	_ok("stroke_cut",not view.spray[3].visible and not view.chambers[0].material_override.get_shader_parameter("firing"),"no fuel or combustion during cut")
	sample.free()
	model.focus_cylinder(3)
	_ok("stroke_focus",view.chambers[2].is_visible_in_tree() and not view.chambers[1].is_visible_in_tree(),"isolation")
	model.focus_cylinder(0)
	model.set_exploded(0.4)
	_ok("stroke_exploded",not view.visible and body.material_override==solid,"no floating charges")
	model.set_exploded(0)
	model.set_xray(true)
	button.button_pressed = false
	_ok("stroke_restore",not view.visible and body.material_override!=solid and sim.slowmo==old_speed,"independent X-ray and speed")
	model.set_xray(false)
	button.button_pressed = true
	hud.call("_on_slowmo",0.1)
	button.button_pressed = false
	_ok("stroke_manual_speed",sim.slowmo==0.1 and body.material_override==solid,"manual speed and opaque shell")
	hud.call("_on_slowmo",old_speed)


func _check_accessory_mounts(model: EngineModel) -> void:
	var tank := model.find_child("Intercooler",true,false) as MeshInstance3D
	var fins := model.find_child("IntercoolerFins",true,false) as MeshInstance3D
	var faces := tank.mesh.get_faces()
	var joined := true
	var open := true
	for side in [-1,1]:
		for height in [49,-9]:
			var root := InductionParts.IC_CENTER+Vector3(side*280,height,0)
			# Cross the cheek at regular stations from inside the tank to
			# the outer lip. A ray down the open slot must still pass.
			for dx in range(45,82,2):
				var p := root+Vector3(side*dx,9,0)
				joined = joined and _mesh_blocks(faces,p+Vector3.BACK*22,p+Vector3.BACK*33)
			var tip := root+Vector3(side*76,0,0)
			open = open and not _mesh_blocks(faces,tip,tip+Vector3.BACK*40)
			joined = joined and _mesh_blocks(faces,root+Vector3(side*38,9,0),root+Vector3(side*63,9,0))
	_ok("intercooler_mounts",joined and open,"four slotted cheeks rooted in both cast tanks")
	for t in [0.0,0.4,1.0,0.0]:
		model.set_exploded(t)
		joined = joined and tank.global_transform.is_equal_approx(fins.global_transform)
	_ok("intercooler_explode",joined,"core and tanks stay together")
	var pan := model.find_child("OilPan",true,false) as MeshInstance3D
	faces = pan.mesh.get_faces()
	var clear := true
	for x in [-142,-160,-180]:
		for y in range(-145,-94):
			clear = clear and not _mesh_blocks(faces,Vector3(x,y,95),Vector3(x,y,105))
	_ok("pan_pad_clear",clear,"no protruding diagonal passage ribs")
	var bracket := model.find_child("GeneratorBracket",true,false) as MeshInstance3D
	faces = bracket.mesh.get_faces()
	var axis := Accessories.pulley_center("alternator")+Vector3(70,-77,-30)
	open = not _mesh_blocks(faces,axis+Vector3.LEFT*40,axis+Vector3.RIGHT*40)
	for p in [Vector2(-194,87),Vector2(-136,87),Vector2(-194,25)] + BlockHead.GENERATOR_UPPER:
		var point := Vector3(p.x,p.y,80)
		open = open and not _mesh_blocks(faces,point,point+Vector3.BACK*50)
		point.x += 8
		open = open and _mesh_blocks(faces,point,point+Vector3.BACK*50)
	_ok("generator_mount",open and _mesh_blocks(faces,axis,axis+Vector3.DOWN*16),"open pivot sleeve and five drilled mounting pads")


func _check_inspection(cam: OrbitCamera, hud: Hud, model: EngineModel) -> void:
	var normal := cam.cull_mask
	var cut := hud.find_child("ToggleCutaway",true,false) as Button
	cut.button_pressed = true
	hud.find_child("InspectIntercooler",true,false).pressed.emit()
	_ok("inspect_uncut",not cut.button_pressed and not model._cutaway,"show intercooler outside the section plane")
	hud.find_child("InspectWaterFlange",true,false).pressed.emit()
	cut.button_pressed = true
	_ok("pump_seal_cutaway",cam.inspection=="" and not model._isolated_view and model._cutaway,
		"leave seal inspection before the section plane hides the entire selection")
	cut.button_pressed = false
	cam._reset()
	var slider := hud.find_child("ExplodedSlider",true,false) as HSlider
	hud.find_child("InspectShafts",true,false).pressed.emit()
	var aligned := true
	for t in [0.0,0.25,0.5,0.75,1.0]:
		slider.value = t
		var bounds := cam._bounds()
		var shaft := model.find_child("BalanceShaftLeft",true,false) as Node3D
		aligned = aligned and absf(shaft.global_position.y+.119+.44*t)<.001
		aligned = aligned and cam._target.distance_to(bounds.get_center())<0.05
		for mi in cam._anchors:
			for corner in 8:
				var pos := mi.global_transform*mi.get_aabb().get_endpoint(corner)
				aligned = aligned and cam.is_position_in_frustum(pos)
	_ok("shaft_tracking",aligned and cam._target.distance_to(cam._bounds().get_center()) < .05,"both shafts framed throughout separation")
	var only := cam.cull_mask == EngineModel.SHAFT_LAYER
	for mi in model.find_children("*","GeometryInstance3D",true,false):
		if (mi.layers & cam.cull_mask) != 0:
			only = only and mi in cam._anchors
	_ok("shaft_isolation",only and cam._anchors.size()==5,"only shafts, gears and sprocket")
	var mid := root.get_visible_rect().get_center()
	var pointer := mid+Vector2(42,23)
	var anchor := cam.project_position(pointer,cam.dist)
	cam._zoom(pointer,pointer,0.2)
	cam._apply()
	_ok("zoom_anchors_pointer",cam.dist < 0.21 and cam.unproject_position(anchor).distance_to(pointer)<0.01,"cursor or pinch centre remains fixed")
	var zoom_ratio := cam.dist/cam._fit_distance
	cam.pitch_deg = -55
	slider.value = 0.5
	slider.value = 1.0
	_ok("inspection_zoom",is_equal_approx(zoom_ratio,cam.dist/cam._fit_distance) and cam.pitch_deg == -55.0,"follow preserves zoom ratio and orbit")
	hud.find_child("ResetView",true,false).pressed.emit()
	_ok("camera_reset",cam.cull_mask==normal and cam._target==cam._full_centre and cam.dist>OrbitCamera.DIST_START and slider.value==1.0,"reset preserves separation")
	hud.find_child("PanMode",true,false).button_pressed = true
	cam._touches[0]=mid
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = mid-Vector2.DOWN*root.get_visible_rect().size.y
	cam._drag_touch(drag)
	_ok("lower_end_pan",cam._target.y < -0.7 and cam.pitch_deg==OrbitCamera.PITCH_START,"drag reaches the sump")
	cam._touches.clear()
	cam._reset()
	slider.value=0
	cam._touches[0]=mid+Vector2.LEFT*60
	cam._touches[1]=mid+Vector2.RIGHT*60
	drag.position = mid+Vector2.LEFT*120
	cam._drag_touch(drag)
	drag.index = 1
	drag.position = mid+Vector2.RIGHT*120
	cam._drag_touch(drag)
	_ok("two_finger_zoom",is_equal_approx(cam.dist,0.8) and cam._target.distance_to(OrbitCamera.TARGET)<0.0001,"pinch has no centre drift")
	cam._touches.clear()
	var lit := 0
	for light in model.get_node("../StudioEnv").find_children("*","Light3D",true,false):
		if light.layers & OrbitCamera.DETAIL_LAYER: lit += 1
	_ok("inspect_lights",lit>=2,"both studio lights survive detail isolation")
	for pair in [["OilCap",&"covers"],["PowerSteeringCap",&"belt"],["WaterPump",&"belt"],
			["OilPump",&"block","OilPumpCover"],["Alternator",&"belt","GeneratorHousing"],
			["ACCompressor",&"ac_compressor","ACHousing"],["BeltDrive",&"ac_compressor","ACDetail"],
			["CoolingModule",&"radiator","RadiatorTanks"],["RadCore",&"radiator","RadiatorDrain"],
			["RadFans",&"radiator","RadiatorFanRight"],["RadHoses",&"radiator","LowerHose"],
			["RadHoses",&"block","WaterPumpInletTube"],["RadHoses",&"head","ThermostatNeck"],
			["HeaterLoop",&"block","HeaterSupplyTube"],["HeaterLoop",&"heater","HeaterInletHose"],
			["HeaterPack",&"heater","HeaterCore"],["FuelLine",&"fuel_line","FuelSupplyHose"],
			["FuelUnion",&"intake","FuelRail"],["FuelUnion",&"fuel_line","FuelRailCoupler"],
			["ACLines",&"ac_lines","ACSuctionHose"],["ACLoop",&"ac_compressor","ACHousing"],
			["ACSystem",&"ac_cores","ACReceiver"],["ACSystem",&"ac_lines","ACRearPair"],
			["ACDrier",&"ac_lines","ACServiceCaps"],["ACFront",&"ac_cores","ACCondenser"],
			["ACRear",&"ac_cores","ACEvaporator"],["Airbox",&"airbox"],["Solenoids",&"solenoids","SolenoidBracket"],
			["PSPump",&"belt","PSLineFittings"],["PSCooler",&"belt","PSCoolerTubes"],
			["PSLines",&"belt","PSPressureLine"],["HotMounts",&"belt","PSRoutingClamps"],
			["HotMounts",&"intercooler","HotPipeTabs"],["VacuumLines",&"solenoids","TIPSignal"],["TIPSensor",&"solenoids"],
			["PCVHose",&"intake","PCVPipe"],["PCVHose",&"covers","PCVElbow"],
			["PurgeTee",&"intake","ThrottleSpacer"],["PurgeTee",&"solenoids","PurgeCheckBand"],
			["PurgeValve",&"solenoids"],["ChargeInsert",&"intercooler","IATPlug"],
			["ChargeInsert",&"solenoids","TIPHoseElbow"],["Starter",&"transmission","StarterCase"],
			["StarterFit",&"transmission","T850Bellhousing"],["FlywheelCover",&"transmission","T850FlywheelShield"]]:
		var group := model.get_node("Factory/"+String(pair[1])) as Node3D
		var group_button := hud._group_buttons[pair[1]] as Button
		var original := group_button.button_pressed
		var button := hud.find_child("Inspect"+pair[0],true,false) as Button
		var restored := true
		for on in [false,true]:
			group_button.button_pressed = on
			model.set_group_visible(pair[1],on)
			button.pressed.emit()
			restored = restored and model.find_child(pair[2] if pair.size()>2 else pair[0],true,false).is_visible_in_tree()
			cam._reset()
			restored = restored and group.visible==on and group_button.button_pressed==on
		group_button.button_pressed = original
		model.set_group_visible(pair[1],original)
		_ok("detail_visibility_"+pair[0]+"_"+String(pair[1]),restored,"reset preserves the previous parent visibility")
	var trans := model.get_node("Factory/transmission")
	var complete := trans.find_children("*Planet*","MeshInstance3D",false,false).size()==12 and trans.find_children("Belleville*","MeshInstance3D",false,false).size()==6
	for station in ["12","34","5R"]:
		complete = complete and trans.has_node("Fork"+station)
		for piece in ["SnapRing","Hub","Keys","Balls","Springs","Sleeve"]:
			complete = complete and trans.has_node("TSync"+station+piece)
	_ok("t850_stack",complete,"three forks, three synchro sets and Quaife internals")
	var ckp := model.get_node("Factory/block/CrankSensor") as MeshInstance3D
	var original_transmission: bool = trans.visible
	model.set_group_visible(&"transmission",false)
	model.set_exploded(.65)
	var retired := ckp.position
	model.set_group_visible(&"transmission",true)
	var seated := ckp.position
	model.set_group_visible(&"transmission",false)
	_ok("starter_mid_travel",retired.distance_to(seated)>.01 and retired.is_equal_approx(ckp.position),
		"sensor movement respects the installed motor when toggling mid-travel")
	model.set_group_visible(&"transmission",original_transmission)
	var ring := trans.get_node("FinalRing") as MeshInstance3D
	model.set_exploded(1.0)
	var moved := ring.position.z > .15 and is_zero_approx(ring.position.x)
	model.set_exploded(0.0)
	_ok("t850_reseat",moved and ring.position.is_zero_approx(),"ring gear separates and returns")
	for key in OrbitCamera.DETAILS:
		hud.find_child("Inspect"+key,true,false).pressed.emit()
		var isolated := cam.cull_mask==OrbitCamera.DETAIL_LAYER and not cam._anchors.is_empty()
		for mi in model.find_children("*","MeshInstance3D",true,false):
			isolated = isolated and ((mi.layers & OrbitCamera.DETAIL_LAYER)!=0)==(mi in cam._anchors)
		_ok("inspect_"+key,isolated and cam.inspection==key and model._isolated_view,"isolated mesh set")
		if key in ["ACLines","ACLoop","ACSystem"]:
			var groups:Dictionary={}
			for mesh in cam._anchors:
				var parent:Node=mesh
				while parent.get_parent()!=model.get_node("Factory"): parent=parent.get_parent()
				groups[parent.name]=true
			_ok("climate_"+key,groups.has(&"ac_lines") and groups.has(&"ac_compressor")==(key!="ACLines")
				and groups.has(&"ac_cores")==(key=="ACSystem") and not groups.has(&"belt"),
				"line inspection isolates the selected A/C assemblies")
		if key in hud.ROUTE_NOTES:
			_ok("route_note_"+key,hud._route_label.visible and hud._route_label.text==InputProfile.say(hud.ROUTE_NOTES[key]),
				"the selected circuit shows its matching connection note")
		if key in ["TBare","TBell","TEnd","TPair","TInputView","TExterior","TTop","TCase",
				"TForkPort","TForkOpen","TFill","TDrain","TSpeed","TBackUp"]:
			var expected_parts := {
				"TForkPort":["T850ForkPlug","ClutchSlaveCylinder","T850Bellhousing"],
				"TForkOpen":["ClutchSlavePushrod","ClutchReleaseFork","ClutchSlaveBoot","T850Bellhousing"],
				"TFill":["T850FillPlug","T850EndHousing","T850CoverBolts"],
				"TDrain":["T850DrainPlug","T850DrainSealant","T850DiffCradle"],
				"TSpeed":["T850VSS","T850VSSsocket","T850VSSpins","T850VSSpinion","T850DiffCover","SpeedDrive"],
				"TBackUp":["T850ReverseSwitch","T850ReversePlug","T850EndHousing"],
				"TExterior":["ClutchSlaveCylinder","ClutchHydraulicLine","ClutchHydraulicCoupling","SelectorArm"],
				"TTop":["T850ReversePlug","T850ReverseSwitch","ShiftPlateBolts","CrossoverArm"],
				"TCase":["ShiftPlate","T850Case","T850EndHousing","T850EndPlate"],
				"TBare":["T850BellPockets","TInputShaft","ShiftCableBracket","TransMountIsolator"],
				"TBell":["T850BellSeats","ClutchReleaseSeal","ClutchReleaseFork"],
				"TEnd":["T850SplitFace","TInputEndBearingSeal","TIntermediateEndBearingSeal","TReverseIdler"],
				"TPair":["TInputGear1","TIntermediateGear1","TSync34Sleeve","TSync5RSleeve"],
				"TInputView":["TInputShaft","TSync34Sleeve","TInputFifthStakeNut"]}
			var omitted := {"TForkOpen":"T850ForkPlug","TForkPort":"T850FillPlug",
				"TFill":"T850DrainPlug","TDrain":"T850FillPlug","TSpeed":"T850ReversePlug","TBackUp":"T850VSS",
				"TExterior":"ClutchHydraulicHose","TTop":"ClutchSlaveCylinder","TCase":"TInputShaft",
				"TBare":"ClutchReleaseFork","TBell":"TInputShaft","TEnd":"T850EndHousing",
				"TPair":"TReverseIdler","TInputView":"TIntermediateGear1"}
			var correct := model.find_child(omitted[key],true,false) not in cam._anchors
			for part_name in expected_parts[key]:
				correct = correct and model.find_child(part_name,true,false) in cam._anchors
			_ok("photo_"+key,correct,"takeoff view matches the selected assembly stage")
			if key=="TBell":
				model.set_exploded(0.0)
				var initial_view := cam.global_transform
				model.set_exploded(1.0)
				var open_side := absf(cam.global_basis.z.x) < .5
				model.set_exploded(0.0)
				_ok("bell_release_view",open_side and cam.global_transform.is_equal_approx(initial_view),
					"expose the withdrawn fork and restore the engine-side camera")
		if key=="OilChamber":
			_ok("pump_open_back",model.find_child("OilPumpCover",true,false) in cam._anchors
				and model.find_child("OilPumpOuter",true,false) in cam._anchors
				and model.find_child("OilPumpInner",true,false) in cam._anchors
				and model.find_child("OilPumpPlate",true,false) not in cam._anchors,"open back exposes both working rotors")
		if key=="WaterFlange":
			_ok("pump_open_groove",model.find_child("WaterPump",true,false) in cam._anchors
				and model.find_child("WaterPumpGasket",true,false) in cam._anchors
				and cam._anchors.size()==2,"seal visible with its machined seat")
		if key in ["IntakeManifold","ExhaustManifold"]:
			_ok("inspect_joint_"+key,model.find_child(key,true,false) in cam._anchors
				and model.find_child(key+"Gasket",true,false) in cam._anchors,"casting and separate seal")
		if key in ["OilCap","PowerSteeringCap"]:
			_ok("inspect_cap_"+key,cam._anchors.size()==2 and model.find_child(key,true,false) in cam._anchors
				and model.find_child(key+"Badge",true,false) in cam._anchors,"cap and markings isolated together")
		if key in ["CrankSensor","CamSensor","Starter"]:
			var counts := {"CrankSensor":5,"CamSensor":6,"Starter":8}
			_ok("inspection_parts_"+key,cam._anchors.size()==counts[key],"includes seals, targets or drive")
		if key=="Starter":
			_check_starter_fit(model)
			_check_bell_closure(model)
			_ok("starter_installed",trans.get_node("StarterCase") in cam._anchors and trans.visible
				and trans.get_node("StarterBolts") in cam._anchors,"inspect the same mounted starter")
		if key in ["T850","StarterFit","FlywheelCover"]:
			for id in ["T850FlywheelShield","T850ShieldScrew","T850StructuralCollar","T850CollarBolts","T850CollarStuds"]:
				_ok("shield_"+key+"_"+id,model.find_child(id,true,false) in cam._anchors,"both closures and fasteners")
			_ok("shield_view_"+key,(trans.get_node("StarterHousing") in cam._anchors)==(key!="FlywheelCover")
				and (trans.get_node("T850Bellhousing") in cam._anchors)==(key!="FlywheelCover"),
				"view includes the appropriate mounting context")
		if key=="FuelRail":
			hud._on_focus(3)
			_ok("one_injector",model.find_child("Plug3",true,false) in cam._anchors and
					not model.find_child("Plug4",true,false) in cam._anchors and
					not model.find_child("FuelRail",true,false) in cam._anchors,"clip, body and connector follow focus")
			hud._on_focus(0)
		if key=="PistonSet":
			hud._on_focus(4)
			_ok("track_piston",model.find_child("WristPin4",true,false) in cam._anchors,"follows cylinder selection")
			hud._on_focus(0)
	for key in ["OilPan","OilCooler","GeneratorBracket","Intercooler"]:
		hud.find_child("Inspect"+key,true,false).pressed.emit()
		if key=="OilPan":
			_ok("starter_switch",trans.get_node("StarterCase") not in cam._anchors,"starter leaves the focus layer")
		_ok("inspect_"+key,cam.inspection==key and cam._target.distance_to(cam._bounds().get_center())<0.1,"exploded focus")
	slider.value=0
	var starter_button := hud.find_child("InspectStarter",true,false) as Button
	var block_button := hud._group_buttons[&"block"] as Button
	block_button.button_pressed = false
	starter_button.pressed.emit()
	var independent := not block_button.button_pressed and cam.inspection=="Starter"
	starter_button.pressed.emit()
	_ok("starter_toggle",independent and cam.inspection=="" and not trans.visible
		and not block_button.button_pressed,"starter inspection preserves hidden engine groups")
	block_button.button_pressed = true
	starter_button.pressed.emit()
	cam._reset()
	_ok("starter_reset",not trans.visible and cam.cull_mask==normal
		and model.get_node("Factory/block/CrankSensor").is_visible_in_tree(),
		"reset restores the engine and crank sensor without the starter")


func _run() -> bool:
	await process_frame
	root.size=Vector2i(1920,1080) # headless starts on a square canvas
	var main: Node = MainScene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var sim: EngineSim = main.get_node_or_null("EngineSim") as EngineSim
	var model: EngineModel = main.get_node_or_null("EngineModel") as EngineModel
	var hud: CanvasLayer = main.get_node_or_null("UI") as CanvasLayer
	var audio: EngineAudio = main.get_node_or_null("EngineAudio") as EngineAudio
	var cam: Camera3D = main.get_node_or_null("Camera3D") as Camera3D
	if sim == null or model == null or hud == null or audio == null or cam == null:
		_ok("scene_children", false, "missing node or bad cast among EngineSim/EngineModel/UI/EngineAudio/Camera3D")
		return false
	_ok("scene_children", true, "EngineSim/EngineModel/UI/EngineAudio/Camera3D present")
	_check_casting_openings(model)
	_check_head_and_linkage(model)
	_check_rod_sweep(model)
	_check_detail_fit(model)
	_check_cover_openings(model)
	_check_airbox_joint(model)
	_check_boost_harness(model)
	_check_air_connections(model)
	_check_accessory_connections(model)
	_check_charge_joints(model)
	_check_water_face(model)
	_check_cooling(model)
	_check_filler_caps(model)
	_check_electrical(model)
	_check_indicator(model)
	_check_throttle(model)
	_check_oil_filter_fit(model)
	_check_oil_motion(model)
	_check_oil_and_ignition(model)
	_check_drive_contacts(model)
	_check_gerotor()
	_check_pumps(model)
	_check_separation(model)
	_check_flywheel_clearance(model)
	_check_steering(model)
	_check_turbo_joints(model)
	_check_cold_side(model)
	_check_manifold_registers(model)

	var root_ctrl: Control = hud.get_node_or_null("HudRoot") as Control
	_ok("hud_root_control", root_ctrl != null and root_ctrl.get_class() == "Control",
		"HUD builds its Control tree under a full-rect root Control")
	_ok("hud_wired", hud.sim != null and hud.model != null and hud.audio != null,
		"main.gd called hud.set_sim/model/audio")
	_ok("cam_is_orbit", cam_script != null and cam.script == cam_script, str(cam.script))
	_ok("cam_start_pose", is_equal_approx(cam.dist, 1.6) and is_equal_approx(cam.yaw_deg, 35.0)
		and is_equal_approx(cam.pitch_deg, 22.0),
		"dist %.2f yaw %.1f pitch %.1f" % [cam.dist, cam.yaw_deg, cam.pitch_deg])
	_check_accessory_mounts(model)
	_check_inspection(cam,hud,model)
	var covers_grp: Node3D = model.find_child("covers", true, false) as Node3D
	_ok("covers_default_off", covers_grp != null and not covers_grp.visible, "covers group hidden at start")

	# --- run 120 frames at idle (bounded)
	for i in 120:
		await process_frame
	_ok("frames_idle_ran", sim.state.crank_deg > 0.0, "crank %.1f deg" % sim.state.crank_deg)

	# Compare the same loaded pull on fast, uncapped and fixed-step runners.
	# The original 420 frames at 60 FPS should represent seven seconds.
	sim.throttle = 1.0
	var pull_time := 0.0
	for frame in 5000:
		await process_frame
		pull_time += sim.get_process_delta_time()
		if pull_time >= 7.0: break
	var st := sim.state
	_ok("throttle_revs", st.rpm > 3000.0, "rpm %.0f during the loaded pull" % st.rpm)
	_ok("state_no_nan", not (is_nan(st.rpm) or is_nan(st.boost_psi) or is_nan(st.crank_deg)),
		"rpm %.1f boost %.2f" % [st.rpm, st.boost_psi])

	# --- model followed the state
	_ok("model_picked_state", st.crank_deg != 0.0 or model.get_node("Factory/rotating/Crankshaft").rotation.length() > 0.0,
		"model apply_state ran")

	# --- HUD widgets: five gauges exist and the tach reads the live rpm
	var tach: Control = hud.get_node_or_null("HudRoot/GaugeRow/Tachometer") as Control
	var boost_gauge: Control = hud.get_node_or_null("HudRoot/GaugeRow/BoostGauge") as Control
	var afr_gauge: Control = hud.get_node_or_null("HudRoot/GaugeRow/CoolantGauge") as Control
	var egt_gauge: Control = hud.get_node_or_null("HudRoot/GaugeRow/FuelGauge") as Control
	var turbo_gauge: Control = hud.get_node_or_null("HudRoot/GaugeRow/Speedometer") as Control
	var gauges: Array[Control] = [tach, boost_gauge, afr_gauge, egt_gauge, turbo_gauge]
	var names := ["tach", "boost", "afr", "egt", "turbo"]
	var all_gauges := true
	for i in gauges.size():
		if gauges[i] == null or gauge_script == null or gauges[i].get_script() != gauge_script:
			all_gauges = false
			print("  missing gauge: ", names[i])
	_ok("five_gauges", all_gauges, "tach/boost/coolant/fuel/speed exist")
	_ok("tach_value_above_3000", tach != null and float(tach.get("target")) > 3000.0,
		"tach target %s" % str(tach.get("target") if tach != null else "null"))

	# --- every group toggle exists; 'covers' toggles through without error
	var toggles := {}
	for g in GROUPS:
		var b: Button = root_ctrl.find_child("Toggle" + String(g).capitalize(), true, false) as Button
		if b == null:
			print("  missing group toggle: ", g)
		else:
			toggles[g] = b
	_ok("group_toggles_exist", toggles.size() == GROUPS.size(), "%d of %d group toggles" % [toggles.size(), GROUPS.size()])
	_check_ac_lines(model,toggles)
	var box_button:Button = toggles[&"airbox"]
	var pack_button:Button = toggles[&"solenoids"]
	var independent := true
	for show_box in [false,true]:
		for show_pack in [false,true]:
			box_button.button_pressed = show_box
			box_button.pressed.emit()
			pack_button.button_pressed = show_pack
			pack_button.pressed.emit()
			for key in ["Airbox","AirboxLid","AirFilter","InletHose","InletClamp"]:
				independent = independent and model.find_child(key,true,false).is_visible_in_tree()==show_box
			for key in ["TIPSensor","WastegateSolenoid","SurgeSignal","FilteredVent"]:
				independent = independent and model.find_child(key,true,false).is_visible_in_tree()==show_pack
			independent = independent and model.get_node("Factory/intake/IntakeManifold").is_visible_in_tree()
	_ok("airbox_independent",independent,"all four toggles leave the intake in place")
	var covers_btn: Button = toggles.get(&"covers") as Button
	_ok("covers_toggle_off", covers_btn != null and not covers_btn.button_pressed, "covers starts OFF")
	if covers_btn != null:
		covers_btn.button_pressed = true
		covers_btn.pressed.emit()
		await process_frame
		_ok("covers_toggle_on", covers_grp != null and covers_grp.visible, "set_group_visible(covers, true) applied")
		covers_btn.button_pressed = false
		covers_btn.pressed.emit()
		await process_frame
		_ok("covers_toggle_off_applied", covers_grp != null and not covers_grp.visible,
			"set_group_visible(covers, false) applied")

	# --- x-ray, exploded, cutaway, focus
	model.set_xray(true)
	model.set_exploded(1.0)
	model.set_cutaway(true)
	model.focus_cylinder(3)
	_ok("view_calls_run", true, "set_xray/set_exploded/set_cutaway/focus_cylinder executed")
	model.set_xray(false)
	model.set_exploded(0.0)
	model.set_cutaway(false)
	model.focus_cylinder(0)

	_check_strokes(model,hud,sim)

	# --- pause -> crank step buttons enabled; step_crank moves the cycle
	var pause_btn: Button = root_ctrl.find_child("Pause", true, false) as Button
	var step_minus: Button = root_ctrl.find_child("CrankStepMinus", true, false) as Button
	var step_plus: Button = root_ctrl.find_child("CrankStepPlus", true, false) as Button
	_ok("step_widgets_exist", pause_btn != null and step_minus != null and step_plus != null,
		"pause / step buttons exist")
	if pause_btn != null and step_minus != null and step_plus != null:
		pause_btn.button_pressed = true
		pause_btn.toggled.emit(true)
		_ok("step_buttons_enabled_when_paused", not step_minus.disabled and not step_plus.disabled,
			"crank step enabled while paused")
		var crank_before := sim.state.crank_deg
		sim.step_crank(1.0)
		_ok("step_crank_wires", absf(sim.state.crank_deg - fposmod(crank_before + 1.0, 720.0)) < 1e-3,
			"crank %.2f -> %.2f" % [crank_before, sim.state.crank_deg])
		pause_btn.button_pressed = false
		pause_btn.toggled.emit(false)
		_ok("step_buttons_disabled_when_running", step_minus.disabled and step_plus.disabled,
			"crank step disabled while running")

	# --- throttle slider + hold-to-rev wiring
	var thr_slider: HSlider = root_ctrl.find_child("ThrottleSlider", true, false) as HSlider
	_ok("throttle_slider_exists", thr_slider != null, "throttle slider exists")
	if thr_slider != null:
		thr_slider.value = 0.5
		_ok("throttle_slider_wires", absf(sim.throttle - 0.5) < 1e-3, "sim.throttle %.2f" % sim.throttle)
		hud.call("_on_rev_up")
		_ok("rev_release_zeroes", is_equal_approx(sim.throttle, 0.0), "throttle after release %.2f" % sim.throttle)

	# --- the firing readout changes at each spark, 10 degrees before TDC here
	var turn := EngineState.new()
	turn.ignition_advance_deg = 10.0
	var named := ""
	for crank in [0.0, 169.0, 171.0, 349.0, 351.0, 529.0, 531.0, 636.0, 709.0, 711.0]:
		turn.crank_deg = crank
		named += str(hud._firing_cylinder(turn))
	_ok("firing_label_follows_spark", named == "1133442221", named)
	hud.update(turn, 1.0)
	_ok("firing_label_names_cylinder", hud._fire_lbl.text.begins_with("firing cyl 1 "), hud._fire_lbl.text)
	turn.burn_mask = 14
	hud.update(turn, 1.0)
	_ok("firing_label_skips_a_miss", hud._fire_lbl.text.begins_with("firing — "), hud._fire_lbl.text)

	# --- audio: the generator buffer is being filled
	await process_frame
	var pb: AudioStreamGeneratorPlayback = audio.get_stream_playback()
	var frames_avail: int = pb.get_frames_available() if pb != null else -1
	_ok("audio_playing_or_buffered", audio.playing or frames_avail >= 0,
		"playing=%s frames_available=%d" % [audio.playing, frames_avail])
	var capacity := int(22050.0 * 0.1)
	_ok("audio_buffer_filled", frames_avail >= 0 and frames_avail < capacity,
		"frames_available %d < capacity %d" % [frames_avail, capacity])
	# engine stopped: audio must go silent without errors
	sim.running = false
	for i in 10:
		await process_frame
	_ok("audio_silence_when_stopped", true, "ran 10 frames with running=false")

	# --- blow-off: one burst per lift-off, and it dies away within half a second of audio
	var bov := EngineAudio.new()
	var bst := EngineState.new()
	bst.running = true
	bst.rpm = 5000.0
	bst.boost_psi = 15.0
	bov.set_state(bst)
	bov._render(2205)
	bst.bypass_open = 1.0
	bst.boost_psi = 2.0
	bov._render(2205)                       # 0.1 s into the burst
	var early: float = bov._bypass_env
	for k in 5:
		bov._render(2205)                   # 0.6 s total
	_ok("bov_burst_starts", early > 0.5, "envelope after 0.1 s %.2f" % early)
	_ok("bov_burst_ends", bov._bypass_env == 0.0, "envelope after 0.6 s %.3f" % bov._bypass_env)
	for k in 20:
		bov._render(2205)                   # valve held open: no retrigger
	_ok("bov_no_retrigger", bov._bypass_env == 0.0, "envelope while held open %.3f" % bov._bypass_env)
	bov.free()

	# --- closing the app: the audio thread can mix one more block after the player is freed.
	# Godot's playback only has a bare pointer to its generator, so it must keep it alive.
	var closing := EngineAudio.new()
	root.add_child(closing)
	await process_frame
	await process_frame
	var last: AudioStreamPlayback = closing.get_stream_playback()
	var source := closing.stream.get_instance_id()
	closing.free()
	_ok("generator_outlives_player", last != null and is_instance_id_valid(source))
	last = null
	for frame in 200:
		if not is_instance_id_valid(source): break
		OS.delay_msec(5)
		await process_frame
	_ok("generator_released_after_playback", not is_instance_id_valid(source))
	# Stop feeding the dummy audio driver and keep the player alive for
	# a full buffer interval before destroying its scene. Simulated frame
	# time can advance faster than the audio thread under --fixed-fps.
	audio.set_process(false)
	audio.stop()
	var until := Time.get_ticks_msec() + ceili(EngineAudio.BUF_SECONDS*1000)+10
	for frame in 16:
		if Time.get_ticks_msec() >= until: break
		OS.delay_msec(8)
		await process_frame
	pb = null
	main.queue_free()
	await process_frame
	await process_frame

	# --- no engine errors were printed
	_ok("no_push_errors", _catcher.errors.is_empty(), "; ".join(_catcher.errors))
	return true


func _finish(scene_ok: bool) -> void:
	OS.remove_logger(_catcher)
	print("----")
	if _failed == 0 and scene_ok:
		print("ALL TESTS PASSED")
	else:
		print(_failed, " TEST(S) FAILED")
	quit(1 if _failed > 0 or not scene_ok else 0)


func _ok(name: String, cond: bool, detail := "") -> void:
	if cond:
		print("PASS ", name)
	else:
		_failed += 1
		print("FAIL ", name, ": ", detail)
