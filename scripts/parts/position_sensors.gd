## PL 14-30/31, Figs 14, 17, 19 and 2003 SRT-4 CMP service Figs 4-6.
## Built in mm, before the Factory reflection. See SRT4-Engine-Audit for
## photo-derived dimensions, index assumptions and clearance measurements.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
## Bore on the parting line and tapped hole of the measured block.
const CKP := Vector3(172.6,-.2,-115.4)
const CKP_LUG := Vector3(-17.9,9.3,0)
const RING_TIP := 81.1
const RING_ROOT := 76.3
const Head = preload("res://scripts/parts/cylinder_head.gd")
const TARGET_SEAT := 235.2      # end face of the intake shaft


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


## PL 14-29/30 Figs. 13, 14 and 16. Forward face below the starter. The
## bushed lug points up and toward #1, with the socket below it. The probe
## ends 0.9 mm from the ring. That gap is an estimate.
static func crank_sensor() -> Dictionary:
	var normal := Vector3.FORWARD
	var lug := CKP+CKP_LUG
	var tip := CKP.z+RING_TIP+.9
	var shell := [_turned([Vector2(0,tip),Vector2(4.6,tip),Vector2(5.2,tip+.7),
		Vector2(5.2,-12.5),Vector2(9,-10.5),Vector2(9.2,-8),Vector2(7.8,-7.7),
		Vector2(7.8,-4.8),Vector2(9.3,-4.6),Vector2(9.3,0),Vector2(12,0),
		Vector2(12,3.5),Vector2(11,4),Vector2(11,16),Vector2(9,18),Vector2(0,18)],CKP,normal)]
	# The flange is drawn with its lug straight up, then turned.
	var arm := CKP_LUG.length()
	var turn := Vector2(CKP_LUG.x,CKP_LUG.y).angle()-PI*.5
	var flange := K.circle(12,Vector2.ZERO,20,PI,TAU)
	flange.append_array(K.circle(9,Vector2(0,arm),16,0,PI))
	var frame := Basis(Vector3.BACK,turn)
	shell.append([BlockHead._drilled(flange,[K.circle(9.4),K.circle(5.5,Vector2(0,arm))],3.9),
		Transform3D(frame,(CKP+normal*1.95)*K.MM)])
	for s in [-1,1]:
		shell.append([K.tube(PackedVector3Array([CKP+frame*Vector3(7*s,5,-9),
			CKP+frame*Vector3(6*s,arm-5,-4)]),1.35,10)])
	var metal := [_turned([Vector2(3.55,0),Vector2(5.45,0),Vector2(5.45,4.2),
		Vector2(3.55,4.2),Vector2(3.55,0)],lug,normal)]
	BlockHead._water_bolt(metal,lug+normal*4.2,normal,3.5,15)
	var ring := K.circle(1.03,Vector2(8.56,-6.22),14)
	ring.append(ring[0])
	var pins := []
	_plug(shell,pins,CKP+Vector3(-9,-9.5,-14),Basis(Vector3.UP,Vector3.FORWARD,Vector3.LEFT))
	return {"CrankSensor":K.merge(shell),"CrankSensorBolt":K.merge(metal),
		"CrankSensorSeal":K.merge([_turned(ring,CKP,normal)]),"CrankSensorPins":K.merge(pins)}


## Trigger ring at counterweight 8, measured on a factory crank. PL 14-29
## gives 32 teeth and notches with one long tooth and one long notch.
## Angles from the rear toward the top, screws and windows in (-Z,Y).
const TARGET_SCREWS := [Vector2(41,-41.05),Vector2(-40.85,-41.05),Vector2(-38.25,43.55),Vector2(32.65,47.98)]
const RING_X := [169.25,171.45,176.65] # Rim, seat on the counterweight, outer face
const RING_BORE := 47.6
const WINDOWS := [
	[[-34,30],[-36.9,31.6],[-40.4,31.8],[-42.6,32.4],[-48.4,35.8],[-52,36.2],[-55,35.2],[33,-.5,66.3],[-65.6,-2.6],[-63.6,-4.6],
		[-60.6,-5.2],[-57.6,-5],[-55,-4.3],[-51.6,-4.4],[-48.6,-6.2],[-46.6,-9],[-44,-4]],
	[[43,-2.6],[47.8,-2.8],[52.2,.4],[62.6,.6],[63.8,1.2],[65.2,2.8],[176,143,66.5],[50.6,41.8],[49.6,41.8],[46.8,41],[39.4,35.2],[38,34.4],[35.8,34],[34.2,32.8],[31,29]],
	[[18,42],[18.8,44.2],[18.6,50],[19.2,50.8],[19.6,53],[21.6,58.2],[21.4,60.6],[20.6,62.2],[107,67,66.5],[-28,58.4],[-29,55.8],[-29,54],[-28.4,51.4],
		[-26.6,47.8],[-25.6,43.8],[-25.6,41.5],[-23,38]]]


