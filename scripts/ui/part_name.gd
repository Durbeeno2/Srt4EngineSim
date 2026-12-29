## Readable names for parts that have no written label, made from their node names.
## "TSync34HighBlocker" becomes "4th gear blocker ring" and "PSReturnHose" becomes
## "Power steering return hose".
extends RefCounted

const WORDS := {
	"AC":"A/C", "PS":"power steering", "O":"O-ring", "Trans":"transaxle", "Diff":"differential", "Bell":"bellhousing",
	"MAP":"MAP sensor", "IAT":"IAT sensor", "VSS":"speed sensor", "ID":"ID", "PCM":"PCM", "PCV":"PCV", "TIP":"TIP",
	"T":"", "Pair":"line pair", "Land":"seat", "Thrust":"thrust washer"
}
const EXACT := {
	"CamCore":"Camshaft", "OilPumpInner":"Oil pump inner rotor", "OilPumpOuter":"Oil pump outer rotor",
	"Moulding":"Fuel injector", "NozzleAndPins":"Fuel injector", "BandAndInletSeal":"Fuel injector upper seal", "LowerSeal":"Fuel injector lower seal",
	"ACHousing":"A/C compressor", "ACDetail":"A/C compressor", "GeneratorHousing":"Generator", "GeneratorDetail":"Generator",
	"ACLowSwitch":"A/C low-pressure switch", "ACLowSocket":"A/C low-pressure switch socket",
	"T850BellID":"Transaxle ID tag", "T850BellIDInk":"Transaxle ID tag",
	"T850BellHoles":"T850 bellhousing", "T850BellPockets":"T850 bellhousing", "T850BellFloors":"T850 bellhousing",
	"T850ForkPlug":"Clutch fork inspection plug", "T850SplitFace":"T850 case sealing face",
	"T850ReverseSwitch":"Reverse light switch", "T850ReverseLead":"Reverse light switch lead",
	"T850ReversePlug":"Reverse light switch plug", "T850ReversePins":"Reverse light switch terminals",
	"TIntermediateReverse":"Reverse gear, on the intermediate shaft", "TIntermediateReverseThrust":"Reverse gear thrust washer",
	"FinalRing":"Differential ring gear", "CarrierFlange":"Quaife body", "CarrierSmall":"Quaife body", "BodyDowel":"Quaife body dowel",
	"CenterBlock":"Quaife center block", "SpeedDrive":"Speed sensor drive gear",
	# Names of the service manual and the parts catalog
	"Block":"Cylinder block", "BlockCorePlugs":"Core plugs", "OilPumpCover":"Oil pump body", "OilPumpPlate":"Oil pump rear cover", "OilPumpScrews":"Oil pump cover screws",
	"OilPumpSockets":"Oil pump cover screws", "OilPumpSeal":"Front crankshaft oil seal", "OilPumpORing":"Oil pump discharge O-ring",
	"OilPumpPlunger":"Oil pressure relief valve", "OilPumpSpring":"Relief valve spring", "OilPumpPlug":"Relief valve plug", "OilPumpClip":"Relief valve retainer",
	"BalanceCarrierBolts":"Balance shaft carrier bolts", "BalanceRearCover":"Balance shaft rear cover", "BalanceGearCase":"Balance shaft gear cover",
	"BalanceAccessPlate":"Balance shaft chain cover", "BalanceTensioner":"Balance shaft chain tensioner", "BalanceTensionerBolts":"Balance chain tensioner screws",
	"BalanceGuide":"Balance shaft chain guide", "BalanceGuideBolts":"Balance chain guide stud and nut", "EccentricShaft":"Balance shaft",
	"HelicalGear":"Balance shaft gear", "BalanceSprocket":"Balance shaft sprocket", "BalanceCrankSprocket":"Crankshaft sprocket for the balance chain",
	"BalanceDrive":"Balance shaft chain", "CrankSensor":"Crankshaft position sensor", "CrankSensorBolt":"Crankshaft sensor screw",
	"CrankSensorSeal":"Crankshaft sensor O-ring", "CrankSensorPins":"Crankshaft sensor terminals", "HeadDowels":"Dowels for head, bedplate and transaxle", "GirdleFasteners":"Bedplate bolts",
	"UpperMainShells":"Upper main bearings", "LowerMainShells":"Lower main bearings", "OilDrainPlug":"Oil drain plug", "OilDrainSeal":"Drain plug gasket",
	"HeaterBracket":"Heater tube bracket", "HeaterBolts":"Heater tube screws", "HeaterHoses":"Heater tube hoses", "HeaterClamps":"Heater tube hose clamps",
	"DipstickTube":"Engine oil indicator tube", "DipstickHandle":"Engine oil indicator", "DipstickLabel":"Engine oil indicator", "DipstickBlade":"Engine oil indicator",
	"DipstickRange":"Oil level range on the indicator", "DipstickSeal":"Oil indicator tube seal", "OilAdapterGasket":"Oil filter adapter gasket",
	"OilAdapterBolts":"Oil filter adapter screws", "OilCoolerBolt":"Oil filter connector", "OilCoolerLand":"Oil cooler", "OilCoolerUnion":"Oil cooler supply fitting",
	"OilCoolerFlare":"Oil cooler supply tube nut", "CoolerTubeStud":"Oil cooler tube stud", "CoolerTubeNut":"Oil cooler tube nut",
	"CoolerTubeScrew":"Oil cooler tube screw", "CamSensor":"Camshaft position sensor", "CamSensorBolts":"Camshaft sensor screws", "CamSensorGasket":"Camshaft sensor seal",
	"CamSensorPins":"Camshaft sensor terminals", "CamTarget":"Camshaft sensor magnet", "CamTargetScrew":"Camshaft magnet screw", "HeadGasket":"Cylinder head gasket",
	"Head":"Cylinder head", "HeadHardware":"Cylinder head bolts", "HeadPlugs":"Cylinder head plugs", "CamHalfPlug":"Camshaft plug", "CamCarriers":"Camshaft bearing seats",
	"CamCapFront":"Front camshaft bearing cap", "CamCapRear":"Rear camshaft bearing caps", "CamCapBolts":"Camshaft bearing cap bolts", "head":"Camshaft bearing cap",
	"CamSeals":"Camshaft oil seals", "CamMark":"Camshaft sprocket timing mark", "ThermostatHousing":"Lower thermostat housing", "ThermostatGasket":"Thermostat housing gasket",
	"ThermostatFasteners":"Thermostat housing screws", "ThermostatSensor":"Coolant temperature sensor", "ThermostatSwitch":"Coolant temperature sensor",
	"ThermostatBleeder":"Cooling system bleeder", "ThermostatValve":"Thermostat", "ThermostatPoppet":"Thermostat valve and wax charge", "ThermostatOutletBolts":"Coolant outlet screws",
	"CoverSeals":"Cylinder head cover gasket", "CoverWellSeals":"Spark plug tube seals", "CoverIsolators":"Head cover isolators",
	"CoverFasteners":"Head cover screws and studs", "CamCover":"Cylinder head cover", "CoverNipple":"Crankcase vent fitting", "CoverPCV":"PCV valve",
	"CoverPCVSeal":"PCV valve seal", "CoverText1":"Cylinder head cover", "CoverText2":"Cylinder head cover", "CoverText0":"Cylinder head cover", "OilCap":"Oil filler cap",
	"OilCapBadge":"Oil filler cap", "CoilPack":"Ignition coil", "CoilSleeves":"Ignition coil bushings", "CoilTerminals":"Ignition coil terminals",
	"PlugWires":"Spark plug cables", "PlugBoots":"Spark plug cable boots", "RailCover":"Engine cover", "RailCoverBadge":"Engine cover lettering",
	"CrankcaseHoses":"Crankcase vent hose", "BreatherClip":"Crankcase vent hose clamp", "PCVHose":"PCV hose", "PCVClips":"PCV hose clamp",
	"PCVNipple":"PCV fitting in the intake manifold", "TimingCover":"Front timing belt covers", "TimingCoverScrews":"Front timing cover screws", "TimingCoverPlug":"Timing cover plug",
	"TimingBackplate":"Rear timing belt cover", "TimingBackplateBolts":"Rear timing cover screws", "TimingMounts":"Timing belt tensioner bracket",
	"TimingTensionerPlate":"Timing belt tensioner", "TimingSpindles":"Timing idler and tensioner bolts", "IdlerSeal":"Idler pulley bearing seal",
	"TensionerSeal":"Tensioner pulley bearing seal", "CrankForging":"Crankshaft", "CrankJournals":"Crankshaft journals", "CrankTarget":"Crankshaft sensor target ring",
	"CrankDamper":"Crankshaft damper", "DamperBond":"Crankshaft damper rubber", "DriveplateBolts":"Drive plate bolts", "ModuleBolts":"Clutch module bolts",
	"GeneratorBracket":"Generator pivot bracket", "GeneratorAdjuster":"Generator adjusting bracket", "GeneratorShield":"Generator heat shield",
	"GeneratorShieldScrews":"Generator heat shield screws", "Accessories":"Accessory belt tensioner bracket", "AccessoryDetail":"Accessory belt tensioner bracket",
	"AccessoryBolts":"Accessory tensioner bolts", "AccessoryWindings":"Generator windings", "AccessoryLocks":"Generator connector lock",
	"GeneratorFanAndNut":"Generator fan and pulley nut", "AccessoryBelt":"Power steering and A/C belt", "PowerSteeringSupport":"Power steering pump bracket",
	"PowerSteeringHardware":"Power steering pump screws", "PowerSteeringCapBadge":"Power steering cap", "ThrottleReturn":"Throttle return spring", "PSCoolerBolts":"Steering cooler screws", "FuelRailCap":"Fuel rail test port cap",
	"ThrottleCam":"Throttle cable cam", "ThrottleLever":"Throttle stop lever", "ThrottleCableBracket":"Throttle cable bracket", "ThrottleAdapterRing":"Throttle body sealing ring", "ThrottleHardware":"Throttle body screws", "ThrottlePlate":"Throttle plate",
	"BoosterNipple":"Brake booster vacuum fitting", "BoosterHose":"Brake booster vacuum hose", "BoosterTube":"Brake booster vacuum tube",
	"BoosterCheckValve":"Brake booster check valve", "BoosterCheckBand":"Brake booster check valve", "CabinVacuumLine":"Vacuum line to the cabin",
	"TurbineClamp":"Turbine housing clamp", "ExhaustJointHardware":"Exhaust manifold fasteners", "SurgeValve":"Turbo bypass valve",
	"SurgeValveBolts":"Turbo bypass valve screws", "BoostFittings":"Turbocharger pressure fittings", "CompressorPlate":"Turbocharger data plate",
	"CompressorMark":"Turbocharger data plate", "WastegateFlapper":"Wastegate valve", "TurboOilUnion":"Turbo oil feed fitting", "TurboOilFlare":"Turbo oil feed tube nut",
	"TurboWaterUnion":"Turbo coolant feed fitting", "TurboWaterFlare":"Turbo coolant feed tube nut", "TurboWaterHose":"Turbo coolant feed elbow",
	"TurboWaterBands":"Turbo coolant feed clamps", "TurboTopBanjo":"Turbo oil feed banjo bolt", "TurboSupplyBanjo":"Lower coolant banjo bolt",
	"TurboReturnBanjo":"Upper coolant banjo bolt", "TurboTopInnerSeal":"Oil feed banjo gasket, inner", "TurboTopOuterSeal":"Oil feed banjo gasket, outer",
	"TurboReturnNut":"Turbo coolant return tube nut", "UpperHeatShield":"Upper turbocharger heat shield", "LowerHeatShield":"Lower turbocharger heat shield",
	"HeatShieldScrews":"Turbocharger heat shield screws", "ChargePipes":"Hot charge pipe", "HotPipeMark":"Hot charge pipe", "HotPipeTabs":"Hot charge pipe brackets", "HotHoseCover":"Hot charge hose cover",
	"HotPipeNuts":"Hot charge pipe nuts", "ChargeInsert":"Cold charge pipe insert", "ChargePressureTap":"Charge pressure fitting", "Airbox":"Air cleaner body",
	"AirboxLid":"Air cleaner cover", "AirboxElbow":"Air cleaner hose elbow", "AirboxDuct":"Air cleaner duct", "AirboxMounts":"Air cleaner isolators",
	"AirboxHardware":"Air cleaner mounting screws", "AirboxScrews":"Air cleaner cover screws", "AirboxElbowScrews":"Air cleaner elbow screws",
	"AirFilterScreen":"Vacuum make-up air filter", "AirTempSensor":"Ambient temperature sensor", "AirTempContacts":"Ambient temperature sensor terminals",
	"AirTempPlug":"Ambient temperature sensor plug", "AirTempLock":"Ambient temperature plug lock", "AirTempBoots":"Ambient temperature plug seals",
	"InletPipe":"Turbo inlet pipe", "InletElbow":"Turbo inlet elbow", "InletHose":"Turbo inlet hose", "InletClamp":"Turbo inlet hose clamp",
	"TIPSolenoid":"Boost solenoid 1 (TIP)", "TIPSolenoidDot":"Boost solenoid 1 (TIP)", "WastegateSolenoid":"Boost solenoid 2 (wastegate)",
	"WastegateSolenoidDot":"Boost solenoid 2 (wastegate)", "SurgeSolenoid":"Boost solenoid 3 (surge)", "SurgeSolenoidDot":"Boost solenoid 3 (surge)",
	"SolenoidID1":"Boost solenoid number", "SolenoidID2":"Boost solenoid number", "SolenoidID3":"Boost solenoid number", "SolenoidHoses":"Boost solenoid hose ends",
	"TIPSupply":"Solenoid 1 hose from the charge pipe, red", "TIPSignal":"Solenoid 1 hose to the TIP sensor, tan", "TIPHoseElbow":"Solenoid 1 hose elbow",
	"WastegateSupply":"Solenoid 2 hose from the turbo, green", "WastegateSignal":"Solenoid 2 hose to the wastegate, black",
	"SurgeSupply":"Solenoid 3 hose from the turbo, blue", "SurgeSignal":"Solenoid 3 hose to the bypass valve, pink",
	"SurgeReference":"Solenoid 3 hose to the throttle tee, black", "SurgeReferenceBoot":"Solenoid 3 hose end", "VacuumSleeves":"Vacuum hose sleeves",
	"EjectorFeed":"Vacuum ejector feed hose", "EjectorReturn":"Vacuum ejector outlet hose", "PurgeReference":"Purge hose to the throttle tee",
	"PurgeTrunk":"Purge hose to the purge solenoid", "PurgeTee":"Purge tee at the throttle", "PurgeChecks":"Purge check valves", "PurgeCheckBand":"Purge check valve ring",
	"PurgeValve":"Proportional purge solenoid", "PurgeServicePort":"Evaporative system service port", "ClutchDiscCarrier":"Clutch disc hub plate",
	"ClutchCoverPlate":"Clutch pressure plate", "ClutchCoverSpring":"Clutch diaphragm spring", "ClutchCoverStamping":"Clutch cover",
	"ClutchReleaseFork":"Clutch release lever", "ClutchReleaseGuide":"Clutch release bearing sleeve", "ClutchMasterBody":"Clutch master cylinder",
	"ClutchHardware":"A/C clutch plate hardware", "T850EndHousing":"T850 rear cover", "T850EndPlate":"T850 rear cover plate", "T850Extension":"T850 extension housing",
	"T850BellRetainer":"T850 input shaft retainer", "TInputFrontBearingSeal":"Input shaft bearing, oil seal", "TInputFrontBearingCage":"Input shaft bearing, roller cage", "ClutchReleasePivotBoot":"Rubber ring on the pivot ball",
	"T850BellRetainerScrews":"T850 input retainer screws", "T850OilTrough":"T850 lubrication trough", "T850CoverBolts":"T850 rear cover bolts",
	"T850EndBolts":"T850 cover plate bolts", "T850DiffCradle":"T850 differential housing, case half", "T850ChipMagnet":"Chip collection magnet",
	"T850BendingBrace":"Front bending brace", "T850FlywheelShield":"Clutch housing dust shield", "T850ShieldScrew":"Dust shield screw",
	"T850StructuralCollar":"Oil pan structural collar", "T850CollarBolts":"Structural collar bolts", "T850CollarStuds":"Structural collar studs",
	"T850BraceLongBolt":"Bending brace long bolt", "T850BraceBolt":"Bending brace bolt", "T850BraceEngineBolts":"Bending brace bolts at the engine",
	"T850RailBushFront":"Shift rail bushings, front", "T850RailBushEnd":"Shift rail bushings, rear", "TIntermediateFirstThrust":"First gear thrust bearing",
	"TInputThirdThrust":"Third gear thrust washer", "TIntermediateClusterSnapRing":"3-4 cluster gear snap ring", "TIntermediateClusterWeb":"3-4 cluster gear",
	"TInputFifthStakeNut":"Fifth gear stake nut", "TInputReversePinion":"Reverse pinion of the input shaft",
	"TIntermediatePinion":"Final drive pinion of the intermediate shaft", "TIntermediateFrontCirclip":"Snap ring behind the front roller bearing",
	"TReverseIdlerRetainer":"Reverse idler thrust washer", "TReverseIdlerNeedles":"Reverse idler bearing", "TReverseIdler":"Reverse idler gear", "ShiftPlate":"Shift cover",
	"ShiftPlateBolts":"Shift cover bolts", "ShiftVent":"Transaxle vent", "ShiftBlocker":"Shift blocker", "ShiftLink5R":"5-R shift connector",
	"ShiftLug5R":"5-R shift lug", "ShiftPins5R":"5-R shift pins", "RingBolts":"Ring gear screws", "CarrierScrews":"Quaife body screws",
	"TaperShim":"Differential bearing shim", "TaperSlinger":"Differential oil slinger", "StarterCase":"Starter motor", "StarterSteel":"Starter motor",
	"StarterHousing":"Starter drive housing", "StarterDrive":"Starter overrunning clutch", "CarrierSleeves":"Bearing housing sleeves",
	"OutletFlag":"Converter flange flag nut", "EngineMountFlange":"Right engine mount", "EngineMountCan":"Right engine mount",
	"EngineMountSnubber":"Right engine mount rubber", "EngineMountSleeve":"Right engine mount sleeve", "EngineMountRailBolts":"Right mount screws at the frame rail",
	"EngineMountBolts":"Right mount through bolt", "EngineMountPedestal":"Engine mount bracket", "EngineMountSupportBolts":"Engine mount bracket screws",
	"EngineMountUpperLink":"Upper torque strut", "EngineMountUpperRubber":"Upper torque strut bushings", "EngineMountUpperSleeves":"Upper torque strut sleeves",
	"EngineMountUpperBolts":"Upper torque strut damper screws", "EngineMountUpperIron":"Upper torque strut iron bracket", "EngineMountUpperCoreBolt":"Upper torque strut bolt at the iron bracket", "EngineMountUpperDamper":"Upper torque strut damper plate", "EngineMountUpperTower":"Upper torque strut body bracket", "EngineMountUpperBodyBolts":"Upper strut bracket fasteners at the body",
	"StrutGround":"Body to engine ground lead", "StrutGroundEyes":"Ground lead eyelets", "StrutGroundScrews":"Ground lead screws",
	"EngineMountUpperTowerBolt":"Upper torque strut bolt at the body", "EngineMountUpperTowerBushing":"Upper torque strut body bushing",
	"EngineMountUpperTowerSleeve":"Upper torque strut body sleeve", "EngineMountUpperPadBolts":"Upper torque strut iron bracket screws",
	"EngineMountLowerLink":"Lower torque strut", "EngineMountLowerRubber":"Lower torque strut bushings", "EngineMountLowerSleeves":"Lower torque strut sleeves",
	"EngineMountLowerBolts":"Lower torque strut bolts", "EngineMountLowerBracket":"Lower torque strut and A/C compressor bracket",
	"EngineMountLowerSideBolts":"Lower strut bracket screws", "TransMountArm":"Left mount", "TransMountFrame":"Left mount bracket at the frame rail",
	"TransMountIsolator":"Left mount rubber", "TransMountCollar":"Left mount core", "TransMountBolts":"Left mount screws",
	"TransMountFrameBolts":"Left mount bracket screws", "TransMountThroughBolt":"Left mount through bolt",
	"ACDischargeJumper":"A/C discharge line at the compressor", "ACRearPair":"A/C suction and liquid line at the firewall", "ACLineClip":"A/C line clip", "ACLineFoam":"Foam sleeve of the A/C suction line",
	"ACServiceCaps":"A/C service port caps", "ACReceiver":"A/C receiver/drier", "ACBolts":"A/C compressor screws", "ac":"A/C compressor clutch",
	"NoiseCapacitor":"Ignition noise capacitor", "NoiseCapacitorLead":"Ignition noise capacitor lead", "RecoveryCap":"Coolant recovery bottle lid",
	"RecoveryCapPrint":"Coolant recovery bottle lid", "RecoveryShield":"Coolant recovery bottle", "RecoveryScrews":"Recovery bottle screws",
	"RecoveryClips":"Recovery hose clamps", "UpperHoseClamp":"Upper hose clamp at the engine", "UpperHoseRadClamp":"Upper hose clamp at the radiator",
	"UpperHoseSleeve":"Upper hose sleeve", "LowerHose":"Lower radiator hose", "LowerHoseClamp":"Lower hose clamp at the engine",
	"LowerHoseRadClamp":"Lower hose clamp at the radiator", "Intercooler":"Intercooler", "IntercoolerFins":"Intercooler fins", "IntercoolerTanks":"Intercooler tanks",
	"IntercoolerStuds":"Intercooler studs", "IntercoolerNuts":"Intercooler nuts",
	"Flywheel":"Drive plate with the modular clutch", "OilPickupTube":"Oil pickup tube", "OilPickupScreen":"Oil pickup strainer", "OilPickupSeal":"Oil pickup tube O-ring",
	"OilPanPlugs":"Oil pan casting plugs", "OilFilterAdapter":"Oil filter adapter", "OilFilterBase":"Oil filter end plate", "OilFilterGasket":"Oil filter gasket",
	"WaterPumpInletTube":"Water pump inlet tube", "WaterPumpInletSeal":"Water pump inlet tube O-ring", "WaterPumpInletRetainer":"Water pump inlet tube screw",
	"WaterPumpGasket":"Water pump O-ring", "WaterPumpBearing":"Water pump bearing", "WaterPumpPacking":"Water pump shaft seal", "WaterPumpSeat":"Water pump seal seat",
	"WaterPumpBolts":"Water pump screws", "CamSprocketBolt":"Camshaft sprocket bolt", "TimingTensionerSpring":"Timing belt tensioner spring",
	"ThermostatSeal":"Thermostat seal", "RadiatorCapSeals":"Pressure cap seals", "RadiatorCapRivet":"Pressure cap rivet", "PSSwages":"Power steering hose ferrules",
	"PSHoseTies":"Power steering hose ties", "PSLineRetainer":"Power steering hose bracket", "PSClampInserts":"Power steering hose clamp inserts",
	"PSRoutingClamps":"Power steering hose clamps", "MAPBoots":"MAP sensor wire seals", "MAPBolts":"MAP sensor screws",
	"MAPContacts":"MAP sensor terminals", "ThrottleSleeve":"Throttle shaft sleeve", "ThrottleSpacer":"Throttle body spacer", "ThrottleGaskets":"Throttle body gaskets",
	"IATSensor":"Charge air temperature sensor", "IATProbe":"Charge air temperature sensor probe", "IATContacts":"Charge air temperature sensor terminals",
	"IATGrommet":"Charge air temperature sensor grommet", "IATRetainer":"Charge air temperature plug retainer", "IATLock":"Charge air temperature plug lock",
	"IATPlug":"Charge air temperature sensor plug", "IATSeals":"Charge air temperature plug seals", "IATTerminals":"Charge air temperature plug terminals",
	"ChargeFerrules":"Cold charge pipe insert rings", "TIPBracket":"Throttle inlet pressure sensor bracket", "TIPPlug":"Throttle inlet pressure sensor plug",
	"TIPPlugLock":"Throttle inlet pressure plug lock", "TIPContacts":"Throttle inlet pressure sensor terminals", "TIPClips":"Throttle inlet pressure hose clips",
	"TIPBoots":"Throttle inlet pressure plug seals", "SolenoidBracket":"Boost solenoid bracket", "SolenoidScrews":"Boost solenoid bracket screws",
	"SolenoidPlugs":"Boost solenoid plugs", "SolenoidLocks":"Boost solenoid plug locks", "PurgeBracket":"Purge solenoid bracket",
	"PurgeContacts":"Purge solenoid terminals", "PurgePlug":"Purge solenoid plug", "PurgeLock":"Purge solenoid plug lock", "PurgeBoots":"Purge solenoid plug seals",
	"PurgeServiceCap":"Evaporative system service port cap", "PurgeRetainer":"Purge hose retainer", "VacuumEjector":"Purge vacuum ejector",
	"OxygenRetainer":"Upstream O₂ connector retainer", "T850BellCap":"Bellhousing timing hole cap", "T850ExtensionSeal":"Right axle shaft seal",
	"T850CradleSeal":"Left axle shaft seal", "T850DrainSealant":"Drain plug sealant", "T850ExtensionBolts":"Extension housing screws",
	"T850DiffBolts":"Differential cover screws", "T850ImpactBlocker":"Differential impact blocker", "T850ImpactStuds":"Impact blocker studs", "T850ImpactNuts":"Impact blocker nuts",
	"T850VSS":"Vehicle speed sensor", "T850VSSsocket":"Vehicle speed sensor socket", "T850VSSpins":"Vehicle speed sensor terminals",
	"T850VSSseal":"Vehicle speed sensor O-ring", "T850VSSinsulator":"Vehicle speed sensor insulator", "T850VSSpinion":"Vehicle speed sensor drive pinion",
	"ClutchReleaseClip":"Clutch release lever clip", "ClutchReleasePivot":"Clutch release lever pivot", "ClutchReleaseSeal":"Clutch release bearing seal",
	"ClutchReleaseTabs":"Clutch release bearing tabs", "TInputEndBearing":"Input shaft rear bearing", "TInputEndBearingInner":"Input shaft rear bearing, inner race",
	"TInputEndBearingRollers":"Input shaft rear bearing, balls", "TInputEndBearingSeal":"Input shaft rear bearing, seal",
	"TInputEndCirclip":"Input shaft rear bearing snap ring", "TInputShaftSnapRing":"Input shaft end snap ring", "TIntermediateEndBearing":"Intermediate shaft rear bearing",
	"TIntermediateEndBearingInner":"Intermediate shaft rear bearing, inner race", "TIntermediateEndBearingRollers":"Intermediate shaft rear bearing, balls",
	"TIntermediateEndBearingSeal":"Intermediate shaft rear bearing, seal", "TIntermediateEndCirclip":"Intermediate shaft rear bearing snap ring",
	"TIntermediateShaftSnapRing":"Intermediate shaft end snap ring", "TInputFrontBearing":"Input shaft bearing with guide tube",
	"TInputFrontBearingRollers":"Input shaft bearing, rollers", "TIntermediateFrontBearing":"Intermediate shaft front bearing, outer race",
	"TIntermediateFrontBearingInner":"Intermediate shaft front bearing, inner race", "TIntermediateFrontBearingRollers":"Intermediate shaft front bearing, rollers",
	"TIntermediateReverseNeedles":"Reverse gear needle bearing", "TInputOilTube":"Input shaft oil feed tube", "TIntermediateOilTube":"Intermediate shaft oil feed tube",
	"ShiftPlugs":"Shift cover plugs", "ShiftShaft":"Selector shaft", "ShiftBearings":"Selector shaft bearings", "SelectorDetent":"Selector shaft detent",
	"SelectorSprings":"Selector shaft springs", "SelectorArm":"Selector lever", "CrossoverArm":"Crossover lever", "SelectorCarrier":"Selector finger carrier",
	"IntermediateShaft":"Front axle intermediate shaft", "IntermediateSplines":"Front axle intermediate shaft splines",
	"IntermediateClip":"Intermediate shaft retaining ring", "IntermediateSlinger":"Intermediate shaft slinger",
	"CarrierBearingInner":"Intermediate shaft bearing, inner race", "CarrierBearingOuter":"Intermediate shaft bearing, outer race",
	"CarrierBalls":"Intermediate shaft bearing, balls", "CarrierCage":"Intermediate shaft bearing, cage", "CarrierSeals":"Intermediate shaft bearing, seal", "CarrierSealInboard":"Intermediate shaft bearing, seal", "RadiatorTanks":"Radiator upper tank", "RadiatorTankLower":"Radiator lower tank",
	"CarrierHousing":"Intermediate shaft bearing housing", "CarrierSupport":"Intermediate shaft bracket", "ACEvaporatorTray":"A/C evaporator drain tray",
	"ACCondenserMounts":"A/C condenser isolators", "ACReceiverGrommet":"A/C receiver/drier grommet", "HeaterInletBand":"Heater inlet hose clamp at the engine",
	"HeaterInletCoreBand":"Heater inlet hose clamp at the core", "HeaterOutletBand":"Heater outlet hose clamp at the engine",
	"HeaterOutletCoreBand":"Heater outlet hose clamp at the core", "HeaterRetainer":"Heater hose retainer", "HeaterCoreTanks":"Heater core tanks and tubes",
	"FuelRailCoupler":"Fuel rail quick connector", "FuelRailRetainer":"Fuel rail connector retainer", "RadiatorMounts":"Radiator isolators",
	"RadiatorClips":"Radiator upper brackets", "RadiatorDrain":"Radiator drain plug", "RadiatorFanFasteners":"Radiator fan screws",
	"RadiatorFanLocks":"Radiator fan plug locks", "UpperHoseTie":"Upper hose strap", "BatteryPositiveCover":"Battery positive cover",
	"BatteryTerminals":"Battery terminal clamps", "BatteryTray":"Battery tray", "BatteryCaps":"Battery vent caps", "BatteryCableEyes":"Battery cable eyes",
	"PowerDistributionCenterLowerCover":"Power distribution center lower cover", "PowerDistributionCenterMounts":"Power distribution center screws",
	"BodyGroundEye":"Body ground eye", "PCMFasteners":"PCM nuts", "PCMSupportBolts":"PCM bracket screws", "FrontHarness":"Front body harness", "FrontHarnessTies":"Front body harness ties", "PurgeClip":"Purge hose clamp", "PCMMountScrews":"PCM to bracket screw",
	"PCMMount":"PCM bracket", "PCMIdentification":"PCM label", "PCMHardwareNumber":"PCM label", "LowerHarnessTape":"Lower harness wrap",
	"Couplers":"Intercooler inlet elbow",
	"acc_tensioner":"Accessory belt tensioner", "ps_pump":"Steering pump pulley", "idler":"Timing belt idler", "tensioner":"Timing belt tensioner",
	"crank":"Crankshaft timing sprocket", "intake_cam":"Intake camshaft sprocket", "exhaust_cam":"Exhaust camshaft sprocket", "alternator":"Generator",
	"CHRA":"Turbocharger center housing", "Probe":"Oxygen sensor", "Connector":"Sensor connector", "Seals":"Sensor connector seals", "SlideLock":"Sensor connector lock",
	"SwitchBody":"Oil pressure switch", "SwitchSocket":"Oil pressure switch socket", "PiezoRing":"Knock sensor", "DownstreamWrap":"Rear oxygen sensor harness",
	"MapWrap":"MAP sensor harness branch", "PDCBranch":"Fuse box harness branch", "TIPBranch":"TIP sensor harness branch", "TIPLeads":"TIP sensor leads",
	"SolenoidBranch":"Boost solenoid harness branch", "ThrottleBranch":"Throttle harness branch", "OxygenLeads":"Oxygen sensor leads",
	"GeneratorField":"Generator field wires", "GeneratorFeed":"Generator output cable", "GeneratorLink":"Generator fusible link", "BatteryFeeds":"Battery cables",
	"BodyGround":"Body ground cable", "EngineGround":"Engine ground cable", "StarterFeed":"Starter cable", "StarterTail":"Starter cable, lower end",
	"TransmissionHarness":"Back-up lamp switch harness", "ControllerLoom":"Engine controller harness", "ThrottleIACPlug":"Idle air control motor plug",
	"ThrottleTPSPlug":"Throttle position sensor plug", "OutletBolt":"Converter flange bolt", "OutletGasket":"Converter flange gasket", "OutletNut":"Converter flange nuts",
	"ValveRetainer":"Valve spring retainer", "ValveLocks":"Valve spring retainer locks", "PCMCoverScrews":"PCM cover screws", "PCMSupportNut":"PCM bracket nut",
	"PurgeCanisterHose":"Hose to the vapor canister", "TransMountShell":"Left mount steel shell", "TransMountFrameNut":"Left mount bracket nut",
	"BatteryHoldDown":"Battery clamp", "BatteryHoldDownBolt":"Battery clamp bolt", "BatteryTrayScrews":"Battery tray screws", "BatteryTrayNuts":"Battery tray nuts",
	"ClutchMasterClipFront":"Clutch line clip on the mount bracket", "ClutchMasterClipRear":"Clutch line clip on the frame rail", "ClutchMasterFeed":"Clutch reservoir hose",
	"ClutchHydraulicHose":"Clutch line from the master cylinder", "ClutchHydraulicLine":"Clutch line to the slave cylinder",
	"ClutchHydraulicStem":"Clutch line connector, master side", "ClutchHydraulicCoupling":"Clutch line connector, slave side",
	"ClutchHydraulicClip":"Clutch line connector ring", "T850CoverDowels":"End housing dowels", "ShiftDowels":"Shift cover dowels",
	"T850DiffDowels":"Differential cover dowels", "PowerDistributionCenterFuse10":"Fuses, 10 A", "PowerDistributionCenterFuse15":"Fuse, 15 A",
	"PowerDistributionCenterFuse20":"Fuse, 20 A", "PowerDistributionCenterFuse30":"Fuses, 30 A", "PowerDistributionCenterFuse40":"Fuses, 40 A"
}
const GEARS := {"1":"1st gear", "2":"2nd gear", "3":"3rd gear", "4":"4th gear", "5":"5th gear", "R":"reverse"}
const SYNC := {
	"Blocker":"blocker ring", "Dogs":"dog teeth", "Reactor":"reactor ring", "FrictionCone":"friction cone",
	"Hub":"synchronizer hub", "Sleeve":"synchronizer sleeve", "SnapRing":"synchronizer snap ring",
	"Keys":"synchronizer keys", "Springs":"synchronizer springs", "Balls":"synchronizer balls"
}
const FORKS := {
	"Fork":"shift fork", "Shoes":"shift fork pads", "Needles":"shift fork needle bearing",
	"ShiftLinks":"shift links", "ShiftRail":"shift rail", "RailClip":"shift rail clip"
}
const VALVES := {"Valve":"valve", "Spring":"valve spring", "Lash":"lash adjuster", "Follower":"cam follower", "StemSeal":"valve stem seal"}
## Numbered pieces, counted from one.
const NUMBERED := {
	"Forging":"Connecting rod %d", "RodShell":"Rod bearing shells %d", "Clip":"Injector clip %d",
	"Plug":"Injector plug %d", "PlugLock":"Injector plug lock %d", "PlugPins":"Injector plug terminals %d", "PlugBoot":"Injector plug boot %d",
	"PlugMetal":"Spark plug %d", "PlugCeramic":"Spark plug %d"
}
## Pieces inside the differential. Some node names count from zero or use -1 for the right side.
const PAIRED := {"Sun":"sun gear", "SpringCup":"spring cup", "TaperCone":"taper bearing cone", "TaperRace":"taper bearing cup", "TaperRollers":"taper bearing rollers"}
const COUNTED := {"LeftPlanet":"Left helical pinion %d", "RightPlanet":"Right helical pinion %d", "Belleville":"Belleville washer %d"}


