## Meter and faults on the 3D engine. Touch a wire, a connector, a relay or a
## small hose. The card measures it with the same meter as the Wiring page and
## can break or mend it on the spot. A hidden fault of a practice case is never
## named here, it only shows in the readings.
extends "res://scripts/ui/lab/surface.gd"

const Loom = preload("res://scripts/circuits/loom.gd")
const Map = preload("res://scripts/circuits/loom_map.gd")
const Dvom = preload("res://scripts/circuits/dvom.gd")
const Hands = preload("res://scripts/circuits/repairs.gd")
const Hoses = preload("res://scripts/sim/hose_lines.gd")
const Paths = preload("res://scripts/parts/loom_paths.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const EXTENT := Vector2(540,604)
const RED_LEAD := Color("ff5f57")
const BLACK_LEAD := Color("b7c4d0")
const DIALS := ["DC volts","AC volts","Resistance","Continuity","Current","Frequency","Duty cycle"]
const PIPES := ["WastegateSupply","WastegateSignal","SurgeSupply","SurgeSignal","SurgeReference","TIPSupply","TIPSignal","PurgeReference","PurgeTrunk","EjectorFeed","EjectorReturn","BoosterA","BoosterB","PCVHose","Breather"]

signal closed
var guide: Control # service_guide.gd, does the picking
var what:={}       # see loom_map.gd identify()
var items:=[]      # [terminal, wire]
var item:=0
var far:=false     # lead goes to the far end of the wire
var breaking:=false
var said:=""
var overlay:=Control.new()
var open:=false    # stays true while the controls are put away
var _made:={}      # where faults were made: name -> point on the engine, mm


func build() -> void:
	name="MeterCard"
	size=EXTENT
	button("Close","×",474,0,66,56,func(): show_card(false),34)
	button("Prev","‹",0,64,84,58,_step.bind(-1),32)
	button("Next","›",456,64,84,58,_step.bind(1),32)
	button("Measure","Measure",0,218,266,58,_side.bind(false),25)
	button("Faults","Faults & repair",274,218,266,58,_side.bind(true),25)
	button("DialDown","‹",0,406,84,58,_dial.bind(-1),32)
	button("DialUp","›",456,406,84,58,_dial.bind(1),32)
	button("Red","Red lead here",0,474,266,58,_lead.bind(0),24)
	button("Black","Black lead here",274,474,266,58,_lead.bind(1),24)
	button("Ground","Black to battery −",0,542,266,58,_ground,23)
	button("Far","Far end",274,542,266,58,_other,23)
	for i in 6: button("Act%d"%i,"",274*(i%2),406+68*floori(i/2.),266,58,_act.bind(i),24)
	overlay.name="MeterMarks"
	overlay.mouse_filter=MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_marks)
	overlay.visible=false


func show_card(on:bool) -> void:
	open=on
	visible=on
	overlay.visible=on
	sim.wiring.probing=on
	if on:
		said=""
		refresh()
	else: closed.emit()


## A part was touched. Returns true if it is something this card can measure.
func touch(found:Dictionary) -> bool:
	if found.is_empty(): return false
	what=found
	items=Map.points(what)
	item=0
	far=false
	said=""
	# Start on the signal, not on the supply that every sensor shares.
	if what.kind=="plug":
		for i in items.size():
			if not Loom.WIRES[items[i][1]][0] in ["K7","K4","K167","K6","Z1","A142","K904"] and not Loom.WIRES[items[item][1]][0] in ["K1","K22"]:
				item=i
				break
	refresh()
	return true


func _step(by:int) -> void:
	if what.get("kind","")=="hose": what={"kind":"hose","id":PIPES[posmod(PIPES.find(what.id)+by,PIPES.size())],"at":Vector3.ZERO}
	elif not items.is_empty():
		item=posmod(item+by,items.size())
		far=false
	said=""
	refresh()


func _side(on:bool) -> void:
	breaking=on
	said=""
	refresh()


func _row() -> int:
	return items[item][1] if not items.is_empty() else -1


## Terminal under the lead.
func _node() -> String:
	if items.is_empty(): return ""
	var near:String=items[item][0]
	var row:=_row()
	if not far or row<0: return near
	var w:Array=Loom.WIRES[row]
	return w[4] if w[3].trim_suffix("c")==near.trim_suffix("c") else w[3]


func _dial(by:int) -> void:
	var m=sim.wiring.meter
	m.mode=posmod(m.mode+by,DIALS.size())
	m.hold=false
	if m.mode==Dvom.AMPS and _row()>=0: m.clamp=_row()
	m.reset()
	refresh()


