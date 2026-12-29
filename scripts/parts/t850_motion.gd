## Gear and selector motion. 2004 PL 21-83, 94, 104–127. Angles, axes and
## strokes belong to the frame of the gearbox. The box is turned about the
## crankshaft on the engine, so every pose is turned with it. Apply each
## pivot first, then its exploded translation in engine axes.
extends RefCounted
const S = preload("res://scripts/engine_specs.gd")
const D = preload("res://scripts/sim/t850_drive.gd")
const G = preload("res://scripts/parts/t850_gears.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Vss = preload("res://scripts/parts/t850_vss.gd")
const Cl = preload("res://scripts/parts/t850_clutch.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const Shield = preload("res://scripts/parts/flywheel_shield.gd")
const Tower = preload("res://scripts/parts/t850_shift.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DIFF := Q.C*.001
const OUT := G.OUT*.001
const IDLER := G.IDLER*.001
const GROUPS := ["12","34","5R"]
# Parts of the shift cover that leave the case together.
const TOWER := ["ShiftPlate","ShiftPlugs","ShiftVent","ShiftShaft","ShiftBearings","ShiftBlocker","SelectorDetent",
	"SelectorSprings","SelectorCam","SelectorCarrier","SelectorFinger","CrossoverCam","CrossoverArm","SelectorArm"]
# The 5/R fork hangs on a link that is pinned to the 3/4 rail, Fig. 202.
const FIFTH := ["Fork5R","Needles5R","ShiftLug5R","ShiftLink5R","ShiftPins5R","ShiftRail34"]
const BRACE := ["T850BendingBrace","T850BraceLongBolt","T850BraceBolt","T850BraceEngineBolts"]
# Travel of the diaphragm fingers and of the slave rod in metres.
const RELEASE := Cl.TRAVEL*.001
static var PUSH:float = -Cl.rod(1.0)[1].x*.001

var _nodes := {}
var _offsets := {}
var _frame := Fit.frame()
var _back := Fit.frame().affine_inverse()
var state: D
var crank := 0.0
var amount := 0.0
var _drive := 0.0
var _counter := 0.0


# The whole engine has less clearance than the isolated parts view. Pull
# the shafts with their own bearings and synchros, keep the planetary set
# inside its carrier and lift the forks together. Opening Inspect separates
# these subassemblies further. Display offsets only, in gearbox axes and
# metres. The cover plate, collar and brace keep their own paths.
static func takeoff(section: String, id: String, travel: Vector3) -> Vector3:
	match section:
		"gears":
			if id.begins_with("TReverseIdler"): return Vector3(.356,-.132,-.098)
			if id.begins_with("TInput") or id.begins_with("TSync34"): return Vector3(.356,0,0)
			return Vector3(.356,-.066,.063)
		# The VSS drive and carrier come straight out of the rear opening.
		"quaife": return Z*.17
		"shift":
			if id=="ShiftCableBolts": return Vector3(0,.27,.05)
			if id.begins_with("ShiftCable"): return Vector3(0,.201,.05)
			if id=="ShiftPlateBolts": return Vector3(.356,.326,-.163)
			if id in TOWER: return Vector3(.356,.21,0)
			return Vector3(.356,.165,0)
		"case":
			if id=="T850BellFasteners": return Vector3.ZERO
			if id=="T850FillPlug": return X*.482+travel
			if id in ["T850EndHousing","T850RailBushEnd","T850OilTrough"] or id.begins_with("T850Reverse"): return Vector3(.482,0,0)
			if id=="T850CoverBolts": return Vector3(.61,0,0)
			if id=="T850EndPlate": return Vector3(.59,0,0)
			if id=="T850EndBolts": return Vector3(.64,0,0)
		"clutch":
			if id.begins_with("ClutchDisc"): return Vector3(-.234,0,0)
			if id.begins_with("ClutchCover"): return Vector3(-.207,0,0)
			if id.begins_with("ClutchRelease"): return Vector3(-.126,0,0)
			# The slave cylinder and both lines keep beside the end housing: they pass
			# below the arm of the mount. The stem draws back out of the coupler.
			var out := Cl.MOUTH*.056 if id.begins_with("ClutchMaster") or id in ["ClutchHydraulicStem","ClutchHydraulicHose"] else Vector3.ZERO
			return Vector3(.482,0,0)+out
	return travel


## Full-engine display path in metres. The mounting parts use the block as
## their datum until the case moves off. Inspection has its own parts layout.
static func mounting_offset(section: String, id: String, travel: Vector3, case_offset: Vector3, t: float) -> Vector3:
	if section=="shield": return _engine_side(id,travel,t)-case_offset
	if section=="starter":
		# Keep the register aligned until the crank has dropped below the
		# plate. Slide the motor past the sensor before withdrawing it.
		return Vector3(travel.x*smoothstep(.785,.94,t),0,-.012*smoothstep(.76,.83,t))-case_offset
	return Fit.dir(_box_side(section,id,Fit.turn().transposed()*travel,t))


static func _engine_side(id: String, travel: Vector3, t: float) -> Vector3:
	if id in BRACE:
		# Both screws leave the bellhousing, then the brace comes forward
		# off the bedplate with them.
		var clear := -Z*.24*smoothstep(.045,.30,t)
		if id=="T850BraceEngineBolts": return -Z*(.055*smoothstep(0,.03,t))+clear
		if id!="T850BendingBrace": return -X*.128*smoothstep(0,.04,t)+clear
		return clear
	if id=="T850CollarBolts":
		# Withdraw the rear screw before dropping the collar.
		return Vector3(travel.x*smoothstep(0,.007,t),-.135*smoothstep(.009,.051,t)-.65*maxf(0,t-.009),0)
	if id in ["T850StructuralCollar","T850CollarStuds"]: return Shield.collar_offset(t)
	var offset := Vector3(travel.x*smoothstep(.785,.94,t),0,-.012*smoothstep(.76,.83,t))
	if id=="T850ShieldScrew": offset.x += .041*smoothstep(.12,.25,t)
	return offset


static func _box_side(section: String, id: String, travel: Vector3, t: float) -> Vector3:
	# During a full-engine spread the mounting group follows the case.
	# Keep the bell screws in their seats on both display paths.
	if id=="T850IdlerBolt": return travel*smoothstep(0,.058,t)
	if id=="T850CoverBolts":
		# The upper seam screw cannot pass through the left mount
		# arm. Stay on the case until the bracket lifts off its pads.
		return X*(.482*t+.128*smoothstep(.65,1,t))
	if id=="T850ExtensionBolts":
		return -X*(.024*smoothstep(0,.05,t)+.246*t)
	if id.begins_with("TInputFrontBearing") or id=="TIntermediateFrontBearing":
		return Vector3.ZERO
	if id.ends_with("EndCirclip"):
		return X*.587*t
	if section=="gears":
		# Keep both reverse gears concentric with the openings as the
		# long end screws pass them, then separate the parallel stacks.
		var axial:=maxf(0,(t-.058)/.942) if id.begins_with("TReverseIdler") else t
		return X*travel.x*axial+(travel-X*travel.x)*maxf(0,(t-.25)/.75)
	if id=="T850ChipMagnet": return travel*smoothstep(.70,1,t)
	if id in ["ShiftCableBolts","ShiftCableBracket"]:
		# Extract the screws straight up before moving the cable stay.
		var bracket:=Vector3(0,.201,.05)*smoothstep(.06,1,t)
		return bracket+Y*.069*smoothstep(0,.06,t) if id=="ShiftCableBolts" else bracket
	if id in ["T850DiffCover","T850DiffBolts","T850ImpactBlocker","T850ImpactNuts","T850ImpactStuds"]:
		return travel*maxf(0,(t-.103)/.897)
	if id=="ShiftPlateBolts" or id in TOWER:
		# Clear the overhanging levers, then pull vertically until the
		# shanks leave the deck. The whole tower can now move outboard.
		var tower:=X*.356*smoothstep(.12,1,t)+Y*.21*t
		if id in ["CrossoverArm","SelectorArm"]: return tower+Y*.181*smoothstep(0,.047,t)
		if id=="ShiftPlateBolts": return tower+Y*.116*smoothstep(.048,.12,t)-Z*.163*smoothstep(.32,.59,t)
		return tower
	if id.begins_with("T850VSS"):
		# Follow the socket on the receding cover and lift along its axis.
		return Case.REAR*maxf(0,(t-.103)/.897)+travel*smoothstep(0,.17,t)
	if section=="quaife":
		# Unmesh from the pinion before its axial travel.
		return travel*maxf(0,(t-.103)/.897)+Z*.002*smoothstep(0,.02,t)
	if section=="clutch" and (id.begins_with("ClutchMaster") or id.begins_with("ClutchHydraulic") or id.begins_with("ClutchSlave")):
		# The bracket has gone up by now. Clear the way for the arm of the mount.
		return travel*t+X*.12*smoothstep(.2,.4,t)
	return travel*t


func bind(root:Node3D) -> void:
	for node in root.get_children():
		if node.get_meta("section") in ["case","starter","shield"] and node.name!="T850VSSpinion": continue
		var k := String(node.name)
		_nodes[k]=node
		_offsets[k]=node.get_meta("explode")
		node.set_meta("home",Vector3.ZERO)


## B turns about P, both in gearbox axes. The master cylinder, its hose and
## the parts on the flywheel are drawn in engine axes.
func _move(key:String,b:=Basis.IDENTITY,p:=Vector3.ZERO,shift:=Vector3.ZERO) -> void:
	var delta:Vector3=_nodes[key].get_meta("framing_offset",_offsets[key]*amount)
	var place:=Transform3D(b,p-b*p+shift)
	if not Cl.on_engine(key): place=_frame*place*_back
	place.origin+=delta
	_nodes[key].transform=place


func _spin(key:String,angle:float,axis:=Vector3.ZERO,shift:=Vector3.ZERO) -> void:
	_move(key,Basis(X,fposmod(angle,TAU)),axis,shift)


func _clutch(k:String) -> void:
	var c:=state.clutch
	if k.begins_with("ClutchDisc"):
		_spin(k,_drive,Vector3.ZERO,X*.0004*c)
	elif k.begins_with("ClutchCover"):
		if k=="ClutchCoverSpring":
			# Flatten the fingers as the annulus follows the pressure plate.
			var flat:=(Cl.TRAVEL*Fit.SCALE+Cl.LIFT)/(Cl.FINGERS-Cl.FULCRUM)
			_move(k,Basis(X,crank)*Basis.from_scale(Vector3(1-flat*c,1,1)),X*(Cl.FULCRUM+Cl.SEAT)*.001,X*Cl.LIFT*.001*c)
		else:
			_spin(k,crank,Vector3.ZERO,X*Cl.LIFT*.001*c if k in ["ClutchCoverPlate","ClutchCoverStraps"] else Vector3.ZERO)
	elif k in ["ClutchReleaseFork","ClutchReleaseClip"]:
		_move(k,Basis(X.cross(Cl.LEVER),Cl.THROW*c),Cl.BALL*.001)
	elif k in ["ClutchReleaseGuide","ClutchReleaseTabs","ClutchReleaseBearing","ClutchReleaseSeal"]:
		_spin(k,crank if k=="ClutchReleaseBearing" else 0.0,Vector3.ZERO,-X*RELEASE*c)
	elif k=="ClutchSlavePushrod":
		var rod:=Cl.rod(c)
		_move(k,rod[0],(Cl.SLAVE-X*6)*.001,rod[1]*.001)
	elif k=="ClutchSlaveSpring": _move(k,Basis.from_scale(Vector3(1+.98*PUSH*c/.03566,1,1)),X*(Cl.SLAVE.x+54.33)*.001)
	elif k=="ClutchSlaveBoot": _move(k,Basis.from_scale(Vector3(1+PUSH*c/.0219,1,1)),X*(Cl.SLAVE.x-4.1)*.001)
	elif k=="ClutchMasterPushrod": _move(k,Basis.IDENTITY,Vector3.ZERO,Cl.SEAT_MASTER.basis*-Z*.015*c)
	elif k=="ClutchMasterBoot":
		var bore: Basis = Cl.SEAT_MASTER.basis
		_move(k,bore*Basis.from_scale(Vector3(1,1,1-.55*c))*bore.transposed(),Cl.SEAT_MASTER*(Z*13)*.001)


func _diff(k:String) -> void:
	var a:=state.carrier_angle*S.TURN
	var split:=state.split_angle*S.TURN
	if k.begins_with("TaperRace") or k in ["TaperShim","TaperSlinger"]: return
	if k.begins_with("TaperRollers"):
		_spin(k,.44*a,DIFF)
	elif "Planet" in k:
		var side:=1.0 if k.begins_with("Left") else -1.0
		var radial:=Y.rotated(X,k.right(1).to_int()*TAU/6+side*Q.SPREAD)
		var center:=DIFF+radial*.033
		# Fitted sun/pinion mesh, in the rotating carrier frame. Planet axes
		# travel with the case even when both axle speeds are equal.
		var orbit:=Basis(X,fposmod(a,TAU))
		var spin:=orbit*Basis(X,fposmod(-Q.INTERNAL_RATIO*side*split,TAU))
		_move(k,spin,Vector3.ZERO,DIFF+orbit*(center-DIFF)-spin*center)
	elif k.begins_with("Sun") or k.begins_with("SpringCup"):
		_spin(k,a+(-split if k.ends_with("-1") else split),DIFF)
	else: _spin(k,a,DIFF)


func _pair(g:int) -> float:
	# 3 and 4 idle on the input. The other loose gears idle on the countershaft.
	return -_counter*D.ratio(g) if g in [3,4] else -_drive/D.ratio(g)


func _synchro(k:String) -> void:
	var i:=GROUPS.find(k.substr(5,2))
	var axis:=Vector3.ZERO if i==1 else OUT
	var angle:=_drive if i==1 else _counter
	var shift:=state.travel(i)
	var dx:=0.0
	if k.ends_with("Sleeve"):
		dx=shift
	elif k.ends_with("Balls") or k.ends_with("Keys"):
		dx=clampf(shift,-.0006,.0006)
	elif "High" in k or "Low" in k:
		var high:bool="High" in k
		var g:=i*2+(2 if high else 1)
		if g==6: g=-1
		if k.ends_with("Dogs") or k.ends_with("Reactor"):
			angle=_pair(g)
		elif (shift>0)==high:
			dx=clampf(shift,-.00012,.00012)
			if state.stage==D.Stage.MATCH and state.target==g:
				angle+=S.TURN*signf(state.sync_nm)*PI/36.0
	_spin(k,angle,axis,X*dx)


func _gear(k:String) -> void:
	if k.begins_with("TReverseIdler"):
		if k not in ["TReverseIdlerShaft","TReverseIdlerRetainer"]:
			_spin(k,-_drive*15.0/G.IDLER_TEETH*(.5 if k.ends_with("Needles") else 1.0),IDLER)
		return
	var input:=k.begins_with("TInput")
	var axis:=Vector3.ZERO if input else OUT
	var shaft:=_drive if input else _counter
	var angle:=shaft
	if "Gear" in k:
		var g:=k.get_slice("Gear",1).left(1).to_int()
		if input==(g==3 or g==4): angle=_pair(g)
	elif k in ["TIntermediateReverse","TIntermediateReverseNeedles"]: angle=_pair(-1)
	elif k.ends_with("EndCirclip"): return
	elif "Bearing" in k:
		if k.ends_with("Rollers"):
			angle=(.43 if k.begins_with("TInputFront") else .41)*shaft
		elif not k.ends_with("Inner"): return
	if k.ends_with("Needles"): angle=.5*(angle+shaft)
	_spin(k,angle,axis)


func pose(d:D,crank_rad:float,exploded:float) -> void:
	state=d
	amount=exploded
	crank=crank_rad
	_drive=d.input_angle*S.TURN
	_counter=-d.carrier_angle*S.TURN*D.FINAL
	# Cover, PL Figs. 200–202. Cable levers turn on their studs. The shaft
	# collar turns with the finger to pick a lane and slides to select.
	var lane:=Basis(X,Tower.LANE_ANGLE*d.gate)
	for k:String in _nodes:
		if k.begins_with("TSync"): _synchro(k)
		elif k.begins_with("Clutch"): _clutch(k)
		elif k=="T850VSSpinion":
			# The drive gear turns with the right axle.
			_move(k,Basis(Vss.AXIS,S.TURN*fposmod((d.carrier_angle-d.split_angle)*Vss.RATIO,TAU)),Vss.CENTER*.001)
		elif k.begins_with("TInput") or k.begins_with("TIntermediate") or k.begins_with("TReverse"): _gear(k)
		elif k in FIFTH: _move(k,Basis.IDENTITY,Vector3.ZERO,X*d.travel(2))
		elif k.begins_with("Fork") or k.begins_with("Needles"):
			_move(k,Basis.IDENTITY,Vector3.ZERO,X*d.travel(GROUPS.find(k.right(2))))
		elif k in ["CrossoverArm","CrossoverCam"]: _move(k,Basis(Y,Tower.CROSS_ANGLE*d.gate),Tower.CROSSOVER*.001)
		elif k in ["SelectorArm","SelectorCam"]: _move(k,Basis(Y,-Tower.LEVER_ANGLE*d.selector),Tower.SELECTOR*.001)
		elif k in ["SelectorCarrier","SelectorFinger"]: _move(k,lane,Tower.SHAFT*.001,X*D.STROKE*d.selector)
		elif k=="ShiftBlocker": _move(k,lane,Tower.SHAFT*.001)
		elif _nodes[k].get_meta("section")=="quaife": _diff(k)
