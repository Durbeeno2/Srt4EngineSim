## 2004 EDV + DDR. PL 21-66 through 21-84, 21-94 and 21-126.
## See T850.md for plate numbers and unresolved catalog differences.
## Keep grouped meshes for Android. Resolve hardware in local coordinates
## so that the same screw remains selectable as its assembly turns or lifts.
extends RefCounted

const Motor = preload("res://scripts/parts/engine_fastener_specs.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Mount = preload("res://scripts/parts/t850_mounts.gd")
const LeftMount = preload("res://scripts/parts/left_mount.gd")
const Shift = preload("res://scripts/parts/t850_shift.gd")
const Diff = preload("res://scripts/parts/t850_quaife.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const VSS = preload("res://scripts/parts/t850_vss.gd")
const Water = preload("res://scripts/parts/water_pump.gd")
const Shield = preload("res://scripts/parts/flywheel_shield.gd")
const Brace = preload("res://scripts/parts/bending_brace.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
# Drawn on the engine. All the other gearbox screws turn with the box.
const ON_ENGINE := ["DriveplateBolts","ModuleBolts","TransMountBolts","TransMountFrameBolts","TransMountFrameNut","TransMountThroughBolt","T850ShieldScrew",
	"T850CollarBolts","T850CollarStuds","T850BraceLongBolt","T850BraceBolt","T850BraceEngineBolts"]

const TRANS := {
	"TInputFifthStakeNut":["Fifth gear stake nut","262 N·m • Replace and stake at four points • PL 21-110"],
	"DriveplateBolts":["Driveplate to crank","M10 × 1 × 18 mm • 6503465 • 95 N·m • Lock & Seal"],
	"ModuleBolts":["Modular clutch to driveplate","M10 × 1.5 × 13.2 mm • 6504383 • 88 N·m"],
	"T850BellRetainerScrews":["Input bearing retainer","5069048AA • 12 N·m • PL 21-79 • Size unconfirmed"],
	"T850IdlerBolt":["Reverse idler shaft to case","54 N·m • PL 21-73 • Size unconfirmed"],
	"TransMountBolts":["Transaxle bracket","M10 × 1.5 × 30 mm • 6506019AA • 68 N·m"],
	"TransMountFrameBolts":["Mount to body","M8 × 1.25 × 35 mm • 6102067AA • 4 screws • 28 N·m"],
	"TransMountFrameNut":["Mount to body stud","M8 × 1.25 nut with washer • 6102440AA"],
	"TransMountThroughBolt":["Transaxle isolator","6506176AA • 122 N·m • PL 21-80 • About M12 × 110 mm, from the drawing"],
	"ShiftCableBolts":["Shift cable bracket","M12 × 1.75 × 25 mm • Coned washer • 6100341"],
	"T850ImpactNuts":["Impact blocker","28 N·m • PL 21-84 • M8 by its size in Fig. 38"],
	"T850ImpactStuds":["Impact blocker studs in the differential cover","6505314AA • 2 in place of cover screws • Torque not listed"],
	"ShiftPlateBolts":["Shift cover","M8 × 1.25 × 40 mm • 6100298 • 28 N·m"],
	"T850CoverBolts":["End housing","M8 × 45 mm • Coned washer • 6100299 • 28 N·m • Pitch unconfirmed"],
	"T850EndBolts":["End plate","5069183AA • 28 N·m • Size unconfirmed"],
	"T850ExtensionBolts":["Axle extension","M8 × 1.25 × 33 mm • 6500511 • 28 N·m"],
	"T850DiffBolts":["Differential cover","4 × M10 × 1.5 × 65 mm 6501400, 3 × 4856863, 1 × 5069045AA • 54 N·m • Positions unconfirmed"],
	"RingBolts":["Ring gear","M10 × 1 × 29 mm • 6502034 • 95 N·m"],
	"CarrierScrews":["Quaife body","Lock & Seal adhesive • 39 N·m • Size unconfirmed"],
	"T850VSSbolt":["Speed sensor screw","M6 × 1 × 18 mm • 6501714 • 7 N·m"],
	"T850ShieldScrew":["Flywheel shield","M6 × 1 × 16 mm • 6501755 • Screw with washer"],
	"T850CollarBolts":["Horizontal collar bolt, rear","6101962 • M12 × 1.75 • 108 N·m • PL 21-81 • Length unconfirmed"],
	"T850BraceLongBolt":["Bending brace and collar to bellhousing","M12 × 1.75 × 120 mm • 6502874 • Brace 61 N·m, collar 108 N·m • PL 21-81"],
	"T850BraceBolt":["Bending brace to bellhousing","6101962 • M12 × 1.75 • 61 N·m • PL 21-81 • Length unconfirmed"],
	"T850BraceEngineBolts":["Bending brace to bedplate","M10 × 1.5 × 30 mm • 6506019AA • 61 N·m • PL 21-81"],
	"T850CollarStuds":["Vertical collar studs","M10 × 1.5 / M8 × 1.25 • 54 mm • 6502564 • 54 N·m at collar"],
	"T850DrainPlug":["Transaxle drain plug","23 N·m • 4797323 • Separate from rubber fill plug"]
}

static func known(key:String) -> bool:
	return key in TRANS or key=="T850BellFasteners" or key in Motor.SPECS or Motor.mixed(key)


# Local head centres in metres. The order is for identification only.
static func tips(key:String) -> PackedVector3Array:
	var points:=PackedVector3Array()
	var X:=Vector3.RIGHT
	match key:
		"TInputFifthStakeNut": points.append(Vector3(544.75,13,22.5))
		"DriveplateBolts":
			for j in 8: points.append(RotatingParts.crank_bolt_tip(j))
		"ModuleBolts":
			for j in 4: points.append(RotatingParts.module_bolt_tip(j))
		"T850BellRetainerScrews":
			for j in 2: points.append(Case.retainer_tip(j)+Vector3(.1,3.9,0))
		"T850IdlerBolt": points.append(Case.idler_tip())
		"ShiftCableBolts":
			for p in Shift.CABLE_SEATS: points.append(p+Vector3.UP*Shift.CABLE_HEAD)
		"T850ImpactNuts":
			for i in 2: points.append(Case.Final.blocker_tip(i))
		"ShiftPlateBolts":
			for v in Shift.BOLTS: points.append(Shift.C+Vector3(v.x,Shift.BOLT_SEAT+7.4,v.y))
		"T850CoverBolts":
			for i in Case.END_LUGS: points.append(Case.cover_seat(i)+X*7.52)
		"T850EndBolts":
			for v in Case.Cover.PLATE_HOLES: points.append(Vector3(Case.Cover.PLATE_SEAT+Case.Cover.PLATE_HEAD,v.x+3.7,v.y)) # beside the recess
		"T850ExtensionBolts":
			for i in Case.Final.EXTENSION_SCREWS.size(): points.append(Case.Final.extension_seat(i)-X*7.52)
		"T850BellFasteners":
			for i in Case.Bell.SCREWED:
				points.append(Vector3(Case.Bell.bolt_seat(i)+11.28*Fit.TRUE,Case.EARS[i].x,Case.EARS[i].y))
		"RingBolts","CarrierScrews":
			var ring:=key=="RingBolts"
			for i in range(0 if ring else 1,12):
				var circle:=Vector2.from_angle(i*PI/6)*(66 if ring else 49)
				points.append(Vector3(Diff.JOINT+24.53 if ring else Diff.C.x+38,Diff.C.y+circle.y,Diff.C.z-circle.x))
		"T850DrainPlug": points.append(Case.Service.DRAIN+Case.Service.DRAIN_FRAME*Vector3(7.7,-1.25,0))
		"T850CollarBolts": points.append(Shield.ear_screw()-X*11.28)
		"T850BraceLongBolt": points.append(Brace.lower()+X*(Brace.TUBE_START-11.28))
		"T850BraceBolt": points.append(Brace.upper()+X*(Brace.BOSS_START-11.28))
		"T850BraceEngineBolts":
			for p in Brace.PADS.slice(1): points.append(p-Vector3.BACK*(Brace.LAND+9.0))
		"T850CollarStuds","HotPipeNuts":
			const Tabs=preload("res://scripts/parts/charge_mounts.gd")
			for side in [-1,1]:
				var y:float=Shield.pipe_seat(side)
				if key=="HotPipeNuts": y-=Tabs.FOOT_GAUGE+.075+7.42
				points.append(Vector3(Shield.STUD_X+(5 if key=="HotPipeNuts" else 7),y,Shield.STUD_Z*side))
		"T850VSSbolt": points.append(VSS.SCREW+VSS.AXIS*11.7)
		"T850ShieldScrew": points.append(Vector3(Shield.FACE+5.32,Shield.SCREW.y,-Shield.SCREW.x))
		"WaterPumpBolts":
			for p in Water.BOLTS: points.append(Water._pose(-222.86,p).origin*1000)
		"OilAdapterBolts":
			for p in BlockHead.ADAPTER_BOLTS: points.append(BlockHead.OIL_ADAPTER_MOUNT+Vector3(p.x,p.y,BlockHead.ADAPTER_TOP+7.6))
		"StarterBolts":
			for i in 3: points.append(Starter.screw_seat(i)+Starter.screw_head(i)*8.6)
		"T850DiffBolts":
			for side in [-1,1]:
				for v in Case.Final.DIFF_SEATS[side]:
					if Case.Final.is_stud(side,Case.Final.DIFF_SEATS[side].find(v)): continue
					points.append(Case.Final.diff_seat(v,side)+Vector3.BACK*Case.Final.DIFF_HEAD)
		"TransMountBolts":
			for p in LeftMount.SEATS: points.append(p+X*LeftMount.SEAT_HEAD)
		"TransMountFrameBolts":
			for p in LeftMount.RAIL_SEATS: points.append(p-X*LeftMount.RAIL_HEAD)
		"TransMountThroughBolt": points.append(LeftMount.THROUGH+X*LeftMount.THROUGH_HEAD)
		"TransMountFrameNut": points.append(LeftMount.NUT_SEAT+Basis(X,LeftMount.LEAN)*Vector3.UP*8.2+X*5)
		_: return Motor.tips(key)
	if (key in TRANS and not key in ON_ENGINE) or key in ["T850BellFasteners","StarterBolts"]:
		for i in points.size(): points[i]=Fit.at(points[i])
	for i in points.size(): points[i]*=.001
	return points


## Heads of a mesh without a list of its own: one surface point near the
## middle of every separate piece.
static func loose(mesh:Mesh) -> PackedVector3Array:
	var points:=PackedVector3Array()
	if mesh==null: return points
	var cells:={}
	for surface in mesh.get_surface_count():
		for v:Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var cell:=Vector3i((v/.005).floor())
			if not cells.has(cell): cells[cell]=[]
			cells[cell].append(v)
	while not cells.is_empty():
		var line:=[cells.keys()[0]]
		var piece:=PackedVector3Array()
		while not line.is_empty():
			var at:Vector3i=line.pop_back()
			if not cells.has(at): continue
			piece.append_array(PackedVector3Array(cells[at]))
			cells.erase(at)
			for x in [-1,0,1]:
				for y in [-1,0,1]:
					for z in [-1,0,1]:
						if cells.has(at+Vector3i(x,y,z)): line.append(at+Vector3i(x,y,z))
		var middle:=Vector3.ZERO
		for v in piece: middle+=v/piece.size()
		var best:=piece[0]
		for v in piece:
			if v.distance_squared_to(middle)<best.distance_squared_to(middle): best=v
		points.append(best)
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
		return {"title":"Bellhousing bolt %d / 3"%(slot+1),"detail":"M12 × 1.75 × 50 mm • 6501742 • 108 N·m"}
	if not key in TRANS: return Motor.at_hit(key,point)
	var entry:Array=TRANS[key]
	var title:String=entry[0]
	if heads.size()>1: title+="  %d / %d"%[slot+1,heads.size()]
	return {"title":title,"detail":entry[1]}
