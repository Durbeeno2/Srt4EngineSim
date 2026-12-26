## Crankshaft, connecting rods, pistons and wrist pins, built from EngineSpecs (mm).
## Crank axis = X. Built at crank angle 0: cylinders 1 and 4 throws point up (+Y), 2 and 3 down.
class_name RotatingParts

const S = preload("res://scripts/engine_specs.gd")

## Rotation that turns a part built along local Y so it runs along world X.
static func y_to_x() -> Basis:
	return Basis(Vector3(0, 0, 1), -PI / 2)

## Rotation that maps a polygon drawn in (u = -Z, v = Y) and extruded along local Z onto world
## X (thickness), keeping a right-handed frame.
static func yz_plane() -> Basis:
	return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))


static func cyl_x(i: int) -> float:
	return (i - 1.5) * S.BORE_SPACING          # i = 0..3


## Turn an open arc about Y, including both exposed end cuts. The section
## is a counterclockwise polygon of (radius, height) in millimetres.
static func turned_arc(section: PackedVector2Array, a: float, b: float, steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for point in section:
		var row := PackedVector3Array()
		for i in steps + 1:
			var angle := lerpf(a,b,float(i)/steps)
			row.append(Vector3(point.x*cos(angle),point.y,point.x*sin(angle)))
		rows.append(row)
	for i in rows.size():
		st.set_smooth_group(i)
		BlockHead._strip(st,rows[i],rows[(i+1)%rows.size()],false)
	st.set_smooth_group(-1)
	var indices := Geometry2D.triangulate_polygon(section)
	for i in indices: st.add_vertex(rows[i][0]*MeshKit.MM)
	indices.reverse()
	for i in indices: st.add_vertex(rows[i][-1]*MeshKit.MM)
	return MeshKit._finish(st)


## Forged crankshaft (factory part, fully counterweighted: eight counterweights). The forged
## body (webs, counterweights, nose, flange) and the ground journals are separate meshes so the
## journals can be shiny and the webs dark as-forged. Built along X, pins at +-CRANK_THROW in Y.
static func crankshaft() -> ArrayMesh:
	var parts := []
	var r := S.CRANK_THROW
	var web_t := 17.0
	var pin_len := 24.0
	for i in 4:
		var x := cyl_x(i)
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		for side in [-1.0, 1.0]:
			var wx: float = x + side * (pin_len * 0.5 + web_t * 0.5)
			var poly := _web_polygon(r, up, i in [1,2])
			# web body plus a narrower chamfer layer on each face (forging draft)
			parts.append([MeshKit.extrude(poly, web_t - 4.0), Transform3D(yz_plane(), Vector3(wx, 0, 0) * MeshKit.MM)])
			var inner := Geometry2D.offset_polygon(poly, -3.0)
			if not inner.is_empty():
				parts.append([MeshKit.extrude(inner[0], web_t), Transform3D(yz_plane(), Vector3(wx, 0, 0) * MeshKit.MM)])
	# PL 9-151 Fig. 112, refs/10-crankshaft/03. Drive flats ahead of the
	# first main, then the 32 mm front seal journal and sprocket nose.
	var gear := preload("res://scripts/parts/gerotor.gd")
	parts.append(MeshKit.plate(gear.drive(0),16.46,
		Transform3D(yz_plane(),Vector3(-220.23,0,0))))
	# Registered crank sections. PL 9-149 Fig. 106 shows the Woodruff
	# seat immediately inboard of the step. The camera can only see
	# the entry of the blind hole. Its drill point clears the 87.5 screw.
	var nose := PackedVector2Array([Vector2(0,-228.46),Vector2(16,-228.46),
		Vector2(16,-247.7),Vector2(14.98,-249)])
	var tip := PackedVector2Array([Vector2(14.98,-272),Vector2(14.68,-272.6),
		Vector2(14.68,-296.65),Vector2(13.65,-297.7),Vector2(7.1,-297.7),
		Vector2(6.25,-296.85),Vector2(6.25,-231.2),Vector2(0,-229.2)])
	for section in [nose,tip]:
		parts.append([MeshKit.lathe(section,40),Transform3D(y_to_x(),Vector3.ZERO)])
	parts.append([_key_seat(),Transform3D.IDENTITY])
	# PL 9-133 Fig. 66. Eight tapped holes share the plate's asymmetric pattern.
	parts.append(_drive_disc(46,16,14,FLYWHEEL_X-7,_drive_holes(5.12)))
	return MeshKit.merge(parts)


## PL 9-149, Figs. 105–106. The registered slot is on the No. 1 throw
## centerline. The 4.7 mm width, arc radius and head clearance are fitted.
const KEY_X := -260.1
const KEY_R := 9.15
const KEY_CENTER := 20.95


static func _key_seat() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=PackedVector3Array()
	for i in range(1,40):
		ring.append(Vector3(0,cos(i*TAU/40.),sin(i*TAU/40.))*14.98)
	var floor:=PackedVector3Array()
	for i in 25:
		var dx:=lerpf(-8.,8.,i/24.)
		var y:=KEY_CENTER-sqrt(KEY_R*KEY_R-dx*dx)
		floor.append(Vector3(KEY_X+dx,y,0))
	st.set_smooth_group(0)
	var last:=PackedVector3Array()
	var last_cut:=PackedVector3Array()
	var last_wall:=PackedVector3Array()
	for p in [Vector3(-272,15,0)]+Array(floor)+[Vector3(-249,15,0)]:
		var at:=Transform3D(Basis.IDENTITY,Vector3.RIGHT*p.x)
		var span:=at*ring
		var cut:=PackedVector3Array([span[-1],at.origin+Vector3.UP*14.98,span[0]])
		var wall:=cut.duplicate()
		for i in 3: cut[i].y=minf(cut[i].y,p.y)
		if not last.is_empty():
			st.set_smooth_group(0)
			BlockHead._strip(st,span,last,false)
			st.set_smooth_group(1)
			BlockHead._strip(st,cut,last_cut,false)
			for i in [0,2]:
				if cut[i]==wall[i] and last_cut[i]==last_wall[i]:continue
				st.set_smooth_group(-1)
				var a:=PackedVector3Array([wall[i],cut[i]])
				var b:=PackedVector3Array([last_wall[i],last_cut[i]])
				if i==2:
					a.reverse()
					b.reverse()
				# The cutter runs out at the ends. Emit a single triangle
				# there rather than a collapsed quad with a zero normal.
				if a[0]==a[1] or b[0]==b[1]:
					st.add_vertex(a[0]*MeshKit.MM)
					st.add_vertex(b[0]*MeshKit.MM)
					st.add_vertex((a[1] if b[0]==b[1] else b[1])*MeshKit.MM)
				else:
					BlockHead._strip(st,a,b,false)
		last=span
		last_cut=cut
		last_wall=wall
	return MeshKit._finish(st)


static func crank_key() -> ArrayMesh:
	var arc:=PackedVector2Array()
	for i in 25:
		var a:=lerpf(-1.09,1.09,i/24.)
		arc.append(Vector2(KEY_X,KEY_CENTER)+Vector2(sin(a),-cos(a))*(KEY_R-.11))
	return MeshKit.extrude(arc,4.45)


## Drilled intersections with X-axis cylindrical surfaces. Match the 28
## flats of the cutter in port_shell, including the curvature at the mouth.
static func drilling(axis: Vector3, radius: float, inner: float, outer: float, cap := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := PackedVector3Array()
	var far := PackedVector3Array()
	var side := Vector3.RIGHT.cross(axis)
	for i in 28:
		var p := Vector3.RIGHT.rotated(axis,(i+.5)*TAU/28)*(radius/cos(PI/28))
		var offset := pow(p.dot(side),2)
		near.append(p+axis*signf(inner)*sqrt(inner*inner-offset))
		far.append(p+axis*signf(outer)*sqrt(outer*outer-offset))
	st.set_smooth_group(0)
	BlockHead._strip(st,near,far)
	if cap:
		st.set_smooth_group(-1)
		for i in range(1,27):
			for j in [0,i,i+1]: st.add_vertex(near[j]*MeshKit.MM)
	return MeshKit._finish(st)


## The registered bare crank has cross-drillings on mains 1, 2, 4, 5
## and one opening on each rod pin. Angles relative to No. 1 throw.
const MAIN_PORT_DEG := -55.0
const PIN_PORT_DEG := [-52.0,124.0,124.0,-52.0]
const OIL_HOLE_R := 2.6
const THRUST_FACE := 14.0
const THRUST_WEB := 11.7
const THRUST_LIP := 13.9
const WEB_FEED_DEG := 32.0
const MAIN_SADDLE_R := S.MAIN_JOURNAL_D*.5+1.55


static func _drill_journal(mesh: ArrayMesh, angle: float, through: bool) -> ArrayMesh:
	var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(angle))
	return preload("res://scripts/parts/fuel_system.gd").port_shell(mesh,
		[[Vector3.ZERO,axis,OIL_HOLE_R,-31 if through else 0,31]])


## Registered crank sections put the two thrust faces 28 mm apart.
## The rod wears on opposed flats 22.26 apart with the existing 22.02
## wide side lands. Selected floats 0.20 and 0.24 mm, PL/SRT-4 9-105.
static func crank_journals() -> ArrayMesh:
	var parts := []
	var pose := Transform3D(y_to_x(),Vector3.ZERO)
	var r := S.MAIN_JOURNAL_D*.5
	var end := MeshKit.merge([[MeshKit.lathe(_journal_profile(r,40),128),pose]])
	var main := MeshKit.merge([[MeshKit.lathe(PackedVector2Array([Vector2(0,-20),
		Vector2(36,-20),Vector2(36,-THRUST_FACE),Vector2(r,-THRUST_FACE),
		Vector2(r,THRUST_FACE),Vector2(36,THRUST_FACE),Vector2(36,20),Vector2(0,20)]),128),pose]])
	var outer := _drill_journal(end,MAIN_PORT_DEG,true)
	var middle := _drill_journal(main,MAIN_PORT_DEG,true)
	for k in 5:
		var x := (k-2)*S.BORE_SPACING
		var mesh := main if k==2 else (outer if k==0 or k==4 else middle)
		parts.append([mesh,Transform3D(Basis(),Vector3.RIGHT*x*MeshKit.MM)])
	r = S.ROD_JOURNAL_D*.5
	var pin := MeshKit.merge([[MeshKit.lathe(PackedVector2Array([Vector2(0,-12),
		Vector2(30,-12),Vector2(30,-11.13),Vector2(26.5,-11.13),Vector2(r,-9.5),
		Vector2(r,9.5),Vector2(26.5,11.13),Vector2(30,11.13),Vector2(30,12),Vector2(0,12)]),128),pose]])
	var pins := {}
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		var angle: float = PIN_PORT_DEG[i]
		if not pins.has(angle): pins[angle] = _drill_journal(pin,angle,false)
		parts.append([pins[angle],Transform3D(Basis(),Vector3(cyl_x(i),up*S.CRANK_THROW,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


## Dark bores instead of surface spots. Only the visible portion of
## each pin drilling is resolved. The internal cross-feed is unmeasured.
static func crank_oil_holes() -> ArrayMesh:
	var parts := []
	var main_r := S.MAIN_JOURNAL_D*.5
	var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(MAIN_PORT_DEG))
	var main := drilling(axis,OIL_HOLE_R,-main_r,main_r)
	for k in [-2,-1,1,2]:
		parts.append([main,Transform3D(Basis(),Vector3.RIGHT*k*S.BORE_SPACING*MeshKit.MM)])
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		axis = Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(PIN_PORT_DEG[i]))
		var pin := drilling(axis,OIL_HOLE_R,11,S.ROD_JOURNAL_D*.5,true)
		parts.append([pin,Transform3D(Basis(),Vector3(cyl_x(i),up*S.CRANK_THROW,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func _journal_profile(radius: float, length: float) -> PackedVector2Array:
	var h := length * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(radius + 2.5, -h), Vector2(radius + 0.5, -h + 1.5), Vector2(radius, -h + 2.5), Vector2(radius, h - 2.5), Vector2(radius + 0.5, h - 1.5), Vector2(radius + 2.5, h), Vector2(0, h)])


static func _cyl_profile(radius: float, length: float) -> PackedVector2Array:
	var h := length * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(radius - 1.0, -h), Vector2(radius, -h + 1.0), Vector2(radius, h - 1.0), Vector2(radius - 1.0, h), Vector2(0, h)])


## Free sections of the registered crank (X about -165, -123, -69 and
## -27 mm), refs/10-crankshaft. An 81 mm swing radius and a narrowed
## waist behind the main distinguish the forged cheeks from a convex fan.
## The faces are mirrored about the crankpin plane. Preserve the existing
## axial journal clearances at the oil drive, shells and trigger wheel.
static func _web_polygon(throw: float, up: float, inner: bool) -> PackedVector2Array:
	var profile := PackedVector2Array()
	var angle := deg_to_rad(70.0 if inner else 66.0)
	for k in 41:
		var a := lerpf(-angle,angle,k/40.0)
		profile.append(Vector2(81*sin(a),-81*cos(a)))
	var side := PackedVector2Array([Vector2(71,-26) if inner else Vector2(70,-30),
		Vector2(47,-25) if inner else Vector2(43,-29),
		Vector2(36,-21) if inner else Vector2(32,-22),Vector2(35.5,-10),
		Vector2(40,0),Vector2(44,15),Vector2(44.6,25),Vector2(42,40),
		Vector2(35,throw+4.5),Vector2(28,throw+14.5),Vector2(20,throw+21.5),
		Vector2(13,throw+24.5),Vector2(0,throw+25.5)])
	profile.append_array(side)
	for i in range(side.size()-2,-1,-1):
		profile.append(Vector2(-side[i].x,side[i].y))
	for i in profile.size(): profile[i].y *= up
	return profile


## Group 9, VIN S piston/rod description and refs/12-pistons/00,06.
## The forged I-beam has recessed cheeks, a split cap, oil drillings
## and two screws inserted from the bottom. See tools/cast_rotating.py.
static func connecting_rod() -> ArrayMesh:
	return preload("res://assets/beam.res") as ArrayMesh


static func cap_screws() -> ArrayMesh:
	var parts := []
	for side in [-1,1]:
		var c := Vector3(0,-19,side*31.7)
		var head := PackedVector2Array([Vector2(0,-6),Vector2(5.25,-6),Vector2(6,-5.4),
			Vector2(6,-1.4),Vector2(0,-1.4)])
		parts.append([MeshKit.lathe(head,6,false),Transform3D(Basis(),c*MeshKit.MM)])
		var seat := PackedVector2Array([Vector2(0,-1.5),Vector2(6.5,-1.5),Vector2(6.8,-1.15),
			Vector2(6.8,0),Vector2(4,0),Vector2(4,31),Vector2(0,31)])
		parts.append([MeshKit.lathe(seat,28),Transform3D(Basis(),c*MeshKit.MM)])
		parts.append([_sleeve(S.ROD_HOUSING_D*0.5,29.45,0.42,96),
			Transform3D(y_to_x(),Vector3.RIGHT*side*10.8*MeshKit.MM)])
	return MeshKit.merge(parts)


## DNJ P164 VIN S replacement top view. The recesses are cut into the
## annulus on the valve axes. Their depths and the dish radius are estimates.
static func crown_height(x: float, z: float) -> float:
	var r := Vector2(x,z).length()
	var dish := 4.5*(1.0-smoothstep(28.4,32.4,r))
	var intake := z < 0
	var cx := Valvetrain.INTAKE_VALVE_X if intake else Valvetrain.EXHAUST_VALVE_X
	var rz := absf(Valvetrain.INTAKE_SEAT_Z if intake else Valvetrain.EXHAUST_SEAT_Z)
	var angle := deg_to_rad(S.INTAKE_VALVE_ANGLE if intake else S.EXHAUST_VALVE_ANGLE)
	var cutter := 0.5 * (S.INTAKE_VALVE_D if intake else S.EXHAUST_VALVE_D) + 0.65
	var edge := Vector2(absf(x)-cx,(absf(z)-rz)/cos(angle)).length()
	var relief := (1.0-smoothstep(cutter-0.65,cutter+0.3,edge))*clampf((absf(z)-21)*tan(angle),0,3.25)
	return S.PISTON_COMPRESSION_HEIGHT - maxf(dish,relief)


static func piston() -> ArrayMesh:
	var ch := S.PISTON_COMPRESSION_HEIGHT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var prev := PackedVector3Array()
	# Add rows on the elliptical cut line itself to avoid serrated eyebrows.
	var limits := PackedFloat32Array()
	for i in 128:
		var dir := Vector2.from_angle(i*TAU/128)
		var a := 22.0
		var b := 42.4
		for j in 13:
			var mid := (a+b)*0.5
			if crown_height(dir.x*mid,dir.y*mid)<ch-0.02: a=mid
			else: b=mid
		limits.append(b)
	for ring in 29:
		var row := PackedVector3Array()
		for i in 128:
			var r := 22.0+0.55*ring
			if ring>=17: r=lerpf(30.8,maxf(30.82,limits[i]-0.83),(ring-16)/6.0)
			if ring>22: r=limits[i]+[-0.73,-0.4,-0.1,0.14,0.55,42.4-limits[i]][ring-23]
			var pt := Vector2.from_angle(i*TAU/128)*r
			row.append(Vector3(pt.x,crown_height(pt.x,pt.y),pt.y))
		if ring>0: BlockHead._strip(st,prev,row)
		prev = row
	var parts := [[MeshKit._finish(st),Transform3D.IDENTITY]]
	var profile := PackedVector2Array([Vector2(42.4,ch),Vector2(43.28,ch-0.65),Vector2(43.4,ch-2)])
	var y := ch-6.0
	for g in RING_PACK:
		profile.append(Vector2(LAND_R,y))
		profile.append(Vector2(LAND_R-g[1],y))
		profile.append(Vector2(LAND_R-g[1],y-g[0]))
		profile.append(Vector2(LAND_R,y-g[0]))
		y -= g[0]+4.0
	profile.append_array(PackedVector2Array([Vector2(43.54,y+1),Vector2(38.05,y+1),
		Vector2(37.3,21),Vector2(35,24.5),Vector2(30,25.5),Vector2(0,25.5)]))
	parts.append([MeshKit.lathe(profile,128),Transform3D.IDENTITY])
	parts.append([MeshKit.lathe(PackedVector2Array([Vector2(0,ch-4.5),Vector2(22,ch-4.5)]),128),Transform3D.IDENTITY])
	# Explicitly colour the new crown. SurfaceTool otherwise zeroes its
	# vertex colours when it follows the coated skirt, leaving it black.
	# Carry the coating up to the machined shoulder to avoid a sawtooth
	# boundary on the long triangles of the baked thrust panels.
	var casting := preload("res://assets/skirt.res")
	var data := MeshKit.merge([[casting]]+parts).surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var skirt_end := casting.surface_get_array_len(0)
	for i in range(skirt_end,colours.size()): colours[i]=Color.WHITE
	for i in skirt_end:
		var v := vertices[i]/MeshKit.MM
		if absf(v.x)<23.65 and Vector2(v.x,v.z).length()>43.42:
			colours[i]=Color(.145,.145,.145)
	var mesh := ArrayMesh.new()
	data[Mesh.ARRAY_COLOR]=colours
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh


## 2005 PL/SRT-4 9-104/105. Groove height, depth from piston land
## and installed section width. Nominal gaps and side clearances are
## within the as-new ranges. Radial back clearance is estimated.
const LAND_R := 43.46
const RING_PACK := [[1.24,3.80,1.18],[1.54,4.21,1.48],[2.86,2.89,2.76]]
const RING_R := S.BORE*0.5-0.015
const RAIL_W := 0.40


## Form the spacer between the two rails. Fold count and web gauge
## illustrate the construction in Figs. 84–85, not a supplier drawing.
static func _oil_expander(ri: float, half: float, gap: float) -> ArrayMesh:
	const FOLDS := 64
	const GAUGE := 0.22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for k in FOLDS*4:
		var t := float(k)/(FOLDS*4-1)
		var a := gap + lerpf(.004,TAU-.004,t)
		var axis := Vector3(cos(a),0,sin(a))
		var y := half-GAUGE if k%4<2 else -half
		var row := PackedVector3Array([axis*ri+Vector3.UP*y,
			axis*(RING_R-.48)+Vector3.UP*y,axis*(RING_R-.48)+Vector3.UP*(y+GAUGE),
			axis*ri+Vector3.UP*(y+GAUGE)])
		st.set_smooth_group(-1)
		if k>0: BlockHead._strip(st,prev,row)
		if k==0 or k==FOLDS*4-1:
			if k>0: row.reverse()
			for index in [0,1,2,0,2,3]: st.add_vertex(row[index]*MeshKit.MM)
		prev=row
	return MeshKit._finish(st)


## Fig. 86 seen from the crown, timing end at -X. The first compression
## ring uses the upper-right gap. The second shares the lower-left gap
## with the spacer. The upper and lower oil rails occupy opposite corners.
static func rings() -> ArrayMesh:
	var parts := []
	var y := S.PISTON_COMPRESSION_HEIGHT-6.0
	for j in RING_PACK.size():
		var g: Array = RING_PACK[j]
		var ri: float = LAND_R-g[1]+.14
		var h: float = g[2]*.5
		var xf := Transform3D(Basis(),Vector3.UP*(y-g[0]*.5)*MeshKit.MM)
		if j<2:
			var gap := PI*.25 + PI*j
			var section := PackedVector2Array([Vector2(ri,-h)])
			if j==0:
				section.append_array([Vector2(RING_R-.14,-h),Vector2(RING_R,.14-h),
					Vector2(RING_R,h-.14),Vector2(RING_R-.14,h)])
			else:
				# Scraper relief faces the crankcase.
				section.append_array([Vector2(RING_R-1.1,-h),Vector2(RING_R-1.05,.26-h),
					Vector2(RING_R-.93,.36-h),Vector2(RING_R-.70,.34-h),
					Vector2(RING_R,-h),Vector2(RING_R,h)])
			section.append(Vector2(ri,h))
			parts.append([turned_arc(section,gap+.15/RING_R,gap+TAU-.15/RING_R,128),xf])
		else:
			parts.append([_oil_expander(ri,h-RAIL_W,PI*1.25),xf])
			for side in [-1,1]:
				var gap := PI*(1.75 if side>0 else .75)
				var lo: float = h-RAIL_W if side>0 else -h
				var rail := PackedVector2Array([Vector2(ri+.25,lo),Vector2(RING_R-.10,lo),
					Vector2(RING_R,lo+.1),Vector2(RING_R,lo+RAIL_W-.1),
					Vector2(RING_R-.10,lo+RAIL_W),Vector2(ri+.25,lo+RAIL_W)])
				parts.append([turned_arc(rail,gap+.2/RING_R,gap+TAU-.2/RING_R,128),xf])
		y -= g[0]+4.0
	return MeshKit.merge(parts)


static func _sleeve(ri: float, ro: float, length: float, n: int) -> ArrayMesh:
	var h := length * 0.5
	return MeshKit.lathe(PackedVector2Array([Vector2(ri,-h),Vector2(ro,-h),
		Vector2(ro,h),Vector2(ri,h),Vector2(ri,-h)]),n,false)


static func wrist_pin() -> ArrayMesh:
	return MeshKit.merge([[_sleeve(6.6,S.PISTON_PIN_D*0.5,S.PIN_LENGTH,160),Transform3D(y_to_x(),Vector3.ZERO)]])


## Full floating pin locks, refs/12-pistons/00. The retaining groove
## starts beyond the pin ends. Wire section and end gap are estimated.
static func pin_locks() -> ArrayMesh:
	var parts := []
	for side in [-1,1]:
		var centre := Vector3(side*33.47,0,S.PIN_Z)
		var line := PackedVector3Array()
		for i in 61:
			var a := lerpf(.19,TAU-.19,i/60.0)-PI*.5
			line.append(centre+Vector3(0,cos(a),sin(a))*11.03)
		parts.append([MeshKit.tube(line,.565,10,true),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


## A drilled wall lines each hole. The crankcase side of the rod shell
## meets the oil squirt drilling in tools/cast_rotating.py.
static func _bearing_half(section: PackedVector2Array, upper: bool, holes: Array,
		bore: float, outer: float) -> ArrayMesh:
	var a := PI*.5 if upper else -PI*.5
	var half := turned_arc(section,a,a+PI,64)
	var base := MeshKit.merge([[half,Transform3D(y_to_x(),Vector3.ZERO)]])
	if holes.is_empty(): return base
	var parts := []
	var cuts := []
	for hole: Vector2 in holes:
		var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(hole.x))
		if not upper: axis = -axis
		cuts.append([Vector3.ZERO,axis,hole.y,bore-1,outer+1])
		parts.append([drilling(axis,hole.y,bore,outer),Transform3D.IDENTITY])
	parts.append([preload("res://scripts/parts/fuel_system.gd").port_shell(base,cuts),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


static func rod_bearing() -> ArrayMesh:
	var inner := S.ROD_BEARING_ID*.5
	var outer := S.ROD_HOUSING_D*.5
	var section := PackedVector2Array([Vector2(inner,-8.9),Vector2(inner+.1,-9),
		Vector2(outer,-9),Vector2(outer,9),Vector2(inner+.1,9),Vector2(inner,8.9)])
	var upper := _bearing_half(section,true,[Vector2(30,.88)],inner,outer)
	var lower := _bearing_half(section,false,[],inner,outer)
	return MeshKit.merge([[upper,Transform3D.IDENTITY],[lower,Transform3D.IDENTITY]])


## PL/SRT-4 9-130 Figs. 57–58. All uppers and the four ordinary lowers
## carry a groove and oil holes. The centre thrust pair has two flanges
## per half, with a plain running surface on the lower. Hole sizes,
## second hole angle and groove profile are illustrative.
static func _main_half(upper: bool, half: float, thrust: bool) -> ArrayMesh:
	var inner := S.MAIN_BEARING_ID*.5
	var outer := MAIN_SADDLE_R
	var lip := THRUST_LIP if thrust else half
	var profile := PackedVector2Array([Vector2(inner,-lip+.18),Vector2(inner+.18,-lip)])
	if thrust:
		profile.append_array([Vector2(35.8,-lip),Vector2(35.8,-half)])
	profile.append_array([Vector2(outer,-half),Vector2(outer,half)])
	if thrust:
		profile.append_array([Vector2(35.8,half),Vector2(35.8,lip)])
	profile.append_array([Vector2(inner+.18,lip),Vector2(inner,lip-.18)])
	if thrust and not upper: return _bearing_half(profile,false,[],inner,outer)
	var floor_r := inner+.48
	profile.append_array([Vector2(inner,2.15),Vector2(floor_r,1.85),
		Vector2(floor_r,-1.85),Vector2(inner,-2.15)])
	return _bearing_half(profile,upper,[Vector2(WEB_FEED_DEG,1.7),Vector2(-72,1.7)],floor_r,outer)


static func main_shells(upper: bool) -> ArrayMesh:
	var parts := []
	var end := _main_half(upper,7,false)
	var middle := _main_half(upper,10.8,false)
	var thrust := _main_half(upper,THRUST_WEB,true)
	for j in range(-2,3):
		var mesh := thrust if j==0 else (middle if absi(j)==1 else end)
		parts.append([mesh,Transform3D(Basis(),Vector3.RIGHT*j*S.BORE_SPACING*MeshKit.MM)])
	return MeshKit.merge(parts)


## Model dimensions shared with the starter pinion. Factory pitch unverified.
const RING_TEETH := 132
const RING_TIP := 141.0
const RING_ROOT := 136.5
const FLYWHEEL_X := 2.0 * S.BORE_SPACING + 34.0


# Registered transmission end of the crank scan. The two offset bores
# fall at 140 and 185 degrees in build Y,Z. Radius fitted to 36.5 mm.
const CRANK_BOLT_ANGLES := [0,45,90,140,185,225,270,315]
const DRIVE_FACE := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const DriveHardware = preload("res://scripts/parts/flange_bolt.gd")


static func _drive_holes(radius:float) -> Array:
	var holes:=[]
	for angle in CRANK_BOLT_ANGLES:
		holes.append(MeshKit.circle(radius,Vector2.from_angle(deg_to_rad(angle))*36.5,24))
	return holes


static func _drive_disc(radius:float,bore:float,depth:float,x:float,holes:Array) -> Array:
	holes.append(MeshKit.circle(bore,Vector2.ZERO,64))
	return [BlockHead._drilled(MeshKit.circle(radius,Vector2.ZERO,96),holes,depth),
		Transform3D(DRIVE_FACE,Vector3.RIGHT*x*MeshKit.MM)]


static func crank_bolt_tip(index:int) -> Vector3:
	var v:=Vector2.from_angle(deg_to_rad(CRANK_BOLT_ANGLES[index]))*36.5
	return Vector3(FLYWHEEL_X+11.02,v.x,v.y)


static func module_bolt_tip(index:int) -> Vector3:
	var v:=Vector2.from_angle(index*PI/2)*108
	return Vector3(FLYWHEEL_X-5.8,v.x,v.y)


## PL 6-7 and 9-131, EDV mounting plate items 5 and 8. Two bolt circles
## clamp in opposite directions. Heads stay on the rotating assembly.
static func driveplate_bolts() -> ArrayMesh:
	var parts:=[]
	var bolt:=DriveHardware.make(10,1,18,6.5,9.35)
	for i in 8:
		parts.append(DriveHardware.place(bolt,crank_bolt_tip(i)-Vector3.RIGHT*6.5,Vector3.RIGHT))
	return MeshKit.merge(parts)


static func module_bolts() -> ArrayMesh:
	var parts:=[]
	var bolt:=DriveHardware.make(10,1.5,13.2,5.8,9.35)
	for i in 4:
		parts.append(DriveHardware.place(bolt,module_bolt_tip(i)+Vector3.RIGHT*5.8,Vector3.LEFT))
	return MeshKit.merge(parts)


## PL 21-64, 21-80 Figs. 20 and 77. Four outer screws, one close-fitting
## slotted hole, six embossed reliefs and the central backing ring. Outer
## pitch circle, clocking and stamping depths are fitted to the illustration.
static func flywheel(with_clutch := true) -> ArrayMesh:
	var parts := []
	var plate_holes:=_drive_holes(5.35)
	var tapped:=[]
	for i in 4:
		var tip:=module_bolt_tip(i)
		var p:=Vector2(tip.y,tip.z)
		if i==2:
			var slot:=MeshKit.rounded_rect(13.8,10.5,5.2)
			for k in slot.size(): slot[k]+=p
			plate_holes.append(slot)
		else:
			plate_holes.append(MeshKit.circle(5.85,p,22))
		tapped.append(MeshKit.circle(5.14,p,24))
	parts.append(_drive_disc(125.2,22,2.5,1.25,plate_holes))
	parts.append(_drive_disc(48,22,2,3.5,_drive_holes(5.35)))
	parts.append(_drive_disc(125,54,12,8.5,tapped))
	parts.append(_drive_disc(126,54,7.5,18.25,[]))
	for i in 6:
		var a:=TAU*i/6+PI/12
		var offset:=Vector3(-.85,87*cos(a),87*sin(a))
		var relief:=MeshKit.extrude(MeshKit.rounded_rect(17,46,8.4),1.7)
		parts.append([relief,Transform3D(Basis(Vector3.RIGHT,a)*DRIVE_FACE,offset*MeshKit.MM)])
	# ring gear: 132 teeth on a band round the rim
	var teeth := PackedVector2Array()
	for t in RING_TEETH:
		for k in 4:
			var a := TAU * (t + k / 4.0) / RING_TEETH
			teeth.append(Vector2(cos(a), sin(a)) * (RING_TIP if k in [1, 2] else RING_ROOT))
	var inner := PackedVector2Array()
	for i in teeth.size():
		var a2 := TAU * i / teeth.size()
		inner.append(Vector2(cos(a2), sin(a2)) * 125.0)
	parts.append([MeshKit.frame_plate(teeth, inner, 13.0), Transform3D(yz_plane(), Vector3(7.0, 0, 0) * MeshKit.MM)])
	if not with_clutch: return MeshKit.merge(parts)
	# pressure plate cover
	var cov := PackedVector2Array([Vector2(118.0, 22.0), Vector2(118.0, 30.0), Vector2(112.0, 44.0), Vector2(104.0, 48.0), Vector2(60.0, 50.0), Vector2(40.0, 50.0), Vector2(40.0, 46.0)])
	parts.append([MeshKit.lathe(cov, 48), Transform3D(y_to_x(), Vector3.ZERO)])
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		parts.append([MeshKit.box(Vector3(10.0, 34.0, 22.0), Vector3(36.0, cos(a) * 112.0, sin(a) * 112.0)), Transform3D.IDENTITY])
	for k in 18:
		var a := TAU * k / 18.0
		var finger := PackedVector2Array([Vector2(24.0, -4.0), Vector2(60.0, -6.0), Vector2(60.0, 6.0), Vector2(24.0, 4.0)])
		parts.append([MeshKit.extrude(finger, 2.0), Transform3D(yz_plane() * Basis(Vector3(0, 0, 1), a), Vector3(49.0, 0, 0) * MeshKit.MM)])
	return MeshKit.merge(parts)
