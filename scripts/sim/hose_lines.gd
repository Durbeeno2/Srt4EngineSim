## Small pressure and vacuum hoses of the 2004 turbo engine and what happens
## when one comes off or is pinched. Connections are VIN S Fig. 27, 11-15.
## Solenoid ports follow the factory solenoid test, powertrain diagnostics
## pp. 116-118: port A (top) feeds port B (middle) at rest, port C (bottom)
## feeds port B while the coil is on. Symptoms are the chart on 11-3.
## Bores are estimates from the outside diameters.
extends RefCounted

enum { CHARGE, MANIFOLD, OTHER }
## id: [name, from, to, bore mm², what it carries, off, pinched]
const LINES := {
	"WastegateSupply":["Wastegate solenoid feed","Upper turbo port","Solenoid 2, top port",7.,CHARGE,
		"No pressure reaches the actuator. The gate stays shut and the boost climbs. The manual lists over 10 psi, even at part throttle.",
		"No pressure reaches the actuator. The gate stays shut and the boost climbs."],
	"WastegateSignal":["Wastegate actuator hose","Solenoid 2, middle port","Wastegate actuator",7.,OTHER,
		"No pressure reaches the actuator. The gate stays shut and the boost climbs. The manual lists over 10 psi, even at part throttle.",
		"No pressure reaches the actuator. The gate stays shut and the boost climbs."],
	"SurgeSupply":["Surge solenoid feed","Lower turbo port","Solenoid 3, top port",7.,CHARGE,
		"Nothing holds the surge valve shut. The manual lists 4 to 9 psi at full throttle.",
		"Nothing holds the surge valve shut. The manual lists 4 to 9 psi at full throttle."],
	"SurgeSignal":["Surge valve hose","Solenoid 3, middle port","Surge valve",7.,OTHER,
		"Nothing holds the surge valve shut and no vacuum opens it. The manual lists 4 to 9 psi at full throttle and a flutter on lifting off.",
		"The surge valve no longer gets vacuum. Boost is normal, but the turbo flutters on lifting off."],
	"SurgeReference":["Surge solenoid vacuum hose","Tee at the throttle body","Solenoid 3, bottom port",7.,MANIFOLD,
		"No vacuum pulls the surge valve open. It opens late, by pressure alone. The engine draws air through the hose.",
		"No vacuum pulls the surge valve open. It opens late, by pressure alone."],
	"TIPSupply":["TIP solenoid feed","Cold charge pipe","Solenoid 1, top port",7.,CHARGE,
		"The TIP sensor reads outside air even in boost.","The TIP sensor reads outside air even in boost."],
	"TIPSignal":["TIP sensor hose","Solenoid 1, middle port","TIP sensor",7.,OTHER,
		"The TIP sensor reads outside air even in boost.","The TIP sensor reads outside air even in boost."],
	"PurgeReference":["Purge vacuum hose, throttle side","Throttle body","Tee and check valve",24.,MANIFOLD,
		"A vacuum leak behind the throttle. The idle rises. Boost blows out of the hose.",
		"No manifold vacuum for the purge valve or the surge solenoid."],
	"PurgeTrunk":["Purge vacuum hose, valve side","Check valves","EVAP purge solenoid",24.,OTHER,
		"A vacuum leak through the check valve. The idle rises and no fuel vapor is drawn in.","No fuel vapor is drawn in."],
	"EjectorFeed":["Ejector feed","Lower turbo port","Purge ejector",24.,CHARGE,
		"Boost blows out of the hose. The surge solenoid shares this port and loses its feed.",
		"The ejector stops. The surge solenoid shares this port and loses its feed."],
	"EjectorReturn":["Ejector outlet","Purge ejector","Air box",13.,OTHER,
		"The ejector blows into the engine bay. The engine does not notice.","The ejector stops. No purge under boost."],
	"BoosterA":["Brake booster hose","Intake manifold","Vacuum tube",28.,MANIFOLD,
		"A vacuum leak at the manifold. The idle rises and the brake pedal gets hard.","The brake pedal gets hard after a few strokes."],
	"BoosterB":["Brake booster vacuum tube","Booster hose","Booster check valve",28.,MANIFOLD,
		"A vacuum leak at the manifold. The idle rises and the brake pedal gets hard.","The brake pedal gets hard after a few strokes."],
	"PCVHose":["PCV hose","PCV valve","Intake manifold",64.,MANIFOLD,
		"A vacuum leak at the manifold. The idle rises. Crankcase vapor goes into the engine bay.",
		"No vapor leaves through the PCV valve. It must go out through the vent hose."],
	"Breather":["Crankcase vent hose","Head cover","Intake pipe",95.,OTHER,
		"The crankcase breathes unfiltered air from the engine bay.","Blow-by can only leave through the PCV valve. Crankcase pressure builds under boost."],
}
## Workshop cases that put one hose in a known state.
const CASES := {"hose_gate":["WastegateSignal","off"],"hose_surge":["SurgeSignal","off"],"hose_tip":["TIPSignal","off"],"hose_booster":["BoosterA","off"]}
const GATE_START_PSI := 4.0  # actuator pressure that starts to lift the gate, fitted
const GATE_FULL_PSI := 7.5
const SPRING := Vector2(4.,9.) # psi that pushes the surge valve off its seat without a signal, 11-3


## Hoses out of order, from the 3D model and from the workshop cases.
static func state(own: Dictionary, faults: Dictionary) -> Dictionary:
	var out := own.duplicate()
	for id: String in CASES:
		if faults.has(id): out[CASES[id][0]] = CASES[id][1]
	return out


static func gate_lift(psi: float) -> float:
	return smoothstep(GATE_START_PSI,GATE_FULL_PSI,psi)


## Actuator pressure for a wanted lift, the inverse of gate_lift().
static func gate_need(lift: float) -> float:
	var y := clampf(lift,0.,1.)
	var x := .5-sin(asin(1.-2.*y)/3.)
	return lerpf(GATE_START_PSI,GATE_FULL_PSI,x)
