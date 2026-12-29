## Hands-on work on the loom. A repair only helps when it is done on the
## damaged wire, terminal or ground, and a poor one leaves resistance that a
## voltage-drop test finds. Procedures are from the 2004 manual, group 8W-01:
## splicing on page 15, terminals on 14, voltage drop on 10 and shorts on 9.
extends RefCounted

const Loom = preload("res://scripts/circuits/loom.gd")
const GAUGES := [22,20,18,16,14,12,10,8,6]
## [name, what it is, ohms of the joint]. Resistances are estimates.
const JOINS := {
	"solder":["Clip, solder and sealed sleeve","The factory method, 8W-01-15",.0009],
	"crimp":["Crimped connector only","Quick. Moisture can get in",.004],
	"twist":["Twisted and taped","Not a repair. It works loose as the engine runs",.03],
}
## Outside diameter with insulation, mm. Estimated from cable tables.
const THICK := {6:7.4,8:6.0,10:4.6,12:3.6,14:3.0,16:2.6,18:2.3,20:2.0,22:1.8}
const MELTS := 95. # Rise over the air that softens the insulation

## The loom that this work is done on. Held weakly, since it owns this object.
var wiring:
	get: return _owner.get_ref()
var _owner:WeakRef
var log:=[] # {text, helped}
var readings:=0 # Meter and scope placements, for the practice score
var spare:=0 # Repairs that changed nothing
var solved:=false
var case_on:=false
var complaint:=""
var _warm:={} # Temperature rise of wires that carry too much


func _init(owner) -> void:
	_owner=weakref(owner)


static func wire_name(row:int) -> String:
	var w:Array=Loom.WIRES[row]
	return "%s %d-gauge %s wire"%[w[0],w[1],Loom.color_text(w[2])]


## As the wiring diagrams write it: circuit, gauge, color
static func code(row:int) -> String:
	var w:Array=Loom.WIRES[row]
	return "%s %d %s"%[w[0],w[1],w[2]]


## Faults in a list of [kind, target, value] that sit on this wire.
static func _on_wire(item:Array,row:int) -> bool:
	if not item[0] in ["open","ohms","ground","power","pair","loose"]: return false
	return item[1]==row if item[1] is int else item[1] is String and wiring_row(item[1])==row


## Name for a wire in a fault. Most have a terminal of their own. A stretch
## between two splices goes by its number.
static func target(row:int) -> Variant:
	for k in [3,4]:
		var node:String=Loom.WIRES[row][k]
		if node.contains(".") and wiring_row(node)==row: return node
	return row


static func wiring_row(node:String) -> int:
	for i in Loom.WIRES.size():
		if Loom.WIRES[i][3]==node or Loom.WIRES[i][4]==node: return i
	return -1


## Take every matching fault out of the loom, whoever put it there.
func _mend(test:Callable,sim) -> bool:
	var hit:=false
	for list in [wiring.faults,wiring.secret]:
		for i in range(list.size()-1,-1,-1):
			if test.call(list[i]):
				list.remove_at(i)
				hit=true
	for id in sim.faults.keys():
		if wiring.WORKSHOP.has(id) and test.call(wiring.WORKSHOP[id]):
			sim.set_fault(id,false)
			hit=true
	wiring._dirty=true
	return hit


func _note(text:String,helped:bool) -> Dictionary:
	if not helped: spare+=1
	var out:={"text":text,"helped":helped}
	log.append(out)
	if helped and case_on and wiring.secret.is_empty(): solved=true
	return out


## Cut out the damaged stretch and join the ends.
func splice(row:int,join:String,sim) -> Dictionary:
	var old:float=wiring.joints.get(row,{}).get("ohms",0.)
	if wiring.joints.get(row,{}).get("join","")=="twist": old=0.
	var helped:=_mend(func(item:Array) -> bool: return _on_wire(item,row),sim)
	if wiring.melted.has(row):
		wiring.melted.erase(row)
		helped=true
	wiring.joints[row]={"join":join,"ohms":old+JOINS[join][2]}
	wiring._dirty=true
	return _note("%s in %s"%[JOINS[join][0],code(row)],helped)


