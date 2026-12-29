## Cylinder head 04667086AC with its bearing caps, late aluminum cover and the
## parts bolted on top. The casting, screw holes and end faces follow
## measurements of a real head. The cover outline is FSM 9-122 Fig. 39 fitted
## to those holes, its shape comes from photos solved on the same holes and
## on the measured coolant housing. Heights are good to about 2 mm.
extends RefCounted

const MM := MeshKit.MM
const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const HEAD := preload("res://assets/head.res")
const COVER := preload("res://assets/cam_cover.res")
const COVER_GASKET := preload("res://assets/cover_gasket.res")
const CAP := preload("res://assets/cam_cap.res")
const END_CAP := preload("res://assets/cam_cap_end.res")
const FRONT_CAP := preload("res://assets/cam_cap_front.res")
const REAR_CAP := preload("res://assets/cam_cap_rear.res")
const DECK := 238.85
const RAIL := 376.45                       # split line of the cam bearings
const CAM_Z := [-65.25,65.05]
const WELL_Z := 1.2                        # spark plug axis
const LEAN := .173                         # slope of the front deck

## Threads, (x,z). Caps 2-5 on both shafts and 6 on the exhaust shaft are alike.
const CAP_X := [-144.0,-48.0,48.0,144.0]
const CAP_SPAN := 18.65
const CAP_SEAT := 19.2
const END_CAP_X := 215.1
const FRONT_BOLTS := [Vector2(-215.2,-85.0),Vector2(-213.2,-45.1),Vector2(-213.25,45.35),Vector2(-215.0,85.35)]
const REAR_BOLTS := [Vector2(215.1,-85.35),Vector2(217.3,-45.15)]
const REAR_ARM := Vector2(200.5,-2.05)
const LARGE_SEAT := 21.0
const ARM_SEAT := 10.0                      # low enough for the channel of the head cover
const HEAD_BOLTS := [Vector2(-192,-50.1),Vector2(-96,-50.1),Vector2(0,-50.1),Vector2(96,-50.1),Vector2(192,-50.1),
	Vector2(-192,50.0),Vector2(-96,50.0),Vector2(0,50.0),Vector2(96,50.0),Vector2(192,50.0)]
const HEAD_SEAT := 302.6

## Head cover screws in the order of FSM 9-122 Fig. 42: 8, 3, 9, 6, 2, 7, 4, 1, 5.
const COVER_SCREWS := [Vector2(-192.2,-103.15),Vector2(-.2,-103.25),Vector2(191.9,-103.4),Vector2(-192.2,102.95),
	Vector2(-.1,102.8),Vector2(192.0,102.8),Vector2(-174.0,-.15),Vector2(77.7,-.3),Vector2(237.75,14.05)]
const COVER_ORDER := [8,3,9,6,2,7,4,1,5]
const COVER_STUDS := [0,2,8]               # double ended: two harness clips and the coolant line, 9-121 Figs. 37, 38
const STUD_TOP := [25.7,36.2]              # above the isolator: under the trim cover, and beside the coil pack (8W - 91 Figs. 16 and 17)
const COVER_EAR := 11.0                     # seat of all nine screws; the two in the middle stand in pockets of the 21 mm high channel
const WELL_RIM := 47.0
const WELL_BORE := 12.4
const REAR_DECK := 31.4                    # top of the four coil bosses, 8W - 91 Figs. 15 and 16
const COIL_STUD := Vector2(34.2,38.7)
const COIL := Vector3(0,RAIL+REAR_DECK,69.7)
const COIL_TOWER := Vector3(63.0,54.5,17.7) # tip of a terminal from the middle of the coil's base
const PCV := Vector3(-200.0,RAIL+64.0,.3)
const PCV_BORE := 8.45
const FILLER := Vector3(-181.2,RAIL+54.4,-53.4)
const FILLER_RIM := 6.6
const FILLER_LIP := FILLER+Vector3(0,.98536,-.17047)*FILLER_RIM   # along up()
const BREATHER := Vector3(207.0,RAIL+49.6,-65.5)
const BREATHER_TIP := 225.4

