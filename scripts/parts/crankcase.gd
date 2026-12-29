## Cylinder block and bedplate. The cast shapes follow measurements of a real
## SRT-4 block. Machined faces, bores and threads are exact cuts at the
## measured stations. Water jacket and oil galleries inside are estimates.
extends RefCounted

const MM := MeshKit.MM
const Screw = preload("res://scripts/parts/flange_bolt.gd")
const BLOCK := preload("res://assets/block.res")
const BEDPLATE := preload("res://assets/bedplate.res")
const TIMING := -208.86           # machined front face
const BELL := 208.4               # machined rear face
const SEAT := -47.4               # main and outer screw lands
const MAIN_X := [-191.95,-95.95,.1,96.05,192.2]
const MAIN_Z := 42.0
const OUTER := [Vector2(-184,-104.8),Vector2(-95.95,-104.8),Vector2(.25,-105.1),Vector2(95.8,-96.4),Vector2(195.95,-95.9),
	Vector2(-166.4,122.8),Vector2(-82.2,104.7),Vector2(13.95,104.7),Vector2(95.9,104.75),Vector2(195.85,95.8)]
const HEAD_BOLT_Z := 50.0
## Water jacket plugs 6034804AB, 35.00 mm over a 1.37 mm wall.
const CORE := [Vector3(-144.4,140,-84.2),Vector3(144,140,-83.8),Vector3(-48,140,78.0),Vector3(144,140,72.9)]
## Oil jet and its screw beside each bore, from the cylinder axis.
const JET := Vector3(22.2,78.3,58.3)
const JET_SCREW := Vector3(28.8,78.3,44.4)
const JET_TIP := Vector3(20.6,93.4,25.2)
## Hollow locating pins: deck, bell housing and bedplate joint.
const DECK_PINS := [Vector2(-192,50),Vector2(192.3,-50)]
const BELL_PINS := [Vector2(-36.1,167.65),Vector2(40.4,-163.75)]   # (-Y,Z)
const JOINT_PINS := [Vector2(-166.4,122.8),Vector2(195.95,-95.9)]


static func fasteners() -> ArrayMesh:
	var parts := []
	var outer := Screw.make(8,1.25,70,6.7,7.8)
	for p in OUTER:
		parts.append(Screw.place(outer,Vector3(p.x,SEAT,p.y),Vector3.DOWN))
	# The thread length is not given. The shank stops just under the joint.
	var main := MeshKit.merge([
		[MeshKit.lathe(RotatingParts._cyl_profile(8.65,6.4),6,false),Transform3D(Basis(),Vector3.DOWN*5.6*MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,-2.4),Vector2(9.3,-2.4),Vector2(9.5,-2.1),
			Vector2(9.5,0),Vector2(5.5,0),Vector2(5.5,-SEAT-.3),Vector2(0,-SEAT-.3)]),28,false)]])
	for x in MAIN_X:
		for side in [-1,1]:
			parts.append(Screw.place(main,Vector3(x,SEAT,side*MAIN_Z),Vector3.DOWN))
	return MeshKit.merge(parts)


static func _pin(outer: float, inner: float, a: float, b: float) -> ArrayMesh:
	return MeshKit.lathe(PackedVector2Array([Vector2(inner,a),Vector2(outer-.5,a),Vector2(outer,a+.6),Vector2(outer,b-.9),
		Vector2(outer-.6,b),Vector2(inner,b),Vector2(inner,a)]),36)


static func dowels() -> ArrayMesh:
	var deck := _pin(7.45,5.75,-6.4,6.35)
	var bell := _pin(7.95,6.37,-6.2,6.25)
	var joint := _pin(5.95,4.5,-6,6)
	var parts := []
	for p in DECK_PINS:
		parts.append([deck,Transform3D(Basis(),Vector3(p.x,BlockHead.S.DECK_HEIGHT,p.y)*MM)])
	for p in BELL_PINS:
		parts.append([bell,Transform3D(RotatingParts.y_to_x(),Vector3(BELL,-p.x,p.y)*MM)])
	for p in JOINT_PINS:
		parts.append([joint,Transform3D(Basis(),Vector3(p.x,0,p.y)*MM)])
	return MeshKit.merge(parts)


