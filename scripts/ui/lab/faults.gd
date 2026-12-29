## Reversible faults and a blind, single-fault training exercise. Both
## paths change the same plant. The observer never receives the answer.
extends "res://scripts/ui/lab/surface.gd"

const PER_PAGE:=8
const EXERCISES:=["injector1","injector2","injector3","injector4","clog","compression",
	"weak_pump","vacuum","coil14","coil23","oil_wire","ect_hi","map_lo","front_low",
	"fan_low","generator","knock","pickup","iat_hi","tip_hi","tps_lo","water_pump","hose_gate","hose_surge","hose_tip","hose_booster"]
var category:=0
var chosen:=0
var mystery:=""
var previous:=""
var attempts:=0
var _feedback:=""
var _last_case:=""
var _visited:Dictionary={}


func build() -> void:
	for i in Cases.SYSTEMS.size():
		button("Group"+str(i),Cases.SYSTEMS[i],i*271,0,260,64,_group.bind(i),24)
	for i in PER_PAGE:
		button("Case"+str(i),"",16,108+i*75,468,66,_pick.bind(i),25)
	button("Prev","‹  Prev",16,721,144,62,_flip.bind(-1),24)
	button("Next","Next  ›",340,721,144,62,_flip.bind(1),24)
	button("Toggle","Apply fault",543,476,370,72,_toggle)
	button("Find","Inspect in 3D",929,476,391,72,_inspect)
	button("Exercise","Mystery case",543,710,370,72,_exercise)
	button("Repair","Repair all",929,710,391,72,_repair)


func _group(category_id:int) -> void:
	category=category_id
	chosen=0
	refresh()


func _flip(direction:int) -> void:
	chosen=clampi(floori(float(chosen)/PER_PAGE)*PER_PAGE+direction*PER_PAGE,0,Cases.CASES[category].size()-1)
	refresh()


func _pick(slot:int) -> void:
	chosen=floori(float(chosen)/PER_PAGE)*PER_PAGE+slot
	refresh()


func _row() -> Array:
	return Cases.CASES[category][chosen]


func _toggle() -> void:
	var id:String=_row()[0]
	if mystery!="":
		if id==mystery:
			attempts+=1
			_feedback="Correct in %d %s. Repair the fault and rerun the test to verify."%[attempts,"attempt" if attempts==1 else "attempts"]
			mystery=""
		elif not _visited.has(id):
			attempts+=1
			_visited[id]=true
			_feedback="Try another cause. Compare signal voltages, cylinder balance and flow before making your next choice."
	else:
		_feedback=""
		var removing:=sim.faults.has(id)
		sim.set_fault(id,not removing)
		message.emit("Repaired. Stored codes and trims remain." if removing else "Fault applied. Run the test and check live data and codes.")
	_last_case=id
	refresh()


func _inspect() -> void:
	inspect.emit(_row()[4])


func _reveal() -> void:
	for i in Cases.CASES.size():
		for j in Cases.CASES[i].size():
			if Cases.CASES[i][j][0]==mystery:
				category=i
				chosen=j
				_feedback="Case revealed. Review the effect before repairing the fault."
				mystery=""
				refresh()
				return


func _exercise() -> void:
	if mystery!="":
		_reveal()
		return
	if sim.fault_count()>0:
		message.emit("Repair existing faults before starting a mystery case.")
		return
	if not sim.obd.records.is_empty():
		message.emit("Review and clear the previous codes before starting a mystery case.")
		return
	if sim.liquid.tank_l<1. or sim.pcm.battery_soc<.3:
		message.emit("Refuel or recharge the battery on the test rig first.")
		return
	if not sim.soak(true):
		message.emit(sim.reason)
		return
	var options:=EXERCISES.duplicate()
	options.erase(previous)
	mystery=options.pick_random()
	previous=mystery
	sim.set_fault(mystery,true)
	sim.paused=false
	sim.liquid.thermal_rate=1.
	sim.time_rate=1.
	attempts=0
	_visited.clear()
	_feedback="One fault is hidden. Check the data, measure the wiring on the Wiring page or on the 3D engine, then choose a cause on this page."
	message.emit("A warm engine has one hidden fault. Use the test rig to reproduce the symptom.")
	refresh()
	navigate.emit(0)


func _repair() -> void:
	if mystery!="": return
	sim.repair_all()
	_feedback="Repairs complete. Rerun the test. Clear codes separately if you want to reset the monitors and trims."
	refresh()


func refresh() -> void:
	var rows:Array=Cases.CASES[category]
	var first:=floori(float(chosen)/PER_PAGE)*PER_PAGE
	var blind:=mystery!=""
	for i in Cases.SYSTEMS.size(): mark("Group"+str(i),i==category,BLUE)
	for i in PER_PAGE:
		var id:="Case"+str(i)
		var b:Button=controls[id]
		b.visible=i+first<rows.size()
		if b.visible:
			var row:Array=rows[i+first]
			var active:=not blind and sim.faults.has(row[0])
			var prefix:="ON   " if active else ("×   " if blind and _visited.has(row[0]) else "")
			b.text=prefix+row[1]
			mark(id,chosen==i+first or active,ORANGE if chosen==i+first else RED)
	controls.Prev.disabled=first==0
	controls.Next.disabled=first+PER_PAGE>=rows.size()
	var active:=sim.faults.has(_row()[0]) and not blind
	controls.Toggle.text="Check answer" if blind else ("Repair fault" if active else "Apply fault")
	mark("Toggle",true,BLUE if blind else (GREEN if active else ORANGE))
	controls.Exercise.text="Reveal cause" if blind else "Mystery case"
	controls.Repair.disabled=blind or sim.fault_count()==0
	queue_redraw()


func _draw() -> void:
	panel(0,83,500,719)
	var first:=floori(float(chosen)/PER_PAGE)*PER_PAGE
	var count:int=Cases.CASES[category].size()
	word("%d–%d of %d"%[first+1,mini(first+PER_PAGE,count),count],166,752,170,22,MUTED,true,1)
	panel(516,83,834,719)
	var item:=_row()
	var blind:=mystery!=""
	var active:=not blind and sim.faults.has(item[0])
	heading("Candidate cause" if blind else ("Applied" if active else "Ready to apply"),544,127,470,RED if active else BLUE)
	word("%02d   /   %02d"%[chosen+1,count],1130,127,188,23,MUTED,true,2)
	word(item[1],544,191,775,43,TEXT,true)
	paragraph(item[2],544,253,770,25,TEXT)
	heading("Try this",544,344,750,ORANGE)
	paragraph(item[3],544,389,767,24)
	rule(544,576,773)
	heading("Diagnosis   /   %d tried"%attempts if blind else "Training   /   %d applied"%sim.fault_count(),544,609,741)
	paragraph(_feedback if _feedback!="" else "Start a warm engine with one hidden fault, then use the scope and codes to identify the cause.",544,648,766,22)
