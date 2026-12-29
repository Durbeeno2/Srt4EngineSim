## Harness and hoses of the 3D engine against the parts they serve and the
## factory circuits. Run with: godot --headless --script tests/test_harness.gd
extends SceneTree

const Map := preload("res://scripts/circuits/loom_map.gd")
const Loom := preload("res://scripts/circuits/loom.gd")
const Paths := preload("res://scripts/parts/loom_paths.gd")
const Ends := preload("res://scripts/parts/harness_ends.gd")
const Hoses := preload("res://scripts/sim/hose_lines.gd")
const Line := preload("res://scripts/parts/line_kit.gd")
const PDC := preload("res://scripts/parts/service_pdc.gd")
const CarFit := preload("res://scripts/parts/car_fit.gd")
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",what)


func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	_ends()
	_tree()
	_touch()
	_hoses()
	await _engine()
	print("Harness ",checks," checks, ",failures," failures")
	quit(mini(failures,1))


## Every run ends on its connector or port.
func _ends() -> void:
	var seats := Ends.all()
	seats.merge(Ends.hoses())
	for run in Paths.ENDS:
		var path := Paths.path(run)
		for k in 2:
			var id: String = Paths.ENDS[run][k]
			if id.is_empty(): continue
			check(seats.has(id),"%s names a seat %s"%[run,id])
			if not seats.has(id): continue
			var gap := path[0 if k==0 else -1].distance_to(seats[id][0])
			check(gap<1.5,"%s ends %.1f mm from %s"%[run,gap,id])
	for run in Paths.RUNS:
		var path := Paths.path(run)
		for i in range(2,path.size()):
			var turn := rad_to_deg((path[i-1]-path[i-2]).angle_to(path[i]-path[i-1]))
			check(turn<40.,"%s kinks %.0f degrees at %s"%[run,turn,path[i-1]])


## Joints of the circuit tree lie where the drawn runs meet, and every wire has a way.
func _tree() -> void:
	var at := {}
	for e in Map.EDGES:
		var path := Paths.path(e[0])
		var span := Line.span(path)
		var stop: float = e[2] if e[2]>0 else span
		check(stop<=span+.5 and e[1]<stop,"%s stretch %s-%s"%[e[0],e[1],e[2]])
		for k in [[e[3],e[1]],[e[4],stop]]:
			if not at.has(k[0]): at[k[0]] = []
			at[k[0]].append([e[0],Map.point(e[0],k[1])])
	for joint in at:
		for other in at[joint]:
			var d: float = other[1].distance_to(at[joint][0][1])
			# The dash joint spreads over the grommet, the battery over its clamps.
			var limit := 45. if joint in ["BATP","BATN"] else 20.
			check(d<limit,"%s: %s and %s are %.0f mm apart"%[joint,other[0],at[joint][0][0],d])
	var used := {}
	for row in Loom.WIRES.size():
		var w: Array = Loom.WIRES[row]
		var way := Map.way(row)
		check(not way.is_empty() or Map.seat(w[3])==Map.seat(w[4]) or Map.seat(w[4])=="LINK","%s from %s to %s has a way"%[w[0],w[3],w[4]])
		for e in way: used[Map.EDGES[e][0]] = true
	for run in Map.NAMES:
		if run!="ReverseLead": check(used.has(run),"%s carries a circuit"%run)
	# A lead holds exactly the wires of its connector, 8W-80.
	for row in [["TPSLead","TPS"],["IACLead","IAC"],["IATLead","IAT"],["ECTLead","ECT"],["CrankLead","CKP"],["CamLead","CMP"],["MapLead","MAP"],["KnockLead","KS"],["VSSLead","VSS"],
			["O2FLead","O2F"],["DownstreamWrap","O2R"],["PurgeLead","PURGE"],["SolenoidLeg0","WG"],["SolenoidLeg1","SURGE"],["SolenoidLeg2","TIPS"],["AirTempLead","AAT"],["FieldLead","GEN"],
			["CoilLead","COIL"],["PressureLead","ACH"],["PCM1","PCM1"],["PCM3","PCM3"]]:
		var pins := {}
		for w in Loom.WIRES:
			for k in [3,4]:
				if w[k].get_slice(".",0)==row[1] and w[k]!="GEN.B": pins[w[k]] = true
		var count := Map.wires(row[0],20. if row[0]!="PressureLead" else 60.).size()
		check(count==pins.size(),"%s holds %d wires, its connector %d"%[row[0],count,pins.size()])


