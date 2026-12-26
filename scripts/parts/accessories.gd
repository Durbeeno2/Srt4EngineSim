## Front-end accessory drive on the timing end, outboard of the timing covers, from the factory
## service manual (Fig. 1 "Accessory Drive Belts", 2003-05 SRT-4 2.4L Turbo): TWO Poly-V belts.
## The inner belt drives the generator alone; the generator sits on the rear (exhaust) side a
## little above the crank, above the oil filter and the right axle shaft, with a heat shield, and
## is tensioned by an adjusting bolt and locking nut. The outer belt runs crank -> automatic
## tensioner -> power-steering pump (high, front) -> A/C compressor (low, front).
## mm, build frame (timing end at -X, intake/front at -Z, exhaust/rear at +Z; see EngineModel).
class_name Accessories

const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const STRUT_FEET := [Vector2(-183,199),Vector2(-159,79)]
const PUMP_EARS := [Vector2(-29,-29),Vector2(-29,29),Vector2(30,29)]
const SHIELD_X := [47,98]
const SHIELD_AXIS := Vector3(0,.819152,.573576) # 55° sector of the stamped shield
const GEN_LOWER := [Vector2(-194,87),Vector2(-136,87),Vector2(-194,25)]
const AC_SEATS := [Vector3(-207,19,-126),Vector3(-176,44,-126)]
const AC_X := [70.0,140.0]
const TENSIONER_PIVOT := Vector3(-304,61,-168)
const TENSIONER_GRIP := 44.0
const TENSIONER_REACH := 20.0 # depth in the bracket is fitted
const S = preload("res://scripts/engine_specs.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")

const DAMPER_X := Valvetrain.BELT_X - 38.0      # damper's inner face (see crank_damper)
const GEN_PLANE_X := DAMPER_X - 9.0             # inner track: generator belt
const PLANE_X := DAMPER_X - 32.0                # outer track: power-steering / A/C belt
const DAMPER_R := 78.0
const GEN_TRACK_R := 76.0
const RIB_COUNT := 4                          # Mopar 4668380AF and 4891519AE (K040345/K040551)
const RIB_PITCH := 3.56                       # PK automotive profile
const BELT_WIDTH := 14.0
const BELT_THICKNESS := 5.0


## Outer-belt pulleys in belt order (counter-clockwise seen in the (u = -z, v = y) drive plane),
## centres as (y, z). Scaled from the factory figure (damper 155 mm across). "back" pulleys ride
## on the belt's smooth back.
static func pulleys() -> Array:
	return [
		{"name": "acc_crank", "c": Vector2(0, 0), "r": DAMPER_R, "plane": PLANE_X},
		{"name": "ac", "c": Vector2(-66, -204), "r": 63.5, "plane": PLANE_X},
		{"name": "ps_pump", "c": Vector2(156, -206), "r": 60.0, "plane": PLANE_X},
		{"name": "acc_tensioner", "c": Vector2(19, -139), "r": 32.0, "back": true, "plane": PLANE_X},
	]


## Generator belt: crank inner track and the generator pulley.
static func gen_pulleys() -> Array:
	return [
		{"name": "gen_crank", "c": Vector2(0, 0), "r": GEN_TRACK_R, "plane": GEN_PLANE_X},
		{"name": "alternator", "c": Vector2(128, 184), "r": 31.0, "plane": GEN_PLANE_X},
	]


static func all_pulleys() -> Array:
	return pulleys() + gen_pulleys()


## Signed-radius tangencies in the (u = -Z, v = Y) drive plane.
static func belt_centerline(pl: Array, thick := BELT_THICKNESS) -> PackedVector2Array:
	var n := pl.size()
	var cs: Array[Vector2] = []
	var ss: Array[float] = []
	for p in pl:
		var c: Vector2 = p["c"]
		cs.append(Vector2(-c.y, c.x))
		var r: float = p["r"] + thick * 0.5
		ss.append(-r if p.get("back", false) else r)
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
		var steps := maxi(2, int(absf(sw) / 0.1))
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
		rib_tip.append(path[i] - right * (BELT_THICKNESS * 0.5 + 1.6))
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
	var r: float = pulleys()[2]["r"]
	var rim := PackedVector2Array([Vector2(r - 5, 0)])
	rim.append_array(groove_section(r, 24))
	rim.append_array(PackedVector2Array([Vector2(r - 1.2, 25),
		Vector2(r - 3.5, 24.4), Vector2(r - 6, 19), Vector2(r - 7, 16), Vector2(r - 5, 0)]))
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
	var hub := PackedVector2Array([Vector2(6.8, -4), Vector2(12, -4), Vector2(12, 12),
		Vector2(16, 12.5), Vector2(16, 16.5), Vector2(13, 18), Vector2(6.8, 18), Vector2(6.8, -4)])
	return MeshKit.merge([[MeshKit.lathe(rim, 72), Transform3D.IDENTITY],
		[MeshKit.lathe(hub, 48), Transform3D.IDENTITY], [MeshKit._finish(st), Transform3D.IDENTITY]])


