## PL/SRT-4 8W-80-9, black 2.4 Turbo C101, and 8W-91 Figs 4, 15, 16.
## Two rows of seven, cavity 2 blank. Both halves are shown mated. The
## section proportions and keys follow the face drawings, while pitch,
## depth, tape breakouts and installed position are visual estimates in mm.
extends RefCounted
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const Z := Vector3.BACK
const CENTER := Vector3.ZERO
## Behind the battery, solved in two bay photos (about 10 mm). The pair stands level.
const PLACE := Vector3(394.4,444.3,204.9)


static func seat() -> Transform3D:
	return Transform3D(CarFit.LEVEL,PLACE)


static func _tail(parts:Array,side:float) -> void:
	var axis := Z*side
	var frame := Basis(Quaternion(Vector3.UP,axis))
	# Peripheral lip and recessed mat seal on the wire-entry face.
	parts.append(F.piece(K.frame_plate(K.rounded_rect(33,16,3,4),
		K.rounded_rect(30.8,13.8,1.9,4),2),CENTER+axis*18.8))
	parts.append(F.plate(31,14,2,1.2,CENTER+axis*18.45))
	for i in 14:
		# Engine terminal 1 appears at left looking into its mating face
		# through the mirrored factory root. Keep circuits straight through.
		var column := 3-i%7
		var row := 1.0 if i<7 else -1.0
		var socket := CENTER+Vector3(column*4.0,row*3.0,0)
		parts.append(F.turn([[0,19],[1.7,19],[1.7,19.8],[1.35,20.3],[0,20.3]],socket,frame,10))
		if i==1: continue
		# T40 in cavity 13 is the heavier 14 AWG brown lead.
		var radius := 1.14 if i==12 else (.85 if i in [0,5,7,13] else .76)
		var pack := CENTER+Vector3(column*1.74,row*1.15,0)
		if i==12: pack.y-=1.3
		parts.append(F.piece(K.tube(K.spline(PackedVector3Array([socket+axis*20,
			socket+axis*22,pack+axis*34,pack+axis*37]),3),radius,7,false)))
	# Tape wrapping, with a narrow overlap and an axial land for the loom.
	parts.append(F.turn([[0,36],[7.05,36],[7.05,38],[6.85,38.25],[6.85,41],
		[7.1,41.15],[7.1,44],[6.65,45],[0,45]],CENTER,frame,20))


static func build() -> Array:
	var parts := [
		F.plate(35.3,17.7,3.5,17,CENTER-Z*9.5),
		F.plate(36.7,19.2,4,2.6,CENTER-Z*1.3),
		F.plate(31,15,2,2,CENTER),
		F.plate(33,16,3,17.3,CENTER+Z*9.4),
		F.plate(34.4,17.4,3.5,1.7,CENTER+Z*1.6)]
	for side:float in [-1,1]:
		_tail(parts,side)
		# Longitudinal guides and paired lower keys flanking the seam.
		parts.append(F.plate(1.4,9,.6,13,CENTER+Vector3(side*17.95,0,-9)))
		parts.append(F.plate(1.4,7,.6,13,CENTER+Vector3(side*16.9,0,8.9)))
		parts.append(F.plate(2.2,1.8,.4,24,CENTER+Vector3(side*2.8,-8.8,-1)))
		parts.append(F.plate(1.6,4.4,.4,6,CENTER+Vector3(side*4.65,10.7,-5)))
	# Retaining bridge on the engine shell, spring tongue on the dash shell.
	parts.append(F.plate(10.8,1.4,.35,6,CENTER+Vector3(0,12.7,-5)))
	parts.append(F.plate(6.8,1.35,.35,23,CENTER+Vector3(0,10.85,2)))
	parts.append(F.plate(6.2,2,.5,2.4,CENTER+Vector3(0,12.15,-8.9)))
	parts.append(F.plate(6.6,3.6,.45,3,CENTER+Vector3(0,9.4,4.4)))
	parts.append(F.plate(9,1.5,.5,7,CENTER+Vector3(0,11.85,11)))
	for j in 3:
		parts.append(F.plate(7.8,.85,.4,.9,CENTER+Vector3(0,12.9,9+j*2)))
	return F.piece(K.merge(parts),PLACE,CarFit.LEVEL)
