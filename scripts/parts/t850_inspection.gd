## PL/SRT-4 21-65..80, figures 22–73. Body-fixed inspection displacements
## in metres. +X is away from the bell, +Z points to the differential cover.
## Display distances and timing are illustrative. Do not rotate the case
## when the manual turns it on the bench. Keep each mating axis continuous.
extends RefCounted

const Cl = preload("res://scripts/parts/t850_clutch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BENCH := ["T850","TInside","TEnd","TBare","TTop","TCase","TExterior"]
const GEAR_VIEWS := ["GearTrain","TPair","TInputView","TOutputView","TReverseView","Synchros","TSelector"]
const FORK_VIEWS := ["ShiftForks","TSelector"]

static func phase(t: float) -> String:
	if t < .12: return "Clutch & release fork"
	if t < .19: return "Shift cover · use neutral"
	if t < .23: return "Extension seal & screws"
	if t < .33: return "Switch & end plate"
	if t < .40: return "Bearing snap rings"
	if t < .51: return "End cover"
	if t < .58: return "Idler bolt & 1–2 / 5–R rail"
	if t < .72: return "Geartrain & reverse idler"
	if t < .82: return "3–4 rail & forks"
	if t < .90: return "Blocker & differential cover"
	if t < .94: return "Extension housing"
	return "Differential & magnet"


static func _case(id: String, d: Vector3, t: float) -> Vector3:
	# End plate and its eleven screws clear the bearing retainers before
	# the larger cover and its twelve screws slide past the two shafts.
	var cover := smoothstep(.427,.51,t)
	match id:
		"T850EndBolts": return X*(.09*smoothstep(.23,.27,t)+.72*smoothstep(.27,.33,t))
		"T850EndPlate": return X*.72*smoothstep(.27,.33,t)
		"T850CoverBolts": return X*(.10*smoothstep(.40,.427,t)+.56*cover)
		"T850EndHousing","T850OilTrough": return X*.56*cover
		"T850RailBushEnd": return X*(.56*cover-.055*smoothstep(.51,.54,t))
		"T850RailBushFront": return X*.055*smoothstep(.99,1,t)
		"T850FillPlug": return X*.56*cover+d*smoothstep(.23,.32,t)
		"T850BellFasteners": return Vector3.ZERO # Keep the engine joint hardware in the bell flange.
		"T850BellRetainerScrews": return -X*(.022*smoothstep(.108,.122,t)+.083*smoothstep(.122,.152,t))
		"T850IdlerBolt": return d*smoothstep(.51,.56,t)
		"T850BellCap","T850ForkPlug": return d*smoothstep(0,.10,t)
		"T850CradleSeal": return X*.075*smoothstep(.12,.18,t)
		"T850ExtensionSeal": return -X*(.10*smoothstep(.19,.215,t)+.20*smoothstep(.90,.94,t))
		"T850ExtensionBolts": return -X*(.058*smoothstep(.21,.24,t)+.20*smoothstep(.90,.94,t))
		"T850Extension": return -X*.20*smoothstep(.90,.94,t)
		"T850DiffBolts","T850ImpactStuds": return Z*(.095*smoothstep(.84,.86,t)+.40*smoothstep(.86,.90,t))
		"T850ImpactNuts": return Z*(.06*smoothstep(.82,.83,t)+.47*smoothstep(.83,.84,t))
		"T850ImpactBlocker": return Z*.47*smoothstep(.83,.84,t)
		"T850DiffCover": return Z*.40*smoothstep(.86,.90,t)
		"T850ChipMagnet": return d*smoothstep(.98,1,t)
	if id.begins_with("T850VSS"):
		return d*smoothstep(.12,.22,t)+Z*.40*smoothstep(.86,.90,t)
	if id.begins_with("T850Reverse"): return Y*.13*smoothstep(.23,.28,t)
	return d*smoothstep(.12,.23,t)


static func _train(id: String, t: float) -> Vector3:
	# The lifting bar carries both shafts, all engaged forks, the short
	# rail and reverse idler as a single unit (Figs. 35–37, 47–50).
	var lift := X*.35*smoothstep(.58,.72,t)
	# Figs. 41–44. The input bearing with its guide tube and the countershaft outer race
	# stay in the main casting until the train and differential are out. The flange of the
	# input bearing sits in the bell, so it leaves toward the clutch.
	if id.begins_with("TInputFrontBearing"): return -X*.040*smoothstep(.985,1,t)
	if id=="TIntermediateFrontBearing": return X*.058*smoothstep(.985,.995,t)
	if id.ends_with("EndCirclip"):
		var input := id.begins_with("TInput")
		return X*.405*smoothstep(.33 if input else .365,.36 if input else .395,t)+Y*.19*smoothstep(.36 if input else .395,.39 if input else .425,t)
	match id:
		"TReverseIdlerRetainer": return X*.46*smoothstep(.51,.55,t)
		"RailClip15": return X*.48*smoothstep(.51,.54,t)+Y*.20*smoothstep(.54,.58,t)
		"ShiftRail15": return X*.28*smoothstep(.53,.56,t)+Y*.20*smoothstep(.56,.59,t)
		"RailClip34": return lift+X*.125*smoothstep(.72,.74,t)+Y*.22*smoothstep(.74,.82,t)
		"ShiftRail34": return lift+Y*.165*smoothstep(.74,.82,t)
	if id.begins_with("TReverseIdler"):
		return lift-X*.075*smoothstep(.735,.82,t)+Vector3(0,-.085,-.115)*smoothstep(.72,.77,t)
	if _fork(id):
		# Shift lug and link stay on the 3/4 rail and all three forks lift clear of the
		# sleeve grooves before they move sideways.
		return lift+Y*.165*smoothstep(.74,.82,t)
	return lift


static func _fork(id: String) -> bool:
	return id.begins_with("Fork") or id.begins_with("Needles") or id in ["ShiftLug5R","ShiftLink5R","ShiftPins5R"]


static func _clutch(id: String, d: Vector3, t: float) -> Vector3:
	if id.begins_with("ClutchDisc") or id.begins_with("ClutchCover"):
		# The modular clutch comes off as a unit.
		return -X*.29*smoothstep(.05,.108,t)
	if id.begins_with("ClutchRelease"):
		if id.ends_with("Pivot"): return -X*.10*smoothstep(.10,.12,t)
		return -X*.19*smoothstep(.078,.11,t)
	if id.begins_with("ClutchSlave") or id in ["ClutchHydraulicCoupling","ClutchHydraulicLine"]:
		return X*.095*smoothstep(.02,.06,t)
	# The stem draws out of the barrel before the slave line moves off to the side.
	if id.begins_with("ClutchMaster") or id in ["ClutchHydraulicStem","ClutchHydraulicHose"]:
		return Cl.MOUTH*.115*smoothstep(0,.03,t)
	if id=="ClutchHydraulicClip": return Cl.MOUTH*.05*smoothstep(0,.03,t)
	return Vector3.ZERO


static func offset(view: String, section: String, id: String, d: Vector3, t: float) -> Vector3:
	if view=="FrontDrive": return Vector3.ZERO
	if section=="shield" and (view in BENCH or view=="FlywheelCover"):
		if view=="FlywheelCover": t*=.105
		if id=="T850CollarBolts": return -X*.048*smoothstep(0,.03,t)-Y*.246*smoothstep(.03,.09,t)
		if id=="T850CollarStuds": return -Y*(.045*smoothstep(0,.03,t)+.246*smoothstep(.03,.09,t))
		if id=="T850StructuralCollar": return -Y*.246*smoothstep(.03,.09,t)
		if view=="FlywheelCover" and id=="T850ShieldScrew": return X*.042*smoothstep(0,.03,t)-X*.39*smoothstep(.03,.105,t)
		return -X*.39*smoothstep(.03,.105,t)
	if view in BENCH:
		match section:
			"case": return _case(id,d,t)
			"gears": return _train(id,t)
			"shift":
				if id=="ShiftCableSeats": return _case("T850DiffCover",d,t)
				if id=="ShiftCableBolts": return Y*(.069*smoothstep(.12,.16,t)+.234*smoothstep(.16,.19,t))
				if _fork(id) or id.begins_with("ShiftRail") or id.begins_with("RailClip"):
					return _train(id,t)
				if id in ["SelectorArm","CrossoverArm"]: return Y*(.115*smoothstep(.103,.12,t)+.234*smoothstep(.16,.19,t))
				if id=="ShiftPlateBolts": return Y*(.069*smoothstep(.12,.16,t)+.234*smoothstep(.16,.19,t))
				return Y*.234*smoothstep(.16,.19,t)
			"quaife": return Z*.25*smoothstep(.94,.985,t)
			"clutch": return _clutch(id,d,t)
			"starter":
				# Keep the screws with the ears as the starter clears the shield.
				return -X*.46*smoothstep(0,.09,t)
	if view=="ShiftTower":
		if id in ["SelectorArm","CrossoverArm"]: return Y*(.13*smoothstep(0,.20,t)+.236*smoothstep(.4,1,t))
		if id=="ShiftPlateBolts": return Y*(.072*smoothstep(.20,.4,t)+.236*smoothstep(.4,1,t))
		return d*smoothstep(.4,1,t)
	if view in ["Quaife","QuaifeCore"] and "Planet" in id:
		# Stay in the carrier frame as it turns. Pull parallel to the bores.
		return X*d.x*1.7*smoothstep(.35,1,t)
	if view in GEAR_VIEWS and section=="gears":
		# Separate parallel shafts together before drawing their stacks
		# along X. The gear-builder datum retains the installed sequence.
		var axial := X*d.x
		if id.ends_with("Shaft"): axial=Vector3.ZERO
		return (d-X*d.x)*smoothstep(0,.31,t)+axial*1.65*smoothstep(.31,1,t)
	if view in FORK_VIEWS and section=="shift":
		if id.begins_with("RailClip"): return X*.28*smoothstep(0,.25,t)
		if id.begins_with("ShiftRail"): return X*.235*smoothstep(.18,.53,t)
		return d*smoothstep(.53,1,t)
	if view in ["Starter","StarterFit"]:
		if section=="starter": return -X*.13*smoothstep(0,1,t)
		return Vector3.ZERO
	if view=="FlywheelCover": return Vector3.ZERO
	if view in ["TForkPort","TForkOpen","TBell"]:
		if id=="T850ForkPlug": return d*smoothstep(0,.25,t)
		if section=="clutch": return _clutch(id,d,t*.12)
		return Vector3.ZERO
	if view in ["TFill","TSpeed","TBackUp","TDrain"]:
		if id.begins_with("T850Reverse"): return Y*.11*smoothstep(0,1,t)
		if id.begins_with("T850VSS") or "Plug" in id or "Drain" in id: return d*smoothstep(0,1,t)
		return Vector3.ZERO
	return d*smoothstep(0,1,t)
