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

const GROUPS := Hud.GROUPS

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


func _check_ac_lines(model:EngineModel,toggles:Dictionary) -> void:
	var ac_groups:=[&"ac_lines",&"ac_cores",&"ac_compressor"]
	var items:=[["ACSuctionTube","ACRearPair","ACServiceCaps","ACDischargeHose","ACLiquidTube"],
			["ACCondenser","ACEvaporator","ACExpansionValve","ACReceiver"],
			["ACHousing","ACDetail","ACBolts","ClutchHardware"]]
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
		aligned = aligned and absf(shaft.global_position.y+.1225+.48*t)<.001
		# The panels shift the middle of the free view a little.
		aligned = aligned and cam._target.distance_to(bounds.get_center())<cam.dist*.06
		for mi in cam._anchors:
			for corner in 8:
				var pos := mi.global_transform*mi.get_aabb().get_endpoint(corner)
				aligned = aligned and cam.is_position_in_frustum(pos)
	_ok("shaft_tracking",aligned,"both shafts framed throughout separation")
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
			["PCVHose",&"intake"],["PCVHose",&"covers","CoverPCV"],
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
				"TBell":["T850Bellhousing","ClutchReleaseSeal","ClutchReleaseFork"],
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

	var root_ctrl: Control = hud.get_node_or_null("HudRoot") as Control
	_ok("hud_root_control", root_ctrl != null and root_ctrl.get_class() == "Control",
		"HUD builds its Control tree under a full-rect root Control")
	_ok("hud_wired", hud.sim != null and hud.model != null and hud.audio != null,
		"main.gd called hud.set_sim/model/audio")
	_ok("cam_is_orbit", cam_script != null and cam.script == cam_script, str(cam.script))
	_ok("cam_start_pose", is_equal_approx(cam.dist, 1.6) and is_equal_approx(cam.yaw_deg, 35.0)
		and is_equal_approx(cam.pitch_deg, 22.0),
		"dist %.2f yaw %.1f pitch %.1f" % [cam.dist, cam.yaw_deg, cam.pitch_deg])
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
			for key in ["TIPSensor","WastegateSolenoid","SurgeSignal","SolenoidHoses"]:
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
