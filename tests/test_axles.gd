## Installed driveline and sensor loom regressions. Run with --headless.
extends SceneTree

const Main = preload("res://main.tscn")
const Gear = preload("res://scripts/parts/t850_quaife.gd")
const Support = preload("res://scripts/parts/intermediate_shaft.gd")
const Axle = preload("res://scripts/parts/cv_axles.gd")
## Views whose slider takes the bearing off the shaft and apart.
const PRESSED := ["CarrierView","IntermediateDrive"]
var failures := 0
var count := 0

func _initialize():
	_run.call_deferred()

func check(ok:bool,label:String):
	count+=1
	if ok: return
	failures+=1
	print("FAIL ",label)

# Check the actual mesh surfaces after placement on the differential axis.
func _tree_mm(mesh:MeshInstance3D) -> TriangleMesh:
	var tree := TriangleMesh.new()
	var mm := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),Vector3.ZERO)
	tree.create_from_faces(mm*mesh.transform*mesh.mesh.get_faces())
	return tree

func _seat(tree:TriangleMesh,centre:Vector3,normal:Vector3,label:String):
	var hit := tree.intersect_segment(centre+normal,centre-normal)
	check(not hit.is_empty() and hit.position.distance_to(centre)<.12,label+" "+str(centre))

func support_mounts(ax:Node3D):
	var block := _tree_mm(ax.get_node("../block/Block"))
	var bracket := _tree_mm(ax.get_node("CarrierSupport"))
	var upper := _tree_mm(ax.get_node("CarrierSupportBolts"))
	var lower := _tree_mm(ax.get_node("CarrierBolts"))
	var sleeves := _tree_mm(ax.get_node("CarrierSleeves"))
	var z := Vector3.BACK
	var x := Vector3.RIGHT
	for pad in Support.BLOCK_PADS:
		var p:Vector3 = pad
		var seat := p+z*11
		_seat(upper,seat+z*7.1,z,"M10 head")
		_seat(upper,seat-z*25,-z,"M10 reach")
		for i in 8:
			var radial := x.rotated(z,i*PI*.25)
			_seat(block,p+radial*8,z,"Block spotface")
			_seat(bracket,p+radial*8,-z,"Bracket lands on block")
			_seat(bracket,seat+radial*8,z,"M10 pad")
			_seat(upper,seat+radial*8,-z,"M10 shoulder")
			var at := seat+radial*4.9
			check(not bracket.intersect_segment(at,at-z*12),"M10 clears carrier")
			# Tap drill of the M10 x 1.5 thread in the scanned block.
			at = seat+radial*4.2
			check(not block.intersect_segment(at,at-z*25),"M10 clears drilled block")
			var lip := seat+radial*10.6
			check(not bracket.intersect_segment(lip+z*.2,lip+z*110),"M10 axial removal")
	for side in [-1,1]:
		var seat:Vector3 = Support.CENTER+Vector3(Support.STATION-5,Support.EARS[0].y,side*23)
		_seat(lower,seat-x*6.1,-x,"M8 head")
		_seat(lower,seat+x*20,x,"M8 reach")
		for i in 8:
			var radial := z.rotated(x,i*PI*.25)
			_seat(lower,seat+radial*7,x,"M8 shoulder")
			_seat(sleeves,seat+radial*7,-x,"M8 sleeve outer face")
			_seat(sleeves,seat+radial*7+x*9,x,"M8 sleeve inner face")
			_seat(bracket,seat+radial*7+x*9,-x,"Sleeve touches bracket")
			var at := seat+radial*3.95
			check(not sleeves.intersect_segment(at,at+x*9),"M8 clears slot")
			check(not bracket.intersect_segment(at,at+x*20),"M8 clears foot")