func _lead(which:int) -> void:
	var m=sim.wiring.meter
	if m.mode==Dvom.AMPS:
		if _row()>=0: m.clamp=_row()
	elif which==0: m.red=_node()
	else: m.black=_node()
	m.reset()
	sim.wiring.hands.readings+=1
	refresh()


func _ground() -> void:
	sim.wiring.meter.black="BAT.-"
	sim.wiring.meter.reset()
	refresh()


func _other() -> void:
	far=not far
	refresh()


# --- faults -------------------------------------------------------------------

## Buttons of the second side: [text, action].
func _acts() -> Array:
	match what.get("kind",""):
		"hose": return [["Pull it off","off"],["Pinch it shut","pinched"],["Put it right","mend"]]
		"relay": return [["Coil open","coil"],["Contacts burnt","open"],["Contacts stuck","closed"],["Pull it out","out"],["New relay","relay"]]
		"fuse": return [["Blow it","blow"],["New fuse","fuse"]]
	if items.is_empty() or _row()<0: return []
	var out:=[["Cut the wire","cut"],["Short to ground","ground"],["Corrode it, 4 Ω","ohms"],["Short to next wire","pair"],["Repair the wire","splice"]]
	if what.kind=="plug":
		var id:String=what.id
		if Loom.GROUNDS.has(id): return [["Corrode the eyelet","dirt"],["Clean the eyelet","clean"]]
		if Loom.PLUGS.has(id) or Loom.JOINTS.has(id):
			out[3]=["Loose terminal","loose"]
			out[4]=["Repair wire & pin","splice"]
			out.append(["Plug it in" if sim.wiring.unplugged.has(id) else "Unplug it","plug"])
	return out


func _neighbour() -> int:
	if items.size()<2: return -1
	return items[(item+1)%items.size()][1]


func _act(i:int) -> void:
	var list:=_acts()
	if i>=list.size(): return
	var w=sim.wiring
	var h=w.hands
	var row:=_row()
	var act:String=list[i][1]
	var key:=str(what.id) if row<0 or what.kind in ["hose","relay","fuse"] else "wire%d"%row
	var mended:=false
	match act:
		"off","pinched":
			sim.set_hose(what.id,act)
			said=Hoses.LINES[what.id][5 if act=="off" else 6]
		"mend":
			sim.set_hose(what.id,"")
			said="The hose is back in place."
			mended=true
		"coil","open","closed","out":
			w.fault("relay",what.id.trim_prefix("@"),act)
			said=w.describe(w.faults[-1])+"."
		"relay":
			said=h.relay(what.id.trim_prefix("@"),sim).text+"."
			mended=true
		"blow":
			w.fault("fuse",what.id)
			said="The fuse is blown."
		"fuse":
			said=h.fuse(what.id,Loom.FUSES[what.id][1],sim).text+"."
			mended=true
		"cut": w.fault("open",Hands.target(row))
		"ground": w.fault("ground",Hands.target(row),"BODY")
		"ohms": w.fault("ohms",Hands.target(row),4.)
		"loose": w.fault("loose",items[item][0],.03)
		"pair":
			var other:=_neighbour()
			if other<0 or Loom.WIRES[other][0]==Loom.WIRES[row][0]: said="The next wire is the same circuit. Choose another one."
			else: w.fault("pair",Hands.target(row),Loom.WIRES[other][3])
		"dirt": w.fault("earth",what.id,.4)
		"clean":
			said=h.clean(what.id,sim).text+"."
			mended=true
		"plug":
			if w.unplugged.has(what.id): said=h.seat(what.id,sim).text+"."
			else:
				w.unplug(what.id)
				said="Unplugged. Resistance of the part can be measured at its terminals."
		"splice":
			h.splice(row,"solder",sim)
			if what.kind=="plug": h.terminal(items[item][0],sim)
			said="New joint, soldered and sealed, in %s."%Hands.code(row)
			mended=true
	if act in ["cut","ground","ohms","loose","pair","dirt"] and said=="": said=w.describe(w.faults[-1])+"."
	if mended: _made.erase(key)
	elif act!="plug" and what.get("at",Vector3.ZERO)!=Vector3.ZERO: _made[key]=what.at
	w.touch()
	refresh()