## Intake and exhaust screws, (x,y).
const INTAKE_BOLTS := [Vector2(-187.7,330.5),Vector2(-89.1,272.85),Vector2(.1,307.4),Vector2(89.1,272.9),Vector2(186.1,319.9)]
const EXHAUST_BOLTS := [Vector2(-177.4,307.4),Vector2(-110.65,307.4),Vector2(-177.6,249.85),Vector2(-14.9,307.4),Vector2(-81.5,250.05),
	Vector2(15.4,307.35),Vector2(81.1,249.55),Vector2(111.0,307.3),Vector2(177.4,307.15),Vector2(177.3,249.7)]
const INTAKE_FACE := -93.1
const EXHAUST_FACE := 93.15

## Cam sensor register at the back of the intake shaft: seat face and both screws from the shaft axis (-z,y).
const SENSOR_FACE := 245.3
const SENSOR_BORE := 21.3
const SENSOR_EYES := [Vector2(32.0,-9.55),Vector2(-32.0,9.55)]


static func up() -> Vector3:
	return Vector3(0,1,-LEAN).normalized()


static func deck_height(z: float) -> float:
	return RAIL+55.8+LEAN*(z+45.0)


static func caps() -> ArrayMesh:
	var parts := []
	for z:float in CAM_Z:
		for x:float in CAP_X: parts.append([CAP,Transform3D(Basis(),Vector3(x,0,z)*MM)])
	parts.append([END_CAP,Transform3D(Basis(),Vector3(END_CAP_X,0,CAM_Z[1]+.2)*MM)])
	return MeshKit.merge(parts)


static func _placed(mesh: ArrayMesh, x: float, y: float, z: float) -> Array:
	return Bolt.place(mesh,Vector3(x,y,z),Vector3.UP)


## Screws of the bearing caps, 6100918 and 6505429AA.
static func cap_screws() -> ArrayMesh:
	var small := Bolt.make(6,1,35,6.0,6.6)
	var large := Bolt.make(8,1.25,40,7.8,8.6)
	var parts := []
	for z:float in CAM_Z:
		for x:float in CAP_X:
			for s in [-1,1]: parts.append(_placed(small,x,RAIL+CAP_SEAT,z+s*CAP_SPAN))
	for s in [-1,1]: parts.append(_placed(small,END_CAP_X,RAIL+CAP_SEAT,CAM_Z[1]+.2+s*CAP_SPAN))
	parts.append(_placed(Bolt.make(6,1,25,6.0,6.6),REAR_ARM.x,RAIL+ARM_SEAT,REAR_ARM.y))
	for p:Vector2 in FRONT_BOLTS+REAR_BOLTS: parts.append(_placed(large,p.x,RAIL+LARGE_SEAT,p.y))
	# Hollow sleeves that locate the front bridge.
	var sleeve := MeshKit.lathe(PackedVector2Array([Vector2(4.6,-6.5),Vector2(5.6,-6.5),Vector2(6.0,-6),Vector2(6.0,6),Vector2(5.6,6.5),
		Vector2(4.6,6.5),Vector2(4.6,-6.5)]),32)
	for p:Vector2 in [FRONT_BOLTS[0],FRONT_BOLTS[3]]: parts.append([sleeve,Transform3D(Basis(),Vector3(p.x,RAIL,p.y)*MM)])
	return MeshKit.merge(parts)


## Cylinder head screws 6504033 on the lands in the cam box.
static func head_screws() -> ArrayMesh:
	var screw := Bolt.make(11,1.5,146,10,10.8)
	var parts := []
	for p:Vector2 in HEAD_BOLTS:
		parts.append(_placed(screw,p.x,306.0 if p.x>190 and p.y<0 else HEAD_SEAT,p.y))
	return MeshKit.merge(parts)


