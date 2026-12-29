## Oil pan 4884385AE, gasket 4777994AF, pickup 4792304AC. The sealing face was
## traced on a photo flattened with the ten measured bedplate holes. Floor,
## ribs, walls, gussets, legs, plugs and filter pad were measured in five photos
## solved together on the rib grid, good to about 3 mm (gallery corner 5 mm).
## The floor climbs to the rear and lies level in the leaning engine. Wall
## thickness and the inner passages are estimates.
extends RefCounted

const MM := MeshKit.MM
const Pump = preload("res://scripts/parts/oil_pump.gd")
const Screw = preload("res://scripts/parts/flange_bolt.gd")
const CASTING := preload("res://assets/oil_pan.res")
const RAIL := -59.9                # underside of bedplate and pump
const GASKET := 2.0
const TOP := RAIL-GASKET
const SCREW_FACE := TOP-8.6
const PATTERN := [Vector2(-249.2,111.5),Vector2(-143.9,116.2),Vector2(-47.7,116.2),Vector2(48.1,116.1),
	Vector2(144.1,116.1),Vector2(201.45,69.05),Vector2(201.45,-69.05),Vector2(144.1,-116.1),Vector2(48.05,-116.1),
	Vector2(-47.75,-116.25),Vector2(-143.85,-116.3),Vector2(-243.0,-112.1),Vector2(-268.1,-21.8),Vector2(-257.6,26.9)]
## Lower ends of the two legs for the structural collar, rear and front.
const LEGS := [Vector3(183.3,-141.0,81.3),Vector3(183.3,-149.6,-81.3)]
const DRAIN := Vector3(11.4,-173.0,104.5)
const FILTER := Vector3(-143,-138.3,102.2)
## Threaded plugs that close the two drilled galleries and the cross hole.
const PLUGS := [[Vector3(-268.9,-156.2,82.4),Vector3.LEFT,11.6],[Vector3(-271.9,-122.8,82.2),Vector3.LEFT,11.0],
	[Vector3(-222.5,-154.2,105.6),Vector3.BACK,8.6]]
