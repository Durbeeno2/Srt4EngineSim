## Accessory drive on the timing end, outboard of the timing covers. Two Poly-V
## belts: the inner one drives the generator, the outer one runs crank -> A/C
## compressor -> steering pump -> automatic tensioner. Pulley centres, bracket
## holes and the damper were read from the factory catalogue drawings of the
## 2.4 turbo after solving their viewpoints on the measured block and bedplate
## holes. Both belts close on their catalogue lengths (see belt_length).
## mm, build frame (timing end at -X, front of the car at -Z; see EngineModel).
class_name Accessories

const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const S = preload("res://scripts/engine_specs.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")

const DAMPER_X := -285.0          # inner face of the generator track
const PLANE_X := -318.0           # outer track: steering pump and compressor belt
const GEN_PLANE_X := -294.0       # inner track: generator belt
const DAMPER_R := 77.0            # ridge tips; lips 1 mm higher
const GEN_TRACK_R := 90.5
const RIB_COUNT := 4              # Mopar 4668380AF and 4891519AE (K040345/K040551)
const RIB_PITCH := 3.56           # PK automotive profile
const BELT_WIDTH := 14.0
const BELT_THICKNESS := 2.5       # backing above the pulley ridges
const BELT_LENGTHS := {"acc":1399.5,"gen":876.3} # effective, 55.1 and 34.5 in

const PUMP_FACE := -209.0         # steering support plate, timing side
const PUMP_BORES := [Vector2(189.3,-179.6),Vector2(133.6,-169.2),Vector2(122.9,-224.6)] # y, z
const SUPPORT_SEATS := [Vector3(-182.9,202,-101.4),Vector3(-196.5,64.4,-176.35)]

const GEN_PIVOT := Vector3(61,-95,4)            # lower eye from the pulley pivot
const GEN_SWING := Vector3(33,93.5,-3.5)        # middle of the upper eye, 29 mm wide
const GEN_FOOT := 121.0                         # screw seats of the lower bracket
const EAR_WIDTH := 29.0                         # upper ear, 14 - 43 Fig. 49
## Seat of the cable eye on the B+ stud and foot of the field socket, both at the top of the
## closed rear cover (8F - 25 Figs. 18 and 19, places from 14 - 43 Fig. 49).
const GEN_STUD := Vector3(150,55.5,-2)
const GEN_FIELD := Vector3(141,38,9)

const AC_PAD := -199.5            # lug faces on the lower strut bracket
const AC_LUGS := [Vector2(-272.5,-3),Vector2(-156.7,-3),Vector2(-272.5,-132),Vector2(-168.5,-132.3)]
const AC_GRIPS := [67.5,67.5,29.9,29.9]

const TENSIONER_PIVOT := Vector3(-305.3,68.3,-180.3)
const TENSIONER_GRIP := 44.7      # hub, up to the plate at -260.6
const TENSIONER_REACH := 20.0     # thread in the plate, not measured
const TENSIONER_PIN := Vector2(42.4,-179.2) # y, z of the locating hole
const TENSIONER_ARM := 55.9
const TENSIONER_ANGLE := -118.4   # solved from the belt length


static func tensioner_center() -> Vector2: # y, z
	var a := deg_to_rad(TENSIONER_ANGLE)
	return Vector2(TENSIONER_PIVOT.y+sin(a)*TENSIONER_ARM,TENSIONER_PIVOT.z-cos(a)*TENSIONER_ARM)


## Outer-belt pulleys in belt order (counter-clockwise in the drive plane u = -z, v = y),
## centres as (y, z). "back" pulleys ride on the smooth back of the belt.
static func pulleys() -> Array:
	return [
		{"name": "acc_crank", "c": Vector2(0, 0), "r": DAMPER_R, "plane": PLANE_X},
		{"name": "ac", "c": Vector2(-67.8, -221), "r": 63.5, "plane": PLANE_X},
		{"name": "ps_pump", "c": Vector2(158.6, -209.5), "r": 69.0, "plane": PLANE_X},
		{"name": "acc_tensioner", "c": tensioner_center(), "r": 34.0, "back": true, "plane": PLANE_X},
	]


## Generator belt: crank inner track and the generator pulley (68 mm over the lips).
static func gen_pulleys() -> Array:
	return [
		{"name": "gen_crank", "c": Vector2(0, 0), "r": GEN_TRACK_R, "plane": GEN_PLANE_X},
		{"name": "alternator", "c": Vector2(142.0, 190.9), "r": 32.5, "plane": GEN_PLANE_X},
	]


## Effective length: along the ridge tips, the backing thickness away on a back pulley.
static func belt_length(pl: Array) -> float:
	var length := 0.0
	var path := belt_centerline(pl,0.0,BELT_THICKNESS)
	for i in path.size(): length += path[i].distance_to(path[(i+1)%path.size()])
	return length


static func all_pulleys() -> Array:
	return pulleys() + gen_pulleys()


## Signed-radius tangencies in the (u = -Z, v = Y) drive plane.
static func belt_centerline(pl: Array, thick := BELT_THICKNESS, back := -1.0) -> PackedVector2Array:
	var n := pl.size()
	var cs: Array[Vector2] = []
	var ss: Array[float] = []
	for p in pl:
		var c: Vector2 = p["c"]
		cs.append(Vector2(-c.y, c.x))
		var smooth: bool = p.get("back", false)
		var r: float = p["r"] + (back if smooth and back >= 0.0 else thick * 0.5)
		ss.append(-r if smooth else r)
	var out_pt: Array[Vector2] = []
	var in_pt: Array[Vector2] = []
	in_pt.resize(n)
	for i in n:
		var j := (i + 1) % n
		var d := cs[j] - cs[i]
		var dh := d.normalized()
		var right := Vector2(dh.y, -dh.x)
		var sn := clampf((ss[i] - ss[j]) / d.length(), -0.99, 0.99)
		var nn := right * sqrt(1.0 - sn * sn) + dh * sn
		out_pt.append(cs[i] + nn * ss[i])
		in_pt[j] = cs[j] + nn * ss[j]
	var path := PackedVector2Array()
	for i in n:
		var r := absf(ss[i])
		var a0 := (in_pt[i] - cs[i]).angle()
		var a1 := (out_pt[i] - cs[i]).angle()
		var sw := a1 - a0
		if ss[i] > 0.0:
			while sw <= 0.0:
				sw += TAU
		else:
			while sw >= 0.0:
				sw -= TAU
		var steps := maxi(2, int(absf(sw) / 0.05))
		for k in steps + 1:
			var a := a0 + sw * k / steps
			path.append(cs[i] + Vector2(cos(a), sin(a)) * r)
	return path