## A touched point names the right run, connector, relay, fuse or hose.
func _touch() -> void:
	for run in Map.NAMES:
		var path := Paths.path(run)
		var hit := Map.identify("EngineHarness",Line.cut(path,0,Line.span(path)*.5)[-1])
		check(not hit.is_empty() and (hit.kind=="plug" or hit.id==run or Map.nearest(hit.at)[2]<.1),"middle of %s gives %s"%[run,hit])
	for key in Map.PLUGS:
		if key.begins_with("PCM"): continue
		var seat: Array = Map.seats()[key]
		var hit := Map.identify("InjectorLeads",seat[0]-seat[1]*8.)
		check(hit.get("id","")==Map.PLUGS[key],"%s gives %s"%[key,hit])
		if Loom.PLUGS.has(Map.PLUGS[key]): check(Map.points(hit).size()>0,"%s has cavities"%key)
	for i in 3:
		var hit := Map.identify("PCMPlugs",CarFit.MODULE*(preload("res://scripts/parts/service_pcm.gd").cable(i)))
		check(hit.get("id","")=="PCM%d"%(i+1),"PCM connector %d gives %s"%[i+1,hit])
	for n in range(2,24):
		var hit := Map.identify("PowerDistributionCenterFuse20",CarFit.TRAY*PDC.fuse_position(n))
		if Loom.FUSES.has("F%d"%n): check(hit.get("id","")=="F%d"%n and Map.points(hit).size()==2,"fuse %d gives %s"%[n,hit])
	for i in Map.RELAYS.size():
		if Map.RELAYS[i]=="": continue
		var hit := Map.identify("PowerDistributionCenterRelays",CarFit.TRAY*PDC.relay_position(i))
		check(hit.get("id","")=="@"+Map.RELAYS[i] and Map.points(hit).size()==5,"%s gives %s"%[PDC.RELAY_NAMES[i],hit])
	for part in Map.HOSE_NODES: check(Hoses.LINES.has(Map.HOSE_NODES[part]),"hose of "+part)


## Pressures follow the plumbing of Fig. 27 and the solenoid test.
func _hoses() -> void:
	for lift in [0.,.1,.37,.5,.8,1.]: check(absf(Hoses.gate_lift(Hoses.gate_need(lift))-lift)<1e-4,"gate lift %.2f has its pressure"%lift)
	var sim = preload("res://scripts/sim/engine_sim.gd").new()
	root.add_child(sim)
	sim.set_process(false)
	sim.tick(4.)
	var t = sim.turbo
	check(t.gauge_kpa("SurgeReference")< -45. and t.gauge_kpa("BoosterB")< -45.,"vacuum at idle over 15 inches, diagnostics p. 116")
	check(absf(t.gauge_kpa("WastegateSignal"))<3.,"no actuator pressure at idle")
	sim.set_bench(3500.,1.)
	sim.tick(5.)
	check(absf(t.gauge_kpa("SurgeSignal")-t.gauge_kpa("SurgeSupply"))<.01,"solenoid 3 at rest feeds the surge valve")
	check(absf(t.gauge_kpa("TIPSignal")-t.gauge_kpa("TIPSupply"))<.01,"solenoid 1 at rest feeds the TIP sensor")
	check(t.gauge_kpa("WastegateSignal")<t.gauge_kpa("WastegateSupply")*.7 and t.gauge_kpa("WastegateSignal")>20.,"solenoid 2 lowers the actuator pressure, %.0f of %.0f kPa"%[t.gauge_kpa("WastegateSignal"),t.gauge_kpa("WastegateSupply")])
	sim.set_fault("wg_coil",true)
	sim.tick(4.)
	check(absf(t.gauge_kpa("WastegateSignal")-t.gauge_kpa("WastegateSupply"))<.01 and t.boost_psi<8.5,"a dead solenoid 2 leaves base boost, %.1f psi"%t.boost_psi)
	sim.repair_all()
	for id in Hoses.LINES:
		for how in ["off","pinched"]:
			sim.set_hose(id,how)
			sim.tick(.5)
			if how=="off": check(t.gauge_kpa(id)==0.,"no pressure in %s when it is off"%id)
			check(is_finite(t.boost_psi) and absf(t.residual_g)<1e-6,"gas budget with %s %s"%[id,how])
			sim.set_hose(id,"")
	sim.tick(4.)
	check(absf(t.boost_psi-15.)<.4,"boost returns, %.1f psi"%t.boost_psi)
	sim.free()


