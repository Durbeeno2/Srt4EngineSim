## Vacuum supply of the power brake booster, 2004 PL/SRT-4. PL 9-101/104 name the hose from
## the intake manifold to the booster, PL 5-57 Fig. 106 and PL 25 Fig. 27 the check valve with
## its small outlet for the boost gauge and the climate control. Four of five cars photographed
## carry the hose in front of the upper radiator hose, held to it by a strap. That run is
## solved from three of them (2 mm), the check valve and the small line from a fourth (3 mm).
## A car with the battery out shows the rest: a 6.8 mm steel tube that dives under the front
## arm of the left mount, crosses the gearbox under the battery tray and ends in the hose of
## the check valve. Camera solved on nine points of mount and shift cover (3 px), the tube's
## height from its width there (15 mm). Hidden and inferred: the crossing from the intake hose
## to the front arm, the hose between tube and valve, which hangs loose in that photo, and the
## stretch behind the radiator hose. The nipple under the plenum is solved from refs/20/04,
## which looks straight at it, and the bare casting (1 mm). It points to the gearbox, so the hose has
## to turn back below it. That turn is hidden too. Engine mm.
extends RefCounted

const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const FOAM := Color("#2a2c2f")
const RUBBER := Color("#303236")
const TUBE := Color("#3a3d41")
## Check valve on the front shell of the booster, level frame.
const VALVE := Vector3(358.5,386.7,252.8)
const VALVE_END := Vector3(353.2,387.3,297.2)
const SMALL := [Vector3(352,387,295.5),Vector3(347,389,305),Vector3(330,395,315),Vector3(311,402,328),Vector3(306,403,335)]


static func _level(points:Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p:Vector3 in points: out.append(CarFit.LEVEL*p)
	return out


static func build() -> Dictionary:
	var first := Loom.path("BoosterA")
	var second := Loom.path("BoosterB")
	var a := Line.span(first)
	# Moulded elbow over the nipple of the plenum, then the plain hose round to the front.
	var hose := [Line.boot(Line.flip(Line.cut(first,2.2,96)),8.6,6.8),
		F.piece(K.tube(Line.cut(first,94,a),5.3,20))]
	# A short tube, a rubber elbow below the radiator hose and the tube up behind it.
	var tube := [F.piece(K.tube(Line.cut(second,0,190),3.4,16)),F.piece(K.tube(Line.cut(first,-24,0),3.4,16))]
	hose.append(F.piece(K.tube(Line.cut(second,46,110),5.9,20)))
	# Stations of the upper run are read from the photo.
	hose.append(F.piece(K.tube(Line.cut(second,182,187),6.6,20)))
	hose.append(F.piece(K.tube(Line.cut(second,186,262),5.7,18)))
	# Steel tube over the gearbox and the hose up to the check valve.
	tube.append(F.piece(K.tube(Line.cut(second,250,668),3.4,16)))
	hose.append(F.piece(K.tube(Line.cut(second,655,0),4.9,16)))
	var axis := (CarFit.LEVEL*(VALVE_END-VALVE)).normalized()
	var b := Basis(Quaternion(Vector3.UP,axis))
	var seat := CarFit.LEVEL*VALVE
	var valve := [F.turn([[2.6,-12],[3.6,-12],[4.4,-10.5],[3.8,-9.8],[3.8,0],[7.6,1],[7.6,14],[8.6,15],[8.6,20],[7,21],[5.2,24],[5.2,42],[3.4,44],[0,44]],seat,b,28)]
	var band := [F.turn([[7.6,4],[10.8,4],[11.2,4.6],[11.2,11.4],[10.8,12],[7.6,12],[7.6,4]],seat,b,32)]
	var line := K.spline(_level(SMALL),6)
	# Aluminium spigot of the plenum under the moulded elbow.
	var spigot := F.turn([[4.0,-18],[5.5,-18],[5.5,-.2],[6.6,0],[6.6,1.4],[5.1,2],[5.1,24.6],[5.4,25.4],[5.4,27.6],[5.0,28.7],[4.5,29],[4.0,29],[4.0,-18]],
		first[0],Basis(Quaternion(Vector3.UP,first[0].direction_to(first[1]))),24)
	return {"BoosterNipple":[K.merge([spigot]),Color("#a9a9a4"),.6],"BoosterHose":[K.merge(hose),FOAM,.02],"BoosterTube":[K.merge(tube),TUBE,.03],
		"BoosterCheckValve":[K.merge(valve),Color("#8b8173"),.05],"BoosterCheckBand":[K.merge(band),Color("#3f9a52"),.03],
		"CabinVacuumLine":[K.merge([F.piece(K.tube(line,2.1,12))]),Color("#8d949b"),.05]}
