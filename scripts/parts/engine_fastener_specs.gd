## Fastener callouts for the PL turbo engine. See ENGINE_FASTENERS.md for
## catalog applications, service procedures and limits of the model.
extends RefCounted

const S = preload("res://scripts/engine_specs.gd")
const Mount = preload("res://scripts/parts/t850_mounts.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")
const Air = preload("res://scripts/parts/air_cleaner.gd")
const Sensors = preload("res://scripts/parts/position_sensors.gd")
const Shaft = preload("res://scripts/parts/intermediate_shaft.gd")
const Pump = preload("res://scripts/parts/oil_pump.gd")

# A single entry applies to the whole named mesh. A reference to an assembly
# procedure is intentional where one torque would omit a step or sequence.
const SPECS := {
	"WaterPumpBolts":["Water pump to block","M6 × 1 × 22 mm • 6503255 • 4 bolts"],
	"StarterBolts":["Starter mounting bolts","M10 × 1.5 × 57 mm • 6506499AA • 3 bolts • 54 N·m"],
	"OilAdapterBolts":["Oil filter adapter to pan","M6 × 1 × 25 mm • 6102041AA • 3 screws • 12 N·m"],
	"OilCoolerBolt":["Oil cooler connector","Align tab and notch • 55 N·m • PL 9-153"],
	"OilPumpBolts":["Oil pump to block","28 N·m • PL 9-109 • Sizes unconfirmed"],
	"OilPumpScrews":["Oil pump cover plate","13 N·m • PL 9-151 • Size unconfirmed"],
	"CarrierSupportBolts":["Shaft bracket to block","M10 × 1.5 × 25 mm • 6101503 • 2 screws • 54 N·m"],
	"CarrierBolts":["Bearing to shaft bracket","M8 × 1.25 × 20 mm • 6101452 • 2 screws • 28 N·m"],
	"HotPipeNuts":["Lower charge pipe nuts","M8 × 1.25 • 6100050 • 2 with washers"],
	"FuelRailScrews":["Fuel rail to manifold","M8 × 1.25 × 18 mm • 6101506 • 2 bolts • 22.5 ± 3 N·m"],
	"CrankSensorBolt":["Crankshaft sensor bolt","9 N·m • PL 14-31 • Size unconfirmed"],
	"CamSensorBolts":["Camshaft sensor screws","9 N·m • 2003 VIN S • 2 screws • Size unconfirmed"],
	"CamTargetScrew":["Camshaft magnet screw","3.4 N·m • 2003 VIN S • Align both locating pins"],
	"SleeveAndBolt":["Knock sensor bolt","22 N·m • PL 8I-11 • Size unconfirmed"],
	"CoverFasteners":["Valve cover fasteners","PL Fig. 42 sequence • 4.5 → 9 → 12 N·m"],
	"BalanceCarrierBolts":["Balance shaft carrier","4 bolts • 54 N·m • PL 9-165 • Two bolt types"],
	"BalanceTensionerBolts":["Balance chain tensioner","12 N·m • Top first under load • See PL 9-167"],
	"AirboxScrews":["Air cleaner lid screws","5066221AB • 5 screws • Size unconfirmed"],
}


static func describe(key: String) -> Dictionary:
	if not SPECS.has(key): return {}
	var entry: Array = SPECS[key]
	return {"title":entry[0], "detail":entry[1]}


static func mixed(key: String) -> bool:
	return key in ["GirdleFasteners","HeadHardware","ThrottleHardware","ExhaustJointHardware",
		"EngineMountBolts","EngineMountSupportBolts","EngineMountUpperBolts","EngineMountLowerBolts"]


