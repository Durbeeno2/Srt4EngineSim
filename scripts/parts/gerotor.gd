## Stock 4390 casting in Modern Performance's 2010 SRT-4 teardown
## (srt4_crackedoilpump.JPG and srt4_crackedoilpump2.JPG). Eight inner
## lobes and nine ring pockets. PL 9-107 and 9-150/151 give wear limits,
## not drawings. Centre distance and conjugate profile are reconstructed.
const INNER := 8
const RING := INNER+1
const OFFSET := 3.36
const RADIUS := 43.0
const WIDTH := 10.8
const ROLLER := 10.95
const PITCH := 41.9
const CLEARANCE := .085
## Suction and pressure fields on the front of the body (photo) meet 17
## degrees above the right hand side. The crank turns clockwise, so the
## rotors mesh there and the ring lies on the opposite side.
const ECCENTRIC := deg_to_rad(197)
const CENTER := Vector2(-.956305*OFFSET,-.292372*OFFSET)
const ROTOR_X := -226.0            # drive flats on the crank -231.6 to -220.3
const DRIVE_R := 17.95
const FLAT := 16.4


## In the inner frame the centre of a generating circle follows a
## trochoid. Offset along its inward normal to form the contact envelope.
## 9θ is the relative crank angle.
static func inner_outline() -> PackedVector2Array:
	var edge := PackedVector2Array()
	for i in INNER*96:
		var theta := TAU*i/(INNER*96)
		var a := Vector2.from_angle(theta)*PITCH
		var b := Vector2.from_angle(RING*theta+PI/2)*OFFSET
		edge.append((a-b-(a-RING*b).normalized()*(ROLLER+CLEARANCE)).rotated(ECCENTRIC+PI/2))
	return edge


## Negative circular flanks and a root land at the bottom of each pocket.
static func outer_outline() -> PackedVector2Array:
	var edge := PackedVector2Array()
	var root := 37.75
	var half := acos((PITCH*PITCH+root*root-ROLLER*ROLLER)/(2*PITCH*root))
	var arc := asin(root*sin(half)/ROLLER)
	for i in RING:
		var a := TAU*i/RING+ECCENTRIC+PI/2
		for j in 72:
			var t := lerpf(-arc,arc,j/72.0)
			edge.append(Vector2(PITCH-ROLLER*cos(t),ROLLER*sin(t)).rotated(a))
		for j in 12:
			edge.append(Vector2.from_angle(a+lerpf(half,TAU/RING-half,j/12.0))*root)
	return edge


## The crank and the driving bore share opposed flats. The front seal
## runs on a separate cylindrical journal ahead of this section.
static func drive(gap: float) -> PackedVector2Array:
	var r := DRIVE_R+gap
	var a := asin((FLAT+gap)/r)
	return MeshKit.circle(r,Vector2.ZERO,48,-a,a)+MeshKit.circle(r,Vector2.ZERO,48,PI-a,PI+a)


static func inner_mesh() -> ArrayMesh:
	var face := inner_outline()
	var slot := drive(.09)
	# Bevel only the cover side of the drive hole (Fig. 108).
	var body := BlockHead._drilled(face,[drive(.94)],WIDTH)
	var wall := PackedVector3Array()
	var chamfer := PackedVector3Array()
	var lower := PackedVector3Array()
	var land := PackedVector3Array()
	for p in slot:
		lower.append(Vector3(p.x,p.y,-WIDTH*.5))
		wall.append(Vector3(p.x,p.y,WIDTH*.5-.85))
	for p in drive(.94):
		land.append(Vector3(p.x,p.y,-WIDTH*.5))
		chamfer.append(Vector3(p.x,p.y,WIDTH*.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	BlockHead._strip(st,land,lower)
	BlockHead._strip(st,lower,wall)
	BlockHead._strip(st,wall,chamfer)
	return MeshKit.merge([[body],[MeshKit._finish(st)]])


static func ring_mesh() -> ArrayMesh:
	var teeth := outer_outline()
	var outer := PackedVector2Array()
	for p in teeth: outer.append(p.normalized()*RADIUS)
	return MeshKit.frame_plate(outer,teeth,WIDTH)
