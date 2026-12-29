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


## Stations along X measured on a factory crankshaft, in mm. Journals from
## shoulder to shoulder, then the pins from cheek to cheek.
const MAINS := [Vector2(-203.5,-178.25),Vector2(-110.05,-82.15),Vector2(-14.1,13.8),
	Vector2(81.95,109.95),Vector2(178.1,210.9)]
const PIN_HALF := 13.05
const NOSE_END := -297.68
const DRIVE_FLATS := Vector2(-232.4,-220.6)
const SPROCKET_SEAT := Vector2(-272.5,-251.3)
const RING_SEAT := 171.45
const FLANGE_FACE := 224.86
const FLANGE_R := 45.62


## The forging with its eight counterweights, balance drillings and the
## milled seat of the trigger ring. Everything turned or ground follows in
## crank_journals().
static func crankshaft() -> ArrayMesh:
	return preload("res://assets/crank_forged.res") as ArrayMesh


## A turned section about the crank axis: (radius, x), outward at the lower
## end, along the outside, then back in.
static func _turned(section: PackedVector2Array, sides := 128) -> ArrayMesh:
	return MeshKit.merge([[MeshKit.lathe(section,sides),Transform3D(y_to_x(),Vector3.ZERO)]])


## PL 9-149, Figs. 105–106. The registered slot is on the No. 1 throw
## centerline. The 4.7 mm width, arc radius and head clearance are fitted.
const KEY_X := -260.1
const KEY_R := 9.15
const SEAT_R := 14.95
const KEY_CENTER := 20.95


static func _key_seat() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=PackedVector3Array()
	for i in range(1,40):
		ring.append(Vector3(0,cos(i*TAU/40.),sin(i*TAU/40.))*SEAT_R)
	var floor:=PackedVector3Array()
	for i in 25:
		var dx:=lerpf(-8.,8.,i/24.)
		var y:=KEY_CENTER-sqrt(KEY_R*KEY_R-dx*dx)
		floor.append(Vector3(KEY_X+dx,y,0))
	st.set_smooth_group(0)
	var last:=PackedVector3Array()
	var last_cut:=PackedVector3Array()
	var last_wall:=PackedVector3Array()
	for p in [Vector3(SPROCKET_SEAT.x,15,0)]+Array(floor)+[Vector3(SPROCKET_SEAT.y,15,0)]:
		var at:=Transform3D(Basis.IDENTITY,Vector3.RIGHT*p.x)
		var span:=at*ring
		var cut:=PackedVector3Array([span[-1],at.origin+Vector3.UP*SEAT_R,span[0]])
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


## Cross-drillings on mains 1, 2, 4 and 5 and one opening on each pin.
## Angles from the No. 1 throw, minus toward the front of the car.
const MAIN_PORT_DEG := -55.0
const MAIN_PORT_X := {0:-192.3,1:-98.3,3:96.6,4:191.4}
const PIN_PORT_DEG := [-49.0,127.0,127.0,-51.0]
const OIL_HOLE_R := 2.6
const THRUST_FACE := 13.95
const THRUST_WEB := 11.7
const THRUST_LIP := 13.85
const WEB_FEED_DEG := 32.0
const MAIN_SADDLE_R := 31.86


static func _drill_journal(mesh: ArrayMesh, angle: float, through: bool) -> ArrayMesh:
	var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(angle))
	return preload("res://scripts/parts/fuel_system.gd").port_shell(mesh,
		[[Vector3.ZERO,axis,OIL_HOLE_R,-31 if through else 0,31]])