static func _ring_outline() -> PackedVector2Array:
	var edge := PackedVector2Array()
	for k in 36:
		# Notches 15 and 16 have no teeth between them. Teeth 33 to 35 are one.
		if k in [15,16]: continue
		var a := 2.9+10*k
		var b := 7.9+10*k
		if k in [34,35]: continue
		if k==33: b=358.3
		var steps := maxi(3,ceili((b-a)/2.))
		for i in steps+1: edge.append(Vector2.from_angle(deg_to_rad(180.-lerpf(a,b,i/float(steps))))*RING_TIP)
		var next := 362.9 if k==33 else (172.9 if k==14 else a+10)
		next += .9 if k==14 else 0.
		edge.append(Vector2.from_angle(deg_to_rad(180.-b-.25))*(RING_ROOT+1.7))
		steps = maxi(2,ceili((next-b)/2.5))
		for i in steps+1: edge.append(Vector2.from_angle(deg_to_rad(180.-lerpf(b+1.15,next-1.15,i/float(steps))))*RING_ROOT)
		edge.append(Vector2.from_angle(deg_to_rad(180.-next+.25))*(RING_ROOT+1.7))
	return edge


static func crank_target() -> ArrayMesh:
	var yz := RotatingParts.yz_plane()
	var edge := _ring_outline()
	var open := K.circle(RING_BORE,Vector2.ZERO,96)
	for w in WINDOWS:
		var shape := PackedVector2Array()
		for p in w:
			if p.size()==2: shape.append(Vector2(p[0],p[1]))
			else:
				for i in 9: shape.append(Vector2.from_angle(deg_to_rad(180.-lerpf(p[0],p[1],i/8.)))*p[2])
		open=Geometry2D.merge_polygons(open,shape)[0]
	var holes := [open]
	var parts := []
	# Button heads with a 5 mm socket, recessed into the ring.
	var hex := K.circle(2.89,Vector2.ZERO,6)
	for p in TARGET_SCREWS:
		holes.append(K.circle(5.4,p,24))
		parts.append([BlockHead._drilled(K.circle(5.6,p,32),[Transform2D(0,p)*hex],3.0),Transform3D(yz,Vector3(RING_X[2]-.75,0,0)*K.MM)])
		parts.append([K.lathe(PackedVector2Array([Vector2(5.6,RING_X[2]-.1),Vector2(6.4,RING_X[2]-.1),Vector2(6.4,RING_X[2]+.35),Vector2(5.6,RING_X[2]+.75)]),32),
			Transform3D(RotatingParts.y_to_x(),Vector3(0,p.y,-p.x)*K.MM)])
		parts.append([K.lathe(PackedVector2Array([Vector2(0,RING_X[1]-11),Vector2(2.5,RING_X[1]-10),Vector2(2.5,RING_X[1]),Vector2(3,RING_X[1]+.2),Vector2(5.4,RING_X[1]+3),Vector2(0,RING_X[1]+3)]),24),
			Transform3D(RotatingParts.y_to_x(),Vector3(0,p.y,-p.x)*K.MM)])
	parts.append([BlockHead._drilled(edge,holes,RING_X[2]-RING_X[1]),Transform3D(yz,Vector3.RIGHT*(RING_X[1]+RING_X[2])*.5*K.MM)])
	parts.append([BlockHead._drilled(edge,[K.circle(71.2,Vector2.ZERO,96)],RING_X[1]-RING_X[0]),Transform3D(yz,Vector3.RIGHT*(RING_X[0]+RING_X[1])*.5*K.MM)])
	return K.merge(parts)


