## Meter, scope, breakout box and hand repairs on the wiring. The faces show
## each connector as the factory views in 8W-80 do. Touch a cavity, then put
## a lead on it.
extends "res://scripts/ui/lab/surface.gd"

const Loom = preload("res://scripts/circuits/loom.gd")
const Dvom = preload("res://scripts/circuits/dvom.gd")
const Guide = preload("res://scripts/circuits/guide.gd")
const Hands = preload("res://scripts/circuits/repairs.gd")
const Trace = preload("res://scripts/circuits/lab_scope.gd")

enum {METER,SCOPE,DROP,REPAIR,GUIDED,PRACTICE}
const MODES := ["Meter","Scope","Voltage drop","Repair","Guided tests","Practice"]
const GROUPS := ["Sensors","Outputs","PCM","Power","Body"]
const PLACES := [
	["MAP","TIP","TPS","ECT","IAT","CKP","CMP","KS","O2F","O2R","OPS","VSS","AAT","BTS","PSP"],
	["INJ1","INJ2","INJ3","INJ4","COIL","IAC","PURGE","SURGE","WG","TIPS","PUMP","FAN","GEN","NVLD","ACC"],
	["PCM1","PCM2","PCM3","#","#inline","#pinout"],
	["battery","studs","fuses","grounds","splices","IGN","@ASD","@FPR","@STR","@ACR","@FLR","@FHR","@FCR"],
	["C101","C103","C104","C105","DLC","BRK","CLU","ACH","ACL"]]
const SHORT := {"MAP":"MAP","TIP":"TIP","TPS":"Throttle","ECT":"Coolant","IAT":"Inlet air","CKP":"Crank","CMP":"Cam","KS":"Knock",
	"O2F":"O₂ front","O2R":"O₂ rear","OPS":"Oil switch","VSS":"Speed","AAT":"Outside air","BTS":"Battery temp","PSP":"P/S switch",
	"COIL":"Coil","IAC":"Idle valve","PURGE":"Purge valve","SURGE":"Surge valve","WG":"Wastegate","TIPS":"TIP valve","PUMP":"Fuel pump",
	"FAN":"Fans","GEN":"Generator","NVLD":"Leak detect","ACC":"A/C clutch","#":"No box","#inline":"Box in line","#pinout":"Box, PCM out",
	"battery":"Battery","studs":"Studs","fuses":"Fuses","grounds":"Grounds","splices":"Splices","IGN":"Key switch","@ASD":"ASD relay",
	"@FPR":"Pump relay","@STR":"Start relay","@ACR":"A/C relay","@FLR":"Fan low","@FHR":"Fan high","@FCR":"Fan control","DLC":"Scan plug",
	"BRK":"Brake switch","CLU":"Clutch","ACH":"A/C high","ACL":"A/C low"}
const DIALS := ["DC V","AC V","Ohms","Beep","Amps","Hz","Duty"]
const RED_LEAD := Color("ff5f57")
const BLACK_LEAD := Color("b7c4d0")
const LEFT := 620.
const RIGHT := 634.
const FACE_TOP := 502.
const CASES := 200

var mode:=METER
var group:=0
var place:="TPS"
var spot:="TPS.2"
var circuit:=0
var test:=0
var channel:=0
var gauge:=18
var amps:=20
var breaking:=false # Repair page: make faults in place of mending them
var case_number:=1
var _pads:=[] # [Rect2, node]
var _wired:={}
var _message:=""
var _reading:={}
var _traces:=[]
var _next_trace:=0.
var _drops:=[]
var _judged:={}
var _seen:={} # Places where leads have been, for the practice score


func build() -> void:
	for w in Loom.WIRES:
		_wired[w[3]]=true
		_wired[w[4]]=true
	for i in MODES.size(): button("Mode"+str(i),MODES[i],i*227,0,215,64,_change.bind(i),24)
	for i in GROUPS.size(): button("Set"+str(i),GROUPS[i],i*125,82,120,56,_group.bind(i),22)
	for i in 15: button("Place"+str(i),"",(i%3)*208,148+floori(i/3.)*60,204,54,_visit.bind(i),21)
	for i in 18: button("Circuit"+str(i),"",(i%3)*208,82+floori(i/3.)*60,204,54,_circuit.bind(i),20)
	button("Plug","Unplug",0,740,196,58,_plug,23)
	button("Show","Find in 3D",206,740,196,58,_show,23)
	button("Back","‹",412,740,99,58,_step.bind(-1),30)
	button("Ahead","›",521,740,99,58,_step.bind(1),30)
	# Meter
	for i in DIALS.size(): button("Dial"+str(i),DIALS[i],RIGHT+i*102.8,338,99,58,_dial.bind(i),22)
	button("Red","Red lead here",RIGHT,410,232,60,_lead.bind(0),23)
	button("Black","Black lead here",RIGHT+242,410,232,60,_lead.bind(1),23)
	button("Clamp","Clamp this wire",RIGHT+484,410,232,60,_lead.bind(2),23)
	button("Ground","Black to battery −",RIGHT,540,232,56,_ground,21)
	button("Hold","Hold",RIGHT+242,540,232,56,_hold,23)
	button("Zero","Reset min/max",RIGHT+484,540,232,56,func(): sim.wiring.meter.reset(),22)
	# Scope
	for i in 4: button("Channel"+str(i),"CH %d"%(i+1),RIGHT+i*92,490,88,56,_channel.bind(i),22)
	button("Tip","Lead here",RIGHT+372,490,168,56,_scope_lead.bind(0),22)
	button("Return","Ground here",RIGHT+548,490,168,56,_scope_lead.bind(1),22)
	button("Around","Clamp here",RIGHT+372,554,168,56,_scope_lead.bind(2),22)
	button("Remove","Remove",RIGHT+548,554,168,56,_scope_lead.bind(3),22)
	button("Slower","–",RIGHT,554,66,56,_sweep.bind(1),30)
	button("Faster","+",RIGHT+210,554,66,56,_sweep.bind(-1),30)
	button("Freeze","Hold",RIGHT+284,554,80,56,_freeze,21)
	button("Edge","Trigger",RIGHT+500,740,216,58,_edge,22)
	# Voltage drop
	button("From","Start here",RIGHT,82,232,58,_lead.bind(0),23)
	button("To","End here",RIGHT+242,82,232,58,_lead.bind(1),23)
	button("Swap","Swap ends",RIGHT+484,82,232,58,_swap,23)
	# Repair
	var work:=[["Look","Look"],["Wiggle","Wiggle"],["Seat","Push plug home"],["Solder","Solder splice"],["Crimp","Crimp splice"],["Twist","Twist and tape"],
		["Wire","New wire"],["Thinner","Gauge  –"],["Thicker","Gauge  +"],["Terminal","New terminal"],["Clean","Clean contact"],["Part","New part"],
		["Relay","New relay"],["Fuse","New fuse"],["Size","Fuse size"]]
	for i in work.size(): button(work[i][0],work[i][1],RIGHT+(i%3)*242,250+floori(i/3.)*62,232,56,_work.bind(work[i][0]),22)
	var harm:=[["Cut","Cut the wire"],["Corrode","Corrode it, 4 Ω"],["Chafe","Short to ground"],["Touch","Short to a feed"],["Spread","Loose terminal"],["Pull","Terminal out"],
		["Dirty","Corrode contact"],["Coil","Open relay coil"],["Burn","Burnt contacts"],["Winding","Open winding"],["Blow","Blow the fuse"],["Undo","Undo all faults"]]
	for i in harm.size(): button(harm[i][0],harm[i][1],RIGHT+(i%3)*242,250+floori(i/3.)*62,232,56,_harm.bind(harm[i][0]),22)
	button("Side","Make faults",RIGHT+484,740,232,58,_side,22)
	# Guided tests
	for i in 6: button("Step"+str(i),"",RIGHT+floori(i%2)*361,82+floori(i/2.)*60,355,54,_test.bind(i),21)
	button("Prepare","Set it up",RIGHT,740,232,58,_prepare,23)
	button("Drops","Voltage-drop table",RIGHT+242,740,232,58,_change.bind(DROP),21)
	button("Later","Next test",RIGHT+484,740,232,58,_later,23)
	# Practice
	button("Fewer","–",RIGHT+18,300,72,60,_case.bind(-1),30)
	button("More","+",RIGHT+252,300,72,60,_case.bind(1),30)
	button("Begin","Start this case",RIGHT+344,300,356,60,_begin,24)
	button("Reveal","Show the fault",RIGHT+344,372,356,60,_reveal,24)
	_layout()
	_change(METER)


