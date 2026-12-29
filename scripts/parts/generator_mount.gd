## Upper support, adjuster and heat shield of the generator (8F - 24 to 27).
## The adjusting bracket 4891533AA is a casting: its arm, end cap, slot and the two threaded
## holes for the shield are read from 8W - 91 Fig. 16, the feet lie on the measured block
## bosses. The web between them is an estimate. The shield's edges and crease are read from
## 14 - 43 Fig. 49 with the depth taken from those holes and from the ear's bolt (about 6 mm across
## the view, 15 mm along it). Its foot follows 8F - 25 Fig. 17. The gauge is an estimate.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const S = preload("res://scripts/parts/manifold_supports.gd")
const ARM := preload("res://assets/generator_arm.res")
const GAUGE := 1.0
## Axis of the stud through the generator's upper ear. The jack screw runs rearward through it.
const STUD := Vector3(-218,235.5,187.4)
const JACK_SLOPE := .0524
const ARM_END := 227.2
const FEET := [Vector3(-197.2,186,107),Vector3(-114.1,171.3,107)]
## Threaded holes on top of the arm: x, z.
const HOLES := [Vector2(-212.5,214),Vector2(-214,165)]
## Lower end of the shield, under the inner bolt of the lower generator bracket.
const EAR := Vector2(-114.1,96)
const FRONT := [Vector3(-232.6,255.9,150),Vector3(-209.8,256.1,151),Vector3(-188.7,256.4,152),Vector3(-169.8,249.5,150),Vector3(-156.1,242.2,147),Vector3(-139.4,234.7,143),
	Vector3(-122.4,225.6,138),Vector3(-107.9,216.6,134),Vector3(-97.4,197.2,130),Vector3(-89.4,174.1,127),Vector3(-83.7,149.8,125),Vector3(-79.1,125.2,123),Vector3(-76.5,108,121.6)]
const CREASE := [Vector3(-232.6,263.4,225),Vector3(-211,263.4,225),Vector3(-196,263.2,224.5),Vector3(-181,258.6,217),Vector3(-166.5,251,207.5),Vector3(-151,241,195.5),
	Vector3(-136.5,231.8,183.5),Vector3(-121,221.6,172.5),Vector3(-109,209.5,163.5),Vector3(-101,192,153.5),Vector3(-96.5,170,142.5),Vector3(-92.5,146,131.5),Vector3(-89,118,121.6)]
const REAR := [Vector3(-232.4,263.1,230.4),Vector3(-216,260,230.6),Vector3(-201.1,259,229.6),Vector3(-186,255.3,224.6),Vector3(-173.1,248.1,218),Vector3(-159.7,237.6,210),Vector3(-146.1,229.8,201),
	Vector3(-132.2,222.4,192),Vector3(-119.6,215.5,183),Vector3(-109.9,206.8,174),Vector3(-103.3,191.1,163),Vector3(-99.6,169.8,150),Vector3(-97.4,147.9,137),Vector3(-97.2,126.1,125.4),Vector3(-98.2,117.4,121.6)]


static func arm_top(z:float) -> float:
	return 258.6+.105*(z-190)


static func shield() -> ArrayMesh:
	var ear:=PackedVector2Array([Vector2(-75.5,110),Vector2(-98.2,121.5)])
	ear.append_array(K.circle(12.6,EAR,18,PI*.42,PI*1.62))
	ear.append(Vector2(-78.5,80.5))
	return K.merge([[S.ribbon(FRONT,CREASE,GAUGE)],[S.ribbon(CREASE,REAR,GAUGE)],
		[BlockHead._drilled(ear,[K.circle(5.6,EAR)],GAUGE),Transform3D(Basis.IDENTITY,Vector3(0,0,121.6)*K.MM)]])


static func shield_screws() -> ArrayMesh:
	var screw:=Bolt.make(6,1,14,5.4,9.2)
	var parts:=[]
	for h:Vector2 in HOLES: parts.append(Bolt.place(screw,hole_seat(h),Vector3.UP))
	return K.merge(parts)


static func hole_seat(h:Vector2) -> Vector3:
	return Vector3(h.x,lerpf(256.0,263.4,clampf((h.y-150)/75.0,0,1))+GAUGE*.6,h.y)


static func along() -> Vector3:
	return Vector3(0,JACK_SLOPE,1).normalized()


static func jack_seat() -> Vector3:
	return STUD+along()*(ARM_END-STUD.z+.1)


## Slide block and stud of the adjuster, its nut and the jack screw.
static func adjuster(ear_face:float) -> ArrayMesh:
	var turn:=Basis(Vector3.RIGHT,along().cross(Vector3.RIGHT),along())
	var parts:=[[K.extrude(K.rounded_rect(24,19,2.5),20),Transform3D(turn,(STUD+Vector3(-.5,0,0))*K.MM)]]
	var x_axis:=RotatingParts.y_to_x()
	parts.append([Bolt.thread(5,1.5,0,18,24),Transform3D(Basis(Quaternion(Vector3.UP,Vector3.LEFT)),Vector3(ear_face+3.5,STUD.y,STUD.z)*K.MM)])
	parts.append([K.lathe(PackedVector2Array([Vector2(0,18),Vector2(4.2,18),Vector2(4.2,17.8),Vector2(0,17.8)]),24),
		Transform3D(Basis(Quaternion(Vector3.UP,Vector3.LEFT)),Vector3(ear_face+3.5,STUD.y,STUD.z)*K.MM)])
	parts.append([K.lathe(RotatingParts._cyl_profile(5,STUD.x-12-ear_face-3),24),Transform3D(x_axis,Vector3((STUD.x-12+ear_face+3)*.5,STUD.y,STUD.z)*K.MM)])
	parts.append([S._nut(10),Transform3D(Basis(Quaternion(Vector3.UP,Vector3.LEFT)),Vector3(ear_face-2,STUD.y,STUD.z)*K.MM)])
	parts.append([Valvetrain._annulus(5.3,11,2),Transform3D(x_axis,Vector3(ear_face-1,STUD.y,STUD.z)*K.MM)])
	parts.append(Bolt.place(Bolt.make(8,1.25,95,7.5,9.4),jack_seat(),along()))
	return K.merge(parts)


static func feet() -> ArrayMesh:
	var parts:=[]
	for p:Vector3 in FEET: parts.append(Bolt.place(Bolt.make(10,1.5,25,9,10.5,true),p,Vector3.BACK))
	return K.merge(parts)