## Screwed-in gallery plugs and the two 1.25 in cup plugs 4556020AB.
static func plugs() -> ArrayMesh:
	var parts := []
	var plug := MeshKit.merge([
		[MeshKit.lathe(PackedVector2Array([Vector2(3.4,3.2),Vector2(9.2,3.2),Vector2(10.1,2.4),Vector2(10.1,.6),Vector2(9.6,0),Vector2(7.8,0),
			Vector2(7.8,-13),Vector2(7.2,-13.8),Vector2(0,-13.8),Vector2(0,-3),Vector2(3.4,-3),Vector2(3.4,3.2)]),36)],
		[BlockHead._drilled(MeshKit.circle(6.2,Vector2.ZERO,36),[MeshKit.circle(4.6,Vector2.ZERO,6)],5.6),
			Transform3D(BlockHead.FLAT,Vector3.UP*.5*MM)]])
	for q in [[Vector3(-222.8,331.6,-28.9),Vector3.LEFT],[Vector3(-222.8,331.5,29.4),Vector3.LEFT],[Vector3(222.8,332.1,-29.2),Vector3.RIGHT],
			[Vector3(222.8,332.0,28.75),Vector3.RIGHT]]:
		parts.append([plug,Transform3D(Basis(Quaternion(Vector3.UP,q[1])),q[0]*MM)])
	var cup := MeshKit.lathe(PackedVector2Array([Vector2(0,-9.6),Vector2(13.4,-9.6),Vector2(15.0,-9.1),Vector2(15.85,-7.4),Vector2(15.85,-1.6),
		Vector2(15.6,-1.2),Vector2(14.9,-1.2),Vector2(14.5,-1.5),Vector2(14.5,-6.6),Vector2(14.0,-7.8),Vector2(12.8,-8.3),Vector2(0,-8.3)]),56)
	for s in [-1,1]:
		parts.append([cup,Transform3D(Basis(Vector3.BACK,-s*PI/2),Vector3(s*214.0,265.6,-6.9 if s<0 else -6.6)*MM)])
	return MeshKit.merge(parts)


## Half round plug 4884880AA in the open end of the exhaust shaft. Flat side
## up, level with the rail. The rib pattern follows FSM Fig. 41.
static func half_plug() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 12.3 mm thick in the scan of the head; the shaft's end flange stops 1.3 mm short of it.
	var profile := [Vector2(19.6,230.8),Vector2(21.2,231.3),Vector2(21.2,233.2),Vector2(20.1,233.6),Vector2(20.1,235.2),Vector2(21.2,235.6),
		Vector2(21.2,237.6),Vector2(20.1,238.0),Vector2(20.1,239.4),Vector2(21.2,239.8),Vector2(21.2,242.5),Vector2(20.4,243.1)]
	st.set_smooth_group(-1)
	var c := Vector3(0,RAIL,CAM_Z[1])
	var last := PackedVector3Array()
	for p:Vector2 in profile:
		var ring := PackedVector3Array()
		for i in 33:
			var a := PI+PI*i/32.0
			ring.append(c+Vector3(p.y,sin(a)*p.x,cos(a)*p.x))
		if not last.is_empty(): BlockHead._strip(st,ring,last,false)
		last=ring
	for face in [0,-1]:
		var p:Vector2 = profile[face]
		for i in 32:
			var tri := [c+Vector3(p.y,0,0)]
			for j in [i,i+1]: tri.append(c+Vector3(p.y,sin(PI+PI*j/32.0)*p.x,cos(PI+PI*j/32.0)*p.x))
			if face==0: tri.reverse()
			for v in tri: st.add_vertex(v*MM)
	var top := PackedVector3Array()
	var low := PackedVector3Array()
	for p:Vector2 in profile:
		top.append(c+Vector3(p.y,0,p.x))
		low.append(c+Vector3(p.y,0,-p.x))
	BlockHead._strip(st,top,low,false)
	return MeshKit._finish(st)


