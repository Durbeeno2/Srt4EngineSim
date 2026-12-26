## PL 14-30/31, Figs 14, 17, 19 and 2003 SRT-4 CMP service Figs 4-6.
## Built in mm, before the Factory reflection. See SRT4-Engine-Audit for
## photo-derived dimensions, index assumptions and clearance measurements.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const CKP := Vector3(179,19,-119) # matches the socket in cast_jackets.py
const CKP_LUG := Vector3(0,23,0)
const CMP_X := BlockHead.CMP_X
const CMP_SPAN := BlockHead.CMP_SPAN
const CMP_DROP := BlockHead.CMP_DROP


static func _turned(profile: Array, p: Vector3, axis: Vector3, n := 36) -> Array:
	return [K.lathe(PackedVector2Array(profile),n),Transform3D(Basis(Quaternion(Vector3.UP,axis)),p*K.MM)]


## Local Z is the harness insertion end. Both connectors retain an open
## keyed cavity with three recessed flat terminals, rails and locking ramp.
static func _plug(shell: Array, pins: Array, o: Vector3, b: Basis) -> void:
	var outline := K.rounded_rect(23,14,4.6)
	var opening := K.rounded_rect(19.6,10.6,2.9)
	shell.append(K.plate(outline,5,Transform3D(b,o-b.z*2.5)))
	shell.append([K.frame_plate(outline,opening,15),Transform3D(b,(o+b.z*7.5)*K.MM)])
	shell.append([K.frame_plate(K.rounded_rect(24,15,5.1),outline,1.5),
		Transform3D(b,(o+b.z*13.8)*K.MM)])
	for i in [-1,1]:
		shell.append([K.box(Vector3(1.6,2,12)),Transform3D(b,(o+b*Vector3(i*5.9,7.8,5))*K.MM)])
	shell.append([K.box(Vector3(7.2,2.7,4.6)),Transform3D(b,(o+b*Vector3(0,8.1,4))*K.MM)])
	for i in [-1,0,1]:
		pins.append([K.box(Vector3(1.6,.68,10)),Transform3D(b,(o+b*Vector3(i*5,0,5))*K.MM)])


## Modern Performance Mopar CKP photos 4682/4683. Forward face below
## starter, single bushed lug above the stepped probe, socket toward #1.
static func crank_sensor() -> Dictionary:
	var normal := Vector3.FORWARD
	var lug := CKP+CKP_LUG
	var shell := [_turned([Vector2(0,-64.1),Vector2(4.6,-64.1),Vector2(5.2,-63.4),
		Vector2(5.2,-12.5),Vector2(9,-10.5),Vector2(9.2,-8),Vector2(7.8,-7.7),
		Vector2(7.8,-4.8),Vector2(9.3,-4.6),Vector2(9.3,0),Vector2(12,0),
		Vector2(12,3.5),Vector2(11,4),Vector2(11,16),Vector2(9,18),Vector2(0,18)],CKP,normal)]
	var flange := K.circle(12,Vector2.ZERO,20,PI,TAU)
	flange.append_array(K.circle(9,Vector2(0,23),16,0,PI))
	shell.append([BlockHead._drilled(flange,[K.circle(9.4),K.circle(5.5,Vector2(0,23))],3.9),
		Transform3D(Basis(),(CKP+normal*1.95)*K.MM)])
	for s in [-1,1]:
		shell.append([K.tube(PackedVector3Array([CKP+Vector3(7*s,6,-9),
			CKP+Vector3(6*s,18,-4)]),1.35,10)])
	var metal := [_turned([Vector2(3.55,0),Vector2(5.45,0),Vector2(5.45,4.2),
		Vector2(3.55,4.2),Vector2(3.55,0)],lug,normal)]
	BlockHead._water_bolt(metal,lug+normal*4.2,normal,3.5,15)
	var ring := K.circle(1.03,Vector2(8.56,-6.22),14)
	ring.append(ring[0])
	var pins := []
	_plug(shell,pins,CKP+Vector3(-8,0,-12),Basis(Vector3.UP,Vector3.FORWARD,Vector3.LEFT))
	return {"CrankSensor":K.merge(shell),"CrankSensorBolt":K.merge(metal),
		"CrankSensorSeal":K.merge([_turned(ring,CKP,normal)]),"CrankSensorPins":K.merge(pins)}


## PL 9-130, Fig. 59. Four T30 screws in the indexed target plate.
## Hole positions in (-Z,Y) scaled from the figure. Depths are fitted
## to the web and main bearing clearance. Preserve the 36-2+2 tooth phase.
const TARGET_SCREWS := [Vector2(0,39),Vector2(7.5,-38.4),Vector2(-38.6,-6.1),Vector2(37.6,10.6)]


