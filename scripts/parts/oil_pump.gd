## PL/SRT-4 FSM Figs. 102, 106–113, Mopar 4884390AB front, rear and pan
## faces, MP 646/4632 and their 2010 stock 4390 pump teardown. Dimensions
## without service values are estimates. Local drawings use (-Z,Y) in mm.
const Gear = preload("res://scripts/parts/gerotor.gd")
const MM := MeshKit.MM
const DISCHARGE := Vector2(-61,52)
const RELIEF := Vector3(-236.95,BlockHead.BEDPLATE_BOTTOM,49.5)
const SCREWS := [Vector2(23,45),Vector2(-43,41),Vector2(-62,-18),
	Vector2(-33,-53),Vector2(17,-53),Vector2(55,-9)]
const MOUNTS := BlockHead.OIL_PUMP_MOUNTS
const FRONT := -231.3
const FLOOR_X := Gear.ROTOR_X-Gear.WIDTH/2-.03
const BACK := Gear.ROTOR_X+Gear.WIDTH/2+.03
const PORT_R := 7.2
const SEAT_R := Gear.RADIUS+.15
const CAST := Color("#a49f96")


static func _where(p: Vector2, x: float) -> Vector3:
	return Vector3(x,p.y,-p.x)


static func _turn(profile: Array, p := Vector2.ZERO, x := 0.0, count := 56) -> Array:
	return [MeshKit.lathe(PackedVector2Array(profile),count),
		Transform3D(RotatingParts.y_to_x(),_where(p,x)*MM)]


static func _sheet(shape: PackedVector2Array, holes: Array, x0: float, x1: float) -> Array:
	return [BlockHead._drilled(shape,holes,x1-x0),
		Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*(x1+x0)*.5*MM)]


static func _hull(points: Array, radius: float) -> PackedVector2Array:
	var list := PackedVector2Array()
	for p in points: list.append_array(MeshKit.circle(radius,p,24))
	var hull := Geometry2D.convex_hull(list)
	hull.resize(hull.size()-1)
	return hull


static func _gallery(a: float, b: float) -> PackedVector2Array:
	var slot := MeshKit.circle(36,Vector2.ZERO,26,a,b)
	slot.append_array(MeshKit.circle(4,Vector2.from_angle(b)*32,10,b,b+PI).slice(1,10))
	slot.append_array(MeshKit.circle(28,Vector2.ZERO,26,b,a))
	slot.append_array(MeshKit.circle(4,Vector2.from_angle(a)*32,10,a+PI,a+TAU).slice(1,10))
	return slot


