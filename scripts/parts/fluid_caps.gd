## Molded filler caps. Local Y is the neck axis, zero at the sealing lip.
## The two installed black caps are visible together in 00-engine-bay/03,05
## and 00-engine-out/06. Contours, relief and underside depths are photo fits.
const MM := MeshKit.MM
const OIL_FACE := 12.6
const PS_FACE := 9.4


## Six broad lands separated by concave finger pockets. Each section gives
## the outside radius, height and pocket depth. The inner wall follows the
## pockets up to the underside of the crown. The flat print land stays round.
static func _grip(sections: Array, half_angle: float, turn := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for section in sections:
		var ring := PackedVector3Array()
		for i in 120:
			var a := TAU*i/120
			var t := absf(wrapf(a+turn,0,PI/3)-PI/6)/half_angle
			var cut := (1.0-minf(t*t,1.0))*(1.0-smoothstep(.80,1.06,t))
			var r: float = section[0]-section[2]*cut
			ring.append(Vector3(r*cos(a),section[1],r*sin(a)))
		if not prev.is_empty():
			BlockHead._strip(st,prev,ring)
		prev = ring
	# Close the centre of the top without collapsing a ring to a point.
	for i in prev.size():
		st.add_vertex(prev[i]*MM)
		st.add_vertex(Vector3(0,prev[i].y,0)*MM)
		st.add_vertex(prev[(i+1)%prev.size()]*MM)

	return MeshKit._finish(st)


## Mopar 53010654AA (10W-30 face and threaded side photos), 2004 SRT-4
## owner's manual p.166. 2.66 in replacement shell is a scale check only.
## Keep the oil grade specific to this version, other service caps differ.
static func oil() -> Dictionary:
	var shell := _grip([[20.8,1.9,0],[21.5,2.3,0],[21.5,8.5,0],[31.6,8.5,5.1],
		[31.6,1.8,5.1],[32,1.5,5.1],[33.1,1.5,5.1],[33.7,2.1,5.1],[33.7,10.4,5.1],
		[33.4,11,5.1],[32.7,11.4,5.1],[26,12.3,0],[24,12.55,0],[23.5,OIL_FACE,0]],.36)
	var plug := MeshKit.lathe(PackedVector2Array([
		Vector2(0,-15.5),Vector2(1.6,-15.5),Vector2(2.5,-14.7),Vector2(12.5,-14.7),
		Vector2(13,-15),Vector2(13.9,-15),Vector2(15.3,-13.7),Vector2(15.3,1.9),
		Vector2(20.8,1.9),Vector2(20.8,8.5),Vector2(0,8.5)]),56)
	var seal := MeshKit.lathe(PackedVector2Array([Vector2(15.35,0),Vector2(19.9,0),
		Vector2(20.2,.3),Vector2(20.2,1.6),Vector2(19.9,1.9),Vector2(15.35,1.9),Vector2(15.35,0)]),56)
	var thread := MeshKit.helix(15.82,10.6,2.25,2.1)
	var body := [[shell],[plug],[seal],[thread,Transform3D(Basis(),Vector3.DOWN*12.5*MM)]]
	# Six short arcuate ribs on the underside, behind the grip lands.
	var rib := PackedVector2Array()
	for j in 11:
		rib.append(Vector2.from_angle((j-5)*.048)*25)
	for j in range(10,-1,-1):
		rib.append(Vector2.from_angle((j-5)*.048)*22.1)
	var web := MeshKit.extrude(rib,5.6)
	for i in 6:
		var turn := Basis(Vector3.UP,i*PI/3)
		body.append([web,Transform3D(turn*BlockHead.FLAT,Vector3.UP*5.7*MM)])
	return {"body":MeshKit.merge(body),"badge":_oil_print()}


## Print in the XZ plane. Independent polygons keep the apertures of the
## handle, spout and both pages clear at any zoom level.
static func _oil_print() -> ArrayMesh:
	var ink := OIL_FACE+.055
	var marks := [[MeshKit.arc_text("ENGINE OIL",31.5,3.65,0,19.15,ink)],
		[MeshKit.arc_text("SAE 10W-30",33.5,3.65,0,-19.15,ink)]]
	var shapes := [
		# Can, spout, handle, lid and single drop.
		[[-4.5,8.9],[.3,8.9],[1.4,8.1],[7.8,10],[8.9,9.5],[8.8,8.6],[7.7,8.9],
			[2.9,3.9],[-4.5,3.9],[-4.5,5],[2.45,5],[5.5,8.1],[1.1,6.95],[-.1,7.8],[-4.5,7.8]],
		[[-5.6,3.9],[-4.5,3.9],[-4.5,8.9],[-5.6,8.9]],
		[[-5.6,7],[-8,7.65],[-7.7,8.9],[-5.6,8.3],[-5.6,9.4],[-8.45,10.2],[-9.4,6.9],[-5.6,5.8]],
		[[-2.75,8.9],[-2.75,9.95],[-4,9.95],[-4,10.95],[-.35,10.95],[-.35,9.95],[-1.6,9.95],[-1.6,8.9]],
		[[8.25,8.1],[7.43,6.12],[7.54,5.55],[7.9,5.2],[8.55,5.2],[9,5.62],[9.08,6.14]],
		# Open manual with an information mark on the right page.
		[[-5.8,-12.8],[-5.8,-6],[-5.2,-6],[-5.2,-12],[5.2,-12],[5.2,-6],[5.8,-6],[5.8,-12.8]],
		[[-5.2,-12],[-5.2,-5.5],[-3.7,-4.55],[-1.9,-4.25],[0,-4.97],[1.9,-4.25],[3.7,-4.55],
			[5.2,-5.5],[5.2,-12],[4.32,-12],[4.32,-6],[3.32,-5.38],[2,-5.22],[.46,-5.89],
			[.46,-12],[-.46,-12],[-.46,-5.89],[-2,-5.22],[-3.32,-5.38],[-4.32,-6],[-4.32,-12]],
		[[1.64,-8.25],[3.05,-8.25],[3.05,-10.8],[3.45,-10.8],[3.45,-11.4],[1.64,-11.4],
			[1.64,-10.8],[2.03,-10.8],[2.03,-8.94],[1.64,-8.94]]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shape in shapes:
		var poly := PackedVector2Array()
		for xy in shape:
			poly.append(Vector2(xy[0],xy[1]))
		for i in Geometry2D.triangulate_polygon(poly):
			st.add_vertex(Vector3(poly[i].x,ink,poly[i].y)*MM)
	for i in 16:
		var dot := Vector2(2.49,-7.04)
		for p in [dot, dot+Vector2.from_angle(i*TAU/16)*.68, dot+Vector2.from_angle((i+1)*TAU/16)*.68]:
			st.add_vertex(Vector3(p.x,ink,p.y)*MM)
	marks.append([MeshKit._finish(st)])
	return MeshKit.merge(marks)


## 2004 PL catalog Fig. 19-515, EDV item 2. Mopar 05093490AA front and
## rear product photos show the raised wheel, lettering, baffles and blade.
## Indicator length and range marks are visual estimates, not calibration.
static func steering() -> Dictionary:
	# The skirt flares from 45 mm at the face to 52.5 mm at its lower edge. Two of the
	# six lands point straight forward and back (00-engine-out/07 and 00-engine-bay/05).
	var shell := _grip([[16.2,1.5,0],[17.45,1.5,0],[17.45,6,0],[21.6,6,2.4],
		[24.4,-.45,3],[24.8,-.8,3],[25.8,-.8,3],[26.2,-.35,3],[23.4,7.7,2.7],
		[23,8.5,2.6],[22.4,8.95,2.5],[20.4,8.95,0],[19.95,PS_FACE,0],[19.2,PS_FACE,0]],.30,PI/6)
	var core := MeshKit.lathe(PackedVector2Array([Vector2(0,-32),Vector2(5,-29),
		Vector2(5,-23),Vector2(8.65,-22.8),Vector2(8.65,-22.1),Vector2(5,-21.7),
		Vector2(5,-15),Vector2(11.6,-14.2),Vector2(11.6,-13.3),Vector2(5,-12.9),
		Vector2(5,-3),Vector2(11.6,-2),Vector2(11.6,0),Vector2(16.2,0),
		Vector2(16.2,6),Vector2(0,6)]),40)
	var blade := MeshKit.plate(MeshKit.rounded_rect(11.5,47,.65),2,Transform3D(Basis(),Vector3(0,-44.5,0)))
	var parts := [[shell],[core],blade]
	for row in [["HOT",-49.0],["COLD",-60.4]]:
		var y: float = row[1]
		for dy in [-1.1,1.1]:
			parts.append([MeshKit.box(Vector3(9,.52,.32),Vector3(0,y+dy,-1.14))])
		var label := MeshKit.arc_text(row[0],7.6,2.4,0,0,1.32,0,true)
		parts.append([label,Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3.UP*(y-3.7)*MM)])
	return {"body":MeshKit.merge(parts),"badge":_wheel_and_legend()}


static func _wheel_and_legend() -> ArrayMesh:
	var y := PS_FACE+.335
	var relief := [[MeshKit.arc_text("USE APPROVED",39.6,3.2,0,15.75,y,0,true)],
		[MeshKit.arc_text("POWER STEERING FLUID",50.4,3.2,0,-15.75,y,0,true)]]
	# Rounded rim and the broad three-spoke hub molded into the face.
	var rim := MeshKit.lathe(PackedVector2Array([Vector2(8.95,-.02),Vector2(10.75,-.02),
		Vector2(10.7,.43),Vector2(10.4,.68),Vector2(9.3,.68),Vector2(9,.43),Vector2(8.95,-.02)]),64)
	relief.append([rim,Transform3D(Basis(),Vector3.UP*PS_FACE*MM)])
	var hub := PackedVector2Array([Vector2(-9.45,1.75),Vector2(-4.2,1.75),Vector2(-4.2,2.9),
		Vector2(4.2,2.9),Vector2(4.2,1.75),Vector2(9.45,1.75),Vector2(9.45,-.65),
		Vector2(5,-.65),Vector2(3,-4.2),Vector2(1.5,-5.8),Vector2(1.5,-9.3),Vector2(-1.5,-9.3),
		Vector2(-1.5,-5.8),Vector2(-3,-4.2),Vector2(-5,-.65),Vector2(-9.45,-.65)])
	# A shallow bevel catches the light on the black-on-black spokes.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := PackedVector3Array()
	var top := PackedVector3Array()
	for i in hub.size():
		var before := (hub[i]-hub[i-1]).normalized()
		var after := (hub[(i+1)%hub.size()]-hub[i]).normalized()
		var bevel := hub[i]+(before+after).orthogonal().normalized()*.28
		base.append(Vector3(hub[i].x,PS_FACE-.02,hub[i].y))
		top.append(Vector3(bevel.x,PS_FACE+.60,bevel.y))
	BlockHead._strip(st,base,top)
	st.set_smooth_group(1)
	for index in Geometry2D.triangulate_polygon(hub):
		st.add_vertex(top[index]*MM)
	relief.append([MeshKit._finish(st)])
	for side in [-1,1]:
		relief.append(MeshKit.plate(MeshKit.circle(.72,Vector2.ZERO,14),.33,
			Transform3D(BlockHead.FLAT,Vector3(side*15.55,PS_FACE+.15,2.72))))
	return MeshKit.merge(relief)
