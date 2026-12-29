## Charge air cooler 5278944AD of the 2004 SRT-4. Frame of the core: x to the driver's side,
## y up, z to the rear, origin in its middle, mm. The shape comes from five views of the part in
## refs/29-intercooler. Its size and place come from PL 11-11 Fig. 18: the spacing of the four
## studs, and the radiator that stands between the two necks (core 602 mm wide, within 6 mm).
## The end tanks differ: the left neck is short and turned down, the right one long and level.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const TANKS := preload("res://assets/cooler_tanks.res")
const CORE := Vector3(602,148.4,68.8)
const TUBES := 7
const PITCH := 19.3
const TUBE_HALF := 3.5
const TOP := 68.2
const BOTTOM := -69.2
## Middle of the core in the car, level with the body: on the car's middle, 337 mm over the
## datum line, its forked plates against the closure panel. Both hoses at their measured lengths
## put it in the same place within 3 mm. About 8 mm.
const PLACE := Vector3(120.4,-135.5,-483.4)
## Mouths of the necks and the way out of them.
const MOUTH := [Vector3(-368.7,-59.1,155.9),Vector3(370.9,-66.7,253.7)]
const AXIS := [Vector3(0,-.423,.906),Vector3(.08,-.02,1)]
const NECK_R := 34.5
const NECK_BEAD := 37.0
## Studs of the body rail in the slots of the forked plates, nuts on the front face.
const STUDS := [Vector3(447,9.2,101),Vector3(433,-56.3,101),Vector3(-456.5,18.3,101),Vector3(-437,-39.8,101)]


static func frame() -> Transform3D:
	return Transform3D(preload("res://scripts/parts/car_fit.gd").LEVEL,PLACE)


## Mouth of a neck in the car and the direction it points in. side is -1 or 1.
static func neck(side:float) -> Array[Vector3]:
	var at := frame()
	var k := 1 if side>0 else 0
	var mouth:Vector3 = MOUTH[k]
	var axis:Vector3 = AXIS[k]
	return [at*mouth,(at.basis*axis).normalized()]


static func tanks() -> ArrayMesh:
	return TANKS


## Seven tubes between the header frames, with a side plate above and below.
static func core() -> ArrayMesh:
	var parts := []
	for i in TUBES:
		var y := (i-3)*PITCH
		parts.append([K.sweep(PackedVector3Array([Vector3(-CORE.x*.5-3,y,0),Vector3(CORE.x*.5+3,y,0)]),CORE.z*.5,TUBE_HALF,6.4,16,true,null,Vector3.UP),Transform3D.IDENTITY])
	# Pressed side plates, turned over at both long edges, and the header frames.
	for row in [[TOP,74.4,1.0],[-73.9,BOTTOM,-1.0]]:
		var web:float = row[1]-1.4 if row[2]>0 else row[0]+1.4
		parts.append([K.box(Vector3(CORE.x,1.4,71),Vector3(0,(row[0]+.7 if row[2]>0 else row[1]-.7),0))])
		for s in [-1,1]: parts.append([K.box(Vector3(CORE.x,row[1]-row[0],1.4),Vector3(0,(row[0]+row[1])*.5,s*34.8))])
	for s in [-1,1]: parts.append([K.box(Vector3(19.5,161.8,79),Vector3(s*310.6,-5.1,-.3))])
	return K.merge(parts)


## Corrugated strips between the tubes and side plates.
static func fins() -> ArrayMesh:
	var folds := 120
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in TUBES+1:
		var lower := BOTTOM if row==0 else (row-4)*PITCH+TUBE_HALF-.4
		var upper := TOP if row==TUBES else (row-3)*PITCH-TUBE_HALF+.4
		for fold in folds*2:
			var x0 := CORE.x*(float(fold)/(folds*2)-.5)
			var x1 := x0+CORE.x/(folds*2)
			var y0 := lower if fold%2==0 else upper
			var y1 := upper if fold%2==0 else lower
			var depth := CORE.z*.5-2.0
			var quad := [Vector3(x0,y0,-depth),Vector3(x1,y1,-depth),Vector3(x1,y1,depth),Vector3(x0,y0,depth)]
			for id in [0,1,2,0,2,3]: st.add_vertex(quad[id]*K.MM)
	st.generate_normals()
	st.index()
	return st.commit()


## PL 11-11 Fig. 18, 2004 EDV charge air cooler list. Four 6506217AA studs in the closure panel
## and four 6503102 M6 x 1 nuts with captive washers on the front of the forked plates. The
## panel is outside this model. How far the studs reach is estimated.
static func studs() -> ArrayMesh:
	var parts := []
	var stud := InductionParts.stud_m6()
	for p:Vector3 in STUDS: parts.append(F.piece(stud,p,F.aim(Vector3.FORWARD)))
	return K.merge(parts)


static func nuts() -> ArrayMesh:
	var parts := []
	var nut := InductionParts.washer_nut_m6(true)
	for p:Vector3 in STUDS: parts.append(F.piece(nut,p,F.aim(Vector3.FORWARD)))
	return K.merge(parts)


static func stud_tips() -> PackedVector3Array:
	var tips := PackedVector3Array(STUDS)
	for i in tips.size(): tips[i]+=Vector3.FORWARD*11
	return tips


static func nut_tips() -> PackedVector3Array:
	var tips := PackedVector3Array(STUDS)
	for i in tips.size(): tips[i]+=Vector3(4.2,0,-7.2)
	return tips
