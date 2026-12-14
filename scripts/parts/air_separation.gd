## Additional travel within assemblies, after the parent group pulls clear.
## Distances are display offsets in metres in the unmirrored engine frame.
## Keep bonded pieces, rotating pulley trains and hose ends together.
extends RefCounted

const PULL := {
	&"InletHose": Vector3(-.095,0,0),
	&"InletClamp": Vector3(-.095,0,0),
	&"EngineMountLowerBracket": Vector3(0,-.038,0),
	&"EngineMountSupportBolts": Vector3(0,-.030,0),
	&"EngineMountBolts": Vector3(-.108,0,0),
	&"EngineMountUpperSleeves": Vector3(-.012,0,0),
	&"EngineMountUpperBolts": Vector3(-.016,0,0),
	&"EngineMountLowerSleeves": Vector3(-.012,0,0),
	&"EngineMountLowerBolts": Vector3(-.016,0,0),
	&"CoilPack": Vector3(0,.055,0),
	&"CoilTerminals": Vector3(0,.055,0),
	&"CoilSleeves": Vector3(0,.055,0),
	&"PlugBoots": Vector3(0,.203,0),
	&"PlugWires": Vector3(0,.203,0),
	&"CoverFasteners": Vector3(0,.067,0),
	&"SolenoidPlugs": Vector3(-.052,0,0),
	&"SolenoidLoom": Vector3(-.052,0,0),
	&"SolenoidLocks": Vector3(-.052,.022,0),
	&"SolenoidBracket": Vector3(.043,0,0),
	&"SolenoidScrews": Vector3(.043,0,0),
	&"AirFilterSeal": Vector3(0,.023,0),
	&"SurgeValveBolts": Vector3(0,-.0324,-.0432),
	&"O2Housing": Vector3(0,-.064,0),
	&"Downpipe": Vector3(0,-.164,0),
	&"ExhaustJointHardware": Vector3(.118,-.065,0),
	&"GeneratorBracket": Vector3(0,0,.185),
	&"GeneratorBolts": Vector3(0,0,.336),
	&"CompressorFeet": Vector3(0,-.180,0),
	# The line studs, switch terminals and pulley fasteners stay seated on the compressor.
	&"PowerSteeringReservoir": Vector3(0,.078,0),
	&"PowerSteeringCap": Vector3(0,.078,0),
	&"PowerSteeringCapBadge": Vector3(0,.078,0)
}


static func handles(child:Node3D) -> bool:
	return PULL.has(child.name)


## The valve, its under-box feed and the vacuum bank travel together.
## Lift the assembly while the bellhousing crosses the valve's X plane.
static func lift(t:float) -> Vector3:
	return Vector3.UP*.337*smoothstep(.018,.21,t)*(1.0-smoothstep(.83,.95,t))


static func adjust(child:Node3D,shift:Vector3,t:float) -> Vector3:
	# Pull the bushings through their seats before the final wide view.
	# Mount travel supplied by the individual builders is linear.
	if child.get_parent().name in [&"engine_mount",&"trans_mount"] and t>0:
		shift *= minf(1.0,t/.62)/t
	if not handles(child): return shift
	var offset:Vector3=PULL[child.name]
	match child.name:
		&"InletHose",&"InletClamp":
			return shift+offset*smoothstep(.045,.18,t)+Vector3.UP*.21*t
		&"EngineMountLowerBracket":
			return shift+offset*smoothstep(.04,.19,t)*(1.0-smoothstep(.72,.91,t))
		&"EngineMountSupportBolts":
			return shift+offset*smoothstep(.01,.08,t)*(1.0-smoothstep(.56,.74,t))
		&"EngineMountBolts",&"EngineMountUpperBolts",&"EngineMountLowerBolts":
			return shift+offset*smoothstep(0,.38,t)
		&"SolenoidBracket",&"SolenoidScrews":
			return shift+offset*smoothstep(.24,.53,t)+Vector3.UP*.051*smoothstep(.01,.18,t)
		&"CoverFasteners",&"CoilPack",&"CoilTerminals",&"CoilSleeves",&"PlugBoots",&"PlugWires":
			return shift+offset*smoothstep(.02,.52,t)
	return shift+offset*smoothstep(.22,.64,t)