## Four tube seals 4621851AB under the cover's wells.
static func well_seals() -> ArrayMesh:
	var ring := MeshKit.lathe(PackedVector2Array([Vector2(13.0,.05),Vector2(18.9,.05),Vector2(19.3,1.0),Vector2(19.3,7.6),Vector2(18.7,8.8),
		Vector2(14.6,8.8),Vector2(14.2,7.6),Vector2(14.2,2.6),Vector2(13.0,1.6),Vector2(13.0,.05)]),48)
	var parts := []
	for x:float in CAP_X: parts.append([ring,Transform3D(Basis(),Vector3(x,RAIL,WELL_Z)*MM)])
	return MeshKit.merge(parts)


static func screw_seat(i: int) -> Vector3:
	var p: Vector2 = COVER_SCREWS[i]
	return Vector3(p.x,RAIL+COVER_EAR,p.y)


## Cover screws 6508498AA, M6x33 with a rubber isolator. Three are double
## ended studs. The isolator height is an estimate.
static func cover_screws() -> ArrayMesh:
	var screw := Bolt.make(6,1,33,6.2,7.2)
	var collar := MeshKit.lathe(PackedVector2Array([Vector2(3.1,-4.6),Vector2(4.5,-4.6),Vector2(4.5,3.4),Vector2(3.1,3.4),Vector2(3.1,-4.6)]),24)
	var studs := STUD_TOP.map(func(top: float) -> ArrayMesh:
		var tall := top-6.0
		return MeshKit.merge([[Bolt.thread(3,1,0,tall,16)],[MeshKit.lathe(PackedVector2Array([Vector2(0,tall-1.4),Vector2(2.46,tall-1.4),Vector2(1.9,tall),Vector2(0,tall)]),16)]]))
	var parts := []
	for i in COVER_SCREWS.size():
		var s := screw_seat(i)+Vector3.UP*4.7
		parts.append(_placed(screw,s.x,s.y,s.z))
		parts.append([collar,Transform3D(Basis(),(s+Vector3.DOWN*3.5)*MM)])
		if i in COVER_STUDS: parts.append([studs[1 if i==8 else 0],Transform3D(Basis(),(s+Vector3.UP*6.0)*MM)])
	return MeshKit.merge(parts)


static func isolators() -> ArrayMesh:
	var ring := MeshKit.lathe(PackedVector2Array([Vector2(4.6,0),Vector2(8.6,0),Vector2(8.8,.8),Vector2(8.2,3.6),Vector2(7.4,4.6),Vector2(4.6,4.6),
		Vector2(4.6,0)]),28)
	var parts := []
	for i in COVER_SCREWS.size(): parts.append([ring,Transform3D(Basis(),screw_seat(i)*MM)])
	return MeshKit.merge(parts)


## Hose nipple pressed into the end of the breather boss.
static func breather_nipple() -> ArrayMesh:
	var a := BREATHER.x
	var tube := PackedVector2Array([Vector2(3.4,a-14),Vector2(4.85,a-14),Vector2(4.85,a+.4),Vector2(6.6,a+.4),Vector2(6.6,a+1.8),Vector2(4.6,a+2.0),
		Vector2(4.6,BREATHER_TIP-5.6),Vector2(5.5,BREATHER_TIP-4.0),Vector2(5.5,BREATHER_TIP-3.2),Vector2(4.4,BREATHER_TIP),Vector2(3.4,BREATHER_TIP),
		Vector2(3.4,a-14)])
	return MeshKit.merge([[MeshKit.lathe(tube,32),Transform3D(RotatingParts.y_to_x(),Vector3(0,BREATHER.y,BREATHER.z)*MM)]])