## Cast transfer windows beside the eccentric bore, with two distinct
## kidney ports underneath. The oil circuit beyond the seats is schematic.
static func build() -> Dictionary:
	var casting := []
	var bolts := []
	var back := []
	var screws := []
	var sockets := []
	var ring := []
	var seal := []
	var plate := _hull(SCREWS+[Vector2(51,-47),Vector2(-54,10),
		Vector2(43,16),Vector2(-12,45),Vector2(0,45),Vector2(-54,-37)],7.0)
	var openings := [MeshKit.circle(SEAT_R,Gear.CENTER,192)]
	var passages := [
		_hull([Vector2(45,-29),Vector2(32,-43),Vector2(47,-45)],5),
		_hull([Vector2(-48,22),Vector2(-32,34),Vector2(-45,30)],4.0)]
	openings.append_array(passages)
	var cover_holes := [MeshKit.circle(22.1,Vector2.ZERO,64)]
	for pt in SCREWS:
		openings.append(MeshKit.circle(2.75,pt,20))
		cover_holes.append(MeshKit.circle(3.16,pt,20))
		# Six recessed drive sockets on the cast iron closure.
		screws.append(_turn([Vector2(0,-6.9),Vector2(2.52,-6.9),Vector2(2.52,.31),
			Vector2(5.5,.57),Vector2(5.5,1),
			Vector2(0,1)],pt,BACK,28))
		screws.append(_sheet(MeshKit.circle(5.5,pt,28),[MeshKit.circle(2.38,pt,6)],BACK+1,BACK+2.12))
		sockets.append(_sheet(MeshKit.circle(2.35,pt,6),[],BACK+1,BACK+1.05))
	back.append(_sheet(plate,cover_holes,BACK,BACK+.32))
	var countersunk := [cover_holes[0]]
	for pt in SCREWS: countersunk.append(MeshKit.circle(5.64,pt,32))
	back.append(_sheet(plate,countersunk,BACK+.32,-215.29))
	casting.append(_sheet(plate,openings,FLOOR_X,BACK))
	# The pressure and inlet ports open into the rotor chamber.
	var ports := [_gallery(1.91,4.37),_gallery(5.0,TAU+1.28)]
	var well := MeshKit.circle(22.6,Vector2.ZERO,64)
	var relief := _sheet(plate,[well]+ports,FRONT+.65,FLOOR_X)
	casting.append(relief)
	casting.append(_sheet(plate,[well],FRONT,FRONT+.65))
	# Peripheral rail, bosses and the discharge register are separate
	# from the iron cover. The oil ports and fastener holes stay open.
	var rail_y := BlockHead.BEDPLATE_BOTTOM
	var perimeter := _hull(MOUNTS+BlockHead.REAR_SHARED+[Vector2(-76,62),Vector2(-46,58),Vector2(-88,rail_y+8),Vector2(82,rail_y+8),
		Vector2(28,47),Vector2(63,-14),Vector2(-14,61)],8)
	var rim: PackedVector2Array = Geometry2D.offset_polygon(plate,1.35,Geometry2D.JOIN_ROUND)[0]
	for i in rim.size(): rim[i].y = maxf(rim[i].y,rail_y+.32)
	var holes := [rim,MeshKit.circle(11.2,DISCHARGE,40)]
	for pt in MOUNTS+BlockHead.REAR_SHARED: holes.append(MeshKit.circle(4.45,pt,24))
	casting.append(_sheet(perimeter,holes,-226,-215.02))
	# Short webs tie the central pocket into the perimeter flange.
	for path in [[Vector2(-37,37),Vector2(-50,43),Vector2(-64,44)],
			[Vector2(13,42),Vector2(18,47),Vector2(23,52)],
			[Vector2(45,3),Vector2(59,-20),Vector2(74,-34)],
			[Vector2(-65,-11),Vector2(-76,-28),Vector2(-82,-41)],
			[Vector2(3,-48),Vector2(3,-59)]]:
		var points := PackedVector3Array()
		for pt in path: points.append(_where(pt,-228))
		casting.append([MeshKit.sweep(points,1.9,3.15,3.6,14,true,null,Vector3.RIGHT)])
	# Three EDV 6100296 screws and two shared M8 cover bores. The
	# service plate gives no length per hole. Keep a fitted 23 mm reach.
	const Screw = preload("res://scripts/parts/flange_bolt.gd")
	var bolt:=Screw.make(8,1.25,24.56,6.5,7.85,true)
	for pt in MOUNTS+BlockHead.REAR_SHARED:
		casting.append(_turn([Vector2(4.45,0),Vector2(7.55,0),Vector2(7.95,1.5),
			Vector2(7.95,4.5),Vector2(4.45,4.5),Vector2(4.45,0)],pt,-230,32))
		if pt in MOUNTS: bolts.append(Screw.place(bolt,_where(pt,-230),Vector3.LEFT))
	# Follow the cast shoulder around the eccentric seat, breaking at
	# the two vertical galleries. Taper the webs into the mounting ears.
	var arch := PackedVector3Array()
	for p in MeshKit.circle(39.6,Gear.CENTER,64,-1.92,2.81):
		arch.append(_where(p,FRONT+.35))
	casting.append([MeshKit.sweep(arch,2.1,2.3,2.7,12,true,null,Vector3.RIGHT)])
	for pair in [[Vector2(9,54),Vector2(6,35)],[Vector2(49,27),Vector2(33,18)],
			[Vector2(78,-39),Vector2(36,-20)],[Vector2(1,-59),Vector2(9,-41)],
			[Vector2(-86,-47),Vector2(-56,-34)],[Vector2(-76,15),Vector2(-64,19)]]:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		var d := (b-a).normalized()
		var side := Vector2(-d.y,d.x)
		var gusset := PackedVector2Array([a-side*1.6,a+side*1.6,b+side*2.35,b-side*2.35])
		casting.append(MeshKit.plate(gusset,3.25,Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*230.5)))
		# Deepen the root at the rail while staying outside the rotor pocket.
		var foot := a.lerp(b,.42)
		if foot.distance_to(Gear.CENTER)>46:
			gusset[2] = foot+side*1.92
			gusset[3] = foot-side*1.92
			casting.append(MeshKit.plate(gusset,3.6,Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*227.15)))
	# Raised timing arrow immediately above the circular seal boss.
	casting.append(_turn([Vector2(22.6,-234.52),Vector2(23.55,-234.52),
		Vector2(23.75,-234.1),Vector2(23.75,-231.62),Vector2(26.8,-231.3),
		Vector2(26.8,-230.5),Vector2(22.6,-230.5),Vector2(22.6,-234.52)]))
	var arrow := PackedVector2Array([Vector2(-3.1,35.4),Vector2(3.1,35.4),Vector2(0,29)])
	casting.append(MeshKit.plate(arrow,0.31,Transform3D(RotatingParts.yz_plane(),Vector3.LEFT*231.43)))
	# 4667198 service seal (320348 cross reference), 32 × 45 × 6.
	seal.append(_turn([Vector2(16.10,-234.5),Vector2(17.7,-233.2),Vector2(20.8,-233.2),
		Vector2(20.8,-234.5),Vector2(22.5,-234.5),Vector2(22.5,-228.5),
		Vector2(20.9,-228.5),Vector2(20.9,-231.7),Vector2(18,-231.7),
		Vector2(17.45,-228.5),Vector2(16.10,-229.45),Vector2(16.7,-232),
		Vector2(16.10,-234.5)]))
	var bead := MeshKit.circle(1.36,Vector2(9.5,0),16)
	bead.append(bead[0])
	ring.append(_turn(Array(bead),DISCHARGE,-216.36))
	casting.append(_turn([Vector2(PORT_R,-228),Vector2(12,-228),Vector2(12,-215.09),
		Vector2(10.92,-215.09),Vector2(10.92,-217.72),Vector2(8.08,-217.72),
		Vector2(8.08,-215.09),Vector2(PORT_R,-215.09),Vector2(PORT_R,-228)],DISCHARGE))
	_lower_casting(casting)
	var valve := _regulator()
	return {"housing":MeshKit.merge(casting),"mounts":MeshKit.merge(bolts),
		"plate":MeshKit.merge(back),"screws":MeshKit.merge(screws),"sockets":MeshKit.merge(sockets),
		"seal":MeshKit.merge(seal),"oring":MeshKit.merge(ring),"valve":valve}


