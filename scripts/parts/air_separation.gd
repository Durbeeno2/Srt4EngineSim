## Additional travel within assemblies, after the parent group pulls clear.
## Distances are display offsets in metres in the unmirrored engine frame.
## Keep bonded pieces, rotating pulley trains and hose ends together.
extends RefCounted

const AirCleaner = preload("res://scripts/parts/air_cleaner.gd")

const PULL := {
	&"CompressorCuff": Vector3.ZERO,
	&"CompressorCuffClamp": Vector3.ZERO,
	&"Couplers": Vector3.ZERO,
	&"HotHoseCover": Vector3.ZERO,
	&"HotElbowClamps": Vector3.ZERO,
	&"InletHose": Vector3(-.095,0,0),
	&"InletPipe": Vector3(-.095,0,0),
	&"InletElbow": Vector3(-.095,0,0),
	&"AirFilter": Vector3.ZERO,
	&"AirFilterSeal": Vector3.ZERO,
	&"AirFilterScreen": Vector3.ZERO,
	&"AirboxElbow": Vector3.ZERO,
	&"AirboxElbowScrews": Vector3.ZERO,
	&"InletClamp": Vector3(-.095,0,0),
	&"EngineMountLowerBracket": Vector3(0,-.038,0),
	&"EngineMountLowerSideBolts": Vector3(0,-.030,0),
	&"EngineMountUpperPadBolts": Vector3.ZERO,
	&"EngineMountBolts": Vector3(-.108,0,0),
	&"EngineMountUpperSleeves": Vector3(-.012,0,0),
	&"EngineMountUpperBolts": Vector3(.012,0,0),
	&"EngineMountUpperCoreBolt": Vector3(-.016,0,0),
	&"EngineMountLowerSleeves": Vector3(-.012,0,0),
	&"EngineMountLowerBolts": Vector3(-.016,0,0),
	&"CoilPack": Vector3(0,.055,0),
	&"CoilTerminals": Vector3(0,.055,0),
	&"CoilSleeves": Vector3(0,.055,0),
	&"PlugBoots": Vector3(0,.203,0),
	&"PlugWires": Vector3(0,.203,0),
	&"CoverFasteners": Vector3(0,.067,0),
	&"SolenoidPlugs": Vector3(-.052,0,0),
	&"SolenoidLocks": Vector3(-.052,.022,0),
	&"SolenoidBracket": Vector3(.043,0,0),
	&"SolenoidScrews": Vector3(.043,0,0),
	&"ExhaustJointHardware": Vector3(0,0,.0202),
	# The pivot bracket drops off its two bolts, the adjusting bracket and
	# the shield lift away from the housing.
	&"GeneratorBracket": Vector3(0,-.135,.012),
	&"GeneratorAdjuster": Vector3(0,.085,.075),
	&"GeneratorShield": Vector3(0,.045,.155),
	&"GeneratorShieldScrews": Vector3(0,.105,.155),
	&"GeneratorBolts": Vector3(0,0,.336),
	# The line studs, switch terminals and pulley fasteners stay seated on the compressor.
	&"PowerSteeringReservoir": Vector3(0,.078,0),
	&"PowerSteeringCap": Vector3(0,.078,0),
	&"PowerSteeringCapBadge": Vector3(0,.078,0)
}


static func handles(child:Node3D) -> bool:
	return PULL.has(child.name)


## PL 9-156..158. The full nose must clear the sprocket bore before
## the crank moves down. Both halves of the drive use the same early
## pull, then the damper and belts continue out past the screws.
static func register(t:float) -> float:
	return .066*(smoothstep(0,.0006,t)-t)


## PL 24-42 Fig. 6. The four compressor feet disengage on the Z axis.
## First move the compressor, jumper and support clear of the girdle.
## Keep the foot screws on their axes until the water pump has passed.
static func compressor(t:float) -> Vector3:
	return Vector3.FORWARD*.022*smoothstep(.017,.039,t)*(1.-smoothstep(.28,.48,t))