## Raised lettering on the front deck. The font holds the letters of the
## cover itself, drawn over three straightened photos to about .3 mm. Both
## lines are one typeface, 17.8 and 9.4 mm tall. The place on the deck comes
## from three other views that were solved on the cover screws.
static func lettering(line: int) -> Dictionary:
	var mesh := TextMesh.new()
	mesh.font = preload("res://assets/fonts/HeadCover24-Regular.otf")
	mesh.text = "2.4L TURBO" if line == 0 else "16 VALVE TWIN CAM"
	mesh.font_size = 128
	mesh.pixel_size = MM
	mesh.depth = 0.0025
	mesh.curve_step = 1.0
	var box := mesh.get_aabb()
	var center := box.get_center()
	# Round letters run .5 mm past the others at the top and the bottom.
	var area := Rect2(-143.0,-58.87,269.1,18.85) if line == 0 else Rect2(-129.4,-73.47,241.2,9.7)
	var mid := area.get_center()
	var n := up()
	var basis := Basis(Vector3.RIGHT*(area.size.x*MM/box.size.x),Vector3.RIGHT.cross(n)*-(-1.0)*(area.size.y*MM/box.size.y),n)
	var anchor := Vector3(mid.x,deck_height(mid.y)+.7,mid.y)
	return {"mesh":mesh,"xf":Transform3D(basis,anchor*MM-basis*Vector3(center.x,center.y,0))}


## Multi-layer steel gasket 4884443AD. Outline and passages follow the
## measured deck, the metering holes are read from gasket photos.
static func gasket() -> ArrayMesh:
	var edge := MeshKit.rounded_rect(421,137,9)
	for i in edge.size(): edge[i]+=Vector2(-.5,-.1)
	for x in [-95.7,.1,95.8]:
		edge=Geometry2D.merge_polygons(edge,Geometry2D.offset_polygon(PackedVector2Array([Vector2(x-13,68.7),Vector2(x+13,68.7),Vector2(x+4,78),Vector2(x-4,78)]),
			8.4,Geometry2D.JOIN_ROUND)[0])[0]
	edge=Geometry2D.merge_polygons(edge,PackedVector2Array([Vector2(73,-66),Vector2(80,-70),Vector2(86.2,-76.1),Vector2(95.4,-84.2),Vector2(103.2,-87.4),
		Vector2(110.3,-86.8),Vector2(116.8,-81),Vector2(122.6,-71.8),Vector2(130,-66)]))[0]
	var holes := []
	for c in 4:
		var x := RotatingParts.cyl_x(c)
		holes.append(MeshKit.circle(45.5,Vector2(x,0),128))
		for s in [-1.0,1.0]:
			holes.append(MeshKit.circle(2.4,Vector2(x+s*26,-53.5),12))
			holes.append(MeshKit.circle(2.1,Vector2(x+s*24.4,54.6),12))
	for p:Vector2 in HEAD_BOLTS:
		var pin := p.distance_to(Vector2(-192,50))<1 or p.distance_to(Vector2(192,-50.1))<1
		holes.append(MeshKit.circle(8.0 if pin else 6.4,p,24))
	for s in [-1.0,1.0]:
		for z in [-28.5,26.5]: holes.append(BlockHead._at(MeshKit.rounded_rect(6,10,2,3),Vector2(s*194,z)))
	for x in [-95.9,.1,96.0]:
		holes.append(MeshKit.circle(6.4,Vector2(x-.1,68.7),20))
		holes.append(BlockHead._at(MeshKit.rounded_rect(4,9.6,1.9,3),Vector2(x,-30.4)))
		holes.append(MeshKit.circle(1.6,Vector2(x,30.5),12))
	holes.append(BlockHead._at(MeshKit.rounded_rect(14,10,4.5,4),Vector2(104,-70)))
	var t := BlockHead.GASKET_THICKNESS
	var parts := [[BlockHead._drilled(BlockHead._flange_boundary(edge),holes,t),Transform3D(BlockHead.FLAT,Vector3.UP*(DECK-t*.5)*MM)]]
	var lip := MeshKit.lathe(PackedVector2Array([Vector2(44.25,-t*.5),Vector2(45.5,-t*.5),Vector2(45.5,t*.5),Vector2(44.25,t*.5),Vector2(44.25,-t*.5)]),128,false)
	for c in 4: parts.append([lip,Transform3D(Basis(),Vector3(RotatingParts.cyl_x(c),DECK-t*.5,0)*MM)])
	return MeshKit.merge(parts)


