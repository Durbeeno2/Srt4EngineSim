## 2005 PL/SRT-4 8F-37/38 Figs 19-22, EDV 4727314AB and the Modern
## Performance OE starter photo. Dimensions and clocking are estimates.
## The drive is shown at rest. There is no starter torque or electrical model.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const R = preload("res://scripts/parts/rotating.gd")
const MOTOR := Vector3(0,84,-149)
const SOLENOID := Vector3(0,139,-164)
const PINION_TEETH := 10 # APSTR124 replacement listing
const MODULE := (R.RING_ROOT+R.RING_TIP)/R.RING_TEETH
const CENTRES := MODULE*(R.RING_TEETH+PINION_TEETH)*.5
const PARK_X := R.FLYWHEEL_X-9.0
const FACE := R.FLYWHEEL_X-16.0
const MOUNTS := [Vector2(121,133),Vector2(184,98),Vector2(156,39)]


static func axis() -> Vector3:
	return Vector3(0,70,-sqrt(CENTRES*CENTRES-70*70))


## Turned section, specified as (radius, longitudinal station) pairs in mm.
static func _turn(at: Vector3, section: Array, sides := 48) -> Array:
	return [K.lathe(PackedVector2Array(section),sides),Transform3D(R.y_to_x(),at*K.MM)]


static func _cyl(at: Vector3, radius: float, start: float, end: float, sides := 28) -> Array:
	return _turn(at,[Vector2(0,start),Vector2(radius,start),Vector2(radius,end),Vector2(0,end)],sides)


## Open window on the inward side of the casting. Leave clearance for
## the entire swept tip cylinder of the flywheel, even behind the gear.
static func _nose(parts: Array) -> void:
	var p := axis()
	var outward := p.normalized()
	var b := Basis(outward,Vector3.RIGHT.cross(outward),Vector3.RIGHT)
	var rings := []
	for station in [[213,24,19],[215,24,19],[228,21,16],[241,15,10],[248,11,6]]:
		var outer := K.circle(station[1],Vector2.ZERO,28,-1.53,1.53)
		var inner := K.circle(station[2],Vector2.ZERO,28,-1.53,1.53)
		inner.reverse()
		outer.append_array(inner)
		var row := PackedVector3Array()
		for v in outer: row.append(p+b*Vector3(v.x,v.y,station[0]))
		rings.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(1,rings.size()):
		BlockHead._strip(st,rings[i-1],rings[i])
	# Close the section ends at the register and end bearing, including
	# the wall behind the visible drive window.
	for end in [rings.front(),rings.back()]:
		var inside: PackedVector3Array = end.slice(29)
		inside.reverse()
		BlockHead._strip(st,end.slice(0,29),inside,false)
	parts.append([K._finish(st)])
	parts.append(_turn(p,[Vector2(5.3,244),Vector2(11.8,244),Vector2(11.8,247),
		Vector2(10,251),Vector2(8,252),Vector2(5.3,252),Vector2(5.3,244)]))
	parts.append([K.tube(PackedVector3Array([p+outward*24+Vector3.RIGHT*210,
		p+outward*22+Vector3.RIGHT*226,p+outward*11+Vector3.RIGHT*247]),2.1,12)])


static func pinion() -> ArrayMesh:
	var teeth := PackedVector2Array()
	var hole := PackedVector2Array()
	for i in PINION_TEETH:
		for f in [0,.17,.31,.39,.61,.69,.83]:
			var d := Vector2.from_angle(TAU*(i+f)/PINION_TEETH)
			var radius := 8.25 if f<.2 or f>.8 else (10.5 if f<.35 or f>.65 else 12.5)
			teeth.append(d*radius)
			hole.append(d*5.25)
	return K.merge([[K.frame_plate(teeth,hole,12),
		Transform3D(R.yz_plane(),(axis()+Vector3.RIGHT*PARK_X)*K.MM)]])


## Three ears around the bellhousing register. Upper bolt carries the
## ground eyelet. Only the engine-side portion of the hardware is shown.
static func _flange(parts: Array, bolts: Array, copper: Array) -> void:
	var p := axis()
	var outline := K.circle(26,Vector2(-p.z,p.y),40)
	outline.append_array(K.circle(24,Vector2(-SOLENOID.z,SOLENOID.y)))
	var bores := [K.circle(18,Vector2(-p.z,p.y),40)]
	for eye in MOUNTS:
		outline.append_array(K.circle(11.5,eye))
		bores.append(K.circle(5.5,eye))
		var o := Vector3(FACE,eye.y,-eye.x)
		var upper: bool = eye==MOUNTS[0]
		var depth := 19 if upper else 16
		parts.append(_turn(o,[Vector2(5.5,-depth),Vector2(10,-depth),Vector2(11,-10),
			Vector2(5.5,-10),Vector2(5.5,-depth)],32))
		if upper:
			copper.append(_turn(o,[Vector2(5.4,-21),Vector2(10,-21),
				Vector2(10,-19),Vector2(5.4,-19),Vector2(5.4,-21)]))
			copper.append([K.tube(PackedVector3Array([o+Vector3(-20,7,0),o+Vector3(-20,17,-3)]),3.4,12)])
			depth += 2
		BlockHead._water_bolt(bolts,o-Vector3.RIGHT*depth,Vector3.LEFT,5,depth+10)
	var edge := Geometry2D.convex_hull(outline)
	edge.resize(edge.size()-1)
	parts.append([BlockHead._drilled(edge,bores,10),Transform3D(R.yz_plane(),Vector3.RIGHT*(FACE-5)*K.MM)])
	parts.append(_turn(p,[Vector2(18,210),Vector2(26,210),Vector2(26,213),
		Vector2(24,214),Vector2(18,214),Vector2(18,210)]))