## Replace the wire from end to end.
func rewire(row:int,gauge:int,sim) -> Dictionary:
	var helped:=_mend(func(item:Array) -> bool: return _on_wire(item,row) or item[0]=="pin" and item[1] in [Loom.WIRES[row][3],Loom.WIRES[row][4]],sim)
	if wiring.melted.has(row):
		wiring.melted.erase(row)
		helped=true
	if wiring.joints.has(row):
		helped=true
		wiring.joints.erase(row)
	if gauge==Loom.WIRES[row][1]: wiring.gauges.erase(row)
	else: wiring.gauges[row]=gauge
	wiring._dirty=true
	return _note("New %d-gauge wire for %s"%[gauge,code(row)],helped)


## New terminal on a short lead, spliced six inches behind the connector.
func terminal(node:String,sim) -> Dictionary:
	var helped:=_mend(func(item:Array) -> bool: return item[0] in ["pin","loose"] and item[1]==node,sim)
	var row:=wiring_row(node)
	if row>=0:
		var j:Dictionary=wiring.joints.get(row,{"join":"solder","ohms":0.})
		j.ohms+=JOINS.solder[2]
		wiring.joints[row]=j
	wiring._dirty=true
	return _note("New terminal at %s"%Loom.label(node),helped)


## Take a ground eyelet or battery clamp off, brush it and tighten it.
func clean(target:String,sim) -> Dictionary:
	var helped:=_mend(func(item:Array) -> bool: return item[0] in ["earth","post"] and str(item[1])==target,sim)
	return _note("Cleaned and tightened %s"%(Loom.label(target) if target.begins_with("BAT") else "ground "+target),helped)


func relay(id:String,sim) -> Dictionary:
	var helped:=_mend(func(item:Array) -> bool: return item[0]=="relay" and item[1]==id,sim)
	return _note("New %s"%Loom.RELAYS[id][0],helped)


## A larger fuse protects nothing. The wire behind it becomes the fuse.
func fuse(id:String,amps:int,sim) -> Dictionary:
	var had:bool=wiring.bench.blown.has(id)
	var helped:bool=_mend(func(item:Array) -> bool: return item[0]=="fuse" and item[1]==id,sim) or had
	wiring.bench.blown.erase(id)
	wiring.bench._heat.erase(id)
	if amps==int(Loom.FUSES[id][1]): wiring.bench.ratings.erase(id)
	else: wiring.bench.ratings[id]=amps
	wiring._dirty=true
	return _note("%d A fuse in %s"%[amps,Loom.FUSES[id][0]],helped)


func part(id:String,sim) -> Dictionary:
	var helped:=_mend(func(item:Array) -> bool: return item[0]=="winding" and str(item[1]).get_slice(".",0)==id,sim)
	return _note("New part: %s"%Loom.PLUGS[id][0].to_lower(),helped)


func seat(id:String,sim) -> Dictionary:
	# Unplugging it was a test step and not a fault.
	var helped:bool=_mend(func(item:Array) -> bool: return item[0]=="plug" and item[1]==id,sim)
	if not helped and wiring.unplugged.has(id): spare-=1
	wiring.unplugged.erase(id)
	wiring._dirty=true
	return _note("Pushed %s home until it locks"%(Loom.PLUGS[id][0] if Loom.PLUGS.has(id) else Loom.JOINTS[id][0]),helped)


## What the eye can find, 8W-01-8. A break inside sound insulation can't be
## seen and has to be measured.
func look(target:String,sim) -> String:
	var row:=wiring_row(target)
	var seen:=PackedStringArray()
	for list in [wiring.faults,wiring.secret,_workshop(sim)]:
		for item in list:
			match item[0]:
				"ground","power","pair":
					if row>=0 and _on_wire(item,row): seen.append("The insulation is rubbed through and bare copper touches %s."%("metal" if item[0]=="ground" else "another wire"))
				"pin":
					if item[1]==target: seen.append("The terminal has backed out of its cavity." if float(item[2])==INF else "Green corrosion on the terminal.")
				"loose":
					if item[1]==target: seen.append("The terminal looks spread. It moves when touched.")
				"earth","post":
					if str(item[1])==target: seen.append("White and green corrosion under the eyelet." if float(item[2])<INF else "The fastener is out and the eyelet hangs free.")
	if row>=0:
		var j:Dictionary=wiring.joints.get(row,{})
		if j.get("join","")=="twist": seen.append("A taped joint. The strands feel loose.")
		if wiring.melted.has(row): seen.append("The insulation is melted and the wire has burned through.")
		elif wiring.gauges.has(row): seen.append("This wire is %d gauge. The diagram calls for %d."%[wiring.gauges[row],Loom.WIRES[row][1]])
		if _warm.get(row,0.)>30.: seen.append("It is hot to the touch.")
	return " ".join(seen) if not seen.is_empty() else "Nothing to see. A break inside the insulation can still be there."