## Spark plug RE14MCC5: M14 thread 25 mm up to a taper seat, 16 mm hex.
## y = 0 is the end of the thread, level with the chamber roof. The seat
## height comes from the reach. Insulator ribs and terminal are estimates.
const PLUG_END := 254.5


static func spark_plug() -> Dictionary:
	var thread_root := 6.3
	var metal := [
		[MeshKit.lathe(PackedVector2Array([Vector2(5.2,1.2),Vector2(5.4,0),Vector2(6.0,0),Vector2(thread_root,.6),Vector2(thread_root,22.4),
			Vector2(6.0,23.2),Vector2(6.0,24.2),Vector2(7.25,24.8),Vector2(8.9,27.6),Vector2(8.9,29.0),Vector2(0,29.0),Vector2(0,20),
			Vector2(4.6,18),Vector2(5.2,1.2)]),40)],
		[Bolt.thread(6.98,1.25,.5,22.6,40)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,28.6),Vector2(8.6,28.6),Vector2(9.24,29.4),Vector2(9.24,40.2),Vector2(8.5,41.0),Vector2(0,41.0)]),6,false)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,40.6),Vector2(7.6,40.6),Vector2(7.6,43.2),Vector2(6.8,44.2),Vector2(5.6,44.4),Vector2(0,44.4)]),32)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,-3.9),Vector2(1.25,-3.9),Vector2(1.25,-1.0),Vector2(0,-1.0)]),20)],
		[MeshKit.lathe(PackedVector2Array([Vector2(0,71.6),Vector2(2.6,71.6),Vector2(2.6,72.4),Vector2(3.2,73.0),Vector2(3.2,75.4),Vector2(2.6,76.2),
			Vector2(3.1,76.9),Vector2(3.1,78.4),Vector2(2.2,79.2),Vector2(0,79.2)]),24)]]
	var strap := PackedVector3Array([Vector3(5.7,.4,0),Vector3(5.7,-2.6,0)])
	MeshKit.append_bend(strap,Vector3(5.7,-4.6,0),Vector3(4.9,-5.6,0),Vector3(3.0,-5.7,0))
	strap.append(Vector3(-1.3,-5.7,0))
	metal.append([MeshKit.sweep(strap,1.35,.65,6,12,true,null,Vector3.BACK)])
	var nose := MeshKit.lathe(PackedVector2Array([Vector2(1.25,-1.6),Vector2(1.9,-1.5),Vector2(2.5,-.6),Vector2(4.0,12),Vector2(4.5,19),Vector2(0,19),
		Vector2(0,-1.2),Vector2(1.25,-1.6)]),28)
	var body := PackedVector2Array([Vector2(0,44.0),Vector2(5.45,44.0),Vector2(5.45,50.5)])
	for k in 4:
		var y := 51.0+k*3.6
		body.append_array(PackedVector2Array([Vector2(5.0,y),Vector2(5.5,y+1.0),Vector2(5.5,y+2.2),Vector2(5.0,y+3.0)]))
	body.append_array(PackedVector2Array([Vector2(5.1,66),Vector2(4.9,70.6),Vector2(4.1,71.8),Vector2(0,71.8)]))
	return {"metal":MeshKit.merge(metal),"ceramic":MeshKit.merge([[nose],[MeshKit.lathe(body,32)]])}


static func coil_tower(c: int) -> Vector3:
	var rear := c == 0 or c == 3
	return COIL+Vector3(-COIL_TOWER.x if c<2 else COIL_TOWER.x,COIL_TOWER.y,COIL_TOWER.z if rear else -COIL_TOWER.z)


