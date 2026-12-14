## Front-end accessory drive on the timing end, outboard of the timing covers, from the factory
## service manual (Fig. 1 "Accessory Drive Belts", 2003-05 SRT-4 2.4L Turbo): TWO Poly-V belts.
## The inner belt drives the generator alone; the generator sits on the rear (exhaust) side a
## little above the crank, above the oil filter and the right axle shaft, with a heat shield, and
## is tensioned by an adjusting bolt and locking nut. The outer belt runs crank -> automatic
## tensioner -> power-steering pump (high, front) -> A/C compressor (low, front).
## mm, build frame (timing end at -X, intake/front at -Z, exhaust/rear at +Z; see EngineModel).
class_name Accessories

const S = preload("res://scripts/engine_specs.gd")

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
		{"name": "ac", "c": Vector2(-66, -204), "r": 53.0, "plane": PLANE_X},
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
	var bore := 8.5 if width==16 else 18.0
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


static func clutch_plate() -> ArrayMesh:
	# Driven hub, raised annular face and the three spring-plate fasteners.
	var parts := []
	var p := PackedVector2Array([Vector2(0,16),Vector2(24,16),Vector2(39,20),
		Vector2(43,23),Vector2(43,26),Vector2(39,27),Vector2(37,25),Vector2(32,25),
		Vector2(31,28),Vector2(28,28),Vector2(27,24),Vector2(12,24),Vector2(10,28),Vector2(0,28)])
	parts.append([MeshKit.lathe(p,88),Transform3D.IDENTITY])
	for i in 3:
		var a := i*TAU/3
		parts.append([MeshKit.lathe(RotatingParts._cyl_profile(4,4),18),
			Transform3D(Basis(),Vector3(20*cos(a),25.5,20*sin(a))*MeshKit.MM)])
	parts.append([MeshKit.lathe(RotatingParts._cyl_profile(7,6),6,false),Transform3D(Basis(),Vector3.UP*31*MeshKit.MM)])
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