## Flex only the spans outside the timing covers. Leave both couplings
## in their service frames. Normals follow the inverse transpose.
static func over_guard(mesh:ArrayMesh,cuff_start:=.239) -> ArrayMesh:
	var home:=mesh.surface_get_arrays(0)
	var pose:=home.duplicate()
	var verts:PackedVector3Array=home[Mesh.ARRAY_VERTEX].duplicate()
	var normals:PackedVector3Array=home[Mesh.ARRAY_NORMAL].duplicate()
	var reach:=.315-cuff_start
	for i in verts.size():
		var p:=verts[i]
		var a:=clampf((-p.x-cuff_start)/reach,0.,1.)
		var b:=clampf((p.z-.18)/.115,0.,1.)
		var fa:=smoothstep(0,1,a)
		var fb:=1-smoothstep(0,1,b)
		var dx:=.067*(6*a*(1-a)/reach)*fb
		var dz:=.067*(6*b*(1-b)/.115)*fa
		verts[i].x-=.067*fa*fb
		normals[i]=(normals[i]-Vector3(dx,0,dz)*normals[i].x/(1+dx)).normalized()
	pose[Mesh.ARRAY_VERTEX]=verts
	pose[Mesh.ARRAY_NORMAL]=normals
	pose[Mesh.ARRAY_INDEX]=null
	var result:=ArrayMesh.new()
	result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	result.add_blend_shape("OverGuard")
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,home,[pose])
	return result


# First uncouple the hose from the compressor spigot along X. The left
# fender branch clears the filter bucket before the longer vertical pull.
static func _uncouple(t:float) -> float:
	return .017*smoothstep(.001,.011,t)*(1.0-smoothstep(.026,.075,t))


static func wiring_offset(id:StringName,t:float) -> Vector3:
	match id:
		&"EngineHarness",&"TIPLeads",&"InjectorLeads",&"OxygenLeads":
			# Clear the rolled rear edge of the injector cover on withdrawal.
			var setback := .0015*smoothstep(.009,.026,t)*(1.0-smoothstep(.032,.060,t))
			return Vector3(_uncouple(t)+.056*smoothstep(0,.065,t)*(1.0-smoothstep(.13,.22,t)),0,setback)
		&"TransmissionHarness":
			# Out past the arm of the left mount first, then below its cage.
			return Vector3(.045*smoothstep(0,.05,t),-.18*t,0)
		&"BatteryFeeds",&"BatteryGroundAndGenerator",&"BatteryCableEyes":
			# Pull the disconnected leads outboard of the duct while the
			# battery itself rises above the transmission mount.
			return Vector3(.045*smoothstep(.016,.035,t)*(1.0-smoothstep(.045,.08,t)),
				-.060*smoothstep(0,.028,t)*(1.0-smoothstep(.35,.6,t)),0)
	return Vector3.ZERO


## The valve, its under-box feed and the vacuum bank travel together.
## Lift the assembly while the bellhousing crosses the valve's X plane.
static func lift(t:float) -> Vector3:
	return Vector3(_uncouple(t),.337*smoothstep(.018,.21,t)*(1.0-smoothstep(.83,.95,t)),0)