## Targets lie on the rendered heads in mesh-local space. The caller still
## ray tests them for occlusion before snapping a touch. Dimensions here
## follow each builder's geometry, independent of nominal catalog length.
static func tips(key: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	match key:
		"HeadHardware":
			for intake in [true,false]:
				var cam := Valvetrain.cam_center(intake)
				for x in Valvetrain.cam_journal_xs():
					for dz in [-22,22]: points.append(Vector3(x,cam.x+13.2,cam.y+dz))
			for i in range(-2,3):
				for side in [-1,1]:
					points.append(Vector3(i*S.BORE_SPACING,BlockHead.ROCKER_WELL_Y+21,side*BlockHead.HEAD_BOLT_Z))
		"GirdleFasteners":
			for i in range(-2,3):
				for side in [-1,1]:
					points.append(Vector3(i*S.BORE_SPACING,-27.8,115*side))
					if absi(i)!=1: points.append(Vector3(i*S.BORE_SPACING,-50.8,48*side))
		"CoverFasteners":
			for p in BlockHead.COVER_OUTER + [Vector2(-174,0),Vector2.ZERO,Vector2(174,0)]:
				var height := 11.0 if p.y!=0 else BlockHead.COVER_PLATEAU+3.5
				points.append(Vector3(p.x,BlockHead.HEAD_TOP+height+9.1,p.y))
		"ThrottleHardware":
			var frame := InductionParts._basis_along(InductionParts.TB_DIR)
			for pos: Vector2 in InductionParts.TB_BOLTS:
				points.append(InductionParts.TB_FACE+frame*Vector3(pos.x,pos.y,InductionParts.TB_BOLT_SEAT+6.7))
		"ExhaustJointHardware":
			for pos: Vector2 in BlockHead.mount_pattern(false):
				points.append(Vector3(pos.x,TurboParts.PORT_Y+pos.y,TurboParts.FLANGE_Z+21))
		"FuelRailScrews":
			for side in [-1,1]:
				points.append(Fuel.rail_seat(side)-Fuel.EAR_FRAME.z*(Fuel.STRAP_GAUGE+6.2))
		"OilPumpBolts":
			for p in Pump.MOUNTS: points.append(Pump._where(p,-235.5))
		"OilPumpScrews":
			# The central socket is a separate dark mesh.
			for p in Pump.SCREWS: points.append(Pump._where(p,Pump.BACK+2.12)+Vector3.UP*4)
		"AirboxScrews":
			for p in Air.SCREWS: points.append(Air.C+Vector3(p.x,61.2,p.y))
		"CrankSensorBolt":
			points.append(Sensors.CKP+Sensors.CKP_LUG+Vector3.FORWARD*11.7)
		"CamSensorBolts":
			var cam := Valvetrain.cam_center(true)
			for side in [-1,1]:
				points.append(Vector3(Sensors.CMP_X+13.5,cam.x+Sensors.CMP_DROP,cam.y+side*Sensors.CMP_SPAN))
		"CamTargetScrew":
			points.append(Vector3(220.5,3.5,0))
		"SleeveAndBolt":
			points.append(Vector3(0,96,-131))
		"CarrierBolts":
			for p in Shaft.EARS: points.append(Vector3(Shaft.STATION-11.1,p.y,-p.x))
		"CarrierSupportBolts":
			for x in [-98,-30]: points.append(Vector3(x,67,-64.9))
		"EngineMountBolts":
			points.append(Mount.ISO+Vector3.LEFT*(34.5+6*1.98))
			for p in [Vector2(-51,-40),Vector2(-51,40),Vector2(50,-31),Vector2(50,31)]:
				points.append(Mount.ISO+Vector3(30+4.8*1.98,p.x,p.y))
		"EngineMountUpperBolts","EngineMountLowerBolts":
			var upper := key=="EngineMountUpperBolts"
			var eye := Mount.TOP if upper else Mount.LOW
			points.append(eye+Vector3.LEFT*(24.5+6*1.98))
			points.append(eye+(Vector3(0,21+5.8*1.98,115) if upper else Vector3(-30-5.8*1.98,0,247)))
		"EngineMountSupportBolts":
			for p in [Vector2(-30,7),Vector2(-49,-45),Vector2(52,-46)]:
				points.append(Vector3(-296-5*1.98,Mount.ISO.y+p.x,p.y))
			for z in [13,83]: points.append(Mount.LOW+Vector3(43-5.5-5*1.98,72,z))
	for i in points.size(): points[i]*=.001
	return points


## Mesh-local metres from the triangle hit, before the Factory reflection.
## Only identify the fastener under the finger, even in exploded view.
static func at_hit(key: String, point: Vector3) -> Dictionary:
	var p := point * 1000.0
	match key:
		"GirdleFasteners":
			if absf(absf(p.z)-115)<8:
				return {"title":"Bedplate • outer row","detail":"M8 × 1.25 × 70 mm • 6504257 • PL 9-131 sequence"}
			if absf(absf(p.z)-48)<9:
				return {"title":"Main bearing • inner row","detail":"M11 • 6503387 • PL 9-131 sequence"}
		"HeadHardware":
			return _head(p)
		"EngineMountBolts","EngineMountSupportBolts","EngineMountUpperBolts","EngineMountLowerBolts":
			return _mount(key,p)
		"ThrottleHardware":
			var local := InductionParts._basis_along(InductionParts.TB_DIR).transposed() * (p-InductionParts.TB_FACE)
			var depth := InductionParts.TB_BOLT_SEAT-local.z
			if depth < -7 or depth > InductionParts.TB_BOLT_LENGTH+.1: return {}
			for seat: Vector2 in InductionParts.TB_BOLTS:
				if Vector2(local.x,local.y).distance_to(seat)<7.5:
					return {"title":"Throttle body to intake","detail":"M8 × 1.25 × 90 mm • 6501690 • 2 flange bolts"}
		"ExhaustJointHardware":
			# The same mesh includes the elbow, pipe flange and lower gasket.
			var z := p.z-TurboParts.FLANGE_Z
			if z>=-9.1 and z<=21.1:
				for pad: Vector2 in BlockHead.mount_pattern(false):
					if Vector2(p.x,p.y-TurboParts.PORT_Y).distance_to(pad)<8.8:
						return {"title":"Turbo manifold to head","detail":"Tighten from center out • PL 11-9 • See procedure"}
		_:
			return describe(key)
	return {}


static func _mount(key: String, p: Vector3) -> Dictionary:
	match key:
		"EngineMountBolts":
			# Right rail mount. The through-bolt shares this mesh with all four
			# flange screws. The torque for the center bolt is different.
			if Vector2(p.y-Mount.ISO.y,p.z-Mount.ISO.z).length()<13:
				return {"title":"Right mount through-bolt","detail":"M12 × 1.75 • 6508086AA • 118 N·m • Check length"}
			return {"title":"Right mount to frame rail","detail":"4 bolts • 28 N·m • Preserve alignment • PL 9-142"}
		"EngineMountUpperBolts":
			# Exclude the two small pad screws 41 mm ahead of the large eye.
			if absf(p.z-Mount.TOP.z)<13:
				return {"title":"Upper strut • engine end","detail":"115 N·m after joint alignment • PL 9-143, Fig. 96"}
			if absf(p.z-Mount.TOP.z-115)<13:
				return {"title":"Upper strut • tower end","detail":"115 N·m after joint alignment • PL 9-143, Fig. 96"}
		"EngineMountLowerBolts":
			if absf(p.z-Mount.LOW.z)<13:
				return {"title":"Lower strut • engine end","detail":"M12 × 1.75 × 90 mm • 6506067AA • Align per PL 9-143"}
			if absf(p.z-Mount.LOW.z-247)<13:
				return {"title":"Lower strut • crossmember","detail":"M12 × 1.75 / M8 × 1.25 stud • 6505658AA • PL 9-143"}
		"EngineMountSupportBolts":
			# The three pedestal bolts sit between the upper and lower
			# brackets. Only the pedestal uses the PL 9-158 specification.
			if p.y<0:
				return {"title":"Lower strut bracket","detail":"Bracket to block • M10 × 1.5 × 35 mm • 6101864"}
			if absf(p.y-Mount.ISO.y)<65:
				return {"title":"Engine support bracket","detail":"61 N·m • PL 9-158 • Size unconfirmed"}
	return {}


static func _head(p: Vector3) -> Dictionary:
	# Match real fastener axes rather than the end plugs in this same mesh.
	if p.y<=BlockHead.ROCKER_WELL_Y+21.1:
		var x := snappedf(p.x,S.BORE_SPACING)
		if absf(x)<=2*S.BORE_SPACING and Vector2(p.x-x,absf(p.z)-BlockHead.HEAD_BOLT_Z).length()<10.2:
			return {"title":"Cylinder head to block","detail":"M11 × 1.5 × 146 mm • 6504033 • PL Fig. 26 sequence"}
	var journals := Valvetrain.cam_journal_xs()
	for intake in [true,false]:
		var cam := Valvetrain.cam_center(intake)
		if p.y<cam.x+4.7 or p.y>cam.x+13.4: continue
		for x in journals:
			if Vector2(p.x-x,absf(p.z-cam.y)-22).length()>6.6: continue
			# Fig. 32 identifies the shared front bridge and the left rear
			# thrust cap on the intake cam. Fig. 35 covers the smaller pairings.
			if x==journals[0] or (intake and x==journals[-1]):
				return {"title":"Camshaft end cap","detail":"M8 × 1.25 × 40 mm • 6101527 • 28 N·m • PL 9-120"}
			return {"title":"Camshaft bearing cap","detail":"M6 × 1 × 35 mm • 6100918 • 12 N·m • PL Fig. 35"}
	return {}