## SRT-4 FSM 2003, Steering / Pump / Installation, steps 3-5. Three long
## fasteners pass through the rear support and pump into the engine cover.
## The two block feet straddle the water inlet (owner's stripped-engine photo).
static func _steering_support(ps: Vector3, body: Array, hardware: Array) -> ArrayMesh:
	var plates := []
	var along_x := RotatingParts.y_to_x()
	var along_z := Basis(Vector3.RIGHT, -PI / 2)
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
	for yz in [Vector2(-29,-29), Vector2(-29,29), Vector2(30,29)]:
		var lug := ps + Vector3(0, yz.x, yz.y)
		body.append([sleeve, Transform3D(along_x, lug * MeshKit.MM)])
		plates.append([MeshKit.lathe(RotatingParts._cyl_profile(12, 16), 28),
			Transform3D(along_x, (lug + Vector3.RIGHT * 17) * MeshKit.MM)])
		hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(5, 68), 20),
			Transform3D(along_x, (lug + Vector3.RIGHT * 53) * MeshKit.MM)])
		hardware.append([washer, Transform3D(along_x, (lug + Vector3.RIGHT * 87.5) * MeshKit.MM)])
		hardware.append([hex_head, Transform3D(along_x, (lug + Vector3.RIGHT * 92.5) * MeshKit.MM)])
	# Threaded cover flange, outboard of the pump body and behind the pulley.
	var flange := PackedVector2Array([Vector2(-82,-48), Vector2(-82,40), Vector2(-24,44),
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
	plates.append([MeshKit.frame_plate(rim, window, 5), Transform3D(Basis(), Vector3(0,0,face_z) * MeshKit.MM)])
	# Fade the pressing's two stiffening beads into the sheet at the fold.
	for rib in [PackedVector3Array([Vector3(-219,187,face_z), Vector3(-210,187,face_z),
			Vector3(-200,188,face_z), Vector3(-181,194,face_z)]),
			PackedVector3Array([Vector3(-213,86,face_z), Vector3(-205,86,face_z),
			Vector3(-188,84,face_z), Vector3(-160,80,face_z)])]:
		plates.append([MeshKit.sweep(rib, PackedFloat32Array([2,5,6,6]), PackedFloat32Array([1,4,5,5]),
			2.4, 16, true, null, Vector3.FORWARD), Transform3D.IDENTITY])
	for p in [Vector2(-183,199), Vector2(-159,79)]:
		var foot := Vector3(p.x, p.y, face_z)
		var reach := -BlockHead._crankcase_half_span(p.y) - 20 - face_z
		var spacer := PackedVector2Array([Vector2(5,-4), Vector2(12,-4), Vector2(14,1),
			Vector2(11,10), Vector2(10,reach), Vector2(5,reach), Vector2(5,-4)])
		plates.append([MeshKit.lathe(spacer, 28), Transform3D(Basis(Vector3.RIGHT, PI/2), foot * MeshKit.MM)])
		hardware.append([washer, Transform3D(along_z, (foot + Vector3.FORWARD * 5.5) * MeshKit.MM)])
		hardware.append([hex_head, Transform3D(along_z, (foot + Vector3.FORWARD * 10.5) * MeshKit.MM)])
	return MeshKit.merge(plates)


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
	var port := ps + Vector3(55, -9, -32)
	body.append([MeshKit.tube(PackedVector3Array([port, port + Vector3(11,-9,-18)]), 10.0, 24, false), Transform3D.IDENTITY])
	hardware.append([MeshKit.lathe(RotatingParts._cyl_profile(10.6, 9.0), 6, false),
		Transform3D(Basis(Quaternion(Vector3.UP, Vector3(11,-9,-18).normalized())), (port + Vector3(10,-8,-17)) * MeshKit.MM)])
	var support := _steering_support(ps, body, hardware)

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
	var return_port := base + Vector3(27, -2, -24)
	tank.append([BlockHead._coolant_barb(return_port, Vector3(0,-1,-0.08).normalized(), 28.0, 5.5), Transform3D.IDENTITY])
	return {"lip": neck + Vector3.UP * 12, "body": MeshKit.merge(body), "tank": MeshKit.merge(tank), "hardware": MeshKit.merge(hardware), "support": support}


# Group 8F Figs 9, 16-17 and Mopar generator exploded view. Dimensions
# scaled to the existing case and rear casting. All pivot bores share one axis.
static func _generator_mount(gen: Vector3, alu: Array, steel: Array) -> ArrayMesh:
	var cast := []
	var axis := RotatingParts.y_to_x()
	var rear := Basis(Vector3.RIGHT,PI/2)
	var yz := RotatingParts.yz_plane()
	var pivot := gen + Vector3(70,-77,-30)
	var bolt := MeshKit.lathe(RotatingParts._cyl_profile(8.9,7),6,false)
	var washer := MeshKit.lathe(RotatingParts._cyl_profile(10.5,2),24)
	var sleeve := PackedVector2Array([Vector2(5.4,-28),Vector2(12,-28),Vector2(13,-26),
		Vector2(13,-21),Vector2(11,-19),Vector2(11,19),Vector2(13,21),
		Vector2(13,26),Vector2(12,28),Vector2(5.4,28),Vector2(5.4,-28)])
	cast.append([MeshKit.lathe(sleeve,36),Transform3D(axis,pivot*MeshKit.MM)])
	var ear := MeshKit.circle(13,Vector2.ZERO,18,PI,TAU)
	ear.append_array(PackedVector2Array([Vector2(13,19),Vector2(5,35),Vector2(-23,27),Vector2(-13,4)]))
	var lug := BlockHead._drilled(ear,[MeshKit.circle(5.4)],12)
	for side in [-1,1]:
		alu.append([lug,Transform3D(yz,(pivot+Vector3.RIGHT*side*34)*MeshKit.MM)])
		steel.append([washer,Transform3D(axis,(pivot+Vector3.RIGHT*side*41)*MeshKit.MM)])
		steel.append([bolt,Transform3D(axis,(pivot+Vector3.RIGHT*side*45.5)*MeshKit.MM)])
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(5,100),24),Transform3D(axis,(pivot+Vector3.RIGHT*2)*MeshKit.MM)])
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
	for pos in [Vector2(-194,87),Vector2(-136,87),Vector2(-194,25)]:
		holes.append(MeshKit.circle(5.5,pos))
		var foot := Vector3(pos.x,pos.y,0)
		var z := BlockHead._crankcase_half_span(pos.y)+(10 if pos.y == 25 else 16)
		var pad := PackedVector2Array([Vector2(5.5,z),Vector2(12,z),Vector2(13,119),
			Vector2(12,121),Vector2(5.5,121),Vector2(5.5,z)])
		cast.append([MeshKit.lathe(pad,28),Transform3D(rear,foot*MeshKit.MM)])
		steel.append([washer,Transform3D(rear,(foot+Vector3.BACK*122)*MeshKit.MM)])
		steel.append([bolt,Transform3D(rear,(foot+Vector3.BACK*126.5)*MeshKit.MM)])
		steel.append([MeshKit.lathe(RotatingParts._cyl_profile(5,36),18),Transform3D(rear,(foot+Vector3.BACK*105)*MeshKit.MM)])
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
		steel.append([washer,Transform3D(rear,(foot+Vector3.BACK)*MeshKit.MM)])
		steel.append([bolt,Transform3D(rear,(foot+Vector3.BACK*5.5)*MeshKit.MM)])
		steel.append([MeshKit.lathe(RotatingParts._cyl_profile(4.5,16),20),Transform3D(rear,(foot-Vector3.BACK*6)*MeshKit.MM)])
	cast.append([BlockHead._drilled(MeshKit.rounded_rect(77,32,8),feet,6),Transform3D(Basis(),back*MeshKit.MM)])
	alu.append([lug,Transform3D(Basis(Vector3.RIGHT,PI)*yz,(upper+Vector3.LEFT*9)*MeshKit.MM)])
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(5,43),24),Transform3D(axis,(upper+Vector3.LEFT*3)*MeshKit.MM)])
	steel.append([bolt,Transform3D(axis,(upper+Vector3.LEFT*18.5)*MeshKit.MM)])
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(4,67),20),Transform3D(rear,(upper+Vector3(10,0,3))*MeshKit.MM)])
	steel.append([bolt,Transform3D(rear,(upper+Vector3(10,0,39))*MeshKit.MM)])
	return MeshKit.merge(cast)