# --- the running app ---------------------------------------------------------------

func _engine() -> void:
	RenderingServer.render_loop_enabled = false
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 6: await process_frame
	var hud = scene.get_node("UI")
	var sim = scene.get_node("EngineSim")
	var model = scene.get_node("EngineModel")
	var cam = scene.get_node("Camera3D")
	for g in [&"body",&"shields"]: check(not model._groups[g].visible,"%s starts hidden"%g)
	hud.show_meter(true)
	await process_frame
	var card = hud._meter
	check(card.visible and model._groups[&"wiring"].visible and sim.wiring.probing,"meter card opens with the harness")
	check(not hud._left_panel.visible,"the card takes the place of the specs")
	# Every electrical item measures, breaks and mends.
	sim.tick(3.)
	card.touch(Map.identify("ThrottleTPSPlug",Map.seats().TPS[0]-Map.seats().TPS[1]*8.))
	check(card._node()=="TPS.2","starts on the signal, %s"%card._node())
	card._lead(0)
	sim.tick(.4)
	var volts: float = sim.wiring.meter.read(sim.wiring.bench).value
	check(absf(volts-.66)<.08,"throttle signal %.2f V at idle"%volts)
	card._side(true)
	card._act(0)
	sim.tick(3.)
	check(sim.obd.records.has("P0122") or sim.obd.records.has("P0123"),"a cut throttle wire sets a code, %s"%[sim.obd.records.keys()])
	check(card._made.size()==1,"the cut is marked on the engine")
	card._act(4)
	sim.tick(1.)
	check(not sim.wiring.altered() and card._made.is_empty(),"repair clears it")
	sim.clear_codes()
	var broken := 0
	for run in Map.NAMES:
		var path := Paths.path(run)
		if not card.touch({"kind":"run","id":run,"along":Line.span(path)*.5,"at":path[0]}) or card.items.is_empty(): continue
		card._act(1)
		sim.tick(.2)
		if sim.wiring.altered(): broken += 1
		else: check(false,"short to ground in "+run)
		card._act(4)
		sim.wiring.replace_fuses()
		sim.wiring.melted.clear()
		sim.tick(.2)
		check(sim.wiring.faults.is_empty(),"repair in "+run)
	check(broken==Map.NAMES.size()-1,"%d runs take a fault"%broken)
	sim.repair_all()
	card.touch({"kind":"hose","id":"SurgeSignal","at":Vector3(300,300,100)})
	card._act(0)
	check(sim.hoses.get("SurgeSignal","")=="off" and "4 to 9 psi" in card.said,"hose pulled on the engine")
	card._act(2)
	check(sim.hoses.is_empty(),"hose back in place")
	card.touch({"kind":"relay","id":"@ASD","at":Vector3(600,300,0)})
	card._act(0)
	sim.tick(2.)
	check(sim.obd.records.has("P0685"),"open ASD relay coil sets P0685, %s"%[sim.obd.records.keys()])
	card._act(4)
	sim.repair_all()
	# A practice fault is never named, only measured and mended.
	sim.wiring.hands.begin_case(7)
	card.touch({"kind":"run","id":"TPSLead","along":50.,"at":Vector3.ZERO})
	card._side(true)
	check(card.said=="","hidden fault stays hidden")
	sim.wiring.hands.end_case()
	hud.show_meter(false)
	await process_frame
	check(not card.visible and not sim.wiring.probing and not model._groups[&"wiring"].visible,"closing restores the view")
	# Every wire and hose goes back to its place after the exploded view.
	var rest := {}
	var nodes := []
	for g in [&"wiring",&"solenoids",&"intake",&"airbox"]:
		for mi: MeshInstance3D in model._groups[g].find_children("*","MeshInstance3D",true,false):
			nodes.append(mi)
			rest[mi] = [mi.global_transform,PackedFloat32Array(range(mi.get_blend_shape_count()).map(func(i): return mi.get_blend_shape_value(i)))]
	for t in [.02,.3,1.,0.]:
		model.set_exploded(t)
		await process_frame
	for mi in nodes:
		check(mi.global_transform.is_equal_approx(rest[mi][0]),"%s reseats"%mi.name)
		for i in mi.get_blend_shape_count(): check(absf(mi.get_blend_shape_value(i)-rest[mi][1][i])<1e-4,"%s relaxes"%mi.name)
	scene.free()