## The outer leads bend straight down to cylinders 1 and 4, the inner ones
## double back to 2 and 3, as in the engine bay photos.
static func lead_path(c: int) -> PackedVector3Array:
	var tip := coil_tower(c)
	var s := signf(tip.x)
	var path := PackedVector3Array([tip+Vector3.RIGHT*s*41.0])
	var end := Vector3(RotatingParts.cyl_x(c),RAIL+WELL_RIM+14.7,WELL_Z)
	if c==0 or c==3:
		var mid := Vector3(s*137.0,tip.y+3.0,67.0)
		MeshKit.append_bend(path,path[0]+Vector3.RIGHT*s*17.0,mid-Vector3(s*9.0,1.0,-13.0),mid)
		MeshKit.append_bend(path,mid+Vector3(s*7.0,1.0,-20.0),end+Vector3(-s*1.0,31.0,3.0),end)
	else:
		var turn := Vector3(s*119.0,tip.y-1.0,43.0)
		MeshKit.append_bend(path,path[0]+Vector3.RIGHT*s*12.0,turn+Vector3(s*1.0,1.0,8.0),turn)
		var back := Vector3(s*84.0,RAIL+76.0,20.0)
		MeshKit.append_bend(path,turn+Vector3(-s*1.0,-1.0,-11.0),back+Vector3(s*17.0,4.0,6.0),back)
		MeshKit.append_bend(path,back+Vector3(-s*18.0,-4.0,-7.0),end+Vector3(s*3.0,17.0,1.0),end)
	return path