## PL CMP service Figs 4-6, Modern Performance 10791/10792 and the
## transmission-end views 11054/55. The plug points down and aft.
static func cam_sensor() -> Dictionary:
	var cc := Valvetrain.cam_center(true)
	var p := Vector3(Head.SENSOR_FACE,cc.x,cc.y)
	var yz := RotatingParts.yz_plane()
	var x := Vector3.RIGHT
	var holes := []
	var metal := []
	var shell := []
	var cloud := K.circle(26,Vector2.ZERO,48)
	for eye:Vector2 in Head.SENSOR_EYES: cloud.append_array(K.circle(8,eye,24))
	var edge := Geometry2D.convex_hull(cloud)
	edge.resize(edge.size()-1)
	for eye:Vector2 in Head.SENSOR_EYES:
		var s := signf(eye.x)
		var at := p+yz*Vector3(eye.x,eye.y,0)
		holes.append(K.circle(3.5,eye))
		shell.append(_turned([Vector2(3.55,4),Vector2(7,4),Vector2(6.8,6),
			Vector2(3.55,6),Vector2(3.55,4)],at,x))
		BlockHead._water_bolt(metal,at+x*6,x,3.1,12.5)
		for h in [-1,1]:
			shell.append([K.tube(PackedVector3Array([at+Vector3(4,5*h,3*s),
				p+Vector3(5,15*h,-9*s)]),1.25,10)])
	shell.append([BlockHead._drilled(edge,holes,4),Transform3D(yz,(p+x*2)*K.MM)])
	shell.append(_turned([Vector2(0,-.65),Vector2(18.6,-.65),Vector2(18.6,4),
		Vector2(21.8,4),Vector2(20.8,6),Vector2(18.2,6),Vector2(18.2,7.7),
		Vector2(17.0,8.6),Vector2(0,8.6)],p,x,48))
	var out := Vector3(0,-.9,.436).normalized()
	var plug := Basis(x.cross(out),x,out)
	var pins := []
	shell.append(K.plate(K.rounded_rect(24,12,3),15,Transform3D(plug,p+x*6+out*13)))
	_plug(shell,pins,p+x*7.4+out*24,plug)
	var gasket := _turned([Vector2(18.8,-1.6),Vector2(20.4,-1.6),Vector2(21.2,-.6),
		Vector2(21.2,0),Vector2(18.8,0),Vector2(18.8,-1.6)],p,x,48)
	return {"CamSensor":K.merge(shell),"CamSensorBolts":K.merge(metal),
		"CamSensorGasket":K.merge([gasket]),"CamSensorPins":K.merge(pins)}


## Target magnet, keyed to the cam by two locating pins and a centre screw.
## Modelled in cam space so the target follows the intake cam at half speed.
static func cam_target() -> ArrayMesh:
	var x := Vector3.RIGHT
	# Hub and two dowels sit in the end of the shaft, the ring magnet stands 1.2 mm from the sensor.
	var parts := [_turned([Vector2(3.2,TARGET_SEAT-5.4),Vector2(9.0,TARGET_SEAT-5.4),Vector2(9.35,TARGET_SEAT-5.0),Vector2(9.35,TARGET_SEAT+.05),Vector2(17.2,TARGET_SEAT+.05),
		Vector2(17.6,TARGET_SEAT+.5),Vector2(17.6,TARGET_SEAT+7.8),Vector2(17.1,TARGET_SEAT+8.3),Vector2(6.4,TARGET_SEAT+8.3),Vector2(6.4,TARGET_SEAT+1.5),
		Vector2(3.2,TARGET_SEAT+1.5),Vector2(3.2,TARGET_SEAT-5.4)],Vector3.ZERO,x,64)]
	for a in Valvetrain.CMP_KEYS:
		parts.append(_turned([Vector2(0,TARGET_SEAT-4.2),Vector2(2.1,TARGET_SEAT-4.2),Vector2(2.5,TARGET_SEAT-3.7),Vector2(2.5,TARGET_SEAT+0.3),
			Vector2(0,TARGET_SEAT+0.3)],Vector3(0,a.y,-a.x),x,20))
	return K.merge(parts)


static func cam_screw() -> ArrayMesh:
	const Screw = preload("res://scripts/parts/flange_bolt.gd")       # 6503688, M6x40 with hexagon and flange
	return K.merge([Screw.place(Screw.make(6,1,40,5.8,6.1),Vector3.RIGHT*(TARGET_SEAT+1.5),Vector3.RIGHT)])