## Accessory belt with a smooth backing for the idler and four centered PK ribs.
static func belt(pl: Array = [], plane_x := PLANE_X) -> ArrayMesh:
	var path := belt_centerline(pulleys() if pl.is_empty() else pl)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var rib_tip := PackedVector2Array()
	for i in path.size():
		var t := (path[(i + 1) % path.size()] - path[(i - 1 + path.size()) % path.size()]).normalized()
		var right := Vector2(t.y, -t.x)
		outer.append(path[i] + right * BELT_THICKNESS * 0.5)
		inner.append(path[i] - right * BELT_THICKNESS * 0.5)
		rib_tip.append(path[i] - right * (BELT_THICKNESS * 0.5 + 2.0))
	var axis := RotatingParts.yz_plane()
	var parts := [[MeshKit.frame_plate(outer, inner, BELT_WIDTH),
		Transform3D(axis, Vector3(plane_x, 0, 0) * MeshKit.MM)]]
	var rib := MeshKit.frame_plate(inner, rib_tip, 1.75)
	for i in RIB_COUNT:
		var x := plane_x + (i - (RIB_COUNT - 1) * 0.5) * RIB_PITCH
		parts.append([rib, Transform3D(axis, Vector3(x, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)


## Axial groove centres share the PK pitch, independently of pulley face width.
static func groove_section(r: float, width: float, start := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(r, start)])
	var mid := start + width * 0.5
	for i in RIB_COUNT:
		var x := mid + (i - (RIB_COUNT - 1) * 0.5) * RIB_PITCH
		points.append_array(PackedVector2Array([Vector2(r, x - 1.35), Vector2(r - 2.25, x), Vector2(r, x + 1.35)]))
	points.append(Vector2(r, start + width))
	return points


## Grooved pulley (local +Y = outward, away from the engine), ribs on the rim.
static func ribbed_pulley(r: float, width := 24.0, smooth := false) -> ArrayMesh:
	if smooth:
		return tensioner_roller(r,width)
	if width==24: return _clutch_pulley(r)
	var bore := 8.5
	var p := PackedVector2Array([Vector2(bore,-2),Vector2(bore+5,-2),Vector2(r-5,0)])
	p.append_array(groove_section(r,width))
	p.append_array(PackedVector2Array([Vector2(r-4,width),Vector2(r-7,width-2),
		Vector2(bore+6,width-9),Vector2(bore,width-9),Vector2(bore,-2)]))
	return MeshKit.lathe(p,88)


## 2004 Fig. 1 and Litens 04668509AE face. Smooth belt back runs on
## the uninterrupted outside of the shell, radial webs are inside the lips.
static func tensioner_roller(r: float, width: float) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(12,3),Vector2(17,3),Vector2(17,10),
		Vector2(r-2.4,10),Vector2(r-2.4,0),Vector2(r-0.5,0),Vector2(r,0.5),
		Vector2(r,width-0.5),Vector2(r-0.5,width),Vector2(r-2.4,width),
		Vector2(r-2.4,12),Vector2(17,12),Vector2(17,width-3),Vector2(12,width-3),Vector2(12,3)])
	var parts := [[MeshKit.lathe(profile,80),Transform3D.IDENTITY]]
	var vane := MeshKit.extrude(PackedVector2Array([Vector2(16.8,3),Vector2(r-2.2,1.4),
		Vector2(r-2.2,width-1.2),Vector2(20,width-1.4),Vector2(17,20.5)]),1.15)
	for k in 36:
		parts.append([vane,Transform3D(Basis(Vector3.UP,TAU*k/36),Vector3.ZERO)])
	return MeshKit.merge(parts)


## R&Y GG387, 9360 and 9361 (2004 SRT-4 2.4L). The 130 mm lip
## surrounds the four grooves. The pulley runs around the fixed field coil.
static func _clutch_pulley(r: float) -> ArrayMesh:
	var p := PackedVector2Array([Vector2(18,0),Vector2(25,0),Vector2(26,9),Vector2(49,10),
		Vector2(49,-20),Vector2(51,-20),Vector2(51,-1),Vector2(58,2),Vector2(64.4,2),
		Vector2(65,2.6),Vector2(65,3.7)])
	p.append_array(groove_section(r,16,4))
	p.append_array(PackedVector2Array([Vector2(65,20.3),Vector2(65,21.4),Vector2(64.4,22),
		Vector2(61,22),Vector2(60,19),Vector2(57,19),Vector2(57,21),Vector2(18,21),Vector2(18,0)]))
	return MeshKit.lathe(p,96)


## Driven armature, stepped damper ring and three ears. Local +Y is outboard.
static func clutch_plate() -> ArrayMesh:
	var parts := []
	var p := PackedVector2Array([Vector2(8,15),Vector2(17.8,15),Vector2(17.8,21.6),
		Vector2(56,21.6),Vector2(57,22.4),Vector2(57,25.5),Vector2(56,26.5),
		Vector2(40,26.5),Vector2(40,30),Vector2(44,30),Vector2(44,32),Vector2(42,33),
		Vector2(36,33),Vector2(36,37),Vector2(35,38),Vector2(32,38),Vector2(31,37),
		Vector2(31,30),Vector2(13,30),Vector2(11,29),Vector2(11,28),Vector2(8,28),Vector2(8,15)])
	parts.append([MeshKit.lathe(p,96),Transform3D.IDENTITY])
	var plate := MeshKit.circle(46,Vector2.ZERO,84)
	for i in 3:
		plate.append_array(MeshKit.circle(5.7,Vector2.from_angle(TAU*i/3)*49,18))
	plate = Geometry2D.convex_hull(plate)
	plate.resize(plate.size()-1)
	var rim := BlockHead._drilled(plate,[MeshKit.circle(39,Vector2.ZERO,80)],2.6)
	parts.append([rim,Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3.UP*.0277)])
	return MeshKit.merge(parts)


static func clutch_hardware() -> ArrayMesh:
	var parts := []
	var rivet := MeshKit.lathe(PackedVector2Array([Vector2(0,0),Vector2(4,0),
		Vector2(4,1.1),Vector2(3.5,1.7),Vector2(0,2)]),20)
	for i in 3:
		var a := i*TAU/3
		parts.append([rivet,Transform3D(Basis(),Vector3(49*cos(a),29,49*sin(a))*MeshKit.MM)])
		a += 0.53
		parts.append([rivet,Transform3D(Basis(),Vector3(21*cos(a),30,21*sin(a))*MeshKit.MM)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(10,1.6),24),Transform3D(Basis(),Vector3.UP*.0288)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(7,6),6,false),Transform3D(Basis(),Vector3.UP*.0326)])
	return MeshKit.merge(parts)