func _change(which:int) -> void:
	if mode==GUIDED and which!=GUIDED and which!=DROP and sim: Guide.leave(sim)
	mode=which
	var own:={METER:["Red","Black","Clamp","Ground","Hold","Zero"],SCOPE:["Tip","Return","Around","Remove","Slower","Faster","Freeze","Edge"],
		DROP:["From","To","Swap"],GUIDED:["Prepare","Drops","Later"],PRACTICE:["Fewer","More","Begin","Reveal"]}
	for list in own.values():
		for id in list: controls[id].visible=id in own.get(mode,[])
	for i in DIALS.size(): controls["Dial"+str(i)].visible=mode==METER
	for i in 4: controls["Channel"+str(i)].visible=mode==SCOPE
	for i in GROUPS.size(): controls["Set"+str(i)].visible=mode!=GUIDED
	for i in MODES.size(): mark("Mode"+str(i),i==mode,BLUE)
	_message=""
	_next_trace=0.
	_offer()
	refresh()


## The lab closes. Leads stay where they are, but nobody reads them.
func stop() -> void:
	Guide.leave(sim)
	sim.wiring.open=false


func _group(i:int) -> void:
	group=i
	_go(PLACES[i][0])


func _visit(slot:int) -> void:
	var id:String=PLACES[group][slot]
	if id.begins_with("#"):
		sim.wiring.connect_box(id.trim_prefix("#"))
		message.emit({"":"Breakout box removed.","inline":"Box in line. The PCM still runs the engine and every cavity can be probed.",
			"pinout":"Box in place of the PCM. The engine can't run. Measure the wires from here to each part."}[id.trim_prefix("#")])
		refresh()
		return
	_go(id)


func _go(id:String,at:="") -> void:
	if id.begins_with("#"): return
	place=id
	for i in PLACES.size():
		if id in PLACES[i]: group=i
	spot=at
	_layout()
	if spot=="" or not _has(spot):
		spot=_pads[0][1]
		# Start on the signal where the connector has one.
		for p in _pads:
			if p[1] in [id+".2",id+".4"] and id in ["TPS","ECT","O2F","O2R"]: spot=p[1]
	gauge=_wire_here()[1] if not _wire_here().is_empty() else gauge
	_message=""
	_offer()
	refresh()


func _has(node:String) -> bool:
	for p in _pads:
		if p[1]==node: return true
	return false


func _wire_here() -> Array:
	var row:=_row()
	return [row,Loom.WIRES[row][1]] if row>=0 else []


## Wire that ends at the chosen cavity.
func _row() -> int:
	var node:=spot.trim_suffix("c") if spot.contains(".") and not spot.begins_with("BAT") else spot
	return Hands.wiring_row(node)


## [node, label] rows of the place on show. Empty cavities carry no node.
func _face() -> Array:
	var rows:=[]
	match place:
		"battery": return [[["BAT.+","+ post"],["BAT.+c","+ clamp"]],[["BAT.-","− post"],["BAT.-c","− clamp"]],[["ENGINE","Engine"],["BODY","Body"]]]
		"studs": return [[["GEN.B","Generator"],["STA.B","Starter +"],["STA.S","Solenoid"]],[["PDC.B","PDC stud"],["ENGINE","Engine"],["BODY","Body"]]]
		"fuses":
			var feed:=[]
			var out:=[]
			for f in Loom.FUSES:
				feed.append([f+".a",f.trim_prefix("F")])
				out.append([f+".b",f.trim_prefix("F")])
			return [feed,out]
		"grounds":
			var list:=[]
			for g in Loom.GROUNDS: list.append([g,g])
			return [list.slice(0,3),list.slice(3),[["ENGINE","Engine"],["BODY","Body"]]]
		"splices":
			var list:=[]
			for n in Loom.SPLICES: list.append([n,n])
			for i in range(0,list.size(),5): rows.append(list.slice(i,i+5))
			return rows
	if place.begins_with("@"):
		var r:Array=Loom.RELAYS[place.trim_prefix("@")]
		var names:=["86","85","30","87","87A"]
		var socket:=[]
		var blades:=[]
		for k in 5:
			var n:="PDC.%d"%r[k+1]
			socket.append([n if _wired.has(n) else "",names[k]])
			blades.append([n+"c",names[k]])
		return [socket,blades] if sim.wiring.unplugged.has(place) else [socket]
	if Loom.JOINTS.has(place):
		for end in ["","e"]:
			for line in Loom.JOINTS[place][2]:
				var out:=[]
				for pin in line:
					var n:="%s.%d%s"%[place,pin,end]
					out.append([n if _wired.has(n) else "",str(pin)])
				rows.append(out)
		return rows
	for line in Loom.PLUGS[place][2]:
		var out:=[]
		for pin in line:
			var n:="%s.%d"%[place,pin]
			out.append([n if _wired.has(n) else "",str(pin)])
		rows.append(out)
	if sim.wiring.unplugged.has(place) and rows.size()<=2 and not place in ["IGN","DLC"]:
		for line in Loom.PLUGS[place][2]:
			var out:=[]
			for pin in line:
				var n:="%s.%d"%[place,pin]
				out.append([n+"c" if _wired.has(n) else "",str(pin)])
			rows.append(out)
	return rows


