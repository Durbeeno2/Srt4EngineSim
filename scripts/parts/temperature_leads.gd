## PL/SRT-4 8W-91 Fig. 15, 8W-80 pp. 32 and 35. Both connectors are
## black two-ways. The plug dimensions and bends are fitted in engine mm
## to the thermostat socket and the upper charge hose insert.
extends RefCounted

const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Charge = preload("res://scripts/parts/charge_insert.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ELBOW := Vector3(-225,435,-160)
const ECT := Vector3(-269,272,-135)
const FACE := Basis(Z,Y,-X)


## One continuous corrugated surface per run, plain taped ends.
static func _sleeve(loom:Array,points:Array) -> void:
	var path := K.spline(PackedVector3Array(points),5)
	var line := PackedVector3Array([path[0]])
	var radii := PackedFloat32Array([3.45])
	var station := 0.0
	for j in range(1,path.size()):
		var a := path[j-1]
		var length := a.distance_to(path[j])
		var direction := a.direction_to(path[j])
		var sample := floori(station)+1
		while sample<station+length:
			line.append(a+direction*(sample-station))
			radii.append(4.08 if sample>=10 and sample%5 in [1,2] else 3.45)
			sample+=1
		station+=length
	if line[-1].distance_to(path[-1])<.3:
		line.remove_at(line.size()-1)
		radii.remove_at(radii.size()-1)
	line.append(path[-1])
	radii.append(3.45)
	for j in range(maxi(0,radii.size()-9),radii.size()):
		radii[j]=3.45
	loom.append(F.piece(K.tube(line,radii,10)))


## Engine coolant temperature, K4 and K2. The sender in BlockHead has a
## 9 x 11 opening, ten deep. The latch is above the two terminal windows.
static func _ect(loom:Array) -> void:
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
	var join := Vector3(-321,296,-178)
	for s:float in [-1,1]:
		loom.append(F.plate(1.6,1.7,.42,11,ECT-X*2+Z*(4.7*s)+Y*8.3,FACE))
		loom.append(F.plate(1.6,2.4,.36,3,ECT-X*7+Z*(4.7*s)+Y*7.4,FACE))
		var seal := ECT+Y*1.65+Z*(s*2.35)
		loom.append(F.turn([[.96,15.4],[2.12,15.4],[2.12,16.65],[1.8,16.9],
			[1.8,17.45],[2.05,17.7],[2.05,18.35],[1.6,18.8],[.96,18.8],[.96,15.4]],
			seal,Basis(Z,PI/2),16))
		var end := join+Z*(1.16*s)
		var wire := K.spline(PackedVector3Array([seal-X*16,seal-X*20,seal-X*25,
			Vector3(-310,279,-151+s*1.9),end,end+Y*2-Z]),5)
		loom.append(F.piece(K.tube(wire,.80,12,false)))
	_sleeve(loom,[join,Vector3(-322,350,-192),Vector3(-299,424,-166),
		ELBOW])


## Inlet air temperature, K21 and K4. The seals move with the plug on
## the intercooler group. The two leads travel with the wiring group.
static func _iat(loom:Array,junction:Vector3) -> void:
	var b := Charge._frame()
	var face := InductionParts.cold_iat()+b.y*41.2
	var join := Vector3(447,-35,-308)
	for s:float in [-1,1]:
		var p := face+b.x*(s*2.35)
		var end := join+Y*(s*1.35)
		var wire := K.spline(PackedVector3Array([p-b.y*1.2,p+b.y*3,p+b.y*9,
			Vector3(442,-42+s*1.4,-321),end,end+Y+Z*2]),5)
		loom.append(F.piece(K.tube(wire,.80,12,false)))
	_sleeve(loom,[join,Vector3(444,-24,-286),Vector3(425,18,-249),
		Vector3(424,61,-214),junction])


static func build(loom:Array,junction:Vector3,ect:Array) -> void:
	_ect(ect)
	_iat(loom,junction)

## The plug first backs out of its socket. Swing the lead away from
## the filler and let only the last taped section flex at the loom tap.
static func pose(lead:Node3D, wrap:Node3D, tap:Vector3, t:float, loom:Vector3, socket:Vector3) -> void:
	var swing:=smoothstep(.009,.05,t)*(1-smoothstep(.17,.34,t))
	var turn:=Basis(Y,-.34*swing)*Basis(Z,-.85*swing)
	var plug:=socket-X*.022*smoothstep(0,.009,t)
	var pull:=plug.lerp(loom,smoothstep(.009,.026,t))
	lead.transform=Transform3D(turn,tap-turn*tap+pull)
	var start:=lead.transform*(ELBOW*K.MM)
	var span:=tap+loom-start
	var frame:=Basis(Quaternion(Y,span.normalized()))
	frame.y=span/.045
	wrap.transform=Transform3D(frame,start)