## Faults were cleared somewhere else, so their marks go too.
func _tidy() -> void:
	for key:String in _made.keys():
		var there:=false
		if key.begins_with("wire"):
			var row:=key.trim_prefix("wire").to_int()
			for f in sim.wiring.faults:
				if Hands._on_wire(f,row): there=true
		elif Hoses.LINES.has(key): there=sim.hoses.has(key)
		else:
			for f in sim.wiring.faults:
				if str(f[1])==key.trim_prefix("@"): there=true
		if not there: _made.erase(key)


# --- drawing --------------------------------------------------------------------

func refresh() -> void:
	if controls.is_empty(): return
	var kind:String=what.get("kind","")
	var hose:=kind=="hose"
	var m=sim.wiring.meter
	controls.Prev.disabled=not hose and items.size()<2
	controls.Next.disabled=controls.Prev.disabled
	mark("Measure",not breaking,BLUE)
	mark("Faults",breaking,ORANGE)
	for id in ["Measure","Faults"]: controls[id].disabled=kind==""
	for id in ["DialDown","DialUp","Red","Black","Ground","Far"]: controls[id].visible=not breaking and not hose and kind!=""
	controls.Red.text="Clamp this wire" if m.mode==Dvom.AMPS else "Red lead here"
	for id in ["Black","Ground","Far"]: controls[id].disabled=m.mode==Dvom.AMPS
	controls.Far.disabled=controls.Far.disabled or _row()<0
	controls.Far.text="Near end" if far else "Far end"
	mark("Red",m.mode==Dvom.AMPS and m.clamp==_row() or m.mode!=Dvom.AMPS and m.red==_node() and m.red!="",RED_LEAD)
	mark("Black",m.mode!=Dvom.AMPS and m.black==_node() and _node()!="",BLACK_LEAD)
	var acts:=_acts() if breaking else []
	for i in 6:
		var b:Button=controls["Act%d"%i]
		b.visible=i<acts.size()
		if b.visible:
			b.text=acts[i][0]
			mark("Act%d"%i,hose and sim.turbo.hoses.get(what.id,"")==acts[i][1] and sim.hoses.has(what.id),ORANGE)
	queue_redraw()


func _process(dt:float) -> void:
	super(dt)
	if is_visible_in_tree(): overlay.queue_redraw()


func _draw() -> void:
	draw_style_box(_style(Color(INK,.93),BORDER,18),Rect2(Vector2(-16,-12),EXTENT+Vector2(32,26)))
	var kind:String=what.get("kind","")
	if kind=="":
		word("METER & FAULTS",6,28,460,28,TEXT,true)
		paragraph("Touch a wire, a connector, a relay or a small hose on the engine.",6,150,528,25,TEXT)
		paragraph("Fuses and relays are under the fuse box cover. Choose Fuse box in Inspect to reach them.",6,310,528,23)
		return
	word(Map.title(what),6,28,460,28,TEXT,true)
	if kind=="hose":
		_hose()
		return
	var row:=_row()
	var count:={"run":"Wire","relay":"Terminal","fuse":"Side","plug":"Cavity"}[kind] as String
	word("%s %d of %d"%[count,item+1,items.size()] if not items.is_empty() else "No wire here",92,93,356,24,MUTED,true,1)
	if items.is_empty():
		paragraph("Back-up lamp circuit. It is not part of the engine diagrams." if what.id=="ReverseLead" else "No engine circuit ends here.",6,150,528,24)
		return
	if row>=0:
		var w:Array=Loom.WIRES[row]
		var two:Array=Loom.color_of(w[2])
		draw_style_box(_style(two[0],TEXT,6),Rect2(6,136,54,22))
		if two.size()>1 and two[1] is Color: draw_rect(Rect2(8,144,50,6),two[1])
		word("%s   %d ga   %s"%[w[0],w[1],Loom.color_text(w[2])],72,147,466,25,TEXT)
	else: word("Inside the part",6,147,528,24,MUTED)
	word(("Far end:   " if far else "At:   ")+_text(_node()),6,184,528,22,ORANGE if far else MUTED)
	if breaking:
		panel(0,288,540,108,PANEL2)
		paragraph(said if said else "The change stays until you repair it. Codes and symptoms follow from it.",16,314,510,21,TEXT if said else MUTED)
		return
	_reading()


static func _text(node:String) -> String:
	return Loom.label(node)


func _reading() -> void:
	var m=sim.wiring.meter
	panel(0,288,540,108,PANEL2)
	var r:Dictionary=m.read(sim.wiring.bench)
	word(r.text,14,328,330,50,GREEN if r.valid else MUTED,true,2)
	word(r.unit,356,332,170,30,TEXT,true)
	var line:=""
	if r.note: line=r.note
	elif m.mode==Dvom.AMPS: line="Clamp on "+Hands.code(m.clamp)
	else: line="%s   to   %s"%[_short(m.red),_short(m.black)]
	word(line,14,375,512,20,MUTED)
	word(DIALS[m.mode],92,435,356,26,TEXT,true,1)