func _layout() -> void:
	_pads.clear()
	var rows:=_face()
	var most:=1
	for r in rows: most=maxi(most,r.size())
	var wide:=minf(96. if most<8 else 74.,(LEFT-36.)/most-4.)
	if place in ["battery","studs","grounds"]: wide=150.
	var tall:=minf(76. if rows.size()<3 else 58.,226./rows.size()-4.)
	if most<5 and rows.size()<3 and not place in ["battery","studs","grounds"]: wide=112.
	var y:=FACE_TOP+(226.-rows.size()*(tall+4.))*.5
	for r:Array in rows:
		var x:=(LEFT-r.size()*(wide+4.)+4.)*.5
		for p in r:
			if p[0]!="": _pads.append([Rect2(x,y,wide,tall),p[0],p[1]])
			else: _pads.append([Rect2(x,y,wide,tall),"",p[1]])
			x+=wide+4.
		y+=tall+4.
	var filled:=_pads.filter(func(p:Array) -> bool: return p[1]!="")
	_blank=_pads.filter(func(p:Array) -> bool: return p[1]=="")
	_pads=filled

var _blank:=[]


func _gui_input(event:InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed): return
	if event.position.x>LEFT or event.position.y<FACE_TOP-8. or event.position.y>FACE_TOP+234.: return
	# The nearest cavity wins, so a finger need not hit a small one exactly.
	var best:=44.
	var hit:=""
	for p in _pads:
		var r:Rect2=p[0]
		var d:float=event.position.distance_to(event.position.clamp(r.position,r.end))
		if d<best:
			best=d
			hit=p[1]
	if hit=="": return
	spot=hit
	if not _wire_here().is_empty(): gauge=_wire_here()[1]
	_message=""
	_offer()
	refresh()
	accept_event()


func _step(by:int) -> void:
	if _pads.is_empty(): return
	var at:=0
	for i in _pads.size():
		if _pads[i][1]==spot: at=i
	spot=_pads[posmod(at+by,_pads.size())][1]
	if not _wire_here().is_empty(): gauge=_wire_here()[1]
	_message=""
	_offer()
	refresh()


func _plug() -> void:
	var w=sim.wiring
	var out:bool=not w.unplugged.has(place)
	w.unplug(place,out)
	_layout()
	if not _has(spot): spot=_pads[0][1]
	refresh()


func _show() -> void:
	inspect.emit(_view())


func _view() -> String:
	if Loom.PLUGS.has(place): return Loom.PLUGS[place][3]
	if place.begins_with("@") or place=="fuses": return "OpenPDC"
	return {"battery":"BatteryPack","studs":"Alternator"}.get(place,"")


# --- leads ------------------------------------------------------------------

func _count(what:String) -> void:
	if not _seen.has(what):
		_seen[what]=true
		sim.wiring.hands.readings+=1


func _lead(which:int) -> void:
	var m=sim.wiring.meter
	match which:
		0: m.red=spot
		1: m.black=spot
		2:
			if _row()<0:
				message.emit("No single wire ends here. Pick a cavity.")
				return
			m.clamp=_row()
			m.mode=Dvom.AMPS
	m.reset()
	_count("%s %s %d %d"%[m.red,m.black,m.clamp,m.mode])
	refresh()


func _ground() -> void:
	sim.wiring.meter.black="BAT.-"
	sim.wiring.meter.reset()
	refresh()


func _swap() -> void:
	var m=sim.wiring.meter
	var a:String=m.red
	m.red=m.black
	m.black=a
	m.reset()
	refresh()


func _dial(i:int) -> void:
	sim.wiring.meter.mode=i
	sim.wiring.meter.hold=false
	sim.wiring.meter.reset()
	refresh()


func _hold() -> void:
	sim.wiring.meter.hold=not sim.wiring.meter.hold
	refresh()


func _channel(i:int) -> void:
	channel=i
	refresh()


func _scope_lead(what:int) -> void:
	var s=sim.wiring.scope
	match what:
		0:
			s.leads[channel][0]=spot
			if s.leads[channel][1]=="": s.leads[channel][1]="BAT.-"
			s.clamps[channel]=-1
		1:
			s.leads[channel][1]=spot
			s.clamps[channel]=-1
		2:
			if _row()<0:
				message.emit("No single wire ends here. Pick a cavity.")
				return
			s.clamps[channel]=_row()
			s.leads[channel]=["",""]
		3:
			s.clamps[channel]=-1
			s.leads[channel]=["",""]
	if s.leads[s.trigger][0]=="" and s.clamps[s.trigger]<0: s.trigger=channel
	s._roll.clear()
	_count("scope %s %d"%[s.leads[channel],s.clamps[channel]])
	_next_trace=0.
	refresh()


func _sweep(by:int) -> void:
	var s=sim.wiring.scope
	s.sweep=clampi(s.sweep+by,0,Trace.SWEEPS.size()+Trace.ROLLS.size()-1)
	_next_trace=0.
	refresh()


func _freeze() -> void:
	sim.wiring.scope.held=not sim.wiring.scope.held
	refresh()


func _edge() -> void:
	var s=sim.wiring.scope
	if s.rising: s.rising=false
	else:
		s.rising=true
		for k in range(1,5):
			var c:int=(s.trigger+k)%4
			if s.leads[c][0]!="" or s.clamps[c]>=0:
				s.trigger=c
				break
	_next_trace=0.
	refresh()


# --- repair -------------------------------------------------------------------

## Show only the work that makes sense at the chosen place.
func _offer() -> void:
	if controls.is_empty() or not controls.has("Undo"): return
	var row:=_row()>=0
	var plug:=Loom.PLUGS.has(place) or Loom.JOINTS.has(place)
	var ends:=place=="grounds" and spot.begins_with("G") or spot in ["BAT.+","BAT.-","BAT.+c","BAT.-c"]
	var socket:=place.begins_with("@")
	var fuse:=place=="fuses"
	var part:=Loom.LOADS.has(place)
	var mend:={"Look":true,"Wiggle":row,"Seat":plug,"Solder":row,"Crimp":row,"Twist":row,"Wire":row,"Thinner":row,"Thicker":row,
		"Terminal":row and (plug or socket),"Clean":ends,"Part":part,"Relay":socket,"Fuse":fuse,"Size":fuse}
	var harm:={"Cut":row,"Corrode":row,"Chafe":row and not ends,"Touch":row and not ends,"Spread":row and plug,"Pull":row and plug,
		"Dirty":ends,"Coil":socket,"Burn":socket,"Winding":part,"Blow":fuse,"Undo":true}
	var on:=mode==REPAIR
	controls.Side.visible=on and not sim.wiring.hands.case_on
	if sim.wiring.hands.case_on: breaking=false
	for id in mend:
		controls[id].visible=on and not breaking
		controls[id].disabled=not mend[id]
	for id in harm:
		controls[id].visible=on and breaking
		controls[id].disabled=not harm[id]
	controls.Side.text="Back to repairs" if breaking else "Make faults"
	mark("Side",breaking,RED)