static func _lower_casting(parts: Array) -> void:
	# The relief cartridge opens downwards. Two cored bosses, cast feet and
	# webs follow the pan-face view of 4884390AB.
	var boss := PackedVector2Array([Vector2(5.32,0),Vector2(8.1,0),Vector2(8.6,3),
		Vector2(8.3,71),Vector2(8.0,74),Vector2(6.7,76),Vector2(3.8,77),
		Vector2(0,77.6),Vector2(0,72),Vector2(5.32,72),Vector2(5.32,0)])
	parts.append([MeshKit.lathe(boss,40),Transform3D(Basis(),RELIEF*MM)])
	var trunk := Vector3(-236.9,BlockHead.BEDPLATE_BOTTOM,66)
	var duct := PackedVector2Array([Vector2(6.8,0),Vector2(9.5,0),Vector2(9,77),
		Vector2(8.7,111),Vector2(8,116),Vector2(6.8,116),Vector2(6.8,0)])
	parts.append([MeshKit.lathe(duct,40),Transform3D(Basis(),trunk*MM)])
	parts.append([MeshKit.tube(PackedVector3Array([trunk+Vector3.UP*111,Vector3(-230,52,61),
		Vector3(-225,52,61)]),9,24)])
	var flange := PackedVector2Array([Vector2(8,-86),Vector2(-7,-86),Vector2(-8,-72),
		Vector2(-8,-28),Vector2(-20,-23),Vector2(-21,-16),Vector2(-21,16),
		Vector2(-20,23),Vector2(-8,28),Vector2(-8,86),Vector2(8,86)])
	var bores := []
	for p in [Vector2(.3,65),Vector2(0,-42),Vector2(0,-72),Vector2(0,82)]:
		bores.append(MeshKit.circle(6.6 if absf(p.y)<70 else 2.6,p,28))
	for station in BlockHead.PAN_PATTERN:
		if station.x> -215: continue
		bores.append(MeshKit.circle(3.05,station+Vector2(223.2,0),24))
		var tap := MeshKit.lathe(PackedVector2Array([Vector2(3.05,4),Vector2(7.7,4),
			Vector2(6.1,15),Vector2(0,15),Vector2(0,13.8),Vector2(3.05,13.1),Vector2(3.05,4)]),24)
		parts.append([tap,Transform3D(Basis(),Vector3(station.x,BlockHead.BEDPLATE_BOTTOM,station.y)*MM)])
	parts.append([BlockHead._drilled(flange,bores,4.0),
		Transform3D(BlockHead.FLAT,Vector3(-223.2,BlockHead.BEDPLATE_BOTTOM+2,0)*MM)])