static func _pulley_web_point(p: Vector2) -> Vector3:
	return Vector3(p.x, lerpf(13.0, 20.0, smoothstep(15.0, 54.0, p.length())), p.y)


static func strut_seat(p:Vector2) -> Vector3:
	return Vector3(p.x,p.y,-BlockHead._crankcase_half_span(p.y)-25)


## PL 19-38 Figs.9–10, EDV 6101503 x2, 6101234 x3. Cup profiles fitted.
## SRT-4 FSM 2003, Steering / Pump / Installation, steps 3-5. Three long
## fasteners pass through the rear support and pump into the engine cover.
## The two block feet straddle the water inlet (owner's stripped-engine photo).
static func _steering_support(ps: Vector3, body: Array, hardware: Array) -> ArrayMesh:
	var plates := []
	var along_x := RotatingParts.y_to_x()
	var washer := MeshKit.lathe(RotatingParts._cyl_profile(10.5, 3), 28)
	var hex_head := MeshKit.lathe(RotatingParts._cyl_profile(8, 7), 6, false)
	var rear := ps + Vector3.RIGHT * 84
	# Folded rear plate with a relief for the round pump cover, in (-Z,Y).
	var outside := PackedVector2Array([Vector2(-50,-47), Vector2(-50,43), Vector2(-23,43),
		Vector2(-8,32), Vector2(40,-13), Vector2(42,-31), Vector2(32,-43), Vector2(-28,-43)])
	var inside := PackedVector2Array([Vector2(-22,-12), Vector2(-22,13), Vector2(-16,19),
		Vector2(-8,19), Vector2(18,-6), Vector2(18,-15), Vector2(10,-21), Vector2(-15,-21)])
	plates.append([MeshKit.frame_plate(outside, inside, 4), Transform3D(RotatingParts.yz_plane(), rear * MeshKit.MM)])
	var sleeve := MeshKit.lathe(PackedVector2Array([Vector2(5,25), Vector2(10,25), Vector2(11,28),
		Vector2(11,79), Vector2(10,82), Vector2(5,82), Vector2(5,25)]), 28)
	for yz in PUMP_EARS:
		var lug := ps + Vector3(0, yz.x, yz.y)
		body.append([sleeve, Transform3D(along_x, lug * MeshKit.MM)])
		plates.append([MeshKit.lathe(RotatingParts._cyl_profile(12, 16), 28),
			Transform3D(along_x, (lug + Vector3.RIGHT * 17) * MeshKit.MM)])
		hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(5, 68), 20),
			Transform3D(along_x, (lug + Vector3.RIGHT * 53) * MeshKit.MM)])
		hardware.append([washer, Transform3D(along_x, (lug + Vector3.RIGHT * 87.5) * MeshKit.MM)])
		hardware.append([hex_head, Transform3D(along_x, (lug + Vector3.RIGHT * 92.5) * MeshKit.MM)])
	# Threaded cover flange, outboard of the pump body and behind the pulley.
	# The edge beside the water pump terminates clear of the timing case.
	var flange := PackedVector2Array([Vector2(-61,-48), Vector2(-61,40), Vector2(-24,44),
		Vector2(43,-18), Vector2(41,-34), Vector2(30,-42), Vector2(-25,-42)])
	var relief := PackedVector2Array([Vector2(-22,-12), Vector2(-22,16), Vector2(-10,24),
		Vector2(24,-9), Vector2(20,-16), Vector2(10,-23), Vector2(-11,-23)])
	plates.append([MeshKit.frame_plate(flange, relief, 7),
		Transform3D(RotatingParts.yz_plane(), (ps + Vector3.RIGHT * 12.5) * MeshKit.MM)])
	# Radiator-side return of the pressing. The open window leaves the inlet and strap visible.
	var rim := PackedVector2Array([Vector2(-222,94), Vector2(-222,197), Vector2(-192,209),
		Vector2(-183,212), Vector2(-174,209), Vector2(-169,199), Vector2(-156,128),
		Vector2(-144,100), Vector2(-144,78), Vector2(-149,69), Vector2(-159,65), Vector2(-215,81)])
	var window := PackedVector2Array([Vector2(-207,106), Vector2(-207,151), Vector2(-202,163),
		Vector2(-196,166), Vector2(-186,166), Vector2(-181,161), Vector2(-172,126),
		Vector2(-169,114), Vector2(-171,104), Vector2(-179,98), Vector2(-185,96), Vector2(-202,96)])
	var face_z := rear.z + 49
	var bores:=[window]
	for foot in STRUT_FEET: bores.append(MeshKit.circle(11.1,foot,32))
	plates.append([BlockHead._drilled(rim, bores, 5), Transform3D(Basis(), Vector3(0,0,face_z) * MeshKit.MM)])
	# Fade the pressing's two stiffening beads into the sheet at the fold.
	for rib in [PackedVector3Array([Vector3(-219,187,face_z), Vector3(-210,187,face_z),
			Vector3(-200,188,face_z), Vector3(-181,194,face_z)]),
			PackedVector3Array([Vector3(-213,86,face_z), Vector3(-205,86,face_z),
			Vector3(-188,84,face_z), Vector3(-160,80,face_z)])]:
		plates.append([MeshKit.sweep(rib, PackedFloat32Array([2,5,6,6]), PackedFloat32Array([1,4,5,5]),
			2.4, 16, true, null, Vector3.FORWARD), Transform3D.IDENTITY])
	# The short M10s must reach the block. Recess their seats into the
	# stamped return, with clearance for both the shank and washer.
	var screw:=Bolt.make(10,1.5,25,8.5,10.3,true)
	for p in STRUT_FEET:
		var seat:=strut_seat(p)
		var depth:=seat.z-face_z
		var cup:=PackedVector2Array([Vector2(5.45,0),Vector2(11.1,0),
			Vector2(11.1,-depth-2.5),Vector2(13.2,-depth-2.5),Vector2(13.2,-depth+1),
			Vector2(12.2,-depth+5),Vector2(12.2,5),Vector2(5.45,5),Vector2(5.45,0)])
		plates.append([MeshKit.lathe(cup,32),Transform3D(Basis(Vector3.RIGHT,PI/2),seat*MeshKit.MM)])
		hardware.append(Bolt.place(screw,seat,Vector3.FORWARD))
	return MeshKit.merge(plates)