const PORTS := [Vector3(-247.4,85.4,10.0),Vector3(-255.3,50.2,7.4)]
const OUTER := [
	Vector2(-169.7,-129.5),Vector2(-200.4,-129.7),Vector2(-246.4,-129.1),Vector2(-251.1,-127.8),Vector2(-256.4,-125.1),Vector2(-260.0,-121.8),
	Vector2(-261.9,-118.4),Vector2(-272.5,-77.8),Vector2(-274.7,-68.1),Vector2(-275.4,-63.1),Vector2(-276.1,-51.2),Vector2(-276.4,-32.2),
	Vector2(-276.8,-29.3),Vector2(-278.1,-24.5),Vector2(-278.3,-21.6),Vector2(-276.4,-11.9),Vector2(-275.5,18.1),Vector2(-272.5,33.7),
	Vector2(-272.8,36.5),Vector2(-275.8,44.9),Vector2(-276.8,51.7),Vector2(-276.4,54.7),Vector2(-275.1,59.5),Vector2(-269.0,74.2),
	Vector2(-268.6,77.1),Vector2(-268.7,85.0),Vector2(-268.1,90.0),Vector2(-266.5,96.8),Vector2(-261.1,115.0),Vector2(-260.0,117.7),
	Vector2(-259.0,119.4),Vector2(-257.0,121.4),Vector2(-255.4,122.4),Vector2(-252.6,123.2),Vector2(-249.7,123.3),Vector2(-246.8,122.7),
	Vector2(-244.1,121.7),Vector2(-242.4,120.7),Vector2(-241.1,119.4),Vector2(-236.6,113.0),Vector2(-234.3,111.7),Vector2(-219.4,110.6),
	Vector2(-192.4,110.3),Vector2(-188.5,110.8),Vector2(-180.1,113.7),Vector2(-170.2,115.3),Vector2(-167.4,116.1),Vector2(-160.6,120.2),
	Vector2(-152.1,128.5),Vector2(-147.6,130.5),Vector2(-143.8,131.2),Vector2(-140.8,131.1),Vector2(-136.9,130.3),Vector2(-128.7,126.8),
	Vector2(-125.9,126.5),Vector2(-89.6,133.3),Vector2(-85.7,133.8),Vector2(-79.7,133.7),Vector2(-75.8,133.0),Vector2(-66.6,129.2),
	Vector2(-63.8,128.5),Vector2(-60.9,128.4),Vector2(-52.0,129.5),Vector2(-46.0,129.7),Vector2(-43.1,129.2),Vector2(-34.8,126.0),
	Vector2(-31.9,125.5),Vector2(-28.0,126.0),Vector2(-12.4,129.5),Vector2(3.0,133.7),Vector2(7.9,134.1),Vector2(12.9,133.8),
	Vector2(15.8,133.3),Vector2(25.2,130.0),Vector2(34.9,127.7),Vector2(37.8,127.6),Vector2(45.3,129.7),Vector2(50.3,129.9),
	Vector2(54.1,129.2),Vector2(62.5,126.1),Vector2(65.3,125.6),Vector2(68.1,126.2),Vector2(77.5,129.4),Vector2(87.2,131.8),
	Vector2(90.2,132.1),Vector2(99.0,130.6),Vector2(113.3,126.2),Vector2(124.0,124.3),Vector2(126.9,124.7),Vector2(141.8,130.2),
	Vector2(145.6,130.6),Vector2(150.2,129.0),Vector2(153.4,127.0),Vector2(155.1,124.7),Vector2(159.2,116.8),Vector2(161.0,114.5),
	Vector2(170.4,107.0),Vector2(186.1,91.7),Vector2(196.3,83.6),Vector2(198.9,82.3),Vector2(205.5,80.3),Vector2(207.0,79.3),
	Vector2(208.1,77.9),Vector2(210.4,72.4),Vector2(211.9,67.7),Vector2(215.2,54.1),Vector2(218.5,38.4),Vector2(220.4,2.5),
	Vector2(219.3,-35.5),Vector2(216.4,-54.2),Vector2(213.0,-69.8),Vector2(212.0,-72.6),Vector2(210.9,-74.2),Vector2(205.7,-80.1),
	Vector2(203.2,-81.5),Vector2(196.6,-83.7),Vector2(193.2,-85.7),Vector2(190.9,-87.5),Vector2(171.9,-112.0),Vector2(160.6,-123.2),
	Vector2(154.8,-127.1),Vector2(152.1,-128.3),Vector2(149.3,-129.1),Vector2(145.3,-129.7),Vector2(142.3,-129.8),Vector2(137.4,-129.2),
	Vector2(128.0,-126.2),Vector2(123.0,-126.1),Vector2(119.1,-126.7),Vector2(106.6,-130.0),Vector2(94.6,-131.1),Vector2(82.7,-129.9),
	Vector2(71.2,-126.7),Vector2(66.3,-126.1),Vector2(61.3,-126.2),Vector2(53.1,-129.5),Vector2(48.2,-130.3),Vector2(44.3,-130.0),
	Vector2(36.6,-128.0),Vector2(30.7,-127.4),Vector2(26.9,-128.1),Vector2(13.5,-132.2),Vector2(4.7,-133.9),Vector2(0.7,-134.2),
	Vector2(-5.3,-133.9),Vector2(-9.2,-133.3),Vector2(-17.0,-131.4),Vector2(-29.3,-127.4),Vector2(-35.2,-126.7),Vector2(-39.1,-127.1),
	Vector2(-44.5,-129.4),Vector2(-48.3,-129.9),Vector2(-52.2,-129.4),Vector2(-59.5,-126.6),Vector2(-64.4,-126.5),Vector2(-87.6,-132.4),
	Vector2(-91.6,-133.0),Vector2(-97.5,-133.3),Vector2(-100.5,-133.2),Vector2(-105.4,-132.3),Vector2(-110.2,-131.1),Vector2(-119.7,-127.8),
	Vector2(-127.5,-126.7),Vector2(-130.4,-126.8),Vector2(-137.0,-129.1),Vector2(-140.9,-129.7),Vector2(-144.8,-129.7),Vector2(-152.5,-127.7),
	Vector2(-158.4,-127.2),Vector2(-161.4,-127.5)]