## Pulley pivot (mm, build frame) for a named accessory pulley; rotate about local X.
static func pulley_center(name: String) -> Vector3:
	for p in all_pulleys():
		if p["name"] == name:
			var c: Vector2 = p["c"]
			return Vector3(p["plane"] + (8.0 if name == "alternator" else 12.0), c.x, c.y)
	return Vector3.ZERO


## Mopar assembly photos: pressed steel pulley with dished web and three service holes.
## Pulley meshes use +Y as the outboard axis.
static func power_steering_pulley() -> ArrayMesh:
	# Rim 17 mm wide around the belt plane, lips 71 mm (142 mm over the flanges).
	var r: float = pulleys()[2]["r"]
	var rim := PackedVector2Array([Vector2(r - 5, 3.5), Vector2(r + 1.4, 3.5), Vector2(r + 2, 4.1), Vector2(r + 2, 4.6)])
	rim.append_array(groove_section(r, 14, 5.0))
	rim.append_array(PackedVector2Array([Vector2(r + 2, 19.4), Vector2(r + 2, 19.9), Vector2(r + 1.4, 20.5),
		Vector2(r - 2.5, 20.5), Vector2(r - 5, 18), Vector2(r - 5, 3.5)]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in 3:
		var angle := TAU * i / 3.0
		var hole := Vector2.from_angle(angle) * 36.0
		var contour := MeshKit.circle(r - 5, Vector2.ZERO, 24, angle - PI / 3, angle + PI / 3)
		var inner_end := Vector2.from_angle(angle + PI / 3) * 12
		var inner_start := Vector2.from_angle(angle - PI / 3) * 12
		contour.append_array(PackedVector2Array([inner_end, inner_start]))
		var front_outer := PackedVector3Array()
		var front_inner := PackedVector3Array()
		var back_outer := PackedVector3Array()
		var back_inner := PackedVector3Array()
		var rays := PackedFloat32Array()
		for j in 60:
			rays.append(TAU * j / 60.0)
		for p in contour:
			rays.append(fposmod((p - hole).angle(), TAU))
		rays.sort()
		for ray in rays:
			var direction := Vector2.from_angle(ray)
			for j in contour.size():
				var hit = Geometry2D.segment_intersects_segment(hole, hole + direction * r * 3.0,
					contour[j], contour[(j + 1) % contour.size()])
				if hit == null:
					continue
				var out_pos := _pulley_web_point(hit)
				var in_pos := _pulley_web_point(hole + direction * 9.2)
				front_outer.append(out_pos)
				front_inner.append(in_pos)
				back_outer.append(out_pos + Vector3.DOWN * 3.0)
				back_inner.append(in_pos + Vector3.DOWN * 3.0)
				break
		BlockHead._strip(st, front_outer, front_inner)
		BlockHead._strip(st, back_inner, back_outer)
		BlockHead._strip(st, front_inner, back_inner)
	# The hub ends flush with the shaft, its groove takes the puller.
	var hub := PackedVector2Array([Vector2(8.95, 2), Vector2(13, 2), Vector2(13, 12),
		Vector2(16.5, 12.5), Vector2(16.5, 16), Vector2(13.6, 16.6), Vector2(13.6, 19.5), Vector2(12.4, 20.2),
		Vector2(12.4, 21.6), Vector2(13.6, 22.2), Vector2(13.6, 24), Vector2(13, 24.5), Vector2(8.95, 24.5), Vector2(8.95, 2)])
	return MeshKit.merge([[MeshKit.lathe(rim, 72), Transform3D.IDENTITY],
		[MeshKit.lathe(hub, 48), Transform3D.IDENTITY], [MeshKit._finish(st), Transform3D.IDENTITY]])


static func _pulley_web_point(p: Vector2) -> Vector3:
	return Vector3(p.x, lerpf(12.6, 10.5, smoothstep(15.0, 54.0, p.length())), p.y)


## Pump support, factory drawing of the steering pump: one sheet normal to the
## shaft with a window, a lip along its free edge, an ear for the upper block
## screw and a tab for the lower one. Outline traced on the drawing.
const SUPPORT_EDGE := [Vector2(108.8,226.8),Vector2(142.4,227.3),Vector2(167.2,219.9),Vector2(191.8,211.6),
	Vector2(200.5,207.4),Vector2(205.4,202.3),Vector2(230.4,166.6),Vector2(253.6,128.2),Vector2(254.6,122.5),Vector2(252.6,115),
	Vector2(246.5,108.4),Vector2(238,105.8),Vector2(201.2,105.4)]
const SUPPORT_INNER := [Vector2(180,106),Vector2(172.35,109),Vector2(168,118.5),Vector2(159.7,124.8),Vector2(155.6,131),Vector2(156.4,140.4),
	Vector2(162.5,147.5),Vector2(164.4,157),Vector2(157.6,167),Vector2(146.4,176.5),Vector2(123.8,182.9),Vector2(97.4,190)]
const SUPPORT_WINDOW := [Vector2(180.9,158.5),Vector2(185.5,163.4),Vector2(194.4,166),Vector2(203.4,163.3),Vector2(209.1,155.9),
	Vector2(209.8,124.2),Vector2(204.8,117.5),Vector2(197,114.2),Vector2(189.2,117),Vector2(185.1,126.3)]


## Turned edge of a pressing: follows an outline (u, y), reaches from x0 to x0+depth.
static func _lip(path: PackedVector2Array, depths: PackedFloat32Array, x0: float, thick: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows := [PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for i in path.size():
		var t := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var inner := path[i]+Vector2(t.y,-t.x)*thick
		for k in 4:
			var q: Vector2 = path[i] if k<2 else inner
			rows[k].append(Vector3(x0+(depths[i] if k in [1,2] else 0.0),q.y,-q.x))
	for k in 4: BlockHead._strip(st,rows[k],rows[(k+1)%4],false)
	for e in [0,path.size()-1]:
		var ring := PackedVector3Array([rows[0][e],rows[1][e],rows[2][e],rows[3][e]])
		if e==0: ring.reverse()
		for tri in [[0,1,2],[0,2,3]]:
			for k: int in tri: st.add_vertex(ring[k]*MeshKit.MM)
	return [MeshKit._finish(st),Transform3D.IDENTITY]


static func _steering_support(body: Array, hardware: Array) -> ArrayMesh:
	var parts := []
	var yz := RotatingParts.yz_plane()
	var outline := PackedVector2Array([Vector2(97.4,223.5)]+SUPPORT_EDGE+SUPPORT_INNER)
	var holes := [PackedVector2Array(SUPPORT_WINDOW)]
	for p: Vector2 in PUMP_BORES: holes.append(MeshKit.circle(4.6,Vector2(-p.y,p.x),28))
	parts.append([BlockHead._drilled(BlockHead._fillet(outline,range(1,outline.size()),2.5),holes,4),
		Transform3D(yz,Vector3.RIGHT*(PUMP_FACE+2)*MeshKit.MM)])
	var lip := PackedVector2Array([Vector2(97.4,226.0)]+SUPPORT_EDGE)
	var depth := PackedFloat32Array()
	for q in lip: depth.append(lerpf(41,10.6,clampf(inverse_lerp(138,206,q.x),0,1)))
	parts.append(_lip(lip,depth,PUMP_FACE,3.8))
	# Ear and tab lie flat on their bosses, normal to the screws.
	var ear := PackedVector2Array([Vector2(-209,189),Vector2(-168,193),Vector2(-168,226),Vector2(-209,226)])
	parts.append([BlockHead._drilled(BlockHead._fillet(ear,[1,2],5),[MeshKit.circle(5.5,Vector2(-182.9,202),32)],4),
		Transform3D(Basis(),Vector3.FORWARD*.0994)])
	var tab := PackedVector2Array([Vector2(-209,110),Vector2(-209,52),Vector2(-204,49.5),Vector2(-191,51),Vector2(-182,57),
		Vector2(-179.2,65),Vector2(-181.5,76),Vector2(-185.7,90),Vector2(-184,99),Vector2(-180,106)])
	parts.append([BlockHead._drilled(BlockHead._fillet(tab,[2,3,4,5,6,7,8],3),[MeshKit.circle(5.5,Vector2(-196.5,64.4),32)],4),
		Transform3D(Basis(),Vector3.FORWARD*.17435)])
	var short := Bolt.make(10,1.5,25,8.5,10.3,true)
	for seat in SUPPORT_SEATS: hardware.append(Bolt.place(short,seat,Vector3.FORWARD))
	# 6101614, three M8 x 1.25 x 45 through the sheet into the pump.
	var long := Bolt.make(8,1.25,45,7.5,9.2,true)
	var lug := MeshKit.lathe(PackedVector2Array([Vector2(3.4,-60),Vector2(9.4,-60),Vector2(10.6,-58.8),Vector2(10.6,-16),
		Vector2(9.6,-14),Vector2(9.6,-10),Vector2(10.6,-8),Vector2(10.6,-1),Vector2(9.8,0),Vector2(3.4,0),Vector2(3.4,-60)]),32)
	for p: Vector2 in PUMP_BORES:
		var at := Vector3(PUMP_FACE,p.x,p.y)
		body.append([lug,Transform3D(RotatingParts.y_to_x(),at*MeshKit.MM)])
		hardware.append(Bolt.place(long,at+Vector3.RIGHT*4,Vector3.RIGHT))
	return MeshKit.merge(parts)


## PL 2004 VIN S 2.4 Turbo, steering hoses Fig. 20. The pressure tube
## threads into the pump. The return hose fits over the beaded tank outlet.
## Outlet and hose follow 00-engine-bay/05, the outlet sits under the lip at the inner front corner (PL 19-38 Figs. 8 and 9).
const PRESSURE_AXIS := Vector3(0,-.384615385,-.923076923)
## The tank and its cap stand level in the car, the outlet points straight down.
const RESERVOIR_LIP := Vector3(-220.82,335.64,-243.65)
const RESERVOIR_UP := Vector3(0,.98388,-.17883)
const RETURN_AXIS := -RESERVOIR_UP


static func pressure_seat() -> Vector3:
	return pulley_center("ps_pump")+Vector3(31,-10,-33)+PRESSURE_AXIS*16


static func return_root() -> Vector3:
	return Vector3(-199.04,231.31,-286.96)


## Cast pump with the reservoir on top. Shaft, boss, screw lugs and inlet are
## placed from the factory drawing, the body between them is approximate.
static func power_steering() -> Dictionary:
	var ps := pulley_center("ps_pump")
	var inward := RotatingParts.y_to_x()
	var body := []
	var tank := []
	var hardware := []
	var body_profile := PackedVector2Array([Vector2(0, -5), Vector2(19.2, -5), Vector2(20.2, -4), Vector2(20.2, 9),
		Vector2(17, 11), Vector2(17, 26), Vector2(31, 30), Vector2(38, 37), Vector2(38, 72), Vector2(34, 79),
		Vector2(31, 88), Vector2(0, 88), Vector2(0, -5)])
	body.append([MeshKit.lathe(body_profile, 44), Transform3D(inward, ps * MeshKit.MM)])
	Valvetrain.station(hardware,ps,8.9,-24.5,-4.9)
	# Bridges between the housing and the three screw lugs.
	for p: Vector2 in PUMP_BORES:
		var out := Vector2(p.y-ps.z,p.x-ps.y)
		var hull := Geometry2D.convex_hull(MeshKit.circle(9.4,Vector2(-p.y,p.x),20)+MeshKit.circle(17,Vector2(-ps.z,ps.y)+Vector2(-out.x,out.y)*.35,20))
		hull.resize(hull.size()-1)
		var ring := BlockHead._drilled(hull,[MeshKit.circle(3.4,Vector2(-p.y,p.x),20)],22)
		body.append([ring,Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*(ps.x+66)*MeshKit.MM)])
	for a in [0.34, 1.91, 3.48, 5.05]:
		var lug := Vector3(62, cos(a) * 33, sin(a) * 33)
		var shape := PackedVector2Array([Vector2(5, -11), Vector2(9, -11), Vector2(10, -6),
			Vector2(10, 13), Vector2(9, 17), Vector2(5, 17), Vector2(5, -11)])
		body.append([MeshKit.lathe(shape, 24), Transform3D(inward, (ps + lug) * MeshKit.MM)])
		hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(5.2, 6), 6, false),
			Transform3D(inward, (ps + lug + Vector3.RIGHT * 18) * MeshKit.MM)])
	var support := _steering_support(body, hardware)
	var seat := pressure_seat()
	# Inlet stub under the reservoir.
	body.append([MeshKit.tube(PackedVector3Array([ps+Vector3(66,20,-5),ps+Vector3(72,30,-9),Vector3(-233,196,-223),Vector3(-233,206,-227)]),12.5,24,true),Transform3D.IDENTITY])
	var pump := Fuel.port_shell(MeshKit.merge(body),[[seat,PRESSURE_AXIS,8.1,-29,1]])
	var boss := Fuel.turn([[7.6,-21],[12.8,-21],[12.6,-9],[11.6,-7],[11.6,-1],
		[10.9,0],[8.2,0],[7.6,-.9],[7.6,-21]],seat,Basis(Quaternion(Vector3.UP,PRESSURE_AXIS)),36)

	# The tank is a casting of its own, see its script for the photos it was solved from.
	var nipple := BlockHead._coolant_barb(return_root(),RETURN_AXIS,42,5.5)
	return {"body": MeshKit.merge([[pump],boss]), "hardware": MeshKit.merge(hardware), "support": support,
		"tank": MeshKit.merge([[preload("res://assets/steering_reservoir.res")],[nipple]])}