## PL 2004 VIN S 2.4 Turbo, steering hoses Fig. 20. The pressure tube
## threads into the pump. The return hose fits over the beaded tank outlet.
## Locations fitted to the existing pump and reservoir, in engine mm.
const PRESSURE_AXIS := Vector3(0,-.384615385,-.923076923)
const RETURN_AXIS := Vector3(0,-.96,-.28)


static func pressure_seat() -> Vector3:
	return pulley_center("ps_pump")+Vector3(31,-10,-33)+PRESSURE_AXIS*16


static func return_root() -> Vector3:
	return pulley_center("ps_pump")+Vector3(78,46,-43)


## Owner's Modern Performance photos: cast pump, integral side-offset molded reservoir and cap.
static func power_steering() -> Dictionary:
	var ps := pulley_center("ps_pump")
	var inward := RotatingParts.y_to_x()
	var body := []
	var tank := []
	var hardware := []
	var body_profile := PackedVector2Array([Vector2(0, 5), Vector2(16, 5), Vector2(17, 25),
		Vector2(31, 28), Vector2(38, 36), Vector2(38, 68), Vector2(34, 74),
		Vector2(31, 82), Vector2(0, 82)])
	body.append([MeshKit.lathe(body_profile, 44), Transform3D(inward, ps * MeshKit.MM)])
	hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(6.8, 26), 28),
		Transform3D(inward, (ps - Vector3.RIGHT * 6) * MeshKit.MM)])
	Valvetrain.station(hardware,ps,12.5,4,7)
	for a in [0.0, PI/2, PI, 3*PI/2]:
		var lug := Vector3(57, cos(a) * 36, sin(a) * 36)
		var shape := PackedVector2Array([Vector2(5, -11), Vector2(11, -11), Vector2(12, -6),
			Vector2(12, 13), Vector2(9, 17), Vector2(5, 17), Vector2(5, -11)])
		body.append([MeshKit.lathe(shape, 24), Transform3D(inward, (ps + lug) * MeshKit.MM)])
		hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(5.8, 6), 6, false),
			Transform3D(inward, (ps + lug + Vector3.RIGHT * 18) * MeshKit.MM)])
	var support := _steering_support(ps, body, hardware)
	var seat := pressure_seat()
	var pump := Fuel.port_shell(MeshKit.merge(body),[[seat,PRESSURE_AXIS,8.1,-29,1]])
	var boss := Fuel.turn([[7.6,-21],[12.8,-21],[12.6,-9],[11.6,-7],[11.6,-1],
		[10.9,0],[8.2,0],[7.6,-.9],[7.6,-21]],seat,Basis(Quaternion(Vector3.UP,PRESSURE_AXIS)),36)

	var base := ps + Vector3(52, 46, -13)
	var neck := base + Vector3(-6, 61, -9)
	var tank_path := PackedVector3Array([base + Vector3.DOWN * 20, base + Vector3.DOWN * 10,
		base, base + Vector3.UP * 4, base + Vector3(-1, 11, -1), base + Vector3(-3, 33, -4),
		neck + Vector3.DOWN * 8, neck])
	tank.append([MeshKit.sweep(tank_path, PackedFloat32Array([24,32,47,48,44,40,34,30]),
		PackedFloat32Array([22,28,39,39,35,33,29,25]), 3.6, 36, true, null, Vector3.FORWARD, 12.4), Transform3D.IDENTITY])
	# The cap-mounted level indicator passes through the collar into the reservoir.
	var neck_profile := PackedVector2Array([Vector2(12.4,0), Vector2(15,0), Vector2(15,8),
		Vector2(17,9), Vector2(17,11.5), Vector2(16.5,12), Vector2(12.4,12), Vector2(12.4,0)])
	tank.append([MeshKit.lathe(neck_profile, 36), Transform3D(Basis(), neck * MeshKit.MM)])
	var port := return_root()
	var reservoir := Fuel.port_shell(MeshKit.merge(tank),[[port,RETURN_AXIS,4.5,-4,24]])
	var nipple := BlockHead._coolant_barb(port,RETURN_AXIS,42,5.5)
	return {"lip": neck + Vector3.UP * 12, "body": MeshKit.merge([[pump],boss]),
		"tank": MeshKit.merge([[reservoir],[nipple]]), "hardware": MeshKit.merge(hardware), "support": support}