## Mains, pins, lands, nose, flange and pilot. Selected floats 0.20 and
## 0.24 mm, PL/SRT-4 9-105.
static func crank_journals() -> ArrayMesh:
	var parts := []
	var r := S.MAIN_JOURNAL_D*.5
	for k in 5:
		var a: float = MAINS[k].x
		var b: float = MAINS[k].y
		var land := 43.0 if k==2 else 36.1
		# Rolled reliefs at both ends. The lands stand just proud of the forging.
		var section := PackedVector2Array([Vector2(18.4,a),Vector2(29.5,a),Vector2(r,a+.5)]) if k==0 else PackedVector2Array([
			Vector2(land-1,a-.6),Vector2(land,a-.6),Vector2(land,a+.02),Vector2(r-.25,a+.02),Vector2(r-.25,a+.9),Vector2(r,a+1.3)])
		if k<4: section.append_array(PackedVector2Array([Vector2(r,b-1.3),Vector2(r-.25,b-.9),Vector2(r-.25,b-.02),Vector2(land,b-.02),Vector2(land,b+.6),Vector2(land-1,b+.6)]))
		else: section.append_array(PackedVector2Array([Vector2(r,b-1.3),Vector2(r-.25,b-.9),Vector2(r-.25,b+2)]))
		var mesh := _turned(section)
		if MAIN_PORT_X.has(k):
			var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(MAIN_PORT_DEG))
			mesh = preload("res://scripts/parts/fuel_system.gd").port_shell(mesh,[[Vector3.RIGHT*MAIN_PORT_X[k],axis,OIL_HOLE_R,-31,31]])
		parts.append([mesh,Transform3D.IDENTITY])
	r = S.ROD_JOURNAL_D*.5
	var h := PIN_HALF
	var pin := _turned(PackedVector2Array([Vector2(28.4,-h-.6),Vector2(29.4,-h-.6),Vector2(29.4,-h+.02),Vector2(r-.25,-h+.02),
		Vector2(r-.25,-h+.9),Vector2(r,-h+1.3),Vector2(r,h-1.3),Vector2(r-.25,h-.9),Vector2(r-.25,h-.02),Vector2(29.4,h-.02),
		Vector2(29.4,h+.6),Vector2(28.4,h+.6)]))
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		parts.append([_drill_journal(pin,PIN_PORT_DEG[i],false),Transform3D(Basis(),Vector3(cyl_x(i),up*S.CRANK_THROW,0)*MeshKit.MM)])
	# PL 9-151 Fig. 112. Seal journal, flats that drive the oil pump and the
	# seat of the balance chain sprocket.
	parts.append([_turned(PackedVector2Array([Vector2(14.4,SPROCKET_SEAT.y),Vector2(SEAT_R,SPROCKET_SEAT.y),Vector2(14.6,-250.7),Vector2(14.6,-249.6),
		Vector2(SEAT_R,-248.9),Vector2(15.95,-246),Vector2(15.95,-234.6),Vector2(15.65,-234.1),Vector2(15.65,-232.8),Vector2(16.35,-232.4),Vector2(14,-232.4)])),Transform3D.IDENTITY])
	var gear := preload("res://scripts/parts/gerotor.gd")
	parts.append([BlockHead._drilled(gear.drive(0),[MeshKit.circle(6.25,Vector2.ZERO,40)],DRIVE_FLATS.y-DRIVE_FLATS.x),
		Transform3D(yz_plane(),Vector3((DRIVE_FLATS.x+DRIVE_FLATS.y)*.5,0,0)*MeshKit.MM)])
	parts.append([_turned(PackedVector2Array([Vector2(12,DRIVE_FLATS.y),Vector2(17.95,DRIVE_FLATS.y),Vector2(18.3,-219.4),Vector2(18.5,-216.95),
		Vector2(18.5,-203.5),Vector2(12,-203.5)])),Transform3D.IDENTITY])
	parts.append([_key_seat(),Transform3D.IDENTITY])
	# Nose with the bore for the damper bolt. PL 9-149 Fig. 106.
	parts.append([_turned(PackedVector2Array([Vector2(0,-229.2),Vector2(6.25,-232.8),Vector2(6.25,-296.3),Vector2(7.35,NOSE_END),Vector2(14.05,NOSE_END),
		Vector2(14.35,-297.45),Vector2(14.66,-296.7),Vector2(14.66,-275),Vector2(14.4,-274.4),Vector2(14.4,-273),Vector2(SEAT_R,SPROCKET_SEAT.x)]),64),Transform3D.IDENTITY])
	# PL 9-133 Fig. 66. Flange, eight tapped holes, four blind ones, pilot.
	var tapped := _drive_holes(5.0)
	var all := _drive_holes(5.0)
	for k in 4: all.append(MeshKit.circle(4.95,Vector2.from_angle(deg_to_rad(69.8-90*k))*31,24))
	var step := 215.7
	parts.append(_drive_disc(44.35,26.2,FLANGE_FACE-step,(FLANGE_FACE+step)*.5,all))
	parts.append(_drive_disc(44.35,26.2,step-MAINS[4].y,(step+MAINS[4].y)*.5,tapped))
	parts.append([_turned(PackedVector2Array([Vector2(29,MAINS[4].y),Vector2(42,MAINS[4].y),Vector2(FLANGE_R,212.2),Vector2(FLANGE_R,223.9),
		Vector2(44.3,FLANGE_FACE),Vector2(43.5,FLANGE_FACE)])),Transform3D.IDENTITY])
	parts.append([_turned(PackedVector2Array([Vector2(26.2,FLANGE_FACE),Vector2(26.2,223.88),Vector2(23.98,223.88),Vector2(23.98,229.6),Vector2(23.6,229.92),
		Vector2(20.95,229.92),Vector2(16.75,223.9),Vector2(16.75,213.7),Vector2(0,204.7)]),96),Transform3D.IDENTITY])
	return MeshKit.merge(parts)