## Separate steel yoke, plated end cover, through bolts and offset
## aluminium drive casting with longitudinal webs. MP neonsrt4starter.jpg.
static func build() -> Dictionary:
	var p := axis()
	var castings := []
	var metal := []
	var copper := []
	var insulators := []
	var yoke_case := [_turn(MOTOR,[Vector2(0,70),Vector2(33.3,70),Vector2(34,71),Vector2(34,122),
		Vector2(33.2,123),Vector2(0,123)],64)]
	metal.append(_turn(MOTOR,[Vector2(0,42),Vector2(11,42),Vector2(13,44),Vector2(25,44),
		Vector2(32.6,48),Vector2(34.1,50),Vector2(34.1,58),Vector2(33.5,59),Vector2(33.5,61),
		Vector2(34.1,62),Vector2(34.1,69),Vector2(33,70),Vector2(0,70)],64))
	castings.append(_turn(MOTOR,[Vector2(0,123),Vector2(34,123),Vector2(35,125),
		Vector2(35,161),Vector2(33,164),Vector2(30,188),Vector2(29,200),Vector2(0,200)],56))
	castings.append(_turn(p,[Vector2(0,169),Vector2(15,169),Vector2(22,188),
		Vector2(23,200),Vector2(0,200)]))
	for i in [-1,1]:
		var boss := MOTOR+Vector3(0,16*i,-21*i)
		BlockHead._water_bolt(metal,boss+Vector3.RIGHT*46,Vector3.LEFT,2.7,10)
		var side := MOTOR+Vector3(0,16*i,-30)
		castings.append([K.tube(PackedVector3Array([side+Vector3.RIGHT*123,side+Vector3.RIGHT*161,
			side+Vector3(200,6*i,3)]),3,12)])
		metal.append(_cyl(side,3.7,119,123,6))
	# Solenoid can and the cast bridge over the shift mechanism.
	# Drafted ribs tie the mounting eyes back to the case.
	for rib in [[Vector3(163,106,-172),Vector3(200,108,-176)],
				[Vector3(165,58,-159),Vector3(200,51,-159)],
				[Vector3(166,125,-145),Vector3(200,140,-132)]]:
		castings.append([K.tube(PackedVector3Array(rib),PackedFloat32Array([2.6,3.6]),12)])
	var yoke := K.rounded_rect(38,45,9)
	castings.append(K.plate(yoke,37,Transform3D(R.yz_plane(),Vector3(181.5,122,-153))))
	castings.append(_turn(SOLENOID,[Vector2(0,157),Vector2(20,157),Vector2(21.5,162),
		Vector2(22,185),Vector2(24,187),Vector2(24,200),Vector2(0,200)]))
	metal.append(_turn(SOLENOID,[Vector2(0,101),Vector2(20.5,101),Vector2(21.5,103),
		Vector2(21.5,154),Vector2(22,154),Vector2(22,158),Vector2(0,158)]))
	insulators.append(_turn(SOLENOID,[Vector2(0,87),Vector2(18,87),Vector2(20.5,90),
		Vector2(20.5,100),Vector2(21.2,100),Vector2(21.2,101),Vector2(0,101)]))
	for sign_y in [-1,1]:
		var post := SOLENOID+Vector3(0,10*sign_y,-3)
		insulators.append(_cyl(post,8,84,88))
		copper.append(_cyl(post,3.8,68 if sign_y>0 else 75,84))
		metal.append(_cyl(post,8,82,84))
		metal.append(_cyl(post,7,77,82,6))
		if sign_y>0:
			for i in 6: copper.append(_cyl(post,4,69+i*1.25,69.5+i*1.25))
	# B+ and M terminals remain distinguishable. Only M feeds the motor strap.
	var lead := K.spline(PackedVector3Array([Vector3(76,129,-167),
		Vector3(62,126,-166),Vector3(57,115,-163),Vector3(58,109,-160)]),4)
	copper.append([K.tube(lead,3.8,14)])
	insulators.append(_cyl(Vector3(0,114,-163),5,53,63))
	var spade := SOLENOID+Vector3(0,0,14)
	insulators.append([K.frame_plate(K.rounded_rect(14,12,2),K.rounded_rect(11,9,1.2),16),
		Transform3D(R.yz_plane(),(spade+Vector3.RIGHT*80)*K.MM)])
	copper.append([K.box(Vector3(12,1,6),spade+Vector3.RIGHT*82)])
	_flange(castings,metal,copper)
	_nose(castings)
	var drive := [_cyl(p,5.2,198,252),_cyl(p,15,200,208),_cyl(p,10,208,211),
		_cyl(p,6.6,241,244),_cyl(p,7,252,253)]
	return {"StarterCase":K.merge(yoke_case),"StarterHousing":K.merge(castings),
		"StarterSteel":K.merge(metal),"StarterInsulators":K.merge(insulators),
		"StarterTerminals":K.merge(copper),"StarterDrive":K.merge(drive),"StarterPinion":pinion()}