## Generator brackets. The screws sit on the four measured rear bosses, the two
## eyes lie opposite each other (PL 8F-26 Fig. 23, factory drawing). The arms
## between them follow PL 8F-24 Figs. 14 and 22, their exact shape is estimated.
static func _generator_mount(gen: Vector3, alu: Array, steel: Array) -> ArrayMesh:
	var cast := []
	var axis := RotatingParts.y_to_x()
	var yz := RotatingParts.yz_plane()
	var pivot := gen+GEN_PIVOT
	var sleeve := PackedVector2Array([Vector2(5.4,-28),Vector2(12,-28),Vector2(13,-26),
		Vector2(13,-21),Vector2(11.6,-19),Vector2(11.6,19),Vector2(13,21),
		Vector2(13,26),Vector2(12,28),Vector2(5.4,28),Vector2(5.4,-28)])
	cast.append([MeshKit.lathe(sleeve,36),Transform3D(axis,pivot*MeshKit.MM)])
	# Ears of the generator, tangent to its housing (radius 60 around the axis).
	var toward := Vector2(GEN_PIVOT.z,-GEN_PIVOT.y).normalized() # (u, y) from the lower eye to the shaft
	var ear := Geometry2D.convex_hull(MeshKit.circle(13,Vector2.ZERO,20)+PackedVector2Array([
		toward*46+toward.orthogonal()*34,toward*46-toward.orthogonal()*34]))
	ear.resize(ear.size()-1)
	var lug := BlockHead._drilled(ear,[MeshKit.circle(5.4)],12)
	for side in [-1,1]:
		alu.append([lug,Transform3D(yz,(pivot+Vector3.RIGHT*side*34)*MeshKit.MM)])
	# EDV alternator plate 8-205 items 7 and 11. One through bolt and
	# a separate locking nut, with the thread projecting past the nut.
	steel.append(Bolt.place(Bolt.make(10,1.5,105,9,10.5,true),pivot-Vector3.RIGHT*40,Vector3.LEFT))
	var lock:=MeshKit.lathe(PackedVector2Array([Vector2(5.9,0),Vector2(9.5,0),
		Vector2(9.5,8),Vector2(8.6,9),Vector2(5.9,9),Vector2(5.9,0)]),6,false)
	steel.append([Valvetrain._annulus(5.1,10.5,2),Transform3D(axis,(pivot+Vector3.RIGHT*41)*MeshKit.MM)])
	steel.append([lock,Transform3D(axis,(pivot+Vector3.RIGHT*42)*MeshKit.MM)])
	# Inclined web from the pivot tube to the two block pads, ribbed below.
	var root := Vector3(0,BlockHead.GENERATOR_LOWER[0].y,108)
	var run := Vector3(0,pivot.y,pivot.z)-root
	var slope := Basis(Vector3.RIGHT,run.normalized(),Vector3.RIGHT.cross(run.normalized()))
	var reach := run.length()
	var web := PackedVector2Array([Vector2(-190,-6),Vector2(-101,-6),Vector2(-101,10),Vector2(-118,34),
		Vector2(pivot.x+27,reach-24),Vector2(pivot.x+27,reach+4),Vector2(pivot.x-27,reach+4),Vector2(pivot.x-27,reach-14),Vector2(-196,20)])
	cast.append(MeshKit.plate(BlockHead._fillet(web,[1,2,3,8],7),8,Transform3D(slope,root)))
	for x: Vector2 in [Vector2(-184,pivot.x-22),Vector2(-108,pivot.x+22)]:
		var line := PackedVector3Array()
		for t in [0.0,.35,.7,.95]: line.append(root+run*t+Vector3.RIGHT*lerpf(x.x,x.y,smoothstep(0,.74,t))-slope.z*signf(slope.z.y)*6)
		cast.append([MeshKit.sweep(line,3.4,8,3.5,12,true,null,Vector3.UP),Transform3D.IDENTITY])
	var flange := MeshKit.circle(15,BlockHead.GENERATOR_LOWER[0],20)+MeshKit.circle(15,BlockHead.GENERATOR_LOWER[1],20)
	flange = Geometry2D.convex_hull(flange)
	flange.resize(flange.size()-1)
	var holes := []
	for pos: Vector2 in BlockHead.GENERATOR_LOWER:
		# The inner screw also holds the foot of the heat shield.
		var ear_gauge := 1.1 if pos==BlockHead.GENERATOR_LOWER[1] else 0.0
		holes.append(MeshKit.circle(5.5,pos))
		var depth := GEN_FOOT-BlockHead.GENERATOR_FACE
		cast.append([Valvetrain._annulus(5.5,12.5,depth),Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(pos.x,pos.y,GEN_FOOT-depth*.5)*MeshKit.MM)])
		steel.append(Bolt.place(Bolt.make(10,1.5,45,9,10.5,true),Vector3(pos.x,pos.y,GEN_FOOT+ear_gauge),Vector3.BACK))
	cast.append([BlockHead._drilled(flange,holes,10),Transform3D(Basis(),Vector3.BACK*(BlockHead.GENERATOR_FACE+9)*MeshKit.MM)])
	# Upper ear, as wide as the front frame, on the stud of the adjusting bracket.
	const Mount = preload("res://scripts/parts/generator_mount.gd")
	var upper := gen+GEN_SWING
	var top := Vector2(-GEN_SWING.z,GEN_SWING.y)
	var swing := Geometry2D.convex_hull(MeshKit.circle(12.5,Vector2.ZERO,20)+PackedVector2Array([
		-top.normalized()*44+top.normalized().orthogonal()*34,-top.normalized()*44-top.normalized().orthogonal()*34]))
	swing.resize(swing.size()-1)
	alu.append([BlockHead._drilled(swing,[MeshKit.circle(5.4)],EAR_WIDTH),Transform3D(yz,upper*MeshKit.MM)])
	steel.append([Mount.adjuster(upper.x-EAR_WIDTH*.5)])
	steel.append([Mount.feet()])
	return MeshKit.merge(cast)


