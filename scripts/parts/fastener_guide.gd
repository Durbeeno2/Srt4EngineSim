## 2004 EDV + DDR. PL 21-66 through 21-84, 21-94 and 21-126.
## See T850.md for plate numbers and unresolved catalog differences.
## Keep grouped meshes for Android. Resolve hardware in local coordinates
## so that the same screw remains selectable as its assembly turns or lifts.
extends RefCounted

const Motor = preload("res://scripts/parts/engine_fastener_specs.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Mount = preload("res://scripts/parts/t850_mounts.gd")
const Shift = preload("res://scripts/parts/t850_shift.gd")
const Diff = preload("res://scripts/parts/t850_quaife.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const VSS = preload("res://scripts/parts/t850_vss.gd")
const Water = preload("res://scripts/parts/water_pump.gd")
const Shield = preload("res://scripts/parts/flywheel_shield.gd")

const TRANS := {
	"TInputFifthStakeNut":["Fifth gear stake nut","262 N·m • Replace and stake at four points • PL 21-110"],
	"DriveplateBolts":["Driveplate to crank","M10 × 1 × 18 mm • 6503465 • 95 N·m • Lock & Seal"],
	"ModuleBolts":["Modular clutch to driveplate","M10 × 1.5 × 13.2 mm • 6504383 • 88 N·m"],
	"T850BellRetainerScrews":["Input bearing retainer","5069048AA • 12 N·m • PL 21-79 • Size unconfirmed"],
	"T850IdlerBolt":["Reverse idler shaft to case","54 N·m • PL 21-73 • Size unconfirmed"],
	"TransMountBolts":["Transaxle bracket","M10 × 1.5 × 30 mm • 6506019AA • 68 N·m"],
	"TransMountFrameBolts":["Mount to body","M8 × 1.25 × 35 mm • 6102067AA • 28 N·m"],
	"TransMountThroughBolt":["Transaxle isolator","Through-bolt • 122 N·m • PL 21-80 • Size unconfirmed"],
	"ShiftCableBolts":["Shift cable bracket","M12 × 1.75 × 25 mm • Coned washer • 6100341"],
	"T850ImpactNuts":["Impact blocker","28 N·m • PL 21-84 • Size unconfirmed"],
	"ShiftPlateBolts":["Shift cover","M8 × 1.25 × 40 mm • 6100298 • 28 N·m"],
	"T850CoverBolts":["End housing","M8 × 45 mm • Coned washer • 6100299 • 28 N·m • Pitch unconfirmed"],
	"T850EndBolts":["End plate","5069183AA • 28 N·m • Size unconfirmed"],
	"T850ExtensionBolts":["Axle extension","M8 × 1.25 × 33 mm • 6500511 • 28 N·m"],
	"T850DiffBolts":["Differential cover","54 N·m • Set includes 4 × M10 × 1.5 × 65 mm • Positions unconfirmed"],
	"RingBolts":["Ring gear","M10 × 1 × 29 mm • 6502034 • 95 N·m"],
	"CarrierScrews":["Quaife body","Lock & Seal adhesive • 39 N·m • Size unconfirmed"],
	"T850VSSbolt":["Speed sensor screw","M6 × 1 × 18 mm • 6501714 • 7 N·m"],
	"T850ShieldScrew":["Flywheel shield","M6 × 1 × 16 mm • 6501755 • Screw with washer"],
	"T850CollarBolts":["Horizontal collar bolts","3 bolts • 108 N·m • PL 21-81 • Lengths unconfirmed"],
	"T850CollarStuds":["Vertical collar studs","M10 × 1.5 / M8 × 1.25 • 54 mm • 6502564 • 54 N·m at collar"],
	"T850DrainPlug":["Transaxle drain plug","23 N·m • 4797323 • Separate from rubber fill plug"]
}

static func known(key:String) -> bool:
	return key in TRANS or key=="T850BellFasteners" or key in Motor.SPECS or Motor.mixed(key)


# Local head centres in metres. The order is for identification only.
static func tips(key:String) -> PackedVector3Array:
	var points:=PackedVector3Array()
	match key:
		"TInputFifthStakeNut": points.append(Vector3(502.5,0,16))
		"DriveplateBolts":
			for j in 8: points.append(RotatingParts.crank_bolt_tip(j))
		"ModuleBolts":
			for j in 4: points.append(RotatingParts.module_bolt_tip(j))
		"T850BellRetainerScrews":
			for j in 2: points.append(Case.retainer_tip(j)+Vector3.UP*3.8)
		"T850IdlerBolt": points.append(Case.idler_tip())
		"ShiftCableBolts":
			for p in Shift.CABLE_SEATS: points.append(p+Vector3.UP*Shift.CABLE_HEAD)
		"T850ImpactNuts":
			for p in Case.BLOCKER: points.append(Case.blocker_tip(p))
		"ShiftPlateBolts":
			for v in Shift.BOLTS: points.append(Shift.C+Vector3(v.x,16.5,v.y))
		"T850CoverBolts":
			for i in Case.END_LUGS: points.append(Case.cover_seat(i)+Vector3.RIGHT*7.52)
		"T850EndBolts":
			for v in Case.PLATE_HOLES: points.append(Vector3(556.4+3.05*1.88,v.x,v.y))
		"T850ExtensionBolts":
			for a in Case.EXTENSION_ANGLES: points.append(Case.extension_seat(a)-Vector3.RIGHT*7.52)
		"T850BellFasteners":
			for i in [0,1,12,3]:
				points.append(Vector3(261 if i==3 else 255.28,Case.EARS[i].x,Case.EARS[i].y))
		"RingBolts","CarrierScrews":
			var ring:=key=="RingBolts"
			for i in range(0 if ring else 1,12):
				var circle:=Vector2.from_angle(i*PI/6)*(66 if ring else 49)
				points.append(Diff.C+Vector3(16.53 if ring else 38,circle.y,-circle.x))
		"T850DrainPlug": points.append(Case.Service.DRAIN+Vector3(7.45,1.25,0))
		"T850CollarBolts":
			for i in [4,7,8]:
				var depth:=17.0 if i==4 else 8.0
				var radius:=5.9 if i==4 else 4.9
				points.append(Vector3(Shield.FACE-5.02-depth-radius*1.74,Case.EARS[i].x,Case.EARS[i].y))
		"T850CollarStuds","HotPipeNuts":
			const Tabs=preload("res://scripts/parts/charge_mounts.gd")
			for side in [-1,1]:
				var y:=Shield.PIPE_SEAT
				if key=="HotPipeNuts": y-=Tabs.FOOT_GAUGE+.075+7.42
				points.append(Vector3(Shield.STUD_X+(5 if key=="HotPipeNuts" else 7),y,Shield.STUD_Z*side))
		"T850VSSbolt": points.append(VSS.SCREW+VSS.AXIS*11.7)
		"T850ShieldScrew": points.append(Vector3(Shield.FACE+5.32,Shield.SCREW.y,-Shield.SCREW.x))
		"WaterPumpBolts":
			for p in Water.BOLTS: points.append(Water._pose(-227.5,p).origin*1000)
		"OilAdapterBolts":
			for p in BlockHead.ADAPTER_BOLTS: points.append(BlockHead.OIL_ADAPTER_MOUNT+Vector3(p.x,p.y,17.2))
		"StarterBolts":
			for p in Starter.MOUNTS:
				points.append(Vector3(Starter.FACE-8.6-Starter.seat_depth(p),p.y,-p.x))
		"T850DiffBolts":
			for side in [-1,1]:
				for v in Case.DIFF_SEATS[side]:
					points.append(Case.diff_seat(v,side)+Vector3.BACK*Case.DIFF_HEAD)
		"TransMountBolts":
			for p in Mount.TRANS_SEATS: points.append(p+Vector3.RIGHT*(Mount.FOOT_MM+Mount.CASE_HEAD))
		"TransMountFrameBolts":
			for p in Mount.FRAME_SEATS: points.append(p-Vector3.RIGHT*7.5)
		"TransMountThroughBolt": points.append(Mount.CROSS_HEAD+Vector3.RIGHT*11.88)
		_: return Motor.tips(key)
	for i in points.size(): points[i]*=.001
	return points


static func at_hit(key:String,point:Vector3,heads:PackedVector3Array) -> Dictionary:
	var slot:=0
	var best:=INF
	for i in heads.size():
		var d:=heads[i].distance_squared_to(point)
		if d<best:
			best=d
			slot=i
	if key=="T850BellFasteners":
		if slot==3: return {"title":"Bellhousing stud","detail":"5102725AA • Thread and length unconfirmed"}
		return {"title":"Bellhousing bolt %d / 3"%(slot+1),"detail":"M12 × 1.75 × 50 mm • 6501742 • 108 N·m"}
	if not key in TRANS: return Motor.at_hit(key,point)
	var entry:Array=TRANS[key]
	var title:String=entry[0]
	if heads.size()>1: title+="  %d / %d"%[slot+1,heads.size()]
	return {"title":title,"detail":entry[1]}
