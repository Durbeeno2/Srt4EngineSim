## Oil pump 4884390AB. The bolt pattern comes from the scanned block, the
## outline and cover from PL/SRT-4 Fig. 112, the front from a photo of a new
## body solved on its bolt holes and the underside from the oil pan rail.
## Depths behind the front wall, the relief valve and screw lengths without
## a catalog size are estimates. Local drawings use (-Z,Y) in mm.
extends RefCounted

const Gear = preload("res://scripts/parts/gerotor.gd")
const Timing = preload("res://scripts/parts/timing_drive.gd")
const Screw = preload("res://scripts/parts/flange_bolt.gd")
const BODY := preload("res://assets/oil_pump.res")
const MM := MeshKit.MM
const DISCHARGE := Vector2(-57,91.1)
const RELIEF := Vector3(-250,-59.9,49.6)
const PICKUP := Vector3(-236,-63.5,-43.5)
const PICKUP_SCREW := Vector3(-236,-63.5,-66)
const SCREWS := [Vector2(22.4,45),Vector2(-47.6,46.7),Vector2(-71.7,-12.6),
	Vector2(-39.7,-50.4),Vector2(14.8,-49.7),Vector2(53.5,-6)]
const MOUNTS := BlockHead.OIL_PUMP_MOUNTS
const FLANGE := -219.5
const FRONT := -241.5
const REAR := -220.55             # joint with the iron cover
const BACK := -217.3
const SEAT_R := Gear.RADIUS+.15
const SEAL_R := 23.5
const CAST := Color("#a49f96")


static func cover_outline() -> PackedVector2Array:
	return BlockHead._fillet(PackedVector2Array([Vector2(-78.6,-12.6),Vector2(-76.4,-18.6),Vector2(-69.4,-32.6),
		Vector2(-63.6,-41.3),Vector2(-54,-45.2),Vector2(-46.8,-50.6),Vector2(-42.8,-56.2),Vector2(-34,-56),Vector2(-28,-53.2),
		Vector2(-18,-54.2),Vector2(-12,-51.2),Vector2(3,-51.2),Vector2(9.2,-54.7),Vector2(16,-56.2),Vector2(22.5,-52.3),
		Vector2(38,-51.2),Vector2(51.7,-49.7),Vector2(60.4,-45.4),Vector2(65.2,-37.7),Vector2(65.2,-30.3),Vector2(59.2,-21),
		Vector2(58.2,-14),Vector2(60.4,-6),Vector2(56.6,-.1),Vector2(49,2.4),Vector2(45.2,13.7),Vector2(39.3,26.5),
		Vector2(31.3,35.6),Vector2(29.4,44.3),Vector2(24.6,51.2),Vector2(17.2,51.2),Vector2(11.2,47.7),Vector2(2,47.7),
		Vector2(-8,51.2),Vector2(-20,53.7),Vector2(-36,51.2),Vector2(-43,53.2),Vector2(-50.6,52.9),Vector2(-54.6,46.6),
		Vector2(-58.6,41.7),Vector2(-62.8,40.3),Vector2(-69.2,14.8),Vector2(-72.2,-2.8),Vector2(-78.2,-7.8)]),range(1,43),2.2)


static func _lobes(r: float, inner: float) -> PackedVector2Array:
	var star := PackedVector2Array()
	for i in 36: star.append(Vector2.from_angle(TAU*i/36)*(r+inner)*.5+Vector2.from_angle(TAU*i/36)*cos(TAU*i/6)*(r-inner)*.5)
	return star


static func build() -> Dictionary:
	var bolts := []
	var screws := []
	var sockets := []
	var plate := cover_outline()
	var bores := [MeshKit.circle(19.5,Vector2.ZERO,72)]
	var sinks := [bores[0]]
	for p in SCREWS:
		bores.append(MeshKit.circle(3.2,p,20))
		sinks.append(MeshKit.circle(5.9,p,32))
		# Countersunk M6 with a six lobe drive, 13 N.m.
		screws.append(Timing._turn([Vector2(0,REAR-13),Vector2(2.5,REAR-13),Vector2(2.95,REAR-12.5),Vector2(2.95,REAR+.4),
			Vector2(5.6,BACK-.35),Vector2(5.6,BACK-.1),Vector2(0,BACK-.1)],p,28))
		screws.append(Timing._plate(MeshKit.circle(5.6,p,30),[Transform2D(0,p)*_lobes(2.7,1.95)],BACK-.15,BACK+.35))
		sockets.append(Timing._plate(Transform2D(0,p)*_lobes(2.66,1.92),[],BACK-.12,BACK-.05))
	var back := [Timing._plate(plate,bores,REAR,REAR+.9),Timing._plate(plate,sinks,REAR+.9,BACK)]
	# EDV 6100296, M8 x 1.25 x 25. Two more M8 come through the rear cover.
	var bolt := Screw.make(8,1.25,25,6.5,7.85,true)
	for p in MOUNTS: bolts.append(Screw.place(bolt,Timing._place(p,FLANGE),Vector3.LEFT))
	# Seal 4667198. The shaft measures 31.9 and the bore 47 on the photo.
	var seal := [Timing._turn([Vector2(15.95,-243.6),Vector2(17.4,-242.2),Vector2(21.2,-242.2),Vector2(21.6,-243.8),Vector2(23.45,-243.8),
		Vector2(23.45,-236.7),Vector2(21.8,-236.7),Vector2(21.8,-240.8),Vector2(18.2,-240.8),Vector2(17.5,-237.4),
		Vector2(16.0,-238.3),Vector2(16.6,-241),Vector2(15.95,-243.6)],Vector2.ZERO,72)]
	var bead := MeshKit.circle(2.05,Vector2(12.8,-210.35),18)
	bead.append(bead[0])
	var ring := [Timing._turn(Array(bead),DISCHARGE,56)]
	return {"housing":BODY,"mounts":MeshKit.merge(bolts),"plate":MeshKit.merge(back),"screws":MeshKit.merge(screws),
		"sockets":MeshKit.merge(sockets),"seal":MeshKit.merge(seal),"oring":MeshKit.merge(ring),"valve":_regulator()}


## Plunger, spring, cap and clip are sold with the pump. They sit in the
## pressure column. Their sizes and the depth of the bore are estimates.
static func _regulator() -> Dictionary:
	var plunger := PackedVector2Array([Vector2(0,88.7),Vector2(6.8,88.7),Vector2(7.45,88),Vector2(7.45,82),Vector2(6.9,81.5),
		Vector2(6.9,74),Vector2(7.45,73.5),Vector2(7.45,67),Vector2(6.9,66.4),Vector2(5.7,66.4),Vector2(5.7,83),Vector2(0,83)])
	var cap := PackedVector2Array([Vector2(0,33),Vector2(6.9,33),Vector2(7.4,33.6),Vector2(7.4,39.5),Vector2(7,40),
		Vector2(3.6,40),Vector2(3.6,44),Vector2(0,44)])
	var clip := MeshKit.circle(7.55,Vector2.ZERO,48,.31,TAU-.31)
	clip.append_array(MeshKit.circle(6.1,Vector2.ZERO,48,TAU-.31,.31))
	var coil := MeshKit.helix(4.6,40,9,1.5,8)
	return {"plunger":MeshKit.lathe(plunger,36),"plug":MeshKit.lathe(cap,36),
		"spring":MeshKit.merge([[coil,Transform3D(Basis(),Vector3.UP*42.0*MM)]]),
		"clip":MeshKit.merge([MeshKit.plate(clip,1.3,Transform3D(BlockHead.FLAT,Vector3.UP*32.2))])}