static func crank_target() -> ArrayMesh:
	var edge := PackedVector2Array()
	var root := PackedVector2Array()
	for i in 72:
		var high := i%2==0
		if i in [1,3]: high=true
		if i in [36,38]: high=false
		var r := 55.0 if high else 50.5
		for j in [0.0,.97]:
			var v := Vector2.from_angle(deg_to_rad(5*(i+j)))
			edge.append(v*r)
			root.append(v*48.8)
	var yz := RotatingParts.yz_plane()
	var holes := [K.circle(31.6,Vector2.ZERO,72)]
	var parts := []
	# Recessed six-lobe drive with a closed floor and a shouldered seat.
	var lobes := PackedVector2Array()
	for i in 48:
		var a := TAU*i/48.0
		lobes.append(Vector2.from_angle(a)*(2.44+.32*cos(6*a)))
	var crown := BlockHead._drilled(K.circle(5.25,Vector2.ZERO,40),[lobes],2.4)
	var foot := K.lathe(PackedVector2Array([Vector2(0,173),Vector2(3.1,173),
		Vector2(3.1,175),Vector2(5.4,175),Vector2(5.4,176.1),Vector2(0,176.1)]),32,false)
	for p in TARGET_SCREWS:
		holes.append(K.circle(3.2,p,24))
		parts.append([foot,Transform3D(RotatingParts.y_to_x(),Vector3(0,p.y,-p.x)*K.MM)])
		parts.append([crown,Transform3D(yz,Vector3(177.3,p.y,-p.x)*K.MM)])
	parts.append([BlockHead._drilled(K.circle(49.2,Vector2.ZERO,96),holes,2),
		Transform3D(yz,Vector3.RIGHT*174*K.MM)])
	parts.append([K.frame_plate(edge,root,9),Transform3D(yz,Vector3.RIGHT*177.5*K.MM)])
	return K.merge(parts)


## PL CMP service Figs 4-6, Modern Performance 10791/10792 and the
## transmission-end views 11054/55. The plug points down and aft.
static func cam_sensor() -> Dictionary:
	var cc := Valvetrain.cam_center(true)
	var p := Vector3(CMP_X,cc.x,cc.y)
	var yz := RotatingParts.yz_plane()
	var x := Vector3.RIGHT
	var holes := []
	var metal := []
	var shell := []
	var edge := K.circle(23,Vector2.ZERO,18,.83,PI-.83)
	edge.append_array(K.circle(8,Vector2(-CMP_SPAN,CMP_DROP),12,PI-.83,PI+1.21))
	edge.append_array(K.circle(23,Vector2.ZERO,14,PI+1.21,TAU-1.21))
	edge.append_array(K.circle(8,Vector2(CMP_SPAN,CMP_DROP),12,-1.21,.83))
	for s in [-1,1]:
		var eye := Vector2(CMP_SPAN*s,CMP_DROP)
		var at := p+yz*Vector3(eye.x,eye.y,0)
		holes.append(K.circle(3.5,eye))
		shell.append(_turned([Vector2(3.55,4),Vector2(7,4),Vector2(6.8,6),
			Vector2(3.55,6),Vector2(3.55,4)],at,x))
		BlockHead._water_bolt(metal,at+x*6,x,3.1,12.5)
		for h in [-1,1]:
			shell.append([K.tube(PackedVector3Array([at+Vector3(4,5*h,3*s),
				p+Vector3(5,15*h,-9*s)]),1.25,10)])
	shell.append([BlockHead._drilled(edge,holes,4),Transform3D(yz,(p+x*2)*K.MM)])
	shell.append(_turned([Vector2(0,-.65),Vector2(16,-.65),Vector2(16,4),
		Vector2(19,4),Vector2(18,6),Vector2(15.7,6),Vector2(15.7,7.7),
		Vector2(14.6,8.6),Vector2(0,8.6)],p,x,48))
	var out := Vector3(0,-.9,.436).normalized()
	var plug := Basis(x.cross(out),x,out)
	var pins := []
	shell.append(K.plate(K.rounded_rect(24,12,3),15,Transform3D(plug,p+x*6+out*13)))
	_plug(shell,pins,p+x*7.4+out*24,plug)
	var gasket := _turned([Vector2(16.3,-1.3),Vector2(17.7,-1.3),Vector2(18.65,-.38),
		Vector2(18.65,0),Vector2(16.3,0),Vector2(16.3,-1.3)],p,x,48)
	return {"CamSensor":K.merge(shell),"CamSensorBolts":K.merge(metal),
		"CamSensorGasket":K.merge([gasket]),"CamSensorPins":K.merge(pins)}


## Target magnet, keyed to the cam by two locating pins and a centre screw.
## Modelled in cam space so the target follows the intake cam at half speed.
static func cam_target() -> ArrayMesh:
	var x := Vector3.RIGHT
	var parts := [_turned([Vector2(3,211.8),Vector2(10,211.8),Vector2(15.6,215.5),
		Vector2(15.6,220.3),Vector2(15.1,220.8),Vector2(6,220.8),Vector2(6,216.8),
		Vector2(3,216.8),Vector2(3,211.8)],Vector3.ZERO,x,48)]
	for a in Valvetrain.CMP_KEYS:
		parts.append(_turned([Vector2(0,209.9),Vector2(1.4,209.9),Vector2(1.4,212),
			Vector2(0,212)],Vector3(0,a.y,-a.x),x,16))
	for i in 8:
		var v := Vector3.UP.rotated(x,TAU*i/8)
		parts.append([K.tube(PackedVector3Array([x*212.7+v*10,x*215.7+v*15]),.85,10)])
	return K.merge(parts)


static func cam_screw() -> ArrayMesh:
	var p := Vector3.RIGHT
	return K.merge([_turned([Vector2(0,209.8),Vector2(2.7,209.8),Vector2(2.7,216.8),
		Vector2(5,216.8),Vector2(5,219.8),Vector2(0,219.8)],Vector3.ZERO,p,28),
		[K.frame_plate(K.circle(4.9,Vector2.ZERO,12),K.circle(2.3,Vector2.ZERO,12),.7),
		Transform3D(RotatingParts.yz_plane(),p*220.15*K.MM)]])