# The left inner joint turns close to the gearbox, and its boot has to pass the joint face
# of the case when the shaft is drawn out. Radii round the shaft in 2 mm slices: the joint
# with the ears of its straps while it runs, without the ears (turned away) on the way out.
func clearance(trans:Node3D):
	var axis := Vector2(Axle.AXIS.y,Axle.AXIS.z)
	var factory := (trans.get_parent() as Node3D).global_transform.affine_inverse()
	var wall := {}
	for key in ["T850SplitFace","T850Case","T850EndHousing","T850CoverBolts"]:
		var mi := trans.get_node(key) as MeshInstance3D
		var faces:PackedVector3Array = factory*mi.global_transform*mi.mesh.get_faces()
		for j in range(0,faces.size(),3):
			for k in 3:
				var a := faces[j+k]*1000
				var b := faces[j+(k+1)%3]*1000
				if maxf(a.x,b.x)<404.0 or Vector2(a.y,a.z).distance_to(axis)>90.0: continue
				for i in range(floori(minf(a.x,b.x)*.5),floori(maxf(a.x,b.x)*.5)+1):
					var lo := clampf(inverse_lerp(a.x,b.x,i*2.0) if absf(a.x-b.x)>.01 else 0.0,0,1)
					var hi := clampf(inverse_lerp(a.x,b.x,i*2.0+2.0) if absf(a.x-b.x)>.01 else 1.0,0,1)
					var p := a.lerp(b,lo)
					var q := a.lerp(b,hi)
					var near := Geometry2D.get_closest_point_to_segment(axis,Vector2(p.y,p.z),Vector2(q.y,q.z))
					wall[i]=minf(wall.get(i,INF),near.distance_to(axis))
	var turning := {}
	var strap := {}
	for key in ["InnerCup","InnerBoot","InnerBands"]:
		var piece := trans.get_parent().get_node("axles/LeftAxle"+key) as MeshInstance3D
		var place := factory*piece.global_transform
		for v:Vector3 in place*piece.mesh.get_faces():
			var i := floori(v.x*500)
			var r := Vector2(v.y,v.z).distance_to(axis*.001)*1000
			turning[i]=maxf(turning.get(i,0.0),r)
			if r<45.5: strap[i]=maxf(strap.get(i,0.0),r)
	var running := INF
	var leaving := INF
	var widest := 0.0
	for i in range(202,320):
		widest=maxf(widest,strap.get(i,0.0))
		if not wall.has(i): continue
		running=minf(running,wall[i]-turning.get(i,0.0))
		leaving=minf(leaving,wall[i]-widest)
	print("Left joint beside the T850: %.2f mm while turning, %.2f mm on the way out" % [running,leaving])
	check(is_finite(running) and running>.2,"T850 clears rotating CV and bands")
	check(leaving>.2,"boot strap passes the case joint")

func bearing_spread(game,ax:Node3D):
	var cam:OrbitCamera = game.get_node("Camera3D")
	var state := EngineState.new()
	var slider:HSlider = game.hud.find_child("ExplodedSlider",true,false)
	var station := Vector3.RIGHT*Support.STATION*.001
	var outer := ax.get_node("CarrierBearingOuter") as MeshInstance3D
	var home := outer.global_transform*station
	var rates := {"CarrierBearingInner":1.0,"CarrierBearingOuter":0.0,"CarrierSeals":0.0,
		"CarrierCage":Support.CAGE_RATE,"CarrierBalls":Support.CAGE_RATE}
	for view in ["","CarrierView","IntermediateDrive","FrontDrive"]:
		if view!="": game.hud._inspect(view)
		check(cam.inspection==view and ax.is_visible_in_tree(),"bearing visible "+view)
		for t in [.01,.43,1.0,.22,0.0]:
			slider.value=t
			for phase in [1.19,-8.4]:
				state.drive.carrier_angle=phase
				state.drive.split_angle=.37
				game.model.apply_state(state)
				var center := outer.global_transform*station
				var label := "%s at %.2f" % [view,t]
				for key in rates:
					var mi := ax.get_node(key) as MeshInstance3D
					check(mi.is_visible_in_tree() and (view=="" or mi in cam._anchors),key+" shown "+label)
					var apart:Vector3 = mi.global_transform*station-center
					# On the press the rings, cage and seals leave each other along the shaft.
					if view in PRESSED: apart.x=0
					check(apart.length()<1e-6,key+" concentric "+label)
					var spin := Basis(Vector3.RIGHT,(phase-state.drive.split_angle)*rates[key]*EngineSpecs.TURN)
					check(mi.basis.is_equal_approx(spin),key+" rotation "+label)
				if t==0:
					check(center.distance_to(home)<1e-6,"bearing reseats "+label)
				elif view in PRESSED:
					var at := {}
					for key in ["CarrierHousing","CarrierSleeves","CarrierBearingInner","CarrierCage","CarrierBearingOuter","CarrierSeals","IntermediateShaft"]:
						at[key]=(ax.get_node(key) as Node3D).position.x*1000
					check(is_equal_approx(at.CarrierHousing,at.CarrierSleeves),"sleeves stay seated "+label)
					if t<.3:
						for key in ["CarrierBearingInner","CarrierCage","CarrierBearingOuter","CarrierSeals","IntermediateShaft"]:
							check(is_equal_approx(at[key],at.CarrierHousing),key+" still together "+label)
					if t==1.0:
						var line := ["IntermediateShaft","CarrierHousing","CarrierBearingInner","CarrierCage","CarrierBearingOuter","CarrierSeals"]
						for i in range(1,line.size()):
							check(at[line[i-1]]-at[line[i]]>20.0,"%s off %s %s"%[line[i],line[i-1],label])
				elif view!="":
					var housing := ax.get_node("CarrierHousing") as MeshInstance3D
					check(housing.position.is_equal_approx(ax.get_node("CarrierSleeves").position),"sleeves stay seated "+label)
					for key in ["CarrierHousing","CarrierBolts","CarrierSupport","CarrierSupportBolts"]:
						# The first part of the slider is eased. Compare with the travel it requests.
						check(outer.position.distance_to(ax.get_node(key).position)>.1*game.hud.teardown_progress(t,view),key+" separate "+label)
	game.hud._inspect("")