static func _short(node:String) -> String:
	if node.begins_with("BAT.-"): return "battery −"
	if node.begins_with("BAT.+"): return "battery +"
	if node.begins_with("PDC."): return "fuse box "+node.trim_prefix("PDC.").trim_suffix("c")
	var id:=node.get_slice(".",0)
	if Loom.PLUGS.has(id): return "%s %s"%[Loom.PLUGS[id][0],node.get_slice(".",1).trim_suffix("c")]
	return node.trim_suffix("e").trim_suffix("c")


func _hose() -> void:
	var line:Array=Hoses.LINES[what.id]
	word("Hose %d of %d"%[PIPES.find(what.id)+1,PIPES.size()],92,93,356,24,MUTED,true,1)
	word("From   "+line[1],6,147,528,23,TEXT)
	word("To   "+line[2],6,184,528,23,TEXT)
	panel(0,288,540,108,PANEL2)
	if breaking:
		paragraph(said if said else "Pull the hose off or pinch it. The engine responds to the pressure that is left.",16,314,510,21,TEXT if said else MUTED)
		return
	var kpa:float=sim.turbo.gauge_kpa(what.id)
	var vacuum:=kpa< -.5
	word("%.1f"%(-kpa*.2953) if vacuum else "%.1f"%(kpa/F.KPA_PSI),14,328,330,50,BLUE if vacuum else (ORANGE if kpa>1. else MUTED),true,2)
	word("inHg vacuum" if vacuum else "psi",356,332,176,28,TEXT,true)
	word("Gauge in this hose   /   %+.0f kPa to the outside air"%kpa,14,375,512,20,MUTED)
	if said: paragraph(said,6,430,528,22)
	else: paragraph(["Carries pressure from the compressor side.","Carries intake manifold vacuum and pressure.","Switched by its solenoid or by a check valve."][line[4]],6,430,528,22)


# --- marks on the engine -----------------------------------------------------------

func _on_screen(p:Vector3) -> Vector2:
	var pos:Vector3=guide.model.get_node("Factory").to_global(p*.001)
	return Vector2(-1e4,0) if guide.cam.is_position_behind(pos) else guide.cam.unproject_position(pos)


func _trace(path:PackedVector3Array,color:Color,wide:float) -> void:
	var points:=PackedVector2Array()
	for p in path:
		var at:=_on_screen(p)
		if at.x>-9e3: points.append(at)
	if points.size()<2: return
	overlay.draw_polyline(points,Color(0,0,0,.6),wide+4.,true)
	overlay.draw_polyline(points,color,wide,true)


func _marks() -> void:
	_tidy()
	# The marks belong to the assembled engine.
	if not is_instance_valid(guide) or not guide.model or guide.model._exploded>.001: return
	var k:float=guide.unit*1.4
	match what.get("kind",""):
		"hose":
			if Paths.RUNS.has(what.id): _trace(Paths.path(what.id),BLUE,3.*k)
		"run","plug","relay","fuse":
			if _row()>=0:
				var tint:Color=Loom.color_of(Loom.WIRES[_row()][2])[0]
				for e in Map.way(_row()):
					var edge:Array=Map.EDGES[e]
					_trace(Line.cut(Paths.path(edge[0]),edge[1],edge[2] if edge[2]>0 else 0.),tint.lerp(YELLOW,.45),3.*k)
	for key in _made:
		var at:=_on_screen(_made[key])
		overlay.draw_circle(at,9.*k,Color(0,0,0,.7))
		overlay.draw_arc(at,8.*k,0,TAU,24,ORANGE,2.5*k,true)
		overlay.draw_line(at-Vector2(4,4)*k,at+Vector2(4,4)*k,ORANGE,2.5*k,true)
		overlay.draw_line(at-Vector2(4,-4)*k,at+Vector2(4,-4)*k,ORANGE,2.5*k,true)
	var m=sim.wiring.meter
	if m.mode==Dvom.AMPS: return
	for lead in [[m.red,RED_LEAD],[m.black,BLACK_LEAD]]:
		var p:=Map.place(lead[0])
		if p==Vector3.INF: continue
		var at:=_on_screen(p)
		overlay.draw_circle(at,7.*k,Color(0,0,0,.75))
		overlay.draw_circle(at,5.*k,lead[1])