const INNER := [
	Vector2(-140.1,-101.6),Vector2(-146.0,-102.2),Vector2(-149.8,-103.1),Vector2(-167.1,-110.8),Vector2(-170.9,-111.9),Vector2(-199.9,-112.2),
	Vector2(-219.8,-111.8),Vector2(-222.5,-110.8),Vector2(-224.9,-109.2),Vector2(-230.9,-102.6),Vector2(-233.9,-99.9),Vector2(-242.9,-96.0),
	Vector2(-247.2,-93.5),Vector2(-250.4,-89.8),Vector2(-252.8,-85.5),Vector2(-255.5,-76.9),Vector2(-260.5,-54.5),Vector2(-262.8,-45.8),
	Vector2(-263.2,-42.9),Vector2(-262.7,-37.0),Vector2(-258.3,-25.8),Vector2(-257.6,-23.0),Vector2(-257.8,-18.1),Vector2(-259.3,-12.4),
	Vector2(-259.8,-9.5),Vector2(-259.6,-3.5),Vector2(-259.0,0.4),Vector2(-257.8,5.2),Vector2(-255.6,9.6),Vector2(-253.1,12.7),
	Vector2(-247.2,18.0),Vector2(-244.5,22.1),Vector2(-243.4,24.9),Vector2(-241.6,31.6),Vector2(-236.2,43.4),Vector2(-235.4,46.2),
	Vector2(-235.1,50.2),Vector2(-235.8,63.1),Vector2(-234.5,67.8),Vector2(-224.9,85.3),Vector2(-221.8,89.2),Vector2(-218.8,91.5),
	Vector2(-213.1,92.8),Vector2(-200.2,93.9),Vector2(-182.8,98.4),Vector2(-163.0,101.2),Vector2(-142.0,102.2),Vector2(-128.1,103.4),
	Vector2(-97.7,109.4),Vector2(-83.2,113.4),Vector2(-79.3,114.0),Vector2(-73.4,113.6),Vector2(-69.6,112.7),Vector2(-54.6,102.9),
	Vector2(-52.0,101.6),Vector2(-50.1,101.3),Vector2(-43.3,102.4),Vector2(-32.0,106.3),Vector2(-12.4,110.1),Vector2(4.0,114.6),
	Vector2(13.9,116.0),Vector2(16.8,116.1),Vector2(19.6,115.3),Vector2(27.5,111.1),Vector2(35.6,105.3),Vector2(38.1,103.8),
	Vector2(42.8,102.2),Vector2(46.7,101.7),Vector2(52.7,101.9),Vector2(55.6,102.5),Vector2(74.2,109.7),Vector2(86.8,113.0),
	Vector2(94.6,114.4),Vector2(100.6,114.6),Vector2(114.2,111.4),Vector2(134.4,102.9),Vector2(150.9,99.1),Vector2(159.4,96.1),
	Vector2(162.0,94.8),Vector2(164.9,92.2),Vector2(176.6,78.5),Vector2(190.2,60.0),Vector2(199.2,50.6),Vector2(200.8,48.1),
	Vector2(203.3,42.7),Vector2(204.2,39.9),Vector2(204.5,36.9),Vector2(205.0,0.9),Vector2(203.9,-40.0),Vector2(203.3,-44.9),
	Vector2(202.0,-47.5),Vector2(197.9,-53.1),Vector2(185.3,-67.3),Vector2(172.3,-85.0),Vector2(161.7,-95.7),Vector2(157.6,-98.3),
	Vector2(151.0,-100.5),Vector2(146.1,-101.5),Vector2(130.2,-103.4),Vector2(111.3,-104.4),Vector2(108.6,-105.4),Vector2(99.1,-110.9),
	Vector2(96.4,-111.6),Vector2(92.5,-111.4),Vector2(83.6,-110.2),Vector2(59.1,-105.3),Vector2(49.4,-102.7),Vector2(45.6,-102.6),
	Vector2(36.9,-104.6),Vector2(14.4,-113.1),Vector2(5.7,-115.4),Vector2(1.8,-116.0),Vector2(-5.1,-115.3),Vector2(-15.7,-112.6),
	Vector2(-26.6,-111.9),Vector2(-31.5,-110.9),Vector2(-35.0,-109.3),Vector2(-40.6,-104.0),Vector2(-43.3,-102.8),Vector2(-47.1,-102.0),
	Vector2(-51.0,-102.2),Vector2(-54.8,-103.3),Vector2(-63.4,-108.3),Vector2(-67.0,-109.8),Vector2(-77.8,-112.0),Vector2(-83.7,-112.5),
	Vector2(-89.6,-111.8),Vector2(-124.4,-102.8)]


static func gasket() -> ArrayMesh:
	var holes := [PackedVector2Array(INNER)]
	for p in PATTERN: holes.append(MeshKit.circle(3.5,p,20))
	for p in PORTS: holes.append(MeshKit.circle(p.z+.6,Vector2(p.x,p.y),32))
	return MeshKit.merge([[BlockHead._drilled(PackedVector2Array(OUTER),holes,GASKET),
		Transform3D(BlockHead.FLAT,Vector3.UP*(RAIL-GASKET*.5)*MM)]])