func _run():
	var game = Main.instantiate()
	root.add_child(game)
	game.sim.paused=true
	game.audio.set_process(false)
	await process_frame
	var model:EngineModel = game.model
	var ax := model.get_node("Factory/axles")
	var trans := model.get_node("Factory/transmission")
	var loom := model.get_node("Factory/wiring")
	var cam:OrbitCamera = game.get_node("Camera3D")
	var state := EngineState.new()
	check(not ax.visible and not trans.visible,"optional drive is initially hidden")
	game.hud._inspect("FrontDrive")
	check(ax.visible and trans.visible,"inspection shows differential and axles")
	support_mounts(ax)
	# Coasting, reverse, asymmetric grip, and counterrotation on stands.
	for pair in [Vector2(0,0),Vector2(1.7,0),Vector2(-2.6,0),Vector2(13.8,-.41),Vector2(0,1.23)]:
		state.drive.carrier_angle=pair.x
		state.drive.split_angle=pair.y
		model.apply_state(state)
		for side in ["Left","Right"]:
			var gear := trans.get_node("Sun1" if side=="Left" else "Sun-1") as MeshInstance3D
			for child in ax.get_children():
				if child.name.begins_with(side+"Axle") or (side=="Right" and (child.name.begins_with("Intermediate") or child.name=="CarrierBearingInner")):
					check(gear.basis.is_equal_approx(child.basis),str(child.name)+" tracks its side gear")
					check(Vector2(child.position.y,child.position.z).distance_to(Vector2(Axle.AXIS.y,Axle.AXIS.z)*.001)<1e-6,str(child.name)+" concentric")
		var cage := Basis(Vector3.RIGHT,(pair.x-pair.y)*Support.CAGE_RATE*EngineSpecs.TURN)
		for key in ["CarrierCage","CarrierBalls"]:
			check(cage.is_equal_approx(ax.get_node(key).basis),key+" follows bearing pitch")
		for key in ["CarrierSupport","CarrierHousing","CarrierBearingOuter","CarrierBolts","CarrierSupportBolts"]:
			check(ax.get_node(key).basis.is_equal_approx(Basis.IDENTITY),key+" fixed")
	for side in ["Left","Right"]:
		var inner := ax.get_node(side+"AxleInnerSpider") as MeshInstance3D
		var outer := ax.get_node(side+"AxleOuterStar") as MeshInstance3D
		check(is_equal_approx(outer.position.distance_to(inner.position),Axle.SPAN*.001),side+" working span")
	check(Axle.ABS_TEETH==46 and Axle.OUTER_SPLINES==26 and Axle.INPUT_SPLINES==32 and Gear.SIDE_SPLINES==27,"axle interfaces")
	for node in ax.get_children():
		check(is_instance_valid(node.mesh) and node.get_aabb().has_volume(),str(node.name)+" physical mesh")
	game.hud._inspect("")
	check(not ax.visible and not trans.visible,"reset restores both toggles")
	model.set_group_visible(&"axles",true)
	state.drive.carrier_angle=1.84
	state.drive.split_angle=-.71
	model.apply_state(state)
	check(ax.get_node("RightAxleBar").basis.is_equal_approx(Basis(Vector3.RIGHT,2.55*EngineSpecs.TURN)),"axles turn with gearbox hidden")
	bearing_spread(game,ax)
	model.set_group_visible(&"axles",false)
	clearance(trans)
	for detail in ["ThrottleBody","ThrottlePlugs","EngineLoom"]:
		game.hud._inspect(detail)
		for key in ["ThrottleIACPlug","ThrottleTPSPlug","ThrottleBranch"]:
			var mesh := loom.get_node(key) as MeshInstance3D
			check(mesh.is_visible_in_tree() and mesh in cam._anchors,detail+" includes "+key)
	game.hud._inspect("")
	check(not loom.visible,"restore wiring toggle")
	for idle in [true,false]:
		var plug := loom.get_node("ThrottleIACPlug" if idle else "ThrottleTPSPlug") as MeshInstance3D
		var socket := model.get_node("Factory/intake/"+("IdleAirConnector" if idle else "ThrottleSensors")) as MeshInstance3D
		var port := InductionParts.throttle_port(idle)
		check(InductionParts.throttle_pins(idle).size()==(2 if idle else 3),"terminal count")
		check(plug.get_aabb().has_point((port*Vector3(0,0,14))*.001),"plug extends into socket")
		model.set_exploded(.01)
		var delta := socket.global_basis.inverse()*(plug.global_position-socket.global_position)
		check(delta.length()>.001 and delta.normalized().dot(port.basis.z)>.9999,"connector releases axially")
		model.set_exploded(0)
		check(plug.global_position.is_equal_approx(socket.global_position),"plug reseats")
	var branch := loom.get_node("ThrottleBranch") as MeshInstance3D
	for i in branch.mesh.get_blend_shape_count():
		check(is_zero_approx(branch.get_blend_shape_value(i)),"no residual loom deflection")
	print("Axle and throttle checks ",count," failures ",failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