static func core_plugs() -> ArrayMesh:
	var cup := MeshKit.lathe(PackedVector2Array([Vector2(0,-13.37),Vector2(15,-13.37),Vector2(16.6,-12.8),Vector2(17.45,-11),
		Vector2(17.45,-5.3),Vector2(17.2,-5),Vector2(16.5,-5),Vector2(16.13,-5.2),Vector2(16.13,-10.2),
		Vector2(15.7,-11.4),Vector2(14.4,-12),Vector2(0,-12)]),64)
	var parts := []
	for p in CORE:
		parts.append([cup,Transform3D(Basis(Vector3.RIGHT,signf(p.z)*PI/2),p*MM)])
	return MeshKit.merge(parts)


## Piston oil jet 4694659AC, measured in place on a block. The tube swings
## over the edge of the bore and ends inside the skirt. O-ring and stub
## follow PL/SRT-4 Fig. 117. Screw length is not listed.
static func jet() -> ArrayMesh:
	var parts := []
	var body := PackedVector2Array([Vector2(0,-9.3),Vector2(3.4,-9.3),Vector2(3.8,-10.9),Vector2(4.9,-10.9),Vector2(6,-9.6),
		Vector2(6,-1.6),Vector2(3.9,-1.6),Vector2(3.9,2.2),Vector2(3.35,2.5),Vector2(3.35,4.3),Vector2(3.9,4.6),Vector2(3.9,7.8),
		Vector2(3.4,8.3),Vector2(1.6,8.3),Vector2(1.6,5),Vector2(0,5)])
	parts.append([MeshKit.lathe(body,32),Transform3D(Basis(),JET*MM)])
	var a := Vector2(JET.x,-JET.z)
	var b := Vector2(JET_SCREW.x,-JET_SCREW.z)
	var cloud := MeshKit.circle(6.2,a,32)
	cloud.append_array(MeshKit.circle(5.6,b,32))
	var rim := Geometry2D.convex_hull(cloud)
	rim.resize(rim.size()-1)
	var down := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
	parts.append([BlockHead._drilled(rim,[MeshKit.circle(5.9,a,32),MeshKit.circle(3.25,b,24)],1.6),
		Transform3D(down,Vector3.UP*(JET.y-.8)*MM)])
	var tube := PackedVector3Array([Vector3(21.5,73.45,53.2),Vector3(21.2,74.4,45),Vector3(21.2,75.5,38.4)])
	MeshKit.append_bend(tube,Vector3(21.2,76.6,34.2),Vector3(21.1,81,27.2),Vector3(20.9,87.2,25.9))
	tube.append(JET_TIP-Vector3.UP*2.6)
	parts.append([MeshKit.tube(tube,2.15,18,false)])
	var mouth := PackedVector2Array([Vector2(2.15,-3),Vector2(2.15,-2.4),Vector2(1.75,-1.6),Vector2(1.75,-.2),Vector2(1.55,0),
		Vector2(.8,0),Vector2(.8,-3)])
	parts.append([MeshKit.lathe(mouth,24),Transform3D(Basis(),JET_TIP*MM)])
	return MeshKit.merge(parts)


## Socket head screw 6507682AA, one per jet. The catalog gives no size, the length is an estimate.
static func jet_screw() -> ArrayMesh:
	var socket := MeshKit.circle(2.35,Vector2.ZERO,6)
	var screw := MeshKit.merge([
		[BlockHead._drilled(MeshKit.circle(4.0,Vector2.ZERO,30),[socket],2.3),Transform3D(BlockHead.FLAT,Vector3.DOWN*2.55*MM)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,-1.4),Vector2(4,-1.4),Vector2(4.97,-.9),Vector2(4.97,0),Vector2(2.9,0),
			Vector2(2.9,10),Vector2(0,10)]),30)]])
	return MeshKit.merge([Screw.place(screw,JET_SCREW+Vector3.DOWN*1.6,Vector3.DOWN)])


static func jet_seal() -> ArrayMesh:
	var ring := MeshKit.circle(.75,Vector2(3.95,3.4),12)
	ring.append(ring[0])
	return MeshKit.merge([[MeshKit.lathe(ring,28),Transform3D(Basis(),JET*MM)]])