# Group 8F Figs 9, 16-17 and Mopar generator exploded view. Dimensions
# scaled to the existing case and rear casting. All pivot bores share one axis.
static func _generator_mount(gen: Vector3, alu: Array, steel: Array) -> ArrayMesh:
	var cast := []
	var axis := RotatingParts.y_to_x()
	var rear := Basis(Vector3.RIGHT,PI/2)
	var yz := RotatingParts.yz_plane()
	var pivot := gen + Vector3(70,-77,-30)
	var bolt := MeshKit.lathe(RotatingParts._cyl_profile(8.9,7),6,false)
	var sleeve := PackedVector2Array([Vector2(5.4,-28),Vector2(12,-28),Vector2(13,-26),
		Vector2(13,-21),Vector2(11,-19),Vector2(11,19),Vector2(13,21),
		Vector2(13,26),Vector2(12,28),Vector2(5.4,28),Vector2(5.4,-28)])
	cast.append([MeshKit.lathe(sleeve,36),Transform3D(axis,pivot*MeshKit.MM)])
	var ear := MeshKit.circle(13,Vector2.ZERO,18,PI,TAU)
	ear.append_array(PackedVector2Array([Vector2(13,19),Vector2(5,35),Vector2(-23,27),Vector2(-13,4)]))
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
	# Offset web between the pivot tube and the three block pads. Raised
	# edge flanges leave the underside of the bridge recessed.
	var web := PackedVector2Array([Vector2(-241,147),Vector2(-238,144),Vector2(-207,120),
		Vector2(-199,117),Vector2(-182,117),Vector2(-182,123),Vector2(-190,143),Vector2(-191,147)])
	cast.append(MeshKit.plate(web,7,Transform3D(BlockHead.FLAT,Vector3(0,pivot.y,0))))
	for line in [PackedVector3Array([Vector3(-237,51,146),Vector3(-234,51,144),Vector3(-198,51,118)]),
			PackedVector3Array([Vector3(-194,51,146),Vector3(-193,51,142),Vector3(-182,51,118)])]:
		cast.append([MeshKit.sweep(line,3,8,3.5,12,true,null,Vector3.UP),Transform3D.IDENTITY])
	var flange := PackedVector2Array([Vector2(-207,25),Vector2(-207,87),Vector2(-203,97),
		Vector2(-194,100),Vector2(-136,100),Vector2(-126,96),Vector2(-123,89),
		Vector2(-123,80),Vector2(-131,71),Vector2(-150,69),Vector2(-163,66),Vector2(-177,55),
		Vector2(-181,19),Vector2(-188,12),Vector2(-199,12),Vector2(-205,17)])
	var holes := []
	for pos in GEN_LOWER:
		holes.append(MeshKit.circle(5.5,pos))
		var foot := Vector3(pos.x,pos.y,0)
		var z := BlockHead._crankcase_half_span(pos.y)+(10 if pos.y == 25 else 16)
		var pad := PackedVector2Array([Vector2(5.5,z),Vector2(12,z),Vector2(13,119),
			Vector2(12,121),Vector2(5.5,121),Vector2(5.5,z)])
		cast.append([MeshKit.lathe(pad,28),Transform3D(rear,foot*MeshKit.MM)])
		if pos.y==87:
			steel.append(Bolt.place(Bolt.make(10,1.5,45,9,10.5,true),foot+Vector3.BACK*121,Vector3.BACK))
		else:
			# Third pad by the shield support, length unconfirmed.
			steel.append(Bolt.place(Bolt.make(10,0,36,9,10.5,true),foot+Vector3.BACK*121,Vector3.BACK))
	cast.append([BlockHead._drilled(flange,holes,8),Transform3D(Basis(),Vector3.BACK*0.117)])
	# Upper T-bolt guide and its bent return. Slot runs along the
	# adjustment screw and remains open on either side of the cross-pin.
	var upper := gen + Vector3(54,76,-24)
	var guide := MeshKit.frame_plate(MeshKit.rounded_rect(92,25,6),MeshKit.rounded_rect(67,11,5),5)
	cast.append([guide,Transform3D(yz,(upper+Vector3(0,0,-11))*MeshKit.MM)])
	var fold := PackedVector2Array([Vector2(-2,33),Vector2(22,33),Vector2(24,27),
		Vector2(26,-5),Vector2(32,-19),Vector2(43,-29),Vector2(65,-41),
		Vector2(95,-49),Vector2(97,-54),Vector2(-2,-54)])
	cast.append(MeshKit.plate(fold,5,Transform3D(BlockHead.FLAT,upper+Vector3.UP*12)))
	var stop := BlockHead._drilled(MeshKit.rounded_rect(25,22,3),[MeshKit.circle(4.4)],5)
	cast.append([stop,Transform3D(Basis(),(upper+Vector3(10,0,33))*MeshKit.MM)])
	# The return seats against the two existing stepped bosses on the jacket.
	var back := Vector3(-153,203,106)
	var feet := []
	for p in BlockHead.GENERATOR_UPPER:
		var foot := Vector3(p.x,p.y,109)
		feet.append(MeshKit.circle(5.5,p-Vector2(back.x,back.y)))
		steel.append(Bolt.place(Bolt.make(10,1.5,25,9,10.5,true),foot,Vector3.BACK))
	cast.append([BlockHead._drilled(MeshKit.rounded_rect(77,32,8),feet,6),Transform3D(Basis(),back*MeshKit.MM)])
	alu.append([lug,Transform3D(Basis(Vector3.RIGHT,PI)*yz,(upper+Vector3.LEFT*9)*MeshKit.MM)])
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(5,43),24),Transform3D(axis,(upper+Vector3.LEFT*3)*MeshKit.MM)])
	steel.append([bolt,Transform3D(axis,(upper+Vector3.LEFT*18.5)*MeshKit.MM)])
	steel.append(Bolt.place(Bolt.make(8,1.25,95,7.5,9,true),upper+Vector3(10,0,35.5),Vector3.BACK))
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
	# The back shield is a shell with real arcuate openings over the rectifier.
	var vents := []
	for radius in [31.0,39.0,47.0]:
		for k in 9:
			if k in [4,7] or (k==6 and radius>39): continue
			var a := TAU*k/9
			var slot := MeshKit.circle(radius+1.6,Vector2.ZERO,6,a+.086,a+.57)
			slot.append_array(MeshKit.circle(radius-1.6,Vector2.ZERO,6,a+.57,a+.086))
			vents.append(slot)
	Valvetrain.station(steel,gen,52,104,111)
	dark.append([Valvetrain._annulus(53,56,17),Transform3D(axis,(gen+Vector3.RIGHT*113.5)*MeshKit.MM)])
	dark.append([BlockHead._drilled(MeshKit.circle(56,Vector2.ZERO,80),vents,2.8),
		Transform3D(yz,(gen+Vector3.RIGHT*123)*MeshKit.MM)])
	var bridge := MeshKit.circle(15)
	for i in 3:
		var p := Vector2.from_angle(TAU*i/3+0.48)*25
		bridge.append_array(MeshKit.circle(7,p,14))
		var seat := gen+yz.x*p.x+yz.y*p.y
		Valvetrain.station(dark,seat,8.2,124,129)
		Valvetrain.station(steel,seat,5.8,129,130)
		Valvetrain.station(steel,seat,4,130,133,6)
	bridge = Geometry2D.convex_hull(bridge)
	bridge.resize(bridge.size()-1)
	dark.append(MeshKit.plate(bridge,4,Transform3D(yz,gen+Vector3.RIGHT*126)))
	# Copper B+ post is electrically isolated from the end frame by its boot.
	var stud := gen+Vector3(0,1,47)
	Valvetrain.station(dark,stud,13.5,106,128)
	Valvetrain.station(locks,stud,11.7,128,131)
	Valvetrain.station(steel,stud,9.7,131,133)
	Valvetrain.station(steel,stud,8,133,139,6)
	Valvetrain.station(copper,stud,3.7,139,148)
	for i in 7:
		Valvetrain.station(copper,stud,4.1,139.5+i*1.1,140.05+i*1.1,16)
	_connector(dark,steel,gen+Vector3(124,41,14),Basis(Vector3.RIGHT,.32)*yz,21,15,16)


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
	# stamped heat shield over the generator's top and rear (it faces the exhaust side)
	var hs := PackedVector2Array()
	for k in 13:
		var a := deg_to_rad(lerpf(-20.0, 110.0, k / 12.0))
		hs.append(Vector2(-(gen.z + cos(a) * 74.0), gen.y + sin(a) * 74.0))
	for k in range(12, -1, -1):
		var a := deg_to_rad(lerpf(-20.0, 110.0, k / 12.0))
		hs.append(Vector2(-(gen.z + cos(a) * 72.4), gen.y + sin(a) * 72.4))
	alu.append([MeshKit.extrude(hs, 46.0), Transform3D(RotatingParts.yz_plane(), Vector3(gen.x + 101.0, 0, 0) * MeshKit.MM)])
	# Keep the pulley-side of the shield clear of the adjusting screw.
	var lower_shield := PackedVector2Array()
	for k in range(0,9):
		lower_shield.append(hs[k])
	for k in range(17,26):
		lower_shield.append(hs[k])
	alu.append([MeshKit.extrude(lower_shield,50),Transform3D(RotatingParts.yz_plane(),Vector3(gen.x+53,0,0)*MeshKit.MM)])
	# PL 8F-24 Fig.13 and 8F-27 step 22: two small screws along the
	# shield's upper edge. Do not apply the lower support torque to these.
	for x in SHIELD_X:
		var anchor:=gen+Vector3(x,0,0)
		var boss:=Valvetrain._annulus(3.1,7,12.5)
		alu.append([boss,Transform3D(Basis(Quaternion(Vector3.UP,SHIELD_AXIS)),(anchor+SHIELD_AXIS*66.15)*MeshKit.MM)])
		steel.append(Bolt.place(Bolt.make(5,0,11,4.6,6.25),anchor+SHIELD_AXIS*74,SHIELD_AXIS))
	var ac := pulley_center("ac")
	var generator := _batch(alu,dark,steel)
	_compressor(ac,alu,steel,dark)
	var feet := []
	# Cast lugs on both compressor heads and webbed feet against the block.
	for ex in AC_X:
		var center:Vector3 = ac+Vector3.RIGHT*ex
		var web := PackedVector2Array([Vector2(-59,18),Vector2(-59,56),
			Vector2(-65,63),Vector2(-111,48),Vector2(-111,12),Vector2(-94,10),
			Vector2(-79,24),Vector2(-60,14)])
		if ex>100:
			# Leave room for the drafted girdle wall and lower bolt head.
			web[3].x = -86
			web[4].x = -77
			web[5].x = -77
		feet.append(MeshKit.plate(web,12,Transform3D(RotatingParts.yz_plane(),center)))
		# A pair of lugs on each head. All four fasteners run from
		# the radiator side toward the lower front support.
		var section := PackedVector2Array([Vector2(-67,69),Vector2(-96,36),
			Vector2(-84,-40),Vector2(-71,-70),Vector2(-59,-70),Vector2(-59,70)])
		if ex>100:
			section[1].x = -76
			section[2].x = -75
		feet.append(MeshKit.plate(section,12,Transform3D(RotatingParts.yz_plane(),center)))
		for side in [-1,1]:
			var lug := center+Vector3(0,side*63,0)
			# EDV/DDR compressor mounting plate item 4, PL 24-42 Fig.6.
			# 82 mm grip plus washer and thread engagement in the foot.
			var pad:=BlockHead._drilled(MeshKit.rounded_rect(20,27,6),
				[MeshKit.circle(4.5,Vector2(0,side*5),24)],76)
			alu.append([pad,Transform3D(Basis(),(lug+Vector3(0,-side*5,0))*MeshKit.MM)])
			for sign_z in [-1,1]:
				alu.append([Valvetrain._annulus(4.5,11,3),Transform3D(Basis(Vector3.RIGHT,PI/2),
					(lug+Vector3.BACK*sign_z*39.5)*MeshKit.MM)])
			feet.append([Valvetrain._annulus(4.1,11,34),Transform3D(Basis(Vector3.RIGHT,PI/2),(lug+Vector3.BACK*58)*MeshKit.MM)])
			steel.append(Bolt.place(Bolt.make(8,1.25,100,7,9.5,true),lug+Vector3.FORWARD*41,Vector3.FORWARD))
		if ex<100:
			feet.append([MeshKit.box(Vector3(27,40,14),center+Vector3(0,30,103)),Transform3D.IDENTITY])
		else:
			var foot := PackedVector2Array([Vector2(-74,10),Vector2(-74,50),
				Vector2(-90,50),Vector2(-90,30),Vector2(-86,22),Vector2(-77,10)])
			feet.append(MeshKit.plate(foot,27,Transform3D(RotatingParts.yz_plane(),center)))
	# 5085227AB, EDV/DDR. Modern Performance 681/10621 shows two
	# staggered front lands above the compressor and a lower mount eye.
	# PL 9-143 Fig. 92 shows the complementary pair from the timing end.
	var front_bolts:=[]
	var top_web:=PackedVector2Array()
	var front_holes:=[]
	for seat in AC_SEATS:
		var xy:=Vector2(seat.x,seat.y)
		top_web.append_array(MeshKit.circle(13,xy,24))
		front_holes.append(MeshKit.circle(5.4,xy,24))
		# Seat on the raised face of the jacket, not its inner wall.
		var depth:=absf(seat.z)-(115.0 if seat.x< -200 else 110.4)
		feet.append([Valvetrain._annulus(5.4,11.5,depth),Transform3D(Basis(Vector3.RIGHT,PI/2),
			(seat+Vector3.BACK*depth*.5)*MeshKit.MM)])
		front_bolts.append(Bolt.place(Bolt.make(10,1.5,35,9,10.5,true),seat,Vector3.FORWARD))
	for dx in AC_X: top_web.append_array(MeshKit.circle(8,Vector2(ac.x+dx,1),16))
	top_web=Geometry2D.convex_hull(top_web)
	top_web.resize(top_web.size()-1)
	feet.append([BlockHead._drilled(top_web,front_holes,7),Transform3D(Basis(),Vector3.FORWARD*.119)])
	# Rib running from the outer compressor foot down to the lower link.
	var gusset:=PackedVector2Array([Vector2(-244,-115),Vector2(-252,-116),Vector2(-270,-146),
		Vector2(-270,-154),Vector2(-262,-154),Vector2(-240,-133)])
	feet.append([MeshKit.extrude(gusset,8),Transform3D(Basis(),Vector3.FORWARD*.122)])
	var edge:=PackedVector2Array([Vector2(83.4,-158),Vector2(122,-154),Vector2(122,-139),Vector2(80,-151)])
	feet.append(MeshKit.plate(edge,9,Transform3D(RotatingParts.yz_plane(),Vector3(-266,0,0))))
	var compressor := _batch(alu,dark,steel)
	var tn := pulley_center("acc_tensioner")
	# Litens 4668509AE. The hub, stop and spring can stay put as the
	# polymer roller turns. Pivot offset scaled from factory Fig. 1.
	var can := TENSIONER_PIVOT
	var along := RotatingParts.y_to_x()
	var drum := PackedVector2Array([Vector2(7,11),Vector2(18,11),Vector2(21,7),
		Vector2(28,7),Vector2(29,8),Vector2(29,16),Vector2(26,18),Vector2(26,42),
		Vector2(28,43),Vector2(28,48),Vector2(26,50),Vector2(7,50),Vector2(7,11)])
	alu.append([MeshKit.lathe(drum,60),Transform3D(along,can*MeshKit.MM)])
	dark.append([Valvetrain._annulus(7,26.4,7),Transform3D(along,(can+Vector3.RIGHT*21.5)*MeshKit.MM)])
	steel.append([Valvetrain._annulus(5.45,7,TENSIONER_GRIP),
		Transform3D(along,(can+Vector3.RIGHT*(6+TENSIONER_GRIP*.5))*MeshKit.MM)])
	# EDV steering plate 19, items 6/7, 4668509AC and 6101763.
	# PT 7-12 Fig. 9 shows the same tensioner on the torque strut
	# bracket. The fixed center fastener runs through the pivot sleeve.
	steel.append(Bolt.place(Bolt.make(10,1.5,TENSIONER_GRIP+TENSIONER_REACH,8.5,10.3,true),
		can+Vector3.RIGHT*6,Vector3.LEFT))
	var yz := RotatingParts.yz_plane()
	var arm := Geometry2D.convex_hull(MeshKit.circle(14)+MeshKit.circle(21,Vector2(29,42)))
	arm.resize(arm.size()-1)
	# The pivot screw seats in the recess and runs through the inner
	# sleeve. Keep its shoulder distinct from the roller spindle.
	var holes:=[MeshKit.circle(10.7,Vector2(29,42),48),MeshKit.circle(11.9,Vector2.ZERO,48)]
	alu.append([BlockHead._drilled(arm,holes,8),Transform3D(yz,(tn+Vector3.RIGHT*7)*MeshKit.MM)])
	alu.append([Valvetrain._annulus(7,10.7,5),Transform3D(along,(can+Vector3.RIGHT*8.5)*MeshKit.MM)])
	var rib := MeshKit.rounded_rect(7,48,3.4)
	for side in [-1,1]:
		var pos:Vector3 = tn + Vector3(13,21, -14.5) + Vector3(0,-6,-8)*side
		alu.append(MeshKit.plate(rib,5,Transform3D(yz*Basis(Vector3.BACK,-0.605),pos)))
	Valvetrain.station(steel,tn,11.8,-22,11)
	Valvetrain.station(steel,tn,9,-31,-23,6)
	var dust := PackedVector2Array([Vector2(8,-25),Vector2(13,-25),Vector2(16,-26.5),
		Vector2(20,-26.5),Vector2(21.5,-25.8),Vector2(22,-23.8),Vector2(21,-23.3),
		Vector2(19,-23.8),Vector2(15,-23.8),Vector2(11.8,-21),Vector2(8,-21),Vector2(8,-25)])
	steel.append([MeshKit.lathe(dust,64),Transform3D(along,tn*MeshKit.MM)])
	# PL 9-143 Fig. 92 and MP 681/10621. Rib above the near
	# compressor lug and one bored land, clear of the lower guard.
	var pad:=can+Vector3.RIGHT*50
	feet.append([Valvetrain._annulus(5.15,14,26),Transform3D(along,(pad+Vector3.RIGHT*13)*MeshKit.MM)])
	var gusset_top:=PackedVector2Array([Vector2(7,-10),Vector2(-10,-4),
		Vector2(-41,-55),Vector2(-41,-67),Vector2(-26,-67),Vector2(4,-24)])
	feet.append(MeshKit.plate(gusset_top,12,Transform3D(yz,pad+Vector3.RIGHT*20)))
	return {"Generator":generator,"AC":compressor,"locks":MeshKit.merge(locks),"copper":MeshKit.merge(copper),
		"bracket": bracket, "feet": MeshKit.merge(feet), "support":MeshKit.merge(front_bolts), "alu": MeshKit.merge(alu), "dark": MeshKit.merge(dark), "steel": MeshKit.merge(steel)}
