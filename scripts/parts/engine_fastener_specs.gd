## Fastener callouts for the PL turbo engine. See ENGINE_FASTENERS.md for
## catalog applications, service procedures and limits of the model.
extends RefCounted

const PDC = preload("res://scripts/parts/service_pdc.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const CoolerLines = preload("res://scripts/parts/oil_cooler_lines.gd")
const Chain = preload("res://scripts/parts/balance.gd")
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
	"StarterOutputNut":["Starter B+ captive nut","10 N·m • PL 8F-41 • Thread unconfirmed"],
	"GeneratorOutputNut":["Generator B+ nut","11.3 N·m • PL 8F-27 • Thread unconfirmed"],
	"PowerDistributionCenterMounts":["PDC to fender","2 mounting screws • PL 8W-97-3 • Size unconfirmed"],
	"PowerDistributionCenterFeedNut":["Battery cable to PDC","Inboard B+ nut and washer • Size unconfirmed"],
	"PowerDistributionCenterLinkNut":["PDC bus link","Outboard post • Size and torque unconfirmed"],
	"EngineMountUpperPadBolts":["Upper torque strut bracket","2 screws • PL Fig. 126 • Size unconfirmed"],
	"EngineMountUpperTowerBolt":["Upper strut • tower end","115 N·m after joint alignment • PL 9-143, Fig. 96"],
	"EngineMountRailBolts":["Right mount to frame rail","M8 × 1.25 × 35 mm • 6102067AA • 28 N·m • Align per PL 9-142"],
	"EngineMountLowerSideBolts":["Lower bracket • timing side","M10 × 1.5 • 2 side screws • Length assignment unconfirmed"],
	"CompressorSupportBolts":["Lower bracket • radiator side","M10 × 1.5 • 2 front screws • Length assignment unconfirmed"],
	"SurgeValveBolts":["Turbo bypass valve cover","3 screws • Thread size unconfirmed"],
	"ThermostatFasteners":["Thermostat housing to head","M8 × 1.25 × 32 mm • 6504171 • 3 screws"],
	"ThermostatOutletBolts":["Coolant outlet to housing","M6 × 1 × 30 mm • 6101939 • 2 screws"],
	"TimingCoverScrews":["Front timing cover","M4.8 × 1.59 × 25 mm • 6101952 • 3 upper, 4 lower • 6 N·m"],
	"CamSprocketBolt":["Cam sprocket bolt","M12 × 1.5 × 52 mm • 6501405 • 115 N·m • Flared washer"],
	"IntercoolerNuts":["Intercooler mounting nuts","M6 × 1 • 6503102 • 4 nuts • 8 N·m • PL 11-12"],
	"IntercoolerStuds":["Intercooler mounting studs","6506217AA • 4 studs • Length unconfirmed"],
	"TurboSupportUpperNut":["Turbo through-bolt nut","M10 × 1.5 • Fitted to upper through-bolt"],
	"TurboSupportLowerNut":["Turbo support foot nut","M10 × 1.5 • Fitted to block stud"],
	"ElbowSupportUpperNut":["Outlet support upper nut","M8 × 1.25 • Fitted to elbow stud"],
	"ElbowSupportLowerNut":["Outlet support foot nut","M10 × 1.5 • Fitted to block stud"],
	"TurboSupportUpper":["Turbo strut to casting","M10 × 1.5 × 45 mm • 6501596 • Fitted position"],
	"TurboSupportLower":["Turbo strut to block","M10 × 1.5 × 36 mm • 6507562AA • Fitted position"],
	"ElbowSupportUpper":["Elbow support to elbow","M8 × 1.25 × 49.9 mm • 6506423AA"],
	"ElbowSupportLower":["Elbow support to block","M10 × 1.5 • 6506343AA • 57 mm overall"],
	"IntakeSupportBolt":["Intake support to plenum","M10 × 1.5 × 20 mm • 6500399 • Torque disputed"],
	"IntakeManifoldBolts":["Intake manifold to head","M8 × 1.25 • 5 bolts • 23 N·m • PL 9-155"],
	"WaterPumpBolts":["Water pump to block","M6 × 1 × 22 mm • 6503255 • 4 bolts"],
	"StarterBolts":["Starter mounting bolts","M10 × 1.5 × 57 mm • 6506499AA • 3 bolts • 54 N·m"],
	"OilAdapterBolts":["Oil filter adapter to pan","M6 × 1 × 25 mm • 6102041AA • 3 screws • 12 N·m"],
	"OilCoolerBolt":["Oil cooler connector","Align tab and notch • 55 N·m • PL 9-153"],
	"OilPumpBolts":["Oil pump to block","M8 × 1.25 • 6100296 • 3 bolts • 28 N·m • Length unconfirmed"],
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
	return key in CoolerLines.KEYS or key in TurboParts.LINE_KEYS or key in TurboParts.OUTLET_KEYS or key in ["PowerSteeringHardware","GeneratorBolts","ACBolts","PistonOilJet1","PistonOilJet2","PistonOilJet3","PistonOilJet4",
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4","CrankDamper","OilPickupTube","WaterPumpInletRetainer",
		"TimingBackplateBolts","AirboxHardware","TimingSpindles","AccessoryBolts","GirdleFasteners","HeadHardware","ThrottleHardware","ExhaustJointHardware","CrankTarget",
		"EngineMountBolts","EngineMountSupportBolts","EngineMountUpperBolts","EngineMountLowerBolts"]


## Targets lie on the rendered heads in mesh-local space. The caller still
## ray tests them for occlusion before snapping a touch. Dimensions here
## follow each builder's geometry, independent of nominal catalog length.
static func tips(key: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	match key:
		"StarterOutputNut": points.append(Starter.SOLENOID+Vector3(67.64,15.6,-3))
		"GeneratorOutputNut": points.append(Accessories.pulley_center("alternator")+Vector3(146.76,6.6,47))
		"PowerDistributionCenterMounts":
			for z in PDC.MOUNT_Z: points.append(PDC.BASE+Vector3(94,PDC.MOUNT_Y+9.,z))
		"PowerDistributionCenterFeedNut": points.append(PDC.FEED+Vector3(5.85,10,0))
		"PowerDistributionCenterLinkNut": points.append(PDC.LINK+Vector3(5.65,8.15,0))
		"OilCoolerBolt": points.append(BlockHead.OIL_SEAT+Vector3(66.5,8,0))
		"BalanceTensionerBolts":
			var chain:=Chain.new()
			var axis:=Vector2.from_angle(chain.end_angle)
			for t in [.52,.80]:
				var pos:Vector2=(axis*chain.upper_radius).lerp(Chain.LOWER+axis*chain.lower_radius,t)+axis*13
				points.append(Vector3(Chain.DRIVE_X-10,pos.y,-pos.x))
		"GeneratorBolts":
			var gen:=Accessories.pulley_center("alternator")
			for x in Accessories.SHIELD_X: points.append(gen+Vector3.RIGHT*x+Accessories.SHIELD_AXIS*78.6)
			for p in BlockHead.GENERATOR_UPPER: points.append(Vector3(p.x,p.y,118))
			for p in Accessories.GEN_LOWER: points.append(Vector3(p.x,p.y,130))
			points.append(gen+Vector3(21,-77,-30))
			points.append(gen+Vector3(121,-70,-30))
			points.append(gen+Vector3(32,76,-24))
			points.append(gen+Vector3(64,76,19))
			points.append(gen+Vector3(139,7,47))
		"AccessoryBolts":
			points.append(Accessories.TENSIONER_PIVOT+Vector3.LEFT*2.5)
			points.append(Accessories.pulley_center("acc_tensioner")+Vector3.LEFT*31)
		"PowerSteeringHardware":
			var pump:=Accessories.pulley_center("ps_pump")
			for p in Accessories.PUMP_EARS: points.append(pump+Vector3(96,p.x,p.y))
			for p in Accessories.STRUT_FEET: points.append(Accessories.strut_seat(p)+Vector3.FORWARD*8.5)
		"ACBolts":
			for x in Accessories.AC_X:
				for side in [-1,1]: points.append(Accessories.pulley_center("ac")+Vector3(x,side*63,-48))
		"TimingCoverScrews":
			for p in BlockHead.FRONT_UPPER+BlockHead.FRONT_LOWER: points.append(Vector3(-276.6,p.y,-p.x))
		"TimingBackplateBolts":
			for p in BlockHead.REAR_SMALL: points.append(Vector3(-232.5,p.y,-p.x))
			for p in BlockHead.REAR_SHARED: points.append(Vector3(-239.5,p.y,-p.x))
		"TimingSpindles":
			for pulley in Valvetrain.belt_pulleys():
				if pulley.name not in ["idler","tensioner"]: continue
				var c:=Vector3(Valvetrain.BELT_X,pulley.c.x,pulley.c.y)
				points.append(c+Vector3.LEFT*17)
				if pulley.name=="tensioner":
					points.append(Valvetrain.TENSIONER_BOLT_SEAT+Vector3.LEFT*Valvetrain.TENSIONER_HEAD)
		"WaterPumpInletRetainer": points.append(BlockHead.INLET_STAY+Vector3.FORWARD*6.8)
		"ThermostatFasteners":
			for v in BlockHead.WATER_BOLTS: points.append(BlockHead.WATER_FACE+Vector3(v.x,v.y,-20.5))
		"ThermostatOutletBolts":
			for v in BlockHead.CROWN_BOLTS: points.append(BlockHead.WATER_CROWN+Vector3(v.x,16.9,v.y))
		"OilPickupTube": points.append(BlockHead.PICKUP_SEAT+Vector3(0,-9.2,-18))
		"PistonOilJet1","PistonOilJet2","PistonOilJet3","PistonOilJet4": points.append(BlockHead.JET_MOUNT+Vector3.DOWN*8.4)
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4":
			for side in [-1,1]: points.append(Vector3(0,-25,side*31.7))
		"CamSprocketBolt": points.append(Vector3.LEFT*21.8)
		"CrankDamper": points.append(Vector3.LEFT*48)
		"AirboxHardware": points=Air.mount_tips()
		"IntercoolerStuds": points=InductionParts.intercooler_stud_tips()
		"IntercoolerNuts": points=InductionParts.intercooler_nut_tips()
		"HeadHardware":
			for intake in [true,false]:
				var cam := Valvetrain.cam_center(intake)
				for x in Valvetrain.cam_journal_xs():
					for dz in [-22,22]: points.append(Vector3(x,cam.x+13.2,cam.y+dz))
			for i in range(-2,3):
				for side in [-1,1]:
					points.append(Vector3(i*S.BORE_SPACING,BlockHead.ROCKER_WELL_Y+21,side*BlockHead.HEAD_BOLT_Z))
		"GirdleFasteners":
			for p in BlockHead.OUTER_SEATS: points.append(Vector3(p.x,-54.2,p.y))
			for i in range(-2,3):
				for side in [-1,1]:
					points.append(Vector3(i*S.BORE_SPACING,BlockHead.MAIN_SEAT_Y-8.8,side*BlockHead.MAIN_BOLT_Z))
		"BalanceCarrierBolts":
			for p in BlockHead.CARRIER_SEATS: points.append(Vector3(p.x,-141 if p.x<0 else -119,p.y))
		"CrankTarget":
			for v in Sensors.TARGET_SCREWS: points.append(Vector3(178.5,v.y+3.8,-v.x))
		"TurboSupportUpper","TurboSupportLower","ElbowSupportUpper","ElbowSupportLower",\
		"TurboSupportUpperNut","TurboSupportLowerNut","ElbowSupportUpperNut","ElbowSupportLowerNut":
			points.append(preload("res://scripts/parts/manifold_supports.gd").hot_tip(key))
		"IntakeSupportBolt": points.append(preload("res://scripts/parts/manifold_supports.gd").INTAKE_TIP)
		"IntakeManifoldBolts":
			for pos: Vector2 in BlockHead.mount_pattern(true):
				points.append(Vector3(pos.x,InductionParts.PORT_Y+pos.y,InductionParts.HEAD_FACE_Z-18))
		"SurgeValveBolts":
			var frame:=InductionParts._basis_along(TurboParts.SURGE_NORMAL)
			for pt in TurboParts._surge_bolt_centres():
				points.append(TurboParts.SURGE_SEAT+frame*Vector3(pt.x,pt.y,7.8))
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
				points.append(Vector3(pos.x,TurboParts.PORT_Y+pos.y,TurboParts.FLANGE_Z+17))
		"FuelRailScrews":
			for side in [-1,1]:
				points.append(Fuel.rail_seat(side)-Fuel.EAR_FRAME.z*(Fuel.STRAP_GAUGE+6.2))
		"OilPumpBolts":
			for p in Pump.MOUNTS: points.append(Pump._where(p,-236.5))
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
			for p in Shaft.BLOCK_PADS: points.append(p-Shaft.CENTER+Vector3.BACK*(Shaft.PAD_GRIP+Shaft.PAD_HEAD))
		"EngineMountBolts":
			points.append(Mount.SOCKET_SEAT+Vector3.LEFT*Mount.SOCKET_FLOOR)
		"EngineMountRailBolts":
			for p in Mount.RAIL_HOLES:
				points.append(Mount.ISO+Vector3(30+7.5,p.x,p.y))
		"EngineMountUpperTowerBolt":
			points.append(Mount.TOP+Vector3(0,21+5.8*1.98,115))
		"EngineMountUpperBolts","EngineMountLowerBolts":
			var upper := key=="EngineMountUpperBolts"
			var eye := Mount.TOP if upper else Mount.LOW
			points.append(eye+Vector3.LEFT*(24.5+(6*1.98 if upper else 11.0)))
			if not upper: points.append(Mount.STUD_END)
		"EngineMountSupportBolts":
			for p in BlockHead.PEDESTAL_STATIONS:
				points.append(Vector3(Mount.SUPPORT_X-Mount.SUPPORT_HEAD,p.y,-p.x))
		"EngineMountUpperPadBolts":
			for z in [0,-36]: points.append(Mount.REAR_BOLT+Vector3(0,5*1.98,z))
		"EngineMountLowerSideBolts":
			for seat in Mount.SIDE_SEATS: points.append(seat+Vector3.LEFT*9)
		"CompressorSupportBolts":
			for seat in Accessories.AC_SEATS: points.append(seat+Vector3.FORWARD*9)
	if key in CoolerLines.KEYS: points=CoolerLines.tips(key)
	if key in TurboParts.OUTLET_KEYS: points=TurboParts.outlet_tips(key)
	if key in TurboParts.LINE_KEYS: points=TurboParts.line_tips(key)
	for i in points.size(): points[i]*=.001
	return points


## Mesh-local metres from the triangle hit, before the Factory reflection.
## Only identify the fastener under the finger, even in exploded view.
static func at_hit(key: String, point: Vector3) -> Dictionary:
	var p := point * 1000.0
	if key in CoolerLines.KEYS: return CoolerLines.hint(key)
	if key in TurboParts.OUTLET_KEYS: return TurboParts.outlet_hit(p,key)
	if key in TurboParts.LINE_KEYS: return TurboParts.line_hint(key,p)
	match key:
		"AccessoryBolts":
			var d:=p-Accessories.TENSIONER_PIVOT
			if Vector2(d.y,d.z).length()<10.4 and d.x<=6.05:
				return {"title":"Accessory tensioner mount","detail":"M10 × 1.5 • 6101763 • Length unconfirmed"}
			d=p-Accessories.pulley_center("acc_tensioner")
			if Vector2(d.y,d.z).length()<9.1 and d.x<=-22.95:
				return {"title":"Accessory tensioner roller","detail":"Separate from the pivot bolt • Size unconfirmed"}
		"GeneratorBolts":
			var g:=p-Accessories.pulley_center("alternator")
			for x in Accessories.SHIELD_X:
				if g.distance_to(Vector3.RIGHT*x+Accessories.SHIELD_AXIS*76)<7:
					return {"title":"Alternator heat shield","detail":"2 upper screws • 4.5 N·m • PL 8F-27 • Size unconfirmed"}
			for v in BlockHead.GENERATOR_UPPER:
				if Vector2(p.x,p.y).distance_to(v)<11 and p.z<=118.1:
					return {"title":"Alternator adjuster bracket","detail":"M10 × 1.5 × 25 mm • 6101503 • 2 screws"}
			for v in Accessories.GEN_LOWER:
				if Vector2(p.x,p.y).distance_to(v)<11 and p.z<=130.1:
					if v.y==87: return {"title":"Alternator pivot bracket","detail":"M10 × 1.5 × 45 mm • 6101512 • 54 N·m"}
					return {"title":"Lower bracket support","detail":"Size unconfirmed • See PL 8F-26"}
			if Vector2(g.y+77,g.z+30).length()<11:
				if g.x>=110: return {"title":"Alternator pivot nut","detail":"M10 × 1.5 • 6502987 • Locking retainer"}
				return {"title":"Alternator pivot bolt","detail":"M10 × 1.5 × 105 mm • 6101623 • 54 N·m"}
			if g.distance_to(Vector3(32,76,-24))<11:
				return {"title":"Alternator to adjuster","detail":"M10 × 1.5 • 6101448 • Nut with washer"}
			if g.distance_to(Vector3(64,76,19))<10:
				return {"title":"Alternator adjustment screw","detail":"M8 × 1.25 × 95 mm • 6503705 • Check belt tension"}
			if g.x>=133 and g.x<=139.1 and Vector2(g.y-1,g.z-47).length()<8.2:
				return {"title":"Alternator B+ terminal nut","detail":"11.3 N·m • PL 8F-27 • Size unconfirmed"}
		"ACBolts":
			var a:=p-Accessories.pulley_center("ac")
			for x in Accessories.AC_X:
				if Vector2(a.x-x,absf(a.y)-63).length()<9.6 and a.z>=-48.1 and a.z<=57.4:
					return {"title":"A/C compressor to bracket","detail":"M8 × 1.25 × 100 mm • 6503219 • 4 screws • 28 N·m"}
		"PowerSteeringHardware":
			var d:=p-Accessories.pulley_center("ps_pump")
			for v in Accessories.PUMP_EARS:
				if Vector2(d.y,d.z).distance_to(v)<10.6 and d.x>=19:
					return {"title":"Steering pump to support","detail":"6101234 • 3 bolts • 28 N·m • Size unconfirmed"}
			for v in Accessories.STRUT_FEET:
				if Vector2(p.x,p.y).distance_to(v)<10.5 and p.z> -130:
					return {"title":"Steering support to block","detail":"M10 × 1.5 × 25 mm • 6101503 • 2 screws • 54 N·m"}
		"TimingBackplateBolts":
			if p.z>75: return {"title":"Rear cover to oil pump","detail":"M8 • 2 bolts • 28 N·m • PL Fig. 143 • Length unconfirmed"}
			return {"title":"Rear timing cover","detail":"M6 × 1 × 20 mm • 6502926 • 4 bolts • 12 N·m"}
		"TimingSpindles":
			if p.y>200 and p.x<=Valvetrain.BELT_X-9:
				return {"title":"Timing belt idler","detail":"6507550AA • 61 N·m • PL 9-109 • Size unconfirmed"}
			if p.y<180 and p.x<=Valvetrain.BELT_X-9:
				return {"title":"Timing tensioner lock bolt","detail":"25 N·m • PL 9-109 • Size unconfirmed"}
			if p.distance_to(Valvetrain.TENSIONER_BOLT_SEAT)<13:
				return {"title":"Tensioner to block","detail":"61 N·m • Retained bolt • Align per PL 9-162"}
		"WaterPumpInletRetainer":
			var d:=p-BlockHead.INLET_STAY
			if d.z<=-1.59 and Vector2(d.x,d.y).length()<6.6:
				return {"title":"Water pump inlet tube stay","detail":"M6 × 1 × 14 mm • 6100274 • Coned washer"}
		"OilPickupTube":
			var d:=p-BlockHead.PICKUP_SEAT
			if d.y<=-3.99 and Vector2(d.x,d.z+18).length()<6.6:
				return {"title":"Oil pickup tube","detail":"M6 × 1 × 14 mm • 6100274 • Coned washer • Check procedure"}
		"PistonOilJet1","PistonOilJet2","PistonOilJet3","PistonOilJet4":
			var d:=p-BlockHead.JET_MOUNT
			if d.y<=-2.55 and Vector2(d.x,d.z).length()<5.5:
				return {"title":"Piston cooling jet","detail":"Seat jet first • 12 N·m • PL 9-152 • Size unconfirmed"}
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4":
			if Vector2(p.x,absf(p.z)-31.7).length()<6.9 and absf(p.x)<7:
				return {"title":"Connecting rod cap","detail":"27 N·m + 90° • PL 9-108 • See replacement procedure"}
		"CrankDamper":
			if p.x<=-35.49 and Vector2(p.y,p.z).length()<20.05:
				return {"title":"Crank damper bolt","detail":"M12 × 1.75 × 87.5 mm • 6503553 • 136 N·m"}
		"AirboxHardware": return Air.mount_hit(p)
		"GirdleFasteners":
			if absf(p.z)>85:
				return {"title":"Bedplate • outer row","detail":"M8 × 1.25 × 70 mm • 6504257 • PL 9-131 sequence"}
			if absf(absf(p.z)-BlockHead.MAIN_BOLT_Z)<10.3:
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
				if Vector2(local.x,local.y).distance_to(seat)<7.65:
					return {"title":"Throttle body to intake","detail":"M8 × 1.25 × 90 mm • 6501690 • 2 flange bolts"}
		"CrankTarget":
			for v in Sensors.TARGET_SCREWS:
				if p.x>=174.95 and Vector2(-p.z,p.y).distance_to(v)<5.6:
					return {"title":"Crank target wheel","detail":"T30 • 4 new screws • 13 N·m • PL 9-130 Fig. 59"}
		"ExhaustJointHardware":
			var z := p.z-TurboParts.FLANGE_Z
			if z>=-19.1 and z<=17.1:
				for pad: Vector2 in BlockHead.mount_pattern(false):
					if Vector2(p.x,p.y-TurboParts.PORT_Y).distance_to(pad)<8.8:
						return {"title":"Turbo manifold to head","detail":"M8 × 1.25 • Center out • PL 11-9 sequence"}
		_:
			return describe(key)
	return {}


static func _mount(key: String, p: Vector3) -> Dictionary:
	match key:
		"EngineMountBolts":
			if Vector2(p.y-Mount.ISO.y,p.z-Mount.ISO.z).length()<13:
				return {"title":"Right mount through-bolt","detail":"M12 × 1.75 × 85 mm • OE 6506379AA • 118 N·m"}
		"EngineMountUpperBolts":
			# Exclude the two small pad screws ahead of the large eye.
			if absf(p.z-Mount.TOP.z)<13:
				return {"title":"Upper strut • engine end","detail":"115 N·m after joint alignment • PL 9-143, Fig. 96"}
		"EngineMountLowerBolts":
			if absf(p.z-Mount.LOW.z)<13:
				return {"title":"Lower strut • engine end","detail":"M12 × 1.75 × 90 mm • 6506067AA • Align per PL 9-143"}
			if absf(p.z-Mount.LOW.z-247)<13:
				return {"title":"Lower strut • crossmember","detail":"M12 × 1.75 / M8 × 1.25 • 120 mm stud • 6505658AA"}
		"EngineMountSupportBolts":
			# Only the pedestal uses the PL 9-158 specification.
			for station in BlockHead.PEDESTAL_STATIONS:
				if Vector2(-p.z,p.y).distance_to(station)<=11:
					var shared:bool=station==BlockHead.TENSIONER_INDEX
					return {"title":"Support • tensioner ear" if shared else "Engine support bracket",
						"detail":"M10 × 1.5 × 100 mm • 6503703 • 61 N·m"}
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
			if Vector2(p.x-x,absf(p.z-cam.y)-22).length()>8.2: continue
			# Fig. 32 identifies the shared front bridge and the left rear
			# thrust cap on the intake cam. Fig. 35 covers the smaller pairings.
			if x==journals[0] or (intake and x==journals[-1]):
				return {"title":"Camshaft end cap","detail":"M8 × 1.25 × 40 mm • 6101527 • 28 N·m • PL 9-120"}
			return {"title":"Camshaft bearing cap","detail":"M6 × 1 × 35 mm • 6100918 • 12 N·m • PL Fig. 35"}
	return {}
