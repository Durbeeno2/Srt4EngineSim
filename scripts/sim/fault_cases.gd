## Reversible workshop fixtures. Only the plant consumes these IDs.
## An electrical, hydraulic or mechanical change never inserts a trouble code.
## Rows are [id, short name, physical change, useful test, existing Inspect view].
extends RefCounted

const SYSTEMS := ["Air & boost","Fuel & spark","Cooling & oil","Electrical","Emissions"]
const CASES := [
	[
		["boost_leak","Split charge hose","A split between intercooler and throttle vents compressed air.","Compare TIP and boost target during a 3,500 rpm loaded pull.","ChargeInsert"],
		["vacuum","Vacuum hose off","A 53 mm² opening bypasses the throttle. MAP sees the extra air.","At idle compare speed and idle bypass area. Look for air entering after the throttle.","ThrottleBody"],
		["pcv_open","PCV stuck open","The metering plunger cannot seat. Boost can flow back into the crankcase.","Compare PCV flow direction and crankcase pressure at idle and during a pull.","PCVHose"],
		["pcv_blocked","PCV blocked","No vapour can pass the PCV valve. Blow-by must escape along the breather.","Check flow in the cover hose and make-up air connection at hot idle.","CoverPCV"],
		["filter","Blocked air filter","Inlet pressure falls as compressor flow rises.","Compare air delivery at equal speed and throttle under load.","Airbox"],
		["intercooler","Heat-soaked core","The intercooler removes very little of the compression heat.","Compare compressor outlet, charge temperature and spark retard during a pull.","Intercooler"],
		["gate_open","Gate jammed open","Exhaust bypasses the turbine even with the gate commanded shut.","Watch actual gate travel and TIP under load.","Wastegate"],
		["wastegate","Gate jammed shut","The flapper cannot unload the turbine. Protection can cut fuel.","Watch TIP, command and gate travel under load.","Wastegate"],
		["wg_coil","Wastegate circuit open","The solenoid cannot modulate the pressure signal. The actuator sees base boost.","Compare actuator travel and duty under load.","Solenoids"],
		["bypass","Surge solenoid open","The bypass valve cannot relieve trapped charge when the throttle snaps shut.","Release the throttle at positive boost. Compare charge pressure and MAP.","Solenoids"],
		["iac_shut","IAC stuck low","Deposits restrict the idle motor passage even as the controller opens it.","Compare commanded and actual bypass areas with closed throttle at warm idle.","ThrottlePlugs"],
		["iac_open","IAC stuck high","The idle air passage is held open. The throttle blade can still close.","Compare idle target and motor command with measured area and speed.","ThrottlePlugs"],
		["seized","Turbo shaft seized","Exhaust energy is lost to rotor drag.","Compare turbo speed, turbine power and charge pressure on a pull.","Turbo"],
		["hose_gate","Wastegate hose off","The hose from solenoid 2 to the actuator is off. No pressure can lift the gate.","Compare boost with the target on a pull. Check the hoses on the 3D engine.","VacuumLines"],
		["hose_surge","Surge valve hose off","The hose from solenoid 3 to the surge valve is off. Only a spring holds the valve.","Hold a pull and compare boost with the target. Listen when the throttle closes.","VacuumLines"],
		["hose_tip","TIP hose off","The hose from solenoid 1 to the TIP sensor is off. The sensor reads outside air.","Compare TIP and MAP on a pull.","TIPSensor"],
		["hose_booster","Booster hose off","The brake booster hose is off the intake manifold.","At idle compare speed, idle bypass area and MAP with a sound engine.","VacuumLines"],
	],
	[
		["injector1","Injector 1 open","The first injector winding is open. No current or flyback pulse.","Compare cylinder work, injection command and electrical feedback.","FuelRail"],
		["injector2","Injector 2 open","The second injector winding is open. No current or flyback pulse.","Check injector feedback below 3,000 rpm with the ASD relay on.","FuelRail"],
		["injector3","Injector 3 open","The third injector winding is open. No current or flyback pulse.","Check injector feedback below 3,000 rpm with the ASD relay on.","FuelRail"],
		["injector4","Injector 4 open","The fourth injector winding is open. No current or flyback pulse.","Check injector feedback below 3,000 rpm with the ASD relay on.","FuelRail"],
		["clog","Injector 2 clogged","The winding is healthy. The nozzle only passes a fraction of the commanded charge.","Compare cylinder 2 fuel to the other three and check electrical feedback.","FuelRail"],
		["weak_pump","Weak fuel pump","Available fuel pressure and delivery fall, especially at high demand.","Compare actual rail pressure with the nominal 400 kPa gauge and watch trims.","FuelLine"],
		["regulator","Regulator sticks","Elevated rail pressure increases delivered fuel at the same pulse width.","Watch fuel pressure and the direction of correction at hot idle.","FuelLine"],
		["coil14","Coil 1 secondary","The 1 / 4 waste-spark circuit has no secondary discharge.","Look for two affected cylinders sharing one coil.","CoilPack"],
		["coil23","Coil 2 secondary","The 2 / 3 waste-spark circuit has no secondary discharge.","Look for two affected cylinders sharing one coil.","CoilPack"],
		["compression","Low compression 3","Cylinder 3 loses compression despite spark and delivered fuel.","Compare compression, spark and pulse commands across all four cylinders.","PistonSet"],
		["plug2","Intermittent plug 2","Cylinder 2 skips one spark every ten cycles. The shared coil still drives cylinder 3.","Track misfires for 1,000 crank revolutions at steady speed.","CoilPack"],
		["octane","Knock tendency","Combustion margin is reduced at high charge density.","Compare spark advance and knock retard at light and heavy load.","KnockSensor"],
	],
	[
		["thermostat_open","Thermostat open","The radiator path never closes during warm-up.","Use a cold start and compare measured and predicted coolant temperature as it warms.","Thermostat"],
		["thermostat_shut","Thermostat shut","The radiator branch stays closed. The bypass and heater paths remain open.","Compare radiator return and cylinder head temperatures as heat builds.","Thermostat"],
		["water_pump","Loose impeller","The pump spins but produces almost no head.","Compare branch flow to RPM. Monitor metal temperature separately from coolant.","WaterImpeller"],
		["cooler_block","Oil cooler restriction","The water path through the oil cooler is nearly blocked. The two fluids remain separate.","Compare cooler flow and the signed heat transfer under sustained load.","CoolerLines"],
		["rad_block","Restricted radiator","Tube resistance rises. Coolant favors parallel branches.","Compare radiator flow and coolant temperature with the thermostat open.","RadCore"],
		["fan_low","Low fan relay open","The low-speed relay circuit is open.","Compare low fan request with actual fan speed as coolant heats up.","RadFans"],
		["fan_high","High fan relay open","The high-speed relay circuit is open.","Compare high-speed request with fan motion at elevated coolant temperature.","RadFans"],
		["pickup","Oil pickup blocked","The gerotor draws too little oil to maintain gallery pressure.","Compare pump output, gallery pressure and bypass flow.","OilPump"],
		["relief","Relief spring weak","The oil pressure relief opens far too early.","Watch how much flow returns through relief as engine speed rises.","OilPump"],
		["bearings","Bearing leak","Excess bearing clearance reduces resistance downstream of the oil filter.","Compare warm gallery pressure with pump delivery and relief flow.","Crankshaft"],
	],
	[
		["map_hi","MAP high","The manifold signal is pinned high.","Close the throttle and compare raw MAP voltage and substitute pressure.","MAPSensor"],
		["map_lo","MAP low","The manifold signal is shorted low.","Close the throttle and compare raw MAP voltage and substitute pressure.","MAPSensor"],
		["tip_hi","TIP high","The pre-throttle pressure signal is pinned high.","Leave the throttle closed and compare TIP, BARO and MAP.","TIPSensor"],
		["tip_lo","TIP low","The pre-throttle pressure signal is pinned low.","Leave the throttle closed and compare TIP, BARO and MAP.","TIPSensor"],
		["tps_hi","TPS high","The throttle signal is pinned high. The cable still moves the plate.","Compare mechanical throttle position and TPS voltage.","ThrottlePlugs"],
		["tps_lo","TPS low","The throttle signal is shorted to ground.","Compare mechanical throttle position and TPS voltage.","ThrottlePlugs"],
		["iat_hi","IAT open","The charge temperature signal is pulled high.","Compare IAT signal voltage with the modeled charge temperature.","ChargeInsert"],
		["iat_lo","IAT short","The charge temperature signal is pulled low.","Compare IAT signal voltage with the modeled charge temperature.","ChargeInsert"],
		["ect_hi","ECT open","The coolant signal is pulled high. A fallback estimate and fan request take over.","Compare ECT voltage with coolant temperature and fan command.","Thermostat"],
		["ect_lo","ECT short","The coolant signal is pulled low. A fallback estimate and fan request take over.","Compare ECT voltage with coolant temperature and fan command.","Thermostat"],
		["knock_low","Knock circuit low","Knock voltage remains below the speed-dependent noise floor.","Compare knock signal and retained spark retard at idle and load.","KnockSensor"],
		["knock","Knock signal high","The knock sensor input is stuck near 5 volts.","Check signal at idle, then watch conservative spark timing under load.","KnockSensor"],
		["oil_wire","Oil signal low","The sender circuit is grounded, independent of actual oil pressure.","Compare oil switch signal with physical gallery pressure.","OilPressureSwitch"],
		["ckp","Crank signal lost","Crank edges disappear while the cam can still turn.","Crank and compare cam edges with CKP synchronization and ASD state.","CrankSensor"],
		["cmp","Cam signal lost","The PCM sees crank edges without a cam signal.","Compare crank revolutions with cam synchronization and ASD state.","CamSensor"],
		["fuel_relay","Pump relay open","The pump relay control circuit opens. Only trapped rail fuel remains.","Check key-on prime request, pump flow and residual pressure.","PowerCenter"],
		["generator","Field circuit open","Generator current stops and the battery carries the loads.","Compare running voltage and battery state with the fans on.","Alternator"],
	],
	[
		["front_low","O₂ 1/1 low","The upstream oxygen sensor signal is pulled below its NGC offset.","Compare the two O₂ traces and fuel loop mode while running.","UpstreamO2"],
		["front_high","O₂ 1/1 high","The upstream sensor signal is pulled high.","Warm the sensor and run for two minutes. Compare both O₂ traces.","UpstreamO2"],
		["rear_low","O₂ 1/2 low","The downstream oxygen sensor signal is pulled below its NGC offset.","Compare both signals. The upstream sensor can still control fuel.","DownstreamO2"],
		["rear_high","O₂ 1/2 high","The downstream sensor signal is pulled high.","Warm the sensor and run for two minutes. Compare both O₂ traces.","DownstreamO2"],
		["cat","Catalyst depleted","Reduced oxygen storage lets the rear sensor follow the front sensor.","Hold a warm cruise past 90 seconds. Three 20 s tests compare how often the two sensors switch.","DownstreamO2"],
		["purge_coil","Purge winding open","An open EVAP solenoid winding interrupts vapor flow.","Compare command and purge flow above 65 °C in closed loop after the starting delay.","PurgeValve"],
		["purge_open","Purge valve leaks","A jammed plunger leaves a path from the carbon bed to intake vacuum when duty is zero.","Observe purge flow and the trim response just after a warm start.","PurgeValve"],
		["restriction","Exhaust blocked","Back pressure downstream of the turbo rises with exhaust flow.","At high load compare turbine power, exhaust pressure and cylinder filling.","DownstreamO2"],
	],
]

const EXCLUSIVE := [
	["iac_open","iac_shut"],["knock","knock_low"],["gate_open","wastegate"],["thermostat_open","thermostat_shut"],
	["map_hi","map_lo"],["tip_hi","tip_lo"],["tps_hi","tps_lo"],["ect_hi","ect_lo"],
	["iat_hi","iat_lo"],["front_low","front_high"],["rear_low","rear_high"],
	["weak_pump","regulator"],["pcv_open","pcv_blocked"],["vacuum","hose_booster"],
]


static func lookup(id:String) -> Array:
	for system in CASES:
		for row in system:
			if row[0]==id: return row
	return []


static func select(active:Dictionary,id:String,enabled:bool) -> bool:
	if lookup(id).is_empty(): return false
	if enabled:
		for pair in EXCLUSIVE:
			if id in pair:
				for member in pair: active.erase(member)
		active[id]=true
	else: active.erase(id)
	return true
