## Which circuits lie in which piece of the 3D harness. The stretches and their
## joints are those of loom_paths.gd, the splices sit where PL 8W-91 lists them.
## Every wire takes the only way from one end to the other through this tree.
## Circuits that leave the engine bay end at DASH, where the drawn harness stops.
extends RefCounted

const Loom = preload("res://scripts/circuits/loom.gd")
const Paths = preload("res://scripts/parts/loom_paths.gd")
const Hoses = preload("res://scripts/sim/hose_lines.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Ends = preload("res://scripts/parts/harness_ends.gd")
const PDC = preload("res://scripts/parts/service_pdc.gd")
const PCM = preload("res://scripts/parts/service_pcm.gd")
const Boost = preload("res://scripts/parts/boost_control.gd")
const MM := 1000.

## [run, from mm, to mm, joint, joint]. A negative end is the far end of the run.
const EDGES := [
	["EngineTrunk",0,52,"Q","V"],["EngineTrunk",52,218,"V","S121"],["EngineTrunk",218,291,"S121","T2"],["EngineTrunk",291,368,"T2","T1"],
	["EngineTrunk",368,392,"T1","T3"],["EngineTrunk",392,-1,"T3","PCM2"],
	["VSSLead",0,-1,"VSS","V"],["TPSLead",0,-1,"TPS","T1"],["IATLead",0,-1,"IAT","T2"],["IACLead",0,-1,"IAC","T3"],
	["Riser",0,136,"R0","L"],["Riser",136,-1,"L","JE"],
	["Rail",0,30,"R0","INJ4"],["Rail",30,126,"INJ4","INJ3"],["Rail",126,222,"INJ3","INJ2"],["Rail",222,269,"INJ2","RM"],
	["Rail",269,318,"RM","INJ1"],["Rail",318,-1,"INJ1","RL"],["MapLead",0,-1,"RM","MAP"],["RailLoop",0,-1,"RL","G"],
	["O2FLead",0,-1,"G","O2F"],["FieldLead",0,-1,"G","GEN"],["GeneratorFeed",0,-1,"GENB","G"],
	["RearTrunk",0,149,"JE","Q"],["RearTrunk",149,-1,"Q","B"],["CamLead",0,-1,"CMP","B"],["CoilLead",0,-1,"COIL","B"],["OilLead",0,-1,"OPS","B"],["BodyLink",0,-1,"B","C101e"],
	["StarterFeed",0,-1,"BATP","L"],["LowerTrunk",0,304,"L","M1"],["LowerTrunk",304,318,"M1","M2"],["LowerTrunk",318,329,"M2","M3"],["LowerTrunk",329,-1,"M3","K"],
	["CrankLead",0,-1,"M1","CKP"],["StartLead",0,-1,"M1","STAS"],["GeneratorLink",0,-1,"M2","LINK"],["StarterTail",0,-1,"M3","STAB"],
	["KnockLead",0,-1,"K","KS"],["LeftBranch",0,-1,"K","A"],["ECTLead",0,-1,"A","ECT"],
	["ClutchLead",0,123,"A","AP"],["ClutchLead",123,-1,"AP","ACC"],["PressureLead",0,-1,"AP","ACH"],
	["PCM1",0,44,"PCM1","P3"],["PCM1",44,301,"P3","P4"],["PCM1",301,-1,"P4","P"],["FrontTrunk",0,665,"P4","F"],["FrontTrunk",665,-1,"F","RLAMP"],["FanLead",0,-1,"F","FAN"],["PCM3",0,-1,"PCM3","P3"],["PDCBranch",0,28,"PDC","D"],["PDCBranch",28,-1,"D","P"],
	["TIPBranch",0,157,"D","D2"],["TIPBranch",157,-1,"D2","TIP"],["AirTempLead",0,-1,"AAT","D2"],
	["SolenoidLoom",0,-1,"S","P"],["SolenoidLeg0",0,-1,"WG","S"],["SolenoidLeg1",0,-1,"SURGE","S"],["SolenoidLeg2",0,-1,"TIPS","S"],
	["BodyTrunk",0,453,"D","J"],["BodyTrunk",453,503,"J","G2"],["BodyTrunk",503,-1,"G2","DASH"],["C101Lead",0,-1,"C","J"],["C106Trunk",0,-1,"G2","K6"],["DownstreamWrap",0,-1,"K6","O2R"],["PurgeLead",0,-1,"K6","PURGE"],
	["BatteryFeeds",0,-1,"BATP","PDCB"],["BodyGround",0,-1,"BATN","G105"],["EngineGround",0,-1,"BATN","G104"],
]
## Joint of every terminal or splice that is not a connector of its own name.
const SEATS := {
	"BAT.+":"BATP","BAT.+c":"BATP","BAT.-":"BATN","BAT.-c":"BATN","GEN.B":"GENB","STA.B":"STAB","STA.S":"STAS","PDC.B":"PDCB","G104":"G104","G105":"G105",
	"S121":"S121","S123":"G","S135":"G","S130":"B","S151":"B","S125":"M2","S136":"C","S107":"DASH","S113":"D","S122":"D","S109":"D","S112":"D",
	"S106":"PDC","S115":"PDC","S116":"PDC","S120":"PDC","S110":"P","S117":"P","G102":"P","G103":"P",
}
## Prefixes whose wires leave through the dash panel or toward the front of the car.
const DASH := ["C103","C104","C105","DLC","BRK","CLU","IGN","S243","HVAC","PUMP","NVLD","GAUGE","LAMPS","RUNACC","RUNFEED","OUTLET","S310","G301","G302","PSP","ACL"]
const NAMES := {
	"EngineTrunk":"Engine harness, to the PCM","Riser":"Engine harness, behind the intake","Rail":"Injector harness","RailLoop":"Injector harness, end loop",
	"RearTrunk":"Engine harness, to the rear","BodyLink":"Engine harness, to connector C101","LowerTrunk":"Lower engine harness","LeftBranch":"Lower harness, front branch",
	"PDCBranch":"Body harness, fuse box to PCM","BodyTrunk":"Body harness, fuse box to dash panel","C101Lead":"Body harness, to connector C101","C106Trunk":"Body harness, down to C106","SolenoidLoom":"Boost solenoid harness",
	"PCM1":"Body harness, to PCM C1","PCM3":"Body harness, to PCM C3","FrontTrunk":"Body harness, along the lower crossmember","FanLead":"Radiator fan lead","TIPBranch":"TIP and ambient sensor branch","StarterFeed":"Battery cable to the starter","StarterTail":"Battery cable at the starter",
	"BatteryFeeds":"Battery cable to the fuse box","GeneratorFeed":"Generator cable","GeneratorLink":"Generator fusible link","EngineGround":"Engine ground cable","BodyGround":"Body ground cable",
	"VSSLead":"Vehicle speed sensor lead","TPSLead":"Throttle sensor lead","IACLead":"Idle air motor lead","IATLead":"Inlet air sensor lead","MapLead":"MAP sensor lead",
	"O2FLead":"Front O₂ sensor lead","FieldLead":"Generator field lead","CamLead":"Cam sensor lead","CoilLead":"Ignition coil lead","OilLead":"Oil pressure switch lead",
	"CrankLead":"Crank sensor lead","StartLead":"Starter solenoid lead","KnockLead":"Knock sensor lead","ECTLead":"Coolant sensor lead","ClutchLead":"A/C clutch lead",
	"PressureLead":"A/C pressure switch lead","AirTempLead":"Ambient sensor lead","SolenoidLeg0":"Wastegate solenoid lead","SolenoidLeg1":"Surge solenoid lead","SolenoidLeg2":"TIP solenoid lead",
	"DownstreamWrap":"Rear O₂ sensor lead","PurgeLead":"Purge solenoid lead","ReverseLead":"Back-up lamp switch lead",
}
## Connector seats of harness_ends.gd under the names of the wiring diagrams.
const PLUGS := {"PCM1":"PCM1","PCM2":"PCM2","PCM3":"PCM3","TIP":"TIP","AIR_TEMP":"AAT","PURGE":"PURGE","IAT":"IAT","ECT":"ECT","TPS":"TPS","IAC":"IAC","MAP":"MAP",
	"CKP":"CKP","CMP":"CMP","KNOCK":"KS","COIL":"COIL","FIELD":"GEN","CLUTCH":"ACC","AC_PRESSURE":"ACH","OIL":"OPS","VSS":"VSS","O2F":"O2F","O2R":"O2R",
	"SOL0":"WG","SOL1":"SURGE","SOL2":"TIPS","INJ0":"INJ1","INJ1":"INJ2","INJ2":"INJ3","INJ3":"INJ4","C101E":"C101","C101B":"C101","FAN":"FAN",
	"GEN":"GEN.B","STARTER":"STA.B","START":"STA.S","POS":"BAT.+","NEG":"BAT.-","PDC_FEED":"PDC.B","G104":"G104","BODY_GROUND":"G105"}
## Loads whose name differs from their connector.
const RELAYS := ["FLR","FHR","FCR","STR","ACR","ASD","","","","","FPR"]
## Pieces of the model that carry a small hose.
const HOSE_NODES := {"WastegateSupply":"WastegateSupply","WastegateSignal":"WastegateSignal","SurgeSupply":"SurgeSupply","SurgeSignal":"SurgeSignal","SurgeReference":"SurgeReference",
	"SurgeReferenceBoot":"PurgeReference","PurgeTee":"PurgeReference","TIPSupply":"TIPSupply","TIPHoseElbow":"TIPSupply","TIPSignal":"TIPSignal","PurgeReference":"PurgeReference","PurgeTrunk":"PurgeTrunk",
	"PurgeChecks":"PurgeTrunk","PurgeCheckBand":"PurgeTrunk","PurgeRetainer":"PurgeTrunk","EjectorFeed":"EjectorFeed","EjectorReturn":"EjectorReturn","BoosterHose":"BoosterA","BoosterTube":"BoosterB",
	"PCVHose":"PCVHose","PCVClips":"PCVHose","CrankcaseHoses":"Breather","BreatherClip":"Breather"}
const REACH := 30. # mm from the end of a lead that still counts as its connector

static var _ways:={}
static var _in:={}
static var _seats:={}


static func seat(node:String) -> String:
	if SEATS.has(node): return SEATS[node]
	var id:=node.get_slice(".",0)
	if id=="C101": return "C101e" if node.ends_with("e") else "C"
	if id in DASH: return "DASH"
	if id=="PDC" or Loom.FUSES.has(id): return "DASH" if id=="FB10" else "PDC"
	if id=="BTS": return "D"
	return id


static func _net() -> void:
	if not _ways.is_empty(): return
	for i in EDGES.size():
		for turn in [[3,4],[4,3]]:
			var a:String=EDGES[i][turn[0]]
			if not _ways.has(a): _ways[a]=[]
			_ways[a].append([EDGES[i][turn[1]],i])


static func _link() -> void:
	if not _in.is_empty(): return
	for i in EDGES.size(): _in[i]=[]
	for row in Loom.WIRES.size():
		for e in way(row): _in[e].append(row)


## Pieces of EDGES that a wire passes, in order from its first end. Empty for
## a wire inside the fuse box or behind the dash panel.
static func way(row:int) -> Array:
	_net()
	var a:=seat(Loom.WIRES[row][3])
	var b:=seat(Loom.WIRES[row][4])
	if a=="M2" and b=="STAB": b="LINK" # the fusible link has an eye of its own on the stud
	if a==b or not _ways.has(a) or not _ways.has(b): return []
	var from:={a:[]}
	var line:=[a]
	while not line.is_empty():
		var at:String=line.pop_front()
		if at==b: return from[at]
		for step in _ways[at]:
			if from.has(step[0]): continue
			from[step[0]]=from[at]+[step[1]]
			line.append(step[0])
	return []


static func edge_at(run:String,along:float) -> int:
	for i in EDGES.size():
		var e:Array=EDGES[i]
		if e[0]==run and along>=e[1] and (e[2]<0 or along<e[2]): return i
	return -1


## Wires in one run at a distance from its start.
static func wires(run:String,along:float) -> Array:
	_link()
	var e:=edge_at(run,along)
	return _in[e] if e>=0 else []


## Nearest run to a point of the engine frame: [run, mm along it, mm away].
static func nearest(p:Vector3) -> Array:
	var best:=["",0.,INF]
	for id:String in NAMES:
		var path:=Paths.path(id)
		var walked:=0.
		for i in range(1,path.size()):
			var q:=Geometry3D.get_closest_point_to_segment(p,path[i-1],path[i])
			var d:=q.distance_to(p)
			if d<best[2]: best=[id,walked+path[i-1].distance_to(q),d]
			walked+=path[i-1].distance_to(path[i])
	return best


static func point(run:String,along:float) -> Vector3:
	var path:=Paths.path(run)
	for i in range(1,path.size()):
		var d:=path[i-1].distance_to(path[i])
		if along<=d: return path[i-1].lerp(path[i],along/maxf(d,.001))
		along-=d
	return path[-1]


static func seats() -> Dictionary:
	if _seats.is_empty(): _seats=Ends.all()
	return _seats


## What was touched: {"kind": "run"|"plug"|"hose"|"relay"|"fuse", "id", ...} or
## empty. The point is in millimetres of the engine frame with the part at rest.
static func identify(part:String,p:Vector3) -> Dictionary:
	if HOSE_NODES.has(part):
		var id:String=HOSE_NODES[part]
		if part=="BoosterTube" and p.x<150.: id="BoosterA"
		return {"kind":"hose","id":id,"at":p}
	if part=="SolenoidHoses" or part=="VacuumSleeves": return _hose_near(p)
	if part.begins_with("PowerDistributionCenter"):
		var local:=CarFit.TRAY.affine_inverse()*p
		var r:=PDC.relay_at(local)
		if r>=0 and RELAYS[r]: return {"kind":"relay","id":"@"+RELAYS[r],"at":p}
		var f:=PDC.fuse_at(local)
		if f>0 and Loom.FUSES.has("F%d"%f): return {"kind":"fuse","id":"F%d"%f,"at":p}
		return {}
	if part.begins_with("PCM"):
		var bank:=PCM.bank_at(CarFit.MODULE.affine_inverse()*p)
		if part in ["PCMReceptacles","PCMContacts","PCMPlugs","PCMLocks","PCMSeals"] or part.begins_with("PCMConnector"):
			return {"kind":"plug","id":"PCM%d"%(bank+1),"at":p} if bank<3 else {}
		return {}
	var hit:=""
	var near:=REACH
	for key in PLUGS:
		if key.begins_with("PCM"): continue
		var d:float=(seats()[key][0]-seats()[key][1]*8.).distance_to(p)
		if d<near:
			near=d
			hit=PLUGS[key]
	if hit: return {"kind":"plug","id":hit,"at":p}
	var run:=nearest(p)
	if run[2]>26.: return {}
	return {"kind":"run","id":run[0],"along":run[1],"at":point(run[0],run[1])}


static func _hose_near(p:Vector3) -> Dictionary:
	var best:=INF
	var hit:=""
	for id in Hoses.LINES:
		if not Paths.RUNS.has(id): continue
		var path:=Paths.path(id)
		for i in range(1,path.size()):
			var d:=Geometry3D.get_closest_point_to_segment(p,path[i-1],path[i]).distance_to(p)
			if d<best:
				best=d
				hit=id
	return {"kind":"hose","id":hit,"at":p} if hit else {}


static func title(what:Dictionary) -> String:
	match what.kind:
		"hose": return Hoses.LINES[what.id][0]
		"run": return NAMES[what.id]
		"relay": return Loom.RELAYS[what.id.trim_prefix("@")][0]
		"fuse": return Loom.FUSES[what.id][0]
	if Loom.PLUGS.has(what.id): return Loom.PLUGS[what.id][0]
	if Loom.JOINTS.has(what.id): return Loom.JOINTS[what.id][0]
	return Loom.label(what.id).capitalize() if what.id.contains(".") else "Ground "+what.id


## [terminal, wire] pairs to step through on the meter card.
static func points(what:Dictionary) -> Array:
	var out:=[]
	match what.kind:
		"run":
			# Start at the part. A splice is only reached by opening the harness.
			for row in wires(what.id,what.along):
				var w:Array=Loom.WIRES[row]
				var part:bool=w[4].contains(".") and (not w[3].contains(".") or w[3].begins_with("PCM") or w[3].begins_with("PDC"))
				out.append([w[4] if part else w[3],row])
		"relay":
			for n in Loom.RELAYS[what.id.trim_prefix("@")].slice(1): out.append(["PDC.%d"%n,_row("PDC.%d"%n)])
		"fuse": out=[[what.id+".a",_row(what.id+".a")],[what.id+".b",_row(what.id+".b")]]
		"plug":
			if what.id.contains(".") or Loom.GROUNDS.has(what.id): return [[what.id,_row(what.id)]]
			for row in Loom.WIRES.size():
				for k in [3,4]:
					if Loom.WIRES[row][k].get_slice(".",0)==what.id: out.append([Loom.WIRES[row][k],row])
			out.sort_custom(func(a,b) -> bool: return a[0].get_slice(".",1).to_int()<b[0].get_slice(".",1).to_int())
	return out


## Where a lead sits on the engine, mm, or Vector3.INF for a place not drawn.
static func place(node:String) -> Vector3:
	if node.is_empty(): return Vector3.INF
	var id:=node.get_slice(".",0)
	if id=="PDC" and node!="PDC.B":
		var n:=node.get_slice(".",1).to_int()
		for r in Loom.RELAYS:
			if n in Loom.RELAYS[r].slice(1): return CarFit.TRAY*PDC.relay_position(RELAYS.find(r))
	if Loom.FUSES.has(id) and id!="FB10": return CarFit.TRAY*PDC.fuse_position(id.trim_prefix("F").to_int())
	for key in PLUGS:
		var name:String=PLUGS[key]
		if name==id or name==node.trim_suffix("c"):
			if id=="C101" and (key=="C101E")!=node.ends_with("e"): continue
			return seats()[key][0]
	return Vector3.INF


static func _row(node:String) -> int:
	for i in Loom.WIRES.size():
		if Loom.WIRES[i][3].trim_suffix("c")==node.trim_suffix("c") or Loom.WIRES[i][4].trim_suffix("c")==node.trim_suffix("c"): return i
	return -1
