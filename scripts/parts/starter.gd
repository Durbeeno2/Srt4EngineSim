## EDV 4727314AB. 2004 VIN S FSM pp. 3527–29, PL 8F-37/38 Figs 19–22,
## T850 Fig. 15 and Mopar EDV starter catalog. The ear pattern follows
## the 2004 case opening and engine plate photo. Pinion height, motor
## offset and casting dimensions are model fits, not surveyed datums.
## The drive is shown at rest. There is no starter torque or electrical model.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const R = preload("res://scripts/parts/rotating.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const MOTOR := Vector3(0,75.5,-146)
const SOLENOID := Vector3(0,134,-139)
const PINION_TEETH := 10 # APSTR124 replacement listing
const MODULE := (R.RING_ROOT+R.RING_TIP)/R.RING_TEETH
const CENTRES := MODULE*(R.RING_TEETH+PINION_TEETH)*.5
const PARK_X := R.FLYWHEEL_X-9.0
# Starter contacts the engine side of the upper plate, not the ring gear.
const FACE := BlockHead.BLOCK_LEN*.5-BlockHead.REAR_PLATE_THICKNESS
# Coordinates on the flange are (−Z, Y). The T850 case uses (Y, Z).
const MOUNTS := [Vector2(124,99),Vector2(184,68),Vector2(168,12)]
const MOUNT_LENGTH := 57.0 # M10 × 1.5, Mopar 6506499AA (3)
const AXIS_HEIGHT := 49.0


static func axis() -> Vector3:
	return Vector3(0,AXIS_HEIGHT,-sqrt(CENTRES*CENTRES-AXIS_HEIGHT*AXIS_HEIGHT))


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
			hole.append(d*5.36)
	return K.merge([[K.frame_plate(teeth,hole,12),
		Transform3D(R.yz_plane(),(axis()+Vector3.RIGHT*PARK_X)*K.MM)]])


## PL 8F-40/41 Figs 25–27 and PL 9-155 Fig 124. The upper lug adds the
## ground eye, the middle takes the intake stay's fitted 3 mm steel foot.
static func seat_depth(eye:Vector2) -> float:
	if eye == MOUNTS[0]: return 28.0 + 2.0
	if eye == MOUNTS[1]: return 25.0 + 3.0
	return 25.0


## Three ears around the bellhousing register. Upper bolt carries the
## ground eyelet. The shanks extend through the plate into the case.
static func _flange(parts: Array, bolts: Array, copper: Array) -> void:
	var p := axis()
	var outline := K.circle(32.5,Vector2(-p.z,p.y),48)
	var bores := [K.circle(28,Vector2(-p.z,p.y),48)]
	var screw:=Fastener.make(10,1.5,MOUNT_LENGTH,8.6,9.8)
	for eye in MOUNTS:
		outline.append_array(K.circle(11.5,eye))
		bores.append(K.circle(5.5,eye))
		var o := Vector3(FACE,eye.y,-eye.x)
		var upper: bool = eye==MOUNTS[0]
		var depth := 28 if upper else 25
		parts.append(_turn(o,[Vector2(5.5,-depth),Vector2(10.5,-depth),Vector2(11,-10),
			Vector2(5.5,-10),Vector2(5.5,-depth)],32))
		if upper:
			copper.append(_turn(o,[Vector2(5.4,-30),Vector2(10,-30),
				Vector2(10,-28),Vector2(5.4,-28),Vector2(5.4,-30)]))
			copper.append(F.plate(5,13,1.5,1.85,o+Vector3(-29,10,8),R.yz_plane()))
		bolts.append(Fastener.place(screw,o-Vector3.RIGHT*seat_depth(eye),Vector3.LEFT))
	var edge := Geometry2D.convex_hull(outline)
	edge.resize(edge.size()-1)
	parts.append([BlockHead._drilled(edge,bores,10),Transform3D(R.yz_plane(),Vector3.RIGHT*(FACE-5)*K.MM)])
	# Recessed web and turned register on the transmission side. The rim
	# locates in the shield opening and stops short of the machined land.
	parts.append(_turn(p,[Vector2(18,FACE-10),Vector2(28,FACE-10),Vector2(28,FACE),
		Vector2(31,FACE),Vector2(31,214.5),Vector2(30.6,214.95),Vector2(27.8,214.95),
		Vector2(27.4,214.3),Vector2(27.4,207.5),Vector2(26.7,207),Vector2(22,207),
		Vector2(21.4,207.5),Vector2(21,214.35),Vector2(18,214.35),Vector2(18,FACE-10)]))
	for i in 6:
		var b := Basis(Vector3.RIGHT,i*TAU/6.0)
		parts.append(F.plate(3.1,7.1,.8,7.6,p+b*Vector3(210.5,24.3,0),b*R.yz_plane()))