## Static bodies: generator (with heat shield, pivot bracket and adjuster strap), A/C compressor,
## power-steering pump with reservoir, belt tensioner, and their brackets to the block / head.
## FSM 8F, Drive Belt Figs. 1/7, refs/19-timing-belt/02 and loose Denso / RY unit photos.
## The generator mount is kept separate for inspection.
static func bodies() -> Dictionary:
	var alu := []
	var dark := []
	var steel := []
	var inward := Basis(Vector3(0, 0, 1), -PI / 2)  # lathe local +Y -> +X (into the engine bay)
	# generator (Denso-type): fan behind the pulley, slotted two-piece case, rear cover
	var gen := pulley_center("alternator")
	# Rotor spindle and retaining nut pass through the recessed pulley web.
	Valvetrain.station(steel,gen,8.5,-19,24)
	Valvetrain.station(steel,gen,14,-10,-7)
	Valvetrain.station(steel,gen,12,-18,-10,6)
	Valvetrain.station(steel,gen,13,2,7)
	Valvetrain.station(alu,gen,17,7,24)
	Valvetrain.station(dark,gen,51,20,50)
	alu.append([Valvetrain._annulus(46,54,7),Transform3D(inward,(gen+Vector3.RIGHT*21)*MeshKit.MM)])
	alu.append([Valvetrain._annulus(57,63,5),Transform3D(inward,(gen+Vector3.RIGHT*48)*MeshKit.MM)])
	# Open vanes terminate in the cast front bearing boss.
	for i in 12:
		var a := TAU*i/12
		var vane := PackedVector2Array([Vector2(15,-2),Vector2(47,4),Vector2(50,8),Vector2(16,1)])
		alu.append(MeshKit.plate(vane,12,Transform3D(Basis(Vector3.RIGHT,a)*RotatingParts.yz_plane(),gen+Vector3.RIGHT*14)))
	# Open frame between the two end rings. Leave the recess behind each slot.
	for k in 18:
		var a := TAU*k/18
		var rib := PackedVector2Array([Vector2(51,19),Vector2(61,30),Vector2(63,48),
			Vector2(55,48),Vector2(53,32),Vector2(47,24)])
		alu.append(MeshKit.plate(rib,8,Transform3D(Basis(Vector3.RIGHT,a)*Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD),gen)))
	var housing := PackedVector2Array([Vector2(0,49),Vector2(61,49),Vector2(64,53),
		Vector2(64,70),Vector2(62,104),Vector2(56,116),Vector2(40,124),Vector2(0,124)])
	alu.append([MeshKit.lathe(housing,56),Transform3D(inward,gen*MeshKit.MM)])
	# B+ stud and field connector on the rear cover
	dark.append([MeshKit.box(Vector3(14.0, 20.0, 26.0), gen + Vector3(126.0, 26.0, -10.0)), Transform3D.IDENTITY])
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
	# Shield fastening at the top of the case (8F Fig. 8).
	var shield_seat := gen+Vector3(98,0,0)
	alu.append([MeshKit.lathe(RotatingParts._cyl_profile(7,12),20),Transform3D(Basis(),(shield_seat+Vector3.UP*67)*MeshKit.MM)])
	steel.append([MeshKit.lathe(RotatingParts._cyl_profile(6,4),6,false),Transform3D(Basis(),(shield_seat+Vector3.UP*75)*MeshKit.MM)])
	# A/C compressor: long cylinder with the clutch coil behind its pulley, refrigerant manifold
	var ac := pulley_center("ac")
	Valvetrain.station(dark,ac,48,10,34)
	Valvetrain.station(alu,ac,24,3,10)
	Valvetrain.station(steel,ac,18,-15,4)
	Valvetrain.station(steel,ac,12,-17,-15)
	var barrel := PackedVector2Array([Vector2(0,34),Vector2(48,34),Vector2(57,41),
		Vector2(58,54),Vector2(58,64),Vector2(54,68),Vector2(54,135),
		Vector2(57,137),Vector2(57,151),Vector2(52,161),Vector2(42,166),Vector2(0,166)])
	alu.append([MeshKit.lathe(barrel,56),Transform3D(inward,ac*MeshKit.MM)])
	for i in 5:
		var a := TAU*i/5+0.28
		var lug := ac+Vector3(0,cos(a)*54,sin(a)*54)
		Valvetrain.station(alu,lug,5,51,153)
		Valvetrain.station(steel,lug,5.4,151,158,6)
	var pad := ac+Vector3(121,60,-6)
	alu.append(MeshKit.plate(MeshKit.rounded_rect(48,37,8),23,Transform3D(BlockHead.FLAT,pad)))
	var feet := []
	# Cast lugs on both compressor heads and webbed feet against the block.
	for ex in [70.0,140.0]:
		var center:Vector3 = ac+Vector3.RIGHT*ex
		var web := PackedVector2Array([Vector2(-42,18),Vector2(-48,56),
			Vector2(-65,63),Vector2(-111,48),Vector2(-111,12),Vector2(-94,10),
			Vector2(-79,24),Vector2(-60,14)])
		if ex>100:
			# The inboard foot follows the drafted bedplate wall.
			web[3].x = -89
			web[4].x = -89
			web[5].x = -88
		feet.append(MeshKit.plate(web,12,Transform3D(RotatingParts.yz_plane(),center)))
		var lug := center+Vector3(0,44,50)
		Valvetrain.station(alu,lug,13,-14,14)
		Valvetrain.station(steel,lug,8,-21,-14,6)
		if ex<100:
			feet.append([MeshKit.box(Vector3(27,40,14),center+Vector3(0,30,103)),Transform3D.IDENTITY])
		else:
			var foot := PackedVector2Array([Vector2(-84,10),Vector2(-84,50)])
			for y in [-16,-20,-24,-32,-40,-48,-54,-56]:
				foot.append(Vector2(-204+BlockHead.bedplate_outer(center.x-13.5,y)+.25,y+66))
			feet.append(MeshKit.plate(foot,27,Transform3D(RotatingParts.yz_plane(),center)))
	var tn := pulley_center("acc_tensioner")
	# Litens 4668509AE. The hub, stop and spring can stay put as the
	# polymer roller turns. Pivot offset scaled from factory Fig. 1.
	var can := tn+Vector3(0,42,-29)
	var along := RotatingParts.y_to_x()
	var drum := PackedVector2Array([Vector2(7,11),Vector2(18,11),Vector2(21,7),
		Vector2(28,7),Vector2(29,8),Vector2(29,16),Vector2(26,18),Vector2(26,42),
		Vector2(28,43),Vector2(28,48),Vector2(26,50),Vector2(7,50),Vector2(7,11)])
	alu.append([MeshKit.lathe(drum,60),Transform3D(along,can*MeshKit.MM)])
	Valvetrain.station(dark,can,26.4,18,25)
	Valvetrain.station(steel,can,7,7,50)
	Valvetrain.station(steel,can,11,6,10)
	Valvetrain.station(steel,can,8,1,7,6)
	var yz := RotatingParts.yz_plane()
	var arm := Geometry2D.convex_hull(MeshKit.circle(14)+MeshKit.circle(21,Vector2(29,42)))
	alu.append(MeshKit.plate(arm,8,Transform3D(yz,tn+Vector3.RIGHT*7)))
	var rib := MeshKit.rounded_rect(7,48,3.4)
	for side in [-1,1]:
		var pos:Vector3 = tn + Vector3(13,21, -14.5) + Vector3(0,-6,-8)*side
		alu.append(MeshKit.plate(rib,5,Transform3D(yz*Basis(Vector3.BACK,-0.605),pos)))
	Valvetrain.station(steel,tn,11.8,-22,4)
	Valvetrain.station(steel,tn,9,-31,-23,6)
	var dust := PackedVector2Array([Vector2(8,-25),Vector2(13,-25),Vector2(16,-26.5),
		Vector2(20,-26.5),Vector2(21.5,-25.8),Vector2(22,-23.8),Vector2(21,-23.3),
		Vector2(19,-23.8),Vector2(15,-23.8),Vector2(11.8,-21),Vector2(8,-21),Vector2(8,-25)])
	steel.append([MeshKit.lathe(dust,64),Transform3D(along,tn*MeshKit.MM)])
	var foot := Geometry2D.convex_hull(MeshKit.circle(24)+MeshKit.circle(12,Vector2(-60,-18)))
	alu.append(MeshKit.plate(foot,12,Transform3D(yz,can+Vector3.RIGHT*55)))
	Valvetrain.station(alu,can+Vector3(0,-18,60),12,55,91)
	Valvetrain.station(steel,can+Vector3(0,-18,60),8,43,49,6)
	return {"bracket": bracket, "feet": MeshKit.merge(feet), "alu": MeshKit.merge(alu), "dark": MeshKit.merge(dark), "steel": MeshKit.merge(steel)}