static func plugs() -> ArrayMesh:
	var parts := []
	for row in PLUGS:
		var r: float = row[2]-.05
		var body := [[BlockHead._drilled(MeshKit.circle(r,Vector2.ZERO,40),[MeshKit.circle(r*.62,Vector2.ZERO,6)],6),
			Transform3D(BlockHead.FLAT,Vector3.DOWN*3.4*MM)],
			[BlockHead._drilled(MeshKit.circle(r,Vector2.ZERO,40),[],4),Transform3D(BlockHead.FLAT,Vector3.DOWN*8.4*MM)]]
		parts.append([MeshKit.merge(body),Transform3D(Basis(Quaternion(Vector3.UP,row[1])),Vector3(row[0])*MM)])
	return MeshKit.merge(parts)


## Inlet tube with one screw, a drawn bell and a wire screen, as in the
## factory parts drawing. Its route beside the balance shafts and the place
## of the screen over the sloping floor are estimates.
const BELL := Vector3(-52,-175.5,-59)
const BELL_TILT := 0.0
const TUBE_R := 10.85


static func pickup() -> Dictionary:
	var port := Pump.PICKUP
	var tube := []
	var up := Vector3.UP.rotated(Vector3.RIGHT,-BELL_TILT)
	var neck := BELL+up*24
	var path := PackedVector3Array([port+Vector3.UP*9.5,port+Vector3.DOWN*9])
	MeshKit.append_bend(path,Vector3(-237.5,-88,-52),Vector3(-239,-139,-86),Vector3(-190,-144.5,-86))
	path.append(Vector3(-110,-145,-85))
	MeshKit.append_bend(path,Vector3(-74,-145.5,-85),neck+up*16+Vector3(-4,2,-8),neck+up*3)
	path.append(neck)
	for r in [TUBE_R,TUBE_R-1.6]: tube.append([MeshKit.tube(path,r,28,false),Transform3D.IDENTITY])
	var flange := MeshKit.circle(16.2,Vector2.ZERO,28)
	flange.append_array(MeshKit.circle(9.2,Vector2(0,-22.5),20))
	flange = Geometry2D.convex_hull(flange)
	flange.resize(flange.size()-1)
	tube.append([BlockHead._drilled(flange,[MeshKit.circle(TUBE_R-.05,Vector2.ZERO,32),MeshKit.circle(3.3,Vector2(0,-22.5),20)],4),
		Transform3D(BlockHead.FLAT,(port+Vector3.DOWN*2)*MM)])
	tube.append(Screw.place(Screw.make(6,1,14,5.2,6.5,true),Pump.PICKUP_SCREW+Vector3.DOWN*4,Vector3.DOWN))
	var seat := Transform3D(Basis(Vector3.RIGHT,-BELL_TILT),BELL*MM)
	tube.append([MeshKit.lathe(PackedVector2Array([Vector2(TUBE_R-.1,25),Vector2(TUBE_R-.1,21),Vector2(13.5,16.5),Vector2(20,11.8),
		Vector2(29,8.2),Vector2(32.4,4.6),Vector2(33.4,1.2),Vector2(33.4,-1.2),Vector2(31.2,-1.6),Vector2(31.2,-.6),
		Vector2(32.2,.6),Vector2(31.2,4),Vector2(28.2,7),Vector2(19.4,10.4),Vector2(12.4,15.4),Vector2(9.4,20.6),
		Vector2(9.4,25),Vector2(TUBE_R-.1,25)]),56),seat])
	var screen := []
	for i in range(-14,15):
		var q := i*2.15
		var half := sqrt(maxf(0,31.4*31.4-q*q))
		screen.append([MeshKit.box(Vector3(half*2,.42,.42),Vector3(0,0,q)),seat])
		screen.append([MeshKit.box(Vector3(.42,.42,half*2),Vector3(q,.4,0)),seat])
	var ring := MeshKit.circle(1.45,Vector2(TUBE_R+.9,0),14)
	ring.append(ring[0])
	return {"tube":MeshKit.merge(tube),"screen":MeshKit.merge(screen),
		"seal":MeshKit.merge([[MeshKit.lathe(ring,36),Transform3D(Basis(),(port+Vector3.UP*4.8)*MM)]])}
