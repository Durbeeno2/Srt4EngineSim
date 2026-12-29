## Factory part numbers for everything that can be tapped in Inspect.
## The service manual gives names, sizes and torques but no part numbers.
## These come from the Mopar parts catalog for the 2004 SRT-4 (2.4 turbo EDV,
## T850 DDR). Every node of the model has one entry here. A number is either
## the part's own, or that of the assembly the part belongs to. Parts without
## a number that can be backed by one of the sources stay open.
## Sources: S official Mopar parts store, 2004 SRT-4 pages. D dealer catalog, the
## complete 2004 Neon parts book with its drawings and position numbers. E the same book,
## listed without a position number and matched by elimination. B 2004 PL parts book
## plates and labelled factory part photos. F owners' lists or listings, the weakest.
## Two numbers with a slash are two sizes, or the earlier and the later part.
## The longest matching beginning of the node name wins.
extends RefCounted

const ROWS := {
	# Block, balance unit, lubrication
	"Block":["RL114430AD","S","short block"],"Bedplate":["RL114430AD","S","short block"],"BlockCorePlugs":["6034804AB / 4556020AB","S"],"HeadDowels":["4448856 / 4694106 / 5240849","D"],
	"GirdleFasteners":["6503387 / 6504257","D"],"UpperMainShells":["68036245AA","S"],"LowerMainShells":["68036245AA","S"],"PistonOilJet":["4694659AC","S"],
	"PistonOilJetSeal":["4694659AC","S","oil jet"],"PistonOilJetScrew":["6507682AA","D"],"OilPump":["4884390AB","S","oil pump"],"OilPumpCover":["4884390AB","S"],"OilPumpBolts":["6100296","S"],
	"OilPumpSeal":["4667198","S"],"OilPumpORing":["4483444AB","S"],"BalanceShaftCarrier":["4621519AE","S"],"BalanceCarrierBolts":["6503389 / 6504878AA","D"],"BalanceRearCover":["4323043","S"],
	"BalanceGearCase":["4323039","S"],"BalanceAccessPlate":["4323041AD","D"],"BalanceTensioner":["4884473AA","S"],"BalanceTensionerBolts":["6100279","S"],"BalanceGuide":["4884472AA","S"],
	"BalanceGuideBolts":["6505188AA / 6100047","S"],"EccentricShaft":["4621518","S"],"HelicalGear":["4621952 / 4621951","S"],"BalanceSprocket":["4483485","S"],"BalanceDrive":["4884452AA","S"],
	"BalanceCrankSprocket":["4621541","S"],"CrankSensor":["5269873AC","S"],"CrankSensorSeal":["5269873AC","S","crankshaft sensor"],"CrankSensorPins":["5269873AC","S","crankshaft sensor"],
	"OilPickupTube":["4792304AC","S"],"OilPickupScreen":["4792304AC","S","pickup tube"],"OilPickupSeal":["6032920","S"],"OilPanGasket":["4777994AF","S"],"OilPan":["4884385AE","S"],
	"OilPanBolt":["6101451","S"],"OilDrainPlug":["6507741AA","S"],"OilDrainSeal":["6507741AA","S","drain plug"],"DipstickTube":["5045005AA","D"],"DipstickHandle":["5045027AA","D"],
	"DipstickLabel":["5045027AA","D","oil level indicator"],"DipstickBlade":["5045027AA","D","oil level indicator"],"DipstickRange":["5045027AA","D","oil level indicator"],
	"OilAdapterGasket":["4884000AA","S"],"OilFilterAdapter":["4777998AD","S"],"OilAdapterBolts":["6102041AA","S"],"OilCooler":["4884242AD","S"],"OilCoolerSeal":["4884242AD","S","oil cooler"],
	"OilCoolerLand":["4884242AD","S","oil cooler"],"OilCoolerFins":["4884242AD","S","oil cooler"],"OilCoolerBolt":["4104511AB","S"],"OilCoolerSupply":["4884303AC","S"],
	"OilCoolerSupplyHose":["4884308AA","D"],"OilCoolerSupplyClamps":["4884303AC","S","oil cooler supply tube"],"OilCoolerFlare":["4884303AC","S","oil cooler supply tube"],
	"OilCoolerReturn":["4884297AE","S"],"OilCoolerReturnHose":["4884396AB","D"],"OilCoolerReturnClamps":["4884297AE","S","oil cooler return tube"],"OilCoolerJumper":["4884299AA","S"],
	"OilCoolerJumperClamps":["4884297AE","D","oil cooler return tube"],"CoolerTubeStud":["6506423AA","D"],"OilFilter":["4781452BF","S"],"OilFilterBase":["4781452BF","S","oil filter"],
	"OilFilterGasket":["4781452BF","S","oil filter"],"OilFilterPrint":["4781452BF","S","oil filter"],
	# Coolant
	"HeaterSupplyTube":["4884296AC","B"],"HeaterReturnTube":["4884296AC","B","heater tubes"],"HeaterBracket":["4884296AC","B","heater tubes"],"HeaterHoses":["4884413AA","S"],
	"HeaterClamps":["6502017","S"],"HeaterInletBand":["6506848AA","S"],"HeaterInletCoreBand":["6506848AA","S"],"HeaterOutletBand":["6506848AA","S"],"HeaterOutletCoreBand":["6506848AA","S"],
	"HeaterInletHose":["5058671AC / 5058672AD","D"],"HeaterOutletHose":["5058671AC / 5058672AD","D"],"HeaterCore":["4734453","D"],"HeaterCoreFins":["4734453","D","heater core"],
	"HeaterCoreTanks":["4734453","D","heater core"],"HeaterCoreSeal":["4864960","D","A/C and heater seal kit"],"WaterPumpInletTube":["4884291AA","B"],"WaterPumpInletSeal":["6503180","S"],
	"WaterPumpInletRetainer":["6100274","S"],"WaterPump":["4884159AE","S"],"WaterPumpBolts":["6503255","B"],"WaterPumpGasket":["4621564","S"],"WaterPumpSprocket":["4884159AE","S","water pump"],
	"WaterPumpShaft":["4884159AE","S","water pump"],"WaterPumpImpeller":["4884159AE","S","water pump"],"WaterPumpBearing":["4884159AE","S","water pump"],
	"WaterPumpPacking":["4884159AE","S","water pump"],"WaterPumpSeat":["4884159AE","S","water pump"],"ThermostatGasket":["4792637AA","S"],"ThermostatFasteners":["6504171","D"],
	"ThermostatSensor":["5269870AB","S"],"ThermostatSwitch":["5269870AB","S","coolant temperature sensor"],"ThermostatValve":["68210220AA","S"],
	"ThermostatPoppet":["68210220AA","S","thermostat"],"ThermostatSeal":["68210220AA","S","thermostat"],"ThermostatNeck":["4884220AA","S"],"ThermostatOutletBolts":["6101939","S"],
	"RadiatorCap":["52028974AA","S"],"RadiatorCapSeals":["52028974AA","S","radiator cap"],"RadiatorCapRivet":["52028974AA","S","radiator cap"],"Radiator":["5103022AB","S"],
	"RadiatorFins":["5103022AB","S","radiator"],"RadiatorTank":["5103022AB","S","radiator"],"RadiatorDrain":["4762334","D"],"RadiatorMounts":["4546657AB","D"],"RadiatorClips":["5278277AC","D"],
	"RecoveryBottle":["5278953AC","D"],"RecoveryShield":["5278953AC","D","coolant recovery bottle"],"RecoveryCap":["55111074AC","D"],"RecoveryCapPrint":["55111074AC","D","bottle lid"],
	"RecoveryHose":["4266423","D"],"RecoveryClips":["4891504AA","D"],"RecoveryScrews":["6034716 / 6503676","D"],"RadiatorFanShroud":["5103019AA","D"],"RadiatorFanRight":["5019208AA","D"],
	"RadiatorFanLeft":["5019209AA","D"],"RadiatorFanMotors":["5103020AB","D"],"UpperHose":["5278954AA","D"],"UpperHoseSleeve":["5278954AA","D","upper hose"],
	"UpperHoseRadClamp":["5278954AA","D","upper hose"],"UpperHoseClamp":["5278954AA","D","upper hose"],"LowerHose":["5290402AA","D"],"LowerHoseRadClamp":["5290402AA","D","lower hose"],
	"LowerHoseClamp":["5290402AA","D","lower hose"],
	# Head, cams and valves
	"Head":["4667088AG","D"],"HeadGasket":["4884443AD","S"],"HeadHardware":["6504033","S"],"HeadPlugs":["6036543AA / 4556020AB","S"],"CamHalfPlug":["4667731","D"],
	"ValveSeats":["4667088AG","D","cylinder head"],"StemSeal":["4648619","S"],"ValveRetainer":["4648682AB","S"],"ValveLocks":["4777050AC","S"],"CamCarriers":["4667088AG","D","cylinder head"],
	"CamCapFront":["4667088AG","D","cylinder head"],"CamCapRear":["4667088AG","D","cylinder head"],"CamCapBolts":["6100918 / 6505429AA","S"],"CamSensor":["5093508AA","S"],
	"CamSensorPins":["5093508AA","S","camshaft sensor"],"CamSensorGasket":["4884111AA","S"],"CamTarget":["5293199AA","D"],"CamTargetScrew":["6503688","D"],"CamSeals":["4777086","S"],
	"PlugMetal":["68307021AA","S"],"PlugCeramic":["68307021AA","S","spark plug"],"CoverSeals":["4781639AC","S"],"CoverWellSeals":["4621851AB","S"],
	"CoverIsolators":["6508498AA","S","cover screws"],"CoverFasteners":["6508498AA / 6507735AA","S"],"CamCover":["4852729AK","S"],"CoverNipple":["4852729AK","S","cylinder head cover"],
	"CoverText":["4852729AK","S","cylinder head cover"],"RailCover":["5045031AA","E"],"RailCoverBadge":["5045031AA","E","engine cover"],"CoverPCV":["4884479AB","S"],
	"CoverPCVSeal":["4884479AB","S","PCV valve"],"OilCap":["53010654AA","S"],"OilCapBadge":["53010654AA","S","oil filler cap"],"CoilPack":["4609103AC","S"],
	"CoilSleeves":["4609103AC","S","ignition coil"],"CoilTerminals":["4609103AC","S","ignition coil"],"CoilNumber":["4609103AC","S","ignition coil"],"PlugWires":["5136001AC","S"],
	"PlugBoots":["5136001AC","S","ignition cable set"],"NoiseCapacitor":["4606866AA","S"],"NoiseCapacitorLead":["4606866AA","S","ignition capacitor"],"CrankcaseHoses":["4884289AF","S"],
	"BreatherClip":["6502017","S"],"PCVHose":["4884702AB","S"],"PCVClips":["6502017","S"],"Lash":["4777976AA","S"],
	# Crankshaft, rods and pistons
	"CrankForging":["4781643AA","S"],"CrankJournals":["4781643AA","S"],"CrankTarget":["4781643AA","S","crankshaft"],"CrankKey":["6035473","S"],"Forging":["4884247AD","D"],
	"WristPin":["4884247AD","D","piston pin and rod"],"RodHardware":["6507235AA","D"],"RodShell":["5174612AA","S"],"PinLocks":["4663664","D"],"RingPack":["5093441AA","S"],
	"Flywheel":["5062088AA","D","clutch module"],"DriveplateBolts":["6503465","S"],"ModuleBolts":["6504383","S"],
	# Timing drive and accessories
	"TimingBelt":["4621844","S"],"TimingBackplate":["4781593AA","S"],"TimingBackplateBolts":["6502926 / 6100279","S"],"TimingMounts":["4781570AB","S","belt tensioner"],
	"TimingTensionerPlate":["4781570AB","S","belt tensioner"],"TimingTensionerSpring":["4781570AB","S","belt tensioner"],"TimingSpindles":["6506019AA","S"],
	"TimingCover":["4884410AA / 4884409AA","S"],"TimingCoverScrews":["6101952","S"],"TimingCoverPlug":["4667554","D"],"CamMark":["4667609","D","camshaft sprocket"],
	"CamSprocketBolt":["6501405","S"],"IdlerSeal":["4781569AB","S","belt idler"],"TensionerSeal":["4781570AB","S","belt tensioner"],"CrankDamper":["4777618AI","S"],
	"DamperBond":["4777618AI","S","crankshaft damper"],"AccessoryBelt":["4891519AE","S"],"GeneratorBelt":["4668380AF","S"],"GeneratorHousing":["56029701AB","D"],
	"GeneratorDetail":["56029701AB","D","generator"],"GeneratorFanAndNut":["56029701AB","D","generator"],"AccessoryWindings":["56029701AB","D","generator"],
	"AccessoryLocks":["56029701AB","D","generator"],"GeneratorBolts":["6101623 / 6503705 / 6101448","D"],"GeneratorBracket":["4668445AA","D"],"GeneratorAdjuster":["4891533AA","S"],
	"GeneratorOutputNut":["6101802","D"],"Accessories":["4668509AE","S"],"AccessoryDetail":["4668509AE","S","belt tensioner bracket"],"AccessoryBolts":["6101763","D"],
	"PowerSteeringPump":["5273760AC","S"],"PowerSteeringReservoir":["5273760AC","S","power steering pump"],"PowerSteeringSupport":["4891517AA","D"],"PowerSteeringCap":["5093490AA","D"],
	"PowerSteeringCapBadge":["5093490AA","D","reservoir cap"],"PowerSteeringHardware":["6101234 / 6101503","D"],"PS":["5290977AF","S","steering hoses with cooler"],
	"PSRetainerBolt":["6506019AA","S"],"PSCoolerBolts":["6505911AA","D"],
	# Intake, fuel and evaporative system
	"IntakeManifold":["5045002AA","D"],"IntakeManifoldGasket":["4884195AA","S"],"IntakeManifoldBolts":["6503131","D"],"PCVNipple":["5045002AA","D","intake manifold"],
	"BoosterNipple":["5045002AA","D","intake manifold"],"IntakeSupport":["5045004AA","D"],"IntakeSupportBolt":["6500399","S"],"IdleAirMotor":["4861655AB","S"],
	"IdleAirConnector":["4861655AB","S","idle air control motor"],"Throttle":["5102265AA","D","throttle body"],"ThrottleBody":["5102265AA","D"],"ThrottleSpacer":["5045013AA","D"],
	"ThrottleAdapterRing":["5045020AA","D"],"ThrottleGaskets":["4861589AA","D"],"ThrottleCableBracket":["5045030AA","D"],"ThrottleHardware":["6501690","S"],"ThrottleSensors":["4606196","S"],
	"ThrottleTPSPins":["4606196","S","throttle position sensor"],"MAPHousing":["5033224AB","S"],"MAPContacts":["5033224AB","S","MAP sensor"],"MAPSeal":["5033224AB","S","MAP sensor"],
	"MAPBolts":["6507220AA","D"],"FuelRail":["4891436AB","D"],"FuelRailCap":["4891436AB","D","fuel rail"],"FuelRailScrews":["6101506","D"],
	"FuelRailCoupler":["5278963AC","S","fuel supply tube"],"FuelRailRetainer":["5278963AC","S","fuel supply tube"],"FuelSupplyHose":["5278963AC","S"],
	"FuelSupplyFittings":["5278963AC","S","fuel supply tube"],"FuelSupplyRetainer":["5278963AC","S","fuel supply tube"],"BoosterCheckValve":["4796355","D"],
	"BoosterCheckBand":["4796355","D","check valve"],"Moulding":["68051554AA","S"],"NozzleAndPins":["68051554AA","S","fuel injector"],"BandAndInletSeal":["4897125AA","S"],
	"LowerSeal":["4897125AA","S"],"Clip":["4418257AB","S"],"PurgeValve":["4669569","S"],"PurgeContacts":["4669569","S","purge solenoid"],"PurgeServicePort":["4591090","D"],
	"PurgeServiceCap":["4669657","S"],"PurgeBracket":["4891044AB","D"],"PurgeClip":["5134525AA","D","purge harness"],"PurgeRetainer":["5134525AA","D","purge harness"],
	"PurgeCheck":["5134525AA","D","purge harness"],"PurgeTee":["5134525AA","D","purge harness"],"PurgeTrunk":["5134525AA","D","purge harness"],
	"PurgeReference":["5134525AA","D","purge harness"],
	# Exhaust and turbocharger
	"ExhaustManifold":["4884234AC","D","turbocharger with manifold"],"ExhaustManifoldGasket":["4884447AA","S"],"ExhaustJointHardware":["6503131 / 6507829AA / 6504152","D"],
	"O2Housing":["4884275AB","S"],"OutletGasket":["4881012AC","S"],"OutletNut":["6100517","D"],"OutletBolt":["6101513","D"],"OutletFlag":["4682810AB","D"],"Downpipe":["5278941AA","D"],
	"UpperHeatShield":["4884273AC","D"],"LowerHeatShield":["4884274AC","D"],"HeatShieldScrews":["6506461AA","D"],"TurboSupport":["4884272AB","S"],"TurboSupportUpper":["6501596","B"],
	"TurboSupportLower":["6506343AA","S"],"TurboSupportUpperNut":["6101510","S"],"TurboSupportLowerNut":["6101510","S"],"ElbowSupport":["4884412AA","S"],"ElbowSupportUpper":["6507562AA","D"],
	"ElbowSupportUpperNut":["6101510","S"],"CHRA":["4884234AC","D","turbocharger with manifold"],"Turbo":["4884234AC","D","turbocharger with manifold"],
	"CompressorHousing":["4884234AC","D","turbocharger with manifold"],"CompressorSnapRing":["4884234AC","D","turbocharger with manifold"],
	"CompressorPlate":["4884234AC","D","turbocharger with manifold"],"CompressorMark":["4884234AC","D","turbocharger with manifold"],
	"BoostFittings":["4884234AC","D","turbocharger with manifold"],"SurgeValve":["4884234AC","D","turbocharger with manifold"],
	"WastegateActuator":["4884234AC","D","turbocharger with manifold"],"WastegateRod":["4884234AC","D","turbocharger with manifold"],
	"WastegateLever":["4884234AC","D","turbocharger with manifold"],"TurbineClamp":["4884234AC","D","turbocharger with manifold"],"TurboWaterSupply":["4884281AF","S"],
	"TurboWaterReturn":["4884283AC","S"],"TurboOilSupply":["5045038AA","D"],"TurboOilFlare":["6033878","D"],"TurboTopBanjo":["6036557AA","E"],"TurboWaterFlare":["6036516AA","E"],
	"TurboWaterHose":["4884281AF","S","coolant supply tube"],"TurboWaterBands":["52079632AA","S"],"TurboReturnClamp":["52079632AA","S"],"TurboSupplyInnerSeal":["4852396AB","S"],
	"TurboSupplyOuterSeal":["4852396AB","S"],"TurboReturnInnerSeal":["4852396AB","S"],"TurboReturnOuterSeal":["4852396AB","S"],"TurboSupplyBanjo":["4852389AA","D"],
	"TurboReturnBanjo":["4852389AA","D"],"TurboTopInnerSeal":["5045039AA","S"],"TurboTopOuterSeal":["5045039AA","S"],"TurboDrainGasket":["4343770","S"],"TurboDrainBolt":["6500464","S"],
	"TurboDrainTube":["4884278AC","S"],"TurboDrainSleeve":["4884439AA","S"],"TurboDrainNipple":["4847404","D"],"TurboDrainHose":["4898551AD","S"],"TurboDrainClamp":["6502017","S"],
	"TurboReturnHose":["4884285AC","S"],
	# Charge air and air cleaner
	"Intercooler":["5278944AD","S"],"IntercoolerFins":["5278944AD","S","charge air cooler"],"IntercoolerTanks":["5278944AD","S","charge air cooler"],"IntercoolerStuds":["6506217AA","D"],
	"IntercoolerNuts":["6503102","D"],"ChargePipes":["5290252AE","D"],"HotPipeMark":["5290252AE","D","charge pipe"],"HotPipeTabs":["5290252AE","D","charge pipe"],
	"CompressorCuff":["5290252AE","D","charge pipe"],"HotElbowClamps":["5290252AE","D","charge pipe"],"HotHoseCover":["5290252AE","D","charge pipe"],"Couplers":["5290252AE","D","charge pipe"],
	"HotPipeNuts":["6100050","S"],"ColdChargePipe":["5278973AF","D"],"ChargeClamps":["5278973AF","D","cold charge pipe"],"ChargePressureTap":["5278973AF","D","cold charge pipe"],
	"ChargeFerrules":["5278973AF","D","cold charge pipe"],"ChargeInsert":["5278973AF","D","cold charge pipe"],"IATGrommet":["5278973AF","D","cold charge pipe"],"IATSensor":["4606487AB","S"],
	"IATProbe":["4606487AB","S","charge air temperature sensor"],"IATContacts":["4606487AB","S","charge air temperature sensor"],"AirFilter":["4891097AA","S"],
	"AirFilterSeal":["4891097AA","S","air filter"],"AirFilterScreen":["5066076AA","D"],"AirTempSensor":["5149264AB","S"],"AirTempContacts":["5149264AB","S","air temperature sensor"],
	"Airbox":["50010098AA","S"],"AirboxLid":["50010097AA","D"],"AirboxElbow":["50010184AA","S"],"AirboxDuct":["50010099AA","S"],"AirboxMounts":["4573049 / 4573211AB / 4669177","D"],
	"AirboxHardware":["6102039AA / 34201358","D"],"AirboxScrews":["5066221AB","S"],"InletPipe":["5278966AD","D"],"InletClamp":["5278966AD","D","turbo inlet pipe"],
	"InletHose":["5278966AD","D","turbo inlet pipe"],"InletElbow":["5278966AD","D","turbo inlet pipe"],"WastegateSolenoid":["4606599AA","S"],"SurgeSolenoid":["4606598AA","D"],
	"TIPSolenoid":["4606597AA","S"],"SolenoidScrews":["6511167AA","S"],"SolenoidBracket":["5029678AA","D"],"WastegateSolenoidDot":["4606599AA","S","wastegate solenoid"],
	"SurgeSolenoidDot":["4606598AA","D","surge solenoid"],"TIPSolenoidDot":["4606597AA","S","TIP solenoid"],"SolenoidID3":["4606598AA","D","surge solenoid"],
	"SolenoidID2":["4606599AA","D","wastegate solenoid"],"SolenoidID1":["4606597AA","D","TIP solenoid"],"TIPSensor":["5029347AA","D"],"TIPContacts":["5029347AA","D","TIP sensor and bracket"],
	"TIPBracket":["5029347AA","D","TIP sensor and bracket"],"EjectorFeed":["4884539AA","D"],"EjectorReturn":["4884538AA","D","vacuum harness"],
	"VacuumEjector":["4884538AA","D","vacuum harness"],"VacuumSleeves":["4884538AA","D","vacuum harness"],"SurgeReference":["4884538AA","D","vacuum harness"],
	"SurgeSignal":["4884538AA","D","vacuum harness"],"SurgeSupply":["4884538AA","D","vacuum harness"],"WastegateSignal":["4884538AA","D","vacuum harness"],
	"WastegateSupply":["4884538AA","D","vacuum harness"],"TIPHoseElbow":["4884538AA","D","vacuum harness"],"TIPSignal":["4884538AA","D","vacuum harness"],
	"TIPSupply":["4884538AA","D","vacuum harness"],"SolenoidHoses":["4884538AA","D","vacuum harness"],
	# Transaxle case and clutch
	"T850Bellhousing":["5127573AA","S","transaxle"],"T850BellHoles":["5127573AA","S","transaxle"],"T850BellPockets":["5127573AA","S","transaxle"],"T850BellFloors":["5127573AA","S","transaxle"],
	"T850BellID":["5127573AA","S","transaxle"],"T850BellCap":["5127573AA","S","transaxle"],"T850Case":["5127573AA","S","transaxle"],"T850SplitFace":["5127573AA","S","transaxle"],
	"T850DiffCradle":["5127573AA","S","transaxle"],"T850DiffCover":["5127573AA","S","transaxle"],"T850DiffDowels":["68639403AA","D"],"T850DiffBolts":["6501400 / 4856863 / 5069045AA","D"],
	"T850BellFasteners":["6501742","S"],"T850BellRetainer":["5069050AA","D"],"T850BellRetainerScrews":["5069048AA","D"],
	"T850ForkPlug":["5069199AA","D"],"T850RailBush":["5080909AA","D"],"T850OilTrough":["5069185AA","D"],"T850EndHousing":["5134153AA","D"],"T850CoverBolts":["6100299","S"],
	"T850CoverDowels":["68639403AA","D"],"T850EndPlate":["5102733AA","D"],"T850EndBolts":["5069183AA","D"],"T850ChipMagnet":["68207788AA","S"],"T850Extension":["5069051AA","D"],
	"T850ExtensionBolts":["6500511","S"],"T850ExtensionSeal":["5069052AA","S"],"T850CradleSeal":["5069052AA","S"],"T850VSS":["4707839AA","S"],"T850VSSsocket":["4707839AA","S","speed sensor"],
	"T850VSSpins":["4707839AA","S","speed sensor"],"T850VSSinsulator":["4707839AA","S","speed sensor"],"T850VSSbolt":["6501714","S"],"T850VSSseal":["6501657AB","S"],
	"T850VSSpinion":["4567881AB","D"],"T850ReverseSwitch":["5102868AA","D"],"T850ReverseLead":["5102868AA","D","back-up lamp switch"],"T850ReversePlug":["5102868AA","D","back-up lamp switch"],
	"T850ReversePins":["5102868AA","D","back-up lamp switch"],"T850FillPlug":["4348325","S"],"T850DrainPlug":["4797323","S"],"T850DrainSealant":["4797323","S","drain plug"],
	"T850ImpactBlocker":["5037354AA","D"],"T850ImpactStuds":["6505314AA","D"],"T850BendingBrace":["4891550AA","D"],"T850BraceLongBolt":["6502874","S"],"T850BraceBolt":["6101962","D"],
	"T850BraceEngineBolts":["6506019AA","S"],"T850FlywheelShield":["4660925AA","D"],"T850ShieldScrew":["6501755","S"],"T850StructuralCollar":["4891641AA","S"],"T850CollarBolts":["6101962","D"],
	"T850CollarStuds":["6502564","D"],"ClutchDisc":["5062088AA","D","clutch module"],"ClutchCover":["5062088AA","D","clutch module"],"ClutchReleaseFork":["4725612AA","S"],
	"ClutchReleaseClip":["5019842AA","S"],"ClutchReleasePivot":["4670240","S"],"ClutchReleasePivotBoot":["5019841AA","D"],"ClutchReleaseBearing":["4641947AA","S"],"ClutchReleaseSeal":["4641947AA","S","release bearing"],
	"ClutchReleaseGuide":["4641947AA","S","release bearing"],"ClutchReleaseTabs":["4641947AA","S","release bearing"],"ClutchSlave":["5037339AB","S","slave cylinder"],
	"ClutchSlaveCylinder":["5037339AB","S"],"ClutchHydraulicStem":["5037340AA","D","master cylinder"],"ClutchHydraulicCoupling":["5037339AB","S","slave cylinder"],
	"ClutchMaster":["5037340AA","D","master cylinder"],"ClutchMasterBody":["5037340AA","D"],"ClutchMasterClip":["4670268 / 4668893AA","D"],
	"ClutchHydraulicLine":["5037339AB","S","slave cylinder"],"ClutchHydraulicHose":["5037340AA","D","master cylinder"],"ClutchHydraulicClip":["5037339AB","S","slave cylinder"],
	# Gear train, in the order of the service manual
	"TInputShaft":["5134145AA","D"],"TInputGear1":["5134145AA","D","input shaft"],"TInputGear2":["5134145AA","D","input shaft"],"TInputReversePinion":["5134145AA","D","input shaft"],
	"TInputFrontBearing":["5069049AA","D"],"TInputFrontBearingSeal":["5069049AA","D","input shaft bearing"],"TInputFrontBearingCage":["5069049AA","D","input shaft bearing"],"TInputFrontBearingRollers":["5069049AA","D","input shaft bearing"],"TInputThirdThrust":["5069158AA","D"],"TInputGear3":["5134146AA","D"],"TInputGear3Needles":["5134165AA","D"],
	"TSync34":["5134147AA","D","3-4 synchronizer"],"TSync34Hub":["5134147AA","D"],"TSync34SnapRing":["5102728AA","D"],"TSync34LowDogs":["5134146AA","D","third gear"],
	"TSync34HighDogs":["5134148AA","D","fourth gear"],"TInputGear4":["5134148AA","D"],"TInputGear4Needles":["5134150AA","F"],"TInputGear5":["5134149AA","F"],
	"TInputFifthStakeNut":["5069168AA","F"],"TInputEndBearing":["5013411AA","F"],"TInputEndCirclip":["J8134488","D"],"TIntermediateShaft":["5127733AA","D"],
	"TIntermediatePinion":["5127733AA","D","intermediate shaft"],"TIntermediateFrontBearingInner":["5069101AA","D"],"TIntermediateFrontCirclip":["5069148AA","D"],
	"TIntermediateGear1":["5114148AA","D"],"TIntermediateGear1Needles":["5069118AA","S"],"TSync12":["5127736AA","D","1-2 synchronizer"],"TSync12Hub":["5127736AA","D"],
	"TSync12SnapRing":["5127737AA","D"],"TSync12LowDogs":["5114148AA","D","first gear"],"TSync12HighDogs":["5127738AA","S","second gear"],"TIntermediateGear2":["5127738AA","S"],
	"TIntermediateGear3":["5134139AA","D","3-4 cluster gear"],"TIntermediateGear4":["5134139AA","D","3-4 cluster gear"],"TIntermediateClusterWeb":["5134139AA","D","3-4 cluster gear"],
	"TIntermediateClusterSnapRing":["5114145AA","D"],"TIntermediateGear5":["5134140AA","D"],"TIntermediateGear5Needles":["5134141AA","F"],"TSync5R":["5134143AA","D","5-R synchronizer"],
	"TSync5RHub":["5134143AA","D"],"TSync5RSnapRing":["5102726AA","D"],"TSync5RLowDogs":["5134140AA","D","fifth gear"],"TSync5RHighDogs":["5134144AA","D","reverse gear"],
	"TIntermediateReverse":["5134144AA","D"],"TIntermediateReverseNeedles":["5069154AA","S"],"TIntermediateReverseThrust":["5072203AA","D"],"TIntermediateEndBearing":["5013634AB","S"],
	"TIntermediateEndCirclip":["J8134488","D"],"TReverseIdler":["5069180AA","D"],"TReverseIdlerShaft":["5134151AA","D"],"TReverseIdlerRetainer":["5134152AA","D"],
	"TReverseIdlerNeedles":["5069179AA","S"],
	# Shift mechanism
	"Fork12":["5069176AA","D"],"Fork34":["5069173AA","D"],"Fork5R":["5069177AA","D"],"Needles12":["5069176AA","D","1-2 fork"],"Needles34":["5069173AA","D","3-4 fork"],
	"Needles5R":["5069177AA","D","5-R fork"],"ShiftLug5R":["5069174AA","D"],"ShiftLink5R":["5069175AA","D"],"ShiftRail15":["5069171AA","D"],"ShiftRail34":["5069172AA","D"],
	"ShiftPlate":["5134154AA","D"],"ShiftPlateBolts":["6100298","D"],"ShiftDowels":["68639403AA","D"],"ShiftBlocker":["5134166AA","D"],"ShiftVent":["5080970AA","D"],
	"ShiftPlugs":["5134154AA","D","shift cover assembly"],"ShiftShaft":["5134154AA","D","shift cover assembly"],"ShiftBearings":["5134154AA","D","shift cover assembly"],
	"Selector":["5134154AA","D","shift cover assembly"],"Crossover":["5134154AA","D","shift cover assembly"],"CrossoverArm":["5080947AA","D"],"ShiftCableBracket":["5037358AA","D"],
	"ShiftCableBolts":["6100341","D"],
	# Differential and axles
	"FinalRing":["5069059AA","S"],"RingBolts":["6502034","S"],"TaperRace":["5069053AA","S"],"TaperShim":["4659257","S"],"TaperCone":["5069056AA","D"],
	"TaperRollers":["5069056AA","D","taper bearing cone"],"TaperSlinger":["5069087AA","D"],"CarrierFlange":["5127732AA","D","differential"],"CarrierSmall":["5127732AA","D","differential"],
	"CarrierScrews":["5127732AA","D","differential"],"BodyDowel":["5127732AA","D","differential"],"Sun":["5127732AA","D","differential"],"RightPlanet":["5127732AA","D","differential"],
	"LeftPlanet":["5127732AA","D","differential"],"SpringCup":["5127732AA","D","differential"],"CenterBlock":["5127732AA","D","differential"],"Belleville":["5127732AA","D","differential"],
	"IntermediateShaft":["5037341AA","D"],"IntermediateSplines":["5037341AA","D","intermediate shaft"],"IntermediateSlinger":["5037341AA","D","intermediate shaft"],
	"IntermediateClip":["4797704","S"],"CarrierBearing":["5037341AA","D","intermediate shaft"],"CarrierBalls":["5037341AA","D","intermediate shaft"],
	"CarrierCage":["5037341AA","D","intermediate shaft"],"CarrierSeal":["5037341AA","D","intermediate shaft"],"CarrierHousing":["5037341AA","D","intermediate shaft"],
	"CarrierSleeves":["5037341AA","D","intermediate shaft"],"CarrierBolts":["6101452","D"],"CarrierSupport":["4668874AB","D"],"CarrierSupportBolts":["6101503","S"],
	"LeftAxle":["5037623AA","D","left half shaft"],"RightAxle":["5037622AA","D","right half shaft"],"LeftAxleInnerBoot":["5014913AA","D"],
	"LeftAxleInnerBands":["5014913AA","D","inner boot kit"],"LeftAxleOuterBoot":["5083090AA","D"],"LeftAxleOuterBands":["5083090AA","D","outer boot kit"],"RightAxleInnerBoot":["5014912AA","D"],
	"RightAxleInnerBands":["5014912AA","D","inner boot kit"],"RightAxleOuterBoot":["5083090AA","D"],"RightAxleOuterBands":["5083090AA","D","outer boot kit"],"LeftAxleOuterNut":["6503685","D"],
	"LeftAxleOuterRetainer":["6500336","D"],"RightAxleOuterNut":["6503685","D"],"RightAxleOuterRetainer":["6500336","D"],
	# Mounts, starter
	"EngineMountRailBolts":["6102067AA","D"],"EngineMountFlange":["4668902AD","S"],"EngineMountSleeve":["4668902AD","S","right engine mount"],
	"EngineMountSnubber":["4668902AD","S","right engine mount"],"EngineMountCan":["4668902AD","S","right engine mount"],"EngineMountBolts":["6508086AA","D"],
	"EngineMountPedestal":["5274500AB","S"],"EngineMountSupportBolts":["6503703","D"],"EngineMountUpperLink":["5085122AB","D"],"EngineMountUpperTower":["4668263AE","D"],
	"EngineMountUpperTowerBolt":["6507491AA","D"],"EngineMountUpperBodyBolts":["6101099 / 6501247","D"],"EngineMountUpperTowerSleeve":["5085122AB","D","upper torque strut"],
	"EngineMountUpperTowerBushing":["5085122AB","D","upper torque strut"],"EngineMountUpperBolts":["5085122AB","D","upper torque strut"],
	"EngineMountUpperDamper":["5085122AB","D","upper torque strut"],"EngineMountUpperCoreBolt":["5085122AB","D","upper torque strut"],
	"EngineMountUpperSleeves":["5085122AB","D","upper torque strut"],"EngineMountUpperRubber":["5085122AB","D","upper torque strut"],
	"EngineMountUpperIron":["5085122AB","D","upper torque strut"],"EngineMountUpperPadBolts":["6505699AA","S"],"EngineMountLowerLink":["4668968AD","S"],
	"EngineMountLowerBracket":["5085227AB","D"],"EngineMountLowerSleeves":["4668968AD","S","lower torque strut"],"EngineMountLowerRubber":["4668968AD","S","lower torque strut"],
	"EngineMountLowerSideBolts":["6101864","S"],"EngineMountLowerBolts":["6504989AA / 6505658AA","S"],"TransMountArm":["5037978AB","D"],"TransMountShell":["5037978AB","D","left mount"],
	"TransMountFrame":["4668526AE","D"],"TransMountIsolator":["5037978AB","D","left mount"],"TransMountCollar":["5037978AB","D","left mount"],"TransMountBolts":["6506019AA","S"],
	"TransMountFrameBolts":["6102067AA","D"],"TransMountFrameNut":["6102440AA","D"],"TransMountThroughBolt":["6506176AA","D"],"Starter":["4727314AB","D","starter motor"],
	"StarterHousing":["4727314AB","D"],"StarterBolts":["6506499AA","D"],"StarterOutputNut":["6101809","S"],
	# Air conditioning
	"ACHousing":["5058163AD","S"],"ACDetail":["5058163AD","S","A/C compressor"],"ACBolts":["6101512","S"],"ClutchHardware":["5014572AA","S","compressor clutch kit"],
	"ACSuction":["5290243AB","S"],"ACPipeBracket":["5083131AA","D"],"ACDischargeJumper":["5058018AC","B"],"ACDischarge":["5290214AB","D"],"ACLiquid":["5015342AB","D"],
	"ACRearPair":["5015344AD","S"],"ACLineClip":["5278762AA","D"],"ACLineFoam":["5015344AD","D","suction and liquid line"],"ACServiceCaps":["68620804AA","D"],"ACCondenser":["5103023AA","D"],"ACCondenserFins":["5103023AA","D","condenser"],
	"ACEvaporator":["5139813AA","D"],"ACEvaporatorFins":["5139813AA","D","evaporator"],"ACExpansionValve":["5290240AC","D"],"ACLowSwitch":["5140327AA","D"],
	"ACLowSocket":["5140327AA","D","low-pressure switch"],"ACEvaporatorTray":["5139816AA","D","A/C and heater housing"],"ACDrainElbow":["5264688","D"],
	"ACEvaporatorSeal":["4864960","D","A/C and heater seal kit"],"ACReceiverGrommet":["5264643AD","D"],"ACReceiver":["5015343AA","D"],
	# Sensors and electrical
	"SwitchBody":["5149098AB","S"],"SwitchSocket":["5149098AB","S","oil pressure switch"],"PiezoRing":["5033316AB","D"],"PowerDistributionCenter":["4793903AD","D"],
	"PowerDistributionCenterLid":["4793904AC / 5174502AA","B"],"PowerDistributionCenterLowerCover":["4794076AB","D"],"PowerDistributionCenterFeed":["4793903AD","D","power distribution center"],
	"PowerDistributionCenterSockets":["4793903AD","D","power distribution center"],"PowerDistributionCenterContacts":["4793903AD","D","power distribution center"],
	"PowerDistributionCenterRelays":["68382350AA / 4727370AA","D"],"PowerDistributionCenterAmps":["ATM10 / ATM15 / ATM20 / 4868007AB / 4868008AB","D","fuses"],
	"PowerDistributionCenterFuse40":["4868008AB","D"],"PowerDistributionCenterFuse30":["4868007AB","D"],"PowerDistributionCenterFuse20":["ATM20","D"],
	"PowerDistributionCenterFuse15":["ATM15","D"],"PowerDistributionCenterFuse10":["ATM10","D"],"PCM":["5029415AH","B"],"PCMHousing":["5029415AH","B","engine controller"],
	"PCMCoolingFins":["5029415AH","B","engine controller"],"PCMTorxRecess":["5029415AH","B","engine controller"],"PCMIdentification":["5029415AH","B","engine controller"],
	"PCMHardwareNumber":["5029415AH","B","engine controller"],"PCMConnectorC":["5029415AH","B","engine controller"],"PCMReceptacles":["5029415AH","B","engine controller"],
	"PCMContacts":["5029415AH","B","engine controller"],"PCMCoverScrews":["5029415AH","B","engine controller"],"PCMMount":["5033079AE","S"],"PCMMountScrews":["6102141AA","D"],
	"PCMFasteners":["6100048","D"],"BatteryTray":["5293217AG","D"],"BatteryHoldDown":["5293217AG","D","battery tray"],"BatteryHoldDownBolt":["6101863","D"],"BatteryTrayScrews":["6101455","D"],
	"BatteryTrayNuts":["6100048","D"],"EngineGround":["5029305AB / 5029610AA","D","battery cable set"],"StarterCableEye":["5029305AB / 5029610AA","D","battery cable set"],
	"StarterTail":["5029305AB / 5029610AA","D","battery cable set"],"StarterFeed":["5029305AB / 5029610AA","D","battery cable set"],
	"BodyGround":["5029305AB / 5029610AA","D","battery cable set"],"BatteryTerminals":["5029305AB / 5029610AA","D","battery cable set"],
	"BatteryCableEyes":["5029305AB / 5029610AA","D","battery cable set"],"BatteryFeeds":["5029305AB / 5029610AA","D","battery cable set"],
}

