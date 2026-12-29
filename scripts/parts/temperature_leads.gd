## PL/SRT-4 8W-91 Fig. 15, 8W-80 pp. 32 and 35. Both connectors are
## black two-ways. The plug dimensions and bends are fitted in engine mm
## to the thermostat socket and the upper charge hose insert.
extends RefCounted

const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const Charge = preload("res://scripts/parts/charge_insert.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ECT := Vector3(-269,272,-135)
const FACE := Basis(Z,Y,-X)


## Engine coolant temperature, K4 and K2. The sender in BlockHead has a
## 9 x 11 opening, ten deep. The latch is above the two terminal windows.
## The path starts at the back of the plug.
static func coolant(loom:Array,run:PackedVector3Array,r:float) -> void:
	var path := Line.flip(run)
	var holes := [BlockHead._at(K.rounded_rect(1.6,3,.25),Vector2(0,-2))]
	for s:float in [-1,1]:
		holes.append(BlockHead._at(K.rounded_rect(2.25,2.15,.32),Vector2(s*1.95,1.85)))
	loom.append(F.piece(BlockHead._drilled(K.rounded_rect(8.45,10.45,2.85),holes,8.9),
		ECT+X*4.1,FACE))
	loom.append(F.plate(14.5,15,2.8,2,ECT-X*1.25,FACE))
	loom.append(F.plate(13.5,14,2.7,10.6,ECT-X*7.4,FACE))
	loom.append(F.plate(12.8,12.6,3,3.2,ECT-X*14.1,FACE))
	loom.append(F.plate(2,3,0.4,11,ECT+Z*7-X*6.5,FACE))
	# Spring latch bridge, window and thumb ribs.
	loom.append(F.plate(11,1.8,.45,2,ECT+X*3+Y*8.25,FACE))
	loom.append(F.plate(11,2,.6,7.4,ECT-X*10+Y*8.8,FACE))
	for j in 3:
		loom.append(F.plate(10,1,.3,.85,ECT-X*(8+j*2)+Y*10,FACE))
	var join := Line.cut(path,0,12)[-1]
	var onward := join.direction_to(Line.cut(path,0,16)[-1])
	for s:float in [-1,1]:
		loom.append(F.plate(1.6,1.7,.42,11,ECT-X*2+Z*(4.7*s)+Y*8.3,FACE))
		loom.append(F.plate(1.6,2.4,.36,3,ECT-X*7+Z*(4.7*s)+Y*7.4,FACE))
		var seal := ECT+Y*1.65+Z*(s*2.35)
		loom.append(F.turn([[.96,15.4],[2.12,15.4],[2.12,16.65],[1.8,16.9],
			[1.8,17.45],[2.05,17.7],[2.05,18.35],[1.6,18.8],[.96,18.8],[.96,15.4]],
			seal,Basis(Z,PI/2),16))
		var end := join+Z*(1.16*s)
		var wire := K.spline(PackedVector3Array([seal-X*16,seal-X*20,seal-X*26,
			path[0]-X*3+Z*(1.6*s),end,end+onward*4]),5)
		loom.append(F.piece(K.tube(wire,.80,12,false)))
	_sleeve(loom,Line.cut(path,10,0),r)


## Inlet air temperature, K21 and K4. The seals move with the plug on
## the intercooler group. The two leads travel with the wiring group.
static func inlet(loom:Array,path:PackedVector3Array,r:float) -> Vector3:
	var b := Charge._frame()
	var face := Charge.H.sensor_seat()+b.y*Charge.WIRES
	var join := Line.cut(path,0,16)[-1]
	var onward := join.direction_to(Line.cut(path,0,20)[-1])
	for s:float in [-1,1]:
		var p := face+b.x*(s*2.35)
		var end := join+b.x*(s*1.2)
		var wire := K.spline(PackedVector3Array([p-b.y*1.2,p+b.y*3,Line.cut(path,0,9)[-1]+b.x*(s*1.9),end,end+onward*4]),5)
		loom.append(F.piece(K.tube(wire,.80,12,false)))
	_sleeve(loom,Line.cut(path,14,0),r)
	return join


## Convolute sleeve with a taped end.
static func _sleeve(loom:Array,path:PackedVector3Array,r:float) -> void:
	loom.append(F.piece(K.tube(path,r-.3,12)))
	var s := 10.0
	var total := Line.span(path)
	while s<total-8:
		var at := Line.cut(path,s-.8,s+.8)
		loom.append(F.piece(K.tube(PackedVector3Array([at[0],at[-1]]),r+.35,12,false)))
		s+=4.5