func _node() -> String:
	return spot.trim_suffix("c") if not spot.begins_with("BAT") else spot


func _done(result:Dictionary) -> void:
	# In a practice case only a new measurement tells whether it helped.
	if sim.wiring.hands.case_on: _message=result.text+". Now measure again."
	else: _message=result.text+(". The fault is gone." if result.helped else ". That was not the fault.")
	_layout()
	_offer()
	refresh()


func _work(what:String) -> void:
	var h=sim.wiring.hands
	var row:=_row()
	match what:
		"Look":
			_message=h.look(_node().trim_suffix("c") if spot.begins_with("BAT") else _node(),sim)
			_count("look "+spot)
			refresh()
		"Wiggle":
			var hit:bool=h.wiggle(_node())
			_message="Moved the harness here. "+("The reading jumps." if hit else "The reading stays still.")
			_count("wiggle "+spot)
			refresh()
		"Seat": _done(h.seat(place,sim))
		"Solder","Crimp","Twist": _done(h.splice(row,what.to_lower(),sim))
		"Wire": _done(h.rewire(row,gauge,sim))
		"Thinner","Thicker":
			var at:=Hands.GAUGES.find(gauge)
			gauge=Hands.GAUGES[clampi(at+(-1 if what=="Thinner" else 1),0,Hands.GAUGES.size()-1)]
			refresh()
		"Terminal": _done(h.terminal(_node(),sim))
		"Clean": _done(h.clean(spot.trim_suffix("c") if spot.begins_with("BAT") else spot,sim))
		"Part": _done(h.part(place,sim))
		"Relay": _done(h.relay(place.trim_prefix("@"),sim))
		"Fuse": _done(h.fuse(spot.get_slice(".",0),amps,sim))
		"Size":
			var sizes:=[10,15,20,25,30,40,50,60]
			amps=sizes[(sizes.find(amps)+1)%sizes.size()]
			refresh()


func _harm(what:String) -> void:
	var w=sim.wiring
	var node:=_node()
	match what:
		"Cut": w.fault("open",node)
		"Corrode": w.fault("ohms",node,4.)
		"Chafe": w.fault("ground",node,"BODY")
		"Touch": w.fault("power",node,"S123" if Loom.WIRES[_row()][1]>=18 else "S106")
		"Spread": w.fault("loose",node,.03)
		"Pull": w.fault("pin",node,INF)
		"Dirty":
			if spot.begins_with("BAT"): w.fault("post",spot.trim_suffix("c"),.05)
			else: w.fault("earth",spot,.4)
		"Coil": w.fault("relay",place.trim_prefix("@"),"coil")
		"Burn": w.fault("relay",place.trim_prefix("@"),"open")
		"Winding": w.fault("winding",place if Loom.LOADS[place].size()==1 else place+".0",INF)
		"Blow": w.fault("fuse",spot.get_slice(".",0))
		"Undo":
			w.repair()
			_message="All wiring faults and repairs removed."
			refresh()
			return
	_message=w.describe(w.faults[-1])+"."
	refresh()


func _side() -> void:
	breaking=not breaking
	_offer()
	refresh()


# --- guided tests and practice --------------------------------------------------

func _circuit(i:int) -> void:
	circuit=i
	_test(0)


func _test(i:int) -> void:
	var list:=Guide.of(Guide.circuits()[circuit])
	test=clampi(i,0,list.size()-1)
	_judged={}
	_aim(list[test][6])


## Show where the red lead goes. The terminals of a part can only be reached
## with its plug off, so until then the harness side stands in.
func _aim(node:String) -> void:
	var at:=_place_of(node)
	_go(at,node)
	if spot!=node: _go(at,node.trim_suffix("c"))


static func _place_of(node:String) -> String:
	var id:=node.get_slice(".",0)
	if node.begins_with("BAT"): return "battery"
	if node in ["GEN.B","STA.B","STA.S","PDC.B","ENGINE","BODY"]: return "studs"
	if id=="PDC":
		for r in Loom.RELAYS:
			if int(node.get_slice(".",1)) in Loom.RELAYS[r].slice(1): return "@"+r
	if Loom.FUSES.has(id): return "fuses"
	if Loom.GROUNDS.has(node): return "grounds"
	if Loom.SPLICES.has(node): return "splices"
	return id


func _current() -> Array:
	return Guide.of(Guide.circuits()[circuit])[test]


func _prepare() -> void:
	Guide.prepare(_current(),sim)
	sim.paused=false
	_aim(_current()[6])
	_judged={}


func _later() -> void:
	var list:=Guide.of(Guide.circuits()[circuit])
	if test<list.size()-1: _test(test+1)
	else: _circuit((circuit+1)%Guide.circuits().size())


func _case(by:int) -> void:
	case_number=posmod(case_number-1+by,CASES)+1
	refresh()


func _begin() -> void:
	var h=sim.wiring.hands
	if h.case_on and not h.solved and not h.log.is_empty() and _message!="again":
		_message="again"
		message.emit("Press again to drop the current case.")
		return
	if not sim.running and not sim.faults.is_empty():
		message.emit("Repair the faults on the Faults page first.")
		return
	sim.repair_all()
	sim.clear_codes()
	if not sim.soak(true):
		message.emit(sim.reason)
		return
	h.begin_case(case_number)
	sim.paused=false
	_seen.clear()
	_message=""
	message.emit("One fault is hidden in the wiring. Test first, then repair one thing.")
	refresh()


func _reveal() -> void:
	var h=sim.wiring.hands
	if not h.case_on: return
	if sim.wiring.secret.is_empty():
		h.end_case()
		_message="Case closed."
	else:
		var item:Array=sim.wiring.secret[0]
		var node:=str(item[1])
		_go("@"+node if item[0]=="relay" else _place_of(node),node if item[0]!="relay" else "")
		_message="It was: "+sim.wiring.describe(item)+"."
		h.end_case()
	refresh()


# --- readings ---------------------------------------------------------------------