## Molded receptacle with an open keyed shroud and recessed blade pair.
## Local +Z is the mating direction. Keep the engine harness unplugged.
static func _connector(dark: Array, steel: Array, base: Vector3, axes: Basis, w: float, h: float, depth: float) -> void:
	var outer := MeshKit.rounded_rect(w,h,4,4)
	var inner := MeshKit.rounded_rect(w-3.6,h-3.6,2.2,4)
	dark.append(MeshKit.plate(MeshKit.rounded_rect(w+3,h+3,4,4),5,Transform3D(axes,base+axes.z*2)))
	dark.append([MeshKit.frame_plate(outer,inner,depth),Transform3D(axes,(base+axes.z*(4+depth/2))*MeshKit.MM)])
	dark.append([MeshKit.frame_plate(MeshKit.rounded_rect(w+1,h+1,4.5,4),inner,1.5),
		Transform3D(axes,(base+axes.z*(depth+3.4))*MeshKit.MM)])
	var catch := PackedVector2Array([Vector2(-3,0),Vector2(-3,2.8),Vector2(0,2.8),Vector2(4,0)])
	dark.append(MeshKit.plate(catch,6,Transform3D(Basis(axes.z,axes.y,-axes.x),base+axes.z*(depth*.5+4)+axes.y*(h/2-.2))))
	for side in [-1,1]:
		var pin: Vector3 = base+axes.x*side*3.2
		steel.append(MeshKit.plate(MeshKit.rounded_rect(2.5,.95,.35,2),depth-3,Transform3D(axes,pin+axes.z*(depth*.5+2.5))))
		dark.append(MeshKit.plate(MeshKit.rounded_rect(4.1,2,.4,2),2,Transform3D(axes,pin+axes.z*5)))


