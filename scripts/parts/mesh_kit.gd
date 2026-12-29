## Procedural geometry used by every engine part. All inputs in millimetres, output meshes in metres.
class_name MeshKit

const MM := 0.001
# Optional launch-only draw hook for long synchronous mesh batches.
static var loading_draw: Callable


## Add a cubic bend in millimetres to an existing path using absolute control points.
static func append_bend(path: PackedVector3Array, out_handle: Vector3, in_handle: Vector3, end: Vector3) -> void:
	var start := path[-1]
	for step in range(1, 17):
		path.append(start.bezier_interpolate(out_handle, in_handle, end, step / 16.0))


static func _finish(st: SurfaceTool) -> ArrayMesh:
	if not loading_draw.is_null(): loading_draw.call()
	st.generate_normals()
	st.index()
	return st.commit()


## Revolve a profile around the local Y axis. profile = [Vector2(radius, y), ...] in mm, ordered.
static func lathe(profile: PackedVector2Array, segments := 32, smooth := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not smooth:
		st.set_smooth_group(-1)
	# Share the exact first meridian at the wrap. sin(TAU) is not zero.
	# Analytic normals keep planar faces flat and the groove shoulders sharp.
	var radial := PackedVector3Array()
	for i in segments:
		var a := TAU*i/segments
		radial.append(Vector3(cos(a),0,sin(a)))
	var last := profile.size()-1
	var closed := profile[0]==profile[last]
	for j in last:
		var p := profile[j]
		var q := profile[j+1]
		if p==q or (p.x==0 and q.x==0): continue
		var tangent := (q-p).normalized()
		var np := Vector2(tangent.y,-tangent.x)
		var nq := np
		if smooth:
			if j>0 or closed:
				var lo := (p-profile[j-1 if j>0 else last-1]).normalized()
				if lo.dot(tangent)>0.55: np = (np + Vector2(lo.y,-lo.x)).normalized()
			if j+1<last or closed:
				var hi := (profile[j+2 if j+1<last else 1]-q).normalized()
				if hi.dot(tangent)>0.55: nq = (nq + Vector2(hi.y,-hi.x)).normalized()
			if p.x==0: np = Vector2(0,signf(np.y))
			if q.x==0: nq = Vector2(0,signf(nq.y))
		for i in segments:
			var a := radial[i]
			var b := radial[(i+1)%segments]
			var v00 := (a*p.x + Vector3.UP*p.y)*MM
			var v01 := (b*p.x + Vector3.UP*p.y)*MM
			var v10 := (a*q.x + Vector3.UP*q.y)*MM
			var v11 := (b*q.x + Vector3.UP*q.y)*MM
			if q.x>0:
				if smooth: st.set_normal(a*np.x+Vector3.UP*np.y)
				st.add_vertex(v00)
				if smooth: st.set_normal(a*nq.x+Vector3.UP*nq.y)
				st.add_vertex(v10)
				if smooth: st.set_normal(b*nq.x+Vector3.UP*nq.y)
				st.add_vertex(v11)
			if p.x>0:
				if smooth: st.set_normal(a*np.x+Vector3.UP*np.y)
				st.add_vertex(v00)
				if smooth: st.set_normal(b*nq.x+Vector3.UP*nq.y)
				st.add_vertex(v11)
				if smooth: st.set_normal(b*np.x+Vector3.UP*np.y)
				st.add_vertex(v01)
	if not smooth: return _finish(st)
	st.index()
	return st.commit()


## Extrude a simple polygon (mm, XY plane) along Z, centred on z = 0. Caps triangulated.
static func extrude(poly: PackedVector2Array, depth: float, st: SurfaceTool = null, xf := Transform3D.IDENTITY) -> ArrayMesh:
	var own := st == null
	if own:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	if Geometry2D.is_polygon_clockwise(poly):
		poly = poly.duplicate()
		poly.reverse()
	var h := depth * 0.5
	var tris := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tris.size(), 3):
		var a := poly[tris[k]]; var b := poly[tris[k + 1]]; var c := poly[tris[k + 2]]
		st.add_vertex(xf * (Vector3(a.x, a.y, h) * MM)); st.add_vertex(xf * (Vector3(c.x, c.y, h) * MM)); st.add_vertex(xf * (Vector3(b.x, b.y, h) * MM))
		st.add_vertex(xf * (Vector3(a.x, a.y, -h) * MM)); st.add_vertex(xf * (Vector3(b.x, b.y, -h) * MM)); st.add_vertex(xf * (Vector3(c.x, c.y, -h) * MM))
	var n := poly.size()
	for i in n:
		var p := poly[i]; var q := poly[(i + 1) % n]
		var a := xf * (Vector3(p.x, p.y, h) * MM); var b := xf * (Vector3(q.x, q.y, h) * MM)
		var c := xf * (Vector3(q.x, q.y, -h) * MM); var d := xf * (Vector3(p.x, p.y, -h) * MM)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	if own:
		return _finish(st)
	return null