static func adjust(child:Node3D,shift:Vector3,t:float) -> Vector3:
	# Pull the bushings through their seats before the final wide view.
	# Mount travel supplied by the individual builders is linear.
	if child.get_parent().name in [&"engine_mount",&"trans_mount"] and t>0:
		shift *= minf(1.0,t/.62)/t
	if child.get_parent().name==&"engine_mount" and child.name.begins_with("EngineMountUpper") \
			and child.name!=&"EngineMountUpperPadBolts":
		# Pull the strut eye off the pedestal before lifting its sleeve.
		# The vertical tower bolt and inner sleeve leave along +Y.
		var link_y:=.102*minf(1.0,t/.62)
		shift.y-=(link_y+child.get_parent().position.y)*(1.0-smoothstep(.10,.31,t))
		shift.x-=register(t)+.004*(smoothstep(0,.002,t)-t)
	if child.name in [&"EngineMountSupportBolts",&"EngineMountPedestal",&"EngineMountFlange",
			&"EngineMountRailBolts",&"EngineMountCan",&"EngineMountSnubber",&"EngineMountSleeve",
			&"EngineMountBolts",&"EngineMountUpperPadBolts"]:
		# Stay concentric with the timing holes until the sleeves are clear.
		shift.y-=child.get_parent().position.y*(1.0-smoothstep(.57,.86,t))
		# Clear the timing carrier at the same time as the crank register.
		shift.x-=register(t)+.004*(smoothstep(0,.002,t)-t)
	if not handles(child): return shift
	var offset:Vector3=PULL[child.name]
	match child.name:
		&"ExhaustJointHardware":
			# Disengage 19 mm of thread while following the rising head.
			# The #4 shoulder limits axial travel. Leave the screws guided
			# by the manifold ears rather than drawing through the runner.
			var track := .160*t*(1.-smoothstep(.005,.008,t))
			return shift+Vector3.UP*track+offset*smoothstep(0,.005,t)
		&"Couplers",&"HotHoseCover",&"HotElbowClamps":
			# Disconnect the elbow from the cooler neck before the two
			# mounting tabs slide down. The opposite socket stays on the pipe.
			var shift_end := smoothstep(0,.001,t)*(1-smoothstep(.022,.050,t))
			(child as MeshInstance3D).set_blend_shape_value(0,shift_end)
			return (child.get_parent().get_node("ChargePipes") as Node3D).position
		&"CompressorCuff",&"CompressorCuffClamp":
			# PL 11-10 Fig. 15. The pipe drops on its studs, while the top
			# of the flexible cuff pulls along the inclined compressor outlet.
			var group := child.get_parent() as Node3D
			var pipe := group.get_node("ChargePipes") as Node3D
			var scroll := group.get_node("../turbo") as Node3D
			var delta := group.position+pipe.position-scroll.position
			var along := delta.dot(TurboParts.COMPRESSOR_OUTLET_AXIS)
			var disengage := smoothstep(InductionParts.Hoses.CUFF_OVERLAP*.001,.026,along)
			var flex := clampf(-delta.dot(InductionParts.Hoses.CUFF_SIDE)*(1-disengage),0,InductionParts.Hoses.CUFF_FLEX)
			if child.name==&"CompressorCuffClamp":
				return pipe.position+InductionParts.Hoses.CUFF_SIDE*flex
			(child as MeshInstance3D).set_blend_shape_value(0,flex/InductionParts.Hoses.CUFF_FLEX)
			return pipe.position
		&"AirFilter",&"AirFilterSeal",&"AirFilterScreen",&"AirboxElbow",&"AirboxElbowScrews":
			return shift+AirCleaner.travel(child.name,t)
		&"InletHose",&"InletPipe",&"InletElbow",&"InletClamp":
			return shift+offset*smoothstep(.045,.18,t)+Vector3.UP*.21*t
		&"EngineMountLowerBracket":
			return shift+offset*smoothstep(.04,.19,t)*(1.0-smoothstep(.72,.91,t))
		&"EngineMountUpperPadBolts":
			# Lift along the pedestal seats before fanning the hardware out.
			shift.x-=.044*minf(t/.62,1)*(1.0-smoothstep(.35,.61,t))
			shift.y+=.032*smoothstep(0,.10,t)*(1.0-smoothstep(.36,.62,t))
			return shift
		&"EngineMountLowerSideBolts":
			return shift+offset*smoothstep(.01,.08,t)*(1.0-smoothstep(.56,.74,t))
		&"EngineMountBolts",&"EngineMountUpperBolts",&"EngineMountUpperCoreBolt",&"EngineMountLowerBolts":
			return shift+offset*smoothstep(0,.38,t)
		&"SolenoidBracket",&"SolenoidScrews":
			return shift+offset*smoothstep(.24,.53,t)+Vector3.UP*.051*smoothstep(.01,.18,t)
		&"CoverFasteners",&"CoilPack",&"CoilTerminals",&"CoilSleeves",&"PlugBoots",&"PlugWires":
			return shift+offset*smoothstep(.02,.52,t)
	return shift+offset*smoothstep(.22,.64,t)