## Waste spark coil 4609103AC on four studs. Hole pattern 68.4 x 77.4 mm.
static func coil() -> Dictionary:
	var pack := []
	var hardware := []
	var terminals := []
	var wires := []
	var rubber := []
	var flat := BlockHead.FLAT
	for layer in [Vector4(78,92.5,35.4,17.9),Vector4(79.4,94,1.6,31.0)]:
		pack.append(MeshKit.plate(MeshKit.rounded_rect(layer.x,layer.y,8.4),layer.z,Transform3D(flat,COIL+Vector3.UP*layer.w)))
	for x in [-1,1]:
		for z in [-1,1]:
			var foot := COIL+Vector3(x*COIL_STUD.x,0,z*COIL_STUD.y)
			pack.append([MeshKit.frame_plate(MeshKit.circle(8.7),MeshKit.circle(5.2),36.0),Transform3D(flat,(foot+Vector3.UP*18.1)*MM)])
			hardware.append([MeshKit.frame_plate(MeshKit.circle(5.2),MeshKit.circle(3.3),36.6),Transform3D(flat,(foot+Vector3.UP*18.35)*MM)])
			hardware.append(Bolt.place(Bolt.make(6,1,50,5.6,6.2),foot+Vector3.UP*36.7,Vector3.UP))
	for z in [-COIL_TOWER.z,COIL_TOWER.z]:
		pack.append([MeshKit.sweep(PackedVector3Array([COIL+Vector3(-26,48.4,z),COIL+Vector3(26,48.4,z)]),15.6,14.4,3.0,32),Transform3D.IDENTITY])
		pack.append(MeshKit.plate(MeshKit.rounded_rect(27,28,4),15,Transform3D(flat,COIL+Vector3(0,57.4,z))))
		for s in [-1.0,1.0]:
			pack.append(MeshKit.plate(MeshKit.rounded_rect(10,17,2),22,Transform3D(flat,COIL+Vector3(s*26,49.5,z))))
	pack.append(MeshKit.plate(MeshKit.rounded_rect(30,12,2),20,Transform3D(flat,COIL+Vector3(0,44.0,0))))
	# Three-pin socket at the transmission end.
	var socket := COIL+Vector3(51.5,21.4,0)
	var side := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
	pack.append([MeshKit.frame_plate(MeshKit.rounded_rect(24.3,13.6,3),MeshKit.rounded_rect(20.6,9.8,2.3),26),Transform3D(side,socket*MM)])
	pack.append([MeshKit.box(Vector3(2.0,9.6,20.4),socket+Vector3(-11,0,0)),Transform3D.IDENTITY])
	for z in [-3.7,3.7]: pack.append([MeshKit.box(Vector3(15,2.2,1.6),socket+Vector3(1,7.7,z)),Transform3D.IDENTITY])
	for z in [-5.4,0.0,5.4]: terminals.append([MeshKit.box(Vector3(15,1.0,1.5),socket+Vector3(-4,0,z)),Transform3D.IDENTITY])
	var tower := MeshKit.lathe(PackedVector2Array([Vector2(0,-6),Vector2(6.4,-6),Vector2(6.0,0),Vector2(5.1,26),Vector2(3,26),Vector2(0,24)]),32)
	var terminal := MeshKit.lathe(PackedVector2Array([Vector2(0,-6),Vector2(3,-6),Vector2(3,2.2),Vector2(2.4,2.9),Vector2(3,3.7),Vector2(3,6.6),Vector2(2.2,8.0),Vector2(0,8.0)]),24)
	var boot := MeshKit.lathe(PackedVector2Array([Vector2(5.5,-8),Vector2(8.0,-8),Vector2(8.4,-7.3),Vector2(8.4,14),Vector2(7.6,15),Vector2(7.4,26),
		Vector2(6.6,27),Vector2(6.3,44),Vector2(5.6,45),Vector2(3.5,45),Vector2(3.5,9),Vector2(5.5,8),Vector2(5.5,-8)]),32)
	var rim := RAIL+WELL_RIM
	var depth := rim-(PLUG_END+44.0)
	# Disc, neck and the lip that closes over the rim, from the photos of three engines.
	var plug_boot := MeshKit.lathe(PackedVector2Array([Vector2(5.8,-depth),Vector2(8.6,-depth),Vector2(9.0,-depth+4),Vector2(9.0,-34),Vector2(10.6,-30),
		Vector2(10.6,-4),Vector2(12.2,-2),Vector2(12.2,.12),Vector2(14.5,.12),Vector2(14.8,-4.0),Vector2(17.6,-4.0),Vector2(18.3,-2.8),Vector2(18.3,1.6),
		Vector2(17.4,4.2),Vector2(13.6,5.6),Vector2(12.6,7.4),Vector2(12.6,9.0),Vector2(15.6,9.4),Vector2(16.2,10.2),Vector2(16.0,15.6),Vector2(15.0,17.0),
		Vector2(6.4,17.2),Vector2(5.4,18.4),Vector2(5.0,23.8),Vector2(3.4,24.4),Vector2(0,24.4),Vector2(0,-depth+36),Vector2(5.8,-depth+36),Vector2(5.8,-depth)]),40)
	for c in 4:
		var tip := coil_tower(c)
		var s := signf(tip.x)
		tip.x -= s*8.0
		var basis := Basis(Vector3.BACK,-PI*.5*s)
		pack.append([tower,Transform3D(basis,(tip-Vector3.RIGHT*s*26)*MM)])
		terminals.append([terminal,Transform3D(basis,tip*MM)])
		rubber.append([boot,Transform3D(basis,(tip+Vector3.RIGHT*s*4.0)*MM)])
		rubber.append([plug_boot,Transform3D(Basis(),Vector3(RotatingParts.cyl_x(c),rim,WELL_Z)*MM)])
		wires.append([MeshKit.tube(lead_path(c),3.5,18,false),Transform3D.IDENTITY])
	return {"pack":MeshKit.merge(pack),"wires":MeshKit.merge(wires),"boots":MeshKit.merge(rubber),
		"terminals":MeshKit.merge(terminals),"hardware":MeshKit.merge(hardware)}