func refresh() -> void:
	if sim==null or controls.size()<60: return
	var w=sim.wiring
	var m=w.meter
	if not w.open or w.bench.net.volts.size()!=w.bench.net.names.size():
		# The loom rests while nobody measures. Wake it before reading.
		w.open=true
		w.solve(sim)
	for i in GROUPS.size(): mark("Set"+str(i),i==group,BLUE)
	for i in 15:
		var b:Button=controls["Place"+str(i)]
		b.visible=mode!=GUIDED and i<PLACES[group].size()
		if not b.visible: continue
		var id:String=PLACES[group][i]
		b.text=("Injector "+id.right(1)) if id.begins_with("INJ") else ("PCM C"+id.right(1) if id.begins_with("PCM") else str(SHORT.get(id,id)))
		var out:bool=w.unplugged.has(id)
		mark("Place"+str(i),id==place or (id.begins_with("#") and w.box==id.trim_prefix("#")) or out,YELLOW if out and id!=place else ORANGE)
	var names:=Guide.circuits()
	for i in 18:
		var b:Button=controls["Circuit"+str(i)]
		b.visible=mode==GUIDED and i<names.size()
		if b.visible:
			b.text=names[i]
			mark("Circuit"+str(i),i==circuit)
	var plug:=Loom.PLUGS.has(place) or Loom.JOINTS.has(place) or place.begins_with("@")
	controls.Plug.disabled=not plug
	controls.Plug.text=("Put it back" if place.begins_with("@") else "Plug in") if w.unplugged.has(place) else ("Pull relay" if place.begins_with("@") else "Unplug")
	mark("Plug",w.unplugged.has(place),YELLOW)
	controls.Show.disabled=_view()==""
	for i in DIALS.size(): mark("Dial"+str(i),i==m.mode)
	mark("Hold",m.hold)
	controls.Clamp.disabled=_row()<0
	controls.Around.disabled=_row()<0
	for i in 4: mark("Channel"+str(i),i==channel,Trace.COLORS[i])
	mark("Freeze",w.scope.held)
	controls.Edge.text="Trigger CH %d  %s"%[w.scope.trigger+1,"up" if w.scope.rising else "down"]
	controls.Edge.disabled=w.scope.rolling()
	controls.Slower.disabled=w.scope.sweep>=Trace.SWEEPS.size()+Trace.ROLLS.size()-1
	controls.Faster.disabled=w.scope.sweep<=0
	controls.Wire.text="New %d-gauge wire"%gauge
	controls.Fuse.text="Fit %d A fuse"%amps
	controls.Seat.disabled=not (Loom.PLUGS.has(place) or Loom.JOINTS.has(place))
	var tests:=Guide.of(names[circuit])
	for i in 6:
		var b:Button=controls["Step"+str(i)]
		b.visible=mode==GUIDED and i<tests.size()
		if b.visible:
			b.text=tests[i][2]
			mark("Step"+str(i),i==test,BLUE)
	controls.Begin.text="Start case %d"%case_number
	controls.Reveal.disabled=not w.hands.case_on
	controls.Reveal.text="Close the case" if w.hands.case_on and w.secret.is_empty() else "Show the fault"
	_measure()
	queue_redraw()


func _measure() -> void:
	var w=sim.wiring
	match mode:
		METER: _reading=w.meter.read(w.bench)
		GUIDED:
			_reading=w.meter.read(w.bench) if w.meter.red==_current()[6] and w.meter.black==_current()[7] and w.meter.mode==_current()[5] else {}
			_judged=Guide.judge(_current(),_reading)
		DROP:
			_drops=w.hands.drops(w.meter.red,w.meter.black) if w.meter.red!="" and w.meter.black!="" else []
		SCOPE:
			var now:=Time.get_ticks_msec()*.001
			if now<_next_trace or not w.scope.active(): return
			w.scope.spark=sim.pcm.advance_deg
			w.scope.seal=PackedFloat64Array(sim.burn.compression)
			w.scope.ripple=_pulses()
			var began:=Time.get_ticks_usec()
			_traces=w.scope.capture(w.bench,sim.state.crank_deg,maxf(.02,now-_traced) if not sim.paused else 0.)
			_traced=now
			# Leave the screen most of the time on a slow phone.
			_next_trace=now+maxf(.05 if w.scope.rolling() else .11,(Time.get_ticks_usec()-began)*4e-6)

var _traced:=0.
var waves:Object # The running wave model, set by the lab


## Plenum pulses for the pressure sensor, without their mean.
func _pulses() -> PackedFloat32Array:
	if waves==null or waves.shown.is_empty() or not sim.running: return PackedFloat32Array()
	var out:PackedFloat32Array=waves.shown.pulses.duplicate()
	var mean:=0.
	for v in out: mean+=v
	mean/=maxi(1,out.size())
	for i in out.size(): out[i]-=mean
	return out


# --- drawing ------------------------------------------------------------------------

func _name(node:String) -> String:
	return "—" if node=="" else Loom.label(node)


## Short name for table rows
static func _brief(node:String) -> String:
	var id:=Loom.plug_of(node)
	var pin:=node.get_slice(".",1).trim_suffix("e").trim_suffix("c") if node.contains(".") else ""
	if node.begins_with("BAT") or pin.is_empty() or node in ["PDC.B","GEN.B","STA.B","STA.S"]: return Loom.label(node)
	if id=="PDC": return "PDC cavity "+pin
	if id.begins_with("PCM"): return "PCM C%s cavity %s"%[id.right(1),pin]
	if Loom.FUSES.has(id): return Loom.FUSES[id][0]
	if Loom.JOINTS.has(id): return id+" cavity "+pin
	return str(SHORT.get(id,Loom.PLUGS[id][0] if Loom.PLUGS.has(id) else Loom.label(node)))+" cavity "+pin


func _draw() -> void:
	_draw_face()
	match mode:
		METER: _draw_meter()
		SCOPE: _draw_scope()
		DROP: _draw_drops()
		REPAIR: _draw_repair()
		GUIDED: _draw_guided()
		PRACTICE: _draw_practice()


static func _ink(back:Color) -> Color:
	return INK if back.get_luminance()>.42 else TEXT