## Local +X is inboard. This stamped fan and the pulley nut rotate with the
## spindle, behind and ahead of the fixed front bearing support respectively.
static func generator_rotor() -> ArrayMesh:
	var parts := []
	Valvetrain.station(parts,Vector3.ZERO,14,-10,-7)
	Valvetrain.station(parts,Vector3.ZERO,12,-18,-10,6)
	Valvetrain.station(parts,Vector3.ZERO,42,26.3,27)
	var blade := PackedVector2Array([Vector2(20,-3),Vector2(40,3),Vector2(42,5),Vector2(23,0)])
	for k in 12:
		var b := Basis(Vector3.RIGHT,k*TAU/12)*RotatingParts.yz_plane()
		parts.append(MeshKit.plate(blade,5,Transform3D(b,Vector3.RIGHT*24)))
	return MeshKit.merge(parts)


## PL/SRT-4 8F-23/24 Figs. 8,13,14. Denso 56029701AB (11040)
## front end, open rear bridge, ventilated black rectifier shield, separate
## B+ stud and field receptacle. Profiles scaled to the existing mounting ears.
static func _generator(gen: Vector3, alu: Array, steel: Array, dark: Array, copper: Array, locks: Array) -> void:
	var axis := RotatingParts.y_to_x()
	var yz := RotatingParts.yz_plane()
	Valvetrain.station(steel,gen,8.5,-19,24)
	Valvetrain.station(steel,gen,13,2,7)
	Valvetrain.station(alu,gen,20,7,26)
	Valvetrain.station(alu,gen,32,27,106)
	Valvetrain.station(dark,gen,48,27,103)
	Valvetrain.station(dark,gen,62.6,49,78)
	for ring in [[43,54,16,21],[59,63,23,26],[53,64,44,50],[53,64,77,82],[45,61,100,106]]:
		alu.append([Valvetrain._annulus(ring[0],ring[1],ring[3]-ring[2]),
			Transform3D(axis,(gen+Vector3.RIGHT*((ring[2]+ring[3])*.5))*MeshKit.MM)])
	# End turns visible through the cooling slots on both sides of the stator.
	var coil := MeshKit.tube(PackedVector3Array([Vector3(51,-12,-4),Vector3(53,-4,-4),
		Vector3(54,0,-2),Vector3(54,1,1),Vector3(53,-2,4),Vector3(51,-12,4)]),2.3,7,false)
	for k in 30:
		var a := TAU*k/30
		var b := Basis(Vector3.RIGHT,a)*Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)
		copper.append([coil,Transform3D(b*Basis(Vector3.RIGHT,PI),(gen+Vector3.RIGHT*33)*MeshKit.MM)])
		copper.append([coil,Transform3D(b,(gen+Vector3.RIGHT*92)*MeshKit.MM)])
	# The wide radial bridges support the front bearing, finer ribs form the vents.
	var spoke := PackedVector2Array([Vector2(16,8),Vector2(37,10),Vector2(55,17),
		Vector2(53,21),Vector2(16,20)])
	var rib := PackedVector2Array([Vector2(48,16),Vector2(58,18),Vector2(63,25),
		Vector2(64,45),Vector2(57,45),Vector2(56,28),Vector2(46,21)])
	var back := PackedVector2Array([Vector2(58,81),Vector2(64,81),Vector2(63,97),
		Vector2(60,102),Vector2(52,102),Vector2(57,95)])
	for k in 28:
		var a := TAU*k/28+.15
		var b := Basis(Vector3.RIGHT,a)*Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)
		alu.append(MeshKit.plate(rib,10 if k%7==0 else 6.3,Transform3D(b,gen)))
		alu.append(MeshKit.plate(back,5.8,Transform3D(b,gen)))
		if k%7==0:
			alu.append(MeshKit.plate(spoke,13,Transform3D(b,gen)))
			var dowel := gen+b.x*65
			Valvetrain.station(alu,dowel,5.6,15,45)
			Valvetrain.station(alu,dowel,5.6,82,102)
			Valvetrain.station(steel,dowel,2.3,12,104)
			Valvetrain.station(steel,dowel,4.5,10,15,6)
			Valvetrain.station(steel,dowel,4.4,102,105,6)
	# Closed rear cover with pressed rings, and the terminal block at its top.
	Valvetrain.station(steel,gen,52,98,104)
	dark.append([MeshKit.lathe(PackedVector2Array([Vector2(0,106),Vector2(61,106),Vector2(61,122),Vector2(60.4,129),Vector2(58.4,135),
		Vector2(54,139.4),Vector2(48,141.4),Vector2(42,141.8),Vector2(41,141),Vector2(34,141),Vector2(33,142.2),Vector2(26,142.2),
		Vector2(25,141.2),Vector2(18,141.2),Vector2(17,142.6),Vector2(0,142.6)]),72),Transform3D(axis,(gen+Vector3.LEFT*7.5)*MeshKit.MM)])
	dark.append(MeshKit.plate(BlockHead._fillet(PackedVector2Array([Vector2(-26,42),Vector2(20,42),Vector2(18,68),Vector2(-22,69)]),[2,3],6),31,Transform3D(yz,gen+Vector3.RIGHT*123)))
	# Copper B+ post is electrically isolated from the end frame by its boot.
	var stud := gen+Vector3(0,GEN_STUD.y,GEN_STUD.z)
	var seat := GEN_STUD.x
	Valvetrain.station(dark,stud,12.5,seat-14,seat-9)
	Valvetrain.station(locks,stud,11.2,seat-9,seat-7)
	Valvetrain.station(steel,stud,9.7,seat-7,seat-6)
	Valvetrain.station(steel,stud,8,seat-6,seat,6)
	Valvetrain.station(copper,stud,3.7,seat,seat+17)
	for i in 14:
		Valvetrain.station(copper,stud,4.1,seat+.5+i*1.1,seat+1.05+i*1.1,16)
	_connector(dark,steel,gen+GEN_FIELD,Basis(Vector3.RIGHT,.32)*yz,21,15,16)


