## PL/SRT-4 3-3 Fig. 2 and 3-21 Figs. 1–2. The left tripod enters the
## differential directly. The right one fits over the intermediate shaft.
## Straight ahead at nominal ride height. Suspension travel is not simulated.
extends RefCounted
const Drive = preload("res://scripts/sim/t850_drive.gd")
const S = preload("res://scripts/engine_specs.gd")

var _left: Array[MeshInstance3D] = []
var _right: Array[MeshInstance3D] = []
var _cage: Array[MeshInstance3D] = []
var _cage_rate := 0.0

func bind(parent:Node3D) -> void:
	for mi in parent.get_children():
		if not mi.has_meta("axle_side"): continue
		# Each builder puts its local X axis on the differential centreline.
		if mi.get_meta("axle_rate",1.0)!=1.0:
			_cage_rate = mi.get_meta("axle_rate")
			_cage.append(mi)
		elif mi.get_meta("axle_side")=="left":
			_left.append(mi)
		else:
			_right.append(mi)

func pose(d:Drive) -> void:
	# Same unwrapped phases as the Quaife side gears. Disengaging the
	# clutch does not stop a coasting car's wheels. Keep translation intact
	# so the same shaft turns about its own centre in the separated view.
	var left := Basis(Vector3.RIGHT,S.TURN*fposmod(d.carrier_angle+d.split_angle,TAU))
	var right := Basis(Vector3.RIGHT,S.TURN*fposmod(d.carrier_angle-d.split_angle,TAU))
	var cage := Basis(Vector3.RIGHT,S.TURN*fposmod((d.carrier_angle-d.split_angle)*_cage_rate,TAU))
	for mi in _left: mi.basis=left
	for mi in _right: mi.basis=right
	for mi in _cage: mi.basis=cage

## Release splines and seals on-axis before spreading the differential.
## The driver halfshaft must outrun the receding transaxle. On the other
## side the CV slides off the extension before the bearing leaves its seat.
static func offset(id:StringName,travel:Vector3,t:float) -> Vector3:
	if id.begins_with("LeftAxle"):
		# Clear the stub from the seal, then pass behind the moving gear stack.
		return travel*t+Vector3.RIGHT*.155*(smoothstep(0,.03,t)-t)+Vector3.BACK*.195*smoothstep(.035,.36,t)
	if id.begins_with("RightAxle"):
		return travel*t+Vector3.LEFT*.235*(smoothstep(0,.025,t)-t)
	if id.begins_with("CarrierSupport"):
		return travel*smoothstep(.18,.62,t)
	return Vector3.LEFT*.143*smoothstep(0,.03,t)+travel*smoothstep(.04,1,t)

## Conservative swept AABB for a part rotating about X. Stops the
## framing from following the tripod lobes and reserves room for the clips.
static func envelope(mi:MeshInstance3D) -> AABB:
	var box := mi.get_aabb()
	var r := Vector2(maxf(absf(box.position.y),absf(box.end.y)),
			maxf(absf(box.position.z),absf(box.end.z))).length()
	var local := AABB(Vector3(box.position.x,-r,-r),Vector3(box.size.x,2*r,2*r))
	return Transform3D(mi.get_parent().global_basis,mi.global_position)*local