func _draw_face() -> void:
	panel(0,452,LEFT,280)
	var title:String=SHORT.get(place,place)
	var page:=""
	if Loom.PLUGS.has(place):
		title=Loom.PLUGS[place][0]
		page=Loom.PLUGS[place][5]+"  ·  "+Loom.PLUGS[place][4]
	elif Loom.JOINTS.has(place):
		title=Loom.JOINTS[place][0]
		page="Body half above, engine half below  ·  "+Loom.JOINTS[place][3]
	elif place.begins_with("@"):
		title=Loom.RELAYS[place.trim_prefix("@")][0]
		page="Socket above, relay blades below" if sim.wiring.unplugged.has(place) else "Socket in the power distribution center"
	elif place=="fuses": page="Feed side above, load side below"
	elif place=="splices": page="8W-70"
	elif place=="grounds": page="8W-15"
	word(title,16,474,240,25,TEXT,true)
	word(page,262,474,342,18,MUTED,false,2)
	for p in _blank:
		draw_style_box(_style(PANEL,BORDER,8),p[0])
		word(p[2],p[0].position.x,p[0].get_center().y,p[0].size.x,18,BORDER,true,1)
	var m=sim.wiring.meter
	var s=sim.wiring.scope
	for p in _pads:
		var r:Rect2=p[0]
		var node:String=p[1]
		var wires:=Loom.wires_at(node.trim_suffix("c") if node.contains(".") and not node.begins_with("BAT") else node)
		var fill:=PANEL2
		var stripe:=PANEL2
		if not wires.is_empty() and not place in ["splices","grounds"]:
			var c:=Loom.color_of(Loom.WIRES[wires[0]][2])
			fill=c[0]
			stripe=c[1]
		if node.ends_with("c") and not node.begins_with("BAT"):
			fill=Color("5d6a75")
			stripe=fill
		draw_style_box(_style(fill,TEXT if node==spot else BORDER,8,3 if node==spot else 1),r)
		if stripe!=fill: draw_rect(Rect2(r.position.x+6,r.end.y-13,r.size.x-12,6),stripe)
		word(p[2],r.position.x+3,r.get_center().y-(4 if stripe!=fill else 0),r.size.x-6,23 if r.size.x<120 else 21,_ink(fill),true,1)
		var tags:=[]
		if mode!=SCOPE:
			if node==m.red: tags.append(["R" if mode!=DROP else "A",RED_LEAD])
			if node==m.black: tags.append(["B",BLACK_LEAD])
			if m.clamp>=0 and m.clamp in wires and m.mode==Dvom.AMPS: tags.append(["C",YELLOW])
		else:
			for c in 4:
				if s.leads[c][0]==node: tags.append([str(c+1),Trace.COLORS[c]])
				elif s.leads[c][1]==node: tags.append([str(c+1),BLACK_LEAD])
				elif s.clamps[c]>=0 and s.clamps[c] in wires: tags.append([str(c+1),Trace.COLORS[c]])
		for i in tags.size():
			var at:=r.position+Vector2(r.size.x-9-i*22,7)
			draw_circle(at,11.5,INK,true,-1,true)
			draw_circle(at,9.5,tags[i][1],true,-1,true)
			word(tags[i][0],at.x-10,at.y,20,16,INK,true,1)


## Everything that copper joins to the chosen cavity.
func _circuit_lines(node:String) -> Array:
	var start:=node.trim_suffix("c") if node.contains(".") and not node.begins_with("BAT") else node
	var out:=[]
	var seen:={}
	var edge:=[start]
	while not edge.is_empty() and out.size()<9:
		var at:String=edge.pop_front()
		for i in Loom.wires_at(at):
			if seen.has(i): continue
			seen[i]=true
			var w:Array=Loom.WIRES[i]
			var other:String=w[4] if w[3]==at else w[3]
			out.append([i,at,other])
			if Loom.SPLICES.has(other): edge.append(other)
			elif Loom.JOINTS.has(Loom.plug_of(other)): edge.append(other.trim_suffix("e") if other.ends_with("e") else other+"e")
	return out


func _swatch(code:String,x:float,y:float) -> void:
	var c:=Loom.color_of(code)
	draw_rect(Rect2(x,y-8,30,16),c[0])
	if c[1]!=c[0]: draw_rect(Rect2(x,y-2,30,5),c[1])
	draw_rect(Rect2(x,y-8,30,16),BORDER,false,1.)


func _draw_circuit(y:float,most:int) -> void:
	heading(_name(spot),RIGHT+20,y,676,ORANGE)
	y+=34
	var lines:=_circuit_lines(spot)
	if lines.is_empty(): word("No wire ends here.",RIGHT+20,y,676,21,MUTED)
	for i in mini(most,lines.size()):
		var row:int=lines[i][0]
		_swatch(Loom.WIRES[row][2],RIGHT+20,y)
		word("%s %d %s"%[Loom.WIRES[row][0],sim.wiring.gauges.get(row,Loom.WIRES[row][1]),Loom.WIRES[row][2]],RIGHT+60,y,176,20,TEXT,true)
		var from:String=lines[i][1]
		word(("" if i==0 or from==spot else (from if Loom.SPLICES.has(from) else _name(from))+"  ")+"→  "+_name(lines[i][2]),RIGHT+242,y,458,20,MUTED)
		y+=29


func _draw_meter() -> void:
	var m=sim.wiring.meter
	panel(RIGHT,82,716,244,INK)
	var out:=_reading
	if out.is_empty(): return
	var tint:=TEXT if out.valid else MUTED
	word(Dvom.MODES[m.mode][1].to_upper(),RIGHT+24,112,330,21,MUTED,true)
	if m.hold: word("HOLD",RIGHT+520,112,172,21,ORANGE,true,2)
	word(out.text,RIGHT+24,196,500,128,tint,true,2)
	word(out.unit,RIGHT+540,222,150,46,ORANGE,true)
	word(out.note if out.note!="" else ("Low  %s     High  %s"%[Dvom._show(m.lowest,_unit(m.mode)).text+" "+Dvom._show(m.lowest,_unit(m.mode)).unit,
		Dvom._show(m.highest,_unit(m.mode)).text+" "+Dvom._show(m.highest,_unit(m.mode)).unit] if is_finite(m.lowest) and is_finite(m.highest) else ""),RIGHT+24,296,668,22,YELLOW if out.note!="" else MUTED)
	if out.beep: draw_circle(Vector2(RIGHT+560,150),12,GREEN,true,-1,true)
	if m.mode==Dvom.AMPS:
		word("Clamp",RIGHT+4,504,90,21,YELLOW,true)
		word(Hands.wire_name(m.clamp) if m.clamp>=0 else "—",RIGHT+96,504,616,21,TEXT)
	else:
		word("Red",RIGHT+4,490,70,21,RED_LEAD,true)
		word(_name(m.red),RIGHT+80,490,632,20,TEXT)
		word("Black",RIGHT+4,518,76,21,BLACK_LEAD,true)
		word(_name(m.black),RIGHT+80,518,632,20,TEXT)
	panel(RIGHT,610,716,192)
	_draw_circuit(634,5)


static func _unit(which:int) -> String:
	return ["V","V","Ω","Ω","A","Hz","%"][which]


static func _short_number(v:float,unit:String) -> String:
	var r:=Dvom._show(v,unit)
	return r.text+" "+r.unit