static func readable(node: String) -> String:
	if EXACT.has(node): return EXACT[node]
	var m := _match("^TSync(\\d)(\\d|R)(Low|High)?(\\w+)$", node)
	if m and SYNC.has(m.get_string(4)):
		# Low faces the first gear of the pair and High faces the second.
		var side := m.get_string(3)
		var gear: String = GEARS[m.get_string(1 if side=="Low" else 2)] if side else m.get_string(1)+"-"+m.get_string(2)
		return _sentence(gear+" "+SYNC[m.get_string(4)])
	m = _match("^(Fork|Shoes|Needles|ShiftLinks|ShiftRail|RailClip)(\\d)(\\d|R)$", node)
	if m:
		# One rail carries both the 1-2 and the 5-R fork.
		var pair := "1-2 and 5-R" if node.ends_with("15") else m.get_string(2)+"-"+m.get_string(3)
		return pair+" "+FORKS[m.get_string(1)]
	m = _match("^(Valve|Spring|Lash|Follower|StemSeal)(\\d)(I|E)\\d$", node)
	if m: return "Cylinder %s %s %s" % [m.get_string(2), "intake" if m.get_string(3)=="I" else "exhaust", VALVES[m.get_string(1)]]
	m = _match("^T?(Input|Intermediate)Gear(\\d)(Needles)?$", node)
	if m:
		var gear: String = GEARS[m.get_string(2)]
		if m.get_string(3): return _sentence(gear+" needle bearing")
		if m.get_string(1)=="Input": return _sentence(gear+(" of the input shaft" if m.get_string(2) in ["1","2"] else ", on the input shaft"))
		return "3-4 cluster gear" if m.get_string(2) in ["3","4"] else _sentence(gear+", on the intermediate shaft")
	m = _match("^Piston(\\d)$", node)
	if m: return "Piston "+m.get_string(1)
	m = _match("^(Elbow|Outlet)(Stud|Nut)([A-D])$", node)
	if m: return ("Turbine elbow " if m.get_string(1)=="Elbow" else "Converter flange ")+m.get_string(2).to_lower()
	m = _match("^([A-Za-z]+?)(-?\\d)$", node)
	if m:
		var part := m.get_string(1)
		var number := int(m.get_string(2))
		if NUMBERED.has(part): return NUMBERED[part] % number
		if COUNTED.has(part): return COUNTED[part] % (number+1)
		if PAIRED.has(part): return ("Left " if number>0 else "Right ")+PAIRED[part]
	return _words(node)


static func _words(node: String) -> String:
	var words := PackedStringArray()
	# Lower-case endings follow the acronym in names such as T850VSSseal.
	var rest := node.replace("VSS", "VSS_")
	if rest.begins_with("T850"):
		words.append("T850")
		rest = rest.substr(4)
	var rx := RegEx.create_from_string("[A-Z]+(?![a-z])|[A-Z][a-z]*|[a-z]+|\\d+")
	for piece in rx.search_all(rest):
		var word := piece.get_string()
		if WORDS.has(word): word = WORDS[word]
		elif word.length()>1 or word==word.to_lower(): word = word.to_lower()
		# "O-ring" and "sensor" may already end with the next word.
		if word and (words.is_empty() or not words[-1].ends_with(word)): words.append(word)
	if words.size()>1 and words[-2]=="bearing" and words[-1] in ["inner","outer"]: words.append("race")
	return _sentence(" ".join(words))


static func _match(pattern: String, text: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(text)


static func _sentence(text: String) -> String:
	return text.left(1).to_upper()+text.substr(1)
