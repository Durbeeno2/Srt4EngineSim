## Fastener callouts for the PL turbo engine. See ENGINE_FASTENERS.md for
## catalog applications, service procedures and limits of the model.
extends RefCounted

const GeneratorMount = preload("res://scripts/parts/generator_mount.gd")
const PDC = preload("res://scripts/parts/service_pdc.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const CoolerLines = preload("res://scripts/parts/oil_cooler_lines.gd")
const Chain = preload("res://scripts/parts/balance.gd")
const S = preload("res://scripts/engine_specs.gd")
const Mount = preload("res://scripts/parts/t850_mounts.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")
const Air = preload("res://scripts/parts/air_cleaner.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Sensors = preload("res://scripts/parts/position_sensors.gd")
const Head = preload("res://scripts/parts/cylinder_head.gd")
const Shaft = preload("res://scripts/parts/intermediate_shaft.gd")
const Pump = preload("res://scripts/parts/oil_pump.gd")
const Timing = preload("res://scripts/parts/timing_drive.gd")
const Covers = preload("res://scripts/parts/timing_covers.gd")
const Case = preload("res://scripts/parts/crankcase.gd")
const Tray = preload("res://scripts/parts/battery_tray.gd")

# A single entry applies to the whole named mesh. A reference to an assembly
# procedure is intentional where one torque would omit a step or sequence.
const SPECS := {
	"StarterOutputNut":["Starter battery cable nut","M8 with washer • 6101809 • 10 N·m • PL 8F-41"],
	"GeneratorOutputNut":["Generator B+ nut","6101802 • 11.3 N·m • PL 8F-27 • Thread not listed"],
	"PowerDistributionCenterMounts":["PDC to fender","2 mounting screws • PL 8W-97-3 • Size unconfirmed"],
	"PowerDistributionCenterFeedNut":["Battery cable to PDC","Inboard B+ nut and washer • Size unconfirmed"],
	"PowerDistributionCenterLinkNut":["PDC bus link","Outboard post • Size and torque unconfirmed"],
	"EngineMountUpperPadBolts":["Upper strut iron bracket to engine bracket","M10 × 1.5 × 60 mm • 6505699AA • 2 screws"],
	"EngineMountUpperCoreBolt":["Upper strut to its iron bracket","M12 × 1.75 • Comes with the strut • Length and torque not listed"],
	"EngineMountUpperTowerBolt":["Upper strut • tower end","M12 × 1.75 • 6507491AA • 115 N·m after joint alignment • PL 9-143, Fig. 96"],
	"EngineMountRailBolts":["Right mount to frame rail","M8 × 1.25 × 35 mm • 6102067AA • 28 N·m • Align per PL 9-142"],
	"EngineMountLowerSideBolts":["Lower strut bracket to block","M10 × 1.5 × 35 mm • 6101864 • 4 screws"],
	"SurgeValveBolts":["Turbo bypass valve cover","3 screws • Thread size unconfirmed"],
	"ThermostatFasteners":["Thermostat housing to head","M8 × 1.25 × 32 mm • 6504171 • 3 screws"],
	"ThermostatOutletBolts":["Coolant outlet to housing","M6 × 1 × 30 mm • 6101939 • 2 screws"],
	"TimingCoverScrews":["Front timing cover","M4.8 × 1.59 × 25 mm • 6101952 • 3 upper, 4 lower • 6 N·m"],
	"CamSprocketBolt":["Cam sprocket bolt","M12 × 1.5 × 52 mm • 6501405 • 115 N·m • Flared washer"],
	"IntercoolerNuts":["Intercooler mounting nuts","M6 × 1 • 6503102 • 4 nuts • 8 N·m • PL 11-12"],
	"IntercoolerStuds":["Intercooler mounting studs","6506217AA • 4 studs • Length unconfirmed"],
	"TurboSupportUpperNut":["Turbo support upper nut","M10 × 1.5 • 6101510 • 54 N·m • PL 11-9"],
	"TurboSupportLowerNut":["Support nut at the block","M10 × 1.5 • 6101510 • Holds both supports • 54 N·m • PL 11-9"],
	"ElbowSupportUpperNut":["Elbow support nut","M10 × 1.5 • 6101510 • 54 N·m • PL 11-9"],
	"TurboSupportUpper":["Turbo support upper screw","M10 × 1.5 × 45 mm • 6501596 • 54 N·m • PL 11-9"],
	"TurboSupportLower":["Support stud at the block","M10 × 1.5 • 57 mm overall • 6506343AA • Shared by both supports"],
	"ElbowSupportUpper":["Elbow support stud","M10 × 1.5 • 52 mm overall • 6507562AA"],
	"IntakeSupportBolt":["Intake support to plenum","M10 × 1.5 × 20 mm • 6500399 • Torque disputed"],
	"IntakeManifoldBolts":["Intake manifold to head","M8 × 1.25 × 30 mm • 6503131 • 5 bolts • 23 N·m • PL 9-155"],
	"WaterPumpBolts":["Water pump to block","M6 × 1 × 22 mm • 6503255 • 4 bolts"],
	"StarterBolts":["Starter mounting bolts","M10 × 1.5 × 57 mm • 6506499AA • 3 bolts • 54 N·m"],
	"OilAdapterBolts":["Oil filter adapter to pan","M6 × 1 × 25 mm • 6102041AA • 3 screws • 12 N·m"],
	"OilCoolerBolt":["Oil cooler connector","Align tab and notch • 55 N·m • PL 9-153"],
	"OilPumpBolts":["Oil pump to block","M8 × 1.25 × 25 mm • 6100296 • 5 bolts, the catalog lists 4 • 28 N·m"],
	"OilPumpScrews":["Oil pump cover plate","6 countersunk screws • 13 N·m • PL 9-151 • Size not listed"],
	"CarrierSupportBolts":["Shaft bracket to block","M10 × 1.5 × 25 mm • 6101503 • 2 screws • 54 N·m"],
	"CarrierBolts":["Bearing to shaft bracket","M8 × 1.25 × 20 mm • 6101452 • 2 screws • 28 N·m"],
	"HotPipeNuts":["Lower charge pipe nuts","M8 × 1.25 • 6100050 • 2 with washers"],
	"FuelRailScrews":["Fuel rail to manifold","M8 × 1.25 × 18 mm • 6101506 • 2 bolts • 22.5 ± 3 N·m"],
	"CrankSensorBolt":["Crankshaft sensor bolt","9 N·m • PL 14-31 • Size unconfirmed"],
	"CamSensorBolts":["Camshaft sensor screws","9 N·m • 2003 VIN S • 2 screws • Size unconfirmed"],
	"CamTargetScrew":["Camshaft magnet screw","M6 × 1 × 40 mm • 6503688 • 3.4 N·m • Align both locating pins"],
	"SleeveAndBolt":["Knock sensor bolt","22 N·m • PL 8I-11 • Size unconfirmed"],
	"CoverFasteners":["Head cover fasteners","PL Fig. 42 sequence • 4.5 → 9 → 12 N·m"],
	"BalanceCarrierBolts":["Balance shaft carrier","2 × M10 × 1.5 × 108 mm 6503389, 2 × 6504878AA • 54 N·m • PL 9-165"],
	"BalanceTensionerBolts":["Balance chain tensioner","M6 × 1 × 35 mm • 6100279 • 12 N·m • Top first under load, PL 9-167"],
	"AirboxScrews":["Air cleaner lid screws","5066221AB • 5 screws • Size unconfirmed"],
	"HeaterBolts":["Heater tube bracket","2 screws to head and block • PL 7-24 • Size and torque not listed"],
	"RecoveryScrews":["Coolant recovery bottle","1/4-14 × 7/8 in • 6034716 with nut 6503676 • 4 N·m • PL 7-21"],
	"RadiatorFanFasteners":["Radiator fans","Shroud 7.5 N·m • Motor screws 3.8 N·m • Fan nut 6.2 N·m • PL 7-31"],
	"HeatShieldScrews":["Turbocharger heat shield","6506461AA • 28 N·m • PL 11-9 • Size not listed"],
	"MAPBolts":["MAP sensor","M6 × 1 × 14 mm • 6507220AA • 2 screws • Torque not listed for the turbo engine"],
	"LeftAxleOuterNut":["Left hub nut","6503685 • 244 N·m • New cotter pin 6500336 • PL 3-3"],
	"RightAxleOuterNut":["Right hub nut","6503685 • 244 N·m • New cotter pin 6500336 • PL 3-3"],
	"PSRackNut":["Pressure line to steering gear","Tube nut • 34 N·m • PL 19-9"],
	"PSRetainerBolt":["Steering hose bracket","M10 × 1.5 × 30 mm • 6506019AA • 61 N·m • PL 19-47"],
	"PSCoolerBolts":["Power steering cooler to crossmember","6505911AA • 2 screws behind the cooler, reached from above • 10 N·m • size not listed • PL 13-12, 19-42"],
	"SolenoidScrews":["Boost solenoid bracket","6511167AA • 2 screws into the air box lid • Torque not listed"],
	"PCMSupportBolts":["PCM bracket to radiator support","Number, size and torque not listed for the turbo car"],
	"PCMFasteners":["PCM to bracket","M6 × 1 • 6100048 • 3 nuts • Torque not listed for the turbo car"],
	"PCMMountScrews":["PCM bracket screws","M6 × 1 × 25 mm • 6102141AA • Torque not listed for the turbo car"],
	"EngineMountUpperBodyBolts":["Upper strut bracket to strut tower","M12 × 1.75 • 6101099 with nut 6501247 • Torque not listed"],
	"BatteryTrayScrews":["Battery tray to the mount bracket, front","M6 × 1 × 20 mm • 6101455 • 2 screws • 23 N·m in PL 8F-6, 34 N·m in PL 5-59"],
	"BatteryTrayNuts":["Battery tray to the mount bracket, rear","M6 × 1 • 6100048 • 2 nuts • 23 N·m in PL 8F-6, 34 N·m in PL 5-59"],
	"BatteryHoldDownBolt":["Battery clamp","M8 × 1.25 × 30 mm • 6101863 • 23 N·m • PL 8F-6"],
	"WastegateActuatorBolts":["Wastegate actuator bracket","2 screws • Sold with the turbocharger"],
	"TurboShaftNut":["Compressor wheel nut","Sold with the turbocharger • Not a service part"],
	"ClutchMasterScrews":["Clutch fluid reservoir bracket","Size and torque not listed"],
	"HotElbowClamps":["Charge hose clamp","1.7 N·m • PL 11-11"],
	"ChargeClamps":["Charge hose clamp","1.7 N·m • PL 11-11"],
	"InletClamp":["Clean air hose clamp","1.7 N·m • PL 11-14"],
	"AirboxElbowScrews":["Air cleaner elbow screws","4 screws from inside the box • Number and size not confirmed"],
}


## One fastener: seat under the head, outward direction, head height and
## radius, title and detail. Used for snapping and for naming the hit.
static func _row(seat:Vector3,dir:Vector3,head:float,radius:float,title:String,detail:String,shank:=.6) -> Dictionary:
	return {"seat":seat,"dir":dir,"head":head,"radius":radius,"title":title,"detail":detail,"shank":shank}


static func _drive(p:Vector2,x:float) -> Vector3:
	return Vector3(x,p.y,-p.x)


static func rows(key:String) -> Array:
	var out := []
	const L := Vector3.LEFT
	const B := Vector3.BACK
	const F := Vector3.FORWARD
	const D := Vector3.DOWN
	match key:
		"GeneratorShieldScrews":
			for h:Vector2 in GeneratorMount.HOLES: out.append(_row(GeneratorMount.hole_seat(h),Vector3.UP,5.4,9.2,
				"Generator heat shield","2 upper screws • 4.5 N·m • PL 8F-27 • Size not listed"))
		"GeneratorBolts":
			var gen:=Accessories.pulley_center("alternator")
			for p:Vector3 in GeneratorMount.FEET: out.append(_row(p,B,9,10.8,
				"Generator adjusting bracket","M10 × 1.5 × 25 mm • 6101503 • 2 screws"))
			for i in 2:
				var p:Vector2=BlockHead.GENERATOR_LOWER[i]
				out.append(_row(Vector3(p.x,p.y,Accessories.GEN_FOOT+1.1*i),B,9,10.8,
					"Generator pivot bracket" if i==0 else "Generator pivot bracket and heat shield","M10 × 1.5 × 45 mm • 6101512 • 54 N·m"))
			var pivot:=gen+Accessories.GEN_PIVOT
			out.append(_row(pivot+L*40,L,9,10.8,"Generator pivot bolt","M10 × 1.5 × 105 mm • 6101623 • 54 N·m"))
			out.append(_row(pivot+Vector3.RIGHT*42,Vector3.RIGHT,20.7,10.8,"Generator pivot nut","M10 × 1.5 • 6502987 • Locking retainer",3))
			var swing:=gen+Accessories.GEN_SWING
			out.append(_row(swing+L*(Accessories.EAR_WIDTH*.5+2),L,12.5,10.8,"Generator to adjusting bracket","M10 × 1.5 × 50 mm • 6504286 with nut 6101448",3))
			out.append(_row(GeneratorMount.jack_seat(),GeneratorMount.along(),7.5,9.4,"Generator adjustment screw","M8 × 1.25 × 95 mm • 6503705 • Check belt tension"))
			out.append(_row(gen+Accessories.GEN_STUD-Vector3.RIGHT*6,Vector3.RIGHT,6.1,8.4,"Generator B+ terminal nut","11.3 N·m • PL 8F-27 • Size not listed",.3))
		"AccessoryBolts":
			out.append(_row(Accessories.TENSIONER_PIVOT+Vector3.RIGHT*5,L,8.5,10.6,"Accessory tensioner to bracket","M10 × 1.5 • 6101763 • Length not listed"))
			out.append(_row(Accessories.pulley_center("acc_tensioner")+L*23,L,4.5,9.1,"Accessory tensioner roller","Sold with the tensioner 4668509AE"))
		"PowerSteeringHardware":
			for p in Accessories.PUMP_BORES: out.append(_row(Vector3(Accessories.PUMP_FACE+4,p.x,p.y),Vector3.RIGHT,7.5,9.4,
				"Steering pump to support","M8 × 1.25 × 45 mm • 6101614, in the parts book 6101234 • 3 screws • 28 N·m"))
			for seat in Accessories.SUPPORT_SEATS: out.append(_row(seat,F,8.5,10.6,"Steering support to block","M10 × 1.5 × 25 mm • 6101503 • 2 screws • 54 N·m"))
		"ACBolts":
			for i in 4:
				var c:Vector2=Accessories.AC_LUGS[i]
				out.append(_row(Vector3(c.x,c.y,Accessories.AC_PAD-Accessories.AC_GRIPS[i]),F,9,10.8,"A/C compressor to bracket",
					"M10 × 1.5 × 45 mm • 6101512 • 28 N·m" if i>1 else "M10 × 1.5 • Upper pair, length not listed • 28 N·m"))
		"TimingCoverScrews":
			for p in Covers.UPPER+Covers.LOWER: out.append(_row(_drive(p,Covers.screw_seat(p)),L,4.6,5.4,SPECS[key][0],SPECS[key][1]))
		"TimingBackplateBolts":
			for p in Covers.SMALL: out.append(_row(_drive(p,Covers.PLATE-3),L,5,6.7,"Rear timing cover","M6 × 1 × 20 mm • 6502926 • 4 screws • 12 N·m"))
			for p in Covers.SHARED: out.append(_row(_drive(p,Covers.PLATE-3),L,6.5,8.1,"Rear cover to oil pump","M8 • 2 bolts • 28 N·m • PL Fig. 143 • Length not listed"))
		"TimingSpindles":
			out.append(_row(_drive(Timing.IDLER,Timing.X-9.7),L,9.6,9.1,"Timing belt idler","6507550AA • 61 N·m • PL 9-109 • Size not listed"))
			out.append(_row(_drive(Timing.TENSIONER+Timing.TENSIONER_PIVOT,Timing.X-10.4),L,8.4,7.6,"Timing tensioner lock bolt","25 N·m • PL 9-109 • Sold with the tensioner"))
			out.append(_row(_drive(Timing.BRACKET_BOLT,Timing.BRACKET_FACE),L,9.4,9.6,"Tensioner to block","M10 • 6506019AA • 61 N·m • Align per PL 9-162"))
		"BalanceTensionerBolts":
			for p in [Chain.PIVOT,Chain.ADJUSTER]: out.append(_row(_drive(p,-216.6),L,5.2,8.4,SPECS[key][0],SPECS[key][1]))
		"BalanceGuideBolts":
			out.append(_row(_drive(Chain.STUD,-221.5),L,.5,3.4,"Balance gear cover stud","M6 × 1 × 40 mm • 6505188AA • 12 N·m • PL 9-166",32))
			out.append(_row(_drive(Chain.STUD,-216),L,5.4,8.6,"Balance chain guide nut","M6 × 1 • 6100047 • 12 N·m",1))
		"BalanceRearCover":
			for p in Chain.REAR_SCREWS: out.append(_row(_drive(p,Chain.BACK+5.5),Vector3.RIGHT,5,6.7,"Balance carrier rear cover","M6 × 1 × 18 mm • 6501714 • 4 screws • 12 N·m • PL 9-167"))
		"BalanceAccessPlate":
			for p in Chain.CORNERS: out.append(_row(_drive(p,Chain.EARS-1.3),L,5,6.7,"Balance chain cover","M6 × 1 × 45 mm • 6100271 • %d screws • 12 N·m • PL 9-167"%Chain.CORNERS.size()))
		"EccentricShaft":
			out.append(_row(Vector3(-217.9-Chain.GEAR_X,0,0),L,8.3,8,"Balance shaft screw","M8 × 1.25 × 25 mm • 6501404 • 28 N·m • PL 9-166",3.6))
		"OilPickupTube":
			out.append(_row(Pump.PICKUP_SCREW+D*4,D,5.2,6.7,"Oil pickup tube","M6 × 1 × 14 mm • 6100274 • 23 N·m"))
		"PistonOilJetScrew1","PistonOilJetScrew2","PistonOilJetScrew3","PistonOilJetScrew4":
			out.append(_row(Case.JET_SCREW+D*1.6,D,1.4,5.2,"Piston cooling jet","6507682AA • Seat the jet first • 12 N·m • PL 9-152 • Size not listed"))
		"GirdleFasteners":
			for p in Case.OUTER: out.append(_row(Vector3(p.x,Case.SEAT,p.y),D,6.7,8,"Bedplate • outer row","M8 × 1.25 × 70 mm • 6504257 • PL 9-131 sequence"))
			for x in Case.MAIN_X:
				for side in [-1,1]: out.append(_row(Vector3(x,Case.SEAT,side*Case.MAIN_Z),D,8.8,9.8,"Main bearing • inner row","M11 • 6503387 • PL 9-131 sequence"))
		"OilPumpBolts":
			for p in Pump.MOUNTS: out.append(_row(_drive(p,Pump.FLANGE),L,6.5,8.1,SPECS[key][0],SPECS[key][1]))
		"OilPumpScrews":
			for p in Pump.SCREWS: out.append(_row(_drive(p,Pump.BACK),Vector3.RIGHT,0,5.8,SPECS[key][0],SPECS[key][1],4))
		"EngineMountBolts":
			out.append(_row(Mount.SOCKET_SEAT,L,Mount.SOCKET_FLOOR,13,"Right mount through-bolt","M12 × 1.75 × 85 mm • 6506379AA, now 6508086AA • 118 N·m"))
		"EngineMountRailBolts":
			for p in Mount.RAIL_HOLES: out.append(_row(Mount.leaned(Mount.ISO,Mount.ISO+Mount.CAN+Vector3(Mount.RAIL_PLATE,p.x,p.y)),Vector3.RIGHT,7.5,8.3,SPECS[key][0],SPECS[key][1]))
		"EngineMountUpperTowerBolt":
			out.append(_row(Mount.leaned(Mount.TOP,Mount.TOP+Vector3(0,Mount.TOWER_SEAT,Mount.TOWER)),Mount.turned(Mount.TOP)*Vector3.UP,9,12.8,SPECS[key][0],SPECS[key][1]))
		"EngineMountUpperBolts":
			for p in Mount.DAMPER_SCREWS: out.append(_row(Mount.leaned(Mount.TOP,Mount.TOP+Vector3(Mount.DAMPER_SEAT,p.x,p.y)),Vector3.RIGHT,1.1,6.2,"Damper plate of the upper strut","2 six-lobe screws • M6 measured in photos • Come with the strut"))
		"EngineMountUpperCoreBolt":
			out.append(_row(Mount.CORE+Vector3.RIGHT*Mount.CORE_SEAT,L,9,13,SPECS[key][0],SPECS[key][1]))
		"EngineMountLowerBolts":
			out.append(_row(Mount.LOW+L*24.5,L,Mount.LOW_HEAD,14.2,"Lower strut • engine end","M14 × 2 × 95 mm • 6504989AA • 115 N·m • Align per PL 9-143"))
			out.append(_row(Mount.leaned(Mount.LOW,Mount.LOW+Vector3(-30,0,Mount.LOWER_LENGTH)),L,35,12.6,"Lower strut • crossmember","M12 × 1.75 / M8 × 1.25 • 120 mm stud • 6505658AA"))
		"EngineMountSupportBolts":
			for station in BlockHead.PEDESTAL_STATIONS:
				var shared:bool=station==BlockHead.PEDESTAL_STATIONS[1]
				out.append(_row(_drive(station,Mount.SUPPORT_X),L,Mount.SUPPORT_HEAD,10.8,"Engine bracket • tensioner arm" if shared else "Engine mount bracket",
					"M10 × 1.5 × 100 mm • 6503703 • 61 N·m"))
		"EngineMountUpperPadBolts":
			for rear in [true,false]: out.append(_row(Mount.pad_seat(rear),Basis(Vector3.RIGHT,Mount.LEAN)*Vector3.UP,Mount.PAD_HEAD,10.8,SPECS[key][0],SPECS[key][1]))
		"EngineMountLowerSideBolts":
			for seat in Mount.BLOCK_SEATS: out.append(_row(seat,F,9,10.8,SPECS[key][0],SPECS[key][1]))
		"HeadHardware":
			for p in Head.HEAD_BOLTS: out.append(_row(Vector3(p.x,306.0 if p.x>190 and p.y<0 else Head.HEAD_SEAT,p.y),Vector3.UP,10,10.8,
				"Cylinder head to block","M11 × 1.5 × 146 mm • 6504033 • PL Fig. 26 sequence"))
		"CamCapBolts":
			for p in Head.FRONT_BOLTS: out.append(_row(Vector3(p.x,Head.RAIL+Head.LARGE_SEAT,p.y),Vector3.UP,7.8,8.6,
				"Camshaft front bridge","M8 × 1.25 × 40 mm • 6505429AA • 28 N·m • Seal per PL 9-121 Fig. 36"))
			for p in Head.REAR_BOLTS: out.append(_row(Vector3(p.x,Head.RAIL+Head.LARGE_SEAT,p.y),Vector3.UP,7.8,8.6,
				"Camshaft cap L6","M8 × 1.25 × 40 mm • 6505429AA • 28 N·m • Seal per PL 9-121 Fig. 36"))
			out.append(_row(Vector3(Head.REAR_ARM.x,Head.RAIL+Head.ARM_SEAT,Head.REAR_ARM.y),Vector3.UP,6,6.6,
				"Camshaft cap L6 • oil arm","M6, hole measured on the head • Not among the 18 screws of the catalog, number not confirmed"))
			for z in Head.CAM_Z:
				for x in Head.CAP_X:
					for side in [-1,1]: out.append(_row(Vector3(x,Head.RAIL+Head.CAP_SEAT,z+side*Head.CAP_SPAN),Vector3.UP,6,6.6,
						"Camshaft bearing cap %s%d" % ["L" if z<0 else "R",Head.CAP_X.find(x)+2],"M6 × 1 × 35 mm • 6100918 • 12 N·m • PL 9-121 Fig. 35"))
			for side in [-1,1]: out.append(_row(Vector3(Head.END_CAP_X,Head.RAIL+Head.CAP_SEAT,Head.CAM_Z[1]+.2+side*Head.CAP_SPAN),Vector3.UP,6,6.6,
				"Camshaft bearing cap R6","M6 × 1 × 35 mm • 6100918 • 12 N·m • PL 9-121 Fig. 35"))
		"CoverFasteners":
			for i in Head.COVER_SCREWS.size():
				var stud:bool=i in Head.COVER_STUDS
				out.append(_row(Head.screw_seat(i)+Vector3.UP*4.7,Vector3.UP,Head.STUD_TOP[1 if i==8 else 0] if stud else 6.2,7.2,"Head cover stud" if stud else "Head cover screw",
					("6507735AA, double ended" if stud else "M6 × 1 × 33 mm • 6508498AA")+" • Fig. 42 position %d • 4.5 → 9 → 12 N·m" % Head.COVER_ORDER[i]))
	return out


static func describe(key: String) -> Dictionary:
	if not SPECS.has(key): return {}
	var entry: Array = SPECS[key]
	return {"title":entry[0], "detail":entry[1]}


static func mixed(key: String) -> bool:
	return key in ["BalanceGuideBolts","BalanceRearCover","BalanceAccessPlate","EccentricShaft"] or key in CoolerLines.KEYS or key in TurboParts.LINE_KEYS or key in TurboParts.OUTLET_KEYS or key in ["PowerSteeringHardware","GeneratorBolts","ACBolts","PistonOilJetScrew1","PistonOilJetScrew2","PistonOilJetScrew3","PistonOilJetScrew4",
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4","CrankDamper","OilPickupTube","WaterPumpInletRetainer",
		"TimingBackplateBolts","AirboxHardware","TimingSpindles","AccessoryBolts","GirdleFasteners","HeadHardware","CamCapBolts","CoverFasteners","ThrottleHardware","ExhaustJointHardware","CrankTarget",
		"EngineMountBolts","EngineMountSupportBolts","EngineMountUpperBolts","EngineMountLowerBolts"]


## Targets lie on the rendered heads in mesh-local space. The caller still
## ray tests them for occlusion before snapping a touch. Dimensions here
## follow each builder's geometry, independent of nominal catalog length.
static func tips(key: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	# A little beside the middle, where the triangles of a head all meet.
	for row:Dictionary in rows(key):
		var side:=Vector3(row.dir.y,row.dir.z,row.dir.x)
		points.append(row.seat+row.dir*row.head+side*.32+side.cross(row.dir)*.13)
	match key:
		"StarterOutputNut": points.append(Starter.feed_post()+Vector3(-9.15,5.6,0))
		"GeneratorOutputNut": points.append(Accessories.pulley_center("alternator")+Accessories.GEN_STUD+Vector3(7.73,5.6,0))
		"PowerDistributionCenterMounts":
			for z in PDC.MOUNT_Z: points.append(PDC.BASE+Vector3(94,PDC.MOUNT_Y+9.,z))
		"PowerDistributionCenterFeedNut": points.append(PDC.FEED+Vector3(5.85,10,0))
		"PowerDistributionCenterLinkNut": points.append(PDC.LINK+Vector3(5.65,8.15,0))
		"OilCoolerBolt": points.append(BlockHead.OIL_SEAT+Vector3(66.5+preload("res://scripts/parts/oil_stack.gd").OUT,8,0))
		"WaterPumpInletRetainer": points.append(BlockHead.INLET_STAY+Vector3.FORWARD*(BlockHead.INLET_EAR+5.3))
		"ThermostatFasteners":
			for v in BlockHead.WATER_BOLTS: points.append(BlockHead.WATER_FACE+Vector3(v.x,v.y,-19.9))
		"ThermostatOutletBolts":
			for v in BlockHead.CROWN_BOLTS: points.append(BlockHead.WATER_CROWN+Vector3(v.x,16.9,v.y))
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4":
			for side in [-1,1]: points.append(Vector3(0,-25,side*31.7))
		"CamSprocketBolt": points.append(Vector3.LEFT*16.4)
		"CrankDamper": points.append(Vector3.LEFT*(BlockHead.DAMPER_SEAT+12.5))
		"AirboxHardware": points=Air.mount_tips()
		"IntercoolerStuds": points=InductionParts.Cooler.stud_tips()
		"IntercoolerNuts": points=InductionParts.Cooler.nut_tips()
		"BalanceCarrierBolts":
			for p in BlockHead.CARRIER_SEATS: points.append(Vector3(p.x,Chain.TOWER_BASE[0 if p.x<-100 else 1]-9.6,p.y))
		"CrankTarget":
			for v in Sensors.TARGET_SCREWS: points.append(Vector3(177.4,v.y+3.8,-v.x))
		"TurboSupportUpper","TurboSupportLower","ElbowSupportUpper",\
		"TurboSupportUpperNut","TurboSupportLowerNut","ElbowSupportUpperNut":
			points.append(preload("res://scripts/parts/manifold_supports.gd").hot_tip(key))
		"IntakeSupportBolt": points.append(preload("res://scripts/parts/manifold_supports.gd").INTAKE_TIP)
		"IntakeManifoldBolts":
			for pos: Vector2 in BlockHead.mount_pattern(true):
				points.append(Vector3(pos.x+.3,InductionParts.PORT_Y+pos.y,InductionParts.intake_seat(pos)-6))
		"SurgeValveBolts":
			var frame:=TurboParts.surge_frame()
			for pt in TurboParts._surge_bolt_centres():
				points.append(TurboParts.SURGE_SEAT+frame*Vector3(pt.x,pt.y,7.8))
		"ThrottleHardware":
			var frame := InductionParts.tb_frame()
			for pos: Vector2 in InductionParts.TB_BOLTS:
				points.append(InductionParts.TB_FACE+frame*Vector3(pos.x,pos.y,InductionParts.TB_BOLT_SEAT+6.7))
		"ExhaustJointHardware":
			for pos: Vector2 in BlockHead.mount_pattern(false):
				points.append(Vector3(pos.x+.3,TurboParts.PORT_Y+pos.y,TurboParts.FLANGE_Z+36 if pos.y>0 else TurboParts.LAND+6))
		"FuelRailScrews":
			for side in [-1,1]:
				points.append(Fuel.rail_seat(side)-Fuel.EAR_FRAME.z*(Fuel.STRAP_GAUGE+6.2))
		"AirboxScrews": points=Air.screw_tips()
		"AirboxElbowScrews":
			for p in Air.panel_screws(): points.append(p+Air.OUT*5.0)
		"CrankSensorBolt":
			points.append(Sensors.CKP+Sensors.CKP_LUG+Vector3.FORWARD*11.7)
		"CamSensorBolts":
			for eye:Vector2 in Head.SENSOR_EYES:
				points.append(Vector3(Head.SENSOR_FACE+13.5,Head.RAIL+eye.y,Head.CAM_Z[0]-eye.x))
		"CamTargetScrew":
			points.append(Vector3(Sensors.TARGET_SEAT+7.4,3.2,0))
		"SleeveAndBolt":
			points.append(preload("res://scripts/parts/service_sensors.gd").KNOCK_SEAT+Vector3.FORWARD*25)
		"BatteryTrayScrews":
			for h:Vector2 in Tray.FRONT: points.append(Tray.head(Vector3(h.x+.3,Tray.WALL+6.03,h.y)))
		"BatteryTrayNuts":
			for h:Vector2 in Tray.REAR: points.append(Tray.head(Vector3(h.x+4.2,Tray.WALL+6.93,h.y)))
		"BatteryHoldDownBolt": points.append(Tray.head(Tray.CLAMP+Vector3(.3,11.03,0)))
		"CarrierBolts":
			for p in Shaft.EARS: points.append(Vector3(Shaft.STATION-11.1,p.y,-p.x))
		"CarrierSupportBolts":
			for p in Shaft.BLOCK_PADS: points.append(p-Shaft.CENTER+Vector3.BACK*(Shaft.PAD_GRIP+Shaft.PAD_HEAD))
	if key in CoolerLines.KEYS: points=CoolerLines.tips(key)
	if key in TurboParts.OUTLET_KEYS: points=TurboParts.outlet_tips(key)
	if key in TurboParts.LINE_KEYS: points=TurboParts.line_tips(key)
	# Body-mounted parts are laid out level and seated afterwards.
	var seat := CarFit.frame_of(key)
	for i in points.size(): points[i]=seat*points[i]*.001
	return points


## Mesh-local metres from the triangle hit, before the Factory reflection.
## Only identify the fastener under the finger, even in exploded view.
static func at_hit(key: String, point: Vector3) -> Dictionary:
	var p := CarFit.frame_of(key).affine_inverse()*(point*1000.0)
	if key in CoolerLines.KEYS: return CoolerLines.hint(key)
	if key in TurboParts.OUTLET_KEYS: return TurboParts.outlet_hit(p,key)
	if key in TurboParts.LINE_KEYS: return TurboParts.line_hint(key,p)
	var listed:=rows(key)
	if not listed.is_empty():
		for row:Dictionary in listed:
			var d:Vector3=p-row.seat
			var along:float=d.dot(row.dir)
			if along>=-row.shank and along<=row.head+(7.5 if key=="EngineMountBolts" else 4.) and (d-row.dir*along).length()<=row.radius:
				return {"title":row.title,"detail":row.detail}
		return {} if mixed(key) else describe(key)
	match key:
		"WaterPumpInletRetainer":
			var d:=p-BlockHead.INLET_STAY
			if d.z<=-BlockHead.INLET_EAR and Vector2(d.x,d.y).length()<6.6:
				return {"title":"Water pump inlet tube screw","detail":"M6 • 12 N·m • 6100274 • Coned washer"}
		"RodHardware1","RodHardware2","RodHardware3","RodHardware4":
			if Vector2(p.x,absf(p.z)-31.7).length()<6.9 and absf(p.x)<7:
				return {"title":"Connecting rod cap","detail":"27 N·m + 90° • PL 9-108 • See replacement procedure"}
		"CrankDamper":
			if p.x<=-BlockHead.DAMPER_SEAT+.05 and Vector2(p.y,p.z).length()<18.1:
				return {"title":"Crank damper bolt","detail":"M12 × 1.75 × 87.5 mm • 6503553 • 136 N·m"}
		"AirboxHardware": return Air.mount_hit(p)
		"ThrottleHardware":
			var local := InductionParts.tb_frame().transposed() * (p-InductionParts.TB_FACE)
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
			if z>=-19.1 and z<=36.4:
				for pad: Vector2 in BlockHead.mount_pattern(false):
					if Vector2(p.x,p.y-TurboParts.PORT_Y).distance_to(pad)<8.8:
						return {"title":"Turbo manifold to head","detail":"M8 × 1.25 • Center out • PL 11-9 sequence"}
		_:
			return describe(key)
	return {}