func _draw_scope() -> void:
	var s=sim.wiring.scope
	panel(RIGHT,82,716,394,INK)
	# Readings stand beside the grid, so no trace runs through them.
	var box:=Rect2(RIGHT+96,96,608,340)
	for i in 11: draw_line(Vector2(lerpf(box.position.x,box.end.x,i*.1),box.position.y),Vector2(lerpf(box.position.x,box.end.x,i*.1),box.end.y),Color(MUTED,.13 if i!=5 else .3),1.)
	for i in 9: draw_line(Vector2(box.position.x,lerpf(box.position.y,box.end.y,i/8.)),Vector2(box.end.x,lerpf(box.position.y,box.end.y,i/8.)),Color(MUTED,.13 if i!=4 else .3),1.)
	var on:=[]
	if s.active() and _traces.size()==4:
		for c in 4:
			if _traces[c].on: on.append(c)
	var span:float=s.span_ms()
	word("%d ms / screen"%span if span<1000. else "%d s / screen"%(span*.001),RIGHT+12,458,230,20,MUTED,true)
	word("HELD" if s.held else ("ROLL" if s.rolling() else "Trigger CH %d"%(s.trigger+1)),RIGHT+420,458,284,20,ORANGE if s.held else MUTED,true,2)
	word("%d ms"%span if span<1000. else "%d s"%(span*.001),RIGHT+70,582,136,26,TEXT,true,1)
	if on.is_empty(): word("Pick a cavity and press “Lead here”",box.position.x,box.get_center().y,box.size.x,27,MUTED,true,1)
	var tall:float=box.size.y/maxi(1,on.size())
	for k in on.size():
		var c:int=on[k]
		var t:Dictionary=_traces[c]
		var color:Color=Trace.COLORS[c]
		var top:=box.position.y+k*tall
		# Zero stays on the screen for volts. Small ripple gets its own scale.
		var low:float=t.lo
		var high:float=t.hi
		if high-low>.15*maxf(absf(high),absf(low)) or absf(high)<.05:
			low=minf(low,0.)
			high=maxf(high,0.)
		var room:=maxf(.02 if t.unit=="V" else .05,(high-low)*1.16)
		var mid:=(high+low)*.5
		var y_of:=func(v:float) -> float: return top+tall*.5-(v-mid)/room*(tall-14.)
		if low<=0. and high>=0.: draw_dashed_line(Vector2(box.position.x,y_of.call(0.)),Vector2(box.end.x,y_of.call(0.)),Color(color,.35),1.,7.)
		if s.rolling():
			var line:=PackedVector2Array()
			for p in t.roll: line.append(Vector2(lerpf(box.position.x,box.end.x,p.x),y_of.call(p.y)))
			if line.size()>1: draw_polyline(line,color,2.5,true)
		else:
			var line:=PackedVector2Array()
			var n:int=t.points.size()
			for i in n:
				var x:=lerpf(box.position.x,box.end.x,i/(n-1.))
				var a:float=y_of.call(t.points[i].x)
				var b:float=y_of.call(t.points[i].y)
				# Draw each column in the order that joins it to the last one.
				if line.size()>0 and absf(line[-1].y-a)>absf(line[-1].y-b):
					line.append(Vector2(x,b))
					line.append(Vector2(x,a))
				else:
					line.append(Vector2(x,a))
					line.append(Vector2(x,b))
			if line.size()>1: draw_polyline(line,color,2.2,true)
		draw_circle(Vector2(RIGHT+20,top+tall*.5),11,color,true,-1,true)
		word(str(c+1),RIGHT+10,top+tall*.5,20,17,INK,true,1)
		word(_short_number(t.hi,t.unit),RIGHT+8,top+16,82,18,color,true,2)
		word(_short_number(t.lo,t.unit),RIGHT+8,top+tall-16,82,18,color,true,2)
	panel(RIGHT,622,716,108)
	for c in 4:
		var y:=640.+c*24.
		draw_rect(Rect2(RIGHT+14,y-6,12,12),Trace.COLORS[c])
		var text:="—"
		if s.clamps[c]>=0: text="Clamp, "+Hands.code(s.clamps[c])
		elif s.leads[c][0]!="": text=_name(s.leads[c][0])+("" if s.leads[c][1]=="BAT.-" else "  to  "+_name(s.leads[c][1]))
		word(text,RIGHT+36,y,390,18,TEXT if text!="—" else MUTED)
		if c in on:
			var t:Dictionary=_traces[c]
			var hz:float=s.rate(c)
			word("avg "+_short_number(t.mean,t.unit),RIGHT+432,y,120,18,TEXT)
			word(("%.0f Hz  %.0f %%"%[hz,t.duty*100.] if hz>=20. else "%.1f Hz  %.0f %%"%[hz,t.duty*100.])+("  est." if t.note!="" else "") if hz>0. else "",RIGHT+540,y,164,18,MUTED,false,2)
	word("Estimated: coil energy, spike height, injection and cam phase",RIGHT+4,769,486,18,MUTED)


func _draw_drops() -> void:
	var m=sim.wiring.meter
	word("A",RIGHT+6,162,24,21,RED_LEAD,true)
	word(_name(m.red),RIGHT+34,162,324,20,TEXT)
	word("B",RIGHT+366,162,24,21,BLACK_LEAD,true)
	word(_name(m.black),RIGHT+394,162,320,20,TEXT)
	panel(RIGHT,184,716,618)
	if _drops.is_empty():
		paragraph("No path through wires, fuses and closed contacts joins these two points. Pick a feed or ground circuit: the battery at one end and the part at the other.",RIGHT+24,230,668,24)
		return
	for i in 5: word(["Step","Drop","Amps","Limit",""][i],[RIGHT+20,RIGHT+372,RIGHT+476,RIGHT+572,RIGHT+660][i],208,[340,94,84,84,40][i],19,MUTED,true,0 if i==0 else 2)
	var rows:=_drops
	# Long routes fold the sound terminals away, so the table fits.
	if rows.size()>15:
		var kept:=[]
		for r in rows:
			if r.kind!="pin" or r.bad: kept.append(r)
		rows=kept
	var pitch:=minf(34.,518./rows.size())
	var y:=240.
	var flowing:=false
	var bad:=0
	for r in rows:
		if not is_nan(r.amps) and r.amps>.05: flowing=true
		if r.bad: bad+=1
		if r.bad: draw_rect(Rect2(RIGHT+8,y-pitch*.5+1,700,pitch-2),Color(RED,.18))
		if r.kind=="wire":
			_swatch(Loom.WIRES[r.id][2],RIGHT+20,y)
			word(r.label+"  to  "+_brief(r.to),RIGHT+60,y,308,20,TEXT)
		else: word(r.label if r.kind!="pin" else "Terminal, "+_brief(r.id),RIGHT+20,y,346,20,TEXT)
		word(_short_number(r.volts,"V"),RIGHT+370,y,98,20,RED if r.bad else TEXT,true,2)
		word("" if is_nan(r.amps) else "%.2f"%r.amps,RIGHT+476,y,84,20,MUTED,false,2)
		word("%.2f V"%r.limit,RIGHT+566,y,90,19,MUTED,false,2)
		draw_circle(Vector2(RIGHT+684,y),7,RED if r.bad else GREEN,true,-1,true)
		y+=pitch
	rule(RIGHT+16,756,684)
	word("Total, A to B",RIGHT+20,779,200,21,TEXT,true)
	word(_short_number(_drops[-1].total,"V"),RIGHT+370,779,98,22,TEXT,true,2)
	var note:="No current. Operate the part, or every drop reads zero" if not flowing else ("%d over the limit"%bad if bad else "All within limits")
	word(note,RIGHT+478,779,224,18,YELLOW if not flowing else (RED if bad else GREEN),true,2)