## Axis-aligned box (mm), centred at c.
static func box(size: Vector3, c := Vector3.ZERO, st: SurfaceTool = null) -> ArrayMesh:
	var h := size * 0.5
	var poly := PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	return extrude(poly, size.z, st, Transform3D(Basis(), c * MM))


## Rounded rectangle outline (mm) for extrusion.
static func rounded_rect(w: float, h: float, r: float, seg := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = minf(r, minf(w, h) * 0.5)
	var cs := [Vector2(w / 2 - r, h / 2 - r), Vector2(-w / 2 + r, h / 2 - r), Vector2(-w / 2 + r, -h / 2 + r), Vector2(w / 2 - r, -h / 2 + r)]
	for k in 4:
		for i in seg + 1:
			var a := PI / 2 * k + PI / 2 * i / seg
			out.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	return out


static func circle(r: float, c := Vector2.ZERO, seg := 24, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	var full := is_equal_approx(a1 - a0, TAU)
	var n := seg if full else seg + 1
	for i in n:
		var a := a0 + (a1 - a0) * i / seg
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


## Sweep a circle (or ellipse) along a polyline (mm). radii per point (or one value). Uses
## parallel-transport frames so tubes do not twist. caps closes both ends. A final bore
## leaves the centre of the last face open for a filler neck.
static func tube(path: PackedVector3Array, radii, sides := 16, caps := true, st: SurfaceTool = null, squash := 1.0) -> ArrayMesh:
	var own := st == null
	if own:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := path.size()
	if n < 2:
		return null
	var rad := PackedFloat32Array()
	for i in n:
		rad.append(radii if typeof(radii) in [TYPE_FLOAT, TYPE_INT] else radii[i])
	var tangents: Array[Vector3] = []
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		tangents.append(t)
	var normal := tangents[0].cross(Vector3.UP)
	if normal.length() < 0.01:
		normal = tangents[0].cross(Vector3.RIGHT)
	normal = normal.normalized()
	var rings: Array = []
	for i in n:
		if i > 0:
			var axis := tangents[i - 1].cross(tangents[i])
			if axis.length() > 1e-6:
				normal = normal.rotated(axis.normalized(), tangents[i - 1].angle_to(tangents[i]))
		var bin := tangents[i].cross(normal).normalized()
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.append((path[i] + (normal * cos(a) * squash + bin * sin(a)) * rad[i]) * MM)
		rings.append(ring)
	for i in n - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for s in sides:
			var s1 := (s + 1) % sides
			st.add_vertex(r0[s]); st.add_vertex(r1[s]); st.add_vertex(r1[s1])
			st.add_vertex(r0[s]); st.add_vertex(r1[s1]); st.add_vertex(r0[s1])
	if caps:
		for e in [0, n - 1]:
			var r: PackedVector3Array = rings[e]
			var c := path[e] * MM
			for s in sides:
				var s1 := (s + 1) % sides
				if e == 0:
					st.add_vertex(c); st.add_vertex(r[s1]); st.add_vertex(r[s])
				else:
					st.add_vertex(c); st.add_vertex(r[s]); st.add_vertex(r[s1])
	if own:
		return _finish(st)
	return null


## Sweep a superellipse section along a path (mm): the shape of a cast runner or a cored passage.
## half_w / half_h are a float or one value per point; expo 2 = ellipse, 4..6 = rounded rectangle.
## The section's width axis starts perpendicular to the path and to `up` (so `up` sets which way
## the flat faces point) and is carried along by parallel transport. Size and
## exponent take either a shared scalar or a value per ring. caps closes both ends. A final bore
## leaves the centre of the last face open for a filler neck.
static func sweep(path: PackedVector3Array, half_w, half_h, expo: Variant = 4.0, sides := 24, caps := true,
		st: SurfaceTool = null, up := Vector3.UP, end_bore := 0.0) -> ArrayMesh:
	var own := st == null
	if own:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := path.size()
	var tangents: Array[Vector3] = []
	for i in n:
		tangents.append((path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized())
	var wax := tangents[0].cross(up)
	if wax.length() < 0.01:
		wax = tangents[0].cross(Vector3.RIGHT)
	wax = wax.normalized()
	var unit_circle := PackedVector2Array()
	for s in sides:
		var a := TAU * s / sides
		unit_circle.append(Vector2(cos(a), sin(a)))
	var rings: Array = []
	for i in n:
		if i > 0:
			var axis := tangents[i - 1].cross(tangents[i])
			if axis.length() > 1e-6:
				wax = wax.rotated(axis.normalized(), tangents[i - 1].angle_to(tangents[i]))
		var hax := tangents[i].cross(wax).normalized()
		var w: float = half_w if typeof(half_w) in [TYPE_FLOAT, TYPE_INT] else half_w[i]
		var h: float = half_h if typeof(half_h) in [TYPE_FLOAT, TYPE_INT] else half_h[i]
		var exponent: float = expo if typeof(expo) in [TYPE_FLOAT, TYPE_INT] else expo[i]
		var power := 2.0 / exponent
		var ring := PackedVector3Array()
		for q in unit_circle:
			var x := signf(q.x) * pow(absf(q.x), power) * w
			var y := signf(q.y) * pow(absf(q.y), power) * h
			ring.append((path[i] + wax * x + hax * y) * MM)
		rings.append(ring)
	for i in n - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for s in sides:
			var s1 := (s + 1) % sides
			st.add_vertex(r0[s]); st.add_vertex(r1[s]); st.add_vertex(r1[s1])
			st.add_vertex(r0[s]); st.add_vertex(r1[s1]); st.add_vertex(r0[s1])
	if caps:
		for e in [0, n - 1]:
			var r: PackedVector3Array = rings[e]
			var c := path[e] * MM
			for s in sides:
				var s1 := (s + 1) % sides
				if e == 0:
					st.add_vertex(c); st.add_vertex(r[s1]); st.add_vertex(r[s])
				elif end_bore > 0.0:
					var u := c + (r[s]-c).normalized() * end_bore * MM
					var v := c + (r[s1]-c).normalized() * end_bore * MM
					st.add_vertex(u); st.add_vertex(r[s]); st.add_vertex(r[s1])
					st.add_vertex(u); st.add_vertex(r[s1]); st.add_vertex(v)
				else:
					st.add_vertex(c); st.add_vertex(r[s]); st.add_vertex(r[s1])
	if own:
		return _finish(st)
	return null


## Plate with a hole: outer and inner outlines (mm, own XY, same point count, same winding),
## thickness along own +Z centred on 0. Used for port flanges and gaskets.
static func frame_plate(outer: PackedVector2Array, inner: PackedVector2Array, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := outer.size()
	var h := thick * 0.5
	for i in n:
		var j := (i + 1) % n
		var o0 := outer[i]; var o1 := outer[j]; var i0 := inner[i]; var i1 := inner[j]
		for z in [h, -h]:
			var a := Vector3(o0.x, o0.y, z) * MM; var b := Vector3(o1.x, o1.y, z) * MM
			var c := Vector3(i1.x, i1.y, z) * MM; var d := Vector3(i0.x, i0.y, z) * MM
			if z > 0:
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(c); st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
			else:
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(b); st.add_vertex(a); st.add_vertex(d); st.add_vertex(c)
		for pair in [[o0, o1], [i1, i0]]:
			var p: Vector2 = pair[0]; var q: Vector2 = pair[1]
			var a2 := Vector3(p.x, p.y, h) * MM; var b2 := Vector3(q.x, q.y, h) * MM
			var c2 := Vector3(q.x, q.y, -h) * MM; var d2 := Vector3(p.x, p.y, -h) * MM
			st.add_vertex(a2); st.add_vertex(c2); st.add_vertex(b2); st.add_vertex(a2); st.add_vertex(d2); st.add_vertex(c2)
	return _finish(st)


## Wrap the actual glyph contours onto two concentric arcs. Text faces
## the mirrored factory camera. Positive radius is the upper line.
static func arc_text(words: String, width: float, height: float, z: float,
		radius := 0.0, y := 0.0, x := 0.0, raised := false) -> ArrayMesh:
	var letters := TextMesh.new()
	letters.font=preload("res://assets/fonts/ChakraPetch-Bold.ttf")
	letters.font_size=96
	letters.depth=0.04 if raised else 0.0
	letters.text=words
	var box := letters.get_aabb()
	var faces := letters.get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in faces:
		var u: float = (pt.x-box.get_center().x)*width/box.size.x
		var v: float = (pt.y-box.get_center().y)*height/box.size.y
		var a := u/radius if radius!=0 else 0.0
		var px := (radius+v)*sin(a) if radius!=0 else u
		var relief := (pt.z-box.end.z)*0.34/box.size.z if raised else 0.0
		st.add_vertex(Vector3(x+px,y+relief,z+(radius+v)*cos(a))*MM)
	return _finish(st)


## Flat plate with an outline (mm, in its own XY) and thickness along its own +Z, placed by xf
## (mm translation). Holes are not cut; bolt bosses are added on top by the caller.
static func plate(outline: PackedVector2Array, thick: float, xf_mm: Transform3D) -> Array:
	return [extrude(outline, thick), Transform3D(xf_mm.basis, xf_mm.origin * MM)]


## Smooth path through control points (Catmull-Rom), mm.
static func spline(points: PackedVector3Array, per_seg := 8) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := points.size()
	for i in n - 1:
		var p0 := points[maxi(i - 1, 0)]; var p1 := points[i]
		var p2 := points[i + 1]; var p3 := points[mini(i + 2, n - 1)]
		for k in per_seg:
			var t := float(k) / per_seg
			var t2 := t * t; var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(points[n - 1])
	return out


## Helix (mm) along Y for valve springs.
static func helix(radius: float, height: float, turns: float, wire: float, sides := 8) -> ArrayMesh:
	var pts := PackedVector3Array()
	var steps := int(turns * 24)
	for i in steps + 1:
		var t := float(i) / steps
		var a := TAU * turns * t
		pts.append(Vector3(cos(a) * radius, t * height, sin(a) * radius))
	return tube(pts, wire * 0.5, sides, true)


## Turbo scroll (volute) path around the local Y axis: the tube shrinks from tube_r_start to
## tube_r_end as it wraps 330 degrees around r0; the widest end continues tangentially for
## outlet_len (the inlet of a turbine, the outlet of a compressor). Returns {pts, radii, mouth, dir}.
static func volute_path(r0: float, tube_r_start: float, tube_r_end: float, outlet_len: float) -> Dictionary:
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := 44
	var sweep := deg_to_rad(330.0)
	for i in steps + 1:
		var t := 1.0 - float(i) / steps           # walk from the narrow tongue to the wide end
		var a := sweep * (1.0 - t)
		var tr: float = lerp(tube_r_start, tube_r_end, t)
		var rr := r0 + tr * 0.85
		pts.append(Vector3(cos(a) * rr, 0.0, sin(a) * rr))
		radii.append(tr)
	var last := pts[pts.size() - 1]
	var tan := (last - pts[pts.size() - 2]).normalized()
	for k in [0.5, 1.0]:
		pts.append(last + tan * outlet_len * k)
		radii.append(tube_r_start)
	return {"pts": pts, "radii": radii, "mouth": pts[pts.size() - 1], "dir": tan}


static func volute(r0: float, tube_r_start: float, tube_r_end: float, outlet_len: float, sides := 18) -> ArrayMesh:
	var v := volute_path(r0, tube_r_start, tube_r_end, outlet_len)
	return tube(v["pts"], v["radii"], sides, true)


## Bladed wheel around the local Y axis: hub plus `blades` thin vanes, every other one a shorter
## splitter when splitters is true. r_in/r_out = inducer/exducer radius, h = wheel height (mm).
static func bladed_wheel(blades: int, r_in: float, r_out: float, h: float, splitters: bool, twist_deg := 28.0) -> ArrayMesh:
	var parts := []
	var hub := PackedVector2Array([Vector2(0, 0), Vector2(r_out * 0.95, 0), Vector2(r_out * 0.6, h * 0.25), Vector2(r_in * 0.45, h * 0.8), Vector2(r_in * 0.3, h), Vector2(0, h)])
	parts.append([lathe(hub, 28), Transform3D.IDENTITY])
	for b in blades:
		var short := splitters and b % 2 == 1
		var y_top := h * (0.62 if short else 1.0)
		var vane := PackedVector2Array([Vector2(r_out * 0.35, 0.5), Vector2(r_out, 0.5), Vector2(r_out * 0.98, h * 0.2), Vector2(r_in, y_top), Vector2(r_in * 0.42, y_top)])
		var ang := TAU * b / blades
		var bas := Basis(Vector3.UP, ang) * Basis(Vector3(1, 0, 0), deg_to_rad(twist_deg))
		parts.append([extrude(vane, 1.4), Transform3D(bas, Vector3.ZERO)])
	return merge(parts)


## TD04LR about local Y. Refs 23/03 and 06,08,11 show the pierced superback
## compressor and scalloped turbine with a drilled, machined drive end.
## Vane thickness and wrap are visual fits inside the installed housings.
static func impeller(blades: int, r_back: float, r_nose: float, r_axial_tip: float, h: float, b_rim: float, wrap_deg: float, splitters: bool, shaft_r := 0.0) -> ArrayMesh:
	var prof := PackedVector2Array([Vector2(shaft_r,-2)])
	var compressor:=shaft_r>0
	var hub_base:=r_back if compressor else r_back*.56
	var parts:=[]
	if compressor:
		# TD04LR superback. The slinger bears on a flat annulus around the bore.
		prof.append_array(PackedVector2Array([Vector2(5.7,-2),Vector2(9,-1.84),
			Vector2(18,-1.18),Vector2(r_back,-.94)]))
	else:
		prof.append_array(PackedVector2Array([Vector2(8.6,-2),Vector2(10.8,-1.15),Vector2(hub_base,-.38)]))
	for k in 13:
		var a0 := float(k) / 12.0 * PI * 0.5      # concave (trumpet) hub from the rim to the nose
		prof.append(Vector2(hub_base - (hub_base - r_nose) * sin(a0), h * (1.0 - cos(a0))))
	if compressor:
		prof.append_array(PackedVector2Array([Vector2(6.25,h+.36),Vector2(6.25,h+2.18),
			Vector2(5.94,h+2.5),Vector2(shaft_r+.28,h+2.5),Vector2(shaft_r,h+2.27),prof[0]]))
	else:
		prof.append_array(PackedVector2Array([Vector2(6,h+.18),Vector2(1.95,h+.18),
			Vector2(1.95,h-1.7),Vector2(0,h-2.74)]))
		var drive:=PackedVector2Array([Vector2(2.24,h+.18),Vector2(6.16,h+.18),
			Vector2(6.16,h+3.72),Vector2(5.56,h+4.13),Vector2(2.24,h+4.13),Vector2(2.24,h+.18)])
		parts.append([lathe(drive,6,false)])
		parts.append([lathe(PackedVector2Array([Vector2(5.33,h+4.13),Vector2(5.17,h+4.26),
			Vector2(2.32,h+4.26),Vector2(1.95,h+3.88),Vector2(1.95,h+.18)]),32)])
	parts.append([lathe(prof,48)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := 16
	var count := blades * (2 if splitters else 1)
	for bi in count:
		var is_split := splitters and bi % 2 == 1
		var base_ang := TAU * bi / count
		var t0 := 0.42 if is_split else 0.0
		var last:=PackedVector3Array()
		for k in stations + 1:
			var u := lerpf(t0, 1.0, float(k) / stations)        # 0 = axial end, 1 = radial rim
			var a := (1.0 - u) * PI * 0.5
			var rh := hub_base - (hub_base - r_nose) * sin(a)
			var yh := h * (1.0 - cos(a))
			var c:=minf(u/.73,1)
			var rt:=lerpf(r_axial_tip,r_back,smoothstep(.03,1,c))
			var yt:=lerpf(h,b_rim,c)-maxf(0,u-.73)/.27*b_rim*(.26 if compressor else 1.0)
			var lean := deg_to_rad(wrap_deg) * (1.0-smoothstep(0,.9,u))
			var ah:=base_ang+lean
			var at:=base_ang+lean*1.09
			# Sink the root into the curved hub by a fraction of a mm.
			var root:=Vector3(cos(ah)*(rh-.11),yh-.08,sin(ah)*(rh-.11))
			var tip:=Vector3(cos(at)*rt,yt,sin(at)*rt)
			var widths:=Vector2(.54,.32) if not compressor else Vector2(.49,.285)
			var inner:=Vector3(-sin(ah),0,cos(ah))*widths.x
			var outer:=Vector3(-sin(at),0,cos(at))*widths.y
			var ring:=PackedVector3Array()
			for j in 5:
				ring.append((root-inner).lerp(tip-outer,j*.25))
			for j in 5:
				ring.append((tip+outer).lerp(root+inner,j*.25))
			if k:
				for j in 10:
					st.set_smooth_group(0 if j<4 else (1 if j==4 else (2 if j<9 else 3)))
					var m:=(j+1)%10
					_quad(st,last[j],ring[j],ring[m],last[m])
			if k==0 or k==stations:
				st.set_smooth_group(-1)
				if k: ring.reverse()
				for j in 4: _quad(st,ring[j],ring[j+1],ring[8-j],ring[9-j])
			last=ring
	parts.append([_finish(st)])
	return merge(parts)


static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
	st.add_vertex(a*MM)
	st.add_vertex(b*MM)
	st.add_vertex(c*MM)
	st.add_vertex(a*MM)
	st.add_vertex(c*MM)
	st.add_vertex(d*MM)


## Merge several meshes (each with its own transform) into one ArrayMesh to save draw calls.
static func merge(parts: Array) -> ArrayMesh:
	if not loading_draw.is_null(): loading_draw.call()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Next to an indexed mesh, one without indices would be left out of the result.
	var kinds := {}
	for p in parts:
		var part: ArrayMesh = p[0]
		for s in part.get_surface_count(): kinds[bool(part.surface_get_format(s) & Mesh.ARRAY_FORMAT_INDEX)] = true
	for p in parts:
		var m: ArrayMesh = p[0]
		var xf: Transform3D = p[1] if p.size() > 1 else Transform3D.IDENTITY
		for s in m.get_surface_count():
			if kinds.size() > 1 and not (m.surface_get_format(s) & Mesh.ARRAY_FORMAT_INDEX):
				var tidy := SurfaceTool.new()
				tidy.create_from(m, s)
				tidy.index()
				st.append_from(tidy.commit(), 0, xf)
			else:
				st.append_from(m, s, xf)
	return st.commit()