## Pieces without a name of their own, and pieces shared by two assemblies,
## go by the pivot that carries them.
const PIVOTS := {
	"Piston":["4884247AD","D","piston, pin and rod"],
	"head":["4667088AG","D","cylinder head"],
	"IntakeCam":["4781681AB","S"],"ExhaustCam":["4781679AB","S"],"Crankshaft":["4781643AA","S"],
	"intake_cam":["4667609","D"],"exhaust_cam":["4667609","D"],"idler":["4781569AB","S"],"tensioner":["4781570AB","S"],
	"ps_pump":["5037520AA","D"],"acc_tensioner":["4668509AE","S","belt tensioner bracket"],"alternator":["56029701AB","D","generator"],"ac":["5014572AA","S"],
	"ThrottlePlate":["5102265AA","D","throttle body"],"WastegateFlapper":["4884234AC","D","turbocharger with manifold"],
	"CompressorWheel":["4884234AC","D","turbocharger with manifold"],"TurbineWheel":["4884234AC","D","turbocharger with manifold"],
	"UpstreamO2":["5033500AA","S"],"DownstreamO2":["5033200AA","S"],
	"Follower":["4884042AA","S"],"Spring":["4648907AA","S"],
}

## Looked for and not found in any of the sources, or found with more than
## one candidate. The card says so.
const OPEN := ["CrankSensorBolt","CamSensorBolts","OilPanPlugs","DipstickSeal","HeaterBolts","OilCoolerUnion","CoolerTubeNut","CoolerTubeScrew","ThermostatHousing","ThermostatBleeder","crank",
	"GeneratorShield","CabinVacuumLine","ElbowStud","ElbowNut","OutletStud","TurboOilUnion","TurboWaterUnion","TurboReturnNut","AirboxElbowScrews","PurgeCanisterHose",
	"T850IdlerBolt","T850ImpactNuts","TInputShaftSnapRing","TInputOilTube","TIntermediateShaftSnapRing","TIntermediateFrontBearing","TIntermediateFirstThrust",
	"TIntermediateGear2Needles","TIntermediateOilTube","ShiftPins5R","SpeedDrive","StrutGround","ACCondenserMounts","HeaterRetainer","OxygenRetainer","SleeveAndBolt","Battery",
	"PCMSupport","PowerDistributionCenterMounts","PowerDistributionCenterFeedNut","PowerDistributionCenterLinkNut","RadiatorFanFasteners","UpperHoseTie","GeneratorFeed",
	"GeneratorCableEye","GeneratorLink","FusibleLinkEye","BoosterHose","BoosterTube"]