func _draw_repair() -> void:
	panel(RIGHT,82,716,156)
	var row:=_row()
	heading(_name(spot),RIGHT+20,106,676,ORANGE)
	if row>=0:
		var w:Array=Loom.WIRES[row]
		_swatch(w[2],RIGHT+20,138)
		word(Hands.wire_name(row),RIGHT+62,138,420,21,TEXT,true)
		word("%.1f m, estimated"%w[5],RIGHT+490,138,206,18,MUTED,false,2)
		word(_name(w[3])+"  →  "+_name(w[4]),RIGHT+20,166,676,19,MUTED)
	elif Loom.PLUGS.has(place): word("No wire in this cavity.",RIGHT+20,138,676,21,MUTED)
	if _message!="" and _message!="again": _wrap(_message,RIGHT+20,196,676,21,YELLOW)
	if breaking: return
	var y:=590.
	panel(RIGHT,572,716,158)
	heading("Work done",RIGHT+20,y,300)
	var h=sim.wiring.hands
	word("%d of %d helped"%[h.log.size()-h.spare,h.log.size()] if not h.case_on and not h.log.is_empty() else "",RIGHT+380,y,316,19,MUTED,true,2)
	var first:=maxi(0,h.log.size()-4)
	for i in range(first,h.log.size()):
		y+=30
		var item:Dictionary=h.log[i]
		word("%d   %s"%[i+1,item.text],RIGHT+20,y,676,19,TEXT if h.case_on or item.helped else MUTED)
	if h.log.is_empty(): word("Splice as in 8W-01-15: strip, clip, solder and seal.",RIGHT+20,y+34,676,20,MUTED)
	var tint:=TEXT
	if row>=0 and sim.wiring.joints.has(row):
		word("This wire has a joint of %.1f mΩ."%(1000.*sim.wiring.joints[row].ohms),RIGHT+4,769,470,19,tint if sim.wiring.joints[row].ohms<.02 else YELLOW)


## Wrapped text that may take two lines.
func _wrap(text:String,x:float,y:float,w:float,px:int,color:Color) -> void:
	paragraph(text,x,y,w,px,color)


## Top of the guided card and the heights of its four steps, above the line at 518.
## One to three rows of test buttons stand over it.
static func guided_rows(tests:int) -> PackedFloat32Array:
	var top:=88.+60.*ceilf(tests*.5)
	var out:=PackedFloat32Array([top])
	for i in 4: out.append(top+110.+i*minf(46.,(494.-top-110.)/3.))
	return out


func _draw_guided() -> void:
	var t:=_current()
	var steps:=guided_rows(Guide.of(t[1]).size())
	var top:=steps[0]
	panel(RIGHT,top,716,728-top)
	word(t[2],RIGHT+22,top+34,470,29,TEXT,true)
	word(t[10],RIGHT+22,top+70,676,20,MUTED)
	var need:=PackedStringArray()
	for id:String in t[4]: need.append("Pull the "+Loom.RELAYS[id.trim_prefix("@")][0] if id.begins_with("@") else "Unplug "+str(SHORT.get(id,Loom.PLUGS[id][0])).to_lower())
	var lines:=[["1",Guide.KEYS[t[3]]],["2",", ".join(need) if not need.is_empty() else "Leave everything plugged in"],
		["3","Red lead:  "+_name(t[6])],["4","Black lead:  "+_name(t[7])]]
	for i in 4:
		var y:=steps[i+1]
		draw_circle(Vector2(RIGHT+36,y),14,PANEL2,true,-1,true)
		word(lines[i][0],RIGHT+22,y,28,19,ORANGE,true,1)
		word(lines[i][1],RIGHT+62,y,636,21,TEXT)
	rule(RIGHT+20,518,676)
	heading("A sound circuit reads",RIGHT+22,544,330)
	word(Guide.range_text(t),RIGHT+22,582,330,34,GREEN,true)
	heading("Meter",RIGHT+372,544,320)
	var shown:=not _reading.is_empty()
	var state:String=_judged.get("state","wait")
	word((_reading.text+" "+_reading.unit) if shown else "Not connected",RIGHT+372,582,320,38 if shown else 26,GREEN if state=="ok" else (RED if state in ["low","high"] else MUTED),true)
	paragraph(_judged.get("text","") if _judged.get("text","")!="" else "“Set it up” turns the key, unplugs what the test needs and places both leads.",RIGHT+22,632,672,22,TEXT if state!="wait" else MUTED)


func _draw_practice() -> void:
	var h=sim.wiring.hands
	panel(RIGHT,82,716,366)
	heading("Find one hidden wiring fault",RIGHT+20,110,676,BLUE)
	paragraph("Measure with the meter, the scope and the voltage-drop table. Then repair one thing on the Repair page and test again. A case number always hides the same fault, so a class can compare results.",RIGHT+20,150,676,22)
	word("CASE",RIGHT+94,316,154,18,MUTED,true,1)
	word(str(case_number),RIGHT+94,342,154,32,TEXT,true,1)
	panel(RIGHT,460,716,342)
	if not h.case_on:
		heading("No case open",RIGHT+20,490,676)
		if _message!="" and _message!="again": paragraph(_message,RIGHT+20,530,676,24,YELLOW)
		return
	heading("The driver says",RIGHT+20,490,676,ORANGE)
	paragraph(h.describe_case(sim),RIGHT+20,526,676,25,TEXT)
	rule(RIGHT+20,604,676)
	pair("Test points used",str(h.readings),RIGHT+20,634,676)
	pair("Repairs made",str(h.log.size()),RIGHT+20,672,676)
	pair("Not needed",str(h.spare),RIGHT+20,710,676,YELLOW if h.spare else TEXT)
	if h.solved: word("Solved. The fault is gone.",RIGHT+20,764,676,28,GREEN,true)
	else: word("The fault is still there.",RIGHT+20,764,676,24,MUTED,true)