func _workshop(sim) -> Array:
	var out:=[]
	for id in sim.faults:
		if wiring.WORKSHOP.has(id): out.append(wiring.WORKSHOP[id])
	return out


## Move the harness by hand. A loose terminal opens for as long as it moves.
func wiggle(target:String) -> bool:
	var row:=wiring_row(target)
	var hit:=false
	for list in [wiring.faults,wiring.secret]:
		for item in list:
			if item[0]=="loose" and (item[1]==target or row>=0 and wiring_row(item[1])==row): hit=true
	wiring.shake=.6 if hit else 0.
	if hit: wiring._dirty=true
	return hit


## Copper heats with the square of the current. Only wires of the wrong gauge
## or behind an oversized fuse can get this far.
func warm(dt:float,running_rpm:float) -> void:
	for row in wiring.joints:
		var j:Dictionary=wiring.joints[row]
		if j.join=="twist" and running_rpm>0.:
			var before:float=j.ohms
			j.ohms=minf(6.,j.ohms+dt*running_rpm*2.2e-6*(1.+4.*j.ohms))
			if floorf(before*20.)!=floorf(j.ohms*20.): wiring._dirty=true
	var watch:Array=wiring.gauges.keys()
	if not wiring.bench.ratings.is_empty():
		watch=range(Loom.WIRES.size())
	for row in watch:
		var gauge:int=wiring.gauges.get(row,Loom.WIRES[row][1])
		var i:float=wiring.bench.wire_amps(row)
		var final:float=i*i*Loom.OHM_M[gauge]/(14.*PI*THICK[gauge]*.001)
		var t:float=_warm.get(row,0.)
		t+=(final-t)*(1.-exp(-dt/14.))
		_warm[row]=t
		if t>MELTS and not wiring.melted.has(row):
			wiring.melted[row]=true
			wiring._dirty=true
			wiring.bench.events.append("%s melted at %.0f A"%[code(row),absf(i)])


func warmth(row:int) -> float:
	return _warm.get(row,0.)


# --- voltage drop along a circuit ----------------------------------------------

## Neighbors of a node: [other node, kind, id]. Loads count only as an end.
func _links(node:String) -> Array:
	var out:=[]
	for i in Loom.WIRES.size():
		var w:Array=Loom.WIRES[i]
		if w[3]==node: out.append([w[4],"wire",i])
		elif w[4]==node: out.append([w[3],"wire",i])
	var id:=Loom.plug_of(node)
	if wiring.bench._pin.has(node): out.append([node+("e" if Loom.JOINTS.has(id) else "c"),"pin",node])
	for tail in ["c","e"]:
		if node.ends_with(tail) and wiring.bench._pin.has(node.trim_suffix(tail)): out.append([node.trim_suffix(tail),"pin",node.trim_suffix(tail)])
	for f in Loom.FUSES:
		if node==f+".a":
			out.append([f+".b","fuse",f])
			if f!="FB10": out.append(["PDC.B","bus",f])
		elif node==f+".b": out.append([f+".a","fuse",f])
		elif node=="PDC.B" and f!="FB10": out.append([f+".a","bus",f])
	for g in Loom.GROUNDS:
		if node==g: out.append([Loom.GROUNDS[g][0],"ground",g])
		elif node==Loom.GROUNDS[g][0]: out.append([g,"ground",g])
	for p in ["BAT.+","BAT.-"]:
		if node==p: out.append([p+"c","post",p])
		elif node==p+"c": out.append([p,"post",p])
	for r in Loom.RELAYS:
		var row:Array=Loom.RELAYS[r]
		if not wiring.bench.pulled.get(r,false): continue
		if node=="PDC.%dc"%row[3]: out.append(["PDC.%dc"%row[4],"relay",r])
		elif node=="PDC.%dc"%row[4]: out.append(["PDC.%dc"%row[3],"relay",r])
	if wiring.bench.inputs.key>=2:
		for pair in [["IGN.1c","IGN.2c"],["IGN.9c","IGN.8c"],["IGN.4c","IGN.3c"]]:
			if node==pair[0]: out.append([pair[1],"switch","IGN"])
			elif node==pair[1]: out.append([pair[0],"switch","IGN"])
	for pair in [["PCM1.9c","PCM"],["PCM1.18c","PCM"],["PCM3.19c","HIGH"],["PCM3.28c","HIGH"]]:
		if node==pair[0]: out.append([pair[1],"inside",""])
		elif node==pair[1]: out.append([pair[0],"inside",""])
	return out