# Shared by the port machining and the installed refrigerant line pads.
static func ac_axis(suction:bool) -> Vector3:
	return Vector3.UP.rotated(Vector3.RIGHT,-.29 if suction else -1.14)


static func ac_port(suction:bool) -> Vector3:
	return pulley_center("ac")+Vector3.RIGHT*(109 if suction else 113)+ac_axis(suction)*65


static func ac_stud(suction:bool) -> Vector3:
	return ac_port(suction)+Vector3.RIGHT*(-18 if suction else 18)


## PL/SRT-4 24-42 to 44 Figs. 4–6. R&Y GG387 images 9360–9362
## locate the coil retainer, two separate ports and back-cover switch.
## Port angles, lug thickness and connector dimensions scaled from photos.
static func _compressor(ac: Vector3, alu: Array, steel: Array, dark: Array) -> void:
	var axis := RotatingParts.y_to_x()
	# Hub, stationary field coil inside the belt rotor, and the two head seams.
	Valvetrain.station(steel,ac,18,-15,4)
	Valvetrain.station(steel,ac,8,-28,-15)
	Valvetrain.station(alu,ac,24,3,37)
	dark.append([Valvetrain._annulus(27,47.7,29),Transform3D(axis,(ac+Vector3.RIGHT*18.5)*MeshKit.MM)])
	Valvetrain.station(steel,ac,47.7,33,35)
	var barrel := PackedVector2Array([Vector2(0,34),Vector2(48,34),Vector2(55,37),
		Vector2(58,42),Vector2(59,48),Vector2(58,59),Vector2(55,61),Vector2(55,78),
		Vector2(58,80),Vector2(59,82),Vector2(59,86),Vector2(56,88),Vector2(55,93),
		Vector2(55,140),Vector2(58,143),Vector2(58,151),Vector2(54,160),Vector2(51,163),
		Vector2(48,165),Vector2(41,165),Vector2(39,168),Vector2(0,168)])
	alu.append([MeshKit.lathe(barrel,64),Transform3D(axis,ac*MeshKit.MM)])
	for x in [50,84,146]:
		Valvetrain.station(dark,ac,59.3 if x<90 else 58.3,x,x+1.1,64)
	# Longitudinal head bosses and the rear bolt caps.
	for i in 5:
		var a := TAU*i/5+.24
		var lug := ac+Vector3(0,cos(a)*49,sin(a)*49)
		Valvetrain.station(alu,lug,8.2,42,163,24)
		Valvetrain.station(steel,lug,6.3,163,164.6,20)
		Valvetrain.station(steel,lug,5.6,164.6,169,6)
	# Raised suction and discharge lands, each drilled from its own normal.
	for i in 2:
		var port := ac_axis(i==0)
		var pos := ac_port(i==0)-port*65
		var b := Basis(Vector3.RIGHT,port,Vector3.RIGHT.cross(port))
		var radius := 9 if i==0 else 7
		var lip := PackedVector2Array([Vector2(radius,48),Vector2(radius+6,48),
			Vector2(radius+6,63),Vector2(radius+4,65),Vector2(radius+.8,65),
			Vector2(radius,64),Vector2(radius,48)])
		alu.append([MeshKit.lathe(lip,32),Transform3D(b,pos*MeshKit.MM)])
		# Recessed seat for the open port; companion line stud and clamp boss.
		dark.append([MeshKit.lathe(RotatingParts._cyl_profile(radius-.1,1),24),Transform3D(b,(pos+port*56)*MeshKit.MM)])
		var stud := ac_stud(i==0)-port*65
		alu.append([MeshKit.lathe(RotatingParts._cyl_profile(7.4,14),20),Transform3D(b,(stud+port*57)*MeshKit.MM)])
		steel.append([MeshKit.lathe(RotatingParts._cyl_profile(3.7,21),18),Transform3D(b,(stud+port*71.5)*MeshKit.MM)])
	# High pressure cut-out switch is on the back cover, independent of
	# the clutch lead. Its electrical end points parallel to the compressor.
	var sw := ac+Vector3(0,12,-24)
	Valvetrain.station(alu,sw,15,165,173)
	Valvetrain.station(steel,sw,11.6,173,180,6)
	Valvetrain.station(dark,sw,9.8,180,185)
	_connector(dark,steel,sw+Vector3.RIGHT*185,RotatingParts.yz_plane(),17,13,13)
	var relief := ac+Vector3(0,-36,14)
	Valvetrain.station(alu,relief,11,164,171)
	Valvetrain.station(steel,relief,8,171,178,6)
	Valvetrain.station(dark,relief,3,178,178.4)
	# Clutch pigtail loops across the front casting, under a screw-down
	# retaining clip, and terminates in a keyed plug above the coil.
	var clip := ac+Vector3(50,45,-44)
	var path := PackedVector3Array([ac+Vector3(26,32,-30),ac+Vector3(29,41,-37),
		clip,ac+Vector3(66,35,-51),ac+Vector3(77,38,-51),
		ac+Vector3(95,50,-47),ac+Vector3(95,61,-47)])
	dark.append([MeshKit.tube(MeshKit.spline(path,4),3,10),Transform3D.IDENTITY])
	var tilt := Basis(Vector3.RIGHT,-.78)
	alu.append(MeshKit.plate(MeshKit.rounded_rect(22,22,3),9,Transform3D(tilt*BlockHead.FLAT,clip-tilt.y*6)))
	steel.append(MeshKit.plate(MeshKit.rounded_rect(8,21,2),2,Transform3D(tilt*BlockHead.FLAT,clip+tilt.y*3.4)))
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(4,3),6,false),
		Transform3D(tilt,(clip+tilt.y*5.7+tilt.z*7)*MeshKit.MM)])
	var end := path[-1]
	var up := Basis(Vector3.RIGHT,-PI/2)
	dark.append(MeshKit.plate(MeshKit.rounded_rect(15,12,4),8,Transform3D(up,end)))
	_connector(dark,steel,end+Vector3.UP*3,up,18,13,16)