## Dark bores instead of surface spots. Only the visible portion of
## each pin drilling is resolved. The internal cross-feed is unmeasured.
static func crank_oil_holes() -> ArrayMesh:
	var parts := []
	var main_r := S.MAIN_JOURNAL_D*.5
	var axis := Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(MAIN_PORT_DEG))
	var main := drilling(axis,OIL_HOLE_R,-main_r,main_r)
	for k in MAIN_PORT_X:
		parts.append([main,Transform3D(Basis(),Vector3.RIGHT*MAIN_PORT_X[k]*MeshKit.MM)])
	for i in 4:
		var up := 1.0 if S.THROW_ANGLE_DEG[i] == 0.0 else -1.0
		axis = Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(PIN_PORT_DEG[i]))
		var pin := drilling(axis,OIL_HOLE_R,11,S.ROD_JOURNAL_D*.5,true)
		parts.append([pin,Transform3D(Basis(),Vector3(cyl_x(i),up*S.CRANK_THROW,0)*MeshKit.MM)])
	return MeshKit.merge(parts)


static func _cyl_profile(radius: float, length: float) -> PackedVector2Array:
	var h := length * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(radius - 1.0, -h), Vector2(radius, -h + 1.0), Vector2(radius, h - 1.0), Vector2(radius - 1.0, h), Vector2(0, h)])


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
			Transform3D(y_to_x(),Vector3.RIGHT*side*12.71*MeshKit.MM)])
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
	# Width of the shells is an estimate, 4 mm less than the rod.
	var half := 10.9
	var section := PackedVector2Array([Vector2(inner,-half+.1),Vector2(inner+.1,-half),
		Vector2(outer,-half),Vector2(outer,half),Vector2(inner+.1,half),Vector2(inner,half-.1)])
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
		# The thrust flanges stand between the measured shoulders of main 3.
		var x: float = (MAINS[2].x+MAINS[2].y)*.5 if j==0 else j*S.BORE_SPACING
		parts.append([mesh,Transform3D(Basis(),Vector3.RIGHT*x*MeshKit.MM)])
	return MeshKit.merge(parts)


## Driveplate ring gear, shared with the starter pinion. 139 teeth at 12
## pitch, 298.4 mm over the tips.
const RING_TEETH := 139
const RING_TIP := 149.2
const RING_ROOT := 144.5
const FLYWHEEL_X := FLANGE_FACE


# Transmission end of the measured crank. The two offset bores fall at 140
# and 185 degrees in build Y,Z, on a 36.5 mm radius.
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
	parts.append(_drive_disc(134.8,22,2.5,1.25,plate_holes))
	parts.append(_drive_disc(48,22,2,3.5,_drive_holes(5.35)))
	parts.append(_drive_disc(125,54,12,8.5,tapped))
	parts.append(_drive_disc(126,54,7.5,18.25,[]))
	for i in 6:
		var a:=TAU*i/6+PI/12
		var offset:=Vector3(-.85,87*cos(a),87*sin(a))
		var relief:=MeshKit.extrude(MeshKit.rounded_rect(17,46,8.4),1.7)
		parts.append([relief,Transform3D(Basis(Vector3.RIGHT,a)*DRIVE_FACE,offset*MeshKit.MM)])
	# Ring gear welded to the rim of the driveplate.
	var teeth := PackedVector2Array()
	for t in RING_TEETH:
		for k in 4:
			var a := TAU * (t + k / 4.0) / RING_TEETH
			teeth.append(Vector2(cos(a), sin(a)) * (RING_TIP if k in [1, 2] else RING_ROOT))
	var inner := PackedVector2Array()
	for i in teeth.size():
		var a2 := TAU * i / teeth.size()
		inner.append(Vector2(cos(a2), sin(a2)) * 134.5)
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