## Shortest way through wires, terminals, fuses and closed contacts.
func path(from:String,to:String) -> Array:
	var came:={from:[]}
	var queue:=[from]
	while not queue.is_empty():
		var node:String=queue.pop_front()
		if node==to: break
		for l in _links(node):
			if came.has(l[0]): continue
			came[l[0]]=[node,l[1],l[2]]
			queue.append(l[0])
	if not came.has(to): return []
	var out:=[]
	var at:=to
	while at!=from:
		var c:Array=came[at]
		out.push_front([c[0],at,c[1],c[2]])
		at=c[0]
	return out


## Allowed drop in volts and where the figure comes from. A long thin wire
## drops more than the usual 0.2 V without any damage. For those the limit is
## what sound copper of that gauge and length drops, and a third more.
static func limit(kind:String,id:Variant,amps:=0.) -> Array:
	match kind:
		"post": return [.05,"8F-33 allows none"]
		"ground": return [.1,"Diagnostic book, generator case"]
		"wire":
			var w:Array=Loom.WIRES[id]
			if w[0] in ["A0","Z0"]: return [.2,"8F-33"]
			if w[0]=="A11": return [.4,"Diagnostic book, generator output"]
			var sound:=Loom.ohms(w)*absf(amps)*1.33
			return [sound,"Wire table, plus a third"] if sound>.2 else [.2,"Usual workshop limit"]
		"fuse","bus": return [.1,"Usual workshop limit"]
		"relay","switch": return [.2,"Usual workshop limit"]
		_: return [.05,"Usual workshop limit"]


## Rows for a voltage-drop table: {from, to, kind, label, volts, amps, limit,
## source, bad, running total}. The circuit has to carry current.
func drops(from:String,to:String) -> Array:
	var out:=[]
	var net=wiring.bench.net
	var total:=0.
	for s in path(from,to):
		var v:float=net.at(s[0])-net.at(s[1])
		total+=v
		var label:=""
		var amps:=NAN
		match s[2]:
			"wire":
				label=code(s[3])
				amps=absf(wiring.bench.wire_amps(s[3]))
			"pin": label="Terminal, "+Loom.label(s[3])
			"fuse": label=Loom.FUSES[s[3]][0]
			"bus": label="PDC bus bar"
			"ground": label="Ground "+str(s[3])
			"post": label="Post to clamp, "+Loom.label(s[3]).to_lower()
			"relay": label=Loom.RELAYS[s[3]][0]+" contacts"
			"switch": label="Ignition switch contacts"
			_: label="Inside the PCM"
		var most:Array=limit(s[2],s[3],0. if is_nan(amps) else amps)
		out.append({"from":s[0],"to":s[1],"kind":s[2],"id":s[3],"label":label,"volts":v,"amps":amps,"limit":most[0],"source":most[1],"bad":absf(v)>most[0],"total":total})
	return out


# --- practice -------------------------------------------------------------------

## Hide one fault and start counting. The same number gives the same case.
func begin_case(number:int) -> void:
	log.clear()
	readings=0
	spare=0
	solved=false
	case_on=true
	complaint=""
	_warm.clear()
	wiring.hide(number)


func end_case() -> void:
	case_on=false
	wiring.secret.clear()
	wiring._dirty=true


## What the driver would report, from the state of the car after a short run.
func describe_case(sim) -> String:
	if sim.pcm.loom.get("dead",false): return "The dash works but the engine will not start and the scan tool cannot reach the PCM."
	if sim.reason=="Starter does not engage": return "Nothing happens when the key is turned to start."
	if not sim.running and (sim.reason!="" and sim.reason!="Key off"): return "The engine cranks but does not start."
	if sim.burn.missed_fraction>.1: return "The engine runs rough and shakes."
	if sim.state.mil: return "The check engine lamp is on."
	if sim.obd.pending>0: return "The lamp is off, but a code is pending."
	return "No complaint yet. Something is wrong all the same. Drive it and test the circuits."