## Separate steel yoke, plated end cover, through bolts and offset
## aluminium drive casting with longitudinal webs. MP neonsrt4starter.jpg.
static func build() -> Dictionary:
	var p := axis()
	var castings := []
	var metal := []
	var bolts := []
	var copper := []
	var insulators := []
	var yoke_case := [_turn(MOTOR,[Vector2(0,70),Vector2(33.3,70),Vector2(34,71),Vector2(34,122),
		Vector2(33.2,123),Vector2(0,123)],64)]
	metal.append(_turn(MOTOR,[Vector2(0,42),Vector2(11,42),Vector2(13,44),Vector2(25,44),
		Vector2(32.6,48),Vector2(34.1,50),Vector2(34.1,58),Vector2(33.5,59),Vector2(33.5,61),
		Vector2(34.1,62),Vector2(34.1,69),Vector2(33,70),Vector2(0,70)],64))
	castings.append(_turn(MOTOR,[Vector2(0,123),Vector2(34,123),Vector2(35,125),
		Vector2(35,161),Vector2(33,164),Vector2(29,188),Vector2(28,204),Vector2(0,204)],56))
	castings.append(_turn(p,[Vector2(0,191),Vector2(13,191),Vector2(16,195),
		Vector2(20,204),Vector2(0,204)]))
	for i in [-1,1]:
		var boss := MOTOR+Vector3(0,16*i,-21*i)
		BlockHead._water_bolt(metal,boss+Vector3.RIGHT*46,Vector3.LEFT,2.7,10)
		var side := MOTOR+Vector3(0,15*i,-31)
		castings.append([K.tube(PackedVector3Array([side+Vector3.RIGHT*123.05,side+Vector3.RIGHT*161,
			Vector3(187,68+11*i,-174),Vector3(206,68+8*i,-174)]),3,12)])
		# Paired recessed heads on the solenoid end, visible off the car.
		metal.append(_turn(SOLENOID+Vector3(0,-3,15*i),[Vector2(0,186.01),
			Vector2(4.1,186.01),Vector2(4.1,187.4),Vector2(3.2,188.5),
			Vector2(1.6,188.5),Vector2(1.4,187.2),Vector2(0,187.2)],20))
	# Solenoid can and the cast bridge over the shift mechanism.
	# Drafted ribs tie the mounting eyes back to the case.
	for rib in [[Vector3(163,98,-169),Vector3(206,82,-174)],
				[Vector3(165,52,-158),Vector3(206,33,-161)],
				[Vector3(165,111,-148),Vector3(206,96,-141)]]:
		castings.append([K.tube(PackedVector3Array(rib),PackedFloat32Array([2.6,3.6]),12)])
	var yoke := K.rounded_rect(38,45,9)
	castings.append(K.plate(yoke,37,Transform3D(R.yz_plane(),Vector3(185,103,-146))))
	castings.append(_turn(SOLENOID,[Vector2(0,157),Vector2(20,157),Vector2(21.5,162),
		Vector2(22,185),Vector2(21.5,186),Vector2(0,186)]))
	metal.append(_turn(SOLENOID,[Vector2(0,101.02),Vector2(20.5,101.02),Vector2(21.5,103),
		Vector2(21.5,154),Vector2(22,154),Vector2(22,156.98),Vector2(0,156.98)]))
	insulators.append(_turn(SOLENOID,[Vector2(0,87),Vector2(18,87),Vector2(20.5,90),
		Vector2(20.5,100),Vector2(21.2,100),Vector2(21.2,101),Vector2(0,101)]))
	for sign_y in [-1,1]:
		var post := SOLENOID+Vector3(0,10*sign_y,-3)
		insulators.append(_cyl(post,8,84,88))
		copper.append(_cyl(post,3.8,68 if sign_y>0 else 75,83.98))
		metal.append(_turn(post,[Vector2(4.05,82),Vector2(8,82),Vector2(8,83.99),
			Vector2(4.05,83.99),Vector2(4.05,82)]))
		metal.append(_turn(post,[Vector2(4.65,77),Vector2(7,77),Vector2(7,82),
			Vector2(4.65,82),Vector2(4.65,77)],6))
		if sign_y>0:
			for i in 6: copper.append(_cyl(post,4,69+i*1.25,69.5+i*1.25))
	# B+ and M terminals remain distinguishable. Only M feeds the motor strap.
	var lead := K.spline(PackedVector3Array([Vector3(76,124,-142),
		Vector3(62,121,-142),Vector3(58,115,-143),Vector3(58,110,-143)]),4)
	copper.append([K.tube(lead,3.8,14)])
	insulators.append(F.turn([[4.1,0],[5,0],[5,3],[4.1,3],[4.1,0]],Vector3(58,109.65,-143)))
	var spade := SOLENOID+Vector3(0,0,14)
	insulators.append([K.frame_plate(K.rounded_rect(14,12,2),K.rounded_rect(11,9,1.2),16),
		Transform3D(R.yz_plane(),(spade+Vector3.RIGHT*80)*K.MM)])
	copper.append([K.box(Vector3(12,1,6),spade+Vector3.RIGHT*80)])
	var drive := [_cyl(p,5.2,198,252),_cyl(p,15,200,208),_cyl(p,10,208,210.95),
		_cyl(p,6.6,241,244),_cyl(p,7,252,253)]
	# Bore the overlapping gear reduction cover and solenoid bridge too.
	# Seat the upper ground eyelet underneath the bolt flange.
	var cuts := [[p,Vector3.RIGHT,15.2,197.9,209],
		[p,Vector3.RIGHT,5.35,209,253]]
	for eye in MOUNTS:
		var o := Vector3(0,eye.y,-eye.x)
		cuts.append([o,Vector3.RIGHT,5.25,160,215])
		cuts.append([o,Vector3.RIGHT,10.35,160,FACE-(27.95 if eye==MOUNTS[0] else 24.95)])
	var housing := [[F.port_shell(K.merge(castings),cuts)]]
	_flange(housing,bolts,copper)
	_nose(housing)
	return {"StarterCase":K.merge(yoke_case),"StarterHousing":K.merge(housing),
		"StarterBolts":K.merge(bolts),
		"StarterSteel":K.merge(metal),"StarterInsulators":K.merge(insulators),
		"StarterTerminals":K.merge(copper),"StarterDrive":K.merge(drive),"StarterPinion":pinion()}