## Connectors and wiring. The catalog sells each harness as one piece. The front body
## harness changed on October 6, 2003, the battery cables on May 12, 2003. The controller
## has two plugs on the body harness and one on the engine harness.
const WIRING := {
	"5029302AF|engine harness":["Plug","PlugLock","PlugPins","PlugBoot","MAPConnector","MAPLatch","MAPBoots","MAPPlug","MapWrap","Connector","Seals","SlideLock","IATRetainer","IATLock","IATPlug",
		"IATSeals","IATTerminals","ThrottleTPSPlug","ThrottleIACPlug","ThrottleBranch","InjectorLeads","EngineHarness","LowerHarness","CoolantSensorLead","IATLead",
		"DownstreamWrap","OxygenLeads","GeneratorField"],
	"5029303AB / 5029303AH|front body harness":["AirTempPlug","AirTempLock","AirTempBoots","SolenoidPlugs","SolenoidLocks","TIPPlug","TIPPlugLock","TIPClips","TIPBoots","PurgePlug","PurgeLock","PurgeBoots",
		"SolenoidBranch","TIPBranch","TIPLeads","PDCBranch","FrontHarness","TransmissionHarness"],
	"5029302AF / 5029303AB / 5029303AH|engine and front body harness":["PCMPlugs","PCMSeals","PCMLocks","ControllerLoom"],
	"":["RadiatorFanHarness","RadiatorFanConnectors","RadiatorFanLocks"]}