## The pickup heel occupies a relieved seat in the bedplate. Keep that
## section with the lower casting when the pump comes off the crank.
static func pickup_seat() -> ArrayMesh:
	var pad := BlockHead.PICKUP_SEAT
	var xf := Transform3D(BlockHead.FLAT,(pad+Vector3(0,17,-8))*MM)
	var keep := Transform2D(0,Vector2(0,BlockHead.BEDPLATE_BOTTOM+10))*MeshKit.rounded_rect(48,20,1)
	var heel := Geometry2D.intersect_polygons(BlockHead.pickup_relief(),keep)[0]
	return MeshKit.merge([ [BlockHead._drilled(MeshKit.rounded_rect(19,38,7),
		[MeshKit.circle(6.8,Vector2(0,8)),MeshKit.circle(3.05,Vector2(0,-10))],34),xf],
		[MeshKit.extrude(heel,9),Transform3D(RotatingParts.yz_plane(),Vector3(-210.5,0,0)*MM)] ])


## 4884390AB parts list and underside photograph. Plunger, coil, plug and
## retaining ring are a static illustration, not a calibrated pressure law.
static func _regulator() -> Dictionary:
	var plunger := PackedVector2Array([Vector2(0,71.7),Vector2(4.64,71.7),
		Vector2(5.12,71.1),Vector2(5.12,66),Vector2(4.68,65.6),Vector2(4.68,59),
		Vector2(5.12,58.6),Vector2(5.12,52),Vector2(4.77,51.5),Vector2(4.02,51.5),
		Vector2(4.02,66.4),Vector2(0,66.4)])
	var cap := PackedVector2Array([Vector2(0,2),Vector2(4.78,2),Vector2(5.13,2.5),
		Vector2(5.13,9),Vector2(4.85,9.4),Vector2(2.41,9.4),Vector2(2.41,12.5),
		Vector2(0,12.5)])
	var clip := MeshKit.circle(5.19,Vector2.ZERO,48,.31,TAU-.31)
	clip.append_array(MeshKit.circle(4.18,Vector2.ZERO,48,TAU-.31,.31))
	var coil := MeshKit.helix(3.25,55.8,13.5,1.18,8)
	return {"plunger":MeshKit.lathe(plunger,36),"plug":MeshKit.lathe(cap,36),
		"spring":MeshKit.merge([[coil,Transform3D(Basis(),Vector3.UP*10.0*MM)]]),
		"clip":MeshKit.merge([MeshKit.plate(clip,1.06,Transform3D(BlockHead.FLAT,Vector3.UP*1.47))])}