## Batch by finish within each unit, so the inspection camera can show
## a single assembly without other accessories or loose hardware.
static func _batch(alu:Array, dark:Array, steel:Array) -> Dictionary:
	var result := {"Housing":MeshKit.merge(alu),"Detail":MeshKit.merge(dark),"Bolts":MeshKit.merge(steel)}
	alu.clear()
	dark.clear()
	steel.clear()
	return result



static func bodies() -> Dictionary:
	var alu := []
	var dark := []
	var steel := []
	var copper := []
	var locks := []
	var gen := pulley_center("alternator")
	_generator(gen,alu,steel,dark,copper,locks)
	var bracket := _generator_mount(gen, alu, steel)
	var ac := pulley_center("ac")
	var generator := _batch(alu,dark,steel)
	_compressor(ac,alu,steel,dark)
	# Four lugs of the housing on the pads of the lower strut bracket. The two
	# upper ones are long, their screw length is not listed.
	for i in 4:
		var c: Vector2 = AC_LUGS[i]
		var grip: float = AC_GRIPS[i]
		var side := 1.0 if i<2 else -1.0
		var mid := Vector3(c.x,c.y,AC_PAD-grip*.5)
		var pad := BlockHead._drilled(MeshKit.rounded_rect(22,30,8),[MeshKit.circle(5.4,Vector2(0,side*4),28)],grip)
		alu.append([pad,Transform3D(Basis(),(mid-Vector3(0,side*4,0))*MeshKit.MM)])
		var stem := Vector3(c.x,ac.y+side*46,clampf(ac.z,AC_PAD-grip+9,AC_PAD-9))
		alu.append(MeshKit.plate(MeshKit.rounded_rect(20,30,5),minf(grip,34)-4,Transform3D(Basis(),stem)))
		steel.append(Bolt.place(Bolt.make(10,1.5,45 if i>1 else 85,9,10.5,true),Vector3(c.x,c.y,AC_PAD-grip),Vector3.FORWARD))
	var compressor := _batch(alu,dark,steel)
	var tn := pulley_center("acc_tensioner")
	# 4668509AE, factory drawing: spring case on the bracket plate, one hub
	# screw, arm in front of the case, roller in front of the arm.
	var can := TENSIONER_PIVOT
	var along := RotatingParts.y_to_x()
	var drum := PackedVector2Array([Vector2(7,14),Vector2(24,14),Vector2(26,16),Vector2(29,17),Vector2(30,19),
		Vector2(30,38),Vector2(29,40),Vector2(29,43),Vector2(27.5,44.7),Vector2(7,44.7),Vector2(7,14)])
	alu.append([MeshKit.lathe(drum,60),Transform3D(along,can*MeshKit.MM)])
	dark.append([Valvetrain._annulus(23,28.6,2.6),Transform3D(along,(can+Vector3.RIGHT*12.6)*MeshKit.MM)])
	steel.append([Valvetrain._annulus(5.45,7,TENSIONER_GRIP-5),
		Transform3D(along,(can+Vector3.RIGHT*(5+(TENSIONER_GRIP-5)*.5))*MeshKit.MM)])
	steel.append(Bolt.place(Bolt.make(10,1.5,TENSIONER_GRIP-5+TENSIONER_REACH,8.5,10.3,true),
		can+Vector3.RIGHT*5,Vector3.LEFT))
	var yz := RotatingParts.yz_plane()
	var arm := Vector2(-(tn.z-can.z),tn.y-can.y)
	var plate := Geometry2D.convex_hull(MeshKit.circle(25,Vector2.ZERO,40)+MeshKit.circle(19,arm,36)
		+MeshKit.circle(6,Vector2(29,-12),12))
	plate.resize(plate.size()-1)
	alu.append([BlockHead._drilled(plate,[MeshKit.circle(15,Vector2.ZERO,48)],9),Transform3D(yz,(can+Vector3.RIGHT*4.5)*MeshKit.MM)])
	alu.append([Valvetrain._annulus(7,15.4,4),Transform3D(along,(can+Vector3.RIGHT*8)*MeshKit.MM)])
	alu.append(MeshKit.plate(MeshKit.rounded_rect(13,15,2),20,Transform3D(yz*Basis(Vector3.BACK,-.35),can+yz.x*30-Vector3.UP*13+Vector3.RIGHT*11)))
	for side in [-1,1]:
		var along_arm := arm.normalized()
		var rib := MeshKit.rounded_rect(arm.length()-24,5,2)
		alu.append(MeshKit.plate(rib,7,Transform3D(yz*Basis(Vector3(along_arm.x,along_arm.y,0),Vector3(-along_arm.y,along_arm.x,0),Vector3.BACK),
			can+Vector3.RIGHT*11+yz*Vector3(arm.x*.55-along_arm.y*side*15,arm.y*.55+along_arm.x*side*15,0))))
	# Locating pin in the second hole of the plate.
	Valvetrain.station(steel,Vector3(can.x,TENSIONER_PIN.x,TENSIONER_PIN.y),3.9,38,51)
	Valvetrain.station(steel,tn,11.8,-22,8)
	Valvetrain.station(steel,tn,7.5,-27.5,-23,6)
	var dust := PackedVector2Array([Vector2(8,-22.6),Vector2(13,-22.6),Vector2(16,-24),
		Vector2(20,-24),Vector2(21.5,-23.3),Vector2(22,-21.6),Vector2(21,-21.1),
		Vector2(19,-21.5),Vector2(15,-21.5),Vector2(11.8,-19),Vector2(8,-19),Vector2(8,-22.6)])
	steel.append([MeshKit.lathe(dust,64),Transform3D(along,tn*MeshKit.MM)])
	return {"Generator":generator,"AC":compressor,"locks":MeshKit.merge(locks),"copper":MeshKit.merge(copper),
		"bracket": bracket, "alu": MeshKit.merge(alu), "dark": MeshKit.merge(dark), "steel": MeshKit.merge(steel)}
