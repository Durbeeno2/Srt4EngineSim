## How the engine sits in the car. Every body-mounted part of the model is laid
## out level. In the car the engine leans back 10.3 degrees, so those parts are
## turned and moved here onto positions solved from four engine bay photos of
## stock cars. Three air box screws come out level within 1 mm with that angle.
## Radiator within 5 mm, battery, fuse box and coolant bottle within 10-15 mm.
extends RefCounted

const MM := MeshKit.MM
const LEAN := .179769
## Columns: along the crank, up and rearward in the car.
static var LEVEL := Basis(Vector3.RIGHT,-LEAN)
## Core support: radiator, fans, condenser.
static var FRONT := _seat(Basis(Vector3.BACK,-.0122)*LEVEL,Vector3(0,115,-454),Vector3(119.4,7.8,-398.3))
## Engine controller and its bracket, solved from PL 8E-12 Figs. 11 and 12: connector face
## 394 mm to the driver's side of the car's middle, 428 mm over the datum line. The plugs in
## 8W-91 Fig. 4 of the turbo car stand within 8 mm of that.
static var MODULE := Transform3D(LEVEL,Vector3(514.4,-10.7,-321.3))
## Battery tray and fuse box.
static var TRAY := Transform3D(LEVEL,LEVEL*Vector3(-92,14,157))
## Boost solenoids on the lid of the air box. Screws and cans are solved in three bay photos
## (2.7 mm). The bracket follows the lid down toward the front by about 4 degrees.
static var PACK := _seat(LEVEL*Basis(Vector3.RIGHT,-.0768),Vector3(460.1,406,-58.1),LEVEL*Vector3(460.1,406,-58.1))
## Firewall: purge valve.
static var WALL := Transform3D(LEVEL,LEVEL*Vector3(14,-43,-110))
## Coolant bottle, from its lid in three bay photos and the under-hood drawing.
static var BOTTLE := _seat(LEVEL,Vector3(-116,335,393),Vector3(-112,319,358))
## Evaporator behind the dash panel. Its valve passes below the coolant bottle, the height is estimated.
static var EVAP := Transform3D(LEVEL,LEVEL*Vector3(14,-96,-110))
## The heater core's pipes come through the dash panel just inboard of the brake booster
## and above its centre (PL 24 Figs. 9 and 19). Within about 40 mm.
static var HEATER := Transform3D(LEVEL,LEVEL*Vector3(188,50,-20))
## Clutch fluid reservoir: its cap is triangulated in three bay photos, within 6 mm.
static var POT := Transform3D(LEVEL,LEVEL*Vector3(-139.6,92.9,-164.6))


static func _seat(turn:Basis,from:Vector3,to:Vector3) -> Transform3D:
	return Transform3D(turn,to-turn*from)


static func groups() -> Array:
	return [
		[Transform3D(LEVEL,Vector3.ZERO),["airbox/Airbox*","airbox/AirFilter*","airbox/AirTemp*","solenoids/TIPSensor","solenoids/TIPBracket","solenoids/TIPPlug*",
			"solenoids/TIPContacts","solenoids/TIPClips","solenoids/TIPBoots"]],
		[FRONT,["radiator/Radiator*","ac_cores/ACCondenser*"]],
		[MODULE,["wiring/PCM*"]],
		[preload("res://scripts/parts/charge_cooler.gd").frame(),["intercooler/Intercooler*"]],
		[TRAY,["wiring/Battery","wiring/BatteryCaps","wiring/BatteryPositiveCover","wiring/BatteryTerminals","wiring/BatteryCableEyes",
			"wiring/PowerDistribution*","wiring/BodyGroundEye"]],
		[PACK,["solenoids/WastegateSolenoid*","solenoids/SurgeSolenoid*","solenoids/TIPSolenoid*","solenoids/Solenoid*"]],
		[BOTTLE,["recovery/RecoveryBottle","recovery/RecoveryScrews","recovery/RecoveryShield","recovery/RecoveryCap*"]],
		[EVAP,["ac_cores/ACEvaporator*","ac_cores/ACExpansionValve","ac_cores/ACLow*","ac_cores/ACDrainElbow"]],
		[WALL,["solenoids/PurgeValve","solenoids/PurgeBracket",
			"solenoids/PurgeContacts","solenoids/PurgePlug","solenoids/PurgeLock","solenoids/PurgeBoots","solenoids/PurgeService*"]],
		[HEATER,["heater/HeaterCore*"]],
		[POT,["transmission/ClutchMasterReservoir","transmission/ClutchMasterCap","transmission/ClutchMasterBracket","transmission/ClutchMasterScrews"]],
	]


## Placement of one named part, in mm. Identity for parts bolted to the engine.
static func frame_of(id:String) -> Transform3D:
	for entry in groups():
		for pattern:String in entry[1]:
			if id.match(pattern.get_slice("/",1)): return entry[0]
	return Transform3D.IDENTITY


## Moves the finished meshes, not the nodes, so that every exploded view and
## every service pose keeps working from the same rest position.
static func settle(home:Dictionary) -> void:
	for entry in groups():
		var xf := Transform3D(entry[0].basis,entry[0].origin*MM)
		for pattern:String in entry[1]:
			var at := pattern.split("/")
			if not home.has(StringName(at[0])): continue
			for child in home[StringName(at[0])].get_children():
				if String(child.name).match(at[1]): _move(child,xf)


static func _move(node:Node3D,xf:Transform3D) -> void:
	if node is MeshInstance3D and node.mesh:
		# A part with a place of its own keeps it. The rest is modelled in engine coordinates.
		if node.transform.is_equal_approx(Transform3D.IDENTITY): node.mesh = moved(node.mesh,xf)
		else: node.transform = xf*node.transform
	elif node is Node3D and not node.transform.is_equal_approx(Transform3D.IDENTITY):
		node.transform = xf*node.transform
		return
	for child in node.get_children():
		if child is Node3D and node.transform.is_equal_approx(Transform3D.IDENTITY): _move(child,xf)


static func moved(mesh:Mesh,xf:Transform3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	if mesh is ArrayMesh:
		out.blend_shape_mode = mesh.blend_shape_mode
		for i in mesh.get_blend_shape_count(): out.add_blend_shape(mesh.get_blend_shape_name(i))
	for s in mesh.get_surface_count():
		var shapes := []
		for pose in mesh.surface_get_blend_shape_arrays(s): shapes.append(_arrays(pose,xf))
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s),_arrays(mesh.surface_get_arrays(s),xf),shapes)
	for tag in mesh.get_meta_list(): out.set_meta(tag,mesh.get_meta(tag))
	return out


static func _arrays(data:Array,xf:Transform3D) -> Array:
	var turn := Transform3D(xf.basis,Vector3.ZERO)
	data[Mesh.ARRAY_VERTEX] = xf*PackedVector3Array(data[Mesh.ARRAY_VERTEX])
	if data[Mesh.ARRAY_NORMAL]: data[Mesh.ARRAY_NORMAL] = turn*PackedVector3Array(data[Mesh.ARRAY_NORMAL])
	if data[Mesh.ARRAY_TANGENT]:
		var t:PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
		for i in range(0,t.size(),4):
			var v := xf.basis*Vector3(t[i],t[i+1],t[i+2])
			t[i] = v.x; t[i+1] = v.y; t[i+2] = v.z
		data[Mesh.ARRAY_TANGENT] = t
	return data