enum { OWN, INSIDE, HARNESS, UNKNOWN, REFERENCE, MISSING }


## Status, number, source and assembly of a node. The pivot is the name of
## its parent.
static func find(node: String, pivot := "") -> Dictionary:
	if node.begins_with("@") or node in ["CamCore","CamMark","Probe","BootAndLead"]:
		var valve := RegEx.create_from_string("^Valve\\d(I|E)\\d").search(pivot)
		if valve: return _row(["4884691AA" if valve.get_string(1)=="I" else "4852361AB","S"])
		if node.begins_with("@") or PIVOTS.has(pivot): return _pivot(pivot)
	for key: String in ["BodyRail","BodyTower","BodyApron","BodyCore","BodyDash","BodyMount"]:
		if node.begins_with(key): return {"status":REFERENCE,"number":"","source":"","of":""}
	var best := -1
	var out := {"status":MISSING,"number":"","source":"","of":""}
	for key: String in ROWS:
		if key.length()>best and node.begins_with(key):
			best = key.length()
			out = _row(ROWS[key])
	for key: String in OPEN:
		if key.length()>best and node.begins_with(key):
			best = key.length()
			out = {"status":UNKNOWN,"number":"","source":"","of":""}
	for sold: String in WIRING:
		for key: String in WIRING[sold]:
			# "Plug" also begins the spark plug and cable names.
			if key.length()>best and node.trim_suffix(node.right(1)).trim_suffix("-") == key or node==key or key.length()>5 and key.length()>best and node.begins_with(key):
				best = key.length()
				out = {"status":HARNESS,"number":sold.get_slice("|",0),"source":"D" if sold else "","of":sold.get_slice("|",1) if sold else "radiator fan harness"}
	return out


static func _pivot(pivot: String) -> Dictionary:
	var name := pivot.rstrip("0123456789")
	for key: String in [pivot,name]:
		if PIVOTS.has(key): return _row(PIVOTS[key])
	if pivot.begins_with("Follower"): return _row(PIVOTS.Follower)
	if pivot.begins_with("Spring"): return _row(PIVOTS.Spring)
	return find(pivot) if pivot and not pivot.begins_with("@") else {"status":MISSING,"number":"","source":"","of":""}


static func _row(row: Array) -> Dictionary:
	return {"status":INSIDE if row.size()>2 else OWN,"number":row[0],"source":row[1],"of":row[2] if row.size()>2 else ""}


## The line on the inspection card.
static func line(node: String, pivot := "") -> String:
	var part := find(node,pivot)
	match part.status:
		OWN: return "Mopar "+part.number
		INSIDE: return "Part of Mopar %s, %s" % [part.number,part.of]
		HARNESS: return "Part of Mopar %s, %s" % [part.number,part.of] if part.number else "Part of the %s, number not confirmed" % part.of
		UNKNOWN: return "Factory part number not confirmed"
	return ""
